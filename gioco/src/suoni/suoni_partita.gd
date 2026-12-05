extends Node
## SuoniPartita (Gioco.suoni) — che cosa suona durante la partita, su ogni computer (vive in Partita/Regole come gli
## altri sistemi). Il motore (voci, bus, dati) è l'autoload Suoni (src/suoni/suoni.gd). Vedi ARCHITETTURA.md, «I suoni».
##
## NIENTE MESSAGGI DI RETE IN PIÙ. Ogni suono si ricava da quello che ogni computer sa già: lo stato condiviso
## (Rete.stato_cambiato), gli eventi che già passano (Rete.evento: messaggi, fumetti), i segnali dei sistemi che
## partono su tutti (Porta.cambiata, Oggetti.spostato e contenitore_aperto, Sguardo.indicatore_cambiato,
## Taccuino.scoperto) e le animazioni (i passi). Così tutti sentono lo stesso suono nello stesso posto, una volta sola:
## il server con una finestra lo sente come un client, chi gioca lo sente dal suo computer.
##
## LO STATO INIZIALE NON È UN EVENTO. Chi entra a partita iniziata riceve lo stato prima della scena (i sistemi lo
## applicano senza segnali) e i cicli (macchine, allarme, tv) lo seguono da sé. Per i suoni singoli c'è il
## «silenzio»: niente suoni del mondo nei primi SILENZIO_INIZIO secondi della partita, nei SILENZIO_GIORNO dopo
## Gioco.giorno_iniziato (il mondo si rimette com'era la mattina: porte, oggetti) e dopo il ritorno alla fase «gioco»,
## e di notte (fase «notte»: niente, nemmeno passi e macchine). Il silenzio si conta a fotogrammi, al più
## PASSO_SILENZIO per fotogramma: i fotogrammi lunghi del caricamento (chi entra a partita iniziata) non lo consumano
## prima che il mondo si sia messo a posto.
##
## I FIGLI: Passi (passi.gd), PorteSuoni (porte_suoni.gd), Ambiente (ambiente.gd). Qui: ascoltatore, oggetti e
## contenitori, scena (sedersi, acqua, tv), via 1, giornata (allarme, vittoria, sconfitta), sguardo, voci, interfaccia
## della partita (taccuino, mappa, minimappa, Q).
##
## INTERFACCIA
##   suona_mondo(evento, dove, opz := {}, anche_di_giorno_nuovo := false)   come Suoni.suona, ma tace nel silenzio
##   zitto() -> bool             siamo nel silenzio?        zitto_tutto() -> bool   di notte (anche i passi e i cicli)
##   materiale(tipo) -> String   classe_contenitore(id) -> String
##   parla(persona: Dictionary, frase: String, dove: Vector3)    il borbottio di una persona della simulazione

const Passi := preload("res://src/suoni/passi.gd")
const PorteSuoni := preload("res://src/suoni/porte_suoni.gd")
const Ambiente := preload("res://src/suoni/ambiente.gd")
const Voci := preload("res://src/suoni/voci.gd")

const SILENZIO_INIZIO := 2.0
const SILENZIO_GIORNO := 1.5
const PASSO_SILENZIO := 0.05
const PERQUISIZIONE_OGNI := 0.9

var passi: Node
var porte: Node
var ambiente: Node
var _zitto_per := 0.0               # secondi di silenzio che restano (vedi «LO STATO INIZIALE» in cima)
var _tipi: Dictionary = {}          # id oggetto → tipo (per sentire il tipo che cambia in mano: bere, mangiare)
var _frasi: Dictionary = {}         # testo → ms (la stessa frase arriva più volte: fumetto e messaggio, a più giocatori)
var _scorri: Dictionary = {}        # personaggio → ms dell'ultimo «tasca» (Q sposta più oggetti insieme)
var _sguardo: Dictionary = {}       # personaggio → { livello, fase }
var _perquisiti: Dictionary = {}    # personaggio → secondi al prossimo fruscio
var _tenute: Dictionary = {}        # "id|a" → { inizio (ms), regola }
var _pose: Dictionary = {}          # personaggio → tipo di posa ("" in piedi)
var _mov: Dictionary = {}           # personaggio → tipo di movimento
var _tv: Dictionary = {}
var _via1: Dictionary = {}          # chiave → ultimo valore
var _pagine_collegate := false


