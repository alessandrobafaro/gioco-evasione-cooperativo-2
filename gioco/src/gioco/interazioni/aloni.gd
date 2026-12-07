extends MultiMeshInstance3D
## Gli aloni (figlio di Gioco.interazioni su ogni computer; lavora dove controllo un personaggio): a colpo d'occhio, le
## cose della stanza in cui sono con cui si può fare qualcosa adesso. Solo disegno, solo su questo computer.
##
## Un rettangolo arrotondato per terra attorno a ognuna (alone.gdshader): sotto la cosa, alla quota più bassa delle sue
## mesh (l'attrezzo sul banco ha l'alone sul banco), largo quanto lei più MARGINE. Fermo e tenue; più tenue ancora
## (DEBOLE) per gli arredi d'uso e le porte, che sono tanti (le priorità basse di Gioco.scena: Puntatore.PRIORITA_DEBOLE);
## quello della cosa a tiro (E agisce su di lei) è arancio, più forte, e pulsa piano. Le persone della simulazione con
## cui si può parlare hanno un alone sotto i piedi (un quadrato arrotondato di PERSONA metri), se il velo le lascia
## vedere (chi è nascosto non ha niente).
##
## QUALI. Le voci di Gioco.interazioni.voci() della MIA stanza (velo.stanza_mia, o la stanza sotto i piedi se il velo è
## spento) e del mio piano, che adesso hanno azioni (azioni_voce); senza velo e senza stanza, quelle entro RAGGIO metri.
## I rettangoli sono quelli dei veli di quella stanza, che arrivano alla faccia dei muri: conta il centro della cosa
## (della scatola delle sue mesh), con MARGINE_STANZA di tolleranza (l'armadietto dall'altra parte del muro ne resta
## fuori); le porte, che stanno nel muro, con MARGINE_PORTE. Mai quelle delle stanze velate. Niente aloni per gli altri
## giocatori (si vedono sempre, con il nome). Si rifà ogni OGNI secondi (e subito se cambia la cosa a tiro); le persone
## si spostano a ogni fotogramma.
##
## COSTO. Un MultiMesh solo (una chiamata di disegno), trasparente, non illuminato, senza ombre; il buffer si riscrive
## quando cambia qualcosa. Le condizioni (azioni_voce) sono la parte cara del conto (nell'officina gli attrezzi del
## pannello): restano in memoria (_ha); una più vecchia di FRESCA si ricontrolla, al più CONTROLLI per giro, una più
## vecchia di SCADUTA (o mai vista: entrando in una stanza) sempre. Se la cosa a tiro cambia azioni (l'ho appena usata)
## si ricontrolla tutto; se cambia la cosa a tiro, quella di prima e quella nuova. Quello che fanno gli altri si vede al
## più dopo un secondo o due.
##
## INTERFACCIA
##   quanti() -> int              (prove) quanti aloni ci sono adesso
##   aloni() -> Array             (prove) [{ id, a_tiro: bool, debole: bool, centro: Vector3, misura: Vector2 }]
##   aggiorna_subito()            (prove, foto) rifà tutto adesso

const SHADER := preload("res://src/gioco/interazioni/alone.gdshader")
const OGNI := 0.25                # s fra un conto e l'altro
const MARGINE := 0.14             # m attorno alla cosa
const MISURA_MIN := 0.45          # m: il lato più corto di un alone
const MISURA_PUNTO := 0.5         # m: l'alone di una voce senza modello
const PERSONA := 0.75             # m: il diametro dell'alone di una persona
const FORZA := 0.75               # l'opacità della linea
const DEBOLE := 0.4               # quella degli arredi d'uso e delle porte
const A_TIRO := 1.0
const SOLLEVA := 0.02             # m sopra il piano su cui poggia (niente z-fighting)
const MARGINE_STANZA := 0.08      # m oltre la faccia dei muri della stanza (il centro di una cosa appesa)
const MARGINE_PORTE := 0.45       # m: le porte stanno nel muro (il mezzo muro più grosso è 0,35)
const RAGGIO := 6.0               # m: senza stanza (niente velo, fuori da ogni stanza, il cunicolo)
const SOTTO := 0.7                # m sotto il pavimento del mio piano e…
const SOPRA := 3.0                # …sopra: le voci del mio piano
const FLOAT_ISTANZA := 16         # 12 della trasformazione + 4 di INSTANCE_CUSTOM
const FRESCA := 1000              # ms: una condizione in memoria da meno di così vale
const SCADUTA := 5000             # ms: da più di così non vale più
const CONTROLLI := 10             # condizioni fra FRESCA e SCADUTA ricontrollate per giro

