extends Node
## Prova del cursore e degli aloni (src/gioco/interazioni/puntatore.gd, aloni.gd; il cartellino del HUD) nella partita
## vera (server locale, si controlla A), senza schermo, con mosse del mouse finte (Input.parse_input_event):
##   strumenti/prova.sh res://test/isometrica/prova_cursore.tscn [-- --solo 2,4]
## 1. Prima di muovere il mouse il cursore non conta: niente cartellino, a tiro quello che sceglie il corpo.
## 2. Vicino: il cursore sull'altro armadietto della cella C4 (a tiro, alle spalle del corpo): il cartellino ha il nome e
##    le azioni con i tasti, E agisce proprio su quello (il server lo accetta: Gioco.interazioni.fatto).
## 3. Lontano: il cursore sull'armadietto della cella accanto (si vede sopra il muro tagliato): luce del cursore,
##    cartellino con «Avvicinati», E resta su quello del corpo.
## 4. Il taglio e i muri: una scatola di prova per terra dietro un muro (visto dalla telecamera) non si prende; una per
##    terra in mezzo alla sala comune sì; una alta, puntata nella parte tagliata (sopra Mondo.TAGLIO_ISOMETRICA), no, e
##    nella parte sotto sì; una tutta sopra il taglio non si prende e non ha l'alone.
## 5. Il velo: con il velo acceso, il detenuto steso nella cella C13 (D21, per la via 1 un cuoco) non si prende dalla
##    sala comune davanti alla cella di fronte, a 3,7 m dal cancello della C13 (né luce né nome) e non ha l'alone;
##    davanti al cancello la C13 si guarda attraverso le sbarre (velo_stanze.gd, «LE GRATE»): si prende, con il nome,
##    ma l'alone no (gli aloni sono della stanza in cui sono); dalla sua cella sì, con il nome, e ha l'alone.
## 6. Gli aloni: solo le cose della mia stanza con azioni (non gli armadietti dall'altra parte del muro), quello a tiro
##    segnato; un MultiMesh solo.
## 7. Senza mouse (i tasti, il gamepad): un passo con i tasti e il cursore non conta più (niente cartellino, a tiro
##    quello del corpo), gli aloni restano. Sopra i pannelli del HUD il cursore non indica niente.

const Attrezzi := preload("res://test/via1/attrezzi.gd")
const C4 := Vector2(24.45, 2.764)             # davanti all'armadietto 1 della cella C4 (prova_isometrica, CASI_A_TIRO)
const ARMADIETTO_1 := "cont:cella_C4_armadietto_1"
const ARMADIETTO_2 := "cont:cella_C4_armadietto_2"
const ARMADIETTO_C5 := "cont:cella_C5_armadietto_1"
const CORRIDOIO := Vector2(27.85, 6.2)        # la sala comune fra le due file di celle, davanti alla porta della C13
const DAVANTI_C5 := Vector2(27.85, 4.4)       # la sala comune davanti alla C5: a 3,7 m dal cancello della C13
const DENTRO_C13 := Vector2(28.6, 9.0)
const D21 := "D21"                            # steso nella cella C13 all'inizio della giornata (via1: un cuoco)

var att: Node
var rig: TelecameraGiocatore
var ia: Node
var pu: Node
var al: Node
var fatti: Array = []


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	add_child(att)
	await att.apri()
	Gioco.sguardo.filtro_osservatori = func(_x: Dictionary) -> bool: return false
	rig = TelecameraGiocatore.di()
	ia = Gioco.interazioni
	pu = ia.get_node_or_null("Puntatore")
	al = ia.get_node_or_null("Aloni")
	att.ok(rig != null and pu != null and al != null, "ci sono la telecamera, il puntatore e gli aloni")
	if rig == null or pu == null or al == null:
		get_tree().quit(att.chiudi())
		return
	ia.fatto.connect(func(p: String, id: String, _i: int) -> void: fatti.append("%s:%s" % [p, id]))
	var args := OS.get_cmdline_user_args()
	var i := args.find("--solo")
	var solo: PackedStringArray = args[i + 1].split(",") if i >= 0 and i + 1 < args.size() else PackedStringArray()
	var parti := [["1. prima del mouse", _prima], ["2. vicino", _vicino], ["3. lontano", _lontano],
		["4. il taglio e i muri", _taglio], ["5. il velo", _velo], ["6. gli aloni", _aloni],
		["7. senza mouse, sopra il HUD", _senza_mouse]]
	for p in parti:
		if solo.is_empty() or String(p[0]).get_slice(".", 0) in solo:
			print("\n— " + p[0])
			await (p[1] as Callable).call()
	get_tree().quit(att.chiudi())


