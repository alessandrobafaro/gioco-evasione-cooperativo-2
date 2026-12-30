extends Node
## Opzioni — le opzioni grafiche e di controllo, salvate in user://opzioni.cfg e applicate all'avvio. È un figlio
## dell'autoload Stile (Stile.opzioni()), così c'è da subito anche nel menu, prima della partita.
##
##   stile            "plastica" (la plastica lucida, il predefinito: un diorama giocattolo; ARCHITETTURA.md, «Lo stile
##                    plastica lucida») | "fumetto" (inchiostro, tratteggio, carta; «Lo stile fumetto») | "cartone"
##                    (colori pieni e ombre a bande)
##   linee            true: le linee d'inchiostro del fumetto (la passata che legge la profondità, src/stile/linee.gd);
##                    false: il resto del fumetto resta, senza nessuna lettura dello schermo né della profondità
##   linee_tremano    true: le linee ribollono, come in un cartone animato disegnato a mano (8 volte al secondo)
##   qualita          "alta" | "media" | "bassa" (vedi QUALITA: ombre del sole, antialiasing, scala 3D,
##                    dettaglio degli oggetti lontani, quante letture fanno le linee d'inchiostro)
##   scala_3d         0 = quella della qualità; oppure 0,5–1,0 (la scena 3D si disegna più piccola e si allarga;
##                    l'interfaccia resta nitida)
##   schermo_intero   true / false
##   vsync            sincronia verticale, true / false
##   occlusione_ambientale  true: gli spigoli delle stanze e il pavimento sotto mobili e persone sono più scuri
##                    (le ombre di contatto di Stile, fatte di geometria: uguali e accese in tutte le qualità)
##   occlusione       true: muri e solai nascondono quello che hanno dietro (occlusione di Godot, molto più veloce;
##                    raramente un oggetto piccolo e lontano visto da una fessura sparisce per un attimo)
##   zoom             lo zoom con cui comincia la vista isometrica: metri di mondo dall'alto in basso dello schermo
##                    (6–30, TelecameraGiocatore.ZOOM_MIN–ZOOM_MAX); in partita lo cambia la rotella
##   contatore_fps    il contatore dei fotogrammi in basso a destra (anche con F2, azione "contatore_fps")
##   minimappa        la minimappa in basso a destra durante la partita (src/ui/hud/minimappa.gd, che la legge da sé)
##   volume_generale, volume_effetti, volume_interfaccia, volume_ambiente
##                    0–1: i volumi dei bus dei suoni (Master, Effetti, Interfaccia, Ambiente; li applica
##                    l'autoload Suoni, src/suoni/suoni.gd, che all'avvio li legge da qui)
##   muto_senza_fuoco true: il gioco tace quando la finestra perde il fuoco
##
## Il file porta la sua versione (VERSIONE). Un file di una versione più vecchia si aggiorna quando si legge (_aggiorna):
## dalla 1 alla 2 il predefinito dello stile è passato da «fumetto» a «plastica», e chi aveva salvato «fumetto» senza
## averlo scelto prende la plastica, una volta sola; se poi sceglie il fumetto, resta quello.
##
## valore(chiave), imposta(chiave, valore, salva := true), salva(), carica(), applica_tutto(); segnale cambiate(chiave).

signal cambiate(chiave: String)

const FILE := "user://opzioni.cfg"
const SEZIONE := "opzioni"
## La versione del file (chiave «versione»; i file senza sono della 1).
const VERSIONE := 2
const PREDEFINITE := {
	"stile": "plastica",
	"linee": true,
	"linee_tremano": false,
	"qualita": "alta",
	"scala_3d": 0.0,
	"schermo_intero": false,
	"vsync": true,
	"occlusione": true,
	"occlusione_ambientale": true,
	"zoom": 12.0,
	"contatore_fps": false,
	"minimappa": true,
	"volume_generale": 0.8,
	"volume_effetti": 1.0,
	"volume_interfaccia": 0.8,
	"volume_ambiente": 1.0,
	"muto_senza_fuoco": true,
}
## ombre: 2 sole con due fasce fino a 30 m, 1 una fascia fino a 20 m, 0 niente (nel renderer compatibility il sole non
## ha mai ombre); msaa: Viewport.MSAA (2 = 4×, quello che il progetto aveva già);
## (l'occlusione ambientale non è qui: le ombre di contatto costano poco e restano accese in tutte le qualità);
## fxaa: antialiasing a schermo (economico; nel renderer Compatibility non c'è: lì al suo posto l'MSAA 2×, vedi
## MSAA_INVECE_DI_FXAA); scala: risoluzione della scena 3D; lod: soglia dei livelli di dettaglio (più alta = gli oggetti
## lontani si semplificano prima); linee: le linee d'inchiostro del fumetto, 2 = 17 letture della profondità per pixel
## (sagome piene), 1 = 9 (sagome più sottili), 0 = 5 (linee di un paio di pixel).
const QUALITA := {
	"alta": {"ombre": 2, "msaa": 2, "fxaa": false, "scala": 1.0, "lod": 1.0, "linee": 2},
	"media": {"ombre": 1, "msaa": 0, "fxaa": true, "scala": 0.85, "lod": 1.5, "linee": 1},
	"bassa": {"ombre": 0, "msaa": 0, "fxaa": false, "scala": 0.7, "lod": 3.0, "linee": 0},
}
const STILI := ["plastica", "fumetto", "cartone"]
const NOMI_STILI := {"plastica": "Plastica lucida", "fumetto": "Fumetto", "cartone": "Cartone"}
const NOMI_QUALITA := {"alta": "Alta", "media": "Media", "bassa": "Bassa"}
## L'antialiasing a schermo (FXAA) c'è solo nei renderer Forward+ e Mobile: chiederlo nel Compatibility fa scrivere a
## Godot un avviso e non fa niente. Lì una qualità con l'FXAA prende invece questo MSAA (che il Compatibility ha).
const MSAA_INVECE_DI_FXAA := Viewport.MSAA_2X

