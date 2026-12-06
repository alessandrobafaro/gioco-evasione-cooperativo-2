extends Node
## Prova delle regole della giornata e dello sguardo, con la partita intera aperta da sola (server locale, A).
## I personaggi si spostano con teletrasporta; un agente messo apposta (Sim.aggiungi_persona) guarda dove serve; con
## Gioco.sguardo.filtro_osservatori si tengono solo gli osservatori della prova (le ronde vere girano per conto loro).
##  1. a_che_ora: l'orologio passa le 07:00 (anche il giorno dopo)
##  2. C in un luogo vietato davanti a un agente → indicatore pieno in circa 1,2 s → allarme → giornata che ricomincia:
##     giorno 2, tutti al punto di partenza, ora alla mattina, luci accese, giocatori fermi e poi liberi; il taccuino resta
##  3. lo stesso dietro un muro, alle spalle dell'agente, dietro una porta chiusa → niente (aperta la porta, lo vede)
##  4. la leva in mano in un luogo permesso, davanti a un agente → rimprovero; fuori posto → richiamo, perquisizione,
##     oggetto rubato tolto, giocatore in sala comune, agente al suo posto; chi sparisce alla vista dell'agente che l'ha
##     fermato è scappato → allarme (giorno nuovo)
##  5. telecamera del corridoio di servizio: B con la divisa niente, senza divisa richiamo, C allarme
##  6. buio: a 5 m niente, a 1,5 m sì; telecamere spente
##  7. perquisizioni accese: la ronda vera (A8) ferma e perquisisce A al suo posto
##  8. tre giornate di fila (chiuse da chi ospita) senza memoria che cresce; costo dello sguardo
##  9. alle 21:00 la giornata finisce da sola
## 10. vittoria con i quattro in strada
## Uso: strumenti/prova.sh res://test/gioco_sguardo/prova_sguardo.tscn

const OggettiFinti := preload("res://test/gioco_sguardo/oggetti_finti.gd")

var errori: PackedStringArray = []
var partita: Node
var G: Node
var S: Node
var allarmi: Array = []         # [motivo, personaggio, tempo]
var giorni: Array = []
var richiami: Array = []
var perquisiti: Array = []
var ore: Array = []
var vittorie := 0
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


func lontano(p: String) -> void:
	var q: Dictionary = GiornataPartenza.punto(p)
	Gioco.giocatore(p).teletrasporta(q["posizione"], q["rotazione"])


## Un agente fermo (base «resta», o quella data) in un punto, girato verso `gradi`.
func agente(piano: String, x: float, y: float, gradi: float, base: Dictionary = {}) -> int:
	var d := {"tipo": "agente", "nome": "Ag. Prova", "piano": piano, "x": x, "y": y, "dir": gradi}
	if not base.is_empty():
		d["base"] = base
	var id: int = Sim.aggiungi_persona(d)
	await aspetta_che(func() -> bool: return not Sim.persona_id(id).is_empty() and Sim.persona_id(id).get("visibile", false), 3.0)
	return id


func solo(ids: Array, telecamere: bool = false) -> void:
	S.filtro_osservatori = func(o: Dictionary) -> bool:
		return (o["tipo"] == "telecamera" and telecamere) or (o["tipo"] != "telecamera" and int(o["id"]) in ids)


func al_punto_di_partenza(p: String) -> bool:
	var q: Dictionary = GiornataPartenza.punto(p)
	return Gioco.giocatore(p).pianta().distance_to(Vector2(q["x"], q["y"])) < 0.6 and Gioco.giocatore(p).piano() == "pt"


