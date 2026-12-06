extends Node
## Vetrina degli oggetti in mano agli NPC: persone finte messe nei posti di lavoro veri (edificio e arredi veri, la
## simulazione non gira), ognuna con un allestimento di dati/oggetti_in_mano.json, e le scorte della mensa a numeri
## fissi; poi le foto dagli stessi punti di vista, da guardare a occhio (mani sugli oggetti, scale, quote, rotazioni).
## Uso: strumenti/foto.sh res://test/oggetti_in_mano/foto_vetrina.tscn [-- --prefisso dopo_ --vista mensa,cucina]
## Le immagini vanno in res://foto/vetrina_<prefisso><vista>.png (fuori dal repository).

const VISTE := [
	# nome, piano, occhio x, y, altezza, guarda x, y, altezza
	["mensa_tavoli", "pt", 5.4, 12.9, 1.55, 3.2, 15.2, 0.55],
	["mensa_tavoli_lato", "pt", 1.2, 15.0, 1.5, 3.4, 15.0, 0.6],
	["mensa_banco", "pt", 7.6, 19.0, 1.75, 5.3, 22.0, 0.8],
	["mensa_coda", "pt", 6.6, 20.0, 1.7, 5.0, 21.7, 0.8],
	["mensa_carrello", "pt", 7.4, 17.8, 1.6, 9.6, 20.0, 0.8],
	["mensa_vassoi", "pt", 6.6, 16.0, 1.6, 7.6, 18.4, 0.8],
	["cucina_banco", "pt", 8.8, 23.6, 1.7, 5.5, 22.4, 0.8],
	["cucina", "pt", 5.4, 26.9, 1.6, 5.4, 24.6, 1.0],
	["cucina_lavaggio", "pt", 3.4, 23.1, 1.6, 0.9, 25.0, 0.8],
	["cucina_lavaggio_fronte", "pt", 0.5, 25.4, 1.9, 1.4, 24.2, 0.9],
	["cucina_tavoli", "pt", 6.0, 27.0, 1.9, 3.5, 28.6, 0.9],
	["cucina_preparazione", "pt", 1.6, 28.2, 1.8, 4.0, 28.9, 0.9],
	["baia", "pt", 6.8, 38.6, 1.8, 4.0, 36.2, 0.8],
	["dispensa", "pt", 8.8, 31.0, 1.8, 4.6, 33.0, 0.8],
	["pulizie", "pt", 12.4, 11.2, 1.8, 11.8, 5.5, 0.6],
	["lavanderia", "s", 9.6, 13.0, 1.8, 3.0, 17.0, 0.8],
	["lavanderia_sacco", "s", 4.4, 15.2, 1.6, 6.0, 14.0, 1.1],
	["lavanderia_pulito", "s", 9.6, 17.5, 1.7, 6.5, 19.5, 0.8],
	["biblioteca", "pt", 47.4, 27.6, 1.7, 45.4, 24.4, 0.8],
	["biblioteca_scaffali", "pt", 49.85, 26.4, 1.75, 49.85, 24.2, 1.1],
	["spaccio", "pt", 48.6, 10.7, 1.8, 45.4, 10.6, 0.9],
	["officina_banchi", "pt", 18.0, 40.4, 1.75, 17.4, 42.9, 0.85],
	["officina_materiali", "pt", 16.0, 38.6, 1.8, 14.0, 39.9, 1.0],
	["officina_macchine", "pt", 19.5, 39.6, 1.6, 17.6, 37.0, 0.8],
	["docce", "pt", 6.8, 4.6, 1.7, 9.4, 3.4, 0.9],
	["ristoro", "p1", 46.0, 29.4, 1.5, 48.0, 26.0, 0.6],
]

