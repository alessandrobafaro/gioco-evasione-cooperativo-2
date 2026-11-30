extends SceneTree
## Riscrive la tabella dei permessi delle porte in res://dati/porte.json (voce «porte»), dalle regole di
## regole_porte.gd e dalle eccezioni scritte a mano nello stesso file (voce «eccezioni», che resta com'è).
## Costruisce l'Edificio per avere tutte le porte, botole e sportelli compresi. Va rilanciato quando cambiano piante,
## routine o eccezioni. Uso (dalla cartella gioco/):
##   godot --headless -s res://src/gioco/porte/genera_porte.gd

const RegolePorte := preload("res://src/gioco/porte/regole_porte.gd")
const FILE := "res://dati/porte.json"


func _initialize() -> void:
	await process_frame          # prima gli autoload (Mondo) devono essere nell'albero
	var piante := _json("res://dati/piante.json")
	var routine := _json("res://dati/routine.json")
	var dati := _json(FILE)
	var eccezioni: Dictionary = dati.get("eccezioni", {})
	var e: Node = (load("res://scene/edificio.tscn") as PackedScene).instantiate()
	root.add_child(e)
	var porte: Dictionary = e.call("porte")
	var ids: Array = porte.keys()
	ids.sort_custom(_prima)
	var tabella := {}
	var conto := {}
	for id in ids:
		var v := RegolePorte.voce_porta(porte[id], piante, routine, eccezioni)
		tabella[id] = v
		conto[v["tipo"]] = int(conto.get(v["tipo"], 0)) + 1
	for id in eccezioni:
		if not porte.has(id):
			push_warning("porte.json: eccezione per una porta che non c'è: %s" % id)
	dati["porte"] = tabella
	dati["conteggio"] = conto
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string(_scrivi(dati))
	f.close()
	print("porte.json: %d porte %s" % [tabella.size(), conto])
	e.queue_free()
	quit()


static func _prima(a: String, b: String) -> bool:
	var pa := a.split(":")
	var pb := b.split(":")
	var ordine := ["s", "pt", "p1", "t"]
	if pa[0] != pb[0]:
		return ordine.find(pa[0]) < ordine.find(pb[0])
	if pa[1].is_valid_int() and pb[1].is_valid_int():
		return int(pa[1]) < int(pb[1])
	if pa[1].is_valid_int() != pb[1].is_valid_int():
		return pa[1].is_valid_int()
	return pa[1] < pb[1]


func _json(percorso: String) -> Dictionary:
	if not FileAccess.file_exists(percorso):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	return d if d is Dictionary else {}


## Una porta per riga, così il file si legge e le differenze si vedono.
func _scrivi(dati: Dictionary) -> String:
	var righe := PackedStringArray(["{"])
	var chiavi := ["_nota", "tipi", "conteggio", "eccezioni", "porte"]
	for k in dati:
		if not k in chiavi:
			chiavi.append(k)
	var pezzi := PackedStringArray()
	for k in chiavi:
		if not dati.has(k):
			continue
		var v: Variant = dati[k]
		if (k == "eccezioni" or k == "porte" or k == "tipi") and v is Dictionary:
			var dentro := PackedStringArray()
			var ks: Array = (v as Dictionary).keys()
			if k == "porte":
				ks.sort_custom(_prima)
			for id in ks:
				dentro.append("    %s: %s" % [JSON.stringify(id), JSON.stringify(v[id], "", false)])
			pezzi.append("  %s: {\n%s\n  }" % [JSON.stringify(k), ",\n".join(dentro)])
		else:
			pezzi.append("  %s: %s" % [JSON.stringify(k), JSON.stringify(v, "", false)])
	righe.append(",\n".join(pezzi))
	righe.append("}")
	return "\n".join(righe) + "\n"
