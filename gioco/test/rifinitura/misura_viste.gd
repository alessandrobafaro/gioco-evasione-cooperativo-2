extends Node
## Misura quanto si disegna dai punti di vista del giocatore (chiamate di disegno, primitive, oggetti nel fotogramma) e
## ne fa una fotografia. Va lanciata con lo schermo finto, perché senza schermo il disegno è finto e i contatori valgono 0:
##   strumenti/foto.sh res://test/rifinitura/misura_viste.tscn -- [--etichetta prima] [--senza-visibilita]
##        [--senza-occlusione] [--senza-unione] [--ferma] [--vista nome] [--qualita alta|media|bassa] [--ora 12:20]
##        [--celle-aperte] [--isometrica [--zoom 12] [--quarto 0]] [--stile plastica|fumetto|cartone] [--senza-linee] [--gemella]
## --vista prende anche più nomi separati da virgole. --stile e --senza-linee: le opzioni dello stile (non salvate);
## --gemella: il costo di una seconda telecamera che ridisegna la scena (vedi _gemella).
## --senza-visibilita spegne la regia della visibilità (Visibilita.attiva = false), --senza-occlusione l'occlusione di
## Godot, --senza-unione l'unione delle superfici (Stile): con tutti e tre le viste sono come prima del lavoro.
## --ferma: niente simulazione, persone, giocatori, interfaccia e ventole, così due versioni si confrontano pixel per
## pixel (le porte restano chiuse come alla partenza).
## --celle-aperte: tutte le porte delle celle aperte (come di giorno quando passa qualcuno), dallo stato condiviso.
## --isometrica: invece della telecamera prospettica messa all'occhio della vista (com'era la terza persona), la vista
## isometrica del gioco con A messo in quel punto (il punto «occhio» della vista), con lo zoom e la vista (0–3) dati.
## Per ogni vista misura anche il tempo medio di un fotogramma (ms, su FOTOGRAMMI fotogrammi: con il disegno via
## software vale solo per confrontare due versioni sulla stessa macchina).
## --stili: da ogni vista misura anche i tre stili, alternati nello stesso posto (_confronta_stili): così il confronto vale
## anche con la macchina carica.
## Le foto vanno in foto/viste_<etichetta>_<vista>.png; in fondo stampa la tabella dei conteggi (anche in
## foto/viste_<etichetta>.txt). Esce con 0 se ha potuto misurare tutte le viste.

const FOTOGRAMMI := 12

const VISTE := [
	# nome, piano, occhio x, y, altezza, guarda x, y, altezza (altezze dal pavimento del piano)
	["sala_comune", "pt", 15.0, 6.0, 1.9, 30.0, 6.0, 1.6],
	["sala_comune_ballatoi", "pt", 20.0, 6.5, 1.7, 30.0, 6.0, 4.6],
	["ballatoio_giu", "p1", 16.0, 6.4, 1.8, 30.0, 6.4, -1.8],
	["cella_giocatori", "pt", 26.6, 3.4, 1.7, 24.0, 0.6, 1.0],
	["ala_celle_nord", "pt", 19.0, 7.6, 1.7, 32.0, 3.0, 1.2],
	["ala_celle_sud", "pt", 36.0, 4.4, 1.7, 22.0, 9.0, 1.2],
	["ballatoio_celle", "p1", 14.8, 4.5, 1.7, 34.0, 3.4, 1.2],
	["cortile", "pt", 15.0, 32.0, 2.2, 30.0, 20.0, 1.0],
	["cortile_tetti", "pt", 27.0, 30.0, 1.8, 27.0, 8.0, 8.0],
	["mensa", "pt", 9.9, 12.9, 1.9, 3.5, 19.0, 0.9],
	["corridoio_ala_b", "pt", 11.8, 32.0, 1.7, 11.8, 14.0, 1.4],
	["officina", "pt", 14.0, 37.5, 1.8, 24.0, 43.0, 1.0],
	["infermeria", "pt", 44.0, 13.0, 1.8, 48.5, 21.0, 0.9],
	["portineria", "pt", 46.6, 34.6, 1.8, 49.0, 38.4, 0.9],
	["corridoio_sotterraneo", "s", 11.8, 6.0, 1.7, 11.8, 30.0, 1.2],
	["lavanderia", "s", 9.8, 13.0, 1.8, 2.0, 22.0, 0.8],
	["scala_s1_giu", "pt", 4.6, 11.0, 1.8, 2.0, 7.0, -2.5],
	["scala_s1_su", "s", 4.4, 11.2, 1.5, 2.2, 7.5, 4.5],
	["uffici_p1", "p1", 20.0, 35.2, 1.7, 45.0, 35.2, 1.4],
	["tetto_basso", "p1", 8.0, 25.0, 1.9, 25.0, 20.0, -1.0],
	["tetto", "t", 20.0, 10.5, 1.9, 27.0, 24.0, -4.0],
	# i corridoi su cui danno le stanze con le inferriate (da lì si vede dentro: arredi prima nascosti dai muri)
	["corridoio_ala_c", "pt", 42.2, 33.2, 1.7, 42.2, 13.0, 1.3],
	["corridoio_ala_d", "pt", 40.4, 35.2, 1.7, 14.0, 35.6, 1.3],
	["corridoio_ala_b_sud", "pt", 11.8, 13.0, 1.7, 11.8, 33.0, 1.3],
	["corridoio_agenti_p1", "p1", 42.2, 33.0, 1.7, 42.2, 13.0, 1.3],
	["uffici_p1_ovest", "p1", 48.6, 35.2, 1.7, 14.0, 35.6, 1.3],
	["sotterraneo_sud", "s", 11.8, 33.5, 1.7, 11.8, 6.0, 1.3],
	["atrio", "pt", 53.2, 43.2, 1.7, 47.0, 37.0, 1.1],
]

