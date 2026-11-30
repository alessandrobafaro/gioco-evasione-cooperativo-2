extends CanvasLayer
## Una pagina a tutto schermo che si apre e si chiude con un tasto (la mappa con M, il taccuino con J). Aperta: il
## mouse si vede, il personaggio e la telecamera non leggono i comandi (la partita continua). Esc o lo stesso tasto la
## chiudono. Se ne apre una sola alla volta (gruppo "pagine_regole"). Le sottoclassi riempiono `contenuto`.

const Tema := preload("res://src/ui/menu/tema_menu.gd")

## L'azione di Comandi che apre e chiude la pagina.
var azione := ""
var radice: Control
var contenuto: Control
var _modo_mouse_prima := Input.MOUSE_MODE_VISIBLE
var _comandi_prima := {}


func _ready() -> void:
	layer = 55
	add_to_group("pagine_regole")
	radice = Control.new()
	radice.theme = Tema.crea()
	radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radice.visible = false
	add_child(radice)
	var velo := ColorRect.new()
	velo.color = Color(Tema.SFONDO, 0.72)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radice.add_child(velo)
	contenuto = Control.new()
	contenuto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radice.add_child(contenuto)


func aperta() -> bool:
	return radice.visible


func apri() -> void:
	if aperta():
		return
	for p in get_tree().get_nodes_in_group("pagine_regole"):
		if p != self and p.aperta():
			p.chiudi()
	_modo_mouse_prima = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_comandi(false)
	radice.visible = true
	aggiorna()


func chiudi() -> void:
	if not aperta():
		return
	radice.visible = false
	_comandi(true)
	Input.mouse_mode = _modo_mouse_prima


func alterna() -> void:
	if aperta():
		chiudi()
	else:
		apri()


## Ridisegna il contenuto (le sottoclassi).
func aggiorna() -> void:
	pass


func _unhandled_input(ev: InputEvent) -> void:
	if azione != "" and ev.is_action_pressed(azione) and not ev.is_echo():
		alterna()
		get_viewport().set_input_as_handled()
	elif aperta() and ev.is_action_pressed("pausa"):
		chiudi()
		get_viewport().set_input_as_handled()


## Spegne (o riaccende come prima) i comandi del mio personaggio e della telecamera.
func _comandi(si: bool) -> void:
	var g := Gioco.giocatore(Gioco.mio())
	var cam := TelecameraGiocatore.di()
	if not si:
		_comandi_prima = {"g": g.comandi_attivi if g else true, "cam": cam.comandi_attivi if cam else true, "nodo": g}
		if g:
			g.comandi_attivi = false
		if cam:
			cam.comandi_attivi = false
	else:
		var gp: Giocatore = _comandi_prima.get("nodo")
		if gp and is_instance_valid(gp):
			gp.comandi_attivi = _comandi_prima.get("g", true)
		if cam:
			cam.comandi_attivi = _comandi_prima.get("cam", true)
