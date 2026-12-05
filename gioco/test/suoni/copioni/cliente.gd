extends RefCounted
## Copione di Bruno (client, B) della prova di rete dei suoni: con i tasti veri (E simulato) apre la porta della
## biancheria, aspetta che si richiuda e prende l'oggetto creato dal server; registra i suoi suoni della scena.

const Comune := preload("res://test/suoni/copioni/comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	rete.entra("127.0.0.1:%d" % int(a.porta), "Bruno")
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "Bruno è entrato")
	rete.chiedi_personaggio("B")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == "B", 10.0, "Bruno ha B")
	await a.barriera("scelti", 3)
	await a.aspetta(func() -> bool: return a.in_partita(), 30.0, "la partita si carica anche qui")
	await a.barriera("in_partita", 3)
	if Gioco.via1:
		Gioco.via1.queue_free()
	await a.metti("B", "pt", 6.45, 9.0, 270.0)
	await a.aspetta(func() -> bool: return Gioco.oggetti.nodo(Comune.OGGETTO) != null, 10.0, "vedo l'oggetto creato dal server")
	await a.aspetta(func() -> bool: return not Gioco.suoni.zitto(), 10.0, "finito il silenzio dell'inizio")
	var r := Comune.Raccolta.new()
	r.avvia(a)
	await a.barriera("pronti", 3)

	# --- la porta --------------------------------------------------------------------------------------------------
	var p: Porta = Gioco.edificio().porta(Comune.PORTA)
	await a.aspetta(func() -> bool: return a.a_tiro() == "porta:" + Comune.PORTA, 5.0, "la porta della biancheria è a tiro")
	# il server controlla la distanza con la sua copia della mia posizione, che dopo il salto arriva un po' dopo
	await a.pausa(0.8)
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return p.aperta, 5.0, "E: la porta si apre")
	await a.aspetta(func() -> bool: return not p.aperta, 12.0, "e si richiude da sola")
	await a.pausa(0.5)

	# --- l'oggetto -------------------------------------------------------------------------------------------------
	await a.metti("B", "pt", Comune.POS_BRUNO.x, Comune.POS_BRUNO.z, 90.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "ogg:" + Comune.OGGETTO, 5.0, "l'oggetto è a tiro")
	await a.pausa(1.0)
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "lassativo", 5.0, "E: il server me lo dà in mano")
	await a.pausa(1.5)
	r.ferma()
	var miei := Comune.suoni_della_scena(r.voci)
	Comune.scrivi_suoni(a, miei)
	Comune.controlla_i_miei(a, miei)
	await a.barriera("registrati", 3)

	# --- Dario entra ---------------------------------------------------------------------------------------------
	var entra := Comune.Raccolta.new()
	entra.avvia(a)
	await a.barriera("visto", 4, 120.0)
	entra.ferma()
	a.controlla(entra.quante("ui_entra") == 1, "Bruno sente entrare Dario una volta (%d)" % entra.quante("ui_entra"))
	await a.barriera("fine", 4)
