extends Node
## Fotografie della vista isometrica nella partita vera (con la simulazione: persone, porte, luci dell'ora scelta):
## il mio personaggio (A) messo in un posto, la telecamera del gioco con una delle quattro viste e uno zoom.
## Uso: strumenti/foto.sh res://test/isometrica/foto_isometrica.tscn [-- --prefisso prima_] [--solo nome,nome…]
##        [--ora 12:20] [--ferma] [--velo] [--buio]
## (In Forward+, dalla cartella gioco/: xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-method forward_plus
## --resolution 1600x900 res://test/isometrica/foto_isometrica.tscn -- …; senza una scheda Vulkan va anche col
## Vulkan software, lavapipe: VK_ICD_FILENAMES=<cartella di lavapipe>/lvp_icd.json davanti.)
## Salva foto/<prefisso>iso_<vista>.png e stampa per ogni foto chiamate di disegno, primitive e oggetti. --solo prende
## le viste il cui nome comincia con uno dei nomi dati.
## --velo: con lo sbiadimento delle stanze in cui non si è (Gioco.velo, che fuori dalla partita vera è spento).
## --senza-grate: con il velo, ma le grate non rivelano niente (Gioco.velo.rivela = false: solo la mia stanza, il
## «prima» delle viste grata_*).
## --anticipa 6: prima delle foto la simulazione va 8 volte più veloce per tanti secondi (all'ora di pranzo, i vassoi
## posati in mensa). --senza-ombre-dettagli: senza le macchie delle cose posate (il «prima» dei confronti).
## --buio: con la luce saltata in tutto il carcere (Partita.imposta_buio).
## --svelta (con --fixed-fps 60 prima della scena): non disegna i fotogrammi che non servono, molto più in fretta.
## --senza-hud: solo la scena, senza HUD, nomi e aloni.
## --stile plastica|fumetto|cartone, --senza-linee, --tremano, --qualita alta|media|bassa: le opzioni dello stile (non salvate);
## --msaa 0–3 e --scala: l'antialiasing e la scala 3D della finestra. --sequenza N [--cammina m]: vedi _sequenza.
## --ferma: niente simulazione (niente persone). Le viste sono in VISTE: il posto, la vista (0–3) e lo zoom, e dove
## mettere B (per la sagoma dietro un muro) se serve; in fondo, se c'è, dove puntare il cursore del mouse (un id di
## Gioco.interazioni o l'inizio di uno, «persona»: la persona più vicina in piedi, sullo schermo e non sotto il HUD, con
## cui si può fare qualcosa): un movimento del mouse finto lì, e una freccia disegnata sopra la foto al posto del cursore
## (xvfb non lo disegna).
## --punta <id>: punta il cursore lì in tutte le viste scelte. --senza-aloni: gli aloni spenti (per confrontare).
## --confronta: dopo ogni foto spegne gli aloni (e poi anche il cursore) e stampa di nuovo le chiamate, due fotogrammi
## dopo: quanto costano nello stesso momento (le persone che si muovono fra una corsa e l'altra non contano).

