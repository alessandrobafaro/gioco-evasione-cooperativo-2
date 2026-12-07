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
## [velo] Chi sta in una stanza in cui il mio personaggio non è (src/edificio/velo_stanze.gd, var velo) ha lo strato 0:
## nessuna telecamera lo disegna, e con lui quello che ha in mano, l'ombra e il fumetto.
## Chi siede o è sdraiato sta sul suo appoggio: la simulazione dà solo il punto a terra, qui si alza il corpo fino
## al sedile o al materasso che c'è lì (Arredi.quota_appoggio; Personaggio.alzata_per tiene conto della statura,
## Mondo.SCALA_PERSONE). Dei due letti di una cella (routine.json, «letti», due punti nello stesso letto a castello)
## quello più vicino ai piedi del letto è quello di sopra; sdraiati, i due stanno alla stessa altezza del letto, quella
## del punto più vicino al cuscino (così la testa è sul cuscino e i piedi non escono). Lo spostamento cambia piano
## piano, come la posa.
## Chi lavora in piedi dove c'è uno sgabello alto (i banchi dell'officina: in pianta gli sgabelli stanno proprio nei
## posti di lavoro) ci lavora seduto sopra («scrivi_seduto»): in piedi lo sgabello gli passerebbe attraverso.
## Quello che le persone hanno in mano o davanti (vassoi, casse, mocio…: oggetto e oggetto_stato di Sim.persone) lo
## mette VistaInMano (vista_in_mano.gd), che può anche cambiare la posa (chi mangia, chi passa il mocio); le scorte che
## si vedono in mensa e in cucina le mette VistaScorte (vista_scorte.gd), un figlio di questo nodo.

const Visibilita := preload("res://src/edificio/visibilita.gd")
const VistaInMano := preload("res://src/sim/vista_in_mano.gd")
const VistaScorte := preload("res://src/sim/vista_scorte.gd")
const RITARDO_SERVER := 0.15
const RITARDO_CLIENT := 0.25
const STORIA := 30            # campioni per persona (3 s a 10 al secondo)
## Dove si cerca l'appoggio (metri sopra il pavimento, scendendo): un sedile fra SEDILE_DA e SEDILE_A (più in alto è
## un tavolo o un bancone, non ci si siede), un materasso fra LETTO_DA e LETTO_A (sotto le doghe del letto di sopra) o,
## per il letto di sopra, da LETTO_SOPRA_DA. Sono misure vere per la scala delle altezze degli arredi (K).
const K: float = preload("res://src/nucleo/mondo.gd").SCALA_ALTEZZE
const SEDILE_DA := 0.9 * K
const SEDILE_A := 0.2 * K
const SEDILE_MASSIMO := 0.8 * K
const SEDILE_SENZA := 0.45 * K   # seduto dove non c'è niente: un sedile di quaranticinque centimetri veri
const LETTO_DA := 1.2 * K
const LETTO_SOPRA_DA := 2.0 * K
const LETTO_A := 0.05
const RAPIDITA_ALZATA := 7.0  # 1/s: quanto in fretta il corpo va alla quota della posa nuova
const SGABELLO_ALTO := 0.55 * K  # un sedile da qui a SEDILE_MASSIMO sotto chi lavora in piedi: ci si siede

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
var _arredi: Node = null
var _alzate := {}             # id → [spostamento attuale, chiave della posa e del punto, spostamento voluto]
var _quote := {}              # "posa|piano|x|y" → quota dell'appoggio (o NAN), già cercata
var _letti := {}              # "piano|x|y" (cm) → { sopra: bool, punto: Vector2 dove sdraiarsi } (letti delle celle)
var in_mano: VistaInMano       # quello che hanno in mano (vista_in_mano.gd)
var scorte: Node3D             # le scorte che si vedono (vista_scorte.gd)
## [velo] Le stanze in cui non si è (src/edificio/velo_stanze.gd, si aggancia da sé): se c'è, velo.si_vede_corpo(id,
## posizione) dice se il corpo si disegna su questo computer; chi non si vede va sullo strato di resa 0 (nessuna
## telecamera lo disegna) con quello che ha in mano. visible non cambia.
var velo: Object = null


func _ready() -> void:
	_scena = load("res://scene/personaggio.tscn")
	_sim = get_node("/root/Sim")
	_mondo = get_node("/root/Mondo")
	_sim.aggiornato.connect(_su_aggiornato)
	_sim.anagrafe_cambiata.connect(_ricostruisci)
	in_mano = VistaInMano.new(self)
	scorte = VistaScorte.new()
	scorte.prepara(_sim, _mondo, in_mano)
	add_child(scorte)
	Rete.respira()
	for c in _mondo.routine.get("celle", []):
		_aggiungi_letti(String(c["piano"]), c.get("letti", []))
	Rete.respira()
	_ricostruisci()
	Rete.respira()
	_su_aggiornato()
	Rete.respira()


