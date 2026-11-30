extends Node3D
## Fotografie degli arredi, da guardare a occhio:  strumenti/foto.sh res://test/arredi/foto_arredi.tscn
## (argomenti dopo --: i nomi delle foto da fare; senza argomenti le fa tutte). Le salva in res://foto/arredi_*.png.
##
## Per vedere le stanze disegna da sé muri e pavimenti come scatole (prese da piante.json: l'edificio vero lo fa un
## altro modulo). Nelle viste dall'alto sopra tutto ci sono, in rosso, gli ingombri della pianta (classe f) e, in blu,
## quelli che vengono solo dalle tavole di dettaglio: i modelli devono starci dentro.

const ALTEZZA := 3.2

## nome → [piano, occhio (x, quota sul pavimento, y), punto guardato (x, quota, y)]
const VISTE := {
	"cella": ["pt", Vector3(26.7, 1.65, 3.55), Vector3(24.3, 0.7, 0.6)],
	"cella_sud": ["pt", Vector3(26.7, 1.65, 8.45), Vector3(24.3, 0.7, 11.4)],
	"sala_comune": ["pt", Vector3(13.6, 1.7, 7.7), Vector3(24.0, 0.6, 5.6)],
	"docce": ["pt", Vector3(10.2, 1.7, 5.2), Vector3(4.0, 0.7, 1.0)],
	"biancheria": ["pt", Vector3(5.4, 1.7, 8.4), Vector3(8.8, 0.6, 11.2)],
	"mensa": ["pt", Vector3(10.1, 1.8, 12.5), Vector3(4.0, 0.5, 18.5)],
	"cucina": ["pt", Vector3(10.1, 1.8, 29.6), Vector3(3.5, 0.8, 24.5)],
	"dispensa": ["pt", Vector3(0.8, 1.7, 30.5), Vector3(8.0, 0.8, 33.0)],
	"baia": ["pt", Vector3(7.9, 1.8, 34.6), Vector3(3.0, 0.8, 41.0)],
	"officina": ["pt", Vector3(13.6, 1.8, 36.9), Vector3(22.0, 0.8, 41.5)],
	"gabbia": ["pt", Vector3(20.5, 1.7, 39.2), Vector3(24.5, 1.4, 43.6)],
	"visite": ["pt", Vector3(40.5, 1.8, 43.4), Vector3(32.0, 0.6, 38.5)],
	"controllo": ["pt", Vector3(45.6, 1.8, 43.5), Vector3(42.5, 0.8, 38.5)],
	"portineria": ["pt", Vector3(49.0, 1.8, 34.5), Vector3(46.8, 0.6, 37.8)],
	"atrio": ["pt", Vector3(47.0, 1.8, 39.0), Vector3(52.5, 0.7, 43.0)],
	"infermeria": ["pt", Vector3(48.6, 1.8, 21.6), Vector3(45.0, 0.6, 14.0)],
	"degenza": ["pt", Vector3(49.5, 1.8, 21.6), Vector3(52.0, 0.6, 13.0)],
	"biblioteca": ["pt", Vector3(43.8, 1.8, 28.6), Vector3(50.0, 0.6, 24.0)],
	"matricola": ["pt", Vector3(43.8, 1.8, 29.4), Vector3(51.0, 0.6, 32.5)],
	"posta": ["pt", Vector3(44.0, 1.8, 5.2), Vector3(51.0, 0.8, 1.5)],
	"spaccio": ["pt", Vector3(48.6, 1.8, 6.2), Vector3(45.5, 0.8, 11.0)],
	"ristoro": ["p1", Vector3(44.0, 1.8, 33.5), Vector3(50.0, 0.6, 26.0)],
	"ristoro_cucinotto": ["p1", Vector3(46.0, 1.7, 28.8), Vector3(52.0, 0.9, 24.0)],
	"spogliatoio": ["p1", Vector3(44.0, 1.8, 16.9), Vector3(51.0, 0.8, 21.0)],
	"armeria": ["p1", Vector3(43.9, 1.8, 14.2), Vector3(52.0, 0.8, 14.2)],
	"sala_controllo": ["p1", Vector3(49.0, 1.8, 5.3), Vector3(46.0, 0.6, 1.0)],
	"uffici": ["p1", Vector3(35.0, 1.8, 36.8), Vector3(44.0, 0.6, 42.0)],
	"direttore": ["p1", Vector3(29.6, 1.8, 36.8), Vector3(23.0, 0.6, 41.5)],
	"bagni_p1": ["p1", Vector3(48.6, 1.7, 43.5), Vector3(51.5, 0.6, 39.0)],
	"comandante": ["p1", Vector3(5.8, 1.75, 14.2), Vector3(1.5, 0.6, 13.6)],
	"lavanderia": ["s", Vector3(10.1, 1.8, 12.6), Vector3(4.0, 0.5, 19.0)],
	"lavanderia_carrelli": ["s", Vector3(4.5, 1.7, 19.5), Vector3(9.5, 0.6, 21.5)],
	"centrale": ["s", Vector3(10.0, 1.8, 5.1), Vector3(3.0, 1.0, 1.5)],
	"contatori": ["s", Vector3(11.8, 1.7, 3.5), Vector3(11.8, 1.0, 0.3)],
	"generatore": ["s", Vector3(7.9, 1.8, 43.4), Vector3(2.5, 0.8, 38.0)],
	"deposito": ["s", Vector3(10.0, 1.8, 33.5), Vector3(3.0, 0.8, 26.0)],
	"isolamento": ["s", Vector3(13.6, 1.7, 6.6), Vector3(23.0, 0.7, 10.0)],
	"isolamento_cella": ["s", Vector3(16.0, 1.6, 4.2), Vector3(13.8, 0.5, 1.0)],
}

