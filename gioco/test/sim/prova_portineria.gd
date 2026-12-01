extends SceneTree
## Prova della portineria vuota (via 1, passo 17; REGOLE.md, «Precisazioni della via 1»): fra le 14:30 e le 15:00
## nessuno del personale passa dalla portineria (né dall'atrio, dove si esce), con più semi e più giorni.
## Solo la simulazione, senza grafica: la giornata del gioco (variante, ostacoli degli arredi, un minuto = 3 s) dalle
## 06:50, con i cambi di orario che fa la via (Via1: la pattuglia del sotterraneo alla baia; dalle 14:15 alle 15:00 i
## passaggi della portineria chiusi al personale; il lassativo: il portiere in bagno dalle 14:30 alle 15:00). Ogni giorno
## la simulazione riparte da capo con lo stesso seme (Giornata): un giorno è diverso dall'altro solo per quello che fanno
## i giocatori. Per questo, con il primo seme, si rifà la giornata trattenendo per cinque minuti, alle 14:19, le due
## ronde che passavano di lì (A13 che torna dalla pausa, A11 che lascia il posto del portiere), come farebbe chi ci
## parla o chi si fa richiamare: arrivano a ridosso delle 14:30, e non devono passare lo stesso.
## Controlla anche che il portiere vada in bagno e torni al suo posto dopo le 15:00 (che non resti chiuso fuori).
## Uso: strumenti/prova.sh res://test/sim/prova_portineria.gd [-- --semi 1,2,3] [--senza-chiusura]
## (con --senza-chiusura i passaggi restano aperti, com'era prima: la prova deve fallire)

const SEMI := [1, 2, 3, 4, 5, 6]
const PORTINERIA := Rect2(46.0, 34.0, 3.4, 4.6)
const ATRIO := Rect2(46.0, 38.6, 8.0, 5.4)

var errori: Array[String] = []
var S: Node
var senza_chiusura := "--senza-chiusura" in OS.get_cmdline_user_args()


func ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  NO    ") + msg)
	if not cond:
		errori.append(msg)


func _initialize() -> void:
	await process_frame
	S = root.get_node("Sim")
	S.usa_thread = false
	var V: GDScript = load("res://src/gioco/via1/via1.gd")
	var cost := V.get_script_constant_map()
	var semi: Array = SEMI
	var args := OS.get_cmdline_user_args()
	if "--semi" in args:
		semi = Array(args[args.find("--semi") + 1].split(",")).map(func(x: String) -> int: return int(x))
	var corse: Array = []           # [seme, trattenute]
	for seme in semi:
		corse.append([seme, false])
	corse.append([semi[0], true])
	for c in corse:
		_giornata(V, cost, int(c[0]), bool(c[1]))
	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	S.ferma()
	quit(0 if errori.is_empty() else 1)


static func _hhmm(s: String) -> float:
	var p := s.split(":")
	return float(int(p[0]) * 60 + int(p[1]))


func _minuto() -> float:
	return fmod(S.minuto(), 1440.0)


func _giornata(V: GDScript, cost: Dictionary, seme: int, trattenute: bool) -> void:
	var giorno := "con le ronde trattenute" if trattenute else "giornata normale"
	var t0 := Time.get_ticks_msec()
	S.avvia(seme, {"ora": "06:50"})
	S.attiva = false
	S.secondi_per_minuto = 3.0              # Regole.SECONDI_PER_MINUTO, come la Giornata
	S.imposta_orario(S.persona_da_codice("A12"), cost["ORARIO_PATTUGLIA_SOTTERRANEO"])
	var portiere: int = S.persona_da_codice("A4")
	S.aggiungi_orario(portiere, {"da": "14:30", "a": "15:00", "compito": {"tipo": "posto", "luogo": "atrio.bagno", "anim": "fermo",
		"fai": "è chiuso in bagno", "reagisce": false}})
	var chiudi := _hhmm(cost["ORA_PASSAGGI_CHIUSI"])
	var apri := _hhmm(cost["ORA_PASSAGGI_APERTI"])
	while _minuto() < chiudi:
		S.avanza_subito(3.0)
	if not senza_chiusura:
		V.call("chiudi_passaggi_portineria", S, true)
	if trattenute:
		while _minuto() < 14 * 60 + 19:
			S.avanza_subito(1.0)
		for codice in ["A13", "A11"]:
			S.ordina(S.persona_da_codice(codice), [{"posa": "fermo", "desc": "trattenuto"}, {"aspetta": 15.0}], 6, "prova")
	var passati := {}               # "codice stanza" → prima ora in cui c'era
	var in_bagno := false
	var riaperti := false
	while _minuto() < 15 * 60 + 12:
		S.avanza_subito(0.3)
		var m := _minuto()
		if not riaperti and m >= apri and not senza_chiusura:
			V.call("chiudi_passaggi_portineria", S, false)
			riaperti = true
		if m < 14 * 60 + 30 or m >= 15 * 60:
			continue
		for pe in S.persone:
			if pe.get("tipo") not in ["agente", "civile"] or not pe.get("visibile", false) or pe.get("piano") != "pt":
				continue
			var q := Vector2(float(pe["x"]), float(pe["y"]))
			var codice: String = pe.get("codice", "")
			if codice == "A4":
				# il portiere esce dalla portineria e va nel bagno dell'atrio
				if m >= 14 * 60 + 33 and String(pe.get("attivita", "")) == "è chiuso in bagno":
					in_bagno = true
				continue
			for st in [["portineria", PORTINERIA], ["atrio", ATRIO]]:
				if (st[1] as Rect2).has_point(q) and not passati.has(codice + " " + st[0]):
					passati[codice + " " + st[0]] = "%s (%.1f, %.1f, %s)" % [S.ora(), q.x, q.y, pe.get("attivita", "")]
	var pe4: Dictionary = S.persona_id(portiere)
	var al_posto: bool = PORTINERIA.has_point(Vector2(float(pe4["x"]), float(pe4["y"]))) and pe4.get("piano") == "pt"
	print("seme %d, %s (%.1f s): %s" % [seme, giorno, (Time.get_ticks_msec() - t0) / 1000.0, passati if not passati.is_empty() else "nessuno in portineria e nell'atrio"])
	ok(passati.is_empty(), "seme %d, %s: fra le 14:30 e le 15:00 nessuno del personale passa dalla portineria o dall'atrio (%s)" % [seme, giorno, passati])
	ok(in_bagno, "seme %d, %s: il portiere è chiuso nel bagno dell'atrio" % [seme, giorno])
	ok(al_posto, "seme %d, %s: alle %s il portiere è tornato in portineria (%s)" % [seme, giorno, S.ora(), pe4.get("attivita", "")])
