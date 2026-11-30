extends Node
## Prova d'integrazione: la partita intera aperta da sola (server locale, giocatore A).
## Il giocatore vero cammina nel carcere vero, la simulazione gira, una porta si apre passando da Rete.
## Uso: strumenti/prova.sh res://test/integrazione/prova_partita.tscn

var errori: PackedStringArray = []


func ok(cond: bool, cosa: String) -> void:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)


func aspetta(secondi: float) -> void:
	await get_tree().create_timer(secondi).timeout


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	print("partita costruita in %d ms" % (Time.get_ticks_msec() - t0))
	await aspetta(0.5)
	var giocatori: Node = partita.get_node("Giocatori")
	var edificio: Node = partita.get_node("Edificio")
	for p in ["A", "B", "C", "D"]:
		ok(giocatori.get_node_or_null(p) is Giocatore, "esiste il giocatore %s" % p)
	var a: Giocatore = giocatori.get_node("A")
	ok(Rete.mio_personaggio() == "A", "da soli si controlla A (%s)" % Rete.mio_personaggio())
	ok(a.controllato_da_me(), "A è controllato da me")
	ok(a.piano() == "pt" and absf(a.global_position.y) < 0.15, "A è a terra al piano terra (y %.2f)" % a.global_position.y)
	ok(Mondo.stanza("pt", a.pianta().x, a.pianta().y).get("id", "") == "sala_comune", "A parte dalla sala comune")
	ok(a.telecamera() != null and a.telecamera().current, "la telecamera segue A")

	# cammina: due secondi in avanti
	var p0 := a.global_position
	Input.action_press("muovi_avanti")
	await aspetta(2.0)
	Input.action_release("muovi_avanti")
	await aspetta(0.3)
	var fatto := Vector2(a.global_position.x - p0.x, a.global_position.z - p0.z).length()
	ok(fatto > 1.5, "A ha camminato %.2f m in 2 s" % fatto)
	ok(absf(a.global_position.y) < 0.15, "ed è rimasto sul pavimento (y %.2f)" % a.global_position.y)

	# la simulazione gira (il server locale la avvia) e la popolazione ha i suoi corpi
	if not Sim.attiva:
		Sim.avvia(3)
	var m0: float = Sim.minuto()
	await aspetta(2.0)
	ok(Sim.persone.size() >= 50, "persone nella simulazione: %d" % Sim.persone.size())
	ok(Sim.minuto() > m0, "l'ora di gioco avanza (%s)" % Sim.ora())
	var corpi := 0
	for n in partita.get_node("Popolazione").get_children():
		if n is Personaggio or n.find_child("*", false, false) != null:
			corpi += 1
	ok(corpi >= 40, "corpi in scena nella Popolazione: %d" % corpi)

	# cambio di personaggio: da soli si passa a B
	a.chiedi_prossimo_personaggio()
	await aspetta(0.5)
	ok(Rete.mio_personaggio() == "B", "con il cambio si controlla B (%s)" % Rete.mio_personaggio())
	ok(giocatori.get_node("B").controllato_da_me() and not a.controllato_da_me(), "B è mio, A è fermo")

	# una porta si apre passando dallo stato condiviso
	var portone: Porta = edificio.porta("pt:17")
	ok(portone != null and not portone.aperta, "il portone c'è ed è chiuso")
	Rete.imposta_stato("porta/pt:17", true)
	await aspetta(1.2)
	ok(portone.aperta, "Rete.imposta_stato(\"porta/pt:17\", true) apre il portone")

	# il buio
	partita.imposta_buio(true)
	await aspetta(0.2)
	ok(Stile.buio() and edificio.buio, "Partita.imposta_buio(true) fa buio in Stile e in Edificio")

	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	Sim.ferma()
	get_tree().quit(0 if errori.is_empty() else 1)
