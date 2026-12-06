extends Node
## I fallimenti della via 1 («che cosa può andare storto» nella tabella di REGOLE.md), uno dopo l'altro nella stessa
## partita: quasi ogni prova finisce con un allarme, la giornata ricomincia e si controlla che tutto sia tornato com'era
## la mattina (resta solo il taccuino). Partita vera, tasti simulati e persone della simulazione vere, come in
## prova_via1; qualche volta la prova sposta una persona della simulazione con la regia per mettere in scena il
## fallimento (un agente che arriva alle docce o in fondo al corridoio): è detto nel punto in cui lo fa.
## Uso: strumenti/prova.sh res://test/via1/prova_fallimenti.tscn [-- --solo <nome>[,<nome>…]]
## Nomi: capo, scivolo, tecnico_vede, borsa, pugno, medico, generatore, telecamera, botola, ristoro, pranzo.

const Attrezzi := preload("res://test/via1/attrezzi.gd")
const PROVE := ["capo", "scivolo", "tecnico_vede", "borsa", "pugno", "medico", "generatore", "telecamera", "botola", "ristoro", "pranzo"]

var att: Node
var via: Node
var richiami: Array = []
var perquisiti: Array = []


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	add_child(att)
	att.prefisso_foto = "via1_fallimento"
	att.interrompi_con_allarme = false
	await att.apri()
	via = Gioco.via1
	Gioco.richiamo.connect(func(p: String, _a: int, motivo: String) -> void: richiami.append([p, motivo]))
	Gioco.perquisito.connect(func(p: String, _a: int, seq: Array) -> void: perquisiti.append([p, seq]))
	var args := OS.get_cmdline_user_args()
	var elenco := PROVE
	if "--solo" in args:
		elenco = Array(args[args.find("--solo") + 1].split(","))
	for nome in elenco:
		print("\n========== %s (giorno %d, %s) ==========" % [nome, Gioco.giornata.giorno(), Sim.ora()])
		await call("_" + nome)
		if Gioco.giornata.in_corso():
			Gioco.giornata.chiudi_giornata("Fine della prova «%s»" % nome)
		await _giorno_nuovo()
	get_tree().quit(att.chiudi())


## Aspetta il giorno nuovo e controlla che la mattina sia com'era (tranne il taccuino).
func _giorno_nuovo() -> void:
	var g0: int = Gioco.giornata.giorno()
	att.veloce(1.0)
	await att.finche(func() -> bool: return Gioco.giornata.giorno() > g0 and Gioco.giornata.in_corso(), 20.0)
	await att.reale(0.5)
	var o: Node = Gioco.oggetti
	var giusto: bool = o.posto("piede_di_porco").get("in", "") == "officina_pannello" and o.posto("fermaporta").get("porta", "") == "pt:33" \
		and o.contenuto("ristoro_frigo").size() == 4 and o.posto("lassativo").get("in", "") == "infermeria_carrello_farmaci" \
		and o.posto("borsa_tecnico").get("a") == "nessuno" and "chiavi_tecnico" in o.contenuto("borsa_tecnico")
	att.ok(giusto, "giorno %d: gli oggetti sono tornati al loro posto" % Gioco.giornata.giorno())
	var chiavi := Rete.stato.keys().filter(func(k: String) -> bool: return k.begins_with("via1/"))
	att.ok(chiavi.is_empty(), "nessuna chiave via1/… nello stato (%s)" % [chiavi])
	att.ok(not bool(Rete.leggi_stato("buio", false)) and not Gioco.porte.aperta("s:7") and not Gioco.porte.sbloccata("s:botola"),
		"luce accesa, porta del generatore chiusa, botola bloccata")
	att.ok(not bool(att.persona("T1").get("visibile", true)), "il tecnico non è ancora arrivato (il suo orario comincia alle 06:55)")
	for p in Gioco.PERSONAGGI:
		if not Gioco.movimenti.movimento(p).is_empty() or att.g(p).piano() != "pt":
			att.ok(false, "%s non è libero in sala comune" % p)
	att.ok(not Gioco.sguardo.perquisizioni_attive, "niente perquisizioni")
	richiami.clear()
	perquisiti.clear()