func _ready() -> void:
	_t0 = Time.get_ticks_msec()
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await aspetta(1.0)
	G = Gioco.giornata
	S = Gioco.sguardo
	G.durata_esito = 1.0
	G.durata_notte = 1.0
	if Gioco.oggetti == null:
		var o := Node.new()
		o.set_script(OggettiFinti)
		o.name = "OggettiFinti"
		add_child(o)
	Gioco.allarme_scattato.connect(func(m: String, p: String) -> void: allarmi.append([m, p, t()]))
	Gioco.giorno_iniziato.connect(func(g: int) -> void: giorni.append([g, t()]))
	Gioco.richiamo.connect(func(p: String, id: int, m: String) -> void: richiami.append([p, id, m, t()]))
	Gioco.perquisito.connect(func(p: String, id: int, seq: Array) -> void: perquisiti.append([p, id, seq, t()]))
	Gioco.vittoria.connect(func() -> void: vittorie += 1)
	G.ora_passata.connect(func(o: String) -> void: ore.append([o, G.giorno()]))
	ok(G.giorno() == 1 and G.in_corso(), "giorno 1, in corso")
	ok(absf(Sim.secondi_per_minuto - Regole.SECONDI_PER_MINUTO) < 0.01, "un minuto di gioco dura %.1f s" % Sim.secondi_per_minuto)
	for p in Gioco.PERSONAGGI:
		ok(al_punto_di_partenza(p), "%s parte davanti alla cella, in sala comune" % p)
	var a := OS.get_cmdline_user_args()
	var solo := a[a.find("--solo") + 1].split(",") if a.has("--solo") and a.find("--solo") + 1 < a.size() else PackedStringArray()
	var prove := [prova_orari, prova_allarme, prova_niente, prova_richiamo, prova_telecamera, prova_buio,
		prova_perquisizioni, prova_memoria, prova_sera, prova_vittoria]
	for i in prove.size():
		if solo.is_empty() or str(i + 1) in solo:
			await prove[i].call()
	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	Sim.ferma()
	get_tree().quit(0 if errori.is_empty() else 1)


func prova_orari() -> void:
	print("\n1. a_che_ora")
	var chiamate := [0]
	G.a_che_ora("07:00", func() -> void: chiamate[0] += 1)
	G.a_che_ora("06:00")              # già passata: vale da domani (e domani alle 06:50 è già passata)
	ok(Sim.ora() < "07:00", "si comincia prima delle 07:00 (%s)" % Sim.ora())
	Sim.avanza_subito((7 * 60 - Sim.minuto() + 0.5) * Sim.secondi_per_minuto)
	await aspetta_che(func() -> bool: return chiamate[0] > 0, 2.0)
	ok(chiamate[0] == 1 and ore.has(["07:00", 1]), "alle %s la funzione è stata chiamata una volta e ora_passata(07:00) emesso" % Sim.ora())
	ok(not ore.any(func(o: Array) -> bool: return o[0] == "06:00"), "un'ora già passata non scatta oggi")


func prova_allarme() -> void:
	print("\n2. luogo vietato davanti a un agente → allarme → giorno 2")
	Gioco.taccuino.scopri("foglio_guasti", "A")
	metti("C", "s", 5.0, 18.0, 90)
	var ag: int = await agente("s", 5.0, 22.0, 270)
	solo([ag])
	var visto_a := [-1.0]            # (una lambda non può cambiare una variabile di fuori: un Array sì)
	var visto := await aspetta_che(func() -> bool:
		if visto_a[0] < 0.0 and not S.chi_vede("C").is_empty():
			visto_a[0] = t()
		return not allarmi.is_empty(), 5.0)
	ok(visto, "allarme scattato")
	if not visto:
		return
	var dt: float = allarmi[0][2] - visto_a[0]
	ok(dt > 0.9 and dt < 1.6, "indicatore pieno e allarme %.2f s dopo il primo sguardo (atteso circa %.1f)" % [dt, Regole.SECONDI_PER_ESSERE_NOTATI])
	ok(allarmi[0][1] == "C" and "C" in allarmi[0][0], "motivo: «%s»" % allarmi[0][0])
	await aspetta(0.2)
	ok(G.fase() == G.FASE_FINE and String(Rete.leggi_stato("allarme", "")) != "", "fase di fine giornata, stato allarme «%s»" % Rete.leggi_stato("allarme", ""))
	ok(Gioco.giocatori().all(func(g: Giocatore) -> bool: return g.bloccato), "i giocatori sono fermi")
	ok(partita.get_node("SchermateRegole").mostrata() == G.FASE_FINE, "la schermata dell'allarme è su")
	var ok_giorno := await aspetta_che(func() -> bool: return giorni.any(func(g: Array) -> bool: return g[0] == 2), 4.0)
	ok(ok_giorno and G.giorno() == 2, "Gioco.giorno_iniziato(2), giorno %d" % G.giorno())
	await aspetta(0.3)
	ok(Sim.ora() == Regole.ORA_INIZIO, "ora alla mattina: %s" % Sim.ora())
	ok(Sim.persona_id(ag).is_empty() or not Sim.persona_id(ag).get("visibile", false), "l'agente della prova non c'è più (simulazione riavviata)")
	for p in Gioco.PERSONAGGI:
		ok(al_punto_di_partenza(p), "%s di nuovo al punto di partenza" % p)
	ok(not bool(Rete.leggi_stato("buio", false)) and String(Rete.leggi_stato("allarme", "")) == "", "luci accese, allarme spento")
	ok(Gioco.taccuino.e_scoperto("foglio_guasti"), "il taccuino ha ancora l'indizio del giorno prima")
	var libero := await aspetta_che(func() -> bool: return G.in_corso(), 3.0)
	await aspetta(0.2)
	ok(libero and Gioco.giocatori().all(func(g: Giocatore) -> bool: return not g.bloccato), "si gioca di nuovo, giocatori liberi")
	ok(partita.get_node("SchermateRegole").mostrata() == "", "niente schermata")
	# a_che_ora anche il giorno dopo (se la prova 1 l'ha chiesto)
	if ore.has(["07:00", 1]):
		Sim.avanza_subito((7 * 60 - Sim.minuto() + 0.5) * Sim.secondi_per_minuto)
		await aspetta_che(func() -> bool: return ore.has(["07:00", 2]), 2.0)
		ok(ore.has(["07:00", 2]), "a_che_ora(07:00) scatta anche il giorno 2")


