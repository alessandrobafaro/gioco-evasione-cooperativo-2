extends Node
## Distrazioni (Gioco.distrazioni) — la radio e i televisori accesi per distrarre le ronde (REGOLE.md, «Gli oggetti
## che servono a giocare»). Vive in Partita/Regole su ogni computer; decide solo il server, tutti disegnano e suonano
## dallo stato condiviso (anche chi entra dopo trova la radio accesa, con la spia verde e la musica).
##
## GLI APPARECCHI
##   le radio: gli arredi con l'etichetta «distrazione» (strumenti/arredi/aggiunte/gioco.js: la radiolina della sala
##     comune, modello R2_Radio con la spia R2_RadioSpia; l'etichetta «radio» da sola no: ce l'hanno anche le
##     radio di servizio degli agenti, la scrivania del comandante, la stazione della sala controllo). «Accendi la radio» / «Spegni la radio» (E); accesa suona
##     «radio_musica» (musica senza parole, a basso volume, dal punto della radio) e la spia è accesa;
##   i televisori di Gioco.scena (B15_TV: le 32 celle e la sala comune), che si accendono e si spengono lì
##     (Gioco.scena.tv_accesa, stato "scena/tv"). Il televisore della sala ristoro agenti (ESCLUSI) non conta: è il loro.
## LA REGOLA (server, ogni CONTROLLO secondi)
##   Conta solo un apparecchio ACCESO DA UN GIOCATORE (passato da spento ad acceso con un'azione; il televisore della
##   sala comune acceso fin dalla mattina no: di giorno è normale) e solo FUORI ORARIO, secondo la fascia dell'orario
##   (Sim.fascia): alla conta e di notte (silenzio) si sente fino a Regole.DISTRAZIONE_RAGGIO_SILENZIO metri a piedi,
##   ai pasti e all'ora d'aria (la sezione è vuota) fino a Regole.DISTRAZIONE_RAGGIO; nelle altre fasce (lavoro, tempo
##   libero) è normale e nessuno si muove. La pattuglia più vicina a piedi che lo sente, libera (in giro, con una
##   routine che reagisce ai rumori: non la conta, non i posti fissi; niente sopra la routine, non ferma a parlare) e
##   sotto il suo limite, lascia il giro (Sim.ordina, priorità 3 come il controllo di un rumore, etichetta
##   «distrazione»): va davanti all'apparecchio a passo di ronda, si gira, resta Regole.DISTRAZIONE_SECONDI_SPEGNERE e
##   lo spegne (segnale «spegni»), con il fumetto «Chi ha lasciato acceso?»; poi l'ordine finisce e la ronda riprende
##   da dove era (la tappa verso cui andava).
##   Non si inganna all'infinito: spento da un agente (o finito l'ordine) l'apparecchio per
##   Regole.DISTRAZIONE_ATTESA_SECONDI non richiama più nessuno; lo stesso agente lascia il giro al più
##   Regole.DISTRAZIONE_MASSIMO_AGENTE volte al giorno; un apparecchio richiama un agente per volta.
##   Chi resta davanti (entro Regole.DISTRAZIONE_DAVANTI_METRI, stesso piano, senza un muro in mezzo) a un apparecchio
##   acceso da un giocatore fuori orario è in infrazione (rimprovero, se lo vede un agente: di solito quello che arriva a spegnerlo); il
##   rimprovero lo spegne. Chi si allontana prima non rischia niente.
##
## INTERFACCIA
##   apparecchi() -> Array                     (tutti) gli id: le radio e i televisori
##   acceso(id) -> bool                        (tutti)
##   raggio_adesso() -> float                  (tutti) fino a quanti metri a piedi si sente adesso un apparecchio fuori
##                                             orario (0: in questa fascia è normale)
##   accendi(id, si, personaggio := "")        (server) accende o spegne (anche un televisore); con il personaggio conta
##                                             come acceso da un giocatore
##   mandato(id) -> int                        (server) l'agente che sta andando a spegnerlo, -1 se nessuno
##   volte(id_agente) -> int                   (server) quante volte oggi l'agente ha lasciato il giro per spegnere
##   infrazione(personaggio) -> Dictionary     (server) la chiede Gioco.scena.infrazione: { gravita: "rimprovero", … }
##   signal mandato_a_spegnere(id, agente)     (server) un agente lascia il giro per quell'apparecchio
##   signal spento_da_agente(id, agente)       (server)
## STATO: "distrazioni/radio" { id: true } le radio accese (manca: tutte spente). I televisori: "scena/tv".
## EVENTI: &"distrazione" { id, cosa: "accesa" | "spenta" }   lo scatto dell'interruttore (una volta)

