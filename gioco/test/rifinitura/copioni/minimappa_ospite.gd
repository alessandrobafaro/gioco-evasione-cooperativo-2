extends RefCounted
## Copione di Anna nella prova della minimappa in rete (prova_minimappa_rete.sh): ospita con A, si mette nel
## corridoio dell'Ala B e guarda sulla SUA minimappa il segnalino di B, il personaggio di Bruno (client), prima sullo
## stesso piano e poi nel sotterraneo. Bruno fa lo stesso dall'altra parte (minimappa_cliente.gd).

const Comune := preload("res://test/rifinitura/copioni/minimappa_comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	a.controlla(rete.ospita("Anna", a.porta) == OK, "ospita sulla porta %d" % a.porta)
	a.scrivi("aperto", "")
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 2, 40.0, "entra Bruno")
	rete.chiedi_personaggio("A")
	await a.barriera("scelti", 2)
	rete.inizia_partita()
	await a.aspetta(func() -> bool: return a.in_partita(), 20.0, "Anna è in partita")
	await a.barriera("in_partita", 2)
	# la prova mette i personaggi di colpo anche in luoghi vietati: nessuno li vede
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	await a.metti("A", "pt", Comune.A.x, Comune.A.y, 270.0)
	await a.barriera("posti", 2)
	await Comune.controlla(a, "A", "B", "pt", Comune.B, 0)
	await a.barriera("visti", 2)
	await a.barriera("b_giu", 2)
	await Comune.controlla(a, "A", "B", "pt", Comune.B_GIU, -1)
	await a.barriera("fine", 2)
