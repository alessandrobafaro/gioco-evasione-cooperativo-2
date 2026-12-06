extends Node
## Fotografie dell'officina nella partita vera (edificio, arredi, persone della simulazione, oggetti), per guardarla a
## occhio prima e dopo un cambio della disposizione. Le foto vanno in foto/officina_<prefisso><nome>.png.
## Uso (dalla cartella gioco/):
##   strumenti/foto.sh res://test/officina/foto_officina.tscn [-- --prefisso dopo_] [--solo alto] [--ora 09:40]
##       [--avanza 50]               fa correre la simulazione di tanti minuti prima delle foto (con --ora 09:00:
##                                   i falegnami al lavoro; senza, le persone sono ancora per strada)
##       [--togli martello]          prima della foto «pannello» toglie quell'oggetto dal suo posto (il posto vuoto;
##                                   senza, toglie il piede di porco)
##       [--pannello x,y,h,gx,gy,gh] dove sta la telecamera della foto «pannello» (pianta, metri)
## Viste: alto (dall'alto, tagliato a 2,4 m, sotto il fondo dei condotti), ovest e est (ad altezza d'uomo dai due
## angoli verso la porta), sud (dalle finestre verso il corridoio), corridoio (dal corridoio dell'Ala D attraverso
## l'inferriata), porta (dalla porta a sbarre), capo (alle spalle del capo d'arte seduto alla scrivania, verso i banchi
## e la porta), pannello (il pannello degli attrezzi da vicino).

const VISTE := [
	# nome, occhio x, y, altezza, guarda x, y, altezza
	["ovest", 14.5, 37.0, 1.65, 23.0, 42.6, 0.8],
	["est", 25.5, 37.0, 1.65, 16.0, 42.6, 0.8],
	["sud", 19.5, 43.5, 1.65, 19.5, 36.6, 0.9],
	["corridoio", 22.6, 35.0, 1.5, 20.0, 41.8, 0.7],
	["porta", 14.6, 35.4, 1.55, 18.5, 41.5, 0.8],
	["capo", 24.25, 41.75, 1.45, 16.0, 39.2, 0.8],
]

var prefisso := ""
var solo := ""
var cam: Camera3D


func _arg(nome: String, predefinito: String) -> String:
	var a := OS.get_cmdline_user_args()
	return a[a.find(nome) + 1] if a.has(nome) and a.find(nome) + 1 < a.size() else predefinito


func _ready() -> void:
	prefisso = _arg("--prefisso", "")
	solo = _arg("--solo", "")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	Sim.avvia(3, {"ora": _arg("--ora", "09:40")})
	# la giornata parte con tutti nel punto di partenza: per trovarli al lavoro si fa correre la simulazione
	var avanti := float(_arg("--avanza", "0"))
	if avanti > 0.0:
		Sim.avanza_subito(avanti * 60.0)
	cam = Camera3D.new()
	cam.fov = 72
	cam.near = 0.05
	add_child(cam)
	# i giocatori in fondo alla sala comune, fuori dall'officina; nessuno li guarda
	if Gioco.sguardo:
		Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 6000:
		await get_tree().process_frame
	var k := 0
	for p in ["A", "B", "C", "D"]:
		var g := Gioco.giocatore(p)
		if g:
			g.teletrasporta(Mondo.a_mondo("pt", 40.0, 4.3 + k * 0.9, 0.02), 0.0)
		k += 1
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	cam.make_current()
	print("ora di gioco %s; in officina: %s" % [Sim.ora(), ", ".join(_in_officina())])
	if _vuole("alto"):
		# dall'alto, ortogonale, tagliato a 2,4 m dal piano near (soffitto, luci e condotti, col fondo a 2,45, restano fuori)
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.size = 9.6
		cam.near = 10.0 - 2.4
		cam.far = 12.0
		cam.global_position = Mondo.a_mondo("pt", 19.5, 39.7, 10.0)
		cam.rotation_degrees = Vector3(-90, 0, 0)
		await _foto("alto")
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.near = 0.05
		cam.far = 300.0
	for v in VISTE:
		if not _vuole(v[0]):
			continue
		_inquadra(v[1], v[2], v[3], v[4], v[5], v[6])
		await _foto(v[0])
	if _vuole("pannello"):
		var togli := _arg("--togli", "piede_di_porco")
		if Gioco.oggetti.esiste(togli):
			Gioco.oggetti.sposta(togli, {"a": "nessuno"})
			print("tolto: ", togli)
		var p := _arg("--pannello", "24.3,40.3,1.45,24.3,43.8,1.45").split(",")
		cam.fov = 55
		_inquadra(float(p[0]), float(p[1]), float(p[2]), float(p[3]), float(p[4]), float(p[5]))
		await _foto("pannello")
		cam.fov = 72
	get_tree().quit()


func _in_officina() -> Array:
	var out := []
	for pe in Sim.persone:
		if pe.get("visibile", false) and String(pe.get("piano", "")) == "pt" and float(pe["x"]) > 13 and float(pe["x"]) < 26 \
				and float(pe["y"]) > 36.4 and float(pe["y"]) < 44:
			out.append("%s (%s, %.1f %.1f)" % [pe["codice"], pe.get("attivita", ""), pe["x"], pe["y"]])
	return out


func _vuole(nome: String) -> bool:
	return solo == "" or nome in solo.split(",")


func _inquadra(x: float, y: float, h: float, gx: float, gy: float, gh: float) -> void:
	cam.global_position = Mondo.a_mondo("pt", x, y, h)
	cam.look_at(Mondo.a_mondo("pt", gx, gy, gh))


func _foto(nome: String) -> void:
	for k in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://foto/officina_%s%s.png" % [prefisso, nome])
	print("foto officina_%s%s" % [prefisso, nome])
