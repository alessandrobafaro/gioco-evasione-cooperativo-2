extends RefCounted
## Copione di Bruno, Carla e Dario, che entrano nella partita di Anna. Bruno entra con il codice partita, gli altri con
## l'indirizzo scritto in modi diversi (--entrata). Carla e Dario chiedono C nello stesso momento. Bruno prova a
## imbrogliare (richiesta troppo grande, stato di personaggi non suoi). Dario esce e rientra a partita iniziata. Alla
## fine il server cade: tutti devono tornare al menu con un messaggio; poi Bruno ospita una partita nuova e Carla ci
## entra (si ospita ed entra di nuovo senza riavviare il gioco).

const Comune := preload("res://test/rete/copioni/comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	var nome: String = a.nome
	await a.aspetta(func() -> bool: return a.esiste("aperto"), 30.0, "Anna ha aperto la partita")
	if nome == "Carla":
		await a.pausa(0.3)
	elif nome == "Dario":
		await a.pausa(0.6)
	var entrata: String = await _entrata(a)
	await _entra(a, entrata)
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 4, 40.0, "vedo tutti e quattro")
	a.controlla(a.stati_prima_di_entrato == 0, "nessuno stato prima della partita")
	a.controlla(rete.nome_di(1) == "Anna" and rete.nome_di(rete.mio_id()) == nome, "nomi giusti (server Anna, io %s)" % nome)
	a.controlla(not rete.sono_server() and rete.in_sessione() and not rete.posso_iniziare(), "sono un client che non può iniziare")
	await a.barriera("dentro", 4)
	await a.barriera("quinto", 5)
	a.controlla(rete.giocatori.size() == 4, "il quinto non è entrato")

	# --- personaggi --------------------------------------------------------------------------------------------
	if nome == "Bruno":
		rete.chiedi_personaggio("B")
		await a.aspetta(func() -> bool: return rete.mio_personaggio() == "B", 10.0, "Bruno ha B")
		rete.chiedi_personaggio("A")      # A è di Anna: non deve cambiare niente
	await a.barriera("scelta_AB", 4)
	await a.barriera("via_C", 4)
	if nome != "Bruno":
		rete.chiedi_personaggio("C")
		await a.aspetta(func() -> bool: return rete.peer_di("C") != 0, 10.0, "qualcuno ha preso C")
		var vinto: bool = rete.peer_di("C") == rete.mio_id()
		a.nota("richiesta doppia di C: %s" % ("vinta" if vinto else "persa"))
		a.scrivi("C." + nome, "vinto" if vinto else "perso")
		if not vinto:
			rete.chiedi_personaggio("D")
	await a.aspetta(func() -> bool: return Comune.tutti_assegnati(rete), 20.0, "quattro personaggi a quattro giocatori diversi")
	a.controlla(rete.peer_di("A") == 1 and rete.giocatore_di(rete.mio_id()) == rete.mio_personaggio(), "A resta ad Anna")
	await a.barriera("scelti", 4)
	var id_dario: int = a.id_di("Dario")
	var pd: String = rete.giocatore_di(id_dario)      # il personaggio di Dario, che più avanti esce e rientra

	# --- partita -----------------------------------------------------------------------------------------------
	await a.aspetta(func() -> bool: return a.in_partita(), 15.0, "la partita parte anche qui")
	a.controlla(rete.partita_in_corso and a.partite_iniziate == 1, "partita_iniziata una volta")
	await a.barriera("in_partita", 4)
	await Comune.movimento(a, 4)

	# --- stato -------------------------------------------------------------------------------------------------
	await a.aspetta(func() -> bool: return rete.stato.has("prova/fine"), 15.0, "arriva lo stato")
	a.controlla(a.cambi_di("prova/porta") == 1 and a.cambi_di("prova/dati") == 1 and a.cambi_di("prova/temp") == 2
		and a.cambi_di("prova/fine") == 1, "stato_cambiato solo per i cambi veri (porta %d, dati %d, temp %d)" % [
			a.cambi_di("prova/porta"), a.cambi_di("prova/dati"), a.cambi_di("prova/temp")])
	a.controlla(Comune.solo_prova(rete.stato) == Comune.stato_atteso(), "stato uguale a quello del server: %s" % [Comune.solo_prova(rete.stato)])
	a.controlla(rete.leggi_stato("prova/dati").get("v") == Vector3(1, 2, 3), "leggi_stato con un Vector3 dentro")
	await a.barriera("stato", 4)

	# --- richieste ---------------------------------------------------------------------------------------------
	rete.chiedi(&"prova/saluto", {"nome": nome})
	if nome == "Bruno":
		# imbrogli: passano dalla rete senza i controlli del client
		rete._chiedo.rpc_id(1, "prova/cattiva", {"x": "a".repeat(5000)})
		rete._chiedo_personaggio.rpc_id(1, "ZZZ")
		for p in ["A", "C", "D"]:
			for i in 5:
				rete._stato_giocatore.rpc_id(1, p, [Vector3(99, 99, 99), 0.0, "fermo"])
	await a.pausa(1.0)
	for p in rete.PERSONAGGI:
		if p != rete.mio_personaggio():
			a.controlla(a.nodo(p).position.distance_to(Vector3(99, 99, 99)) > 50.0, "nessuno vede %s nella posizione falsa" % p)
	a.controlla(rete.mio_personaggio() != "" and Comune.tutti_assegnati(rete), "le richieste false non hanno cambiato i personaggi")
	await a.barriera("richieste", 4)

	# --- eventi ------------------------------------------------------------------------------------------------
	await a.aspetta(func() -> bool: return a.eventi.size() == 1, 10.0, "arriva l'evento")
	if a.eventi.size() == 1:
		a.controlla(a.eventi[0][0] == &"prova/rumore" and a.eventi[0][1] == {"x": 1.5, "piano": "pt"}, "evento giusto: %s" % [a.eventi[0]])
	await a.barriera("eventi", 4)

	# --- simulazione -------------------------------------------------------------------------------------------
	await Comune.controlla_istantanee(a, 20)
	await a.barriera("istantanee", 4)

	# --- Dario esce e rientra ----------------------------------------------------------------------------------
	if nome == "Dario":
		await _esce_e_rientra(a)
	else:
		await a.aspetta(func() -> bool: return rete.giocatori.size() == 3 and rete.peer_di(pd) == 0, 15.0, "Dario esce e %s torna libero" % pd)
		a.controlla(a.usciti.has(id_dario), "giocatore_uscito per Dario")
		await a.pausa(1.0)
		a.controlla(a.nodo(pd).position.distance_to(a.bersaglio(pd)) < 0.05, "%s resta dov'era" % pd)
		await a.barriera("uscito", 3)
		await a.vedi_arrivare(pd, a.bersaglio(pd) + Vector3(0, 0, 1), 15.0)     # lo muove il server
		await a.barriera("spostato", 3)
		await a.aspetta(func() -> bool: return rete.giocatori.size() == 4 and rete.nome_di(rete.peer_di(pd)) == "Dario", 40.0,
			"Dario rientra e riprende %s" % pd)
		await a.vedi_arrivare(pd, a.bersaglio(pd) + Vector3(1, 0, 1), 20.0)
	await a.barriera("rientrato", 4)

	# --- caduta del server -------------------------------------------------------------------------------------
	await a.barriera("fine_partita", 4)
	var t0 := Time.get_ticks_msec()
	await a.aspetta(func() -> bool: return a.esiste("caduto"), 20.0, "il server è caduto")
	await a.aspetta(func() -> bool: return not a.sessioni_finite.is_empty(), 30.0, "mi accorgo che il server è caduto")
	a.nota("mi sono accorto della caduta dopo %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await a.aspetta(func() -> bool: return a.current_scene != null and a.current_scene.scene_file_path == "res://scene/principale.tscn",
		5.0, "torno al menu")
	a.controlla(not rete.in_sessione() and rete.giocatori.is_empty() and rete.stato.is_empty(), "tutto azzerato")
	if not a.sessioni_finite.is_empty():
		a.controlla(String(a.sessioni_finite[0]).length() > 20, "con un messaggio: %s" % a.sessioni_finite[0])

	# --- di nuovo, senza riavviare -------------------------------------------------------------------------------
	if nome == "Bruno":
		var porta2: int = a.porta + 1
		a.controlla(rete.ospita("Bruno", porta2) == OK, "Bruno ospita una partita nuova")
		if a.arg.get("tramite", "no") != "no":
			await a.aspetta(func() -> bool: return rete.tramite.get("fase", "") == "aperto", 20.0, "il tramite dà un codice nuovo")
			a.scrivi("riaperto", rete.tramite.get("codice", ""))
		else:
			a.scrivi("riaperto", "127.0.0.1:%d" % porta2)
		await a.aspetta(func() -> bool: return rete.giocatori.size() == 2, 20.0, "Carla entra nella partita nuova")
		await a.barriera("dentro2", 2)
		rete.inizia_partita()
		await a.aspetta(func() -> bool: return a.in_partita(), 10.0, "partita nuova iniziata")
		a.controlla(rete.mio_personaggio() == "A", "chi non sceglie riceve il primo libero (Bruno: %s)" % rete.mio_personaggio())
		await a.barriera("fine2", 2)
		await a.pausa(0.5)
		rete.esci()
		# chi chiude una partita resta nel menu: il processo non deve finire prima che l'avviso di chiusura sia partito
		# (smontare la scena del carcere tiene occupato il gioco per qualche decimo di secondo)
		await a.pausa(2.0)
	elif nome == "Carla":
		await a.aspetta(func() -> bool: return a.esiste("riaperto"), 20.0, "Bruno ha riaperto")
		await _entra(a, a.leggi("riaperto"))
		await a.aspetta(func() -> bool: return rete.giocatori.size() == 2 and rete.nome_di(1) == "Bruno", 10.0, "nella partita di Bruno")
		a.controlla(rete.stato.is_empty(), "lo stato della partita vecchia non c'è più")
		await a.barriera("dentro2", 2)
		await a.aspetta(func() -> bool: return a.in_partita(), 15.0, "partita nuova iniziata anche qui")
		a.controlla(rete.mio_personaggio() == "B", "chi non sceglie riceve il primo libero (Carla: %s)" % rete.mio_personaggio())
		await a.barriera("fine2", 2)
		# 25 s e non 15: se il processo di Bruno esce prima che parta il suo avviso di chiusura, me ne accorgo dal
		# silenzio, che richiede fino a 15 s
		await a.aspetta(func() -> bool: return not a.sessioni_finite.is_empty() and a.sessioni_finite.size() == 2, 25.0,
			"Bruno chiude e io torno al menu")
		if a.sessioni_finite.size() == 2 and not a.arg.has("ritardo"):
			# con perdita di pacchetti l'avviso di chiusura può perdersi: allora resta il messaggio generico
			a.controlla("ha chiuso" in String(a.sessioni_finite[1]), "il messaggio dice che chi ospita ha chiuso: %s" % a.sessioni_finite[1])


