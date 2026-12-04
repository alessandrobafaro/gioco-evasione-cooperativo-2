extends Node
## Fotografie degli oggetti in mano agli NPC nella partita vera (con lo schermo finto) e misura del tempo di un
## fotogramma in mensa all'ora di pranzo, per confrontare prima e dopo:
##   strumenti/foto.sh res://test/oggetti_in_mano/foto_oggetti.tscn -- [--etichetta dopo] [--solo mensa|mansioni]
##        [--misura] [--seme 3]
## Mensa: si parte alle 11:58 e si fa correre la simulazione fino alle 12:42 (fila, banco, tavoli pieni, carrello),
## poi quattro inquadrature fisse. Mansioni: si parte alle 08:40 e per ogni voce di MANSIONI si fa correre la
## simulazione finché qualcuno con quel ruolo non sta facendo quella cosa (con l'oggetto già in mano o davanti, e se
## la voce ha un rettangolo, lì dentro); la telecamera gli va davanti o di lato, nella stessa stanza se si può.
## Le foto vanno in foto/oggetti_<etichetta>_<nome>.png; con --misura stampa (e scrive in foto/oggetti_<etichetta>.txt)
## il tempo medio di un fotogramma per ogni vista della mensa (con il disegno via software vale solo per confrontare
## due versioni sulla stessa macchina). Esce con 0 se ha fatto tutte le foto.

const FOTOGRAMMI := 24

const MENSA := [
	# nome, occhio x, y, altezza, guarda x, y, altezza (piano terra)
	["mensa_tavoli", 9.9, 12.9, 1.9, 3.5, 19.0, 0.9],
	["mensa_banco", 8.6, 18.6, 1.8, 4.6, 22.2, 0.8],
	["mensa_carrello", 6.6, 17.6, 1.7, 9.6, 20.6, 0.8],
	["mensa_tavolo_vicino", 5.3, 16.2, 1.45, 3.2, 17.6, 0.55],
]

const MANSIONI := [
	# nome della foto, ruolo, pezzo del testo dell'attività[, rettangolo dove deve stare: x1, y1, x2, y2]
	["cuoco_piatto", "Cuoco", "prende un piatto pulito"],
	["cuoco_banco", "Cuoco", "lo riempie dalla pentola"],
	["cuoco_dispensa", "Cuoco", "prende gli ingredienti"],
	["cuoco_taglia", "Cuoco", "taglia e prepara"],
	["cuoco_isola", "Cuoco", "cucina sull"],
	["lavapiatti_pila", "Lavapiatti", "prende una pila di vassoi"],
	["lavapiatti_lava", "Lavapiatti", "lava i piatti"],
	["lavapiatti_puliti", "Lavapiatti", "appoggia i piatti puliti"],
	["lavapiatti_carrello", "Lavapiatti", "va a prendere il carrello"],
	["scaricatore_cassa", "Scaricatore", "prende una cassa"],
	["scaricatore_dispensa", "Scaricatore", "porta i viveri"],
	["scaricatore_scopa", "Scaricatore", "spazza la baia", [0.0, 33.0, 9.0, 45.0]],   # (non mentre ci va)
	["pulizie_mocio", "Addetto alle pulizie", "passa lo straccio"],
	["pulizie_secchio", "Addetto alle pulizie", "riempie il secchio"],
	["bibliotecario_banco", "Bibliotecario", "registra i prestiti"],
	["bibliotecario_libri", "Bibliotecario", "rimette i libri"],
	["spesino_scaffali", "Spesino", "prende la merce"],
	["spesino_riordina", "Spesino", "riordina gli scaffali"],
	["falegname_listello", "Falegname", "prende un listello"],
	["falegname_macchina", "Falegname", "lo taglia alla macchina"],
	["falegname_banco", "Falegname", "lo monta e lo carteggia"],
	# in fondo quelle che nella partita capitano di rado (la lavanderia la fanno i giocatori): chi non trova nessuno
	# fa correre la simulazione per ore e sposterebbe l'ora delle altre
	["lavapiatti_pentole", "Lavapiatti", "lava pentole"],
	["lavanderia_sacco", "Addetto alla lavanderia", "prende un sacco"],
	["lavanderia_lavatrice", "Addetto alla lavanderia", "carica la lavatrice"],
	["lavanderia_stira", "Addetto alla lavanderia", "piega e stira"],
	["lavanderia_carrello", "Addetto alla lavanderia", "carica sul carrello"],
]

