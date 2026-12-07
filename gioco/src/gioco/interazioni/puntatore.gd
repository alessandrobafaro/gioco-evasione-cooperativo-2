extends Node
## Il puntatore (figlio di Gioco.interazioni su ogni computer; lavora dove controllo un personaggio): che cosa c'è sotto
## la punta del cursore del mouse. È solo del computer di chi guarda: non manda niente in rete e non cambia le regole.
## Gioco.interazioni lo usa per l'etichetta accanto al cursore (sotto_cursore, la scrive il HUD), per la luce sulla
## cosa indicata (la seconda Evidenzia) e, se la cosa è a tiro, per scegliere su che cosa agisce E (scelta_voce).
##
## QUANDO CONTA. Il cursore si vede sempre in partita (nessuno lo cattura). Conta da quando lo si muove sopra la scena
## a quando si cammina con i tasti o con la levetta (le azioni muovi_*): chi gioca con la tastiera o il gamepad non
## vede niente di diverso. Non conta con un menu, una pagina o un riquadro aperti, fuori dalla finestra, sopra i
## pannelli del HUD (Gioco.interfaccia.copre) e sopra un controllo che si prende il mouse (gui_get_hovered_control).
##
## CHE COSA C'È SOTTO. La telecamera della vista è ortografica: il raggio del cursore (project_ray_origin/normal) è
## parallelo alla vista. Si guarda solo quello che si vede davvero:
##   - le voci del piano guardato (Gioco.interazioni.voci(): una per interagibile, una per ogni posto di quelli con
##     «tutti», come i sedili), scartando subito quelle lontane più di VICINO dalla retta del raggio;
##   - di ognuna, le scatole delle sue mesh (MeshInstance3D.get_aabb nel loro riferimento: niente fisica, niente
##     collisioni da tenere al passo) che la telecamera disegna (visibili e su uno strato della sua cull_mask: chi è
##     nascosto dal velo ha lo strato 0, le cose tutte sopra il taglio hanno ALTI, e non si prendono); per un
##     interagibile senza modello (un punto) un cubetto di INGOMBRO_PUNTO;
##   - le persone della simulazione con un interagibile (voce_persona) e i giocatori: una scatola come il corpo, in
##     piedi o steso (scatola_persona);
##     quelle che il velo nasconde (not velo.si_vede) non ci sono, nemmeno per l'etichetta;
##   - IL TAGLIO: edificio e arredi sopra Mondo.TAGLIO_ISOMETRICA non si disegnano, quindi una loro scatola conta solo
##     da dove il raggio scende sotto il taglio (la testa di un armadietto tagliato sì, la parte che non c'è no); le
##     persone e gli oggetti delle regole non si tagliano e contano tutti interi;
##   - vince la più vicina alla telecamera lungo il raggio (a pari punto la priorità più alta, come _cerca), purché un
##     muro (strato «vista» dell'edificio: muri pieni e porte chiuse, non sbarre né vetri) non la copra: il raggio della
##     fisica parte dalla quota del taglio (sopra, i muri non ci sono: non intercettano niente) e arriva alla cosa; se
##     parte già dentro un muro, il cursore è sulla testa del muro e quello che c'è dietro non si vede. Gli arredi
##     inerti non coprono (le loro scatole di collisione sono più grandi di quello che si vede, e a volte contengono
##     la cosa: l'attrezzo sul pannello).
## Le voci, le scatole e le condizioni costano poco: ogni OGNI secondi mentre la vista si muove, OGNI_FERMO a vista
## ferma, e subito quando il cursore si muove; solo le voci vicine alla retta e, di quelle, le condizioni (visibile,
## azioni) dalla più vicina finché una va bene.
##
## INTERFACCIA
##   conta() -> bool              il cursore conta (vedi sopra)
##   mostra() -> bool             si mostra la cosa sotto il cursore (luce ed etichetta): quando conta
##   voce() -> Dictionary         la voce sotto il cursore ({} se niente): quelle di Interazioni.voci() o voce_persona
##   schermo() -> Vector2         la punta del cursore (coordinate della finestra, come gli eventi)
##   cambiata() -> bool           è cambiata la cosa sotto il cursore dall'ultima volta che lo si è chiesto
##   punto_voce(v) -> Vector3     dove sta la voce (il centro della sua scatola)
##   mesh_di(nodo) -> Array       [[MeshInstance3D, AABB locale, intero]] del nodo (in memoria: lo usano anche gli aloni)
##   aggiorna(schermo)            (prove) mette la punta lì e rifà subito la scelta, come un movimento del mouse
##   dimentica()                  (prove, foto) il cursore non conta finché non si muove, come dopo un passo con i tasti