func _esito_contiene(testo: String) -> bool:
	return testo in String(Gioco.giornata.esito().get("motivo", ""))


func _allarme(testo: String, secondi: float = 60.0) -> bool:
	var ok: bool = await att.finche(func() -> bool: return not Gioco.giornata.in_corso(), secondi)
	print("        esito: ", Gioco.giornata.esito())
	return att.ok(ok and Gioco.giornata.esito().get("tipo") == "allarme" and _esito_contiene(testo),
		"allarme: «%s» (%s)" % [testo, Gioco.giornata.esito().get("motivo", "nessun allarme")])


func _davanti_a(codice: String, metri: float) -> Vector3:
	var pe: Dictionary = att.persona(codice)
	var d := deg_to_rad(float(pe["dir"]))
	var q := Vector2(float(pe["x"]), float(pe["y"])) + Vector2(cos(d), sin(d)) * metri
	return Vector3(q.x, q.y, rad_to_deg(d) + 180.0)


# =====================================================================================================================

## Passo 1: il capo d'arte vede C staccare il piede di porco dal pannello → richiamo: un agente arriva, perquisisce C e
## gli sequestra la leva. (In officina, a C che ci lavora, averla in mano va bene: è il gesto di staccarla che si vede.) Alle
## 12:00 il controllo degli attrezzi: perquisizioni. (Regia della prova: il capo d'arte si gira a guardare il pannello.)
func _capo() -> void:
	att.ok(await att.fino_alle("08:25", 10.0), "si aspetta il capo d'arte (08:15)")
	await att.fino_alle("09:30", 6.0, func() -> bool: return att.persona("K1").get("visibile", false) and att.stanza("C") != "" and String(Mondo.stanza("pt", att.dove("K1").x, att.dove("K1").y).get("id", "")) == "officina" and int(att.persona("K1").get("andatura", 1)) == 0)
	await att.controlla("C")
	await att.metti("C", "pt", 25.4, 42.95, 90.0)
	var k1 := Sim.persona_da_codice("K1")
	Sim.ordina(k1, [{"vai": "officina.capo"}, {"guarda": [25.4, 42.95]}, {"posa": "guarda", "secondi": 30}], 6, "prova")
	var lo_vede := func() -> bool: return Gioco.sguardo.chi_vede("C").any(func(o: Dictionary) -> bool: return int(o["id"]) == k1) \
		and att.dove("K1").distance_to(Vector2(23.5, 42.1)) < 0.8 and int(att.persona("K1").get("andatura", 1)) == 0
	att.ok(await att.finche(lo_vede, 20.0), "il capo d'arte, fermo nella gabbia, guarda C davanti al pannello (da %.1f, %.1f)" % [att.dove("K1").x, att.dove("K1").y])
	att.ok(richiami.is_empty(), "a mani vuote, C davanti al pannello non è un'infrazione")
	att.ok(await att.usa("cont:officina_pannello", "Prendi"), "C stacca il piede di porco")
	att.ok(await att.finche(func() -> bool: return richiami.any(func(r: Array) -> bool: return r[0] == "C"), 4.0),
		"il capo d'arte vede C staccarlo: richiamo (%s)" % [richiami])
	att.ok(await att.finche(func() -> bool: return not perquisiti.is_empty(), 60.0), "un agente arriva e perquisisce C (%s)" % [perquisiti])
	att.ok(perquisiti.any(func(r: Array) -> bool: return r[0] == "C" and "piede_di_porco" in r[1]) and Gioco.oggetti.chi_ha("piede_di_porco") == "",
		"gli sequestra la leva (la leva è %s)" % [Gioco.oggetti.posto("piede_di_porco")])
	await att.reale(0.5)
	att.ok(att.stanza("C") == "sala_comune", "C è riaccompagnato in sala comune (%s)" % att.stanza("C"))
	att.ok(await att.fino_alle("12:01", 10.0), "si aspetta il controllo delle 12:00")
	att.ok(Gioco.sguardo.perquisizioni_attive and bool(via.stato("controllo", false)), "manca la leva: perquisizioni attive")
	att.ok(Gioco.giornata.in_corso(), "(nessun allarme)")


