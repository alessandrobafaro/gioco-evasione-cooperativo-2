extends "res://src/ui/schermate/pagina.gd"
## La mappa (src/ui/mappa.tscn, Gioco.mappa), tasto M: la pianta del piano in cui sono, con i quattro personaggi
## (il mio evidenziato, con la freccia di dove guarda la telecamera), e i bottoni per guardare gli altri piani (anche
## 1–4, PagSu/PagGiù). Le stanze hanno il colore della loro classe per il mio personaggio: al suo posto, fuori posto,
## vietato. La pianta è pianta.gd, la stessa della minimappa (src/ui/hud/minimappa.gd).
##
## INTERFACCIA: apri(), chiudi(), alterna(), aperta() -> bool, mostra_piano(piano)

const Pianta := preload("res://src/ui/mappa/pianta.gd")
const PIANI: Array[String] = ["s", "pt", "p1", "t"]
const NOMI_PIANI := {"s": "Sotterraneo", "pt": "Piano terra", "p1": "Primo piano", "t": "Tetti"}

var pianta: Control
var _bottoni := {}
var _titolo: Label
var _legenda_mio: Label
var _attesa := 0.0


func _ready() -> void:
	super()
	azione = "mappa"
	Gioco.iscrivi("mappa", self)
	var margine := MarginContainer.new()
	margine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:
		margine.add_theme_constant_override("margin_" + lato, 28)
	contenuto.add_child(margine)
	var pannello := PanelContainer.new()
	margine.add_child(pannello)
	var colonna := VBoxContainer.new()
	colonna.add_theme_constant_override("separation", 12)
	pannello.add_child(colonna)
	var testa := HBoxContainer.new()
	testa.add_theme_constant_override("separation", 10)
	colonna.add_child(testa)
	_titolo = Label.new()
	_titolo.theme_type_variation = "Intestazione"
	_titolo.custom_minimum_size.x = 260
	testa.add_child(_titolo)
	for piano in PIANI:
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(mostra_piano.bind(piano))
		testa.add_child(b)
		_bottoni[piano] = b
	var spazio := Control.new()
	spazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(spazio)
	var aiuto := Label.new()
	aiuto.theme_type_variation = "Piccolo"
	aiuto.text = "M o Esc per chiudere"
	testa.add_child(aiuto)
	pianta = Control.new()
	pianta.set_script(Pianta)
	pianta.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pianta.custom_minimum_size = Vector2(400, 300)
	colonna.add_child(pianta)
	colonna.add_child(_legenda())


func _legenda() -> Control:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 22)
	_legenda_mio = Label.new()
	_legenda_mio.theme_type_variation = "Tenue"
	riga.add_child(_legenda_mio)
	for voce in [["permesso", "al tuo posto"], ["fuori_posto", "fuori posto"], ["vietato", "vietato"]]:
		riga.add_child(_campione(Pianta.COLORE_CLASSE[voce[0]], voce[1], false))
	var spazio := Control.new()
	spazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(spazio)
	for p in Gioco.PERSONAGGI:
		riga.add_child(_campione(Pianta.COLORI_PERSONAGGI[p], "%s %s" % [p, Rete.LAVORI.get(p, "")], true))
	return riga


func _campione(colore: Color, testo: String, tondo: bool) -> Control:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	var c := Panel.new()
	c.custom_minimum_size = Vector2(22, 22)
	var sb := StyleBoxFlat.new()
	sb.bg_color = colore
	sb.border_color = Pianta.COLORE_MURO
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(11 if tondo else 3)
	c.add_theme_stylebox_override("panel", sb)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga.add_child(c)
	var l := Label.new()
	l.text = testo
	l.theme_type_variation = "Tenue"
	riga.add_child(l)
	return riga


func apri() -> void:
	var g := Gioco.giocatore(Gioco.mio())
	pianta.piano = g.piano() if g else "pt"
	super()


func mostra_piano(piano: String) -> void:
	pianta.piano = piano
	aggiorna()


func aggiorna() -> void:
	var mio := Gioco.mio()
	pianta.personaggio = mio
	_titolo.text = "Mappa · " + NOMI_PIANI.get(pianta.piano, pianta.piano)
	_legenda_mio.text = ("Per %s:" % mio) if mio != "" else ""
	var dove := {}
	for g in Gioco.giocatori():
		if Gioco.giornata and Gioco.giornata.e_fuori(g.personaggio):
			continue
		var pp := g.piano()
		dove[pp] = dove.get(pp, "") + g.personaggio
	for piano in PIANI:
		var b: Button = _bottoni[piano]
		b.button_pressed = piano == pianta.piano
		b.text = NOMI_PIANI[piano] + ((" · " + dove[piano]) if dove.has(piano) else "")
	pianta.queue_redraw()


func _process(dt: float) -> void:
	if not aperta():
		return
	_attesa -= dt
	if _attesa <= 0.0:
		_attesa = 0.1
		aggiorna()


func _unhandled_input(ev: InputEvent) -> void:
	if aperta() and ev is InputEventKey and ev.pressed and not ev.echo:
		var k := (ev as InputEventKey).physical_keycode
		var i := PIANI.find(pianta.piano)
		var nuovo := -1
		if k >= KEY_1 and k <= KEY_4:
			nuovo = k - KEY_1
		elif k == KEY_PAGEUP:
			nuovo = mini(i + 1, PIANI.size() - 1)
		elif k == KEY_PAGEDOWN:
			nuovo = maxi(i - 1, 0)
		if nuovo >= 0:
			mostra_piano(PIANI[nuovo])
			get_viewport().set_input_as_handled()
			return
	super(ev)
