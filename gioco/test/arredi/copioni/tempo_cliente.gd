extends RefCounted
## Copione di Bruno nella prova in rete degli arredi che cambiano con l'ora (prova_tempo_rete.sh): entra con B prima
## che cominci la partita e confronta con gli altri quello che si vede (tempo_comune.gd).

const Comune := preload("res://test/arredi/copioni/tempo_comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	rete.entra("127.0.0.1:%d" % int(a.porta), "Bruno")
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "Bruno è entrato")
	rete.chiedi_personaggio("B")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == "B", 10.0, "Bruno ha B")
	await a.barriera("scelti", 2)
	await a.aspetta(func() -> bool: return a.in_partita(), 30.0, "la partita si carica anche qui")
	await a.barriera("in_partita", 2)
	await a.aspetta(func() -> bool: return Comune.tempo(a) != null and Comune.tempo(a).cartelli_mostrati().size() == 2, 20.0,
		"arrivano i due cartelli messi dal server")
	if not await a.barriera("dentro", 3, 150.0):
		return
	await a.pausa(2.0)
	Comune.scrivi(a, "1")
	await a.barriera("note_1", 3)
	Comune.confronta(a, "1", 2)
	await a.aspetta(func() -> bool: return Comune.tempo(a).cartelli_mostrati().size() == 1, Comune.BREVE + 10.0, "il cartello breve asciuga anche qui")
	await a.barriera("asciutto", 3, Comune.BREVE + 20.0)
	await a.pausa(1.5)
	Comune.scrivi(a, "2")
	await a.barriera("note_2", 3)
	Comune.confronta(a, "2", 1)
	await a.barriera("fine", 3)
