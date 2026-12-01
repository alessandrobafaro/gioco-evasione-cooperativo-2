extends "res://src/ui/schermate/pagina.gd"
## La pagina del taccuino (src/ui/taccuino.tscn), tasto J: gli indizi scoperti da tutti, nell'ordine in cui sono stati
## trovati, ciascuno con dove lo si è trovato (o chi l'ha detto), che cosa si è visto o sentito e che cosa vuol dire.
## Legge Gioco.taccuino (lo stato "taccuino"); si aggiorna da sola quando arriva un indizio nuovo.
##
## INTERFACCIA: apri(), chiudi(), alterna(), aperta() -> bool

const Taccuino := preload("res://src/gioco/taccuino.gd")
const CARTA := Color("f3eedd")
const RIGHE_CARTA := Color("d9d0b6")
const INCHIOSTRO := Color("23262b")
const INCHIOSTRO_TENUE := Color("7a705c")
const INCHIOSTRO_BLU := Color("2f4a6e")
const MARGINE_ROSSO := Color("d8432f")

var _elenco: VBoxContainer
var _conto: Label
var _scorri: ScrollContainer
var _grassetto: FontVariation
var _corsivo: FontVariation


func _ready() -> void:
	super()
	azione = "taccuino"
	_grassetto = FontVariation.new()
	_grassetto.variation_embolden = 0.85
	_corsivo = FontVariation.new()
	_corsivo.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.offset_right = -90          # un po' a sinistra: in alto a destra c'è l'indicatore dello sguardo
	contenuto.add_child(centro)
	var foglio := PanelContainer.new()
	foglio.custom_minimum_size = Vector2(880, 780)
	var sb := StyleBoxFlat.new()
	sb.bg_color = CARTA
	sb.border_color = Color("b9ad8d")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 92
	sb.content_margin_right = 48
	sb.content_margin_top = 34
	sb.content_margin_bottom = 30
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 18
	foglio.add_theme_stylebox_override("panel", sb)
	foglio.draw.connect(_disegna_foglio.bind(foglio))
	centro.add_child(foglio)
	var colonna := VBoxContainer.new()
	colonna.add_theme_constant_override("separation", 10)
	foglio.add_child(colonna)
	var testa := HBoxContainer.new()
	colonna.add_child(testa)
	var titolo := _etichetta("Taccuino", 44, INCHIOSTRO, _grassetto)
	titolo.autowrap_mode = TextServer.AUTOWRAP_OFF
	testa.add_child(titolo)
	var spazio := Control.new()
	spazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testa.add_child(spazio)
	_conto = _etichetta("", 20, INCHIOSTRO_TENUE, null)
	_conto.autowrap_mode = TextServer.AUTOWRAP_OFF
	_conto.size_flags_vertical = Control.SIZE_SHRINK_END
	testa.add_child(_conto)
	colonna.add_child(_etichetta("Obiettivo: " + Taccuino.OBIETTIVO, 22, INCHIOSTRO_BLU, _grassetto))
	colonna.add_child(_etichetta("Quello che avete scoperto, tutti insieme: resta da un giorno all'altro.", 18, INCHIOSTRO_TENUE, null))
	_scorri = ScrollContainer.new()
	_scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonna.add_child(_scorri)
	_elenco = VBoxContainer.new()
	_elenco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_elenco.add_theme_constant_override("separation", 18)
	_scorri.add_child(_elenco)
	if Gioco.taccuino:
		Gioco.taccuino.scoperto.connect(func(_id: String) -> void:
			if aperta():
				aggiorna())


## Il margine rosso e i buchi degli anelli.
func _disegna_foglio(foglio: Control) -> void:
	foglio.draw_line(Vector2(20, 104), Vector2(foglio.size.x - 20, 104), Color(RIGHE_CARTA, 0.9), 2.0)
	foglio.draw_line(Vector2(70, 8), Vector2(70, foglio.size.y - 8), Color(MARGINE_ROSSO, 0.7), 2.0)
	for k in 3:
		var c := Vector2(34, foglio.size.y * (0.2 + 0.3 * k))
		foglio.draw_circle(c, 9.0, Color(0, 0, 0, 0.18))
		foglio.draw_circle(c, 7.0, Color("2b3240"))


func _etichetta(testo: String, misura: int, colore: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = testo
	l.add_theme_font_size_override("font_size", misura)
	l.add_theme_color_override("font_color", colore)
	if font:
		l.add_theme_font_override("font", font)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func aggiorna() -> void:
	for c in _elenco.get_children():
		c.queue_free()
	var scoperti: Array = Gioco.taccuino.scoperti() if Gioco.taccuino else []
	var quanti := "nessun indizio" if scoperti.is_empty() else ("1 indizio" if scoperti.size() == 1 else "%d indizi" % scoperti.size())
	_conto.text = quanti + "   ·   J o Esc per chiudere"
	if scoperti.is_empty():
		_elenco.add_child(_etichetta("Ancora niente. Leggete i cartelli e le targhe, ascoltate quello che dicono il portiere, il cuoco, gli agenti e i detenuti: gli indizi finiscono qui.",
			22, INCHIOSTRO_TENUE, _corsivo))
		return
	for s in scoperti:
		var v: Dictionary = Gioco.taccuino.voce(String(s.get("id", "")))
		if v.is_empty():
			continue
		var voce := VBoxContainer.new()
		voce.add_theme_constant_override("separation", 4)
		var chi := String(s.get("chi", ""))
		var meta := "Giorno %d · ore %s%s" % [int(s.get("giorno", 1)), s.get("ora", ""), ("  ·  l'ha trovato " + chi) if chi != "" else ""]
		voce.add_child(_etichetta(meta, 16, INCHIOSTRO_TENUE, null))
		match v["tipo"]:
			"frase":
				voce.add_child(_etichetta("%s, %s" % [v["chi"], v["quando"]], 24, INCHIOSTRO, _grassetto))
				voce.add_child(_etichetta(v["testo"], 21, INCHIOSTRO, _corsivo))
			"oggetto":
				voce.add_child(_etichetta(v["titolo"], 24, INCHIOSTRO, _grassetto))
				voce.add_child(_etichetta(v["testo"], 21, INCHIOSTRO, null))
			_:
				voce.add_child(_etichetta(v["dove"], 24, INCHIOSTRO, _grassetto))
				voce.add_child(_etichetta(v["testo"], 21, INCHIOSTRO, null))
		if String(v.get("significato", "")) != "":
			voce.add_child(_etichetta("→ " + String(v["significato"]), 21, INCHIOSTRO_BLU, _grassetto))
		_elenco.add_child(voce)
	_scorri.scroll_vertical = 0
