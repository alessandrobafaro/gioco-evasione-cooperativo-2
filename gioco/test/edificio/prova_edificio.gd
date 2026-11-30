extends SceneTree
## Prova senza schermo del modulo edificio. Uso: strumenti/prova.sh res://test/edificio/prova_edificio.gd
##
## 1. la scena si costruisce senza errori né avvisi, e in quanto tempo; quanti nodi, mesh, forme, luci;
## 2. per ogni piano, campionando la pianta sulla griglia della simulazione (25 cm, a due altezze), la collisione
##    dei muri coincide con muri, finestre e vetri di piante.json; le porte chiuse fermano, aperte lasciano passare;
## 3. apri_per richiude da sola;
## 4. una capsula come il Giocatore sale e scende davvero ogni collegamento (scale e montacarichi);
## 5. via 1: giù dallo scivolo nel sotterraneo; dalla botola al cunicolo, alla portineria, all'atrio, al portone e
##    sulla strada (con le porte aperte); il ramo del tombino; un oggetto lanciato nello scivolo finisce sul carrello.
## Esce con 0 se va tutto bene.

const Capsula = preload("res://test/edificio/capsula_prova.gd")
const R = preload("res://src/edificio/rettangoli.gd")

const CATEGORIE_PIANTA := ["muro", "finestra", "porta"]
const MARGINE := 0.03

var edificio  # Edificio (senza tipo: con -s gli autoload non ci sono ancora quando si compila)
var fallite: Array[String] = []
var registro := Registro.new()


class Registro extends Logger:
	var errori: Array[String] = []
	var avvisi: Array[String] = []
	var _m := Mutex.new()

	func _log_error(funzione: String, file: String, riga: int, codice: String, motivo: String, _n: bool, tipo: int, _b: Array[ScriptBacktrace]) -> void:
		_m.lock()
		var testo := "%s (%s:%d %s)" % [motivo if motivo != "" else codice, file.get_file(), riga, funzione]
		if tipo == ERROR_TYPE_WARNING:
			avvisi.append(testo)
		else:
			errori.append(testo)
		_m.unlock()

	func _log_message(_messaggio: String, _errore: bool) -> void:
		pass


func _initialize() -> void:
	_via()


func _mondo() -> Node:
	return root.get_node("Mondo")


func _verifica(cond: bool, testo: String) -> void:
	print(("  ok    " if cond else "  NO    ") + testo)
	if not cond:
		fallite.append(testo)


func _via() -> void:
	await process_frame
	# chi si blocca non deve bloccare la prova
	create_timer(420.0, true, true).timeout.connect(func():
		print("TEMPO SCADUTO")
		quit(3))
	OS.add_logger(registro)
	print("== costruzione")
	var t0 := Time.get_ticks_usec()
	edificio = (load("res://scene/edificio.tscn") as PackedScene).instantiate()
	root.add_child(edificio)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	await physics_frame
	await physics_frame
	OS.remove_logger(registro)
	print("  tempo di costruzione: %.0f ms (in _ready %.0f ms)" % [ms, edificio.tempo_costruzione_ms])
	for e in registro.errori:
		print("  errore: ", e)
	for a in registro.avvisi:
		print("  avviso: ", a)
	_verifica(registro.errori.is_empty(), "nessun errore durante la costruzione (%d)" % registro.errori.size())
	_verifica(registro.avvisi.is_empty(), "nessun avviso durante la costruzione (%d)" % registro.avvisi.size())
	_verifica(ms < 5000.0, "costruzione in meno di 5 s")
	_conta()
	print("== muri contro piante.json")
	for piano in ["s", "pt", "p1", "t"]:
		_confronta_pianta(piano)
	print("== porte")
	await _prova_porte()
	print("== collegamenti e via 1")
	await _prova_percorsi()
	print("")
	if fallite.is_empty():
		print("TUTTO A POSTO")
	else:
		print("FALLITE: %d" % fallite.size())
		for f in fallite:
			print("  - ", f)
	edificio.queue_free()
	await process_frame
	await process_frame
	quit(0 if fallite.is_empty() else 1)