## Passo 3: il ferro nello scivolo senza lenzuola fa rumore, l'agente dell'isolamento corre al carrello e si porta via
## tutto; una persona che ci cade senza lenzuola e ci resta viene trovata → allarme.
func _scivolo() -> void:
	var o: Node = Gioco.oggetti
	await att.controlla("D")
	await att.metti("D", "pt", 12.25, 14.2, 0.0)
	att.ok(await att.usa("porta:pt:33", "Prendi il fermaporta"), "D prende il fermaporta")
	# (qui c'era un Q che, a tasche vuote, non faceva niente; adesso metterebbe il fermaporta in tasca: tolto)
	await att.metti("D", "pt", 8.35, 11.3, 0.0)
	att.ok(o.contenuto("scivolo_carrello_arrivo").is_empty(), "il carrello sotto lo scivolo è vuoto")
	att.ok(await att.usa("cont:scivolo_pt", "Butta"), "D butta il fermaporta nello scivolo, senza lenzuola")
	att.ok(await att.finche(func() -> bool: return T_contiene(att.messaggi(), "CLANG"), 4.0), "rumore: «CLANG!»")
	var a5 := Sim.persona_da_codice("A5")
	att.ok(await att.finche(func() -> bool: return via.call("_in_ordine", a5, via.ET_ISOLAMENTO), 3.0), "l'agente dell'isolamento corre a vedere")
	att.ok(await att.finche(func() -> bool: return o.posto("fermaporta").get("a") == "nessuno", 60.0), "e si porta via il fermaporta")
	await att.finche(func() -> bool: return not via.call("_in_ordine", a5, via.ET_ISOLAMENTO), 60.0)
	await att.controlla("C")
	await att.metti("C", "pt", 8.35, 11.3, 0.0)
	att.ok(await att.usa("via1:scivolo", "Buttati"), "C si butta nello scivolo, senza lenzuola sotto")
	await _allarme("nascosto nel carrello sotto lo scivolo")


## Passo 6: il tecnico vede B in centrale termica → allarme.
func _tecnico_vede() -> void:
	await _chiama_tecnico()
	await att.fino_alle("09:00", 6.0, func() -> bool: return String(via.stato("tecnico", "")) == "caldaie" and int(att.persona("T1").get("andatura", 1)) == 0)
	var q: Vector3 = _davanti_a("T1", 1.4)
	await att.controlla("B")
	await att.metti("B", "s", q.x, q.y, q.z)
	await _allarme("B è in un luogo vietato")


## Passo 8: il tecnico riprende la borsa senza le chiavi → allarme.
func _borsa() -> void:
	await _chiama_tecnico()
	await att.fino_alle("09:00", 6.0, func() -> bool: return String(via.stato("tecnico", "")) == "contatori" and _tecnico_in("contatori"))
	await att.controlla("B")
	await att.metti("B", "s", 9.3, 3.0, 270.0)
	att.ok(await att.usa("cont:borsa_tecnico", "Prendi"), "B prende le chiavi")
	await att.metti("B", "s", 9.0, 15.0, 90.0)
	att.veloce(4.0)
	await _allarme("mancano le chiavi", 200.0)


func _chiama_tecnico() -> void:
	await att.controlla("A")
	await att.metti("A", "s", 11.8, 1.35, 270.0)
	att.ok(await att.usa("via1:saracinesca", "Chiudi"), "A chiude la saracinesca")
	await att.metti("A", "s", 9.0, 15.0, 90.0)
	await att.metti("B", "s", 9.0, 16.0, 90.0)
	att.ok(await att.fino_alle("08:00", 6.0, func() -> bool: return via.fatto(5)), "chiamano il tecnico")