func _ready() -> void:
	Gioco.iscrivi("suoni", self)
	_zitto_per = SILENZIO_INIZIO
	passi = Passi.new()
	passi.name = "Passi"
	add_child(passi)
	porte = PorteSuoni.new()
	porte.name = "Porte"
	add_child(porte)
	ambiente = Ambiente.new()
	ambiente.name = "Ambiente"
	add_child(ambiente)
	Rete.stato_cambiato.connect(_su_stato)
	Rete.evento.connect(_su_evento)
	Gioco.giorno_iniziato.connect(_su_giorno)
	# quello che c'è già (non suona: serve solo a riconoscere i cambi)
	for k in Rete.stato:
		var ks := String(k)
		if ks.begins_with("via1/") or ks == "buio":
			_via1[ks] = Rete.stato[k]
		elif ks.begins_with("scena/posa/"):
			_pose[ks.substr(11)] = String((Rete.stato[k] as Dictionary).get("tipo", "")) if Rete.stato[k] is Dictionary else ""
		elif ks.begins_with("mov/") and not ks.begins_with("mov/arredo/"):
			_mov[ks.substr(4)] = String((Rete.stato[k] as Dictionary).get("tipo", "")) if Rete.stato[k] is Dictionary else ""
	var tv: Variant = Rete.leggi_stato("scena/tv", {})
	_tv = (tv as Dictionary).duplicate() if tv is Dictionary else {}
	for p in Gioco.PERSONAGGI:
		var info: Dictionary = Gioco.sguardo.indicatore(p) if Gioco.sguardo else {}
		_sguardo[p] = {"livello": float(info.get("livello", 0.0)), "fase": String(info.get("fase", ""))}
	_collega.call_deferred()


func _collega() -> void:
	if Gioco.oggetti:
		for id in Gioco.oggetti.ids():
			_tipi[id] = Gioco.oggetti.tipo_di(id)
		Gioco.oggetti.spostato.connect(_su_spostato)
		Gioco.oggetti.contenitore_aperto.connect(_su_contenitore)
	if Gioco.sguardo:
		Gioco.sguardo.indicatore_cambiato.connect(_su_sguardo)
	if Gioco.taccuino and Gioco.taccuino.has_signal("scoperto"):
		Gioco.taccuino.scoperto.connect(func(_id: String) -> void:
			if not zitto():
				Suoni.suona("ui_indizio"))
	if Gioco.interazioni and Gioco.interazioni.has_signal("negata"):
		Gioco.interazioni.negata.connect(_su_negata)
	var o: Node = Stile.opzioni()
	if o and o.has_signal("cambiate"):
		o.cambiate.connect(_su_opzione)
	_collega_pagine()


func _collega_pagine() -> void:
	if _pagine_collegate:
		return
	_pagine_collegate = true
	for p in get_tree().get_nodes_in_group("pagine_regole"):
		var radice: Control = p.get("radice")
		if radice == null:
			continue
		var taccuino := String((p.get_script() as Script).resource_path).ends_with("taccuino_pagina.gd") if p.get_script() else false
		radice.visibility_changed.connect(func() -> void:
			if taccuino:
				Suoni.suona("ui_taccuino_apri" if radice.visible else "ui_taccuino_chiudi")
			else:
				Suoni.suona("ui_mappa_apri" if radice.visible else "ui_chiudi"))


func _exit_tree() -> void:
	Suoni.zittisci()
	Suoni.smetti_di_ascoltare()


# =====================================================================================================================
# Ascoltatore e silenzio
# =====================================================================================================================

