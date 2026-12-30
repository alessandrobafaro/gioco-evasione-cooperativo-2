extends Node
## Fotografie del pannello delle opzioni: nel menu iniziale (anche le pagine «Suoni» e «Crediti») e, sopra la partita, nel menu di pausa (con il contatore
## dei fotogrammi acceso). Non salva niente: le opzioni si cambiano senza scriverle e alla fine si rileggono.
## Uso: strumenti/foto.sh res://test/rifinitura/foto_opzioni.tscn

func _ready() -> void:
	var o: Node = Stile.opzioni()
	# menu iniziale con le opzioni aperte
	var menu: Control = load("res://src/ui/menu/menu.gd").new()
	add_child(menu)
	for k in 3:
		await get_tree().process_frame
	menu.mostra_opzioni()
	await _foto("opzioni_menu_iniziale")
	# nel fumetto ci sono anche le righe delle linee d'inchiostro: la pagina più alta
	var stile_prima: Variant = o.valore("stile")
	o.imposta("stile", "fumetto", false)
	await _foto("opzioni_menu_fumetto")
	o.imposta("stile", stile_prima, false)
	# le altre pagine del pannello: i volumi e i crediti
	var pannello := _con_pagine(menu)
	if pannello:
		pannello.call("mostra_pagina", "Suoni")
		await _foto("opzioni_suoni")
		pannello.call("mostra_pagina", "Crediti")
		await _foto("opzioni_crediti")
	menu.queue_free()
	# la partita con il menu di pausa e le opzioni, contatore acceso
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	Sim.avvia(3, {"ora": "12:20"})
	o.imposta("contatore_fps", true, false)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 3000:
		await get_tree().process_frame
	await _foto("opzioni_contatore")
	var mp: Node = partita.get_node("MenuPartita")
	mp.apri()
	mp.apri_opzioni()
	await _foto("opzioni_menu_pausa")
	o.carica()
	o.applica_tutto()
	get_tree().quit()


func _con_pagine(n: Node) -> Node:
	if n.has_method("mostra_pagina"):
		return n
	for c in n.get_children():
		var r := _con_pagine(c)
		if r:
			return r
	return null


func _foto(nome: String) -> void:
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://foto/%s.png" % nome)
