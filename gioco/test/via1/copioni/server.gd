extends RefCounted
## Copione di Anna nella prova a più processi della via 1: ospita (server, personaggio A). A chiude l'acqua (due
## volte), fa il buio; il resto lo fa Bruno (client, B): prende le chiavi del tecnico, apre la porta del generatore e la
## blocca con il fermaporta, rimette le chiavi, stende il tecnico al buio. Poi entra Carla e controlla di trovare tutto.
## Mentre si aspetta il tecnico il server accelera il proprio tempo (Engine.time_scale): la simulazione gira qui.

var a: Object


func esegui(attore: Object) -> void:
	a = attore
	var rete: Node = a.rete
	a.controlla(rete.ospita("Anna", a.porta) == OK, "ospita sulla porta %d" % a.porta)
	a.scrivi("aperto", "")
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 2, 40.0, "entra Bruno")
	rete.chiedi_personaggio("A")
	await a.barriera("scelti", 2)
	rete.inizia_partita()
	await a.aspetta(func() -> bool: return a.in_partita(), 20.0, "Anna è in partita")
	await a.barriera("in_partita", 2)
	var via: Node = Gioco.via1
	var o: Node = Gioco.oggetti
	a.controlla(via != null and Gioco.mio() == "A", "c'è la via 1, A è mio")
	# il fermaporta (lo scivolo e l'essiccatoio li prova prova_via1): B lo ha in tasca
	o.sposta("fermaporta", {"a": "tasca", "chi": "B"})

	# --- A chiude l'acqua: arriva il tecnico ---------------------------------------------------------------------
	await _saracinesca()
	await a.aspetta(func() -> bool: return via.fatto(5), 30.0, "passo 5: chiamano il tecnico")
	veloce(4.0)
	await a.aspetta(func() -> bool: return String(via.stato("tecnico", "")) == "contatori" and _tecnico_in("contatori"), 120.0, "il tecnico è ai contatori")
	veloce(1.0)
	a.scrivi("tecnico_contatori", "")
	await a.aspetta(func() -> bool: return via.fatto(6) and via.fatto(7), 60.0, "Bruno: passi 6 (le chiavi) e 7 (la porta del generatore)")
	a.controlla(Gioco.porte.fermaporta("s:7") == "fermaporta" and Gioco.porte.aperta("s:7"), "il fermaporta tiene aperta la porta")
	veloce(4.0)
	await a.aspetta(func() -> bool: return String(via.stato("tecnico", "")) == "caldaie" and _tecnico_in("centrale"), 120.0, "il tecnico è tornato alle caldaie")
	veloce(1.0)
	await _saracinesca()
	veloce(4.0)
	await a.aspetta(func() -> bool: return String(via.stato("tecnico", "")) == "contatori" and _tecnico_in("contatori"), 120.0, "il tecnico torna ai contatori")
	veloce(1.0)
	a.scrivi("tecnico_contatori_2", "")
	await a.aspetta(func() -> bool: return "chiavi_tecnico" in o.contenuto("borsa_tecnico"), 60.0, "Bruno rimette le chiavi nella borsa")
	veloce(4.0)
	await a.aspetta(func() -> bool: return via.fatto(8), 120.0, "passo 8: il tecnico se ne va con la borsa")
	await a.aspetta(func() -> bool: return String(via.stato("tecnico", "")) == "" and _tecnico_in_officina(), 120.0, "ed è tornato a piedi in officina")
	veloce(1.0)

	# --- il buio: A chiude la valvola e sposta il quadro; Bruno aspetta il tecnico con la leva ---------------------
	o.sposta("piede_di_porco", {"a": "terra", "pos": Mondo.a_mondo("s", 6.6, 34.75, 0.0), "rot": 0.0})
	await a.metti("A", "s", 4.15, 41.6, 180.0)
	await _tieni("via1:valvola", 2.2)
	a.controlla(bool(via.stato("valvola", false)), "A chiude la valvola del gasolio")
	await a.metti("A", "s", 1.35, 35.9, 180.0)
	await _tieni("via1:quadro", 1.7)
	await a.aspetta(func() -> bool: return bool(Rete.leggi_stato("buio", false)) and via.fatto(15), 5.0, "buio (passo 15)")
	await a.metti("A", "s", 2.0, 40.0, 0.0)
	a.scrivi("buio", "")
	await a.barriera("al_varco", 2, 60.0)
	veloce(3.0)
	await a.aspetta(func() -> bool: return String(via.stato("tecnico", "")) == "generatore", 120.0, "il tecnico scende al generatore")
	await a.aspetta(_tecnico_dalla_s4, 120.0, "il tecnico scende dall'officina per la scala S4")
	veloce(1.0)
	await a.aspetta(func() -> bool: return String(via.stato("tecnico", "")) == "steso" or not Gioco.giornata.in_corso(), 60.0, "Bruno stende il tecnico")
	a.controlla(via.fatto(16) and Gioco.giornata.in_corso(), "passo 16, nessun allarme (%s)" % Gioco.giornata.esito())
	await a.aspetta(func() -> bool: return Sim.persona_id(Sim.persona_da_codice("T1")).get("posa", "") == "a_terra", 3.0, "il tecnico è a terra")
	print("[via1 rete] passi: ", via.passi())

	# --- Carla entra a partita iniziata ------------------------------------------------------------------------------
	a.scrivi("pronto_tardi", "")
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 3, 60.0, "entra Carla")
	await a.barriera("visto", 3, 120.0)
	await a.barriera("fine", 3)
	await a.pausa(1.0)