func _conta() -> void:
	var nodi := 0
	var mesh := 0
	var superfici := 0
	var triangoli := 0
	var forme := 0
	var luci := 0
	var corpi := 0
	var pila: Array[Node] = [edificio]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		nodi += 1
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			mesh += 1
			var me: Mesh = (n as MeshInstance3D).mesh
			superfici += me.get_surface_count()
			for i in me.get_surface_count():
				triangoli += me.surface_get_array_index_len(i) / 3
		if n is CollisionShape3D:
			forme += 1
		if n is CollisionObject3D:
			corpi += 1
		if n is Light3D:
			luci += 1
		pila.append_array(n.get_children())
	print("  nodi %d, MeshInstance3D %d (superfici, cioè chiamate di disegno al più: %d), triangoli %d" % [nodi, mesh, superfici, triangoli])
	print("  corpi di collisione %d, forme %d, luci %d (accese di giorno %d), porte %d, telecamere %d" % [corpi, forme, luci, edificio.statistiche.get("luci", 0), edificio.porte().size(), get_nodes_in_group("telecamere").size()])
	var attese := 5          # botole del sotterraneo e della portineria, tombino, due sportelli dello scivolo
	for piano in ["s", "pt", "p1", "t"]:
		for o in _pianta(piano)["aperture"]:
			if o["k"] in ["d", "bd", "g", "r"]:
				attese += 1
	_verifica(edificio.porte().size() == attese, "una Porta per ogni d, bd, g, r delle piante, più botole e sportelli (%d su %d)" % [edificio.porte().size(), attese])
	var n_cam := 0
	for p in ["s", "pt", "p1", "t"]:
		n_cam += (_mondo().piante["piani"][p]["telecamere"] as Array).size() if not _mondo().piante.is_empty() else 0
	_verifica(get_nodes_in_group("telecamere").size() == n_cam, "una telecamera per ogni voce di piante.json (%d)" % n_cam)
	for id in ["s:botola", "pt:botola", "pt:tombino", "pt:scivolo", "p1:scivolo", "pt:17", "pt:95", "s:7"]:
		_verifica(edificio.porta(id) != null, "c'è la porta %s" % id)


## Che cosa c'è nel punto (categorie dei corpi toccati, solo strato MONDO).
func _categorie(p: Vector3) -> Array:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = 1
	q.collide_with_areas = false
	var out := []
	for r in edificio.get_world_3d().direct_space_state.intersect_point(q, 32):
		var c: Object = r["collider"]
		out.append(c.get_meta("categoria", "?") if c else "?")
	return out


func _pianta(piano: String) -> Dictionary:
	var piante: Dictionary = _mondo().piante
	if piante.is_empty():
		piante = JSON.parse_string(FileAccess.get_file_as_string("res://dati/piante.json"))
	return piante["piani"][piano]


func _confronta_pianta(piano: String) -> void:
	var pi := _pianta(piano)
	var q: float = {"s": -3.5, "pt": 0.0, "p1": 3.5, "t": 7.0}[piano]
	var muri: Array = []
	for m in pi["muri"]:
		var r := R.da_array(m)
		# sui tetti il muro di cinta (spesso 50) è quello del primo piano, che arriva a +7,00: lì non c'è
		if piano == "t" and absf(minf(r.size.x, r.size.y) - 0.5) < 0.01:
			continue
		muri.append(r)
	var finestre: Array = []
	var porte: Array = []
	var varchi: Array = []
	for o in pi["aperture"]:
		var t: float = o["t"]
		var r := Rect2(o["a"], o["c"] - t / 2, o["b"] - o["a"], t) if o["ax"] == "h" else Rect2(o["c"] - t / 2, o["a"], t, o["b"] - o["a"])
		match o["k"]:
			"w", "gl":
				finestre.append(r)
			"d", "bd", "g", "r":
				porte.append(r)
			_:
				varchi.append(r)
	var altezze := [0.5, 1.5] if piano != "t" else [0.5]
	var contati := {"muro": 0, "finestra": 0, "porta": 0, "libero": 0}
	var sbagliati := {"muro": 0, "finestra": 0, "porta": 0, "libero": 0}
	var esempi: Array = []
	var altro := {}
	for j in 176:
		for i in 216:
			var x := (i + 0.5) * 0.25
			var y := (j + 0.5) * 0.25
			if piano == "t" and x < 13.0 and y > 12.2:
				continue        # il tetto basso è al primo piano
			var tipo := _classe(x, y, muri, finestre, porte)
			if tipo == "":
				continue
			contati[tipo] += 1
			for h in altezze:
				var cat := _categorie(Vector3(x, q + h, y))
				var bene := false
				match tipo:
					"muro":
						bene = "muro" in cat
					"finestra":
						bene = "muro" in cat or "finestra" in cat
					"porta":
						bene = "porta" in cat or "muro" in cat
					"libero":
						bene = not ("muro" in cat or "finestra" in cat or "porta" in cat)
						for c in cat:
							altro[c] = altro.get(c, 0) + 1
				if not bene:
					sbagliati[tipo] += 1
					if esempi.size() < 6:
						esempi.append("%s (%.2f, %.2f) h%.1f %s" % [tipo, x, y, h, str(cat)])
	var tot := 0
	for k in sbagliati:
		tot += sbagliati[k]
	print("  %s: punti muro %d, finestra %d, porta %d, libero %d — discordanze %s" % [piano, contati["muro"], contati["finestra"], contati["porta"], contati["libero"], str(sbagliati)])
	if not altro.is_empty():
		print("      nei punti liberi della pianta ci sono anche (campioni per categoria): ", altro)
	for e in esempi:
		print("      es. ", e)
	_verifica(tot == 0, "piano %s: la collisione coincide con la pianta" % piano)


