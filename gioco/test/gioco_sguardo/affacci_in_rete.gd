extends SceneTree
## Un processo della prova degli affacci in rete (vedi prova_rete_affacci.sh): la partita vera, senza schermo. Due ruoli:
##   server   ospita (A), aspetta «Uno», comincia; fa correre la simulazione fino a un affaccio di A8 al ripostiglio
##            delle pulizie (pt:44, SimVariante punto 9) e controlla da sé: la porta di Edificio si apre mentre A8 è sulla
##            soglia e la griglia della vista con lei (sguardo.gd), A8 in posa «guarda» girato verso la stanza; quando
##            se ne va la porta si richiude, e la vista anche. All'affaccio dopo mette A nell'angolo accanto alla porta e,
##            dopo un secondo, B in mezzo alla stanza finché A8 non lo vede (Gioco.sguardo.chi_vede), poi subito fuori:
##            A8 vede B e, finché è fermo sulla soglia, non A. (Se B restasse lì, A8 gli andrebbe incontro col richiamo,
##            entrerebbe e vedrebbe anche A: è giusto, ma non è più l'affaccio.)
##   uno      entra prima dell'inizio e prende B; al primo affaccio controlla sul suo computer quello che vede: A8 sulla
##            soglia in posa «guarda», girato verso la stanza, e la porta aperta (porte.gd la apre su ogni computer dalle
##            persone della simulazione); poi la porta richiusa quando A8 se ne va.
## godot --headless --path gioco -s res://test/gioco_sguardo/affacci_in_rete.gd -- --ruolo server --dir D --porta P
## Ognuno scrive nella cartella --dir `esito.<ruolo>` ("OK" o i controlli falliti) ed esce con 0 o 1.

const PORTA := "pt:44"
const SOGLIA := Vector2(11.75, 3.9)
const DENTRO := Vector2(11.75, 2.2)       # in mezzo al ripostiglio, davanti alla porta
const ANGOLO := Vector2(11.15, 3.25)      # nell'angolo a ovest della porta, lungo il suo muro
const DIREZIONE := 270.0                  # verso nord, dentro il ripostiglio

var ruolo := ""
var dir := ""
var porta := 0
var errori: PackedStringArray = []
var R: Node            # Rete
var Gi: Node           # Gioco
var S: Node            # Sim
var Mo: Node           # Mondo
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
	Mo = root.get_node("Mondo")
	R.usa_upnp = false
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
	fine()


## A8 come lo vede questo computer (Sim.persone): posizione, posa, direzione.
func a8() -> Dictionary:
	return S.persona("A8")


func sulla_soglia(p: Dictionary) -> bool:
	return not p.is_empty() and p.get("piano") == "pt" and Vector2(float(p["x"]), float(p["y"])).distance_to(SOGLIA) < 0.2


func porta_aperta() -> bool:
	var e: Node = Gi.edificio()
	return e != null and e.porte().has(PORTA) and e.porte()[PORTA].aperta


func dir_ok(p: Dictionary) -> bool:
	return absf(wrapf(float(p.get("dir", 0.0)) - DIREZIONE, -180.0, 180.0)) <= 12.0


# ------------------------------------------------------------------------------------------------ server

## Il livello di base di A8 nel motore (solo server).
func base_a8() -> SimLivello:
	var a: SimPersona = S.motore.persona_codice("A8")
	return a.base() if a else null


## Fa correre la simulazione a salti di mezzo secondo finché A8 non arriva davanti alla porta (b.affaccio = PORTA).
func fino_alla_porta(secondi_max: float) -> bool:
	var fatti := 0.0
	while fatti < secondi_max:
		var b := base_a8()
		if b and b.affaccio == PORTA:
			return true
		S.avanza_subito(0.5)
		fatti += 0.5
		if int(fatti * 2.0) % 20 == 0:
			await process_frame
	return false


