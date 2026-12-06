extends Node
## Fotografie e misura del disegno dei locali di lavoro dell'Ala B (mensa, cucina, dispensa, baia, docce, pulizie,
## lavanderia, deposito, corridoio di servizio, centrale termica, gruppo elettrogeno): la partita vera, ferma (niente
## simulazione, persone, giocatori, interfaccia, ventole), con le porte chiuse come alla partenza, così due versioni si
## confrontano pixel per pixel. Va lanciata con lo schermo finto:
##   strumenti/foto.sh res://test/arredi/foto_locali_di_lavoro.tscn -- [--etichetta prima] [--vista nome,nome] [--qualita media]
## Per ogni vista: la foto in foto/locali_<etichetta>_<vista>.png e chiamate di disegno, primitive, oggetti e ms per
## fotogramma (media di FOTOGRAMMI; col disegno via software valgono solo per confrontare due versioni sulla stessa
## macchina). In fondo la tabella (anche in foto/locali_<etichetta>.txt). Esce con 0 se ha misurato tutte le viste.

const FOTOGRAMMI := 12

const VISTE := [
	# nome, piano, occhio x, y, altezza, guarda x, y, altezza (altezze dal pavimento del piano)
	["mensa_nord", "pt", 9.9, 21.6, 1.75, 2.0, 12.4, 0.7],
	["mensa_sud", "pt", 9.9, 12.5, 1.75, 1.0, 21.6, 0.6],
	["mensa_tavolo", "pt", 5.0, 16.4, 1.45, 3.2, 15.0, 0.65],
	["cucina", "pt", 10.0, 29.6, 1.75, 3.0, 24.0, 0.9],
	["cucina_fuochi", "pt", 8.8, 23.6, 1.6, 6.4, 25.8, 0.95],
	["cucina_tavoli", "pt", 6.2, 26.9, 1.6, 3.4, 29.9, 1.0],
	["cucina_nord", "pt", 1.2, 29.6, 1.7, 9.5, 23.0, 0.8],
	["dispensa", "pt", 8.0, 30.5, 1.7, 1.5, 32.6, 0.6],
	["dispensa_ovest", "pt", 1.6, 33.5, 1.6, 4.0, 30.2, 0.5],
	["baia", "pt", 7.6, 34.6, 1.8, 0.8, 42.8, 0.5],
	["docce", "pt", 10.1, 5.1, 1.7, 0.5, 2.5, 0.8],
	["docce_ovest", "pt", 6.0, 3.2, 1.6, 0.2, 3.2, 0.9],
	["pulizie", "pt", 11.3, 3.4, 1.6, 12.9, 1.8, 0.9],
	["lavanderia", "s", 9.8, 13.0, 1.75, 1.0, 22.0, 0.7],
	["lavanderia_sud", "s", 8.0, 18.6, 1.6, 0.6, 23.4, 0.6],
	["lavanderia_nord", "s", 4.0, 20.0, 1.6, 1.0, 12.4, 0.7],
	["deposito", "s", 9.5, 28.8, 1.7, 2.0, 33.4, 0.5],
	["deposito_nord", "s", 9.2, 26.0, 1.7, 1.0, 24.3, 0.7],
	["corridoio_servizio", "s", 11.8, 6.0, 1.6, 11.8, 30.0, 0.6],
	["centrale", "s", 10.0, 5.1, 1.8, 3.0, 1.5, 1.0],
	["generatore", "s", 7.8, 35.3, 1.8, 0.8, 43.0, 0.5],
	# gli angoli che le viste sopra non vedono (dietro il furgone, la fascia sud del deposito, dietro la cisterna)
	["baia_angolo", "pt", 2.4, 39.6, 1.7, 0.5, 43.0, 0.4],
	["deposito_sud", "s", 9.0, 31.9, 1.7, 3.0, 33.5, 0.5],
	["generatore_angolo", "s", 5.5, 43.3, 1.6, 0.6, 43.4, 0.5],
]

var _righe: Array = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var etichetta := _arg(a, "--etichetta", "dopo")
	var solo := _arg(a, "--vista", "")
	var qualita := _arg(a, "--qualita", "")
	var opz: Node = Stile.get_node_or_null("Opzioni") if Stile.has_method("opzioni") else null
	if opz and qualita != "":
		opz.imposta("qualita", qualita)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	var t0 := Time.get_ticks_msec()
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	print("partita costruita in %d ms" % (Time.get_ticks_msec() - t0))
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	cam.far = 300.0
	add_child(cam)
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 1000:
		await get_tree().process_frame
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	Sim.ferma()
	partita.get_node("Popolazione").visible = false
	partita.get_node("Giocatori").visible = false
	for c in partita.get_children():
		if c is CanvasLayer:
			c.visible = false
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var ventole := partita.get_node("Edificio").get_node_or_null("Ventole")
	if ventole:
		ventole.set("ferme", true)
		for parte in ventole.get("parti"):
			(parte[0] as Node3D).rotation.y = 0.0
	for k in 5:
		await get_tree().process_frame
	cam.make_current()
	var e := partita.get_node_or_null("Edificio")
	var vis: Node = e.get_node_or_null("Visibilita") if e else null
	for v in VISTE:
		if solo != "" and not Array(solo.split(",")).any(func(x: String) -> bool: return String(v[0]).begins_with(x)):
			continue
		cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
		cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
		if vis and vis.has_method("aggiorna_subito"):
			vis.aggiorna_subito()
		if e and e.has_method("_aggiorna_luci"):
			e.call("_aggiorna_luci", true)
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var oggetti := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		var primitive := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var chiamate := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		get_viewport().get_texture().get_image().save_png("res://foto/locali_%s_%s.png" % [etichetta, v[0]])
		var tf := Time.get_ticks_usec()
		for k in FOTOGRAMMI:
			await RenderingServer.frame_post_draw
		var ms := (Time.get_ticks_usec() - tf) / 1000.0 / FOTOGRAMMI
		_righe.append([v[0], chiamate, primitive, oggetti, ms])
	var testo := "locali di lavoro (%s), qualità %s, renderer %s\n" % [etichetta, qualita if qualita != "" else "predefinita",
		RenderingServer.get_current_rendering_method()]
	testo += "%-22s %9s %11s %9s %9s\n" % ["vista", "chiamate", "primitive", "oggetti", "ms/fotog"]
	var tot := [0, 0, 0, 0.0]
	for r in _righe:
		testo += "%-22s %9d %11d %9d %9.1f\n" % r
		for i in 4:
			tot[i] += r[i + 1]
	if not _righe.is_empty():
		var n := float(_righe.size())
		testo += "%-22s %9.1f %11.0f %9.1f %9.1f\n" % ["media", tot[0] / n, tot[1] / n, tot[2] / n, tot[3] / n]
	print(testo)
	var f := FileAccess.open("res://foto/locali_%s.txt" % etichetta, FileAccess.WRITE)
	if f:
		f.store_string(testo)
	get_tree().quit(0 if not _righe.is_empty() else 1)


func _arg(a: PackedStringArray, nome: String, predefinito: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else predefinito