func _process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_zitto_per = maxf(_zitto_per - minf(dt, PASSO_SILENZIO), 0.0)
	_aggiorna_ascolto()
	_aggiorna_perquisizioni(dt)
	_aggiorna_carrelli()
	Suoni.conta_costo(Time.get_ticks_usec() - t0)
	Suoni.fine_fotogramma()


## L'ascoltatore alla testa del mio personaggio, girato come la telecamera (perché: vedi suoni.gd, «DOVE SI ASCOLTA»).
## Senza personaggio (chi guarda soltanto) sta alla telecamera.
func _aggiorna_ascolto() -> void:
	var g := Gioco.giocatore(Gioco.mio())
	if g:
		var cam := g.telecamera()
		var base := cam.global_basis if cam else g.global_basis
		Suoni.ascolta(g.global_position + Vector3.UP * g.altezza_occhi(), base, g.piano())
		return
	var c := get_viewport().get_camera_3d() if get_viewport() else null
	if c:
		Suoni.ascolta(c.global_position, c.global_basis, Mondo.piano_di(c.global_position.y - 1.6))
	else:
		Suoni.smetti_di_ascoltare()


func zitto() -> bool:
	return _zitto_per > 0.0 or zitto_tutto()


func zitto_tutto() -> bool:
	return str(Rete.leggi_stato("giornata/fase", "gioco")) == "notte"


func _su_giorno(_g: int) -> void:
	_zitto_per = maxf(_zitto_per, SILENZIO_GIORNO)
	_frasi.clear()


## Un suono del mondo, se non siamo nel silenzio (i passi: anche nel silenzio del giorno nuovo, non di notte).
func suona_mondo(evento: String, dove: Variant, opz: Dictionary = {}, anche_nel_silenzio: bool = false) -> void:
	if evento == "" or (zitto() and not anche_nel_silenzio) or zitto_tutto():
		return
	if dove is Vector3 and (dove as Vector3) == Vector3.INF:
		return
	Suoni.suona(evento, dove, opz)


# =====================================================================================================================
# Oggetti e contenitori
# =====================================================================================================================

## Il materiale di un tipo di oggetto (dati: oggetti.materiali; se no dalle etichette).
func materiale(tipo: String) -> String:
	var d: Dictionary = Suoni.sezione("oggetti")
	var m: Dictionary = d.get("materiali", {})
	if m.has(tipo):
		return String(m[tipo])
	if Gioco.oggetti and tipo != "":
		if Gioco.oggetti.ha_etichetta(tipo, "chiave"):
			return "chiavi"
		if Gioco.oggetti.ha_etichetta(tipo, "morbido"):
			return "morbido"
		if Gioco.oggetti.grande(tipo):
			return "pesante"
	return "generico"


func _ev_oggetto(cosa: String, mat: String) -> String:
	var ev := "%s_%s" % [cosa, mat]
	return ev if Suoni.esiste(ev) else "%s_generico" % cosa


## La classe di un contenitore (dati: contenitori.classi per inizio dell'id, serie per le serie di oggetti.json).
func classe_contenitore(id: String) -> String:
	var d: Dictionary = Suoni.sezione("contenitori")
	if Gioco.oggetti:
		var s := String(Gioco.oggetti.contenitore(id).get("serie", ""))
		if s != "" and d.get("serie", {}).has(s):
			return String(d["serie"][s])
	var migliore := ""
	var classe := "generico"
	for pre in d.get("classi", {}):
		if id.begins_with(String(pre)) and String(pre).length() > migliore.length():
			migliore = String(pre)
			classe = String(d["classi"][pre])
	return classe


