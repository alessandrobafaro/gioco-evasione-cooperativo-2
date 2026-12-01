extends Node
## Fotografie delle schermate delle regole, alle due risoluzioni (1600×900 e 1280×720): l'indicatore dello sguardo nei
## suoi stati, le quattro schermate della giornata, l'avviso di perquisizione, il taccuino con qualche indizio, la mappa
## di ogni piano, i nomi sopra i compagni e i coni di debug. Gli stati si scrivono a mano (sguardo e giornata fermi).
## Uso: strumenti/foto.sh res://test/gioco_sguardo/foto_regole.tscn [-- --solo mappa]

var partita: Node
var solo := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.has("--solo") and a.find("--solo") + 1 < a.size():
		solo = a[a.find("--solo") + 1]
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await _aspetta(2.5)
	for ris in [Vector2i(1600, 900), Vector2i(1280, 720)]:
		if solo == "" or solo == "coni":
			get_window().size = ris
			await _coni("_%d" % ris.x)
	Gioco.sguardo.process_mode = Node.PROCESS_MODE_DISABLED
	Gioco.giornata.process_mode = Node.PROCESS_MODE_DISABLED
	# B e C qui vicino, per i nomi sopra la testa
	var pa: Dictionary = GiornataPartenza.punto("A")
	Gioco.giocatore("B").teletrasporta(Mondo.a_mondo("pt", pa["x"] - 4.0, pa["y"] + 0.6, 0.05), Mondo.rot_y(0))
	Gioco.giocatore("C").teletrasporta(Mondo.a_mondo("pt", pa["x"] - 7.5, pa["y"] + 2.0, 0.05), Mondo.rot_y(20))
	for ris in [Vector2i(1600, 900), Vector2i(1280, 720)]:
		get_window().size = ris
		await _aspetta(0.6)
		var suff := "_%d" % ris.x
		if solo == "" or solo == "indicatore":
			await _indicatore(suff)
		if solo == "" or solo == "schermate":
			await _schermate(suff)
		if solo == "" or solo == "taccuino":
			await _taccuino(suff)
		if solo == "" or solo == "mappa":
			await _mappa(suff)
	Sim.ferma()
	get_tree().quit()


func _aspetta(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _foto(nome: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://foto/regole_%s.png" % nome)
	print("foto ", nome)


func _sguardo(p: String, l: float, m: String, g: String, f: String = "") -> void:
	Rete.imposta_stato("sguardo/" + p, {"l": l, "m": m, "g": g, "f": f, "chi": "agente"})


func _indicatore(suff: String) -> void:
	_sguardo("A", 0.0, "", "")
	await _aspetta(0.8)
	await _foto("indicatore_vuoto" + suff)
	_sguardo("A", 0.55, "Sei fuori posto: officina", "richiamo")
	await _aspetta(0.8)
	await _foto("indicatore_sale" + suff)
	_sguardo("A", 1.0, "Sei in un luogo vietato: corridoio di servizio", "allarme")
	await _aspetta(0.8)
	await _foto("indicatore_pieno_allarme" + suff)
	_sguardo("A", 1.0, "Hai staccato il piede di porco dal pannello", "richiamo")
	await _aspetta(0.8)
	await _foto("indicatore_pieno_richiamo" + suff)
	_sguardo("A", 0.0, "Hai staccato il piede di porco dal pannello", "", "perquisizione")
	await _aspetta(0.8)
	await _foto("perquisizione" + suff)
	_sguardo("A", 0.0, "", "")


func _schermate(suff: String) -> void:
	var G: Node = Gioco.giornata
	var casi := [
		["allarme", G.FASE_FINE, {"tipo": "allarme", "motivo": "C è in un luogo vietato (corridoio di servizio), visto da una telecamera.", "personaggio": "C", "giorno": 1, "ora": "14:37"}],
		["fine_giornata", G.FASE_FINE, {"tipo": "fine", "motivo": "La giornata è finita.", "personaggio": "", "giorno": 2, "ora": "21:00"}],
		["giorno_nuovo", G.FASE_NOTTE, {"tipo": "fine", "motivo": "", "personaggio": "", "giorno": 2, "ora": "21:00"}],
		["vittoria", G.FASE_VITTORIA, {"tipo": "vittoria", "motivo": "Tutti e quattro fuori.", "personaggio": "", "giorno": 3, "ora": "14:52"}],
	]
	for c in casi:
		if c[1] == G.FASE_NOTTE:
			Rete.imposta_stato("giorno", 2)
		Rete.imposta_stato("giornata/esito", c[2])
		Rete.imposta_stato("giornata/fase", c[1])
		await _aspetta(1.2)
		await _foto("schermata_%s%s" % [c[0], suff])
		Rete.imposta_stato("giornata/fase", G.FASE_GIOCO)
		await _aspetta(0.9)
	Rete.imposta_stato("giorno", 1)


func _taccuino(suff: String) -> void:
	var pagina: Node = partita.get_node("Taccuino")
	pagina.apri()
	await _aspetta(0.4)
	await _foto("taccuino_vuoto" + suff)
	pagina.chiudi()
	var T: Node = Gioco.taccuino
	for id in ["anziano_buio", "foglio_guasti", "portiere_1", "piede_di_porco", "targa_generatore", "frigo_ristoro"]:
		T.scopri(id, ["A", "B", "C", "D"][randi() % 4])
	pagina.apri()
	await _aspetta(0.4)
	await _foto("taccuino" + suff)
	pagina.chiudi()


func _mappa(suff: String) -> void:
	var m: Node = Gioco.mappa
	m.apri()
	for piano in ["s", "pt", "p1", "t"]:
		m.mostra_piano(piano)
		await _aspetta(0.3)
		await _foto("mappa_%s%s" % [piano, suff])
	m.chiudi()


## I coni di debug, dall'alto, nella sala comune: un agente messo apposta, la ronda, i giocatori.
func _coni(suff: String) -> void:
	var pa: Dictionary = GiornataPartenza.punto("A")
	var ag: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Ag. Prova", "piano": "pt", "x": pa["x"] - 6.0, "y": 6.0, "dir": 0.0})
	Gioco.giocatore("C").teletrasporta(Mondo.a_mondo("pt", pa["x"] - 2.0, 5.2, 0.05))
	Gioco.sguardo.segna("C", "Prova: segnato", "richiamo", 0.0)
	Gioco.sguardo.mostra_coni(true)
	await _aspetta(1.0)
	await _foto("vista_giocatore" + suff)
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	rig.set_process(false)
	rig.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 80
	add_child(cam)
	cam.position = Mondo.a_mondo("pt", pa["x"] + 3.5, 6.0, 3.0)
	cam.look_at(Mondo.a_mondo("pt", pa["x"] - 6.0, 6.0, 0.0))
	cam.make_current()
	await _aspetta(0.6)
	await _foto("coni" + suff)
	Gioco.sguardo.togli_segno("C")
	Gioco.sguardo.mostra_coni(false)
	Sim.togli_persona(ag)
	cam.queue_free()
	rig.set_process(true)
	rig.set_physics_process(true)
	(rig as TelecameraGiocatore).camera.make_current()
	Gioco.sguardo.annulla_richiamo("C")
	Gioco.giornata.riporta_al_punto_di_partenza("C")
	await _aspetta(0.5)
