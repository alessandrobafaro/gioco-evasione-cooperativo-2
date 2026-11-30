extends Node
## Le zone: la classe di ogni stanza per i quattro personaggi nei luoghi che contano per la via, e la tabella
## riassuntiva (quante stanze per classe, per personaggio). La partita intera aperta da sola.
## Uso: strumenti/prova.sh res://test/gioco_sguardo/prova_zone.tscn

const P := "permesso"
const F := "fuori_posto"
const V := "vietato"

var errori: PackedStringArray = []


func ok(cond: bool, cosa: String) -> void:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)


func _ready() -> void:
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await get_tree().create_timer(0.5).timeout
	ok(Gioco.zone != null and Gioco.giornata != null and Gioco.sguardo != null and Gioco.taccuino != null,
		"i quattro sistemi si sono iscritti in Gioco")
	var Z: Node = Gioco.zone
	# [piano, stanza, A, B, C, D]
	var attesi := [
		["s", "lavanderia", P, P, V, V], ["s", "corr_serv", P, P, V, V], ["s", "scivolo", P, P, V, V],
		["s", "deposito", P, P, V, V], ["s", "pian_s4", P, P, V, V], ["s", "centrale", V, V, V, V],
		["s", "contatori", V, V, V, V], ["s", "generatore", V, V, V, V], ["s", "isolamento", V, V, V, V],
		["pt", "officina", F, F, P, F], ["pt", "corr_d", P, P, P, P], ["pt", "corr_b", P, P, P, P],
		["pt", "sala_comune", P, P, P, P], ["pt", "docce", P, P, P, P], ["pt", "biancheria", P, P, P, P],
		["pt", "cucina", F, F, F, F], ["pt", "dispensa", F, F, F, F], ["pt", "baia", F, F, F, F],
		["pt", "infermeria", V, V, V, V], ["pt", "degenza", V, V, V, V], ["pt", "portineria", V, V, V, V],
		["pt", "atrio", V, V, V, V], ["pt", "corr_d_est", P, P, P, P], ["pt", "corr_c", P, P, P, P],
		["pt", "s4", P, P, F, F], ["pt", "C4", P, P, P, P], ["pt", "cortile", P, P, P, P],
		["p1", "corr_c1", V, V, V, P], ["p1", "corr_d1", V, V, V, P], ["p1", "bussola", V, V, V, P],
		["p1", "ristoro", V, V, V, V], ["p1", "armeria", V, V, V, V], ["p1", "ballatoi", P, P, P, P],
		["p1", "biancheria_p1", F, F, F, P], ["t", "tetto_a", V, V, V, V],
	]
	for r in attesi:
		var visti := []
		for i in 4:
			visti.append(Z.classe_stanza(Gioco.PERSONAGGI[i], r[0], r[1]))
		ok(visti == r.slice(2), "%s %s: %s" % [r[0], r[1], " ".join(visti)])
	# per punto: la stanza giusta anche sul vano di una porta, fuori dalle stanze è vietato
	ok(Z.classe("C", "s", 11.8, 25.0) == V, "C nel corridoio di servizio (11,8, 25): vietato")
	ok(Z.classe("B", "s", 11.8, 25.0) == P, "B nel corridoio di servizio: permesso (con la divisa)")
	ok(Z.classe("A", "pt", 30.0, 50.0) == V, "sulla strada, fuori dalle stanze: vietato")
	var d: Dictionary = Z.descrivi("C", "pt", 20.0, 40.0)
	ok(d["classe"] == P and d["stanza"] == "officina", "C in officina: %s" % [d])
	# senza divisa, al posto di lavoro si è fuori posto
	var b := Gioco.giocatore("B")
	b.imposta_aspetto("M1_Giallo_Propri")
	d = Z.descrivi("B", "s", 5.0, 18.0)
	ok(d["classe"] == F and d["motivo"] == "divisa", "B in lavanderia senza divisa: fuori posto (%s)" % d["perche"])
	b.imposta_aspetto("M1_Giallo_Lavorante")
	# eccezione a partita in corso: D portato in infermeria
	Z.imposta_classe("D", "pt", "infermeria", P, "Ti hanno portato in infermeria")
	await get_tree().process_frame
	ok(Z.classe_stanza("D", "pt", "infermeria") == P and Z.classe_stanza("C", "pt", "infermeria") == V,
		"imposta_classe: D in infermeria è al suo posto, C no")
	Z.togli_classe("D", "pt", "infermeria")
	await get_tree().process_frame
	ok(Z.classe_stanza("D", "pt", "infermeria") == V, "togli_classe: D in infermeria di nuovo vietato")
	# la tabella
	print("\nstanze per classe (piante.json: s, pt, p1, t):")
	for p in Gioco.PERSONAGGI:
		var conti := {P: 0, F: 0, V: 0}
		var per_piano := []
		var t: Dictionary = Z.tabella(p)
		for piano in ["s", "pt", "p1", "t"]:
			var c := {P: 0, F: 0, V: 0}
			for id in t[piano]:
				c[t[piano][id]] += 1
				conti[t[piano][id]] += 1
			per_piano.append("%s %d/%d/%d" % [piano, c[P], c[F], c[V]])
		print("  %s: permesso %d, fuori posto %d, vietato %d   (%s)" % [p, conti[P], conti[F], conti[V], ", ".join(per_piano)])
	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	Sim.ferma()
	get_tree().quit(0 if errori.is_empty() else 1)