var _piante := {}
var _arredi: Node
var _cam: Camera3D
var _contenitori := {}      # piano → Node3D con muri e pavimento
var _sole: DirectionalLight3D


func _ready() -> void:
	_piante = Mondo.piante
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.82, 0.86, 0.9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.9
	env.environment = e
	add_child(env)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-62, -35, 0)
	sole.light_energy = 0.6
	sole.shadow_enabled = true
	add_child(sole)
	_sole = sole
	for p in ["s", "pt", "p1"]:
		_contenitori[p] = _costruisci_piano(p)
	_arredi = (load("res://scene/arredi.tscn") as PackedScene).instantiate()
	add_child(_arredi)
	print("arredi: ", _arredi.statistiche.get("arredi"), " in ", _arredi.statistiche.get("tempo_ms"), " ms")
	_cam = Camera3D.new()
	_cam.fov = 72
	_cam.near = 0.05
	add_child(_cam)
	_cam.make_current()
	await _scatta()
	get_tree().quit()


func _scatta() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	var chieste := Array(OS.get_cmdline_user_args())
	var tutte := chieste.is_empty()
	# dall'alto, un piano alla volta, con gli ingombri della pianta sopra
	for p in ["s", "pt", "p1"]:
		for parte in [["", Rect2(-0.5, -0.5, 55, 45)], ["_no", Rect2(-0.5, -0.5, 30, 16.9)], ["_ne", Rect2(24.5, -0.5, 30, 16.9)],
				["_o", Rect2(-0.5, 13.5, 30, 16.9)], ["_e", Rect2(24.5, 13.5, 30, 16.9)], ["_so", Rect2(-0.5, 27.6, 30, 16.9)], ["_se", Rect2(24.5, 27.6, 30, 16.9)]]:
			var nome := "alto_%s%s" % [p, parte[0]]
			if not tutte and not nome in chieste:
				continue
			if p == "s" and parte[0] in ["_ne", "_e", "_se"]:
				continue
			_solo_piano(p, true)
			var r: Rect2 = parte[1]
			_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			_cam.keep_aspect = Camera3D.KEEP_HEIGHT if r.size.x / r.size.y < 16.0 / 9.0 else Camera3D.KEEP_WIDTH
			_cam.size = r.size.y if _cam.keep_aspect == Camera3D.KEEP_HEIGHT else r.size.x
			_cam.position = Vector3(r.get_center().x, float(Mondo.QUOTA[p]) + 30.0, r.get_center().y)
			_cam.rotation_degrees = Vector3(-90, 0, 0)
			_cam.far = 60
			await _salva(nome)
	# ad altezza d'uomo
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	_cam.far = 120
	for nome in VISTE:
		if not tutte and not nome in chieste:
			continue
		var v: Array = VISTE[nome]
		var p: String = v[0]
		_solo_piano(p, false)
		var q := float(Mondo.QUOTA[p])
		var occhio: Vector3 = v[1]
		var punto: Vector3 = v[2]
		_cam.position = Vector3(occhio.x, q + occhio.y, occhio.z)
		_cam.look_at(Vector3(punto.x, q + punto.y, punto.z))
		await _salva(nome)


