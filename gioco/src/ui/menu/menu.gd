extends Control
## Menu iniziale e sala d'attesa (scene/principale.tscn). Tre schermate:
## - inizio: nome del giocatore (ricordato in user://impostazioni.cfg), «Ospita una partita», «Entra in una partita»,
##   «Opzioni» (il pannello di pannello_opzioni.gd, sopra a tutto);
## - collegamento: mentre si cerca di entrare, con «Annulla»;
## - sala d'attesa: giocatori, scelta del personaggio, codice partita ed esito di UPnP per chi ospita, «Inizia».
## Tutto si usa con il solo mouse. Disegnato per 1600×900; con lo stretch canvas_items del progetto si legge uguale a
## 1280×720. Se il gioco è un server dedicato (`-- --server`), mostra la sala vista dal server.

const Tema := preload("res://src/ui/menu/tema_menu.gd")
const PannelloOpzioni := preload("res://src/ui/menu/pannello_opzioni.gd")
const CodicePartita := preload("res://src/rete/codice_partita.gd")
const FILE_IMPOSTAZIONI := "user://impostazioni.cfg"
const LARGHEZZA_INIZIO := 1160.0
const LARGHEZZA_SALA := 1460.0

var _inizio: Control
var _collegamento: Control
var _sala: Control

var _campo_nome: LineEdit
var _campo_indirizzo: LineEdit
var _campo_porta: SpinBox
var _messaggio: Label
var _testo_collegamento: Label

var _titolo_sala: Label
var _sottotitolo_sala: Label
var _conteggio: Label
var _lista_giocatori: VBoxContainer
var _schede: Dictionary = {}           # "A".."D" → { pannello, chi, bottone }
var _spiegazione_personaggi: Label
var _riquadro_amici: PanelContainer
var _titolo_codice: Label
var _codice: Label
var _bottone_copia: Button
var _indirizzo_codice: Label
var _pallino_upnp: Label
var _testo_upnp: Label
var _altri_indirizzi: VBoxContainer
var _avviso_sala: Label
var _bottone_inizia: Button
var _bottone_esci_sala: Button
var _conferma_chiusura := false
var _velo_opzioni: Control


func _ready() -> void:
	theme = Tema.crea()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Tema.SFONDO
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	_inizio = _crea_inizio()
	_collegamento = _crea_collegamento()
	_sala = _crea_sala()
	_velo_opzioni = _crea_opzioni()
	_carica_impostazioni()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	Rete.entrato.connect(_mostra_sala)
	Rete.connessione_fallita.connect(_su_fallimento)
	Rete.sessione_finita.connect(_su_fallimento)
	Rete.sala_cambiata.connect(_aggiorna_sala)
	Rete.upnp_cambiato.connect(_aggiorna_sala)

	if Rete.in_sessione():
		_mostra_sala()
	elif Rete.in_collegamento():
		_mostra_collegamento()
	else:
		_mostra_inizio()
	if not Rete.messaggio_menu.is_empty():
		_mostra_messaggio(Rete.messaggio_menu, true)
		Rete.messaggio_menu = ""


# --- schermate ------------------------------------------------------------------------------------------------------

func _mostra_inizio() -> void:
	_inizio.visible = true
	_collegamento.visible = false
	_sala.visible = false
	_conferma_chiusura = false
	if _campo_nome.text.is_empty():
		_campo_nome.grab_focus.call_deferred()


func _mostra_collegamento() -> void:
	_inizio.visible = false
	_collegamento.visible = true
	_sala.visible = false
	_testo_collegamento.text = "Cerco la partita %s…" % Rete.destinazione()


func _mostra_sala() -> void:
	_inizio.visible = false
	_collegamento.visible = false
	_sala.visible = true
	_conferma_chiusura = false
	_aggiorna_sala()


func _mostra_messaggio(testo: String, errore: bool) -> void:
	_messaggio.text = testo
	_messaggio.add_theme_color_override("font_color", Tema.ROSSO if errore else Tema.TENUE)
	_messaggio.visible = not testo.is_empty()


func _su_fallimento(motivo: String) -> void:
	_mostra_inizio()
	_mostra_messaggio(motivo, true)


# --- azioni ---------------------------------------------------------------------------------------------------------

