extends RefCounted
## Copione di Bruno: client, personaggio B, con i tasti veri (E simulato). Apre il suo armadietto nella C4, accende
## la tv, si siede sullo sgabello; aspetta che entri Carla; si alza, va in mensa e stacca l'estintore. Un agente lo
## vede: la frase nel riquadro (il fumetto qui no), B fermo, lo schermo che si oscura (qui sì), B nella sua cella,
## l'estintore di nuovo sulla staffa.

const C := preload("res://test/scena/copioni/rete_comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	rete.entra("127.0.0.1:%d" % int(a.porta), "Bruno")
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "Bruno è entrato")
	rete.chiedi_personaggio("B")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == "B", 10.0, "Bruno ha B")
	await a.barriera("scelti", 2)
	await a.aspetta(func() -> bool: return a.in_partita(), 30.0, "la partita si carica anche qui")
	await a.barriera("in_partita", 2)
	if Gioco.via1:
		Gioco.via1.queue_free()
	var o: Node = Gioco.oggetti
	var g_b: Giocatore = Gioco.giocatore("B")
	await a.barriera("pronti", 2)

	# --- il mio armadietto ------------------------------------------------------------------------------------------
	await a.metti("B", "pt", 24.45, 2.764, 180.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "cont:" + C.ARMADIETTO, 5.0, "l'armadietto è a tiro")
	# il server controlla la distanza con la sua copia della mia posizione, che dopo il salto arriva un po' dopo; e
	# appena caricata la partita il server può essere ancora indietro di qualche secondo: se non si apre, si riprova
	for i in 4:
		await a.pausa(1.0)
		await a.premi("interagisci")
		var scadenza := Time.get_ticks_msec() + 3000
		while not o.aperto(C.ARMADIETTO) and Time.get_ticks_msec() < scadenza:
			await a.pausa(0.1)
		if o.aperto(C.ARMADIETTO):
			break
		a.nota("l'armadietto non si è aperto (%s): riprovo" % [a.messaggi.back() if not a.messaggi.is_empty() else "nessun messaggio"])
	a.controlla(o.aperto(C.ARMADIETTO), "E: si apre")
	await a.pausa(1.0)
	a.controlla(C.anta_aperta(), "l'anta è aperta")
	a.controlla(C.contenuto_giusto(), "dentro asciugamano, bottiglia e foto, e si vedono")
	await a.barriera("armadietto", 2)

	# --- la tv ------------------------------------------------------------------------------------------------------
	await a.metti("B", "pt", 26.2, 1.4, 270.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "scena:tv", 5.0, "la tv è a tiro")
	await a.pausa(1.0)
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return C.schermo_acceso(), 5.0, "E: la tv si accende")
	await a.barriera("tv", 2)

	# --- lo sgabello ----------------------------------------------------------------------------------------------
	await a.metti("B", "pt", C.SGABELLO.x, C.SGABELLO.y, 270.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "scena:sedili", 5.0, "lo sgabello è a tiro")
	await a.pausa(1.0)
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return C.b_seduto(), 5.0, "E: mi siedo, fermo")
	await a.barriera("seduto", 2)
	await a.barriera("visto_tardi", 3, 120.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "scena:se:B", 5.0, "«Alzati» è a tiro")
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return Gioco.scena.posa("B").is_empty() and not g_b.bloccato, 5.0, "E: mi alzo")

	# --- l'estintore ------------------------------------------------------------------------------------------------
	await a.metti("B", "pt", 9.95, 13.6, 0.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "cont:" + C.STAFFA, 5.0, "la staffa dell'estintore è a tiro")
	await a.pausa(1.0)
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "estintore" and g_b.oggetto_in_mano() != null, 5.0,
		"E: ho in mano l'estintore e lo vedo")
	a.controlla(o.contenuto(C.STAFFA).is_empty(), "la staffa è vuota")
	a.messaggi.clear()
	await a.barriera("estintore", 3)

	# --- il rimprovero ----------------------------------------------------------------------------------------------
	var visto := {"dissolvenza": false, "fermo": false, "fumetto": false}
	var guarda := func() -> void:
		visto["dissolvenza"] = visto["dissolvenza"] or C.dissolvenza()
		visto["fermo"] = visto["fermo"] or g_b.bloccato
		visto["fumetto"] = visto["fumetto"] or C.fumetto() != ""
	await a.aspetta(func() -> bool:
		guarda.call()
		return C.riquadro() != "", 20.0, "un agente mi vede: la sua frase nel riquadro")
	a.nota("il riquadro: «%s»" % C.riquadro())
	await a.aspetta(func() -> bool:
		guarda.call()
		return a.messaggio_arrivato("estintore"), 5.0, "il rimprovero tra i messaggi")
	await a.aspetta(func() -> bool:
		guarda.call()
		return C.b_in_cella(), 15.0, "sono nella mia cella, libero, a mani vuote")
	a.controlla(not visto["fumetto"], "il fumetto sopra l'agente qui non c'è (la frase è nel riquadro)")
	a.controlla(visto["fermo"], "intanto sono stato fermo")
	a.controlla(visto["dissolvenza"], "e lo schermo si è oscurato")
	a.controlla(o.contenuto(C.STAFFA).size() == 1, "l'estintore è di nuovo sulla staffa")
	a.controlla(not o.aperto(C.ARMADIETTO), "l'armadietto si è richiuso")
	await a.barriera("rimproverato", 3, 60.0)

	# --- il piede di porco: lo stacco dal pannello e lo porto nel corridoio dell'Ala D ---------------------------------
	await a.metti("B", "pt", C.PANNELLO.x, C.PANNELLO.y, C.PANNELLO.z)
	await a.aspetta(func() -> bool: return a.a_tiro() == "cont:officina_pannello", 5.0, "il pannello degli attrezzi è a tiro")
	for i in 4:
		await a.pausa(1.0)
		await a.premi("interagisci")
		var scadenza := Time.get_ticks_msec() + 3000
		while Gioco.inventario("B").get("mano", "") != "piede_di_porco" and Time.get_ticks_msec() < scadenza:
			await a.pausa(0.1)
		if Gioco.inventario("B").get("mano", "") == "piede_di_porco":
			break
	a.controlla(Gioco.inventario("B").get("mano", "") == "piede_di_porco", "E: ho in mano il piede di porco")
	await a.metti("B", "pt", C.CORR_D.x, C.CORR_D.y, C.CORR_D.z)
	a.messaggi.clear()
	await a.barriera("leva", 3, 60.0)
	var visto_leva := {"motivo": "", "ambra": false}
	var guarda_leva := func() -> void:
		var ind: Dictionary = Gioco.sguardo.indicatore("B")
		if ind["fase"] == "rimprovero" and String(ind["motivo"]) != "":
			visto_leva["motivo"] = String(ind["motivo"])
	await a.aspetta(func() -> bool:
		guarda_leva.call()
		return C.riquadro().contains("dove credi di andare"), 25.0, "un agente mi vede con la leva: la sua frase nel riquadro")
	a.nota("il riquadro: «%s»" % C.riquadro())
	await a.aspetta(func() -> bool:
		guarda_leva.call()
		return visto_leva["motivo"].contains("piede di porco"), 5.0, "sul mio indicatore il perché del rimprovero")
	a.nota("l'indicatore: «%s»" % visto_leva["motivo"])
	await a.aspetta(func() -> bool:
		guarda_leva.call()
		return a.messaggio_arrivato("torna sul pannello"), 5.0, "tra i messaggi la conseguenza: la leva torna sul pannello")
	await a.aspetta(func() -> bool: return C.b_in_cella(), 15.0, "sono nella mia cella, a mani vuote")
	a.controlla(C.leva_sul_pannello(), "il piede di porco è di nuovo sul pannello (qui)")
	await a.barriera("leva_tolta", 3, 60.0)
	await a.barriera("fine", 3)
