extends RefCounted
## Copione di Bruno nella prova a più processi della via 1: client, personaggio B. Con i tasti veri (E, F simulati,
## richieste al server come le manda l'interfaccia): prende le chiavi dalla borsa del tecnico, apre la porta del
## gruppo elettrogeno e la blocca con il fermaporta, rimette le chiavi nella borsa, poi al buio raccoglie la leva e
## stende il tecnico quando entra dalla porta.

var a: Object


func esegui(attore: Object) -> void:
	a = attore
	var rete: Node = a.rete
	rete.entra("127.0.0.1:%d" % int(a.porta), "Bruno")
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "Bruno è entrato")
	rete.chiedi_personaggio("B")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == "B", 10.0, "Bruno ha B")
	await a.barriera("scelti", 2)
	await a.aspetta(func() -> bool: return a.in_partita(), 30.0, "la partita si carica anche qui")
	await a.barriera("in_partita", 2)
	var via: Node = Gioco.via1
	var o: Node = Gioco.oggetti
	a.controlla(via != null, "c'è la via 1 anche qui")
	await a.metti("B", "s", 7.6, 6.9, 0.0)

	# --- le chiavi del tecnico ------------------------------------------------------------------------------------
	await a.aspetta(func() -> bool: return a.esiste("tecnico_contatori"), 200.0, "il tecnico è ai contatori")
	a.controlla(Gioco.porte.aperta("s:0"), "qui la centrale termica è aperta")
	a.controlla(o.posto("borsa_tecnico").get("a") == "terra" and o.nodo("borsa_tecnico") != null, "e vedo la borsa posata")
	await a.metti("B", "s", 9.3, 3.0, 270.0)
	await _usa("cont:borsa_tecnico", "Prendi")
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "chiavi_tecnico", 5.0, "E: ho le chiavi del tecnico")
	await a.aspetta(func() -> bool: return via.fatto(6), 5.0, "passo 6 (dallo stato)")
	# (oggetti fuori posto) le chiavi in mano, viste da un agente, tornano nella borsa: in tasca (Q); la porta si apre lo stesso
	await a.premi("oggetto_successivo")
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "" and "chiavi_tecnico" in Gioco.inventario("B").get("tasche", []),
		5.0, "Q: le chiavi in tasca")
	await a.metti("B", "s", 11.6, 8.0, 90.0)
	await a.metti("B", "s", 9.45, 35.2, 180.0)
	await _usa("porta:s:7", "Apri")
	await a.aspetta(func() -> bool: return Gioco.porte.aperta("s:7") and Gioco.edificio().porta("s:7").aperta, 5.0, "E: la porta del generatore si apre con le chiavi")
	await _usa("porta:s:7", "Blocca")
	await a.aspetta(func() -> bool: return Gioco.porte.fermaporta("s:7") == "fermaporta" and o.nodo("fermaporta") != null, 5.0, "F: il fermaporta la tiene aperta e lo vedo lì")
	await a.aspetta(func() -> bool: return via.fatto(7), 5.0, "passo 7")
	await a.metti("B", "s", 7.6, 6.9, 0.0)
	await a.aspetta(func() -> bool: return a.esiste("tecnico_contatori_2"), 200.0, "il tecnico torna ai contatori")
	await a.metti("B", "s", 9.3, 3.0, 270.0)
	await a.premi("oggetto_successivo")          # (oggetti fuori posto) le chiavi dalla tasca alla mano, davanti alla borsa
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "chiavi_tecnico", 5.0, "Q: le chiavi in mano")
	await _usa("cont:borsa_tecnico", "Rimetti")
	await a.aspetta(func() -> bool: return "chiavi_tecnico" in o.contenuto("borsa_tecnico"), 5.0, "E: le chiavi sono di nuovo nella borsa")
	await a.metti("B", "s", 9.0, 15.0, 90.0)
	await a.aspetta(func() -> bool: return via.fatto(8), 200.0, "passo 8: il tecnico se ne va")

	# --- il buio e il tecnico --------------------------------------------------------------------------------------
	await a.aspetta(func() -> bool: return a.esiste("buio"), 120.0, "Anna ha fatto il buio")
	a.controlla(Stile.buio() and Gioco.edificio().buio, "qui è buio (luci spente)")
	await a.metti("B", "s", 7.2, 34.75, 180.0)
	await _usa("ogg:piede_di_porco", "Prendi")
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "piede_di_porco", 5.0, "B raccoglie la leva")
	await a.metti("B", "s", 7.2, 34.6, 0.0)
	await a.barriera("al_varco", 2, 60.0)
	await a.aspetta(_tecnico_vicino, 200.0, "il tecnico entra dalla porta")
	var t: Dictionary = Sim.persona_id(Sim.persona_da_codice("T1"))
	var gb: Giocatore = Gioco.giocatore("B")
	gb.rotation.y = Mondo.rot_y(rad_to_deg(atan2(float(t["y"]) - gb.pianta().y, float(t["x"]) - gb.pianta().x)))
	var rig := TelecameraGiocatore.di(gb)
	if rig:
		rig.imbardata = gb.rotation.y
	await a.aspetta(func() -> bool: return a.a_tiro().begins_with("via1:colpisci@"), 2.0, "il tecnico è a tiro")
	await a.premi("interagisci")
	await a.aspetta(func() -> bool: return String(via.stato("tecnico", "")) == "steso", 5.0, "E: B stende il tecnico (dallo stato)")
	await a.aspetta(func() -> bool: return Sim.persona_id(Sim.persona_da_codice("T1")).get("posa", "") == "a_terra", 5.0, "e qui lo vedo a terra")
	a.controlla(Gioco.giornata.in_corso(), "nessun allarme")
	await a.barriera("visto", 3, 120.0)
	await a.barriera("fine", 3)


func _tecnico_vicino() -> bool:
	var t: Dictionary = Sim.persona_id(Sim.persona_da_codice("T1"))
	if t.get("piano") != "s" or not t.get("visibile", false):
		return false
	return Vector2(float(t["x"]), float(t["y"])).distance_to(Gioco.giocatore("B").pianta()) < 1.85


func _usa(id: String, testo: String) -> void:
	await a.aspetta(func() -> bool: return a.a_tiro() == id, 5.0, "%s è a tiro" % id)
	# il server controlla la distanza con la sua copia della mia posizione, che dopo un salto arriva in ritardo
	await a.pausa(1.0)
	var tasto := "interagisci"
	for az in Gioco.interazioni.a_tiro().get("azioni", []):
		if testo in String(az["testo"]):
			tasto = "interagisci" if az["tasto"] == "E" else "azione_alternativa"
	await a.premi(tasto)
	await a.pausa(0.4)