## Dove sta un oggetto in un posto (Vector3.INF se non si sa).
func posizione_posto(id: String, p: Dictionary) -> Vector3:
	match String(p.get("a", "")):
		"terra":
			var v: Variant = p.get("pos")
			if v is Vector3:
				return v
			if v is Array and (v as Array).size() >= 3:
				return Vector3(float(v[0]), float(v[1]), float(v[2]))
		"arredo":
			var n: Node3D = Gioco.oggetti.nodo(id) if Gioco.oggetti else null
			if n:
				return n.global_position
			var a: Node3D = Gioco.arredi().trova(String(p.get("arredo", ""))) if Gioco.arredi() else null
			if a:
				return a.global_position + Vector3.UP * 0.8
		"mano", "tasca":
			var g := Gioco.giocatore(String(p.get("chi", "")))
			if g:
				return g.global_position + Vector3.UP * 1.0
		"dentro":
			if Gioco.oggetti:
				return Gioco.oggetti.punto_contenitore(String(p.get("in", "")))
		"porta":
			var pt: Porta = Gioco.porte.porta(String(p.get("porta", ""))) if Gioco.porte else null
			if pt:
				return pt.global_position + Vector3.UP * 0.1
		"persona":
			var c: Node3D = ambiente.call("corpo", int(p.get("id", -1))) if ambiente else null
			if c:
				return c.global_position + Vector3.UP * 1.0
	return Vector3.INF


func _su_spostato(id: String, prima: Dictionary, dopo: Dictionary) -> void:
	var tipo_prima := String(_tipi.get(id, ""))
	var tipo: String = Gioco.oggetti.tipo_di(id) if Gioco.oggetti else ""
	if tipo == "":
		_tipi.erase(id)
	else:
		_tipi[id] = tipo
	if zitto():
		return
	var a0 := String(prima.get("a", ""))
	var a1 := String(dopo.get("a", ""))
	var mat := materiale(tipo if tipo != "" else tipo_prima)
	var addosso := ["mano", "tasca"]
	# lo stesso oggetto, nello stesso posto, ha cambiato tipo: lo si è bevuto o mangiato
	if a0 == a1 and prima.get("chi") == dopo.get("chi") and tipo_prima != "" and tipo != "" and tipo != tipo_prima:
		var c := String(Suoni.sezione("oggetti").get("consumi", {}).get(tipo_prima, ""))
		if c != "":
			suona_mondo(c, posizione_posto(id, dopo))
		return
	# un oggetto nuovo (crea_addosso lo crea «nessuno» e poi lo mette addosso: sono due cambi, uguali su tutti i
	# computer) o che torna da «nessuno»: dal distributore, se ce n'è uno accanto
	if prima.is_empty() or a0 == "nessuno":
		if a1 in addosso:
			var pos := posizione_posto(id, dopo)
			if _vicino_a_distributore(pos):
				suona_mondo("distributore_moneta", pos)
				get_tree().create_timer(0.7, false).timeout.connect(func() -> void: suona_mondo("distributore_caduta", pos))
			else:
				suona_mondo(_ev_oggetto("prendi", mat), pos)
		return
	if a1 in addosso:
		var pos := posizione_posto(id, dopo)
		if a0 in addosso:
			var chi := String(dopo.get("chi", ""))
			if String(prima.get("chi", "")) == chi:
				var ora := Time.get_ticks_msec()
				if ora - int(_scorri.get(chi, 0)) > 200:
					_scorri[chi] = ora
					suona_mondo("tasca", pos)
					if chi == Gioco.mio():
						Suoni.suona("ui_scorri")
			else:
				suona_mondo("dai", pos)
		elif a0 == "persona":
			suona_mondo("dai", pos)
		elif a0 == "porta":
			suona_mondo("porta_fermaporta", posizione_posto(id, prima))
		else:
			suona_mondo(_ev_oggetto("prendi", mat), pos)
	elif a1 == "terra" or a1 == "arredo":
		if a0 in addosso or a0 == "persona":
			suona_mondo(_ev_oggetto("posa", mat), posizione_posto(id, dopo))
	elif a1 == "porta":
		suona_mondo("porta_fermaporta", posizione_posto(id, dopo))
	elif a1 == "dentro":
		var cont := String(dopo.get("in", ""))
		var pos := posizione_posto(id, dopo)
		if a0 == "dentro" and cont in Suoni.sezione("contenitori").get("uscite", []):
			suona_mondo("cade_morbido" if mat == "morbido" or _morbido_dentro(cont, id) else "cade_duro", pos)
		elif a0 in addosso:
			var ev := "metti_" + classe_contenitore(cont)
			suona_mondo(ev if Suoni.esiste(ev) else _ev_oggetto("posa", mat), pos)
	elif a1 == "persona" and a0 in addosso:
		suona_mondo("dai", posizione_posto(id, prima))


