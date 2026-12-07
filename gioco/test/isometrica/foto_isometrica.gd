extends Node
## Fotografie della vista isometrica nella partita vera (con la simulazione: persone, porte, luci dell'ora scelta):
## il mio personaggio (A) messo in un posto, la telecamera del gioco con una delle quattro viste e uno zoom.
## Uso: strumenti/foto.sh res://test/isometrica/foto_isometrica.tscn [-- --prefisso prima_] [--solo nome,nome…]
##        [--ora 12:20] [--ferma] [--velo]
## (In Forward+, dalla cartella gioco/: xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-method forward_plus
## --resolution 1600x900 res://test/isometrica/foto_isometrica.tscn -- …; senza una scheda Vulkan va anche col
## Vulkan software, lavapipe: VK_ICD_FILENAMES=<cartella di lavapipe>/lvp_icd.json davanti.)
## Salva foto/<prefisso>iso_<vista>.png e stampa per ogni foto chiamate di disegno, primitive e oggetti. --solo prende
## le viste il cui nome comincia con uno dei nomi dati.
## --velo: con lo sbiadimento delle stanze in cui non si è (Gioco.velo, che fuori dalla partita vera è spento).
## --ferma: niente simulazione (niente persone). Le viste sono in VISTE: il posto, la vista (0–3) e lo zoom, e dove
## mettere B (per la sagoma dietro un muro) se serve.

const VISTE := [
	# nome, piano, x, y (pianta), verso del corpo (gradi di pianta), vista (0–3), zoom (m), [piano, x, y di B] o []
	["partenza", "", 0.0, 0.0, 0.0, 0, 12.0, []],
	["cella_c3", "pt", 21.75, 1.9, 90.0, 0, 9.0, []],
	["cella_c3_lontano", "pt", 21.75, 1.9, 90.0, 0, 24.0, []],
	["sala_comune", "pt", 24.0, 6.0, 0.0, 0, 12.0, []],
	# i termosifoni da vicino, in tutte e quattro le viste (ognuna vede i muri che guardano da due parti): quelli della
	# sala comune sotto il muro nord (19,1 × 3,9 e 26,1 × 3,9, guardano a sud) e sotto il muro sud (33,1 × 8,1,
	# guardano a nord), quelli del corridoio C (x = 41,15, guardano a est); poi da lontano, a zoom 20 e 30
	["termosifone_vicino", "pt", 19.6, 5.2, 90.0, 0, 6.0, []],
	["termosifone_vicino_1", "pt", 25.6, 5.0, 90.0, 1, 6.0, []],
	["termosifone_vicino_2", "pt", 33.6, 6.8, 90.0, 2, 6.0, []],
	["termosifone_vicino_3", "pt", 33.6, 6.8, 90.0, 3, 6.0, []],
	["termosifone_corridoio_1", "pt", 42.2, 19.0, 90.0, 1, 8.0, []],
	["termosifone_corridoio_2", "pt", 42.2, 19.0, 90.0, 2, 8.0, []],
	["termosifone_lontano", "pt", 21.0, 5.5, 90.0, 0, 20.0, []],
	["termosifone_lontano_30", "pt", 21.0, 5.5, 90.0, 0, 30.0, []],
	# B in cella C4 appena dietro il muro con C3 (dalla prima vista il muro gli sta davanti): sagoma gialla
	["sala_comune_sagoma", "pt", 22.5, 5.0, 90.0, 0, 9.0, ["pt", 23.8, 1.2]],
	["mensa", "pt", 5.3, 17.0, 90.0, 0, 12.0, []],
	["mensa_1", "pt", 5.3, 17.0, 90.0, 1, 12.0, []],
	["mensa_2", "pt", 5.3, 17.0, 90.0, 2, 12.0, []],
	["mensa_3", "pt", 5.3, 17.0, 90.0, 3, 12.0, []],
	["mensa_vicino", "pt", 5.3, 17.0, 90.0, 0, 6.0, []],
	["mensa_lontano", "pt", 5.3, 17.0, 90.0, 0, 30.0, []],
	["cucina", "pt", 5.3, 26.0, 90.0, 0, 12.0, []],
	["officina", "pt", 19.5, 40.0, 90.0, 0, 12.0, []],
	["cortile", "pt", 27.0, 23.0, 90.0, 0, 16.0, []],
	["corridoio_ala_b", "pt", 11.8, 20.0, 90.0, 0, 12.0, []],
	["lavanderia", "s", 5.3, 18.0, 90.0, 0, 12.0, []],
	["corridoio_servizio", "s", 11.8, 10.0, 90.0, 0, 12.0, []],
	["ballatoi", "p1", 25.0, 4.4, 0.0, 0, 14.0, []],
	["ballatoi_2", "p1", 25.0, 4.4, 0.0, 2, 14.0, []],
	["uffici", "p1", 40.0, 40.0, 90.0, 0, 12.0, []],
	["corridoio_uffici", "p1", 30.0, 35.2, 0.0, 0, 12.0, []],
	["tetti", "t", 27.0, 6.0, 0.0, 0, 18.0, []],
	["tetti_lontano", "t", 27.0, 20.0, 0.0, 0, 30.0, []],
	# sulle scale: «scala:<id>:<da>:<a>» e x è a che punto della salita (0–1)
	["scala_s1_su_30", "scala:S1:pt:p1", 0.3, 0.0, 0.0, 0, 12.0, []],
	["scala_s1_su_55", "scala:S1:pt:p1", 0.55, 0.0, 0.0, 0, 12.0, []],
	["scala_s1_su_80", "scala:S1:pt:p1", 0.8, 0.0, 0.0, 0, 12.0, []],
	["scala_s1_giu_50", "scala:S1:s:pt", 0.5, 0.0, 0.0, 0, 12.0, []],
]