func _salva(nome: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://foto/arredi_%s.png" % nome)
	print("foto: arredi_", nome)


func _solo_piano(piano: String, dall_alto: bool) -> void:
	for p in _contenitori:
		(_contenitori[p] as Node3D).visible = p == piano
		_arredi.mostra_piano(p, p == piano)
		var sopra := (_contenitori[p] as Node3D).get_node("Ingombri") as Node3D
		sopra.visible = dall_alto and p == piano
	_sole.rotation_degrees = Vector3(-80, -25, 0) if dall_alto else Vector3(-62, -35, 0)
	# dall'alto si vede tutto, anche i pezzi piccoli che da lontano il gioco non disegna
	_distanze(_arredi, not dall_alto)


func _distanze(n: Node, attive: bool) -> void:
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		if not g.has_meta("_fine"):
			g.set_meta("_fine", g.visibility_range_end)
		g.visibility_range_end = float(g.get_meta("_fine")) if attive else 0.0
	for c in n.get_children():
		_distanze(c, attive)


# muri (scatole alte 3,20), vani delle finestre (muro sotto e sopra), pavimento, e gli ingombri da sovrapporre
func _costruisci_piano(piano: String) -> Node3D:
	var radice := Node3D.new()
	radice.name = "Piano_" + piano
	add_child(radice)
	var q := float(Mondo.QUOTA[piano])
	var pianta: Dictionary = _piante["piani"][piano]
	var mat_muro := _mat(Color(0.62, 0.6, 0.56))
	var mat_pav := _mat(Color(0.45, 0.44, 0.42))
	var mat_vetro := _mat(Color(0.6, 0.75, 0.85))
	var pav := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(54.4, 0.1, 44.4)
	pav.mesh = bm
	pav.material_override = mat_pav
	pav.position = Vector3(27, q - 0.05, 22)
	radice.add_child(pav)
	for w in pianta["muri"]:
		_scatola(radice, Vector3(float(w[0]), q, float(w[1])), Vector3(float(w[2]), ALTEZZA, float(w[3])), mat_muro)
	for o in pianta["aperture"]:
		var k := String(o["k"])
		if not k in ["w", "gl"]:
			continue
		var t := float(o["t"])
		var r := Rect2(float(o["a"]), float(o["c"]) - t / 2, float(o["b"]) - float(o["a"]), t) if String(o["ax"]) == "h" \
			else Rect2(float(o["c"]) - t / 2, float(o["a"]), t, float(o["b"]) - float(o["a"]))
		var basso := 1.0 if k == "w" else 0.9
		_scatola(radice, Vector3(r.position.x, q, r.position.y), Vector3(r.size.x, basso, r.size.y), mat_muro)
		_scatola(radice, Vector3(r.position.x, q + 2.2, r.position.y), Vector3(r.size.x, ALTEZZA - 2.2, r.size.y), mat_muro)
		_scatola(radice, Vector3(r.position.x + r.size.x * 0.4, q + basso, r.position.y + r.size.y * 0.4), Vector3(r.size.x * 0.2, 2.2 - basso, r.size.y * 0.2), mat_vetro)
	# gli ingombri, sopra a tutto
	var sopra := Node3D.new()
	sopra.name = "Ingombri"
	radice.add_child(sopra)
	var rosso := _mat(Color(0.9, 0.1, 0.1), true)
	var blu := _mat(Color(0.1, 0.3, 0.95), true)
	for a in pianta["arredi"]:
		if String(a[4]).split(" ")[0] == "f":
			_contorno(sopra, Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3])), q + 3.4, rosso)
	for c in pianta["cerchi"]:
		if String(c[3]).split(" ")[0] == "f":
			var rr := float(c[2])
			_contorno(sopra, Rect2(float(c[0]) - rr, float(c[1]) - rr, 2 * rr, 2 * rr), q + 3.4, rosso)
	var f := FileAccess.open("res://dati/arredi.json", FileAccess.READ)
	for v in JSON.parse_string(f.get_as_text()):
		if String(v["piano"]) == piano and String(v.get("fonte", "")) == "dettaglio" and v.has("ingombro"):
			var g: Array = v["ingombro"]
			var rr := Rect2(g[0], g[1], g[2], g[3]) if g.size() == 4 else Rect2(float(g[0]) - float(g[2]), float(g[1]) - float(g[2]), 2 * float(g[2]), 2 * float(g[2]))
			_contorno(sopra, rr, q + 3.45, blu)
	return radice


func _contorno(padre: Node3D, r: Rect2, y: float, m: Material) -> void:
	var s := 0.035
	_scatola(padre, Vector3(r.position.x, y, r.position.y), Vector3(r.size.x, 0.01, s), m)
	_scatola(padre, Vector3(r.position.x, y, r.end.y - s), Vector3(r.size.x, 0.01, s), m)
	_scatola(padre, Vector3(r.position.x, y, r.position.y), Vector3(s, 0.01, r.size.y), m)
	_scatola(padre, Vector3(r.end.x - s, y, r.position.y), Vector3(s, 0.01, r.size.y), m)


func _scatola(padre: Node3D, angolo: Vector3, dim: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = dim
	mi.mesh = b
	mi.material_override = m
	mi.position = angolo + dim / 2.0
	padre.add_child(mi)


func _mat(c: Color, sopra := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if sopra:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.no_depth_test = true
		m.render_priority = 10
	return m