var _righe: Array = []
var _fatte := 0
var _mancate: Array[String] = []
var _etichetta := "dopo"
var _cam: Camera3D
var _partita: Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_etichetta = _arg(a, "--etichetta", "dopo")
	var solo := _arg(a, "--solo", "")
	var seme := int(_arg(a, "--seme", "3"))
	var misura := a.has("--misura")
	_partita = load("res://scene/partita.tscn").instantiate()
	add_child(_partita)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.near = 0.05
	_cam.far = 300.0
	add_child(_cam)
	for k in 30:
		await get_tree().process_frame
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	if Gioco.get("sguardo"):
		Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	_cam.make_current()
	if solo == "" or solo == "mensa":
		Sim.avvia(seme, {"ora": "11:58"})
		Sim.avanza_subito(88.0)
		await _attendi(1.5)
		for v in MENSA:
			await _foto_da(v[0], "pt", Vector3(v[1], v[2], v[3]), Vector3(v[4], v[5], v[6]), misura)
		# a fine pasto: vassoi vuoti sui tavoli e il carrello che si riempie
		Sim.avanza_subito(24.0)
		await _attendi(1.5)
		await _foto_da("mensa_fine_pasto", "pt", Vector3(9.9, 12.9, 1.9), Vector3(3.5, 19.0, 0.9), false)
		await _foto_da("mensa_carrello_pieno", "pt", Vector3(6.6, 17.6, 1.7), Vector3(9.6, 20.6, 0.8), false)
	if solo != "mensa":
		Sim.avvia(seme, {"ora": "08:40"})
		Sim.avanza_subito(4.0)
		for m in MANSIONI:
			if solo in ["", "mansioni"] or String(m[0]).begins_with(solo):   # (--solo scaricatore: solo quelle)
				await _foto_mansione(m[0], m[1], m[2], m[3] if m.size() > 3 else [])
	var testo := "oggetti (%s), renderer %s, argomenti %s\n" % [_etichetta, RenderingServer.get_current_rendering_method(), " ".join(a)]
	if misura:
		testo += "%-24s %9s %11s %9s %9s\n" % ["vista", "chiamate", "primitive", "oggetti", "ms/fotog"]
		for r in _righe:
			testo += "%-24s %9d %11d %9d %9.1f\n" % r
	testo += "foto fatte: %d; mancate: %s\n" % [_fatte, ", ".join(_mancate) if not _mancate.is_empty() else "nessuna"]
	print(testo)
	var f := FileAccess.open("res://foto/oggetti_%s.txt" % _etichetta, FileAccess.WRITE)
	if f:
		f.store_string(testo)
	get_tree().quit(0 if _mancate.is_empty() else 1)


## Fa correre la simulazione a passi di 3 s finché qualcuno con quel ruolo non fa quella cosa (al massimo un giorno di
## simulazione), poi lo fotografa davanti o di lato.
func _foto_mansione(nome: String, ruolo: String, testo: String, dove: Array) -> void:
	var p := {}
	if Sim.persone.filter(func(q: Dictionary) -> bool: return q.get("ruolo", "") == ruolo).is_empty():
		_mancate.append(nome)
		print("nessuno ha il ruolo «%s»" % ruolo)
		return
	for k in 1000:
		p = _cerca(ruolo, testo, dove)
		if not p.is_empty():
			# dopo i salti di tempo Popolazione crede che la simulazione corra veloce e mostra i corpi in ritardo:
			# salta() li mette all'ultimo stato; poi si lascia che posa e gesto partano e si guarda se lo fa ancora
			_salta()
			await _attendi(0.6)
			p = Sim.persona_id(p["id"])
			if _fa(p, ruolo, testo, dove):
				break
			p = {}
		Sim.avanza_subito(3.0)
	if p.is_empty():
		_mancate.append(nome)
		print("nessuno fa «%s» (%s)" % [testo, ruolo])
		return
	var dir := deg_to_rad(float(p["dir"]))
	var avanti := Vector2(cos(dir), sin(dir))
	var lato := Vector2(-avanti.y, avanti.x)
	var piede := Vector2(float(p["x"]), float(p["y"]))
	var meta := piede + avanti * 0.3
	var scelto := Vector2.ZERO
	var trovato := false
	# prima davanti, di lato (quello che ha in mano o sul banco si vede), poi di lato e da dietro; prima nella stessa
	# stanza (una porta aperta adesso si può chiudere prima della foto), poi anche fuori
	# (e nei passaggi stretti, fra due scaffali, più vicino)
	var sua: Variant = Mondo.stanza(p["piano"], piede.x, piede.y).get("id")
	var prove: Array = []
	for vicino in [1.0, 0.6]:
		for v in [[1.3, 1.3], [1.3, -1.3], [0.2, 1.8], [0.2, -1.8], [-1.0, 1.6], [-1.0, -1.6], [1.8, 0.0], [-1.6, 0.0]]:
			prove.append([v[0] * vicino, v[1] * vicino])
	for stessa in [true, false]:
		for prova in prove:
			var occhio: Vector2 = piede + avanti * prova[0] + lato * prova[1]
			if stessa and Mondo.stanza(p["piano"], occhio.x, occhio.y).get("id") != sua:
				continue
			if Sim.linea_libera(p["piano"], occhio.x, occhio.y, meta.x, meta.y) and _libero(p["piano"], occhio) \
					and _si_vede(p["piano"], occhio, piede) and _nessuno_davanti(p, occhio, piede):
				scelto = occhio
				trovato = true
				break
		if trovato:
			break
	if not trovato:
		scelto = piede - avanti * 1.2
	# (p è la persona viva della simulazione: quello che fa si scrive prima della foto)
	var riga := "   %s: %s (%s) «%s» con «%s» alle %s%s" % [nome, p["codice"], ruolo, p["attivita"], p.get("oggetto", ""), Sim.ora(),
		"" if trovato else ", da dietro"]
	await _foto_da(nome, p["piano"], Vector3(scelto.x, scelto.y, 1.95), Vector3(meta.x, meta.y, 0.8), false)
	print(riga)

