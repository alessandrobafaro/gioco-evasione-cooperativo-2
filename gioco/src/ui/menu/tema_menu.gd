extends RefCounted
## Il tema del menu e della sala d'attesa: colori pieni, scritte grandi, bottoni ben visibili. Niente immagini.
## Varianti (theme_type_variation): Label → "Titolo", "Intestazione", "Tenue", "Piccolo", "Codice", "Lettera";
## Button → "BottonePrincipale"; PanelContainer → "Scheda", "SchedaMia", "Riquadro".

const SFONDO := Color("1a2130")
const PANNELLO := Color("232c3d")
const RIQUADRO := Color("161c28")
const BORDO := Color("3a475e")
const TESTO := Color("eef1f6")
const TENUE := Color("a4b0c3")
const ACCENTO := Color("f0a33a")
const ACCENTO_CHIARO := Color("f6b95e")
const ACCENTO_SCURO := Color("c9821f")
const VERDE := Color("7cc982")
const ROSSO := Color("ef7f6f")
const GIALLO := Color("e9c862")


static func crea() -> Theme:
	var t := Theme.new()
	t.default_font_size = 22

	var grassetto := FontVariation.new()
	grassetto.variation_embolden = 0.9
	var codice := FontVariation.new()
	codice.variation_embolden = 0.6
	codice.spacing_glyph = 4

	# scritte
	t.set_color("font_color", "Label", TESTO)
	_variante_label(t, "Titolo", 76, ACCENTO, grassetto)
	_variante_label(t, "Intestazione", 30, TESTO, grassetto)
	_variante_label(t, "Tenue", 20, TENUE, null)
	_variante_label(t, "Piccolo", 18, TENUE, null)
	_variante_label(t, "Codice", 46, ACCENTO, codice)
	_variante_label(t, "Lettera", 52, ACCENTO, grassetto)

	# pannelli
	t.set_stylebox("panel", "PanelContainer", _riquadro(PANNELLO, BORDO, 2, 14, 22))
	t.set_type_variation("Scheda", "PanelContainer")
	t.set_stylebox("panel", "Scheda", _riquadro(RIQUADRO, BORDO, 2, 12, 14))
	t.set_type_variation("SchedaMia", "PanelContainer")
	t.set_stylebox("panel", "SchedaMia", _riquadro(Color("2b2516"), ACCENTO, 3, 12, 14))
	t.set_type_variation("Riquadro", "PanelContainer")
	t.set_stylebox("panel", "Riquadro", _riquadro(RIQUADRO, BORDO, 2, 12, 16))

	# bottoni
	t.set_stylebox("normal", "Button", _riquadro(Color("33405a"), Color("4b5a77"), 2, 10, 0, 22, 12))
	t.set_stylebox("hover", "Button", _riquadro(Color("3f4e6c"), Color("5f7194"), 2, 10, 0, 22, 12))
	t.set_stylebox("pressed", "Button", _riquadro(Color("29334a"), Color("4b5a77"), 2, 10, 0, 22, 12))
	t.set_stylebox("disabled", "Button", _riquadro(Color("262d3b"), Color("303a4d"), 2, 10, 0, 22, 12))
	t.set_stylebox("focus", "Button", _riquadro(Color(0, 0, 0, 0), ACCENTO_CHIARO, 2, 10, 0, 22, 12))
	t.set_color("font_color", "Button", TESTO)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", TESTO)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("6f7a8e"))
	t.set_type_variation("BottonePrincipale", "Button")
	t.set_stylebox("normal", "BottonePrincipale", _riquadro(ACCENTO, ACCENTO_SCURO, 2, 10, 0, 28, 14))
	t.set_stylebox("hover", "BottonePrincipale", _riquadro(ACCENTO_CHIARO, ACCENTO, 2, 10, 0, 28, 14))
	t.set_stylebox("pressed", "BottonePrincipale", _riquadro(ACCENTO_SCURO, ACCENTO_SCURO, 2, 10, 0, 28, 14))
	t.set_stylebox("disabled", "BottonePrincipale", _riquadro(Color("5b4a30"), Color("5b4a30"), 2, 10, 0, 28, 14))
	t.set_stylebox("focus", "BottonePrincipale", _riquadro(Color(0, 0, 0, 0), Color.WHITE, 2, 10, 0, 28, 14))
	for stato in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(stato, "BottonePrincipale", Color("1d1408"))
	t.set_color("font_disabled_color", "BottonePrincipale", Color("9a8a70"))
	t.set_font("font", "BottonePrincipale", grassetto)
	t.set_font_size("font_size", "BottonePrincipale", 24)

	# campi di testo
	t.set_stylebox("normal", "LineEdit", _riquadro(Color("121722"), Color("4b5a77"), 2, 8, 0, 16, 12))
	t.set_stylebox("focus", "LineEdit", _riquadro(Color(0, 0, 0, 0), ACCENTO, 2, 8, 0, 16, 12))
	t.set_stylebox("read_only", "LineEdit", _riquadro(Color("1a202c"), Color("303a4d"), 2, 8, 0, 16, 12))
	t.set_color("font_color", "LineEdit", TESTO)
	t.set_color("font_placeholder_color", "LineEdit", Color("6f7a8e"))
	t.set_color("caret_color", "LineEdit", ACCENTO)
	t.set_color("selection_color", "LineEdit", Color(ACCENTO, 0.35))
	t.set_font_size("font_size", "LineEdit", 24)

	t.set_stylebox("separator", "HSeparator", _linea())
	t.set_constant("separation", "HSeparator", 12)
	return t


static func _variante_label(t: Theme, nome: String, misura: int, colore: Color, font: Font) -> void:
	t.set_type_variation(nome, "Label")
	t.set_font_size("font_size", nome, misura)
	t.set_color("font_color", nome, colore)
	if font != null:
		t.set_font("font", nome, font)


static func _riquadro(fondo: Color, bordo: Color, spessore: int, raggio: int, margine: int,
		margine_x: int = -1, margine_y: int = -1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = bordo
	s.set_border_width_all(spessore)
	s.set_corner_radius_all(raggio)
	s.content_margin_left = margine_x if margine_x >= 0 else margine
	s.content_margin_right = margine_x if margine_x >= 0 else margine
	s.content_margin_top = margine_y if margine_y >= 0 else margine
	s.content_margin_bottom = margine_y if margine_y >= 0 else margine
	s.anti_aliasing = true
	return s


static func _linea() -> StyleBoxLine:
	var s := StyleBoxLine.new()
	s.color = BORDO
	s.thickness = 2
	return s