## Il file dove si salvano (le prove ne usano un altro).
var file := FILE
var valori: Dictionary = PREDEFINITE.duplicate()

var _contatore: CanvasLayer
var _testo: Label
var _tempi: PackedFloat32Array = []
var _attesa := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	carica()
	applica_tutto()


func valore(chiave: String) -> Variant:
	return valori.get(chiave, PREDEFINITE.get(chiave))


## I parametri della qualità scelta (vedi QUALITA).
func qualita() -> Dictionary:
	return QUALITA.get(String(valore("qualita")), QUALITA["alta"])


## Cambia un'opzione, la applica subito e (se `salva_subito`) la scrive su disco.
func imposta(chiave: String, v: Variant, salva_subito: bool = true) -> void:
	if not PREDEFINITE.has(chiave):
		push_warning("Opzioni: opzione sconosciuta %s" % chiave)
		return
	valori[chiave] = _pulisci(chiave, v)
	_applica(chiave)
	if salva_subito:
		salva()
	cambiate.emit(chiave)


func salva() -> void:
	var c := ConfigFile.new()
	c.set_value(SEZIONE, "versione", VERSIONE)
	for k in valori:
		c.set_value(SEZIONE, k, valori[k])
	c.save(file)


## Rilegge il file (quello che manca prende il valore predefinito). Non applica: per quello applica_tutto().
func carica() -> void:
	valori = PREDEFINITE.duplicate()
	var c := ConfigFile.new()
	if c.load(file) != OK:
		return
	for k in PREDEFINITE:
		if c.has_section_key(SEZIONE, k):
			valori[k] = _pulisci(k, c.get_value(SEZIONE, k))
	_aggiorna(int(c.get_value(SEZIONE, "versione", 1)))


# Porta alla versione di adesso i valori letti da un file più vecchio (il file si riscrive alla prossima scelta, con la
# versione nuova).
func _aggiorna(versione: int) -> void:
	if versione < 2 and String(valori["stile"]) == "fumetto":
		valori["stile"] = "plastica"


func applica_tutto() -> void:
	for k in PREDEFINITE:
		_applica(k)


func _pulisci(chiave: String, v: Variant) -> Variant:
	match chiave:
		"stile":
			return String(v) if String(v) in STILI else String(PREDEFINITE["stile"])
		"qualita":
			return String(v) if QUALITA.has(String(v)) else "alta"
		"scala_3d":
			var f := float(v)
			return 0.0 if f <= 0.0 else clampf(f, 0.5, 1.0)
		"zoom":
			# fra TelecameraGiocatore.ZOOM_MIN e ZOOM_MAX (qui i numeri: Stile è un autoload e viene prima)
			return clampf(float(v), 6.0, 30.0) if (v is float or v is int) else float(PREDEFINITE[chiave])
		"volume_generale", "volume_effetti", "volume_interfaccia", "volume_ambiente":
			return clampf(float(v), 0.0, 1.0) if (v is float or v is int) else float(PREDEFINITE[chiave])
		_:
			return bool(v)