func _classe(x: float, y: float, muri: Array, finestre: Array, porte: Array) -> String:
	for r: Rect2 in muri:
		if R.contiene(r, x, y, MARGINE):
			return "muro"
	for r: Rect2 in finestre:
		if R.contiene(r, x, y, MARGINE):
			return "finestra"
	for r: Rect2 in porte:
		if R.contiene(r, x, y, MARGINE):
			return "porta"
	for l in [muri, finestre, porte]:
		for r: Rect2 in l:
			if R.contiene(r, x, y, -MARGINE):
				return ""          # sul bordo: non si giudica
	return "libero"


func _prova_porte() -> void:
	var porte: Dictionary = edificio.porte()
	var chiuse_ok := 0
	var aperte_ok := 0
	var male: Array = []
	for p in porte.values():
		_verifica_porta(p, true, male)
	for p in porte.values():
		p.imposta_subito(true)
	await physics_frame
	await physics_frame
	for p in porte.values():
		if _verifica_porta(p, false, male):
			aperte_ok += 1
	for p in porte.values():
		p.imposta_subito(false)
	await physics_frame
	await physics_frame
	for p in porte.values():
		if _verifica_porta(p, true, male):
			chiuse_ok += 1
	for m in male.slice(0, 8):
		print("      ", m)
	_verifica(chiuse_ok == porte.size(), "porte chiuse che fermano: %d su %d" % [chiuse_ok, porte.size()])
	_verifica(aperte_ok == porte.size(), "porte aperte che lasciano passare: %d su %d" % [aperte_ok, porte.size()])
	# animazione e chiusura automatica
	var p = edificio.porta("pt:95")
	var cambi := [0]
	p.cambiata.connect(func(_x): cambi[0] += 1)
	p.apri_per(0.6)
	_verifica(p.aperta, "apri_per apre subito")
	await create_timer(0.35).timeout
	var a_meta: float = p.progresso()
	await create_timer(1.6).timeout
	_verifica(not p.aperta and p.progresso() < 0.01, "apri_per richiude da sola (a metà era aperta al %.0f%%)" % (a_meta * 100))
	_verifica(cambi[0] == 2, "il segnale cambiata arriva all'apertura e alla chiusura (%d)" % cambi[0])
	# Rete: lo stato "porta/<id>" apre e chiude
	root.get_node("Rete").imposta_stato("porta/pt:17", true)
	_verifica(edificio.porta("pt:17").aperta, "Rete.imposta_stato(\"porta/pt:17\", true) apre il portone")
	root.get_node("Rete").imposta_stato("porta/pt:17", false)
	_verifica(not edificio.porta("pt:17").aperta, "e false lo richiude")
	var v = edificio.porta_vicina("pt", 50.0, 43.5, 1.0)
	_verifica(v != null and v.id == "pt:17", "porta_vicina trova il portone")


