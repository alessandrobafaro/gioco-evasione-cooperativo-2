extends RefCounted
## Copione di Anna (server e giocatrice, A) della prova di rete dei suoni: crea l'oggetto che prenderà Bruno,
## registra i suoni della scena (Bruno apre la porta della biancheria e prende l'oggetto) e li confronta con quelli
## di Bruno; poi mette il fermaporta sotto una porta per Dario, che entra a partita iniziata, e sente entrare lui solo.

const Comune := preload("res://test/suoni/copioni/comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	a.controlla(rete.ospita("Anna", a.porta) == OK, "ospita sulla porta %d" % a.porta)
	a.scrivi("aperto", "")
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 3, 40.0, "entrano Bruno e Carla")
	rete.chiedi_personaggio("A")
	await a.barriera("scelti", 3)
	rete.inizia_partita()
	await a.aspetta(func() -> bool: return a.in_partita(), 20.0, "Anna è in partita")
	await a.barriera("in_partita", 3)
	# la via 1 (i suoi interagibili e i suoi suoni) qui non c'entra
	if Gioco.via1:
		Gioco.via1.queue_free()
	await a.metti("A", "pt", 6.0, 9.6, 0.0)
	Gioco.oggetti.crea("lassativo", {"a": "terra", "pos": Comune.POS_OGGETTO, "rot": 0.0}, Comune.OGGETTO)
	await a.aspetta(func() -> bool: return not Gioco.suoni.zitto(), 10.0, "finito il silenzio dell'inizio")
	var r := Comune.Raccolta.new()
	r.avvia(a)
	await a.barriera("pronti", 3)

	# --- la scena: Bruno apre la porta, che si richiude da sola; poi prende l'oggetto ---------------------------------
	var p: Porta = Gioco.edificio().porta(Comune.PORTA)
	await a.aspetta(func() -> bool: return p.aperta, 30.0, "Bruno apre la porta della biancheria")
	await a.aspetta(func() -> bool: return not p.aperta and not Gioco.porte.aperta(Comune.PORTA), 15.0, "e si richiude")
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "lassativo", 20.0, "Bruno prende l'oggetto")
	await a.pausa(1.5)
	r.ferma()
	var miei := Comune.suoni_della_scena(r.voci)
	Comune.scrivi_suoni(a, miei)
	Comune.controlla_i_miei(a, miei)
	await a.barriera("registrati", 3)
	Comune.confronta(a, miei, "Bruno", Comune.leggi_suoni(a, "Bruno"))

	# --- chi entra a partita iniziata: niente raffica ---------------------------------------------------------------
	Gioco.oggetti.sposta("fermaporta", {"a": "porta", "porta": Comune.PORTA_TARDI})
	await a.aspetta(func() -> bool: return Gioco.porte.aperta(Comune.PORTA_TARDI), 3.0, "il fermaporta tiene aperta la porta del generatore")
	await a.pausa(1.0)
	var entra := Comune.Raccolta.new()
	entra.avvia(a)
	a.scrivi("pronto_tardi", "")
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 4, 60.0, "entra Dario")
	await a.barriera("visto", 4, 120.0)
	entra.ferma()
	a.controlla(entra.quante("ui_entra") == 1, "Anna sente entrare Dario una volta (%d)" % entra.quante("ui_entra"))
	await a.barriera("fine", 4)
	await a.pausa(1.0)
