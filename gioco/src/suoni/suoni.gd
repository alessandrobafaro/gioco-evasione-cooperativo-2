extends Node
## Suoni (autoload) — il motore dei suoni: i dati (res://dati/suoni.json), i bus, le voci, l'ascoltatore, il registro.
## Che cosa suona e quando lo decide il sistema della partita (src/suoni/suoni_partita.gd, Gioco.suoni) e, per i
## pulsanti, questo nodo stesso. Vedi ARCHITETTURA.md, «I suoni».
##
## SUONARE
##   suona(evento, dove := null, opz := {}) -> bool     un suono una volta. dove: Vector3 (suono del mondo, 3D,
##        attenuato con la distanza) oppure null (interfaccia, 2D). opz: volume (dB in più), intonazione (moltiplica),
##        distanza (moltiplica la distanza dell'evento), piano (il piano della sorgente, per l'occlusione), sempre (2D
##        anche se l'evento è 3D). true se una voce lo sta suonando.
##   avvia_ciclo(chiave, evento, dove := null, opz := {})   un suono che si ripete (macchine, allarme, acqua) finché
##        non si chiama ferma_ciclo(chiave). Se la chiave c'è già lo sposta soltanto.
##   ferma_ciclo(chiave, sfuma := 0.25)     ferma_cicli(prefisso)     cicli() -> Array delle chiavi attive
##   voce(voce, tono, dove, opz)            un borbottio (voci/prove/<voce>/<tono>.ogg), evento «voce_<voce>_<tono>»
##
## DOVE SI ASCOLTA (ascolta / smetti_di_ascoltare, le chiama Gioco.suoni a ogni fotogramma)
##   L'ascoltatore (AudioListener3D) sta alla testa del personaggio controllato, girato come la telecamera. In terza
##   persona la telecamera sta 3–4 m dietro e un po' sopra: con l'ascoltatore lì i passi del proprio personaggio e le
##   porte che si aprono davanti suonerebbero lontani e tutto ciò che è dietro di lui troppo vicino. Alla testa, le
##   distanze sono quelle del personaggio (quello che lui sente, anche per l'occlusione: il suo piano, la sua stanza);
##   girato come la telecamera, destra e sinistra sono quelle dello schermo. Senza partita (menu) non c'è ascoltatore:
##   suonano solo i suoni 2D.
##
## LE VOCI
##   Al massimo VOCI_3D suoni del mondo e VOCI_2D dell'interfaccia insieme (i cicli a parte, CICLI_MASSIMI). Ogni evento
##   ha una priorità (0–10) e un limite (quante volte insieme, contando il suo «gruppo»: tutti i passi sono un gruppo):
##   oltre il limite il nuovo prende la voce più vecchia del gruppo; senza voci libere prende quella di priorità più
##   bassa (a parità, la più lontana), se non è più importante di lui; se no non suona. I suoni del mondo più lontani
##   della loro «distanza» non prendono nemmeno una voce.
##
## OCCLUSIONE (economica: niente raggi)
##   La sorgente su un altro piano rispetto all'ascoltatore: OCCLUSIONE_PIANO (dB in meno e taglio degli acuti); su
##   questo piano ma in un'altra stanza (Mondo.stanza): OCCLUSIONE_STANZA. Le stanze aperte fra loro (corridoi, cortile)
##   contano come stanze diverse: è un'approssimazione voluta, i muri sono quasi ovunque.
##
## QUANDO NON SUONA
##   Su un server dedicato o senza finestra (--headless: il driver audio è «Dummy») non si crea nessun nodo audio:
##   attivo() è false. Le richieste però si contano lo stesso (registro, conteggi): le prove le leggono. Le prove che
##   vogliono anche le voci mettono forza_attivo = true.
##
## BUS: Master → Effetti, Voci, Interfaccia, Ambiente (creati qui se mancano). I volumi vengono dalle opzioni
## (Stile.opzioni(): volume_generale, volume_effetti, volume_voci, volume_interfaccia, volume_ambiente, 0–1) e con
## muto_senza_fuoco il gioco tace quando la finestra perde il fuoco.
##
## PULSANTI: ogni BaseButton che entra nell'albero suona «ui_sopra» quando il mouse ci passa sopra e «ui_clic» quando
## lo si preme, se non ha il meta «senza_suono». SALA: un altro giocatore che entra o esce, «ui_entra» / «ui_esce».

