extends Node3D
## Partita — la radice della scena di gioco: mette cielo e luce (Stile) e crea i sistemi delle regole
## (nodi figli di `Regole`, uno per script di SISTEMI che esiste) e le interfacce (scene di INTERFACCE che esistono).
## Ogni sistema si iscrive da sé in Gioco (vedi src/gioco/gioco.gd).

const SISTEMI := [
	"res://src/gioco/giornata.gd", "res://src/gioco/zone.gd", "res://src/gioco/oggetti.gd", "res://src/gioco/porte.gd",
	"res://src/gioco/interazioni.gd", "res://src/gioco/movimenti.gd", "res://src/gioco/sguardo.gd",
	"res://src/gioco/taccuino.gd", "res://src/gioco/via1/via1.gd", "res://src/gioco/scena.gd", "res://src/gioco/chiacchiere.gd",
	"res://src/suoni/suoni_partita.gd",
	"res://src/gioco/lavagna.gd", "res://src/gioco/rumorosi.gd", "res://src/gioco/distrazioni.gd",
	"res://src/gioco/lavoro.gd",            # il posto di lavoro negli orari di lavoro (dati/lavoro.json)
	"res://src/edificio/velo_stanze.gd",    # le stanze in cui non si è (solo disegno, solo dove c'è uno schermo)
]
const INTERFACCE := ["res://src/ui/hud.tscn", "res://src/ui/schermate.tscn", "res://src/ui/mappa.tscn", "res://src/ui/taccuino.tscn"]


func _enter_tree() -> void:
	add_to_group("partita")


func _ready() -> void:
	Rete.respira()
	add_child(Stile.ambiente())
	add_child(Stile.sole())
	var regole := Node.new()
	regole.name = "Regole"
	add_child(regole)
	for percorso in SISTEMI:
		if ResourceLoader.exists(percorso):
			var n := Node.new()
			n.name = percorso.get_file().get_basename().capitalize().replace(" ", "")
			n.set_script(load(percorso))
			regole.add_child(n)
			Rete.respira()
	for percorso in INTERFACCE:
		if ResourceLoader.exists(percorso):
			add_child((load(percorso) as PackedScene).instantiate())
			Rete.respira()
	Rete.stato_cambiato.connect(_su_stato)
	if bool(Rete.leggi_stato("buio", false)):
		imposta_buio(true)


func _su_stato(chiave: String, valore: Variant) -> void:
	if chiave == "buio":
		imposta_buio(bool(valore) if valore != null else false)


## Il buio della via 1: spegne le luci dell'edificio e scurisce l'ambiente. Per farlo su tutti i computer il server
## scrive Rete.imposta_stato("buio", true).
func imposta_buio(si: bool) -> void:
	Stile.imposta_buio(si)
	var e := get_node_or_null("Edificio")
	if e:
		e.imposta_buio(si)
