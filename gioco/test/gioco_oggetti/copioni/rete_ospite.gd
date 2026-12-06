extends RefCounted
## Copione di Anna: ospita (server, A) nella prova in rete degli oggetti che servono a giocare
## (prova_oggetti_rete.sh). Decide il server: guarda che quello che fa Bruno (B, client) con i tasti veri arrivi qui e
## sia deciso giusto (la lavagna letta da B, la pila urtata da B, la radio accesa da B), e che la lavagna si apra solo
## da chi l'ha letta. La simulazione è ferma (Sim.attiva = false): nessun agente viene a rimettere a posto la pila o a
## spegnere la radio prima che Carla entri. Alla fine rimette su la pila e spegne la radio: tutti lo vedono.

const C := preload("res://test/gioco_oggetti/copioni/rete_comune.gd")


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
	# niente via 1, nessuno che guarda (niente rimproveri), la simulazione ferma
	if Gioco.via1:
		Gioco.via1.queue_free()
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	Sim.attiva = false
	var lette := []
	Gioco.lavagna.letta.connect(func(p: String, _d: Dictionary) -> void: lette.append(p))
	await a.metti("A", "pt", 30.0, 6.0, 0.0)
	await a.barriera("pronti", 2)

	# --- la lavagna -----------------------------------------------------------------------------------------------------
	await a.aspetta(func() -> bool: return "B" in lette, 40.0, "Bruno ha letto la lavagna: il server l'ha scritta per B")
	await a.pausa(0.5)
	a.controlla(C.lavagna_aperta() == "", "qui (A) la lavagna non si apre: è solo per chi la legge")
	await a.barriera("letta", 2)

	# --- la pila dei vassoi ---------------------------------------------------------------------------------------------
	await a.aspetta(func() -> bool: return C.pila_giu(), 30.0, "Bruno è andato addosso alla pila: qui è per terra (vassoi sparsi, niente collisione)")
	var st: Variant = Rete.leggi_stato("rumorosi/" + C.PILA, {})
	a.controlla(st is Dictionary and String((st as Dictionary).get("da", "")) == "B", "lo stato dice che l'ha urtata B (%s)" % [st])
	a.controlla(int(Suoni.conteggi.get("vassoi_cadono", 0)) == 1, "qui suona una volta la caduta dei vassoi")
	await a.barriera("caduta", 2)

	# --- la radio -------------------------------------------------------------------------------------------------------
	await a.aspetta(func() -> bool: return C.radio_accesa(), 30.0, "Bruno ha acceso la radio: qui la spia e la musica")
	a.controlla(String(Gioco.distrazioni._accesi.get(C.RADIO, {}).get("chi", "")) == "B", "accesa da B (per il server conta)")
	await a.barriera("radio", 2)

	# --- Carla entra a partita iniziata ---------------------------------------------------------------------------------
	a.scrivi("pronto_tardi", "")
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 3, 60.0, "entra Carla")
	await a.barriera("visto_tardi", 3, 120.0)
	await a.aspetta(func() -> bool: return "C" in lette, 40.0, "Carla ha letto la lavagna: il server l'ha scritta per C")
	await a.barriera("letta_tardi", 3, 60.0)

	# --- tutto come la mattina ------------------------------------------------------------------------------------------
	Gioco.rumorosi.rimetti(C.PILA, -1)
	Gioco.distrazioni.accendi(C.RADIO, false)
	await a.aspetta(func() -> bool: return C.pila_su() and C.radio_spenta(), 10.0, "il server rimette su la pila e spegne la radio: qui si vede")
	await a.barriera("rimessa", 3, 60.0)
	await a.barriera("fine", 3)
