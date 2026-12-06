class_name SimLivello
extends RefCounted
## Un elemento della pila di comportamenti di una persona (il `b` del motore JS): in fondo la routine decisa
## dall'orario (prio 0), sopra le interruzioni (curiosità 2, rumore 3, visite 4) e gli ordini della regia.
## Dentro c'è la sua piccola pila di chiamate (i generatori annidati del JS, uno sopra l'altro).

var nome := ""
var etichetta := ""
var prio := 0
var chiave := ""
var morbido := false
var reagisce := true
var compito: Dictionary = {}
var stop := false
var stop_at := 0.0
var prossima: Dictionary = {}
var fatto := false
var riavvia := false
var tappa := -1               # la ronda segna qui la tappa verso cui va (b.tappa del JS)
var affaccio := ""            # la ronda segna qui la porta della stanza in cui si affaccia (dall'arrivo davanti alla
                              # porta al ritorno lì; solo nella variante del gioco, SimVariante punto 9)
var ordine := false           # è un ordine della regia (finito o annullato, si emette ordine_finito)
var chiamate: Array[SimCompito] = []


func _init(radice: SimCompito = null) -> void:
	if radice:
		chiamate.append(radice)


## gen.next(): fa girare i compiti finché uno si ferma. Restituisce true quando il comportamento è finito.
func avanza(M: SimMotore, a: SimPersona) -> bool:
	while not chiamate.is_empty():
		var c: SimCompito = chiamate[chiamate.size() - 1]
		var r := c.passo(M, a, self)
		if r == SimCompito.RESTA:
			return false
		if r == SimCompito.CHIAMA:
			chiamate.append(c.figlio)
			c.figlio = null
			continue
		chiamate.pop_back()
		c.chiudi(M, a)
		if not chiamate.is_empty():
			chiamate[chiamate.size() - 1].ricevuto = c.esito
	return true


## gen.return(): ferma il comportamento dove si trova; i `finally` girano dal più interno al più esterno.
func termina(M: SimMotore, a: SimPersona) -> void:
	while not chiamate.is_empty():
		var c: SimCompito = chiamate.pop_back()
		c.chiudi(M, a)