func _edificio_nodo() -> Node:
	if _edificio == null and get_parent():
		_edificio = get_parent().get_node_or_null("Edificio")
	return _edificio


func _arredi_nodo() -> Node:
	if _arredi == null and get_parent():
		_arredi = get_parent().get_node_or_null("Arredi")
	return _arredi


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
			in_mano.togli(id, _corpi[id])
			_corpi[id].queue_free()
			_corpi.erase(id)
			_storia.erase(id)
			_alzate.erase(id)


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
	scorte.aggiorna()


static func _campione(t: float, p: Dictionary) -> Array:
	return [t, p["piano"], p["x"], p["y"], p["dir"], p["andatura"], p["posa"], p["visibile"], p.get("collegamento", ""), p.get("progresso", 0.0), p.get("piano_da", ""), p.get("piano_a", ""),
		p.get("oggetto", ""), p.get("oggetto_stato", 0)]


## Mette subito tutti all'ultimo stato (dopo un salto di tempo, o per le fotografie).
func salta() -> void:
	_orologio = _ultimo_t
	_disegna(_orologio, -1.0)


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
	_disegna(_orologio, delta)
	_process_strati(delta)


## Mette ogni corpo dove sta all'istante t; dt < 0: l'alzata della posa (sedile, materasso) arriva subito.
func _disegna(t: float, dt: float) -> void:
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
		var prima_vis := c.visible
		c.visible = vis
		if not vis:
			continue
		c.position = _posizione(a, b, u)
		_strato(c, false, id)
		var dir: float = lerp_angle(deg_to_rad(a[4]), deg_to_rad(b[4]), u)
		c.rotation.y = _mondo.rot_y(rad_to_deg(dir))
		var posa: String = a[6] if u < 0.5 else b[6]
		var andatura: int = a[5] if u < 0.5 else b[5]
		var piano: String = a[1] if u < 0.5 else b[1]
		var oggetto: String = a[12] if u < 0.5 else b[12]
		posa = in_mano.posa(oggetto, posa, andatura)
		if posa == "lavora_in_piedi":
			var q := _quota_appoggio("seduto", piano, c.position.x, c.position.z)
			if q >= SGABELLO_ALTO and q <= SEDILE_MASSIMO:
				posa = "scrivi_seduto"
		if c.has_method("imposta_animazione") and (c.get("animazione") != posa):
			c.imposta_animazione(posa, 1.0 if andatura < 2 else 1.3)
		c.position += _spostamento(id, c, posa, piano, dt if prima_vis else -1.0)
		in_mano.aggiorna(id, c, oggetto, int(a[13] if u < 0.5 else b[13]), piano, posa, andatura > 0, dt if prima_vis else -1.0)


## Di quanto è spostato il corpo `c` nella posa `posa`: in su fino al sedile o al materasso che c'è sotto di lui (e,
## nei letti delle celle, lungo il letto); niente per chi sta in piedi o a terra, o sulle scale. Si avvicina allo
## spostamento voluto con RAPIDITA_ALZATA; dt < 0: subito.
func _spostamento(id: int, c: Node3D, posa: String, piano: String, dt: float) -> Vector3:
	var voce: Array = _alzate.get(id, [Vector3.ZERO, "", Vector3.ZERO])
	var chiave := "%s|%s|%d|%d" % [posa, piano, roundi(c.position.x * 100.0), roundi(c.position.z * 100.0)]
	if chiave != voce[1]:
		voce[1] = chiave
		voce[2] = Vector3.ZERO
		if c.has_method("alzata_per") and (posa in Personaggio.POSE_SEDUTE or posa in Personaggio.POSE_SDRAIATE):
			var q := _quota_appoggio(posa, piano, c.position.x, c.position.z)
			if not is_nan(q):
				voce[2] = Vector3(0.0, float(c.call("alzata_per", posa, q)), 0.0)
			var letto: Dictionary = _letti.get(_chiave_punto(piano, c.position.x, c.position.z), {})
			if posa in Personaggio.POSE_SDRAIATE and not letto.is_empty():
				var dove: Vector2 = letto["punto"]
				voce[2] += Vector3(dove.x - c.position.x, 0.0, dove.y - c.position.z)
	if dt < 0.0:
		voce[0] = voce[2]
	else:
		voce[0] = (voce[0] as Vector3).lerp(voce[2], 1.0 - exp(-RAPIDITA_ALZATA * dt))
		if (voce[0] as Vector3).distance_to(voce[2]) < 0.002:
			voce[0] = voce[2]
	_alzate[id] = voce
	return voce[0]