const OGNI := 1.0 / 30.0          # s fra una scelta e l'altra mentre la vista si muove (cammina, gira, zoom)
const OGNI_FERMO := 0.1           # e con il cursore e la vista fermi (si muovono solo le persone e le porte)
const VICINO := 2.6               # m: le voci più lontane di così dalla retta del cursore non si guardano
const INGOMBRO_PUNTO := 0.3       # m: mezzo lato del cubetto di una voce senza modello (un punto)
const PERSONA := Vector3(0.3, 1.55, 0.3)   # la scatola di una persona: mezza larghezza, altezza, mezza profondità
const STESA := Vector3(1.0, 0.7, 1.0)      # e di una persona stesa (sul letto, a terra): qualunque sia il verso
const POSE_STESE: Array[String] = ["sdraiato", "dorme", "a_terra", "portato"]
const SOTTO := 0.7                # m sotto il pavimento guardato e…
const SOPRA := 3.3                # …sopra: le voci del piano guardato
const ACCOSTO := 0.15             # m: un muro così vicino alla cosa non la copre (ci sta appoggiata o incassata)
const PARI := 0.03                # m lungo il raggio: due cose così vicine sono «allo stesso punto» (vince la priorità)
const CANDIDATI := 8              # quante cose al più si controllano (condizioni, muri) dalla più vicina
## Le cose con una priorità così bassa (gli arredi d'uso di Gioco.scena, PRIORITA_ARREDI) e le porte hanno l'alone più
## tenue (aloni.gd).
const PRIORITA_DEBOLE := -2.9
const MOVIMENTO: Array[String] = ["muovi_avanti", "muovi_indietro", "muovi_sinistra", "muovi_destra"]

var _conta := false
var _dentro := true
var _schermo := Vector2(-1, -1)
var _voce: Dictionary = {}
var _chiave := ""
var _cambiata := false
var _attesa := 0.0
var _mesh: Dictionary = {}        # instance id del nodo → [[MeshInstance3D, AABB, intero]]
var _vista_prima := Transform3D()  # la telecamera all'ultima scelta (ferma: si sceglie più di rado)
var _zoom_prima := 0.0


func _ready() -> void:
	process_priority = 101            # dopo la telecamera del giocatore (100): il raggio è quello del fotogramma
	var w := get_window()
	if w:
		w.mouse_exited.connect(func() -> void: _dentro = false)
		w.mouse_entered.connect(func() -> void: _dentro = true)
		w.focus_exited.connect(func() -> void: _conta = false)


func conta() -> bool:
	return _conta and _dentro and _attivo()


func mostra() -> bool:
	return conta()


func voce() -> Dictionary:
	return _voce if conta() else {}


func schermo() -> Vector2:
	return _schermo


func cambiata() -> bool:
	var c := _cambiata
	_cambiata = false
	return c


## (prove) La punta del cursore in `p`, come se il mouse si fosse mosso lì: la scelta si rifà subito.
func aggiorna(p: Vector2) -> void:
	_schermo = p
	_conta = true
	_dentro = true
	_imposta(_scegli() if _attivo() else {})


func dimentica() -> void:
	_conta = false
	_imposta({})


## (in _input: la punta si segue anche sopra i controlli che si prendono il mouse, la minimappa, la chat)
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_schermo = (e as InputEventMouseMotion).position
		_dentro = true
		_conta = true
		_attesa = 0.0


