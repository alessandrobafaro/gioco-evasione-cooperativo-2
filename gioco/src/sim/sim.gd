extends Node
## Sim — la simulazione di detenuti, agenti e visitatori. SEGNAPOSTO: lo scrive il modulo Routine. Contratto in ARCHITETTURA.md.

signal registro(minuto: float, testo: String, tipo: String)

var attiva := false
var persone: Array = []        # vedi ARCHITETTURA.md, «Persona»


func minuto() -> float:
	return 6.0 * 60.0 + 50.0


func ora() -> String:
	var m := int(minuto()) % 1440
	return "%02d:%02d" % [m / 60, m % 60]
