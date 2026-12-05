extends Node
## Fotografie del tempo libero dei detenuti nella partita vera (edificio, arredi, popolazione, oggetti in mano).
## Uso: strumenti/foto.sh res://test/sim/foto_tempo_libero.tscn [-- --ora 09:20] [--avanza 150] [--seme 3]
##      [--vista sala_ovest] [--prefisso prima_]
## Fa partire la simulazione all'ora data, la fa correre subito di `--avanza` secondi di simulazione (nel gioco un
## minuto dura Regole.SECONDI_PER_MINUTO secondi: 150 s sono 50 minuti), così le attività sono a regime, poi
## fotografa le viste qui sotto (foto/tl_<prefisso><vista>.png) e scrive in foto/tl_<prefisso>persone.txt chi c'è in
## sala comune, sui ballatoi e nei corridoi, con posa, oggetto e che cosa fa. I quattro giocatori stanno nella loro cella.
## Con «--cerca pulizie» aspetta (a passi di 3 s) che l'addetto alle pulizie della sala comune sia in sala col mocio,
## con «--cerca distributori» che qualcuno sia ai distributori, e fotografa da vicino; così anche «tavoli», «caffe»,
## «capannello», «tv», «corridoio» (chi passeggia nei corridoi delle Ali B e C), «ballatoio», «panca» (la panca della
## sala del primo piano). Vedi _trovato.

const VISTE := [
	# nome, piano, occhio x, y, altezza, guarda x, y, altezza
	["sala_ovest", "pt", 13.4, 6.0, 2.3, 28.0, 6.0, 0.6],
	["sala_est", "pt", 40.6, 6.0, 2.3, 24.0, 6.0, 0.6],
	["sala_centro", "pt", 24.0, 4.2, 2.4, 33.0, 7.6, 0.4],
	["tavoli_ovest", "pt", 23.5, 7.7, 2.0, 16.6, 6.0, 0.5],
	["distributori", "pt", 26.0, 4.3, 2.0, 29.4, 7.8, 0.8],
	["ballatoio", "p1", 13.4, 6.0, 2.2, 30.0, 6.0, 0.8],
	["corridoio_ala_b", "pt", 11.8, 33.0, 1.9, 11.8, 14.0, 1.0],
	["corridoio_ala_c", "pt", 42.2, 33.0, 1.9, 42.2, 13.0, 1.0],
	["nodo_ovest", "pt", 12.6, 11.6, 2.1, 11.0, 4.0, 0.8],
	["sala_p1", "p1", 10.2, 5.2, 2.1, 1.5, 1.0, 0.6],
	["biblioteca", "pt", 43.8, 22.6, 2.1, 49.0, 28.0, 0.7],
	["cortile", "pt", 15.0, 32.0, 2.4, 30.0, 20.0, 1.0],
]

var _cam: Camera3D
var _partita: Node
var _prefisso := ""


