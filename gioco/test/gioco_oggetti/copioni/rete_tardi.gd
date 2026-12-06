extends RefCounted
## Copione di Carla: entra a partita iniziata (quando il server ha scritto `pronto_tardi`) e trova la pila dei vassoi
## per terra e la radio accesa con la spia e la musica, senza la lavagna di Bruno aperta; legge la lavagna anche lei
## (il riquadro si apre qui); poi vede la pila rimessa su e la radio spenta.

const C := preload("res://test/gioco_oggetti/copioni/rete_comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	await a.aspetta(func() -> bool: return a.esiste("pronto_tardi"), 200.0, "gli altri hanno preparato la partita")
	rete.entra("127.0.0.1:%d" % int(a.porta), "Carla")
	await a.aspetta(func() -> bool: return rete.in_sessione() and rete.partita_in_corso, 20.0, "Carla entra a partita iniziata")
	rete.raggiungi_partita()
	await a.aspetta(func() -> bool: return a.in_partita() and rete.mio_personaggio() != "", 30.0, "la partita si carica e ho un personaggio")
	if Gioco.via1:
		Gioco.via1.queue_free()
	await a.pausa(1.5)
	a.controlla(rete.mio_personaggio() == "C", "ho C (%s)" % rete.mio_personaggio())
	await a.aspetta(func() -> bool: return C.pila_su() == false and C.pila_giu(), 10.0, "trovo la pila dei vassoi per terra (vassoi sparsi, niente collisione)")
	await a.aspetta(func() -> bool: return C.radio_accesa(), 10.0, "e la radio accesa, con la spia e la musica")
	a.controlla(C.lavagna_aperta() == "", "la lavagna letta da Bruno qui non si apre")
	a.controlla(int(Suoni.conteggi.get("vassoi_cadono", 0)) == 0, "e la caduta di prima qui non suona (è un evento, non uno stato)")
	await a.barriera("visto_tardi", 3, 120.0)
	for i in 3:
		a.controlla(await C.leggi_lavagna(a, "C"), "C davanti al vetro del box: tiene premuto E «Leggi la lavagna»")
		var fino := Time.get_ticks_msec() + 4000
		while C.lavagna_aperta() == "" and Time.get_ticks_msec() < fino:
			await a.pausa(0.1)
		if C.lavagna_aperta() != "":
			break
		a.nota("la lavagna non si è aperta: riprovo")
	a.controlla("Prossimi passaggi:" in C.lavagna_aperta(), "qui (C) si apre la lavagna")
	await a.premi("interagisci")
	await a.barriera("letta_tardi", 3, 60.0)
	await a.aspetta(func() -> bool: return C.pila_su() and C.radio_spenta(), 15.0, "la pila di nuovo in piedi e la radio spenta, anche qui")
	await a.barriera("rimessa", 3, 60.0)
	await a.barriera("fine", 3)
