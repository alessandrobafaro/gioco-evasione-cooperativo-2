extends Node3D
## Popolazione — i corpi di detenuti, agenti, civili e visitatori, su ogni computer (server e client).
##
## Un Personaggio (res://scene/personaggio.tscn) per ogni persona dell'anagrafe di Sim; quelli non visibili restano
## nascosti. Le posizioni arrivano a scatti (un passo della simulazione ogni 0,1 s sul server, un'istantanea circa
## ogni 0,1 s sui client): qui si tiene una breve storia per persona e si mostra il passato recente, con un piccolo
## ritardo, interpolando fra i due campioni che lo circondano. Così il movimento è continuo anche se la simulazione
## resta indietro per un momento (l'orologio di Popolazione rallenta e poi recupera, senza salti).
## Sulle scale la persona sale lungo Edificio.percorso_collegamento(id, da, a) se nel mondo c'è un nodo Edificio,
## altrimenti cambia quota in linea retta fra i due pianerottoli.
## Ogni corpo ha lo strato di resa del piano dove sta (Visibilita.CONTENUTO), con quello che ha in mano: la telecamera
## di questo computer non disegna chi sta su un piano che da lì non si vede. Il corpo resta visibile per tutto il resto
## (visible, posizione, animazione): la simulazione e le regole non cambiano.

const Visibilita := preload("res://src/edificio/visibilita.gd")
const RITARDO_SERVER := 0.15
const RITARDO_CLIENT := 0.25
const STORIA := 30            # campioni per persona (3 s a 10 al secondo)

var _scena: PackedScene
var _corpi := {}             # id → Personaggio
var _storia := {}            # id → Array di campioni
var _orologio := -1.0        # tempo di simulazione mostrato
var _tasso := 1.0            # secondi di simulazione per secondo reale (stimato)
var _ultimo_t := -1.0
var _ultimo_reale := 0.0
var _edificio: Node = null
var solo_piano := ""          # se non è vuoto mostra solo chi sta su quel piano (vista dall'alto, debug)
var _sim: Node
var _mondo: Node
var _attesa_strati := 0.0


func _ready() -> void:
	_scena = load("res://scene/personaggio.tscn")
	_sim = get_node("/root/Sim")
	_mondo = get_node("/root/Mondo")
	_sim.aggiornato.connect(_su_aggiornato)
	_sim.anagrafe_cambiata.connect(_ricostruisci)
	_ricostruisci()
	_su_aggiornato()


func _edificio_nodo() -> Node:
	if _edificio == null and get_parent():
		_edificio = get_parent().get_node_or_null("Edificio")
	return _edificio


## Crea i corpi che mancano e toglie quelli di chi non c'è più.
func _ricostruisci() -> void:
	var visti := {}
	for p in _sim.persone:
		var id: int = p["id"]
		visti[id] = true
		if _corpi.has(id):
			continue
		var c: Node3D = _scena.instantiate()
		c.name = str(p.get("codice", id))
		add_child(c)
		if c.has_method("imposta_aspetto"):
			c.imposta_aspetto(p.get("aspetto", ""))
		c.visible = false
		_corpi[id] = c
		_storia[id] = []
	for id in _corpi.keys():
		if not visti.has(id):
			_corpi[id].queue_free()
			_corpi.erase(id)
			_storia.erase(id)


func _su_aggiornato() -> void:
	var t: float = _sim.tempo()
	var ora := Time.get_ticks_msec() / 1000.0
	if _ultimo_t >= 0.0 and t > _ultimo_t and ora > _ultimo_reale:
		var tasso := (t - _ultimo_t) / (ora - _ultimo_reale)
		_tasso = clampf(lerpf(_tasso, tasso, 0.2), 0.05, 100.0)
	if t != _ultimo_t:
		_ultimo_t = t
		_ultimo_reale = ora
	for p in _sim.persone:
		var s: Array = _storia.get(p["id"], [])
		if not _storia.has(p["id"]):
			continue
		if not s.is_empty() and s[s.size() - 1][0] >= t:
			s[s.size() - 1] = _campione(t, p)
		else:
			s.append(_campione(t, p))
			if s.size() > STORIA:
				s.pop_front()


static func _campione(t: float, p: Dictionary) -> Array:
	return [t, p["piano"], p["x"], p["y"], p["dir"], p["andatura"], p["posa"], p["visibile"], p.get("collegamento", ""), p.get("progresso", 0.0), p.get("piano_da", ""), p.get("piano_a", "")]


## Mette subito tutti all'ultimo stato (dopo un salto di tempo, o per le fotografie).
func salta() -> void:
	_orologio = _ultimo_t
	_disegna(_orologio)