func _process(dt: float) -> void:
	for a in MOVIMENTO:
		if Input.is_action_pressed(a):
			_conta = false           # si cammina con i tasti: il cursore non conta finché non si muove
			break
	if not conta():
		if not _voce.is_empty():
			_imposta({})
		return
	_attesa -= dt
	if _attesa > 0.0:
		return
	var cam: Camera3D = TelecameraGiocatore.di().camera
	var ferma := cam.global_transform.is_equal_approx(_vista_prima) and is_equal_approx(cam.size, _zoom_prima)
	_vista_prima = cam.global_transform
	_zoom_prima = cam.size
	_attesa = OGNI_FERMO if ferma else OGNI
	_imposta(_scegli())


func _imposta(v: Dictionary) -> void:
	_voce = v
	var k := String(v.get("chiave", v.get("id", "")))
	if k != _chiave:
		_chiave = k
		_cambiata = true


## Si gioca e si guarda la scena: un personaggio mio con i comandi, niente menu, pagine o riquadri, la telecamera della
## vista.
func _attivo() -> bool:
	var g := Gioco.giocatore(Gioco.mio())
	if g == null or not g.is_inside_tree() or not g.comandi_attivi:
		return false
	var rig := TelecameraGiocatore.di()
	if rig == null or not rig.comandi_attivi or rig.bersaglio != g:
		return false
	var ia: Node = get_parent()
	if ia and ia.has_method("_modale") and ia.call("_modale"):
		return false
	var ui: Node = Gioco.interfaccia
	if ui and ui.has_method("copre") and ui.copre(_schermo):
		return false
	var sopra := get_viewport().gui_get_hovered_control()      # un controllo che si prende il mouse (non quelli del HUD)
	return sopra == null or not sopra.is_visible_in_tree()


# =====================================================================================================================
# La scelta
# =====================================================================================================================

func _scegli() -> Dictionary:
	var rig := TelecameraGiocatore.di()
	var cam: Camera3D = rig.camera if rig else null
	var ia: Node = get_parent()
	if cam == null or not cam.is_inside_tree() or ia == null or not ia.has_method("voci"):
		return {}
	var chi := Gioco.mio()
	var o := cam.project_ray_origin(_schermo)
	var d := cam.project_ray_normal(_schermo)
	if d.y > -0.05:
		return {}
	var pavimento := rig.quota_vista()
	var t_taglio := (o.y - rig.quota_taglio()) / -d.y
	var maschera := cam.cull_mask
	var candidati := []            # [t, priorita, voce | {}, persona | {}, scarto del posto dal raggio]
	for v: Dictionary in ia.voci():
		var gid := String(v["giocatore"])
		var rif: Vector3
		if gid != "":
			if gid == chi:
				continue             # io
			var gg := Gioco.giocatore(gid)
			if gg == null or not gg.is_inside_tree():
				continue
			rif = gg.global_position + Vector3.UP * 0.8
		else:
			var n: Variant = v["nodo"]
			if is_instance_valid(n) and n is Node3D:
				if not (n as Node3D).is_inside_tree():
					continue             # (un oggetto tolto dalla scena: in mano o in tasca a qualcuno)
				rif = (n as Node3D).global_position
			else:
				rif = v["punto"]
		if rif.y < pavimento - SOTTO or rif.y > pavimento + SOPRA or not _vicina(rif, o, d):
			continue
		var t := _colpo(v, o, d, t_taglio, maschera)
		if t < INF:
			# i posti di un interagibile con «tutti» con lo stesso nodo (gli sgabelli di un tavolo): vince il più vicino
			# al punto indicato
			var scarto := 0.0
			if v.get("posto", false):
				var w: Vector3 = v["punto"] - o
				scarto = (w - d * w.dot(d)).length()
			candidati.append([t, float(v["priorita"]), v, {}, scarto])
	_persone(candidati, o, d, pavimento)
	candidati.sort_custom(func(x: Array, y: Array) -> bool:
		if absf(float(x[0]) - float(y[0])) < PARI:
			if float(x[1]) != float(y[1]):
				return float(x[1]) > float(y[1])
			return float(x[4]) < float(y[4])
		return float(x[0]) < float(y[0]))
	var provati := 0
	for c: Array in candidati:
		if provati >= CANDIDATI:
			break
		provati += 1
		var v: Dictionary = c[2]
		if v.is_empty():
			v = ia.voce_persona(c[3], chi)        # la persona: l'interagibile che vale per lei, {} se nessuno
			if v.is_empty():
				continue
		elif ia.azioni_voce(v, chi).is_empty():
			continue
		if _coperta(o, d, t_taglio, float(c[0]), v):
			continue
		return v
	return {}