const VISTE := [
	# nome, piano, x, y (pianta), verso del corpo (gradi di pianta), vista (0–3), zoom (m), [piano, x, y di B] o []
	["partenza", "", 0.0, 0.0, 0.0, 0, 12.0, []],
	["cella_c3", "pt", 21.75, 1.9, 90.0, 0, 9.0, []],
	# la cella da vicino, per il confronto con la prova di stile (asset/riferimenti/fumetto-cella.png)
	["cella_vicino", "pt", 21.75, 1.9, 90.0, 0, 6.0, []],
	["cella_c3_lontano", "pt", 21.75, 1.9, 90.0, 0, 24.0, []],
	# sbarre: il cancello in fondo al corridoio dell'Ala B (pt:68) e l'inferriata della biancheria; le inferriate
	# dell'officina sul corridoio dell'Ala D
	["corridoio_cancello", "pt", 11.8, 13.5, 0.0, 0, 9.0, []],
	["corridoio_ala_d", "pt", 23.0, 35.2, 90.0, 0, 9.0, []],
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
	["infermeria", "pt", 46.2, 17.0, 90.0, 0, 12.0, []],
	["officina_1", "pt", 19.5, 40.0, 90.0, 1, 12.0, []],
	["officina_2", "pt", 19.5, 40.0, 90.0, 2, 12.0, []],
	["officina_3", "pt", 19.5, 40.0, 90.0, 3, 12.0, []],
	["lavanderia", "s", 5.3, 18.0, 90.0, 0, 12.0, []],
	["corridoio_servizio", "s", 11.8, 10.0, 90.0, 0, 12.0, []],
	["ballatoi", "p1", 25.0, 4.4, 0.0, 0, 14.0, []],
	["ballatoi_2", "p1", 25.0, 4.4, 0.0, 2, 14.0, []],
	["uffici", "p1", 40.0, 40.0, 90.0, 0, 12.0, []],
	["corridoio_uffici", "p1", 30.0, 35.2, 0.0, 0, 12.0, []],
	["tetti", "t", 27.0, 6.0, 0.0, 0, 18.0, []],
	["tetti_lontano", "t", 27.0, 20.0, 0.0, 0, 30.0, []],
	# le ombre di contatto dei dettagli (le cose posate su tavoli, fornelli, banchi, scaffali), da vicino e a zoom 12;
	# i vassoi sui tavoli della mensa: --ora 12:40 --anticipa 6
	["dett_cucina", "pt", 5.4, 27.4, 90.0, 0, 7.0, []],
	["dett_cucina_12", "pt", 5.4, 27.4, 90.0, 0, 12.0, []],
	["dett_mensa", "pt", 5.3, 17.0, 90.0, 0, 7.0, []],
	["dett_mensa_12", "pt", 5.3, 17.0, 90.0, 0, 12.0, []],
	["dett_officina", "pt", 20.5, 41.8, 90.0, 0, 8.0, []],
	["dett_officina_12", "pt", 20.5, 41.8, 90.0, 0, 12.0, []],
	["dett_biblioteca", "pt", 48.0, 26.2, 90.0, 0, 8.0, []],
	["dett_biblioteca_2", "pt", 48.0, 26.2, 90.0, 2, 8.0, []],
	["dett_dispensa", "pt", 3.0, 32.0, 90.0, 0, 7.0, []],
	["dett_lavanderia", "s", 5.3, 18.0, 90.0, 0, 8.0, []],
	["dett_cella", "pt", 21.75, 1.9, 90.0, 0, 6.0, []],
	["dett_cella_2", "pt", 21.75, 1.9, 90.0, 2, 6.0, []],
	["dett_ufficio", "p1", 38.5, 41.0, 90.0, 0, 8.0, []],
	["dett_direttore", "p1", 26.0, 40.0, 90.0, 0, 8.0, []],
	["dett_spaccio", "pt", 46.2, 10.5, 90.0, 0, 7.0, []],
	# sulle scale: «scala:<id>:<da>:<a>» e x è a che punto della salita (0–1)
	["scala_s1_su_30", "scala:S1:pt:p1", 0.3, 0.0, 0.0, 0, 12.0, []],
	["scala_s1_su_55", "scala:S1:pt:p1", 0.55, 0.0, 0.0, 0, 12.0, []],
	["scala_s1_su_80", "scala:S1:pt:p1", 0.8, 0.0, 0.0, 0, 12.0, []],
	["scala_s1_giu_50", "scala:S1:s:pt", 0.5, 0.0, 0.0, 0, 12.0, []],
	# il cursore (interazioni/puntatore.gd): a tiro, lontano (anche in una stanza velata), una porta, una persona
	["cursore_vicino", "pt", 24.45, 2.764, 180.0, 0, 9.0, [], "cont:cella_C4_armadietto_2"],
	["cursore_lontano", "pt", 24.45, 2.764, 180.0, 0, 9.0, [], "cont:cella_C5_armadietto_1"],
	["cursore_porta", "pt", 24.0, 6.0, 0.0, 0, 12.0, [], "porta:pt:49"],
	["cursore_officina", "pt", 21.0, 41.5, 90.0, 0, 9.0, [], "cont:officina_pannello_martello"],
	["cursore_persona", "pt", 24.0, 6.0, 0.0, 0, 12.0, [], "persona"],
	["cursore_mensa", "pt", 5.3, 17.0, 90.0, 0, 12.0, [], "scena:sedili"],
	# le grate (velo_stanze.gd, «LE GRATE»; con --velo, e --senza-grate per il prima): dal corridoio dell'Ala D davanti
	# all'inferriata dell'officina, dalla sala comune davanti al cancello chiuso della C13, dalla C4 verso la sala comune,
	# dal corridoio di servizio davanti all'inferriata della lavanderia, dal cortile davanti alla finestra della C11
	["grata_officina", "pt", 22.1, 35.2, 90.0, 0, 12.0, []],
	["grata_cella_chiusa", "pt", 27.85, 6.2, 90.0, 0, 12.0, []],
	["grata_dentro_cella", "pt", 24.35, 2.0, 90.0, 0, 12.0, []],
	["grata_lavanderia", "s", 11.8, 21.85, 180.0, 0, 12.0, []],
	["grata_cortile", "pt", 22.0, 13.4, 270.0, 0, 12.0, []],
]

