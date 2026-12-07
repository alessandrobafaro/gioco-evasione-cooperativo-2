## Plugin dell'editor: registra l'importatore che converte i materiali dei modelli nello stile del fumetto.
@tool
extends EditorPlugin

var _importatore: EditorScenePostImportPlugin


func _enter_tree() -> void:
	_importatore = preload("res://addons/stile_fumetto/importa_fumetto.gd").new()
	add_scene_post_import_plugin(_importatore)


func _exit_tree() -> void:
	remove_scene_post_import_plugin(_importatore)
	_importatore = null