func _su_ospita() -> void:
	if not _nome_pronto():
		return
	_salva_impostazioni()
	_mostra_messaggio("", false)
	if Rete.ospita(_campo_nome.text, int(_campo_porta.value)) == OK:
		_mostra_sala()


func _su_entra() -> void:
	if not _nome_pronto():
		return
	if _campo_indirizzo.text.strip_edges().is_empty():
		_mostra_messaggio("Scrivi il codice della partita (o l'indirizzo di chi ospita) nel riquadro «Entra in una partita».", true)
		_campo_indirizzo.grab_focus()
		return
	_salva_impostazioni()
	_mostra_messaggio("", false)
	Rete.entra(_campo_indirizzo.text, _campo_nome.text, int(_campo_porta.value))
	if Rete.in_collegamento():
		_mostra_collegamento()


func _su_annulla_collegamento() -> void:
	Rete.esci()
	_mostra_inizio()


func _nome_pronto() -> bool:
	if _campo_nome.text.strip_edges().is_empty():
		_mostra_messaggio("Scrivi prima il tuo nome: è quello che vedranno gli altri.", true)
		_campo_nome.grab_focus()
		return false
	return true


func _su_esci_dalla_sala() -> void:
	if Rete.sono_server() and Rete.giocatori.size() > 1 and not _conferma_chiusura:
		_conferma_chiusura = true
		_bottone_esci_sala.text = "Sicuro? Premi ancora per chiudere per tutti"
		return
	Rete.esci()
	_mostra_inizio()
	_mostra_messaggio("", false)


func _su_inizia() -> void:
	if Rete.partita_in_corso:
		Rete.raggiungi_partita()
	else:
		Rete.inizia_partita()


func _su_copia() -> void:
	DisplayServer.clipboard_set(_codice.text)
	_bottone_copia.text = "Copiato!"
	get_tree().create_timer(2.0).timeout.connect(func() -> void:
		if is_instance_valid(_bottone_copia):
			_bottone_copia.text = "Copia il codice")


func _su_scegli(personaggio: String) -> void:
	if Rete.mio_personaggio() == personaggio:
		Rete.chiedi_personaggio("")
	else:
		Rete.chiedi_personaggio(personaggio)


# --- sala: aggiornamento ------------------------------------------------------------------------------------------