## Il punto `p` è entro VICINO metri dalla retta del raggio?
static func _vicina(p: Vector3, o: Vector3, d: Vector3) -> bool:
	var w := p - o
	return (w - d * w.dot(d)).length_squared() < VICINO * VICINO


## Le persone della simulazione sotto il raggio (quelle che si vedono): candidati senza voce, la si cerca dopo.
func _persone(candidati: Array, o: Vector3, d: Vector3, pavimento: float) -> void:
	var partita := Gioco.partita()
	var pop: Node = partita.get_node_or_null("Popolazione") if partita else null
	if pop == null or not pop.has_method("corpo"):
		return
	var velo: Node = Gioco.get("velo")
	if velo != null and not bool(velo.get("attivo")):
		velo = null
	for pe: Dictionary in Sim.persone:
		if not pe.get("visibile", false):
			continue
		var c: Node3D = pop.call("corpo", int(pe.get("id", -1))) as Node3D
		if c == null or not c.is_visible_in_tree():
			continue
		var p := c.global_position
		if p.y < pavimento - SOTTO or p.y > pavimento + SOPRA or not _vicina(p + Vector3.UP * 0.8, o, d):
			continue
		# chi è nascosto dal velo delle stanze in cui non si è non c'è: né luce né nome
		if velo and not velo.si_vede(pe):
			continue
		var t := _scatola(o, d, scatola_persona(p, String(pe.get("posa", ""))))
		if t.x <= t.y:
			candidati.append([t.x, 0.0, {}, pe, 0.0])


## La scatola di una persona (o di un giocatore) con i piedi in `p`: in piedi o stesa (le pose animate non cambiano le
## scatole delle mesh, per questo una scatola fissa).
static func scatola_persona(p: Vector3, posa: String) -> AABB:
	if posa in POSE_STESE:
		return AABB(p - Vector3(STESA.x, 0.1, STESA.z), Vector3(STESA.x * 2.0, STESA.y, STESA.z * 2.0))
	return AABB(p - Vector3(PERSONA.x, 0.0, PERSONA.z), Vector3(PERSONA.x * 2.0, PERSONA.y, PERSONA.z * 2.0))


## Dove il raggio entra nella voce (t lungo il raggio; INF se non la tocca).
func _colpo(v: Dictionary, o: Vector3, d: Vector3, t_taglio: float, maschera: int) -> float:
	var gid := String(v["giocatore"])
	if gid != "":
		var t := _scatola(o, d, scatola_persona(Gioco.giocatore(gid).global_position, ""))
		return t.x if t.x <= t.y else INF
	var n: Variant = v["nodo"]
	if not (is_instance_valid(n) and n is Node3D):
		var q: Vector3 = v["punto"]
		var t := _scatola(o, d, AABB(q - Vector3.ONE * INGOMBRO_PUNTO, Vector3.ONE * INGOMBRO_PUNTO * 2.0))
		t.x = maxf(t.x, t_taglio)
		return t.x if t.x <= t.y else INF
	var migliore := INF
	for m: Array in mesh_di(n as Node3D):
		var mi: MeshInstance3D = m[0]
		if not is_instance_valid(mi) or not mi.is_visible_in_tree() or mi.layers & maschera == 0:
			continue
		var inv := mi.global_transform.affine_inverse()
		var t := _scatola(inv * o, inv.basis * d, m[1])
		if not bool(m[2]):
			t.x = maxf(t.x, t_taglio)        # edificio e arredi: quello che sta sopra il taglio non c'è
		if t.x <= t.y and t.x < migliore:
			migliore = t.x
	return migliore


## Il raggio o + t·d attraversa la scatola: Vector2(entrata, uscita), con entrata > uscita se non la tocca.
static func _scatola(o: Vector3, d: Vector3, b: AABB) -> Vector2:
	var t0 := -INF
	var t1 := INF
	for i in 3:
		var lo := b.position[i]
		var hi := b.end[i]
		if absf(d[i]) < 1e-8:
			if o[i] < lo or o[i] > hi:
				return Vector2(INF, -INF)
			continue
		var a := (lo - o[i]) / d[i]
		var c := (hi - o[i]) / d[i]
		t0 = maxf(t0, minf(a, c))
		t1 = minf(t1, maxf(a, c))
	return Vector2(t0, t1)