func _morbido_dentro(cont: String, tranne: String = "") -> bool:
	if Gioco.oggetti == null:
		return false
	for x in Gioco.oggetti.contenuto(cont):
		if x != tranne and Gioco.oggetti.ha_etichetta(x, "morbido"):
			return true
	return false


## Un oggetto nato in mano accanto a un distributore (Ambiente conosce dove sono: le sorgenti del loro ronzio).
func _vicino_a_distributore(pos: Vector3) -> bool:
	for s in ambiente.get("sorgenti"):
		if String(s["evento"]) == "distributore_ronzio" and (s["pos"] as Vector3).distance_to(pos) < 2.5:
			return true
	return false


func _su_contenitore(id: String, aperto: bool) -> void:
	if zitto() or Gioco.oggetti == null:
		return
	var cl := classe_contenitore(id)
	var ev := ("apri_" if aperto else "chiudi_") + cl
	if not Suoni.esiste(ev):
		ev = ("apri_" if aperto else "chiudi_") + "generico"
	suona_mondo(ev, Gioco.oggetti.punto_contenitore(id))


# =====================================================================================================================
# Stato: giornata, buio, via 1, scena, movimenti
# =====================================================================================================================

func _su_stato(chiave: String, valore: Variant) -> void:
	if chiave == "giornata/esito":
		# vittoria: tutti fuori; sconfitta: l'allarme. La giornata finita o chiusa da chi ospita non ha un suo suono:
		# poco dopo viene la notte, con il suo
		if valore is Dictionary:
			var t := String(valore.get("tipo", ""))
			if t == "vittoria" or t == "allarme":
				Suoni.suona("vittoria" if t == "vittoria" else "sconfitta")
	elif chiave == "giornata/fase":
		var fase := str(valore) if valore != null else "gioco"     # (la fase «gioco» nello stato è null)
		if fase == "notte":
			Suoni.suona("notte")
		elif fase == "gioco":
			# la mattina dopo la notte: la simulazione ricomincia da capo (persone davanti alle porte), un attimo di quiete
			_zitto_per = maxf(_zitto_per, SILENZIO_GIORNO)
	elif chiave == "buio" or chiave.begins_with("via1/"):
		_via1_cambiata(chiave, valore)
	elif chiave.begins_with("scena/posa/"):
		var p := chiave.substr(11)
		var t := String((valore as Dictionary).get("tipo", "")) if valore is Dictionary else ""
		if t != "" and t != String(_pose.get(p, "")):
			var ev := String(Suoni.sezione("scena").get("pose", {}).get(t, ""))
			var g := Gioco.giocatore(p)
			if ev != "" and g:
				suona_mondo(ev, g.global_position + Vector3.UP * 0.5)
		_pose[p] = t
	elif chiave == "scena/tv":
		var d: Dictionary = (valore as Dictionary) if valore is Dictionary else {}
		for k in d.keys() + _tv.keys():
			if d.has(k) != _tv.has(k):
				var a: Node3D = Gioco.arredi().trova(String(k)) if Gioco.arredi() else null
				if a:
					suona_mondo("tv_accendi", a.global_position + Vector3.UP * 1.0)
		_tv = d.duplicate()
	elif chiave == "int/tieni":
		_tenute_cambiate(valore)
	elif chiave.begins_with("mov/") and not chiave.begins_with("mov/arredo/"):
		_movimento(chiave.substr(4), valore)


