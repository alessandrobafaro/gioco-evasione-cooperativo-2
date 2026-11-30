extends RefCounted
## Copione di Fabio e Gina, che entrano in un server dedicato senza schermo (avviato da prova_multi.sh con
## `-- --server`: è il gioco vero, con la Sim e il Giocatore segnaposto). Fabio entra per primo ed è il capo: solo lui
## può far iniziare. Il server non è un giocatore e i personaggi liberi (C e D) li manda il server.

const Comune := preload("res://test/rete/copioni/comune.gd")


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	var nome: String = a.nome
	if nome == "Gina":
		await a.aspetta(func() -> bool: return a.esiste("dentro.Fabio"), 30.0, "Fabio è entrato per primo")
	rete.entra(a.arg.get("entrata", ""), nome)
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "il server dedicato mi accetta")
	a.scrivi("dentro." + nome, "")
	await a.barriera("dentro", 2)
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 2, 10.0, "siamo in due")
	a.controlla(rete.dedicato() and not rete.giocatori.has(1), "il server è dedicato e non è un giocatore")
	a.controlla(rete.capo == a.id_di("Fabio"), "il capo è Fabio")
	a.controlla(rete.posso_iniziare() == (nome == "Fabio"), "solo il capo può iniziare")

	rete.chiedi_personaggio("A" if nome == "Fabio" else "B")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == ("A" if nome == "Fabio" else "B"), 10.0, "ho il mio personaggio")
	await a.aspetta(func() -> bool: return rete.peer_di("A") != 0 and rete.peer_di("B") != 0, 10.0, "A e B presi")
	a.controlla(rete.peer_di("C") == 0 and rete.peer_di("D") == 0 and rete.giocatore_di(1) == "", "il server non controlla personaggi")
	await a.barriera("scelti", 2)
	if nome == "Gina":
		rete.inizia_partita()
		await a.pausa(1.5)
		a.controlla(not rete.partita_in_corso, "chi non è il capo non fa iniziare")
	await a.barriera("prova_inizio", 2)
	if nome == "Fabio":
		rete.inizia_partita()
	await a.aspetta(func() -> bool: return a.in_partita(), 15.0, "la partita parte")
	await a.barriera("in_partita", 2)
	await Comune.movimento(a, 2)
	for p in ["C", "D"]:
		var n: Node3D = a.nodo(p)
		a.controlla(n.applicati > 0 and n.position.distance_to(a.partenza(p)) < 0.05,
			"%s libero: lo manda il server (%d stati) ed è al suo posto" % [p, n.applicati])
	# il server dedicato è il gioco vero: fa girare la Sim vera e manda anagrafe e istantanee vere, che la Sim di questo
	# client (lanciato con --sim-vera) deve saper leggere (le prove fini sulle istantanee restano quelle con la Sim finta)
	await a.aspetta(func() -> bool: return a.sim.persone.size() >= 40, 15.0, "arrivano anagrafe e istantanee della Sim vera")
	var m0: float = a.sim.minuto()
	await a.pausa(2.0)
	a.controlla(a.sim.persone.size() >= 40 and a.sim.minuto() > m0, "persone %d, l'ora di gioco avanza (%s)" % [a.sim.persone.size(), a.sim.ora()])
	await a.barriera("controllati", 2)

	if nome == "Fabio":
		rete.torna_al_menu()
		await a.pausa(0.5)
	else:
		await a.aspetta(func() -> bool: return rete.giocatori.size() == 1 and rete.peer_di("A") == 0, 15.0, "Fabio esce e A torna libero")
		a.controlla(rete.capo == rete.mio_id(), "ora il capo sono io")
		rete.torna_al_menu()
