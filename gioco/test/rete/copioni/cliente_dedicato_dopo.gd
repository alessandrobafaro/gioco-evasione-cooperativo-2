extends RefCounted
## Copione di Ugo: entra nel server dedicato dopo che Fabio e Gina sono usciti e il server, rimasto vuoto a partita
## iniziata, è tornato da solo in sala d'attesa (prova_multi.sh lo avvia con --attesa-vuoto 3). Trova una sala pulita,
## è il capo e fa partire una partita nuova da solo.


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	rete.entra(a.arg.get("entrata", ""), "Ugo")
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "il server dedicato mi accetta")
	a.controlla(not rete.partita_in_corso, "il server è tornato in sala d'attesa")
	a.controlla(rete.stato.is_empty() and rete.giocatori.size() == 1, "sala pulita: niente stato vecchio, sono solo")
	a.controlla(rete.capo == rete.mio_id() and rete.posso_iniziare(), "sono il capo e posso iniziare")
	a.controlla(rete.peer_di("A") == 0 and rete.peer_di("B") == 0, "i personaggi della partita vecchia sono liberi")
	rete.inizia_partita()
	await a.aspetta(func() -> bool: return a.in_partita(), 15.0, "la partita nuova parte")
	a.controlla(rete.mio_personaggio() == "A", "chi non sceglie riceve il primo libero (%s)" % rete.mio_personaggio())
	await a.pausa(1.0)
	rete.torna_al_menu()
	await a.pausa(0.5)
