extends CanvasLayer
## La minimappa (Gioco.interfaccia.minimappa), in basso a destra durante la partita: il pezzo di pianta del piano in cui
## sono (Giocatore.piano(), come la mappa) attorno al mio personaggio, col nord in alto come la mappa (M), con gli
## stessi colori delle stanze (al mio posto, fuori posto, vietato), gli stessi muri e le stesse aperture: il foglio è
## pianta.gd. Io sono la freccia di dove guardo (la telecamera), al centro; gli altri tre sono i loro segnalini,
## attenuati e con una freccetta su o giù se stanno su un altro piano, sul bordo nella loro direzione se sono fuori dal
## riquadro. Mostra solo quello che mostra la mappa: niente agenti, detenuti né telecamere, e niente segnalino per chi
## è già fuori sulla strada. Uguale per chi ospita e per chi si collega (legge Gioco.giocatori(), come la mappa).
##
## La crea il HUD (hud.gd) come strato suo, sopra i nomi dei compagni e l'indicatore dello sguardo (50) e sotto mappa e
## taccuino (55). Si nasconde con mappa e taccuino aperti, con un riquadro di lettura o di scelta del HUD, con il menu
## di pausa, con le schermate della giornata (fine, notte, vittoria), quando non controllo nessun personaggio e se
## l'opzione «minimappa» è spenta (Stile.opzioni()). Con il contatore dei fotogrammi acceso (anche lui in basso a
## destra) sale un po'.
##
## Prestazioni: il foglio con il piano intero si disegna una volta sola in una texture (un SubViewport solo 2D, che
## si aggiorna una volta e poi resta fermo), e di nuovo solo quando cambiano il piano, il personaggio che controllo, le
## classi delle stanze (Gioco.zone.classi_cambiate) o la grandezza della finestra; per il resto la texture si sposta
## soltanto, sotto un riquadro che la ritaglia (clip_contents): una chiamata di disegno sola. La texture ha i pixel
## veri dello schermo (lo stiramento della finestra, _fattore) e si mostra senza filtro, così le scritte restano
## nitide a 1280×720 come a 1920×1080. Posizione e segnalini si aggiornano AGGIORNAMENTI volte al secondo (e subito
## quando cambio piano), e i segnalini si ridisegnano solo se qualcosa è cambiato di almeno un pixel (o di due gradi),
## prima tutte le forme e poi tutte le lettere (meno chiamate di disegno).
##
## Per le prove: piano, centro (il punto di pianta al centro), scala (pixel per metro), a_minimappa(punto di pianta)
## -> punto nel riquadro, punto_foglio(punto di pianta) -> dove lo disegna davvero il foglio, segnalini(), freccia(),
## mostrata(), aggiorna_subito(), ridisegni_foglio, ridisegni_segni, foglio, riquadro().

const Pianta := preload("res://src/ui/mappa/pianta.gd")
const Pezzi := preload("res://src/ui/hud/pezzi_hud.gd")
const Tema := preload("res://src/ui/menu/tema_menu.gd")

const STRATO := 51
const LATO := 300.0                    # il riquadro, in pixel del HUD (disegnato per 1600×900)
const MARGINE := 20.0                  # dal bordo dello schermo, come mano e tasche
const DENTRO := 7.0                    # fra il bordo del riquadro e la pianta
const RAGGIO := 18.0                   # metri dal centro al bordo della pianta (in orizzontale e in verticale)
const CONO_LUNGHEZZA := 52.0           # il cono chiaro di dove guardo, in pixel
const CONO_APERTURA := 34.0            # gradi per parte
const SOPRA_CONTATORE := 48.0          # quanto sale con il contatore dei fotogrammi acceso
const AGGIORNAMENTI := 30.0            # al secondo
const RAGGIO_SEGNO := 10.0             # i segnalini degli altri
const RAGGIO_MIO := 10.0
const MISURE_NOMI := Vector2i(12, 14)  # le scritte dei nomi delle stanze (più piccole a 1280×720 non si leggono)
const PIANI: Array[String] = ["s", "pt", "p1", "t"]
const NOMI_PIANI := {"s": "Sotterraneo", "pt": "Piano terra", "p1": "Primo piano", "t": "Tetti"}

