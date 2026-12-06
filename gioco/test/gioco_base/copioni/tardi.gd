extends RefCounted
## Copione di Carla: entra a partita iniziata (quando il server ha scritto `pronto_tardi`) e controlla di trovare
## oggetti, contenitori, porte e movimenti come li hanno lasciati gli altri.


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	await a.aspetta(func() -> bool: return a.esiste("pronto_tardi"), 200.0, "gli altri hanno preparato la partita")
	rete.entra("127.0.0.1:%d" % int(a.porta), "Carla")
	await a.aspetta(func() -> bool: return rete.in_sessione() and rete.partita_in_corso, 20.0, "Carla entra a partita iniziata")
	rete.raggiungi_partita()
	await a.aspetta(func() -> bool: return a.in_partita() and rete.mio_personaggio() != "", 30.0, "la partita si carica e ho un personaggio")
	# questa prova guarda i sistemi di base: la via 1 (i suoi interagibili, l'allarme della botola della portineria) la toglie
	if Gioco.via1:
		Gioco.via1.queue_free()
	await a.pausa(1.5)
	var o: Node = Gioco.oggetti
	var e := Gioco.edificio()
	a.controlla(rete.mio_personaggio() == "C", "ho C (%s)" % rete.mio_personaggio())
	a.controlla(o.posto("leva_tardi").get("chi", "") == "A" and Gioco.inventario("A").get("mano", "") == "piede_di_porco", "A ha in mano il piede di porco")
	a.controlla(Gioco.giocatore("A").oggetto_in_mano() != null, "e lo vedo nella sua mano")
	a.controlla(o.contenuto("biancheria_carrello_1").has("prova_1") and o.nodo("prova_1") != null and o.nodo("prova_1").is_inside_tree(),
		"l'oggetto messo nel carrello è nel carrello e si vede")
	a.controlla(o.posto("fermaporta").get("porta", "") == "s:7" and o.nodo("fermaporta") != null, "il fermaporta è sotto la porta del generatore")
	a.controlla(e.porta("s:7").aperta and Gioco.porte.aperta("s:7"), "che è aperta")
	a.controlla(not Gioco.porte.aperta("pt:33"), "la porta del cortile è chiusa (nello stato: qui può aprirla chi passa)")
	a.controlla(e.porta("pt:botola").aperta, "la botola della portineria è aperta")
	a.controlla(not e.porta("pt:67").aperta, "la porta della biancheria è chiusa")
	a.controlla(o.posto("lontano").get("a") == "terra" and o.nodo("lontano") != null, "l'oggetto lontano è ancora a terra")
	var spinto: Variant = Rete.leggi_stato("mov/arredo/biancheria_carrello_2")
	a.controlla(spinto is Dictionary and Gioco.arredi().trova("biancheria_carrello_2").global_position.distance_to(spinto["pos"]) < 0.01,
		"il carrello spinto da Bruno è dove l'ha lasciato")
	var sagoma: Node3D = Gioco.arredi().trova("officina_sagoma_piede_di_porco")
	a.controlla(sagoma.find_child("D11_PiedeDiPorco", true, false).visible, "il piede di porco della mattina è sul pannello")
	# l'officina: il martello sul banco 3 (il suo posto sul pannello vuoto), gli altri attrezzi al loro posto, un listello a terra
	var banco: Node3D = Gioco.arredi().trova("officina_banco_3")
	var martello: Node3D = o.nodo("martello")
	a.controlla(o.contenuto("officina_pannello_martello").is_empty() and o.contenuto("officina_banco_3").has("martello")
		and martello != null and banco.is_ancestor_of(martello), "il martello è sul banco 3 e il suo posto sul pannello è vuoto")
	var al_posto := 0
	for c in o.contenitori:
		if String(c).begins_with("officina_pannello_") and c != "officina_pannello_martello":
			for id in o.contenuto(c):
				if o.nodo(id) != null and o.nodo(id).is_inside_tree():
					al_posto += 1
	a.controlla(al_posto == 11, "gli altri 11 attrezzi sono sul pannello e si vedono (%d)" % al_posto)
	a.controlla(o.posto("listello_2").get("a") == "terra" and o.nodo("listello_2") != null
		and Mondo.a_pianta(o.nodo("listello_2").global_position).distance_to(Vector2(18.0, 39.5)) < 0.05, "il listello è a terra dove l'ha posato Anna")
	a.controlla(o.contenuto("officina_rastrelliera").size() == 4, "sulla rastrelliera ne restano 4")
	await a.aspetta(func() -> bool: return Gioco.giocatore("B").global_position.distance_to(Mondo.a_mondo("pt", 7.0, 9.6)) < 2.0,
		10.0, "B è nel locale della biancheria, dove l'ha lasciato l'agente")
	a.controlla(not Gioco.giocatore("B").bloccato and Gioco.movimenti.movimento("B").is_empty(), "e non è bloccato")
	await a.barriera("visto", 3, 120.0)
	await a.barriera("fine", 3)
