extends RefCounted
## Fotografie del collaudo (con lo schermo finto): un giocatore nuovo dal menu (Ospita, Inizia), il primo sguardo, il
## taccuino e la mappa; gli interagibili evidenziati sugli arredi (con le superfici unite); il menu Opzioni a partita
## iniziata e le tre qualità; il buio; i piani visti dalle botole e dallo scivolo; HUD, mappa e taccuino dopo un
## allarme, dopo la notte e dopo la vittoria. Le foto vanno in foto/collaudo_*.png.
## Uso (dalla cartella gioco/):
##   strumenti/foto.sh -s res://test/gioco_base/attore_gioco.gd -- --copione res://test/collaudo/copioni/foto.gd \
##       --nome Foto --dir /tmp/foto_collaudo --porta 24800 --limite 1500
## (--solo <gruppo> fa solo un gruppo: menu, arredi, opzioni, buio, piani, giornate)

const Aiuto := preload("res://test/collaudo/copioni/aiuto.gd")

var a: Object
var h: RefCounted
var solo := ""


func esegui(attore: Object) -> void:
	a = attore
	h = Aiuto.new(a)
	solo = String(a.arg.get("solo", ""))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	# --- il menu, come un giocatore nuovo ------------------------------------------------------------------------------
	a.change_scene_to_file("res://scene/principale.tscn")
	await a.aspetta(func() -> bool: return a.current_scene != null and a.current_scene.has_method("_su_ospita"), 20.0, "il menu iniziale c'è")
	var menu: Node = a.current_scene
	await a.pausa(1.0)
	await foto("menu_inizio")
	var campo: LineEdit = menu.get("_campo_nome")
	if campo:
		campo.text = "Collaudo"
	menu.call("_su_ospita")
	await a.aspetta(func() -> bool: return a.rete.in_sessione(), 20.0, "ospito")
	await a.pausa(1.5)
	await foto("menu_sala")
	menu.call("_su_inizia")
	await a.aspetta(func() -> bool: return a.in_partita(), 40.0, "la partita comincia")
	await a.pausa(4.0)
	a.nota("in partita con %s, alle %s" % [a.mio(), Sim.ora()])
	# le foto mettono i personaggi di colpo anche in luoghi vietati: nessuno li vede (lo sguardo non c'entra qui)
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	await foto("inizio")
	var g: Giocatore = Gioco.giocatore(a.mio())
	if _fa("menu"):
		var rig := TelecameraGiocatore.di(g)
		rig.quarto = posmod(rig.quarto + 2, 4)          # la vista dalla parte opposta
		await a.pausa(0.8)
		await foto("inizio_girato")
		rig.quarto = posmod(rig.quarto - 2, 4)
		await _pagina("taccuino", "taccuino_vuoto")
		await _pagina("mappa", "mappa_inizio")
		# il regolamento sulla bacheca della sala comune: evidenziato, e letto
		await h.metti("A", "pt", 29.4, 4.9, 29.4, 3.8)
		await a.pausa(0.8)
		await foto("bacheca_a_tiro")
		await a.premi("interagisci")
		await a.pausa(0.8)
		await foto("bacheca_letta")
		await a.premi("interagisci")
	if _fa("arredi"):
		# arredi della via evidenziati (le superfici sono unite: l'evidenziatura è un material_overlay)
		await h.prendi("C")
		await h.metti("C", "pt", 24.95, 40.1, 24.95, 40.8)
		await h.usa("porta:pt:91", "Apri")
		await h.metti("C", "pt", 25.4, 42.95, 25.4, 44.0)
		await a.pausa(0.8)
		await foto("pannello_a_tiro")
		await h.prendi("D")
		await h.metti("D", "pt", 5.87, 9.75, 5.87, 11.0)
		await a.pausa(0.8)
		await foto("carrello_a_tiro")
		await h.metti("D", "pt", 8.35, 11.3, 9.35, 11.3)
		await a.pausa(0.8)
		await foto("scivolo_a_tiro")
		await h.prendi("A")
		await h.metti("A", "s", 11.8, 1.35, 11.8, 0.3)
		await a.pausa(0.8)
		await foto("saracinesca_a_tiro")
	if _fa("opzioni"):
		var mp: Node = a.current_scene.get_node_or_null("MenuPartita")
		await h.prendi("A")
		await h.metti("A", "pt", 15.5, 6.0, 30.0, 6.0)
		if mp:
			mp.call("apri")
			await a.pausa(0.8)
			await foto("pausa")
			mp.call("apri_opzioni")
			await a.pausa(0.8)
			await foto("opzioni")
			mp.call("chiudi_opzioni")
			mp.call("chiudi")
		for q in ["bassa", "media", "alta"]:
			Stile.opzioni().imposta("qualita", q, false)
			await a.pausa(1.5)
			await foto("qualita_" + q)
	if _fa("corridoio"):
		# la vista nel corridoio di servizio (stretto, con i condotti sotto il soffitto)
		await h.prendi("A")
		for y in [10.0, 20.0, 28.0]:
			await h.metti("A", "s", 11.8, y, 11.8, y + 10.0)
			await a.pausa(1.0)
			await foto("corridoio_%d" % int(y))
		await h.metti("A", "s", 11.8, 30.0, 11.8, 18.0)
		await a.pausa(1.0)
		await foto("corridoio_verso_nord")
	if _fa("buio"):
		await h.prendi("A")
		await h.metti("A", "s", 11.8, 8.0, 11.8, 30.0)
		await foto("sotterraneo_luce")
		Rete.imposta_stato("buio", true)
		await a.pausa(1.5)
		await foto("sotterraneo_buio")
		await h.metti("A", "s", 7.6, 35.2, 1.5, 40.0)
		await a.pausa(0.8)
		await foto("generatore_buio")
		await h.metti("A", "pt", 15.5, 6.0, 30.0, 6.0)
		await a.pausa(0.8)
		await foto("sala_comune_buio")
		await h.metti("A", "pt", 47.0, 39.4, 52.0, 43.8)
		await a.pausa(0.8)
		await foto("atrio_buio")
		Rete.imposta_stato("buio", null)
		await a.pausa(1.0)
	if _fa("piani"):
		# dal cunicolo, sotto la botola della portineria aperta; dalla portineria, giù nella botola
		Gioco.porte.apri("pt:botola", 0.0)
		await h.prendi("B")
		await h.metti("B", "s", 46.6, 35.0, 48.7, 35.0, -5.78)
		await a.pausa(1.0)
		await foto("cunicolo_sotto_botola")
		await h.metti("B", "pt", 47.3, 36.4, 48.7, 35.0)
		await a.pausa(1.0)
		await foto("portineria_botola_aperta")
		# B sale per la scala a pioli fino a metà: la vista fra i due piani
		await h.metti("B", "s", 48.1, 35.0, 48.7, 35.0, -5.78)
		await h.usa("scala:botola_portineria:basso", "Sali")
		await h.pioli("B", true, 25.0, func() -> bool: return Gioco.giocatore("B").global_position.y > -1.5)
		await a.pausa(0.5)
		await foto("pioli_portineria")
		await h.pioli("B", true)
		await a.pausa(0.5)
		await foto("uscito_in_portineria")
		# D nello scivolo: mentre cade e dentro il carrello di sotto
		await h.prendi("D")
		await h.metti("D", "pt", 5.87, 9.75, 5.87, 11.0)
		await h.usa("carrello:biancheria_carrello_1", "Prendi")
		if not Gioco.interfaccia.contenuto()["scelta"].is_empty():
			await h.rispondi(0)
		await h.metti("D", "pt", 8.35, 11.3, 9.35, 11.3)
		await h.usa("cont:scivolo_pt", "Butta")
		await a.pausa(0.5)
		await h.usa("via1:scivolo", "Buttati")
		await a.pausa(0.6)
		await foto("scivolo_cade")
		await a.aspetta(func() -> bool: return Gioco.movimenti.nascosto("D"), 6.0, "D è nel carrello sotto lo scivolo")
		await a.pausa(0.5)
		await foto("scivolo_nel_carrello")
		await h.usa("carrello:scivolo_carrello_arrivo", "Esci")
		Gioco.porte.chiudi("pt:botola")
	if _fa("giornate"):
		# dopo un allarme: la schermata, la notte, il giorno 2 (HUD, taccuino, mappa)
		await h.prendi("A")
		Gioco.giornata.durata_esito = 3.0
		Gioco.giornata.durata_notte = 3.0
		Gioco.giornata.allarme("Collaudo: un agente ti ha visto nel locale del generatore.", "A")
		await a.pausa(1.0)
		await foto("allarme")
		await a.aspetta(func() -> bool: return Gioco.giornata.fase() == Gioco.giornata.FASE_NOTTE, 10.0, "la notte")
		await a.pausa(0.5)
		await foto("notte")
		await a.aspetta(func() -> bool: return Gioco.giornata.in_corso(), 15.0, "il giorno 2")
		await a.pausa(2.0)
		await foto("giorno2")
		await _pagina("taccuino", "giorno2_taccuino")
		await _pagina("mappa", "giorno2_mappa")
		# la vittoria: i quattro sulla strada
		Rete.imposta_stato("buio", true)
		for p in ["B", "C", "D", "A"]:
			await h.prendi(p)
			await h.metti(p, "pt", 50.0, 43.2, 50.0, 46.0)
			if not Gioco.porte.aperta("pt:17"):
				await h.usa("porta:pt:17", "Apri")
			await h.cammina(p, [[50.0, 45.8]], func() -> bool: return Gioco.giornata.e_fuori(p))
		await a.aspetta(func() -> bool: return Gioco.giornata.fase() == Gioco.giornata.FASE_VITTORIA, 10.0, "la vittoria")
		await a.pausa(1.0)
		await foto("vittoria")
		await a.pausa(3.0)
		await foto("vittoria_dopo")
		await _pagina("taccuino", "vittoria_taccuino")
		await _pagina("mappa", "vittoria_mappa")
	a.nota("foto fatte")


func _fa(gruppo: String) -> bool:
	return solo == "" or gruppo in solo.split(",")


## Apre una pagina (taccuino, mappa) con il suo tasto, la fotografa, la richiude.
func _pagina(azione: String, nome: String) -> void:
	# (il tasto lo leggono le pagine in _unhandled_input, da un evento: Input.action_press non basta)
	var ev := InputEventAction.new()
	ev.action = azione
	ev.pressed = true
	Input.parse_input_event(ev)
	await a.pausa(0.8)
	await foto(nome)
	var ev2 := InputEventAction.new()
	ev2.action = azione
	ev2.pressed = true
	Input.parse_input_event(ev2)
	await a.pausa(0.3)
	for p in a.get_nodes_in_group("pagine_regole"):
		if p.call("aperta"):
			p.call("chiudi")


func foto(nome: String) -> void:
	for k in 3:
		await a.process_frame
	await RenderingServer.frame_post_draw
	var img: Image = a.root.get_viewport().get_texture().get_image()
	img.save_png("res://foto/collaudo_%s.png" % nome)
	a.nota("foto collaudo_%s (%s, %s)" % [nome, Sim.ora() if Sim.has_method("ora") else "", a.mio()])
