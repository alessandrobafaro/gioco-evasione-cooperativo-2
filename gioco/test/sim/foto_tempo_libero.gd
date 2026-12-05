extends Node
## Fotografie del tempo libero dei detenuti nella partita vera (edificio, arredi, popolazione, oggetti in mano).
## Uso: strumenti/foto.sh res://test/sim/foto_tempo_libero.tscn [-- --ora 09:20] [--avanza 150] [--seme 3]
##      [--vista sala_ovest] [--prefisso prima_]
## Fa partire la simulazione all'ora data, la fa correre subito di `--avanza` secondi di simulazione (nel gioco un
## minuto dura Regole.SECONDI_PER_MINUTO secondi: 150 s sono 50 minuti), così le attività sono a regime, poi
## fotografa le viste qui sotto (foto/tl_<prefisso><vista>.png) e scrive in foto/tl_<prefisso>persone.txt chi c'è in
## sala comune, sui ballatoi e nei corridoi, con posa, oggetto e che cosa fa.
## Con «--cerca pulizie» aspetta (a passi di 3 s) che l'addetto alle pulizie della sala comune sia in sala col mocio,
## con «--cerca distributori» che qualcuno sia ai distributori, e fotografa da vicino.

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


## Aspetta che qualcuno faccia quella cosa in sala comune e lo fotografa da vicino (di fianco, a 2,2 m).
func _cerca(cosa: String) -> void:
	for k in 600:
		for p in Sim.persone:
			if not p.get("visibile", false) or p["piano"] != "pt" or p.get("tipo") != "detenuto":
				continue
			var x := float(p["x"])
			var y := float(p["y"])
			if x < 13.5 or x > 40.5 or y < 3.8 or y > 8.2:
				continue
			var att := String(p.get("attivita", ""))
			var trovato := false
			if cosa == "pulizie":
				trovato = String(p.get("oggetto", "")) == "mocio"
			elif cosa == "distributori":
				trovato = att.contains("distributor") and String(p.get("oggetto", "")) != ""
			elif cosa == "tavoli":
				trovato = String(p.get("posa", "")) in Personaggio.POSE_SEDUTE and x < 34.0
			if not trovato:
				continue
			_salta()
			await _attendi(0.8)
			var q := Sim.persona_id(int(p["id"]))
			var px := float(q["x"])
			var py := float(q["y"])
			var occhio := Vector3(clampf(px + 2.4, 13.6, 40.4), 4.2 if py > 6.0 else 7.8, 2.0)
			print("   %s: %s «%s» posa %s oggetto «%s» alle %s" % [cosa, q["codice"], q.get("attivita", ""), q.get("posa", ""), q.get("oggetto", ""), Sim.ora()])
			_scrivi_persone()
			await _foto_da("cerca_" + cosa, "pt", occhio, Vector3(px, py, 0.7))
			await _foto_da("cerca_" + cosa + "_largo", "pt", Vector3(clampf(px - 9.0, 13.4, 40.6), 6.0, 2.3), Vector3(px, py, 0.6))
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
