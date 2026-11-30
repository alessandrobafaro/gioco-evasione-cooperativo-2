extends Node
## Gioco.oggetti finto per le prove dello sguardo: sequestra(personaggio) toglie dallo stato "inv/<P>" gli oggetti
## rubati (piede di porco, chiavi del tecnico, lassativo) e li restituisce, come farà il sistema vero.

const RUBATI := ["piede_di_porco", "chiavi_tecnico", "lassativo"]

var sequestri: Array = []


func _ready() -> void:
	Gioco.iscrivi("oggetti", self)


func sequestra(personaggio: String) -> Array:
	var inv := Gioco.inventario(personaggio)
	var tolti: Array = []
	if inv.get("mano", "") in RUBATI:
		tolti.append(inv["mano"])
		inv["mano"] = ""
	var tasche: Array = []
	for t in inv.get("tasche", []):
		if t in RUBATI:
			tolti.append(t)
		else:
			tasche.append(t)
	inv["tasche"] = tasche
	Rete.imposta_stato("inv/" + personaggio, inv)
	sequestri.append([personaggio, tolti])
	return tolti