var piano := ""                        # il piano mostrato
var centro := Vector2.ZERO             # il punto di pianta al centro (dove sono io)
var scala := 1.0                       # pixel (del HUD) per metro
var foglio: Control                    # pianta.gd: il piano intero, dentro _cache
var ridisegni_foglio := 0              # quante volte si è disegnato il foglio (le prove controllano che sia raro)
var ridisegni_segni := 0               # e i segnalini

var _cornice: Panel
var _vista: Control
var _cache: SubViewport                # il foglio disegnato una volta in una texture
var _immagine: TextureRect             # quella texture, che si sposta sotto la vista
var _fattore := 1.0                    # pixel veri dello schermo per pixel del HUD
var _segni: Control
var _grassetto: FontVariation
var _attiva := true                    # l'opzione
var _contatore := false                # il contatore dei fotogrammi è acceso
var _attesa := 0.0
var _mio := ""
var _direzione := Vector2.UP           # dove guardo, a schermo
var _ultimi: Array = []                # i segnalini dell'ultimo aggiornamento
var _firma: Array = []


func _ready() -> void:
	name = "Minimappa"
	layer = STRATO
	var radice := Control.new()
	radice.name = "Radice"
	radice.theme = Pezzi.tema()
	radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(radice)
	_grassetto = FontVariation.new()
	_grassetto.base_font = radice.get_theme_default_font()
	_grassetto.variation_embolden = 0.8

	_cornice = Panel.new()
	_cornice.name = "Cornice"
	_cornice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cornice.add_theme_stylebox_override("panel", radice.theme.get_stylebox("panel", "Riquadro"))
	radice.add_child(_cornice)
	_vista = Control.new()
	_vista.name = "Vista"
	_vista.clip_contents = true
	_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista.position = Vector2(DENTRO, DENTRO)
	_vista.size = Vector2.ONE * (LATO - 2.0 * DENTRO)
	_cornice.add_child(_vista)
	var fondo := ColorRect.new()
	fondo.color = Pianta.COLORE_FONDO
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vista.add_child(fondo)
	scala = _vista.size.x * 0.5 / RAGGIO
	_cache = SubViewport.new()
	_cache.name = "Cache"
	_cache.disable_3d = true
	_cache.transparent_bg = true
	_cache.gui_disable_input = true
	_cache.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_cache)
	foglio = Control.new()
	foglio.name = "Foglio"
	foglio.set_script(Pianta)
	foglio.con_personaggi = false
	_cache.add_child(foglio)
	foglio.draw.connect(func() -> void: ridisegni_foglio += 1)
	_immagine = TextureRect.new()
	_immagine.name = "Pianta"
	_immagine.texture = _cache.get_texture()
	_immagine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_immagine.stretch_mode = TextureRect.STRETCH_SCALE
	_immagine.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_immagine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista.add_child(_immagine)
	_segni = Control.new()
	_segni.name = "Segni"
	_segni.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_segni.position = _vista.position
	_segni.size = _vista.size
	_segni.draw.connect(_disegna_segni)
	_cornice.add_child(_segni)

	var o := Stile.opzioni()
	if o:
		_attiva = bool(o.valore("minimappa"))
		_contatore = bool(o.valore("contatore_fps"))
		o.cambiate.connect(_su_opzione)
	_disponi()
	get_viewport().size_changed.connect(_adatta)
	_adatta()
	Gioco.iscritto.connect(func(nome: String, sistema: Node) -> void:
		if nome == "zone":
			_collega_zone(sistema))
	if Gioco.zone:
		_collega_zone(Gioco.zone)
	visible = false                    # si mostra al primo _process, se deve