var prefisso := ""
var partita: Node
var rig: TelecameraGiocatore


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	prefisso = _arg(args, "--prefisso", "")
	var solo := _arg(args, "--solo", "")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	if not args.has("--ferma"):
		Sim.avvia(3, {"ora": _arg(args, "--ora", "12:20")})
	await _fotogrammi(30)
	# le foto mettono A di colpo anche dove è vietato: nessuno lo vede (se no un agente lo riporta in cella)
	if Gioco.sguardo:
		Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	if args.has("--velo") and Gioco.velo:
		Gioco.velo.attivo = true
	rig = TelecameraGiocatore.di()
	if rig == null:
		push_error("manca la telecamera del giocatore")
		get_tree().quit(1)
		return
	var b: Giocatore = partita.get_node("Giocatori/B")
	var b_casa := b.global_position
	for v in VISTE:
		if solo != "" and not Array(solo.split(",")).any(func(s: String) -> bool: return String(v[0]).begins_with(s)):
			continue
		var bv: Array = v[7]
		if bv.is_empty():
			b.teletrasporta(b_casa, b.rotation.y)
		else:
			b.teletrasporta(Mondo.a_mondo(bv[0], bv[1], bv[2]), Mondo.rot_y(90.0))
		await _metti(v[1], v[2], v[3], v[4], v[5], v[6])
		await _foto(v[0])
	get_tree().quit()


func _metti(piano: String, x: float, y: float, verso: float, quarto: int, zoom: float) -> void:
	var g: Giocatore = partita.get_node("Giocatori/A")
	# (una perquisizione o un accompagnamento in corso lo terrebbero dov'era)
	if Gioco.movimenti and Gioco.movimenti.has_method("libera"):
		Gioco.movimenti.libera("A")
	if piano.begins_with("scala:"):
		var parti := piano.split(":")
		var linea: PackedVector3Array = partita.get_node("Edificio").percorso_collegamento(parti[1], parti[2], parti[3])
		var punto := _lungo(linea, x)
		g.teletrasporta(punto[0] + Vector3.UP * 0.05, atan2(-punto[1].x, -punto[1].z))
	elif piano != "":
		g.teletrasporta(Mondo.a_mondo(piano, x, y), Mondo.rot_y(verso))
	rig.quarto = quarto
	rig.zoom = zoom
	rig.salta_al_bersaglio()
	await _fotogrammi(30)
	if Gioco.velo and Gioco.velo.attivo:
		Gioco.velo.aggiorna_subito()
	var e: Node = partita.get_node_or_null("Edificio")
	if e and e.has_method("_aggiorna_luci"):
		e.call("_aggiorna_luci", true)
	await _fotogrammi(4)


## Il punto della spezzata `linea` a una frazione `f` della sua lunghezza, e la direzione lì: [Vector3, Vector3].
func _lungo(linea: PackedVector3Array, f: float) -> Array:
	var tot := 0.0
	for i in range(1, linea.size()):
		tot += linea[i].distance_to(linea[i - 1])
	var resta := tot * f
	for i in range(1, linea.size()):
		var l := linea[i].distance_to(linea[i - 1])
		if resta <= l and l > 0.0:
			return [linea[i - 1].lerp(linea[i], resta / l), (linea[i] - linea[i - 1]).slide(Vector3.UP).normalized()]
		resta -= l
	return [linea[linea.size() - 1], Vector3.FORWARD]


func _fotogrammi(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var chiamate := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var primitive := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var oggetti := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	get_viewport().get_texture().get_image().save_png("res://foto/%siso_%s.png" % [prefisso, nome])
	var g: Giocatore = partita.get_node("Giocatori/A")
	print("foto %siso_%s  chiamate %d  primitive %d  oggetti %d  piano %s  A a %s %s" % [prefisso, nome, chiamate, primitive,
		oggetti, rig.piano_vista(), g.piano(), g.pianta().snapped(Vector2.ONE * 0.01)])


func _arg(a: PackedStringArray, nome: String, predefinito: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else predefinito
