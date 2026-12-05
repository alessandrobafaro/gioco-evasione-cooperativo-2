extends Node
## Ambiente — i suoni che durano (figlio di Gioco.suoni). Vedi dati/suoni.json → «ambiente», «scena».
##
## MACCHINE (cicli bassi, solo da vicino): ogni arredo di arredi.json con un nodo elencato in «macchine», le ventole e
## gli estrattori dei soffitti (Edificio/Ventole), le tv accese (Gioco.scena.tv_accesa), il generatore acceso
## (via1/generatore), il motore del montacarichi in moto. Ogni AGGIORNA secondi si scelgono le sorgenti accese entro la
## loro distanza dall'ascoltatore, al massimo «massimo», le più vicine: quelle hanno un ciclo, le altre no. Al buio
## (stato «buio») quelle elettriche tacciono: le macchine si fermano con le luci. I cicli seguono lo stato, quindi chi
## entra a partita iniziata le sente subito come sono (non è un evento: niente scoppio).
## CASUALI: ogni tanto (secondi a caso in «ogni») una persona vicina in una delle pose fa un suono: le posate di chi
## mangia, gli attrezzi di chi lavora in officina, le pentole in cucina, le voci di chi chiacchiera.
## ALLARME: il ciclo della sirena finché lo stato «allarme» non è vuoto.
## CAMPANELLA: a ogni cambio di fascia della giornata (routine.json, «fasce»: sveglia, colazione, aria, conta…), letta
## dall'orologio della simulazione (Sim.minuto, uguale su tutti i computer); due volte per la conta.

const Voci := preload("res://src/suoni/voci.gd")
const AGGIORNA := 0.3

var dati: Dictionary = {}
var sorgenti: Array[Dictionary] = []   # { chiave, evento, pos, piano, elettrico, persona?, spenta_con?, tv?, generatore? }
var _attesa := 0.0
var _casuali: Array = []               # secondi che mancano per ogni regola di «casuali»
var _minuto := -1.0
var _fasce: Array = []                 # [minuto d'inizio, id, tipo]
var _montacarichi: Node = null
var _pop: Node = null


func _ready() -> void:
	dati = Suoni.sezione("ambiente")
	for r in dati.get("casuali", []):
		_casuali.append(randf_range(float(r["ogni"][0]), float(r["ogni"][1])))
	for f in Mondo.routine.get("fasce", []):
		var da := String(f.get("da", ""))
		if da.contains(":"):
			_fasce.append([int(da.get_slice(":", 0)) * 60 + int(da.get_slice(":", 1)), String(f.get("id", "")), String(f.get("tipo", ""))])
	Rete.stato_cambiato.connect(_su_stato)
	_prepara.call_deferred()
	if _allarme_acceso():
		Suoni.avvia_ciclo("allarme", "allarme")


func _prepara() -> void:
	sorgenti.clear()
	var voci_arredi: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dati/arredi.json"))
	var per_nodo := {}
	for m: Dictionary in dati.get("macchine", []):
		per_nodo[String(m["nodo"])] = m
	var tv := String(Suoni.sezione("scena").get("tv", ""))
	var gen: Dictionary = dati.get("generatore", {})
	if voci_arredi is Array:
		for v in voci_arredi:
			var nodo := String(v.get("nodo", ""))
			var piano := String(v.get("piano", "pt"))
			var pos := Mondo.a_mondo(piano, float(v.get("x", 0.0)), float(v.get("y", 0.0)), 1.0)
			if per_nodo.has(nodo):
				var m: Dictionary = per_nodo[nodo]
				var s := {"chiave": "amb:" + String(v["id"]), "evento": String(m["evento"]), "pos": pos, "piano": piano,
					"elettrico": bool(m.get("elettrico", false))}
				if m.has("persona"):
					s["persona"] = m["persona"]
				if m.has("spenta_con"):
					s["spenta_con"] = String(m["spenta_con"])
				sorgenti.append(s)
			if nodo == tv and tv != "":
				sorgenti.append({"chiave": "tv:" + String(v["id"]), "evento": "tv_brusio", "pos": pos, "piano": piano, "elettrico": true, "tv": String(v["id"])})
			if String(v.get("id", "")) == String(gen.get("arredo", "")):
				sorgenti.append({"chiave": "generatore", "evento": String(gen.get("evento", "generatore")), "pos": pos, "piano": piano, "elettrico": false, "generatore": true})
	var e := Gioco.edificio()
	var vent: Node = e.get_node_or_null("Ventole") if e else null
	var vd: Dictionary = dati.get("ventole", {})
	if vent and not vd.is_empty():
		var i := 0
		for parte in vent.get("parti"):
			var n: Node3D = parte[0]
			if is_instance_valid(n):
				var pos := n.global_position
				sorgenti.append({"chiave": "vent:%d" % i, "evento": String(vd.get("evento", "ventola")), "pos": pos,
					"piano": Mondo.piano_di(pos.y - 2.5), "elettrico": bool(vd.get("elettrico", true))})
				i += 1
	if e and e.has_method("montacarichi"):
		_montacarichi = e.montacarichi()
		if _montacarichi and _montacarichi.has_signal("arrivato"):
			_montacarichi.arrivato.connect(_su_arrivato)


