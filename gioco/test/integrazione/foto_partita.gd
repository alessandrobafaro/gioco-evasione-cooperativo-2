extends Node
## Fotografie della partita intera (edificio + arredi + popolazione + giocatori), per guardare l'insieme.
## Uso: strumenti/foto.sh res://test/integrazione/foto_partita.tscn [-- --ora 12:20] [--vista mensa] [--buio]
##      [--senza-ao]                                     con l'opzione «occlusione ambientale» spenta (il «prima»)
##      [--ombre tinta=Vector3(0.3,0.3,0.4),intensita=0.8]   prova altri parametri di ombra_contatto.gdshader
##      [--senza-hud]                                    senza l'interfaccia sopra la scena
##      [--misura-ao]                                    per ogni vista chiamate e primitive con le ombre accese e spente
##                                                       (simulazione ferma, stesso fotogramma)
##      [--prefisso ao_]                                 le foto si chiamano partita_<prefisso><vista>.png
##      [--qualita media]                                la qualità grafica delle opzioni (non si salva)
##      [--passi 4]                                      per ogni vista altre foto, ognuna 3 cm più avanti e girata di
##                                                       mezzo grado (<vista>_p1…): per vedere cosa sfarfalla in movimento
## Per ogni vista scrive le chiamate di disegno e le primitive del fotogramma (RenderingServer.get_rendering_info).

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
	# di taglio, a 25 cm da terra, lungo il corridoio dell'ala B: pavimento e muri visti radenti
	["radente", "pt", 11.8, 33.5, 0.25, 11.8, 12.0, 0.2],
	# lontano: tutto il corridoio di servizio del sotterraneo, quasi 40 m, con l'occhio basso (spigoli lontani e radenti)
	["lontano", "s", 11.8, 5.6, 0.7, 11.8, 44.0, 0.3],
	# la sala comune dall'alto, dal ballatoio: le scale delle celle, le persone, i tavoli
	["ballatoio", "p1", 16.0, 4.5, 1.7, 30.0, 7.0, -2.5],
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
	if a.has("--buio"):
		partita.imposta_buio(true)
	var prefisso := ""
	if a.has("--prefisso") and a.find("--prefisso") + 1 < a.size():
		prefisso = a[a.find("--prefisso") + 1]
	if a.has("--ombre") and a.find("--ombre") + 1 < a.size():
		var m: ShaderMaterial = Stile.ombre_contatto().materiale()
		for coppia in a[a.find("--ombre") + 1].split(",", false):
			var kv := coppia.split("=")
			m.set_shader_parameter(kv[0], str_to_var(kv[1]))
	if a.has("--qualita") and a.find("--qualita") + 1 < a.size():
		Stile.opzioni().imposta("qualita", a[a.find("--qualita") + 1], false)
	if a.has("--senza-ao"):
		Stile.opzioni().imposta("occlusione_ambientale", false, false)
	if a.has("--senza-hud"):
		for c in partita.find_children("*", "CanvasLayer", true, false):
			(c as CanvasLayer).visible = false
	var misura_ao := a.has("--misura-ao")
	var passi := 0
	if a.has("--passi") and a.find("--passi") + 1 < a.size():
		passi = int(a[a.find("--passi") + 1])
	var solo := ""
	if a.has("--vista") and a.find("--vista") + 1 < a.size():
		solo = a[a.find("--vista") + 1]
	# prima una foto dalla telecamera vera del giocatore, poi la si ferma per usare quella della prova
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://foto/partita_%svista_giocatore.png" % prefisso)
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	cam.make_current()
	for v in VISTE:
		if solo != "" and v[0] != solo:
			continue
		cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
		cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://foto/partita_%s%s.png" % [prefisso, v[0]])
		print("vista %s: %d chiamate di disegno, %d primitive" % [v[0],
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		if misura_ao:
			# lo stesso fotogramma con l'occlusione ambientale accesa e spenta, fermando la simulazione: la differenza è
			# solo quella delle ombre di contatto
			# (dopo uno spostamento della telecamera l'occlusione di Godot si assesta in qualche fotogramma: si aspetta)
			get_tree().paused = true
			for k in 12:
				await RenderingServer.frame_post_draw
			var conti := []
			for acceso in [true, false]:
				Stile.opzioni().imposta("occlusione_ambientale", acceso, false)
				for k in 2:
					await RenderingServer.frame_post_draw
				conti.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
			Stile.opzioni().imposta("occlusione_ambientale", not a.has("--senza-ao"), false)
			get_tree().paused = false
			print("  ombre di contatto in %s: accese %d chiamate e %d primitive, spente %d e %d: +%d chiamate, +%d primitive" % [v[0],
				conti[0][0], conti[0][1], conti[1][0], conti[1][1], conti[0][0] - conti[1][0], conti[0][1] - conti[1][1]])
		for k in passi:
			cam.translate_object_local(Vector3(0, 0, -0.03))
			cam.rotate_y(deg_to_rad(0.5))
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://foto/partita_%s%s_p%d.png" % [prefisso, v[0], k + 1])
	get_tree().quit()
