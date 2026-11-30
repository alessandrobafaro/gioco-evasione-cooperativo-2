extends Node3D
## Vista dall'alto della simulazione, per le fotografie (strumenti/foto.sh res://test/sim/vista_dall_alto.tscn).
## Muri e arredi da piante.json come scatole, un piano alla volta; sopra Popolazione (un Personaggio per persona) e un
## disco colorato per categoria, con gli stessi colori del simulatore della pagina 5.
## Argomenti dopo --: "fedele" (routine originali, seme 11 come la pagina 5: le foto si confrontano con quella) oppure
## "variante" (il gioco: giocatori, posti vacanti, tecnico, medico, capo d'arte; seme 3).

const FOTO := [["07:15", "pt"], ["07:55", "pt"], ["09:30", "pt"], ["09:30", "s"], ["11:00", "pt"], ["12:20", "pt"], ["13:40", "p1"], ["15:20", "pt"], ["23:00", "pt"]]
const COLORI := {
	"lavoro": Color("e07b39"), "libero": Color("5aa75a"), "pasto": Color("e8c547"), "aria": Color("67b7dc"), "cella": Color("8a8a8a"),
	"visita": Color("a066c8"), "pattuglia": Color("2f5fb0"), "posto": Color("1d2f60"), "indagine": Color("d62f2f"), "pausa": Color("8b5a2b"),
	"visitatore": Color("e58fc0"), "civile": Color("1aa39a"), "altro": Color("ffffff"),
}
const NOMI_PIANI := {"s": "sotterraneo", "pt": "piano terra", "p1": "primo piano", "t": "tetti"}

var S: Node
var M: Node
var pop: Node3D
var piani := {}
var dischi: Array[MeshInstance3D] = []
var materiali := {}
var etichetta: Label
var cam: Camera3D


func _ready() -> void:
	S = get_node("/root/Sim")
	M = get_node("/root/Mondo")
	var modo := "fedele"
	for a in OS.get_cmdline_user_args():
		if a in ["fedele", "variante"]:
			modo = a
	_ambiente()
	pop = load("res://scene/popolazione.tscn").instantiate()
	add_child(pop)
	pop.set_process(false)
	for k in COLORI:
		var m := StandardMaterial3D.new()
		m.albedo_color = COLORI[k]
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materiali[k] = m
	await get_tree().process_frame
	S.usa_thread = false
	if modo == "fedele":
		S.avvia(11, {"fedele": true})
	else:
		S.avvia(3)
	S.attiva = false
	for f in FOTO:
		var meta: float = M.routine["tempo"]["inizio"].split(":")[0].to_int() * 60.0
		var obiettivo := _minuti(f[0])
		var ora_min := S.minuto()
		var giorno := floorf(ora_min / 1440.0) * 1440.0
		var assoluto := giorno + obiettivo
		if assoluto < ora_min - 0.01:
			assoluto += 1440.0
		S.avanza_subito((assoluto - ora_min) * S.secondi_per_minuto)
		_mostra_piano(f[1])
		pop.solo_piano = f[1]
		pop.salta()
		_dischi(f[1])
		var conta := {}
		for p in S.persone:
			if p["visibile"]:
				var c: String = p.get("categoria", "altro")
				conta[c] = conta.get(c, 0) + 1
		etichetta.text = "%s · %s · %s (seme %d)\n%s" % [S.ora(), NOMI_PIANI[f[1]], "routine originali" if modo == "fedele" else "variante del gioco", 11 if modo == "fedele" else 3, "  ".join(conta.keys().map(func(k): return "%s %d" % [k, conta[k]]))]
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var nome := "res://foto/sim_%s_%s_%s.png" % [modo, f[0].replace(":", ""), f[1]]
		get_viewport().get_texture().get_image().save_png(nome)
		print("foto: ", nome, " ", conta)
	get_tree().quit()


static func _minuti(s: String) -> float:
	var p := s.split(":")
	return p[0].to_int() * 60.0 + p[1].to_int()


