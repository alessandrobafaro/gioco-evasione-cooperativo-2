extends Node
## Prova delle opzioni grafiche (src/stile/opzioni.gd, src/ui/menu/pannello_opzioni.gd): applicazione, salvataggio
## in user://, rilettura all'avvio, il pannello dei due menu, il tasto F2 del contatore. Usa un file suo
## (user://opzioni_prova.cfg) e alla fine rimette le opzioni di prima.
## Uso: strumenti/prova.sh res://test/rifinitura/prova_opzioni.tscn

const Opzioni := preload("res://src/stile/opzioni.gd")
const PannelloOpzioni := preload("res://src/ui/menu/pannello_opzioni.gd")
const FILE_PROVA := "user://opzioni_prova.cfg"

var errori: PackedStringArray = []


func ok(cond: bool, cosa: String) -> void:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)


func _ready() -> void:
	var o: Node = Stile.opzioni()
	ok(o != null, "Stile.opzioni() c'è da subito (figlio dell'autoload Stile)")
	if o == null:
		_fine()
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE_PROVA))
	o.file = FILE_PROVA
	o.carica()
	o.applica_tutto()
	ok(o.valore("qualita") == "alta" and o.valore("occlusione") == true and o.valore("contatore_fps") == false,
		"senza file valgono le predefinite (qualità alta, occlusione, niente contatore)")
	ok(o.valore("stile") == "plastica" and Stile.plastica() and not Stile.fumetto(), "lo stile predefinito è la plastica lucida")
	ok(o.valore("linee") == true and o.valore("linee_tremano") == false, "chi passa al fumetto trova le linee d'inchiostro accese e ferme")
	_file_vecchi(o)
	ok(int(Opzioni.QUALITA["alta"]["linee"]) == 2 and int(Opzioni.QUALITA["media"]["linee"]) == 1 and int(Opzioni.QUALITA["bassa"]["linee"]) == 0,
		"le linee costano meno a ogni qualità più bassa (17, 9, 5 letture per pixel)")
	var vp := get_viewport()
	ok(vp.msaa_3d == Viewport.MSAA_4X and is_equal_approx(vp.scaling_3d_scale, 1.0) and Stile.livello_ombre() == 2 and Stile.livello_occlusione_ambientale() == 1,
		"alta: MSAA 4× (come il progetto), scala 1, ombre a due fasce, occlusione ambientale accesa (msaa %d, scala %.2f, ombre %d)" % [vp.msaa_3d,
		vp.scaling_3d_scale, Stile.livello_ombre()])
	# un nodo di ombre di contatto come quelli dell'Edificio e degli Arredi: segue l'opzione «occlusione_ambientale»
	var ombre: Node = Stile.ombre_contatto()
	var fasce: MultiMeshInstance3D = ombre.nodo("OmbreProva", [ombre.bordo(Vector3.ZERO, Vector3(1, 0, 0), Vector3(0, 0, 0.3), 0.3)])
	add_child(fasce)
	ok(vp.use_occlusion_culling, "occlusione accesa sulla finestra")

	# ---- le tre qualità
	o.imposta("qualita", "media", false)
	# nel renderer Compatibility l'FXAA non c'è: lì la qualità media prende l'MSAA 2× (Opzioni.MSAA_INVECE_DI_FXAA)
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var aa_media := (vp.msaa_3d == Opzioni.MSAA_INVECE_DI_FXAA and vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED) if compat \
		else (vp.msaa_3d == Viewport.MSAA_DISABLED and vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA)
	ok(aa_media and is_equal_approx(vp.scaling_3d_scale, 0.85)
		and Stile.livello_ombre() == 1 and Stile.livello_occlusione_ambientale() == 1 and fasce.visible and is_equal_approx(vp.mesh_lod_threshold, 1.5),
		"media: %s, scala 0,85, ombre a una fascia, occlusione ambientale accesa, dettaglio 1,5" % ("MSAA 2× (Compatibility: l'FXAA non c'è)" if compat else "FXAA"))
	var sole: DirectionalLight3D = Stile.sole()
	add_child(sole)
	ok(sole.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL and is_equal_approx(sole.directional_shadow_max_distance, 20.0),
		"un sole nuovo prende le ombre della qualità media")
	o.imposta("qualita", "bassa", false)
	ok(vp.msaa_3d == Viewport.MSAA_DISABLED and vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED and is_equal_approx(vp.scaling_3d_scale, 0.7)
		and Stile.livello_ombre() == 0 and not sole.shadow_enabled,
		"bassa: niente antialiasing, scala 0,7, niente ombre del sole (anche sul sole che c'era già)")
	ok(Stile.livello_occlusione_ambientale() == 1 and fasce.visible, "in bassa le ombre di contatto restano (costano poco: una chiamata per piano)")
	var amb: WorldEnvironment = Stile.ambiente()
	add_child(amb)
	ok(amb.get_node_or_null("Contorni") == null and amb.get_node_or_null("OcclusioneAmbientale") == null,
		"l'ambiente non disegna contorni neri né l'occlusione a schermo intero")
	o.imposta("occlusione_ambientale", false, false)
	ok(not fasce.visible and Stile.livello_occlusione_ambientale() == 0 and not ombre.attive(), "l'opzione «occlusione ambientale» spegne le ombre di contatto")
	o.imposta("qualita", "alta", false)
	ok(not fasce.visible and Stile.livello_occlusione_ambientale() == 0, "cambiare qualità non le riaccende")
	o.imposta("occlusione_ambientale", true, false)
	ok(fasce.visible and Stile.livello_occlusione_ambientale() == 1, "e l'opzione le riaccende")
	fasce.free()
	ok(sole.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "tornando ad alta le ombre tornano a due fasce")
	o.imposta("scala_3d", 0.6, false)
	ok(is_equal_approx(vp.scaling_3d_scale, 0.6), "la risoluzione 3D scelta a mano vince su quella della qualità (0,6)")
	o.imposta("scala_3d", 7.0, false)
	ok(is_equal_approx(float(o.valore("scala_3d")), 1.0), "valori fuori misura si tagliano (scala 7 → 1)")
	o.imposta("occlusione", false, false)
	ok(not vp.use_occlusion_culling, "occlusione spenta")
	ok(is_equal_approx(float(o.valore("zoom")), TelecameraGiocatore.ZOOM_INIZIALE), "lo zoom della vista predefinito è %.0f m" % TelecameraGiocatore.ZOOM_INIZIALE)
	o.imposta("zoom", 20.0, false)
	ok(is_equal_approx(TelecameraGiocatore.zoom_scelto(), 20.0), "la vista legge lo zoom iniziale scelto (20 m)")
	var rig := TelecameraGiocatore.new()
	add_child(rig)
	o.imposta("zoom", 16.0, false)
	ok(is_equal_approx(rig.zoom, 16.0), "una vista che c'è già prende lo zoom nuovo quando cambia l'opzione (%.1f)" % rig.zoom)
	rig.free()
	o.imposta("zoom", 99.0, false)
	ok(is_equal_approx(float(o.valore("zoom")), TelecameraGiocatore.ZOOM_MAX), "zoom fuori misura si taglia (99 → %.0f)" % TelecameraGiocatore.ZOOM_MAX)
	o.imposta("zoom", 20.0, false)

	# ---- contatore dei fotogrammi, anche con F2
	ok(InputMap.has_action("contatore_fps"), "c'è l'azione contatore_fps")
	var f2 := false
	for ev in InputMap.action_get_events("contatore_fps"):
		if ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_F2:
			f2 = true
	ok(f2, "l'azione contatore_fps è il tasto F2")
	var premi := InputEventKey.new()
	premi.physical_keycode = KEY_F2
	premi.pressed = true
	vp.push_input(premi)
	await get_tree().process_frame
	ok(bool(o.valore("contatore_fps")), "F2 accende il contatore")
	var cont: CanvasLayer = o.get_node_or_null("ContatoreFotogrammi")
	ok(cont != null and cont.visible, "il contatore si vede")
	for k in 40:
		await get_tree().process_frame
	var testo: String = (cont.get_child(0) as Label).text if cont else ""
	ok(testo.contains("fps") and testo.contains("chiamate"), "il contatore scrive fps, millisecondi e chiamate («%s»)" % testo.replace("\n", " / "))
	var lascia := premi.duplicate()
	lascia.pressed = false
	vp.push_input(lascia)
	vp.push_input(premi.duplicate())
	await get_tree().process_frame
	ok(not bool(o.valore("contatore_fps")) and not cont.visible, "F2 di nuovo lo spegne")

	# ---- salvataggio e rilettura all'avvio
	o.imposta("qualita", "media", false)
	o.imposta("schermo_intero", true, false)
	o.imposta("vsync", false, false)
	o.imposta("contatore_fps", true, false)
	o.imposta("linee_tremano", true, false)
	o.imposta("stile", "fumetto", false)
	o.salva()
	ok(FileAccess.file_exists(FILE_PROVA), "salvate in %s" % FILE_PROVA)
	var nuove: Node = Opzioni.new()
	nuove.file = FILE_PROVA
	vp.scaling_3d_scale = 1.0
	add_child(nuove)        # _ready: carica e applica, come all'avvio del gioco
	ok(nuove.valore("qualita") == "media" and nuove.valore("schermo_intero") == true and nuove.valore("vsync") == false
		and is_equal_approx(float(nuove.valore("zoom")), 20.0) and nuove.valore("occlusione") == false and nuove.valore("contatore_fps") == true
		and nuove.valore("linee_tremano") == true and nuove.valore("stile") == "fumetto",
		"un avvio nuovo rilegge tutto, anche il fumetto scelto adesso (%s)" % str(nuove.valori))
	ok(is_equal_approx(vp.scaling_3d_scale, 1.0), "e applica: la scala 3D scelta a mano (1) e non quella della qualità media")
	nuove.queue_free()

	# ---- il pannello del menu
	var tema := Control.new()
	tema.theme = preload("res://src/ui/menu/tema_menu.gd").crea()
	add_child(tema)
	var p: PanelContainer = PannelloOpzioni.new()
	tema.add_child(p)
	await get_tree().process_frame
	ok(p._qualita.selected == 1 and p._contatore.button_pressed, "il pannello mostra i valori di adesso (media, contatore acceso)")
	p._qualita.select(2)
	p._qualita.item_selected.emit(2)
	ok(o.valore("qualita") == "bassa" and Stile.livello_ombre() == 0, "scegliere «Bassa» nel pannello cambia la qualità")
	ok(is_equal_approx(p._zoom.value, 20.0) and p._valore_zoom.text == "20 m", "il cursore dello zoom mostra lo zoom di adesso («%s»)" % p._valore_zoom.text)
	p._zoom.value = 9.0
	ok(is_equal_approx(float(o.valore("zoom")), 9.0) and p._valore_zoom.text == "9 m", "il cursore cambia lo zoom della vista")
	p._contatore.button_pressed = false
	ok(not bool(o.valore("contatore_fps")), "l'interruttore spegne il contatore")
	# lo stile (ARCHITETTURA.md, «Lo stile plastica lucida» e «Lo stile fumetto»)
	ok(p._stile.item_count == 3 and p._stile.get_item_text(0) == "Plastica lucida", "tre stili, per primo la plastica lucida")
	ok(p._stile.selected == 1 and p._linee.button_pressed and p._linee_tremano.button_pressed and _righe_linee(p) == 2,
		"il pannello mostra lo stile (fumetto, linee accese e che tremano)")
	p._linee_tremano.button_pressed = false
	ok(not bool(o.valore("linee_tremano")), "l'interruttore ferma le linee")
	p._linee.button_pressed = false
	ok(not bool(o.valore("linee")) and p._linee_tremano.disabled, "l'interruttore spegne le linee (e «che tremano» non si sceglie più)")
	p._linee.button_pressed = true
	p._stile.select(2)
	p._stile.item_selected.emit(2)
	ok(o.valore("stile") == "cartone" and not Stile.fumetto() and not Stile.plastica() and _righe_linee(p) == 0,
		"scegliere «Cartone» cambia lo stile (e le righe delle linee spariscono)")
	var c := ConfigFile.new()
	c.load(FILE_PROVA)
	ok(String(c.get_value("opzioni", "qualita", "")) == "bassa" and String(c.get_value("opzioni", "stile", "")) == "cartone",
		"quello che si sceglie nel pannello si salva subito")
	p._stile.select(1)
	p._stile.item_selected.emit(1)
	ok(o.valore("stile") == "fumetto" and Stile.fumetto() and _righe_linee(p) == 2, "scegliere «Fumetto» le fa tornare")
	p._stile.select(0)
	p._stile.item_selected.emit(0)
	ok(o.valore("stile") == "plastica" and Stile.plastica() and not Stile.fumetto() and _righe_linee(p) == 0,
		"e «Plastica lucida» le nasconde")
	var chiuso := [false]
	p.chiuso.connect(func() -> void: chiuso[0] = true)
	(p.find_child("Chiudi", true, false) as Button).pressed.emit()
	ok(chiuso[0], "«Chiudi» chiude")

	# ---- i due menu hanno il bottone
	var mp: CanvasLayer = load("res://src/ui/menu/menu_partita.gd").new()
	add_child(mp)
	await get_tree().process_frame
	mp.apri()
	var b: Button = mp.find_child("BottoneOpzioni", true, false)
	ok(b != null, "il menu di pausa ha «Opzioni»")
	if b:
		b.pressed.emit()
		ok((mp.find_child("PannelloOpzioni", true, false) as Control).visible, "e lo apre")
		mp.chiudi()
	mp.queue_free()
	var menu: Control = load("res://src/ui/menu/menu.gd").new()
	add_child(menu)
	await get_tree().process_frame
	var bm: Button = menu.find_child("BottoneOpzioni", true, false)
	ok(bm != null, "il menu iniziale ha «Opzioni»")
	if bm:
		bm.pressed.emit()
		ok((menu.find_child("VeloOpzioni", true, false) as Control).visible, "e lo apre")
	menu.queue_free()

	# ---- si rimette tutto com'era
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE_PROVA))
	o.file = Opzioni.FILE
	o.carica()
	o.applica_tutto()
	_fine()