signal mandato_a_spegnere(id: String, agente: int)
signal spento_da_agente(id: String, agente: int)

const ETICHETTA_RADIO := "distrazione"
const SPIA := "R2_RadioSpia"
const ESCLUSI := ["ristoro_tv"]
const ETICHETTA_ORDINE := "distrazione"
const CONTROLLO := 0.5               # secondi veri fra un controllo e l'altro
const RIPROVA := 3.0                 # un apparecchio senza nessuno che lo sente si ricontrolla dopo tanto
const DAVANTI := [1.0, 0.7, 1.4]     # metri davanti all'apparecchio dove si mette l'agente (il primo raggiungibile)
const CHI_ACCENDE_METRI := 3.2       # il giocatore più vicino a un televisore appena acceso è chi l'ha acceso
const FUMETTO := "Chi ha lasciato acceso? Fuori orario si spegne tutto."
const FRASE := "Spegni subito! Fuori orario non si accende niente. In cella!"

var _app := {}                       # id → { tipo: "radio"|"tv", nodo, piano, pos: Vector2, avanti: Vector2, spia }
# (server)
var _accesi := {}                    # id → { chi, t }: accesi da un giocatore
var _mandati := {}                   # id → agente che sta andando a spegnerlo
var _attesa := {}                    # id → Sim.tempo() fino a cui non richiama nessuno
var _riprova := {}                   # id → Sim.tempo() del prossimo tentativo di trovare chi lo sente
var _volte := {}                     # agente → volte oggi
var _tv_prima := {}                  # id → accesa (per capire quale televisore è cambiato)
var _infrazioni := {}                # personaggio → l'apparecchio dell'ultima infrazione
var _tempo := 0.0
var _regia := false                  # la simulazione sa prendere ordini (Sim.ordina e i suoi segnali)


func _ready() -> void:
	Gioco.iscrivi("distrazioni", self)
	Rete.stato_cambiato.connect(_su_stato)
	Rete.evento.connect(_su_evento)
	Gioco.giorno_iniziato.connect(_su_giorno)
	# senza la regia della simulazione (le prove di rete con la Sim finta) nessuno viene a spegnere
	_regia = Sim.has_signal("ordine_segnale") and Sim.has_signal("ordine_finito") and Sim.has_method("ordina")
	if _regia:
		Sim.ordine_segnale.connect(_su_segnale)
		Sim.ordine_finito.connect(_su_ordine_finito)
	_collega.call_deferred()


func _exit_tree() -> void:
	if Gioco.interazioni:
		for id in _app:
			if _app[id]["tipo"] == "radio":
				Gioco.interazioni.togli("distrazioni:" + String(id))
	Suoni.ferma_cicli("radio:")


func _collega() -> void:
	var ar := Gioco.arredi()
	if ar == null:
		return
	for a: Node3D in ar.con_etichetta(ETICHETTA_RADIO):
		_aggiungi(a, "radio")
	var nodi_tv: Array = []
	if Gioco.scena:
		nodi_tv = (Gioco.scena.dati.get("arredi", {}) as Dictionary).get("tv", {}).get("nodi", [])
	for a in get_tree().get_nodes_in_group("arredi"):
		if String(a.get_meta("nodo", "")) in nodi_tv and not String(a.name) in ESCLUSI:
			_aggiungi(a as Node3D, "tv")
	for id in _app:
		if _app[id]["tipo"] != "radio":
			continue
		var rid := String(id)
		Gioco.interazioni.aggiungi("distrazioni:" + rid, {
			"arredo": rid, "nome": "Radiolina", "raggio": 1.7,
			"azioni": [{
				"testo": func() -> String: return "Spegni la radio" if acceso(rid) else "Accendi la radio",
				"fai": func(chi: String) -> void: accendi(rid, not acceso(rid), chi),
				"anim": "interagisci"}]})
		_disegna_radio(rid)
	if Gioco.sono_server():
		_tv_prima = _tv_adesso()
	if Gioco.scena and Gioco.scena.has_signal("rimproverato") and Gioco.sono_server():
		Gioco.scena.rimproverato.connect(_su_rimproverato)