static func _arg(a: PackedStringArray, nome: String, pred: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else pred


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ora := _arg(a, "--ora", "09:20")
	var avanza := float(_arg(a, "--avanza", "150"))
	var seme := int(_arg(a, "--seme", "3"))
	var solo := _arg(a, "--vista", "")
	var cerca := _arg(a, "--cerca", "")
	_prefisso = _arg(a, "--prefisso", "")
	_partita = load("res://scene/partita.tscn").instantiate()
	add_child(_partita)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.near = 0.05
	_cam.far = 300.0
	add_child(_cam)
	for k in 30:
		await get_tree().process_frame
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	if Gioco.get("sguardo"):
		Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	_cam.make_current()
	# i quattro personaggi dei giocatori: qui nessuno li guida e resterebbero fermi in mezzo alla sala comune, davanti
	# alle comparse da fotografare; si mettono ai loro posti nella loro cella
	var posti: Dictionary = Gioco.scena.dati["cella"]["posti"]
	for p in Gioco.PERSONAGGI:
		var q: Array = posti[p]
		Gioco.giocatore(p).teletrasporta(Mondo.a_mondo("pt", float(q[0]), float(q[1]), 0.02))
	Sim.avvia(seme, {"ora": ora})
	Sim.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	Sim.avanza_subito(avanza)
	if cerca != "":
		await _cerca(cerca)
		get_tree().quit(0)
		return
	await _attendi(1.5)
	_scrivi_persone()
	for v in VISTE:
		if solo != "" and v[0] != solo:
			continue
		await _foto_da(v[0], v[1], Vector3(v[2], v[3], v[4]), Vector3(v[5], v[6], v[7]))
	get_tree().quit(0)


## Se il detenuto p (una voce di Sim.persone) fa la cosa cercata con «--cerca».
static func _trovato(cosa: String, p: Dictionary) -> bool:
	var x := float(p["x"])
	var y := float(p["y"])
	var att := String(p.get("attivita", ""))
	var posa := String(p.get("posa", ""))
	var in_sala: bool = p["piano"] == "pt" and x >= 13.5 and x <= 40.5 and y >= 3.8 and y <= 8.2
	match cosa:
		"pulizie":
			return in_sala and String(p.get("oggetto", "")) == "mocio"
		"distributori":
			return in_sala and att.contains("distributor") and String(p.get("oggetto", "")) != ""
		"tavoli":
			return in_sala and posa in Personaggio.POSE_SEDUTE and x < 34.0
		"caffe":
			return in_sala and att == "beve il caffè" and posa == "parla"
		"capannello":
			return in_sala and att == "chiacchiera in piedi" and posa == "parla"
		"tv":
			return in_sala and att == "guarda la televisione" and posa in Personaggio.POSE_SEDUTE
		"corridoio":
			return p["piano"] == "pt" and att == "fa due passi nei corridoi" and y > 13.0 and y < 33.0 and (x < 13.0 or x > 41.0)
		"ballatoio":
			return p["piano"] == "p1" and att == "si affaccia dal ballatoio" and posa == "guarda" and x > 14.0 and x < 40.0
		"panca":
			return p["piano"] == "p1" and att == "chiacchiera sulla panca" and posa in Personaggio.POSE_SEDUTE
	return false


## Da dove fotografare chi fa la cosa (in x, y): [piano, occhio vicino, occhio largo] (occhi: Vector3 x, y, altezza).
static func _occhi(cosa: String, piano: String, px: float, py: float) -> Array:
	match cosa:
		"corridoio":      # lungo il corridoio, da sud
			return [piano, Vector3(px, minf(py + 4.0, 33.6), 1.9), Vector3(px, minf(py + 9.0, 33.6), 2.2)]
		"ballatoio":      # da sopra il vuoto della sala, di fianco
			return [piano, Vector3(px + 3.0, 6.0, 2.0), Vector3(px - 7.0, 6.0, 2.4)]
		"panca":
			return [piano, Vector3(5.5, 1.2, 1.9), Vector3(10.2, 1.0, 2.2)]
	# in sala comune: da vicino di fianco; da lontano dal lato dove c'è più sala (sul bordo ovest da est)
	var lx := px - 9.0 if px - 9.0 >= 13.4 else px + 9.0
	return [piano, Vector3(clampf(px + 2.4, 13.6, 40.4), 4.2 if py > 6.0 else 7.8, 2.0), Vector3(clampf(lx, 13.4, 40.6), 6.0, 2.3)]


## Aspetta (a passi di 3 s di simulazione, un minuto di gioco, al massimo 600) che un detenuto faccia quella cosa e lo
## fotografa da vicino e da lontano (foto/tl_<prefisso>cerca_<cosa>.png e cerca_<cosa>_largo.png).
func _cerca(cosa: String) -> void:
	for k in 600:
		for p in Sim.persone:
			if not p.get("visibile", false) or p.get("tipo") != "detenuto" or not _trovato(cosa, p):
				continue
			_salta()
			await _attendi(0.8)
			var q := Sim.persona_id(int(p["id"]))
			var px := float(q["x"])
			var py := float(q["y"])
			var o := _occhi(cosa, String(q["piano"]), px, py)
			print("   %s: %s «%s» posa %s oggetto «%s» alle %s in (%.1f, %.1f)" % [cosa, q["codice"], q.get("attivita", ""), q.get("posa", ""), q.get("oggetto", ""), Sim.ora(), px, py])
			_scrivi_persone()
			await _foto_da("cerca_" + cosa, o[0], o[1], Vector3(px, py, 0.7))
			await _foto_da("cerca_" + cosa + "_largo", o[0], o[2], Vector3(px, py, 0.6))
			return
		Sim.avanza_subito(3.0)
		await get_tree().process_frame
	print("   %s: nessuno trovato" % cosa)


func _scrivi_persone() -> void:
	var righe := ["ora %s" % Sim.ora()]
	var luoghi := {"sala comune": [13.0, 3.8, 41.0, 8.2, "pt"], "ballatoi": [13.0, 3.8, 41.0, 8.2, "p1"],
		"corridoio Ala B": [10.6, 12.0, 13.0, 34.0, "pt"], "corridoio Ala C": [41.0, 12.0, 43.4, 34.0, "pt"],
		"nodo ovest": [10.6, 3.8, 13.0, 12.0, "pt"], "nodo est": [41.0, 3.8, 43.4, 12.0, "pt"]}
	for nome in luoghi:
		var r: Array = luoghi[nome]
		var dentro := []
		for p in Sim.persone:
			if not p.get("visibile", false) or p["piano"] != r[4]:
				continue
			var x := float(p["x"])
			var y := float(p["y"])
			if x >= r[0] and x < r[2] and y >= r[1] and y < r[3]:
				dentro.append("    %s %-9s (%.1f, %.1f) posa %-14s oggetto %-14s %s" % [p["codice"], p.get("tipo", ""), x, y, p.get("posa", ""), p.get("oggetto", ""), p.get("attivita", "")])
		righe.append("%s: %d" % [nome, dentro.size()])
		righe.append_array(dentro)
	var testo := "\n".join(righe)
	print(testo)
	var f := FileAccess.open("res://foto/tl_%spersone.txt" % _prefisso, FileAccess.WRITE)
	if f:
		f.store_string(testo + "\n")


func _attendi(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		await get_tree().process_frame


func _salta() -> void:
	var pop := _partita.get_node_or_null("Popolazione")
	if pop and pop.has_method("salta"):
		pop.salta()


func _foto_da(nome: String, piano: String, occhio: Vector3, guarda: Vector3) -> void:
	_cam.position = Mondo.a_mondo(piano, occhio.x, occhio.y, occhio.z)
	_cam.look_at(Mondo.a_mondo(piano, guarda.x, guarda.y, guarda.z))
	_salta()
	var vis := _partita.get_node_or_null("Edificio/Visibilita")
	if vis and vis.has_method("aggiorna_subito"):
		vis.aggiorna_subito()
	var edificio: Node = _partita.get_node_or_null("Edificio")
	if edificio and edificio.has_method("_aggiorna_luci"):
		edificio.call("_aggiorna_luci", true)
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://foto/tl_%s%s.png" % [_prefisso, nome])
	print("foto: foto/tl_%s%s.png" % [_prefisso, nome])