func _collega_zone(z: Node) -> void:
	if not z.classi_cambiate.is_connected(_ridisegna_foglio):
		z.classi_cambiate.connect(_ridisegna_foglio)


## La texture del foglio ai pixel veri dello schermo (con lo stiramento della finestra, 0,8 a 1280×720, 1,2 a
## 1920×1080): il foglio ci si disegna con la scala e le scritte moltiplicate per quel fattore.
func _adatta() -> void:
	var f := get_viewport().get_final_transform().get_scale().x if get_viewport() else 1.0
	_fattore = f if f > 0.01 else 1.0
	var lato := Vector2(Pianta.LARGHEZZA, Pianta.PROFONDITA) * scala * _fattore
	_cache.size = Vector2i(lato.ceil())
	foglio.size = lato
	foglio.misure_nomi = Vector2i(roundi(MISURE_NOMI.x * _fattore), roundi(MISURE_NOMI.y * _fattore))
	_immagine.size = Vector2(_cache.size) / _fattore
	_ridisegna_foglio()


## Il foglio si ridisegna e la texture si aggiorna, una volta.
func _ridisegna_foglio() -> void:
	foglio.queue_redraw()
	_cache.render_target_update_mode = SubViewport.UPDATE_ONCE


func _su_opzione(chiave: String) -> void:
	var o := Stile.opzioni()
	match chiave:
		"minimappa":
			_attiva = bool(o.valore("minimappa"))
		"contatore_fps":
			_contatore = bool(o.valore("contatore_fps"))
			_disponi()


## In basso a destra; più su se c'è il contatore dei fotogrammi.
func _disponi() -> void:
	var su := SOPRA_CONTATORE if _contatore else 0.0
	_cornice.anchor_left = 1.0
	_cornice.anchor_right = 1.0
	_cornice.anchor_top = 1.0
	_cornice.anchor_bottom = 1.0
	_cornice.offset_left = -MARGINE - LATO
	_cornice.offset_right = -MARGINE
	_cornice.offset_top = -MARGINE - su - LATO
	_cornice.offset_bottom = -MARGINE - su


func mostrata() -> bool:
	return visible


## La direzione della mia freccia a schermo (col nord in alto: (0, −1) vuol dire che guardo a nord).
func freccia() -> Vector2:
	return _direzione


## Il riquadro della pianta, in coordinate del HUD (1600×900 o quello che dà lo stiramento).
func riquadro() -> Rect2:
	return _vista.get_global_rect()


## Da un punto di pianta al punto nel riquadro della pianta (0,0 in alto a sinistra), con la posizione di adesso.
func a_minimappa(q: Vector2) -> Vector2:
	return _vista.size * 0.5 + (q - centro) * scala


## Dove il foglio (la texture spostata) ha disegnato un punto di pianta, nel riquadro: deve essere a_minimappa(q).
func punto_foglio(q: Vector2) -> Vector2:
	return _immagine.position + foglio.a_schermo(q.x, q.y) / _fattore


func _deve_mostrarsi() -> bool:
	if not _attiva or Gioco.mio() == "" or Gioco.giocatore(Gioco.mio()) == null:
		return false
	var hud := get_parent() as CanvasLayer        # chi nasconde il HUD nasconde anche lei
	if hud and not hud.visible:
		return false
	if Gioco.giornata and not Gioco.giornata.in_corso():
		return false
	if Gioco.interfaccia and Gioco.interfaccia.has_method("modale_aperto") and Gioco.interfaccia.modale_aperto():
		return false
	for p in get_tree().get_nodes_in_group("pagine_regole"):
		if p.aperta():
			return false
	var partita := Gioco.partita()
	var menu := partita.get_node_or_null("MenuPartita") if partita else null
	if menu and menu.has_method("aperto") and menu.aperto():
		return false
	return true


