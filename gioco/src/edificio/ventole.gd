extends Node3D
## Le parti che girano sui soffitti: pale dei ventilatori e giranti degli estrattori (modello I7-soffitto).
## Girano piano, ognuno sul suo computer (non passa dalla rete); al buio si fermano.

var parti: Array = []          # [[Node3D, velocità in rad/s]]
var ferme := false


func aggiungi(n: Node3D, velocita: float) -> void:
	parti.append([n, velocita])


func _process(dt: float) -> void:
	if ferme:
		return
	for p in parti:
		var n: Node3D = p[0]
		n.rotation.y = fmod(n.rotation.y + float(p[1]) * dt, TAU)
