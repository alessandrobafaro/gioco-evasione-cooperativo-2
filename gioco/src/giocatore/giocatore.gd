class_name Giocatore
extends CharacterBody3D
## Giocatore — uno dei quattro detenuti giocabili (A, B, C, D). SEGNAPOSTO: lo scrive il modulo Giocatore (qui cammina e basta).
## Il contratto è in ARCHITETTURA.md. Lo muove chi lo controlla (Rete.controllori[personaggio]); sugli altri computer
## segue lo stato ricevuto dalla rete.

@export var personaggio := "A"

var bersaglio_rete: Array = []


func controllato_da_me() -> bool:
	return Rete.controllori.get(personaggio, 0) == Rete.mio_id()


## Quello che gli altri devono sapere di questo giocatore, in un Array piccolo. Lo legge e lo spedisce Rete.
func stato_rete() -> Array:
	return [position, rotation.y, "fermo"]


## Applica lo stato arrivato dalla rete (solo se non lo controllo io).
func applica_stato_rete(s: Array) -> void:
	bersaglio_rete = s


func _physics_process(dt: float) -> void:
	if controllato_da_me():
		var d := Input.get_vector("muovi_sinistra", "muovi_destra", "muovi_avanti", "muovi_indietro")
		velocity = Vector3(d.x, 0, d.y) * 3.0 + Vector3(0, velocity.y - 9.8 * dt, 0)
		move_and_slide()
	elif bersaglio_rete.size() >= 2:
		position = position.lerp(bersaglio_rete[0], minf(1.0, dt * 12.0))
		rotation.y = lerp_angle(rotation.y, bersaglio_rete[1], minf(1.0, dt * 12.0))