## Chi ha quel ruolo e fa quella cosa, e ha già qualcosa in mano o davanti (non chi ci sta ancora andando).
func _cerca(ruolo: String, testo: String, dove: Array) -> Dictionary:
	for p in Sim.persone:
		if _fa(p, ruolo, testo, dove):
			return p
	return {}


func _fa(p: Dictionary, ruolo: String, testo: String, dove: Array) -> bool:
	if p.is_empty() or p.get("ruolo", "") != ruolo or not p.get("visibile", false) or p.get("collegamento", "") != "":
		return false
	if not String(p.get("attivita", "")).contains(testo) or String(p.get("oggetto", "")) == "":
		return false
	return dove.is_empty() or (float(p["x"]) >= dove[0] and float(p["x"]) < dove[2] and float(p["y"]) >= dove[1] and float(p["y"]) < dove[3])


## Fra l'occhio e la persona non c'è un'altra persona (i corpi non sono nella fisica: si guarda la simulazione).
func _nessuno_davanti(p: Dictionary, occhio: Vector2, piede: Vector2) -> bool:
	var tratto := piede - occhio
	for q in Sim.persone:
		if q["id"] == p["id"] or q["piano"] != p["piano"] or not q.get("visibile", false):
			continue
		var punto := Vector2(float(q["x"]), float(q["y"]))
		var u := clampf((punto - occhio).dot(tratto) / tratto.length_squared(), 0.0, 1.0)
		if u < 0.95 and punto.distance_to(occhio + tratto * u) < 0.45:
			return false
	return true


func _salta() -> void:
	var pop := _partita.get_node_or_null("Popolazione")
	if pop and pop.has_method("salta"):
		pop.salta()


## Dall'occhio (a 1,95 m) alla persona (al petto e alla testa) non c'è niente di solido: muri, porte, arredi, il
## furgone. (Un banco davanti alle ginocchia va bene.)
func _si_vede(piano: String, occhio: Vector2, piede: Vector2) -> bool:
	var da: Vector3 = Mondo.a_mondo(piano, occhio.x, occhio.y, 1.95)
	for quota in [1.0, 1.4]:
		var a: Vector3 = Mondo.a_mondo(piano, piede.x, piede.y, quota)
		var q := PhysicsRayQueryParameters3D.create(da, a, Mondo.STRATO_MONDO | Mondo.STRATO_VISTA)
		if not _partita.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return false
	return true


## Il punto di vista non è dentro un arredo alto (scaffali, armadi, macchine): niente davanti all'obiettivo.
func _libero(piano: String, occhio: Vector2) -> bool:
	var arredi: Node = _partita.get_node_or_null("Arredi")
	if arredi == null or not arredi.has_method("quota_appoggio"):
		return true
	return is_nan(float(arredi.call("quota_appoggio", piano, occhio.x, occhio.y, 0.3, 2.4)))


func _foto_da(nome: String, piano: String, occhio: Vector3, guarda: Vector3, misura: bool) -> void:
	_cam.position = Mondo.a_mondo(piano, occhio.x, occhio.y, occhio.z)
	_cam.look_at(Mondo.a_mondo(piano, guarda.x, guarda.y, guarda.z))
	_salta()
	var vis := _partita.get_node_or_null("Edificio/Visibilita")
	if vis and vis.has_method("aggiorna_subito"):
		vis.aggiorna_subito()
	var edificio: Node = _partita.get_node_or_null("Edificio")
	if edificio and edificio.has_method("_aggiorna_luci"):
		edificio.call("_aggiorna_luci", true)
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var chiamate := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var primitive := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var oggetti := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	get_viewport().get_texture().get_image().save_png("res://foto/oggetti_%s_%s.png" % [_etichetta, nome])
	_fatte += 1
	if misura:
		var tf := Time.get_ticks_usec()
		for k in FOTOGRAMMI:
			await RenderingServer.frame_post_draw
		_righe.append([nome, chiamate, primitive, oggetti, (Time.get_ticks_usec() - tf) / 1000.0 / FOTOGRAMMI])


func _attendi(secondi: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secondi * 1000.0:
		await get_tree().process_frame


func _arg(a: PackedStringArray, nome: String, predefinito: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else predefinito
