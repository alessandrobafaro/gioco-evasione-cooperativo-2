extends Node
## Prova del turno di lavoro (REGOLE.md, «Il turno di lavoro»; src/gioco/lavoro.gd, dati/lavoro.json) con la partita
## intera aperta da sola (server locale: controllo un personaggio alla volta, come con Tab). I personaggi si spostano
## con teletrasporta; un agente messo apposta (Sim.aggiungi_persona) guarda dove serve, e con
## Gioco.sguardo.filtro_osservatori contano solo gli osservatori della prova. Per aspettare che finisca la tolleranza
## si accelera il tempo (Sim.secondi_per_minuto: la regola conta i minuti di gioco), al riparo da tutti gli sguardi.
##  1. i dati: i turni vengono da routine.json (08:30–10:30, 11:30–12:00, 14:00–17:30); ogni stanza del luogo
##     designato è permessa al suo personaggio; ogni punto d'arrivo sta nel luogo designato e dentro il suo locale,
##     fuori dagli arredi (la forma del giocatore lì non tocca niente), lontano dalle porte, raggiungibile a piedi; la
##     tolleranza basta per il tragitto più lungo a passo (Sim.percorso) con il margine di Regole
##  2. fuori orario (06:50): un agente guarda A in sala comune → niente (né invito né rimprovero), nessuna riga nel HUD
##  3. in tolleranza (08:31): l'agente invita A (fumetto e frase) una volta sola; A non si ferma, non si sposta, tiene
##     quello che ha, l'indicatore resta vuoto, il velo lascia vedere l'agente, il HUD dice quanto manca; un secondo
##     agente lo invita solo dopo Regole.LAVORO_INVITO_PAUSA_SECONDI
##  4. dopo la tolleranza, nelle immediate vicinanze (corridoio di servizio, pianerottolo della S4) → niente
##  5. dopo la tolleranza, fuori: il HUD avvisa; rimprovero (gravità «lavoro»), A al primo punto d'arrivo dentro la
##     lavanderia, libero di muoversi, il libro in mano torna al suo posto, la tolleranza non ricomincia; con il primo
##     punto occupato, il secondo
##  6. precedenza: in cucina (fuori posto) → richiamo, non rimprovero, e poi la tolleranza ricomincia; con l'estintore
##     in mano → rimprovero in cella (non al lavoro), e la tolleranza ricomincia
##  7. i personaggi liberi: nessun invito né rimprovero, la loro tolleranza non scorre; preso con Tab, ha ancora quella
##     che gli restava
##  8. a ogni ripresa (11:30, 14:00) la tolleranza ricomincia; all'ora d'aria non c'è turno
##  9. ogni mestiere (dalle 14:00): B in lavanderia; C davanti alla porta dell'officina niente, fuori rimandato in
##     officina (e il fermaporta che ha in mano torna alla porta del cortile); D rimandato al ripostiglio delle pulizie
## Uso: strumenti/prova.sh res://test/gioco_lavoro/prova_lavoro.tscn [-- --solo 1,3]

const OggettiFinti := preload("res://test/gioco_sguardo/oggetti_finti.gd")

var errori: PackedStringArray = []
var partita: Node
var L: Node
var S: Node
var inviti: Array = []           # [personaggio, agente, frase, t]
var fumetti: Array = []          # [persona, testo, per, t]
var frasi: Array = []            # [a, testo, chi, t]
var messaggi: Array = []         # [a, testo, tipo, t]
var rimproveri: Array = []       # [personaggio, agente, motivo, t]
var richiami: Array = []         # [personaggio, agente, motivo, t]
var allarmi: Array = []
var _t0 := 0


func ok(cond: bool, cosa: String) -> bool:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)
	return cond


func t() -> float:
	return (Time.get_ticks_msec() - _t0) / 1000.0


func aspetta(s: float) -> void:
	await get_tree().create_timer(s).timeout