func _aggiorna_sala() -> void:
	if not is_instance_valid(_sala) or not _sala.visible:
		return
	if not Rete.in_sessione():
		return
	var io := Rete.mio_id()
	var server := Rete.sono_server()
	var dedicato := Rete.dedicato()

	# intestazione
	if Rete.modo == Rete.Modo.DEDICATO:
		_titolo_sala.text = "Server dedicato"
		_sottotitolo_sala.text = "Porta UDP %d · versione %s" % [Rete.porta_attiva, Rete.versione()]
	else:
		_titolo_sala.text = "Sala d'attesa"
		if server:
			_sottotitolo_sala.text = "Ospiti tu la partita."
		elif dedicato:
			_sottotitolo_sala.text = "Partita su un server dedicato (%s)." % Rete.destinazione()
		else:
			_sottotitolo_sala.text = "Partita ospitata da %s." % Rete.nome_di(1)
	if Rete.partita_in_corso:
		_sottotitolo_sala.text += "  La partita è già cominciata."
	_conteggio.text = "%d giocatori su %d" % [Rete.giocatori.size(), Rete.MAX_GIOCATORI]

	# giocatori
	for figlio in _lista_giocatori.get_children():
		figlio.queue_free()
	var ids: Array = Rete.giocatori.keys()
	ids.sort()
	for id in ids:
		_lista_giocatori.add_child(_riga_giocatore(id, id == io))
	for i in Rete.MAX_GIOCATORI - ids.size():
		var vuoto := _etichetta("posto libero", "Tenue")
		vuoto.custom_minimum_size.y = 44
		_lista_giocatori.add_child(vuoto)

	# personaggi
	for p in Rete.PERSONAGGI:
		var s: Dictionary = _schede[p]
		var chi := Rete.peer_di(p)
		var mio := chi != 0 and chi == io
		(s.pannello as PanelContainer).theme_type_variation = "SchedaMia" if mio else "Scheda"
		var etichetta_chi: Label = s.chi
		var bottone: Button = s.bottone
		if chi == 0:
			etichetta_chi.text = "Libero"
			etichetta_chi.add_theme_color_override("font_color", Tema.VERDE)
			bottone.text = "Scegli"
			bottone.disabled = Rete.modo == Rete.Modo.DEDICATO
		elif mio:
			etichetta_chi.text = "Tu"
			etichetta_chi.add_theme_color_override("font_color", Tema.ACCENTO)
			bottone.text = "Lascia"
			bottone.disabled = false
		else:
			etichetta_chi.text = Rete.nome_di(chi)
			etichetta_chi.add_theme_color_override("font_color", Tema.TESTO)
			bottone.text = "Preso"
			bottone.disabled = true
	if Rete.modo == Rete.Modo.DEDICATO:
		_spiegazione_personaggi.text = "I giocatori scelgono il personaggio dal loro computer."
	elif Rete.mio_personaggio().is_empty():
		_spiegazione_personaggi.text = "Scegline uno libero. A e B lavorano in lavanderia, C in officina, D alle pulizie: sono i lavori della via di fuga."
	else:
		_spiegazione_personaggi.text = "Sei %s (%s). Puoi cambiarlo finché è libero; chi non sceglie ne riceve uno all'inizio." % [
			Rete.mio_personaggio(), Rete.LAVORI[Rete.mio_personaggio()].to_lower()]

	# come far entrare gli amici (solo per chi ha il server)
	_riquadro_amici.visible = server
	if server:
		_aggiorna_amici()

	# avviso e bottoni in fondo
	_bottone_inizia.visible = false
	_bottone_inizia.disabled = false
	var capo_nome := Rete.nome_di(Rete.capo)
	if Rete.modo == Rete.Modo.DEDICATO:
		if Rete.partita_in_corso:
			_avviso_sala.text = "La partita è in corso. Chi entra adesso sceglie un personaggio libero."
		elif Rete.giocatori.is_empty():
			_avviso_sala.text = "Aspetto i giocatori. Il primo che entra potrà far iniziare la partita."
		else:
			_avviso_sala.text = "Fa iniziare la partita %s, il primo entrato." % capo_nome
		_bottone_esci_sala.text = "Chiudi il server"
	elif Rete.partita_in_corso and not server:
		_avviso_sala.text = "Scegli un personaggio libero e raggiungi gli altri."
		_bottone_inizia.text = "Entra nella partita"
		_bottone_inizia.visible = true
		_bottone_esci_sala.text = "Esci dalla sala"
	elif Rete.posso_iniziare():
		_avviso_sala.text = "Quando ci siete tutti, premi «Inizia la partita». Si gioca anche in 2 o 3, o da soli: i personaggi liberi restano fermi."
		_bottone_inizia.text = "Inizia la partita"
		_bottone_inizia.visible = true
		_bottone_esci_sala.text = "Chiudi la partita" if server else "Esci dalla sala"
	else:
		_avviso_sala.text = "Aspettiamo che %s faccia iniziare la partita…" % (capo_nome if not capo_nome.is_empty() else "chi ospita")
		_bottone_esci_sala.text = "Esci dalla sala"
	if _conferma_chiusura:
		_bottone_esci_sala.text = "Sicuro? Premi ancora per chiudere per tutti"