const DATI := "res://dati/suoni.json"
const BUS: Array[String] = ["Effetti", "Voci", "Interfaccia", "Ambiente"]
## opzione → bus
const VOLUMI := {"volume_generale": "Master", "volume_effetti": "Effetti", "volume_voci": "Voci",
	"volume_interfaccia": "Interfaccia", "volume_ambiente": "Ambiente"}
const VOCI_3D := 24
const VOCI_2D := 8
const CICLI_MASSIMI := 16
const REGISTRO_MASSIMO := 500
const OCCLUSIONE_STANZA := [-5.0, 3000.0]    # dB, taglio degli acuti (Hz)
const OCCLUSIONE_PIANO := [-14.0, 900.0]
const SENZA_TAGLIO := 20500.0
const MUTO_DB := -60.0

var dati: Dictionary = {}
var eventi: Dictionary = {}          # nome → evento risolto (file espansi, valori predefiniti)
var forza_attivo := false
## Ogni richiesta accettata: { evento, file, dove (Vector3 o null), t (ms), udibile, ciclo }. Gli ultimi REGISTRO_MASSIMO.
var registro: Array[Dictionary] = []
var conteggi: Dictionary = {}        # evento → quante richieste da quando è partito (o da azzera_registro)
var richieste := 0
var suonate := 0
var costo_us := 0                    # vedi conta_costo
var fotogrammi := 0
## Dove si ascolta (Vector3.INF: nessun ascoltatore) e su che piano / in che stanza.
var ascolto := Vector3.INF
var ascolto_piano := ""
var ascolto_stanza := ""

var _voci3d: Array[Dictionary] = []  # { p, evento, gruppo, priorita, fine (ms), pos }
var _voci2d: Array[Dictionary] = []
var _cicli: Dictionary = {}          # chiave → { evento, p (nodo o null), dove }
var _flussi: Dictionary = {}         # percorso → AudioStream
var _ultimo: Dictionary = {}         # evento → indice dell'ultimo file (per non ripetere lo stesso due volte)
var _ascoltatore: AudioListener3D
var _avvisati: Dictionary = {}
var _muto_fuoco := false
var _generale := 1.0
var _muto_senza_fuoco := true
var _stanze_cache: Dictionary = {}   # "piano|x|y" (dm) → id stanza
var _sala_quieta_fino := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_carica()
	_prepara_bus()
	var st: Node = get_node_or_null("/root/Stile")
	var o: Node = st.call("opzioni") if st and st.has_method("opzioni") else null
	if o:
		for k in VOLUMI:
			applica_opzione(k, o.call("valore", k))
		applica_opzione("muto_senza_fuoco", o.call("valore", "muto_senza_fuoco"))
	get_tree().node_added.connect(_nodo_aggiunto)
	var rete: Node = get_node_or_null("/root/Rete")
	if rete and rete.has_signal("giocatore_entrato"):
		# differiti: chi entra riceve la sala (tutti «entrati») prima di Rete.entrato, che segna la quiete
		rete.connect("giocatore_entrato", _su_giocatore.bind("ui_entra"), CONNECT_DEFERRED)
		rete.connect("giocatore_uscito", _su_giocatore.bind("ui_esce"), CONNECT_DEFERRED)
		rete.connect("entrato", func() -> void: _sala_quieta_fino = Time.get_ticks_msec() + 2000)
	if attivo():
		_precarica()


## Suona davvero su questo computer? (false su un server dedicato o senza finestra, salvo forza_attivo)
func attivo() -> bool:
	if forza_attivo:
		return true
	if DisplayServer.get_name() == "headless":
		return false
	var rete: Node = get_node_or_null("/root/Rete")
	return not (rete and rete.has_method("dedicato") and rete.call("dedicato"))


# =====================================================================================================================
# Dati
# =====================================================================================================================