func _process(delta: float) -> void:
	if _ultimo_t < 0.0:
		return
	var ritardo := RITARDO_SERVER if _sim._sono_server() else RITARDO_CLIENT
	var meta := _ultimo_t - ritardo * _tasso
	if _orologio < 0.0 or absf(meta - _orologio) > 3.0 * maxf(1.0, _tasso):
		_orologio = meta
	else:
		# avanza al ritmo della simulazione; se resta indietro o va avanti si corregge piano piano, senza salti
		_orologio += delta * _tasso
		_orologio += (meta - _orologio) * minf(1.0, delta * 1.5)
		_orologio = minf(_orologio, _ultimo_t)
	_disegna(_orologio)
	_process_strati(delta)


func _disegna(t: float) -> void:
	for id in _corpi:
		var c: Node3D = _corpi[id]
		var s: Array = _storia[id]
		if s.is_empty():
			c.visible = false
			continue
		var i := s.size() - 1
		while i > 0 and s[i][0] > t:
			i -= 1
		var a: Array = s[i]
		var b: Array = s[mini(i + 1, s.size() - 1)]
		var u := 0.0
		if b[0] > a[0]:
			u = clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0)
		var vis: bool = a[7] if u < 0.5 else b[7]
		if solo_piano != "" and (a[1] if u < 0.5 else b[1]) != solo_piano and a[8] == "":
			vis = false
		c.visible = vis
		if not vis:
			continue
		c.position = _posizione(a, b, u)
		_strato(c, false)
		var dir: float = lerp_angle(deg_to_rad(a[4]), deg_to_rad(b[4]), u)
		c.rotation.y = _mondo.rot_y(rad_to_deg(dir))
		var posa: String = a[6] if u < 0.5 else b[6]
		var andatura: int = a[5] if u < 0.5 else b[5]
		if c.has_method("imposta_animazione") and (c.get("animazione") != posa):
			c.imposta_animazione(posa, 1.0 if andatura < 2 else 1.3)


func _posizione(a: Array, b: Array, u: float) -> Vector3:
	# sulle scale: la salita lungo il collegamento
	if a[8] != "" or b[8] != "":
		var s: Array = a if a[8] != "" else b
		var prog: float = s[9]
		if a[8] != "" and b[8] == a[8]:
			prog = lerpf(a[9], b[9], u)
		elif a[8] != "" and b[8] == "":
			prog = lerpf(a[9], 1.0, u)
		elif a[8] == "":
			prog = lerpf(0.0, b[9], u)
		return _su_scala(s[8], s[10], s[11], prog)
	if a[1] != b[1]:
		return _mondo.a_mondo(b[1] if u >= 0.5 else a[1], b[2] if u >= 0.5 else a[2], b[3] if u >= 0.5 else a[3])
	return _mondo.a_mondo(a[1], lerpf(a[2], b[2], u), lerpf(a[3], b[3], u))


func _su_scala(id: String, da: String, a: String, prog: float) -> Vector3:
	var e := _edificio_nodo()
	if e and e.has_method("percorso_collegamento"):
		var linea: PackedVector3Array = e.percorso_collegamento(id, da, a)
		if linea.size() >= 2:
			var tot := 0.0
			for k in range(1, linea.size()):
				tot += linea[k].distance_to(linea[k - 1])
			var resta := tot * prog
			for k in range(1, linea.size()):
				var l := linea[k].distance_to(linea[k - 1])
				if resta <= l and l > 0.0:
					return linea[k - 1].lerp(linea[k], resta / l)
				resta -= l
			return linea[linea.size() - 1]
	var p0 := Vector3.ZERO
	var p1 := Vector3.ZERO
	for l in _mondo.piante.get("collegamenti", []):
		if l["id"] == id:
			var q0: Array = l["piani"].get(da, [0, 0])
			var q1: Array = l["piani"].get(a, q0)
			p0 = _mondo.a_mondo(da, q0[0], q0[1])
			p1 = _mondo.a_mondo(a, q1[0], q1[1])
	return p0.lerp(p1, prog)


## Lo strato di resa del piano dove sta il corpo (dai piedi). Se il piano non cambia non fa niente, tranne una volta
## al secondo per corpo (`sempre`), per prendere anche quello che gli è stato messo in mano nel frattempo.
func _strato(c: Node3D, sempre: bool) -> void:
	var piano := Visibilita.piano_di(c.position.y + 0.35)
	var strato: int = Visibilita.CONTENUTO[piano]
	if sempre or int(c.get_meta("strato", 0)) != strato:
		Visibilita.etichetta(c, strato)


func _process_strati(delta: float) -> void:
	_attesa_strati -= delta
	if _attesa_strati > 0.0:
		return
	_attesa_strati = 1.0
	for id in _corpi:
		var c: Node3D = _corpi[id]
		if c.visible:
			_strato(c, true)


## Il corpo di una persona (o null), per chi vuole attaccarci qualcosa.
func corpo(id: int) -> Node3D:
	return _corpi.get(id)
