extends CanvasLayer
## HUD — l'interfaccia di base a schermo (Gioco.interfaccia): ora e giorno, i quattro personaggi (quale controllo, quali
## sono liberi), mano e tasche con le icone, le azioni su ciò che è a tiro (con la barra delle azioni tenute), i
## messaggi (informazioni e avvisi), le frasi dei personaggi con il nome di chi parla, il riquadro per leggere un testo
## e quello per scegliere una risposta; in basso a destra la minimappa (minimappa.gd, uno strato suo). In alto a destra
## e in alto al centro non c'è niente: sono per lo sguardo e le schermate. Accanto alla punta del cursore del mouse, il
## cartellino della cosa sotto il cursore (Gioco.interazioni.sotto_cursore()): il nome e le azioni con i tasti se è a
## tiro (bordo arancio: E agisce su di lei), le azioni in grigio e «Avvicinati» se no. Disegnato per 1600×900 (lo
## stiramento canvas_items lo scala a 1280×720 e a 1920×1080).
##
## INTERFACCIA
##   var minimappa                            la minimappa (src/ui/hud/minimappa.gd)
##   func modale_aperto() -> bool            un riquadro (lettura o scelta) prende i tasti: E e F non agiscono nel mondo
##   func avviso_locale(testo)               un avviso solo su questo computer (un'azione che non si può fare)
##   func mostra_messaggio(testo, tipo := "info", chi := "")      tipo: info | avviso | frase
##   func mostra_testo(titolo, testo)         func mostra_scelta(n, titolo, opzioni)      func chiudi_riquadri()
##   func mostra_lavagna(pannello)            la lavagna dei turni letta (lavagna_turni.gd, src/gioco/lavagna.gd)
##   func copre(punto) -> bool               il punto dello schermo sta sopra un pannello del HUD (lì il cursore non
##                                           indica cose del mondo: interazioni/puntatore.gd)
##   func testo_lavoro() -> String           la riga del turno di lavoro accanto all'ora (Gioco.lavoro.stato; "" fuori turno)
## Ascolta Rete.evento: &"messaggio" { testo, a, tipo, chi }, &"testo" { a, titolo, testo }, &"scelta" { n, a, titolo,
## opzioni }, &"lavagna" { a, pannello } (solo quelli per il personaggio che controllo, o per tutti se a è "").

const Tema := preload("res://src/ui/menu/tema_menu.gd")
const Pezzi := preload("res://src/ui/hud/pezzi_hud.gd")
const Minimappa := preload("res://src/ui/hud/minimappa.gd")
const LavagnaTurni := preload("res://src/ui/hud/lavagna_turni.gd")   # (aggiunta) la lavagna dei turni letta

const DURATA_MESSAGGIO := 6.0
const LARGHEZZA_RIQUADRO := 660          # testo dei riquadri di lettura e di scelta
const MAX_MESSAGGI := 5
const COLORI_PERSONAGGI := {"A": Color("d65a4a"), "B": Color("e6bf3c"), "C": Color("5ea8d8"), "D": Color("6db56d")}

var minimappa: CanvasLayer
var _radice: Control
var _ora: Label
var _giorno: Label
var _lavoro: Label                  # (aggiunta) il turno di lavoro: dove stare, la tolleranza, «Sei fuori dal tuo posto»
var _lavoro_fuori := false
var _personaggi: HBoxContainer
var _messaggi: VBoxContainer
var _frase: PanelContainer
var _frase_chi: Label
var _frase_testo: Label
var _frase_scade := 0.0
var _azioni: PanelContainer
var _azioni_titolo: Label
var _azioni_righe: VBoxContainer
var _barra: ProgressBar
var _barra_testo: Label
var _mano: Control
var _mano_nome: Label
var _tasche: Array = []
var _velo: ColorRect
var _lettura: PanelContainer
var _lettura_titolo: Label
var _lettura_testo: Label
var _scelta: PanelContainer
var _scelta_titolo: Label
var _scelta_righe: VBoxContainer
var _scelta_n := -1
var _scelta_opzioni: Array = []
var _scelta_indice := 0
var _lavagna: PanelContainer        # (aggiunta) la lavagna dei turni (lavagna_turni.gd, evento &"lavagna")
var _alto: PanelContainer
var _inv: PanelContainer
var _cursore: PanelContainer        # il cartellino accanto al cursore
var _cursore_nome: Label
var _cursore_righe: VBoxContainer
var _cursore_visto := ""
var _chiuso_al_fotogramma := -1
var _aperto_al_fotogramma := -1
var _comandi_prima := true
var _inv_visto := ""
var _a_tiro_visto := ""
var _pers_visto := ""


