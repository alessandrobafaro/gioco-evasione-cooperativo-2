extends SceneTree
## Un capo della prova di prova_chiusura.sh: «ospite» apre una partita, aspetta il client e poi chiude la finestra
## (NOTIFICATION_WM_CLOSE_REQUEST, come la X o Alt+F4, e se SceneTree.auto_accept_quit è acceso esce subito, come
## fa il motore); «cliente» entra e misura dopo quanto si accorge che la partita è finita. Scrivono nella cartella --dir: ospite «aperto», «chiuso» (ms dell'orologio di sistema), cliente
## «dentro» ed «esito.cliente» (i millisecondi, oppure NO e il motivo).
##   godot --headless -s res://test/rifinitura/rete_chiusura.gd -- --ruolo ospite|cliente --dir /tmp/x --porta 26350

var rete: Node
var dir := ""
var porta := 26350
var _fine := false


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var ruolo := _arg(a, "--ruolo", "ospite")
	dir = _arg(a, "--dir", "/tmp")
	porta = int(_arg(a, "--porta", "26350"))
	rete = root.get_node("Rete")
	if ruolo == "ospite":
		_ospite.call_deferred()
	else:
		_cliente.call_deferred()


func _ospite() -> void:
	if rete.ospita("Anna", porta) != OK:
		_scrivi("esito.ospite", "NO: non riesco a ospitare")
		quit(1)
		return
	_scrivi("aperto", "1")
	var t0 := Time.get_ticks_msec()
	while rete.giocatori.size() < 2 and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	if rete.giocatori.size() < 2:
		_scrivi("esito.ospite", "NO: il cliente non è entrato")
		quit(1)
		return
	await create_timer(1.0).timeout
	_scrivi("chiuso", str(int(Time.get_unix_time_from_system() * 1000.0)))
	_scrivi("esito.ospite", "OK")
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	# quello che fa il motore quando arriva la richiesta dalla finestra: se accetta l'uscita da sé, esce subito
	if auto_accept_quit:
		quit(0)
		return
	# Rete deve far uscire il processo da sola appena ha salutato: se fra 6 s siamo ancora qui, non l'ha fatto
	await create_timer(6.0).timeout
	_scrivi("esito.ospite", "NO: dopo la chiusura della finestra il gioco non è uscito")
	quit(1)


func _cliente() -> void:
	var t0 := Time.get_ticks_msec()
	while not FileAccess.file_exists(dir.path_join("aperto")) and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	rete.sessione_finita.connect(func(_m: String) -> void: _fine = true)
	rete.entra("127.0.0.1:%d" % porta, "Bruno", porta)
	while not rete.in_sessione() and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	if not rete.in_sessione():
		_scrivi("esito.cliente", "NO: non sono entrato")
		quit(1)
		return
	_scrivi("dentro", "1")
	while not _fine and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var adesso := int(Time.get_unix_time_from_system() * 1000.0)
	var chiuso := int(FileAccess.get_file_as_string(dir.path_join("chiuso"))) if FileAccess.file_exists(dir.path_join("chiuso")) else 0
	if not _fine or chiuso == 0:
		_scrivi("esito.cliente", "NO: la fine della partita non è arrivata")
		quit(1)
		return
	_scrivi("esito.cliente", str(adesso - chiuso))
	quit(0)


func _scrivi(nome: String, testo: String) -> void:
	var f := FileAccess.open(dir.path_join(nome), FileAccess.WRITE)
	if f:
		f.store_string(testo)


func _arg(a: PackedStringArray, nome: String, predefinito: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else predefinito
