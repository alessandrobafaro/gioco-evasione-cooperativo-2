extends SceneTree
## Un processo della prova delle regole in rete (vedi prova_rete.sh): la partita vera (Sim, giocatori, sistemi delle
## regole), senza schermo. Tre ruoli:
##   server  ospita (A), aspetta «Uno», comincia; scopre due indizi; mette B (di Uno) in infermeria davanti a un agente
##           messo apposta: l'indicatore si riempie, scatta l'allarme, si passa al giorno 2.
##   uno     entra prima dell'inizio e prende B: vede il suo indicatore riempirsi, la schermata dell'allarme, quella del
##           giorno nuovo, Gioco.giorno_iniziato(2), B riportato al punto di partenza.
##   tardi   entra a partita iniziata, al giorno 2: trova il giorno, il taccuino con gli indizi del giorno 1, la pagina.
## godot --headless --path gioco -s res://test/gioco_sguardo/regole_in_rete.gd -- --ruolo server --dir D --porta P
## Ognuno scrive nella cartella --dir `esito.<ruolo>` ("OK" o i controlli falliti) ed esce con 0 o 1.

var ruolo := ""
var dir := ""
var porta := 0
var errori: PackedStringArray = []
var R: Node            # Rete
var Gi: Node           # Gioco
var S: Node            # Sim
var _t0 := 0


func _initialize() -> void:
	_t0 = Time.get_ticks_msec()
	var a := OS.get_cmdline_user_args()
	for i in a.size() - 1:
		match a[i]:
			"--ruolo": ruolo = a[i + 1]
			"--dir": dir = a[i + 1]
			"--porta": porta = int(a[i + 1])
	R = root.get_node("Rete")
	Gi = root.get_node("Gioco")
	S = root.get_node("Sim")
	R.usa_upnp = false
	create_timer(150.0).timeout.connect(func() -> void:
		controlla(false, "tempo scaduto")
		fine())
	_vai.call_deferred()


func nota(t: String) -> void:
	print("[%s %6.2f] %s" % [ruolo, (Time.get_ticks_msec() - _t0) / 1000.0, t])


func controlla(cond: bool, cosa: String) -> bool:
	nota(("ok: " if cond else "FALLITO: ") + cosa)
	if not cond:
		errori.append(cosa)
	return cond


