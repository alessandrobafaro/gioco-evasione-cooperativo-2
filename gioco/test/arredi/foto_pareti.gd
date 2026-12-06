extends Node
## Fotografie dei muri e dei pavimenti di corridoi, sale comuni, mensa e sotterraneo (decori Q1–Q4 e oggetti che
## cambiano con l'ora), da guardare a occhio prima e dopo:
##   strumenti/foto.sh res://test/arredi/foto_pareti.tscn -- [--prefisso prima] [--vista nome] [--ora 12:20]
##        [--bagnato] [--celle-aperte] [--buio] [--senza-decori]
## La partita vera (edificio, arredi, decori): la simulazione gira qualche secondo all'ora data (così orologi, lavagna e
## vassoi sono quelli di quell'ora), poi si ferma e persone, giocatori e interfaccia si nascondono, così due versioni
## si confrontano fra loro. --bagnato mette un cartello «pavimento bagnato» davanti alla telecamera di ogni vista (per
## vederlo; con la regia del tempo, src/arredi/tempo.gd, se c'è). --buio: con la luce saltata (si accendono le lampade
## d'emergenza). --senza-decori: la stessa partita senza i decori dei muri (il «prima»). Le foto vanno in
## foto/pareti_<prefisso>_<vista>.png.

## nome, piano, occhio x, y, altezza, guarda x, y, altezza (altezze dal pavimento del piano)
const VISTE := [
	["corr_b_sud", "pt", 11.8, 12.8, 1.7, 11.8, 30.0, 1.1],
	["corr_b_nord", "pt", 11.8, 33.3, 1.7, 11.8, 14.0, 1.3],
	["corr_c", "pt", 42.2, 12.8, 1.7, 42.2, 32.0, 1.1],
	["corr_c_nord", "pt", 42.2, 33.3, 1.7, 42.2, 14.0, 1.3],
	["corr_d", "pt", 13.6, 35.2, 1.7, 40.0, 35.2, 1.1],
	["corr_d_ovest", "pt", 45.4, 35.2, 1.7, 16.0, 35.2, 1.2],
	["sala_comune", "pt", 13.8, 6.0, 1.8, 40.0, 6.0, 1.3],
	["sala_comune_est", "pt", 40.4, 6.0, 1.8, 14.0, 6.0, 1.3],
	["nodo_ovest", "pt", 11.8, 4.2, 1.7, 11.8, 11.6, 1.1],
	["nodo_est", "pt", 42.2, 11.6, 1.7, 42.2, 4.2, 1.3],
	["mensa", "pt", 10.0, 12.6, 1.8, 3.0, 20.0, 1.3],
	["mensa_banco", "pt", 6.0, 13.0, 1.7, 5.0, 22.0, 1.4],
	["atrio", "pt", 53.2, 43.2, 1.7, 47.0, 38.6, 1.3],
	["disimpegno_o", "pt", 10.2, 6.8, 1.7, 5.4, 6.8, 1.2],
	["sotterraneo", "s", 11.8, 4.4, 1.7, 11.8, 30.0, 1.0],
	["sotterraneo_sud", "s", 11.8, 33.4, 1.7, 11.8, 8.0, 1.2],
	["disimpegno_s", "s", 10.2, 6.8, 1.7, 5.4, 6.8, 1.0],
	["lavanderia", "s", 9.8, 13.0, 1.8, 2.0, 22.0, 1.4],
	["corr_c1", "p1", 42.2, 12.8, 1.7, 42.2, 33.0, 1.1],
	["corr_d1", "p1", 48.6, 35.2, 1.7, 14.0, 35.2, 1.2],
	["sala_comune_p1", "p1", 10.0, 5.0, 1.7, 1.0, 1.0, 1.3],
	["infermeria", "pt", 48.6, 21.6, 1.8, 45.0, 13.0, 1.7],
	["biblioteca", "pt", 43.8, 28.6, 1.8, 51.0, 23.0, 1.7],
]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var prefisso := _arg(a, "--prefisso", "dopo")
	var solo := _arg(a, "--vista", "")
	var ora := _arg(a, "--ora", "12:40")
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	Sim.avvia(3, {"ora": ora})
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 6000:
		await get_tree().process_frame
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	Sim.ferma()
	partita.get_node("Popolazione").visible = false
	partita.get_node("Giocatori").visible = false
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	if a.has("--senza-decori"):
		# il «prima» nella stessa partita: spariscono i decori dei muri (gli arredi con l'etichetta, le mesh fuse, lancette
		# e cartelli); tutto il resto è uguale, così le due foto si confrontano pixel per pixel
		var arredi: Node = partita.get_node("Arredi")
		for n in arredi.call("con_etichetta", "decoro"):
			(n as Node3D).visible = false
		for pn in arredi.get_children():
			for nome in ["Decori", "DecoriTempo"]:
				if pn.has_node(nome):
					(pn.get_node(nome) as Node3D).visible = false
	if a.has("--buio"):
		partita.get_node("Edificio").imposta_buio(true)
		Stile.imposta_buio(true)
	if a.has("--celle-aperte"):
		for p in partita.get_node("Edificio").porte().values():
			if p.tipo == "bd" and p.modello == "A3-porta-cella":
				Rete.imposta_stato("porta/" + p.id, true)
	for k in 30:
		await get_tree().process_frame
	var tempo: Node = get_tree().get_first_node_in_group("tempo_arredi")
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	cam.far = 300.0
	add_child(cam)
	cam.make_current()
	var vis: Node = partita.get_node("Edificio").get_node_or_null("Visibilita")
	var edificio: Node = partita.get_node_or_null("Edificio")
	var fatte := 0
	for v in VISTE:
		if solo != "" and v[0] != solo:
			continue
		cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
		cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
		if a.has("--bagnato") and tempo and tempo.has_method("metti_bagnato"):
			# 2,5 m davanti alla telecamera, nel suo verso
			var d := Vector2(float(v[5]) - float(v[2]), float(v[6]) - float(v[3])).normalized()
			tempo.metti_bagnato(String(v[1]), float(v[2]) + d.x * 2.5 + d.y * 0.5, float(v[3]) + d.y * 2.5 - d.x * 0.5, 600.0)
			for k in 3:
				await get_tree().process_frame
		if vis and vis.has_method("aggiorna_subito"):
			vis.aggiorna_subito()
		if edificio and edificio.has_method("_aggiorna_luci"):
			edificio.call("_aggiorna_luci", true)
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://foto/pareti_%s_%s.png" % [prefisso, v[0]])
		print("foto: foto/pareti_%s_%s.png" % [prefisso, v[0]])
		fatte += 1
	get_tree().quit(0 if fatte > 0 else 1)


func _arg(a: PackedStringArray, nome: String, predefinito: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else predefinito
