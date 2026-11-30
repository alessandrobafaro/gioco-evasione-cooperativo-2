extends SceneTree
## Carica uno per uno gli script dei sistemi di base (oggetti, interazioni, porte, movimenti, HUD) e delle loro prove,
## e dice quali non si compilano (con gli autoload presenti).
## Uso: strumenti/prova.sh res://test/gioco_base/controlla_script.gd

const CARTELLE := ["res://src/gioco/", "res://src/gioco/oggetti/", "res://src/gioco/interazioni/", "res://src/gioco/porte/",
	"res://src/ui/hud/", "res://test/gioco_base/", "res://test/gioco_base/copioni/"]


func _initialize() -> void:
	_via()


func _via() -> void:
	await process_frame
	var errori := 0
	for cartella in CARTELLE:
		if not DirAccess.dir_exists_absolute(cartella):
			continue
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