func _aggiungi(a: Node3D, tipo: String) -> void:
	var avanti := -a.global_basis.z
	_app[String(a.name)] = {"tipo": tipo, "nodo": a, "piano": String(a.get_meta("piano", "pt")),
		"pos": Mondo.a_pianta(a.global_position), "avanti": Vector2(avanti.x, avanti.z).normalized(),
		"spia": a.find_child(SPIA, true, false) if tipo == "radio" else null}


# =====================================================================================================================
# Lettura (tutti)
# =====================================================================================================================

func apparecchi() -> Array:
	return _app.keys()


func acceso(id: String) -> bool:
	var a: Dictionary = _app.get(id, {})
	if a.is_empty():
		return false
	if a["tipo"] == "tv":
		return Gioco.scena != null and Gioco.scena.tv_accesa(id)
	var v: Variant = Rete.leggi_stato("distrazioni/radio", {})
	return v is Dictionary and (v as Dictionary).has(id)


func raggio_adesso() -> float:
	var f: Dictionary = Sim.fascia() if Sim.has_method("fascia") else {}
	match String(f.get("tipo", "")):
		"conta", "notte":
			return Regole.DISTRAZIONE_RAGGIO_SILENZIO
		"pasto", "aria":
			return Regole.DISTRAZIONE_RAGGIO
	return 0.0


# =====================================================================================================================
# Server
# =====================================================================================================================

func accendi(id: String, si: bool, chi: String = "") -> void:
	var a: Dictionary = _app.get(id, {})
	if not Gioco.sono_server() or a.is_empty() or acceso(id) == si:
		return
	if si and chi != "":
		_accesi[id] = {"chi": chi, "t": Sim.tempo()}
	elif not si:
		_accesi.erase(id)
	if a["tipo"] == "tv":
		_tv_prima[id] = si           # così _su_stato non lo conta due volte
		if Gioco.scena and Gioco.scena.has_method("imposta_tv"):
			Gioco.scena.imposta_tv(id, si)
	else:
		var d: Dictionary = (Rete.leggi_stato("distrazioni/radio", {}) as Dictionary).duplicate()
		if si:
			d[id] = true
		else:
			d.erase(id)
		Rete.imposta_stato("distrazioni/radio", d if not d.is_empty() else null)
		Rete.annuncia(&"distrazione", {"id": id, "cosa": "accesa" if si else "spenta"})


func mandato(id: String) -> int:
	return int(_mandati.get(id, -1))


func volte(agente: int) -> int:
	return int(_volte.get(agente, 0))


func infrazione(personaggio: String) -> Dictionary:
	if _accesi.is_empty() or raggio_adesso() <= 0.0:
		return {}
	var g := Gioco.giocatore(personaggio)
	if g == null:
		return {}
	var piano := g.piano()
	var q := g.pianta()
	for id in _accesi:
		var a: Dictionary = _app.get(id, {})
		if a.is_empty() or a["piano"] != piano or not acceso(id) or q.distance_to(a["pos"]) > Regole.DISTRAZIONE_DAVANTI_METRI:
			continue
		# davanti, non dietro il muro: la radio è sul muro della cella C4, un televisore su quello della cella accanto
		var davanti: Vector2 = a["pos"] + a["avanti"] * 0.3
		if not Sim.linea_libera(piano, q.x, q.y, davanti.x, davanti.y):
			continue
		_infrazioni[personaggio] = id
		var cosa := "la radio" if a["tipo"] == "radio" else "la tv"
		var motivo := "Sei accanto al%s acces%s fuori orario" % ["la radio" if a["tipo"] == "radio" else " televisore", "a" if a["tipo"] == "radio" else "o"]
		return {"gravita": "rimprovero", "motivo": motivo, "racconto": "%s: %s" % [personaggio, motivo.to_lower()],
			"frase": FRASE.replace("Spegni subito!", "Spegni subito %s!" % cosa), "oggetto": "", "distrazione": id}
	return {}


