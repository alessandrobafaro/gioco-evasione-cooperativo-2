extends RefCounted
## I pezzi del HUD (hud.gd): il tema (gli stessi colori del menu, tema_menu.gd) e i piccoli controlli che si ripetono:
## caselle dell'inventario, gettoni dei personaggi, righe «tasto + azione», messaggi, opzioni di una scelta.

const Tema := preload("res://src/ui/menu/tema_menu.gd")
const INCHIOSTRO := Color("1e2126")
const CARTA := Color("f3eedd")
const SPENTO := Color("8a93a3")

static var _tema: Theme
static var _icone: Dictionary = {}


static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Tema.crea()
	t.default_font_size = 20
	var grassetto := FontVariation.new()
	grassetto.variation_embolden = 0.9
	var mezzo := FontVariation.new()
	mezzo.variation_embolden = 0.5
	_label(t, "Ora", 36, Tema.TESTO, grassetto)
	_label(t, "Giorno", 20, Tema.TENUE, mezzo)
	_label(t, "Piccolo", 17, Tema.TENUE, null)
	_label(t, "Minimo", 15, Tema.TENUE, null)
	_label(t, "Titolo", 19, Tema.ACCENTO, grassetto)
	_label(t, "Oggetto", 19, Tema.TESTO, mezzo)
	_label(t, "Intestazione", 28, Tema.ACCENTO, grassetto)
	_label(t, "Lettura", 23, Tema.TESTO, null)
	_label(t, "ChiParla", 18, Tema.ACCENTO_SCURO, grassetto)
	_label(t, "Frase", 23, INCHIOSTRO, mezzo)
	_label(t, "Azione", 21, Tema.TESTO, mezzo)
	_label(t, "AzioneNo", 21, SPENTO, null)
	_label(t, "Motivo", 17, Tema.ROSSO, null)
	_label(t, "Tasto", 19, Color("1d1408"), grassetto)
	_label(t, "TastoSpento", 19, Color("c3c9d3"), grassetto)
	_label(t, "Messaggio", 19, Tema.TESTO, null)
	_label(t, "Sigla", 24, Tema.TESTO, grassetto)
	_label(t, "Lettera", 22, INCHIOSTRO, grassetto)
	# il cartellino accanto al cursore (hud.gd, _aggiorna_cursore): piccolo, per non coprire la scena
	_label(t, "CursoreNome", 18, Tema.TESTO, grassetto)
	_label(t, "Cursore", 16, Tema.TESTO, null)
	_label(t, "CursoreNo", 16, SPENTO, null)
	_label(t, "CursoreLontano", 16, Tema.GIALLO, mezzo)
	_label(t, "TastoPiccolo", 14, Color("1d1408"), grassetto)
	_label(t, "TastoPiccoloSpento", 14, Color("c3c9d3"), grassetto)
	_pannello(t, "Riquadro", _scatola(Color(Tema.RIQUADRO, 0.88), Tema.BORDO, 2, 12, 14, 12))
	_pannello(t, "Lettura", _scatola(Color(Tema.PANNELLO, 0.97), Tema.ACCENTO, 3, 14, 28, 24))
	_pannello(t, "Fumetto", _scatola(CARTA, INCHIOSTRO, 3, 16, 22, 14))
	_pannello(t, "Tasto", _scatola(Tema.ACCENTO, Tema.ACCENTO_SCURO, 2, 7, 10, 2))
	_pannello(t, "TastoSpento", _scatola(Color("3a4253"), Color("4b5568"), 2, 7, 10, 2))
	_pannello(t, "TastoPiccolo", _scatola(Tema.ACCENTO, Tema.ACCENTO_SCURO, 1, 5, 6, 0))
	_pannello(t, "TastoPiccoloSpento", _scatola(Color("3a4253"), Color("4b5568"), 1, 5, 6, 0))
	_pannello(t, "Cartellino", _scatola(Color(Tema.RIQUADRO, 0.9), Tema.BORDO, 1, 8, 10, 6))
	_pannello(t, "CartellinoATiro", _scatola(Color(Tema.RIQUADRO, 0.9), Tema.ACCENTO, 2, 8, 10, 6))
	_pannello(t, "Casella", _scatola(Color(0.05, 0.07, 0.1, 0.75), Tema.BORDO, 2, 10, 4, 4))
	_pannello(t, "CasellaMano", _scatola(Color(0.05, 0.07, 0.1, 0.75), Tema.ACCENTO, 3, 12, 4, 4))
	var mess := _scatola(Color(Tema.RIQUADRO, 0.86), Tema.BORDO, 0, 8, 14, 8)
	mess.border_width_left = 5
	mess.border_color = Tema.VERDE
	_pannello(t, "Messaggio", mess)
	var avv := mess.duplicate() as StyleBoxFlat
	avv.border_color = Tema.GIALLO
	_pannello(t, "MessaggioAvviso", avv)
	_pannello(t, "Gettone", _scatola(Color(0.05, 0.07, 0.1, 0.55), Tema.BORDO, 2, 10, 8, 4))
	_pannello(t, "GettoneMio", _scatola(Color("2b2516"), Tema.ACCENTO, 3, 10, 8, 4))
	_pannello(t, "Opzione", _scatola(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 2, 8, 10, 6))
	_pannello(t, "OpzioneScelta", _scatola(Color("2b2516"), Tema.ACCENTO, 2, 8, 10, 6))
	var fondo := _scatola(Color(0.05, 0.07, 0.1, 0.9), Tema.BORDO, 1, 6, 0, 0)
	var pieno := _scatola(Tema.ACCENTO, Tema.ACCENTO, 0, 6, 0, 0)
	t.set_stylebox("background", "ProgressBar", fondo)
	t.set_stylebox("fill", "ProgressBar", pieno)
	_tema = t
	return t