func _aggiorna_amici() -> void:
	var voci := Rete.indirizzi_partita()
	var principale: Dictionary = {}
	var fase_tramite := String(Rete.tramite.get("fase", "spento"))
	var solo_in_casa := false
	for v in voci:
		if v.tipo == "tramite" or v.tipo == "internet":
			principale = v
			break
	if principale.is_empty() and not voci.is_empty():
		principale = voci[0]
	if fase_tramite == "in_corso":
		_titolo_codice.text = "Preparo il codice per gli amici…"
		_codice.text = "…"
		_indirizzo_codice.text = ""
		_bottone_copia.disabled = true
	elif principale.is_empty():
		_titolo_codice.text = "Codice partita"
		_codice.text = "—"
		_indirizzo_codice.text = "Non trovo un indirizzo di rete di questo computer."
		_bottone_copia.disabled = true
	else:
		match principale.tipo:
			"tramite", "internet":
				_titolo_codice.text = "Codice partita da dettare agli amici"
			"lan":
				solo_in_casa = true
				_titolo_codice.text = "Questo codice vale SOLO dentro casa tua"
			"ipv6":
				_titolo_codice.text = "Codice partita (IPv6)"
			_:
				_titolo_codice.text = "Codice partita (%s)" % principale.titolo
		_codice.text = principale.codice
		_indirizzo_codice.text = "" if String(principale.testo).is_empty() else "oppure l'indirizzo %s" % principale.testo
		_bottone_copia.disabled = false
	if solo_in_casa:
		_titolo_codice.add_theme_color_override("font_color", Tema.ROSSO)
	else:
		_titolo_codice.remove_theme_color_override("font_color")

	var fase := String(Rete.upnp.get("fase", "spento"))
	var colori := {"in_corso": Tema.GIALLO, "aperta": Tema.VERDE, "nat_doppio": Tema.ROSSO, "fallita": Tema.ROSSO, "spento": Tema.TENUE}
	_pallino_upnp.add_theme_color_override("font_color", colori.get(fase, Tema.TENUE))
	_testo_upnp.text = String(Rete.upnp.get("messaggio", ""))
	if ["in_corso", "aperto", "interrotto"].has(fase_tramite):
		var colori_tramite := {"in_corso": Tema.GIALLO, "aperto": Tema.VERDE, "interrotto": Tema.GIALLO}
		_pallino_upnp.add_theme_color_override("font_color", colori_tramite[fase_tramite])
		_testo_upnp.text = String(Rete.tramite.messaggio)
	elif fase_tramite == "fallito":
		_testo_upnp.text = "%s\n%s" % [Rete.tramite.messaggio, _testo_upnp.text]

	for figlio in _altri_indirizzi.get_children():
		figlio.queue_free()
	for v in voci:
		# il codice del tramite vale per tutti, anche in casa: gli altri farebbero solo confusione
		if v == principale or principale.tipo == "tramite" or fase_tramite == "in_corso":
			continue
		var riga := _etichetta("%s: codice %s  ·  %s" % [v.titolo, v.codice, v.testo], "Piccolo", true)
		_altri_indirizzi.add_child(riga)
	if fase == "in_corso" or fase_tramite == "in_corso":
		pass
	elif not ["tramite", "internet"].has(principale.get("tipo", "")):
		var nota := _etichetta("Non mandare questo codice a chi sta in un'altra casa: non funzionerebbe. Per loro serve la porta aperta sul router (vedi sopra) o una rete privata come Radmin VPN.", "Piccolo", true)
		_altri_indirizzi.add_child(nota)


func _riga_giocatore(id: int, sono_io: bool) -> Control:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 12)
	riga.custom_minimum_size.y = 44
	var pallino := _etichetta("●", "")
	pallino.add_theme_color_override("font_color", Tema.ACCENTO if sono_io else Tema.VERDE)
	riga.add_child(pallino)
	var nome := _etichetta(Rete.nome_di(id) + ("  (tu)" if sono_io else ""), "")
	nome.clip_text = true
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(nome)
	var etichette := PackedStringArray()
	if id == 1 and not Rete.dedicato():
		etichette.append("ospita")
	elif id == Rete.capo and Rete.dedicato():
		etichette.append("capo")
	var p := Rete.giocatore_di(id)
	etichette.append(p if not p.is_empty() else "—")
	riga.add_child(_etichetta("  ".join(etichette), "Tenue"))
	return riga


# --- costruzione ----------------------------------------------------------------------------------------------------

