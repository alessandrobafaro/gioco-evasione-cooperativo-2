extends Node
## Fotografie dei locali di servizio, degli uffici, dell'ingresso, del cortile e dei tetti (gli oggetti del mestiere,
## strumenti/arredi/aggiunte/{sanita_cultura,ingresso,agenti,esterni}.js), con le chiamate di disegno di ogni vista:
##   strumenti/foto.sh res://test/arredi/foto_servizi_e_uffici.tscn -- [--prefisso prima_] [--solo infermeria,atrio]
## La partita intera e ferma (niente simulazione, persone, giocatori, interfaccia, ventole: come misura_viste --ferma),
## porte chiuse come alla partenza. Le foto vanno in foto/servizi_<prefisso><vista>.png, la tabella delle chiamate di
## disegno in foto/servizi_<prefisso>viste.txt. Esce con 0 se ha fatto tutte le viste.

const FOTOGRAMMI := 6

const VISTE := [
	# nome, piano, occhio x, y, altezza, guarda x, y, altezza (altezze dal pavimento del piano)
	["infermeria", "pt", 48.6, 12.5, 1.7, 44.5, 20.0, 0.8],
	["infermeria_2", "pt", 44.0, 21.5, 1.7, 48.0, 13.5, 0.8],
	["degenza", "pt", 49.4, 21.6, 1.7, 53.0, 13.0, 0.7],
	["degenza_2", "pt", 53.6, 12.4, 1.7, 49.8, 20.5, 0.7],
	["biblioteca", "pt", 53.6, 28.6, 1.7, 45.0, 23.0, 0.8],
	["biblioteca_2", "pt", 43.8, 28.6, 1.7, 50.0, 23.0, 0.8],
	["matricola", "pt", 43.8, 33.6, 1.7, 51.0, 30.0, 0.8],
	["matricola_2", "pt", 53.6, 29.4, 1.7, 45.0, 33.0, 0.8],
	["posta", "pt", 44.0, 5.2, 1.7, 51.0, 1.5, 0.8],
	["posta_2", "pt", 53.5, 5.2, 1.7, 45.0, 1.0, 0.8],
	["spaccio", "pt", 48.6, 8.3, 1.7, 44.5, 11.5, 0.8],
	["box", "pt", 43.1, 3.5, 1.7, 41.5, 0.5, 0.9],
	["visite", "pt", 40.5, 43.4, 1.7, 31.0, 37.5, 0.6],
	["visite_2", "pt", 30.0, 37.0, 1.7, 40.0, 43.0, 0.6],
	["perquisizione", "pt", 29.1, 36.8, 1.7, 26.6, 43.0, 0.8],
	["controllo", "pt", 45.6, 43.5, 1.7, 42.5, 38.5, 0.8],
	["portineria", "pt", 49.0, 34.5, 1.7, 46.8, 37.8, 0.6],
	["atrio", "pt", 47.0, 39.0, 1.7, 52.5, 43.0, 0.7],
	["atrio_2", "pt", 53.3, 38.6, 1.7, 50.0, 43.5, 0.6],
	["cortile", "pt", 15.0, 32.0, 2.2, 30.0, 20.0, 1.0],
	["cortile_2", "pt", 39.5, 13.5, 2.0, 25.0, 28.0, 0.5],
	["cortile_canestro", "pt", 27.0, 14.0, 1.8, 19.0, 22.0, 1.5],
	["cortile_attrezzi", "pt", 31.5, 25.5, 1.8, 38.0, 31.0, 0.8],
	["isolamento_posto", "s", 18.5, 8.2, 1.7, 14.0, 10.5, 0.8],
	["comandante", "p1", 5.8, 15.3, 1.7, 1.0, 12.5, 0.8],
	["sala_controllo", "p1", 44.0, 5.2, 1.7, 52.0, 1.0, 0.8],
	["sala_controllo_b", "p1", 43.1, 3.5, 1.7, 41.5, 0.5, 0.9],
	["tvcc", "p1", 48.6, 8.3, 1.7, 44.0, 11.5, 0.8],
	["armeria", "p1", 43.9, 14.2, 1.7, 52.0, 14.2, 0.8],
	["armeria_2", "p1", 53.5, 12.4, 1.7, 44.0, 16.0, 0.8],
	["spogliatoio", "p1", 44.0, 16.9, 1.7, 51.0, 21.0, 0.8],
	["spogliatoio_2", "p1", 53.4, 17.0, 1.7, 44.5, 22.5, 0.6],
	["ristoro", "p1", 44.0, 33.5, 1.7, 50.0, 26.0, 0.6],
	["archivio", "p1", 20.6, 43.6, 1.7, 14.0, 37.0, 0.8],
	["direttore", "p1", 29.6, 36.8, 1.7, 23.0, 41.5, 0.6],
	["direttore_2", "p1", 21.4, 43.6, 1.7, 28.0, 37.5, 0.8],
	["segreteria", "p1", 34.1, 36.8, 1.7, 30.5, 43.0, 0.6],
	["uffici", "p1", 35.0, 36.8, 1.7, 44.0, 42.0, 0.6],
	["uffici_2", "p1", 47.0, 43.6, 1.7, 38.0, 37.5, 0.6],
	["bagni_p1", "p1", 48.6, 43.5, 1.7, 51.5, 39.0, 0.6],
	["tetto_basso", "p1", 10.5, 42.5, 1.7, 5.0, 20.0, 0.5],
	["tetto_uffici", "t", 30.0, 37.0, 1.9, 44.0, 42.0, 0.3],
	["tetto_agenti", "t", 43.0, 31.0, 1.9, 50.0, 18.0, 0.3],
	["tetto_celle", "t", 40.0, 10.5, 1.9, 20.0, 2.0, 0.3],
]

