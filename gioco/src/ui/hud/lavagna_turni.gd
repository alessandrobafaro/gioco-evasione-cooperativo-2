extends PanelContainer
## La lavagna dei turni letta (Gioco.lavagna, evento &"lavagna"): un riquadro al centro dello schermo che sembra la
## lavagna bianca del box agenti, con la testata blu «TURNI E RONDE» e le righe scritte a pennarello (blu, nero, rosso).
## La apre e la chiude il HUD (hud.gd), come il riquadro di lettura: E, F o Esc la chiudono.
##
##   mostra(pannello)       pannello: { ora, righe: [ { nome, giro, guarda, adesso, prossimi } ], note: [testi] }
##   contenuto() -> Dictionary   { ora, testo } (per le prove)

const BIANCO := Color("f4f5f0")
const CORNICE := Color("a9afb5")
const BLU := Color("2f4f9a")
const ROSSO := Color("c23b32")
const NERO := Color("2a2d33")
const GRIGIO := Color("6b717a")
const LARGHEZZA := 940

var _ora: Label
var _righe: VBoxContainer
var _note: VBoxContainer
var _testo := ""
var _ora_testo := ""
var _grassetto: FontVariation


func _init() -> void:
	name = "LavagnaTurni"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -LARGHEZZA / 2.0
	offset_right = LARGHEZZA / 2.0
	offset_top = -60
	offset_bottom = 60
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var s := StyleBoxFlat.new()
	s.bg_color = BIANCO
	s.border_color = CORNICE
	s.set_border_width_all(9)
	s.set_corner_radius_all(5)
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.content_margin_top = 18
	s.content_margin_bottom = 16
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 10
	add_theme_stylebox_override("panel", s)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	# la testata blu
	var testa := PanelContainer.new()
	testa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = BLU
	st.set_corner_radius_all(3)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	testa.add_theme_stylebox_override("panel", st)
	col.add_child(testa)
	var riga := HBoxContainer.new()
	riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	testa.add_child(riga)
	var titolo := _etichetta("TURNI E RONDE", 26, BIANCO, true, false)
	titolo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(titolo)
	_ora = _etichetta("", 22, BIANCO, true, false)
	riga.add_child(_ora)
	_righe = VBoxContainer.new()
	_righe.add_theme_constant_override("separation", 8)
	_righe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_righe)
	_note = VBoxContainer.new()
	_note.add_theme_constant_override("separation", 3)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_note)
	var piede := _etichetta("E · Esc  chiudi", 16, GRIGIO, false)
	piede.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(piede)


func mostra(p: Dictionary) -> void:
	for c in _righe.get_children():
		c.queue_free()
	for c in _note.get_children():
		c.queue_free()
	_ora_testo = String(p.get("ora", ""))
	_ora.text = "ore " + _ora_testo if _ora_testo != "" else ""
	var testo := []
	var righe: Array = p.get("righe", [])
	for i in righe.size():
		var r: Dictionary = righe[i]
		var blocco := VBoxContainer.new()
		blocco.add_theme_constant_override("separation", 1)
		blocco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_righe.add_child(blocco)
		var nome := "%s — %s" % [r.get("nome", ""), r.get("giro", "")]
		blocco.add_child(_etichetta(nome, 21, BLU, true))
		var adesso := "Adesso: %s" % String(r.get("adesso", ""))
		blocco.add_child(_etichetta(adesso, 18, NERO, false))
		var guarda := String(r.get("guarda", ""))
		if guarda != "":
			blocco.add_child(_etichetta(guarda, 17, NERO, false))
		var prossimi := String(r.get("prossimi", ""))
		if prossimi != "":
			blocco.add_child(_etichetta("Prossimi passaggi: " + prossimi, 17, ROSSO, false))
		testo.append_array([nome, adesso, guarda, "Prossimi passaggi: " + prossimi if prossimi != "" else ""])
		if i < righe.size() - 1:
			var linea := ColorRect.new()
			linea.color = Color(BLU, 0.35)
			linea.custom_minimum_size = Vector2(0, 2)
			linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_righe.add_child(linea)
	for n in p.get("note", []):
		_note.add_child(_etichetta(String(n), 17, BLU, false))
		testo.append(String(n))
	_testo = "\n".join(testo.filter(func(t: String) -> bool: return t != ""))
	visible = true
	reset_size()


func contenuto() -> Dictionary:
	return {"ora": _ora_testo, "testo": _testo}


func _etichetta(t: String, misura: int, colore: Color, grassetto: bool, larga: bool = true) -> Label:
	var l := Label.new()
	l.text = t
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if larga:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(LARGHEZZA - 80, 0)
	l.add_theme_font_size_override("font_size", misura)
	l.add_theme_color_override("font_color", colore)
	if grassetto:
		if _grassetto == null:
			_grassetto = FontVariation.new()
			_grassetto.variation_embolden = 0.8
		l.add_theme_font_override("font", _grassetto)
	return l