func _crea_inizio() -> Control:
	var colonna := _schermata(LARGHEZZA_INIZIO)
	colonna.add_theme_constant_override("separation", 26)

	var testa := VBoxContainer.new()
	testa.add_theme_constant_override("separation", 2)
	testa.add_child(_etichetta("EVASIONE", "Titolo"))
	testa.add_child(_etichetta("Un'evasione dal carcere da giocare in quattro, anche via internet.", "Tenue"))
	colonna.add_child(testa)

	var riga_nome := HBoxContainer.new()
	riga_nome.add_theme_constant_override("separation", 16)
	var etichetta_nome := _etichetta("Il tuo nome", "")
	riga_nome.add_child(etichetta_nome)
	_campo_nome = LineEdit.new()
	_campo_nome.placeholder_text = "Come ti chiamano gli amici"
	_campo_nome.max_length = 20
	_campo_nome.custom_minimum_size.x = 420
	riga_nome.add_child(_campo_nome)
	colonna.add_child(riga_nome)

	var due := HBoxContainer.new()
	due.add_theme_constant_override("separation", 28)
	colonna.add_child(due)

	var ospita := _pannello(due)
	ospita.add_child(_etichetta("Ospita una partita", "Intestazione"))
	ospita.add_child(_etichetta("La partita si crea sul tuo computer. Gli amici entrano, da casa loro, con il codice che vedrai nella sala d'attesa.", "Tenue", true))
	var riga_porta := HBoxContainer.new()
	riga_porta.add_theme_constant_override("separation", 12)
	riga_porta.add_child(_etichetta("Porta UDP", "Tenue"))
	_campo_porta = SpinBox.new()
	_campo_porta.min_value = 1024
	_campo_porta.max_value = 65535
	_campo_porta.value = Rete.PORTA
	_campo_porta.custom_minimum_size.x = 170
	_campo_porta.tooltip_text = "Cambiala solo se la %d è già usata. Chi entra con il codice non deve sapere niente." % Rete.PORTA
	riga_porta.add_child(_campo_porta)
	ospita.add_child(riga_porta)
	ospita.add_child(_riempitivo())
	ospita.add_child(_bottone("Ospita una partita", _su_ospita, true))

	var entra := _pannello(due)
	entra.add_child(_etichetta("Entra in una partita", "Intestazione"))
	entra.add_child(_etichetta("Scrivi il codice che ti ha dato chi ospita, oppure il suo indirizzo (per esempio 192.168.1.20, oppure nome:porta).", "Tenue", true))
	_campo_indirizzo = LineEdit.new()
	_campo_indirizzo.placeholder_text = "Codice partita o indirizzo"
	_campo_indirizzo.text_submitted.connect(func(_t: String) -> void: _su_entra())
	entra.add_child(_campo_indirizzo)
	entra.add_child(_riempitivo())
	entra.add_child(_bottone("Entra", _su_entra, true))

	_messaggio = _etichetta("", "", true)
	_messaggio.visible = false
	colonna.add_child(_messaggio)
	colonna.add_child(_riempitivo())

	var fondo := HBoxContainer.new()
	fondo.add_theme_constant_override("separation", 14)
	fondo.add_child(_bottone("Esci dal gioco", func() -> void: get_tree().quit(), false))
	var opzioni := _bottone("Opzioni", mostra_opzioni, false)
	opzioni.name = "BottoneOpzioni"
	fondo.add_child(opzioni)
	fondo.add_child(_riempitivo(true))
	fondo.add_child(_etichetta("versione %s" % Rete.versione(), "Piccolo"))
	colonna.add_child(fondo)
	return colonna.get_meta("radice")


func _crea_collegamento() -> Control:
	var colonna := _schermata(780)
	colonna.add_child(_riempitivo())
	var pannello := PanelContainer.new()
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 18)
	pannello.add_child(dentro)
	dentro.add_child(_etichetta("Mi collego…", "Intestazione"))
	_testo_collegamento = _etichetta("", "Tenue", true)
	dentro.add_child(_testo_collegamento)
	dentro.add_child(_etichetta("Se non succede niente entro una decina di secondi, ti dirò che cosa controllare.", "Piccolo", true))
	var riga := HBoxContainer.new()
	riga.add_child(_riempitivo(true))
	riga.add_child(_bottone("Annulla", _su_annulla_collegamento, false))
	dentro.add_child(riga)
	colonna.add_child(pannello)
	colonna.add_child(_riempitivo())
	return colonna.get_meta("radice")


