extends Node
## Prova a occhio, fatta dalla macchina: da tanti punti di vista (scale, botole, tombino, scivolo, montacarichi,
## sala comune con i ballatoi, cortile, tetti) l'immagine con la regia della visibilità e l'occlusione accese deve
## essere identica a quella con tutto acceso. La simulazione si ferma e persone e giocatori si nascondono (respirano e
## aprono porte: cambierebbero fra una foto e l'altra; il loro strato lo controlla prova_visibilita): la scena è ferma
## e i pixel si confrontano uno a uno. Due giri: porte chiuse e porte tutte aperte.
## Uso: strumenti/foto.sh res://test/rifinitura/foto_visibilita.tscn [-- --solo-visibilita]
## (con --solo-visibilita l'occlusione di Godot resta spenta nei due casi: si confronta la sola regia dei piani)
## Salva in foto/visibilita_<vista>.png le viste che non tornano (con accanto la differenza), e in fondo dice quante.

const VISTE := [
	# nome, piano, occhio x, y, altezza, guarda x, y, altezza (altezze dal pavimento del piano)
	["sala_comune", "pt", 15.0, 6.0, 1.9, 30.0, 6.0, 1.6],
	["sala_comune_su", "pt", 20.0, 6.5, 1.7, 30.0, 6.0, 4.6],
	["ballatoio_giu", "p1", 16.0, 6.4, 1.8, 30.0, 6.4, -1.8],
	["scala_sc", "pt", 34.0, 6.0, 1.7, 38.0, 5.6, 3.0],
	["cortile", "pt", 15.0, 32.0, 2.2, 30.0, 20.0, 1.0],
	["cortile_alto", "pt", 20.0, 28.0, 5.5, 27.0, 31.0, 0.0],
	["tombino", "pt", 27.6, 31.6, 1.7, 27.0, 30.65, -1.0],
	["s1_pt_giu", "pt", 4.6, 11.0, 1.8, 2.0, 7.0, -2.5],
	["s1_pt_su", "pt", 4.0, 11.0, 1.6, 2.5, 7.5, 5.0],
	["s1_s_su", "s", 4.4, 11.2, 1.5, 2.2, 7.5, 4.5],
	["s1_meta", "s", 2.0, 9.5, 3.4, 3.0, 7.0, 3.0],
	["s1_disimpegno", "s", 8.0, 7.0, 1.7, 2.5, 8.5, 1.0],
	["s1_disimpegno_pt", "pt", 8.0, 7.0, 1.7, 2.5, 8.5, 0.0],
	["s4_s_su", "s", 9.0, 39.0, 1.6, 11.0, 38.5, 4.0],
	["s4_pianerottolo", "s", 11.5, 35.0, 1.7, 11.0, 39.0, 1.5],
	["s4_corridoio", "s", 11.8, 30.0, 1.7, 11.8, 38.0, 1.5],
	["s4_pt_giu", "pt", 12.0, 35.5, 1.7, 10.5, 38.5, -2.0],
	["s4_meta", "s", 11.0, 38.0, 3.3, 12.0, 39.0, 3.0],
	["montacarichi_s", "s", 9.6, 39.8, 1.7, 9.6, 42.3, 2.0],
	["montacarichi_pt", "pt", 7.5, 42.3, 1.7, 9.6, 42.3, -1.0],
	["scivolo_s", "s", 7.0, 10.5, 1.6, 10.0, 11.3, 3.0],
	["scivolo_pt", "pt", 8.5, 11.0, 1.6, 10.05, 11.3, 0.5],
	["portineria_botola", "pt", 47.4, 36.0, 1.7, 48.7, 35.0, -1.0],
	["cunicolo_est", "s", 47.5, 35.0, -0.9, 48.7, 35.0, 1.0],
	["cunicolo_pozzo_est", "s", 48.7, 35.0, -0.9, 48.7, 35.0, 4.0],
	["cunicolo_tombino", "s", 27.0, 31.4, -0.9, 27.0, 30.65, 2.0],
	["cunicolo_dritto", "s", 20.0, 35.0, -0.9, 40.0, 35.0, -1.0],
	["corridoio_sotterraneo", "s", 11.8, 6.0, 1.7, 11.8, 30.0, 1.2],
	["lavanderia", "s", 9.8, 13.0, 1.8, 2.0, 22.0, 0.8],
	["mensa", "pt", 9.9, 12.9, 1.9, 3.5, 19.0, 0.9],
	["baia", "pt", 4.0, 38.0, 1.8, 9.0, 41.0, 1.0],
	["uffici_p1", "p1", 20.0, 35.2, 1.7, 45.0, 35.2, 1.4],
	["tetto_basso", "p1", 8.0, 25.0, 1.9, 25.0, 20.0, -1.0],
	["tetto", "t", 20.0, 10.5, 1.9, 27.0, 24.0, -4.0],
	["s2_p1_giu", "p1", 50.0, 10.5, 1.7, 51.5, 7.5, -2.0],
	["s3_pt_su", "pt", 50.0, 37.5, 1.6, 51.0, 35.5, 5.0],
]

