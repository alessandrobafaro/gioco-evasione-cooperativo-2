## Dopo l'import di ogni scena 3D (.glb, .fbx, ...) converte i materiali nello stile del fumetto con
## Fumetto.applica() (stile/fumetto.gd). Nella finestra Importa c'è l'opzione "fumetto/converti" per spegnerlo
## su un file.
@tool
extends EditorScenePostImportPlugin

const Fumetto := preload("res://stile/fumetto.gd")


func _get_import_options(_percorso: String) -> void:
	add_import_option("fumetto/converti", true)


func _post_process(scena: Node) -> void:
	var converti = get_option_value("fumetto/converti")
	if converti == false:
		return
	var n := Fumetto.applica(scena)
	print("stile fumetto: %d materiali convertiti in %s" % [n, scena.name])