func prova_niente() -> void:
	print("\n3. dietro un muro, alle spalle, dietro una porta chiusa → niente")
	var n := allarmi.size()
	metti("C", "s", 5.0, 14.0, 0)
	var ag: int = await agente("s", 11.8, 14.0, 180)        # nel corridoio, guarda verso la lavanderia: c'è il muro
	solo([ag])
	await aspetta(2.5)
	ok(S.chi_vede("C").is_empty() and allarmi.size() == n, "attraverso il muro non lo vede")
	Sim.togli_persona(ag)
	ag = await agente("s", 5.0, 22.0, 90)                    # 8 m più a sud, guarda verso sud: C gli sta alle spalle
	solo([ag])
	await aspetta(2.5)
	ok(S.chi_vede("C").is_empty() and allarmi.size() == n and S.indicatore("C")["livello"] == 0.0, "alle spalle non lo vede")
	Sim.togli_persona(ag)
	# la porta fra corridoio di servizio e lavanderia (s:5): chiusa ferma lo sguardo, aperta no
	var porta: Porta = Gioco.edificio().porta("s:5")
	var y: float = porta.centro.y
	metti("C", "s", 7.0, y, 0)
	ag = await agente("s", 12.3, y, 180)
	solo([ag])
	await aspetta(1.0)
	ok(not porta.aperta and S.chi_vede("C").is_empty(), "porta chiusa: non lo vede")
	Rete.imposta_stato("porta/s:5", true)
	var aperta := await aspetta_che(func() -> bool: return not S.chi_vede("C").is_empty(), 1.5)
	ok(aperta, "porta aperta: lo vede")
	lontano("C")
	Rete.imposta_stato("porta/s:5", false)
	Sim.togli_persona(ag)
	await aspetta(0.5)
	ok(allarmi.size() == n, "nessun allarme")
	await aspetta_che(func() -> bool: return S.indicatore("C")["livello"] == 0.0, 4.0)


## Mette degli oggetti in tasca a un personaggio: con il sistema vero degli oggetti li crea, con quello finto scrive
## l'inventario nello stato.
var _creati: Array = []
func in_tasca(p: String, tipi: Array) -> void:
	if Gioco.oggetti.has_method("crea"):
		for tipo in tipi:
			_creati.append(Gioco.oggetti.crea(tipo, {"a": "tasca", "chi": p}))
	else:
		Rete.imposta_stato("inv/" + p, {"mano": "", "tasche": tipi})


func svuota_tasche() -> void:
	if Gioco.oggetti.has_method("togli"):
		for id in _creati:
			Gioco.oggetti.togli(id)
		_creati.clear()
	else:
		for p in Gioco.PERSONAGGI:
			Rete.imposta_stato("inv/" + p, null)