const PERSONE := [
	# piano, x, y, direzione, posa, andatura, allestimento, stato
	# mensa: i tavoli (pieno, a metà, quasi finito, vuoto; colazione), chi porta il vassoio, chi lo riporta
	["pt", 2.8, 14.25, 90, "seduto", 0, "mangia_pranzo", 0],
	["pt", 3.6, 14.25, 90, "seduto", 0, "mangia_pranzo", 90],
	["pt", 2.8, 15.75, 270, "seduto", 0, "mangia_pranzo", 160],
	["pt", 3.6, 15.75, 270, "seduto", 0, "mangia_pranzo", 240],
	["pt", 2.8, 16.65, 90, "seduto", 0, "mangia_colazione", 20],
	["pt", 3.6, 16.65, 90, "seduto", 0, "mangia_colazione", 200],
	["pt", 7.0, 18.2, 300, "porta_in_braccio", 1, "vassoio_pranzo", 0],
	["pt", 8.3, 17.6, 40, "porta_in_braccio", 1, "vassoio_pranzo", 255],
	["pt", 9.6, 19.3, 90, "fermo", 0, "vassoio_pranzo_al_carrello", 255],
	["pt", 5.3, 21.15, 90, "fermo", 0, "prende_vassoio", 0],
	# cucina
	["pt", 4.6, 22.75, 270, "lavora_in_piedi", 0, "riempie_piatto", 200],
	["pt", 7.7, 22.75, 270, "lavora_in_piedi", 0, "piatto_pulito", 0],
	["pt", 1.3, 23.6, 180, "lavora_in_piedi", 0, "lava_piatti", 60],
	["pt", 1.3, 24.8, 180, "lavora_in_piedi", 0, "lava_pentola", 60],
	["pt", 1.4, 26.35, 180, "lavora_in_piedi", 0, "pila_piatti_sporchi", 0],
	["pt", 4.5, 24.55, 90, "lavora_in_piedi", 0, "cucina", 0],
	["pt", 6.3, 24.55, 90, "lavora_in_piedi", 0, "pulisce", 0],
	["pt", 2.6, 26.9, 0, "porta_in_braccio", 1, "pentola", 0],
	["pt", 3.0, 28.45, 90, "lavora_in_piedi", 0, "taglia", 0],
	["pt", 4.4, 28.45, 90, "lavora_in_piedi", 0, "mangia_pranzo_in_piedi", 120],
	["pt", 7.2, 27.6, 180, "porta_in_braccio", 1, "cassetta_viveri", 0],
	["pt", 3.2, 26.0, 0, "spingi", 1, "carrello_vassoi", 0],
	["pt", 7.0, 24.0, 300, "porta_in_braccio", 1, "pila_piatti_puliti", 0],
	# baia e dispensa
	["pt", 4.2, 36.45, 90, "lavora_in_piedi", 0, "cassa", 0],
	["pt", 5.6, 34.6, 270, "porta_in_braccio", 1, "cassa", 0],
	["pt", 5.2, 32.8, 90, "lavora_in_piedi", 0, "cassa_avanti", 100],
	["pt", 2.8, 37.6, 20, "spingi", 1, "scopa", 0],
	["pt", 1.25, 31.7, 180, "lavora_in_piedi", 0, "cassa_avanti", 200],
	# pulizie
	["pt", 11.8, 6.0, 90, "spingi", 1, "mocio", 0],
	["pt", 11.6, 8.6, 270, "spingi", 1, "secchio_spinto", 0],
	["pt", 11.8, 2.6, 270, "lavora_in_piedi", 0, "secchio_riempie", 100],
	# lavanderia (sotterraneo)
	["s", 1.95, 13.55, 180, "lavora_in_piedi", 0, "carica_lavatrice", 100],
	["s", 5.5, 16.6, 270, "lavora_in_piedi", 0, "stira", 100],
	["s", 6.0, 14.0, 160, "porta_in_braccio", 1, "sacco_spalla", 0],
	["s", 7.4, 19.4, 0, "spingi", 1, "carrello_casse", 0],
	["s", 7.8, 15.4, 90, "porta_in_braccio", 1, "pila_lenzuola", 0],
	# biblioteca
	["pt", 45.3, 23.6, 270, "seduto", 0, "registra", 100],
	["pt", 49.8, 24.2, 0, "lavora_in_piedi", 0, "libro_scaffale", 100],
	["pt", 48.4, 25.4, 330, "porta_in_braccio", 1, "pila_libri", 0],
	["pt", 45.6, 26.4, 90, "seduto", 0, "legge", 100],
	# spaccio
	["pt", 44.5, 10.9, 90, "lavora_in_piedi", 0, "riordina", 100],
	["pt", 46.2, 10.55, 270, "lavora_in_piedi", 0, "consegna", 100],
	["pt", 47.6, 10.4, 180, "porta_in_braccio", 1, "pacco", 0],
	# officina
	["pt", 14.125, 39.625, 180, "lavora_in_piedi", 0, "listello", 0],
	["pt", 15.6, 39.4, 0, "cammina", 1, "listello", 0],
	["pt", 17.125, 37.625, 270, "lavora_in_piedi", 0, "taglia_listello", 100],
	["pt", 16.125, 42.625, 90, "lavora_in_piedi", 0, "banco_falegname", 40],
	["pt", 17.875, 42.625, 90, "lavora_in_piedi", 0, "banco_falegname", 130],
	["pt", 19.625, 42.625, 90, "lavora_in_piedi", 0, "banco_falegname", 220],
	["pt", 20.375, 37.625, 270, "lavora_in_piedi", 0, "pezzo_finito_avanti", 100],
	# docce: con l'asciugamano
	["pt", 9.0, 5.0, 270, "cammina", 1, "asciugamano", 0],
	["pt", 9.7, 3.1, 270, "lavora_in_piedi", 0, "asciugamano", 0],
	# sala ristoro: il portiere a pranzo
	["p1", 47.0, 25.6, 90, "seduto", 0, "coperto_ristoro", 0],
]

