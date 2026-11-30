extends RefCounted
## Pezzi comuni ai copioni della prova a più processi.


## Ognuno porta il suo personaggio al suo bersaglio e intanto guarda arrivare gli altri tre al loro.
static func movimento(a: Object, quanti_giocatori: int) -> void:
	var rete: Node = a.rete
	var mio: String = rete.mio_personaggio()
	if not mio.is_empty():
		a.muovi(mio, a.bersaglio(mio), 1.5)        # senza await: si muove mentre guarda gli altri
	for p in rete.PERSONAGGI:
		if p == mio:
			continue
		if rete.peer_di(p) == 0:
			continue
		await a.vedi_arrivare(p, a.bersaglio(p), 20.0)
	await a.pausa(1.7)
	if not mio.is_empty():
		a.controlla(a.nodo(mio).position.distance_to(a.bersaglio(mio)) < 0.01, "il mio %s è arrivato" % mio)
	await a.barriera("mossi", quanti_giocatori)


## true se tutti e quattro i personaggi sono assegnati a quattro giocatori diversi, tutti presenti.
static func tutti_assegnati(rete: Node) -> bool:
	var visti := {}
	for p in rete.PERSONAGGI:
		var id: int = rete.peer_di(p)
		if id == 0 or visti.has(id) or not rete.giocatori.has(id):
			return false
		visti[id] = true
	return true


## Lo stato che l'ospite imposta nella prova (senza le chiavi tolte).
static func stato_atteso() -> Dictionary:
	return {"prova/porta": true, "prova/dati": {"a": [1, 2, 3], "b": "ciao", "v": Vector3(1, 2, 3)}, "prova/fine": 1}


## Solo le chiavi della prova ("prova/…"): i sistemi delle regole, nella partita, scrivono anche le loro (oggetti,
## inventari, porte).
static func solo_prova(stato: Dictionary) -> Dictionary:
	var out := {}
	for k in stato:
		if String(k).begins_with("prova/"):
			out[k] = stato[k]
	return out


## Controlli sulle istantanee della Sim finta ricevute da un client.
static func controlla_istantanee(a: Object, minimo: int) -> void:
	var sim: Node = a.sim
	await a.aspetta(func() -> bool: return sim.istantanee_ricevute >= minimo, 15.0, "arrivano almeno %d istantanee" % minimo)
	a.controlla(sim.anagrafi_ricevute >= 1 and not sim.istantanea_prima_di_anagrafe, "l'anagrafe arriva prima delle istantanee")
	a.controlla(sim.fuori_ordine == 0, "istantanee in ordine (%d fuori ordine)" % sim.fuori_ordine)
	a.controlla(sim.seme_ricevuto == a.rete.seme and a.rete.seme != 0, "le istantanee vengono dalla Sim avviata con il seme della partita")
	a.nota("istantanee ricevute: %d, anagrafi: %d" % [sim.istantanee_ricevute, sim.anagrafi_ricevute])
	var peer: MultiplayerPeer = a.rete.multiplayer.multiplayer_peer
	if peer is ENetMultiplayerPeer:
		var pp := (peer as ENetMultiplayerPeer).get_peer(1)
		if pp != null:
			var strozzatura := pp.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE)
			a.nota("ENet verso il server: andata e ritorno %d ms, strozzatura %d/32 (limite %d, acc %d, dec %d), perdita %.1f%%" % [
				pp.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME), strozzatura,
				pp.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE_LIMIT),
				pp.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE_ACCELERATION),
				pp.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE_DECELERATION),
				100.0 * pp.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS) / ENetPacketPeer.PACKET_LOSS_SCALE])
			a.controlla(strozzatura >= 32, "ENet non strozza i pacchetti non affidabili (%d/32)" % strozzatura)