func _tecnico_in(stanza: String) -> bool:
	var pe: Dictionary = att.persona("T1")
	return pe.get("visibile", false) and pe.get("piano") == "s" and String(Mondo.stanza("s", float(pe["x"]), float(pe["y"])).get("id", "")) == stanza


## Passo 9: il pugno visto da un agente → allarme. (Regia della prova: un agente va alle docce e guarda.)
func _pugno() -> void:
	var ag := Sim.persona_da_codice("A8")
	Sim.ordina(ag, [{"vai": ["pt", 6.0, 4.4]}, {"guarda": [4.0, 4.2]}, {"posa": "guarda", "secondi": 120}], 6, "prova")
	att.ok(await att.fino_alle("08:00", 4.0, func() -> bool: return att.dove("A8").distance_to(Vector2(6.0, 4.4)) < 0.6), "un agente è alle docce")
	await att.controlla("C")
	await att.metti("D", "pt", 4.4, 4.1, 180.0)
	await att.metti("C", "pt", 3.3, 4.1, 0.0)
	att.ok(await att.usa("via1:pugno:D", "Stendi"), "C stende D davanti all'agente")
	await _allarme("Hai colpito un detenuto")


## Passo 10: il medico vede D in piedi in infermeria → richiamo. Poi passo 17: la botola della portineria con il
## portiere al suo posto → allarme.
func _medico() -> void:
	await att.controlla("C")
	await att.metti("D", "pt", 4.4, 4.1, 180.0)
	await att.metti("C", "pt", 3.3, 4.1, 0.0)
	att.ok(await att.usa("via1:pugno:D", "Stendi"), "C stende D alle docce")
	await att.metti("C", "pt", 9.5, 7.0, 0.0)
	await att.reale(2.0)
	att.ok(await att.parla_finche_scelta("C", Rect2(10.6, 3.8, 32.0, 8.4)), "C parla con un agente")
	await att.rispondi(1)
	att.ok(await att.fino_alle("10:00", 4.0, func() -> bool: return via.ferito_fase() == "lettino"), "D è portato in infermeria")
	await att.controlla("D")
	att.ok(await att.fino_alle("10:30", 2.0, func() -> bool: return att.dove("M1").distance_to(Vector2(45.3, 13.4)) < 1.0), "il medico è al lettino")
	Gioco.oggetti.sposta("lassativo", {"a": "tasca", "chi": "D"})          # come se l'avesse già preso
	att.ok(await att.usa("via1:se:D", "Alzati"), "D si alza davanti al medico, con il lassativo in tasca")
	att.ok(await att.finche(func() -> bool: return richiami.any(func(r: Array) -> bool: return r[0] == "D"), 6.0), "il medico lo vede in piedi: richiamo (%s)" % [richiami])
	att.ok(await att.finche(func() -> bool: return via.ferito_fase() == "cacciato", 3.0), "il medico lo rimanda in sezione (%s)" % via.ferito_fase())
	att.ok(Gioco.oggetti.posto("lassativo").get("a") == "nessuno" and att.stanza("D") == "sala_comune", "senza lassativo, in sala comune (%s)" % att.stanza("D"))
	# la botola della portineria, con il portiere al suo posto
	var scala: Dictionary = {}
	for s in Gioco.movimenti.scale():
		if s["id"] == "botola_portineria":
			scala = s
	var basso: Vector3 = scala["basso"]
	await att.controlla("C")
	await att.metti("C", "s", basso.x - 0.6, basso.z, 0.0, basso.y + 0.02)
	att.ok(await att.usa("scala:botola_portineria:basso", "Sali", 2.0), "C sale la scala sotto la portineria")
	# fin dove le mani (Giocatore.MANI: dipende dalla statura delle persone) arrivano alla botola chiusa
	await att.pioli("C", true, 15.0, func() -> bool: return att.g("C").global_position.y + Giocatore.MANI > -1.2)
	att.ok(not via.in_portineria().is_empty(), "in portineria c'è %s" % via.in_portineria().get("nome", "nessuno"))
	att.ok(await att.usa("porta:pt:botola", "Apri", 3.0), "C apre la botola della portineria")
	await _allarme("La botola della portineria si alza sotto gli occhi di")


