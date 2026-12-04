extends PanelContainer
## Il pannello delle opzioni, lo stesso nel menu iniziale (menu.gd) e in quello di pausa (menu_partita.gd).
## Ogni scelta si applica e si salva subito (Stile.opzioni(), src/stile/opzioni.gd); «Chiudi» emette `chiuso`.
## Si usa con il solo mouse. Va dentro un Control che ha il tema del menu (tema_menu.gd).

signal chiuso

const Tema := preload("res://src/ui/menu/tema_menu.gd")
const QUALITA := ["alta", "media", "bassa"]
const SCALE := [0.0, 1.0, 0.85, 0.7, 0.5]
const SPIEGA_QUALITA := {
	"alta": "Occlusione ambientale piena, ombre del sole fino a 30 m, antialiasing MSAA 4×, risoluzione piena.",
	"media": "Occlusione ambientale leggera, ombre del sole fino a 20 m, antialiasing FXAA, scena 3D all'85 %, oggetti lontani più semplici.",
	"bassa": "Niente occlusione ambientale né ombre del sole, niente antialiasing, scena 3D al 70 %, oggetti lontani molto semplici.",
}

var _qualita: OptionButton
var _spiega: Label
var _scala: OptionButton
var _occlusione: CheckButton
var _occlusione_ambientale: CheckButton
var _schermo: CheckButton
var _vsync: CheckButton
var _sensibilita: HSlider
var _valore_sensibilita: Label
var _contatore: CheckButton
var _minimappa: CheckButton
var _aggiorno := false


func _ready() -> void:
	custom_minimum_size.x = 820
	var colonna := VBoxContainer.new()
	colonna.add_theme_constant_override("separation", 14)
	add_child(colonna)
	colonna.add_child(_etichetta("Opzioni", "Intestazione"))
	var griglia := GridContainer.new()
	griglia.columns = 2
	griglia.add_theme_constant_override("h_separation", 24)
	griglia.add_theme_constant_override("v_separation", 12)
	colonna.add_child(griglia)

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

	_occlusione_ambientale = _interruttore("Angoli e fessure più scuri, ombra sotto mobili e persone", "occlusione_ambientale")
	_riga(griglia, "Occlusione ambientale", _occlusione_ambientale)
	_occlusione = _interruttore("I muri nascondono quello che hanno dietro (più veloce)", "occlusione")
	_riga(griglia, "Occlusione della vista", _occlusione)
	_schermo = _interruttore("A tutto schermo", "schermo_intero")
	_riga(griglia, "Schermo", _schermo)
	_vsync = _interruttore("Aspetta lo schermo (niente strappi, al più i suoi Hz)", "vsync")
	_riga(griglia, "Sincronia verticale", _vsync)

	var riga_sens := HBoxContainer.new()
	riga_sens.add_theme_constant_override("separation", 12)
	_sensibilita = HSlider.new()
	_sensibilita.min_value = 0.25
	_sensibilita.max_value = 3.0
	_sensibilita.step = 0.05
	_sensibilita.custom_minimum_size.x = 380
	_sensibilita.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sensibilita.value_changed.connect(func(v: float) -> void:
		_valore_sensibilita.text = "%.2f×" % v
		_imposta("sensibilita", v))
	riga_sens.add_child(_sensibilita)
	_valore_sensibilita = _etichetta("", "Tenue")
	riga_sens.add_child(_valore_sensibilita)
	_riga(griglia, "Sensibilità del mouse", riga_sens)

	_minimappa = _interruttore("La pianta attorno a te, in basso a destra", "minimappa")
	_riga(griglia, "Minimappa", _minimappa)

	_contatore = _interruttore("In basso a destra (anche con F2)", "contatore_fps")
	_riga(griglia, "Fotogrammi al secondo", _contatore)

	colonna.add_child(_etichetta("Il gioco per ora non ha suoni: il volume arriverà con loro. Le scelte si salvano da sole.", "Piccolo"))
	var fondo := HBoxContainer.new()
	var spazio := Control.new()
	spazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fondo.add_child(spazio)
	var chiudi := Button.new()
	chiudi.name = "Chiudi"
	chiudi.text = "Chiudi"
	chiudi.theme_type_variation = "BottonePrincipale"
	chiudi.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chiudi.pressed.connect(func() -> void: chiuso.emit())
	fondo.add_child(chiudi)
	colonna.add_child(fondo)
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
	var q := String(o.valore("qualita"))
	_qualita.select(maxi(QUALITA.find(q), 0))
	_spiega.text = SPIEGA_QUALITA.get(q, "")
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
	_sensibilita.value = float(o.valore("sensibilita"))
	_valore_sensibilita.text = "%.2f×" % _sensibilita.value
	_contatore.button_pressed = bool(o.valore("contatore_fps"))
	_minimappa.button_pressed = bool(o.valore("minimappa"))
	_aggiorno = false


func _imposta(chiave: String, valore: Variant) -> void:
	if _aggiorno:
		return
	var o := _opzioni()
	if o:
		o.imposta(chiave, valore)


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


func _riga(griglia: GridContainer, nome: String, controllo: Control) -> void:
	var l := _etichetta(nome, "")
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	griglia.add_child(l)
	griglia.add_child(controllo)


func _etichetta(testo: String, variante: String) -> Label:
	var l := Label.new()
	l.text = testo
	if not variante.is_empty():
		l.theme_type_variation = variante
	return l
