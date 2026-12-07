extends Node
## I nomi sopra la testa dei compagni (src/ui/schermate/nomi.gd) con la vista isometrica: un compagno su un piano
## sopra quello guardato non ha il nome (quel piano non si disegna); su un piano sotto lo ha solo se lo si vede davvero
## (dal vuoto della sala comune sì, sotto un solaio no); sullo stesso piano dietro un muro il nome resta, sbiadito.
## Poi il fumetto del rimprovero sopra un agente (src/ui/schermate/fumetti.gd): non per il rimproverato, piccolo, a
## capo, e non copre i nomi. Nella partita vera, con la telecamera del giocatore (la prima delle quattro viste).
## Uso: strumenti/prova.sh res://test/rifinitura/prova_nomi.tscn

const SCENE := [
	# nome, A [piano, x, y, verso (gradi di pianta)], C [piano, x, y], D [piano, x, y], C si vede, D si vede
	["dal sotterraneo: C al piano terra sopra, D nel corridoio davanti", ["s", 11.8, 30.0, 270.0], ["pt", 11.8, 22.0], ["s", 11.8, 24.0], false, true],
	["dalla sala comune: C sul ballatoio sopra, D nella sala", ["pt", 18.0, 6.6, 0.0], ["p1", 27.0, 4.4], ["pt", 24.0, 6.0], false, true],
	["dal corridoio dell'Ala B: C in mensa dietro il muro, D al primo piano sopra", ["pt", 11.8, 26.0, 270.0], ["pt", 8.0, 22.0], ["p1", 11.8, 18.0], true, false],
	["dal ballatoio: C in sala comune sotto il vuoto, D in una cella sotto il ballatoio", ["p1", 27.0, 4.4, 0.0], ["pt", 30.0, 5.2], ["pt", 25.2, 2.0], true, false],
]

const Fumetti := preload("res://src/ui/schermate/fumetti.gd")

var errori: PackedStringArray = []


func ok(cond: bool, cosa: String) -> void:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)


func _ready() -> void:
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	for k in 20:
		await get_tree().process_frame
	var trovati := partita.find_children("Nomi", "", true, false)
	ok(not trovati.is_empty(), "ci sono i nomi dei compagni")
	if trovati.is_empty():
		_fine()
		return
	var nomi: Node = trovati[0]
	var rig := TelecameraGiocatore.di()
	for sc in SCENE:
		var a: Array = sc[1]
		var g: Giocatore = partita.get_node("Giocatori/A")
		g.teletrasporta(Mondo.a_mondo(a[0], a[1], a[2]), Mondo.rot_y(a[3]))
		rig.quarto = 0
		rig.salta_al_bersaglio()
		for i in 2:
			var d: Array = sc[2 + i]
			var altro: Giocatore = partita.get_node("Giocatori/" + ["C", "D"][i])
			altro.teletrasporta(Mondo.a_mondo(d[0], d[1], d[2]), Mondo.rot_y(180.0))
		for k in 10:
			await get_tree().process_frame
		nomi.controlla_subito()
		var cam := get_viewport().get_camera_3d()
		var c: Giocatore = partita.get_node("Giocatori/C")
		var d: Giocatore = partita.get_node("Giocatori/D")
		var vc: bool = nomi.si_vede(c, cam)
		var vd: bool = nomi.si_vede(d, cam)
		ok(vc == sc[4] and vd == sc[5], "%s: nome di C %s, di D %s (A al piano %s, C al %s, D al %s)" % [sc[0],
			"sì" if vc else "no", "sì" if vd else "no", g.piano(), c.piano(), d.piano()])
	await _fumetti(partita, nomi, rig)
	_fine()


## Il fumetto del rimprovero sopra un agente nella sala comune, con C e D poco dietro di lui (i loro nomi sono proprio
## dove andrebbe il fumetto): per chi guarda c'è, a capo, piccolo, sopra la testa dell'agente, senza coprire i nomi;
## per il rimproverato (qui A, il mio personaggio) no.
func _fumetti(partita: Node, nomi: Node, rig: TelecameraGiocatore) -> void:
	var trovati := partita.find_children("Fumetti", "", true, false)
	ok(not trovati.is_empty(), "ci sono i fumetti")
	if trovati.is_empty():
		return
	var fumetti: Node = trovati[0]
	var ag: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Ag. Prova", "piano": "pt", "x": 23.0, "y": 6.6, "dir": 180.0})
	var t0 := Time.get_ticks_msec()
	while (Sim.persona_id(ag).is_empty() or not Sim.persona_id(ag).get("visibile", false)) and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
	var g: Giocatore = partita.get_node("Giocatori/A")
	g.teletrasporta(Mondo.a_mondo("pt", 19.5, 6.6), Mondo.rot_y(0.0))
	rig.salta_al_bersaglio()
	(partita.get_node("Giocatori/C") as Giocatore).teletrasporta(Mondo.a_mondo("pt", 24.4, 6.75), Mondo.rot_y(180.0))
	(partita.get_node("Giocatori/D") as Giocatore).teletrasporta(Mondo.a_mondo("pt", 25.5, 6.2), Mondo.rot_y(180.0))
	for k in 10:
		await get_tree().process_frame
	var frase := "Ehi! L'estintore non è un giocattolo! In cella, subito!"
	Gioco.scena.call("_fumetto", ag, frase, 10.0, "A")
	await get_tree().process_frame
	fumetti.controlla_subito()
	var cam := get_viewport().get_camera_3d()
	ok(fumetti.disposti(cam).is_empty(), "il rimproverato (A, il mio) non ha il fumetto sopra l'agente")
	Gioco.scena.call("_fumetto", ag, frase, 10.0, "B")
	await get_tree().process_frame
	nomi.controlla_subito()
	fumetti.controlla_subito()
	var tutti: Array = fumetti.disposti(cam)
	ok(tutti.size() == 1 and String(tutti[0]["testo"]) == frase, "per gli altri (B è il rimproverato) il fumetto c'è: %s" % [tutti])
	if tutti.size() != 1:
		return
	var f: Dictionary = tutti[0]
	var r: Rect2 = f["rett"]
	var testa: Vector2 = f["testa"]
	var rett_nomi: Array[Rect2] = nomi.rettangoli(cam)
	var coperti := rett_nomi.filter(func(n: Rect2) -> bool: return n.intersects(r))
	var al_posto := testa.y - Fumetti.PUNTA - r.end.y
	ok(rett_nomi.size() >= 2 and coperti.is_empty(), "il fumetto %s non copre i nomi %s (spostato su di %.0f px)" % [r, rett_nomi, al_posto])
	ok(r.size.x <= Fumetti.LARGHEZZA_MAX + 2.0 * Fumetti.MARGINE.x + 1.0 and r.size.y > 1.6 * float(f["misura"]) + 2.0 * Fumetti.MARGINE.y,
		"è piccolo e va a capo (%.0f × %.0f px, testo a %d px)" % [r.size.x, r.size.y, f["misura"]])
	ok(r.end.y <= testa.y and absf(r.get_center().x - testa.x) < r.size.x, "sta sopra la testa dell'agente (%s, testa a %s)" % [r, testa])
	for n in get_tree().get_nodes_in_group("scena_fumetti"):
		n.free()


func _fine() -> void:
	print("")
	print("prova_nomi: " + ("tutto a posto" if errori.is_empty() else "%d errori" % errori.size()))
	get_tree().quit(0 if errori.is_empty() else 1)
