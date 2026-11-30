extends Node
## Porte — chi apre che cosa (REGOLE.md, «Porte»). Le porte sono i nodi Porta di Edificio (127, partono chiuse; si
## aprono su tutti i computer con Rete.imposta_stato("porta/<id>", …)): qui ci sono i permessi, le chiavi, la corrente,
## le botole, la chiusura automatica, il fermaporta e le porte che si aprono davanti alle persone della simulazione.
## Vive in Partita/Regole su ogni computer e si iscrive come `Gioco.porte`.
##
## PERMESSI (res://dati/porte.json, «porte»: la tabella ricavata da src/gioco/porte/regole_porte.gd + «eccezioni»)
##   libera     si apre a mano (E) e si richiude da sola dopo Regole.PORTA_SI_RICHIUDE_DOPO s (non addosso a qualcuno)
##   chiusa     chiusa a chiave per i detenuti (si apre per chi è in `per`: lavori o personaggi)
##   elettrica  chiusa finché c'è corrente; al buio (o con imposta_corrente(false)) si apre a mano
##   chiave     si apre se si ha addosso un oggetto del tipo `chiave` (in mano o in tasca)
##   fissa      non si apre;   bloccata   chiusa finché la via non chiama sblocca(id) (le botole)
##   in più: orario [da, a] (fuori orario è chiusa: le celle), da_sotto (si apre solo da sotto), in_due (servono due
##   giocatori che tengono premuto), npc: false (non si apre davanti alle persone della simulazione).
## Con un oggetto con l'etichetta "fermaporta" posato sotto (oggetti.posa_su_porta) la porta resta aperta finché non lo
## si toglie. Le persone della simulazione (agenti e personale dappertutto, i detenuti solo dalle porte libere) aprono
## le porte davanti a sé su ogni computer, senza passare dalla rete: lo stato condiviso non cambia.
##
## INTERFACCIA (tutti)
##   func voce(id) -> Dictionary          la riga della tabella (tipo, stanze, motivo, per, chiave, orario…)
##   func tipo(id) -> String              il tipo adesso (tiene conto di sblocca/blocca)
##   func aperta(id) -> bool              nello stato condiviso
##   func puo_aprire(personaggio, id) -> bool        func motivo(personaggio, id) -> String  ("" se può)
##   func corrente() -> bool              (false anche con Rete.stato "buio")
##   func sbloccata(id) -> bool           func tenuta(id) -> bool        func fermaporta(id) -> String (id oggetto o "")
##   func porta(id) -> Porta              func aperta_qui(id) -> bool (come si vede su questo computer)
## Solo server:
##   func apri(id, secondi := Regole.PORTA_SI_RICHIUDE_DOPO, chi := "")   (secondi <= 0: resta aperta)
##   func chiudi(id) -> bool              (no se c'è il fermaporta o è tenuta aperta)
##   func tieni_aperta(id, si := true)    la regia la tiene aperta (il tecnico in centrale), poi la lascia richiudere
##   func imposta_corrente(si)            func sblocca(id)      func blocca(id)
##   func ripristina()                    (lo fa da sé a ogni Gioco.giorno_iniziato: tutte chiuse, corrente, niente
##                                         sblocchi; restano aperte quelle con il fermaporta della mattina)
##   signal aperta_da(id, personaggio)    signal richiusa(id)
## STATO: "porta/<id>" (Edificio), "porte" { corrente: bool, sbloccate: [id], bloccate: [id], tenute: [id] }.
## Interagibili: "porta:<id>" (E apri/chiudi, F blocca con il fermaporta / prendi il fermaporta).

signal aperta_da(id: String, personaggio: String)
signal richiusa(id: String)

const FILE := "res://dati/porte.json"
const RegolePorte := preload("res://src/gioco/porte/regole_porte.gd")
const RAGGIO_PERSONE := 1.5      # metri: una persona della simulazione così vicina al vano apre la porta
const VANO := 0.5                # metri: chi sta così vicino all'asse del vano «ci sta dentro»
const NOMI := {"d": "Porta", "bd": "Porta a sbarre", "g": "Cancello", "r": "Serranda", "botola": "Botola",
	"sportello": "Sportello dello scivolo"}

var tabella: Dictionary = {}
var _eccezioni: Dictionary = {}
var _per_piano: Dictionary = {}    # piano → [Porta] (quelle che le persone aprono)
var _npc: Dictionary = {}          # id → fino a quando (secondi): aperte su questo computer per una persona della simulazione
var _chiusure: Dictionary = {}     # (server) id → ms in cui richiuderla
var _attesa := 0.0
var _attesa_server := 0.0
var _piante: Dictionary = {}
var _routine: Dictionary = {}