func _process(dt: float) -> void:
	var si := _deve_mostrarsi()
	if si != visible:
		visible = si
		_attesa = 0.0
	if not si:
		return
	_attesa -= dt
	var g := Gioco.giocatore(Gioco.mio())
	if _attesa > 0.0 and g.piano() == piano:      # cambiando piano si aggiorna subito
		return
	_attesa = 1.0 / AGGIORNAMENTI
	aggiorna_subito()


## Rifà subito posizione, piano e segnalini (lo fa da sé AGGIORNAMENTI volte al secondo).
func aggiorna_subito() -> void:
	var mio := Gioco.mio()
	var g := Gioco.giocatore(mio)
	if g == null or not g.is_inside_tree():
		return
	var nuovo := g.piano()
	if nuovo != piano:
		piano = nuovo
		foglio.piano = nuovo
		_ridisegna_foglio()
	if mio != _mio:
		_mio = mio
		foglio.personaggio = mio       # le classi delle stanze sono per il personaggio che controllo
		_ridisegna_foglio()
	centro = g.pianta()
	_immagine.position = _vista.size * 0.5 - centro * scala
	_direzione = Pianta.verso(g)
	_ultimi = segnalini()
	var firma: Array = [piano, mio, roundi(rad_to_deg(_direzione.angle()) / 2.0)]
	for s in _ultimi:
		firma.append([s["personaggio"], Vector2i((s["punto"] as Vector2).round()), s["dentro"], s["verso"]])
	if firma != _firma:
		_firma = firma
		_segni.queue_redraw()


## Gli altri personaggi (non il mio, non chi è già fuori sulla strada): { personaggio, punto (nel riquadro, già portato
## dentro il bordo), dentro (si vede nel riquadro), piano, verso (+1 sta più su, −1 più giù, 0 sul mio piano),
## direzione (verso di lui dal centro, a schermo) }. Quelli su un altro piano vengono prima (si disegnano sotto).
func segnalini() -> Array:
	var out := []
	var fuori: Array = Gioco.giornata.fuori() if Gioco.giornata else []
	var i_mio := PIANI.find(piano)
	var meta := _vista.size * 0.5
	var limite := meta - Vector2.ONE * (RAGGIO_SEGNO + 4.0)
	for g in Gioco.giocatori():
		if g.personaggio == Gioco.mio() or g.personaggio in fuori:
			continue
		var pp := g.piano()
		var vero := a_minimappa(g.pianta())
		var rel := vero - meta
		var dentro := absf(rel.x) <= meta.x and absf(rel.y) <= meta.y
		var punto := vero
		if absf(rel.x) > limite.x or absf(rel.y) > limite.y:
			var t := minf(limite.x / maxf(absf(rel.x), 0.001), limite.y / maxf(absf(rel.y), 0.001))
			punto = meta + rel * t
		out.append({"personaggio": g.personaggio, "punto": punto, "dentro": dentro, "piano": pp,
			"verso": signi(PIANI.find(pp) - i_mio), "direzione": rel.normalized() if rel.length() > 0.01 else Vector2.ZERO})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["verso"] != 0 and b["verso"] == 0)
	return out


