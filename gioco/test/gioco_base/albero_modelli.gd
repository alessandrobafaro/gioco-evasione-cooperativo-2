extends SceneTree
## Stampa l'albero dei nodi di alcuni modelli (serve a scrivere il catalogo degli oggetti e dei contenitori).
## Uso: godot --headless -s res://test/gioco_base/albero_modelli.gd -- [nomi dei modelli]

const MODELLI := ["F17-frigo-ristoro", "B9-carrello-biancheria", "G10-borsa-tecnico", "D11-sagoma-piede-di-porco",
	"G3-lavanderia", "L22-pranzi-frigo", "L15-mazzo-chiavi", "L19-piede-di-porco", "L20-fermaporta", "L21-lassativo",
	"L18-biancheria", "E1-infermeria-letti", "I5-cartelli-via1"]


func _initialize() -> void:
	var nomi: Array = Array(OS.get_cmdline_user_args())
	if nomi.is_empty():
		nomi = MODELLI
	for nome in nomi:
		var s: PackedScene = load("res://modelli/%s.glb" % nome)
		if s == null:
			continue
		var n := s.instantiate()
		print("== ", nome)
		_stampa(n, 1)
		n.free()
	quit()


func _stampa(n: Node, liv: int) -> void:
	for c in n.get_children():
		var extra := ""
		if c is Node3D:
			extra = " pos=%s rot=%s" % [str((c as Node3D).position.snapped(Vector3.ONE * 0.001)), str((c as Node3D).rotation_degrees.snapped(Vector3.ONE * 0.1))]
		if c is MeshInstance3D and (c as MeshInstance3D).mesh:
			var a := (c as MeshInstance3D).mesh.get_aabb()
			extra += " aabb=%s+%s" % [str(a.position.snapped(Vector3.ONE * 0.01)), str(a.size.snapped(Vector3.ONE * 0.01))]
		print("  ".repeat(liv), c.name, " (", c.get_class(), ")", extra)
		if liv < 4:
			_stampa(c, liv + 1)
