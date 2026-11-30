extends Node
## Fotografie della partita intera (edificio + arredi + popolazione + giocatori), per guardare l'insieme.
## Uso: strumenti/foto.sh res://test/integrazione/foto_partita.tscn [-- --ora 12:20]

const VISTE := [
	# nome, piano, occhio x, y, altezza, guarda x, y, altezza
	["sala_comune", "pt", 15.0, 6.0, 1.7, 30.0, 6.0, 1.4],
	["cella_giocatori", "pt", 26.6, 3.4, 1.7, 24.0, 0.6, 1.0],
	["mensa", "pt", 9.9, 12.9, 1.9, 3.5, 19.0, 0.9],
	["cucina", "pt", 9.8, 29.0, 1.8, 3.0, 24.0, 1.0],
	["cortile", "pt", 15.0, 32.0, 2.2, 30.0, 20.0, 1.0],
	["corridoio_ala_b", "pt", 11.8, 32.0, 1.7, 11.8, 14.0, 1.4],
	["officina", "pt", 14.0, 37.5, 1.8, 24.0, 43.0, 1.0],
	["lavanderia", "s", 9.8, 13.0, 1.8, 2.0, 22.0, 0.8],
	["corridoio_servizio", "s", 11.8, 6.0, 1.7, 11.8, 30.0, 1.2],
	["generatore", "s", 7.6, 35.2, 1.7, 1.5, 40.0, 1.0],
	["infermeria", "pt", 44.0, 13.0, 1.8, 48.5, 21.0, 0.9],
	["ristoro", "p1", 44.2, 24.4, 1.8, 53.0, 32.0, 0.9],
	["portineria", "pt", 46.6, 34.6, 1.8, 49.0, 38.4, 0.9],
	["atrio", "pt", 47.0, 39.4, 1.7, 52.0, 43.8, 1.2],
]


func _ready() -> void:
	var ora := "12:20"
	var a := OS.get_cmdline_user_args()
	if a.has("--ora") and a.find("--ora") + 1 < a.size():
		ora = a[a.find("--ora") + 1]
	var t0 := Time.get_ticks_msec()
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	print("partita costruita in %d ms" % (Time.get_ticks_msec() - t0))
	if get_node_or_null("/root/Stile") and Stile.has_method("ambiente"):
		add_child(Stile.ambiente())
	else:
		var e := WorldEnvironment.new()
		e.environment = Environment.new()
		e.environment.background_mode = Environment.BG_COLOR
		e.environment.background_color = Color(0.75, 0.82, 0.9)
		e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.environment.ambient_light_color = Color.WHITE
		e.environment.ambient_light_energy = 0.45
		add_child(e)
		var sole := DirectionalLight3D.new()
		sole.rotation_degrees = Vector3(-55, 35, 0)
		add_child(sole)
	Sim.avvia(3, {"ora": ora})
	var cam := Camera3D.new()
	cam.fov = 75
	add_child(cam)
	cam.current = true
	# lascia girare la simulazione qualche secondo vero, così le persone sono in movimento e Popolazione le ha create
	var fotogrammi := 0
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 6000:
		await get_tree().process_frame
		fotogrammi += 1
	print("ora di gioco %s, persone %d, %d fotogrammi in 6 s" % [Sim.ora(), Sim.persone.size(), fotogrammi])
	var solo := ""
	if a.has("--vista") and a.find("--vista") + 1 < a.size():
		solo = a[a.find("--vista") + 1]
	for v in VISTE:
		if solo != "" and v[0] != solo:
			continue
		cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
		cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://foto/partita_%s.png" % v[0])
	get_tree().quit()
