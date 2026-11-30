extends Node
## Stile — l'aspetto da cartone (colori pieni, ombra a bande, contorno nero). SEGNAPOSTO: lo scrive il modulo Giocatore/Stile.
## Contratto: chiunque aggiunga al mondo un modello 3D chiama Stile.applica(radice) una volta, dopo averlo istanziato.


## Sostituisce i materiali dei MeshInstance3D sotto `radice` con quelli da cartone. Qui non fa niente.
func applica(_radice: Node) -> void:
	pass


## Istanzia res://modelli/<nome>.glb (senza estensione) e gli applica lo stile. Restituisce null se manca.
func modello(nome: String) -> Node3D:
	var percorso := "res://modelli/%s.glb" % nome
	if not ResourceLoader.exists(percorso):
		push_warning("Stile: manca il modello %s" % nome)
		return null
	var n: Node3D = (load(percorso) as PackedScene).instantiate()
	applica(n)
	return n
