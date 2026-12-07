extends SceneTree
## Un processo della prova del turno di lavoro in rete (vedi prova_rete.sh): la partita vera (Sim, giocatori, sistemi
## delle regole), senza schermo. Decide il server; i client vedono soltanto. Tre ruoli:
##   server  ospita (A, che mette al suo posto in lavanderia), aspetta «Uno» con B, comincia; riavvia la simulazione
##           alle 08:31 (inizio del turno). B in sala comune davanti a un agente messo apposta: l'agente lo invita e
##           basta. Poi il tempo accelerato, al riparo, finché la tolleranza di B finisce; di nuovo davanti all'agente:
##           rimprovero di gravità «lavoro» e B al suo punto d'arrivo in lavanderia.
##   uno     entra prima dell'inizio e prende B. Sul client: il HUD dice dove andare e quanti minuti restano; arrivano il
##           fumetto e la frase dell'invito; B non si muove, l'indicatore resta vuoto. Finita la tolleranza: il HUD
##           avvisa «Sei fuori dal tuo posto di lavoro», l'indicatore dice il rimprovero (gravità «lavoro»), B si
##           ritrova in lavanderia e lo posso muovere.
##   tardi   entra a partita iniziata, dopo il rimprovero, e prende C (fino ad allora libero): legge lo stato
##           "lavoro/<P>" come il server (la scadenza di B), vede B in lavanderia; la tolleranza di C, ferma finché
##           nessuno lo controllava, gli lascia ancora quasi tutto il tempo, e il HUD lo dice.
## godot --headless --path gioco -s res://test/gioco_lavoro/lavoro_in_rete.gd -- --ruolo server --dir D --porta P
## Ognuno scrive nella cartella --dir `esito.<ruolo>` ("OK" o i controlli falliti) ed esce con 0 o 1.