# ------------------------------------------------------------------------------------------------ attrezzi

func _fotogrammi(n: int) -> void:
	for k in n:
		await get_tree().process_frame


## A davanti all'armadietto 1 della C4, girato verso di lui, vista 0, il cursore che non conta.
func _in_c4() -> void:
	_tasto_passo()
	await att.metti("A", "pt", C4.x, C4.y, 180.0)
	await _vista(0)
	await att.finche(func() -> bool: return att.a_tiro() == ARMADIETTO_1, 1.0)


func _vista(q: int) -> void:
	rig.quarto = q
	rig.zoom = TelecameraGiocatore.ZOOM_INIZIALE
	rig.salta_al_bersaglio()
	await _fotogrammi(3)


## Il mouse si muove fin sopra il punto `p` del mondo (o dello schermo, se è un Vector2), come un mouse vero.
func _punta(p: Variant) -> Vector2:
	var s: Vector2 = p if p is Vector2 else rig.camera.unproject_position(p)
	var m := InputEventMouseMotion.new()
	# gli eventi finti arrivano in coordinate della finestra (senza schermo è piccola e lo stiramento li ingrandisce)
	m.position = get_viewport().get_final_transform() * s
	m.global_position = m.position
	m.relative = Vector2(3, 2)
	m.velocity = Vector2(30, 20)
	Input.parse_input_event(m)
	await _fotogrammi(4)
	return s


## Un colpetto a un tasto di movimento (chi gioca con la tastiera): il cursore non conta più.
func _tasto_passo() -> void:
	Input.action_press("muovi_avanti")
	await _fotogrammi(2)
	Input.action_release("muovi_avanti")


func _sotto() -> String:
	return String(ia.sotto_cursore().get("id", ""))


func _cartellino() -> Dictionary:
	return Gioco.interfaccia.contenuto().get("cursore", {})


func _nodo_voce(id: String) -> Node3D:
	for v: Dictionary in ia.voci():
		if String(v["id"]) == id and is_instance_valid(v["nodo"]) and v["nodo"] is Node3D:
			return v["nodo"]
	return null


## Il centro della scatola delle mesh di un nodo.
func _centro(n: Node3D) -> Vector3:
	return pu.punto_voce({"nodo": n})