func _process(dt: float) -> void:
	if _app.is_empty() or not _regia or not Gioco.sono_server():
		return
	_tempo -= dt
	if _tempo > 0.0:
		return
	_tempo = CONTROLLO
	if _accesi.is_empty():
		return
	var raggio := raggio_adesso()
	if raggio <= 0.0:
		return
	var ora := Sim.tempo()
	for id: String in _accesi.keys():
		if not acceso(id):
			_accesi.erase(id)
			continue
		if _mandati.has(id) or ora < float(_attesa.get(id, 0.0)) or ora < float(_riprova.get(id, 0.0)):
			continue
		_riprova[id] = ora + RIPROVA
		_manda(id, raggio)


## La pattuglia più vicina a piedi che sente l'apparecchio (entro `raggio`) lascia il giro e va a spegnerlo.
func _manda(id: String, raggio: float) -> bool:
	var a: Dictionary = _app[id]
	var occupati := {}
	for k in _mandati:
		occupati[int(_mandati[k])] = true
	var migliore := {}
	var d_min := INF
	for r in Sim.ronde():
		if String(r.get("codice", "")) == "" or String(r["piano"]) != a["piano"] or not r.get("visibile", false) \
				or r.get("trattenuto", false) or String(r.get("cima", "")) != "" or not String(r.get("chiave", "")).begins_with("ronda:") \
				or not r.get("reagisce", false) or volte(int(r["id"])) >= Regole.DISTRAZIONE_MASSIMO_AGENTE or occupati.has(int(r["id"])):
			continue
		var da := Vector2(float(r["x"]), float(r["y"]))
		if da.distance_to(a["pos"]) > raggio:
			continue
		if Sim.impegno(str(r["id"])) != "":
			continue
		for metri in DAVANTI:
			var punto: Vector2 = a["pos"] + a["avanti"] * float(metri)
			var cam: Array = Sim.percorso(a["piano"], da.x, da.y, a["piano"], punto.x, punto.y, "agente")
			if cam.is_empty():
				continue
			var lung := _lunghezza(da, cam)
			if lung <= raggio and lung < d_min:
				d_min = lung
				migliore = {"id": int(r["id"]), "punto": punto}
			break
	if migliore.is_empty():
		return false
	var p: Vector2 = migliore["punto"]
	var verso := rad_to_deg((a["pos"] - p).angle())
	var cosa := "la radio" if a["tipo"] == "radio" else "la tv"
	var ok := Sim.ordina(int(migliore["id"]), [
		{"vai": [a["piano"], p.x, p.y, verso], "velocita": "ronda", "desc": "sente %s accesa fuori orario e va a spegnerla" % cosa},
		{"guarda": [a["pos"].x, a["pos"].y]},
		{"posa": "interagisci", "secondi": Regole.DISTRAZIONE_SECONDI_SPEGNERE, "desc": "spegne %s" % cosa},
		{"segnale": "spegni"},
		{"posa": "fermo", "secondi": 0.5, "desc": "riprende il giro"},
	], 3, ETICHETTA_ORDINE)
	if not ok:
		return false
	_mandati[id] = int(migliore["id"])
	_volte[int(migliore["id"])] = volte(int(migliore["id"])) + 1
	mandato_a_spegnere.emit(id, int(migliore["id"]))
	return true


static func _lunghezza(da: Vector2, cam: Array) -> float:
	var l := 0.0
	var prima := da
	for w in cam:
		var q := Vector2(float(w["x"]), float(w["y"]))
		l += prima.distance_to(q)
		prima = q
	return l


func _su_segnale(agente: int, etichetta: String, nome: String) -> void:
	if etichetta != ETICHETTA_ORDINE or nome != "spegni" or not Gioco.sono_server():
		return
	for id: String in _mandati.keys():
		if int(_mandati[id]) != agente:
			continue
		if acceso(id):
			accendi(id, false)
			Rete.annuncia(&"scena_fumetto", {"persona": agente, "testo": FUMETTO, "secondi": 3.0})
		_attesa[id] = Sim.tempo() + Regole.DISTRAZIONE_ATTESA_SECONDI
		spento_da_agente.emit(id, agente)


