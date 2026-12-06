extends RefCounted
## Copione di Carla: entra a partita iniziata (quando il server ha scritto `pronto_tardi`) e trova le cose come le ha
## lasciate Bruno: l'armadietto aperto con la sua roba, la tv accesa, B seduto sullo sgabello. Poi vede B con
## l'estintore in mano e il rimprovero (il fumetto sì, la dissolvenza no), e B che torna in cella.

const C := preload("res://test/scena/copioni/rete_comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	await a.aspetta(func() -> bool: return a.esiste("pronto_tardi"), 200.0, "gli altri hanno preparato la partita")
	rete.entra("127.0.0.1:%d" % int(a.porta), "Carla")
	await a.aspetta(func() -> bool: return rete.in_sessione() and rete.partita_in_corso, 20.0, "Carla entra a partita iniziata")
	rete.raggiungi_partita()
	await a.aspetta(func() -> bool: return a.in_partita() and rete.mio_personaggio() != "", 30.0, "la partita si carica e ho un personaggio")
	if Gioco.via1:
		Gioco.via1.queue_free()
	await a.pausa(1.5)
	var o: Node = Gioco.oggetti
	a.controlla(rete.mio_personaggio() == "C", "ho C (%s)" % rete.mio_personaggio())
	a.controlla(o.aperto(C.ARMADIETTO) and C.anta_aperta(), "l'armadietto di Bruno è aperto")
	a.controlla(C.contenuto_giusto(), "dentro asciugamano, bottiglia e foto, e si vedono")
	a.controlla(C.schermo_acceso(), "la tv della C4 è accesa")
	if not await a.aspetta(func() -> bool: return C.b_seduto(), 5.0, "B è seduto sullo sgabello"):
		a.nota("B: " + C.descrivi_b())
	await a.barriera("visto_tardi", 3, 120.0)
	await a.barriera("estintore", 3)
	await a.aspetta(func() -> bool: return Gioco.giocatore("B").oggetto_in_mano() != null and o.contenuto(C.STAFFA).is_empty(), 5.0,
		"B ha in mano l'estintore, la staffa è vuota")
	var visto := {"dissolvenza": false}
	await a.aspetta(func() -> bool:
		visto["dissolvenza"] = visto["dissolvenza"] or C.dissolvenza()
		return C.fumetto() != "", 20.0, "il fumetto sopra l'agente")
	await a.aspetta(func() -> bool:
		visto["dissolvenza"] = visto["dissolvenza"] or C.dissolvenza()
		return C.b_in_cella(), 15.0, "B è nella sua cella")
	a.controlla(not visto["dissolvenza"], "qui lo schermo non si è oscurato")
	a.controlla(o.contenuto(C.STAFFA).size() == 1, "l'estintore è di nuovo sulla staffa")
	await a.barriera("rimproverato", 3, 60.0)
	# il piede di porco: B lo porta fuori dall'officina, l'agente lo vede, la leva torna sul pannello
	await a.barriera("leva", 3, 60.0)
	await a.aspetta(func() -> bool: return Gioco.giocatore("B").oggetto_in_mano() != null and not C.leva_sul_pannello(), 5.0,
		"B ha in mano il piede di porco, il pannello è vuoto")
	await a.aspetta(func() -> bool: return C.fumetto().contains("dove credi di andare"), 25.0, "il fumetto sopra l'agente: la frase degli attrezzi")
	await a.aspetta(func() -> bool: return C.b_in_cella() and C.leva_sul_pannello(), 15.0, "B è nella sua cella e la leva sul pannello")
	await a.barriera("leva_tolta", 3, 60.0)
	await a.barriera("fine", 3)