func _server() -> void:
	if R.ospita("Server", porta) != OK:
		controlla(false, "ospita")
		return
	scrivi("aperto")
	await aspetta(func() -> bool: return R.peer_di("B") != 0, 40.0, "Uno è entrato e ha preso B")
	R.inizia_partita()
	await aspetta(in_partita, 30.0, "partita caricata")
	await aspetta(func() -> bool: return not R._pronti.is_empty(), 30.0, "Uno ha la partita pronta")
	await create_timer(1.0).timeout
	# i quattro lontani dal ripostiglio, così nessuno si mette in mezzo
	Gi.giocatore("A").teletrasporta(Mo.a_mondo("pt", 26.0, 6.0, 0.05), 0.0)
	Gi.giocatore("B").teletrasporta(Mo.a_mondo("pt", 27.0, 6.0, 0.05), 0.0)
	# dopo la conta del mattino (alle 07:30 tutti fuori dalle celle): si salta avanti fino alle 08:35
	while fmod(S.minuto(), 1440.0) < 8 * 60 + 35:
		S.avanza_subito(15.0)
		await process_frame
	controlla(await fino_alla_porta(400.0), "A8 arriva davanti alla porta del ripostiglio (alle %s)" % S.ora())
	scrivi("via")
	# --- primo affaccio: la porta e la vista sul server
	await aspetta(func() -> bool: return sulla_soglia(a8()) and int(a8().get("andatura", 1)) == 0, 6.0, "A8 è sulla soglia, fermo")
	# (i fotogrammi in cui sta salendo sulla soglia o ne sta scendendo, a meno di 20 cm, sono di cammino: posa e
	# direzione si guardano solo da fermo)
	var visto_aperta := 0
	var vista_libera := 0
	var posa_ok := 0
	var verso_ok := 0
	var n := 0
	var fermo := 0
	while sulla_soglia(a8()):
		var p := a8()
		n += 1
		visto_aperta += 1 if porta_aperta() else 0
		vista_libera += 1 if S.linea_libera("pt", SOGLIA.x, SOGLIA.y, DENTRO.x, DENTRO.y) else 0
		if int(p.get("andatura", 1)) == 0:
			fermo += 1
			posa_ok += 1 if p.get("posa") == "guarda" else 0
			verso_ok += 1 if dir_ok(p) else 0
		await process_frame
	nota("sulla soglia per %d fotogrammi, %d da fermo" % [n, fermo])
	controlla(fermo > 10, "A8 resta fermo sulla soglia qualche istante (%d fotogrammi)" % fermo)
	controlla(visto_aperta == n, "la porta è aperta finché A8 è sulla soglia (%d su %d)" % [visto_aperta, n])
	controlla(vista_libera >= n - 3, "la griglia della vista è aperta (dalla soglia si vede dentro: %d su %d)" % [vista_libera, n])
	controlla(posa_ok >= fermo - 2, "A8 fermo è in posa «guarda» (%d su %d)" % [posa_ok, fermo])
	controlla(verso_ok == fermo, "A8 guarda dentro il ripostiglio, %.0f° ± 12° (%d su %d)" % [DIREZIONE, verso_ok, fermo])
	await aspetta(func() -> bool: return not porta_aperta(), 6.0, "A8 se ne va e la porta si richiude")
	await aspetta(func() -> bool: return not S.linea_libera("pt", SOGLIA.x, SOGLIA.y, DENTRO.x, DENTRO.y), 2.0,
		"la griglia della vista è di nuovo chiusa")
	await aspetta(func() -> bool: return esiste("visto.uno"), 20.0, "Uno ha visto l'affaccio")
	# --- secondo affaccio: chi è nell'angolo e chi è in mezzo
	controlla(await fino_alla_porta(200.0), "A8 torna davanti alla porta del ripostiglio al giro dopo (alle %s)" % S.ora())
	var ga: Node = Gi.giocatore("A")
	var gb: Node = Gi.giocatore("B")
	ga.teletrasporta(Mo.a_mondo("pt", ANGOLO.x, ANGOLO.y, 0.05), 0.0)
	await aspetta(func() -> bool: return sulla_soglia(a8()) and int(a8().get("andatura", 1)) == 0, 6.0, "A8 è di nuovo sulla soglia")
	var id_a8: int = S.persona_da_codice("A8")
	var vede := func(p: String) -> bool:
		return Gi.sguardo.chi_vede(p).any(func(o: Dictionary) -> bool: return int(o["id"]) == id_a8)
	# A nell'angolo si guarda solo finché A8 è fermo sulla soglia: se vede B e gli va incontro (il richiamo), entra e
	# allora vedere A è giusto, ma non è più l'affaccio.
	var conta := {"guardato": 0, "visto": false}     # (le funzioni anonime non cambiano le variabili di fuori)
	var guarda_a := func() -> void:
		var p := a8()
		if not (sulla_soglia(p) and int(p.get("andatura", 1)) == 0):
			return
		conta["guardato"] += 1
		if vede.call("A") and not conta["visto"]:
			nota("A visto: A8 in (%.3f, %.3f) dir %.1f, A in (%.3f, %.3f)" % [float(p["x"]), float(p["y"]), float(p["dir"]),
				ga.pianta().x, ga.pianta().y])
			conta["visto"] = true
	# prima un secondo con A da solo nell'angolo
	var t_fine := Time.get_ticks_msec() + 1000
	while Time.get_ticks_msec() < t_fine and sulla_soglia(a8()):
		guarda_a.call()
		await process_frame
	# poi B in mezzo alla stanza, finché A8 non lo vede (al massimo mezzo secondo), e subito fuori
	gb.teletrasporta(Mo.a_mondo("pt", DENTRO.x, DENTRO.y, 0.05), 0.0)
	var b_visto := false
	t_fine = Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < t_fine and not b_visto:
		await process_frame
		b_visto = vede.call("B")
		guarda_a.call()
	nota("A in (%.2f, %.2f), B in (%.2f, %.2f)" % [ga.pianta().x, ga.pianta().y, gb.pianta().x, gb.pianta().y])
	gb.teletrasporta(Mo.a_mondo("pt", 12.2, 8.0, 0.05), 0.0)
	controlla(b_visto, "A8 dalla soglia vede B in mezzo al ripostiglio")
	while sulla_soglia(a8()):
		guarda_a.call()
		await process_frame
	nota("A guardato in %d fotogrammi con A8 fermo sulla soglia" % conta["guardato"])
	controlla(conta["guardato"] > 30 and not conta["visto"], "A8 dalla soglia non vede A nell'angolo accanto alla porta (%d fotogrammi)" % conta["guardato"])
	ga.teletrasporta(Mo.a_mondo("pt", 12.2, 9.0, 0.05), 0.0)
	scrivi("fatto")
	await aspetta(func() -> bool: return esiste("esito.uno"), 30.0, "Uno ha finito")


