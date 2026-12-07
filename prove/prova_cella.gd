## Scena di prova dello stile fumetto: la cella della prova di stile (prove/cella_prova.glb, fatta da
## asset/blender/prova_stile.py glb) con il sole della prova, la luce della plafoniera, l'ambiente e la passata a
## tutto schermo, vista dalla stessa camera di asset/prove-stile/2-fumetto.png.
##
## Lanciata normalmente mostra la cella (tasto 1: camera della prova, 2: terza persona; frecce: gira la camera).
## Con gli argomenti salva le immagini in asset/prove-stile/ (o nella cartella data) ed esce:
##     godot --path . --resolution 1600x1000 res://prove/prova_cella.tscn -- --scatta [cartella]
##     ... -- --tempi         misura il tempo di un fotogramma con e senza lo stile
##     ... -- --guarda x y z  bx by bz  file.png    salva la vista da (x, y, z) verso (bx, by, bz)
extends Node3D

const GLB := "res://prove/cella_prova.glb"
const USCITA := "res://asset/prove-stile"
const RIFERIMENTO := "res://asset/prove-stile/2-fumetto.png"

## Misure della cella (prova_stile.py, in metri; qui con Y in alto: x, z, -y di Blender).
const LX := 3.3
const LY := 3.5
const HC := 3.2

## Luci: il sole è la luce forte (toglie il tratteggio), la plafoniera quella debole (schiarisce e toglie solo
## l'incrociato: l'incrociato resta dove non arriva né l'una né l'altra).
const ENERGIA_SOLE := 0.34
const ENERGIA_PLAFONIERA := 0.08

var camera: Camera3D
var sole: DirectionalLight3D
var plafoniera: OmniLight3D
var cella: Node3D
var post: Node3D
var _camera_prova: Transform3D
var _dati: Dictionary


func _ready() -> void:
	cella = load(GLB).instantiate()
	add_child(cella)
	Fumetto.applica(cella)     # già fatto all'import: qui rimette i parametri se la tabella delle regole è cambiata
	# al chiuso il cielo non c'è: l'incrociato resta dove non arriva né il sole né la plafoniera
	RenderingServer.global_shader_parameter_set("fumetto_cielo", 0.0)
	_dati = extras_camera(GLB)
	camera = cella.find_children("*", "Camera3D", true, false)[0]
	imposta_camera(camera, _dati)
	_camera_prova = camera.global_transform
	camera.current = true
	post = load("res://stile/fumetto_camera.tscn").instantiate()
	camera.add_child(post)

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = load("res://stile/ambiente_fumetto.tres")
	add_child(we)

	sole = DirectionalLight3D.new()
	sole.name = "Sole"
	var d: Array = _dati.get("fumetto_sole", [-0.42, -0.72, -0.55])
	sole.look_at_from_position(Vector3.ZERO, Vector3(d[0], d[1], d[2]), Vector3.UP)
	sole.light_energy = ENERGIA_SOLE
	sole.shadow_enabled = true
	sole.shadow_bias = 0.03
	sole.shadow_normal_bias = 0.6
	sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sole.directional_shadow_max_distance = 30.0
	add_child(sole)

	plafoniera = OmniLight3D.new()
	plafoniera.name = "Plafoniera"
	plafoniera.position = Vector3(LX / 2.0, HC - 0.15, -LY / 2.0)
	plafoniera.light_energy = ENERGIA_PLAFONIERA
	plafoniera.light_color = Color(1.0, 0.95, 0.85)
	plafoniera.omni_range = 7.0
	plafoniera.omni_attenuation = 0.0
	plafoniera.shadow_enabled = true
	plafoniera.shadow_bias = 0.03
	plafoniera.shadow_normal_bias = 0.6
	add_child(plafoniera)

	var arg := OS.get_cmdline_user_args()
	if "--scatta" in arg:
		var i := arg.find("--scatta")
		var cartella := arg[i + 1] if i + 1 < arg.size() and not arg[i + 1].begins_with("--") else USCITA
		await scatta(cartella)
		get_tree().quit()
	elif "--tempi" in arg:
		await tempi()
		get_tree().quit()
	elif "--guarda" in arg:
		var v: Array[float] = []
		for k in 6:
			v.append(float(arg[arg.find("--guarda") + 1 + k]))
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.fov = 40.0
		camera.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), Vector3.UP)
		var im := await fotografa()
		im.save_png(arg[arg.find("--guarda") + 7])
		get_tree().quit()


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed:
		match evento.keycode:
			KEY_1:
				imposta_camera(camera, _dati)
				camera.global_transform = _camera_prova
			KEY_2:
				terza_persona()
			KEY_LEFT, KEY_RIGHT:
				var centro := Vector3(LX / 2.0, 1.0, -LY / 2.0)
				var a := deg_to_rad(4.0 if evento.keycode == KEY_LEFT else -4.0)
				camera.global_transform = Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * \
						Transform3D(Basis.IDENTITY, -centro) * camera.global_transform
				camera.global_position += centro


# ---------------------------------------------------------------- camera
## I dati della camera scritti da prova_stile.py negli "extras" del glTF (Godot non li importa: si leggono dal file).
static func extras_camera(percorso: String) -> Dictionary:
	var f := FileAccess.open(percorso, FileAccess.READ)
	if f == null:
		return {}
	f.seek(12)
	var n := f.get_32()
	f.get_32()
	var json = JSON.parse_string(f.get_buffer(n).get_string_from_utf8())
	if json is Dictionary and json.has("cameras"):
		return json["cameras"][0].get("extras", {})
	return {}