func _entrata(a: Object) -> String:
	var e: String = a.arg.get("entrata", "")
	if e == "codice":
		await a.aspetta(func() -> bool: return not a.leggi("codice").is_empty(), 10.0, "c'è il codice partita")
		return a.leggi("codice")
	return e


func _entra(a: Object, dove: String) -> void:
	var rete: Node = a.rete
	a.nota("entro con «%s»" % dove)
	var err: int = rete.entra(dove, a.nome)
	a.controlla(err == OK, "entra(%s) parte" % dove)
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "il server mi accetta")


func _esce_e_rientra(a: Object) -> void:
	var rete: Node = a.rete
	var mio: String = rete.mio_personaggio()
	var anagrafi_prima: int = a.sim.anagrafi_ricevute
	rete.torna_al_menu()
	await a.aspetta(func() -> bool: return a.current_scene != null and a.current_scene.scene_file_path == "res://scene/principale.tscn",
		5.0, "torno al menu")
	a.controlla(not rete.in_sessione() and rete.stato.is_empty() and rete.mio_personaggio() == "", "uscito: tutto azzerato")
	await a.aspetta(func() -> bool: return a.conta_file("b.spostato.") >= 3, 40.0, "gli altri hanno visto che sono uscito")
	var cambi_prima: int = a.stati_cambiati.size()
	var entrata: String = await _entrata(a)
	await _entra(a, entrata)
	var cambi_prova := (a.stati_cambiati.slice(cambi_prima, a.stati_prima_di_entrato) as Array).filter(
		func(c: Array) -> bool: return String(c[0]).begins_with("prova/")).size()
	a.controlla(cambi_prova == Comune.stato_atteso().size(),
		"tutto lo stato arriva prima di `entrato` (%d cambi della prova)" % cambi_prova)
	a.controlla(Comune.solo_prova(rete.stato) == Comune.stato_atteso(), "rientrando ricevo tutto lo stato: %s" % [Comune.solo_prova(rete.stato)])
	a.controlla(rete.partita_in_corso and rete.giocatori.size() == 4 and rete.peer_di(mio) == 0, "partita in corso, %s libero" % mio)
	a.controlla(a.sim.anagrafi_ricevute == anagrafi_prima + 1, "rientrando ricevo l'anagrafe")
	rete.chiedi_personaggio(mio)
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == mio, 10.0, "riprendo %s" % mio)
	var istantanee_prima: int = a.sim.istantanee_ricevute
	rete.raggiungi_partita()
	await a.aspetta(func() -> bool: return a.in_partita() and rete._sincronizzato, 15.0, "raggiungo la partita")
	await a.pausa(0.3)
	var dove: Vector3 = a.nodo(mio).position
	a.controlla(dove.distance_to(a.bersaglio(mio) + Vector3(0, 0, 1)) < 0.05, "%s riparte da dove l'ha lasciato il server (%s)" % [mio, dove])
	for p in rete.PERSONAGGI:
		if p != mio:
			await a.vedi_arrivare(p, a.bersaglio(p), 15.0)
	a.muovi(mio, a.bersaglio(mio) + Vector3(1, 0, 1), 1.0)
	await a.pausa(1.2)
	await a.aspetta(func() -> bool: return a.sim.istantanee_ricevute >= istantanee_prima + 10, 10.0, "le istantanee ripartono")
	a.controlla(not a.sim.istantanea_prima_di_anagrafe and a.sim.fuori_ordine == 0, "istantanee dopo l'anagrafe e in ordine")
