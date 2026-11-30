extends Node3D
## Partita — la radice della scena di gioco: mette cielo, luce e contorni (Stile) e tiene insieme i moduli.
## Le regole stanno negli altri script di src/gioco/.


func _ready() -> void:
	add_child(Stile.ambiente())
	add_child(Stile.sole())


## Il buio della via 1: spegne le luci dell'edificio e scurisce l'ambiente.
func imposta_buio(si: bool) -> void:
	Stile.imposta_buio(si)
	var e := get_node_or_null("Edificio")
	if e:
		e.imposta_buio(si)
