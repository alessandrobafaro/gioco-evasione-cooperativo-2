extends RefCounted
## Copione di Anna nella prova degli oggetti in mano in rete (prova_oggetti_rete.sh): ospita con A, fa correre la
## simulazione perché la colazione arrivi presto, annota che cosa ha in mano ciascuno a ogni stato della simulazione e
## scrive le note per Bruno (il client), che le confronta con le sue (rete_cliente.gd, rete_comune.gd).

const Comune := preload("res://test/oggetti_in_mano/copioni/rete_comune.gd")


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
	# nessuno guarda i giocatori (stanno fermi davanti alla cella mentre gli altri vanno a colazione)
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	Sim.velocita = Comune.VELOCITA
	var note := Comune.new()
	note.comincia()
	await note.finisci(a, 120.0)
	await a.barriera("scritti", 2, 150.0)
	await a.barriera("fine", 2, 150.0)
