extends CanvasLayer
## Le schermate delle regole (src/ui/schermate.tscn), su ogni computer: l'indicatore dello sguardo in alto a destra,
## i nomi sopra la testa dei compagni, i fumetti sopra la testa delle persone, l'avviso «Perquisizione in corso», e le schermate a tutto schermo della
## giornata: allarme, fine della giornata, giorno nuovo, vittoria (con «Torna al menu»). Legge lo stato che scrivono
## Gioco.giornata e Gioco.sguardo; non decide niente. È un CanvasLayer suo (Gioco.interfaccia è l'HUD).

const Tema := preload("res://src/ui/menu/tema_menu.gd")
const Indicatore := preload("res://src/ui/schermate/indicatore.gd")
const Nomi := preload("res://src/ui/schermate/nomi.gd")
const Fumetti := preload("res://src/ui/schermate/fumetti.gd")
const DISSOLVENZA := 0.45

var _radice: Control
var _velo: Control
var _fondo: ColorRect
var _titolo: Label
var _sotto: Label
var _piede: Label
var _bottone: Button
var _avviso: PanelContainer
var _avviso_testo: Label
var _colonna: VBoxContainer
var _tween: Tween
var _mostrata := ""                     # la fase che il velo sta mostrando
var _fondo_prima := Color.BLACK


## Strati: i nomi dei compagni stanno sotto il HUD (20): con la vista isometrica un compagno capita spesso dietro la
## barra in alto, e il suo nome non deve coprirla. L'indicatore e i fumetti stanno sotto le pagine (mappa e taccuino,
## 55); avviso e schermate a tutto schermo sopra le pagine e sotto il menu di pausa (90).
const STRATO_NOMI := 15
const STRATO_INDICATORE := 50
const STRATO_SCHERMATE := 70


func _ready() -> void:
	layer = STRATO_SCHERMATE
	var tema := Tema.crea()
	var sotto := CanvasLayer.new()
	sotto.name = "Indicatori"
	sotto.layer = STRATO_INDICATORE
	add_child(sotto)
	var base := Control.new()
	base.theme = tema
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sotto.add_child(base)
	var nomi := Control.new()
	nomi.name = "Nomi"
	nomi.set_script(Nomi)
	# i fumetti sanno dei nomi per non coprirli
	var fumetti := Control.new()
	fumetti.name = "Fumetti"
	fumetti.set_script(Fumetti)
	fumetti.set("nomi", nomi)
	base.add_child(fumetti)
	var sotto_hud := CanvasLayer.new()
	sotto_hud.name = "SottoHud"
	sotto_hud.layer = STRATO_NOMI
	add_child(sotto_hud)
	var base_nomi := Control.new()
	base_nomi.theme = tema
	base_nomi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_nomi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sotto_hud.add_child(base_nomi)
	base_nomi.add_child(nomi)
	var ind := Control.new()
	ind.name = "Indicatore"
	ind.set_script(Indicatore)
	base.add_child(ind)
	_radice = Control.new()
	_radice.name = "Schermate"
	_radice.theme = tema
	_radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_radice)
	_crea_avviso()
	_crea_velo()
	if Gioco.giornata:
		Gioco.giornata.fase_cambiata.connect(_su_fase)
		_su_fase(Gioco.giornata.fase(), true)


func _crea_avviso() -> void:
	_avviso = PanelContainer.new()
	_avviso.name = "Avviso"
	_avviso.theme_type_variation = "SchedaMia"
	_avviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_avviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_avviso.position.y = 26
	_avviso_testo = Label.new()
	_avviso_testo.theme_type_variation = "Intestazione"
	_avviso_testo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_avviso.add_child(_avviso_testo)
	_avviso.visible = false
	_radice.add_child(_avviso)