func _ready() -> void:
	layer = 20
	Gioco.iscrivi("interfaccia", self)
	_costruisci()
	Rete.evento.connect(_su_evento)
	Rete.personaggi_cambiati.connect(_aggiorna_personaggi)
	Rete.sala_cambiata.connect(_aggiorna_personaggi)
	Rete.stato_cambiato.connect(func(k: String, _v: Variant) -> void:
		if k.begins_with("inv/"):
			_aggiorna_inventario())
	_aggiorna_personaggi()
	_aggiorna_inventario()


func _exit_tree() -> void:
	Pezzi.svuota()


# =====================================================================================================================
# Costruzione
# =====================================================================================================================

func _costruisci() -> void:
	_radice = Control.new()
	_radice.name = "HUD"
	_radice.theme = Pezzi.tema()
	_radice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_radice)

	# in alto a sinistra: ora, giorno, personaggi
	var alto := Pezzi.pannello("Riquadro")
	alto.position = Vector2(20, 18)
	_radice.add_child(alto)
	_alto = alto
	var colonna := VBoxContainer.new()
	colonna.add_theme_constant_override("separation", 8)
	alto.add_child(colonna)
	var riga_ora := HBoxContainer.new()
	riga_ora.add_theme_constant_override("separation", 14)
	colonna.add_child(riga_ora)
	_ora = Pezzi.etichetta("06:50", "Ora")
	riga_ora.add_child(_ora)
	_giorno = Pezzi.etichetta("Giorno 1", "Giorno")
	_giorno.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga_ora.add_child(_giorno)
	# (aggiunta) il turno di lavoro del mio personaggio (Gioco.lavoro.stato): c'è solo durante il turno
	_lavoro = Pezzi.etichetta("", "Piccolo")
	_lavoro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lavoro.visible = false
	riga_ora.add_child(_lavoro)
	_personaggi = HBoxContainer.new()
	_personaggi.add_theme_constant_override("separation", 8)
	colonna.add_child(_personaggi)

	# a sinistra, sotto: i messaggi
	_messaggi = VBoxContainer.new()
	_messaggi.position = Vector2(20, 176)
	_messaggi.custom_minimum_size = Vector2(470, 0)
	_messaggi.add_theme_constant_override("separation", 6)
	_messaggi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(_messaggi)

	# in basso a sinistra: mano e tasche
	var inv := Pezzi.pannello("Riquadro")
	inv.anchor_top = 1.0
	inv.anchor_bottom = 1.0
	inv.offset_left = 20
	inv.offset_top = -196
	inv.offset_bottom = -20
	inv.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_radice.add_child(inv)
	_inv = inv
	var colonna_inv := VBoxContainer.new()
	colonna_inv.add_theme_constant_override("separation", 6)
	inv.add_child(colonna_inv)
	var riga_inv := HBoxContainer.new()
	riga_inv.add_theme_constant_override("separation", 10)
	colonna_inv.add_child(riga_inv)
	_mano = Pezzi.casella(104, true)
	riga_inv.add_child(_mano)
	var tasche_col := VBoxContainer.new()
	tasche_col.add_theme_constant_override("separation", 4)
	riga_inv.add_child(tasche_col)
	tasche_col.add_child(Pezzi.etichetta("Tasche", "Piccolo"))
	var riga_tasche := HBoxContainer.new()
	riga_tasche.add_theme_constant_override("separation", 8)
	tasche_col.add_child(riga_tasche)
	for i in Regole.TASCHE:
		var t := Pezzi.casella(70, false)
		riga_tasche.add_child(t)
		_tasche.append(t)
	var tasti := Pezzi.etichetta("Q cambia   G posa", "Piccolo")
	tasche_col.add_child(tasti)
	_mano_nome = Pezzi.etichetta("Mani vuote", "Oggetto")
	colonna_inv.add_child(_mano_nome)

	# in basso al centro: la frase di chi parla, poi le azioni
	_frase = Pezzi.pannello("Fumetto")
	_frase.anchor_left = 0.5
	_frase.anchor_right = 0.5
	_frase.anchor_top = 1.0
	_frase.anchor_bottom = 1.0
	_frase.offset_left = -400
	_frase.offset_right = 400
	_frase.offset_bottom = -232
	_frase.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_frase.visible = false
	_radice.add_child(_frase)
	var col_frase := VBoxContainer.new()
	col_frase.add_theme_constant_override("separation", 4)
	_frase.add_child(col_frase)
	_frase_chi = Pezzi.etichetta("", "ChiParla")
	col_frase.add_child(_frase_chi)
	_frase_testo = Pezzi.etichetta("", "Frase")
	_frase_testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_frase_testo.custom_minimum_size = Vector2(740, 0)
	col_frase.add_child(_frase_testo)

	_azioni = Pezzi.pannello("Riquadro")
	_azioni.anchor_left = 0.5
	_azioni.anchor_right = 0.5
	_azioni.anchor_top = 1.0
	_azioni.anchor_bottom = 1.0
	_azioni.offset_left = -260
	_azioni.offset_right = 260
	_azioni.offset_bottom = -36
	_azioni.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_azioni.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_azioni.visible = false
	_radice.add_child(_azioni)
	var col_az := VBoxContainer.new()
	col_az.add_theme_constant_override("separation", 6)
	_azioni.add_child(col_az)
	_azioni_titolo = Pezzi.etichetta("", "Titolo")
	_azioni_titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col_az.add_child(_azioni_titolo)
	_azioni_righe = VBoxContainer.new()
	_azioni_righe.add_theme_constant_override("separation", 6)
	col_az.add_child(_azioni_righe)
	_barra_testo = Pezzi.etichetta("", "Piccolo")
	_barra_testo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_barra_testo.visible = false
	col_az.add_child(_barra_testo)
	_barra = ProgressBar.new()
	_barra.custom_minimum_size = Vector2(0, 12)
	_barra.show_percentage = false
	_barra.max_value = 1.0
	_barra.visible = false
	col_az.add_child(_barra)

	# al centro: velo, lettura, scelta
	_velo = ColorRect.new()
	_velo.color = Color(0.04, 0.05, 0.08, 0.45)
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.visible = false
	_radice.add_child(_velo)
	_lettura = _riquadro_centrale()
	var col_l := VBoxContainer.new()
	col_l.add_theme_constant_override("separation", 14)
	_lettura.add_child(col_l)
	_lettura_titolo = Pezzi.etichetta("", "Intestazione")
	_lettura_titolo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lettura_titolo.custom_minimum_size = Vector2(LARGHEZZA_RIQUADRO, 0)
	col_l.add_child(_lettura_titolo)
	_lettura_testo = Pezzi.etichetta("", "Lettura")
	_lettura_testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lettura_testo.custom_minimum_size = Vector2(LARGHEZZA_RIQUADRO, 0)
	col_l.add_child(_lettura_testo)
	col_l.add_child(Pezzi.riga_tasto("E", "Chiudi", true, "Esc"))
	_scelta = _riquadro_centrale()
	var col_s := VBoxContainer.new()
	col_s.add_theme_constant_override("separation", 12)
	_scelta.add_child(col_s)
	_scelta_titolo = Pezzi.etichetta("", "Intestazione")
	_scelta_titolo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_scelta_titolo.custom_minimum_size = Vector2(LARGHEZZA_RIQUADRO, 0)
	col_s.add_child(_scelta_titolo)
	_scelta_righe = VBoxContainer.new()
	_scelta_righe.add_theme_constant_override("separation", 6)
	col_s.add_child(_scelta_righe)
	col_s.add_child(Pezzi.etichetta("1–9 o W/S per scegliere · E conferma · Esc lascia stare", "Piccolo"))
	_lavagna = LavagnaTurni.new()
	_radice.add_child(_lavagna)

	# accanto al cursore: il cartellino della cosa sotto la punta (si sposta con il mouse)
	_cursore = Pezzi.pannello("Cartellino")
	_cursore.visible = false
	_radice.add_child(_cursore)
	var col_c := VBoxContainer.new()
	col_c.add_theme_constant_override("separation", 4)
	col_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursore.add_child(col_c)
	_cursore_nome = Pezzi.etichetta("", "CursoreNome")
	col_c.add_child(_cursore_nome)
	_cursore_righe = VBoxContainer.new()
	_cursore_righe.add_theme_constant_override("separation", 3)
	_cursore_righe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_c.add_child(_cursore_righe)

	# in basso a destra: la minimappa, in uno strato suo (sopra i nomi dei compagni, sotto mappa e taccuino)
	minimappa = Minimappa.new()
	add_child(minimappa)


