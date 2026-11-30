extends Node
## Conta che cosa c'è nella scena della partita, per parti: istanze di mesh, superfici, triangoli, luci.
## strumenti/prova.sh res://test/rifinitura/conta_scena.tscn

var _tri := {}


func _ready() -> void:
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await get_tree().process_frame
	var e := partita.get_node("Edificio")
	for piano in e.get_children():
		for g in piano.get_children():
			print("Edificio/%s/%s: %s" % [piano.name, g.name, _conta(g)])
	var ar := partita.get_node("Arredi")
	for piano in ar.get_children():
		print("Arredi/%s: %s" % [piano.name, _conta(piano)])
	print("Popolazione: %s" % _conta(partita.get_node("Popolazione")))
	print("tempi: edificio %.0f ms (unione %.0f ms), arredi %.0f ms" % [e.statistiche.get("tempo_ms", 0.0), e.statistiche.get("unione_ms", 0.0), ar.statistiche.get("tempo_ms", 0.0)])
	get_tree().quit(0)


func _conta(n: Node) -> Dictionary:
	var d := {"mi": 0, "sup": 0, "tri": 0, "luci": 0, "nodi": 0, "multimesh": 0, "ombre": 0, "range": 0}
	_giro(n, d)
	return d


func _giro(n: Node, d: Dictionary) -> void:
	d["nodi"] += 1
	if n is MeshInstance3D and n.mesh:
		d["mi"] += 1
		d["sup"] += n.mesh.get_surface_count()
		d["tri"] += _t(n.mesh)
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			d["ombre"] += 1
		if n.visibility_range_end > 0.0:
			d["range"] += 1
	elif n is MultiMeshInstance3D:
		d["multimesh"] += 1
	elif n is Light3D:
		d["luci"] += 1
	for c in n.get_children():
		_giro(c, d)


func _t(m: Mesh) -> int:
	if _tri.has(m):
		return _tri[m]
	var t := 0
	for i in m.get_surface_count():
		var ni: int = m.surface_get_array_index_len(i)
		t += (ni if ni > 0 else m.surface_get_array_len(i)) / 3
	_tri[m] = t
	return t
