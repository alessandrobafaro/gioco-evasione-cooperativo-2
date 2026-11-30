extends Node3D
## Vetrina dello stile: ogni modello su un plastico (pavimento e due muri, come le anteprime di Blender), inquadrato
## come l'anteprima, fotografato e affiancato all'anteprima di asset/anteprime/. Esce in foto/stile/.
##   strumenti/foto.sh res://test/stile/vetrina.tscn                    tutti i modelli dell'elenco, al sole
##   strumenti/foto.sh res://test/stile/vetrina.tscn -- B2 C4            solo questi
##   ... -- --interno   oppure   -- --buio                               luce da interno (lampada) o buio

# modello, anteprima (senza .png), azimut, quota
const ELENCO := [
	["B1-letto-a-castello", "B1-letto-a-castello", 38, 20],
	["B2-armadietto-cella", "B2-armadietto-cella", 30, 18],
	["B3-tavolo-cella", "B3-tavolo-cella", 30, 20],
	["B4-bagno-cella", "B4-bagno-cella", 30, 20],
	["B6-tavolo-sala-comune", "B6-tavolo-sala-comune", 30, 25],
	["B9-carrello-biancheria", "B9-carrello-biancheria", 30, 22],
	["C1-tavolo-mensa", "C1-tavolo-mensa", 30, 22],
	["C4-armadio-coltelli", "C4-armadio-coltelli-chiuso", 30, 18],
	["C7-furgone", "C7-furgone-chiuso", 35, 18],
	["D1-banco-falegname", "D1-banco-falegname", 30, 22],
	["E3-biblioteca", "E3-biblioteca", 30, 18],
	["F1-console-controllo", "F1-console-controllo", 30, 22],
	["F17-frigo-ristoro", "F17-frigo-ristoro-chiuso", 30, 18],
	["G3-lavanderia", "G3-lavanderia", 30, 20],
	["G7-gruppo-elettrogeno", "G7-gruppo-elettrogeno", 30, 20],
	["I4-estintore-cartelli", "I4-estintore-cartelli", 25, 15],
	["L3-attrezzi", "L3-attrezzi", 30, 35],
	["A3-porta-cella", "A3-porta-cella-chiusa", 30, 15],
	["A5-porta-sbarre", "A5-porta-sbarre-chiusa", 30, 15],
	["M2-agente", "M2-agente", 25, 10],
	["B7-box-agenti", "B7-box-agenti", 30, 20],
	["E1-infermeria-letti", "E1-infermeria-letti", 30, 20],
]

const LATO := Vector2i(1200, 1100)

var _modo := "sole"


func _ready() -> void:
	var scelti: Array = []
	for a in OS.get_cmdline_user_args():
		if a == "--interno":
			_modo = "interno"
		elif a == "--buio":
			_modo = "buio"
		elif a == "--diagnosi":
			Stile.contorni().material_override.set_shader_parameter("diagnosi", true)
		elif a == "--senza-msaa":
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		else:
			scelti.append(a)
	get_window().size = LATO
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto/stile"))
	add_child(Stile.ambiente())
	var sole := Stile.sole()
	add_child(sole)
	if _modo != "sole":
		sole.visible = false
	Stile.imposta_buio(_modo == "buio")
	var cam := Camera3D.new()
	cam.fov = rad_to_deg(2.0 * atan(12.0 / 50.0))     # 50 mm, sensore di Blender 36 × 24 → lato verticale
	add_child(cam)
	cam.make_current()
	var fatte: Array[Image] = []
	for voce in ELENCO:
		if not scelti.is_empty() and not scelti.any(func(s): return String(voce[0]).begins_with(s)):
			continue
		var c := await _fotografa(voce, cam)
		if c:
			fatte.append(c)
	# tavola con tutti i confronti (anteprima a sinistra, gioco a destra), due per riga
	if fatte.size() > 1:
		var w := 800
		var h := int(w * fatte[0].get_height() / float(fatte[0].get_width()))
		var tav := Image.create(w * 2, h * ((fatte.size() + 1) / 2), false, Image.FORMAT_RGB8)
		tav.fill(Color("#DCE2E6"))
		for i in fatte.size():
			var im: Image = fatte[i]
			im.resize(w, h, Image.INTERPOLATE_LANCZOS)
			tav.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i((i % 2) * w, (i / 2) * h))
		var rm := "compat" if Stile.compatibility() else "fplus"
		tav.save_png("res://foto/stile/tavola-%s-%s.png" % [_modo, rm])
	get_tree().quit()


