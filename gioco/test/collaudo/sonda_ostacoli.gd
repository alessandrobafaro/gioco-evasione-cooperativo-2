extends Node
## Sonda (non è una prova): una mappa a caratteri di dove un giocatore urta, attorno a un punto di pianta. Per ogni
## cella da 10 cm si prova un cilindro grande come il giocatore (fra 35 cm e 1,55 m da terra, come piedi.gd): «#» urta,
## «.» libero; «o» il punto chiesto. Serve a capire perché il collaudo a piedi si incastra (scale, porte, arredi).
## Uso: strumenti/prova.sh res://test/collaudo/sonda_ostacoli.tscn -- --piano s --x 9.5 --y 37.5 [--r 2.5] [--porte a]
##      (--porte a: tutte le porte aperte; --quota q: quota del pavimento, se non è quella del piano)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var piano := _arg(a, "--piano", "pt")
	var cx := float(_arg(a, "--x", "10"))
	var cy := float(_arg(a, "--y", "37"))
	var r := float(_arg(a, "--r", "2.5"))
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	for i in 30:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	if _arg(a, "--porte", "") == "a":
		for p: Porta in Gioco.edificio().porte().values():
			if p.piano == piano:
				p.aperta = true
		await get_tree().create_timer(1.0).timeout
	var quota := float(_arg(a, "--quota", str(Mondo.QUOTA[piano])))
	var forma := CylinderShape3D.new()
	forma.radius = Giocatore.RAGGIO - 0.03
	forma.height = 1.2
	var spazio := get_viewport().get_world_3d().direct_space_state
	print("piano %s, quota %.2f, centro %.2f, %.2f; righe = y, colonne = x (passo 10 cm)" % [piano, quota, cx, cy])
	var y := cy - r
	while y <= cy + r + 0.001:
		var riga := "%6.2f " % y
		var x := cx - r
		while x <= cx + r + 0.001:
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = forma
			var pos := Mondo.a_mondo(piano, x, y, 0.0)
			pos.y = quota + 0.95
			q.transform = Transform3D(Basis.IDENTITY, pos)
			q.collision_mask = Mondo.STRATO_MONDO
			var urta := not spazio.intersect_shape(q, 1).is_empty()
			riga += "o" if absf(x - cx) < 0.05 and absf(y - cy) < 0.05 else ("#" if urta else ".")
			x += 0.1
		print(riga)
		y += 0.1
	var xs := "       "
	var x2 := cx - r
	while x2 <= cx + r + 0.001:
		xs += "|" if absf(fmod(x2 + 1000.0, 1.0)) < 0.05 or absf(fmod(x2 + 1000.0, 1.0)) > 0.95 else " "
		x2 += 0.1
	print(xs, "  (| = x intero, da %.1f)" % (cx - r))
	get_tree().quit(0)


func _arg(a: PackedStringArray, nome: String, predefinito: String) -> String:
	return a[a.find(nome) + 1] if nome in a else predefinito