var prefisso := ""
var partita: Node
var rig: TelecameraGiocatore
var punta_sempre := ""
var _freccia: Node2D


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
	var anticipa := float(_arg(args, "--anticipa", "0"))
	if anticipa > 0.0 and not args.has("--ferma"):
		Sim.velocita = 8.0
		await get_tree().create_timer(anticipa).timeout
		Sim.velocita = 1.0
	# le foto mettono A di colpo anche dove è vietato: nessuno lo vede (se no un agente lo riporta in cella)
	if Gioco.sguardo:
		Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	if args.has("--velo") and Gioco.velo:
		Gioco.velo.attivo = true
		Gioco.velo.rivela = not args.has("--senza-grate")
	if args.has("--buio"):
		partita.imposta_buio(true)
	# lo stile e le sue opzioni, senza salvarle (ARCHITETTURA.md, «Lo stile fumetto»)
	var o: Node = Stile.opzioni()
	if _arg(args, "--stile", "") != "":
		o.imposta("stile", _arg(args, "--stile", ""), false)
	if args.has("--senza-linee"):
		o.imposta("linee", false, false)
	if args.has("--tremano"):
		o.imposta("linee_tremano", true, false)
	if _arg(args, "--qualita", "") != "":
		o.imposta("qualita", _arg(args, "--qualita", ""), false)
	if _arg(args, "--msaa", "") != "":
		get_viewport().msaa_3d = int(_arg(args, "--msaa", "")) as Viewport.MSAA
	if _arg(args, "--scala", "") != "":
		get_viewport().scaling_3d_scale = float(_arg(args, "--scala", ""))
	punta_sempre = _arg(args, "--punta", "")
	if args.has("--senza-aloni") and Gioco.interazioni:
		var al: Node = Gioco.interazioni.get_node_or_null("Aloni")
		if al:
			al.process_mode = Node.PROCESS_MODE_DISABLED
			al.set("visible", false)
	if args.has("--senza-hud"):
		_togli_hud()
	_fai_freccia()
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
		var cosa: String = v[8] if v.size() > 8 else punta_sempre
		if cosa != "":
			await _punta(cosa)
		else:
			_freccia.visible = false
			var pu: Node = Gioco.interazioni.get_node_or_null("Puntatore") if Gioco.interazioni else null
			if pu and pu.has_method("dimentica"):
				pu.dimentica()
			await _fotogrammi(4)
		await _foto(v[0])
		var n_seq := int(_arg(args, "--sequenza", "0"))
		if n_seq > 0:
			await _sequenza(v[0], n_seq, float(_arg(args, "--cammina", "0")))
	get_tree().quit()


