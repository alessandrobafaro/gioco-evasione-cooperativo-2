extends RefCounted
## Copione di Carla nella prova a più processi della via 1: entra a partita iniziata, dopo il buio e il tecnico steso,
## e controlla di trovare la via com'è: i passi, il buio, la porta del generatore aperta con il fermaporta, la leva del
## quadro e il volantino della valvola girati, la saracinesca riaperta, le chiavi nella borsa del tecnico, il tecnico a
## terra, la leva in mano a B, il taccuino.


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	await a.aspetta(func() -> bool: return a.esiste("pronto_tardi"), 500.0, "gli altri sono arrivati al buio")
	rete.entra("127.0.0.1:%d" % int(a.porta), "Carla")
	await a.aspetta(func() -> bool: return rete.in_sessione() and rete.partita_in_corso, 20.0, "Carla entra a partita iniziata")
	rete.raggiungi_partita()
	await a.aspetta(func() -> bool: return a.in_partita() and rete.mio_personaggio() != "" and Gioco.via1 != null, 30.0, "la partita si carica e ho un personaggio")
	await a.pausa(2.0)
	var via: Node = Gioco.via1
	var o: Node = Gioco.oggetti
	var e := Gioco.edificio()
	var passi: Array = via.passi()
	print("[Carla] passi: ", passi)
	a.controlla([5, 6, 7, 8, 15, 16].all(func(n: int) -> bool: return n in passi), "i passi fatti dagli altri ci sono (%s)" % [passi])
	a.controlla(bool(Rete.leggi_stato("buio", false)) and Stile.buio() and e.buio, "è buio anche qui")
	a.controlla(e.porta("s:7").aperta and o.su_porta("s:7") == "fermaporta" and o.nodo("fermaporta") != null, "la porta del generatore è aperta e si vede il fermaporta")
	var leva: Node3D = Gioco.arredi().trova("generatore_quadro_scambio").find_child("G9_Leva", true, false)
	a.controlla(leva != null and absf(absf(leva.rotation.x) - PI) < 0.05, "la leva del quadro è sul generatore (%.2f)" % (leva.rotation.x if leva else 0.0))
	var volantino: Node3D = Gioco.arredi().trova("generatore_cisterna").find_child("G7_Volantino", true, false)
	a.controlla(volantino != null and absf(volantino.rotation.z) > 6.0, "il volantino della valvola è girato (%.2f)" % (volantino.rotation.z if volantino else 0.0))
	var sarac: Node3D = Gioco.arredi().trova("contatori_saracinesca").find_child("G2_Volantino", true, false)
	a.controlla(sarac != null and absf(sarac.rotation.y) < 0.05 and not via.acqua_chiusa(), "la saracinesca è riaperta (il tecnico l'ha riaperta)")
	a.controlla("chiavi_tecnico" in o.contenuto("borsa_tecnico") and o.posto("borsa_tecnico").get("a") == "nessuno", "le chiavi sono nella borsa, e la borsa se n'è andata con il tecnico")
	await a.aspetta(func() -> bool: return Sim.persona_id(Sim.persona_da_codice("T1")).get("posa", "") == "a_terra", 10.0, "il tecnico è a terra")
	a.controlla(Gioco.inventario("B").get("mano", "") == "piede_di_porco" and Gioco.giocatore("B").oggetto_in_mano() != null, "B ha in mano la leva e la vedo")
	a.controlla(Gioco.taccuino.e_scoperto("chiavi_tecnico") and Gioco.taccuino.e_scoperto("piede_di_porco"), "il taccuino ha gli oggetti trovati")
	a.controlla(String(via.stato("tecnico", "")) == "steso", "lo stato del tecnico è «steso»")
	await a.barriera("visto", 3, 120.0)
	await a.barriera("fine", 3)