func veloce(k: float) -> void:
	Engine.time_scale = k
	Engine.physics_ticks_per_second = int(60 * k)
	Engine.max_physics_steps_per_frame = int(8 * k)


## Il tecnico arriva dall'officina (piano terra) per la scala di servizio S4, che sbuca accanto alla porta del generatore.
func _tecnico_dalla_s4() -> bool:
	var pe: Dictionary = Sim.persona_id(Sim.persona_da_codice("T1"))
	return String(pe.get("collegamento", "")) == "S4" or (pe.get("piano") == "s"
		and Vector2(float(pe.get("x", 0.0)), float(pe.get("y", 0.0))).distance_to(Vector2(10.7, 38.0)) < 3.0)


## Il suo posto in officina, al carrello degli attrezzi (variante.gd, luogo "officina.tecnico").
func _tecnico_in_officina() -> bool:
	var pe: Dictionary = Sim.persona_id(Sim.persona_da_codice("T1"))
	return pe.get("visibile", false) and pe.get("piano") == "pt" and String(Mondo.stanza("pt", float(pe["x"]), float(pe["y"])).get("id", "")) == "officina"


func _tecnico_in(stanza: String) -> bool:
	var pe: Dictionary = Sim.persona_id(Sim.persona_da_codice("T1"))
	return pe.get("visibile", false) and pe.get("piano") == "s" and String(Mondo.stanza("s", float(pe["x"]), float(pe["y"])).get("id", "")) == stanza


func _saracinesca() -> void:
	await a.metti("A", "s", 11.8, 1.35, 270.0)
	await _tieni("via1:saracinesca", 1.9)
	a.controlla(Gioco.via1.acqua_chiusa(), "A chiude la saracinesca dell'acqua")
	await a.metti("A", "s", 11.8, 9.0, 90.0)


## Tiene premuto E su un interagibile (le azioni tenute: il tempo lo conta il server).
func _tieni(id: String, secondi: float) -> void:
	await a.aspetta(func() -> bool: return a.a_tiro() == id, 5.0, "%s è a tiro" % id)
	await a.pausa(0.3)
	await a.premi("interagisci", secondi)
	await a.pausa(0.3)
