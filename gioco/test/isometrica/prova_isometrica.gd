extends Node
## Prova della vista isometrica nella partita vera (server locale, si controlla A), senza schermo:
##   strumenti/prova.sh res://test/isometrica/prova_isometrica.tscn [-- --solo 6,7]
## 1. La telecamera: ortografica, ELEVAZIONE gradi sopra l'orizzonte, sulle diagonali della pianta (la prima vista
##    guarda a nord-est, ogni vista in più gira lo sguardo di 90° in senso antiorario), nel fuoco sul personaggio.
## 2. Segue il personaggio che cammina (mai più indietro di 0,8 m, ferma sopra di lui quando si ferma); con Tab passa
##    al compagno vicino con un passaggio morbido (nessuno scatto) e ci arriva in 0,8 s.
## 3. Si gira a scatti di 90° con Z e X e con i dorsali del gamepad; il mouse che si muove (anche con il pulsante
##    destro o sinistro premuto) non la gira; la rotella premuta sì: un clic gira come X, trascinando di lato uno scatto
##    ogni PIXEL_SCATTO pixel nel verso del trascinamento (a destra come Z), avanti e indietro, e lasciandola dopo un
##    trascinamento niente scatto in più; il movimento in su e in giù non gira. La rotella girata e +/− cambiano lo zoom,
##    fermo fra ZOOM_MIN e ZOOM_MAX.
## 4. Il movimento è rispetto allo schermo, in tutte e quattro le viste: W verso l'alto, D verso destra, S+A in basso a
##    sinistra; il corpo si gira verso dove va.
## 5. Un piano alla volta: guardando s si disegna solo s, pt solo pt (più s se un buco del solaio è inquadrato), p1 pt e
##    p1, t pt, p1 e t; mai i piani sopra. Sulla scala S1, su e giù: un solo cambio di piano per verso, e avanti e
##    indietro sul gradino del cambio niente sfarfallio.
## 6. Niente soffitti: di quello che si disegna, tutto ciò che sale sopra il taglio (soffitti, condotti, lampade,
##    plafoniere, la parte alta dei muri e degli arredi) ha un materiale che si taglia; le lampade accese sopra il taglio
##    ci sono e illuminano il piano guardato.
## 7. Il taglio solo su edificio e arredi: le loro mesh hanno materiali di Stile che si tagliano (le sezioni dove
##    attraversano un piano di taglio), tranne gli oggetti delle regole (e le parti dei mobili che ne fanno le veci); le
##    persone, i giocatori e gli oggetti non si tagliano mai, e i giocatori hanno la sagoma, accesa solo sul piano
##    guardato.
## 8. «A tiro» con i tasti, come chi gioca: da mezzo metro, i tasti che nella vista di adesso vanno verso la cosa
##    (sempre due tasti o uno: le direzioni della tastiera), poi a tiro c'è proprio quella, in tutte e quattro le viste:
##    un attrezzo del pannello dell'officina (i vicini stanno a 19 cm), l'armadietto della cella C4, la porta della
##    cella C4. Con il corpo fermo, girare la vista e cambiare zoom non cambia che cosa è a tiro.

const Attrezzi := preload("res://test/via1/attrezzi.gd")
const Visibilita := preload("res://src/edificio/visibilita.gd")
## gli shader di Stile che si tagliano (le varianti BASE e SEZIONE) e le ombre di contatto (si tagliano anche loro)
const TAGLIANO := ["cartone", "cartone_sezione", "cartone_colori", "cartone_colori_sezione", "cartone_trasparente",
	"ombra_contatto"]
const CORTILE := Vector2(27.0, 23.0)

var att: Node
var rig: TelecameraGiocatore


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	add_child(att)
	await att.apri()
	# nessuno guarda: qui si prova la vista, non le regole su chi vede
	Gioco.sguardo.filtro_osservatori = func(_x: Dictionary) -> bool: return false
	rig = TelecameraGiocatore.di()
	att.ok(rig != null and rig.bersaglio == Gioco.giocatore("A"), "c'è la telecamera della vista e segue A")
	if rig == null:
		get_tree().quit(att.chiudi())
		return
	# -- --solo 6,7: solo quelle parti
	var args := OS.get_cmdline_user_args()
	var i := args.find("--solo")
	var solo: PackedStringArray = args[i + 1].split(",") if i >= 0 and i + 1 < args.size() else PackedStringArray()
	var parti := [["1. la telecamera", _telecamera], ["2. segue il personaggio, Tab", _segue], ["3. giro e zoom", _giro_e_zoom],
		["4. il movimento rispetto allo schermo", _movimento], ["5. un piano alla volta", _piani_e_scala],
		["6. niente soffitti", _soffitti], ["7. il taglio solo su edificio e arredi", _chi_si_taglia],
		["8. a tiro con i tasti", _a_tiro]]
	for p in parti:
		if solo.is_empty() or String(p[0]).get_slice(".", 0) in solo:
			print("\n— " + p[0])
			await (p[1] as Callable).call()
	get_tree().quit(att.chiudi())


func _piani_e_scala() -> void:
	await _piani()
	await _scala()


# ------------------------------------------------------------------------------------------------ attrezzi

func _cam() -> Camera3D:
	return rig.camera