func _riquadro_centrale() -> PanelContainer:
	var p := Pezzi.pannello("Lettura")
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -360
	p.offset_right = 360
	p.offset_top = -40
	p.offset_bottom = 40
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.visible = false
	_radice.add_child(p)
	return p


# =====================================================================================================================
# Aggiornamento
# =====================================================================================================================

func _process(_dt: float) -> void:
	# a simulazione ferma (la notte, dopo la vittoria) resta l'ultima ora vista; prima che parta, l'ora d'inizio
	if Sim.attiva or not Gioco.sono_server():
		_ora.text = Sim.ora()
	elif _ora.text.is_empty():
		_ora.text = Regole.ORA_INIZIO
	_giorno.text = "Giorno %d" % int(Rete.leggi_stato("giorno", 1))
	_aggiorna_lavoro()
	var ora := Time.get_ticks_msec() / 1000.0
	for m in _messaggi.get_children():
		var scade := float(m.get_meta("scade", 0.0))
		if ora > scade:
			m.queue_free()
		elif scade - ora < 0.6:
			m.modulate.a = (scade - ora) / 0.6
	if _frase.visible and ora > _frase_scade:
		_frase.visible = false
	_aggiorna_azioni()
	_aggiorna_cursore()
	_tasti_riquadri()


## Il turno di lavoro del personaggio che controllo, accanto all'ora: dove deve stare e fino a quando; in tolleranza
## quanti minuti restano per arrivarci; dopo, se è fuori posto, l'avviso in ambra (REGOLE.md, «Il turno di lavoro»).
func _aggiorna_lavoro() -> void:
	var p := Gioco.mio()
	var st: Dictionary = Gioco.lavoro.stato(p) if Gioco.lavoro and p != "" else {}
	var testo := ""
	var fuori := false
	if st.get("turno", false):
		var dove := String(st["dove"])
		if st["fuori"]:
			testo = "Sei fuori dal tuo posto di lavoro: %s" % dove
			fuori = true
		elif st["al_posto"]:
			testo = "Al lavoro fino alle %s · %s" % [st["fine"], dove]
		elif float(st["restano"]) > 0.0:
			testo = "Al lavoro fino alle %s · %s · %d min per arrivarci" % [st["fine"], dove, ceili(float(st["restano"]))]
		else:
			testo = "Al lavoro fino alle %s · %s" % [st["fine"], dove]
	if testo != _lavoro.text:
		_lavoro.text = testo
	_lavoro.visible = testo != ""
	if fuori != _lavoro_fuori:
		_lavoro_fuori = fuori
		if fuori:
			_lavoro.add_theme_color_override("font_color", Color("e6b43c"))    # l'ambra del rimprovero (indicatore.gd)
		else:
			_lavoro.remove_theme_color_override("font_color")