func _via1_cambiata(chiave: String, valore: Variant) -> void:
	var prima: Variant = _via1.get(chiave)
	_via1[chiave] = valore
	if chiave == "buio":
		var si := Ambiente._vero(valore)
		if si != Ambiente._vero(prima) and not zitto():
			Suoni.suona("stacco_corrente" if si else "riattacco_corrente")
		return
	var regola: Dictionary = Suoni.sezione("via1").get("chiavi", {}).get(chiave, {})
	if regola.is_empty():
		return
	var valori: Dictionary = regola.get("valori", {})
	var ev := ""
	var s := str(valore) if Ambiente._vero(valore) else ""     # (i valori della via 1 sono anche bool o numeri)
	if s != "" and valori.has(s):
		ev = String(valori[s])
	elif s != "" and valori.has("*"):
		ev = String(valori["*"])
	elif s == "" and Ambiente._vero(prima) and valori.has(""):
		ev = String(valori[""])
	if ev == "":
		return
	suona_mondo(ev, _dove_via1(regola))


func _dove_via1(r: Dictionary) -> Vector3:
	if r.has("arredo") and Gioco.arredi():
		var a: Node3D = Gioco.arredi().trova(String(r["arredo"]))
		if a:
			return a.global_position + Vector3.UP * 1.0
	if r.has("porta") and Gioco.porte:
		var p: Porta = Gioco.porte.porta(String(r["porta"]))
		if p:
			return p.global_position + Vector3.UP * 0.2
	if r.has("persona"):
		var id := Sim.persona_da_codice(String(r["persona"]))
		var c: Node3D = ambiente.call("corpo", id) if id >= 0 else null
		if c:
			return c.global_position + Vector3.UP * 0.5
	if r.has("giocatore_di"):
		var g := Gioco.giocatore(str(Rete.leggi_stato(String(r["giocatore_di"]), "")))
		if g:
			return g.global_position + Vector3.UP * 1.0
	return Vector3.INF


## Le azioni tenute premute (lavandino, doccia, gabinetto, la saracinesca…): un ciclo finché si tiene, un suono
## all'inizio e uno alla fine (solo se si è tenuto quasi fino in fondo).
func _tenute_cambiate(valore: Variant) -> void:
	var d: Dictionary = (valore as Dictionary) if valore is Dictionary else {}
	var regole: Dictionary = Suoni.sezione("scena").get("tenute", {})
	for k in d:
		if _tenute.has(k):
			continue
		var id := String(k).get_slice("|", 0)
		var r: Dictionary = {}
		for pre in regole:
			if id.begins_with(String(pre)):
				r = regole[pre]
				break
		if r.is_empty():
			continue
		var g := Gioco.giocatore(String((d[k] as Array)[0])) if not (d[k] as Array).is_empty() else null
		var pos := g.global_position + Vector3.UP * 1.0 if g else Vector3.INF
		_tenute[k] = {"inizio": Time.get_ticks_msec(), "regola": r, "pos": pos, "id": id, "a": int(String(k).get_slice("|", 1))}
		if r.has("inizio"):
			suona_mondo(String(r["inizio"]), pos)
		if r.has("ciclo") and pos != Vector3.INF and not zitto_tutto():
			Suoni.avvia_ciclo("tieni:" + String(k), String(r["ciclo"]), pos)
	for k in _tenute.keys():
		if d.has(k):
			continue
		var t: Dictionary = _tenute[k]
		_tenute.erase(k)
		Suoni.ferma_ciclo("tieni:" + String(k), 0.3)
		var r: Dictionary = t["regola"]
		if r.has("fine"):
			var durata := _durata_azione(String(t["id"]), int(t["a"]))
			if (Time.get_ticks_msec() - int(t["inizio"])) / 1000.0 >= durata * 0.8:
				suona_mondo(String(r["fine"]), t["pos"])


func _durata_azione(id: String, a: int) -> float:
	if Gioco.interazioni == null:
		return 0.0
	var az: Array = Gioco.interazioni.definizione(id).get("azioni", [])
	if a < 0 or a >= az.size() or not az[a] is Dictionary:
		return 0.0
	var v: Variant = (az[a] as Dictionary).get("durata", 0.0)
	return float(v) if (v is float or v is int) else 0.0