## Passi 15–16: valvola e quadro nell'ordine sbagliato (niente buio); poi nell'ordine giusto, e il tecnico che arriva
## al generatore riaccende e dà l'allarme. (Preparazione: il fermaporta sotto la porta del generatore.)
func _generatore() -> void:
	Gioco.oggetti.sposta("fermaporta", {"a": "porta", "porta": "s:7"})
	await att.controlla("A")
	await att.metti("B", "s", 4.15, 41.6, 180.0)
	await att.metti("A", "s", 1.35, 35.9, 180.0)
	att.ok(await att.usa("via1:quadro", "Sposta"), "A sposta il quadro sul generatore (prima della valvola)")
	att.ok(not bool(Rete.leggi_stato("buio", false)) and bool(via.stato("generatore", false)), "il generatore parte: niente buio")
	att.ok(await att.usa("via1:quadro", "Rimetti"), "A rimette il quadro sulla rete")
	att.ok(not bool(via.stato("generatore", false)), "il generatore si ferma")
	await att.controlla("B")
	att.ok(await att.usa("via1:valvola", "Chiudi"), "B chiude la valvola")
	await att.controlla("A")
	att.ok(await att.usa("via1:quadro", "Sposta"), "A sposta il quadro sul generatore")
	att.ok(bool(Rete.leggi_stato("buio", false)) and via.fatto(15), "buio")
	await att.metti("A", "s", 9.0, 15.0, 90.0)
	await att.metti("B", "s", 9.0, 16.0, 90.0)
	att.ok(await att.fino_alle("09:00", 4.0, func() -> bool: return String(via.stato("tecnico", "")) == "generatore"), "il tecnico scende")
	await _allarme("Il tecnico ha rimesso in moto il generatore", 200.0)
	att.ok(not bool(Rete.leggi_stato("buio", false)), "la luce è tornata")


## Passo 14: C nel corridoio di servizio, visto dalla telecamera → allarme.
func _telecamera() -> void:
	await att.controlla("C")
	await att.metti("C", "s", 11.8, 26.0, 90.0)
	await _allarme("C è in un luogo vietato")


## Passo 13: visti accanto alla botola forzata → allarme. (Regia della prova: l'agente dell'isolamento fa un giro
## fino in fondo al corridoio dopo che la botola è stata forzata.)
func _botola() -> void:
	Gioco.oggetti.sposta("piede_di_porco", {"a": "mano", "chi": "A"})
	await att.controlla("A")
	await att.metti("A", "s", 11.75, 34.05, 90.0)
	att.ok(await att.usa("via1:botola", "Fai leva"), "A fa leva: il chiusino stride")
	await att.cammina("A", [[10.2, 34.7], [9.2, 34.8]])
	var a5 := Sim.persona_da_codice("A5")
	att.ok(await att.fino_alle("08:00", 4.0, func() -> bool: return att.dove("A5").x < 13.0 and att.persona("A5").get("piano") == "s"), "l'agente esce a vedere")
	await att.fino_alle("08:30", 4.0, func() -> bool: return not via.call("_in_ordine", a5, via.ET_ISOLAMENTO))
	await att.cammina("A", [[10.4, 34.4], [11.75, 34.05]])
	await att.guarda("A", 11.75, 35.0)
	att.ok(await att.usa("via1:botola", "Fai leva"), "A fa leva di nuovo: il chiusino cede")
	att.ok(String(via.stato("botola", "")) == "forzata", "botola forzata")
	await att.premi("lascia")
	Sim.ordina(a5, [{"vai": ["s", 11.9, 31.5]}, {"guarda": 90}, {"posa": "guarda", "secondi": 30}], 6, "prova")
	await _allarme("accanto alla botola forzata", 120.0)