## Per le prove: il testo della riga del turno di lavoro ("" se non c'è).
func testo_lavoro() -> String:
	return _lavoro.text if _lavoro and _lavoro.visible else ""


func _aggiorna_personaggi() -> void:
	if _personaggi == null:
		return
	var firma := str(Rete.controllori) + str(Rete.giocatori) + Gioco.mio()
	if firma == _pers_visto:
		return
	_pers_visto = firma
	for c in _personaggi.get_children():
		c.queue_free()
	var mio := Gioco.mio()
	for p in Gioco.PERSONAGGI:
		var chi := Rete.peer_di(p)
		var sotto := "libero"
		if p == mio:
			sotto = "tu"
		elif chi != 0:
			sotto = Rete.nome_di(chi) if Rete.nome_di(chi) != "" else "occupato"
		_personaggi.add_child(Pezzi.gettone(p, String(Rete.LAVORI.get(p, "")), sotto, COLORI_PERSONAGGI[p], p == mio, chi == 0))
	var liberi := Rete.primo_libero() != ""
	if liberi and mio != "":
		var t := Pezzi.etichetta("Tab: cambia", "Piccolo")
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_personaggi.add_child(t)
	if mio != "":
		# la vista isometrica (TelecameraGiocatore): scatti di 90° (anche con la rotella premuta) e zoom
		var v := Pezzi.etichetta("Z X o rotella premuta: gira la vista\nrotella: zoom", "Piccolo")
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_personaggi.add_child(v)
	_aggiorna_inventario()


