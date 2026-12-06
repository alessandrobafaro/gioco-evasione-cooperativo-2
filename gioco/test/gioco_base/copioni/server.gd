extends RefCounted
## Copione di Anna: ospita (server e giocatore, personaggio A) nella prova a più processi dei sistemi di base.
## Controlla che ciò che fa Bruno (client, B) arrivi qui, che le richieste false siano rifiutate, che i movimenti
## guidati che decide il server li esegua il client, e prepara lo stato per Carla, che entra a partita iniziata.

const POS_OGGETTO := Vector3(7.0, 0.0, 10.2)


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
	# questa prova guarda i sistemi di base: la via 1 (i suoi interagibili, l'allarme della botola della portineria) la toglie
	if Gioco.via1:
		Gioco.via1.queue_free()
	var o: Node = Gioco.oggetti
	var g_a: Giocatore = Gioco.giocatore("A")
	var g_b: Giocatore = Gioco.giocatore("B")
	a.controlla(Gioco.mio() == "A" and Rete.peer_di("B") != 0 and Rete.peer_di("B") != 1, "A è mio, B è di Bruno")

	# --- un oggetto creato dal server, preso da Bruno, dato ad A, posato da A, messo in un contenitore ----------------
	await a.metti("A", "pt", 6.0, 9.6, 0.0)
	o.crea("lassativo", {"a": "terra", "pos": POS_OGGETTO, "rot": 0.0}, "prova_1")
	o.crea("lassativo", {"a": "terra", "pos": Vector3(20.0, 0.0, 40.0), "rot": 0.0}, "lontano")
	await a.barriera("posti", 2)
	await a.aspetta(func() -> bool: return Gioco.inventario("B").get("mano", "") == "lassativo", 20.0, "Bruno ha preso l'oggetto (inv/B)")
	await a.aspetta(func() -> bool: return g_b.oggetto_in_mano() != null, 5.0, "e qui lo vedo nella mano di B")
	await a.barriera("preso", 2)
	await a.aspetta(func() -> bool: return Gioco.inventario("A").get("mano", "") == "lassativo", 20.0, "Bruno lo dà ad A")
	a.controlla(g_a.oggetto_in_mano() != null and g_b.oggetto_in_mano() == null, "il modello è passato dalla mano di B a quella di A")
	await a.barriera("dato", 2)
	g_a.rotation.y = Mondo.rot_y(180.0)
	await a.premi("lascia")
	a.controlla(o.posto("prova_1").get("a") == "terra" and Gioco.inventario("A").get("mano", "") == "", "G: A lo posa a terra")
	await a.metti("A", "pt", 8.6, 9.3, 180.0)      # via, così Bruno non ha A a tiro davanti al carrello
	await a.barriera("posato", 2)
	await a.aspetta(func() -> bool: return o.contenuto("biancheria_carrello_1").has("prova_1"), 25.0, "Bruno lo mette nel carrello della biancheria")
	await a.barriera("contenitore", 2)

	# --- una porta aperta da Bruno --------------------------------------------------------------------------------
	await a.aspetta(func() -> bool: return Gioco.porte.aperta("pt:67") and Gioco.edificio().porta("pt:67").aperta, 15.0, "Bruno apre la porta della biancheria: qui si apre")
	await a.aspetta(func() -> bool: return not Gioco.porte.aperta("pt:67"), 8.0, "e si richiude da sola")
	await a.barriera("porta", 2)

	# --- richieste false ---------------------------------------------------------------------------------------
	await a.barriera("falsi", 2)
	a.controlla(o.posto("lontano").get("a") == "terra" and Gioco.inventario("B").get("mano", "") == "", "l'oggetto lontano non l'ha preso nessuno")
	a.controlla(not Gioco.porte.aperta("pt:66") and not Gioco.porte.aperta("s:7"), "le porte chiuse a chiave sono ancora chiuse")
	await a.barriera("falsi_visti", 2)

	# --- movimenti guidati: li decide il server, li esegue il client di B -------------------------------------------
	var e := Gioco.edificio()
	var mv: Node = Gioco.movimenti
	var arrivo := e.punto("scivolo_arrivo")
	mv.porta_lungo("B", [e.punto("scivolo_dentro_pt"), arrivo], 1.5, "cade", "a_terra")
	await a.aspetta(func() -> bool: return g_b.animazione == "cade", 3.0, "qui B cade nello scivolo (animazione dalla rete)")
	await a.aspetta(func() -> bool: return g_b.global_position.distance_to(arrivo) < 0.3, 6.0, "e arriva in fondo (posizione dalla rete)")
	await a.aspetta(func() -> bool: return mv.movimento("B").get("tipo") == "fermo" and g_b.animazione == "a_terra", 5.0,
		"il client dice che è arrivato: steso (%s)" % g_b.animazione)
	var scala: Dictionary = {}
	for s in mv.scale():
		if s["id"] == "botola_portineria":
			scala = s
	var basso: Vector3 = scala["basso"]
	mv.libera("B", basso + (scala["normale"] as Vector3) * 0.5, Mondo.rot_y(0.0))
	await a.aspetta(func() -> bool: return mv.movimento("B").is_empty() and g_b.global_position.distance_to(basso) < 0.8, 5.0,
		"libera: B è in fondo al pozzo della portineria")
	await a.barriera("liberato", 2)
	await a.aspetta(func() -> bool: return mv.movimento("B").get("tipo") == "scala", 10.0, "B si aggancia alla scala")
	await a.aspetta(func() -> bool: return g_b.animazione == "sali_scala_a_pioli" and g_b.global_position.y > basso.y + 2.0, 15.0,
		"qui B sale i pioli (y %.2f)" % g_b.global_position.y)
	await a.aspetta(func() -> bool: return Gioco.porte.aperta("pt:botola"), 20.0, "B apre la botola da sotto")
	await a.aspetta(func() -> bool: return mv.movimento("B").is_empty() and absf(g_b.global_position.y) < 0.25, 15.0,
		"e sale in portineria (y %.2f)" % g_b.global_position.y)
	await a.barriera("salito", 2)

	# --- un carrello spinto da Bruno: qui lo si vede muovere (dalla posizione di B) e resta dove lo lascia --------
	var carrello: Node3D = Gioco.arredi().trova("biancheria_carrello_2")
	var c0 := carrello.global_position
	await a.aspetta(func() -> bool: return mv.movimento("B").get("tipo") == "spinge", 20.0, "Bruno spinge il carrello")
	await a.aspetta(func() -> bool: return carrello.global_position.distance_to(c0) > 0.5, 10.0, "qui il carrello si muove con B")
	await a.aspetta(func() -> bool: return Rete.leggi_stato("mov/arredo/biancheria_carrello_2") is Dictionary and mv.movimento("B").is_empty(),
		10.0, "Bruno lo lascia: la posizione resta nello stato")
	await a.barriera("spinto", 2)
	# --- B portato a braccia da un agente della simulazione ---------------------------------------------------------
	var gb := g_b.global_position
	var ag: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Portatore", "piano": "pt", "x": gb.x + 0.8, "y": gb.z, "dir": 180.0})
	await a.pausa(1.0)
	mv.aggancia("B", {"persona": ag})
	var corpo: Node3D = Gioco.partita().get_node("Popolazione").corpo(ag)
	await a.aspetta(func() -> bool: return g_b.animazione == "portato" and corpo != null and g_b.global_position.distance_to(corpo.global_position) < 1.3,
		6.0, "B è portato dall'agente (posizione e posa dalla rete)")
	await a.barriera("portato", 2)
	mv.libera("B", Mondo.a_mondo("pt", gb.x - 0.6, gb.z, 0.02))
	Sim.togli_persona(ag)
	await a.aspetta(func() -> bool: return g_b.animazione != "portato" and g_b.global_position.distance_to(Mondo.a_mondo("pt", gb.x - 0.6, gb.z, 0.02)) < 0.3,
		6.0, "liberato, B è giù")
	await a.barriera("posato_giu", 2)

	# --- parlare con una guardia: un agente di ronda in sala comune; Bruno gli parla e qui (server) si ferma --------
	# (lo sguardo è spento: qui si guarda solo la chiacchierata)
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	var ronda: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Chiacchierone", "piano": "pt", "x": 16.0, "y": 6.6, "dir": 0.0,
		"base": {"tipo": "ronda", "percorso": "celle_pt"}})
	await a.aspetta(func() -> bool: return int(Sim.persona_id(ronda).get("andatura", 0)) > 0, 10.0, "l'agente di ronda cammina")
	await a.barriera("chiacchiere", 2)
	await a.aspetta(func() -> bool: return not Gioco.chiacchiere.in_corso(ronda).is_empty(), 45.0, "Bruno gli parla: si ferma (Gioco.chiacchiere)")
	# (Sim.persone si aggiorna al giro dopo della simulazione)
	await a.aspetta(func() -> bool: return Sim.persona_id(ronda).get("trattenuto", false) and String(Gioco.chiacchiere.in_corso(ronda).get("chi", "")) == "B",
		2.0, "trattenuto dalla simulazione, la chiacchierata è con B")
	await a.barriera("chiacchierato", 2)
	await a.aspetta(func() -> bool: return Gioco.chiacchiere.in_corso(ronda).is_empty() and not Sim.persona_id(ronda).get("trattenuto", false),
		6.0, "Bruno se ne va: la chiacchierata finisce, l'agente riparte")
	await a.barriera("ripartito", 2)
	Sim.togli_persona(ronda)
	Gioco.sguardo.filtro_osservatori = Callable()

	# --- lo stato per chi entra a metà ----------------------------------------------------------------------------
	o.crea("piede_di_porco", {"a": "mano", "chi": "A"}, "leva_tardi")
	o.sposta("fermaporta", {"a": "porta", "porta": "s:7"})
	# l'officina: il martello tolto dal pannello e posato sul banco 3, un listello a terra (chi entra trova la sagoma vuota)
	o.sposta("martello", {"a": "dentro", "in": "officina_banco_3"})
	o.sposta("listello_2", {"a": "terra", "pos": Mondo.a_mondo("pt", 18.0, 39.5, 0.0), "rot": 0.4})
	await a.aspetta(func() -> bool: return Gioco.porte.aperta("s:7"), 3.0, "il fermaporta tiene aperta la porta del generatore")
	await a.aspetta(func() -> bool: return not Gioco.porte.aperta("pt:33"), 4.0, "e la porta del cortile si è richiusa")
	a.scrivi("pronto_tardi", "")
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 3, 40.0, "entra Carla")
	await a.barriera("visto", 3, 120.0)
	a.controlla(o.posto("leva_tardi").get("chi", "") == "A", "alla fine la leva è ancora in mano ad A")
	a.controlla(carrello.global_position.distance_to(c0) > 0.5, "il carrello è ancora dove l'ha lasciato Bruno")
	await a.barriera("fine", 3)
	await a.pausa(1.0)