## La camera di Blender con lo spostamento dell'obiettivo: proiezione "frustum" con lo scostamento al piano vicino.
static func imposta_camera(c: Camera3D, dati: Dictionary) -> void:
	if dati.is_empty():
		return
	var vicino := 0.05
	var largo: float = vicino * float(dati["fumetto_sensore"]) / float(dati["fumetto_lente"])
	var s: Array = dati["fumetto_spostamento"]
	c.projection = Camera3D.PROJECTION_FRUSTUM
	c.keep_aspect = Camera3D.KEEP_WIDTH
	c.near = vicino
	c.far = 200.0
	c.size = largo
	c.frustum_offset = Vector2(s[0], s[1]) * largo


## Camera da gioco in terza persona dietro a Rosso (che guarda l'agente sulla porta), più vicina.
func terza_persona() -> void:
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = 55.0
	camera.near = 0.05
	var rosso := cella.find_child("M1_Rosso_Propri", true, false) as Node3D
	var p := rosso.global_position
	var avanti := rosso.global_basis.z.normalized()       # i personaggi guardano verso +Z (il -Y di Blender)
	avanti.y = 0.0
	avanti = avanti.normalized()
	var destra := avanti.cross(Vector3.UP)                # la sua destra
	var occhio := p - avanti * 1.25 + destra * 0.35 + Vector3.UP * 2.35
	camera.look_at_from_position(occhio, p + avanti * 1.6 + Vector3.UP * 0.9, Vector3.UP)


# ---------------------------------------------------------------- immagini
func fotografa() -> Image:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


func salva(im: Image, cartella: String, nome: String) -> void:
	var p := ProjectSettings.globalize_path(cartella.path_join(nome))
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	im.save_png(p)
	print("salvata ", p)


func scatta(cartella: String) -> void:
	# 1: la camera della prova
	imposta_camera(camera, _dati)
	camera.global_transform = _camera_prova
	var cella_im := await fotografa()
	salva(cella_im, cartella, "godot-1-cella.png")
	# il confronto con il render di Blender
	var rif := Image.load_from_file(ProjectSettings.globalize_path(RIFERIMENTO))
	if rif:
		rif.convert(Image.FORMAT_RGB8)
		salva(await Tavola.componi([rif, cella_im], ["Blender (2-fumetto.png)", "Godot 4.7 (godot-1-cella.png)"], 800, self),
				cartella, "godot-confronto.png")
	# 2: terza persona
	terza_persona()
	salva(await fotografa(), cartella, "godot-2-terza-persona.png")
	# 3: la camera si sposta un poco (gira di 3° attorno alla cella e scende di 15 cm): lo stesso pezzo nei due
	# fotogrammi, ritagliato attorno allo stesso punto del mondo
	imposta_camera(camera, _dati)
	camera.global_transform = _camera_prova
	var punto := Vector3(1.3, 0.0, -1.15)      # il pavimento nell'ombra di Rosso
	var a := await fotografa()
	var pa := camera.unproject_position(punto)
	var centro := Vector3(LX / 2.0, 0.0, -LY / 2.0)
	camera.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(3.0)), centro) * \
			Transform3D(Basis.IDENTITY, -centro) * camera.global_transform
	camera.global_position += Vector3(0.0, -0.15, 0.0)
	var b := await fotografa()
	var pb := camera.unproject_position(punto)
	var lato := 240
	var ra := a.get_region(Rect2i(Vector2i(pa) - Vector2i(lato / 2, lato / 2), Vector2i(lato, lato)))
	var rb := b.get_region(Rect2i(Vector2i(pb) - Vector2i(lato / 2, lato / 2), Vector2i(lato, lato)))
	for r in [ra, rb]:
		r.resize(lato * 3, lato * 3, Image.INTERPOLATE_NEAREST)
	salva(await Tavola.componi([ra, rb], ["fotogramma 1", "camera girata di 3° e abbassata di 15 cm"], lato * 3, self),
			cartella, "godot-3-movimento.png")
	camera.global_transform = _camera_prova


# ---------------------------------------------------------------- tempi
## Tempo medio di un fotogramma con lo stile e senza (materiali StandardMaterial3D dello stesso colore, niente
## passata a tutto schermo), alla stessa risoluzione. Su lavapipe (Vulkan sulla CPU) conta solo il rapporto.
func tempi() -> void:
	imposta_camera(camera, _dati)
	camera.global_transform = _camera_prova
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var con := await _misura(40)
	post.visible = false
	var solo_materiali := await _misura(40)
	var standard := {}
	var originali := []
	for mi in cella.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.mesh.surface_get_material(i)
			originali.append([mi, i, m])
			if m is ShaderMaterial:
				if not standard.has(m):
					var s := StandardMaterial3D.new()
					s.albedo_color = m.get_shader_parameter("colore")
					standard[m] = s
				mi.set_surface_override_material(i, standard[m])
	var env: Environment = (get_node("WorldEnvironment") as WorldEnvironment).environment.duplicate()
	env.ambient_light_color = Color(0.75, 0.73, 0.69)
	env.ambient_light_energy = 1.0
	$WorldEnvironment.environment = env
	var senza := await _misura(40)
	var v := get_viewport().get_visible_rect().size
	print("TEMPI %dx%d: con lo stile %.1f ms (senza la passata %.1f ms), senza lo stile %.1f ms, rapporto %.2f" % [
			v.x, v.y, con, solo_materiali, senza, con / senza])


func _misura(n: int) -> float:
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var t0 := Time.get_ticks_usec()
	for i in n:
		await RenderingServer.frame_post_draw
	return (Time.get_ticks_usec() - t0) / 1000.0 / n