func aspetta_che(cond: Callable, max_s: float) -> bool:
	var fine := Time.get_ticks_msec() + int(max_s * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > fine:
			return false
		await get_tree().process_frame
	return true


func metti(p: String, piano: String, x: float, y: float, gradi: float = 0.0) -> void:
	Gioco.giocatore(p).teletrasporta(Mondo.a_mondo(piano, x, y, 0.05), Mondo.rot_y(gradi))


## Un posto dove non dà fastidio a nessuno (nella cella C4: fuori posto in turno, ma nessuno guarda).
func lontano(p: String) -> void:
	var q: Dictionary = GiornataPartenza.punto(p)
	Gioco.giocatore(p).teletrasporta(q["posizione"], q["rotazione"])


func agente(piano: String, x: float, y: float, gradi: float) -> int:
	var id: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Ag. Prova", "piano": piano, "x": x, "y": y, "dir": gradi})
	await aspetta_che(func() -> bool: return not Sim.persona_id(id).is_empty() and Sim.persona_id(id).get("visibile", false), 3.0)
	return id


func solo(ids: Array) -> void:
	S.filtro_osservatori = func(o: Dictionary) -> bool: return o["tipo"] != "telecamera" and int(o["id"]) in ids


func controlla(p: String) -> void:
	Rete.chiedi_personaggio(p)
	await aspetta_che(func() -> bool: return Gioco.mio() == p, 2.0)
	await aspetta(0.3)


## La simulazione ripartita a quell'ora (le persone aggiunte dalla prova spariscono).
func vai_alle(ora: String) -> void:
	solo([])
	Sim.avvia(Rete.seme if Rete.seme != 0 else 1, {"ora": ora})
	Sim.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	await aspetta(0.6)


## Per una parte fatta da sola (-- --solo): la simulazione a quell'ora, se adesso A non è in turno.
func in_turno(ora: String) -> void:
	if L.turno("A", L.minuto()).is_empty():
		await vai_alle(ora)


## Al riparo da tutti, il tempo accelerato finché la tolleranza di p non è finita.
func fino_a_fine_tolleranza(p: String) -> bool:
	solo([])
	Sim.secondi_per_minuto = 0.15
	var fatto := await aspetta_che(func() -> bool: return float(L.stato(p).get("restano", 1.0)) <= 0.0, 20.0)
	Sim.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	await aspetta(0.4)
	return fatto


func vicino(p: String, piano: String, x: float, y: float, metri: float = 0.3) -> bool:
	var g := Gioco.giocatore(p)
	return g.piano() == piano and g.pianta().distance_to(Vector2(x, y)) < metri


func _ready() -> void:
	_t0 = Time.get_ticks_msec()
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await aspetta(1.0)
	L = Gioco.lavoro
	S = Gioco.sguardo
	if Gioco.oggetti == null:
		var o := Node.new()
		o.set_script(OggettiFinti)
		o.name = "OggettiFinti"
		add_child(o)
	ok(L != null, "c'è Gioco.lavoro")
	if L == null:
		get_tree().quit(1)
		return
	L.invitato.connect(func(p: String, a: int, f: String) -> void: inviti.append([p, a, f, t()]))
	Gioco.scena.rimproverato.connect(func(p: String, a: int, m: String) -> void: rimproveri.append([p, a, m, t()]))
	Gioco.richiamo.connect(func(p: String, a: int, m: String) -> void: richiami.append([p, a, m, t()]))
	Gioco.allarme_scattato.connect(func(m: String, p: String) -> void: allarmi.append([m, p, t()]))
	Rete.evento.connect(func(nome: StringName, a: Dictionary) -> void:
		if nome == &"scena_fumetto":
			fumetti.append([int(a.get("persona", -1)), String(a.get("testo", "")), String(a.get("per", "")), t()])
		elif nome == &"messaggio":
			messaggi.append([String(a.get("a", "")), String(a.get("testo", "")), String(a.get("tipo", "")), t()])
			if String(a.get("tipo", "")) == "frase":
				frasi.append([String(a.get("a", "")), String(a.get("testo", "")), String(a.get("chi", "")), t()]))
	var a := OS.get_cmdline_user_args()
	var scelte := a[a.find("--solo") + 1].split(",") if a.has("--solo") and a.find("--solo") + 1 < a.size() else PackedStringArray()
	var prove := [prova_dati, prova_fuori_orario, prova_tolleranza, prova_vicinanze, prova_dopo, prova_precedenza,
		prova_liberi, prova_riprese, prova_mestieri]
	for i in prove.size():
		if scelte.is_empty() or str(i + 1) in scelte:
			await prove[i].call()
	ok(allarmi.is_empty(), "nessun allarme in tutta la prova (%s)" % [allarmi])
	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	Sim.ferma()
	get_tree().quit(0 if errori.is_empty() else 1)


# =====================================================================================================================

func prova_dati() -> void:
	print("\n1. i dati: turni, stanze, punti d'arrivo, tolleranza")
	for p in Gioco.PERSONAGGI:
		ok(L.mestiere(p) == Regole.LAVORO[p], "%s fa %s" % [p, L.mestiere(p)])
		ok(L.turni(p) == [[510, 630], [690, 720], [840, 1050]], "i turni di %s da routine.json: %s" % [p, L.turni(p).map(func(x: Array) -> String: return "%s–%s" % [L._ora(x[0]), L._ora(x[1])])])
	var mestieri: Dictionary = L.dati["mestieri"]
	for nome in mestieri:
		var mm: Dictionary = mestieri[nome]
		var chi: Array = Regole.LAVORO.keys().filter(func(p: String) -> bool: return Regole.LAVORO[p] == nome)
		for p in chi:
			var non_permesse: Array = []
			for piano in mm["stanze"]:
				for id in mm["stanze"][piano]:
					if Gioco.zone.classe_stanza(p, piano, id) != Gioco.zone.PERMESSO:
						non_permesse.append("%s:%s" % [piano, id])
					if Gioco.zone.stanze(piano).filter(func(s: Dictionary) -> bool: return s["id"] == id).is_empty():
						non_permesse.append("%s:%s (non esiste)" % [piano, id])
			ok(non_permesse.is_empty(), "ogni stanza del luogo designato di %s (%s) gli è permessa %s" % [p, nome, non_permesse])
	# i punti d'arrivo
	var g: Giocatore = Gioco.giocatore("A")
	var spazio := g.get_world_3d().direct_space_state
	var forma := CylinderShape3D.new()
	forma.radius = Giocatore.RAGGIO
	forma.height = Giocatore.ALTEZZA - 0.1
	var locali := {"lavanderia": "lavanderia", "officina": "officina", "pulizie": "pulizie"}
	for nome in mestieri:
		for p in mestieri[nome]["arrivo"]:
			var i := 0
			for ar in mestieri[nome]["arrivo"][p]:
				var piano := String(ar[0])
				var q := Vector2(float(ar[1]), float(ar[2]))
				var stanza := String(Gioco.zone.stanza_di(piano, q.x, q.y).get("id", ""))
				var cosa := "%s, punto d'arrivo %d (%s %.1f, %.1f, %s)" % [p, i, piano, q.x, q.y, stanza]
				ok(L.al_posto(p, piano, q.x, q.y), cosa + ": nel luogo designato")
				# l'ultimo può essere appena fuori dal locale (il corridoio, se dentro è tutto occupato)
				if i < 2:
					ok(stanza == locali[nome], cosa + ": dentro il locale (%s)" % locali[nome])
				var qp := PhysicsShapeQueryParameters3D.new()
				qp.shape = forma
				qp.transform = Transform3D(Basis.IDENTITY, Mondo.a_mondo(piano, q.x, q.y, 0.0) + Vector3.UP * (forma.height * 0.5 + 0.06))
				qp.collision_mask = Mondo.STRATO_MONDO
				qp.exclude = [g.get_rid()]
				var tocca := spazio.intersect_shape(qp, 4)
				ok(tocca.is_empty(), cosa + ": la forma del giocatore non tocca arredi né muri %s" % [tocca.map(func(r: Dictionary) -> String: return str(r["collider"].name) if r["collider"] else "?")])
				var d_porta := INF
				for porta: Porta in Gioco.edificio().porte().values():
					if porta.piano == piano:
						d_porta = minf(d_porta, porta.centro.distance_to(q))
				ok(d_porta >= 1.1, cosa + ": lontano dalle porte (%.2f m)" % d_porta)
				var strada: Array = Sim.percorso(piano, q.x, q.y, "pt", 24.35, 5.45, "detenuto")
				ok(not strada.is_empty(), cosa + ": raggiungibile a piedi dalla sala comune")
				i += 1
	# la tolleranza: il tragitto più lungo, a passo, dai punti plausibili a ogni inizio di turno
	var partenze := {"mensa (08:30)": ["pt", 1.0, 13.0], "cortile NO (11:30)": ["pt", 14.0, 13.0],
		"cortile NE (11:30)": ["pt", 40.0, 13.0], "cortile SO (11:30)": ["pt", 14.0, 33.0], "cortile SE (11:30)": ["pt", 40.0, 33.0],
		"cella C4 (14:00)": ["pt", 25.1, 2.0]}
	var peggiore := 0.0
	var dove_peggiore := ""
	for nome in mestieri:
		for p in mestieri[nome]["arrivo"]:
			var ar: Array = mestieri[nome]["arrivo"][p][0]
			for k in partenze:
				var o: Array = partenze[k]
				var strada: Array = Sim.percorso(o[0], o[1], o[2], String(ar[0]), float(ar[1]), float(ar[2]), "detenuto")
				if strada.is_empty():
					ok(false, "c'è una strada da %s al posto di %s" % [k, p])
					continue
				var metri := 0.0
				var scale := 0
				for j in range(1, strada.size()):
					if strada[j]["piano"] != strada[j - 1]["piano"]:
						scale += 1
					else:
						metri += Vector2(strada[j]["x"], strada[j]["y"]).distance_to(Vector2(strada[j - 1]["x"], strada[j - 1]["y"]))
				var secondi := metri / Giocatore.VELOCITA_PASSO + scale * 7.0
				if secondi > peggiore:
					peggiore = secondi
					dove_peggiore = "%s → posto di %s: %.0f m e %d scale" % [k, p, metri, scale]
	var tolleranza := Regole.LAVORO_TOLLERANZA_MINUTI * Regole.SECONDI_PER_MINUTO
	print("    tragitto più lungo a passo: %.1f s (%s); tolleranza %.0f s" % [peggiore, dove_peggiore, tolleranza])
	ok(tolleranza >= peggiore * Regole.LAVORO_TOLLERANZA_MARGINE,
		"la tolleranza (%.0f min di gioco, %.0f s veri) basta per il tragitto più lungo a passo (%.1f s) con il margine del %d%%" % [Regole.LAVORO_TOLLERANZA_MINUTI, tolleranza, peggiore, roundi((Regole.LAVORO_TOLLERANZA_MARGINE - 1.0) * 100.0)])


func prova_fuori_orario() -> void:
	print("\n2. fuori orario (%s): niente" % Sim.ora())
	ok(Sim.minuto() < 8 * 60 + 30, "è prima delle 08:30 (%s)" % Sim.ora())
	ok(not L.stato("A")["turno"] and Gioco.interfaccia.testo_lavoro() == "", "A non è in turno, il HUD non dice niente («%s»)" % Gioco.interfaccia.testo_lavoro())
	metti("A", "pt", 30.0, 6.0, 0)
	var ag: int = await agente("pt", 33.0, 6.0, 180)
	solo([ag])
	var n := inviti.size()
	await aspetta(3.0)
	ok(not S.chi_vede("A").is_empty(), "l'agente vede A")
	ok(inviti.size() == n and rimproveri.is_empty() and S.indicatore("A")["livello"] == 0.0, "nessun invito, nessun rimprovero, indicatore vuoto")
	Sim.togli_persona(ag)


func prova_tolleranza() -> void:
	await vai_alle("08:31")
	print("\n3. in tolleranza (%s): solo un invito" % Sim.ora())
	var st: Dictionary = L.stato("A")
	ok(st["turno"] and st["fine"] == "10:30" and not st["al_posto"] and float(st["restano"]) > 22.0 and float(st["restano"]) <= 25.0,
		"A è in turno fino alle 10:30, fuori posto, con %.1f minuti di tolleranza" % float(st["restano"]))
	await aspetta(0.2)
	ok(Gioco.interfaccia.testo_lavoro().contains("in lavanderia") and Gioco.interfaccia.testo_lavoro().contains("min per arrivarci"),
		"il HUD: «%s»" % Gioco.interfaccia.testo_lavoro())
	var libro: String = Gioco.oggetti.crea("libro", {"a": "mano", "chi": "A"}) if Gioco.oggetti.has_method("crea") else ""
	metti("A", "pt", 30.0, 6.0, 0)
	var g := Gioco.giocatore("A")
	await aspetta(0.3)
	var prima := g.pianta()
	if Gioco.velo:
		Gioco.velo.attivo = true
	var ag: int = await agente("pt", 33.0, 6.0, 180)
	solo([ag])
	var n := inviti.size()
	var f0 := fumetti.size()
	var t_visto := [-1.0]
	var invitato := await aspetta_che(func() -> bool:
		if t_visto[0] < 0.0 and not S.chi_vede("A").is_empty():
			t_visto[0] = t()
		return inviti.size() > n, 4.0)
	ok(invitato and inviti[n][0] == "A" and inviti[n][1] == ag, "l'agente invita A: «%s»" % (inviti[n][2] if invitato else ""))
	if invitato:
		var dt: float = inviti[n][3] - t_visto[0]
		ok(dt > 0.9 and dt < 1.8, "dopo %.2f s di sguardo (circa %.1f)" % [dt, Regole.SECONDI_PER_ESSERE_NOTATI])
		ok(fumetti.slice(f0).any(func(f: Array) -> bool: return f[0] == ag and f[2] == "A" and f[1] == inviti[n][2]), "il fumetto sopra l'agente")
		ok(frasi.any(func(f: Array) -> bool: return f[0] == "A" and f[1] == inviti[n][2] and f[2] == "Ag. Prova"), "la frase nel riquadro di A, con il nome dell'agente")
	await aspetta(0.3)
	if Gioco.velo:
		ok(Gioco.velo.eccezione(ag) != "", "il velo lascia vedere l'agente che invita (%s)" % Gioco.velo.eccezione(ag))
		Gioco.velo.attivo = false
	ok(g.pianta().distance_to(prima) < 0.05 and not g.bloccato, "A non è stato spostato né fermato")
	ok(libro == "" or Gioco.oggetti.in_mano("A") == libro, "A ha ancora il libro in mano")
	ok(S.indicatore("A")["livello"] == 0.0 and S.indicatore("A")["fase"] == "", "l'indicatore resta vuoto: %s" % [S.indicatore("A")])
	ok(rimproveri.is_empty() and richiami.is_empty(), "nessun rimprovero, nessun richiamo")
	ok(Sim.persona_id(ag).get("trattenuto", false) == false, "l'agente non si ferma")
	await aspetta(5.0)
	ok(inviti.size() == n + 1, "lo stesso agente non lo invita di nuovo (%d inviti)" % (inviti.size() - n))
	# un secondo agente: al più un invito ogni Regole.LAVORO_INVITO_PAUSA_SECONDI
	var ag2: int = await agente("pt", 27.0, 6.0, 0)
	solo([ag, ag2])
	var due := await aspetta_che(func() -> bool: return inviti.size() > n + 1, Regole.LAVORO_INVITO_PAUSA_SECONDI + 3.0)
	ok(due and inviti[n + 1][1] == ag2 and inviti[n + 1][3] - inviti[n][3] >= Regole.LAVORO_INVITO_PAUSA_SECONDI - 0.1,
		"un secondo agente lo invita %.1f s dopo il primo (non prima di %.0f)" % [(inviti[n + 1][3] - inviti[n][3]) if due else -1.0, Regole.LAVORO_INVITO_PAUSA_SECONDI])
	ok(rimproveri.is_empty() and g.pianta().distance_to(prima) < 0.05, "ancora nessun rimprovero")
	if libro != "":
		Gioco.oggetti.togli(libro)
	Sim.togli_persona(ag)
	Sim.togli_persona(ag2)


func prova_vicinanze() -> void:
	await vai_alle("09:00")
	print("\n4. dopo la tolleranza (%s), nelle immediate vicinanze: niente" % Sim.ora())
	ok(float(L.stato("A")["restano"]) == 0.0, "la tolleranza di A è finita (scadenza %.1f, adesso %.1f)" % [L.scadenza("A"), L.minuto()])
	# [piano, x, y, che cosa, x, y e direzione dell'agente]
	for punto in [["s", 11.8, 20.0, "il corridoio di servizio", 11.8, 23.0, 270], ["s", 9.5, 35.2, "il pianerottolo della S4, giù", 12.0, 35.2, 180],
			["pt", 10.7, 35.2, "il pianerottolo della S4, al piano terra", 13.5, 35.2, 180]]:
		metti("A", punto[0], punto[1], punto[2], 0)
		var ag: int = await agente(punto[0], punto[4], punto[5], punto[6])
		solo([ag])
		var n := inviti.size()
		await aspetta(2.5)
		ok(not S.chi_vede("A").is_empty() and L.infrazione("A").is_empty() and inviti.size() == n and rimproveri.is_empty()
			and S.indicatore("A")["livello"] == 0.0, "A in %s, visto: niente (%s)" % [punto[3], L.infrazione("A")])
		Sim.togli_persona(ag)


func prova_dopo() -> void:
	await in_turno("09:00")
	print("\n5. dopo la tolleranza (%s), fuori: rimprovero e al lavoro" % Sim.ora())
	solo([])
	var libro: String = Gioco.oggetti.crea("libro", {"a": "mano", "chi": "A"}) if Gioco.oggetti.has_method("crea") else ""
	metti("A", "pt", 30.0, 6.0, 0)
	await aspetta(0.3)
	ok(L.stato("A")["fuori"] and Gioco.interfaccia.testo_lavoro().begins_with("Sei fuori dal tuo posto di lavoro"),
		"il HUD avvisa: «%s»" % Gioco.interfaccia.testo_lavoro())
	ok(L.infrazione("A").get("gravita", "") == "lavoro", "infrazione: %s" % [L.infrazione("A")])
	var scadenza: float = L.scadenza("A")
	var ag: int = await agente("pt", 33.0, 6.0, 180)
	solo([ag])
	var n := rimproveri.size()
	var preso := await aspetta_che(func() -> bool: return S.indicatore("A")["fase"] == "rimprovero", 4.0)
	ok(preso and S.indicatore("A")["gravita"] == "lavoro", "rimprovero: %s" % [S.indicatore("A")])
	ok(rimproveri.size() == n + 1 and rimproveri[n][1] == ag, "Gioco.scena.rimproverato da chi l'ha visto")
	ok(messaggi.any(func(m: Array) -> bool: return m[0] == "A" and m[2] == "avviso" and String(m[1]).contains("torni al tuo posto di lavoro")),
		"il messaggio: torni al tuo posto di lavoro")
	ok(frasi.any(func(f: Array) -> bool: return f[0] == "A" and String(f[1]).contains("lavanderia")), "la frase dell'agente: «%s»" % [frasi[-1][1] if not frasi.is_empty() else ""])
	var finito := await aspetta_che(func() -> bool: return S.indicatore("A")["fase"] == "", 6.0)
	await aspetta(0.2)
	var g := Gioco.giocatore("A")
	var ar: Array = L.dati["mestieri"]["lavanderia"]["arrivo"]["A"][0]
	ok(finito and vicino("A", ar[0], ar[1], ar[2]), "A è al suo primo punto d'arrivo, in lavanderia (%s %s)" % [g.piano(), g.pianta()])
	ok(Gioco.zone.stanza_di(g.piano(), g.pianta().x, g.pianta().y).get("id", "") == "lavanderia" and L.stato("A")["al_posto"], "dentro la lavanderia, al suo posto")
	ok(not g.bloccato, "libero di muoversi")
	ok(libro == "" or Gioco.oggetti.in_mano("A") == "", "il libro non ce l'ha più (torna alla biblioteca)")
	ok(L.scadenza("A") <= scadenza + 0.1, "la tolleranza non ricomincia (scadenza %.1f → %.1f)" % [scadenza, L.scadenza("A")])
	ok(L.infrazione("A").is_empty() and Gioco.interfaccia.testo_lavoro().begins_with("Al lavoro fino alle 10:30"), "al suo posto: «%s»" % Gioco.interfaccia.testo_lavoro())
	# il primo punto d'arrivo occupato (B, che nessuno controlla, ci sta in piedi): il secondo
	Sim.togli_persona(ag)
	solo([])
	metti("B", ar[0], ar[1], ar[2], 0)
	await aspetta(Regole.TREGUA_RIMPROVERO_SECONDI + 0.5)
	metti("A", "pt", 30.0, 6.0, 0)
	ag = await agente("pt", 33.0, 6.0, 180)
	solo([ag])
	preso = await aspetta_che(func() -> bool: return S.indicatore("A")["fase"] == "rimprovero", 4.0)
	finito = await aspetta_che(func() -> bool: return S.indicatore("A")["fase"] == "", 6.0)
	await aspetta(0.2)
	var ar2: Array = L.dati["mestieri"]["lavanderia"]["arrivo"]["A"][1]
	ok(preso and finito and vicino("A", ar2[0], ar2[1], ar2[2]), "con B al primo punto, A arriva al secondo (%s %s)" % [g.piano(), g.pianta()])
	Sim.togli_persona(ag)
	lontano("B")


func prova_precedenza() -> void:
	await in_turno("09:00")
	print("\n6. precedenza (%s): vince la più grave" % Sim.ora())
	solo([])
	await aspetta(Regole.TREGUA_RIMPROVERO_SECONDI + 0.5)
	ok(float(L.stato("A")["restano"]) == 0.0, "la tolleranza di A è finita")
	# in cucina: fuori posto per tutti → richiamo (non il rimprovero del lavoro)
	metti("A", "pt", 4.0, 26.0, 0)
	var ag: int = await agente("pt", 6.0, 26.0, 180)
	solo([ag])
	var n := richiami.size()
	var r0 := rimproveri.size()
	var r := await aspetta_che(func() -> bool: return richiami.size() > n, 4.0)
	ok(r and richiami[n][0] == "A" and S.indicatore("A")["fase"] in ["richiamo", "perquisizione"], "in cucina: richiamo (%s)" % [S.indicatore("A")])
	ok(rimproveri.size() == r0, "nessun rimprovero")
	var fine := await aspetta_che(func() -> bool: return S.indicatore("A")["fase"] == "", 25.0)
	await aspetta(0.6)
	ok(fine and float(L.stato("A")["restano"]) > 23.0, "dopo la perquisizione (riaccompagnato in sala comune) la tolleranza ricomincia: %.1f min" % float(L.stato("A")["restano"]))
	Sim.togli_persona(ag)
	# con l'estintore in mano, dopo la tolleranza → rimprovero, in cella
	ok(await fino_a_fine_tolleranza("A"), "(il tempo passa: la tolleranza di A finisce)")
	await aspetta(S.TREGUA_SECONDI)
	var est: String = Gioco.oggetti.crea("estintore", {"a": "mano", "chi": "A"})
	metti("A", "pt", 30.0, 6.0, 0)
	ok(S.infrazione("A").get("gravita", "") == "rimprovero", "estintore in mano e fuori dal posto di lavoro: conta l'estintore (%s)" % [S.infrazione("A")])
	ag = await agente("pt", 33.0, 6.0, 180)
	solo([ag])
	var preso := await aspetta_che(func() -> bool: return S.indicatore("A")["fase"] == "rimprovero", 4.0)
	ok(preso and S.indicatore("A")["gravita"] == "rimprovero", "rimprovero per l'estintore: %s" % [S.indicatore("A")])
	var finito := await aspetta_che(func() -> bool: return S.indicatore("A")["fase"] == "", 6.0)
	await aspetta(0.6)
	var cella: Dictionary = Gioco.scena.punto_cella("A")
	ok(finito and Gioco.giocatore("A").global_position.distance_to(cella["pos"]) < 0.4, "A è nella sua cella, non al lavoro (%s)" % Gioco.giocatore("A").pianta())
	ok(Gioco.oggetti.in_mano("A") != est, "l'estintore non ce l'ha più")
	ok(float(L.stato("A")["restano"]) > 23.0, "dalla cella la tolleranza ricomincia: %.1f min" % float(L.stato("A")["restano"]))
	Sim.togli_persona(ag)


func prova_liberi() -> void:
	await in_turno("09:30")
	print("\n7. i personaggi liberi (%s)" % Sim.ora())
	ok(Rete.peer_di("C") == 0 and L.esente("C") == "libero", "C non lo controlla nessuno")
	metti("A", "s", 3.4, 20.2, 270)        # A al lavoro, fuori dalla vista
	metti("C", "pt", 30.0, 6.0, 0)
	var ag: int = await agente("pt", 33.0, 6.0, 180)
	solo([ag])
	var di_c := func(lista: Array) -> int: return lista.filter(func(x: Array) -> bool: return x[0] == "C").size()
	var n: int = di_c.call(inviti)
	var r: int = di_c.call(rimproveri)
	var s0: float = L.scadenza("C")
	var m0: float = L.minuto()
	await aspetta(4.0)
	ok(not S.chi_vede("C").is_empty() and di_c.call(inviti) == n and di_c.call(rimproveri) == r and L.infrazione("C").is_empty(),
		"C, visto fuori posto: nessun invito, nessun rimprovero")
	ok(absf((L.scadenza("C") - s0) - (L.minuto() - m0)) < 0.6, "la sua tolleranza non scorre (scadenza +%.2f in %.2f min)" % [L.scadenza("C") - s0, L.minuto() - m0])
	Sim.togli_persona(ag)
	var restano: float = L.scadenza("C") - L.minuto()
	await controlla("C")
	ok(absf(float(L.stato("C")["restano"]) - restano) < 0.6 and float(L.stato("C")["restano"]) > 20.0,
		"preso con Tab, C ha ancora la tolleranza che gli restava (%.1f min)" % float(L.stato("C")["restano"]))
	lontano("C")
	await controlla("A")


func prova_riprese() -> void:
	print("\n8. le riprese del lavoro")
	await vai_alle("10:45")
	ok(not L.stato("A")["turno"] and Gioco.interfaccia.testo_lavoro() == "", "alle %s (ora d'aria) non c'è turno" % Sim.ora())
	var m := messaggi.size()
	await vai_alle("11:31")
	var st: Dictionary = L.stato("A")
	ok(st["turno"] and st["fine"] == "12:00" and float(st["restano"]) > 22.0, "alle %s si riprende fino alle 12:00, con %.1f minuti per arrivarci" % [Sim.ora(), float(st["restano"])])
	ok(messaggi.slice(m).any(func(x: Array) -> bool: return x[0] == "A" and String(x[1]).begins_with("Comincia il turno di lavoro, fino alle 12:00")),
		"il messaggio a inizio turno")
	await vai_alle("14:01")
	st = L.stato("A")
	ok(st["turno"] and st["fine"] == "17:30" and float(st["restano"]) > 22.0, "alle %s fino alle 17:30, con %.1f minuti per arrivarci" % [Sim.ora(), float(st["restano"])])


func prova_mestieri() -> void:
	if L.minuto() < 14 * 60 or L.minuto() >= 14 * 60 + 10:
		await vai_alle("14:01")
	print("\n9. ogni mestiere (%s)" % Sim.ora())
	var casi := [
		{"p": "B", "fuori": ["pt", 30.0, 6.0], "locale": "lavanderia"},
		{"p": "C", "fuori": ["pt", 27.0, 20.0], "locale": "officina", "vicino": ["pt", 14.6, 35.4], "mano": "fermaporta"},
		{"p": "D", "fuori": ["pt", 27.0, 20.0], "locale": "pulizie", "vicino": ["pt", 30.0, 6.0]},
	]
	for c in casi:
		var p: String = c["p"]
		await controlla(p)
		lontano("A")
		metti(p, "pt", 25.8, 2.4, 0)
		ok(await fino_a_fine_tolleranza(p), "%s: la tolleranza finisce (%s)" % [p, Sim.ora()])
		if c.has("vicino"):
			var v: Array = c["vicino"]
			metti(p, v[0], v[1], v[2], 0)
			var agv: int = await agente(v[0], v[1] + 2.5, v[2], 180)
			solo([agv])
			await aspetta(2.5)
			ok(not S.chi_vede(p).is_empty() and L.infrazione(p).is_empty() and S.indicatore(p)["livello"] == 0.0,
				"%s visto in %s (%s): al suo posto, niente" % [p, Gioco.zone.stanza_di(v[0], v[1], v[2]).get("id", ""), c["locale"]])
			Sim.togli_persona(agv)
			solo([])
		if c.has("mano") and Gioco.oggetti.has_method("sposta"):
			Gioco.oggetti.sposta(c["mano"], {"a": "mano", "chi": p})
		var f: Array = c["fuori"]
		metti(p, f[0], f[1], f[2], 0)
		await aspetta(0.2)
		ok(L.infrazione(p).get("gravita", "") == "lavoro" and S.infrazione(p).get("gravita", "") == "lavoro",
			"%s fuori dal luogo designato: %s" % [p, S.infrazione(p)])
		var ag: int = await agente(f[0], f[1] + 3.0, f[2], 180)
		solo([ag])
		var preso := await aspetta_che(func() -> bool: return S.indicatore(p)["fase"] == "rimprovero", 4.0)
		var finito := await aspetta_che(func() -> bool: return S.indicatore(p)["fase"] == "", 6.0)
		await aspetta(0.2)
		var ar: Array = L.dati["mestieri"][Regole.LAVORO[p]]["arrivo"][p][0]
		var g := Gioco.giocatore(p)
		ok(preso and finito and vicino(p, ar[0], ar[1], ar[2]), "%s rimandato al lavoro: al suo punto d'arrivo (%s %s)" % [p, g.piano(), g.pianta()])
		ok(Gioco.zone.stanza_di(g.piano(), g.pianta().x, g.pianta().y).get("id", "") == c["locale"] and not g.bloccato,
			"%s dentro %s, libero" % [p, c["locale"]])
		if c.has("mano") and Gioco.oggetti.has_method("sposta"):
			ok(Gioco.oggetti.in_mano(p) == "" and Gioco.scena.a_posto(c["mano"]),
				"il %s (in officina sarebbe fuori posto) torna al suo posto" % c["mano"])
		Sim.togli_persona(ag)
		solo([])
		lontano(p)
	await controlla("A")