## (--senza-hud) Spegne tutto quello che sta sopra la scena, tranne la grana della carta del fumetto, e gli aloni.
func _togli_hud() -> void:
	for c: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if c.name != &"Carta":
			c.visible = false
	var al: Node = Gioco.interazioni.get_node_or_null("Aloni") if Gioco.interazioni else null
	if al:
		al.process_mode = Node.PROCESS_MODE_DISABLED
		al.set("visible", false)


## --sequenza N [--cammina m]: dopo la foto della vista, N fotogrammi di fila (foto/<prefisso>iso_<vista>_sNN.png). Con
## --cammina A va avanti di m metri a ogni fotogramma (la telecamera lo segue come in partita: il tratteggio non deve
## scivolare sulle superfici); senza, fra un fotogramma e l'altro passa almeno un ottavo di secondo (le linee che
## tremano, --tremano, cambiano 8 volte al secondo).
func _sequenza(nome: String, n: int, passo: float) -> void:
	var g: Giocatore = partita.get_node("Giocatori/A")
	var avanti := -g.global_basis.z.slide(Vector3.UP).normalized()
	for i in n:
		if passo > 0.0:
			g.global_position += avanti * passo
			await _fotogrammi(1)
		else:
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 130:
				await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://foto/%siso_%s_s%02d.png" % [prefisso, nome, i])
	print("sequenza %siso_%s: %d fotogrammi" % [prefisso, nome, n])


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


## Aspetta n fotogrammi. Con --svelta si disegnano solo gli ultimi 5 (e tutti i quattro prima di una foto): con il disegno
## via software quasi tutto il tempo va lì. Vuole --fixed-fps 60 sulla riga di comando (prima di --), o i fotogrammi non
## disegnati durano niente e le cose che si muovono non arrivano al loro posto.
func _fotogrammi(n: int) -> void:
	var svelta := OS.get_cmdline_user_args().has("--svelta")
	for k in n:
		RenderingServer.render_loop_enabled = not svelta or k >= n - 5
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


## La freccia del cursore, disegnata sopra tutto (xvfb non disegna il cursore del sistema).
func _fai_freccia() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 128
	add_child(strato)
	_freccia = Node2D.new()
	strato.add_child(_freccia)
	var punti := PackedVector2Array([Vector2(0, 0), Vector2(0, 21), Vector2(5, 16), Vector2(9, 25), Vector2(12, 23.5),
		Vector2(8, 15), Vector2(15, 15)])
	var p := Polygon2D.new()
	p.polygon = punti
	p.color = Color.WHITE
	_freccia.add_child(p)
	var l := Line2D.new()
	punti.append(punti[0])
	l.points = punti
	l.width = 1.5
	l.default_color = Color.BLACK
	_freccia.add_child(l)
	_freccia.visible = false