func _process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_attesa -= dt
	if _attesa <= 0.0:
		_attesa = AGGIORNA
		_aggiorna_cicli()
		if Sim.has_method("minuto"):
			campanella_al_minuto(fmod(Sim.minuto(), 1440.0))
	_aggiorna_casuali(dt)
	Suoni.conta_costo(Time.get_ticks_usec() - t0)


## Le sorgenti accese più vicine hanno un ciclo; le altre no (vedi in cima).
func _aggiorna_cicli() -> void:
	var sp: Node = get_parent()
	var spento: bool = sp != null and sp.has_method("zitto_tutto") and sp.zitto_tutto()
	if Suoni.ascolto == Vector3.INF or spento:
		Suoni.ferma_cicli("amb:")
		Suoni.ferma_cicli("tv:")
		Suoni.ferma_cicli("vent:")
		Suoni.ferma_ciclo("generatore")
		Suoni.ferma_ciclo("montacarichi")
		return
	var buio := _vero(Rete.leggi_stato("buio", null))
	var a := Suoni.ascolto
	var scelte := []
	for s in sorgenti:
		var ev: Dictionary = Suoni.eventi.get(s["evento"], {})
		var dist := float(ev.get("distanza", 8.0)) + 1.0
		var d := a.distance_to(s["pos"])
		if d > dist or not _accesa(s, buio):
			continue
		scelte.append([d, s])
	scelte.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var tenere := {}
	for i in mini(int(dati.get("massimo", 8)), scelte.size()):
		var s: Dictionary = scelte[i][1]
		tenere[s["chiave"]] = true
		Suoni.avvia_ciclo(s["chiave"], s["evento"], s["pos"], {"piano": s["piano"]})
	for k in Suoni.cicli():
		var ks := String(k)
		if (ks.begins_with("amb:") or ks.begins_with("tv:") or ks.begins_with("vent:") or ks == "generatore") and not tenere.has(ks):
			Suoni.ferma_ciclo(ks, 0.6)
	# il montacarichi
	var mc := _montacarichi
	if mc and is_instance_valid(mc) and bool(mc.get("in_moto")):
		var piatt: Node3D = mc.get("piattaforma")
		var pos: Vector3 = piatt.global_position if piatt else (mc as Node3D).global_position
		Suoni.avvia_ciclo("montacarichi", String(dati.get("montacarichi", {}).get("motore", "montacarichi_motore")), pos)
	else:
		Suoni.ferma_ciclo("montacarichi", 0.4)


func _accesa(s: Dictionary, buio: bool) -> bool:
	if s.get("elettrico", false) and buio:
		return false
	if s.has("spenta_con") and _vero(Rete.leggi_stato(String(s["spenta_con"]), null)):
		return false
	if s.has("tv"):
		return Gioco.scena != null and Gioco.scena.has_method("tv_accesa") and Gioco.scena.tv_accesa(String(s["tv"]))
	if s.has("generatore"):
		return _vero(Rete.leggi_stato("via1/generatore", null))
	if s.has("persona"):
		return _persona_vicina(s["pos"], s["piano"], s["persona"])
	return true


## Un valore dello stato «acceso»: non null, non false, non "" (l'allarme è il suo motivo, via1/acqua un nome…).
static func _vero(v: Variant) -> bool:
	if v == null:
		return false
	if v is bool:
		return v
	if v is String or v is StringName:
		return String(v) != ""
	return true


func _persona_vicina(pos: Vector3, piano: String, cond: Dictionary) -> bool:
	var metri := float(cond.get("metri", 1.5))
	var pose: Array = cond.get("pose", [])
	for pe in Sim.persone:
		if not pe.get("visibile", false) or String(pe.get("piano", "")) != piano or not String(pe.get("posa", "")) in pose:
			continue
		if Vector2(float(pe["x"]), float(pe["y"])).distance_to(Vector2(pos.x, pos.z)) <= metri:
			return true
	return false


