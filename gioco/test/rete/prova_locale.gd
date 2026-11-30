extends SceneTree
## Prova di Rete in un processo solo: senza sessione fa da server locale con un giocatore (come il vecchio segnaposto);
## ospita ed esce due volte di fila sulla stessa porta; una porta occupata dà un errore leggibile; partita.tscn aperta
## senza sessione mette i quattro giocatori davanti alla cella e fa giocare con A.
## strumenti/prova.sh res://test/rete/prova_locale.gd

var _errori := 0
var rete: Node


func _controlla(cond: bool, cosa: String) -> void:
	if not cond:
		_errori += 1
		printerr("FALLITO: ", cosa)


func _initialize() -> void:
	rete = root.get_node("Rete")
	rete.usa_upnp = false
	_esegui.call_deferred()


func _esegui() -> void:
	# --- senza sessione: server locale --------------------------------------------------------------------------
	_controlla(rete.sono_server() and rete.mio_id() == 1 and not rete.in_sessione(), "senza sessione è un server locale con id 1")
	var cambi: Array = []
	rete.stato_cambiato.connect(func(k: String, v: Variant) -> void: cambi.append([k, v]))
	rete.imposta_stato("prova/porta", true)
	rete.imposta_stato("prova/porta", true)
	rete.imposta_stato("prova/lista", [1, 2, 3])
	var l: Array = rete.leggi_stato("prova/lista")
	l.append(4)
	rete.imposta_stato("prova/lista", l)
	rete.imposta_stato("prova/lista", [1, 2, 3, 4])
	rete.imposta_stato("prova/numero", 1)
	rete.imposta_stato("prova/numero", 1.0)
	rete.imposta_stato("prova/porta", null)
	rete.imposta_stato("prova/mai", null)
	# porta true, lista [1,2,3], lista [1,2,3,4], numero 1, numero 1.0 (cambia il tipo), porta tolta
	_controlla(cambi.size() == 6, "stato_cambiato solo quando cambia davvero: %s" % [cambi])
	_controlla(rete.leggi_stato("prova/lista") == [1, 2, 3, 4], "leggi_stato dà il valore giusto")
	_controlla(not rete.stato.has("prova/porta"), "null toglie la chiave")
	_controlla(rete.leggi_stato("prova/mai", 7) == 7, "valore predefinito")

	var richieste: Array = []
	rete.richiesta.connect(func(p: int, a: StringName, arg: Dictionary) -> void: richieste.append([p, a, arg]))
	rete.chiedi(&"prova/apri", {"porta": "pt:3"})
	_controlla(richieste.size() == 1 and richieste[0][0] == 1 and richieste[0][1] == &"prova/apri", "chiedi → richiesta dal peer 1")
	var eventi: Array = []
	rete.evento.connect(func(n: StringName, arg: Dictionary) -> void: eventi.append([n, arg]))
	rete.annuncia(&"prova/rumore", {"x": 1.5})
	_controlla(eventi.size() == 1 and eventi[0][1].x == 1.5, "annuncia → evento")

	var cambi_personaggi := [0]
	rete.personaggi_cambiati.connect(func() -> void: cambi_personaggi[0] += 1)
	rete.chiedi_personaggio("B")
	_controlla(rete.mio_personaggio() == "B" and rete.peer_di("B") == 1, "chiedi_personaggio in locale")
	rete.chiedi_personaggio("D")
	_controlla(rete.mio_personaggio() == "D" and rete.peer_di("B") == 0, "cambiando personaggio si libera il vecchio")
	rete.chiedi_personaggio("Z")
	_controlla(rete.mio_personaggio() == "D", "personaggio inesistente ignorato")
	_controlla(cambi_personaggi[0] == 2, "personaggi_cambiati due volte")
	rete.esci()
	_controlla(rete.stato.is_empty() and rete.mio_personaggio() == "", "esci azzera")

	# --- ospita, esci, ospita di nuovo --------------------------------------------------------------------------
	var porta := 26000 + randi() % 2000
	for giro in 2:
		var err: int = rete.ospita("Anna", porta)
		_controlla(err == OK, "ospita (giro %d): %s" % [giro, error_string(err)])
		_controlla(rete.in_sessione() and rete.sono_server() and rete.giocatori.size() == 1 and rete.nome_di(1) == "Anna", "sala con chi ospita")
		_controlla(rete.posso_iniziare(), "chi ospita può iniziare")
		var voci: Array = rete.indirizzi_partita()
		print("indirizzi per gli amici: ", voci)
		await process_frame
		rete.esci()
		_controlla(not rete.in_sessione() and rete.giocatori.is_empty(), "esci chiude la sessione")
		await process_frame

	# una porta occupata
	var tappo := PacketPeerUDP.new()
	tappo.bind(porta + 1)
	var fallimenti: Array = []
	rete.connessione_fallita.connect(func(m: String) -> void: fallimenti.append(m))
	var err2: int = rete.ospita("Anna", porta + 1)
	_controlla(err2 != OK and not fallimenti.is_empty() and "porta" in String(fallimenti[0]), "porta occupata: %s %s" % [error_string(err2), fallimenti])
	tappo.close()
	_controlla(not rete.in_sessione(), "dopo l'errore non c'è sessione")

	# un indirizzo sbagliato non parte nemmeno
	fallimenti.clear()
	var err3: int = rete.entra("1.2.3.4:99999", "Bruno")
	await process_frame
	_controlla(err3 != OK and fallimenti.size() == 1, "indirizzo sbagliato: %s" % [fallimenti])

	# nessuno risponde: il tentativo finisce con un motivo (ENet o il nostro tempo limite)
	fallimenti.clear()
	var t0 := Time.get_ticks_msec()
	rete.entra("127.0.0.1:%d" % (porta + 2), "Bruno")
	_controlla(rete.in_collegamento(), "sta provando a entrare")
	while fallimenti.is_empty() and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	var durata := (Time.get_ticks_msec() - t0) / 1000.0
	print("nessuna risposta: motivo dopo %.1f s: %s" % [durata, fallimenti])
	_controlla(fallimenti.size() == 1 and durata <= rete.ATTESA_INGRESSO + 1.0, "nessuna risposta: un motivo entro il tempo limite")
	_controlla(not rete.in_collegamento() and not rete.in_sessione(), "dopo il fallimento è tutto chiuso")

	# --- partita.tscn senza sessione -----------------------------------------------------------------------------
	var iniziate := [0]
	rete.partita_iniziata.connect(func() -> void: iniziate[0] += 1)
	change_scene_to_file("res://scene/partita.tscn")
	await process_frame
	await process_frame
	await process_frame
	var giocatori := current_scene.get_node("Giocatori")
	var punti: Array = giocatori.punti_di_partenza()
	for i in 4:
		var p: String = rete.PERSONAGGI[i]
		var g: Node3D = giocatori.get_node_or_null(p)
		_controlla(g != null, "c'è il giocatore %s" % p)
		if g != null:
			var dx := Vector2(g.position.x, g.position.z).distance_to(Vector2(punti[i].posizione.x, punti[i].posizione.z))
			_controlla(dx < 0.01, "%s al suo punto di partenza (%.2f m)" % [p, dx])
			var pianta: Vector2 = root.get_node("Mondo").a_pianta(g.position)
			var stanza: Dictionary = root.get_node("Mondo").stanza("pt", pianta.x, pianta.y)
			_controlla(stanza.get("id", "") == "sala_comune", "%s parte nella sala comune (%s)" % [p, stanza])
	print("punti di partenza: ", punti)
	_controlla(rete.mio_personaggio() == "A", "da soli si gioca con A")
	_controlla(iniziate[0] == 1, "partita_iniziata una volta (%d)" % iniziate[0])

	if _errori == 0:
		print("prova_locale: tutto a posto")
	quit(0 if _errori == 0 else 1)
