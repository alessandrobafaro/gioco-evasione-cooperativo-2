extends Node
## Fotografie della vita nelle celle e dei giochi della sala comune (strumenti/arredi/aggiunte/celle.js e
## sala_comune.js), nella partita vera, da guardare a occhio:
##   strumenti/foto.sh res://test/arredi/foto_celle_vive.tscn -- [--prefisso prima_] [--vista C4_ovest]
##   strumenti/foto.sh res://test/arredi/foto_celle_vive.tscn -- --cerca calcetto [--ora 09:20] [--avanza 150] [--seme 3]
## Senza «--cerca» la scena è ferma (niente simulazione né persone, porte delle celle aperte) e fa le viste qui sotto:
## dentro nove celle (due o tre per cella), una cella d'isolamento, la sala comune e quella del primo piano.
## Con «--cerca calcetto|scacchi|dama|pingpong|carte» fa correre la simulazione, aspetta (a passi di 3 s, un minuto
## di gioco) che un detenuto faccia quel gioco e lo fotografa da vicino e da lontano.
## Le foto vanno in foto/cv_<prefisso><vista>.png.

const CX := [13.0, 16.5, 20.0, 23.5, 27.0, 30.5, 34.0, 37.5]
## le celle da fotografare: [nome, piano, indice della colonna, nord]
const CELLE := [["C1", "pt", 0, true], ["C4", "pt", 3, true], ["C6", "pt", 5, true], ["C11", "pt", 2, false],
	["C14", "pt", 5, false], ["C19", "p1", 2, true], ["C24", "p1", 7, true], ["C26", "p1", 1, false],
	["C31", "p1", 6, false]]
## le viste dentro una cella nord: nome, occhio (dx, y, altezza), guarda (dx, y, altezza); nelle celle sud y → 12 − y
const VISTE_CELLA := [
	["ovest", Vector3(2.9, 3.35, 1.6), Vector3(0.5, 1.0, 1.0)],
	["est", Vector3(0.95, 3.3, 1.6), Vector3(3.2, 0.9, 1.1)],
	["porta", Vector3(2.0, 0.75, 1.65), Vector3(2.2, 3.7, 1.2)],
]
## le altre viste: nome, piano, occhio (x, y, altezza), guarda (x, y, altezza)
const VISTE := [
	["isolamento_ovest", "s", Vector3(15.8, 3.9, 1.6), Vector3(13.3, 1.0, 0.9)],
	["isolamento_est", "s", Vector3(13.6, 3.9, 1.6), Vector3(16.3, 2.6, 1.2)],
	["sala_ovest", "pt", Vector3(14.2, 7.6, 1.9), Vector3(22.0, 5.6, 0.6)],
	["sala_calcio", "pt", Vector3(20.8, 4.3, 1.8), Vector3(18.7, 6.0, 0.6)],
	["sala_tavolo1", "pt", Vector3(16.6, 4.4, 1.75), Vector3(16.6, 6.0, 0.7)],
	["sala_tavolo2", "pt", Vector3(22.4, 7.6, 1.75), Vector3(20.8, 6.0, 0.7)],
	["sala_tavolo3", "pt", Vector3(34.6, 7.6, 1.8), Vector3(32.6, 6.0, 0.6)],
	["sala_p1", "p1", Vector3(9.9, 4.9, 1.9), Vector3(4.0, 2.0, 0.6)],
	["sala_p1_pingpong", "p1", Vector3(6.6, 4.6, 1.8), Vector3(9.0, 2.4, 0.7)],
]

var _cam: Camera3D
var _partita: Node
var _prefisso := ""


