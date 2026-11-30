extends SceneTree
## Misura i modelli di res://modelli/ e scrive strumenti/arredi/modelli.json, che genera.js usa per mettere gli
## arredi dentro gli ingombri della pianta. Per ogni file e per ogni radice (i kit ne hanno più d'una): l'ingombro
## nello spazio del modello (Godot: X a destra, Y in alto, +Z il davanti), i nodi figli (le parti mobili, la
## biancheria) e quanti triangoli costa.
##
## Uso, dalla cartella gioco/:  godot --headless -s ../strumenti/arredi/misura-modelli.gd


func _misura(n: Node, xf: Transform3D, acc: Dictionary) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var m: Mesh = (n as MeshInstance3D).mesh
		var a: AABB = xf * m.get_aabb()
		acc["aabb"] = a if acc["aabb"] == null else (acc["aabb"] as AABB).merge(a)
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			acc["tri"] += (idx.size() if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			acc["superfici"] += 1
		acc["mesh"] += 1
	for c in n.get_children():
		if c is Node3D:
			_misura(c, xf * (c as Node3D).transform, acc)


func _figli(n: Node, out: Array) -> void:
	for c in n.get_children():
		out.append(String(c.name))
		_figli(c, out)


func _r(v: float) -> float:
	return snappedf(v, 0.001)


func _initialize() -> void:
	var dir := DirAccess.open("res://modelli")
	var nomi: Array[String] = []
	for f in dir.get_files():
		if f.ends_with(".glb"):
			nomi.append(f.get_basename())
	nomi.sort()
	var tutto := {}
	for nome in nomi:
		var scena: Node = (load("res://modelli/%s.glb" % nome) as PackedScene).instantiate()
		var radici := {}
		for c in scena.get_children():
			if not c is Node3D:
				continue
			var acc := {"aabb": null, "tri": 0, "mesh": 0, "superfici": 0}
			_misura(c, Transform3D.IDENTITY, acc)
			var a: AABB = acc["aabb"] if acc["aabb"] != null else AABB()
			var figli := []
			_figli(c, figli)
			radici[String(c.name)] = {
				"min": [_r(a.position.x), _r(a.position.y), _r(a.position.z)],
				"max": [_r(a.end.x), _r(a.end.y), _r(a.end.z)],
				"figli": figli, "tri": acc["tri"], "mesh": acc["mesh"], "superfici": acc["superfici"],
				"trasformata_radice": (c as Node3D).transform != Transform3D.IDENTITY,
			}
		tutto[nome] = radici
		scena.free()
	var percorso := ProjectSettings.globalize_path("res://").path_join("../strumenti/arredi/modelli.json").simplify_path()
	var f := FileAccess.open(percorso, FileAccess.WRITE)
	f.store_string(JSON.stringify(tutto, " ", true))
	f.close()
	print("ok: ", nomi.size(), " modelli → ", percorso)
	quit(0)
