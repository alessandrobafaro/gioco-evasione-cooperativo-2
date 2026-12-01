extends Node
## Fotografie delle targhe delle celle (ognuna con il suo numero: A 1–A 32, I 1–I 4 all'isolamento, sul muro sopra il
## vano: il nodo A3_Numero della Porta, con il meta «targa»), della gabbia
## degli attrezzi dell'officina (la scritta ATTREZZI si deve leggere dritta; la sua porta è la Porta pt:91, chiusa e
## aperta) e del chiudiporta A31 (porta del gruppo elettrogeno chiusa, a metà, aperta). Controlla i testi delle
## targhe e che la porta della gabbia sia collegata.
## Uso: strumenti/foto.sh res://test/rifinitura/foto_targhe.tscn   (esce con 1 se una targa manca o è doppia)

const VISTE := [
	# nome, piano, occhio x, y, altezza, guarda x, y, altezza
	["targhe_sala_comune_nord", "pt", 15.6, 6.4, 1.75, 15.6, 3.6, 2.1],
	["targhe_sala_comune_sud", "pt", 25.0, 5.4, 1.75, 25.0, 8.4, 2.1],
	["targhe_sala_comune_fila", "pt", 13.6, 5.6, 1.85, 22.0, 3.8, 2.0],
	["targhe_ballatoio", "p1", 30.6, 5.2, 1.75, 31.4, 3.6, 2.1],
	["targhe_isolamento", "s", 15.0, 6.4, 1.75, 17.5, 4.4, 2.0],
	["targa_porta_aperta", "pt", 36.0, 5.2, 1.7, 34.8, 3.5, 1.9],
	["gabbia_attrezzi", "pt", 22.0, 38.2, 1.7, 23.5, 41.5, 2.3],
	["gabbia_attrezzi_vicino", "pt", 23.6, 39.4, 1.75, 23.9, 40.8, 2.75],
	["gabbia_attrezzi_porta", "pt", 25.0, 38.3, 1.6, 25.0, 40.8, 1.3],
]


func _ready() -> void:
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	var edificio: Node = partita.get_node("Edificio")
	var errori := 0
	# i testi delle targhe
	var testi := {}
	for p in edificio.porte().values():
		var n := (p as Node).find_child("A3_Numero", true, false) as MeshInstance3D
		if n == null:
			continue
		var t := String(n.get_meta("targa", "(modello)"))
		testi[t] = int(testi.get(t, 0)) + 1
	var nomi := testi.keys()
	nomi.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	print("targhe: %d porte, %s" % [nomi.size(), ", ".join(nomi)])
	for t in testi:
		if testi[t] > 1 or t == "(modello)":
			print("  NO  targa %s su %d porte" % [t, testi[t]])
			errori += 1
	if nomi.size() != 36:
		print("  NO  attese 36 targhe (32 celle e 4 dell'isolamento), sono %d" % nomi.size())
		errori += 1
	# una porta di cella aperta: la targhetta resta sopra il vano, l'inferriata si apre verso la sala comune
	var aperta: Node = null
	for p in edificio.porte().values():
		if p.piano == "pt" and absf(p.centro.x - 34.85) < 0.3 and absf(p.centro.y - 3.8) < 0.2:
			aperta = p
	if aperta:
		aperta.imposta_subito(true)
	Sim.ferma()
	var cam := Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	for k in 5:
		await get_tree().process_frame
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
	partita.get_node("Giocatori").visible = false
	for c in partita.get_children():
		if c is CanvasLayer:
			c.visible = false
	cam.make_current()
	for v in VISTE:
		await _foto(cam, v)
	# la porta della gabbia è la Porta pt:91: aperta, si apre la porta della gabbia (e niente porta blindata)
	var pg: Porta = edificio.porta("pt:91")
	var collegata := pg != null and pg.modello == "" and pg._parti.size() == 1 and String((pg._parti[0]["nodo"] as Node).name) == "D3_Porta"
	print(("  ok  " if collegata else "  NO  ") + "la Porta pt:91 non ha un modello suo e apre D3_Porta della gabbia")
	if not collegata:
		errori += 1
	if pg:
		pg.imposta_subito(true)
		await _foto(cam, ["gabbia_attrezzi_porta_aperta", "pt", 25.0, 38.3, 1.6, 25.0, 40.8, 1.3])
		pg.imposta_subito(false)
	# il chiudiporta A31 della porta del gruppo elettrogeno: chiusa, a metà, aperta
	var gen: Porta = null
	for p in edificio.porte().values():
		if p.has_meta("chiusura_automatica"):
			gen = p
	if gen:
		for f in [0.0, 0.5, 1.0]:
			gen._applica(f)
			await _foto(cam, ["chiudiporta_%d" % roundi(f * 100.0), "s", 7.6, 36.4, 1.9, 8.4, 35.2, 2.0])
	else:
		print("  NO  non trovo la porta con il chiudiporta")
		errori += 1
	print("foto_targhe: " + ("tutto a posto" if errori == 0 else "%d errori" % errori))
	get_tree().quit(0 if errori == 0 else 1)


func _foto(cam: Camera3D, v: Array) -> void:
	cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
	cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://foto/%s.png" % v[0])