var _attesa := 0.0
var _fissi: Array = []            # [{ id, a_tiro, debole, centro, misura }] le cose (si rifanno ogni OGNI)
var _persone: Array = []          # [[Node3D corpo, a_tiro, id]]
var _a_tiro_prima := ""
var _azioni_prima := 0            # (hash delle azioni della cosa a tiro)
var _ha: Dictionary = {}          # id della voce (la base per i posti) → [ha azioni, Time.get_ticks_msec()]
var _sporco := false              # il buffer va riscritto
var _capienza := 0
var _materiale: ShaderMaterial


func _ready() -> void:
	process_priority = 102            # dopo Gioco.interazioni e il puntatore
	_materiale = ShaderMaterial.new()
	_materiale.shader = SHADER
	_materiale.render_priority = 5        # sotto il velo delle stanze (VeloStanze.PRIORITA)
	material_override = _materiale
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	multimesh = mm
	top_level = true
	global_transform = Transform3D.IDENTITY
	visible = false


func quanti() -> int:
	return (_fissi.size() + _persone.size()) if visible else 0


func aloni() -> Array:
	if not visible:
		return []
	var out := _fissi.duplicate()
	for p: Array in _persone:
		if is_instance_valid(p[0]) and (p[0] as Node3D).is_inside_tree():
			out.append({"id": p[2], "a_tiro": p[1], "debole": false, "centro": (p[0] as Node3D).global_position,
				"misura": Vector2(PERSONA, PERSONA)})
	return out


func aggiorna_subito() -> void:
	_ha.clear()
	_attesa = 0.0
	_process(0.0)


func _process(dt: float) -> void:
	var ia: Node = get_parent()
	var chi := Gioco.mio()
	var g := Gioco.giocatore(chi)
	if ia == null or g == null or not g.is_inside_tree() or not ia.has_method("voci"):
		if visible:
			visible = false
			_fissi.clear()
			_persone.clear()
		return
	var at: Dictionary = ia.a_tiro()
	var a_tiro := String(at.get("id", ""))
	var azioni := (at.get("azioni", []) as Array).hash()
	_attesa -= dt
	if _attesa <= 0.0 or a_tiro != _a_tiro_prima or azioni != _azioni_prima:
		if a_tiro != _a_tiro_prima:
			_ha.erase(_a_tiro_prima)
			_ha.erase(a_tiro)
		elif azioni != _azioni_prima:
			_ha.clear()                      # la cosa a tiro ha cambiato azioni: è cambiato qualcosa, si guarda tutto
		_attesa = OGNI
		_a_tiro_prima = a_tiro
		_azioni_prima = azioni
		_rifai(ia, g, chi)
		_sporco = true
	if _sporco or not _persone.is_empty():
		_sporco = false
		_scrivi()