var _righe: Array = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var prefisso := _arg(a, "--prefisso", "")
	var solo := _arg(a, "--solo", "").split(",", false)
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
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false        # anche l'avviso «Nessuno ti nota» dentro l'interfaccia
	var edificio: Node = partita.get_node_or_null("Edificio")
	var ventole := edificio.get_node_or_null("Ventole") if edificio else null
	if ventole:
		ventole.set("ferme", true)
		for parte in ventole.get("parti"):
			(parte[0] as Node3D).rotation.y = 0.0
	for k in 5:
		await get_tree().process_frame
	cam.make_current()
	var vis: Node = edificio.get_node_or_null("Visibilita") if edificio else null
	var fatte := 0
	for v in VISTE:
		if not solo.is_empty() and not solo.has(v[0]):
			continue
		cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
		cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
		if vis and vis.has_method("aggiorna_subito"):
			vis.aggiorna_subito()
		if edificio and edificio.has_method("_aggiorna_luci"):
			edificio.call("_aggiorna_luci", true)
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var oggetti := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		var primitive := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var chiamate := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		get_viewport().get_texture().get_image().save_png("res://foto/servizi_%s%s.png" % [prefisso, v[0]])
		var tf := Time.get_ticks_usec()
		for k in FOTOGRAMMI:
			await RenderingServer.frame_post_draw
		var ms := (Time.get_ticks_usec() - tf) / 1000.0 / FOTOGRAMMI
		_righe.append([v[0], chiamate, primitive, oggetti, ms])
		fatte += 1
	var testo := "viste dei locali (%s), renderer %s\n" % [prefisso if prefisso != "" else "senza prefisso", RenderingServer.get_current_rendering_method()]
	testo += "%-20s %9s %11s %9s %9s\n" % ["vista", "chiamate", "primitive", "oggetti", "ms/fotog"]
	for r in _righe:
		testo += "%-20s %9d %11d %9d %9.1f\n" % r
	print(testo)
	var f := FileAccess.open("res://foto/servizi_%sviste.txt" % prefisso, FileAccess.WRITE)
	if f:
		f.store_string(testo)
	get_tree().quit(0 if fatte > 0 else 1)


func _arg(a: PackedStringArray, nome: String, predefinito: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else predefinito