var ruolo := ""
var dir := ""
var porta := 0
var errori: PackedStringArray = []
var R: Node            # Rete
var Gi: Node           # Gioco
var S: Node            # Sim
var _t0 := 0
var fumetti: Array = []          # [persona, testo, per]
var frasi: Array = []            # [a, testo, chi]
var messaggi: Array = []         # [a, testo, tipo]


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
	R.evento.connect(func(nome: StringName, x: Dictionary) -> void:
		if nome == &"scena_fumetto":
			fumetti.append([int(x.get("persona", -1)), String(x.get("testo", "")), String(x.get("per", ""))])
		elif nome == &"messaggio":
			messaggi.append([String(x.get("a", "")), String(x.get("testo", "")), String(x.get("tipo", ""))])
			if String(x.get("tipo", "")) == "frase":
				frasi.append([String(x.get("a", "")), String(x.get("testo", "")), String(x.get("chi", ""))]))
	create_timer(240.0).timeout.connect(func() -> void:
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


func leggi(nome: String) -> String:
	return FileAccess.get_file_as_string(dir.path_join(nome))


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
		and Gi.giocatore("B") != null and Gi.lavoro != null


func _vai() -> void:
	match ruolo:
		"server":
			await _server()
		"uno":
			await _uno()
		"tardi":
			await _tardi()
	fine()


func metti(p: String, piano: String, x: float, y: float, gradi: float) -> void:
	Gi.giocatore(p).teletrasporta(root.get_node("Mondo").a_mondo(piano, x, y, 0.05), root.get_node("Mondo").rot_y(gradi))


func vicino(p: String, piano: String, x: float, y: float, metri: float = 0.4) -> bool:
	var g: Node = Gi.giocatore(p)
	return g != null and g.piano() == piano and g.pianta().distance_to(Vector2(x, y)) < metri


## Il primo punto d'arrivo di B in lavanderia (dati/lavoro.json).
func arrivo_b() -> Array:
	return Gi.lavoro.dati["mestieri"]["lavanderia"]["arrivo"]["B"][0]


func _server() -> void:
	if R.ospita("Server", porta) != OK:
		controlla(false, "ospita")
		return
	scrivi("aperto")
	await aspetta(func() -> bool: return R.peer_di("B") != 0, 60.0, "Uno è entrato e ha preso B")
	R.inizia_partita()
	await aspetta(in_partita, 60.0, "partita caricata")
	await aspetta(func() -> bool: return not R._pronti.is_empty(), 60.0, "Uno ha la partita pronta")
	await pausa(2.0)
	var L: Node = Gi.lavoro
	var inviti := []
	var rimproveri := []
	L.invitato.connect(func(p: String, ag: int, f: String) -> void: inviti.append([p, ag, f]))
	Gi.scena.rimproverato.connect(func(p: String, ag: int, m: String) -> void: rimproveri.append([p, ag, m]))
	# l'inizio del turno
	Gi.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	S.avvia(R.seme if R.seme != 0 else 1, {"ora": "08:31"})
	S.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	metti("A", "s", 3.4, 20.2, 270)
	metti("B", "pt", 30.0, 6.0, 0)
	await pausa(1.5)
	var st: Dictionary = L.stato("B")
	controlla(st["turno"] and st["fine"] == "10:30" and not st["al_posto"] and float(st["restano"]) > 20.0,
		"B in turno fino alle 10:30, fuori posto, %.1f minuti di tolleranza" % float(st["restano"]))
	controlla(L.stato("A")["al_posto"], "A al suo posto in lavanderia")
	# 1. in tolleranza: solo un invito
	var ag: int = S.aggiungi_persona({"tipo": "agente", "nome": "Ag. Prova", "piano": "pt", "x": 33.0, "y": 6.0, "dir": 180.0})
	await aspetta(func() -> bool: return S.persona_id(ag).get("visibile", false), 5.0, "l'agente della prova in sala comune")
	Gi.sguardo.filtro_osservatori = func(o: Dictionary) -> bool: return int(o["id"]) == ag
	scrivi("invito")
	var prima: Vector2 = Gi.giocatore("B").pianta()
	await aspetta(func() -> bool: return not inviti.is_empty(), 10.0, "l'agente invita B")
	if not inviti.is_empty():
		controlla(inviti[0][0] == "B" and inviti[0][1] == ag, "invito: %s" % [inviti[0]])
	await pausa(3.0)
	controlla(inviti.size() == 1 and rimproveri.is_empty(), "un invito solo, nessun rimprovero (%d inviti)" % inviti.size())
	controlla(Gi.giocatore("B").pianta().distance_to(prima) < 0.1 and Gi.sguardo.indicatore("B")["fase"] == "",
		"B resta dov'è, nessuna fase delle guardie")
	scrivi("invitato")
	# 2. finita la tolleranza, al riparo
	Gi.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	S.secondi_per_minuto = 0.15
	await aspetta(func() -> bool: return float(L.stato("B")["restano"]) <= 0.0, 30.0, "la tolleranza di B finisce (al riparo)")
	S.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	controlla(float(L.stato("C")["restano"]) > 20.0, "quella di C, libero, è ferma: %.1f minuti" % float(L.stato("C")["restano"]))
	scrivi("fuori")
	await pausa(2.0)
	# 3. davanti all'agente: rimprovero, al lavoro
	Gi.sguardo.filtro_osservatori = func(o: Dictionary) -> bool: return int(o["id"]) == ag
	await aspetta(func() -> bool: return not rimproveri.is_empty(), 10.0, "rimprovero per B")
	if not rimproveri.is_empty():
		controlla(rimproveri[0][0] == "B" and Gi.sguardo.indicatore("B")["gravita"] == "lavoro",
			"rimprovero di gravità «lavoro»: %s" % [Gi.sguardo.indicatore("B")])
	await aspetta(func() -> bool: return Gi.sguardo.indicatore("B")["fase"] == "", 10.0, "fine del rimprovero")
	Gi.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	var ar := arrivo_b()
	await aspetta(func() -> bool: return vicino("B", ar[0], ar[1], ar[2]), 5.0, "B al suo punto d'arrivo in lavanderia (sul server)")
	controlla(L.stato("B")["al_posto"] and L.infrazione("B").is_empty(), "al suo posto: nessuna infrazione")
	await pausa(1.0)
	var vc: Variant = R.leggi_stato("lavoro/C", null)
	controlla(vc is Dictionary and float(vc.get("ferma", -1.0)) > 20.0, "nello stato, la tolleranza di C (libero) è ferma: %s" % [vc])
	scrivi("rimandato", "%.3f" % L.scadenza("B"))
	nota("scadenza di B: %.2f (%s)" % [L.scadenza("B"), R.leggi_stato("lavoro/B", null)])
	# il ritardatario prende C: la sua tolleranza riparte da dove era ferma
	await aspetta(func() -> bool: return R.peer_di("C") != 0, 90.0, "Tardi ha preso C")
	await aspetta(func() -> bool: return esiste("esito.uno") and esiste("esito.tardi"), 90.0, "gli altri hanno finito")


func _uno() -> void:
	await aspetta(func() -> bool: return esiste("aperto"), 40.0, "il server è aperto")
	R.entra("127.0.0.1:%d" % porta, "Uno")
	await aspetta(func() -> bool: return R.in_sessione(), 30.0, "entrato")
	R.chiedi_personaggio("B")
	await aspetta(in_partita, 60.0, "partita caricata")
	await aspetta(func() -> bool: return esiste("invito"), 90.0, "il server è all'inizio del turno")
	var L: Node = Gi.lavoro
	var hud: Node = Gi.interfaccia
	# 1. la tolleranza: il HUD, l'invito
	await aspetta(func() -> bool: return hud.testo_lavoro().contains("min per arrivarci"), 5.0, "il HUD dice dove andare e quanto manca")
	nota("HUD: «%s»" % hud.testo_lavoro())
	controlla(hud.testo_lavoro().contains("in lavanderia") and hud.testo_lavoro().contains("fino alle 10:30"), "in lavanderia, fino alle 10:30")
	controlla(L.stato("B")["turno"] and float(L.stato("B")["restano"]) > 20.0, "sul client, %.1f minuti di tolleranza" % float(L.stato("B")["restano"]))
	var prima: Vector2 = Gi.giocatore("B").pianta()
	var livello := [0.0]
	await aspetta(func() -> bool:
		livello[0] = maxf(livello[0], float(Gi.sguardo.indicatore("B")["livello"]))
		return frasi.any(func(f: Array) -> bool: return f[0] == "B" and f[2] == "Ag. Prova"), 15.0, "la frase dell'agente nel riquadro di B")
	var f: Array = frasi.filter(func(x: Array) -> bool: return x[0] == "B")
	if not f.is_empty():
		nota("frase: «%s»" % f[0][1])
		controlla(fumetti.any(func(x: Array) -> bool: return x[2] == "B" and x[1] == f[0][1]), "e il fumetto sopra l'agente")
	await aspetta(func() -> bool:
		livello[0] = maxf(livello[0], float(Gi.sguardo.indicatore("B")["livello"]))
		return esiste("invitato"), 20.0, "il server ha finito l'invito")
	controlla(livello[0] == 0.0 and Gi.sguardo.indicatore("B")["fase"] == "", "l'indicatore è rimasto vuoto (massimo %.2f)" % livello[0])
	controlla(Gi.giocatore("B").pianta().distance_to(prima) < 0.1 and not Gi.giocatore("B").bloccato, "B non si è mosso e lo posso muovere")
	# 2. fuori tempo: l'avviso, il rimprovero, in lavanderia
	await aspetta(func() -> bool: return esiste("fuori"), 40.0, "la tolleranza è finita")
	await aspetta(func() -> bool: return hud.testo_lavoro().begins_with("Sei fuori dal tuo posto di lavoro"), 5.0, "il HUD avvisa")
	nota("HUD: «%s»" % hud.testo_lavoro())
	var visto := [{}]
	await aspetta(func() -> bool:
		var i: Dictionary = Gi.sguardo.indicatore("B")
		if i["fase"] == "rimprovero":
			visto[0] = i
		return not visto[0].is_empty(), 15.0, "l'indicatore dice il rimprovero")
	if not visto[0].is_empty():
		controlla(visto[0]["gravita"] == "lavoro" and String(visto[0]["motivo"]).contains("posto di lavoro"),
			"di gravità «lavoro»: «%s»" % visto[0]["motivo"])
	controlla(messaggi.any(func(m: Array) -> bool: return m[0] == "B" and String(m[1]).contains("torni al tuo posto di lavoro")),
		"il messaggio: torni al tuo posto di lavoro")
	var ar := arrivo_b()
	await aspetta(func() -> bool: return Gi.sguardo.indicatore("B")["fase"] == "" and vicino("B", ar[0], ar[1], ar[2]), 15.0,
		"B si ritrova al suo punto d'arrivo in lavanderia (%s %s)" % [Gi.giocatore("B").piano(), Gi.giocatore("B").pianta()])
	await pausa(0.5)
	controlla(not Gi.giocatore("B").bloccato, "e lo posso muovere")
	await aspetta(func() -> bool: return hud.testo_lavoro().begins_with("Al lavoro fino alle 10:30 · in lavanderia"), 5.0,
		"il HUD: «%s»" % hud.testo_lavoro())
	await aspetta(func() -> bool: return esiste("esito.tardi"), 120.0, "Tardi ha finito")


func _tardi() -> void:
	await aspetta(func() -> bool: return esiste("rimandato"), 180.0, "il server ha rimandato B al lavoro")
	R.entra("127.0.0.1:%d" % porta, "Tardi")
	await aspetta(func() -> bool: return R.in_sessione(), 30.0, "entrato a partita iniziata")
	R.raggiungi_partita()
	await aspetta(in_partita, 60.0, "partita caricata")
	R.chiedi_personaggio("C")
	await aspetta(func() -> bool: return Gi.mio() == "C", 10.0, "ho preso C")
	await pausa(1.0)
	var L: Node = Gi.lavoro
	var sb := float(leggi("rimandato"))
	controlla(absf(L.scadenza("B") - sb) < 0.06, "la scadenza di B dallo stato \"lavoro/B\": %.2f (server %.2f)" % [L.scadenza("B"), sb])
	var ar := arrivo_b()
	controlla(vicino("B", ar[0], ar[1], ar[2], 0.6), "vedo B in lavanderia (%s %s)" % [Gi.giocatore("B").piano(), Gi.giocatore("B").pianta()])
	var st: Dictionary = L.stato("C")
	controlla(st["turno"] and st["fine"] == "10:30" and float(st["restano"]) > 20.0 and float(st["restano"]) <= 25.0,
		"C, libero fino a ora: gli restano %.1f minuti" % float(st["restano"]))
	controlla(not (R.leggi_stato("lavoro/C", null) is Dictionary), "preso C, la sua tolleranza scorre (%s)" % [R.leggi_stato("lavoro/C", null)])
	var hud: Node = Gi.interfaccia
	await aspetta(func() -> bool: return hud.testo_lavoro().contains("in officina") and hud.testo_lavoro().contains("min per arrivarci"), 5.0,
		"il HUD di C: «%s»" % hud.testo_lavoro())
