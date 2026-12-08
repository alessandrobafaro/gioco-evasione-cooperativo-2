extends Node
## Le stanze in cui non si è (src/edificio/velo_stanze.gd, REGOLE.md «Le stanze in cui non si è»), nella partita vera:
## la mia stanza in vari punti (cella, corridoio, sala comune, mensa, cortile, sotterraneo, primo piano, scale, sulla
## soglia con l'isteresi), chi si disegna e chi no guardando gli strati di resa contro la cull_mask della telecamera
## (non `visible`), la soglia delle porte a sbarre e di quelle piene (chiuse e aperte), il cambio di personaggio (Tab),
## le eccezioni (chi parla a un giocatore, il fumetto del rimprovero, chi corre), oggetto in mano, fumetto e cono di
## debug che seguono il corpo, `visible` e Sim.persone che non cambiano mai, i veli (opacità, dissolvenza, un oggetto di
## disegno in più), e `attivo = false` che rimette tutto com'era. Le grate («LE GRATE» di velo_stanze.gd): quali sono
## (dai dati), dal corridoio davanti all'inferriata dell'officina (rivelata, chi c'è si disegna con il pacco e il
## fumetto, gli aloni restano del corridoio), di lato oltre il cono, lontano, l'isteresi (di lato e di distanza), due
## celle insieme dalla sala comune, dalla cella la sala comune e dalla sala comune la cella (con la dissolvenza), dietro
## un muro pieno, piani diversi, `rivela` e `attivo` spenti, e quanto costano.
## Uso: strumenti/prova.sh res://test/velo/prova_velo.tscn

const Velo := preload("res://src/edificio/velo_stanze.gd")
const Visibilita := preload("res://src/edificio/visibilita.gd")

const STANZE := [
	# dove, piano, x, y, la chiave attesa
	["in cella (C4)", "pt", 25.25, 1.9, "pt:C4"],
	["nel corridoio dell'Ala B", "pt", 11.8, 26.0, "pt:corr_b"],
	["nella sala comune", "pt", 30.0, 6.0, "pt:sala_comune"],
	["in mensa", "pt", 5.0, 17.0, "pt:mensa"],
	["in cortile", "pt", 27.0, 23.0, "pt:cortile"],
	["nel sotterraneo, in lavanderia", "s", 5.0, 18.0, "s:lavanderia"],
	["nel sotterraneo, nel corridoio di servizio", "s", 11.8, 20.0, "s:corr_serv"],
	["al primo piano, in cella (C20)", "p1", 25.25, 1.9, "p1:C20"],
	["al primo piano, sui ballatoi", "p1", 20.0, 4.4, "p1:ballatoi"],
	["al primo piano, nell'ufficio del comandante (sta sul tetto basso)", "p1", 3.0, 14.0, "p1:comandante"],
	["sulla scala S1 al piano terra", "pt", 1.5, 11.0, "tromba:s1"],
	["sulla scala S1 al primo piano", "p1", 1.5, 11.0, "tromba:s1"],
	["sulla scala S1 sul tetto (il casotto)", "t", 1.5, 11.0, "tromba:s1"],
]
## In fondo alla cella C4, a più di Velo.GRATA_DISTANZA dal suo cancello (pt:48, y = 3,8): da qui la sala comune non si
## guarda (da quasi tutto il resto della cella sì). Ci si arriva con un salto (_in_fondo_c4): a piedi dal resto della
## cella l'isteresi (fino a 3,5 m) la terrebbe rivelata.
const FONDO_C4 := Vector2(26.6, 0.5)

var errori: PackedStringArray = []
var partita: Node
var velo: Node
var pop: Node
var io: Giocatore
var ag := -1


func ok(cond: bool, cosa: String) -> void:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)


func _ready() -> void:
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	for k in 20:
		await get_tree().process_frame
	velo = Gioco.velo
	pop = partita.get_node_or_null("Popolazione")
	io = partita.get_node("Giocatori/A")
	ok(velo != null and velo.get_parent().name == "Regole", "il velo c'è (Partita/Regole/%s)" % [velo.name if velo else "?"])
	ok(pop != null and pop.get("velo") == velo, "Popolazione è agganciata al velo")
	if velo == null or pop == null:
		_fine()
		return
	ok(not velo.attivo, "nelle prove il velo parte spento (non è la partita vera)")
	ok(Gioco.mio() == "A", "controllo A (%s)" % Gioco.mio())
	# niente richiami, rimproveri né passi della simulazione da soli: qui si muove solo chi muove la prova
	Gioco.sguardo.set_process(false)
	Sim.attiva = false
	io.set_physics_process(false)
	var conta_prima := _oggetti_veli()
	ok(conta_prima == 0, "spento: nessun oggetto di disegno dei veli (%d)" % conta_prima)
	var sim_prima := _fotografa_visible()
	velo.attivo = true
	await _fotogrammi(4)
	_controlla_visible("acceso", sim_prima)

	await _stanze()
	await _soglia_e_dissolvenza()
	ag = await _nuovo_agente()
	if ag < 0:
		_fine()
		return
	await _chi_si_vede()
	await _grate()
	await _porta_piena()
	await _scale()
	await _tab()
	await _eccezioni()
	await _seguono_il_corpo()
	await _veli()
	await _spento()
	_fine()


# ---------------------------------------------------------------------------------------------------------------------