static func _arg(a: PackedStringArray, nome: String, pred: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else pred


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_prefisso = _arg(a, "--prefisso", "")
	var solo := _arg(a, "--vista", "")
	var cerca := _arg(a, "--cerca", "")
	_partita = load("res://scene/partita.tscn").instantiate()
	add_child(_partita)
	_cam = Camera3D.new()
	_cam.fov = 75.0
	_cam.near = 0.05
	_cam.far = 300.0
	add_child(_cam)
	for k in 30:
		await get_tree().process_frame
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	_cam.make_current()
	if cerca != "":
		await _cerca(cerca, _arg(a, "--ora", "09:20"), float(_arg(a, "--avanza", "150")), int(_arg(a, "--seme", "3")))
		get_tree().quit(0)
		return
	# scena ferma: niente persone, giocatori, interfaccia; le porte delle celle aperte
	Sim.ferma()
	_partita.get_node("Popolazione").visible = false
	_partita.get_node("Giocatori").visible = false
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	for p in _partita.get_node("Edificio").porte().values():
		if p.tipo == "bd" and p.modello == "A3-porta-cella":
			Rete.imposta_stato("porta/" + p.id, true)
	await _attendi(1.5)
	for c in CELLE:
		var x0: float = CX[c[2]]
		for v in VISTE_CELLA:
			var nome := "%s_%s" % [c[0], v[0]]
			if solo != "" and nome != solo:
				continue
			var o: Vector3 = v[1]
			var g: Vector3 = v[2]
			if not c[3]:
				o.y = 12.0 - o.y
				g.y = 12.0 - g.y
			await _foto_da(nome, c[1], Vector3(x0 + o.x, o.y, o.z), Vector3(x0 + g.x, g.y, g.z))
	for v in VISTE:
		if solo != "" and v[0] != solo:
			continue
		await _foto_da(v[0], v[1], v[2], v[3])
	get_tree().quit(0)


## Se il detenuto p (una voce di Sim.persone) fa il gioco cercato, già al suo posto (non mentre ci va).
static func _trovato(cosa: String, p: Dictionary) -> bool:
	if String(p.get("posa", "")) == "cammina":
		return false
	var att := String(p.get("attivita", ""))
	var testi := {"calcetto": "gioca a calcio balilla", "scacchi": "gioca a scacchi", "dama": "gioca a dama",
		"pingpong": "gioca a ping pong", "carte": "gioca a carte"}
	return att == testi.get(cosa, "?")


## Aspetta che due detenuti facciano quel gioco insieme (o uno, dopo 200 minuti) e li fotografa.
func _cerca(cosa: String, ora: String, avanza: float, seme: int) -> void:
	var posti: Dictionary = Gioco.scena.dati["cella"]["posti"]
	for p in Gioco.PERSONAGGI:
		var q: Array = posti[p]
		Gioco.giocatore(p).teletrasporta(Mondo.a_mondo("pt", float(q[0]), float(q[1]), 0.02))
	Sim.avvia(seme, {"ora": ora})
	Sim.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	Sim.avanza_subito(avanza)
	for k in 600:
		var trovati := []
		for p in Sim.persone:
			if p.get("visibile", false) and p.get("tipo") == "detenuto" and _trovato(cosa, p):
				var primo: Dictionary = trovati[0] if not trovati.is_empty() else p
				# solo chi gioca allo stesso tavolo del primo (stesso piano, a meno di 2.5 m)
				if String(p.get("piano", "")) == String(primo.get("piano", "")) \
						and Vector2(float(p["x"]), float(p["y"])).distance_to(Vector2(float(primo["x"]), float(primo["y"]))) < 2.5:
					trovati.append(p)
		if trovati.size() >= 2 or (trovati.size() == 1 and k > 200):
			_salta()
			await _attendi(0.8)
			var cx := 0.0
			var cy := 0.0
			var piano := ""
			for p in trovati:
				var q := Sim.persona_id(int(p["id"]))
				cx += float(q["x"]) / trovati.size()
				cy += float(q["y"]) / trovati.size()
				piano = String(q["piano"])
				print("   %s: %s «%s» posa %s oggetto «%s» alle %s in (%.2f, %.2f)" % [cosa, q["codice"], q.get("attivita", ""), q.get("posa", ""), q.get("oggetto", ""), Sim.ora(), float(q["x"]), float(q["y"])])
			var vicino := Vector3(cx + 2.2, cy - 1.6 if cy > 3.0 else cy + 2.0, 1.8)
			var largo := Vector3(cx - 4.0 if cx > 6.0 else cx + 4.0, cy + 1.4 if cy < 6.0 else cy - 1.4, 2.1)
			if piano == "p1" and cx < 11.0:          # nella sala del primo piano
				vicino = Vector3(6.6, 4.6, 1.8)
				largo = Vector3(1.0, 4.9, 2.0)
			await _foto_da("cerca_" + cosa, piano, vicino, Vector3(cx, cy, 0.7))
			await _foto_da("cerca_" + cosa + "_largo", piano, largo, Vector3(cx, cy, 0.6))
			return
		Sim.avanza_subito(3.0)
		await get_tree().process_frame
	print("   %s: nessuno trovato" % cosa)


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
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://foto/cv_%s%s.png" % [_prefisso, nome])
	print("foto: foto/cv_%s%s.png" % [_prefisso, nome])
