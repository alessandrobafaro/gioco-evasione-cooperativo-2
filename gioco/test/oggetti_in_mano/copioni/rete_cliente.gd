extends RefCounted
## Copione di Bruno nella prova degli oggetti in mano in rete (prova_oggetti_rete.sh): entra con B, annota che cosa ha
## in mano ciascuno a ogni istantanea che arriva, guarda il suo mondo durante la colazione (i pezzi in mano e le scorte
## della mensa) e alla fine confronta le sue note con quelle di Anna, che ospita (rete_comune.gd).

const Comune := preload("res://test/oggetti_in_mano/copioni/rete_comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	rete.entra("127.0.0.1:%d" % int(a.porta), "Bruno")
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "Bruno è entrato")
	rete.chiedi_personaggio("B")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == "B", 10.0, "Bruno ha B")
	await a.barriera("scelti", 2)
	await a.aspetta(func() -> bool: return a.in_partita(), 30.0, "la partita si carica anche qui")
	await a.barriera("in_partita", 2)
	var note := Comune.new()
	note.comincia()
	# durante la colazione (dalle 07:35 alle 08:15 di gioco) si guarda il mondo di questo computer
	await a.aspetta(func() -> bool: return Sim.minuto() >= 7 * 60 + 35, 90.0, "Bruno: arriva la colazione")
	await Comune.guarda(a, 40.0 * Regole.SECONDI_PER_MINUTO / Comune.VELOCITA)
	await note.finisci(a, 120.0)
	await a.barriera("scritti", 2, 150.0)
	note.confronta(a, Comune.leggi(a, "note.Anna"))
	await a.barriera("fine", 2, 150.0)
