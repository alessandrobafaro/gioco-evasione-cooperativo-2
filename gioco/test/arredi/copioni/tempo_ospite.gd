extends RefCounted
## Copione di Anna nella prova in rete degli arredi che cambiano con l'ora (prova_tempo_rete.sh): ospita con A, mette
## due cartelli del pavimento bagnato (uno che resta, uno che asciuga dopo Comune.BREVE secondi), aspetta Carla, che
## entra a partita iniziata, e confronta con gli altri quello che si vede, prima e dopo che il secondo cartello asciuga.

const Comune := preload("res://test/arredi/copioni/tempo_comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	a.controlla(rete.ospita("Anna", a.porta) == OK, "ospita sulla porta %d" % a.porta)
	a.scrivi("aperto", "")
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 2, 40.0, "entra Bruno")
	rete.chiedi_personaggio("A")
	await a.barriera("scelti", 2)
	rete.inizia_partita()
	await a.aspetta(func() -> bool: return a.in_partita(), 30.0, "Anna è in partita")
	await a.barriera("in_partita", 2)
	var t := Comune.tempo(a)
	if not a.controlla(t != null, "c'è la regia del tempo degli arredi"):
		return
	t.call("metti_bagnato", "pt", 11.8, 22.0, 600.0)
	t.call("metti_bagnato", "pt", 42.2, 20.0, Comune.BREVE)
	a.controlla(t.cartelli_mostrati().size() == 2, "il server mette due cartelli (%s)" % [t.cartelli_mostrati()])
	a.scrivi("pronto_tardi", "")
	if not await a.barriera("dentro", 3, 150.0):
		return
	await a.pausa(2.0)
	Comune.scrivi(a, "1")
	await a.barriera("note_1", 3)
	Comune.confronta(a, "1", 2)
	await a.aspetta(func() -> bool: return t.cartelli_mostrati().size() == 1, Comune.BREVE + 10.0, "il cartello breve asciuga")
	await a.barriera("asciutto", 3, Comune.BREVE + 20.0)
	await a.pausa(1.5)
	Comune.scrivi(a, "2")
	await a.barriera("note_2", 3)
	Comune.confronta(a, "2", 1)
	await a.barriera("fine", 3)