var _diverse := PackedStringArray()


func _ready() -> void:
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	var edificio: Node = partita.get_node("Edificio")
	var vis: Node = edificio.get_node("Visibilita")
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	cam.far = 300.0
	add_child(cam)
	for k in 10:
		await get_tree().process_frame
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
	# l'interfaccia non c'entra: la si spegne, così confrontiamo solo il 3D; e si ferma quello che si muove da sé
	# (i giocatori respirano, le ventole girano), che cambierebbe fra una foto e l'altra
	for c in partita.get_children():
		if c is CanvasLayer:
			c.visible = false
	partita.get_node("Giocatori").visible = false
	partita.get_node("Popolazione").visible = false
	Sim.ferma()
	var ventole := edificio.get_node_or_null("Ventole")
	if ventole:
		ventole.set("ferme", true)
	cam.make_current()
	var vp := get_viewport()
	var solo_visibilita := OS.get_cmdline_user_args().has("--solo-visibilita")
	var confronti := 0
	for giro in ["porte chiuse", "porte aperte"]:
		if giro == "porte aperte":
			for p in edificio.porte().values():
				p.imposta_subito(true)
			for k in 3:
				await get_tree().physics_frame
		for v in VISTE:
			cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
			cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
			# tutto acceso
			vis.attiva = false
			vp.use_occlusion_culling = false
			var a := await _foto()
			# con la regia e l'occlusione (con --solo-visibilita l'occlusione resta spenta: si prova la sola regia)
			vp.use_occlusion_culling = not solo_visibilita
			vis.attiva = true
			var b := await _foto()
			confronti += 1
			var d := _differenza(a, b)
			var nome: String = v[0] + ("" if giro == "porte chiuse" else "_aperte")
			var piani := []
			for q in ["s", "pt", "p1", "t"]:
				if vis.piani_contenuto[q]:
					piani.append(q)
			print("%-26s %-13s piani %-12s pixel diversi %d" % [nome, giro, ",".join(piani), d[0]])
			if d[0] > 0:
				_diverse.append(nome)
				var c := Image.create(a.get_width() * 2, a.get_height(), false, Image.FORMAT_RGB8)
				c.blit_rect(b, Rect2i(0, 0, b.get_width(), b.get_height()), Vector2i.ZERO)
				c.blit_rect(d[1], Rect2i(0, 0, a.get_width(), a.get_height()), Vector2i(a.get_width(), 0))
				c.save_png("res://foto/visibilita_%s.png" % nome)
	print("")
	if _diverse.is_empty():
		print("foto_visibilita: %d confronti, tutte le immagini identiche" % confronti)
	else:
		print("foto_visibilita: %d confronti, %d diverse: %s" % [confronti, _diverse.size(), ", ".join(_diverse)])
	get_tree().quit(0 if _diverse.is_empty() else 1)


func _foto() -> Image:
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


## [pixel che differiscono di più di 2 livelli, immagine con i pixel diversi in rosso]
func _differenza(a: Image, b: Image) -> Array:
	var n := 0
	var d := Image.create(a.get_width(), a.get_height(), false, Image.FORMAT_RGB8)
	d.fill(Color(0, 0, 0))
	var pa := a.get_data()
	var pb := b.get_data()
	var w := a.get_width()
	for i in range(0, pa.size(), 3):
		if absi(pa[i] - pb[i]) > 2 or absi(pa[i + 1] - pb[i + 1]) > 2 or absi(pa[i + 2] - pb[i + 2]) > 2:
			n += 1
			var k := i / 3
			d.set_pixel(k % w, k / w, Color(1, 0, 0))
	return [n, d]