func _ambiente() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("f4f1ea")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)
	var luce := DirectionalLight3D.new()
	luce.rotation_degrees = Vector3(-70, 30, 0)
	add_child(luce)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 47.0
	cam.position = Vector3(27.0, 40.0, 22.5)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.far = 100.0
	add_child(cam)
	cam.current = true
	var ui := CanvasLayer.new()
	add_child(ui)
	etichetta = Label.new()
	etichetta.position = Vector2(12, 8)
	etichetta.add_theme_font_size_override("font_size", 20)
	etichetta.add_theme_color_override("font_color", Color.BLACK)
	ui.add_child(etichetta)
	var leg := Label.new()
	leg.position = Vector2(12, 820)
	leg.add_theme_font_size_override("font_size", 15)
	leg.add_theme_color_override("font_color", Color.BLACK)
	leg.text = "dischi: lavoro arancio · libero verde · pasto giallo · aria azzurro · cella grigio · pattuglia blu · posto blu scuro · pausa marrone · indagine rosso · visita viola · civile verde acqua"
	ui.add_child(leg)


func _mostra_piano(piano: String) -> void:
	if not piani.has(piano):
		piani[piano] = _costruisci_piano(piano)
	for k in piani:
		piani[k].visible = k == piano
	cam.position.y = float(M.QUOTA[piano]) + 30.0


func _costruisci_piano(piano: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var q: float = M.QUOTA[piano]
	var pianta: Dictionary = M.pianta(piano)
	var pav := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(54, 44)
	pav.mesh = pm
	pav.position = Vector3(27, q - 0.02, 22)
	pav.material_override = _mat(Color("e9e4d8"))
	n.add_child(pav)
	var mat_muro := _mat(Color("2b2b2b"))
	var mat_arredo := _mat(Color("b9b1a0"))
	var mat_vuoto := _mat(Color("c9d6e3"))
	for z in pianta.get("zone", []):
		if z[4] in ["void", "void-b", "roof-lo"]:
			_scatola(n, z[0], z[1], z[2], z[3], q - 0.01, 0.01, mat_vuoto)
	for a in pianta.get("arredi", []):
		if str(a[4]).split(" ")[0] == "f":
			_scatola(n, a[0], a[1], a[2], a[3], q, 0.3, mat_arredo)
	for m in pianta.get("muri", []):
		_scatola(n, m[0], m[1], m[2], m[3], q, 0.6, mat_muro)
	for s in pianta.get("stanze", []):
		var r: Array = s["r"]
		var l := Label3D.new()
		l.text = s["nome"]
		l.font_size = 40
		l.pixel_size = 0.006
		l.modulate = Color(0.35, 0.33, 0.3)
		l.rotation_degrees = Vector3(-90, 0, 0)
		l.position = Vector3((r[0] + r[2]) / 2.0, q + 0.7, r[1] + 0.5)
		n.add_child(l)
	return n


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _scatola(padre: Node3D, x: float, y: float, w: float, h: float, q: float, alto: float, m: Material) -> void:
	var b := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, alto, h)
	b.mesh = bm
	b.position = Vector3(x + w / 2.0, q + alto / 2.0, y + h / 2.0)
	b.material_override = m
	padre.add_child(b)


func _dischi(piano: String) -> void:
	var i := 0
	for p in S.persone:
		if not p["visibile"] or p["piano"] != piano:
			continue
		if i >= dischi.size():
			var d := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.42
			cm.bottom_radius = 0.42
			cm.height = 0.04
			d.mesh = cm
			add_child(d)
			dischi.append(d)
		var d: MeshInstance3D = dischi[i]
		d.visible = true
		d.position = M.a_mondo(p["piano"], p["x"], p["y"], 0.02)
		d.material_override = materiali.get(p.get("categoria", "altro"), materiali["altro"])
		i += 1
	for k in range(i, dischi.size()):
		dischi[k].visible = false