var _righe: Array = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var etichetta := _arg(a, "--etichetta", "dopo")
	var solo := _arg(a, "--vista", "")
	var ora := _arg(a, "--ora", "12:20")
	var qualita := _arg(a, "--qualita", "")
	var opz: Node = Stile.get_node_or_null("Opzioni") if Stile.has_method("opzioni") else null
	if opz and qualita != "":
		opz.imposta("qualita", qualita, false)      # senza salvarla: le opzioni di chi gioca restano com'erano
	# lo stile, senza salvarlo
	if opz and _arg(a, "--stile", "") != "":
		opz.imposta("stile", _arg(a, "--stile", ""), false)
	if opz and a.has("--senza-linee"):
		opz.imposta("linee", false, false)
	var gemella := a.has("--gemella")
	var t0 := Time.get_ticks_msec()
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	print("partita costruita in %d ms" % (Time.get_ticks_msec() - t0))
	var vis: Node = _visibilita(partita)
	if a.has("--senza-visibilita"):
		if vis:
			vis.set("attiva", false)
		else:
			print("(nessuna regia della visibilità: le viste sono già «senza»)")
	if a.has("--senza-occlusione"):
		get_viewport().use_occlusion_culling = false
	var ferma := a.has("--ferma")
	if not ferma:
		Sim.avvia(3, {"ora": ora})
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	cam.far = 300.0
	add_child(cam)
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < (1000 if ferma else 5000):
		await get_tree().process_frame
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	var iso := a.has("--isometrica")
	if rig and not iso:
		rig.set_process(false)
		rig.set_physics_process(false)
	if iso and rig:
		cam = rig.get("camera")
		rig.set("zoom", float(_arg(a, "--zoom", "12")))
		rig.set("quarto", int(_arg(a, "--quarto", "0")))
	if ferma:
		# scena ferma, per confrontare i pixel fra due versioni: niente persone, giocatori, interfaccia, ventole
		Sim.ferma()
		partita.get_node("Popolazione").visible = false
		# i corpi dei giocatori, non la telecamera che sta con loro (TelecameraGiocatore: le linee d'inchiostro sono
		# figlie della sua Camera3D, e la terra sotto il piano)
		for gi in partita.get_node("Giocatori").get_children():
			if gi is Node3D and not gi is TelecameraGiocatore:
				(gi as Node3D).visible = false
		for c in partita.get_children():
			if c is CanvasLayer:
				c.visible = false
		var ventole := partita.get_node("Edificio").get_node_or_null("Ventole")
		if ventole:
			ventole.set("ferme", true)
			for parte in ventole.get("parti"):       # tutte con le pale allo stesso angolo, in ogni versione
				(parte[0] as Node3D).rotation.y = 0.0
		for k in 5:
			await get_tree().process_frame
	if a.has("--celle-aperte"):
		var n_celle := 0
		for p in partita.get_node("Edificio").porte().values():
			if p.tipo == "bd" and p.modello == "A3-porta-cella":
				Rete.imposta_stato("porta/" + p.id, true)
				n_celle += 1
		print("porte delle celle aperte: %d" % n_celle)
		var t2 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t2 < 1500:          # il tempo di finire di aprirsi
			await get_tree().process_frame
	if not iso:
		cam.make_current()
	if gemella:
		_gemella(cam)
	var pop: Node = partita.get_node_or_null("Popolazione")
	for v in VISTE:
		if solo != "" and not v[0] in solo.split(","):
			continue
		if iso:
			var g: Node3D = partita.get_node("Giocatori/A")
			g.call("teletrasporta", Mondo.a_mondo(v[1], v[2], v[3], 0.02), Mondo.rot_y(0.0))
			rig.call("salta_al_bersaglio")
			for k in 4:
				await get_tree().process_frame
		else:
			cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
			cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
		if vis and vis.has_method("aggiorna_subito"):
			vis.aggiorna_subito()
		# le lampade accese sono le più vicine alla telecamera: si sceglie subito (Edificio lo fa ogni 0,25 s, e con il
		# disegno lento la foto potrebbe partire prima, con le lampade della vista di prima)
		var edificio: Node = partita.get_node_or_null("Edificio")
		if edificio and edificio.has_method("_aggiorna_luci"):
			edificio.call("_aggiorna_luci", true)
		for k in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var oggetti := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		var primitive := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var chiamate := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		# le persone che la telecamera disegna: visibili e con lo strato di resa nella sua maschera
		var persone := 0
		if pop:
			for c in pop.get_children():
				if c is Node3D and (c as Node3D).is_visible_in_tree() and _disegnato(c, cam):
					persone += 1
		get_viewport().get_texture().get_image().save_png("res://foto/viste_%s_%s.png" % [etichetta, v[0]])
		# tempo medio di un fotogramma da qui
		var tf := Time.get_ticks_usec()
		for k in FOTOGRAMMI:
			await RenderingServer.frame_post_draw
		var ms := (Time.get_ticks_usec() - tf) / 1000.0 / FOTOGRAMMI
		_righe.append([v[0], chiamate, primitive, oggetti, persone, ms])
		if a.has("--stili"):
			await _confronta_stili(v[0])
	var testo := "viste (%s), qualità %s, renderer %s, argomenti %s\n" % [etichetta, qualita if qualita != "" else "predefinita",
		RenderingServer.get_current_rendering_method(), " ".join(a)]
	testo += "%-24s %9s %11s %9s %8s %9s\n" % ["vista", "chiamate", "primitive", "oggetti", "persone", "ms/fotog"]
	for r in _righe:
		testo += "%-24s %9d %11d %9d %8d %9.1f\n" % r
	print(testo)
	var f := FileAccess.open("res://foto/viste_%s.txt" % etichetta, FileAccess.WRITE)
	if f:
		f.store_string(testo)
	get_tree().quit(0 if not _righe.is_empty() else 1)


