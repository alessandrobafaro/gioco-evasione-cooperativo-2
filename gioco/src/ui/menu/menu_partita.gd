extends CanvasLayer
## Il menu dentro la partita (scene/partita.tscn, nodo MenuPartita): Esc lo apre e lo chiude. Il gioco non si ferma.
## Mostra chi gioca con quale personaggio, per chi ospita il codice partita (così si può far entrare qualcuno a partita
## iniziata), e i bottoni «Riprendi», «Opzioni» (pannello_opzioni.gd, al posto del menu finché non si chiude) e
## «Torna al menu» (per chi ospita: chiude la partita per tutti, con conferma).
## Si usa con il solo mouse. Quando si apre rende visibile il puntatore e quando si chiude rimette com'era.

const Tema := preload("res://src/ui/menu/tema_menu.gd")
const PannelloOpzioni := preload("res://src/ui/menu/pannello_opzioni.gd")

var _velo: Control
var _pannello: PanelContainer
var _opzioni: PanelContainer
var _elenco: Label
var _codice: Label
var _bottone_menu: Button
var _bottone_giornata: Button
var _modo_mouse_prima := Input.MOUSE_MODE_VISIBLE
var _conferma := false
var _conferma_giornata := false


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_velo = Control.new()
	_velo.theme = Tema.crea()
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.visible = false
	add_child(_velo)
	var fondo := ColorRect.new()
	fondo.color = Color(Tema.SFONDO, 0.82)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.add_child(centro)
	var pannello := PanelContainer.new()
	pannello.custom_minimum_size.x = 640
	centro.add_child(pannello)
	_pannello = pannello
	_opzioni = PannelloOpzioni.new()
	_opzioni.name = "PannelloOpzioni"
	_opzioni.visible = false
	_opzioni.chiuso.connect(chiudi_opzioni)
	centro.add_child(_opzioni)
	var colonna := VBoxContainer.new()
	colonna.add_theme_constant_override("separation", 16)
	pannello.add_child(colonna)
	colonna.add_child(_etichetta("Menu", "Intestazione"))
	colonna.add_child(_etichetta("La partita continua mentre questo menu è aperto.", "Tenue"))
	_elenco = _etichetta("", "")
	colonna.add_child(_elenco)
	_codice = _etichetta("", "Tenue")
	_codice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonna.add_child(_codice)
	# chi ospita (o il capo su un server dedicato) può chiudere la giornata: si ricomincia domattina (Gioco.giornata)
	_bottone_giornata = Button.new()
	_bottone_giornata.pressed.connect(_su_chiudi_giornata)
	colonna.add_child(_bottone_giornata)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 16)
	_bottone_menu = Button.new()
	_bottone_menu.pressed.connect(_su_torna_al_menu)
	riga.add_child(_bottone_menu)
	var spazio := Control.new()
	spazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(spazio)
	var bottone_opzioni := Button.new()
	bottone_opzioni.name = "BottoneOpzioni"
	bottone_opzioni.text = "Opzioni"
	bottone_opzioni.pressed.connect(apri_opzioni)
	riga.add_child(bottone_opzioni)
	var riprendi := Button.new()
	riprendi.text = "Riprendi"
	riprendi.theme_type_variation = "BottonePrincipale"
	riprendi.pressed.connect(chiudi)
	riga.add_child(riprendi)
	colonna.add_child(riga)
	Rete.sala_cambiata.connect(_aggiorna)


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("pausa"):
		if _opzioni.visible:
			chiudi_opzioni()
		elif _velo.visible:
			chiudi()
		else:
			apri()
		# con Esc non c'è un bottone che suona: lo fa qui (Suoni, «ui_apri» / «ui_chiudi»)
		Suoni.suona("ui_apri" if _velo.visible and not _opzioni.visible else "ui_chiudi")
		get_viewport().set_input_as_handled()


func apri() -> void:
	_modo_mouse_prima = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_conferma = false
	_conferma_giornata = false
	_aggiorna()
	_velo.visible = true


func chiudi() -> void:
	chiudi_opzioni()
	_velo.visible = false
	Input.mouse_mode = _modo_mouse_prima


## Le opzioni al posto del menu (Esc o «Chiudi» tornano al menu).
func apri_opzioni() -> void:
	_pannello.visible = false
	_opzioni.visible = true
	_opzioni.call("aggiorna")


func chiudi_opzioni() -> void:
	_opzioni.visible = false
	_pannello.visible = true


func aperto() -> bool:
	return _velo.visible


func _aggiorna() -> void:
	var righe := PackedStringArray()
	for p in Rete.PERSONAGGI:
		var chi := Rete.peer_di(p)
		var nome := "libero" if chi == 0 else Rete.nome_di(chi)
		if chi != 0 and chi == Rete.mio_id():
			nome = "tu" if nome.is_empty() else nome + " (tu)"
		righe.append("%s  %s — %s" % [p, Rete.LAVORI[p], nome])
	_elenco.text = "\n".join(righe)
	_codice.text = ""
	if Rete.sono_server() and Rete.in_sessione():
		var voci := Rete.indirizzi_partita()
		if not voci.is_empty():
			# (il titolo può avere già le sue parentesi: «Da internet (indirizzo di questo computer)»)
			_codice.text = "Per far entrare qualcuno: codice %s, %s." % [voci[0].codice, voci[0].titolo.to_lower()]
	if Rete.sono_server() and Rete.giocatori.size() > 1:
		_bottone_menu.text = "Sicuro? Premi ancora: la partita si chiude per tutti" if _conferma else "Chiudi la partita e torna al menu"
	else:
		_bottone_menu.text = "Torna al menu"
	var giornata: Node = Gioco.giornata
	_bottone_giornata.visible = giornata != null and giornata.in_corso() and (Rete.sono_server() or Rete.capo == Rete.mio_id())
	_bottone_giornata.text = "Sicuro? Premi ancora: la giornata finisce per tutti" if _conferma_giornata else "Chiudi la giornata (si ricomincia domattina)"


func _su_chiudi_giornata() -> void:
	if not _conferma_giornata:
		_conferma_giornata = true
		_aggiorna()
		return
	_conferma_giornata = false
	if Gioco.giornata:
		Gioco.giornata.chiudi_giornata()
	chiudi()


func _su_torna_al_menu() -> void:
	if Rete.sono_server() and Rete.giocatori.size() > 1 and not _conferma:
		_conferma = true
		_aggiorna()
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Rete.torna_al_menu()


func _etichetta(testo: String, variante: String) -> Label:
	var l := Label.new()
	l.text = testo
	if not variante.is_empty():
		l.theme_type_variation = variante
	return l
