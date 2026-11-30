extends Node3D
## Fotografie dell'edificio da guardare a occhio: ogni piano dall'alto (con i piani di sopra nascosti) e viste ad
## altezza d'uomo. Uso: strumenti/foto.sh res://test/edificio/foto_edificio.tscn [-- nome1 nome2 …]
## Le immagini vanno in res://foto/edificio_<nome>.png. Senza nomi le fa tutte.

const SCATTI := {
	# nome: [tipo, piani nascosti, posizione o centro, guarda, (luci)]
	"pianta_s": ["alto", ["pt", "p1", "t"], Vector3(27, 0, 22), 50.0],
	"pianta_pt": ["alto", ["p1", "t"], Vector3(27, 0, 22), 50.0],
	"pianta_p1": ["alto", ["t"], Vector3(27, 0, 22), 50.0],
	"pianta_t": ["alto", [], Vector3(27, 0, 22), 50.0],
	"esterno_sudest": ["vista", [], Vector3(78, 28, 72), Vector3(27, 0, 22)],
	"esterno_nordovest": ["vista", [], Vector3(-22, 24, -20), Vector3(27, 2, 22)],
	"strada_portone": ["vista", [], Vector3(46.5, 1.6, 50.5), Vector3(50, 1.4, 44)],
	"sala_comune": ["vista", [], Vector3(14.2, 1.6, 6.6), Vector3(30, 2.6, 6.0)],
	"sala_comune_alto": ["vista", [], Vector3(40.2, 5.1, 4.4), Vector3(24, 2.0, 6.5)],
	"corridoio_ala_b": ["vista", [], Vector3(11.8, 1.6, 13.0), Vector3(11.8, 1.2, 33)],
	"corridoio_ala_d": ["vista", [], Vector3(14.5, 1.6, 35.2), Vector3(40, 1.2, 35.2)],
	"cella": ["vista", [], Vector3(25.0, 1.6, 0.8), Vector3(25.0, 1.0, 5.5)],
	"mensa": ["vista", [], Vector3(9.8, 1.6, 13.0), Vector3(2.0, 1.0, 21.0)],
	"sotterraneo": ["vista", [], Vector3(11.8, -1.9, 6.0), Vector3(11.8, -2.4, 30)],
	"arrivo_scivolo": ["vista", [], Vector3(6.0, -1.9, 9.0), Vector3(9.8, -2.5, 11.3)],
	"biancheria": ["vista", [], Vector3(6.0, 1.6, 9.0), Vector3(10.0, 0.9, 11.3)],
	"generatore": ["vista", [], Vector3(12.4, -1.9, 33.6), Vector3(9.0, -3.2, 35.6)],
	"cunicolo": ["vista", [], Vector3(13.0, -4.25, 35.2), Vector3(40, -4.6, 35.0)],
	"cunicolo_bivio": ["vista", [], Vector3(27.0, -4.3, 35.4), Vector3(27.0, -4.0, 30.3)],
	"pozzo_portineria": ["vista", [], Vector3(48.45, -5.0, 35.45), Vector3(48.9, 0.0, 34.9)],
	"inferriata_portineria": ["vista", [], Vector3(43.6, 1.6, 35.6), Vector3(46.0, 1.3, 35.2)],
	"porta_generatore": ["vista", [], Vector3(6.2, -1.9, 36.6), Vector3(8.4, -1.4, 35.2)],
	"portineria": ["vista", [], Vector3(46.6, 1.6, 37.8), Vector3(48.7, 0.0, 35.0)],
	"atrio": ["vista", [], Vector3(48.7, 1.6, 39.4), Vector3(50.0, 1.2, 44.0)],
	"scala_s1": ["vista", [], Vector3(4.4, 1.6, 6.0), Vector3(2.0, 1.0, 10.5)],
	"scala_s3": ["vista", [], Vector3(51.4, 1.6, 38.2), Vector3(52.0, 1.5, 35.0)],
	"tetto_basso": ["vista", [], Vector3(10.5, 5.2, 42.5), Vector3(5, 3.5, 20)],
	"su_sala_comune": ["vista", [], Vector3(16.0, 1.5, 7.6), Vector3(24.0, 5.2, 5.6)],
	"su_corridoio": ["vista", [], Vector3(11.6, 1.4, 13.2), Vector3(11.9, 3.0, 23.0)],
	"su_cella": ["vista", [], Vector3(25.2, 1.4, 3.4), Vector3(25.2, 3.0, 0.6)],
	"su_mensa": ["vista", [], Vector3(9.6, 1.4, 21.6), Vector3(4.0, 3.4, 14.0)],
	"su_docce": ["vista", [], Vector3(9.6, 1.5, 4.9), Vector3(3.0, 2.6, 1.0)],
	"su_lavanderia": ["vista", [], Vector3(9.2, -2.0, 23.6), Vector3(3.0, -0.4, 13.0)],
	"su_ufficio": ["vista", [], Vector3(36.0, 5.0, 43.2), Vector3(42.0, 6.4, 37.5)],
	"buio_corridoio": ["vista", [], Vector3(11.8, 1.6, 13.0), Vector3(11.8, 1.2, 33), "buio"],
	"buio_portineria": ["vista", [], Vector3(46.5, 1.6, 34.7), Vector3(48.65, 1.0, 38.6), "buio"],
	"buio_cunicolo": ["vista", [], Vector3(13.0, -4.25, 35.2), Vector3(40, -4.6, 35.0), "buio"],
}