func _applica(chiave: String) -> void:
	match chiave:
		"stile":
			# le linee e la grana le accende e le spegne la telecamera della vista isometrica, che ascolta `cambiate`
			var stile := get_parent()
			if stile and stile.has_method("imposta_stile"):
				stile.imposta_stile(String(valore("stile")))
		"qualita", "scala_3d", "occlusione_ambientale":
			_applica_qualita()
		"schermo_intero":
			if _con_finestra():
				var si := bool(valore("schermo_intero"))
				var adesso := DisplayServer.window_get_mode()
				var pieno := adesso == DisplayServer.WINDOW_MODE_FULLSCREEN or adesso == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
				if si != pieno:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if si else DisplayServer.WINDOW_MODE_WINDOWED)
		"vsync":
			if _con_finestra():
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(valore("vsync")) else DisplayServer.VSYNC_DISABLED)
		"contatore_fps":
			_mostra_contatore(bool(valore("contatore_fps")))
		"occlusione":
			# serve anche l'impostazione del progetto (rendering/occlusion_culling/use_occlusion_culling), che c'è
			var vp := get_viewport() if is_inside_tree() else null
			if vp:
				vp.use_occlusion_culling = bool(valore("occlusione")) and bool(ProjectSettings.get_setting("rendering/occlusion_culling/use_occlusion_culling", false))
		"volume_generale", "volume_effetti", "volume_interfaccia", "volume_ambiente", "muto_senza_fuoco":
			# l'autoload Suoni viene dopo Stile: all'avvio non c'è ancora e si prende i valori da sé
			var suoni := get_node_or_null("/root/Suoni")
			if suoni:
				suoni.call("applica_opzione", chiave, valore(chiave))


func _applica_qualita() -> void:
	var q := qualita()
	var vp := get_viewport() if is_inside_tree() else null
	if vp:
		var msaa := int(q["msaa"])
		var fxaa := bool(q["fxaa"])
		if fxaa and _compatibility():
			fxaa = false
			msaa = maxi(msaa, MSAA_INVECE_DI_FXAA)
		vp.msaa_3d = msaa as Viewport.MSAA
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if fxaa else Viewport.SCREEN_SPACE_AA_DISABLED
		var scala := float(valore("scala_3d"))
		vp.scaling_3d_scale = scala if scala > 0.0 else float(q["scala"])
		# FSR (più nitido della bilineare) c'è solo nei renderer Forward+ e Mobile
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if _compatibility() or vp.scaling_3d_scale >= 0.999 else Viewport.SCALING_3D_MODE_FSR
		vp.mesh_lod_threshold = float(q["lod"])
	var stile := get_parent()
	if stile and stile.has_method("imposta_ombre"):
		# le ombre di contatto costano qualche chiamata di disegno: accese in tutte le qualità, le spegne solo l'opzione
		stile.imposta_occlusione_ambientale(1 if bool(valore("occlusione_ambientale")) else 0)
		stile.imposta_ombre(int(q["ombre"]))


func _compatibility() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


func _con_finestra() -> bool:
	return DisplayServer.get_name() != "headless"


# ---------------------------------------------------------------- contatore dei fotogrammi

func _unhandled_input(e: InputEvent) -> void:
	if InputMap.has_action("contatore_fps") and e.is_action_pressed("contatore_fps"):
		imposta("contatore_fps", not bool(valore("contatore_fps")))
		get_viewport().set_input_as_handled()


func _mostra_contatore(si: bool) -> void:
	if si and _contatore == null:
		_contatore = CanvasLayer.new()
		_contatore.name = "ContatoreFotogrammi"
		_contatore.layer = 120
		_testo = Label.new()
		_testo.add_theme_font_size_override("font_size", 16)
		_testo.add_theme_color_override("font_color", Color(1, 1, 1))
		_testo.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		_testo.add_theme_constant_override("outline_size", 5)
		_testo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_testo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_testo.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_testo.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_testo.offset_right = -12
		_testo.offset_bottom = -8
		_testo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_contatore.add_child(_testo)
		add_child(_contatore)
		_tempi.clear()
		_attesa = 0.0
	if _contatore:
		_contatore.visible = si
	set_process(si)


func _process(dt: float) -> void:
	if _contatore == null or not _contatore.visible:
		return
	_tempi.append(dt)
	_attesa -= dt
	if _attesa > 0.0:
		return
	_attesa = 0.5
	_testo.text = testo_contatore()


## Il testo del contatore: fotogrammi al secondo, tempo medio e peggiore dell'ultimo mezzo secondo, chiamate di
## disegno e primitive del fotogramma, qualità. È quello che l'autore può dire per sapere come gira il gioco.
func testo_contatore() -> String:
	var somma := 0.0
	var peggiore := 0.0
	for t in _tempi:
		somma += t
		peggiore = maxf(peggiore, t)
	var n := maxi(_tempi.size(), 1)
	_tempi.clear()
	var media := somma / n
	var fps := 1.0 / media if media > 0.0 else 0.0
	var chiamate := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var primitive := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	return "%d fps  ·  %.1f ms (peggiore %.1f)\n%d chiamate · %.2f M primitive · qualità %s" % [
		roundi(fps), media * 1000.0, peggiore * 1000.0, chiamate, primitive / 1000000.0,
		NOMI_QUALITA.get(String(valore("qualita")), "")]