func _aggiorna_inventario() -> void:
	if _mano == null:
		return
	var mio := Gioco.mio()
	var inv := Gioco.inventario(mio) if mio != "" else {"mano": "", "tasche": []}
	var firma := mio + str(inv)
	if firma == _inv_visto:
		return
	_inv_visto = firma
	var o: Node = Gioco.oggetti
	var mano := String(inv.get("mano", ""))
	Pezzi.riempi(_mano, mano, o)
	_mano_nome.text = (o.nome(mano) if o else mano) if mano != "" else "Mani vuote"
	var tasche: Array = inv.get("tasche", [])
	for i in _tasche.size():
		Pezzi.riempi(_tasche[i], String(tasche[i]) if i < tasche.size() else "", o)


func _aggiorna_azioni() -> void:
	var ia: Node = Gioco.interazioni
	var t: Dictionary = ia.a_tiro() if ia else {}
	var tenuta: Dictionary = ia.tenuta() if ia else {}
	var vis := not t.is_empty() and not modale_aperto()
	_azioni.visible = vis
	if not vis:
		_a_tiro_visto = ""
		return
	var firma := str(t.get("id", "")) + str(t.get("azioni", [])) + str(t.get("nome", "")) + str(tenuta.get("indice", -1))
	if firma != _a_tiro_visto:
		_a_tiro_visto = firma
		_azioni_titolo.text = String(t.get("nome", ""))
		_azioni_titolo.visible = _azioni_titolo.text != ""
		for c in _azioni_righe.get_children():
			c.queue_free()
		for a in t.get("azioni", []):
			var testo := String(a["testo"])
			if a.get("in_due", false):
				testo += "  (in due)"
			var riga := Pezzi.riga_tasto(String(a["tasto"]), testo, bool(a["attiva"]), "" if a["attiva"] else String(a["no"]),
				float(a.get("durata", 0.0)) > 0.0 or a.get("in_due", false))
			_azioni_righe.add_child(riga)
	_barra.visible = not tenuta.is_empty()
	_barra_testo.visible = not tenuta.is_empty()
	if not tenuta.is_empty():
		_barra.value = float(tenuta["progresso"])
		_barra_testo.text = "Serve un compagno: tenete premuto insieme" if tenuta["aspetta"] else String(tenuta["testo"]) + "…"


