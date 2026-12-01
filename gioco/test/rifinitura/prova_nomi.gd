extends Node
## I nomi sopra la testa dei compagni (src/ui/schermate/nomi.gd) non si vedono attraverso i solai: un compagno su un
## altro piano ha il nome solo se lo si vede davvero (dal vuoto della sala comune sì, dal sotterraneo no); sullo stesso
## piano dietro un muro il nome resta, sbiadito, come prima. Nella partita vera, con la telecamera del giocatore.
## Uso: strumenti/prova.sh res://test/rifinitura/prova_nomi.tscn

const SCENE := [
	# nome, A [piano, x, y, verso (gradi di pianta), beccheggio], C [piano, x, y], D [piano, x, y], C si vede, D si vede
	["dal sotterraneo: C al piano terra sopra, D nel corridoio davanti", ["s", 11.8, 30.0, 270.0, -0.2], ["pt", 11.8, 22.0], ["s", 11.8, 24.0], false, true],
	["dalla sala comune: C sul ballatoio, D nella sala", ["pt", 18.0, 6.6, 0.0, 0.15], ["p1", 27.0, 4.4], ["pt", 30.0, 6.0], true, true],
	["dal corridoio dell'Ala B: C in mensa dietro il muro, D al primo piano sopra", ["pt", 11.8, 26.0, 270.0, -0.2], ["pt", 7.0, 18.0], ["p1", 11.8, 18.0], true, false],
]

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
		rig.imbardata = Mondo.rot_y(a[3])
		rig.beccheggio = a[4]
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
	_fine()


func _fine() -> void:
	print("")
	print("prova_nomi: " + ("tutto a posto" if errori.is_empty() else "%d errori" % errori.size()))
	get_tree().quit(0 if errori.is_empty() else 1)