func _crea_sala() -> Control:
	var colonna := _schermata(LARGHEZZA_SALA)
	colonna.add_theme_constant_override("separation", 14)

	var testa := HBoxContainer.new()
	var titoli := VBoxContainer.new()
	titoli.add_theme_constant_override("separation", 0)
	_titolo_sala = _etichetta("Sala d'attesa", "Intestazione")
	_titolo_sala.add_theme_font_size_override("font_size", 38)
	titoli.add_child(_titolo_sala)
	_sottotitolo_sala = _etichetta("", "Tenue")
	titoli.add_child(_sottotitolo_sala)
	testa.add_child(titoli)
	testa.add_child(_riempitivo(true))
	_conteggio = _etichetta("", "Tenue")
	_conteggio.size_flags_vertical = Control.SIZE_SHRINK_END
	testa.add_child(_conteggio)
	colonna.add_child(testa)

	var mezzo := HBoxContainer.new()
	mezzo.add_theme_constant_override("separation", 24)
	colonna.add_child(mezzo)
	var giocatori := _pannello(mezzo)
	(giocatori.get_parent() as Control).custom_minimum_size.x = 420
	(giocatori.get_parent() as Control).size_flags_horizontal = Control.SIZE_FILL
	giocatori.add_child(_etichetta("Giocatori", "Intestazione"))
	_lista_giocatori = VBoxContainer.new()
	_lista_giocatori.add_theme_constant_override("separation", 4)
	giocatori.add_child(_lista_giocatori)

	var personaggi := _pannello(mezzo)
	personaggi.add_child(_etichetta("Il tuo personaggio", "Intestazione"))
	_spiegazione_personaggi = _etichetta("", "Tenue", true)
	personaggi.add_child(_spiegazione_personaggi)
	var schede := HBoxContainer.new()
	schede.add_theme_constant_override("separation", 14)
	personaggi.add_child(schede)
	for p in Rete.PERSONAGGI:
		schede.add_child(_crea_scheda(p))

	_riquadro_amici = PanelContainer.new()
	_riquadro_amici.theme_type_variation = "Riquadro"
	var amici := HBoxContainer.new()
	amici.add_theme_constant_override("separation", 36)
	_riquadro_amici.add_child(amici)
	var sinistra := VBoxContainer.new()
	sinistra.custom_minimum_size.x = 470
	sinistra.add_theme_constant_override("separation", 6)
	_titolo_codice = _etichetta("Codice partita", "Tenue")
	sinistra.add_child(_titolo_codice)
	_codice = _etichetta("—", "Codice")
	sinistra.add_child(_codice)
	var riga_copia := HBoxContainer.new()
	riga_copia.add_theme_constant_override("separation", 14)
	_bottone_copia = _bottone("Copia il codice", _su_copia, false)
	riga_copia.add_child(_bottone_copia)
	_indirizzo_codice = _etichetta("", "Piccolo")
	_indirizzo_codice.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga_copia.add_child(_indirizzo_codice)
	sinistra.add_child(riga_copia)
	amici.add_child(sinistra)
	var destra := VBoxContainer.new()
	destra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	destra.add_theme_constant_override("separation", 8)
	var riga_upnp := HBoxContainer.new()
	riga_upnp.add_theme_constant_override("separation", 10)
	_pallino_upnp = _etichetta("●", "")
	_pallino_upnp.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	riga_upnp.add_child(_pallino_upnp)
	_testo_upnp = _etichetta("", "", true)
	_testo_upnp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_testo_upnp.add_theme_font_size_override("font_size", 20)
	riga_upnp.add_child(_testo_upnp)
	destra.add_child(riga_upnp)
	_altri_indirizzi = VBoxContainer.new()
	_altri_indirizzi.add_theme_constant_override("separation", 4)
	destra.add_child(_altri_indirizzi)
	amici.add_child(destra)
	colonna.add_child(_riquadro_amici)

	_avviso_sala = _etichetta("", "Tenue", true)
	colonna.add_child(_avviso_sala)
	colonna.add_child(_riempitivo())

	var fondo := HBoxContainer.new()
	_bottone_esci_sala = _bottone("Esci dalla sala", _su_esci_dalla_sala, false)
	fondo.add_child(_bottone_esci_sala)
	fondo.add_child(_riempitivo(true))
	_bottone_inizia = _bottone("Inizia la partita", _su_inizia, true)
	_bottone_inizia.custom_minimum_size.x = 300
	fondo.add_child(_bottone_inizia)
	colonna.add_child(fondo)
	return colonna.get_meta("radice")


