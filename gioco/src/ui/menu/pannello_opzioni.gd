extends PanelContainer
## Il pannello delle opzioni, lo stesso nel menu iniziale (menu.gd) e in quello di pausa (menu_partita.gd).
## Ogni scelta si applica e si salva subito (Stile.opzioni(), src/stile/opzioni.gd); «Chiudi» emette `chiuso`.
## Si usa con il solo mouse. Va dentro un Control che ha il tema del menu (tema_menu.gd).
## Tre pagine, scelte dai bottoni in alto: «Grafica e comandi», «Suoni» (i volumi dei bus, src/suoni/suoni.gd) e
## «Crediti» (chi ha fatto i suoni: la riga CC-BY di congusbongus è obbligatoria, vedi gioco/suoni/CREDITI.md).

signal chiuso

const Tema := preload("res://src/ui/menu/tema_menu.gd")
const QUALITA := ["alta", "media", "bassa"]
const SCALE := [0.0, 1.0, 0.85, 0.7, 0.5]
const SPIEGA_QUALITA := {
	"alta": "Ombre del sole fino a 30 m, antialiasing MSAA 4×, risoluzione piena.",
	"media": "Ombre del sole fino a 20 m, antialiasing FXAA, scena 3D all'85 %, oggetti lontani più semplici.",
	"bassa": "Niente ombre del sole né antialiasing, scena 3D al 70 %, oggetti lontani molto semplici.",
}
const SPIEGA_LINEE := {"alta": " Linee d'inchiostro piene.", "media": " Linee d'inchiostro più sottili.", "bassa": " Linee d'inchiostro fini."}
const PAGINE := ["Grafica e comandi", "Suoni", "Crediti"]
const VOLUMI := [["volume_generale", "Volume generale"], ["volume_effetti", "Effetti"],
	["volume_ambiente", "Ambiente (macchine, acqua)"], ["volume_interfaccia", "Interfaccia"]]
## I crediti: la prima riga (CC-BY 3.0) va citata per licenza; gli altri sono CC0 (citarli è gentile).
const CREDITI := [
	"Passi: \"Footsteps on different surfaces\" di congusbongus (CC-BY 3.0), da registrazioni di swuing, Eelke, ceberation, EminYILDIRIM, sabotovat e Ali_6868 su Freesound. https://opengameart.org/content/footsteps-on-different-surfaces",
	"Gli altri suoni sono CC0, da OpenGameArt: Kenney (Kenney.nl), rubberduck, artisticdude, Thimras, qubodup (anche dalle registrazioni di Fantozzi), Cough-E, BMacZero, yd ed EZduzziteh.",
	"Fatti per questo gioco: le macchine, l'acqua, la campanella, il fischietto, la televisione e i ronzii elettrici sono sintetizzati (strumenti/suoni_sintesi.py).",
	"L'elenco completo, pacchetto per pacchetto: gioco/suoni/CREDITI.md.",
]

var _stile: OptionButton
var _linee: CheckButton
var _linee_tremano: CheckButton
var _solo_fumetto: Array[Control] = []       # le righe che contano solo nello stile fumetto: negli altri si nascondono
var _qualita: OptionButton
var _spiega: Label
var _scala: OptionButton
var _occlusione: CheckButton
var _occlusione_ambientale: CheckButton
var _schermo: CheckButton
var _vsync: CheckButton
var _zoom: HSlider
var _valore_zoom: Label
var _contatore: CheckButton
var _minimappa: CheckButton
var _volumi: Dictionary = {}       # opzione → HSlider
var _muto: CheckButton
var _pagine: Dictionary = {}       # nome → [bottone, pagina]
var _aggiorno := false