## Quali cose e quali persone hanno l'alone adesso.
func _rifai(ia: Node, g: Giocatore, chi: String) -> void:
	_fissi.clear()
	_persone.clear()
	var pos := g.global_position
	var piano := g.piano()
	var pavimento := float(Mondo.QUOTA.get(piano, 0.0))
	var stanza := _stanza(piano, pos)
	var rig := TelecameraGiocatore.di()
	var taglio := rig.quota_taglio() if rig and rig.bersaglio == g else INF
	var puntatore: Node = ia.get_node_or_null("Puntatore")
	var visti: Dictionary = {}             # le condizioni già guardate in questo giro (i posti di un «tutti»: le stesse)
	var ora := Time.get_ticks_msec()
	var controlli := 0
	if _ha.size() > 512:                   # (le voci che non ci sono più: via quelle scadute)
		for k: String in _ha.keys():
			if ora - int(_ha[k][1]) >= SCADUTA:
				_ha.erase(k)
	var per_nodo: Dictionary = {}          # instance id del nodo → indice in _fissi (i quattro sgabelli di un tavolo
										   # sono un nodo solo: un alone solo)
	for v: Dictionary in ia.voci():
		if String(v["giocatore"]) != "":
			continue
		var n: Variant = v["nodo"]
		var nodo: Node3D = n as Node3D if is_instance_valid(n) and n is Node3D else null
		if nodo and not nodo.is_inside_tree():
			continue                         # (un oggetto tolto dalla scena: in mano o in tasca a qualcuno)
		if nodo and per_nodo.has(nodo.get_instance_id()):
			if ia.e_a_tiro(v):
				_fissi[per_nodo[nodo.get_instance_id()]]["a_tiro"] = true
			continue
		var rif: Vector3 = nodo.global_position if nodo else v["punto"]
		if rif.y < pavimento - SOTTO or rif.y > pavimento + SOPRA or not _dentro(stanza, rif, pos, MARGINE_PORTE):
			continue                         # (prima una prova larga, che costa poco; quella giusta dopo, con la scatola)
		var k := String(v["base"]) if v.get("posto", false) else String(v["id"])
		var ha: bool
		if visti.has(k):
			ha = visti[k]
		else:
			var c: Array = _ha.get(k, [])
			var eta := ora - int(c[1]) if not c.is_empty() else SCADUTA
			if eta >= SCADUTA or (eta >= FRESCA and controlli < CONTROLLI):
				if eta < SCADUTA:
					controlli += 1
				ha = not (ia.azioni_voce(v, chi) as Array).is_empty()
				_ha[k] = [ha, ora]
			else:
				ha = bool(c[0])
			visti[k] = ha
		if not ha:
			continue
		var b := _scatola(nodo, puntatore) if nodo else AABB()
		var dove := b.get_center() if b.size != Vector3.ZERO else rif
		if v["porta"] == null and not _dentro(stanza, dove, pos, MARGINE_STANZA):
			continue
		var centro: Vector3
		var misura: Vector2
		if b.size == Vector3.ZERO:
			if nodo and not nodo.is_visible_in_tree():
				continue                     # il modello c'è ma non si vede (un oggetto dentro un contenitore)
			var q: Vector3 = v["punto"] if v["punto"] != Vector3.INF else rif
			centro = Vector3(q.x, maxf(pavimento, minf(q.y, pavimento + 0.1)), q.z)
			misura = Vector2(MISURA_PUNTO, MISURA_PUNTO)
		else:
			centro = Vector3(b.get_center().x, maxf(b.position.y, pavimento - SOTTO), b.get_center().z)
			misura = Vector2(maxf(b.size.x + MARGINE * 2.0, MISURA_MIN), maxf(b.size.z + MARGINE * 2.0, MISURA_MIN))
		if centro.y > taglio:
			continue                         # tutta sopra il taglio: non si vede
		if nodo:
			per_nodo[nodo.get_instance_id()] = _fissi.size()
		_fissi.append({"id": String(v.get("chiave", v["id"])), "a_tiro": ia.e_a_tiro(v), "debole": bool(v["debole"]),
			"centro": centro + Vector3.UP * SOLLEVA, "misura": misura})
	_rifai_persone(ia, chi, piano, pavimento, stanza, pos)


## Le persone della simulazione nella mia stanza con cui si può fare qualcosa (e che il velo lascia vedere).
func _rifai_persone(ia: Node, chi: String, piano: String, pavimento: float, stanza: Array, pos: Vector3) -> void:
	var partita := Gioco.partita()
	var pop: Node = partita.get_node_or_null("Popolazione") if partita else null
	if pop == null or not pop.has_method("corpo") or not ia.has_method("voce_persona"):
		return
	var velo: Node = Gioco.get("velo")
	if velo != null and not bool(velo.get("attivo")):
		velo = null
	var a_tiro: Dictionary = ia.a_tiro()
	for pe: Dictionary in Sim.persone:
		if not pe.get("visibile", false) or String(pe.get("piano", "")) != piano:
			continue
		var c: Node3D = pop.call("corpo", int(pe.get("id", -1))) as Node3D
		if c == null or not c.is_visible_in_tree() or absf(c.global_position.y - pavimento) > SOPRA:
			continue
		if not _dentro(stanza, c.global_position, pos, MARGINE_STANZA) or (velo and not velo.si_vede(pe)):
			continue
		var v: Dictionary = ia.voce_persona(pe, chi)
		if v.is_empty():
			continue
		_persone.append([c, String(v["id"]) == String(a_tiro.get("id", "")), String(v["id"])])


