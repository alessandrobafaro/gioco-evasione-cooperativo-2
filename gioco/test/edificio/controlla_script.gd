extends SceneTree
## Carica uno per uno gli script del modulo edificio e dice quali non si compilano (con gli autoload presenti).
## Uso: strumenti/prova.sh res://test/edificio/controlla_script.gd


func _initialize() -> void:
	_via()


func _via() -> void:
	await process_frame
	var errori := 0
	for cartella in ["res://src/edificio/", "res://test/edificio/"]:
		for f in DirAccess.get_files_at(cartella):
			if not f.ends_with(".gd") or f.begins_with("controlla"):
				continue
			var s = ResourceLoader.load(cartella + f, "", ResourceLoader.CACHE_MODE_IGNORE)
			var ok: bool = s != null and s is GDScript and (s as GDScript).can_instantiate()
			if not ok:
				print("NON SI COMPILA: ", cartella + f)
				errori += 1
	print("script controllati, errori: ", errori)
	quit(1 if errori else 0)