func prova_richiamo() -> void:
	print("\n4. fuori posto → richiamo, perquisizione, sequestro, sala comune, l'agente torna al suo posto; chi scappa → allarme")
	var n := allarmi.size()
	# il piede di porco in mano, in un luogo permesso, sotto gli occhi di un agente: non è un richiamo ma un rimprovero
	# (gli attrezzi non escono dall'officina: REGOLE.md, «Oggetti»): l'agente glielo toglie e lo manda in cella
	if Gioco.oggetti.has_method("crea"):
		var leva: String = Gioco.oggetti.crea("piede_di_porco", {"a": "mano", "chi": "A"})
		metti("A", "pt", 11.8, 23.0, 270)
		var ag0: int = await agente("pt", 11.8, 19.5, 90)
		solo([ag0])
		var ripreso := await aspetta_che(func() -> bool: return S.indicatore("A")["fase"] == "rimprovero", 3.0)
		ok(ripreso and richiami.is_empty() and String(S.indicatore("A")["motivo"]).contains("piede di porco"),
			"la leva in mano davanti a un agente, nel corridoio dell'Ala B: rimprovero, non richiamo (%s, richiami %s)" % [S.indicatore("A"), richiami])
		ok(await aspetta_che(func() -> bool: return S.indicatore("A")["fase"] == "", 8.0) and not Gioco.oggetti.esiste(leva),
			"finito il rimprovero A non ha più la leva (%s)" % [Gioco.inventario("A")])
		if Gioco.oggetti.esiste(leva):
			Gioco.oggetti.togli(leva)
		Sim.togli_persona(ag0)
		lontano("A")
	in_tasca("B", ["lassativo", "fermaporta"])
	metti("B", "pt", 4.0, 26.0, 0)                           # in cucina: fuori posto per tutti
	var ag: int = await agente("pt", 7.5, 26.0, 180, {"tipo": "posto", "punto": ["pt", 7.5, 26.0, 180], "fai": "sorveglia la cucina"})
	solo([ag])
	var richiamato := await aspetta_che(func() -> bool: return not richiami.is_empty(), 4.0)
	ok(richiamato and richiami[0][0] == "B" and richiami[0][1] == ag, "richiamo per B dall'agente che l'ha visto: %s" % [richiami])
	ok(S.indicatore("B")["fase"] in ["richiamo", "perquisizione"], "indicatore di B: %s" % [S.indicatore("B")])
	var in_perq := await aspetta_che(func() -> bool: return S.indicatore("B")["fase"] == "perquisizione", 20.0)
	ok(in_perq, "l'agente raggiunge B e lo perquisisce")
	await aspetta(0.3)
	ok(Gioco.giocatore("B").bloccato and Gioco.giocatore("B").animazione == "perquisito", "B è fermo (%s)" % Gioco.giocatore("B").animazione)
	await aspetta(0.3)
	ok(Sim.persona_id(ag).get("posa", "") == "perquisisce", "l'agente perquisisce (posa %s)" % Sim.persona_id(ag).get("posa", ""))
	var finita := await aspetta_che(func() -> bool: return not perquisiti.is_empty(), Regole.PERQUISIZIONE_SECONDI + 2.0)
	ok(finita and perquisiti[0][0] == "B" and perquisiti[0][2] == ["lassativo"], "perquisito: sequestrati %s" % [perquisiti[0][2] if finita else "?"])
	ok(Gioco.inventario("B")["tasche"] == ["fermaporta"], "il lassativo non c'è più, il fermaporta sì: %s" % [Gioco.inventario("B")])
	await aspetta(0.4)
	ok(al_punto_di_partenza("B") and not Gioco.giocatore("B").bloccato, "B riaccompagnato in sala comune e libero")
	var pila: Array = Sim.descrivi(ag).get("pila", []).map(func(b: Dictionary) -> String: return b["nome"])
	ok(not ("richiamo" in pila) and not ("perquisizione" in pila), "l'agente non ha più ordini: %s" % [pila])
	var tornato := await aspetta_che(func() -> bool:
		var q := Sim.persona_id(ag)
		return Vector2(q["x"], q["y"]).distance_to(Vector2(7.5, 26.0)) < 1.0 and q["attivita"] == "sorveglia la cucina", 20.0)
	var qa := Sim.persona_id(ag)
	ok(tornato, "l'agente è tornato al suo posto (routine): %.1f, %.1f, «%s»" % [qa["x"], qa["y"], qa["attivita"]])
	ok(allarmi.size() == n, "nessun allarme")
	# scappare: l'agente va dove l'ha visto, non lo trova più e dà l'allarme
	richiami.clear()
	metti("D", "pt", 4.0, 26.0, 0)
	await aspetta_che(func() -> bool: return not richiami.is_empty(), 4.0)
	ok(not richiami.is_empty() and richiami[0][0] == "D", "richiamo per D")
	var g0: int = G.giorno()
	lontano("D")                                              # sparito: in sala comune, lontano dall'agente
	var t_sparito := t()
	var fuga := await aspetta_che(func() -> bool: return allarmi.size() > n, S.PERSO_SECONDI + 6.0)
	ok(fuga and allarmi[-1][1] == "D" and "scappato" in allarmi[-1][0], "D scappa: l'agente non lo trova più e dà l'allarme dopo %.1f s (%s)" % [t() - t_sparito, allarmi[-1][0] if fuga else "nessun allarme"])
	ok(not fuga or t() - t_sparito >= S.PERSO_SECONDI, "non prima di %.0f s dopo essere sparito" % S.PERSO_SECONDI)
	svuota_tasche()
	await aspetta_che(func() -> bool: return G.in_corso() and G.giorno() == g0 + 1, 6.0)
	ok(G.giorno() == g0 + 1 and G.in_corso(), "giorno %d" % G.giorno())


