extends RefCounted
## Copione di Carla (client, C) della prova di rete dei suoni: sta lì vicino e basta. Registra i suoni della scena di
## Bruno e controlla di avere gli stessi suoi e di Anna, nello stesso posto, una volta sola.

const Comune := preload("res://test/suoni/copioni/comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	rete.entra("127.0.0.1:%d" % int(a.porta), "Carla")
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "Carla è entrata")
	rete.chiedi_personaggio("C")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == "C", 10.0, "Carla ha C")
	await a.barriera("scelti", 3)
	await a.aspetta(func() -> bool: return a.in_partita(), 30.0, "la partita si carica anche qui")
	await a.barriera("in_partita", 3)
	if Gioco.via1:
		Gioco.via1.queue_free()
	await a.metti("C", "pt", 8.6, 9.3, 180.0)
	await a.aspetta(func() -> bool: return not Gioco.suoni.zitto(), 10.0, "finito il silenzio dell'inizio")
	var r := Comune.Raccolta.new()
	r.avvia(a)
	await a.barriera("pronti", 3)

	var p: Porta = Gioco.edificio().porta(Comune.PORTA)
	await a.aspetta(func() -> bool: return p.aperta, 30.0, "qui la porta della biancheria si apre")
	await a.aspetta(func() -> bool: return not p.aperta, 15.0, "e si richiude")
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "lassativo", 20.0, "Bruno ha preso l'oggetto")
	await a.pausa(1.5)
	r.ferma()
	var miei := Comune.suoni_della_scena(r.voci)
	Comune.scrivi_suoni(a, miei)
	Comune.controlla_i_miei(a, miei)
	await a.barriera("registrati", 3)
	Comune.confronta(a, miei, "Bruno", Comune.leggi_suoni(a, "Bruno"))
	Comune.confronta(a, miei, "Anna", Comune.leggi_suoni(a, "Anna"))

	var entra := Comune.Raccolta.new()
	entra.avvia(a)
	await a.barriera("visto", 4, 120.0)
	entra.ferma()
	a.controlla(entra.quante("ui_entra") == 1, "Carla sente entrare Dario una volta (%d)" % entra.quante("ui_entra"))
	await a.barriera("fine", 4)
