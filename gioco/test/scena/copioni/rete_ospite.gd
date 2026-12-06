extends RefCounted
## Copione di Anna: ospita (server, A) nella prova in rete delle cose di tutti i giorni (prova_scena_rete.sh). Guarda
## che quello che fa Bruno (B, client) con i tasti veri arrivi qui uguale: l'armadietto aperto con la sua roba, la tv
## accesa, B seduto sullo sgabello, l'estintore nella mano di B e la staffa vuota. Poi mette un agente in mensa che
## vede B con l'estintore: rimprovero (il fumetto qui si vede, la dissolvenza no), B in cella, l'estintore di nuovo
## sulla staffa, l'armadietto aperto da B richiuso, la tv ancora accesa.

const C := preload("res://test/scena/copioni/rete_comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	a.controlla(rete.ospita("Anna", a.porta) == OK, "ospita sulla porta %d" % a.porta)
	a.scrivi("aperto", "")
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 2, 40.0, "entra Bruno")
	rete.chiedi_personaggio("A")
	await a.barriera("scelti", 2)
	rete.inizia_partita()
	await a.aspetta(func() -> bool: return a.in_partita(), 20.0, "Anna è in partita")
	await a.barriera("in_partita", 2)
	# questa prova guarda le cose di tutti i giorni: la via 1 la toglie; delle ronde vere non conta nessuno (l'agente
	# che vede B lo mette la prova)
	if Gioco.via1:
		Gioco.via1.queue_free()
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	var o: Node = Gioco.oggetti
	var g_b: Giocatore = Gioco.giocatore("B")
	await a.metti("A", "pt", 20.0, 6.0, 0.0)
	await a.barriera("pronti", 2)

	# --- l'armadietto, la tv, lo sgabello -------------------------------------------------------------------------
	await a.aspetta(func() -> bool: return o.aperto(C.ARMADIETTO), 30.0, "Bruno ha aperto il suo armadietto")
	await a.pausa(1.0)
	a.controlla(C.anta_aperta(), "qui l'anta è aperta")
	a.controlla(C.contenuto_giusto(), "dentro asciugamano, bottiglia e foto, e si vedono")
	await a.barriera("armadietto", 2)
	await a.aspetta(func() -> bool: return C.schermo_acceso(), 30.0, "Bruno ha acceso la tv: qui lo schermo è acceso")
	await a.barriera("tv", 2)
	if not await a.aspetta(func() -> bool: return C.b_seduto(), 30.0, "Bruno si è seduto: qui B è sullo sgabello, fermo"):
		a.nota("B: " + C.descrivi_b())
	await a.barriera("seduto", 2)

	# --- Carla entra a partita iniziata -------------------------------------------------------------------------------
	a.scrivi("pronto_tardi", "")
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 3, 60.0, "entra Carla")
	await a.barriera("visto_tardi", 3, 120.0)

	# --- l'estintore, e l'agente che lo vede ---------------------------------------------------------------------------
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "estintore", 30.0, "Bruno ha staccato l'estintore")
	a.controlla(o.contenuto(C.STAFFA).is_empty() and Gioco.arredi().trova(C.STAFFA).is_visible_in_tree(), "la staffa resta al muro, vuota")
	await a.aspetta(func() -> bool: return g_b.oggetto_in_mano() != null, 5.0, "e qui lo vedo nella mano di B")
	await a.barriera("estintore", 3)
	var ag: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Ag. Prova", "piano": "pt", "x": 5.5, "y": 12.7, "dir": 0.0})
	Gioco.sguardo.filtro_osservatori = func(oss: Dictionary) -> bool: return oss["tipo"] != "telecamera" and int(oss["id"]) == ag
	var visto := {"dissolvenza": false}
	await a.aspetta(func() -> bool:
		visto["dissolvenza"] = visto["dissolvenza"] or C.dissolvenza()
		return Gioco.sguardo.indicatore("B")["fase"] == "rimprovero", 15.0, "l'agente vede B con l'estintore: rimprovero")
	await a.aspetta(func() -> bool:
		visto["dissolvenza"] = visto["dissolvenza"] or C.dissolvenza()
		return C.fumetto() != "", 5.0, "il fumetto sopra l'agente")
	a.nota("il fumetto: «%s»" % C.fumetto())
	await a.aspetta(func() -> bool:
		visto["dissolvenza"] = visto["dissolvenza"] or C.dissolvenza()
		return C.b_in_cella() and Gioco.sguardo.indicatore("B")["fase"] == "", 15.0, "B è nella sua cella, libero, a mani vuote")
	a.controlla(not visto["dissolvenza"], "qui lo schermo non si è oscurato (non è A il rimproverato)")
	a.controlla(o.contenuto(C.STAFFA).size() == 1, "l'estintore è di nuovo sulla staffa")
	a.controlla(not o.aperto(C.ARMADIETTO), "l'armadietto aperto da B si è richiuso")
	a.controlla(C.schermo_acceso(), "la tv resta accesa")
	await a.barriera("rimproverato", 3, 60.0)

	# --- il piede di porco fuori dall'officina -------------------------------------------------------------------------
	Sim.togli_persona(ag)
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "piede_di_porco", 40.0, "Bruno ha staccato il piede di porco")
	await a.barriera("leva", 3, 60.0)
	var ag2: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Ag. Prova", "piano": "pt", "x": C.AGENTE_CORR_D.x, "y": C.AGENTE_CORR_D.y, "dir": C.AGENTE_CORR_D.z})
	Gioco.sguardo.filtro_osservatori = func(oss: Dictionary) -> bool: return oss["tipo"] != "telecamera" and int(oss["id"]) == ag2
	await a.aspetta(func() -> bool: return Gioco.sguardo.indicatore("B")["fase"] == "rimprovero", 20.0, "l'agente vede B con la leva: rimprovero")
	await a.aspetta(func() -> bool: return C.fumetto().contains("dove credi di andare"), 5.0, "il fumetto sopra l'agente: la frase degli attrezzi")
	a.nota("il fumetto: «%s»" % C.fumetto())
	await a.aspetta(func() -> bool: return C.b_in_cella() and Gioco.sguardo.indicatore("B")["fase"] == "", 15.0, "B è nella sua cella, a mani vuote")
	a.controlla(C.leva_sul_pannello(), "il piede di porco è di nuovo sul pannello dell'officina")
	await a.barriera("leva_tolta", 3, 60.0)
	await a.barriera("fine", 3)