## I rettangoli della stanza in cui sono, [] se non ce n'è una (allora conta RAGGIO).
func _stanza(piano: String, pos: Vector3) -> Array:
	var velo: Node = Gioco.get("velo")
	if velo == null or not velo.has_method("stanza_in") or not velo.has_method("pezzi_velo"):
		return []
	var chiave := ""
	if bool(velo.get("attivo")) and velo.has_method("stanza_mia"):
		chiave = String(velo.stanza_mia())
	if chiave == "":
		chiave = String(velo.stanza_in(piano, pos.x, pos.z))
	if chiave == "" or chiave == "cunicolo":
		return []
	var out := []
	for pz: Array in velo.pezzi_velo(piano):
		if String(pz[0]) == chiave:
			out.append(pz[1])
	return out


static func _dentro(stanza: Array, p: Vector3, pos: Vector3, margine: float) -> bool:
	if stanza.is_empty():
		return Vector2(p.x - pos.x, p.z - pos.z).length() < RAGGIO
	var q := Vector2(p.x, p.z)
	for r: Rect2 in stanza:
		if r.grow(margine).has_point(q):
			return true
	return false


## La scatola (nel mondo) delle mesh che si vedono del nodo; vuota se nessuna.
func _scatola(nodo: Node3D, puntatore: Node) -> AABB:
	var tot := AABB()
	var prima := true
	var mesh: Array = puntatore.mesh_di(nodo) if puntatore else []
	for m: Array in mesh:
		var mi: MeshInstance3D = m[0]
		if not is_instance_valid(mi) or not mi.is_visible_in_tree():
			continue
		var b: AABB = mi.global_transform * (m[1] as AABB)
		tot = b if prima else tot.merge(b)
		prima = false
	return tot


## Scrive il buffer del MultiMesh (le persone si muovono: a ogni fotogramma).
func _scrivi() -> void:
	var n := _fissi.size() + _persone.size()
	if n == 0:
		visible = false
		return
	var mm := multimesh
	if n > _capienza:
		_capienza = maxi(64, nextpow2(n))
		mm.instance_count = _capienza
	var buf := PackedFloat32Array()
	buf.resize(_capienza * FLOAT_ISTANZA)
	var i := 0
	for f: Dictionary in _fissi:
		var forza := A_TIRO if f["a_tiro"] else (DEBOLE if f["debole"] else FORZA)
		_metti(buf, i, f["centro"], f["misura"], forza, f["a_tiro"])
		i += 1
	for p: Array in _persone:
		if not is_instance_valid(p[0]) or not (p[0] as Node3D).is_inside_tree():
			continue
		_metti(buf, i, (p[0] as Node3D).global_position + Vector3.UP * SOLLEVA, Vector2(PERSONA, PERSONA),
			A_TIRO if p[1] else FORZA, p[1])
		i += 1
	mm.buffer = buf
	mm.visible_instance_count = i
	visible = i > 0


static func nextpow2(n: int) -> int:
	var p := 1
	while p < n:
		p <<= 1
	return p


static func _metti(buf: PackedFloat32Array, i: int, c: Vector3, m: Vector2, forza: float, a_tiro: bool) -> void:
	var o := i * FLOAT_ISTANZA
	# la trasformazione (3 righe di 4: base scalata e origine), poi INSTANCE_CUSTOM
	buf[o] = m.x
	buf[o + 1] = 0.0
	buf[o + 2] = 0.0
	buf[o + 3] = c.x
	buf[o + 4] = 0.0
	buf[o + 5] = 1.0
	buf[o + 6] = 0.0
	buf[o + 7] = c.y
	buf[o + 8] = 0.0
	buf[o + 9] = 0.0
	buf[o + 10] = m.y
	buf[o + 11] = c.z
	buf[o + 12] = forza
	buf[o + 13] = 1.0 if a_tiro else 0.0
	buf[o + 14] = m.x
	buf[o + 15] = m.y