func _verifica_porta(p, chiusa: bool, male: Array) -> bool:
	var q: float = {"s": -3.5, "pt": 0.0, "p1": 3.5, "t": 7.0}[p.piano]
	var h := 1.0 if p.tipo != "botola" else -0.04
	var cat := _categorie(Vector3(p.centro.x, q + h, p.centro.y))
	var c: bool = "porta" in cat or p.tipo in cat
	if c != chiusa:
		male.append("%s (%s) %s: %s" % [p.id, p.tipo, "chiusa" if chiusa else "aperta", str(cat)])
		return false
	return true


func _capsula(nome: String, da: Vector3, tappe: Array, tempo_max: float = 60.0) -> CharacterBody3D:
	var c: CharacterBody3D = Capsula.new()
	c.name = "Capsula_" + nome.replace(" ", "_").replace(">", "_").replace(":", "_")
	c.nome = nome
	c.tappe = tappe
	c.tempo_max = tempo_max
	root.add_child(c)
	c.global_position = da + Vector3(0, 0.05, 0)
	return c


func _prova_percorsi() -> void:
	# più veloce del vero, con lo stesso passo di fisica (1/60 di secondo simulato)
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 16
	Engine.time_scale = 4.0
	var capsule: Array = []
	var collegamenti: Array = _mondo().piante.get("collegamenti", []) if not _mondo().piante.is_empty() else JSON.parse_string(FileAccess.get_file_as_string("res://dati/piante.json"))["collegamenti"]
	for l in collegamenti:
		if l["id"] == "MC":
			continue
		var piani: Array = ["s", "pt", "p1", "t"].filter(func(p): return (l["piani"] as Dictionary).has(p))
		for i in piani.size() - 1:
			for verso in [[piani[i], piani[i + 1]], [piani[i + 1], piani[i]]]:
				var linea: PackedVector3Array = edificio.percorso_collegamento(l["id"], verso[0], verso[1])
				if linea.size() < 2:
					_verifica(false, "%s %s>%s: percorso_collegamento vuoto" % [l["id"], verso[0], verso[1]])
					continue
				var tappe := []
				for p in linea:
					tappe.append({"p": p})
				var c := _capsula("%s %s>%s" % [l["id"], verso[0], verso[1]], linea[0], tappe.slice(1))
				c.set_meta("arrivo", linea[linea.size() - 1])
				capsule.append(c)
	# via 1
	var porte := ["s:botola", "pt:botola", "pt:95", "pt:17", "pt:tombino", "s:8", "pt:80"]
	for id in porte:
		edificio.porta(id).imposta_subito(true)
	await physics_frame
	await physics_frame
	var pioli := {}
	for s in edificio.scale_a_pioli():
		pioli[s["id"]] = s
	var pp: Dictionary = pioli["botola_portineria"]
	var cunicolo := _capsula("via 1: botola > cunicolo > portineria > atrio > portone > strada", Vector3(11.75, -3.5, 36.1), [
		{"p": Vector3(11.75, -3.5, 35.0), "raggio": 0.08},
		{"aspetta": 1.0},
		{"p": Vector3(12.7, -5.8, 35.15)},
		{"p": Vector3(48.2, -5.8, 35.15)},
		{"p": Vector3(pp["basso"].x, -5.8, 35.0), "raggio": 0.08},
		{"pioli": pp["basso"], "cima": pp["alto"]},
		{"p": Vector3(48.2, 0.0, 35.9)},
		{"p": Vector3(48.65, 0.0, 37.9)},
		{"p": Vector3(48.65, 0.0, 39.4)},
		{"p": Vector3(49.8, 0.0, 42.9)},
		{"p": Vector3(50.0, 0.0, 44.0)},
		{"p": Vector3(50.0, 0.0, 47.0)},
	], 120.0)
	cunicolo.set_meta("arrivo", Vector3(50.0, -0.16, 47.0))
	capsule.append(cunicolo)
	var strada := [false]
	edificio.giocatore_in_strada.connect(func(corpo): if corpo == cunicolo: strada[0] = true)
	var pt: Dictionary = pioli["tombino_cortile"]
	var tombino := _capsula("via 1: ramo del tombino fino al cortile", Vector3(27.0, -5.8, 35.1), [
		{"p": Vector3(27.0, -5.8, 33.5)},
		{"p": Vector3(pt["basso"].x, -5.8, pt["basso"].z), "raggio": 0.08},
		{"pioli": pt["basso"], "cima": pt["alto"]},
		{"p": Vector3(27.0, 0.0, 29.6)},
	], 60.0)
	tombino.set_meta("arrivo", Vector3(27.0, 0.0, 29.6))
	capsule.append(tombino)
	var scivolo := _capsula("via 1: giù dallo scivolo nel sotterraneo", edificio.punto("scivolo_dentro_pt"), [{"aspetta": 2.5}], 20.0)
	scivolo.set_meta("arrivo", edificio.punto("scivolo_arrivo"))
	capsule.append(scivolo)
	# un oggetto lanciato nello scivolo: il becco lo manda sul carrello
	var ogg := RigidBody3D.new()
	ogg.collision_layer = 16
	ogg.collision_mask = 1 | 16
	var fs := CollisionShape3D.new()
	var sf := SphereShape3D.new()
	sf.radius = 0.12
	fs.shape = sf
	ogg.add_child(fs)
	root.add_child(ogg)
	ogg.global_position = edificio.punto("scivolo_bocca_pt") + Vector3(0.7, 0.0, 0.0)
	# montacarichi: sale e scende con la capsula sopra
	var mc = edificio.montacarichi()
	var linea_mc: PackedVector3Array = edificio.percorso_collegamento("MC", "pt", "s")
	var cmc := _capsula("MC pt>s", linea_mc[0], [{"p": linea_mc[1]}, {"aspetta": 17.0}, {"p": linea_mc[3] + Vector3(0, -3.5, 0)}], 40.0)
	cmc.set_meta("arrivo", Vector3(linea_mc[3].x, -3.5, linea_mc[3].z))
	capsule.append(cmc)
	await create_timer(3.0).timeout
	mc.vai("s")
	# aspetta che finiscano tutte
	var t := 0.0
	while t < 130.0:
		var tutte := true
		for c in capsule:
			if not c.concluso:
				tutte = false
		if tutte:
			break
		await create_timer(0.5).timeout
		t += 0.5 * Engine.time_scale
	Engine.time_scale = 1.0
	for c in capsule:
		var arrivo: Vector3 = c.get_meta("arrivo")
		var pos: Vector3 = c.global_position
		var vicino := Vector2(pos.x - arrivo.x, pos.z - arrivo.z).length() < 0.7 and absf(pos.y - arrivo.y) < 0.4
		var testo := "%s: arrivata a %s (attesa %s) in %.1f s" % [c.nome, pos.snapped(Vector3.ONE * 0.01), arrivo.snapped(Vector3.ONE * 0.01), c.tempo]
		if not c.concluso:
			testo += " — non ha finito"
		elif not c.ok:
			testo += " — " + c.motivo
		_verifica(c.concluso and c.ok and vicino, testo)
	_verifica(strada[0], "chi esce dal portone fa scattare Edificio.giocatore_in_strada")
	var po: Vector3 = ogg.global_position
	_verifica(po.y < -2.5 and po.x < 9.75, "un oggetto lanciato nello scivolo esce dal becco verso il carrello (%s)" % po.snapped(Vector3.ONE * 0.01))
	_verifica(mc.piano == "s", "il montacarichi è arrivato giù")
	# e risale con una capsula sopra
	var linea_su: PackedVector3Array = edificio.percorso_collegamento("MC", "s", "pt")
	Engine.time_scale = 4.0
	var csu := _capsula("MC s>pt", linea_su[0], [{"p": linea_su[1]}, {"aspetta": 17.0}, {"p": linea_su[3]}], 40.0)
	await create_timer(3.0).timeout
	mc.vai("pt")
	while not csu.concluso:
		await create_timer(0.5).timeout
	Engine.time_scale = 1.0
	var pos: Vector3 = csu.global_position
	_verifica(csu.ok and Vector2(pos.x - linea_su[3].x, pos.z - linea_su[3].z).length() < 0.7 and absf(pos.y) < 0.4, "MC s>pt: arrivata a %s (attesa %s) %s" % [pos.snapped(Vector3.ONE * 0.01), linea_su[3], csu.motivo])
	_verifica(mc.piano == "pt", "il montacarichi è tornato su")
