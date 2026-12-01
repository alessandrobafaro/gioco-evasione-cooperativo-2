extends RefCounted
## Copione di Bruno nella prova della minimappa in rete (prova_minimappa_rete.sh): entra con B, si mette nel cortile e
## guarda sulla SUA minimappa il segnalino di A (il personaggio di chi ospita); poi scende nel sotterraneo e ci guarda
## di nuovo (la minimappa cambia piano, A diventa «più su»).

const Comune := preload("res://test/rifinitura/copioni/minimappa_comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	rete.entra("127.0.0.1:%d" % int(a.porta), "Bruno")
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "Bruno è entrato")
	rete.chiedi_personaggio("B")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == "B", 10.0, "Bruno ha B")
	await a.barriera("scelti", 2)
	await a.aspetta(func() -> bool: return a.in_partita(), 30.0, "la partita si carica anche qui")
	await a.barriera("in_partita", 2)
	await a.metti("B", "pt", Comune.B.x, Comune.B.y, 0.0)
	await a.barriera("posti", 2)
	await Comune.controlla(a, "B", "A", "pt", Comune.A, 0)
	await a.barriera("visti", 2)
	await a.metti("B", "s", Comune.B_GIU.x, Comune.B_GIU.y, 90.0)
	await Comune.controlla(a, "B", "A", "s", Comune.A, 1)
	await a.barriera("b_giu", 2)
	await a.barriera("fine", 2)