## I segnalini, in quest'ordine: il cono, le forme degli altri, le loro lettere, io sopra a tutti, la targhetta del
## piano, il bordo. Le forme insieme e le scritte insieme: meno cambi fra un tipo e l'altro, meno chiamate di disegno.
func _disegna_segni() -> void:
	ridisegni_segni += 1
	var ci := _segni
	var meta := _vista.size * 0.5
	_cono(ci, meta, _direzione)        # sotto a tutto: il cono chiaro di dove guardo
	for s in _ultimi:
		var p: Vector2 = s["punto"]
		var alfa := _alfa(s)
		var r := _raggio(s)
		var colore: Color = Pianta.COLORI_PERSONAGGI.get(s["personaggio"], Color.WHITE)
		if not s["dentro"]:
			# fuori dal riquadro: una punta verso di lui
			var u: Vector2 = s["direzione"]
			var v := Vector2(-u.y, u.x)
			var punta := PackedVector2Array([p + u * (r + 8.0), p + u * (r - 1.0) + v * 6.0, p + u * (r - 1.0) - v * 6.0])
			ci.draw_colored_polygon(punta, Color(Pianta.COLORE_MURO, alfa))
			var dentro_punta := PackedVector2Array([p + u * (r + 5.5), p + u * (r + 0.5) + v * 3.6, p + u * (r + 0.5) - v * 3.6])
			ci.draw_colored_polygon(dentro_punta, Color(colore, alfa))
		Pianta.segnalino(ci, p, r, s["personaggio"], _grassetto, false, Vector2.ZERO, alfa, false)
		if s["verso"] != 0:
			_freccetta(ci, p + Vector2(r * 0.95, -r * 0.95), s["verso"] > 0)
	for s in _ultimi:
		Pianta.scrivi_lettera(ci, s["punto"], _raggio(s), s["personaggio"], _grassetto, _alfa(s))
	# io, al centro, con la freccia di dove guardo
	Pianta.segnalino(ci, meta, RAGGIO_MIO, _mio, _grassetto, true, _direzione, 1.0, false)
	# il nome del piano, in alto a sinistra
	var testo: String = NOMI_PIANI.get(piano, piano)
	var misura := 15
	var dim := _grassetto.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura)
	var targhetta := StyleBoxFlat.new()
	targhetta.bg_color = Color(Tema.RIQUADRO, 0.86)
	targhetta.border_color = Tema.BORDO
	targhetta.set_border_width_all(1)
	targhetta.set_corner_radius_all(6)
	targhetta.anti_aliasing = true
	ci.draw_style_box(targhetta, Rect2(Vector2(5, 5), dim + Vector2(14, 6)))
	Pianta.scrivi_lettera(ci, meta, RAGGIO_MIO, _mio, _grassetto)
	ci.draw_string(_grassetto, Vector2(12, 8 + _grassetto.get_ascent(misura)), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, Tema.TESTO)
	# il bordo della pianta
	ci.draw_rect(Rect2(Vector2.ZERO, _vista.size), Pianta.COLORE_MURO, false, 2.0)


## Chi sta su un altro piano è attenuato; chi è fuori dal riquadro un po' più piccolo.
static func _alfa(s: Dictionary) -> float:
	return 1.0 if s["verso"] == 0 else 0.55


static func _raggio(s: Dictionary) -> float:
	return RAGGIO_SEGNO if s["dentro"] else RAGGIO_SEGNO - 1.5


## Il cono di dove guardo: chiaro vicino a me, sfuma verso il fondo.
func _cono(ci: CanvasItem, c: Vector2, direzione: Vector2) -> void:
	var punti := PackedVector2Array([c])
	var colori := PackedColorArray([Color(Tema.ACCENTO, 0.6)])
	var base := direzione.angle()
	for i in 9:
		var a := base + deg_to_rad(lerpf(-CONO_APERTURA, CONO_APERTURA, i / 8.0))
		punti.append(c + Vector2(cos(a), sin(a)) * CONO_LUNGHEZZA)
		colori.append(Color(Tema.ACCENTO, 0.0))
	ci.draw_polygon(punti, colori)


## Una freccetta su (o giù) accanto al segnalino di chi sta su un altro piano.
func _freccetta(ci: CanvasItem, c: Vector2, su: bool) -> void:
	var s := -1.0 if su else 1.0
	var fuori := PackedVector2Array([c + Vector2(0, 8.0 * s), c + Vector2(-7.5, -4.5 * s), c + Vector2(7.5, -4.5 * s)])
	ci.draw_colored_polygon(fuori, Pianta.COLORE_MURO)
	var dentro := PackedVector2Array([c + Vector2(0, 5.0 * s), c + Vector2(-4.6, -2.6 * s), c + Vector2(4.6, -2.6 * s)])
	ci.draw_colored_polygon(dentro, Color.WHITE)