func _crea_velo() -> void:
	_velo = Control.new()
	_velo.name = "Velo"
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_STOP
	_velo.visible = false
	_radice.add_child(_velo)
	_fondo = ColorRect.new()
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.add_child(_fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.add_child(centro)
	var colonna := VBoxContainer.new()
	_colonna = colonna
	colonna.custom_minimum_size.x = 900
	colonna.add_theme_constant_override("separation", 18)
	colonna.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(colonna)
	_titolo = Label.new()
	_titolo.theme_type_variation = "Titolo"
	_titolo.add_theme_font_size_override("font_size", 96)
	_titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonna.add_child(_titolo)
	_sotto = Label.new()
	_sotto.theme_type_variation = "Intestazione"
	_sotto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sotto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonna.add_child(_sotto)
	_piede = Label.new()
	_piede.theme_type_variation = "Tenue"
	_piede.add_theme_font_size_override("font_size", 24)
	_piede.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_piede.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonna.add_child(_piede)
	var riga := CenterContainer.new()
	_bottone = Button.new()
	_bottone.text = "Torna al menu"
	_bottone.theme_type_variation = "BottonePrincipale"
	_bottone.custom_minimum_size = Vector2(300, 64)
	_bottone.pressed.connect(_su_torna_al_menu)
	riga.add_child(_bottone)
	colonna.add_child(riga)


func _process(_dt: float) -> void:
	var testo := ""
	if Gioco.sguardo:
		var mio := Gioco.mio()
		var altri := PackedStringArray()
		for p in Gioco.PERSONAGGI:
			if Gioco.sguardo.indicatore(p)["fase"] == "perquisizione":
				if p == mio:
					testo = "Perquisizione in corso: resta fermo"
				else:
					altri.append(p)
		if testo == "" and not altri.is_empty():
			testo = "Perquisizione in corso: %s" % ", ".join(altri)
	_avviso.visible = testo != "" and not _velo.visible
	if _avviso_testo.text != testo:
		_avviso_testo.text = testo
		_avviso.reset_size()
		_avviso.position.x = (_radice.size.x - _avviso.size.x) * 0.5


## Mostra la schermata della fase (o la toglie, se si gioca). `subito`: senza dissolvenza (chi entra a partita iniziata).
func _su_fase(fase: String, subito: bool = false) -> void:
	var G = Gioco.giornata
	if fase == G.FASE_GIOCO:
		_nascondi(subito)
		return
	var e: Dictionary = G.esito()
	var giorno: int = G.giorno()
	_bottone.visible = false
	match fase:
		G.FASE_FINE:
			match e.get("tipo", ""):
				"allarme":
					_imposta(Color(0.30, 0.05, 0.06, 0.93), "Allarme!", Color("ff8a78"), String(e.get("motivo", "")),
						"Giorno %d, ore %s. La giornata finisce qui." % [int(e.get("giorno", giorno)), e.get("ora", "")])
				"chiesta":
					_imposta(Color(Tema.SFONDO, 0.95), "Giornata chiusa", Tema.ACCENTO, String(e.get("motivo", "")),
						"Giorno %d, ore %s." % [int(e.get("giorno", giorno)), e.get("ora", "")])
				_:
					_imposta(Color(Tema.SFONDO, 0.95), "La giornata è finita", Tema.ACCENTO,
						"Sono le %s: si torna in cella." % e.get("ora", "21:00"), "Domattina si ricomincia.")
		G.FASE_NOTTE:
			_imposta(Color(0.02, 0.025, 0.04, 1.0), "Giorno %d" % giorno, Tema.ACCENTO,
				"Ore %s. Tutto è di nuovo com'era stamattina." % Regole.ORA_INIZIO, "Resta solo quello che avete scritto nel taccuino (J).")
		G.FASE_VITTORIA:
			_imposta(Color(0.05, 0.17, 0.11, 0.94), "Siete fuori!", Tema.VERDE,
				"Tutti e quattro sulla strada, al giorno %d alle %s." % [int(e.get("giorno", giorno)), e.get("ora", "")],
				"L'evasione è riuscita.")
			_bottone.visible = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_bottone.grab_focus.call_deferred()
	_mostra(fase, subito)


func _imposta(fondo: Color, titolo: String, colore: Color, sotto: String, piede: String) -> void:
	_fondo_prima = _fondo.color
	_fondo.color = fondo
	_titolo.text = titolo
	_titolo.add_theme_color_override("font_color", colore)
	_sotto.text = sotto
	_sotto.visible = sotto != ""
	_piede.text = piede
	_piede.visible = piede != ""


func _mostra(fase: String, subito: bool) -> void:
	var era_visibile := _velo.visible and _mostrata != ""
	_mostrata = fase
	if _tween:
		_tween.kill()
	_velo.visible = true
	if subito:
		_velo.modulate.a = 1.0
		_colonna.modulate.a = 1.0
		return
	_tween = create_tween().set_parallel(true)
	if era_visibile:
		# da una schermata all'altra: il fondo cambia colore, le scritte riappaiono
		var nuovo := _fondo.color
		_fondo.color = _fondo_prima
		_tween.tween_property(_fondo, "color", nuovo, DISSOLVENZA * 1.5)
		_colonna.modulate.a = 0.0
		_tween.tween_property(_colonna, "modulate:a", 1.0, DISSOLVENZA).set_delay(DISSOLVENZA * 0.5)
		_tween.tween_property(_velo, "modulate:a", 1.0, DISSOLVENZA)
	else:
		_velo.modulate.a = 0.0
		_colonna.modulate.a = 1.0
		_tween.tween_property(_velo, "modulate:a", 1.0, DISSOLVENZA)


func _nascondi(subito: bool) -> void:
	_mostrata = ""
	if _tween:
		_tween.kill()
	if subito or not _velo.visible:
		_velo.visible = false
		return
	_tween = create_tween()
	_tween.tween_property(_velo, "modulate:a", 0.0, DISSOLVENZA * 1.4)
	_tween.tween_callback(func() -> void: _velo.visible = false)


## La schermata mostrata ora: "" (nessuna), o la fase di Gioco.giornata (per le prove e le fotografie).
func mostrata() -> String:
	return _mostrata


func _su_torna_al_menu() -> void:
	var e: Dictionary = Gioco.giornata.esito() if Gioco.giornata else {}
	Rete.torna_al_menu("Evasione riuscita: giorno %d, ore %s." % [int(e.get("giorno", 1)), e.get("ora", "")])