func _movimento(p: String, valore: Variant) -> void:
	var t := String((valore as Dictionary).get("tipo", "")) if valore is Dictionary else ""
	var prima := String(_mov.get(p, ""))
	_mov[p] = t
	if t == prima:
		return
	var g := Gioco.giocatore(p)
	if g == null:
		return
	if t == "linea" and String((valore as Dictionary).get("anim", "")) == "cade":
		suona_mondo("metti_scivolo", g.global_position + Vector3.UP * 0.5)
	elif prima == "linea" and t == "aggancio":
		var a: Dictionary = (valore as Dictionary).get("a", {})
		var arredo := String(a.get("arredo", ""))
		if arredo in Suoni.sezione("contenitori").get("uscite", []):
			suona_mondo("cade_morbido" if _morbido_dentro(arredo) else "tonfo", g.global_position)


## Chi spinge un carrello e si muove: il ciclo delle ruote, che lo segue.
func _aggiorna_carrelli() -> void:
	for p in Gioco.PERSONAGGI:
		var chiave := "carrello:" + p
		var g := Gioco.giocatore(p)
		var muove := g != null and String(_mov.get(p, "")) == "spinge" and g.figura() != null \
			and String(g.figura().get("animazione")) == "spingi" and not zitto_tutto()
		if muove:
			Suoni.avvia_ciclo(chiave, "carrello_ruote", g.global_position + Vector3.UP * 0.3, {"piano": g.piano()})
		elif Suoni.ciclo_attivo(chiave):
			Suoni.ferma_ciclo(chiave, 0.2)


# =====================================================================================================================
# Sguardo: farsi notare, richiami, perquisizioni
# =====================================================================================================================

## Solo a chi è notato (2D, discreto): l'inizio dell'essere notati, la scoperta (indicatore pieno) e il richiamo.
## A tutti, nel mondo: il fischietto dell'agente più vicino quando parte un richiamo, i fruscii della perquisizione.
func _su_sguardo(p: String, info: Dictionary) -> void:
	var prima: Dictionary = _sguardo.get(p, {"livello": 0.0, "fase": ""})
	var l := float(info.get("livello", 0.0))
	var f := String(info.get("fase", ""))
	_sguardo[p] = {"livello": l, "fase": f}
	if zitto():
		return
	if p == Gioco.mio():
		if f != "" and f != String(prima["fase"]):
			Suoni.suona("sguardo_richiamo")
		elif l >= 0.999 and float(prima["livello"]) < 0.999:
			Suoni.suona("sguardo_scoperto")
		elif l > 0.0 and float(prima["livello"]) <= 0.0 and f == "":
			Suoni.suona("sguardo_inizio")
	if f == "richiamo" and String(prima["fase"]) != "richiamo":
		var g := Gioco.giocatore(p)
		if g:
			var ag := _agente_vicino(g.global_position)
			suona_mondo("fischietto", ag + Vector3.UP * 1.5 if ag != Vector3.INF else g.global_position + Vector3.UP * 1.5)
	if f == "perquisizione":
		if not _perquisiti.has(p):
			_perquisiti[p] = 0.0
	else:
		_perquisiti.erase(p)


func _agente_vicino(pos: Vector3) -> Vector3:
	var migliore := Vector3.INF
	var d_min := 25.0
	for pe in Sim.persone:
		if not pe.get("visibile", false) or String(pe.get("tipo", "")) != "agente":
			continue
		var q := Mondo.a_mondo(String(pe.get("piano", "pt")), float(pe["x"]), float(pe["y"]))
		var d := q.distance_to(pos)
		if d < d_min:
			d_min = d
			migliore = q
	return migliore


func _aggiorna_perquisizioni(dt: float) -> void:
	for p in _perquisiti.keys():
		_perquisiti[p] = float(_perquisiti[p]) - dt
		if float(_perquisiti[p]) <= 0.0:
			_perquisiti[p] = PERQUISIZIONE_OGNI
			var g := Gioco.giocatore(p)
			if g:
				suona_mondo("perquisizione", g.global_position + Vector3.UP * 1.1)


# =====================================================================================================================
# Voci e messaggi
# =====================================================================================================================