func _su_ordine_finito(agente: int, etichetta: String) -> void:
	if etichetta != ETICHETTA_ORDINE or not Gioco.sono_server():
		return
	for id: String in _mandati.keys():
		if int(_mandati[id]) == agente:
			_mandati.erase(id)
			_attesa[id] = maxf(float(_attesa.get(id, 0.0)), Sim.tempo() + Regole.DISTRAZIONE_ATTESA_SECONDI)


## Il rimprovero per l'apparecchio acceso: l'agente lo spegne.
func _su_rimproverato(personaggio: String, _agente: int, motivo: String) -> void:
	var id := String(_infrazioni.get(personaggio, ""))
	if id != "" and motivo.begins_with("Sei accanto a") and acceso(id):
		accendi(id, false)
	_infrazioni.erase(personaggio)


## I televisori accesi adesso: id → true/false.
func _tv_adesso() -> Dictionary:
	var out := {}
	for id in _app:
		if _app[id]["tipo"] == "tv":
			out[id] = acceso(id)
	return out


func _su_giorno(_g: int) -> void:
	if not Gioco.sono_server():
		return
	for id: String in _mandati.keys():
		Sim.annulla_ordine(int(_mandati[id]), ETICHETTA_ORDINE)
	_accesi.clear()
	_mandati.clear()
	_attesa.clear()
	_riprova.clear()
	_volte.clear()
	_infrazioni.clear()
	Rete.imposta_stato("distrazioni/radio", null)
	_tv_prima = _tv_adesso()


# =====================================================================================================================
# Stato, disegno e suoni (tutti)
# =====================================================================================================================

func _su_stato(chiave: String, _valore: Variant) -> void:
	if chiave == "distrazioni/radio" or chiave == "giornata/fase":
		for id in _app:
			if _app[id]["tipo"] == "radio":
				_disegna_radio(String(id))
	elif chiave == "scena/tv" and Gioco.sono_server():
		# un televisore acceso da un giocatore (Gioco.scena, «Accendi la tv»): chi l'ha acceso è il più vicino
		var adesso := _tv_adesso()
		for id: String in adesso:
			if adesso[id] == _tv_prima.get(id, false):
				continue
			if adesso[id]:
				var chi := _vicino(id)
				if chi != "":
					_accesi[id] = {"chi": chi, "t": Sim.tempo()}
			else:
				_accesi.erase(id)
		_tv_prima = adesso


func _vicino(id: String) -> String:
	var a: Dictionary = _app[id]
	var chi := ""
	var d_min := CHI_ACCENDE_METRI
	for p in Gioco.PERSONAGGI:
		var g := Gioco.giocatore(p)
		if g == null or g.piano() != a["piano"]:
			continue
		var d := g.pianta().distance_to(a["pos"])
		if d < d_min:
			d_min = d
			chi = p
	return chi


func _su_evento(nome: StringName, a: Dictionary) -> void:
	if nome != &"distrazione":
		return
	var app: Dictionary = _app.get(String(a.get("id", "")), {})
	if app.is_empty():
		return
	var dove := (app["nodo"] as Node3D).global_position
	if Gioco.suoni and Gioco.suoni.has_method("suona_mondo"):
		Gioco.suoni.suona_mondo("tv_accendi", dove, {"piano": String(app["piano"])})
	else:
		Suoni.suona("tv_accendi", dove, {"piano": String(app["piano"])})


## La spia e la musica della radio, secondo lo stato (la musica tace nella schermata della notte, come le macchine).
func _disegna_radio(id: String) -> void:
	var a: Dictionary = _app.get(id, {})
	if a.is_empty() or not is_instance_valid(a["nodo"]):
		return
	var si := acceso(id)
	var spia: Node3D = a["spia"]
	if spia and is_instance_valid(spia):
		spia.visible = si
	var notte: bool = Gioco.suoni != null and Gioco.suoni.has_method("zitto_tutto") and Gioco.suoni.zitto_tutto()
	if si and not notte:
		Suoni.avvia_ciclo("radio:" + id, "radio_musica", (a["nodo"] as Node3D).global_position + Vector3.UP * 0.08, {"piano": String(a["piano"])})
	else:
		Suoni.ferma_ciclo("radio:" + id, 0.3)