## Quante righe delle linee d'inchiostro si vedono nel pannello (l'interruttore con la sua etichetta).
func _righe_linee(p: PanelContainer) -> int:
	var n := 0
	for i in range(0, p._solo_fumetto.size(), 2):
		var etichetta: Control = p._solo_fumetto[i]
		var interruttore: Control = p._solo_fumetto[i + 1]
		if etichetta.visible != interruttore.visible:
			return -1
		n += 1 if interruttore.visible else 0
	return n


## I file salvati prima della plastica lucida (senza «versione»): il fumetto, che era il predefinito, diventa plastica una
## volta sola; il cartone, che qualcuno ha scelto, resta. Lascia le opzioni predefinite e nessun file.
func _file_vecchi(o: Node) -> void:
	var scrivi := func(valori: Dictionary) -> void:
		var c := ConfigFile.new()
		for k in valori:
			c.set_value("opzioni", k, valori[k])
		c.save(FILE_PROVA)
		o.carica()
		o.applica_tutto()
	scrivi.call({"stile": "fumetto", "zoom": 20.0, "linee_tremano": true})
	ok(o.valore("stile") == "plastica" and Stile.plastica(), "un file di prima con «fumetto» passa alla plastica lucida")
	ok(is_equal_approx(float(o.valore("zoom")), 20.0) and o.valore("linee_tremano") == true, "e le altre scelte restano")
	o.imposta("contatore_fps", false)      # una scelta qualsiasi riscrive il file
	o.carica()
	ok(o.valore("stile") == "plastica", "riscritto il file, resta la plastica")
	o.imposta("stile", "fumetto")
	o.carica()
	ok(o.valore("stile") == "fumetto", "chi poi sceglie il fumetto se lo tiene")
	scrivi.call({"stile": "cartone"})
	ok(o.valore("stile") == "cartone", "un file di prima con «cartone» resta com'è")
	scrivi.call({"stile": "acquerello"})
	ok(o.valore("stile") == "plastica", "uno stile che non c'è diventa il predefinito")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE_PROVA))
	o.carica()
	o.applica_tutto()


func _fine() -> void:
	print("")
	print("prova_opzioni: " + ("tutto a posto" if errori.is_empty() else "%d errori" % errori.size()))
	get_tree().quit(0 if errori.is_empty() else 1)