func _fotografa(voce: Array, cam: Camera3D) -> Image:
	var scena := Node3D.new()
	add_child(scena)
	var m := Stile.modello(voce[0])
	scena.add_child(m)
	var box := _ingombro(m)
	_plastico(scena, box)
	if _modo == "interno":
		var l := Stile.lampada(6.0)
		l.position = Vector3(box.get_center().x + 0.4, 2.9, box.get_center().z + 1.2)
		scena.add_child(l)
	_inquadra(cam, box, float(voce[2]), float(voce[3]))
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var foto := get_viewport().get_texture().get_image()
	foto.convert(Image.FORMAT_RGB8)
	var nome := "%s-%s-%s" % [voce[0], _modo, "compat" if Stile.compatibility() else "fplus"]
	foto.save_png("res://foto/stile/%s.png" % nome)
	# affiancata all'anteprima
	var doppia: Image = null
	var ante := Image.load_from_file(ProjectSettings.globalize_path("res://") + "../asset/anteprime/%s.png" % voce[1])
	if ante:
		ante.convert(Image.FORMAT_RGB8)
		ante.resize(int(ante.get_width() * LATO.y / float(ante.get_height())), LATO.y)
		doppia = Image.create(ante.get_width() + foto.get_width(), LATO.y, false, Image.FORMAT_RGB8)
		doppia.blit_rect(ante, Rect2i(Vector2i.ZERO, ante.get_size()), Vector2i.ZERO)
		doppia.blit_rect(foto, Rect2i(Vector2i.ZERO, foto.get_size()), Vector2i(ante.get_width(), 0))
		doppia.resize(doppia.get_width() / 2, doppia.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		doppia.save_png("res://foto/stile/confronto-%s.png" % nome)
	print("foto: ", nome)
	scena.queue_free()
	await get_tree().process_frame
	return doppia


func _ingombro(n: Node) -> AABB:
	var box := AABB()
	var primo := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		box = b if primo else box.merge(b)
		primo = false
	return box


## Pavimento a lastra e muri a nord (dietro, −Z) e a ovest (−X), con lo zoccolo verde: il plastico delle anteprime.
func _plastico(scena: Node3D, box: AABB) -> void:
	var x0 := box.position.x - 0.35
	var x1 := box.end.x + 0.6
	var z0 := box.position.z - 0.02
	var z1 := box.end.z + 0.9
	var alto := maxf(2.3, box.end.y + 0.3)
	_scatola(scena, Vector3(x0 - 0.12, -0.08, z0 - 0.12), Vector3(x1, 0.0, z1), "pavimento")
	_scatola(scena, Vector3(x0 - 0.12, 0.0, z0 - 0.12), Vector3(x1, alto, z0), "intonaco")
	_scatola(scena, Vector3(x0 - 0.12, 0.0, z0), Vector3(x0, alto, z1), "intonaco")
	_scatola(scena, Vector3(x0, 0.0, z0), Vector3(x1, 1.2, z0 + 0.006), "zoccolo")
	_scatola(scena, Vector3(x0, 0.0, z0), Vector3(x0 + 0.006, 1.2, z1), "zoccolo")


func _scatola(scena: Node3D, a: Vector3, b: Vector3, colore: String) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = (b - a).abs()
	mi.mesh = bm
	mi.position = (a + b) / 2.0
	mi.material_override = Stile.materiale_palette(colore)
	scena.add_child(mi)


## Come C.inquadra dell'anteprima: azimut 0 = dal davanti del modello (+Z), cresce verso +X; quota sopra l'orizzonte.
func _inquadra(cam: Camera3D, box: AABB, azimut: float, quota: float) -> void:
	var a := deg_to_rad(azimut)
	var q := deg_to_rad(quota)
	var dir := Vector3(sin(a) * cos(q), sin(q), cos(a) * cos(q))
	var centro := box.get_center()
	var raggio := box.size.length() * 0.5
	var d := raggio / sin(deg_to_rad(cam.fov) * 0.5) * 1.05
	cam.position = centro + dir * d
	cam.look_at(centro, Vector3.UP)
	cam.near = 0.05
	cam.far = 200.0