## Il cartellino accanto al cursore: che cosa c'è sotto la punta (Gioco.interazioni.sotto_cursore()).
func _aggiorna_cursore() -> void:
	var ia: Node = Gioco.interazioni
	var s: Dictionary = ia.sotto_cursore() if ia and ia.has_method("sotto_cursore") else {}
	var vis := not s.is_empty() and not modale_aperto()
	_cursore.visible = vis
	if not vis:
		_cursore_visto = ""
		return
	var vicino := bool(s.get("a_portata", false))
	var firma := str(s.get("id", "")) + str(s.get("nome", "")) + str(s.get("azioni", [])) + str(vicino)
	if firma != _cursore_visto:
		_cursore_visto = firma
		_cursore.theme_type_variation = "CartellinoATiro" if vicino else "Cartellino"
		_cursore_nome.text = String(s.get("nome", ""))
		_cursore_nome.visible = _cursore_nome.text != ""
		for c in _cursore_righe.get_children():
			_cursore_righe.remove_child(c)
			c.queue_free()
		if vicino:
			for a in s.get("azioni", []):
				_cursore_righe.add_child(Pezzi.riga_tasto_piccola(String(a["tasto"]), String(a["testo"]), bool(a["attiva"]),
					"" if a["attiva"] else String(a["no"])))
		else:
			var testi := PackedStringArray()
			for a in s.get("azioni", []):
				testi.append(String(a["testo"]))
			if not testi.is_empty():
				var l := Pezzi.etichetta(" · ".join(testi), "CursoreNo")
				l.set_meta("testo", " · ".join(testi))
				_cursore_righe.add_child(l)
			var m := Pezzi.etichetta(String(s.get("motivo", "Avvicinati")), "CursoreLontano")
			m.set_meta("testo", m.text)
			_cursore_righe.add_child(m)
		_cursore.reset_size()
	# accanto alla punta, in basso a destra; dall'altra parte se non ci sta
	var punta: Vector2 = s.get("schermo", Vector2.ZERO)
	var misura := _cursore.get_combined_minimum_size()
	var schermo := _radice.size
	var p := punta + Vector2(20, 22)
	if p.x + misura.x > schermo.x - 6:
		p.x = punta.x - misura.x - 12
	if p.y + misura.y > schermo.y - 6:
		p.y = punta.y - misura.y - 10
	_cursore.position = p.clamp(Vector2(6, 6), (schermo - misura - Vector2(6, 6)).max(Vector2(6, 6)))


## Il punto dello schermo (coordinate del HUD, quelle degli eventi del mouse) sta sopra un pannello del HUD?
func copre(punto: Vector2) -> bool:
	for p: Control in [_alto, _inv, _azioni, _frase]:
		if p and p.is_visible_in_tree() and p.get_global_rect().has_point(punto):
			return true
	for m in _messaggi.get_children():
		if m is Control and (m as Control).get_global_rect().has_point(punto):
			return true
	return minimappa != null and minimappa.has_method("mostrata") and minimappa.mostrata() \
			and minimappa.riquadro().grow(8.0).has_point(punto)


# =====================================================================================================================
# Messaggi, testi, scelte
# =====================================================================================================================

