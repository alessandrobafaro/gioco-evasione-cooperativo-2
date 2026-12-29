extends RefCounted
## Copione di Anna, che ospita (server e giocatore insieme), nella prova a più processi. Alla fine «cade»: si uccide
## da sola senza chiudere la connessione, e gli altri devono accorgersene e tornare al menu.

const Comune := preload("res://test/rete/copioni/comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	var t0 := Time.get_ticks_msec()
	var err: int = rete.ospita("Anna", a.porta)
	var ms := Time.get_ticks_msec() - t0
	a.controlla(err == OK, "ospita sulla porta %d" % a.porta)
	a.controlla(ms < 500, "ospita non aspetta UPnP (%d ms)" % ms)
	var porta_amici := int(a.arg.get("porta_amici", str(a.porta)))
	if a.arg.get("tramite", "no") != "no":
		await a.aspetta(func() -> bool: return rete.tramite.get("fase", "") == "aperto", 20.0, "il tramite dà il codice")
		a.scrivi("codice", rete.tramite.get("codice", ""))
	else:
		a.scrivi("codice", a.CodicePartita.codifica("127.0.0.1", porta_amici))
	a.scrivi("aperto", "")

	if rete.usa_upnp:
		await a.aspetta(func() -> bool: return rete.upnp.get("fase", "") != "in_corso", 20.0, "UPnP dà un esito senza bloccare")
		a.nota("UPnP: %s" % [rete.upnp])
		a.controlla(["fallita", "aperta", "nat_doppio"].has(rete.upnp.get("fase", "")) and String(rete.upnp.get("messaggio", "")).length() > 30,
			"UPnP: esito con un messaggio leggibile")

	await a.aspetta(func() -> bool: return rete.giocatori.size() == 4, 40.0, "entrano tutti e quattro")
	a.controlla(a.entrati.size() == 4, "giocatore_entrato quattro volte sul server (%d)" % a.entrati.size())
	var nomi := []
	for id in rete.giocatori:
		nomi.append(rete.nome_di(id))
	nomi.sort()
	a.controlla(nomi == ["Anna", "Bruno", "Carla", "Dario"], "nomi dei giocatori %s" % [nomi])
	await a.barriera("dentro", 4)
	await a.barriera("quinto", 5)
	a.controlla(rete.giocatori.size() == 4 and a.entrati.size() == 4, "il quinto non è entrato")

	# --- personaggi --------------------------------------------------------------------------------------------
	rete.chiedi_personaggio("A")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == "A", 5.0, "Anna ha A")
	await a.barriera("scelta_AB", 4)
	await a.barriera("via_C", 4)
	await a.aspetta(func() -> bool: return Comune.tutti_assegnati(rete), 20.0, "quattro personaggi a quattro giocatori diversi")
	await a.barriera("scelti", 4)
	var vinti := 0
	for n in ["Carla", "Dario"]:
		if a.leggi("C." + n) == "vinto":
			vinti += 1
	a.controlla(vinti == 1, "la richiesta doppia di C la vince uno solo (vinti: %d)" % vinti)
	a.controlla(rete.giocatore_di(a.id_di("Bruno")) == "B", "giocatore_di/id_di: Bruno ha B")
	var id_dario: int = a.id_di("Dario")
	var pd: String = rete.giocatore_di(id_dario)      # il personaggio di Dario, che più avanti esce e rientra

	# --- partita -----------------------------------------------------------------------------------------------
	a.controlla(rete.posso_iniziare(), "chi ospita può iniziare")
	rete.inizia_partita()
	await a.aspetta(func() -> bool: return a.in_partita(), 10.0, "Anna è in partita")
	a.controlla(a.sim.avvii == 1 and a.sim.seme == rete.seme and rete.seme != 0, "Sim.avvia(seme) sul server")
	await a.barriera("in_partita", 4)
	await Comune.movimento(a, 4)

	# --- stato -------------------------------------------------------------------------------------------------
	rete.imposta_stato("prova/porta", true)
	rete.imposta_stato("prova/porta", true)
	rete.imposta_stato("prova/dati", {"a": [1, 2, 3], "b": "ciao", "v": Vector3(1, 2, 3)})
	rete.imposta_stato("prova/temp", 5)
	rete.imposta_stato("prova/temp", null)
	rete.imposta_stato("prova/fine", 1)
	a.controlla(a.cambi_di("prova/porta") == 1 and a.cambi_di("prova/dati") == 1 and a.cambi_di("prova/temp") == 2
		and a.cambi_di("prova/fine") == 1, "stato_cambiato sul server solo per i cambi veri")
	await a.barriera("stato", 4)

	# --- richieste ---------------------------------------------------------------------------------------------
	rete.chiedi(&"prova/saluto", {"nome": "Anna"})
	var saluti := func() -> Array:
		return a.richieste.filter(func(r: Array) -> bool: return r[1] == &"prova/saluto")
	await a.aspetta(func() -> bool: return saluti.call().size() == 4, 15.0, "arrivano le quattro richieste")
	var giusti := 0
	for r in saluti.call():
		if rete.nome_di(r[0]) == r[2].get("nome", ""):
			giusti += 1
	a.controlla(giusti == 4, "ogni richiesta porta il peer giusto (%d su 4), anche quella del server" % giusti)
	await a.pausa(1.5)
	a.controlla(a.richieste.filter(func(r: Array) -> bool: return r[1] == &"prova/cattiva").is_empty(), "richiesta troppo grande scartata")
	for p in ["C", "D"]:
		a.controlla(a.nodo(p).position.distance_to(Vector3(99, 99, 99)) > 50.0, "il server non applica a %s lo stato mandato da Bruno" % p)
	await a.barriera("richieste", 4)

	# --- eventi ------------------------------------------------------------------------------------------------
	rete.annuncia(&"prova/rumore", {"x": 1.5, "piano": "pt"})
	a.controlla(a.eventi.size() == 1 and a.eventi[0][1].get("x") == 1.5, "annuncia emette evento anche sul server")
	await a.barriera("eventi", 4)
	await a.barriera("istantanee", 4)

	# --- Dario esce e rientra ----------------------------------------------------------------------------------
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 3 and rete.peer_di(pd) == 0, 15.0, "Dario esce e il suo %s torna libero" % pd)
	a.controlla(a.usciti.has(id_dario), "giocatore_uscito per Dario")
	await a.pausa(1.0)
	a.controlla(a.nodo(pd).position.distance_to(a.bersaglio(pd)) < 0.05, "%s resta dov'era" % pd)
	await a.barriera("uscito", 3)
	# il personaggio libero lo muove il server
	a.nodo(pd).position = a.bersaglio(pd) + Vector3(0, 0, 1)
	await a.barriera("spostato", 3)
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 4 and rete.peer_di(pd) != 0 and rete.nome_di(rete.peer_di(pd)) == "Dario",
		40.0, "Dario rientra e riprende %s" % pd)
	await a.vedi_arrivare(pd, a.bersaglio(pd) + Vector3(1, 0, 1), 20.0)
	await a.barriera("rientrato", 4)

	# --- caduta del server -------------------------------------------------------------------------------------
	await a.barriera("fine_partita", 4)
	await a.pausa(0.5)
	a.nota("il server cade adesso (SIGKILL a se stesso)")
	a.scrivi("esito." + a.nome, "OK" if a.errori.is_empty() else "\n".join(a.errori))
	a.scrivi("caduto", str(Time.get_unix_time_from_system()))
	OS.kill(OS.get_process_id())
