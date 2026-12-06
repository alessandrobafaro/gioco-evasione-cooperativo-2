extends RefCounted
## Quello che hanno in comune i copioni della prova in rete degli arredi che cambiano con l'ora (prova_tempo_rete.sh):
## le note di quello che si vede su questo computer (orologi, lavagna, cartelli del pavimento bagnato) e il confronto
## con le note degli altri.

const NOMI := ["Anna", "Bruno", "Carla"]
const BREVE := 60.0                # secondi: il cartello che asciuga mentre tutti guardano


static func tempo(a: Object) -> Node:
	return a.get_first_node_in_group("tempo_arredi")


## Le note di questo computer, adesso.
static func note(a: Object) -> Dictionary:
	var t := tempo(a)
	if t == null:
		return {}
	t.call("_aggiorna")
	return {"minuto": int(t.lancette_mostrate().get("minuto", -1)), "sim": Sim.minuto(), "menu": t.menu_mostrato(),
		"cartelli": t.cartelli_mostrati(), "stato": Rete.leggi_stato("decori/bagnato", []), "lancette": lancette_giuste(t)}


## Le lancette dei minuti di ogni orologio del piano terra puntano al minuto mostrato?
static func lancette_giuste(t: Node) -> bool:
	var m := int(t.lancette_mostrate().get("minuto", -1))
	var gradi := float(posmod(m, 60)) * 6.0
	var tutte: Array = t.lancette_di("pt", "minuti")
	for xf: Transform3D in tutte:
		var davanti := (xf.basis * Vector3.BACK).normalized()
		var destra := (-davanti).cross(Vector3.UP).normalized()
		var attesa := Vector3.UP * cos(deg_to_rad(gradi)) + destra * sin(deg_to_rad(gradi))
		if (xf.basis * Vector3.UP).normalized().dot(attesa) < 0.995:
			return false
	return not tutte.is_empty()


static func scrivi(a: Object, giro: String) -> void:
	var n := note(a)
	a.nota("note %s: minuto %s (sim %.1f), lavagna %s, cartelli %s" % [giro, n.get("minuto"), n.get("sim", 0.0), n.get("menu"), n.get("cartelli")])
	a.scrivi("note_%s.%s" % [giro, a.nome], JSON.stringify(n))


## Confronta le note di tutti per il giro (dopo la barriera che le aspetta).
static func confronta(a: Object, giro: String, cartelli_attesi: int) -> void:
	var mie: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(a.dir).path_join("note_%s.%s" % [giro, a.nome])))
	a.controlla(mie.get("lancette", false), "%s: le lancette puntano al minuto che mostrano" % giro)
	a.controlla(absf(float(mie["minuto"]) - float(mie["sim"])) <= 2.0, "%s: gli orologi seguono la simulazione (%s, %.1f)" % [giro, mie["minuto"], mie["sim"]])
	a.controlla((mie["cartelli"] as Array).size() == cartelli_attesi, "%s: si vedono %d cartelli del pavimento bagnato (%s)" % [giro, cartelli_attesi, mie["cartelli"]])
	a.controlla(str(mie["cartelli"]) == str(mie["stato"] if mie["stato"] != null else []), "%s: i cartelli disegnati sono quelli dello stato" % giro)
	for altro in NOMI:
		if altro == a.nome:
			continue
		var f := String(a.dir).path_join("note_%s.%s" % [giro, altro])
		if not FileAccess.file_exists(f):
			a.controlla(false, "%s: ci sono le note di %s" % [giro, altro])
			continue
		var sue: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f))
		a.controlla(str(sue["cartelli"]) == str(mie["cartelli"]), "%s: %s vede gli stessi cartelli" % [giro, altro])
		a.controlla(sue["menu"] == mie["menu"], "%s: %s vede la stessa lavagna (%s)" % [giro, altro, sue["menu"]])
		a.controlla(absf(float(sue["minuto"]) - float(mie["minuto"])) <= 2.0, "%s: %s vede la stessa ora sugli orologi (%s e %s)" % [giro, altro, sue["minuto"], mie["minuto"]])