const SCORTE := {"pasto": 2, "banco": 3, "piattiPuliti": 30, "carrello": 9, "sporchi": 10}

var _pop: Node3D
var _cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var prefisso := _arg(args, "--prefisso", "")
	var solo := _arg(args, "--vista", "")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	add_child(Stile.ambiente())
	add_child(Stile.sole())
	var mondo := Node3D.new()
	mondo.name = "Mondo3D"
	add_child(mondo)
	for s in ["res://scene/edificio.tscn", "res://scene/arredi.tscn"]:
		mondo.add_child((load(s) as PackedScene).instantiate())
	Sim.persone.clear()
	var id := 1
	for d in PERSONE:
		Sim.persone.append({"id": id, "codice": "F%d" % id, "tipo": "detenuto", "nome": "F%d" % id,
			"aspetto": "M4_Detenuto_%02d" % (1 + id % 12), "piano": d[0], "x": float(d[1]), "y": float(d[2]),
			"dir": float(d[3]), "andatura": int(d[5]), "posa": d[4], "visibile": true, "collegamento": "",
			"progresso": 0.0, "piano_da": "", "piano_a": "", "oggetto": d[6], "oggetto_stato": int(d[7])})
		id += 1
	Sim.set("_scorte_viste", SCORTE.duplicate())
	_pop = (load("res://scene/popolazione.tscn") as PackedScene).instantiate()
	mondo.add_child(_pop)
	Sim.anagrafe_cambiata.emit()
	Sim.aggiornato.emit()
	_cam = Camera3D.new()
	_cam.fov = 60.0
	_cam.near = 0.05
	_cam.far = 200.0
	add_child(_cam)
	_cam.make_current()
	# la camera già sulla prima vista: dall'origine disegnerebbe tutto l'edificio, lentissimo via software
	for v in VISTE:
		if solo == "" or v[0] in solo.split(","):
			_cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
			_cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
			break
	for k in 40:
		await get_tree().process_frame
	# tutte ferme allo stesso istante (i passi a metà, i gesti a metà)
	for c in _pop.get_children():
		if c is Personaggio and c.visible:
			var an := (c as Personaggio).animatore()
			if an.current_animation != "":
				an.seek(minf(0.5, an.current_animation_length * 0.4), true)
			an.speed_scale = 0.0
	for k in 3:
		await get_tree().process_frame
	var mancano: Array[String] = []
	for c in _pop.get_children():
		if c is Personaggio and c.visible:
			var pid := int(String(c.name).trim_prefix("F"))
			var voluto: String = PERSONE[pid - 1][6]
			var n: int = _pop.in_mano.pezzi_di(pid).size()
			if n == 0 and not SimOggetti.allestimento(voluto).get("pezzi", []).is_empty():
				mancano.append("%s (%s)" % [voluto, c.name])
	print("vetrina: %d persone; senza pezzi: %s" % [PERSONE.size(), ", ".join(mancano) if not mancano.is_empty() else "nessuna"])
	print("scorte: banco %d, piatti %d, carrello %d, sporchi %d" % [_pop.scorte.quanti("banco"), _pop.scorte.quanti("piattiPuliti"),
		_pop.scorte.quanti("carrello"), _pop.scorte.quanti("sporchi")])
	for v in VISTE:
		if solo != "" and not v[0] in solo.split(","):
			continue
		_cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
		_cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
		var vis := mondo.get_node_or_null("Edificio/Visibilita")
		if vis and vis.has_method("aggiorna_subito"):
			vis.aggiorna_subito()
		var ed := mondo.get_node_or_null("Edificio")
		if ed and ed.has_method("_aggiorna_luci"):
			ed.call("_aggiorna_luci", true)
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://foto/vetrina_%s%s.png" % [prefisso, v[0]])
		print("foto vetrina_%s%s" % [prefisso, v[0]])
	get_tree().quit(0 if mancano.is_empty() else 1)


func _arg(a: PackedStringArray, nome: String, predefinito: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else predefinito