func _su_evento(nome: StringName, a: Dictionary) -> void:
	match nome:
		&"messaggio":
			var tipo := String(a.get("tipo", ""))
			var per := String(a.get("a", ""))
			if tipo == "frase":
				var chi := String(a.get("chi", ""))
				var pe := _persona_di_nome(chi)
				var dove := Vector3.INF
				if not pe.is_empty():
					var c: Node3D = ambiente.call("corpo", int(pe["id"]))
					dove = (c.global_position if c else Mondo.a_mondo(String(pe["piano"]), float(pe["x"]), float(pe["y"]))) + Vector3.UP * 1.5
				elif per == Gioco.mio() and Gioco.giocatore(per):
					dove = Gioco.giocatore(per).global_position + Vector3.UP * 1.5
				else:
					return
				parla(pe if not pe.is_empty() else {"codice": chi, "tipo": ""}, String(a.get("testo", "")), dove)
			elif tipo == "avviso" and (per == "" or per == Gioco.mio()) and not zitto():
				Suoni.suona("ui_avviso")
		&"scena_fumetto":
			var pe: Dictionary = Sim.persona_id(int(a.get("persona", -1)))
			if pe.is_empty():
				return
			var c: Node3D = ambiente.call("corpo", int(pe["id"]))
			var dove: Vector3 = (c.global_position if c else Mondo.a_mondo(String(pe["piano"]), float(pe["x"]), float(pe["y"]))) + Vector3.UP * 1.5
			parla(pe, String(a.get("testo", "")), dove)


func _persona_di_nome(nome: String) -> Dictionary:
	if nome == "":
		return {}
	for pe in Sim.persone:
		if String(pe.get("nome", "")) == nome:
			return pe
	return {}


## Il borbottio di una persona per una frase: voce dalla persona, verso dalla frase (src/suoni/voci.gd). La stessa
## frase entro «ripetuta_entro» secondi non si ripete (arriva come fumetto e come messaggio, a più giocatori).
func parla(pe: Dictionary, frase: String, dove: Vector3) -> void:
	var v: Dictionary = Suoni.sezione("voci")
	var ora := Time.get_ticks_msec()
	var chiave := frase.strip_edges()
	if ora - int(_frasi.get(chiave, -100000)) < int(float(v.get("ripetuta_entro", 1.5)) * 1000.0):
		return
	_frasi[chiave] = ora
	if _frasi.size() > 200:
		_frasi.clear()
	var codice := String(pe.get("codice", ""))
	var tipo := String(pe.get("tipo", ""))
	var voce_ := Voci.voce_di(v, codice, tipo)
	var tono := Voci.tono_di(v, frase, tipo == "agente")
	if zitto():
		return
	Suoni.voce(voce_, tono, dove, {"intonazione": Voci.intonazione_di(v, codice), "piano": String(pe.get("piano", ""))})


## Una chiacchiera di sottofondo (posa «parla», tavoli): un verso a caso, più piano.
func chiacchiera(pe: Dictionary, dove: Vector3) -> void:
	if zitto():
		return
	var v: Dictionary = Suoni.sezione("voci")
	var toni: Array = v.get("chiacchiere", ["hmm"])
	var codice := String(pe.get("codice", ""))
	Suoni.voce(Voci.voce_di(v, codice, String(pe.get("tipo", ""))), String(toni[randi() % toni.size()]), dove,
		{"intonazione": Voci.intonazione_di(v, codice), "volume": float(v.get("chiacchiere_volume", -6.0)), "piano": String(pe.get("piano", ""))})


# =====================================================================================================================
# Interfaccia della partita
# =====================================================================================================================

## Un'azione premuta che adesso non si può: la porta chiusa a chiave la suona PorteSuoni; le altre un avviso.
func _su_negata(id: String, _motivo: String) -> void:
	if not id.begins_with("porta:"):
		Suoni.suona("ui_avviso")


func _su_opzione(chiave: String) -> void:
	if chiave == "minimappa":
		Suoni.suona("ui_minimappa")
