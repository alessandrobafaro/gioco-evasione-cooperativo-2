extends SceneTree
## Il Tramite da solo, con due ENet veri ai capi e la linea che cade a metà. Vuole il programma di tramite/ acceso:
## lo lancia test/rete/prova_tramite.sh.   godot --headless -s res://test/rete/prova_linea_tramite.gd -- --verso 127.0.0.1:8787
## Fra il gioco e il programma c'è un ripetitore TCP (qui dentro) che si può staccare.

const Tramite := preload("res://src/rete/tramite.gd")
const CodicePartita := preload("res://src/rete/codice_partita.gd")

var _errori := 0
var _notizie := {"ospite": [], "amico": [], "perso": []}
var _ascolto := TCPServer.new()
var _linee: Array = []
var _staccata := false
var _verso := "127.0.0.1:8787"
var _server := ENetMultiplayerPeer.new()
var _client: ENetMultiplayerPeer
var _arrivati_server: Array = []
var _arrivati_client: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.has("--verso"):
		_verso = a[a.find("--verso") + 1]
	_vai.call_deferred()


func _controlla(cond: bool, cosa: String) -> void:
	print("  ok    " if cond else "  NO    ", cosa)
	if not cond:
		_errori += 1


func _process(_dt: float) -> bool:
	while _ascolto.is_connection_available():
		var qui := _ascolto.take_connection()
		if _staccata:
			qui.disconnect_from_host()
			continue
		var la := StreamPeerTCP.new()
		la.connect_to_host(_verso.get_slice(":", 0), int(_verso.get_slice(":", 1)))
		_linee.append([qui, la])
	for l in _linee.duplicate():
		for s in l:
			s.poll()
		if l[0].get_status() != StreamPeerTCP.STATUS_CONNECTED or l[1].get_status() == StreamPeerTCP.STATUS_ERROR:
			_linee.erase(l)
			continue
		if l[1].get_status() == StreamPeerTCP.STATUS_CONNECTED:
			for v in [[l[0], l[1]], [l[1], l[0]]]:
				var n: int = v[0].get_available_bytes()
				if n > 0:
					v[1].put_data(v[0].get_data(n)[1])
	for p in [_server, _client]:
		if p != null and p.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
			p.poll()
			while p.get_available_packet_count() > 0:
				(_arrivati_server if p == _server else _arrivati_client).append(p.get_packet())
	return false


func _aspetta(cond: Callable, secondi: float) -> bool:
	var scade := Time.get_ticks_msec() + int(secondi * 1000.0)
	while not cond.call() and Time.get_ticks_msec() < scade:
		await process_frame
	return cond.call()


func _fasi(chi: String) -> Array:
	return _notizie[chi].map(func(e: Dictionary) -> String: return e.fase)


func _vai() -> void:
	var porta := 27000 + randi() % 2000
	_ascolto.listen(porta, "127.0.0.1")
	var url := "http://127.0.0.1:%d" % porta
	_controlla(_server.create_server(porta, 8, 3) == OK, "ENet in ascolto")

	var ospite := Tramite.new(func(e: Dictionary) -> void: _notizie.ospite.append(e))
	ospite.ospita(url, porta, 1)
	_controlla(await _aspetta(func() -> bool: return _fasi("ospite") == ["aperto"], 10.0), "la stanza si apre")
	var codice: String = _notizie.ospite[0].get("codice", "")
	print("        codice ", codice)
	_controlla(CodicePartita.interpreta(codice.to_lower(), 24565).get("stanza", "") == codice.replace("-", ""), "il codice si rilegge")

	var perso := Tramite.new(func(e: Dictionary) -> void: _notizie.perso.append(e))
	perso.entra(url, CodicePartita.nuova_stanza(), 1)
	_controlla(await _aspetta(func() -> bool: return _fasi("perso") == ["fallito"], 10.0) and "nessuna partita" in _notizie.perso[0].motivo,
		"un codice che non esiste: %s" % [_notizie.perso])

	var amico := Tramite.new(func(e: Dictionary) -> void: _notizie.amico.append(e))
	amico.entra(url, codice.replace("-", ""), 1)
	_controlla(await _aspetta(func() -> bool: return _fasi("amico") == ["aperto"], 10.0), "l'amico entra nella stanza")
	_client = ENetMultiplayerPeer.new()
	_client.create_client("127.0.0.1", _notizie.amico[0].porta, 3)
	_controlla(await _aspetta(func() -> bool: return _client.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 10.0), "ENet si collega")
	_client.get_peer(1).set_timeout(0, 8000, 20000)
	await create_timer(0.3).timeout
	for id in _server.host.get_peers():
		id.set_timeout(0, 8000, 20000)

	# un pacchetto grosso (lo stato intero) e tanti piccoli, nei due sensi e in ordine
	var grosso := Crypto.new().generate_random_bytes(200_000)
	_manda(_server, 0, grosso)
	_controlla(await _aspetta(func() -> bool: return _arrivati_client.size() == 1 and _arrivati_client[0] == grosso, 15.0), "200 KB arrivano interi")
	for i in 200:
		_manda(_client, 1, var_to_bytes(i))
	await _aspetta(func() -> bool: return _arrivati_server.size() >= 200, 10.0)
	_controlla(_arrivati_server.map(bytes_to_var) == range(200), "200 messaggi in ordine (%d)" % _arrivati_server.size())
	await create_timer(2.0).timeout
	print("        andata e ritorno: %d ms" % _client.get_peer(1).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))

	# la linea cade per tre secondi, per tutti e due, e ENet non se ne accorge
	_arrivati_server.clear()
	_arrivati_client.clear()
	_staccata = true
	for l in _linee:
		l[0].disconnect_from_host()
		l[1].disconnect_from_host()
	_manda(_client, 1, var_to_bytes("durante"))
	await create_timer(3.0).timeout
	_staccata = false
	_controlla(await _aspetta(func() -> bool: return "ripreso" in _fasi("ospite") and "ripreso" in _fasi("amico"), 12.0),
		"la linea caduta si riprende %s %s" % [_fasi("ospite"), _fasi("amico")])
	_manda(_server, 0, var_to_bytes("dopo"))
	_controlla(await _aspetta(func() -> bool: return not _arrivati_server.is_empty() and not _arrivati_client.is_empty(), 12.0)
		and bytes_to_var(_arrivati_server[0]) == "durante" and _client.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED,
		"la partita continua e non si è perso niente")

	ospite.chiudi()
	_controlla(await _aspetta(func() -> bool: return "chiuso" in _fasi("amico"), 5.0), "chi ospita chiude: %s" % [_notizie.amico[-1]])
	for t in [ospite, amico, perso]:
		t.termina()
	_client.close()
	_server.close()
	print("prova_linea_tramite: ", "tutto a posto" if _errori == 0 else "%d controlli falliti" % _errori)
	quit(0 if _errori == 0 else 1)


func _manda(da: ENetMultiplayerPeer, a: int, b: PackedByteArray) -> void:
	da.set_target_peer(a)
	da.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	da.put_packet(b)