## Passo 12: D visto nella sala ristoro → allarme (un agente in pausa, dalle 09:15 alle 09:35 la pattuglia del blocco celle).
func _ristoro() -> void:
	var in_pausa := func() -> bool:
		var pe: Dictionary = att.persona("A8")
		return pe.get("piano") == "p1" and String(Mondo.stanza("p1", float(pe["x"]), float(pe["y"])).get("id", "")) == "ristoro" and int(pe.get("andatura", 1)) == 0
	# La pausa (09:15–09:35) l'agente la passa al cucinotto o ai bagni del personale, a sorte: se oggi va ai bagni
	# lo si manda in sala ristoro con la regia. Quello che si prova è che cosa succede quando lì c'è un agente.
	if not await att.fino_alle("09:36", 6.0, in_pausa):
		att.nota("oggi l'agente passa la pausa altrove (%s): lo si manda in sala ristoro" % att.persona("A8").get("attivita", ""))
		Sim.ordina(Sim.persona_da_codice("A8"), [{"vai": ["p1", 50.5, 24.85], "desc": "va in sala ristoro"}, {"posa": "fermo"}, {"aspetta": 900}], 5, "prova")
	att.ok(await att.fino_alle("10:30", 6.0, in_pausa), "un agente è fermo nella sala ristoro (A8: %s)" % att.persona("A8").get("attivita", ""))
	# D entra nella sala ristoro dove l'agente lo vede (un punto libero della stanza nel suo sguardo)
	var a8 := Sim.persona_da_codice("A8")
	var dove := Vector2.INF
	for o in Gioco.sguardo.osservatori():
		if int(o["id"]) != a8:
			continue
		var migliore := INF
		for i in range(0, 40):
			for j in range(0, 40):
				var q := Vector2(43.8 + i * 0.25, 24.0 + j * 0.25)
				var d := q.distance_to(Vector2(float(o["x"]), float(o["y"])))
				if d > 0.7 and d < migliore and Gioco.sguardo.vede(o, "p1", q.x, q.y) and Mondo.stanza("p1", q.x, q.y).get("id", "") == "ristoro":
					migliore = d
					dove = q
	if not att.ok(dove != Vector2.INF, "c'è un punto della sala ristoro che l'agente vede (%s)" % [dove]):
		return
	await att.controlla("D")
	await att.metti("D", "p1", dove.x, dove.y, 0.0)
	await _allarme("D è in un luogo vietato")


## Passo 12: la dose nel pranzo sbagliato → alle 14:30 sta male un altro e la giornata si chiude.
func _pranzo() -> void:
	Gioco.oggetti.sposta("lassativo", {"a": "tasca", "chi": "D"})
	await att.controlla("D")
	await att.metti("D", "p1", 53.1, 25.05, 270.0)
	att.ok(await att.usa("via1:frigo", "Apri"), "D apre il frigorifero")
	att.ok(await att.usa("via1:frigo", "Metti la dose"), "D mette la dose…")
	await att.rispondi(maxi((Gioco.interfaccia.contenuto()["scelta"].get("opzioni", []) as Array).find(Gioco.oggetti.nome("pranzo_ragu")), 0))
	att.ok(String(via.stato("dose", "")) == "pranzo_ragu", "…nella pasta al ragù")
	await att.usa("via1:frigo", "Chiudi")
	await att.metti("D", "pt", 30.0, 6.0, 0.0)
	att.ok(await att.fino_alle("14:31", 12.0), "si aspettano le 14:30")
	att.ok(T_contiene(att.messaggi(), "un agente sta male"), "un agente sta male (%s)" % [att.messaggi()])
	att.ok(not via.in_portineria().is_empty(), "il portiere è al suo posto")
	att.ok(await att.finche(func() -> bool: return not Gioco.giornata.in_corso(), 10.0), "la giornata si chiude")
	att.ok(_esito_contiene("un agente sta male"), "esito: %s" % Gioco.giornata.esito())


static func T_contiene(lista: Array, testo: String) -> bool:
	for x in lista:
		if testo.to_lower() in String(x).to_lower():
			return true
	return false