var edificio: Node3D
var camera: Camera3D
var sole: DirectionalLight3D
var ambiente: WorldEnvironment


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	edificio = (load("res://scene/edificio.tscn") as PackedScene).instantiate()
	add_child(edificio)
	print("edificio costruito in ", Time.get_ticks_msec() - t0, " ms")
	ambiente = WorldEnvironment.new()
	var env := Environment.new()
	var cielo := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color("#7FA8D6")
	mat.sky_horizon_color = Color("#DCE6EE")
	mat.ground_horizon_color = Color("#C9C2B2")
	mat.ground_bottom_color = Color("#6E6A62")
	cielo.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#B8C2CC")
	env.ambient_light_energy = 0.35
	ambiente.environment = env
	add_child(ambiente)
	sole = DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-55, -35, 0)
	sole.light_energy = 1.1
	sole.shadow_enabled = true
	sole.directional_shadow_max_distance = 120.0
	add_child(sole)
	camera = Camera3D.new()
	camera.far = 400.0
	add_child(camera)
	camera.make_current()
	await _scatta_tutti()
	get_tree().quit()


func _scatta_tutti() -> void:
	var nomi: Array = []
	for a in OS.get_cmdline_user_args():
		if SCATTI.has(a):
			nomi.append(a)
	if nomi.is_empty():
		nomi = SCATTI.keys()
	for nome in nomi:
		await _scatta(nome, SCATTI[nome])


func _scatta(nome: String, s: Array) -> void:
	for p in ["s", "pt", "p1", "t"]:
		(edificio.get_node("Piano_" + p) as Node3D).visible = not (p in s[1])
	var buio: bool = s.size() > 4 and s[4] == "buio"
	if s[0] == "alto":
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = s[3]
		var c: Vector3 = s[2]
		camera.position = c + Vector3(0, 60, 0)
		camera.look_at(c, Vector3(0, 0, -1))
		sole.rotation_degrees = Vector3(-70, -25, 0)
		sole.light_energy = 0.75
		sole.shadow_enabled = false
		ambiente.environment.ambient_light_energy = 0.25
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 70.0
		camera.position = s[2]
		camera.look_at(s[3], Vector3.UP)
		sole.rotation_degrees = Vector3(-55, -35, 0)
		sole.light_energy = 1.1
		sole.shadow_enabled = true
		ambiente.environment.ambient_light_energy = 0.06 if buio else 0.35
	edificio.imposta_buio(buio)
	for i in 4:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("res://foto")
	img.save_png("res://foto/edificio_%s.png" % nome)
	print("foto: ", nome)