# ------------------------------------------------------------------------------------------------ uno

func _uno() -> void:
	await aspetta(func() -> bool: return esiste("aperto"), 30.0, "il server è aperto")
	R.entra("127.0.0.1:%d" % porta, "Uno")
	await aspetta(func() -> bool: return R.in_sessione(), 20.0, "entrato")
	R.chiedi_personaggio("B")
	await aspetta(in_partita, 40.0, "partita caricata")
	await aspetta(func() -> bool: return esiste("via"), 150.0, "il server ha portato A8 alla porta")
	# il primo affaccio come lo vede questo computer
	await aspetta(func() -> bool: return sulla_soglia(a8()) and a8().get("posa") == "guarda", 10.0, "qui A8 è sulla soglia in posa «guarda»")
	var n := 0
	var aperta := 0
	var fermo := 0
	var posa := 0
	var verso := 0
	while sulla_soglia(a8()):
		var p := a8()
		n += 1
		aperta += 1 if porta_aperta() else 0
		if int(p.get("andatura", 1)) == 0:
			fermo += 1
			posa += 1 if p.get("posa") == "guarda" else 0
			verso += 1 if dir_ok(p) else 0
		await process_frame
	nota("qui sulla soglia per %d fotogrammi, %d da fermo" % [n, fermo])
	controlla(fermo > 10, "qui A8 resta fermo sulla soglia qualche istante (%d fotogrammi)" % fermo)
	controlla(aperta >= n - 2, "qui la porta è aperta mentre A8 è sulla soglia (%d su %d)" % [aperta, n])
	controlla(posa >= fermo - 2, "qui A8 fermo è in posa «guarda» (%d su %d)" % [posa, fermo])
	controlla(verso >= fermo - 2, "qui A8 guarda dentro il ripostiglio, %.0f° ± 12° (%d su %d)" % [DIREZIONE, verso, fermo])
	await aspetta(func() -> bool: return not porta_aperta(), 6.0, "qui la porta si richiude quando A8 se ne va")
	scrivi("visto.uno")
	await aspetta(func() -> bool: return esiste("fatto"), 120.0, "il server ha finito")
