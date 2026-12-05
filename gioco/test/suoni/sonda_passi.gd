extends SceneTree
## Misura in quali fasi dei cicli di andatura i piedi toccano terra (il punto più basso di ogni piede), per mettere i
## passi a tempo con l'animazione (dati/suoni.json → «passi» → «fasi»). Si lancia da gioco/:
##   godot --headless -s res://test/suoni/sonda_passi.gd
## Stampa, per ogni ciclo, le fasi (0–1) dei minimi della quota di ciascun piede e del primo istante in cui il piede
## arriva a 1 cm dal minimo (il tallone che tocca: è quella che va in suoni.json). Nel modo senza finestra la posa si
## applica solo dopo due fotogrammi: per questo ogni campione aspetta (seek, velocità zero, due process_frame).

const CICLI := ["cammina", "corri", "accovacciato_cammina", "spingi", "porta_in_braccio", "porta_borsa", "corri_urgente", "strofina"]


func _initialize() -> void:
	var scena: PackedScene = load("res://scene/personaggio.tscn")
	var p: Node3D = scena.instantiate()
	root.add_child(p)
	await process_frame
	p.call("imposta_aspetto", "M4_Detenuto_08")
	var sch: Skeleton3D = p.call("scheletro")
	var an: AnimationPlayer = p.call("animatore")
	var piedi := []
	for i in sch.get_bone_count():
		var n := sch.get_bone_name(i)
		if n in ["LeftFoot", "RightFoot", "LeftToes", "RightToes"]:
			piedi.append(i)
	print("ossa dei piedi: ", piedi.map(func(i): return sch.get_bone_name(i)))
	for ciclo in CICLI:
		if not an.has_animation(ciclo):
			print(ciclo, ": manca")
			continue
		var a := an.get_animation(ciclo)
		var lung := a.length
		an.play(ciclo, 0.0)
		an.speed_scale = 0.0
		var n := 120
		var quote := {}
		for b in piedi:
			quote[b] = []
		for k in n:
			an.seek(lung * k / n, true)
			an.speed_scale = 0.0
			await process_frame
			await process_frame
			for b in piedi:
				quote[b].append((sch.global_transform * sch.get_bone_global_pose(b)).origin.y)
		var righe := []
		for b in piedi:
			var q: Array = quote[b]
			var minimo := 1e9
			var kmin := 0
			for k in n:
				if q[k] < minimo:
					minimo = q[k]
					kmin = k
			# il primo istante in cui il piede arriva entro 1 cm dal suo minimo (il tallone che tocca)
			var kt := kmin
			for d in n:
				var k := (kmin - d + n) % n
				if q[k] > minimo + 0.01:
					kt = (k + 1) % n
					break
			righe.append("%s min %.2f tocca %.2f" % [sch.get_bone_name(b), float(kmin) / n, float(kt) / n])
		print("%s (%.2f s): %s" % [ciclo, lung, ", ".join(righe)])
	quit(0)
