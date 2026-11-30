extends CharacterBody3D
## Capsula di prova (raggio 0,28, alta 1,75, come il Giocatore): segue una lista di tappe camminando con la
## gravità, oppure sale una scala a pioli. Serve a provare che scale, scivolo, botole e cunicolo si percorrono.
## Ogni tappa è { "p": Vector3 } (cammina fin lì) oppure { "pioli": Vector3 basso, "cima": Vector3 alto }
## (si mette sulla scala e sale finché i piedi non superano la cima) oppure { "aspetta": secondi }.

signal finito(ok: bool)

const VELOCITA := 2.2
const GRAVITA := 9.8

var tappe: Array = []
var k := 0
var nome := ""
var ok := false
var concluso := false
var tempo := 0.0
var tempo_max := 60.0
var fermo := 0.0
var ultimo := Vector3.ZERO
var traccia: PackedVector3Array = []
var motivo := ""
var _attesa := 0.0


func _init() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(46.0)
	var f := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.28
	c.height = 1.75
	f.shape = c
	f.position = Vector3(0, 0.875, 0)
	add_child(f)


func _physics_process(dt: float) -> void:
	if concluso:
		return
	tempo += dt
	if int(tempo * 4.0) != int((tempo - dt) * 4.0):
		traccia.append(global_position)
	if tempo > tempo_max:
		_fine(false, "tempo scaduto alla tappa %d" % k)
		return
	if k >= tappe.size():
		_fine(true, "")
		return
	var t: Dictionary = tappe[k]
	if t.has("aspetta"):
		_attesa += dt
		velocity.x = 0
		velocity.z = 0
		velocity.y -= GRAVITA * dt
		move_and_slide()
		if _attesa >= float(t["aspetta"]):
			_attesa = 0.0
			k += 1
		return
	if t.has("pioli"):
		var basso: Vector3 = t["pioli"]
		var cima: Vector3 = t["cima"]
		# si accosta alla linea della scala, poi sale
		var lato := Vector2(basso.x - global_position.x, basso.z - global_position.z)
		var corr := lato.limit_length(1.0) * 3.0
		velocity = Vector3(corr.x, 1.2, corr.y)
		move_and_slide()
		if global_position.y >= cima.y + 0.06:
			k += 1
		_controlla_fermo(dt)
		return
	var p: Vector3 = t["p"]
	var d := Vector2(p.x - global_position.x, p.z - global_position.z)
	var vicino: float = t.get("raggio", 0.2)
	if d.length() < vicino:
		k += 1
		return
	var v := d.normalized() * VELOCITA
	velocity.x = v.x
	velocity.z = v.y
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITA * dt
	move_and_slide()
	_controlla_fermo(dt)


func _controlla_fermo(dt: float) -> void:
	if global_position.distance_to(ultimo) < 0.02:
		fermo += dt
		if fermo > 3.0:
			_fine(false, "bloccata a %s, tappa %d" % [global_position.snapped(Vector3.ONE * 0.01), k])
	else:
		fermo = 0.0
		ultimo = global_position


func _fine(esito: bool, perche: String) -> void:
	concluso = true
	ok = esito
	motivo = perche
	finito.emit(esito)