func prova_telecamera() -> void:
	print("\n5. telecamera del corridoio di servizio")
	var n := allarmi.size()
	solo([], true)
	metti("B", "s", 11.8, 25.0, 90)
	await aspetta(1.5)
	var vede: bool = S.chi_vede("B").any(func(o: Dictionary) -> bool: return o["tipo"] == "telecamera")
	ok(vede and S.indicatore("B")["livello"] == 0.0 and allarmi.size() == n, "B con la divisa: la telecamera lo vede e non succede niente")
	Gioco.giocatore("B").imposta_aspetto("M1_Giallo_Propri")
	richiami.clear()
	var r := await aspetta_che(func() -> bool: return not richiami.is_empty(), 3.0)
	ok(r and S.indicatore("B")["gravita"] == "richiamo", "B senza divisa: richiamo (%s)" % S.indicatore("B")["motivo"])
	S.annulla_richiamo("B")
	Gioco.giocatore("B").imposta_aspetto("M1_Giallo_Lavorante")
	lontano("B")
	metti("C", "s", 11.8, 25.0, 90)
	var g0: int = G.giorno()
	var a := await aspetta_che(func() -> bool: return allarmi.size() > n, 3.0)
	ok(a and allarmi[-1][1] == "C" and "telecamera" in allarmi[-1][0], "C visto dalla telecamera: allarme «%s»" % (allarmi[-1][0] if a else ""))
	await aspetta_che(func() -> bool: return G.in_corso() and G.giorno() == g0 + 1, 6.0)
	ok(G.giorno() == g0 + 1 and G.in_corso(), "giorno %d" % G.giorno())


func prova_buio() -> void:
	print("\n6. al buio")
	var n := allarmi.size()
	Rete.imposta_stato("buio", true)
	await aspetta(0.2)
	ok(get_tree().get_nodes_in_group("telecamere").all(func(c: Node) -> bool: return not c.accesa), "telecamere spente")
	metti("C", "s", 5.0, 17.0, 90)
	var ag: int = await agente("s", 5.0, 22.0, 270)
	solo([ag], true)
	await aspetta(2.5)
	ok(S.chi_vede("C").is_empty() and allarmi.size() == n, "a 5 m al buio non lo vede")
	metti("C", "s", 5.0, 20.5, 90)
	var vicino := await aspetta_che(func() -> bool: return not S.chi_vede("C").is_empty(), 1.0)
	ok(vicino, "a 1,5 m sì")
	lontano("C")
	metti("D", "s", 11.8, 25.0, 90)
	await aspetta(1.5)
	ok(S.chi_vede("D").is_empty() and allarmi.size() == n, "la telecamera spenta non vede D nel corridoio")
	lontano("D")
	Sim.togli_persona(ag)
	Rete.imposta_stato("buio", false)
	await aspetta(0.5)