## Il cursore sopra la cosa `cosa` (vedi in cima): un movimento del mouse finto e la freccia.
func _punta(cosa: String) -> void:
	var ia: Node = Gioco.interazioni
	var pu: Node = ia.get_node_or_null("Puntatore") if ia else null
	if pu == null:
		return
	var g: Giocatore = partita.get_node("Giocatori/A")
	var dove := Vector3.INF
	var d_min := INF
	var segui: Node3D = null          # una persona che cammina: il cursore le va dietro fino alla foto
	if cosa == "persona":
		var pop: Node = partita.get_node_or_null("Popolazione")
		for pe: Dictionary in Sim.persone:
			var c: Node3D = pop.call("corpo", int(pe["id"])) as Node3D if pop else null
			if c == null or not pe.get("visibile", false) or ia.voce_persona(pe, "A").is_empty():
				continue
			if Gioco.velo and Gioco.velo.attivo and not Gioco.velo.si_vede(pe):
				continue
			var posa := String(pe.get("posa", ""))
			if "sedut" in posa or posa in ["sdraiato", "dorme", "a_terra", "portato"]:
				continue                     # seduti e stesi: il sedile o il letto davanti prende il cursore
			var su := c.global_position + Vector3.UP * 1.0
			var s := rig.camera.unproject_position(su)
			if not get_viewport().get_visible_rect().grow(-40.0).has_point(s) or Gioco.interfaccia.copre(s):
				continue
			var d := c.global_position.distance_to(g.global_position)
			if d < d_min:
				d_min = d
				dove = su
				segui = c
				print("persona da puntare: %d (%s, posa «%s»)" % [int(pe["id"]), String(pe.get("ruolo", "")), posa])
	else:
		for v: Dictionary in ia.voci():
			if not String(v.get("chiave", v["id"])).begins_with(cosa):
				continue
			var c: Vector3 = pu.punto_voce(v)
			var d := c.distance_to(g.global_position)
			if c != Vector3.INF and d < d_min:
				d_min = d
				dove = c
	if dove == Vector3.INF:
		push_warning("niente da puntare per «%s»" % cosa)
		_freccia.visible = false
		return
	_muovi_mouse(rig.camera.unproject_position(dove))
	_freccia.visible = true
	for k in 20:
		await get_tree().process_frame
		if is_instance_valid(segui):
			_muovi_mouse(rig.camera.unproject_position(segui.global_position + Vector3.UP * 1.0))
	var sotto: Dictionary = ia.sotto_cursore()
	print("cursore su «%s»: sotto «%s» (%s), a tiro «%s»" % [cosa, sotto.get("id", ""), "a portata" if sotto.get("a_portata", false) else sotto.get("motivo", ""),
		ia.a_tiro().get("id", "")])


func _muovi_mouse(s: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = get_viewport().get_final_transform() * s
	m.global_position = m.position
	m.relative = Vector2(2, 1)
	Input.parse_input_event(m)
	_freccia.position = s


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
	if Gioco.velo and Gioco.velo.attivo:
		var guardate: Array = Gioco.velo.stanze_rivelate().map(func(k: String) -> String: return "%s (%s)" % [k, Gioco.velo.grata_di(k)])
		print("    velo: io in %s, guardo dalle grate %s" % [Gioco.velo.stanza_mia(), guardate])
	if OS.get_cmdline_user_args().has("--confronta"):
		await _confronta(chiamate, primitive)


## (--confronta) Le chiamate di nuovo senza gli aloni, e poi anche senza il cursore, due fotogrammi dopo la foto.
func _confronta(chiamate: int, primitive: int) -> void:
	var ia: Node = Gioco.interazioni
	var al: Node3D = ia.get_node_or_null("Aloni") as Node3D if ia else null
	if al == null or not al.visible:
		return
	var n := int(al.call("quanti"))
	al.process_mode = Node.PROCESS_MODE_DISABLED      # (se no al prossimo giro si riaccendono)
	al.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var c1 := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var p1 := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var riga := "    confronto: con %d aloni %d chiamate e %d primitive; senza aloni %d e %d" % [n, chiamate, primitive, c1, p1]
	var pu: Node = ia.get_node_or_null("Puntatore")
	if pu and pu.call("mostra"):
		pu.call("dimentica")
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		riga += "; senza aloni né cursore %d e %d" % [
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
	al.process_mode = Node.PROCESS_MODE_INHERIT
	al.call("aggiorna_subito")
	print(riga)


func _arg(a: PackedStringArray, nome: String, predefinito: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else predefinito