func _ready() -> void:
	custom_minimum_size.x = 820
	var colonna := VBoxContainer.new()
	colonna.add_theme_constant_override("separation", 14)
	add_child(colonna)
	colonna.add_child(_etichetta("Opzioni", "Intestazione"))
	var schede := HBoxContainer.new()
	schede.add_theme_constant_override("separation", 10)
	colonna.add_child(schede)
	for nome in PAGINE:
		var bottone := Button.new()
		bottone.text = nome
		bottone.name = "Pagina" + String(nome).get_slice(" ", 0)
		bottone.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		bottone.pressed.connect(mostra_pagina.bind(nome))
		schede.add_child(bottone)
		var pagina := VBoxContainer.new()
		pagina.add_theme_constant_override("separation", 14)
		colonna.add_child(pagina)
		_pagine[nome] = [bottone, pagina]
	# «Chiudi» sta in alto, accanto alle pagine: la prima è alta quasi quanto lo schermo
	var nota := _etichetta("Le scelte si salvano da sole.", "Piccolo")
	nota.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	schede.add_child(nota)
	var chiudi := Button.new()
	chiudi.name = "Chiudi"
	chiudi.text = "Chiudi"
	chiudi.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chiudi.pressed.connect(func() -> void: chiuso.emit())
	schede.add_child(chiudi)
	var griglia := _griglia(_pagine[PAGINE[0]][1])

	# lo stile del disegno (ARCHITETTURA.md, «Lo stile plastica lucida» e «Lo stile fumetto»); le righe delle linee
	# d'inchiostro si vedono solo nel fumetto
	_stile = OptionButton.new()
	for s in _Opz().STILI:
		_stile.add_item(String(_Opz().NOMI_STILI[s]))
	_stile.item_selected.connect(func(i: int) -> void: _imposta("stile", _Opz().STILI[i]))
	_riga(griglia, "Stile", _stile)
	_linee = _interruttore("I contorni e gli spigoli a inchiostro", "linee")
	_solo_fumetto.append_array([_riga(griglia, "Linee d'inchiostro", _linee), _linee])
	_linee_tremano = _interruttore("Le linee ribollono come in un cartone disegnato a mano", "linee_tremano")
	_solo_fumetto.append_array([_riga(griglia, "Linee che tremano", _linee_tremano), _linee_tremano])

	_qualita = OptionButton.new()
	for q in QUALITA:
		_qualita.add_item(String(_Opz().NOMI_QUALITA[q]))
	_qualita.item_selected.connect(func(i: int) -> void: _imposta("qualita", QUALITA[i]))
	_riga(griglia, "Qualità grafica", _qualita)
	griglia.add_child(Control.new())
	_spiega = _etichetta("", "Piccolo")
	_spiega.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_spiega.custom_minimum_size.x = 520
	griglia.add_child(_spiega)

	_scala = OptionButton.new()
	for s in SCALE:
		_scala.add_item("Secondo la qualità" if s == 0.0 else "%d %%" % roundi(s * 100.0))
	_scala.item_selected.connect(func(i: int) -> void: _imposta("scala_3d", SCALE[i]))
	_riga(griglia, "Risoluzione della scena 3D", _scala)

	_occlusione_ambientale = _interruttore("Spigoli delle stanze più scuri, ombra sotto mobili e persone (in ogni qualità)", "occlusione_ambientale")
	_riga(griglia, "Occlusione ambientale", _occlusione_ambientale)
	_occlusione = _interruttore("I muri nascondono quello che hanno dietro (più veloce)", "occlusione")
	_riga(griglia, "Occlusione della vista", _occlusione)
	_schermo = _interruttore("A tutto schermo", "schermo_intero")
	_riga(griglia, "Schermo", _schermo)
	_vsync = _interruttore("Aspetta lo schermo (niente strappi, al più i suoi Hz)", "vsync")
	_riga(griglia, "Sincronia verticale", _vsync)

	# lo zoom con cui comincia la vista (in partita lo cambia la rotella girata; premuta gira la vista): metri di mondo
	# in altezza sullo schermo
	var riga_zoom := HBoxContainer.new()
	riga_zoom.add_theme_constant_override("separation", 12)
	_zoom = HSlider.new()
	_zoom.min_value = TelecameraGiocatore.ZOOM_MIN
	_zoom.max_value = TelecameraGiocatore.ZOOM_MAX
	_zoom.step = 1.0
	_zoom.custom_minimum_size.x = 380
	_zoom.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_zoom.value_changed.connect(func(v: float) -> void:
		_valore_zoom.text = _testo_zoom(v)
		_imposta("zoom", v))
	riga_zoom.add_child(_zoom)
	_valore_zoom = _etichetta("", "Tenue")
	riga_zoom.add_child(_valore_zoom)
	_riga(griglia, "Zoom della vista", riga_zoom)

	_minimappa = _interruttore("La pianta attorno a te, in basso a destra", "minimappa")
	_riga(griglia, "Minimappa", _minimappa)

	_contatore = _interruttore("In basso a destra (anche con F2)", "contatore_fps")
	_riga(griglia, "Fotogrammi al secondo", _contatore)

	_pagina_suoni(_pagine[PAGINE[1]][1])
	_pagina_crediti(_pagine[PAGINE[2]][1])
	mostra_pagina(PAGINE[0])
	aggiorna()
	var o := _opzioni()
	if o:
		o.cambiate.connect(func(_k: String) -> void: aggiorna())