func _fotogrammi(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _cam() -> Camera3D:
	return get_viewport().get_camera_3d()


## Il nodo è disegnato dalla telecamera: visibile nell'albero e almeno un suo GeometryInstance3D su uno strato della
## cull_mask.
func _disegnato(n: Node) -> bool:
	var cam := _cam()
	if cam == null or not (n as Node3D).is_visible_in_tree():
		return false
	var tutti: Array = n.find_children("*", "GeometryInstance3D", true, false)
	if n is GeometryInstance3D:
		tutti.append(n)
	for gi: GeometryInstance3D in tutti:
		if gi.is_visible_in_tree() and (gi.layers & cam.cull_mask) != 0:
			return true
	return false


## Gli strati di resa di tutti i GeometryInstance3D sotto il nodo (senza ripetizioni).
func _strati(n: Node) -> Array:
	var out := []
	for gi: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		if not gi.layers in out:
			out.append(gi.layers)
	return out


func _corpi() -> Array:
	var out := []
	for p in Sim.persone:
		var c: Node3D = pop.call("corpo", int(p["id"]))
		if c:
			out.append(c)
	return out


## Sim.persone[*].visibile e `visible` / is_visible_in_tree() di ogni corpo, adesso.
func _fotografa_visible() -> Dictionary:
	var out := {}
	for p in Sim.persone:
		var c: Node3D = pop.call("corpo", int(p["id"]))
		out[int(p["id"])] = [bool(p.get("visibile", false)), c.visible if c else null, c.is_visible_in_tree() if c else null]
	return out


## Accendere o spegnere il velo (senza passi della simulazione in mezzo) non cambia né Sim.persone[*].visibile né
## `visible` / is_visible_in_tree() dei corpi.
func _controlla_visible(quando: String, prima: Dictionary) -> void:
	var dopo := _fotografa_visible()
	var cambiati := []
	for id in prima:
		if dopo.get(id) != prima[id]:
			cambiati.append(id)
	ok(cambiati.is_empty() and dopo.size() == prima.size(),
		"%s: Sim.persone[*].visibile, visible e is_visible_in_tree di %d persone come prima (cambiati: %s)" % [quando, prima.size(), cambiati])


## Gli oggetti di disegno dei veli che la telecamera disegna adesso.
func _oggetti_veli() -> int:
	var n := 0
	for gi: GeometryInstance3D in velo.find_children("*", "GeometryInstance3D", true, false):
		if _disegnato(gi):
			n += 1
	return n


func _io(piano: String, x: float, y: float, gradi := 0.0) -> void:
	io.teletrasporta(Mondo.a_mondo(piano, x, y), Mondo.rot_y(gradi))
	await _fotogrammi(4)


## In fondo alla C4 con un salto (passando dal cortile): la sala comune non si guarda.
func _in_fondo_c4() -> void:
	await _io("pt", 27.0, 23.0)
	await _io("pt", FONDO_C4.x, FONDO_C4.y)


## Mette l'agente della prova lì (ordine «colloca» della regia, poi la simulazione avanza e Popolazione salta).
func _metti(piano: String, x: float, y: float) -> void:
	Sim.ordina(ag, [{"colloca": {"piano": piano, "x": x, "y": y, "dir": 90.0}}], 6, "prova")
	Sim.avanza_subito(0.6)
	await _fotogrammi(2)
	pop.call("salta")
	await _fotogrammi(4)


func _corpo_ag() -> Node3D:
	return pop.call("corpo", ag) as Node3D


# ---------------------------------------------------------------------------------------------------------------------

func _stanze() -> void:
	print("\n— la mia stanza")
	for s in STANZE:
		await _io(s[1], s[2], s[3])
		var k: String = velo.stanza_mia()
		ok(k == s[4] and velo.piano_mio() == s[1], "%s: %s (%s), piano %s" % [s[0], k, velo.nome_stanza(k), velo.piano_mio()])
	# nel cunicolo, sotto il sotterraneo
	io.teletrasporta(Mondo.a_mondo("s", 20.0, 6.0) + Vector3.DOWN * 1.6)
	await _fotogrammi(4)
	ok(velo.stanza_mia() == "cunicolo" and _oggetti_veli() == 0, "nel cunicolo: «%s», nessun velo (%d)" % [velo.stanza_mia(), _oggetti_veli()])


## Sulla soglia della porta a sbarre della cella C4 (pt:48, a y = 3,8, x da 23,9 a 24,8): la stanza cambia a metà del
## vano con ISTERESI di tolleranza; andando dalla cella alla sala comune il velo della sala si scioglie e quello della
## cella torna, in DISSOLVENZA secondi.
func _soglia_e_dissolvenza() -> void:
	print("\n— sulla soglia della cella C4, e la dissolvenza")
	await _io("pt", 24.35, 3.3)
	ok(velo.stanza_mia() == "pt:C4", "dentro la cella, vicino alla porta: %s" % velo.stanza_mia())
	ok(is_equal_approx(velo.opacita("pt:C4"), 0.0) and is_equal_approx(velo.opacita("pt:sala_comune"), 0.0) and velo.rivelata("pt:sala_comune"),
		"la mia stanza è nitida (%.2f), la sala comune pure: la guardo attraverso il cancello (%.2f, grata %s)" % [velo.opacita("pt:C4"),
		velo.opacita("pt:sala_comune"), velo.grata_di("pt:sala_comune")])
	await _io("pt", 24.35, 3.9)
	ok(velo.stanza_mia() == "pt:C4", "10 cm oltre la metà del vano resto nella cella (isteresi): %s" % velo.stanza_mia())
	await _io("pt", 24.35, 4.0)
	ok(velo.stanza_mia() == "pt:sala_comune", "20 cm oltre: sono nella sala comune: %s" % velo.stanza_mia())
	await _io("pt", 24.35, 3.7)
	ok(velo.stanza_mia() == "pt:sala_comune", "10 cm indietro resto nella sala comune: %s" % velo.stanza_mia())
	await _io("pt", 24.35, 3.6)
	ok(velo.stanza_mia() == "pt:C4", "20 cm indietro di nuovo in cella: %s" % velo.stanza_mia())
	# la dissolvenza: dalla cucina al corridoio dell'Ala B a piedi (non un salto) per la porta piena pt:74 (x = 10,6, y
	# da 25 a 25,9), lontano dall'inferriata della cucina (pt:107, y fino a 23,35): la cucina non si guarda da nessuna
	# delle due parti
	await _io("pt", 9.8, 25.45)
	ok(velo.stanza_mia() == "pt:cucina" and not velo.rivelata("pt:corr_b"), "in cucina accanto alla porta piena: %s, rivelate %s" % [
		velo.stanza_mia(), velo.stanze_rivelate()])
	await _fotogrammi(30)
	io.teletrasporta(Mondo.a_mondo("pt", 11.4, 25.45))
	var t0 := Time.get_ticks_msec()
	while velo.stanza_mia() != "pt:corr_b" and Time.get_ticks_msec() - t0 < 1000:
		await get_tree().process_frame
	await get_tree().process_frame
	var corr: float = velo.opacita("pt:corr_b")
	var cucina: float = velo.opacita("pt:cucina")
	var dopo := (Time.get_ticks_msec() - t0) / 1000.0
	ok(corr > 0.0 and corr < Velo.OPACITA and cucina > 0.0 and cucina < Velo.OPACITA and not velo.rivelata("pt:cucina"),
		"dopo %.3f s il corridoio si sta sciogliendo (%.2f) e la cucina velando (%.2f)" % [dopo, corr, cucina])
	await get_tree().create_timer(Velo.DISSOLVENZA + 0.1).timeout
	ok(is_equal_approx(velo.opacita("pt:corr_b"), 0.0) and is_equal_approx(velo.opacita("pt:cucina"), Velo.OPACITA),
		"dopo %.2f s: corridoio nitido (%.2f), cucina velata (%.2f)" % [Velo.DISSOLVENZA + 0.1, velo.opacita("pt:corr_b"), velo.opacita("pt:cucina")])
	# e il valore arriva al MultiMesh
	var mmi: MultiMeshInstance3D = velo.veli("pt")
	var pezzi: Array = velo.pezzi_velo("pt")
	if DisplayServer.get_name() == "headless":
		# il RenderingServer finto delle prove senza schermo non tiene i dati dei MultiMesh: lo guarda foto_velo
		print("  --    INSTANCE_CUSTOM dei pezzi: non si legge senza schermo (lo controlla test/velo/foto_velo.tscn)")
		return
	var giusti := true
	for i in pezzi.size():
		var atteso := 0.0 if pezzi[i][0] == "pt:corr_b" or velo.rivelata(pezzi[i][0]) else 1.0
		if not is_equal_approx(mmi.multimesh.get_instance_custom_data(i).r, atteso):
			giusti = false
	ok(giusti, "INSTANCE_CUSTOM.r di ogni pezzo del piano terra: 0 per il corridoio e le stanze rivelate, 1 per le altre")


func _nuovo_agente() -> int:
	print("\n— un agente della prova")
	var id: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Ag. Velato", "piano": "pt", "x": 30.0, "y": 6.0, "dir": 180.0})
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:
		Sim.avanza_subito(0.2)
		await _fotogrammi(2)
		if not Sim.persona_id(id).is_empty() and Sim.persona_id(id).get("visibile", false) and pop.call("corpo", id) != null:
			break
	ok(id >= 0 and pop.call("corpo", id) != null, "l'agente della prova c'è (id %d)" % id)
	if id < 0 or pop.call("corpo", id) == null:
		return -1
	return id


## Io nella sala comune; l'agente in cella, sulla soglia della cella (dalla parte della cella), oltre la soglia, nella
## sala, poi esco io.
func _chi_si_vede() -> void:
	print("\n— chi si disegna (strati di resa e cull_mask della telecamera)")
	await _io("pt", 30.0, 6.0, 180.0)
	var casi := [
		# l'agente: piano, x, y, si vede, perché
		["pt", 30.5, 6.5, true, "nella mia stanza (la sala comune)"],
		["pt", 25.25, 1.9, false, "in cella C4, in mezzo"],
		["pt", 24.35, 3.3, true, "in cella C4, sulla soglia della porta a sbarre (40 cm oltre il filo)"],
		["pt", 24.35, 2.9, false, "in cella C4, 80 cm oltre il filo della porta"],
		["pt", 23.6, 3.3, false, "in cella C4 vicino al muro, di fianco alla soglia"],
		["p1", 30.0, 4.4, false, "sui ballatoi, al piano di sopra"],
		["s", 30.0, 6.0, false, "nel sotterraneo, sotto"],
		["pt", 27.0, 23.0, false, "in cortile"],
		["pt", 31.0, 6.0, true, "di nuovo nella sala comune"],
	]
	for cs in casi:
		await _metti(cs[0], cs[1], cs[2])
		var c := _corpo_ag()
		var si := _disegnato(c)
		ok(si == cs[3] and bool(velo.si_vede(ag)) == cs[3], "agente %s: %s (strati %s, cull_mask della telecamera %s)" % [cs[4],
			"si vede" if si else "non si vede", _strati(c), _bit(_cam().cull_mask)])
		if not si:
			ok(_strati(c) == [Velo.NASCOSTO] and c.visible and c.is_visible_in_tree(),
				"   nascosto con lo strato 0, visible e is_visible_in_tree restano true")
	# esco io: l'agente resta nella sala comune e sparisce (in fondo alla cella, da dove il cancello non si guarda)
	await _in_fondo_c4()
	ok(not _disegnato(_corpo_ag()) and velo.stanze_rivelate().is_empty(),
		"esco dalla sala comune (entro in fondo alla C4): l'agente nella sala sparisce (rivelate %s)" % [velo.stanze_rivelate()])
	await _io("pt", 28.0, 6.0)
	ok(_disegnato(_corpo_ag()), "ci torno: si vede di nuovo")
	# tutti i corpi: chi si disegna sta nella mia stanza o sulla sua soglia, o in quella che guardo dal cancello (la
	# sala comune) o sulle sue soglie (o è un'eccezione)
	await _io("pt", 25.25, 1.9)
	var stanze := {}
	var nascosti := 0
	for c: Node3D in _corpi():
		if not c.visible:
			continue
		if _disegnato(c):
			var k: String = velo.stanza_in(Mondo.piano_di(c.position.y), c.position.x, c.position.z)
			stanze[k] = int(stanze.get(k, 0)) + 1
		else:
			nascosti += 1
	ok(velo.stanze_rivelate() == ["pt:sala_comune"] and stanze.keys().all(func(k: String) -> bool: return k == "pt:C4" or k == "pt:sala_comune" \
			or (k.begins_with("pt:C") and k.substr(4).is_valid_int())),
		"io in mezzo alla C4 (rivelate %s): si disegnano solo corpi della cella, della sala comune o sulle loro soglie %s; %d nascosti" % [
		velo.stanze_rivelate(), stanze, nascosti])
	# le ombre di contatto delle persone seguono lo strato del corpo (src/stile/ombre.gd): quelle dei nascosti sullo 0
	var ombre: Object = Stile.ombre_contatto() if Stile.has_method("ombre_contatto") else null
	if ombre and ombre.has_method("macchie_persone"):
		var macchie: Dictionary = ombre.call("macchie_persone")
		var disegnate := 0
		for strato: int in macchie:
			if strato & _cam().cull_mask:
				disegnate += int(macchie[strato])
		var corpi_disegnati := Gioco.giocatori().filter(func(g: Giocatore) -> bool: return _disegnato(g)).size()
		for n: int in stanze.values():
			corpi_disegnati += n
		ok(int(macchie.get(0, 0)) > 0 and disegnate <= corpi_disegnati,
			"le ombre di contatto dei nascosti sono sullo strato 0 (%d); se ne disegnano %d, per %d corpi disegnati (giocatori compresi)" % [
			int(macchie.get(0, 0)), disegnate, corpi_disegnati])


## Il conto delle grate si fa al più ogni Velo.GRATA_OGNI secondi: dopo una mossa si aspetta tanto (tempo vero).
func _aspetta_conto() -> void:
	await get_tree().create_timer(Velo.GRATA_OGNI + 0.05).timeout
	await _fotogrammi(2)


## Io a piedi (non un salto: l'isteresi conta) e il conto delle grate fatto.
func _passo(x: float, y: float) -> void:
	io.teletrasporta(Mondo.a_mondo("pt", x, y))
	await _aspetta_conto()


func _rivelate() -> Array:
	var r: Array = velo.stanze_rivelate()
	r.sort()
	return r


## Le grate (src/edificio/velo_stanze.gd, «LE GRATE»): una stanza che guardo attraverso una grata si vede come la mia.
func _grate() -> void:
	print("\n— le grate")
	# 1. quali: dai dati, non a mano
	var per_tipo := {}
	var ids := {}
	var conti := []
	for piano: String in Mondo.PIANI:
		var g: Array = velo.grate(piano)
		conti.append("%s %d" % [piano, g.size()])
		for gr: Dictionary in g:
			ids[gr["id"]] = gr
			per_tipo[gr["k"]] = int(per_tipo.get(gr["k"], 0)) + 1
	print("  --    grate per piano: %s; per tipo %s" % [", ".join(conti), per_tipo])
	ok(per_tipo.keys().all(func(k: String) -> bool: return k in Velo.SBARRE or k in Velo.VETRI),
		"solo porte a sbarre, cancelli, finestre con l'inferriata e vetri (niente porte piene, serrande, varchi)")
	var inferriate := 0
	var mancano := []
	for piano: String in Mondo.PIANI:
		var aperture: Array = Mondo.pianta(piano).get("aperture", [])
		for i in aperture.size():
			var ap: Dictionary = aperture[i]
			if String(ap.get("f", "")) == "inferriata" and not ap.get("alta", false):
				inferriate += 1
				if not ids.has("%s:%d" % [piano, i]):
					mancano.append("%s:%d" % [piano, i])
	ok(inferriate >= 30 and mancano.is_empty(), "tutte le %d inferriate sui corridoi (non alte) sono grate (mancano %s)" % [inferriate, mancano])
	var attese := {"pt:48": "il cancello della C4", "pt:73": "il cancello fra mensa e corridoio", "pt:94": "il vetro della portineria",
		"s:11": "la grata del posto agente", "pt:25": "la finestra della C9 sul cortile", "pt:86": "la porta a sbarre della sala visite"}
	for id: String in attese:
		ok(ids.has(id), "è una grata: %s (%s, %s)" % [id, attese[id], ids[id]["chiavi"] if ids.has(id) else "-"])
	var escluse := {"pt:104": "l'inferriata alta delle docce", "p1:90": "quella alta dello spogliatoio", "pt:74": "la porta piena della cucina",
		"pt:75": "il varco fra mensa e cucina", "pt:90": "la gabbia dell'officina (è dentro l'officina)", "pt:80": "la porta del montacarichi",
		"pt:18": "la finestra alta della mensa (dà fuori)", "p1:72": "la porta a vetri della sala ristoro"}
	for id: String in escluse:
		ok(not ids.has(id), "non è una grata: %s (%s)" % [id, escluse[id]])
	for piano: String in Mondo.PIANI:
		var con := {}
		for gr: Dictionary in velo.grate(piano):
			for k: String in gr["chiavi"]:
				con[k] = true
		var senza := []
		for s: Dictionary in Mondo.pianta(piano).get("stanze", []):
			var k: String = velo.stanza_in(piano, (float(s["r"][0]) + float(s["r"][2])) * 0.5, (float(s["r"][1]) + float(s["r"][3])) * 0.5)
			if not con.has(k) and not String(s["id"]) in senza:
				senza.append(String(s["id"]))
		print("  --    %s: stanze che non si guardano da fuori: %s" % [piano, ", ".join(senza)])

	# 2. dal corridoio dell'Ala D davanti all'inferriata dell'officina (pt:109, y = 36,4, x da 21,2 a 23)
	await _io("pt", 19.0, 35.2, 0.0)
	await _metti("pt", 22.0, 39.0)
	ok(velo.stanza_mia() == "pt:corr_d" and not velo.rivelata("pt:officina") and not _disegnato(_corpo_ag()),
		"nel corridoio, 2,2 m di lato oltre l'inferriata (fuori dal cono): l'officina è velata, l'agente dentro non si vede (rivelate %s)" % [_rivelate()])
	await _passo(20.2, 35.2)
	ok(velo.rivelata("pt:officina") and velo.grata_di("pt:officina") == "pt:109" and velo.stanza_mia() == "pt:corr_d",
		"1 m di lato oltre l'inferriata, a 1,1 m dal muro: l'officina è rivelata (grata %s), la mia stanza resta %s" % [velo.grata_di("pt:officina"), velo.stanza_mia()])
	var t0 := Time.get_ticks_msec()
	var a_meta: float = velo.opacita("pt:officina")
	ok(a_meta < Velo.OPACITA, "il velo dell'officina si scioglie (%.2f dopo un conto)" % a_meta)
	await get_tree().create_timer(Velo.DISSOLVENZA + 0.05).timeout
	ok(is_equal_approx(velo.opacita("pt:officina"), 0.0), "in %.2f s è nitida (%.2f)" % [(Time.get_ticks_msec() - t0) / 1000.0, velo.opacita("pt:officina")])
	await _passo(22.1, 35.2)
	ok(_disegnato(_corpo_ag()) and velo.si_vede(ag), "davanti all'inferriata: l'agente nell'officina si disegna (strati %s)" % [_strati(_corpo_ag())])
	# con quello che ha in mano e il fumetto, come nella mia stanza
	Sim.ordina(ag, [{"colloca": {"piano": "pt", "x": 22.0, "y": 39.0, "dir": 90.0}}, {"tieni": "pacco"}, {"aspetta": 600.0}], 6, "pacco")
	Sim.avanza_subito(0.6)
	await _fotogrammi(2)
	pop.call("salta")
	await _fotogrammi(4)
	var in_mano: Array = (pop.get("in_mano") as Object).call("pezzi_di", ag)
	ok(not in_mano.is_empty() and in_mano.all(func(n: Node) -> bool: return _disegnato(n)), "il pacco che ha in mano si disegna (%d pezzi)" % in_mano.size())
	var fumetti_n := partita.find_children("Fumetti", "", true, false)
	if not fumetti_n.is_empty():
		var rig := TelecameraGiocatore.di()
		if rig:
			rig.salta_al_bersaglio()
		Gioco.scena.call("_fumetto", ag, "Prova di fumetto.", 30.0, "")
		await _fotogrammi(2)
		fumetti_n[0].call("controlla_subito")
		ok((fumetti_n[0].call("disposti", _cam()) as Array).size() == 1, "e il suo fumetto c'è")
		for n in get_tree().get_nodes_in_group("scena_fumetti"):
			n.free()
	Sim.annulla_ordine(ag, "pacco")
	Sim.ordina(ag, [{"tieni": ""}], 6, "pacco")
	Sim.avanza_subito(0.3)
	# gli aloni restano della stanza in cui sono davvero (il corridoio)
	var al: Node = Gioco.interazioni.get_node_or_null("Aloni") if Gioco.interazioni else null
	if al and al.has_method("aloni"):
		al.call("aggiorna_subito")
		var fuori := []
		for a: Dictionary in al.call("aloni"):
			var c: Vector3 = a["centro"]
			if velo.stanza_in("pt", c.x, c.z) == "pt:officina" and not String(a["id"]).begins_with("porta:"):
				fuori.append(a["id"])
		ok(fuori.is_empty(), "gli aloni sono solo del corridoio, nessuno dell'officina rivelata (%d aloni; dell'officina %s)" % [
			(al.call("aloni") as Array).size(), fuori])
	# l'isteresi di lato: a 1,1 m dal muro si entra entro 1,4 m oltre il bordo, si esce oltre 1,9
	await _passo(20.2, 35.2)
	await _passo(19.5, 35.2)
	ok(velo.rivelata("pt:officina"), "isteresi di lato: 1,7 m oltre il bordo resta rivelata")
	await _passo(19.2, 35.2)
	ok(not velo.rivelata("pt:officina") and not _disegnato(_corpo_ag()), "2 m oltre: velata di nuovo, l'agente sparisce")
	await _passo(19.5, 35.2)
	ok(not velo.rivelata("pt:officina"), "tornando a 1,7 m oltre il bordo resta velata (si rientra a 1,4)")

	# 3. dalla sala comune: due celle insieme (C5 a nord e C13 a sud, cancelli a x da 27,4 a 28,3), lontano, isteresi
	await _io("pt", 28.0, 6.0, 0.0)
	ok(_rivelate() == ["pt:C13", "pt:C5"], "in mezzo alla sala comune davanti alle celle C5 e C13: rivelate %s" % [_rivelate()])
	await _metti("pt", 28.6, 10.0)
	ok(_disegnato(_corpo_ag()), "l'agente in fondo alla C13 si disegna")
	await _metti("pt", 28.0, 1.0)
	ok(_disegnato(_corpo_ag()), "anche in fondo alla C5")
	await _metti("pt", 25.25, 1.9)
	ok(not _disegnato(_corpo_ag()), "nella C4 accanto (il suo cancello è 3,2 m di lato) no")
	await _metti("pt", 28.6, 10.0)
	await _passo(28.0, 5.0)
	ok(velo.rivelata("pt:C13"), "a 3,1 m dal muro della C13 resta rivelata (isteresi: si esce oltre 3,5)")
	await _passo(28.0, 4.7)
	ok(velo.rivelata("pt:C13"), "a 3,4 m pure")
	await _passo(28.0, 4.4)
	ok(not velo.rivelata("pt:C13") and velo.rivelata("pt:C5") and not _disegnato(_corpo_ag()),
		"a 3,7 m velata (lontano: rivelate %s), l'agente nella C13 sparisce" % [_rivelate()])
	await _passo(28.0, 5.0)
	ok(not velo.rivelata("pt:C13"), "tornando a 3,1 m resta velata (si entra entro 3 m)")
	await _passo(28.0, 5.2)
	ok(velo.rivelata("pt:C13") and _disegnato(_corpo_ag()), "a 2,9 m di nuovo rivelata")

	# 4. dalla cella la sala comune (e le soglie delle altre celle, come se ci fossi), e dalla sala comune la cella
	await _io("pt", 24.35, 2.0, 90.0)
	await _metti("pt", 31.0, 6.0)
	ok(velo.stanza_mia() == "pt:C4" and _rivelate() == ["pt:sala_comune"] and _disegnato(_corpo_ag()),
		"dalla cella C4 guardo la sala comune dal cancello (rivelate %s): l'agente lontano nella sala si disegna" % [_rivelate()])
	await _metti("pt", 31.35, 3.4)
	ok(_disegnato(_corpo_ag()), "anche sulla soglia della C6 (dalla parte della cella), come se fossi nella sala comune")
	await _metti("pt", 31.35, 2.0)
	ok(not _disegnato(_corpo_ag()), "ma non dentro la C6")
	await _io("pt", 24.35, 7.5, 0.0)
	await _metti("pt", 25.9, 1.0)
	ok(not velo.rivelata("pt:C4") and not _disegnato(_corpo_ag()), "dalla sala comune, a 3,6 m dal cancello della C4: velata, l'agente dentro non si vede")
	t0 = Time.get_ticks_msec()
	io.teletrasporta(Mondo.a_mondo("pt", 24.35, 5.5))
	while not velo.rivelata("pt:C4") and Time.get_ticks_msec() - t0 < 1000:
		await get_tree().process_frame
	await get_tree().process_frame
	var meta: float = velo.opacita("pt:C4")
	ok(velo.rivelata("pt:C4") and meta > 0.0 and meta < Velo.OPACITA and _disegnato(_corpo_ag()),
		"a 2 passi dal cancello la C4 si rivela con la dissolvenza (%.2f dopo %.3f s) e l'agente si disegna" % [meta, (Time.get_ticks_msec() - t0) / 1000.0])

	# 5. dall'altra parte di un muro pieno: nella C4 accanto al cancello della C5 (che unisce la C5 e la sala comune)
	await _io("pt", 26.7, 3.5, 0.0)
	ok(velo.stanza_mia() == "pt:C4" and not velo.rivelata("pt:C5") and not velo.rivelata("pt:sala_comune"),
		"nella C4 a 70 cm dal cancello della C5, oltre il muro: niente (rivelate %s)" % [_rivelate()])
	# nell'isolamento: dentro una cella, il cancello del corridoio di servizio (s:12) è nel cono ma dietro il muro della cella
	await _io("s", 13.75, 3.5, 0.0)
	ok(velo.stanza_mia() == "s:isolamento" and not velo.rivelata("s:corr_serv"),
		"in una cella dell'isolamento, il cancello del corridoio dietro il muro: niente (rivelate %s)" % [_rivelate()])
	await _io("s", 14.5, 5.5, 0.0)
	await _aspetta_conto()            # 2 m: non è un salto, e la stanza è la stessa
	ok(velo.rivelata("s:corr_serv"), "nel corridoio dell'isolamento davanti al cancello: il corridoio di servizio è rivelato (%s)" % velo.grata_di("s:corr_serv"))

	# 6. piani diversi: nel corridoio C, sotto l'inferriata dell'armeria del primo piano (p1:89, x = 43,4, y da 15 a 16,3)
	await _io("p1", 42.5, 15.6, 0.0)
	ok(velo.rivelata("p1:armeria"), "al primo piano davanti all'inferriata dell'armeria: rivelata (%s)" % velo.grata_di("p1:armeria"))
	await _metti("p1", 44.6, 15.6)
	ok(velo.si_vede(ag), "l'agente nell'armeria si vede")
	await _io("pt", 42.5, 15.6, 0.0)
	ok(_rivelate().is_empty() and not velo.si_vede(ag) and not velo.rivelata("pt:infermeria"),
		"un piano sotto, nello stesso punto: niente rivelato (%s), né l'armeria di sopra né l'infermeria sotto di lei" % [_rivelate()])

	# 7. spento, e senza grate
	await _io("pt", 22.1, 35.2, 0.0)
	await _metti("pt", 22.0, 39.0)
	ok(velo.rivelata("pt:officina") and _disegnato(_corpo_ag()), "di nuovo davanti all'officina: rivelata")
	velo.rivela = false
	await _fotogrammi(3)
	ok(_rivelate().is_empty() and not _disegnato(_corpo_ag()) and is_equal_approx(velo.opacita("pt:officina"), Velo.OPACITA),
		"rivela = false: solo la mia stanza, come prima (rivelate %s, officina velata %.2f, l'agente non si disegna)" % [_rivelate(),
		velo.opacita("pt:officina")])
	velo.rivela = true
	await _fotogrammi(3)
	ok(velo.rivelata("pt:officina") and _disegnato(_corpo_ag()), "rivela = true: di nuovo rivelata")
	velo.attivo = false
	await _fotogrammi(3)
	ok(velo.stanze_rivelate().is_empty() and not velo.rivelata("pt:officina") and velo.grata_di("pt:officina") == "" and _disegnato(_corpo_ag()),
		"velo spento: niente rivelate (%s), si vede chiunque" % [velo.stanze_rivelate()])
	velo.attivo = true
	await _fotogrammi(3)
	ok(velo.rivelata("pt:officina"), "riacceso: di nuovo rivelata")

	# 8. quanto costa
	await _costo()


## Quanto costano il conto delle grate e si_vede_corpo per tutti i corpi (Popolazione lo chiede a ogni fotogramma).
func _costo() -> void:
	var posti := [["pt", 22.1, 35.2], ["pt", 28.0, 6.0], ["pt", 24.35, 2.0], ["pt", 27.0, 23.0], ["pt", 11.8, 20.0], ["s", 11.8, 20.0], ["p1", 42.5, 20.0]]
	var righe := []
	for p: Array in posti:
		await _io(p[0], p[1], p[2])
		var n := 2000
		var t := Time.get_ticks_usec()
		for k in n:
			velo.call("_aggiorna_rivelate", false)
		var conto := float(Time.get_ticks_usec() - t) / n
		var corpi := _corpi()
		var m := 20
		t = Time.get_ticks_usec()
		for k in m:
			for c: Node3D in corpi:
				velo.si_vede_corpo(-1, c.position)
		var tutti := float(Time.get_ticks_usec() - t) / m
		righe.append("%s (%.1f, %.1f) %s: conto %.1f µs, si_vede_corpo per %d corpi %.0f µs" % [p[0], p[1], p[2], _rivelate(), conto, corpi.size(), tutti])
	for r in righe:
		print("  --    " + r)
	velo.rivela = false
	await _io("pt", 24.35, 2.0)
	var corpi2 := _corpi()
	var t2 := Time.get_ticks_usec()
	for k in 20:
		for c: Node3D in corpi2:
			velo.si_vede_corpo(-1, c.position)
	print("  --    senza grate, nello stesso punto della C4: si_vede_corpo per %d corpi %.0f µs" % [corpi2.size(), float(Time.get_ticks_usec() - t2) / 20])
	velo.rivela = true
	await _fotogrammi(3)


## La porta piena fra cucina e corridoio dell'Ala B (pt:74, x = 10,6, y da 25 a 25,9): chiusa non lascia vedere chi
## sta dietro, aperta sì (sulla soglia).
func _porta_piena() -> void:
	print("\n— la porta piena della cucina")
	var porta: Porta = Gioco.edificio().porta("pt:74")
	ok(porta != null, "la porta pt:74 c'è")
	if porta == null:
		return
	await _io("pt", 11.8, 26.0, 180.0)
	porta.imposta_subito(false)
	# 55 cm oltre il filo del muro: sulla soglia, ma abbastanza lontano dal vano da non aprire la porta (chi sta fermo
	# a meno di Porte.NEL_VANO la apre: src/gioco/porte.gd)
	await _metti("pt", 9.95, 25.45)
	ok(not porta.aperta and not _disegnato(_corpo_ag()), "porta chiusa: l'agente in cucina sulla soglia non si vede")
	porta.imposta_subito(true)
	await _fotogrammi(4)
	ok(_disegnato(_corpo_ag()), "porta aperta: si vede")
	await _metti("pt", 9.0, 25.45)
	ok(not _disegnato(_corpo_ag()), "porta aperta ma l'agente 1,5 m dentro la cucina: non si vede")
	porta.imposta_subito(false)


## Le trombe delle scale sono una stanza sola per tutti i piani.
func _scale() -> void:
	print("\n— le scale")
	# la vista isometrica non disegna mai i piani sopra il mio: chi è più su nella stessa tromba non si vede finché
	# non salgo; dall'alto invece si vede chi è più giù
	await _io("pt", 1.5, 11.0)
	await _metti("p1", 2.0, 10.5)
	ok(velo.stanza_mia() == "tromba:s1" and velo.si_vede_corpo(ag, _corpo_ag().global_position) and not _disegnato(_corpo_ag()),
		"io sulla S1 al piano terra, l'agente sulla S1 al primo piano: il velo non lo nasconde, ma il piano di sopra non si disegna")
	await _io("p1", 1.5, 11.0)
	await _metti("pt", 2.0, 10.5)
	ok(velo.stanza_mia() == "tromba:s1" and _disegnato(_corpo_ag()), "io sulla S1 al primo piano, l'agente sulla S1 al piano terra: si vede")
	await _metti("p1", 7.0, 7.0)
	ok(not _disegnato(_corpo_ag()), "l'agente nel disimpegno ovest del primo piano: non si vede")


## Tab: la mia stanza è quella del personaggio che controllo.
func _tab() -> void:
	print("\n— il cambio di personaggio (Tab)")
	var b: Giocatore = partita.get_node("Giocatori/B")
	b.teletrasporta(Mondo.a_mondo("pt", 27.0, 23.0))
	await _io("pt", 25.25, 1.9)
	await _metti("pt", 28.0, 23.5)
	ok(not _disegnato(_corpo_ag()), "io (A) in cella C4: l'agente in cortile non si vede")
	Rete.chiedi_personaggio("B")
	await _fotogrammi(4)
	ok(Gioco.mio() == "B" and velo.stanza_mia() == "pt:cortile", "Tab su B (in cortile): la mia stanza è %s" % velo.stanza_mia())
	ok(_disegnato(_corpo_ag()), "ora l'agente in cortile si vede")
	ok(_disegnato(io), "A, che adesso è un altro giocatore in un'altra stanza, si vede")
	var nomi_n := partita.find_children("Nomi", "", true, false)
	if not nomi_n.is_empty():
		nomi_n[0].call("controlla_subito")
		ok(bool(nomi_n[0].call("si_vede", io, _cam())), "e ha il nome sopra la testa")
	Rete.chiedi_personaggio("A")
	await _fotogrammi(4)
	ok(Gioco.mio() == "A" and velo.stanza_mia() == "pt:C4" and not _disegnato(_corpo_ag()),
		"di nuovo A (in cella): %s, l'agente in cortile sparisce" % velo.stanza_mia())


## Le eccezioni: io in fondo alla cella C4, l'agente nella sala comune (non si vede).
func _eccezioni() -> void:
	print("\n— le eccezioni")
	await _in_fondo_c4()
	await _metti("pt", 31.0, 6.0)
	ok(not _disegnato(_corpo_ag()), "l'agente nella sala comune non si vede")
	# 1. parla a un giocatore (una battuta delle chiacchiere, «Fermo lì!»…)
	Rete.annuncia(&"messaggio", {"testo": "Che c'è?", "a": "A", "tipo": "frase", "chi": "Ag. Velato"})
	await _fotogrammi(3)
	ok(_disegnato(_corpo_ag()) and velo.eccezione(ag) == "parla", "mi ha parlato: si vede («%s»)" % velo.eccezione(ag))
	_invecchia(Velo.FRASE_SECONDI + 1.0)
	velo.aggiorna_subito()
	await _fotogrammi(3)
	ok(not _disegnato(_corpo_ag()), "%.0f s dopo non si vede più" % (Velo.FRASE_SECONDI + 1.0))
	# 2. legato alla fase del giocatore (richiamo, perquisizione, rimprovero): resta finché dura
	Rete.annuncia(&"messaggio", {"testo": "Fermo lì!", "a": "A", "tipo": "avviso", "chi": "Ag. Velato"})
	Rete.imposta_stato("sguardo/A", {"l": 1.0, "m": "prova", "g": "grave", "f": "richiamo", "chi": "Ag. Velato"})
	await _fotogrammi(3)
	velo.aggiorna_subito()
	_invecchia(Velo.FRASE_SECONDI + 1.0)
	velo.aggiorna_subito()
	await _fotogrammi(3)
	ok(_disegnato(_corpo_ag()) and velo.eccezione(ag) == "parla", "«Fermo lì!» e A richiamato: si vede anche dopo %.0f s" % (Velo.FRASE_SECONDI + 1.0))
	Rete.imposta_stato("sguardo/A", null)
	velo.aggiorna_subito()
	await _fotogrammi(3)
	ok(not _disegnato(_corpo_ag()), "finito il richiamo non si vede più")
	# 3. il fumetto del rimprovero (con «per»); quello senza «per» no
	Rete.annuncia(&"scena_fumetto", {"persona": ag, "testo": "E questo cosa ci fa qui? Al suo posto.", "secondi": 2.0})
	await _fotogrammi(3)
	ok(not _disegnato(_corpo_ag()) and velo.eccezione(ag) == "", "un fumetto non rivolto a un giocatore non fa eccezione")
	Rete.annuncia(&"scena_fumetto", {"persona": ag, "testo": "In cella, subito!", "secondi": 3.0, "per": "B"})
	await _fotogrammi(3)
	ok(_disegnato(_corpo_ag()) and velo.eccezione(ag) == "fumetto", "il fumetto del rimprovero a B: si vede («%s»)" % velo.eccezione(ag))
	for n in get_tree().get_nodes_in_group("scena_fumetti"):
		n.free()
	_invecchia(10.0)
	velo.aggiorna_subito()
	await _fotogrammi(3)
	ok(not _disegnato(_corpo_ag()), "finito il fumetto non si vede più")
	# 4. corre (inseguimento, va a vedere un rumore)
	Sim.ordina(ag, [{"vai": [16.0, 6.0], "velocita": "corsa"}], 6, "corsa")
	Sim.avanza_subito(1.0)
	await _fotogrammi(2)
	velo.aggiorna_subito()
	await _fotogrammi(3)
	var p := Sim.persona_id(ag)
	ok(p.get("posa", "") == "corri" and _disegnato(_corpo_ag()) and velo.eccezione(ag) == "corsa",
		"corre nella sala comune (posa %s, andatura %s): si vede («%s»)" % [p.get("posa", ""), p.get("andatura", 0), velo.eccezione(ag)])
	Sim.annulla_ordine(ag, "corsa")
	Sim.avanza_subito(0.5)
	await _fotogrammi(2)
	velo.aggiorna_subito()
	await _fotogrammi(3)
	ok(Sim.persona_id(ag).get("posa", "") != "corri" and _disegnato(_corpo_ag()), "si è fermato: resta visibile per un po' (posa %s)" % Sim.persona_id(ag).get("posa", ""))
	var corse: Dictionary = velo.get("_corse")
	for id in corse:
		corse[id] = float(corse[id]) - Velo.CORSA_RESTA - 1.0
	velo.aggiorna_subito()
	await _fotogrammi(3)
	ok(not _disegnato(_corpo_ag()), "%.1f s dopo non si vede più" % (Velo.CORSA_RESTA + 1.0))


## Manda indietro nel tempo i segni delle eccezioni (al posto di aspettare davvero).
func _invecchia(secondi: float) -> void:
	var segni: Dictionary = velo.get("_segni")
	for id in segni:
		segni[id]["t"] = float(segni[id]["t"]) - secondi


## Oggetto in mano, fumetto e cono di debug seguono il corpo; gli NPC non hanno nomi sopra la testa.
func _seguono_il_corpo() -> void:
	print("\n— quello che segue il corpo")
	await _in_fondo_c4()
	# in mano un pacco (il carico «pacco»), fermo nella sala comune finché la prova non annulla l'ordine
	Sim.ordina(ag, [{"colloca": {"piano": "pt", "x": 31.0, "y": 6.0, "dir": 90.0}}, {"tieni": "pacco"}, {"aspetta": 600.0}], 6, "pacco")
	Sim.avanza_subito(0.6)
	await _fotogrammi(2)
	pop.call("salta")
	await _fotogrammi(4)
	var in_mano: Array = (pop.get("in_mano") as Object).call("pezzi_di", ag)
	ok(not in_mano.is_empty(), "l'agente ha in mano il pacco (%s, %d pezzi)" % [(pop.get("in_mano") as Object).call("allestimento_di", ag), in_mano.size()])
	ok(not in_mano.is_empty() and in_mano.all(func(n: Node) -> bool: return not _disegnato(n)),
		"nascosto: il pacco non si disegna (strati %s)" % [in_mano.map(func(n: Node) -> Array: return _strati(n) if not n is GeometryInstance3D else [n.layers])])
	ok(_corpo_ag().find_children("*", "Label3D", true, false).is_empty(), "nessun nome sopra la testa degli NPC (nessun Label3D nel corpo)")
	# il cono di debug
	Gioco.sguardo.mostra_coni(true)
	await _fotogrammi(2)
	var coni: Node = Gioco.sguardo.get_node_or_null("ConiSguardo")
	ok(coni != null and not bool(coni.call("_si_vede", {"tipo": "agente", "id": ag})) and bool(coni.call("_si_vede", {"tipo": "telecamera", "id": -1})),
		"il cono di debug dell'agente nascosto non si disegna (quello delle telecamere sì)")
	Gioco.sguardo.mostra_coni(false)
	# il fumetto
	var fumetti_n := partita.find_children("Fumetti", "", true, false)
	var fumetti: Node = fumetti_n[0] if not fumetti_n.is_empty() else null
	Gioco.scena.call("_fumetto", ag, "Prova di fumetto.", 30.0, "")
	await _fotogrammi(2)
	if fumetti:
		fumetti.call("controlla_subito")
		ok((fumetti.call("disposti", _cam()) as Array).is_empty(), "nascosto: niente fumetto")
	await _io("pt", 28.0, 6.0, 0.0)
	var rig := TelecameraGiocatore.di()
	if rig:
		rig.salta_al_bersaglio()
	await _fotogrammi(4)
	in_mano = (pop.get("in_mano") as Object).call("pezzi_di", ag)
	ok(not in_mano.is_empty() and in_mano.all(func(n: Node) -> bool: return _disegnato(n)), "entro nella sala comune: il pacco si disegna")
	if fumetti:
		fumetti.call("controlla_subito")
		var d: Array = fumetti.call("disposti", _cam())
		ok(d.size() == 1, "e il fumetto c'è (%d)" % d.size())
	for n in get_tree().get_nodes_in_group("scena_fumetti"):
		n.free()
	Sim.annulla_ordine(ag, "pacco")
	Sim.ordina(ag, [{"tieni": ""}], 6, "pacco")
	Sim.avanza_subito(0.3)


## I veli: un oggetto di disegno (il MultiMesh del mio piano), sullo strato STRATO_VELI che la telecamera disegna,
## senza ombre, alla quota del taglio.
func _veli() -> void:
	print("\n— i veli")
	await _io("pt", 25.25, 1.9)
	await _fotogrammi(30)
	var n := _oggetti_veli()
	ok(n == 1, "un solo oggetto di disegno in più: %d" % n)
	var mmi: MultiMeshInstance3D = velo.veli("pt")
	ok(mmi != null and mmi.visible and _disegnato(mmi), "è il MultiMesh del piano terra")
	for piano in ["s", "p1", "t"]:
		ok(velo.veli(piano) != null and not velo.veli(piano).visible, "quello del piano %s non si mostra (%d pezzi)" % [piano, velo.veli(piano).multimesh.instance_count])
	ok(mmi.layers == Velo.STRATO_VELI and (_cam().cull_mask & Velo.STRATO_VELI) != 0, "strato %s, nella cull_mask della telecamera" % _bit(mmi.layers))
	ok(mmi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "non fa ombra")
	var mat := mmi.material_override as ShaderMaterial
	ok(mat != null and mat.render_priority == Velo.PRIORITA and "unshaded" in mat.shader.code and "depth_draw_never" in mat.shader.code,
		"non illuminato, non scrive la profondità, disegnato dopo gli altri trasparenti (priorità %d)" % [mat.render_priority if mat else -1])
	ok(mat != null and is_equal_approx(float(mat.get_shader_parameter("opacita")), Velo.OPACITA), "opacità %.2f" % Velo.OPACITA)
	var quota_ok := true
	var stanze := {}
	for v: Array in velo.pezzi_velo("pt"):
		stanze[v[0]] = true
		var attesa: float = float(Mondo.QUOTA["pt"]) + (Velo.SOPRA_VUOTO if String(v[0]).begins_with("vuoto:") else Mondo.TAGLIO_ISOMETRICA + Velo.SOPRA_TAGLIO)
		if not is_equal_approx(float(v[2]), attesa):
			quota_ok = false
	ok(quota_ok, "i veli del piano terra stanno a %.2f m sopra il pavimento (Mondo.TAGLIO_ISOMETRICA + %.2f)" % [Mondo.TAGLIO_ISOMETRICA + Velo.SOPRA_TAGLIO, Velo.SOPRA_TAGLIO])
	ok(stanze.size() == (Mondo.pianta("pt")["stanze"] as Array).size(), "ogni stanza del piano terra ha il suo velo (%d chiavi, %d pezzi)" % [stanze.size(), mmi.multimesh.instance_count])
	ok(is_equal_approx(velo.opacita("pt:C4"), 0.0) and is_equal_approx(velo.opacita("pt:cortile"), Velo.OPACITA), "io in C4: la mia stanza nitida, il cortile velato")
	# il veli rientrano dentro i muri: quello della cella C4 non copre le teste dei muri
	for v: Array in velo.pezzi_velo("pt"):
		if v[0] == "pt:C4":
			var r: Rect2 = v[1]
			ok(r.position.x > 23.5 and r.end.x < 27.0 and r.position.y > 0.0 and r.end.y < 3.8, "il velo della cella C4 sta dentro i muri: %s" % r)
	# piano di sopra: si mostra quello del primo piano
	await _io("p1", 20.0, 4.4)
	ok(velo.veli("p1").visible and not velo.veli("pt").visible and _oggetti_veli() == 1, "salgo sui ballatoi: si mostra solo quello del primo piano")
	var vuoti := 0
	for i in (velo.pezzi_velo("p1") as Array).size():
		if String(velo.pezzi_velo("p1")[i][0]).begins_with("vuoto:"):
			vuoti += 1
	ok(vuoti >= 3, "al primo piano i vuoti (cortile, sala comune) sono velati alla quota del pavimento (%d)" % vuoti)


## attivo = false: tutto com'era.
func _spento() -> void:
	print("\n— spento")
	await _in_fondo_c4()
	await _metti("pt", 31.0, 6.0)
	ok(not _disegnato(_corpo_ag()), "acceso: l'agente nella sala comune non si vede")
	var prima := _fotografa_visible()
	velo.attivo = false
	await _fotogrammi(4)
	_controlla_visible("spento", prima)
	var giusti := 0
	var sbagliati := []
	for c: Node3D in _corpi():
		if not c.visible:
			continue
		var atteso: int = Visibilita.CONTENUTO[Visibilita.piano_di(c.position.y + 0.35)]
		if _strati(c) == [atteso]:
			giusti += 1
		else:
			sbagliati.append(_strati(c))
	ok(sbagliati.is_empty(), "spento: ogni corpo ha lo strato del suo piano (%d giusti, sbagliati %s)" % [giusti, sbagliati.slice(0, 5)])
	ok(_disegnato(_corpo_ag()), "l'agente nella sala comune si vede")
	ok(_oggetti_veli() == 0, "nessun velo (%d)" % _oggetti_veli())
	velo.attivo = true
	await _fotogrammi(4)
	ok(not _disegnato(_corpo_ag()) and _oggetti_veli() == 1, "riacceso: di nuovo nascosto, di nuovo il velo")


static func _bit(m: int) -> String:
	var out := []
	for i in 20:
		if m & (1 << i):
			out.append(i + 1)
	return str(out)


func _fine() -> void:
	print("")
	print("prova_velo: " + ("tutto a posto" if errori.is_empty() else "%d errori" % errori.size()))
	for e in errori:
		print("  - " + e)
	get_tree().quit(0 if errori.is_empty() else 1)