## I due punti dei letti di una cella (della simulazione: [x, y, direzione]) sono nello stesso letto a castello: chi è
## più verso i piedi del letto (davanti a chi è sdraiato, nella sua direzione) va nel letto di sopra, e tutti e due si
## sdraiano all'altezza del letto dell'altro, quello più verso il cuscino.
func _aggiungi_letti(piano: String, letti: Array) -> void:
	if letti.size() < 2:
		for l in letti:
			_letti[_chiave_punto(piano, float(l[0]), float(l[1]))] = {"sopra": false, "punto": Vector2(float(l[0]), float(l[1]))}
		return
	var p0 := Vector2(float(letti[0][0]), float(letti[0][1]))
	var p1 := Vector2(float(letti[1][0]), float(letti[1][1]))
	var avanti := Vector2.from_angle(deg_to_rad(float(letti[0][2]) if letti[0].size() > 2 else 0.0))
	var cuscino := p0 if p0.dot(avanti) <= p1.dot(avanti) else p1
	for p: Vector2 in [p0, p1]:
		var lungo := avanti * (cuscino - p).dot(avanti)
		_letti[_chiave_punto(piano, p.x, p.y)] = {"sopra": p != cuscino, "punto": p + lungo}


## Il piano del sedile (pose sedute) o del materasso (pose sdraiate) nel punto, sopra il pavimento; NAN per le altre
## pose o dove non c'è un materasso. Seduti dove non c'è un sedile: SEDILE_SENZA, come facevano le pose da sempre.
func _quota_appoggio(posa: String, piano: String, x: float, y: float) -> float:
	var seduta: bool = posa in Personaggio.POSE_SEDUTE
	if not seduta and not posa in Personaggio.POSE_SDRAIATE:
		return NAN
	var chiave := "%s|%s" % ["s" if seduta else "l", _chiave_punto(piano, x, y)]
	if _quote.has(chiave):
		return _quote[chiave]
	var ar := _arredi_nodo()
	var q := NAN
	if seduta:
		q = ar.call("quota_appoggio", piano, x, y, SEDILE_DA, SEDILE_A) if ar and ar.has_method("quota_appoggio") else NAN
		if is_nan(q) or q > SEDILE_MASSIMO:
			q = SEDILE_SENZA
	elif ar and ar.has_method("quota_appoggio"):
		var letto: Dictionary = _letti.get(_chiave_punto(piano, x, y), {})
		var da := LETTO_SOPRA_DA if letto.get("sopra", false) else LETTO_DA
		var dove: Vector2 = letto.get("punto", Vector2(x, y))
		q = ar.call("quota_appoggio", piano, dove.x, dove.y, da, LETTO_A)
	_quote[chiave] = q
	return q


static func _chiave_punto(piano: String, x: float, y: float) -> String:
	return "%s|%d|%d" % [piano, roundi(x * 100.0), roundi(y * 100.0)]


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
## [velo] Chi su questo computer non si vede (velo.si_vede_corpo) ha lo strato 0.
func _strato(c: Node3D, sempre: bool, id: int = -1) -> void:
	var piano := Visibilita.piano_di(c.position.y + 0.35)
	var strato: int = Visibilita.CONTENUTO[piano]
	if velo != null and not velo.call("si_vede_corpo", id, c.position):
		strato = 0
	if sempre or not c.has_meta("strato") or int(c.get_meta("strato")) != strato:
		Visibilita.etichetta(c, strato)


func _process_strati(delta: float) -> void:
	_attesa_strati -= delta
	if _attesa_strati > 0.0:
		return
	_attesa_strati = 1.0
	for id in _corpi:
		var c: Node3D = _corpi[id]
		if c.visible:
			_strato(c, true, id)


## [velo] Rimette subito lo strato giusto a ogni corpo visibile (il velo è cambiato: acceso, spento, rifatto).
func rifai_strati() -> void:
	for id in _corpi:
		var c: Node3D = _corpi[id]
		if c.visible:
			_strato(c, false, id)


## Il corpo di una persona (o null), per chi vuole attaccarci qualcosa.
func corpo(id: int) -> Node3D:
	return _corpi.get(id)
