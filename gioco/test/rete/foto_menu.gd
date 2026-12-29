extends Node
## Fotografie del menu, della sala d'attesa e del menu in partita, a 1600×900 e a 1280×720.
## strumenti/foto.sh res://test/rete/foto_menu.tscn   → immagini in foto/rete_*.png
## Per mostrare la sala con più giocatori riempie a mano i dati di Rete (solo qui, per la foto).

const SCENA_MENU := "res://scene/principale.tscn"

var rete: Node
var menu: Control


func _ready() -> void:
	rete = get_node("/root/Rete")
	_fotografa.call_deferred()


func _fotografa() -> void:
	for misura in [Vector2i(1600, 900), Vector2i(1280, 720)]:
		get_window().size = misura
		var m := "%d" % misura.x
		await _menu_nuovo()

		menu._campo_nome.text = "Anna"
		menu._mostra_inizio()
		await _foto("rete_1_inizio_" + m)

		menu._campo_indirizzo.text = "5W2A-0YJQ"
		menu._su_entra()
		await _attendi(0.2)
		await _foto("rete_2_codice_sbagliato_" + m)

		rete.entra("192.0.2.77", "Anna")
		menu._mostra_collegamento()
		await _foto("rete_3_collegamento_" + m)
		rete.esci()

		# chi ospita: UPnP fallito (qui non c'è un router)
		rete.usa_upnp = true
		rete.ospita("Anna", rete.PORTA)
		menu._mostra_sala()
		await _aspetta_upnp()
		_finti_giocatori({2: "Bruno", 3: "Carla"}, {"A": 1, "B": 2, "C": 0, "D": 0})
		await _foto("rete_4_sala_ospite_upnp_fallito_" + m)

		# chi ospita: come sarebbe con UPnP riuscito
		rete.upnp = {"fase": "aperta", "indirizzo_pubblico": "93.41.7.200", "indirizzo_locale": "192.168.1.20",
			"messaggio": "Porta UDP %d aperta sul router: gli amici possono entrare da internet con il codice qui sopra." % rete.porta_attiva}
		rete.upnp_cambiato.emit()
		await _foto("rete_5_sala_ospite_upnp_riuscito_" + m)
		# chi ospita: né tramite né router, il codice vale solo in casa
		rete.upnp = {"fase": "fallita", "indirizzo_pubblico": "", "indirizzo_locale": "192.168.1.20",
			"messaggio": "Il router non risponde a UPnP (è spento o non c'è). In rete locale si entra lo stesso."}
		rete.tramite = {"fase": "fallito", "codice": "", "messaggio": "Non riesco a collegarmi al servizio che fa incontrare i giocatori. Controlla che questo computer sia su internet e riprova fra poco."}
		rete.upnp_cambiato.emit()
		await _foto("rete_5a_sala_ospite_solo_in_casa_" + m)

		# chi ospita: con il tramite
		rete.upnp = {"fase": "spento", "messaggio": "", "indirizzo_pubblico": "", "indirizzo_locale": "192.168.1.20"}
		rete.tramite = {"fase": "in_corso", "codice": "", "messaggio": "Preparo il codice per gli amici…"}
		rete.upnp_cambiato.emit()
		await _foto("rete_5b_sala_ospite_tramite_in_corso_" + m)
		rete.tramite = {"fase": "aperto", "codice": "K7Q-2FM", "messaggio": "Gli amici possono entrare con questo codice da qualunque rete, anche da un'altra casa."}
		rete.upnp_cambiato.emit()
		await _foto("rete_5c_sala_ospite_tramite_" + m)
		rete.giocatori.erase(2)       # i giocatori finti non sono peer veri: via prima di chiudere
		rete.giocatori.erase(3)
		rete.esci()

		# un client in sala d'attesa
		_finto_client({1: "Anna", 2: "Bruno", 3: "Carla", 4: "Dario"}, {"A": 1, "B": 2, "C": 0, "D": 4}, 2, false)
		menu._mostra_sala()
		await _foto("rete_6_sala_client_" + m)

		# un client che entra a partita iniziata
		_finto_client({1: "Anna", 2: "Bruno", 3: "Carla"}, {"A": 1, "B": 0, "C": 3, "D": 0}, 2, true)
		menu._mostra_sala()
		await _foto("rete_7_sala_partita_in_corso_" + m)
		rete._azzera()

	# il menu dentro la partita
	get_window().size = Vector2i(1600, 900)
	menu.queue_free()
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await _attendi(0.3)
	partita.get_node("MenuPartita").apri()
	await _foto("rete_8_menu_in_partita_1600")
	get_tree().quit()


func _menu_nuovo() -> void:
	if is_instance_valid(menu):
		menu.queue_free()
	menu = (load(SCENA_MENU) as PackedScene).instantiate()
	add_child(menu)
	await _attendi(0.2)


func _finti_giocatori(altri: Dictionary, chi: Dictionary) -> void:
	for id in altri:
		rete.giocatori[id] = {"nome": altri[id]}
	for p in chi:
		rete.controllori[p] = chi[p]
	rete.sala_cambiata.emit()


func _finto_client(g: Dictionary, chi: Dictionary, io: int, in_corso: bool) -> void:
	rete._azzera()
	rete.modo = rete.Modo.CLIENT
	rete._entrato = true
	rete.indirizzo_server = "93.41.7.200"
	rete.porta_attiva = 24565
	rete.capo = 1
	rete.partita_in_corso = in_corso
	rete._ultimo_dal_server = Time.get_ticks_msec() + 600000     # niente «chi ospita non risponde» durante la foto
	var finto: MultiplayerPeer = load("res://test/rete/peer_finto.gd").new()
	finto.set("io", io)
	rete.multiplayer.multiplayer_peer = finto
	for id in g:
		rete.giocatori[id] = {"nome": g[id]}
	for p in chi:
		rete.controllori[p] = chi[p]


func _aspetta_upnp() -> void:
	var t := 0.0
	while rete.upnp.get("fase", "") == "in_corso" and t < 20.0:
		await _attendi(0.25)
		t += 0.25


func _attendi(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _foto(nome: String) -> void:
	await _attendi(0.3)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://foto/%s.png" % nome)
	print("foto: ", nome, " ", img.get_size())
