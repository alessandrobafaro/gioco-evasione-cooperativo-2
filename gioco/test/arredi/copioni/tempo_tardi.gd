extends RefCounted
## Copione di Carla nella prova in rete degli arredi che cambiano con l'ora (prova_tempo_rete.sh): entra a partita
## iniziata, quando il server ha già messo i cartelli, e controlla di vedere orologi, lavagna e cartelli come gli altri.

const Comune := preload("res://test/arredi/copioni/tempo_comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	await a.aspetta(func() -> bool: return a.esiste("pronto_tardi"), 200.0, "gli altri hanno cominciato la partita")
	rete.entra("127.0.0.1:%d" % int(a.porta), "Carla")
	await a.aspetta(func() -> bool: return rete.in_sessione() and rete.partita_in_corso, 20.0, "Carla entra a partita iniziata")
	rete.raggiungi_partita()
	await a.aspetta(func() -> bool: return a.in_partita() and rete.mio_personaggio() != "", 40.0, "la partita si carica e ho un personaggio")
	await a.aspetta(func() -> bool: return Comune.tempo(a) != null and Comune.tempo(a).cartelli_mostrati().size() == 2, 10.0,
		"trovo i due cartelli messi prima che entrassi")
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
