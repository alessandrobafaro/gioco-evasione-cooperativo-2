extends SceneTree
## Scrive gioco/dati/macchie-modelli.json: per ogni nodo di modello che dati/arredi.json usa, le ombre di contatto
## delle cose posate dentro il modello (i libri sugli scaffali, le cassette della dispensa, gli oggetti sulle scrivanie)
## e dei pezzi che poggiano sulla sua base (la tastiera e la torre del PC, il pentolone), con la firma (md5) del .glb.
## Il conto lo fa src/arredi/macchie_modelli.gd (lì le regole); Arredi legge il file e rifà da sé il conto dei modelli la
## cui firma non torna. Il file è generato: non si modifica a mano.
##
## Uso, dalla cartella gioco/:  godot --headless -s ../strumenti/arredi/macchie-modelli.gd
## (dopo aver reimportato i modelli cambiati: godot --headless --import)

const MacchieModelli := preload("res://src/arredi/macchie_modelli.gd")
const ARREDI := "res://dati/arredi.json"


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var voci: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARREDI))
	if not voci is Array:
		push_error("macchie-modelli: non leggo %s" % ARREDI)
		quit(1)
		return
	# i nodi usati, per modello
	var usati := {}
	for v in voci:
		var m := String(v.get("modello", ""))
		if m == "":
			continue
		if not usati.has(m):
			usati[m] = {}
		usati[m][String(v.get("nodo", ""))] = true
	var nomi: Array = usati.keys()
	nomi.sort()
	var righe: PackedStringArray = []
	var dentro := 0
	var base := 0
	var di_parti := 0
	for m: String in nomi:
		var nodi: Array = usati[m].keys()
		nodi.sort()
		var esito := MacchieModelli.analizza_modello(m, nodi)
		var parti: PackedStringArray = []
		for nodo: String in nodi:
			var d: Dictionary = esito.get(nodo, {"dentro": [], "base": [], "parti": []})
			dentro += (d["dentro"] as Array).size()
			base += (d["base"] as Array).size()
			for chi in ["dentro", "base"]:
				for r: Array in d[chi]:
					if int(r[-1]) >= 0:
						di_parti += 1
			parti.append("    %s: %s" % [JSON.stringify(nodo), JSON.stringify(d)])
		righe.append("  %s: {\"firma\": %s, \"nodi\": {\n%s\n  }}" % [JSON.stringify(m), JSON.stringify(MacchieModelli.firma(m)), ",\n".join(parti)])
	var testo := "{\"versione\": %d,\n\"voce\": %s,\n\"modelli\": {\n%s\n}}\n" % [MacchieModelli.VERSIONE, JSON.stringify(MacchieModelli.VOCE), ",\n".join(righe)]
	var f := FileAccess.open(MacchieModelli.FILE, FileAccess.WRITE)
	if f == null:
		push_error("macchie-modelli: non scrivo %s" % MacchieModelli.FILE)
		quit(1)
		return
	f.store_string(testo)
	f.close()
	print("macchie-modelli: %d modelli, %d macchie dentro, %d sulla base (%d di parti figlie), %d ms -> %s" % [nomi.size(), dentro, base,
		di_parti, Time.get_ticks_msec() - t0, MacchieModelli.FILE])
	quit(0)