func _crea_scheda(p: String) -> Control:
	var pannello := PanelContainer.new()
	pannello.theme_type_variation = "Scheda"
	pannello.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pannello.custom_minimum_size.y = 0
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 4)
	dentro.alignment = BoxContainer.ALIGNMENT_CENTER
	pannello.add_child(dentro)
	var lettera := _etichetta(p, "Lettera")
	lettera.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dentro.add_child(lettera)
	var lavoro := _etichetta(Rete.LAVORI[p], "Tenue")
	lavoro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dentro.add_child(lavoro)
	var chi := _etichetta("Libero", "")
	chi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chi.clip_text = true
	chi.custom_minimum_size.y = 40
	dentro.add_child(chi)
	var bottone := _bottone("Scegli", _su_scegli.bind(p), false)
	bottone.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottone.custom_minimum_size.x = 150
	dentro.add_child(bottone)
	_schede[p] = {"pannello": pannello, "chi": chi, "bottone": bottone}
	return pannello


## Una schermata a tutto schermo con una colonna centrata larga `larghezza`. Restituisce la colonna; la radice da
## mostrare e nascondere è nel meta "radice".
func _schermata(larghezza: float) -> VBoxContainer:
	var margini := MarginContainer.new()
	margini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margini.add_theme_constant_override("margin_top", 40)
	margini.add_theme_constant_override("margin_bottom", 30)
	margini.add_theme_constant_override("margin_left", 32)
	margini.add_theme_constant_override("margin_right", 32)
	add_child(margini)
	var centro := HBoxContainer.new()
	centro.alignment = BoxContainer.ALIGNMENT_CENTER
	margini.add_child(centro)
	var colonna := VBoxContainer.new()
	colonna.custom_minimum_size.x = larghezza
	centro.add_child(colonna)
	colonna.set_meta("radice", margini)
	margini.visible = false
	return colonna


## Un pannello che si allarga nella riga `dove`; restituisce la colonna interna dove mettere le cose.
func _pannello(dove: Container) -> VBoxContainer:
	var pannello := PanelContainer.new()
	pannello.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dove.add_child(pannello)
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 14)
	pannello.add_child(dentro)
	return dentro


func _etichetta(testo: String, variante: String, a_capo: bool = false) -> Label:
	var l := Label.new()
	l.text = testo
	if not variante.is_empty():
		l.theme_type_variation = variante
	if a_capo:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _bottone(testo: String, azione: Callable, principale: bool) -> Button:
	var b := Button.new()
	b.text = testo
	if principale:
		b.theme_type_variation = "BottonePrincipale"
	b.pressed.connect(azione)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


func _riempitivo(orizzontale: bool = false) -> Control:
	var c := Control.new()
	if orizzontale:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


# --- opzioni -------------------------------------------------------------------------------------------------------

## Mostra il pannello delle opzioni sopra il menu.
func mostra_opzioni() -> void:
	_velo_opzioni.visible = true
	(_velo_opzioni.get_meta("pannello") as Control).call("aggiorna")


func _crea_opzioni() -> Control:
	var velo := Control.new()
	velo.name = "VeloOpzioni"
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color(Tema.SFONDO, 0.86)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.add_child(centro)
	var pannello := PannelloOpzioni.new()
	pannello.name = "PannelloOpzioni"
	pannello.chiuso.connect(func() -> void: velo.visible = false)
	centro.add_child(pannello)
	velo.set_meta("pannello", pannello)
	velo.visible = false
	add_child(velo)
	return velo


# --- impostazioni ---------------------------------------------------------------------------------------------------

func _carica_impostazioni() -> void:
	var c := ConfigFile.new()
	if c.load(FILE_IMPOSTAZIONI) != OK:
		return
	_campo_nome.text = String(c.get_value("giocatore", "nome", ""))
	_campo_indirizzo.text = String(c.get_value("giocatore", "ultimo_indirizzo", ""))
	_campo_porta.value = int(c.get_value("giocatore", "porta", Rete.PORTA))


func _salva_impostazioni() -> void:
	var c := ConfigFile.new()
	c.load(FILE_IMPOSTAZIONI)
	c.set_value("giocatore", "nome", _campo_nome.text.strip_edges())
	c.set_value("giocatore", "ultimo_indirizzo", _campo_indirizzo.text.strip_edges())
	c.set_value("giocatore", "porta", int(_campo_porta.value))
	c.save(FILE_IMPOSTAZIONI)