## [gradi sopra l'orizzonte, gradi di bussola (0 nord, 90 est)] della direzione in cui guarda la telecamera.
func _angoli() -> Vector2:
	var f := -_cam().global_basis.z
	return Vector2(rad_to_deg(asin(-f.y)), rad_to_deg(atan2(f.x, -f.z)))


## L'alto e la destra dello schermo, in pianta (vettori del mondo orizzontali, lunghi 1).
func _alto() -> Vector3:
	var f := -_cam().global_basis.z
	return Vector3(f.x, 0.0, f.z).normalized()


func _destra() -> Vector3:
	var r := _cam().global_basis.x
	return Vector3(r.x, 0.0, r.z).normalized()


func _fotogrammi(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _fisica(n: int) -> void:
	for k in n:
		await get_tree().physics_frame


func _vista(q: int, zoom: float = TelecameraGiocatore.ZOOM_INIZIALE) -> void:
	rig.quarto = q
	rig.zoom = zoom
	rig.salta_al_bersaglio()
	await _fotogrammi(3)


func _fuoco_voluto(g: Giocatore) -> Vector3:
	return g.figura().global_position + Vector3.UP * TelecameraGiocatore.ALZA_FUOCO


## Un evento come quelli veri (tasto, pulsante, rotella), premuto e poi lasciato.
func _evento(e: InputEvent) -> void:
	Input.parse_input_event(e)
	await _fotogrammi(2)
	if e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton:
		var su: InputEvent = e.duplicate()
		su.set("pressed", false)
		Input.parse_input_event(su)
		await _fotogrammi(2)


## La rotella premuta (MOUSE_BUTTON_MIDDLE) in `p` (coordinate dello schermo) o lasciata.
func _mezzo(premuto: bool, p: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_MIDDLE
	e.pressed = premuto
	e.button_mask = MOUSE_BUTTON_MASK_MIDDLE if premuto else 0
	e.position = get_viewport().get_final_transform() * p      # gli eventi finti arrivano in coordinate della finestra
	e.global_position = e.position
	Input.parse_input_event(e)
	await _fotogrammi(2)


## Il mouse trascinato di `di` (coordinate dello schermo) a passetti di `passo` pixel, con la rotella premuta.
func _trascina(da: Vector2, di: Vector2, passo: float = 10.0) -> Vector2:
	var xf := get_viewport().get_final_transform()
	var n := maxi(1, ceili(di.length() / passo))
	var p := da
	for k in n:
		var m := InputEventMouseMotion.new()
		var q := da + di * float(k + 1) / n
		m.relative = (xf.basis_xform(q - p))
		m.position = xf * q
		m.global_position = m.position
		m.button_mask = MOUSE_BUTTON_MASK_MIDDLE
		Input.parse_input_event(m)
		p = q
		await get_tree().process_frame
	await _fotogrammi(1)
	return p


func _tasto(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = true
	return e


func _pulsante(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = b
	e.pressed = true
	return e


func _rotella(b: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = true
	e.position = get_viewport().get_visible_rect().size * 0.5     # in mezzo allo schermo, non sopra il HUD
	e.global_position = e.position
	return e


## I tasti di movimento che, nella vista di adesso, vanno verso `verso` (in pianta, nel mondo), come li premerebbe chi
## gioca: uno o due, a fondo. Vuoto se la direzione non è una delle otto della tastiera.
func _tasti_verso(verso: Vector3) -> Array:
	var v := verso.normalized().rotated(Vector3.UP, -rig.imbardata)
	var tasti := []
	for a in [["muovi_destra", v.x], ["muovi_sinistra", -v.x], ["muovi_indietro", v.z], ["muovi_avanti", -v.z]]:
		if a[1] > 0.3:
			tasti.append(a[0])
	# deve essere una delle otto direzioni: le componenti o uguali o una sola
	var ok := (tasti.size() == 1 and maxf(absf(v.x), absf(v.z)) > 0.999) or (tasti.size() == 2 and absf(absf(v.x) - absf(v.z)) < 0.001)
	return tasti if ok else []


func _premi(tasti: Array) -> void:
	for t in tasti:
		Input.action_press(t, 1.0)


func _lascia() -> void:
	for t in ["muovi_avanti", "muovi_indietro", "muovi_sinistra", "muovi_destra"]:
		Input.action_release(t)


static func _gradi(a: Vector3, b: Vector3) -> float:
	return rad_to_deg(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z)))


static func _materiali(g: GeometryInstance3D) -> Array:
	var out: Array = []
	if g.material_override:
		return [g.material_override]
	if g is MeshInstance3D:
		var mi := g as MeshInstance3D
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				out.append(mi.get_active_material(s))
	elif g is MultiMeshInstance3D:
		var mm := (g as MultiMeshInstance3D).multimesh
		if mm and mm.mesh:
			for s in mm.mesh.get_surface_count():
				out.append(mm.mesh.surface_get_material(s))
	else:
		out.append(null)        # Label3D, Sprite3D…: non si tagliano
	return out


static func _nome_shader(m: Material) -> String:
	if m is ShaderMaterial and (m as ShaderMaterial).shader:
		return (m as ShaderMaterial).shader.resource_path.get_file().get_basename()
	return m.get_class() if m else "nessuno"


## Il materiale si taglia (una variante di Stile che non è INTERO, o le ombre di contatto)?
static func _si_taglia(m: Material) -> bool:
	return m != null and _nome_shader(m) in TAGLIANO and Stile.variante_di(m) != Stile.INTERO


## Un oggetto delle regole (Ogg_…) o una parte di un mobile che ne fa le veci: non si taglia apposta.
static func _oggetto(n: Node) -> bool:
	while n != null:
		if String(n.name).begins_with("Ogg_") or n.has_meta("fa_le_veci"):
			return true
		n = n.get_parent()
	return false


## La scatola (nel mondo) di una superficie di una mesh.
static func _scatola_superficie(mi: MeshInstance3D, s: int) -> AABB:
	var v: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
	if v.is_empty():
		return AABB()
	var box := AABB(v[0], Vector3.ZERO)
	for p in v:
		box = box.expand(p)
	return mi.global_transform * box


## Le geometrie di edificio e arredi (con le scorte della mensa, che stanno sugli arredi: Popolazione/Scorte).
func _geometrie() -> Array:
	var out: Array = []
	for r in ["Edificio", "Arredi", "Popolazione/Scorte"]:
		var n: Node = att.partita.get_node_or_null(r)
		if n:
			out.append_array(n.find_children("*", "GeometryInstance3D", true, false))
	return out


# ------------------------------------------------------------------------------------------------ 1. la telecamera

func _telecamera() -> void:
	await att.metti("A", "pt", CORTILE.x, CORTILE.y, 90.0)
	var g := Gioco.giocatore("A")
	var errori := []
	for q in 4:
		await _vista(q)
		var cam := _cam()
		var a := _angoli()
		var voluto := wrapf(45.0 - 90.0 * q, -180.0, 180.0)
		if cam.projection != Camera3D.PROJECTION_ORTHOGONAL or not cam.current:
			errori.append("vista %d: non è ortografica o non è la telecamera corrente" % q)
		if absf(a.x - TelecameraGiocatore.ELEVAZIONE) > 0.1 or absf(angle_difference(deg_to_rad(a.y), deg_to_rad(voluto))) > 0.002:
			errori.append("vista %d: %.1f° sopra l'orizzonte, bussola %.1f° (voluti %.0f°, %.0f°)" % [q, a.x, a.y, TelecameraGiocatore.ELEVAZIONE, voluto])
		if cam.global_position.distance_to(_fuoco_voluto(g)) > 0.02:
			errori.append("vista %d: la telecamera non è nel fuoco" % q)
		if not is_equal_approx(cam.size, TelecameraGiocatore.ZOOM_INIZIALE) or cam.near >= 0.0 or cam.far <= 0.0:
			errori.append("vista %d: size %.1f, near %.1f, far %.1f" % [q, cam.size, cam.near, cam.far])
	att.ok(errori.is_empty(), "nelle 4 viste: ortografica, %.0f° sopra l'orizzonte, bussola 45°, −45°, −135°, 135°, nel fuoco, zoom %.0f m %s" % [
		TelecameraGiocatore.ELEVAZIONE, TelecameraGiocatore.ZOOM_INIZIALE, errori])
	await _vista(0)


# ------------------------------------------------------------------------------------------------ 2. segue, Tab

func _segue() -> void:
	await att.metti("A", "pt", CORTILE.x, CORTILE.y, 90.0)
	await _vista(0)
	var g := Gioco.giocatore("A")
	var peggiore := 0.0
	var partenza := g.pianta()
	_premi(["muovi_avanti"])
	var t := 0.0
	while t < 1.5:
		await get_tree().process_frame
		t += get_process_delta_time()
		peggiore = maxf(peggiore, rig.global_position.distance_to(_fuoco_voluto(g)))
	_lascia()
	await att.reale(1.0)
	var resta := rig.global_position.distance_to(_fuoco_voluto(g))
	att.ok(g.pianta().distance_to(partenza) > 1.5 and peggiore < 0.8 and resta < 0.05,
		"camminando il fuoco resta a %.2f m al massimo (meno di 0,8), fermo gli torna sopra (%.3f m); A ha fatto %.1f m" % [
		peggiore, resta, g.pianta().distance_to(partenza)])
	# Tab: B è a due metri
	var b := Gioco.giocatore("B")
	if Gioco.movimenti and Gioco.movimenti.has_method("libera"):
		Gioco.movimenti.libera("B")
	b.teletrasporta(Mondo.a_mondo("pt", g.pianta().x + 2.0, g.pianta().y, 0.02), Mondo.rot_y(90.0))
	await att.reale(0.4)
	var prima := rig.global_position
	var salto := 0.0
	Input.action_press("cambia_personaggio")
	await _fisica(3)
	Input.action_release("cambia_personaggio")
	var cambiato: bool = await att.finche(func() -> bool: return Gioco.mio() == "B" and rig.bersaglio == b, 2.0)
	t = 0.0
	while t < 0.8:
		await get_tree().process_frame
		t += get_process_delta_time()
		salto = maxf(salto, rig.global_position.distance_to(prima))
		prima = rig.global_position
	var da_b := rig.global_position.distance_to(_fuoco_voluto(b))
	att.ok(cambiato and da_b < 0.1 and salto < 0.35, "Tab: si controlla %s, la vista ci arriva in 0,8 s (a %.2f m) senza scatti (al più %.2f m in un fotogramma)" % [
		Gioco.mio(), da_b, salto])
	await att.controlla("A")
	await att.reale(1.0)
	att.ok(Gioco.mio() == "A" and rig.bersaglio == Gioco.giocatore("A"), "di nuovo A")


# ------------------------------------------------------------------------------------------------ 3. giro e zoom

func _giro_e_zoom() -> void:
	await att.metti("A", "pt", CORTILE.x, CORTILE.y, 90.0)
	await _vista(0)
	var passi := []
	await _evento(_tasto(KEY_X))
	passi.append(rig.quarto)
	await _evento(_tasto(KEY_X))
	passi.append(rig.quarto)
	await _evento(_tasto(KEY_Z))
	passi.append(rig.quarto)
	await _evento(_pulsante(JOY_BUTTON_RIGHT_SHOULDER))
	passi.append(rig.quarto)
	await _evento(_pulsante(JOY_BUTTON_LEFT_SHOULDER))
	passi.append(rig.quarto)
	await _evento(_tasto(KEY_Z))
	passi.append(rig.quarto)
	att.ok(passi == [1, 2, 1, 2, 1, 0], "X, X, Z, dorsale destro, dorsale sinistro, Z: viste %s (attese [1, 2, 1, 2, 1, 0])" % [passi])
	# lo scatto arriva in fretta e senza sbalzi
	await _evento(_tasto(KEY_X))
	await att.reale(0.6)
	att.ok(absf(angle_difference(rig.imbardata, TelecameraGiocatore.imbardata_di(1))) < 0.01,
		"lo scatto di 90° è finito in 0,6 s (imbardata %.1f°)" % rad_to_deg(rig.imbardata))
	await _vista(0)
	# il mouse non la gira (nemmeno con i pulsanti premuti)
	var imb := rig.imbardata
	for k in 5:
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(300, 120)
		m.velocity = Vector2(3000, 1200)
		m.button_mask = MOUSE_BUTTON_MASK_RIGHT if k % 2 == 0 else MOUSE_BUTTON_MASK_LEFT
		m.position = get_viewport().get_visible_rect().size * 0.5
		Input.parse_input_event(m)
		await _fotogrammi(2)
	await att.reale(0.3)
	att.ok(rig.quarto == 0 and is_equal_approx(rig.imbardata, imb) and is_equal_approx(rig.zoom, TelecameraGiocatore.ZOOM_INIZIALE),
		"il mouse che si muove non gira la vista né cambia lo zoom")
	await _rotella_premuta()
	# rotella: fino ai limiti, e non oltre
	var zooms := [rig.zoom]
	await _evento(_rotella(MOUSE_BUTTON_WHEEL_UP))
	zooms.append(rig.zoom)
	for k in 30:
		await _evento(_rotella(MOUSE_BUTTON_WHEEL_UP))
	zooms.append(rig.zoom)
	for k in 40:
		await _evento(_rotella(MOUSE_BUTTON_WHEEL_DOWN))
	zooms.append(rig.zoom)
	att.ok(is_equal_approx(zooms[1], TelecameraGiocatore.ZOOM_INIZIALE / TelecameraGiocatore.PASSO_ZOOM)
		and is_equal_approx(zooms[2], TelecameraGiocatore.ZOOM_MIN) and is_equal_approx(zooms[3], TelecameraGiocatore.ZOOM_MAX),
		"rotella: %.1f → %.2f (uno scatto), %.1f (in fondo, il minimo è %.0f), %.1f (in fondo all'altra parte, il massimo è %.0f)" % [
		zooms[0], zooms[1], zooms[2], TelecameraGiocatore.ZOOM_MIN, zooms[3], TelecameraGiocatore.ZOOM_MAX])
	await att.reale(0.8)
	att.ok(absf(_cam().size - TelecameraGiocatore.ZOOM_MAX) < 0.2, "la telecamera ci arriva (size %.1f)" % _cam().size)
	# + e −: uno scatto per pressione
	rig.zoom = TelecameraGiocatore.ZOOM_INIZIALE
	await _evento(_tasto(KEY_EQUAL))
	var dopo_piu := rig.zoom
	await _evento(_tasto(KEY_MINUS))
	await _evento(_tasto(KEY_MINUS))
	att.ok(is_equal_approx(dopo_piu, TelecameraGiocatore.ZOOM_INIZIALE / TelecameraGiocatore.PASSO_ZOOM)
		and is_equal_approx(rig.zoom, TelecameraGiocatore.ZOOM_INIZIALE * TelecameraGiocatore.PASSO_ZOOM),
		"«=» avvicina di uno scatto (%.2f), «−» allontana (%.2f)" % [dopo_piu, rig.zoom])
	await _vista(0)


## La rotella premuta: clic, trascinamento a destra e a sinistra, su e giù.
func _rotella_premuta() -> void:
	await _vista(0)
	var c := get_viewport().get_visible_rect().size * 0.5
	var px := TelecameraGiocatore.PIXEL_SCATTO
	var v := TelecameraGiocatore.VERSO_TRASCINA
	# un clic (premuta e lasciata, con un tremolio di 2 pixel): uno scatto come X
	await _mezzo(true, c)
	var p := await _trascina(c, Vector2(2, 1), 2.0)
	await _mezzo(false, p)
	att.ok(rig.quarto == 1, "rotella premuta e lasciata (2 px di tremolio): uno scatto come X (vista %d, attesa 1)" % rig.quarto)
	await _vista(0)
	# trascinata a destra di 2,5 scatti: due scatti nel verso di VERSO_TRASCINA, mentre la si trascina
	await _mezzo(true, c)
	p = await _trascina(c, Vector2(px * 0.6, 0))
	var dopo_poco := rig.quarto
	p = await _trascina(p, Vector2(px * 0.6, 0))
	var dopo_uno := rig.quarto
	p = await _trascina(p, Vector2(px * 1.3, 0))
	var dopo_due := rig.quarto
	# e indietro fin dove la si è premuta: si torna alla vista di partenza (anche lasciandola)
	p = await _trascina(p, Vector2(-px * 2.5, 0))
	var indietro := rig.quarto
	await _mezzo(false, p)
	var lasciata := rig.quarto
	var attesi := [0, posmod(v, 4), posmod(2 * v, 4), 0, 0]
	att.ok([dopo_poco, dopo_uno, dopo_due, indietro, lasciata] == attesi,
		"trascinata a destra di 0,6 / 1,2 / 2,5 scatti (%.0f px l'uno), poi indietro fino al punto di partenza, poi lasciata: viste %s (attese %s)" % [
		px, [dopo_poco, dopo_uno, dopo_due, indietro, lasciata], attesi])
	# a sinistra: il verso contrario
	await _vista(0)
	await _mezzo(true, c)
	p = await _trascina(c, Vector2(-px * 1.2, 0))
	await _mezzo(false, p)
	att.ok(rig.quarto == posmod(-v, 4), "trascinata a sinistra di 1,2 scatti: vista %d (attesa %d)" % [rig.quarto, posmod(-v, 4)])
	await _vista(0)
	# su e giù: niente, e lasciandola dopo essersi mossa non è un clic
	await _mezzo(true, c)
	p = await _trascina(c, Vector2(5, px * 3.0))
	p = await _trascina(p, Vector2(-5, -px * 2.0))
	await _mezzo(false, p)
	att.ok(rig.quarto == 0, "trascinata in su e in giù (e lasciata): la vista non gira (vista %d)" % rig.quarto)
	# il mouse che si muove con la rotella «premuta» ma senza la pressione (premuta fuori dalla finestra): niente
	await _trascina(c, Vector2(px * 2.5, 0))
	att.ok(rig.quarto == 0, "un trascinamento senza la pressione della rotella non gira la vista (vista %d)" % rig.quarto)
	# con i comandi spenti (un menu aperto) niente
	var g := Gioco.giocatore("A")
	g.comandi_attivi = false
	await _mezzo(true, c)
	await _mezzo(false, c)
	g.comandi_attivi = true
	att.ok(rig.quarto == 0, "con i comandi spenti la rotella premuta non gira la vista (vista %d)" % rig.quarto)
	await _vista(0)


# ------------------------------------------------------------------------------------------------ 4. il movimento

func _movimento() -> void:
	var g := Gioco.giocatore("A")
	var prove := [[["muovi_avanti"], "W", Vector2(0, 1)], [["muovi_destra"], "D", Vector2(1, 0)],
		[["muovi_indietro", "muovi_sinistra"], "S+A", Vector2(-1, -1)]]
	for q in 4:
		var errori := []
		for p in prove:
			await att.metti("A", "pt", CORTILE.x, CORTILE.y, 0.0)
			await _vista(q)
			var voluto: Vector3 = (_alto() * p[2].y + _destra() * p[2].x).normalized()
			var da := g.global_position
			_premi(p[0])
			await att.reale(0.5)
			_lascia()
			await att.reale(0.2)
			var fatto := g.global_position - da
			var corpo := g.davanti()
			if fatto.length() < 0.4 or absf(_gradi(fatto, voluto)) > 3.0 or absf(_gradi(corpo, voluto)) > 5.0:
				errori.append("%s: %.2f m a %.1f° dal voluto, il corpo a %.1f°" % [p[1], fatto.length(), _gradi(fatto, voluto), _gradi(corpo, voluto)])
		att.ok(errori.is_empty(), "vista %d: W in alto, D a destra, S+A in basso a sinistra sullo schermo; il corpo si gira da quella parte %s" % [q, errori])
	await _vista(0)


# ------------------------------------------------------------------------------------------------ 5. i piani

## [piano dei piedi, x, y, piani della struttura attesi, che cosa]
const VISTE_PIANI := [
	["s", 11.8, 20.0, ["s"], "il corridoio di servizio"],
	["pt", 30.0, 6.0, ["pt"], "la sala comune (nessun buco del solaio inquadrato)"],
	["pt", 3.5, 9.0, ["s", "pt"], "accanto alla scala S1 (il buco è inquadrato)"],
	["p1", 40.0, 40.0, ["pt", "p1"], "gli uffici"],
	["p1", 25.0, 4.4, ["pt", "p1"], "il ballatoio"],
	["t", 27.0, 6.0, ["pt", "p1", "t"], "i tetti"],
]


func _piani() -> void:
	var vis: Node = att.partita.get_node("Edificio/Visibilita")
	for v in VISTE_PIANI:
		if Gioco.movimenti and Gioco.movimenti.has_method("libera"):
			Gioco.movimenti.libera("A")
		await att.metti("A", v[0], v[1], v[2], 90.0)
		await _vista(0)
		await _fotogrammi(3)
		var cam := _cam()
		var struttura := _piani_in(vis.piani_struttura)
		var contenuto := _piani_in(vis.piani_contenuto)
		var maschera := []
		for q in Visibilita.PIANI:
			if cam.cull_mask & (int(Visibilita.STRUTTURA[q]) | int(Visibilita.CONTENUTO[q])):
				maschera.append(q)
		var sopra := false
		for q in Visibilita.PIANI:
			if float(Visibilita.QUOTA[q]) > float(Visibilita.QUOTA[v[0]]) and q in maschera:
				sopra = true
		att.ok(rig.piano_vista() == v[0] and struttura == v[3] and contenuto == v[3] and maschera == v[3] and not sopra,
			"%s (A al piano %s): si guarda %s, si disegnano %s (struttura %s, contenuto %s), nessun piano sopra" % [
			v[4], Gioco.giocatore("A").piano(), rig.piano_vista(), maschera, struttura, contenuto])


func _piani_in(d: Dictionary) -> Array:
	var out := []
	for q in Visibilita.PIANI:
		if d.get(q, false):
			out.append(q)
	return out


## Su e giù per la scala S1 (pt ↔ p1) a piccoli passi lungo il suo percorso: un solo cambio del piano guardato per
## verso, e le cose disegnate cambiano solo lì; poi avanti e indietro sul gradino del cambio, meno dell'isteresi:
## niente sfarfallio.
func _scala() -> void:
	var e: Node = att.partita.get_node("Edificio")
	var vis: Node = e.get_node("Visibilita")
	var linea: PackedVector3Array = e.percorso_collegamento("S1", "pt", "p1")
	att.ok(linea.size() >= 2, "il percorso della scala S1 (%d punti)" % linea.size())
	if linea.size() < 2:
		return
	var punti := _lungo_tutta(linea, 0.08)
	var g := Gioco.giocatore("A")
	if Gioco.movimenti and Gioco.movimenti.has_method("libera"):
		Gioco.movimenti.libera("A")
	for verso in ["su", "giù"]:
		var seq: Array = punti if verso == "su" else punti.duplicate()
		if verso == "giù":
			seq.reverse()
		var piani := []
		var disegnati := []
		var cambio := -1
		for i in seq.size():
			g.teletrasporta(seq[i] + Vector3.UP * 0.05, g.rotation.y)
			await _fisica(1)
			await _fotogrammi(1)
			if piani.is_empty() or piani.back() != rig.piano_vista():
				piani.append(rig.piano_vista())
				if piani.size() == 2:
					cambio = i
			var s := str(_piani_in(vis.piani_struttura))
			if disegnati.is_empty() or disegnati.back() != s:
				disegnati.append(s)
		var attesi := ["pt", "p1"] if verso == "su" else ["p1", "pt"]
		att.ok(piani == attesi and disegnati.size() <= 3, "scala S1 in %s (%d passi da 8 cm): piani guardati %s, piani disegnati %s" % [
			verso, seq.size(), piani, disegnati])
		# sul gradino del cambio: avanti e indietro di 2 passi (16 cm di strada, meno dell'isteresi in quota)
		if cambio > 2:
			var cambi := 0
			var ultimo := rig.piano_vista()
			for k in 10:
				var i := cambio - 2 if k % 2 == 0 else cambio
				g.teletrasporta(seq[i] + Vector3.UP * 0.05, g.rotation.y)
				await _fisica(2)
				await _fotogrammi(1)
				if rig.piano_vista() != ultimo:
					cambi += 1
					ultimo = rig.piano_vista()
			var dislivello := absf(seq[cambio].y - seq[cambio - 2].y)
			att.ok(cambi == 0, "scala S1 in %s: 10 volte avanti e indietro sul gradino del cambio (%.2f m di quota): %d cambi del piano guardato" % [
				verso, dislivello, cambi])


func _lungo_tutta(linea: PackedVector3Array, passo: float) -> Array:
	var out := []
	for i in range(1, linea.size()):
		var a := linea[i - 1]
		var b := linea[i]
		var n := maxi(1, ceili(a.distance_to(b) / passo))
		for k in n:
			out.append(a.lerp(b, float(k) / n))
	out.append(linea[linea.size() - 1])
	return out


# ------------------------------------------------------------------------------------------------ 6. i soffitti

func _soffitti() -> void:
	for v in [["s", 11.8, 10.0, "il corridoio di servizio con i condotti"], ["pt", 24.0, 6.0, "la sala comune"],
			["pt", 5.3, 17.0, "la mensa"], ["p1", 30.0, 35.2, "il corridoio degli uffici"], ["p1", 47.0, 25.0, "la sala ristoro"]]:
		if Gioco.movimenti and Gioco.movimenti.has_method("libera"):
			Gioco.movimenti.libera("A")
		await att.metti("A", v[0], v[1], v[2], 90.0)
		await _vista(0)
		await _fotogrammi(3)
		var cam := _cam()
		var taglio := rig.quota_taglio()
		var disegnate := 0
		var sopra := 0
		var tutte_sopra := 0
		var male := []
		for gi: GeometryInstance3D in _geometrie():
			if not gi.is_visible_in_tree() or gi.layers & cam.cull_mask == 0:
				continue
			disegnate += 1
			var box := gi.global_transform * gi.get_aabb()
			if box.end.y <= taglio + 0.01 or _oggetto(gi):
				continue
			sopra += 1
			if box.position.y > taglio:
				tutte_sopra += 1
			for m in _materiali(gi):
				if not _si_taglia(m):
					male.append("%s (%s)" % [str(gi.get_path()).trim_prefix(str(att.partita.get_path()) + "/"), _nome_shader(m)])
					break
		# le lampade sopra il taglio, accese vicino ad A, illuminano il piano guardato
		var lampade := 0
		var a := Gioco.giocatore("A").global_position
		for l: Light3D in att.partita.get_node("Edificio").find_children("*", "Light3D", true, false):
			if l.is_visible_in_tree() and l.global_position.y > taglio and absf(l.global_position.y - a.y) < 3.5 \
					and Vector2(l.global_position.x - a.x, l.global_position.z - a.z).length() < 10.0 \
					and l.light_cull_mask & int(Visibilita.STRUTTURA[v[0]]) != 0:
				lampade += 1
		att.ok(male.is_empty() and lampade > 0,
			"%s (taglio a %.2f m): %d cose disegnate, %d salgono sopra il taglio (%d tutte sopra: soffitti e appesi), tutte si tagliano %s; %d lampade accese sopra il taglio" % [
			v[3], taglio, disegnate, sopra, tutte_sopra, male.slice(0, 5), lampade])
		# quello che il taglio toglierebbe tutto (Visibilita.ALTI del piano guardato) non si disegna nemmeno; quello dei
		# piani sotto sì (dal primo piano, le lampade della sala comune)
		var alti := 0
		var alti_basso := 0
		for gi: GeometryInstance3D in _geometrie():
			if gi.layers == int(Visibilita.ALTI[v[0]]):
				alti += 1
				var box := gi.global_transform * gi.get_aabb()
				if box.position.y <= taglio:
					alti_basso += 1
		var sotto_ok := true
		for q in Visibilita.PIANI:
			if float(Visibilita.QUOTA[q]) < float(Visibilita.QUOTA[v[0]]) and cam.cull_mask & int(Visibilita.CONTENUTO[q]):
				sotto_ok = sotto_ok and cam.cull_mask & int(Visibilita.ALTI[q]) != 0
		att.ok(alti > 20 and alti_basso == 0 and cam.cull_mask & int(Visibilita.ALTI[v[0]]) == 0 and sotto_ok,
			"%s: %d cose del piano tutte sopra il taglio (%d che non lo sono) non si disegnano; quelle dei piani sotto disegnati sì: %s" % [
			v[3], alti, alti_basso, sotto_ok])


# ------------------------------------------------------------------------------------------------ 7. chi si taglia

func _chi_si_taglia() -> void:
	# edificio e arredi: materiali che si tagliano, con la testa dove attraversano un piano di taglio
	var conta := {"base": 0, "sezione": 0, "oggetti": 0}
	var male := []
	var senza_testa := []
	for gi: GeometryInstance3D in _geometrie():
		if _oggetto(gi):
			conta["oggetti"] += 1
			for m in _materiali(gi):
				if m != null and Stile.variante_di(m) != Stile.INTERO:
					male.append("%s: oggetto %s" % [gi.name, _nome_shader(m)])
			continue
		var box := gi.global_transform * gi.get_aabb()
		var attraversa := Stile.attraversa_taglio(box)
		var materiali := _materiali(gi)
		for s in materiali.size():
			var m: Material = materiali[s]
			if not _si_taglia(m):
				male.append("%s (%s)" % [str(gi.get_path()).trim_prefix(str(att.partita.get_path()) + "/"), _nome_shader(m)])
			elif Stile.variante_di(m) == Stile.SEZIONE:
				conta["sezione"] += 1
			else:
				conta["base"] += 1
				# (i vetri non hanno testa; nelle mesh fuse conta la superficie, non la mesh: i neon del soffitto stanno
				# tutti sopra il taglio anche se la mesh del pezzo di piano lo attraversa; le lampade hanno un materiale
				# loro, che il buio spegne, senza varianti: quelle gialle del cunicolo il taglio le attraversa, aperte)
				if attraversa and gi is MeshInstance3D and _nome_shader(m) != "cartone_trasparente" and box.size.y > 0.3 \
						and not m.resource_name.begins_with("Luce_") \
						and Stile.attraversa_taglio(_scatola_superficie(gi as MeshInstance3D, s)):
					senza_testa.append("%s/%s" % [gi.get_parent().name, gi.name])
	att.ok(male.is_empty(), "edificio e arredi si tagliano: %d superfici normali, %d con la testa (sezione), %d mesh di oggetti che non si tagliano %s" % [
		conta["base"], conta["sezione"], conta["oggetti"], male.slice(0, 6)])
	att.ok(senza_testa.is_empty(), "chi attraversa un piano di taglio ha la testa chiusa (%d senza: %s)" % [senza_testa.size(), senza_testa.slice(0, 6)])
	# persone (Popolazione), giocatori, oggetti: mai tagliati
	var radici := {"Popolazione": att.partita.get_node_or_null("Popolazione"), "Giocatori": att.partita.get_node_or_null("Giocatori"),
		"oggetti delle regole": att.partita.get_node_or_null("Regole/Oggetti/Vista")}
	for nome in radici:
		var r: Node = radici[nome]
		var n := 0
		var tagliati := []
		if r:
			for gi: GeometryInstance3D in r.find_children("*", "GeometryInstance3D", true, false):
				if gi.get_parent() is TelecameraGiocatore or String(gi.get_parent().name) == "Scorte" \
						or String(gi.get_parent().name) == "PortavassoiVuoto" or str(gi.get_path()).contains("/Scorte/"):
					continue        # la distesa color terra sotto il sotterraneo; le scorte sono arredi (qui sopra)
				for m in _materiali(gi):
					n += 1
					if m == null or Stile.variante_di(m) != Stile.INTERO:
						tagliati.append("%s (%s)" % [gi.name, _nome_shader(m)])
		att.ok(r != null and n > 0 and tagliati.is_empty(), "%s: %d superfici, nessuna si taglia %s" % [nome, n, tagliati.slice(0, 4)])
	# la sagoma: per ogni giocatore la sua, accesa solo per chi sta sul piano guardato
	await att.metti("A", "pt", 24.0, 6.0, 90.0)
	var piani := {"B": ["pt", 23.8, 1.2], "C": ["p1", 27.0, 4.4], "D": ["s", 11.8, 20.0]}
	for p in piani:
		if Gioco.movimenti and Gioco.movimenti.has_method("libera"):
			Gioco.movimenti.libera(p)
		Gioco.giocatore(p).teletrasporta(Mondo.a_mondo(piani[p][0], piani[p][1], piani[p][2], 0.02), Mondo.rot_y(90.0))
	await att.reale(0.4)
	var accese := {}
	var con_sagoma := true
	for p in ["A", "B", "C", "D"]:
		var g := Gioco.giocatore(p)
		accese[p] = bool(Stile.sagoma(g.colore()).get_shader_parameter("attiva"))
		for mi: MeshInstance3D in g.figura().find_children("*", "MeshInstance3D", true, false):
			var m := mi.get_active_material(0)
			if m == null or m.next_pass != Stile.sagoma(g.colore()):
				con_sagoma = false
	att.ok(con_sagoma and accese == {"A": true, "B": true, "C": false, "D": false},
		"i giocatori hanno la sagoma del loro colore, accesa solo sul piano guardato (pt): %s" % [accese])


# ------------------------------------------------------------------------------------------------ 8. a tiro

## [che cosa, id a tiro atteso, piano, x, y del posto davanti, direzione verso la cosa (gradi di pianta), viste]
const CASI_A_TIRO := [
	["il martello sul pannello dell'officina", "cont:officina_pannello_martello", "pt", 23.49, 43.3, 90.0, [0, 1, 2, 3]],
	["la squadra (19 cm a ovest del martello)", "cont:officina_pannello_squadra", "pt", 23.30, 43.3, 90.0, [1, 3]],
	["il trapano a mano (19 cm a est del martello)", "cont:officina_pannello_trapano_a_mano", "pt", 23.68, 43.3, 90.0, [0, 2]],
	["l'armadietto 1 della cella C4", "cont:cella_C4_armadietto_1", "pt", 24.45, 2.764, 180.0, [0, 1, 2, 3]],
	["la porta della cella C4", "porta:pt:48", "pt", 24.35, 4.6, 270.0, [0, 1, 2, 3]],
]


func _a_tiro() -> void:
	var g := Gioco.giocatore("A")
	for c in CASI_A_TIRO:
		var errori := []
		var rot := Mondo.rot_y(float(c[5]))
		var verso := Vector3.FORWARD.rotated(Vector3.UP, rot)
		for q in c[6]:
			if Gioco.movimenti and Gioco.movimenti.has_method("libera"):
				Gioco.movimenti.libera("A")
			# mezzo metro indietro, girato dall'altra parte
			var posto := Mondo.a_mondo(c[2], c[3], c[4], 0.02)
			g.teletrasporta(posto - verso * 0.5, rot + PI)
			await att.reale(0.3)
			await _vista(q)
			var tasti := _tasti_verso(verso)
			if tasti.is_empty():
				errori.append("vista %d: la direzione non è una di quelle della tastiera" % q)
				continue
			# i tasti finché si arriva al posto (al più 1 s), poi un colpetto alla volta se serve, come chi gioca
			_premi(tasti)
			var t := 0.0
			while t < 1.0 and (g.global_position - posto).slide(Vector3.UP).dot(verso) < -0.03:
				await get_tree().physics_frame
				t += get_physics_process_delta_time()
			_lascia()
			var trovato: bool = await att.finche(func() -> bool: return att.a_tiro() == c[1], 0.8)
			var colpi := 0
			while not trovato and colpi < 3:
				_premi(tasti)
				await att.reale(0.1)
				_lascia()
				colpi += 1
				trovato = await att.finche(func() -> bool: return att.a_tiro() == c[1], 0.8)
			if not trovato:
				errori.append("vista %d (tasti %s): a tiro «%s», A a %s, il corpo a %.0f° dalla cosa" % [q, "+".join(tasti), att.a_tiro(),
					g.pianta(), _gradi(g.davanti(), verso)])
				continue
			# fermo lì: girare la vista e cambiare zoom non cambia che cosa è a tiro
			for qq in 4:
				for z in [TelecameraGiocatore.ZOOM_MIN, TelecameraGiocatore.ZOOM_MAX]:
					await _vista(qq, z)
					await _fotogrammi(2)
					if att.a_tiro() != c[1]:
						errori.append("vista %d: girando la vista (%d, zoom %.0f) a tiro c'è «%s»" % [q, qq, z, att.a_tiro()])
		att.ok(errori.is_empty(), "%s: a tiro con i tasti nelle viste %s, e resta girando la vista e con lo zoom %s" % [c[0], c[6], errori])
	await _vista(0)
