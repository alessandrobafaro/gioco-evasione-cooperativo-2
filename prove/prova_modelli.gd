## Prova della conversione automatica: una fila di asset diversi presi da asset/modelli/ (importati dal plugin
## addons/stile_fumetto, quindi già nello stile), ognuno su un tondo di cemento, col sole di lato.
##
## Lanciata normalmente mostra gli asset uno alla volta (frecce: il precedente e il seguente).
## Con gli argomenti salva la tavola asset/prove-stile/godot-4-modelli.png (o nella cartella data) ed esce:
##     godot --path . --resolution 1600x1000 res://prove/prova_modelli.tscn -- --scatta [cartella]
extends Node3D

const USCITA := "res://asset/prove-stile"

## [nome sotto l'immagine, file, nodo da mostrare ("" = tutto il file)]
const MODELLI := [
	["A6 porta blindata", "res://asset/modelli/A6-porta-blindata.glb", ""],
	["B2 armadietto", "res://asset/modelli/B2-armadietto-cella.glb", "B2_Armadietto"],
	["I4 estintore", "res://asset/modelli/I4-estintore-cartelli.glb", "I4_Estintore"],
	["L1 chiave", "res://asset/modelli/L1-chiave.glb", ""],
	["C7 furgone", "res://asset/modelli/C7-furgone.glb", ""],
	["A10 vetro blindato", "res://asset/modelli/A10-vetro-blindato.glb", ""],
	["M3 direttore (FBX)", "res://asset/modelli/personaggi/M3_Direttore.fbx", ""],
]

## da dove si guarda (davanti, a destra, dall'alto) e quanto è largo ogni ritaglio della tavola
const VERSO_CAMERA := Vector3(0.5, 0.5, 1.0)
const LARGO_RITAGLIO := 760

var camera: Camera3D
var sole: DirectionalLight3D
var base: MeshInstance3D
var modelli: Array[Node3D] = []
var _attuale := 0


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 30.0
	camera.near = 0.02
	camera.far = 500.0
	add_child(camera)
	camera.add_child(load("res://stile/fumetto_camera.tscn").instantiate())
	camera.current = true

	var we := WorldEnvironment.new()
	we.environment = load("res://stile/ambiente_fumetto.tres")
	add_child(we)

	sole = DirectionalLight3D.new()
	# il sole da davanti a sinistra: il fianco destro degli asset resta in ombra e si vede il tratteggio
	sole.look_at_from_position(Vector3.ZERO, Vector3(0.6, -0.62, -0.5), Vector3.UP)
	sole.light_energy = 0.34
	sole.shadow_enabled = true
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sole)

	# il tondo di cemento sotto agli asset: un modulo dell'edificio come gli altri (nome "pavimento")
	base = MeshInstance3D.new()
	base.name = "pavimento_tondo"
	var cil := CylinderMesh.new()
	cil.top_radius = 1.0
	cil.bottom_radius = 1.0
	cil.height = 0.04
	cil.radial_segments = 96
	var cemento := StandardMaterial3D.new()
	cemento.resource_name = "M_cemento"
	cemento.albedo_color = Color(0.78, 0.76, 0.72)
	base.mesh = cil
	base.material_override = cemento
	add_child(base)
	Fumetto.applica(base)

	var convertiti := 0
	for m in MODELLI:
		var scena: Node3D = load(m[1]).instantiate()
		add_child(scena)
		if m[2] != "":
			for figlio in scena.get_children():
				if figlio is Node3D and figlio.name != m[2]:
					(figlio as Node3D).visible = false
		convertiti += Fumetto.applica(scena)     # già fatto all'import: qui conta solo se le regole sono cambiate
		scena.visible = false
		modelli.append(scena)
	print("materiali convertiti adesso (0 = tutti già convertiti all'import): ", convertiti)

	var arg := OS.get_cmdline_user_args()
	if "--scatta" in arg:
		var i := arg.find("--scatta")
		var cartella := arg[i + 1] if i + 1 < arg.size() and not arg[i + 1].begins_with("--") else USCITA
		await scatta(cartella)
		get_tree().quit()
	else:
		mostra(0)


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed:
		if evento.keycode == KEY_RIGHT:
			mostra((_attuale + 1) % modelli.size())
		elif evento.keycode == KEY_LEFT:
			mostra((_attuale + modelli.size() - 1) % modelli.size())


## Mostra solo l'asset i, appoggiato sul tondo, e gli punta la camera addosso.
func mostra(i: int) -> void:
	_attuale = i
	for k in modelli.size():
		modelli[k].visible = k == i
	var m := modelli[i]
	m.position = Vector3.ZERO
	var box := scatola(m)
	m.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
	box = scatola(m)
	var raggio := box.size.length() * 0.5
	var largo_base := maxf(box.size.x, box.size.z) * 0.5 + raggio * 0.6
	base.scale = Vector3(largo_base, 1.0, largo_base)
	base.position = Vector3(0.0, -0.02, 0.0)
	# la distanza per far stare la sfera attorno all'asset nel ritaglio (più stretto dell'altezza)
	var aspetto := float(LARGO_RITAGLIO) / get_viewport().get_visible_rect().size.y
	var mezzo := atan(tan(deg_to_rad(camera.fov * 0.5)) * minf(aspetto, 1.0))
	var distanza := raggio / sin(mezzo) * 1.08
	var centro := box.get_center()
	camera.look_at_from_position(centro + VERSO_CAMERA.normalized() * distanza, centro, Vector3.UP)
	sole.directional_shadow_max_distance = distanza + raggio * 4.0


## La scatola (nel mondo) delle mesh visibili sotto un nodo.
func scatola(n: Node3D) -> AABB:
	var box := AABB()
	var prima := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var b := mi.global_transform * mi.get_aabb()
		box = b if prima else box.merge(b)
		prima = false
	return box


func scatta(cartella: String) -> void:
	var immagini := []
	var nomi := []
	for i in modelli.size():
		mostra(i)
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var x := (im.get_width() - LARGO_RITAGLIO) / 2
		immagini.append(im.get_region(Rect2i(x, 0, LARGO_RITAGLIO, im.get_height())))
		nomi.append(MODELLI[i][0])
	var tavola: Image = await Tavola.componi(immagini, nomi, 480, self)
	var p := ProjectSettings.globalize_path(cartella.path_join("godot-4-modelli.png"))
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	tavola.save_png(p)
	print("salvata ", p)
