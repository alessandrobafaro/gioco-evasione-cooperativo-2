extends RefCounted
## Le telecamere di ogni piano (piante.json, `telecamere`): un nodo per ciascuna nel gruppo "telecamere", con il
## modello I1 appeso al muro che le sta alle spalle. Sui tetti i coni delle piante sono le due altane e il faro.

const C = preload("res://src/edificio/costruttore.gd")
const R = preload("res://src/edificio/rettangoli.gd")
const Telecamera = preload("res://src/edificio/telecamera_tvcc.gd")

const ALTEZZA := 2.75             # dal pavimento, sotto il soffitto da 3,20


static func prepara(_ctx: C) -> void:
	pass


static func costruisci(ctx: C) -> void:
	for piano in C.PIANI:
		var lista: Array = ctx.pianta(piano).get("telecamere", [])
		for i in lista.size():
			_telecamera(ctx, piano, i, lista[i])


static func _telecamera(ctx: C, piano: String, i: int, d: Array) -> void:
	var t := Telecamera.new()
	t.name = "Telecamera_%s_%d" % [piano, i]
	t.piano = piano
	t.indice = i
	t.x = float(d[0])
	t.y = float(d[1])
	t.direzione = float(d[2])
	t.portata = float(d[3])
	t.apertura = float(d[4])
	var q := ctx.quota(piano)
	var dir := Vector2(cos(deg_to_rad(t.direzione)), sin(deg_to_rad(t.direzione)))
	var rot := -deg_to_rad(t.direzione) - PI / 2.0          # Mondo.rot_y: il -Z del nodo guarda la direzione
	if piano == "t":
		var altane := [Vector2(1.8, 1.8), Vector2(52.2, 42.2)]
		t.tipo = "faro"
		for a: Vector2 in altane:
			if a.distance_to(Vector2(t.x, t.y)) < 2.5:
				t.tipo = "altana"
		t.position = Vector3(t.x, q + (2.05 if t.tipo == "altana" else 1.3), t.y)
		t.rotation.y = rot
	else:
		# il muro alle spalle: si cammina all'indietro finché si entra in un muro
		var muro := Vector2(t.x, t.y)
		var trovato := false
		var passo := 0.0
		while passo < 1.2 and not trovato:
			var p := Vector2(t.x, t.y) - dir * passo
			for m in ctx.pianta(piano).get("muri", []):
				if R.contiene(R.da_array(m), p.x, p.y):
					trovato = true
					break
			if not trovato:
				muro = p
			passo += 0.02
		if not trovato:
			muro = Vector2(t.x, t.y)       # niente muro alle spalle (vano, cancello): resta dove dice la pianta
		t.position = Vector3(muro.x, q + ALTEZZA, muro.y)
		t.rotation.y = rot
		var m3 := ctx.modello("I1-telecamera", "I1_Staffa")
		if m3:
			m3.name = "Modello"
			t.add_child(m3)
			var testa := m3.find_child("I1_Testa", true, false) as Node3D
			if testa:
				testa.rotation.x = deg_to_rad(-25.0)
	t.add_to_group("telecamere")
	ctx.gruppo(piano, "Telecamere").add_child(t)
	# appesa al muro sotto il soffitto: una scatola che vede solo la telecamera del giocatore (vedi soffitti.gd)
	if piano != "t" and t.get_node_or_null("Modello"):
		ctx.ingombro_telecamera(piano, t.global_transform * C.ingombro_nodo(t))