func _su_evento(nome: StringName, arg: Dictionary) -> void:
	var a := String(arg.get("a", ""))
	if a != "" and a != Gioco.mio():
		return
	match nome:
		&"messaggio":
			mostra_messaggio(String(arg.get("testo", "")), String(arg.get("tipo", "info")), String(arg.get("chi", "")))
		&"testo":
			mostra_testo(String(arg.get("titolo", "")), String(arg.get("testo", "")))
		&"scelta":
			mostra_scelta(int(arg.get("n", -1)), String(arg.get("titolo", "")), arg.get("opzioni", []))
		&"lavagna":
			mostra_lavagna(arg.get("pannello", {}))


func mostra_messaggio(testo: String, tipo: String = "info", chi: String = "") -> void:
	if testo.is_empty():
		return
	if tipo == "frase":
		_frase_chi.text = chi if chi != "" else "Qualcuno"
		_frase_testo.text = testo
		_frase.visible = true
		_frase_scade = Time.get_ticks_msec() / 1000.0 + maxf(DURATA_MESSAGGIO, 2.5 + testo.length() * 0.06)
		return
	var m := Pezzi.messaggio(testo, tipo)
	m.set_meta("scade", Time.get_ticks_msec() / 1000.0 + DURATA_MESSAGGIO)
	_messaggi.add_child(m)
	while _messaggi.get_child_count() > MAX_MESSAGGI:
		var vecchio := _messaggi.get_child(0)
		_messaggi.remove_child(vecchio)
		vecchio.queue_free()


func avviso_locale(testo: String) -> void:
	# lo stesso avviso due volte di fila non si ripete
	var n := _messaggi.get_child_count()
	if n > 0 and String(_messaggi.get_child(n - 1).get_meta("testo", "")) == testo:
		_messaggi.get_child(n - 1).set_meta("scade", Time.get_ticks_msec() / 1000.0 + DURATA_MESSAGGIO)
		return
	mostra_messaggio(testo, "avviso")


func mostra_testo(titolo: String, testo: String) -> void:
	_chiudi_scelta(false)
	_lavagna.visible = false
	_lettura_titolo.text = titolo
	_lettura_titolo.visible = titolo != ""
	_lettura_testo.text = testo
	_lettura.visible = true
	_lettura.reset_size()
	_apri_modale()


## (aggiunta) La lavagna dei turni letta (src/gioco/lavagna.gd): un riquadro come quello di lettura.
func mostra_lavagna(pannello: Dictionary) -> void:
	_chiudi_scelta(false)
	_lettura.visible = false
	_lavagna.mostra(pannello)
	_apri_modale()


func mostra_scelta(n: int, titolo: String, opzioni: Array) -> void:
	_lettura.visible = false
	_lavagna.visible = false
	_scelta_n = n
	_scelta_opzioni = opzioni.duplicate()
	_scelta_indice = 0
	_scelta_titolo.text = titolo
	_ridisegna_scelta()
	_scelta.visible = true
	_scelta.reset_size()
	_apri_modale()


func _ridisegna_scelta() -> void:
	for c in _scelta_righe.get_children():
		c.queue_free()
	for i in _scelta_opzioni.size():
		_scelta_righe.add_child(Pezzi.opzione(i + 1, String(_scelta_opzioni[i]), i == _scelta_indice))


## Risponde alla scelta aperta (i = -1: lascia stare).
func rispondi(i: int) -> void:
	if _scelta_n < 0:
		return
	Rete.chiedi(&"int/risposta", {"n": _scelta_n, "i": i})
	_chiudi_scelta(true)


func _chiudi_scelta(segna: bool) -> void:
	_scelta.visible = false
	_scelta_n = -1
	if segna:
		_chiudi_modale()


func chiudi_riquadri() -> void:
	if _scelta_n >= 0:
		rispondi(-1)
	_lettura.visible = false
	_lavagna.visible = false
	_chiudi_modale()


func modale_aperto() -> bool:
	return _lettura.visible or _scelta.visible or _lavagna.visible or _chiuso_al_fotogramma == Engine.get_process_frames()


