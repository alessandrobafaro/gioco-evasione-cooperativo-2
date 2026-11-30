class_name SimCompito
extends RefCounted
## Un pezzo di comportamento: è la traduzione di una funzione generatrice del motore JS.
##
## GDScript non ha generatori, e le sue coroutine (await) non si possono fermare da fuori. Qui ogni generatore è un
## oggetto con il suo stato esplicito: `pc` dice da dove riprendere, i campi sono le variabili locali.
## passo() fa un pezzo di lavoro e dice come è andata:
##   RESTA  = `yield`: si ferma fino al prossimo passo della simulazione (riprende da pc);
##   CHIAMA = `yield* figlio`: ha preparato un sotto-compito in `figlio`; quando finisce, il suo valore è in `ricevuto`
##            e passo() viene richiamato subito, nello stesso passo, da pc;
##   FINE   = `return esito`.
## chiudi() è il `finally`: si chiama quando il compito finisce, e anche quando viene interrotto da fuori (la pila
## della persona cambia routine): così una persona interrotta libera sempre il posto prenotato o la fila.

enum { RESTA, FINE, CHIAMA }

var pc := 0
var esito: Variant = null
var figlio: SimCompito = null
var ricevuto: Variant = null


func passo(_M: SimMotore, _a: SimPersona, _b: SimLivello) -> int:
	return FINE


func chiudi(_M: SimMotore, _a: SimPersona) -> void:
	pass


## yield* c, poi si riprende da `dopo`.
func chiama(c: SimCompito, dopo: int) -> int:
	figlio = c
	pc = dopo
	return CHIAMA


## yield, poi si riprende da `dopo`.
func resta(dopo: int) -> int:
	pc = dopo
	return RESTA


## return v
func fine(v: Variant = null) -> int:
	esito = v
	return FINE