## Rilegge i valori dalle opzioni (anche quando cambiano da fuori, per esempio con F2).
func aggiorna() -> void:
	var o := _opzioni()
	if o == null:
		return
	_aggiorno = true
	var stile := String(o.valore("stile"))
	_stile.select(maxi(_Opz().STILI.find(stile), 0))
	_linee.button_pressed = bool(o.valore("linee"))
	_linee_tremano.button_pressed = bool(o.valore("linee_tremano"))
	for c in _solo_fumetto:
		c.visible = stile == "fumetto"
	_linee_tremano.disabled = not bool(o.valore("linee"))
	var q := String(o.valore("qualita"))
	_qualita.select(maxi(QUALITA.find(q), 0))
	_spiega.text = SPIEGA_QUALITA.get(q, "") + (SPIEGA_LINEE.get(q, "") if stile == "fumetto" else "")
	var s := float(o.valore("scala_3d"))
	var migliore := 0
	for i in SCALE.size():
		if absf(float(SCALE[i]) - s) < absf(float(SCALE[migliore]) - s):
			migliore = i
	_scala.select(migliore)
	_occlusione.button_pressed = bool(o.valore("occlusione"))
	_occlusione_ambientale.button_pressed = bool(o.valore("occlusione_ambientale"))
	_schermo.button_pressed = bool(o.valore("schermo_intero"))
	_vsync.button_pressed = bool(o.valore("vsync"))
	_zoom.value = float(o.valore("zoom"))
	_valore_zoom.text = _testo_zoom(_zoom.value)
	_contatore.button_pressed = bool(o.valore("contatore_fps"))
	_minimappa.button_pressed = bool(o.valore("minimappa"))
	for k in _volumi:
		(_volumi[k] as HSlider).value = float(o.valore(k))
	_muto.button_pressed = bool(o.valore("muto_senza_fuoco"))
	_aggiorno = false


## Mostra una delle pagine (PAGINE); il bottone della pagina mostrata è quello acceso.
func mostra_pagina(nome: String) -> void:
	for k in _pagine:
		var su: bool = k == nome
		(_pagine[k][0] as Button).theme_type_variation = "BottonePrincipale" if su else ""
		(_pagine[k][1] as Control).visible = su


func _pagina_suoni(pagina: VBoxContainer) -> void:
	var griglia := _griglia(pagina)
	for v in VOLUMI:
		var chiave := String(v[0])
		var riga := HBoxContainer.new()
		riga.add_theme_constant_override("separation", 12)
		var cursore := HSlider.new()
		cursore.name = "Cursore_" + chiave
		cursore.min_value = 0.0
		cursore.max_value = 1.0
		cursore.step = 0.05
		cursore.custom_minimum_size.x = 380
		cursore.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var valore := _etichetta("", "Tenue")
		cursore.value_changed.connect(func(x: float) -> void:
			valore.text = "%d %%" % roundi(x * 100.0)
			_imposta(chiave, x))
		riga.add_child(cursore)
		riga.add_child(valore)
		_riga(griglia, String(v[1]), riga)
		_volumi[chiave] = cursore
	_muto = _interruttore("Quando la finestra non è in primo piano", "muto_senza_fuoco")
	_riga(griglia, "Silenzio", _muto)


func _pagina_crediti(pagina: VBoxContainer) -> void:
	pagina.add_child(_etichetta("Suoni", ""))
	for riga in CREDITI:
		var l := _etichetta(String(riga), "Piccolo")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 760
		pagina.add_child(l)


func _griglia(dentro: Control) -> GridContainer:
	var griglia := GridContainer.new()
	griglia.columns = 2
	griglia.add_theme_constant_override("h_separation", 24)
	griglia.add_theme_constant_override("v_separation", 6)
	dentro.add_child(griglia)
	return griglia


func _imposta(chiave: String, valore: Variant) -> void:
	if _aggiorno:
		return
	var o := _opzioni()
	if o:
		o.imposta(chiave, valore)


## Come si legge lo zoom: i metri di mondo che stanno in altezza sullo schermo.
static func _testo_zoom(v: float) -> String:
	return "%d m" % roundi(v)


func _opzioni() -> Node:
	var stile := get_node_or_null(^"/root/Stile")
	return stile.call("opzioni") if stile and stile.has_method("opzioni") else null


static func _Opz() -> GDScript:
	return preload("res://src/stile/opzioni.gd")


func _interruttore(testo: String, chiave: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = testo
	c.toggled.connect(func(si: bool) -> void: _imposta(chiave, si))
	return c


# Una riga della griglia; torna l'etichetta (per nasconderla insieme al controllo).
func _riga(griglia: GridContainer, nome: String, controllo: Control) -> Label:
	var l := _etichetta(nome, "")
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	griglia.add_child(l)
	griglia.add_child(controllo)
	return l


func _etichetta(testo: String, variante: String) -> Label:
	var l := Label.new()
	l.text = testo
	if not variante.is_empty():
		l.theme_type_variation = variante
	return l
