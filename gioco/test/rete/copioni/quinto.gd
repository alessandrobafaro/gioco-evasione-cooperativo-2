extends RefCounted
## Copione di Ezio, il quinto: prova a entrare quando ci sono già quattro giocatori e deve essere rifiutato con un
## motivo leggibile.


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	await a.aspetta(func() -> bool: return a.conta_file("b.dentro.") >= 4, 60.0, "i quattro sono dentro")
	var entrata: String = a.arg.get("entrata", "")
	rete.entra(a.leggi("codice") if entrata == "codice" else entrata, "Ezio")
	await a.aspetta(func() -> bool: return not a.fallimenti.is_empty(), 15.0, "il server mi rifiuta")
	if not a.fallimenti.is_empty():
		a.controlla("piena" in String(a.fallimenti[0]), "rifiutato perché la partita è piena: %s" % a.fallimenti[0])
	a.controlla(not rete.in_sessione() and not rete.in_collegamento() and rete.giocatori.is_empty(), "dopo il rifiuto è tutto chiuso")
	a.controlla(a.stati_cambiati.is_empty() and a.entrati.is_empty(), "non ho ricevuto niente della partita")
	await a.barriera("quinto", 5)