func _carica() -> void:
	var f := FileAccess.open(DATI, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	if not d is Dictionary:
		push_error("Suoni: non riesco a leggere %s" % DATI)
		return
	dati = d
	var pre: Dictionary = dati.get("predefiniti", {})
	for nome in dati.get("eventi", {}):
		eventi[nome] = _risolvi(nome, dati["eventi"][nome], pre)
	var v: Dictionary = dati.get("voci", {})
	if not v.is_empty():
		for voce_ in [String(v.get("guardia", "guardia"))] + Array(v.get("voci", [])):
			for tono in v.get("toni", []):
				eventi["voce_%s_%s" % [voce_, tono]] = _risolvi("voce", {
					"file": [String(v.get("cartella", "")) + voce_ + "/" + tono + ".ogg"], "volume": v.get("volume", 0.0),
					"variazione": 1.0, "intonazione": [1.0, 1.0], "distanza": v.get("distanza", 14.0),
					"vicino": v.get("vicino", 1.5), "bus": "Voci", "priorita": v.get("priorita", 6),
					"limite": v.get("limite", 4), "gruppo": "voci"}, pre)


func _risolvi(nome: String, e: Dictionary, pre: Dictionary) -> Dictionary:
	var r := {}
	for k in pre:
		r[k] = pre[k]
	for k in e:
		r[k] = e[k]
	var file := PackedStringArray()
	for m in e.get("file", []):
		for x in espandi(String(m)):
			file.append(String(dati.get("radice", "res://suoni/")) + x)
	r["file"] = file
	var corr := {}
	for k in e.get("correzioni", {}):
		corr[String(dati.get("radice", "res://suoni/")) + String(k)] = float(e["correzioni"][k])
	r["correzioni"] = corr
	r["gruppo"] = String(e.get("gruppo", nome))
	r["volume"] = float(r.get("volume", 0.0))
	r["variazione"] = float(r.get("variazione", 0.0))
	r["distanza"] = float(r.get("distanza", 16.0))
	r["vicino"] = float(r.get("vicino", 1.5))
	r["priorita"] = int(r.get("priorita", 5))
	r["limite"] = int(r.get("limite", 4))
	r["ciclo"] = bool(r.get("ciclo", false))
	r["bus"] = String(r.get("bus", "Effetti"))
	var it: Array = r.get("intonazione", [1.0, 1.0])
	r["intonazione"] = [float(it[0]), float(it[1] if it.size() > 1 else it[0])]
	return r


## «a-{0-8}.ogg» → a-0 … a-8; «{01-25}» tiene gli zeri; «{,2,3}» è un elenco (anche con l'elemento vuoto).
static func espandi(modello: String) -> PackedStringArray:
	var out := PackedStringArray()
	var a := modello.find("{")
	var b := modello.find("}", a)
	if a < 0 or b < 0:
		out.append(modello)
		return out
	var dentro := modello.substr(a + 1, b - a - 1)
	var pezzi := PackedStringArray()
	var parti := dentro.split("-")
	if parti.size() == 2 and parti[0].is_valid_int() and parti[1].is_valid_int():
		for i in range(int(parti[0]), int(parti[1]) + 1):
			pezzi.append(str(i).pad_zeros(parti[0].length()))
	else:
		pezzi = dentro.split(",")
	for p in pezzi:
		out.append_array(espandi(modello.substr(0, a) + p + modello.substr(b + 1)))
	return out


## Una sezione di suoni.json (passi, porte, superfici…).
func sezione(nome: String) -> Dictionary:
	var s: Variant = dati.get(nome, {})
	return s if s is Dictionary else {}


func esiste(evento: String) -> bool:
	return eventi.has(evento)


## Tutti i file che i dati usano (le prove controllano che ci siano e si carichino).
func tutti_i_file() -> PackedStringArray:
	var visti := {}
	for e in eventi.values():
		for f in e["file"]:
			visti[f] = true
	return PackedStringArray(visti.keys())


func _flusso(percorso: String) -> AudioStream:
	var s: AudioStream = _flussi.get(percorso)
	if s == null:
		s = load(percorso) as AudioStream
		if s == null:
			_avvisa("manca il file " + percorso)
			return null
		_flussi[percorso] = s
	return s


func _precarica() -> void:
	for f in tutti_i_file():
		if ResourceLoader.exists(f):
			ResourceLoader.load_threaded_request(f, "AudioStream")


# =====================================================================================================================
# Suonare
# =====================================================================================================================

func suona(evento: String, dove: Variant = null, opz: Dictionary = {}) -> bool:
	var e: Dictionary = eventi.get(evento, {})
	if e.is_empty():
		_avvisa("evento sconosciuto «%s»" % evento)
		return false
	var file := _scegli(evento, e)
	if file == "":
		return false
	var tre_d: bool = dove is Vector3 and float(e["distanza"]) > 0.0 and not opz.get("sempre", false)
	var distanza: float = float(e["distanza"]) * float(opz.get("distanza", 1.0))
	var d := 0.0
	var udibile := true
	if tre_d and ascolto != Vector3.INF:
		d = ascolto.distance_to(dove)
		udibile = d <= distanza
	_registra(evento, file, dove if dove is Vector3 else null, udibile, false)
	if not udibile or not attivo():
		return false
	var vol: float = float(e["volume"]) + float(e["correzioni"].get(file, 0.0)) + randf_range(-1.0, 1.0) * float(e["variazione"]) \
		+ float(opz.get("volume", 0.0))
	var it: Array = e["intonazione"]
	var pitch: float = randf_range(it[0], it[1]) * float(opz.get("intonazione", 1.0))
	var s := _flusso(file)
	if s == null:
		return false
	var lung := s.get_length() / maxf(pitch, 0.05)
	var v := _prendi_voce(_voci3d if tre_d else _voci2d, e, d)
	if v.is_empty():
		return false
	var p: Node = v["p"]
	if p == null:
		p = _nuovo_player(tre_d)
		v["p"] = p
	p.stop()
	p.stream = s
	p.bus = e["bus"]
	p.pitch_scale = pitch
	if tre_d:
		var p3 := p as AudioStreamPlayer3D
		var occ := _occlusione(dove, String(opz.get("piano", "")))
		p3.volume_db = vol + occ[0]
		p3.attenuation_filter_cutoff_hz = occ[1]
		p3.max_distance = distanza
		p3.unit_size = float(e["vicino"])
		p3.global_position = dove
	else:
		(p as AudioStreamPlayer).volume_db = vol
	p.play()
	v["evento"] = evento
	v["gruppo"] = e["gruppo"]
	v["priorita"] = int(e["priorita"])
	v["fine"] = Time.get_ticks_msec() + int(lung * 1000.0) + 30
	v["d"] = d
	suonate += 1
	return true


func voce(voce_: String, tono: String, dove: Variant = null, opz: Dictionary = {}) -> bool:
	return suona("voce_%s_%s" % [voce_, tono], dove, opz)


func _scegli(evento: String, e: Dictionary) -> String:
	var file: PackedStringArray = e["file"]
	if file.is_empty():
		return ""
	var i := randi() % file.size()
	if file.size() > 1 and i == int(_ultimo.get(evento, -1)):
		i = (i + 1 + randi() % (file.size() - 1)) % file.size()
	_ultimo[evento] = i
	return file[i]


## La voce da usare per l'evento e (a distanza d), o {} se non suona. Vedi «LE VOCI» in cima.
func _prendi_voce(voci: Array[Dictionary], e: Dictionary, d: float) -> Dictionary:
	var massimo := VOCI_3D if voci == _voci3d else VOCI_2D
	var ora := Time.get_ticks_msec()
	var stesso: Array[Dictionary] = []
	var libera: Dictionary = {}
	for v in voci:
		if int(v["fine"]) > ora:
			if v["gruppo"] == e["gruppo"]:
				stesso.append(v)
		elif libera.is_empty():
			libera = v
	if stesso.size() >= int(e["limite"]):
		var vecchia := stesso[0]
		for v in stesso:
			if int(v["fine"]) < int(vecchia["fine"]):
				vecchia = v
		return vecchia
	if not libera.is_empty():
		return libera
	if voci.size() < massimo:
		var nuova := {"p": null, "evento": "", "gruppo": "", "priorita": 0, "fine": 0, "d": 0.0}
		voci.append(nuova)
		return nuova
	var vittima: Dictionary = {}
	for v in voci:
		if vittima.is_empty() or int(v["priorita"]) < int(vittima["priorita"]) \
				or (int(v["priorita"]) == int(vittima["priorita"]) and float(v["d"]) > float(vittima["d"])):
			vittima = v
	var pr := int(e["priorita"])
	if int(vittima["priorita"]) > pr or (int(vittima["priorita"]) == pr and float(vittima["d"]) <= d):
		return {}
	return vittima


func _nuovo_player(tre_d: bool) -> Node:
	var p: Node
	if tre_d:
		var p3 := AudioStreamPlayer3D.new()
		p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p3.max_db = 24.0
		p3.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		p3.attenuation_filter_db = -12.0
		p = p3
	else:
		p = AudioStreamPlayer.new()
	p.name = "Voce%s%d" % ["3D" if tre_d else "2D", get_child_count()]
	add_child(p)
	return p


## Quante voci stanno suonando adesso (3D, 2D).
func voci_attive() -> Vector2i:
	var ora := Time.get_ticks_msec()
	var a := 0
	var b := 0
	for v in _voci3d:
		if int(v["fine"]) > ora:
			a += 1
	for v in _voci2d:
		if int(v["fine"]) > ora:
			b += 1
	return Vector2i(a, b)


## Ferma tutto (fine partita): voci e cicli.
func zittisci() -> void:
	for v in _voci3d + _voci2d:
		v["fine"] = 0
		if v["p"]:
			(v["p"] as Node).call("stop")
	ferma_cicli("")


# =====================================================================================================================
# Cicli
# =====================================================================================================================

func avvia_ciclo(chiave: String, evento: String, dove: Variant = null, opz: Dictionary = {}) -> void:
	if _cicli.has(chiave):
		var c: Dictionary = _cicli[chiave]
		if c["evento"] == evento:
			sposta_ciclo(chiave, dove)
			return
		ferma_ciclo(chiave, 0.0)
	var e: Dictionary = eventi.get(evento, {})
	if e.is_empty():
		_avvisa("evento sconosciuto «%s»" % evento)
		return
	var file := _scegli(evento, e)
	var tre_d: bool = dove is Vector3 and float(e["distanza"]) > 0.0
	_registra(evento, file, dove if dove is Vector3 else null, true, true)
	var c := {"evento": evento, "p": null, "dove": dove, "tre_d": tre_d}
	_cicli[chiave] = c
	if not attivo() or _cicli.size() > CICLI_MASSIMI:
		return
	var s := _flusso(file)
	if s == null:
		return
	s = s.duplicate() as AudioStream
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	var p := _nuovo_player(tre_d)
	p.name = "Ciclo_" + chiave.validate_node_name()
	p.stream = s
	p.bus = e["bus"]
	var it: Array = e["intonazione"]
	p.pitch_scale = randf_range(it[0], it[1]) * float(opz.get("intonazione", 1.0))
	var vol := float(e["volume"]) + float(e["correzioni"].get(file, 0.0)) + float(opz.get("volume", 0.0))
	c["volume"] = vol
	if tre_d:
		var p3 := p as AudioStreamPlayer3D
		p3.max_distance = float(e["distanza"]) * float(opz.get("distanza", 1.0))
		p3.unit_size = float(e["vicino"])
		p3.global_position = dove
		var occ := _occlusione(dove, String(opz.get("piano", "")))
		p3.volume_db = vol + occ[0]
		p3.attenuation_filter_cutoff_hz = occ[1]
		c["piano"] = String(opz.get("piano", ""))
	else:
		(p as AudioStreamPlayer).volume_db = vol
	c["p"] = p
	# parte da un punto a caso del ciclo: due lavatrici accese insieme non vanno a tempo
	p.play(randf() * maxf(s.get_length() - 0.1, 0.0))


func sposta_ciclo(chiave: String, dove: Variant) -> void:
	var c: Dictionary = _cicli.get(chiave, {})
	if c.is_empty() or not dove is Vector3:
		return
	c["dove"] = dove
	var p3 := c["p"] as AudioStreamPlayer3D
	if p3:
		p3.global_position = dove


func ferma_ciclo(chiave: String, sfuma: float = 0.25) -> void:
	var c: Dictionary = _cicli.get(chiave, {})
	if c.is_empty():
		return
	_cicli.erase(chiave)
	var p: Node = c["p"]
	if p == null or not is_instance_valid(p):
		return
	p.name = "Fermo_%d" % p.get_instance_id()
	if sfuma <= 0.0:
		p.queue_free()
		return
	var t := create_tween()
	t.tween_property(p, "volume_db", MUTO_DB, sfuma)
	t.tween_callback(p.queue_free)


func ferma_cicli(prefisso: String) -> void:
	for k in _cicli.keys():
		if String(k).begins_with(prefisso):
			ferma_ciclo(k, 0.2)


func cicli() -> Array:
	return _cicli.keys()


func ciclo_attivo(chiave: String) -> bool:
	return _cicli.has(chiave)


# =====================================================================================================================
# Ascolto e occlusione
# =====================================================================================================================

## Mette l'ascoltatore in `pos` (la testa del personaggio), girato come `base` (la telecamera).
func ascolta(pos: Vector3, base: Basis, piano: String) -> void:
	var cambiato := ascolto == Vector3.INF or ascolto.distance_squared_to(pos) > 0.25 or piano != ascolto_piano
	ascolto = pos
	ascolto_piano = piano
	if cambiato:
		var pianta := Vector2(pos.x, pos.z)
		ascolto_stanza = stanza_di(piano, pianta)
		_aggiorna_occlusione_cicli()
	if not attivo():
		return
	if _ascoltatore == null:
		_ascoltatore = AudioListener3D.new()
		_ascoltatore.name = "Ascoltatore"
		add_child(_ascoltatore)
	_ascoltatore.global_transform = Transform3D(base.orthonormalized(), pos)
	if not _ascoltatore.is_current():
		_ascoltatore.make_current()


func smetti_di_ascoltare() -> void:
	ascolto = Vector3.INF
	ascolto_piano = ""
	ascolto_stanza = ""
	if _ascoltatore:
		_ascoltatore.clear_current()


## L'id della stanza che contiene il punto di pianta (Mondo.stanza), con una piccola memoria (i passi chiedono spesso).
func stanza_di(piano: String, p: Vector2) -> String:
	var chiave := "%s|%d|%d" % [piano, roundi(p.x * 4.0), roundi(p.y * 4.0)]
	if _stanze_cache.has(chiave):
		return _stanze_cache[chiave]
	var mondo: Node = get_node_or_null("/root/Mondo")
	var id := ""
	if mondo:
		id = String((mondo.call("stanza", piano, p.x, p.y) as Dictionary).get("id", ""))
	if _stanze_cache.size() > 20000:
		_stanze_cache.clear()
	_stanze_cache[chiave] = id
	return id


## [dB in meno, taglio degli acuti] per una sorgente in `dove` (piano: se "" si ricava dalla quota).
func _occlusione(dove: Vector3, piano: String) -> Array:
	if ascolto == Vector3.INF:
		return [0.0, SENZA_TAGLIO]
	if piano == "":
		piano = piano_di(dove.y)
	if piano != ascolto_piano:
		return OCCLUSIONE_PIANO
	if ascolto_stanza != "" and stanza_di(piano, Vector2(dove.x, dove.z)) != ascolto_stanza:
		return OCCLUSIONE_STANZA
	return [0.0, SENZA_TAGLIO]


## Il piano di una quota (come Mondo.piano_di, con mezzo metro di margine per chi sta sulle scale).
func piano_di(quota: float) -> String:
	var mondo: Node = get_node_or_null("/root/Mondo")
	return String(mondo.call("piano_di", quota + 0.5)) if mondo else ""


func _aggiorna_occlusione_cicli() -> void:
	for k in _cicli:
		var c: Dictionary = _cicli[k]
		var p3 := c["p"] as AudioStreamPlayer3D
		if p3 and is_instance_valid(p3) and c["dove"] is Vector3:
			var occ := _occlusione(c["dove"], String(c.get("piano", "")))
			p3.volume_db = float(c.get("volume", 0.0)) + occ[0]
			p3.attenuation_filter_cutoff_hz = occ[1]


# =====================================================================================================================
# Registro (per le prove e il contatore)
# =====================================================================================================================

func _registra(evento: String, file: String, dove: Variant, udibile: bool, ciclo: bool) -> void:
	richieste += 1
	conteggi[evento] = int(conteggi.get(evento, 0)) + 1
	registro.append({"evento": evento, "file": file, "dove": dove, "t": Time.get_ticks_msec(), "udibile": udibile, "ciclo": ciclo})
	if registro.size() > REGISTRO_MASSIMO:
		registro = registro.slice(registro.size() - REGISTRO_MASSIMO)


func azzera_registro() -> void:
	registro.clear()
	conteggi.clear()
	richieste = 0
	suonate = 0
	costo_us = 0
	fotogrammi = 0


## Il tempo che i sistemi dei suoni della partita hanno speso (µs): lo sommano qui, fotogramma per fotogramma.
func conta_costo(us: int) -> void:
	costo_us += us


func fine_fotogramma() -> void:
	fotogrammi += 1


## Il costo medio per fotogramma dei sistemi dei suoni (µs) da azzera_registro.
func costo_medio_us() -> float:
	return float(costo_us) / maxf(fotogrammi, 1)


func conta(evento: String) -> int:
	return int(conteggi.get(evento, 0))


func _avvisa(testo: String) -> void:
	if _avvisati.has(testo):
		return
	_avvisati[testo] = true
	push_warning("Suoni: " + testo)


# =====================================================================================================================
# Bus, volumi, fuoco
# =====================================================================================================================

func _prepara_bus() -> void:
	for nome in BUS:
		if AudioServer.get_bus_index(nome) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nome)
			AudioServer.set_bus_send(i, "Master")


