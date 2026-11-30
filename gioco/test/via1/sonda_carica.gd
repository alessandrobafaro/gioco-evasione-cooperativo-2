extends Node
## Sonda (non è una prova): apre la partita con la via 1 e stampa che cosa c'è. Uso: strumenti/prova.sh res://test/via1/sonda_carica.tscn


func _ready() -> void:
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await get_tree().create_timer(2.0).timeout
	print("via1: ", Gioco.via1, " passi ", Gioco.via1.passi() if Gioco.via1 else [])
	var ids := []
	for id in Gioco.interazioni._registro:
		if String(id).begins_with("via1"):
			ids.append(id)
	print("interagibili: ", ids)
	print("A12: ", Sim.persona_id(Sim.persona_da_codice("A12")).get("attivita"))
	Sim.ferma()
	get_tree().quit(0)