## Che cosa mostra adesso: per le prove e per chi scrive la via. { lettura: {titolo, testo}, scelta: {n, titolo,
## opzioni}, frase: {chi, testo}, azioni: {nome, righe: [testi]}, messaggi: [testi], lavagna: {ora, testo},
## cursore: {nome, righe: [testi], a_tiro: bool, posizione: Vector2} (il cartellino accanto al cursore) }
func contenuto() -> Dictionary:
	var righe := []
	for r in _azioni_righe.get_children():
		righe.append(String(r.get_meta("testo", "")))
	var mess := []
	for m in _messaggi.get_children():
		mess.append(String(m.get_meta("testo", "")))
	return {
		"lettura": {"titolo": _lettura_titolo.text, "testo": _lettura_testo.text} if _lettura.visible else {},
		"scelta": {"n": _scelta_n, "titolo": _scelta_titolo.text, "opzioni": _scelta_opzioni} if _scelta.visible else {},
		"frase": {"chi": _frase_chi.text, "testo": _frase_testo.text} if _frase.visible else {},
		"azioni": {"nome": _azioni_titolo.text, "righe": righe} if _azioni.visible else {},
		"messaggi": mess,
		"lavagna": _lavagna.contenuto() if _lavagna.visible else {},
		"cursore": _contenuto_cursore(),
	}


func _contenuto_cursore() -> Dictionary:
	if not _cursore.visible:
		return {}
	var righe := []
	for r in _cursore_righe.get_children():
		righe.append(String(r.get_meta("testo", "")))
	return {"nome": _cursore_nome.text, "righe": righe, "a_tiro": _cursore.theme_type_variation == "CartellinoATiro",
		"posizione": _cursore.position}


func _apri_modale() -> void:
	_velo.visible = true
	_aperto_al_fotogramma = Engine.get_process_frames()
	var g := Gioco.giocatore(Gioco.mio())
	if g and g.comandi_attivi:
		_comandi_prima = true
		g.comandi_attivi = false


func _chiudi_modale() -> void:
	if _lettura.visible or _scelta.visible or _lavagna.visible:
		return
	_velo.visible = false
	_chiuso_al_fotogramma = Engine.get_process_frames()
	var g := Gioco.giocatore(Gioco.mio())
	if g and _comandi_prima:
		g.comandi_attivi = true


func _tasti_riquadri() -> void:
	if _aperto_al_fotogramma == Engine.get_process_frames():
		return       # il tasto che l'ha aperto non lo chiude
	if _lettura.visible or _lavagna.visible:
		if Input.is_action_just_pressed("interagisci") or Input.is_action_just_pressed("azione_alternativa"):
			_lettura.visible = false
			_lavagna.visible = false
			_chiudi_modale()
	elif _scelta.visible:
		if Input.is_action_just_pressed("muovi_indietro"):
			_scelta_indice = (_scelta_indice + 1) % maxi(_scelta_opzioni.size(), 1)
			_ridisegna_scelta()
		elif Input.is_action_just_pressed("muovi_avanti"):
			_scelta_indice = (_scelta_indice - 1 + _scelta_opzioni.size()) % maxi(_scelta_opzioni.size(), 1)
			_ridisegna_scelta()
		elif Input.is_action_just_pressed("interagisci"):
			rispondi(_scelta_indice)


func _input(ev: InputEvent) -> void:
	if not (_lettura.visible or _scelta.visible or _lavagna.visible):
		return
	if ev.is_action_pressed("pausa"):
		chiudi_riquadri()
		get_viewport().set_input_as_handled()
	elif _scelta.visible and ev is InputEventKey and ev.pressed and not ev.echo:
		var k := (ev as InputEventKey).physical_keycode
		if k >= KEY_1 and k <= KEY_9 and k - KEY_1 < _scelta_opzioni.size():
			rispondi(k - KEY_1)
			get_viewport().set_input_as_handled()