## Un muro copre la voce lungo il raggio fra la quota del taglio e il punto `t`? (Vedi «CHE COSA C'È SOTTO».)
func _coperta(o: Vector3, d: Vector3, t_taglio: float, t: float, v: Dictionary) -> bool:
	if t <= t_taglio + 0.02:
		return false                 # sopra il taglio non c'è niente che copra
	var vp := get_viewport()
	if vp == null or vp.world_3d == null:
		return false
	var fine := o + d * t
	var q := PhysicsRayQueryParameters3D.create(o + d * t_taglio, fine, Mondo.STRATO_VISTA)
	q.hit_from_inside = true
	var escludi: Array[RID] = []
	for k in 6:
		q.exclude = escludi
		var r := vp.world_3d.direct_space_state.intersect_ray(q)
		if r.is_empty() or (r["position"] as Vector3).distance_to(fine) < ACCOSTO:
			return false
		var c: Object = r.get("collider")
		if c is Node and (_di_arredo(c as Node) or _della_voce(c as Node, v)):
			escludi.append(r["rid"])
			continue
		return true
	return false


static func _di_arredo(n: Node) -> bool:
	while n != null:
		if n.is_in_group("arredi"):
			return true
		n = n.get_parent()
	return false


static func _della_voce(c: Node, v: Dictionary) -> bool:
	var porta: Variant = v.get("porta")
	if is_instance_valid(porta) and porta is Porta and c.has_meta("porta") and c.get_meta("porta") == porta:
		return true
	var n: Variant = v.get("nodo")
	return is_instance_valid(n) and n is Node and ((n as Node) == c or (n as Node).is_ancestor_of(c) or c.is_ancestor_of(n as Node))


# =====================================================================================================================
# Le scatole
# =====================================================================================================================

func mesh_di(n: Node3D) -> Array:
	var k := n.get_instance_id()
	var m: Array = _mesh.get(k, [])
	var buone := not m.is_empty()
	for x: Array in m:
		if not is_instance_valid(x[0]) or not (x[0] as Node).is_inside_tree():
			buone = false
			break
	if buone:
		return m
	m = []
	var tutte: Array = [n] if n is MeshInstance3D else []
	tutte.append_array(n.find_children("*", "MeshInstance3D", true, false))
	for mi: MeshInstance3D in tutte:
		if mi.mesh == null:
			continue
		var b := mi.get_aabb()
		if b.size == Vector3.ZERO:
			continue
		m.append([mi, b.grow(0.01), _intero(mi)])
	if _mesh.size() > 4000:
		_mesh.clear()
	_mesh[k] = m
	return m


## Dove sta la voce: il centro delle sue scatole (o il suo punto).
func punto_voce(v: Dictionary) -> Vector3:
	var n: Variant = v.get("nodo")
	if is_instance_valid(n) and n is Node3D:
		if not (n as Node3D).is_inside_tree():
			return Vector3.INF
		var tot := AABB()
		var prima := true
		for m: Array in mesh_di(n as Node3D):
			var b: AABB = (m[0] as MeshInstance3D).global_transform * (m[1] as AABB)
			tot = b if prima else tot.merge(b)
			prima = false
		if not prima:
			return tot.get_center()
		return (n as Node3D).global_position
	if String(v.get("giocatore", "")) != "":
		var gg := Gioco.giocatore(String(v["giocatore"]))
		return gg.global_position + Vector3.UP * 0.8 if gg else Vector3.INF
	return v.get("punto", Vector3.INF)


# La mesh ha i materiali delle persone e degli oggetti delle regole (Stile.intero: non si tagliano)?
static func _intero(mi: MeshInstance3D) -> bool:
	var m: Material = mi.material_override
	if m == null and mi.mesh.get_surface_count() > 0:
		m = mi.get_surface_override_material(0)
		if m == null:
			m = mi.mesh.surface_get_material(0)
	return m != null and Stile.variante_di(m) == Stile.INTERO