func _scatola(nome: String, misura: Vector3, base: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	var b := BoxMesh.new()
	b.size = misura
	mi.mesh = b
	mi.material_override = StandardMaterial3D.new()     # non è di Stile: si taglia come edificio e arredi
	att.partita.add_child(mi)
	mi.global_position = base + Vector3.UP * misura.y * 0.5
	ia.aggiungi("prova:" + nome, {"nodo": mi, "nome": "Scatola di prova", "raggio": 1.5, "vista": false,
		"azioni": [{"testo": "Prova", "fai": func() -> void: pass}]})
	return mi


func _via(mi: MeshInstance3D) -> void:
	ia.togli("prova:" + String(mi.name))
	mi.queue_free()


# ------------------------------------------------------------------------------------------------ 1. prima del mouse

func _prima() -> void:
	await _in_c4()
	await att.reale(0.3)
	att.ok(not pu.conta() and ia.sotto_cursore().is_empty() and _cartellino().is_empty(),
		"senza muovere il mouse: il cursore non conta, niente cartellino")
	att.ok(att.a_tiro() == ARMADIETTO_1 and not ia.a_tiro().get("dal_cursore", false),
		"a tiro c'è quello che sceglie il corpo (%s)" % att.a_tiro())


# ------------------------------------------------------------------------------------------------ 2. vicino

func _vicino() -> void:
	await _in_c4()
	var n2 := _nodo_voce(ARMADIETTO_2)
	if not att.ok(n2 != null, "c'è l'armadietto 2 della C4"):
		return
	await _punta(_centro(n2))
	var ok: bool = await att.finche(func() -> bool: return _sotto() == ARMADIETTO_2 and att.a_tiro() == ARMADIETTO_2, 1.0)
	var s: Dictionary = ia.sotto_cursore()
	att.ok(ok and s.get("a_portata", false) and ia.a_tiro().get("dal_cursore", false),
		"il cursore sull'armadietto 2 (a tiro, ma il corpo guarda l'1): sotto il cursore «%s», a portata %s, a tiro «%s» scelto dal cursore %s" % [
		_sotto(), s.get("a_portata"), att.a_tiro(), ia.a_tiro().get("dal_cursore", false)])
	var c := _cartellino()
	att.ok(c.get("nome", "") == "Armadietto" and c.get("a_tiro", false) and "Apri l'armadietto" in c.get("righe", []),
		"il cartellino: %s" % [c])
	var e: Node = ia.get_node("Evidenzia")
	var ec: Node = ia.get_node("EvidenziaCursore")
	att.ok(e.bersaglio() != null and (e.bersaglio() == n2 or n2.is_ancestor_of(e.bersaglio()) or e.bersaglio().is_ancestor_of(n2))
		and ec.bersaglio() == null, "la luce arancio (a tiro) è sull'armadietto 2, quella del cursore spenta")
	fatti.clear()
	await att.premi("interagisci")
	var fatto: bool = await att.finche(func() -> bool: return "A:" + ARMADIETTO_2 in fatti, 1.5)
	att.ok(fatto, "E: il server accetta e fa l'azione sull'armadietto 2 (%s)" % [fatti])
	# lo si richiude, per le prove dopo
	if fatto:
		await _punta(_centro(n2))
		await att.reale(0.3)
		for a in ia.a_tiro().get("azioni", []):
			if "Chiudi" in String(a["testo"]):
				await att.premi("interagisci" if a["tasto"] == "E" else "azione_alternativa")
				break


# ------------------------------------------------------------------------------------------------ 3. lontano

func _lontano() -> void:
	await _in_c4()
	var n := _nodo_voce(ARMADIETTO_C5)
	if not att.ok(n != null, "c'è l'armadietto 1 della C5"):
		return
	await _punta(_centro(n))
	var ok: bool = await att.finche(func() -> bool: return _sotto() == ARMADIETTO_C5, 1.0)
	var s: Dictionary = ia.sotto_cursore()
	att.ok(ok and not s.get("a_portata", true) and s.get("motivo", "") == "Avvicinati" and att.a_tiro() == ARMADIETTO_1,
		"il cursore sull'armadietto della C5 (oltre il muro tagliato, 3 m): sotto «%s», a portata %s, «%s»; a tiro resta «%s»" % [
		_sotto(), s.get("a_portata"), s.get("motivo"), att.a_tiro()])
	var c := _cartellino()
	var righe: Array = c.get("righe", [])
	att.ok(c.get("nome", "") == "Armadietto" and not c.get("a_tiro", true) and not righe.is_empty() and righe[-1] == "Avvicinati",
		"il cartellino: %s" % [c])
	var ec: Node = ia.get_node("EvidenziaCursore")
	att.ok(ec.bersaglio() == n, "la luce del cursore è sull'armadietto della C5")
	# il cartellino sta accanto alla punta, dentro lo schermo
	var punta: Vector2 = s.get("schermo", Vector2.ZERO)
	var pos: Vector2 = c.get("posizione", Vector2(-1000, -1000))
	att.ok(pos.distance_to(punta) < 120.0 and get_viewport().get_visible_rect().has_point(pos),
		"il cartellino è accanto alla punta (%s, punta %s)" % [pos.round(), punta.round()])


# ------------------------------------------------------------------------------------------------ 4. il taglio, i muri

## Un punto dello schermo che guarda per terra dietro un muro (il raggio sbatte sulla faccia di un muro a mezza altezza
## e prosegue per terra dall'altra parte): [punto dello schermo, il punto per terra], [] se non c'è.
func _dietro_un_muro() -> Array:
	var cam := rig.camera
	var spazio := get_viewport().world_3d.direct_space_state
	var pav := rig.quota_vista()
	var centro := get_viewport().get_visible_rect().size * 0.5
	for dy in range(-260, 261, 20):
		for dx in range(-400, 401, 20):
			var s := centro + Vector2(dx, dy)
			var o := cam.project_ray_origin(s)
			var d := cam.project_ray_normal(s)
			var t_taglio := (o.y - rig.quota_taglio()) / -d.y
			var t_terra := (o.y - (pav + 0.15)) / -d.y
			var q := PhysicsRayQueryParameters3D.create(o + d * t_taglio, o + d * t_terra, Mondo.STRATO_VISTA)
			var r := spazio.intersect_ray(q)
			if r.is_empty() or _di_arredo(r.get("collider")):
				continue                 # (gli arredi alti sono anche loro sullo strato «vista»: qui serve un muro)
			var h: Vector3 = r["position"]
			if absf((r["normal"] as Vector3).y) > 0.3 or h.y > pav + 0.9 or h.y < pav + 0.5:
				continue
			var p := o + d * t_terra
			# per terra dall'altra parte, non dentro un muro: il raggio all'indietro da lì sbatte sullo stesso muro
			var pq := PhysicsPointQueryParameters3D.new()
			pq.position = p
			pq.collision_mask = Mondo.STRATO_VISTA
			if not spazio.intersect_point(pq).is_empty():
				continue
			var q2 := PhysicsRayQueryParameters3D.create(p, h + (p - h).normalized() * 0.01, Mondo.STRATO_VISTA)
			var r2 := spazio.intersect_ray(q2)
			if r2.is_empty() or (r2["position"] as Vector3).distance_to(p) < 0.25:
				continue
			return [s, Vector3(p.x, pav, p.z)]
	return []


static func _di_arredo(n: Variant) -> bool:
	var x: Node = n as Node if is_instance_valid(n) else null
	while x != null:
		if x.is_in_group("arredi"):
			return true
		x = x.get_parent()
	return false


func _taglio() -> void:
	await _in_c4()
	var g := Gioco.giocatore("A")
	var pav := rig.quota_vista()
	# dietro un muro
	var dm := _dietro_un_muro()
	if att.ok(not dm.is_empty(), "c'è un punto per terra dietro un muro, visto dalla telecamera"):
		var sc := _scatola("dietro", Vector3(0.3, 0.3, 0.3), dm[1])
		await _fotogrammi(2)
		await _punta(dm[0] as Vector2)
		await att.reale(0.2)
		# il raggio del cursore la attraversa: la ferma solo il muro
		var o := rig.camera.project_ray_origin(dm[0])
		var attraversa: Variant = AABB(sc.global_position - Vector3.ONE * 0.15, Vector3.ONE * 0.3).intersects_ray(o, rig.camera.project_ray_normal(dm[0]))
		att.ok(attraversa != null and _sotto() != "prova:dietro", "la scatola per terra dietro il muro (%s; il raggio la attraversa: %s) non si prende: sotto il cursore «%s»" % [
			(dm[1] as Vector3).snapped(Vector3.ONE * 0.01), attraversa != null, _sotto()])
		_via(sc)
	# le altre nella sala comune, ai piedi di A (io non mi prendo): lì davanti non c'è niente
	_tasto_passo()
	await att.metti("A", "pt", CORRIDOIO.x, CORRIDOIO.y, 90.0)
	await _vista(0)
	var base := g.global_position
	base.y = pav
	await _punta(base + Vector3.UP * 0.15)
	await att.reale(0.2)
	var prima := _sotto()
	var libera := _scatola("libera", Vector3(0.3, 0.3, 0.3), base)
	await _fotogrammi(2)
	await _punta(base + Vector3.UP * 0.15)
	var ok: bool = await att.finche(func() -> bool: return _sotto() == "prova:libera", 1.0)
	att.ok(prima == "" and ok, "per terra in mezzo alla sala comune: prima niente («%s»), con la scatola si prende lei («%s»)" % [prima, _sotto()])
	# tolta dalla scena ma ancora registrata (come un oggetto preso in mano): non c'è più, e niente errori
	att.partita.remove_child(libera)
	await _punta(base + Vector3.UP * 0.15)
	await att.reale(0.2)
	al.aggiorna_subito()
	var alone_fuori: bool = al.aloni().any(func(a: Dictionary) -> bool: return a["id"] == "prova:libera")
	att.ok(_sotto() != "prova:libera" and not alone_fuori and pu.punto_voce({"nodo": libera}) == Vector3.INF,
		"tolta dalla scena (ancora registrata): non si prende («%s») e non ha l'alone" % _sotto())
	ia.togli("prova:libera")
	libera.free()
	# alta: la parte sopra il taglio non c'è
	var alta := _scatola("alta", Vector3(0.3, 2.4, 0.3), base)
	await _fotogrammi(2)
	await _punta(base + Vector3.UP * 2.3)
	await att.reale(0.2)
	var sopra := _sotto()
	await _punta(base + Vector3.UP * 0.5)
	var ok_sotto: bool = await att.finche(func() -> bool: return _sotto() == "prova:alta", 0.6)
	att.ok(sopra != "prova:alta" and ok_sotto, "una scatola alta 2,4 m: puntata in cima (sopra il taglio) non si prende («%s»), in basso sì («%s»)" % [
		sopra, _sotto()])
	_via(alta)
	# tutta sopra il taglio: non si prende e non ha l'alone
	var appesa := _scatola("appesa", Vector3(0.3, 0.3, 0.3), base + Vector3.UP * 1.6)
	await _fotogrammi(2)
	await _punta(appesa.global_position)
	await att.reale(0.2)
	al.aggiorna_subito()
	var alone := false
	for a: Dictionary in al.aloni():
		alone = alone or a["id"] == "prova:appesa"
	att.ok(_sotto() != "prova:appesa" and not alone, "una scatola tutta sopra il taglio: non si prende («%s») e non ha l'alone" % _sotto())
	_via(appesa)


## Una direzione dello schermo (x a destra, y in basso) come vettore orizzontale del mondo.
func _verso_schermo(v: Vector2) -> Vector3:
	var b := rig.camera.global_basis
	var destra := Vector3(b.x.x, 0.0, b.x.z).normalized()
	var giu := -Vector3(-b.z.x, 0.0, -b.z.z).normalized()
	return (destra * v.x + giu * v.y).normalized()


# ------------------------------------------------------------------------------------------------ 5. il velo

func _persona(codice: String) -> Dictionary:
	for pe: Dictionary in Sim.persone:
		if String(pe.get("codice", "")) == codice:
			return pe
	return {}


func _corpo(pe: Dictionary) -> Node3D:
	var pop: Node = att.partita.get_node_or_null("Popolazione")
	return pop.call("corpo", int(pe["id"])) as Node3D if pop else null


func _velo() -> void:
	var velo: Node = Gioco.velo
	velo.attivo = true
	_tasto_passo()
	await att.metti("A", "pt", DAVANTI_C5.x, DAVANTI_C5.y, 90.0)
	await _vista(0)
	velo.aggiorna_subito()
	await _fotogrammi(3)
	var pe := _persona(D21)
	var corpo := _corpo(pe) if not pe.is_empty() else null
	if not att.ok(corpo != null and not ia.voce_persona(pe, "A").is_empty(),
			"c'è %s (%s) e si può fare qualcosa con lui" % [D21, pe.get("posa", "?")]):
		velo.attivo = false
		return
	var id_persona := "@%d" % int(pe["id"])
	var visto := corpo.global_position + Vector3.UP * 0.3
	var schermo := rig.camera.unproject_position(visto)
	att.ok(get_viewport().get_visible_rect().has_point(schermo), "%s è nell'inquadratura (%s)" % [D21, schermo.round()])
	att.ok(not velo.si_vede(pe), "dalla sala comune davanti alla C5, lontano dal cancello della C13, il velo nasconde %s (stanza %s, rivelate %s)" % [
		D21, velo.stanza_mia(), velo.stanze_rivelate()])
	await _punta(visto)
	await att.reale(0.3)
	var s: Dictionary = ia.sotto_cursore()
	var ec: Node = ia.get_node("EvidenziaCursore")
	var luce_su_di_lui: bool = ec.bersaglio() != null and (ec.bersaglio() == corpo or corpo.is_ancestor_of(ec.bersaglio()))
	att.ok(not String(s.get("id", "")).ends_with(id_persona) and not luce_su_di_lui and String(_cartellino().get("nome", "")) != "Il cuoco",
		"il cursore su %s nascosto: non si prende (sotto «%s», cartellino %s), niente luce" % [D21, s.get("id", ""), _cartellino()])
	al.aggiorna_subito()
	att.ok(not _ha_alone(id_persona), "%s nascosto non ha l'alone" % D21)
	# davanti al cancello della C13: la si guarda attraverso le sbarre, D21 si vede e si prende, ma l'alone no
	_tasto_passo()
	await att.metti("A", "pt", CORRIDOIO.x, CORRIDOIO.y, 90.0)
	velo.aggiorna_subito()
	await _fotogrammi(3)
	att.ok(velo.rivelata("pt:C13") and velo.stanza_mia() == "pt:sala_comune" and velo.si_vede(pe),
		"davanti al cancello della C13 la cella è rivelata (%s) e %s si vede (stanza %s)" % [velo.grata_di("pt:C13"), D21, velo.stanza_mia()])
	await _punta(corpo.global_position + Vector3.UP * 0.3)
	var preso: bool = await att.finche(func() -> bool: return _sotto().ends_with(id_persona), 0.8)
	att.ok(preso and String(ia.sotto_cursore().get("nome", "")) != "", "il cursore su %s nella cella rivelata: sotto «%s» («%s»)" % [D21,
		_sotto(), ia.sotto_cursore().get("nome", "")])
	al.aggiorna_subito()
	att.ok(not _ha_alone(id_persona), "ma non ha l'alone: non è nella mia stanza")
	# dalla sua cella: si vede, si prende, ha l'alone
	_tasto_passo()
	await att.metti("A", "pt", DENTRO_C13.x, DENTRO_C13.y, 180.0)
	velo.aggiorna_subito()
	await _fotogrammi(3)
	att.ok(velo.si_vede(pe), "dalla cella C13 %s si vede (stanza %s)" % [D21, velo.stanza_mia()])
	await _punta(corpo.global_position + Vector3.UP * 0.3)
	var ok: bool = await att.finche(func() -> bool: return _sotto().ends_with(id_persona), 0.8)
	att.ok(ok and String(ia.sotto_cursore().get("nome", "")) != "", "il cursore su %s: sotto «%s» («%s»)" % [D21, _sotto(),
		ia.sotto_cursore().get("nome", "")])
	al.aggiorna_subito()
	att.ok(_ha_alone(id_persona), "%s visibile ha l'alone" % D21)
	velo.attivo = false


func _ha_alone(id: String) -> bool:
	for a: Dictionary in al.aloni():
		if String(a["id"]).ends_with(id):
			return true
	return false


# ------------------------------------------------------------------------------------------------ 6. gli aloni

func _aloni() -> void:
	var velo: Node = Gioco.velo
	velo.attivo = true
	await _in_c4()
	velo.aggiorna_subito()
	await att.reale(0.4)
	al.aggiorna_subito()
	var lista: Array = al.aloni()
	var ids := []
	var fuori := []
	var stanza := String(velo.stanza_mia())
	var a_tiro := ""
	for a: Dictionary in lista:
		ids.append(a["id"])
		var c: Vector3 = a["centro"]
		if velo.stanza_in("pt", c.x, c.z) != stanza and not String(a["id"]).begins_with("porta:"):
			fuori.append(a["id"])
		if a["a_tiro"]:
			a_tiro = a["id"]
	att.ok(stanza == "pt:C4" and ARMADIETTO_1 in ids and ARMADIETTO_2 in ids and fuori.is_empty(),
		"nella cella C4 %d aloni, tutti della cella (fuori: %s): %s" % [lista.size(), fuori, ids])
	att.ok(not ARMADIETTO_C5 in ids and not "cont:cella_C5_armadietto_2" in ids, "gli armadietti dall'altra parte del muro (C5) non hanno l'alone")
	att.ok(a_tiro == att.a_tiro(), "quello a tiro è segnato (%s; a tiro %s)" % [a_tiro, att.a_tiro()])
	var mm: MultiMeshInstance3D = al
	att.ok(mm.visible and mm.multimesh.visible_instance_count == lista.size() and mm.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"un MultiMesh solo, %d istanze, senza ombre" % mm.multimesh.visible_instance_count)
	velo.attivo = false


# ------------------------------------------------------------------------------------------------ 7. senza mouse

func _senza_mouse() -> void:
	await _in_c4()
	var n2 := _nodo_voce(ARMADIETTO_2)
	await _punta(_centro(n2))
	await att.finche(func() -> bool: return att.a_tiro() == ARMADIETTO_2, 1.0)
	# un passettino con i tasti: il cursore non conta più
	Input.action_press("muovi_sinistra")
	await _fotogrammi(2)
	Input.action_release("muovi_sinistra")
	await att.reale(0.3)
	att.ok(not pu.conta() and ia.sotto_cursore().is_empty() and _cartellino().is_empty() and not ia.a_tiro().get("dal_cursore", false),
		"dopo un passo con i tasti: il cursore non conta, niente cartellino, a tiro quello del corpo («%s»)" % att.a_tiro())
	al.aggiorna_subito()
	att.ok(al.quanti() > 0, "gli aloni restano (%d)" % al.quanti())
	# sopra il pannello in alto a sinistra (ore, personaggi): niente
	await _in_c4()
	await _punta(Vector2(60, 60))
	await att.reale(0.2)
	att.ok(Gioco.interfaccia.copre(Vector2(60, 60)) and ia.sotto_cursore().is_empty(), "sopra un pannello del HUD il cursore non indica niente")
