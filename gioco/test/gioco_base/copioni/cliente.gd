extends RefCounted
## Copione di Bruno: client, personaggio B. Prende, dà, mette in un contenitore, apre una porta con i tasti veri
## (E, G, W, S simulati); manda richieste false; esegue i movimenti guidati decisi dal server e sale una scala a pioli.


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	var porta := int(a.porta)
	rete.entra("127.0.0.1:%d" % porta, "Bruno")
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "Bruno è entrato")
	rete.chiedi_personaggio("B")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == "B", 10.0, "Bruno ha B")
	await a.barriera("scelti", 2)
	await a.aspetta(func() -> bool: return a.in_partita(), 30.0, "la partita si carica anche qui")
	await a.barriera("in_partita", 2)
	# questa prova guarda i sistemi di base: la via 1 (i suoi interagibili, l'allarme della botola della portineria) la toglie
	if Gioco.via1:
		Gioco.via1.queue_free()
	var o: Node = Gioco.oggetti
	var g_a: Giocatore = Gioco.giocatore("A")
	var g_b: Giocatore = Gioco.giocatore("B")
	await a.pausa(0.5)

	# --- prendere, dare, posare, contenitore ---------------------------------------------------------------------
	await a.metti("B", "pt", 7.0, 9.6, 90.0)
	await a.barriera("posti", 2)
	await a.aspetta(func() -> bool: return o.nodo("prova_1") != null, 10.0, "vedo l'oggetto creato dal server")
	a.controlla(o.nodo("prova_1") != null and o.nodo("prova_1").global_position.distance_to(Vector3(7.0, 0.0, 10.2)) < 0.05, "al suo posto")
	await a.aspetta(func() -> bool: return a.a_tiro() == "ogg:prova_1", 5.0, "l'oggetto è a tiro")
	# il server controlla la distanza con la sua copia della mia posizione, che appena caricata la partita e dopo il
	# salto (teletrasporta) arriva con qualche decimo di secondo di ritardo
	await a.pausa(1.0)
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "lassativo", 5.0, "E: il server me lo dà in mano")
	a.controlla(g_b.oggetto_in_mano() != null, "e lo vedo in mano")
	await a.barriera("preso", 2)
	await a.metti("B", "pt", 7.0, 9.6, 180.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "gioc:A", 5.0, "A è a tiro")
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return Gioco.inventario("A").get("mano", "") == "lassativo" and g_a.oggetto_in_mano() != null, 5.0,
		"E: l'ho dato ad A e qui lo vedo nella sua mano")
	await a.barriera("dato", 2)
	await a.barriera("posato", 2)
	await a.aspetta(func() -> bool: return o.posto("prova_1").get("a") == "terra" and o.nodo("prova_1") != null and g_a.oggetto_in_mano() == null,
		5.0, "A l'ha posato: qui è a terra")
	var dove: Vector3 = o.posto("prova_1")["pos"]
	await a.metti("B", "pt", dove.x + 0.6, dove.z, 180.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "ogg:prova_1", 5.0, "di nuovo a tiro")
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "lassativo", 5.0, "lo riprendo")
	await a.metti("B", "pt", 5.868, 9.85, 90.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "carrello:biancheria_carrello_1", 5.0, "il carrello della biancheria è a tiro")
	var azioni: Array = Gioco.interazioni.a_tiro().get("azioni", [])
	a.controlla(not azioni.is_empty() and azioni[0]["testo"] == "Metti il lassativo nel carrello", "azione: %s" % [azioni])
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return o.contenuto("biancheria_carrello_1").has("prova_1") and o.nodo("prova_1") != null, 5.0,
		"E: è nel carrello e lo vedo lì")
	await a.barriera("contenitore", 2)

	# --- una porta ---------------------------------------------------------------------------------------------
	await a.metti("B", "pt", 6.45, 9.0, 270.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "porta:pt:67", 5.0, "la porta della biancheria è a tiro")
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return Gioco.edificio().porta("pt:67").aperta, 5.0, "E: la porta si apre")
	await a.aspetta(func() -> bool: return not Gioco.edificio().porta("pt:67").aperta, 9.0, "e si richiude")
	await a.barriera("porta", 2)

	# --- richieste false: il server le rifiuta -----------------------------------------------------------------
	a.messaggi.clear()
	Rete.chiedi(&"int/fai", {"id": "ogg:lontano", "a": 0})
	await a.aspetta(func() -> bool: return a.messaggio_arrivato("troppo lontano"), 5.0, "un oggetto lontano: «Sei troppo lontano.»")
	await a.metti("B", "pt", 5.9, 6.8, 180.0)
	Rete.chiedi(&"int/fai", {"id": "porta:pt:66", "a": 0})
	await a.aspetta(func() -> bool: return a.messaggio_arrivato("Chiusa a chiave"), 5.0, "una porta chiusa a chiave: «Chiusa a chiave.»")
	Rete.chiedi(&"int/fai", {"id": "porta:s:7", "a": 0})
	Rete.chiedi(&"int/fai", {"id": "non_esiste", "a": 0})
	Rete.chiedi(&"int/fai", {"id": "gioc:B", "a": 0})
	await a.pausa(1.0)
	# lo stato delle porte, non il battente: quello si apre anche qui davanti alle persone della simulazione (un agente
	# o il tecnico che passano di lì proprio in quel momento, con un seme sfortunato), e non c'entra con le richieste
	a.controlla(not Gioco.porte.aperta("pt:66") and not Gioco.porte.aperta("s:7") and Gioco.inventario("B").get("mano", "") == "",
		"niente è cambiato")
	await a.barriera("falsi", 2)
	await a.barriera("falsi_visti", 2)

	# --- movimenti decisi dal server, eseguiti qui ------------------------------------------------------------------
	var e := Gioco.edificio()
	var mv: Node = Gioco.movimenti
	await a.aspetta(func() -> bool: return g_b.bloccato and g_b.animazione == "cade", 10.0, "il server mi butta nello scivolo: bloccato, cade")
	var arrivo := e.punto("scivolo_arrivo")
	await a.aspetta(func() -> bool: return g_b.global_position.distance_to(arrivo) < 0.05, 5.0, "in fondo allo scivolo")
	await a.aspetta(func() -> bool: return g_b.bloccato and g_b.animazione == "a_terra", 3.0, "steso")
	await a.aspetta(func() -> bool: return not g_b.bloccato and mv.movimento("B").is_empty(), 10.0, "il server mi libera")
	await a.barriera("liberato", 2)
	var scala: Dictionary = {}
	for s in mv.scale():
		if s["id"] == "botola_portineria":
			scala = s
	var basso: Vector3 = scala["basso"]
	a.controlla(g_b.global_position.distance_to(basso) < 0.8, "e mi ha messo in fondo al pozzo (%.2f m)" % g_b.global_position.distance_to(basso))
	await a.metti("B", "s", basso.x - 0.5, basso.z, 0.0, basso.y + 0.02)
	await a.aspetta(func() -> bool: return a.a_tiro() == "scala:botola_portineria:basso", 5.0, "la scala è a tiro")
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return mv.movimento("B").get("tipo") == "scala" and g_b.bloccato, 5.0, "E: aggancio alla scala")
	await a.premi("muovi_avanti", 8.0)
	a.controlla(g_b.global_position.y > basso.y + 3.0 and g_b.global_position.y < -1.5, "sotto la botola chiusa mi fermo (y %.2f)" % g_b.global_position.y)
	await a.aspetta(func() -> bool: return a.a_tiro() == "porta:pt:botola", 5.0, "la botola è a tiro")
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return Gioco.edificio().porta("pt:botola").aperta, 5.0, "E: la apro da sotto")
	Input.action_press("muovi_avanti")
	await a.aspetta(func() -> bool: return mv.movimento("B").is_empty(), 8.0, "W: esco in cima")
	Input.action_release("muovi_avanti")
	a.controlla(absf(g_b.global_position.y) < 0.2 and not g_b.bloccato, "sono in portineria (y %.2f)" % g_b.global_position.y)
	await a.barriera("salito", 2)

	# --- spingere un carrello ---------------------------------------------------------------------------------------
	var carrello: Node3D = Gioco.arredi().trova("biancheria_carrello_2")
	var c0 := carrello.global_position
	await a.metti("B", "pt", 7.668, 9.95, 90.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "carrello:biancheria_carrello_2", 5.0, "il carrello è a tiro")
	var testi := []
	for az in Gioco.interazioni.a_tiro().get("azioni", []):
		testi.append("%s:%s" % [az["tasto"], az["testo"]])
	a.controlla(testi == ["E:Prendi qualcosa", "F:Spingi il carrello"], "azioni: %s" % [testi])
	await a.pausa(0.8)
	await a.premi("azione_alternativa")
	await a.aspetta(func() -> bool: return mv.movimento("B").get("tipo") == "spinge", 5.0, "F: spingo il carrello")
	await a.premi("muovi_indietro", 1.5)
	a.controlla(carrello.global_position.distance_to(c0) > 0.5, "il carrello viene con me (%.2f m)" % carrello.global_position.distance_to(c0))
	await a.pausa(0.5)
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return mv.movimento("B").is_empty() and not g_b.bloccato, 5.0, "E: lo lascio")
	await a.barriera("spinto", 2)
	await a.aspetta(func() -> bool: return g_b.bloccato and g_b.animazione == "portato", 10.0, "il server mi fa portare da un agente: bloccato, portato")
	var pop: Node = Gioco.partita().get_node("Popolazione")
	var vicino := false
	for pe in Sim.persone:
		var c: Node3D = pop.corpo(int(pe["id"]))
		if c and c.visible and String(pe.get("nome", "")) == "Portatore" and c.global_position.distance_to(g_b.global_position) < 1.3:
			vicino = true
	a.controlla(vicino, "e sto addosso all'agente che qui vedo")
	await a.barriera("portato", 2)
	await a.aspetta(func() -> bool: return not g_b.bloccato and mv.movimento("B").is_empty(), 6.0, "liberato")
	await a.barriera("posato_giu", 2)

	# --- parlare con una guardia (Gioco.chiacchiere, decide il server): qui l'agente si ferma e si gira verso B -------
	await a.barriera("chiacchiere", 2)
	var dove_era: Vector2 = g_b.pianta()   # alla fine B ci torna (Carla lo cerca dove l'ha lasciato l'agente)
	var trovato := {"id": -1}
	await a.aspetta(func() -> bool:
		for pe in Sim.persone:
			if String(pe.get("nome", "")) == "Chiacchierone" and pe.get("visibile", false) and int(pe.get("andatura", 0)) > 0:
				trovato["id"] = int(pe["id"])
				return true
		return false, 10.0, "vedo l'agente di ronda che cammina")
	var ag := int(trovato["id"])
	var mira := "chiacchiere:agenti@%d" % ag
	var fermo := func() -> bool:
		return int(Sim.persona_id(ag).get("andatura", 1)) == 0 and Sim.persona_id(ag).get("posa", "") == "parla"
	# L'agente cammina (e i corpi si attraversano): B si mette 2,4 m più avanti sulla sua strada, aspetta che arrivi a
	# tiro e gli parla subito. Qui l'agente si vede un po' in ritardo sul server: se il server lo trova già oltre B
	# («Sei troppo lontano»), o se la ronda ha girato, B riprova.
	var fermato := false
	for prova in 5:
		var pa: Dictionary = Sim.persona_id(ag)
		var d := deg_to_rad(float(pa["dir"]))
		var q := Vector2(float(pa["x"]), float(pa["y"])) + Vector2(cos(d), sin(d)) * 2.4
		await a.metti("B", "pt", q.x, q.y, rad_to_deg(d) + 180.0)
		var scade := Time.get_ticks_msec() + 3000
		while a.a_tiro() != mira and Time.get_ticks_msec() < scade:
			await a.process_frame
		if a.a_tiro() != mira:
			a.nota("prova %d: l'agente non arriva a tiro (%s)" % [prova + 1, a.a_tiro()])
			continue
		a.messaggi.clear()
		await a.premi("interagisci")
		scade = Time.get_ticks_msec() + 2000
		while not fermo.call() and Time.get_ticks_msec() < scade:
			await a.process_frame
		if fermo.call():
			fermato = true
			break
		a.nota("prova %d: non si è fermato (%s)" % [prova + 1, a.messaggi])
	a.controlla(fermato, "E «Parla» su un agente di ronda: qui l'agente è fermo, in posa «parla»")
	var scarto := func() -> float:
		var pa: Dictionary = Sim.persona_id(ag)
		var v := g_b.pianta() - Vector2(float(pa["x"]), float(pa["y"]))
		return absf(wrapf(rad_to_deg(v.angle()) - float(pa["dir"]), -180.0, 180.0))
	await a.aspetta(func() -> bool: return scarto.call() < 15.0, 3.0, "e girato verso B")
	a.controlla(scarto.call() < 15.0, "girato verso B (scarto %.0f°)" % scarto.call())
	await a.aspetta(func() -> bool:
		for m in a.messaggi:
			if m[2] == "frase" and m[3] == "Chiacchierone" and (m[1] == "" or m[1] == "B"):
				return true
		return false, 3.0, "la sua battuta arriva a B")
	var fermo_qui := Vector2(float(Sim.persona_id(ag)["x"]), float(Sim.persona_id(ag)["y"]))
	await a.pausa(1.5)
	a.controlla(Vector2(float(Sim.persona_id(ag)["x"]), float(Sim.persona_id(ag)["y"])).distance_to(fermo_qui) < 0.02, "resta fermo mentre parla")
	await a.barriera("chiacchierato", 2)
	# B se ne va: l'agente riparte
	await a.metti("B", "pt", 36.0, 6.0, 0.0)
	await a.aspetta(func() -> bool: return int(Sim.persona_id(ag).get("andatura", 0)) > 0, 6.0, "B se ne va: qui l'agente riparte")
	await a.metti("B", "pt", dove_era.x, dove_era.y, 90.0)
	await a.barriera("ripartito", 2)
	await a.barriera("visto", 3, 120.0)
	await a.barriera("fine", 3)