func _su_arrivato(_piano: String) -> void:
	var mc := _montacarichi
	if mc == null or not is_instance_valid(mc):
		return
	var piatt: Node3D = mc.get("piattaforma")
	var pos: Vector3 = piatt.global_position if piatt else (mc as Node3D).global_position
	get_parent().suona_mondo(String(dati.get("montacarichi", {}).get("arrivo", "montacarichi_arrivo")), pos + Vector3.UP * 2.0)


# ---------------------------------------------------------------------------------------------------- casuali

func _aggiorna_casuali(dt: float) -> void:
	var regole: Array = dati.get("casuali", [])
	if regole.is_empty() or Suoni.ascolto == Vector3.INF:
		return
	for i in regole.size():
		_casuali[i] -= dt
		if _casuali[i] > 0.0:
			continue
		var r: Dictionary = regole[i]
		_casuali[i] = randf_range(float(r["ogni"][0]), float(r["ogni"][1]))
		var pe := _qualcuno(r)
		if pe.is_empty():
			continue
		var c := corpo(int(pe["id"]))
		var pos: Vector3 = c.global_position if c else Mondo.a_mondo(String(pe["piano"]), float(pe["x"]), float(pe["y"]))
		if r.get("voce", false):
			get_parent().chiacchiera(pe, pos + Vector3.UP * 1.5)
		else:
			get_parent().suona_mondo(String(r["evento"]), pos + Vector3.UP * 0.9, {"piano": String(pe["piano"])})


## Una persona a caso, visibile, entro i metri della regola dall'ascoltatore, in una delle sue pose (e stanze).
func _qualcuno(r: Dictionary) -> Dictionary:
	var a := Suoni.ascolto
	var metri := float(r.get("metri", 10.0))
	var pose: Array = r.get("pose", [])
	var stanze: Array = r.get("stanze", [])
	var buone := []
	for pe in Sim.persone:
		if not pe.get("visibile", false) or not String(pe.get("posa", "")) in pose:
			continue
		var piano := String(pe.get("piano", "pt"))
		var pos := Vector3(float(pe["x"]), float(Mondo.QUOTA.get(piano, 0.0)) + 1.6, float(pe["y"]))
		if pos.distance_to(a) > metri:
			continue
		if not stanze.is_empty() and not Suoni.stanza_di(piano, Vector2(pos.x, pos.z)) in stanze:
			continue
		buone.append(pe)
	return buone[randi() % buone.size()] if not buone.is_empty() else {}


## Il corpo di una persona della simulazione (Popolazione), o null.
func corpo(id: int) -> Node3D:
	if _pop == null or not is_instance_valid(_pop):
		var p := Gioco.partita()
		_pop = p.get_node_or_null("Popolazione") if p else null
	return _pop.call("corpo", id) as Node3D if _pop else null


# ---------------------------------------------------------------------------------------------------- allarme e campanella

func _allarme_acceso() -> bool:
	return _vero(Rete.leggi_stato("allarme", null))


func _su_stato(chiave: String, _valore: Variant) -> void:
	if chiave == "allarme":
		if _allarme_acceso():
			if not Suoni.ciclo_attivo("allarme"):
				Suoni.suona("allarme_inizio")
			Suoni.avvia_ciclo("allarme", "allarme")
		else:
			Suoni.ferma_ciclo("allarme", 1.0)


## La campanella a ogni inizio di fascia (vedi in cima), con l'orologio della simulazione al minuto m (0–1440). Il
## primo minuto letto fa da riferimento; un salto indietro (giorno nuovo) o troppo lungo in avanti non suona.
func campanella_al_minuto(m: float) -> void:
	if m < 0.0:
		return
	var prima := _minuto
	_minuto = m
	if prima < 0.0 or m < prima or m - prima > 20.0:
		return
	var sp: Node = get_parent()
	if sp and sp.has_method("zitto") and sp.zitto():
		return
	# più fasce possono cominciare allo stesso minuto: una campanella sola, doppia se una è la conta
	var suona := false
	var conta := false
	for f in _fasce:
		var inizio := float(f[0])
		if prima < inizio and m >= inizio:
			suona = true
			conta = conta or String(f[2]) == "conta"
	if suona:
		Suoni.suona("campanella")
		if conta:
			get_tree().create_timer(2.8, false).timeout.connect(func() -> void: Suoni.suona("campanella"))