## --gemella: il costo della «telecamera gemella» (la tecnica B per le linee d'inchiostro, ARCHITETTURA.md, «Lo stile
## fumetto»): un SubViewport grande come lo schermo che ridisegna lo stesso mondo da una seconda telecamera, copia di
## quella vera a ogni fotogramma, senza luci (DEBUG_DRAW_UNSHADED: il meno che costerebbe una passata della profondità
## o delle normali fatta così). Non si guarda: si misura solo quanto costa in più.
var _cam_gemella: Camera3D
var _cam_vera: Camera3D


func _gemella(vera: Camera3D) -> void:
	var sv := SubViewport.new()
	sv.name = "Gemella"
	sv.size = get_viewport().get_visible_rect().size
	sv.world_3d = get_viewport().world_3d
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	sv.msaa_3d = Viewport.MSAA_DISABLED
	_cam_gemella = Camera3D.new()
	sv.add_child(_cam_gemella)
	add_child(sv)
	_cam_vera = vera
	_cam_gemella.make_current()


## Il tempo di un fotogramma nei tre stili (il più breve di GIRI, alternandoli) e le chiamate di disegno.
func _confronta_stili(nome: String) -> void:
	const GIRI := 6
	var prima := Stile.stile()
	var tempi := {}
	var chiamate := {}
	for giro in GIRI:
		for s in Stile.STILI:
			Stile.imposta_stile(s)
			for k in 2:
				await RenderingServer.frame_post_draw
			for k in 2:
				var t := Time.get_ticks_usec()
				await RenderingServer.frame_post_draw
				tempi[s] = minf(tempi.get(s, INF), (Time.get_ticks_usec() - t) / 1000.0)
			chiamate[s] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	Stile.imposta_stile(prima)
	var riga := "stili %-24s" % nome
	for s in Stile.STILI:
		riga += "  %s %.0f ms, %d chiamate" % [s, tempi[s], chiamate[s]]
	print(riga)


func _process(_dt: float) -> void:
	if _cam_gemella and is_instance_valid(_cam_vera):
		_cam_gemella.projection = _cam_vera.projection
		_cam_gemella.size = _cam_vera.size
		_cam_gemella.fov = _cam_vera.fov
		_cam_gemella.near = _cam_vera.near
		_cam_gemella.far = _cam_vera.far
		_cam_gemella.cull_mask = _cam_vera.cull_mask
		_cam_gemella.global_transform = _cam_vera.global_transform


func _disegnato(n: Node, cam: Camera3D) -> bool:
	for g in n.find_children("*", "GeometryInstance3D", true, false):
		if (g as GeometryInstance3D).layers & cam.cull_mask:
			return true
	return false


func _visibilita(partita: Node) -> Node:
	var e := partita.get_node_or_null("Edificio")
	return e.get_node_or_null("Visibilita") if e else null


func _arg(a: PackedStringArray, nome: String, predefinito: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else predefinito