func _ready() -> void:
	Gioco.iscrivi("porte", self)
	var f := FileAccess.open(FILE, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	if d is Dictionary:
		tabella = d.get("porte", {})
		_eccezioni = d.get("eccezioni", {})
	_piante = Mondo.piante
	_routine = Mondo.routine
	var e := Gioco.edificio()
	if e:
		for id in e.porte():
			var p: Porta = e.porte()[id]
			if not tabella.has(id):
				tabella[id] = RegolePorte.voce_porta(p, _piante, _routine, _eccezioni)
			if tabella[id].get("npc", true) != false and tabella[id].get("tipo") != "fissa":
				if not _per_piano.has(p.piano):
					_per_piano[p.piano] = []
				_per_piano[p.piano].append(p)
	Rete.stato_cambiato.connect(_su_stato)
	Gioco.giorno_iniziato.connect(func(_g: int) -> void: ripristina())
	_collega.call_deferred()


func _collega() -> void:
	if Gioco.oggetti:
		Gioco.oggetti.spostato.connect(_su_oggetto)
		if Gioco.sono_server():
			for id in Gioco.oggetti.ids():
				var p: Dictionary = Gioco.oggetti.posto(id)
				if p.get("a") == "porta" and Gioco.oggetti.ha_etichetta(id, "fermaporta"):
					apri(String(p["porta"]), 0.0)
	if Gioco.interazioni and Gioco.edificio():
		for id in Gioco.edificio().porte():
			_registra(id)


# =====================================================================================================================
# Lettura
# =====================================================================================================================

func porta(id: String) -> Porta:
	return Gioco.edificio().porta(id) if Gioco.edificio() else null


func voce(id: String) -> Dictionary:
	return tabella.get(id, {})


func _stato() -> Dictionary:
	var v: Variant = Rete.leggi_stato("porte", {})
	return v if v is Dictionary else {}


func tipo(id: String) -> String:
	var s := _stato()
	if id in s.get("bloccate", []):
		return "bloccata"
	var t := String(voce(id).get("tipo", "libera"))
	if id in s.get("sbloccate", []) and t != "libera":
		return "libera"
	return t


func sbloccata(id: String) -> bool:
	return id in _stato().get("sbloccate", [])


func tenuta(id: String) -> bool:
	return id in _stato().get("tenute", [])


func corrente() -> bool:
	return bool(_stato().get("corrente", true)) and not bool(Rete.leggi_stato("buio", false))


func aperta(id: String) -> bool:
	var v: Variant = Rete.leggi_stato("porta/" + id, false)
	if v is Dictionary:
		return bool(v.get("aperta", false))
	return bool(v) if v != null else false


## Com'è su questo computer (anche aperta per una persona della simulazione che passa).
func aperta_qui(id: String) -> bool:
	var p := porta(id)
	return p != null and p.aperta


func fermaporta(id: String) -> String:
	if Gioco.oggetti == null:
		return ""
	var x: String = Gioco.oggetti.su_porta(id)
	return x if x != "" and Gioco.oggetti.ha_etichetta(x, "fermaporta") else ""


func puo_aprire(personaggio: String, id: String) -> bool:
	return motivo(personaggio, id) == ""


## "" se il personaggio può aprire (o chiudere) la porta adesso, altrimenti il perché.
func motivo(personaggio: String, id: String) -> String:
	var p := porta(id)
	if p == null:
		return "Non c'è."
	var v := voce(id)
	var per := _per(personaggio, v)
	var m := ""
	match tipo(id):
		"fissa":
			m = "Non si apre."
		"bloccata":
			m = "È bloccata."
		"chiusa":
			m = "" if per else "Chiusa a chiave."
		"elettrica":
			m = "" if per or not corrente() else "È elettrica: la comandano gli agenti."
		"chiave":
			var chiave := String(v.get("chiave", ""))
			var ce: bool = Gioco.oggetti != null and Gioco.oggetti.ha(personaggio, chiave) != ""
			if not (ce or per):
				m = "Chiusa a chiave (si apre con %s)." % (Gioco.oggetti.con_articolo(chiave) if Gioco.oggetti else chiave)
		_:
			if v.has("orario") and not per and not _in_orario(v["orario"]):
				m = "Chiusa fino alle %s." % v["orario"][0]
	if m == "" and v.get("da_sotto", false):
		var g := Gioco.giocatore(personaggio)
		if g == null or g.global_position.y > p.global_position.y - 0.4:
			m = "Si apre solo da sotto."
	return m


func _per(personaggio: String, v: Dictionary) -> bool:
	var per: Array = v.get("per", [])
	return personaggio in per or String(Regole.LAVORO.get(personaggio, "")) in per


func _in_orario(o: Array) -> bool:
	var m := fmod(Sim.minuto(), 1440.0)
	return m >= _minuti(String(o[0])) and m < _minuti(String(o[1]))


static func _minuti(hhmm: String) -> float:
	var p := hhmm.split(":")
	return float(p[0]) * 60.0 + (float(p[1]) if p.size() > 1 else 0.0)


# =====================================================================================================================
# Server
# =====================================================================================================================

func apri(id: String, secondi: float = Regole.PORTA_SI_RICHIUDE_DOPO, chi: String = "") -> void:
	if not Gioco.sono_server() or porta(id) == null:
		return
	Rete.imposta_stato("porta/" + id, true)
	if secondi > 0.0 and fermaporta(id) == "" and not tenuta(id):
		_chiusure[id] = Time.get_ticks_msec() + int(secondi * 1000.0)
	else:
		_chiusure.erase(id)
	aperta_da.emit(id, chi)


func chiudi(id: String) -> bool:
	if not Gioco.sono_server() or porta(id) == null:
		return false
	if fermaporta(id) != "" or tenuta(id):
		return false
	_chiusure.erase(id)
	if aperta(id):
		Rete.imposta_stato("porta/" + id, false)
		richiusa.emit(id)
	return true


func tieni_aperta(id: String, si: bool = true) -> void:
	if not Gioco.sono_server():
		return
	_cambia_lista("tenute", id, si)
	if si:
		apri(id, 0.0)
	elif fermaporta(id) == "":
		_chiusure[id] = Time.get_ticks_msec() + int(Regole.PORTA_SI_RICHIUDE_DOPO * 1000.0)


func imposta_corrente(si: bool) -> void:
	if not Gioco.sono_server():
		return
	var s := _stato()
	s["corrente"] = si
	Rete.imposta_stato("porte", s)


func sblocca(id: String) -> void:
	_cambia_lista("bloccate", id, false)
	_cambia_lista("sbloccate", id, true)


func blocca(id: String) -> void:
	_cambia_lista("sbloccate", id, false)
	_cambia_lista("bloccate", id, true)


func _cambia_lista(lista: String, id: String, si: bool) -> void:
	if not Gioco.sono_server():
		return
	var s := _stato()
	var l: Array = s.get(lista, [])
	if si and not id in l:
		l.append(id)
	elif not si:
		l.erase(id)
	s[lista] = l
	Rete.imposta_stato("porte", s)


func ripristina() -> void:
	if not Gioco.sono_server():
		return
	_chiusure.clear()
	for k in Rete.stato.keys():
		if String(k).begins_with("porta/"):
			Rete.imposta_stato(k, false)       # non null: Edificio non sa che farsene di una chiave tolta
	Rete.imposta_stato("porte", null)
	if Gioco.oggetti:
		for id in Gioco.oggetti.ids():
			var p: Dictionary = Gioco.oggetti.posto(id)
			if p.get("a") == "porta" and Gioco.oggetti.ha_etichetta(id, "fermaporta"):
				apri(String(p["porta"]), 0.0)


## Un oggetto posato sotto una porta (o tolto): il fermaporta la tiene aperta; tolto, la porta si richiude.
func _su_oggetto(id: String, prima: Dictionary, dopo: Dictionary) -> void:
	if not Gioco.sono_server() or not Gioco.oggetti.ha_etichetta(id, "fermaporta"):
		return
	if dopo.get("a") == "porta":
		apri(String(dopo["porta"]), 0.0)
	if prima.get("a") == "porta" and (dopo.get("a") != "porta" or dopo.get("porta") != prima.get("porta")):
		var pid := String(prima["porta"])
		if fermaporta(pid) == "" and not tenuta(pid):
			_chiusure[pid] = Time.get_ticks_msec() + 800


## C'è qualcuno (giocatore o persona della simulazione) nel vano della porta?
func _qualcuno_nel_vano(id: String) -> bool:
	var p := porta(id)
	if p == null:
		return false
	var botola := p.tipo == "botola"
	var asse := _asse(p) * maxf(p.larghezza * 0.5 - 0.3, 0.0)
	var c := Vector2(p.global_position.x, p.global_position.z)
	for g in Gioco.giocatori():
		var dy := g.global_position.y - p.global_position.y
		if (botola and absf(dy) > 2.2) or (not botola and absf(dy) > 1.2):
			continue
		var q := Vector2(g.global_position.x, g.global_position.z)
		if _distanza_vano(q, c, Vector2(asse.x, asse.z)) < (0.55 if botola else VANO):
			return true
	if not botola:
		for pe in Sim.persone:
			if pe.get("visibile", false) and pe.get("piano", "") == p.piano:
				if _distanza_vano(Vector2(float(pe["x"]), float(pe["y"])), c, Vector2(asse.x, asse.z)) < VANO:
					return true
	return false


static func _distanza_vano(q: Vector2, c: Vector2, mezzo_asse: Vector2) -> float:
	return q.distance_to(Geometry2D.get_closest_point_to_segment(q, c - mezzo_asse, c + mezzo_asse))


func _asse(p: Porta) -> Vector3:
	var parti := p.id.split(":")
	if parti.size() == 2 and parti[1].is_valid_int():
		var ap: Array = Mondo.pianta(parti[0]).get("aperture", [])
		var i := int(parti[1])
		if i < ap.size():
			return Vector3(1, 0, 0) if ap[i].get("ax") == "h" else Vector3(0, 0, 1)
	return Vector3(1, 0, 0)


func _process(dt: float) -> void:
	if Gioco.sono_server() and not _chiusure.is_empty():
		_attesa_server -= dt
		if _attesa_server <= 0.0:
			_attesa_server = 0.2
			var ora := Time.get_ticks_msec()
			for id in _chiusure.keys():
				if ora < int(_chiusure[id]):
					continue
				if fermaporta(id) != "" or tenuta(id):
					_chiusure.erase(id)
				elif _qualcuno_nel_vano(id):
					_chiusure[id] = ora + 500
				else:
					_chiusure.erase(id)
					if aperta(id):
						Rete.imposta_stato("porta/" + id, false)
						richiusa.emit(id)
	_attesa -= dt
	if _attesa <= 0.0:
		_attesa = 0.12
		_persone()


# =====================================================================================================================
# Le persone della simulazione aprono le porte davanti a sé (su ogni computer, senza rete)
# =====================================================================================================================

## Una porta si apre davanti a chi CAMMINA verso di lei (entro RAGGIO_PERSONE) o a chi sta proprio nel vano; chi sta
## fermo lì vicino (l'agente seduto nel box, il portiere al banco) non la tiene aperta. Dopo l'ultimo passaggio resta
## aperta ancora RITARDO_PERSONE secondi, così non sbatte se la persona esita.
const NEL_VANO := 0.55
const RITARDO_PERSONE := 0.8

func _persone() -> void:
	var vicine := {}
	var ora := Time.get_ticks_msec() / 1000.0
	for pe in Sim.persone:
		if not pe.get("visibile", false):
			continue
		var fermo := int(pe.get("andatura", 0)) == 0
		var raggio := NEL_VANO if fermo else RAGGIO_PERSONE
		var lista: Array = _per_piano.get(String(pe.get("piano", "")), [])
		var q := Vector2(float(pe["x"]), float(pe["y"]))
		for p: Porta in lista:
			if vicine.has(p.id):
				continue
			var mezzo := maxf(p.larghezza * 0.5 - 0.3, 0.0)
			var d2 := q.distance_squared_to(p.centro)
			if d2 > (raggio + mezzo) * (raggio + mezzo):
				continue
			var a := _asse(p)
			if mezzo > 0.0 and _distanza_vano(q, p.centro, Vector2(a.x, a.z) * mezzo) > raggio:
				continue
			elif mezzo <= 0.0 and d2 > raggio * raggio:
				continue
			if _apre_per(pe, p.id):
				vicine[p.id] = true
	for id in vicine:
		var nuova := not _npc.has(id)
		_npc[id] = ora + RITARDO_PERSONE
		if nuova:
			_applica(id)
	for id in _npc.keys():
		if not vicine.has(id) and ora >= float(_npc[id]):
			_npc.erase(id)
			_applica(id)


func _apre_per(pe: Dictionary, id: String) -> bool:
	var t := tipo(id)
	if t == "fissa" or t == "bloccata":
		return false
	if String(pe.get("tipo", "")) == "detenuto":
		var v := voce(id)
		return t == "libera" and (not v.has("orario") or _in_orario(v["orario"]))
	return true


func _applica(id: String) -> void:
	var p := porta(id)
	if p:
		p.aperta = aperta(id) or _npc.has(id)


func _su_stato(chiave: String, _valore: Variant) -> void:
	if chiave.begins_with("porta/"):
		var id := chiave.substr(6)
		if _npc.has(id):
			_applica(id)       # Edificio l'ha appena messa come dice lo stato: resta aperta per chi passa


# =====================================================================================================================
# Interagibili
# =====================================================================================================================

func _registra(id: String) -> void:
	var p := porta(id)
	var v := voce(id)
	var apri_testo := "Apri " + _con_articolo(p.tipo)
	Gioco.interazioni.aggiungi("porta:" + id, {
		"porta": id,
		# una grata fissa non ha niente da offrire (chi ci vuole parlare attraverso aggiunge il suo interagibile)
		"visibile": func() -> bool: return tipo(id) != "fissa",
		"nome": func(chi: String) -> String: return _nome(id, chi),
		"raggio": 1.5 if p.tipo == "botola" else Regole.DISTANZA_INTERAZIONE,
		"azioni": [
			{
				"testo": func() -> String: return ("Chiudi " + _con_articolo(p.tipo)) if aperta(id) else apri_testo,
				"se": func(chi: String) -> bool: return _puo_e(chi, id),
				"no": func(chi: String) -> String: return _no_e(chi, id),
				"fai": func(chi: String) -> void: _fai_e(chi, id),
				"in_due": bool(v.get("in_due", false)),
				"durata": 1.5 if v.get("in_due", false) else 0.0,
				"anim": "lavora_in_piedi" if v.get("in_due", false) else "interagisci",
			},
			{
				"testo": func(chi: String) -> String: return _testo_f(chi, id),
				"fai": func(chi: String) -> void: _fai_f(chi, id),
				"anim": "raccogli",
			},
		],
	})


static func _con_articolo(tipo_porta: String) -> String:
	match tipo_porta:
		"g":
			return "il cancello"
		"botola":
			return "la botola"
		"sportello":
			return "lo sportello"
		"r":
			return "la serranda"
	return "la porta"


func _nome(id: String, chi: String) -> String:
	var p := porta(id)
	var base := String(NOMI.get(p.tipo, "Porta"))
	var lati: Array = voce(id).get("stanze", [])
	var g := Gioco.giocatore(chi)
	var qui := ""
	if g:
		qui = String(Mondo.stanza(p.piano, g.global_position.x, g.global_position.z).get("id", ""))
	for s in lati:
		if s != "" and s != qui:
			for st in Mondo.pianta(p.piano).get("stanze", []):
				if st["id"] == s:
					return "%s · %s" % [base, st["nome"]]
	return base


func _puo_e(chi: String, id: String) -> bool:
	return _no_e(chi, id) == ""


func _no_e(chi: String, id: String) -> String:
	if aperta(id):
		if fermaporta(id) != "":
			return "La tiene aperta %s." % Gioco.oggetti.con_articolo(fermaporta(id))
		if tenuta(id):
			return "Non si chiude adesso."
		return ""
	return motivo(chi, id)


func _fai_e(chi: String, id: String) -> void:
	if aperta(id):
		chiudi(id)
	elif motivo(chi, id) == "":
		# le botole restano aperte (ci si deve calare); il resto si richiude da sé
		apri(id, 0.0 if porta(id).tipo == "botola" else Regole.PORTA_SI_RICHIUDE_DOPO, chi)


func _testo_f(chi: String, id: String) -> String:
	if Gioco.oggetti == null:
		return ""
	var f := fermaporta(id)
	if f != "":
		return "Prendi " + Gioco.oggetti.con_articolo(f)
	if not aperta(id):
		return ""
	for x in [Gioco.oggetti.in_mano(chi)] + Gioco.oggetti.di(chi)["tasche"]:
		if x != "" and Gioco.oggetti.ha_etichetta(x, "fermaporta"):
			return "Blocca con " + Gioco.oggetti.con_articolo(x)
	return ""


func _fai_f(chi: String, id: String) -> void:
	var f := fermaporta(id)
	var motivo_ := ""
	if f != "":
		motivo_ = Gioco.oggetti.prendi(chi, f)
	elif aperta(id):
		motivo_ = Gioco.oggetti.posa_su_porta(chi, id)
	if motivo_ != "":
		Gioco.messaggio(motivo_, chi, "avviso")
