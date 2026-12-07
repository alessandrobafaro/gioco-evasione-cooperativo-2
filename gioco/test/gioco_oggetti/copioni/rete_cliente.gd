extends RefCounted
## Copione di Bruno: client, personaggio B, con i tasti veri. Legge la lavagna dal vetro del box (il riquadro si apre
## qui), va addosso alla pila dei vassoi a passo (cade: qui si vede per terra e arriva il messaggio), accende la radio
## della sala comune (spia e musica); poi non vede la lavagna letta da Carla, e vede la pila rimessa su e la radio
## spenta dal server.

const C := preload("res://test/gioco_oggetti/copioni/rete_comune.gd")
const TastiVista := preload("res://test/isometrica/tasti_vista.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	rete.entra("127.0.0.1:%d" % int(a.porta), "Bruno")
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "Bruno è entrato")
	rete.chiedi_personaggio("B")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == "B", 10.0, "Bruno ha B")
	await a.barriera("scelti", 2)
	await a.aspetta(func() -> bool: return a.in_partita(), 30.0, "la partita si carica anche qui")
	await a.barriera("in_partita", 2)
	if Gioco.via1:
		Gioco.via1.queue_free()
	await a.barriera("pronti", 2)

	# --- la lavagna -----------------------------------------------------------------------------------------------------
	# appena caricata la partita il server può essere indietro di qualche secondo: se non si apre, si riprova
	for i in 3:
		a.controlla(await C.leggi_lavagna(a, "B"), "B davanti al vetro del box: tiene premuto E «Leggi la lavagna»")
		var fino := Time.get_ticks_msec() + 4000
		while C.lavagna_aperta() == "" and Time.get_ticks_msec() < fino:
			await a.pausa(0.1)
		if C.lavagna_aperta() != "":
			break
		a.nota("la lavagna non si è aperta: riprovo")
	var testo := C.lavagna_aperta()
	a.controlla("Prossimi passaggi:" in testo and "Ag. Moretti" in testo, "qui (B) si apre la lavagna con le ronde")
	a.nota("la lavagna:\n" + testo)
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return C.lavagna_aperta() == "", 3.0, "E la chiude")
	await a.barriera("letta", 2)

	# --- la pila dei vassoi ---------------------------------------------------------------------------------------------
	await a.metti("B", "pt", C.DAVANTI_PILA.x, C.DAVANTI_PILA.y, 270.0)
	await a.pausa(0.5)
	# (i tasti di movimento verso dove è girato: sono rispetto allo schermo)
	var gb: Giocatore = a.giocatore("B")
	TastiVista.premi_verso(gb, gb.rotation.y)
	await a.pausa(2.0)
	TastiVista.lascia()
	await a.aspetta(func() -> bool: return C.pila_giu(), 10.0, "B va addosso alla pila a passo: qui è per terra")
	await a.aspetta(func() -> bool: return a.messaggio_arrivato("pila dei vassoi"), 5.0, "e arriva il messaggio «Hai urtato la pila dei vassoi…»")
	await a.barriera("caduta", 2)

	# --- la radio -------------------------------------------------------------------------------------------------------
	await a.metti("B", "pt", C.DAVANTI_RADIO.x, C.DAVANTI_RADIO.y, 270.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "distrazioni:" + C.RADIO, 5.0, "la radio è a tiro")
	await a.pausa(0.5)
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return C.radio_accesa(), 5.0, "E: la radio si accende, qui la spia e la musica")
	await a.barriera("radio", 2)
	await a.metti("B", "pt", 30.0, 7.0, 0.0)

	# --- Carla ----------------------------------------------------------------------------------------------------------
	await a.barriera("visto_tardi", 3, 120.0)
	await a.barriera("letta_tardi", 3, 60.0)
	a.controlla(C.lavagna_aperta() == "", "qui (B) non si apre la lavagna letta da Carla")
	await a.aspetta(func() -> bool: return C.pila_su() and C.radio_spenta(), 15.0, "la pila di nuovo in piedi e la radio spenta, anche qui")
	await a.barriera("rimessa", 3, 60.0)
	await a.barriera("fine", 3)
