extends Node
## Chi prende il controllo di un personaggio (entrando a partita iniziata, o con Tab su uno libero) si mette dove il
## personaggio sta davvero: lo stato che arriva dal server per il proprio personaggio vale appena preso il controllo
## (Giocatore.applica_stato_rete, per Giocatore.PRENDI_STATO secondi), dopo no.
## Uso: strumenti/prova.sh res://test/rifinitura/prova_giocatore_stato.tscn

var errori: PackedStringArray = []


func ok(cond: bool, cosa: String) -> void:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)


func aspetta(secondi: float) -> void:
	await get_tree().create_timer(secondi).timeout


func _ready() -> void:
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await aspetta(0.5)
	var giocatori: Node = partita.get_node("Giocatori")
	var a: Giocatore = giocatori.get_node("A")
	var b: Giocatore = giocatori.get_node("B")
	ok(a.controllato_da_me(), "si comincia con A")
	# lo stato «iniziale» del server per A (come _stati_iniziali di Rete per chi entra a partita iniziata)
	var dove := Mondo.a_mondo("pt", 30.0, 6.0, 0.0)
	a.applica_stato_rete([123456, dove, 1.2, 0, 1.0, false, a.aspetto])
	ok(a.global_position.distance_to(dove) < 0.01 and is_equal_approx(a.rotation.y, 1.2), "A si mette dove dice il server (%s)" % a.global_position)
	var cam := a.telecamera()
	await aspetta(0.2)
	ok(cam != null and cam.global_position.distance_to(dove) < 6.0, "e la telecamera lo segue lì")
	# un altro stato per il mio personaggio, dopo: non conta (lo muovo io)
	a.applica_stato_rete([123999, Mondo.a_mondo("pt", 20.0, 6.0, 0.0), 0.0, 0, 1.0, false, a.aspetto])
	ok(a.global_position.distance_to(dove) < 0.3, "un secondo stato del server per il mio personaggio non lo sposta")
	# Tab su B, libero: lo stato che arriva per B appena preso vale
	Rete.chiedi_personaggio("B")
	await aspetta(0.3)
	ok(Rete.mio_personaggio() == "B", "Tab: controllo B")
	var dove_b := Mondo.a_mondo("pt", 33.0, 5.5, 0.0)
	b.applica_stato_rete([200000, dove_b, -0.5, 0, 1.0, true, b.aspetto])
	ok(b.global_position.distance_to(dove_b) < 0.01 and b.accovacciato, "B si mette dove dice il server, accovacciato come là")
	await aspetta(Giocatore.PRENDI_STATO + 0.3)
	b.applica_stato_rete([300000, Mondo.a_mondo("pt", 20.0, 6.0, 0.0), 0.0, 0, 1.0, false, b.aspetto])
	ok(b.global_position.distance_to(dove_b) < 0.3, "passati %.0f s lo stato non conta più" % Giocatore.PRENDI_STATO)
	# A, adesso libero, segue di nuovo gli stati come un personaggio remoto (con l'interpolazione di sempre)
	a.applica_stato_rete([400000, Mondo.a_mondo("pt", 22.0, 6.0, 0.0), 0.0, 0, 1.0, false, a.aspetto])
	await aspetta(0.6)
	ok(a.global_position.distance_to(Mondo.a_mondo("pt", 22.0, 6.0, 0.0)) < 0.2, "A, ora libero, segue gli stati che arrivano")
	print("")
	print("prova_giocatore_stato: " + ("tutto a posto" if errori.is_empty() else "%d errori" % errori.size()))
	get_tree().quit(0 if errori.is_empty() else 1)