## Un'opzione dei suoni (la chiama Opzioni quando cambia): volume_* da 0 a 1, muto_senza_fuoco.
func applica_opzione(chiave: String, valore: Variant) -> void:
	if chiave == "muto_senza_fuoco":
		_muto_senza_fuoco = bool(valore) if valore != null else true
		if not _muto_senza_fuoco:
			_muto_fuoco = false
		_applica_master()
		return
	if not VOLUMI.has(chiave) or valore == null:
		return
	var v := clampf(float(valore), 0.0, 1.0)
	if chiave == "volume_generale":
		_generale = v
		_applica_master()
		return
	var i := AudioServer.get_bus_index(VOLUMI[chiave])
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.001)


func _applica_master() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(_generale, 0.0001)))
	AudioServer.set_bus_mute(0, _generale <= 0.001 or _muto_fuoco)


## Il volume di un bus in dB (per le prove).
func volume_bus(nome: String) -> float:
	var i := AudioServer.get_bus_index(nome)
	return AudioServer.get_bus_volume_db(i) if i >= 0 else NAN


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_APPLICATION_FOCUS_OUT and _muto_senza_fuoco:
		_muto_fuoco = true
		_applica_master()
	elif cosa == NOTIFICATION_APPLICATION_FOCUS_IN and _muto_fuoco:
		_muto_fuoco = false
		_applica_master()


# =====================================================================================================================
# Pulsanti
# =====================================================================================================================

## Un altro giocatore entra o esce (Rete.giocatore_entrato / _uscito). Non io, e non tutti quelli che c'erano già
## quando entro io (la prima sala che arriva li elenca tutti come «entrati»).
func _su_giocatore(id: int, evento: String) -> void:
	var rete: Node = get_node_or_null("/root/Rete")
	if rete == null or id == int(rete.call("mio_id")) or Time.get_ticks_msec() < _sala_quieta_fino:
		return
	suona(evento)


func _nodo_aggiunto(n: Node) -> void:
	if n is BaseButton and not n.has_meta("senza_suono"):
		var b := n as BaseButton
		b.mouse_entered.connect(func() -> void:
			if not b.disabled and b.is_visible_in_tree():
				suona("ui_sopra"))
		b.pressed.connect(func() -> void: suona("ui_clic"))
