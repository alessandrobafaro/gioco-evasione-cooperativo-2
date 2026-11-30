extends CharacterBody3D
## Giocatore finto per le prove di rete: stessa interfaccia del contratto (personaggio, controllato_da_me, stato_rete,
## applica_stato_rete) ma senza fisica né input, e applica la posizione ricevuta subito, così le prove possono
## confrontare le posizioni con precisione. L'attore lo mette al posto dello script dei quattro giocatori.

var personaggio := "A"
var applicati := 0
var ultimo: Array = []


func controllato_da_me() -> bool:
	var rete := get_node("/root/Rete")     # niente identificatore Rete: lo script è precaricato da una prova con -s
	return rete.controllori.get(personaggio, 0) == rete.mio_id()


func stato_rete() -> Array:
	return [position, rotation.y, "fermo"]


func applica_stato_rete(a: Array) -> void:
	applicati += 1
	ultimo = a
	if a.size() >= 1 and a[0] is Vector3:
		position = a[0]
	if a.size() >= 2 and a[1] is float:
		rotation.y = a[1]