func aspetta(cond: Callable, secondi: float, cosa: String) -> bool:
	var fine_t := Time.get_ticks_msec() + int(secondi * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > fine_t:
			return controlla(false, cosa + " (entro %.0f s)" % secondi)
		await process_frame
	return controlla(true, cosa)


func pausa(s: float) -> void:
	await create_timer(s).timeout


func scrivi(nome: String, testo: String = "") -> void:
	var f := FileAccess.open(dir.path_join(nome), FileAccess.WRITE)
	f.store_string(testo)
	f.close()


func esiste(nome: String) -> bool:
	return FileAccess.file_exists(dir.path_join(nome))


func fine() -> void:
	scrivi("esito." + ruolo, "OK" if errori.is_empty() else "\n".join(errori))
	nota("FINE: " + ("tutto a posto" if errori.is_empty() else "%d controlli falliti" % errori.size()))
	if S.has_method("ferma"):
		S.ferma()
	R.esci()
	quit(0 if errori.is_empty() else 1)


func in_partita() -> bool:
	return current_scene != null and current_scene.scene_file_path == "res://scene/partita.tscn" and Gi.giornata != null \
		and Gi.giocatore("B") != null


func _vai() -> void:
	match ruolo:
		"server":
			await _server()
		"uno":
			await _uno()
		"tardi":
			await _tardi()
	fine()


func _server() -> void:
	if R.ospita("Server", porta) != OK:
		controlla(false, "ospita")
		return
	scrivi("aperto")
	await aspetta(func() -> bool: return R.peer_di("B") != 0, 40.0, "Uno è entrato e ha preso B")
	R.inizia_partita()
	await aspetta(in_partita, 30.0, "partita caricata")
	await aspetta(func() -> bool: return not R._pronti.is_empty(), 30.0, "Uno ha la partita pronta")
	await pausa(2.0)
	var G: Node = Gi.giornata
	G.durata_esito = 2.5
	G.durata_notte = 2.5
	Gi.taccuino.scopri("anziano_buio", "A")
	Gi.taccuino.scopri("portiere_1", "B")
	var ag: int = S.aggiungi_persona({"tipo": "agente", "nome": "Ag. Prova", "piano": "pt", "x": 45.5, "y": 21.0, "dir": 270.0})
	await aspetta(func() -> bool: return S.persona_id(ag).get("visibile", false), 5.0, "agente della prova in infermeria")
	Gi.sguardo.filtro_osservatori = func(o: Dictionary) -> bool: return int(o["id"]) == ag
	var allarmi := []
	Gi.allarme_scattato.connect(func(m: String, p: String) -> void: allarmi.append([m, p]))
	scrivi("via")
	await pausa(1.0)        # Uno comincia a guardare il suo indicatore
	Gi.giocatore("B").teletrasporta(Vector3(45.5, 0.05, 17.0), -PI / 2.0)
	await aspetta(func() -> bool: return not allarmi.is_empty(), 10.0, "B visto in infermeria: allarme")
	if not allarmi.is_empty():
		controlla(allarmi[0][1] == "B", "allarme per B: «%s»" % allarmi[0][0])
	await aspetta(func() -> bool: return G.giorno() == 2 and G.in_corso(), 15.0, "giorno 2 in corso")
	Gi.sguardo.filtro_osservatori = Callable()
	scrivi("giorno2")
	await aspetta(func() -> bool: return esiste("esito.uno") and esiste("esito.tardi"), 90.0, "gli altri hanno finito")


func _uno() -> void:
	await aspetta(func() -> bool: return esiste("aperto"), 30.0, "il server è aperto")
	R.entra("127.0.0.1:%d" % porta, "Uno")
	await aspetta(func() -> bool: return R.in_sessione(), 20.0, "entrato")
	R.chiedi_personaggio("B")
	await aspetta(in_partita, 40.0, "partita caricata")
	var giorni := []
	Gi.giorno_iniziato.connect(func(g: int) -> void: giorni.append(g))
	await aspetta(func() -> bool: return esiste("via"), 40.0, "il server è pronto")
	var schermate: Node = current_scene.get_node("SchermateRegole")
	var livelli := []
	var viste := []
	var motivo := ""
	var t_fine := Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < t_fine:
		var l: float = Gi.sguardo.indicatore("B")["livello"]
		if livelli.is_empty() or livelli[-1] != l:
			livelli.append(l)
		var m: String = schermate.mostrata()
		if viste.is_empty() or viste[-1] != m:
			viste.append(m)
			if m == "fine":
				motivo = String(Gi.giornata.esito().get("motivo", ""))
		if giorni.has(2) and Gi.giornata.in_corso() and m == "":
			break
		await process_frame
	nota("indicatore di B visto dal client: %s" % [livelli])
	nota("schermate: %s" % [viste])
	var a_meta := livelli.filter(func(l: float) -> bool: return l > 0.05 and l < 0.95)
	controlla(a_meta.size() >= 3 and livelli.max() >= 0.95, "l'indicatore di B si riempie sul client (%d valori intermedi)" % a_meta.size())
	controlla(viste.has("fine") and "B" in motivo, "schermata dell'allarme: «%s»" % motivo)
	controlla(viste.has("notte") and viste.find("notte") > viste.find("fine"), "poi la schermata del giorno nuovo")
	controlla(giorni.has(2) and Gi.giornata.giorno() == 2, "Gioco.giorno_iniziato(2) sul client")
	var b: Node = Gi.giocatore("B")
	var q: Dictionary = load("res://src/gioco/giornata_partenza.gd").punto("B")
	controlla(b.pianta().distance_to(Vector2(q["x"], q["y"])) < 0.7, "B, il mio personaggio, è di nuovo al punto di partenza")
	controlla(not b.bloccato, "e lo posso muovere")
	controlla(Gi.taccuino.e_scoperto("anziano_buio"), "taccuino: c'è l'indizio del giorno 1")
	await aspetta(func() -> bool: return esiste("esito.tardi"), 60.0, "Tardi ha finito")


func _tardi() -> void:
	await aspetta(func() -> bool: return esiste("giorno2"), 90.0, "il server è al giorno 2")
	R.entra("127.0.0.1:%d" % porta, "Tardi")
	await aspetta(func() -> bool: return R.in_sessione(), 20.0, "entrato a partita iniziata")
	R.raggiungi_partita()
	await aspetta(in_partita, 40.0, "partita caricata")
	await pausa(1.0)
	var G: Node = Gi.giornata
	controlla(G.giorno() == 2 and G.in_corso(), "giorno %d, in corso" % G.giorno())
	var ids: Array = Gi.taccuino.scoperti().map(func(s: Dictionary) -> String: return s["id"])
	controlla(ids == ["anziano_buio", "portiere_1"], "il taccuino ha gli indizi del giorno 1: %s" % [ids])
	controlla(current_scene.get_node("SchermateRegole").mostrata() == "", "nessuna schermata davanti")
	var pagina: Node = current_scene.get_node("Taccuino")
	pagina.apri()
	await process_frame
	await process_frame
	var voci: int = pagina.get("_elenco").get_child_count()
	controlla(voci == 2, "la pagina del taccuino mostra %d voci" % voci)
	pagina.chiudi()
	controlla(String(R.leggi_stato("allarme", "")) == "" and int(R.leggi_stato("giorno", 0)) == 2, "stato: giorno 2, allarme spento")