func prova_perquisizioni() -> void:
	print("\n7. perquisizioni accese: la ronda ferma chi incrocia")
	var a8 := Sim.persona_da_codice("A8")
	solo([a8])
	S.perquisizioni_attive = true
	in_tasca("A", ["chiavi_tecnico"])
	perquisiti.clear()
	var fatto := false
	for tentativo in 6:
		var q := Sim.persona_id(a8)
		if q["piano"] != "pt" or not q["visibile"]:
			await aspetta(2.0)
			continue
		var d := deg_to_rad(q["dir"])
		var x: float = q["x"] + cos(d) * 2.0
		var y: float = q["y"] + sin(d) * 2.0
		if Gioco.zone.classe("A", "pt", x, y) != "permesso":
			await aspetta(1.0)
			continue
		metti("A", "pt", x, y, fposmod(q["dir"] + 180.0, 360.0))
		fatto = await aspetta_che(func() -> bool: return S.indicatore("A")["fase"] == "perquisizione", 1.5)
		if fatto:
			break
		lontano("A")
		await aspetta(1.0)
	ok(fatto, "A8 (di ronda) ferma A al suo posto e lo perquisisce")
	if fatto:
		var dove := Gioco.giocatore("A").pianta()
		await aspetta_che(func() -> bool: return not perquisiti.is_empty(), Regole.PERQUISIZIONE_SECONDI + 2.0)
		ok(not perquisiti.is_empty() and perquisiti[0][2] == ["chiavi_tecnico"], "sequestrate le chiavi: %s" % [perquisiti])
		await aspetta(0.3)
		ok(Gioco.giocatore("A").pianta().distance_to(dove) < 0.5 and not Gioco.giocatore("A").bloccato, "A resta dov'è (non lo riaccompagnano) ed è libero")
		var n := perquisiti.size()
		await aspetta(2.0)
		ok(perquisiti.size() == n, "subito dopo non lo riperquisiscono")
	S.perquisizioni_attive = false
	lontano("A")
	svuota_tasche()


func prova_memoria() -> void:
	print("\n8. tre giornate di fila")
	S.filtro_osservatori = Callable()
	var oggetti: Array[int] = []
	var memoria: Array[float] = []
	for k in 3:
		var g: int = G.giorno()
		G.chiudi_giornata("Prova: giornata chiusa a mano.")
		await aspetta_che(func() -> bool: return G.in_corso() and G.giorno() == g + 1, 8.0)
		await aspetta(1.0)
		oggetti.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		memoria.append(Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6)
		print("   giorno %d: oggetti %d, memoria %.1f MB" % [G.giorno(), oggetti[-1], memoria[-1]])
	ok(oggetti[2] - oggetti[1] < 150 and memoria[2] - memoria[1] < 3.0, "la memoria non cresce di giorno in giorno (%+d oggetti, %+.1f MB)" % [oggetti[2] - oggetti[1], memoria[2] - memoria[1]])
	print("   costo dello sguardo: %.3f ms a controllo (%d osservatori)" % [S.costo_ms(), S.osservatori().size()])
	ok(S.costo_ms() < 4.0, "lo sguardo costa poco (%.2f ms ogni %.1f s)" % [S.costo_ms(), S.INTERVALLO])


func prova_sera() -> void:
	print("\n9. le 21:00")
	var g: int = G.giorno()
	Sim.avvia(Rete.seme if Rete.seme != 0 else 1, {"ora": "20:59"})
	Sim.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	var finita := await aspetta_che(func() -> bool: return G.fase() == G.FASE_FINE, 6.0)
	ok(finita and G.esito().get("tipo", "") == "fine" and G.esito().get("ora", "") == "21:00", "alle 21:00 la giornata finisce: %s" % [G.esito()])
	await aspetta(0.6)
	ok(partita.get_node("SchermateRegole").mostrata() == G.FASE_FINE, "schermata «La giornata è finita»")
	await aspetta_che(func() -> bool: return G.in_corso(), 6.0)
	ok(G.giorno() == g + 1 and Sim.ora() == Regole.ORA_INIZIO, "giorno %d, ore %s" % [G.giorno(), Sim.ora()])


func prova_vittoria() -> void:
	print("\n10. vittoria")
	for i in 4:
		metti(Gioco.PERSONAGGI[i], "pt", 48.5 + i * 0.8, 47.5, 90)
	var v := await aspetta_che(func() -> bool: return G.fase() == G.FASE_VITTORIA, 3.0)
	ok(v and vittorie == 1, "tutti e quattro in strada: vittoria (fuori: %s)" % [G.fuori()])
	await aspetta(0.6)
	ok(partita.get_node("SchermateRegole").mostrata() == G.FASE_VITTORIA, "schermata di vittoria")
	ok(G.esito().get("giorno", 0) == G.giorno(), "con il giorno e l'ora: %s" % [G.esito()])