## Lascia andare il tema e le icone tenuti da parte (alla chiusura del HUD).
static func svuota() -> void:
	_tema = null
	_icone.clear()


static func _label(t: Theme, nome: String, misura: int, colore: Color, font: Font) -> void:
	t.set_type_variation(nome, "Label")
	t.set_font_size("font_size", nome, misura)
	t.set_color("font_color", nome, colore)
	if font:
		t.set_font("font", nome, font)


static func _pannello(t: Theme, nome: String, s: StyleBox) -> void:
	t.set_type_variation(nome, "PanelContainer")
	t.set_stylebox("panel", nome, s)


static func _scatola(fondo: Color, bordo: Color, spessore: int, raggio: int, mx: int, my: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = bordo
	s.set_border_width_all(spessore)
	s.set_corner_radius_all(raggio)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	s.anti_aliasing = true
	return s


static func pannello(variante: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = variante
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func etichetta(testo: String, variante: String) -> Label:
	var l := Label.new()
	l.text = testo
	l.theme_type_variation = variante
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Una casella dell'inventario (la mano è più grande e ha il bordo arancio).
static func casella(lato: int, mano: bool) -> PanelContainer:
	var p := pannello("CasellaMano" if mano else "Casella")
	p.custom_minimum_size = Vector2(lato, lato)
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(c)
	var icona := TextureRect.new()
	icona.name = "Icona"
	icona.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icona.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icona.custom_minimum_size = Vector2(lato - 14, lato - 14)
	icona.visible = false
	c.add_child(icona)
	var sigla := etichetta("", "Sigla")
	sigla.name = "Sigla"
	sigla.visible = false
	c.add_child(sigla)
	if mano:
		var scritta := etichetta("mano", "Minimo")
		scritta.name = "Vuota"
		c.add_child(scritta)
	return p


## Mette nella casella l'icona del tipo (o la sigla, se il tipo non ha icona); "" la svuota.
static func riempi(c: PanelContainer, tipo: String, oggetti: Node) -> void:
	var icona := c.find_child("Icona", true, false) as TextureRect
	var sigla := c.find_child("Sigla", true, false) as Label
	var vuota := c.find_child("Vuota", true, false) as Label
	icona.visible = false
	sigla.visible = false
	if vuota:
		vuota.visible = tipo == ""
	c.tooltip_text = ""
	if tipo == "":
		c.modulate = Color(1, 1, 1, 0.7)
		return
	c.modulate = Color.WHITE
	var percorso: String = oggetti.icona(tipo) if oggetti else ""
	var nome: String = oggetti.nome(tipo) if oggetti else tipo
	c.tooltip_text = nome
	if percorso != "" and ResourceLoader.exists(percorso):
		if not _icone.has(percorso):
			_icone[percorso] = load(percorso)
		icona.texture = _icone[percorso]
		icona.visible = true
	else:
		var parole := nome.split(" ", false)
		sigla.text = (parole[0].substr(0, 1) + (parole[1].substr(0, 1) if parole.size() > 1 else "")).to_upper()
		sigla.visible = true


## Il gettone di un personaggio: lettera nel cerchio del suo colore, lavoro, chi lo gioca.
static func gettone(p: String, lavoro: String, sotto: String, colore: Color, mio: bool, libero: bool) -> PanelContainer:
	var g := pannello("GettoneMio" if mio else "Gettone")
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(riga)
	var cerchio := PanelContainer.new()
	var s := _scatola(colore if not libero or mio else colore.darkened(0.35), INCHIOSTRO, 2, 18, 0, 0)
	cerchio.add_theme_stylebox_override("panel", s)
	cerchio.custom_minimum_size = Vector2(34, 34)
	cerchio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lettera := etichetta(p, "Lettera")
	lettera.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lettera.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cerchio.add_child(lettera)
	riga.add_child(cerchio)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riga.add_child(col)
	col.add_child(etichetta(lavoro, "Minimo"))
	var chi := etichetta(sotto, "Oggetto" if mio else "Piccolo")
	col.add_child(chi)
	g.set_meta("personaggio", p)
	return g


## Una riga «[E] Apri la porta» (spenta, con il motivo, se non si può).
static func riga_tasto(tasto: String, testo: String, attiva: bool, no: String = "", tenere: bool = false) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap := pannello("Tasto" if attiva else "TastoSpento")
	cap.custom_minimum_size = Vector2(34, 32)
	var l := etichetta(tasto, "Tasto" if attiva else "TastoSpento")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_child(l)
	r.add_child(cap)
	var t := etichetta(testo, "Azione" if attiva else "AzioneNo")
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(t)
	if tenere and attiva:
		var h := etichetta("tieni premuto", "Piccolo")
		h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(h)
	if not attiva and no != "":
		var m := etichetta("— " + no, "Motivo")
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(m)
	r.set_meta("testo", testo)
	return r


## Una riga piccola «[E] Apri la porta» per il cartellino del cursore (spenta, con il motivo, se non si può).
static func riga_tasto_piccola(tasto: String, testo: String, attiva: bool, no: String = "") -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 7)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap := pannello("TastoPiccolo" if attiva else "TastoPiccoloSpento")
	cap.custom_minimum_size = Vector2(22, 22)
	var l := etichetta(tasto, "TastoPiccolo" if attiva else "TastoPiccoloSpento")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_child(l)
	r.add_child(cap)
	var t := etichetta(testo + ("" if attiva or no == "" else " — " + no), "Cursore" if attiva else "CursoreNo")
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(t)
	r.set_meta("testo", testo)
	return r


static func messaggio(testo: String, tipo: String) -> PanelContainer:
	var p := pannello("MessaggioAvviso" if tipo == "avviso" else "Messaggio")
	p.custom_minimum_size = Vector2(470, 0)
	var l := etichetta(testo, "Messaggio")
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	p.set_meta("testo", testo)
	return p


static func opzione(n: int, testo: String, scelta: bool) -> PanelContainer:
	var p := pannello("OpzioneScelta" if scelta else "Opzione")
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(r)
	var cap := pannello("Tasto" if scelta else "TastoSpento")
	cap.custom_minimum_size = Vector2(34, 32)
	var l := etichetta(str(n), "Tasto" if scelta else "TastoSpento")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_child(l)
	r.add_child(cap)
	var t := etichetta(testo, "Lettura" if scelta else "Azione")
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(600, 0)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(t)
	return p
