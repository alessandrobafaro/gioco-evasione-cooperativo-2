extends Node3D
## Montacarichi delle merci fra la baia di carico (piano terra) e il sotterraneo: un vano con una piattaforma.
## La piattaforma è un AnimatableBody3D: chi ci sta sopra viene portato su e giù. Parte al piano terra.
## Chi lo chiama (e da dove si può chiamare) lo decide il modulo gioco: qui c'è solo `vai(piano)`.

signal arrivato(piano: String)

const Fusore = preload("res://src/edificio/fusore.gd")
const T = preload("res://src/edificio/tavolozza.gd")
const QUOTA := {"s": -3.5, "pt": 0.0}

var vano := Rect2(8.5, 40.7, 2.2, 3.1)
var piano := "pt"
var tempo := 12.0                 # secondi per un piano (come in piante.json)
var in_moto := false
var piattaforma: AnimatableBody3D
var _tween: Tween


func costruisci() -> void:
	piattaforma = AnimatableBody3D.new()
	piattaforma.name = "Piattaforma"
	piattaforma.sync_to_physics = true
	piattaforma.collision_layer = 1 | 32
	piattaforma.collision_mask = 0
	piattaforma.set_meta("categoria", "montacarichi")
	add_child(piattaforma)
	var c := vano.get_center()
	piattaforma.position = Vector3(c.x, QUOTA[piano], c.y)
	var w := vano.size.x - 0.1
	var d := vano.size.y - 0.1
	# piano di lamiera, bordo giallo, sponde basse sui tre lati chiusi (la porta è a ovest)
	var f := Fusore.new()
	f.scatola(Vector3(-w / 2, -0.15, -d / 2), Vector3(w / 2, 0, d / 2), {"su": T.mat("acciaio_zincato"), "giu": T.mat("ferro_scuro"), "lati": T.mat("giallo_sicurezza")})
	f.scatola(Vector3(-w / 2, 0, -d / 2), Vector3(w / 2, 0.9, -d / 2 + 0.05), T.mat("grigio_armadio"))
	f.scatola(Vector3(-w / 2, 0, d / 2 - 0.05), Vector3(w / 2, 0.9, d / 2), T.mat("grigio_armadio"))
	f.scatola(Vector3(w / 2 - 0.05, 0, -d / 2), Vector3(w / 2, 0.9, d / 2), T.mat("grigio_armadio"))
	f.scatola(Vector3(-w / 2, 0.001, -d / 2), Vector3(-w / 2 + 0.12, 0.004, d / 2), T.mat("giallo_sicurezza"))
	f.costruisci(piattaforma, "Mesh_piattaforma")
	Stile.applica(piattaforma)
	_forma(Vector3(0, -0.075, 0), Vector3(w, 0.15, d))
	_forma(Vector3(0, 0.45, -d / 2 + 0.025), Vector3(w, 0.9, 0.05))
	_forma(Vector3(0, 0.45, d / 2 - 0.025), Vector3(w, 0.9, 0.05))
	_forma(Vector3(w / 2 - 0.025, 0.45, 0), Vector3(0.05, 0.9, d))


func _forma(p: Vector3, s: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = s
	cs.shape = b
	cs.position = p
	piattaforma.add_child(cs)


## Manda la piattaforma al piano ("s" o "pt"). Ci mette `tempo` secondi.
func vai(p: String) -> void:
	if not QUOTA.has(p) or p == piano and not in_moto:
		return
	if _tween:
		_tween.kill()
	in_moto = true
	var dy := absf(piattaforma.position.y - float(QUOTA[p]))
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(piattaforma, "position:y", float(QUOTA[p]), maxf(0.1, tempo * dy / 3.5)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func():
		piano = p
		in_moto = false
		arrivato.emit(p))


## Sposta subito la piattaforma (per chi entra in partita a metà).
func imposta_subito(p: String) -> void:
	if not QUOTA.has(p):
		return
	if _tween:
		_tween.kill()
	piano = p
	in_moto = false
	piattaforma.position.y = QUOTA[p]
