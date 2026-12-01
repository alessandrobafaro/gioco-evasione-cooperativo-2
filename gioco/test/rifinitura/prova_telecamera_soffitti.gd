extends Node
## Prova della telecamera del giocatore sotto quello che pende dai soffitti (condotti, ventole, plafoniere,
## controsoffitti, bocchette, lampade, telecamere a muro), nella partita vera, senza schermo.
##
## Il giudice sono i triangoli VERI che si disegnano (le mesh fuse dei piani, le ventole, le telecamere a muro), non le
## scatole che la telecamera usa: la prova li copia in forme di collisione su uno strato che nient'altro guarda
## (STRATO_PROVA) e tiene quelli della fascia del soffitto, da 2,20 a 3,25 m sopra il pavimento di ogni piano (lì ci
## sono condotti, ventole, plafoniere, controsoffitti, rilevatori, bocchette, lampade d'emergenza e la faccia di
## sotto dei solai; non i muri, che arrivano fino a terra).
## 1. Il personaggio messo in tutte le stanze e i corridoi coperti dei tre piani (una griglia, dove ci sta in piedi),
##    la telecamera girata in 8 direzioni, 3 inclinazioni e 2 distanze: fra la telecamera e la testa (e il petto) del
##    personaggio non ci deve essere nessun triangolo della fascia, e la telecamera non ci deve stare addosso (a meno di
##    8 cm: il suo piano vicino lo taglierebbe).
## 2. Camminate con la telecamera che segue (girandola, alzandola e allontanandola piano), nei corridoi e nelle sale
##    con i condotti: la stessa cosa a ogni fotogramma.
## 3. Il punto del collaudo (corridoio di servizio nord): la telecamera resta lontana dal personaggio, sotto il condotto.
## 4. Le scatole della telecamera sono solo sue: nessun altro strato, e né i giocatori né lo sguardo le guardano.
## Nella fascia ci sono anche cose che non sono del soffitto: il fondo delle rampe delle scale (più spesso della loro
## collisione) e l'arrivo dello scivolo della biancheria (un dito più largo del suo condotto di collisione). Quello che
## la telecamera tocca lì (nell'ingombro delle scale e attorno allo scivolo) si stampa ma non fa fallire la prova.
## Uso: strumenti/prova.sh res://test/rifinitura/prova_telecamera_soffitti.tscn [-- --passo 1.0]

const Via1Edificio := preload("res://src/edificio/via1.gd")
const SALTA := ["cortile", "tetto_basso", "tetto_a", "tetto_c", "tetto_d", "altana_no", "altana_se"]   # come soffitti.gd
const STRATO_PROVA := 1 << 19
const BANDA_DA := 2.2
const BANDA_A := 3.25
const IMBARDATE := 8
const BECCHEGGI := [-0.1, -0.45, -0.95]
# le distanze della telecamera (quella iniziale e la massima della rotella) e le misure del corpo vanno con la statura
# delle persone (Mondo.SCALA_PERSONE): si prendono dalla telecamera e dal giocatore (erano 2,6 e 4,5 m, 0,6 e 1,2 m)
const DISTANZE := [TelecameraGiocatore.DISTANZA_INIZIALE, TelecameraGiocatore.DISTANZA_MAX]
const DT := 1.0 / 60.0
const ADDOSSO := 0.6 * Giocatore.STATURA   # m dalla testa: la telecamera è «schiacciata» sul personaggio
const PETTO := 1.2 * Giocatore.STATURA     # il secondo punto del corpo che la telecamera deve vedere

var errori: PackedStringArray = []
var g: Giocatore
var rig: TelecameraGiocatore
var edificio: Node3D
var spazio: PhysicsDirectSpaceState3D
var passo := 1.2
var _ray := PhysicsRayQueryParameters3D.new()
var _sfera := PhysicsShapeQueryParameters3D.new()
var _piedi := PhysicsShapeQueryParameters3D.new()
var _gruppi: Dictionary = {}           # RID del corpo → nome del gruppo di triangoli
var _fuori: Dictionary = {}            # piano → [Rect2] zone che non sono del soffitto (scale, scivolo)
var violazioni: Array = []             # del soffitto: { dove, cosa, gruppo, quota, camera, punto }
var altre: Array = []                  # nelle zone di scale e scivolo
var per_stanza: Dictionary = {}        # "piano:stanza" → violazioni
var prove := 0
var schiacciate := 0                   # inquadrature con la telecamera a meno di ADDOSSO dalla testa
var tempo_us := 0


func ok(cond: bool, cosa: String) -> void:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)


func aspetta(secondi: float) -> void:
	await get_tree().create_timer(secondi).timeout


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--passo")
	if i >= 0 and i + 1 < args.size():
		passo = float(args[i + 1])
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await aspetta(0.5)
	edificio = partita.get_node("Edificio")
	g = partita.get_node("Giocatori/A")
	rig = TelecameraGiocatore.di()
	ok(g != null and rig != null and g.controllato_da_me(), "c'è A con la telecamera")
	# da qui in poi personaggio e telecamera li muove la prova
	g.set_physics_process(false)
	g.set_process(false)
	rig.set_process(false)
	var t0 := Time.get_ticks_msec()
	var n := _copia_triangoli()
	print("  triangoli della fascia del soffitto copiati: %d (in %d ms)" % [n, Time.get_ticks_msec() - t0])
	_zone_fuori()
	for k in 3:
		await get_tree().physics_frame
	spazio = edificio.get_world_3d().direct_space_state
	_ray.collision_mask = STRATO_PROVA
	_ray.hit_back_faces = true
	_ray.hit_from_inside = true
	var s := SphereShape3D.new()
	s.radius = 0.08            # il piano vicino della camera (0,05 m, 70°) sta in una sfera di 0,07 m
	_sfera.shape = s
	_sfera.collision_mask = STRATO_PROVA
	var c := CylinderShape3D.new()
	c.radius = Giocatore.RAGGIO
	c.height = Giocatore.ALTEZZA - 0.1
	_piedi.shape = c
	_piedi.collision_mask = Mondo.STRATO_MONDO

	_strati()
	print("== il punto del collaudo")
	_punto_del_collaudo()
	print("== la telecamera in tutte le stanze (griglia da %.1f m, %d direzioni × %d inclinazioni × %d distanze)" % [passo, IMBARDATE, BECCHEGGI.size(), DISTANZE.size()])
	t0 = Time.get_ticks_msec()
	var punti := 0
	for piano in ["s", "pt", "p1"]:
		var prima := violazioni.size()
		var pp := 0
		for st in Mondo.pianta(piano).get("stanze", []):
			if String(st["id"]) in SALTA:
				continue
			pp += _stanza(piano, st)
		punti += pp
		print("  %s: %d posti, %d inquadrature con qualcosa del soffitto davanti" % [piano, pp, violazioni.size() - prima])
	var ms := Time.get_ticks_msec() - t0
	print("  %d posti, %d passi della telecamera in %d ms (%.3f ms l'uno); telecamera a meno di %.1f m dalla testa: %d volte" % [
		punti, prove, ms, tempo_us / 1000.0 / maxi(prove, 1), ADDOSSO, schiacciate])
	var statiche := violazioni.size()
	_racconta(violazioni, 0, true)
	if not altre.is_empty():
		print("  nelle scale e allo scivolo (non del soffitto, non conta): %d" % altre.size())
		_racconta(altre, 0, false)
	ok(statiche == 0, "da nessun posto e in nessuna direzione la telecamera ha davanti qualcosa del soffitto (%d)" % statiche)
	print("== camminate con la telecamera che segue")
	var camminate := [
		["s", "corridoio di servizio verso sud", [Vector2(11.8, 4.6), Vector2(11.8, 33.2)]],
		["s", "corridoio di servizio verso nord, rasente il condotto", [Vector2(11.25, 33.2), Vector2(11.25, 4.6)]],
		["s", "lavanderia", [Vector2(1.0, 12.8), Vector2(9.6, 12.8), Vector2(9.6, 23.2), Vector2(1.0, 23.2), Vector2(1.0, 12.8)]],
		["pt", "sala comune", [Vector2(14.0, 6.0), Vector2(40.0, 6.0), Vector2(40.0, 4.6), Vector2(14.0, 4.6)]],
		["pt", "dalla sala comune al nodo ovest", [Vector2(16.0, 4.4), Vector2(11.8, 4.4), Vector2(11.8, 11.5)]],
		["pt", "corridoio dell'Ala B", [Vector2(11.8, 12.6), Vector2(11.8, 33.4)]],
		["pt", "corridoio dell'Ala D", [Vector2(13.6, 35.2), Vector2(40.4, 35.2)]],
		["pt", "mensa e cucina", [Vector2(1.0, 13.0), Vector2(9.5, 13.0), Vector2(9.5, 21.0), Vector2(5.5, 21.0)]],
		["pt", "officina", [Vector2(14.0, 37.2), Vector2(25.2, 37.2), Vector2(25.2, 43.0)]],
		["p1", "ballatoi", [Vector2(14.0, 4.5), Vector2(40.0, 4.5)]],
		["p1", "corridoio degli uffici", [Vector2(13.6, 35.2), Vector2(48.8, 35.2)]],
	]
	var prima_c := violazioni.size()
	for cm in camminate:
		_cammina(cm[0], cm[1], cm[2])
	_racconta(violazioni, prima_c, false)
	ok(violazioni.size() == prima_c, "camminando, a nessun fotogramma la telecamera ha davanti qualcosa del soffitto (%d)" % (violazioni.size() - prima_c))
	print("")
	print("prova_telecamera_soffitti: " + ("tutto a posto" if errori.is_empty() else "%d errori" % errori.size()))
	get_tree().quit(0 if errori.is_empty() else 1)


## Copia i triangoli disegnati della fascia del soffitto di ogni piano in forme di collisione sullo strato della prova:
## un corpo per gruppo (mesh fuse, ventole, telecamere a muro), per dire che cosa si è trovato davanti.
func _copia_triangoli() -> int:
	var quote: Array[float] = []
	for p in ["s", "pt", "p1"]:
		quote.append(float(Mondo.QUOTA[p]))
	var gruppi := {"mesh fuse dei piani": "Struttura", "ventole ed estrattori": "Soffitti", "telecamere a muro": "Telecamere"}
	var totale := 0
	for nome in gruppi:
		var facce := PackedVector3Array()
		for piano in ["s", "pt", "p1", "t"]:
			var radice := edificio.get_node_or_null("Piano_%s/%s" % [piano, gruppi[nome]])
			if radice == null:
				continue
			for mi in [radice] + radice.find_children("*", "MeshInstance3D", true, false):
				if not (mi is MeshInstance3D) or (mi as MeshInstance3D).mesh == null:
					continue
				var xf := (mi as MeshInstance3D).global_transform
				var f := (mi as MeshInstance3D).mesh.get_faces()
				for k in range(0, f.size(), 3):
					var a := xf * f[k]
					var b := xf * f[k + 1]
					var c := xf * f[k + 2]
					var lo := minf(a.y, minf(b.y, c.y))
					var hi := maxf(a.y, maxf(b.y, c.y))
					for q in quote:
						if lo >= q + BANDA_DA and hi <= q + BANDA_A:
							facce.append(a)
							facce.append(b)
							facce.append(c)
							break
		if facce.is_empty():
			continue
		var corpo := StaticBody3D.new()
		corpo.name = "ProvaSoffitto_" + String(gruppi[nome])
		corpo.collision_layer = STRATO_PROVA
		corpo.collision_mask = 0
		var forma := ConcavePolygonShape3D.new()
		forma.backface_collision = true
		forma.set_faces(facce)
		var cs := CollisionShape3D.new()
		cs.shape = forma
		corpo.add_child(cs)
		add_child(corpo)
		_gruppi[corpo.get_rid()] = nome
		totale += facce.size() / 3
		print("  %s: %d triangoli" % [nome, facce.size() / 3])
	return totale


## Le zone che non sono del soffitto: l'ingombro delle scale e del montacarichi (piante.json, collegamenti; più 40 cm
## per i corrimano sui muri della tromba) e l'arrivo dello scivolo nel sotterraneo, con il becco verso ovest.
func _zone_fuori() -> void:
	for p in ["s", "pt", "p1"]:
		_fuori[p] = []
	for col in Mondo.piante.get("collegamenti", []):
		var r: Array = col["ingombro"]
		for p in (col["piani"] as Dictionary):
			if _fuori.has(p):
				(_fuori[p] as Array).append(Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])).grow(0.4))
	var asse: Vector2 = Via1Edificio.ASSE
	(_fuori["s"] as Array).append(Rect2(asse.x - 1.5, asse.y - 0.65, 2.15, 1.3))


func _fuori_dal_soffitto(piano: String, punto: Vector3) -> bool:
	for r: Rect2 in _fuori.get(piano, []):
		if r.has_point(Vector2(punto.x, punto.z)):
			return true
	return false


## Le scatole della telecamera sono sullo strato suo e basta; giocatori, sguardo e nomi non lo guardano.
func _strati() -> void:
	var forme := 0
	var solo_sue := true
	for corpo in edificio.find_children("*", "CollisionObject3D", true, false):
		var co := corpo as CollisionObject3D
		if co.collision_layer & Mondo.STRATO_TELECAMERA:
			if co.collision_layer != Mondo.STRATO_TELECAMERA or co.collision_mask != 0:
				solo_sue = false
			for f in co.get_children():
				if f is CollisionShape3D:
					forme += 1
	ok(forme > 0, "%d scatole della telecamera (strato %d)" % [forme, Mondo.STRATO_TELECAMERA])
	ok(solo_sue, "le scatole della telecamera non stanno su nessun altro strato")
	ok(g.collision_mask & Mondo.STRATO_TELECAMERA == 0, "il corpo del giocatore non le urta (maschera %d)" % g.collision_mask)
	ok(TelecameraGiocatore.OSTACOLI & Mondo.STRATO_TELECAMERA != 0 and TelecameraGiocatore.OSTACOLI & Mondo.STRATO_MONDO != 0,
		"la telecamera guarda il mondo e le sue scatole")
	ok(Mondo.STRATO_TELECAMERA & (Mondo.STRATO_VISTA | Mondo.STRATO_GIOCATORI | Mondo.STRATO_PNG | Mondo.STRATO_INTERAGIBILI | Mondo.STRATO_OGGETTI) == 0,
		"lo strato della telecamera è nuovo: non è quello della vista, dei corpi, degli interagibili o degli oggetti")


## Il personaggio del collaudo nel corridoio di servizio (x 11,8, y 10, verso sud, telecamera dietro come all'inizio).
func _punto_del_collaudo() -> void:
	for d in DISTANZE:
		var r := _inquadra("s", Vector2(11.8, 10.0), atan2(0.0, -1.0), -0.35, d)
		var cam := rig.camera.global_position
		var testa := g.global_position + Vector3.UP * g.altezza_occhi()
		ok(r.is_empty(), "corridoio di servizio nord, distanza voluta %.1f: niente del soffitto davanti%s" % [d, "" if r.is_empty() else " (%s)" % r["gruppo"]])
		ok(cam.distance_to(testa) > 1.6 * Giocatore.STATURA, "e la telecamera resta lontana dal personaggio (%.2f m dalla testa, a %.2f m da terra)" % [cam.distance_to(testa), cam.y - Mondo.QUOTA["s"]])


## Tutti i posti di una stanza: una griglia dentro la stanza, dove il personaggio ci sta in piedi su un pavimento.
func _stanza(piano: String, st: Dictionary) -> int:
	var r: Array = st["r"]
	var m := Giocatore.RAGGIO + 0.12
	var x0 := float(r[0]) + m
	var x1 := float(r[2]) - m
	var y0 := float(r[1]) + m
	var y1 := float(r[3]) - m
	if x1 < x0 or y1 < y0:
		return 0
	var nx := ceili((x1 - x0) / passo) + 1
	var ny := ceili((y1 - y0) / passo) + 1
	var n := 0
	for i in nx:
		for j in ny:
			var p := Vector2(lerpf(x0, x1, float(i) / maxi(nx - 1, 1)) if nx > 1 else (x0 + x1) * 0.5,
					lerpf(y0, y1, float(j) / maxi(ny - 1, 1)) if ny > 1 else (y0 + y1) * 0.5)
			if not _ci_sta(piano, p):
				continue
			n += 1
			for k in IMBARDATE:
				var imb := TAU * k / IMBARDATE
				for b in BECCHEGGI:
					for d in DISTANZE:
						var v := _inquadra(piano, p, imb, b, d, String(st["id"]))
						if not v.is_empty():
							var chiave := "%s:%s" % [piano, st["id"]]
							per_stanza[chiave] = int(per_stanza.get(chiave, 0)) + 1
	return n


## Il personaggio ci sta in piedi (niente muri, arredi, ringhiere) e sotto ha un pavimento alla quota del piano?
func _ci_sta(piano: String, p: Vector2) -> bool:
	var q := float(Mondo.QUOTA[piano])
	_piedi.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, q + Giocatore.ALTEZZA * 0.5 + 0.05, p.y))
	if not spazio.intersect_shape(_piedi, 1).is_empty():
		return false
	var giu := PhysicsRayQueryParameters3D.create(Vector3(p.x, q + 0.5, p.y), Vector3(p.x, q - 0.4, p.y), Mondo.STRATO_MONDO)
	var hit := spazio.intersect_ray(giu)
	return not hit.is_empty() and absf(float(hit["position"].y) - q) < 0.08


## Mette il personaggio (piedi a terra) e la telecamera (imbardata, beccheggio, distanza voluta), fa due passi della
## telecamera e guarda. Restituisce la violazione del soffitto (vuoto se non ce n'è).
func _inquadra(piano: String, p: Vector2, imb: float, becc: float, dist: float, stanza: String = "") -> Dictionary:
	var pos := Mondo.a_mondo(piano, p.x, p.y)
	rig.imbardata = imb
	rig.beccheggio = becc
	rig.distanza = dist
	g.teletrasporta(pos, imb)
	var t := Time.get_ticks_usec()
	rig.aggiorna(DT)
	rig.aggiorna(DT)
	tempo_us += Time.get_ticks_usec() - t
	prove += 2
	if rig.camera.global_position.distance_to(pos + Vector3.UP * g.altezza_occhi()) < ADDOSSO:
		schiacciate += 1
	return _controlla("%s %s (%.1f, %.1f) imb %.0f° becc %.2f dist %.1f" % [piano, stanza, p.x, p.y, rad_to_deg(imb), becc, dist], piano)


## Fra la telecamera e la testa, e fra la telecamera e il petto, c'è un triangolo della fascia del soffitto? La
## telecamera ci sta addosso (il suo piano vicino lo taglia)?
func _controlla(dove: String, piano: String) -> Dictionary:
	var cam := rig.camera.global_position
	var q := float(Mondo.QUOTA[piano])
	for h in [g.altezza_occhi(), PETTO]:
		_ray.from = cam
		_ray.to = g.global_position + Vector3.UP * h
		var hit := spazio.intersect_ray(_ray)
		if not hit.is_empty():
			return _violazione(dove, piano, "fra la telecamera e %s" % ("la testa" if h > 1.3 else "il petto"), hit["rid"], float(hit["position"].y) - q, cam.y - q, hit["position"])
	_sfera.transform = Transform3D(Basis.IDENTITY, cam)
	var dentro := spazio.intersect_shape(_sfera, 1)
	if not dentro.is_empty():
		return _violazione(dove, piano, "addosso alla telecamera", dentro[0]["rid"], NAN, cam.y - q, cam)
	return {}


func _violazione(dove: String, piano: String, cosa: String, rid: RID, quota: float, quota_cam: float, punto: Vector3) -> Dictionary:
	var v := {"dove": dove, "cosa": cosa, "gruppo": _gruppi.get(rid, "?"), "quota": quota, "camera": quota_cam, "punto": punto}
	if _fuori_dal_soffitto(piano, punto):
		altre.append(v)
		return {}
	violazioni.append(v)
	return v


func _racconta(lista: Array, da: int, per_stanze: bool) -> void:
	var gruppi := {}
	for k in range(da, lista.size()):
		var v: Dictionary = lista[k]
		gruppi[v["gruppo"]] = int(gruppi.get(v["gruppo"], 0)) + 1
		if k - da < 20:
			var quota := "" if is_nan(float(v["quota"])) else " a %.2f m" % v["quota"]
			print("    %s: %s, %s%s (telecamera a %.2f m; punto %s)" % [v["dove"], v["cosa"], v["gruppo"], quota, v["camera"], v["punto"]])
	if lista.size() > da:
		print("    per gruppo: %s" % gruppi)
		if per_stanze:
			var chiavi := per_stanza.keys()
			chiavi.sort_custom(func(a, b) -> bool: return per_stanza[a] > per_stanza[b])
			var righe := PackedStringArray()
			for k in chiavi.slice(0, 15):
				righe.append("%s %d" % [k, per_stanza[k]])
			print("    per stanza: %s" % ", ".join(righe))


## Il personaggio cammina lungo i punti (al passo), girandosi dove va; la telecamera lo segue e intanto la si gira e
## la si inclina piano (come un mouse), con la distanza voluta che va e viene. Si guarda a ogni fotogramma.
func _cammina(piano: String, nome: String, punti: Array) -> void:
	var prima := violazioni.size()
	var q := float(Mondo.QUOTA[piano])
	var pos := Vector3(punti[0].x, q, punti[0].y)
	var t := 0.0
	var fotogrammi := 0
	var vicina := 0
	g.teletrasporta(pos, 0.0)
	for k in range(1, punti.size()):
		var verso := Vector3(punti[k].x, q, punti[k].y)
		while pos.distance_to(verso) > 0.02:
			var passo_ora := minf(Giocatore.VELOCITA_PASSO * DT, pos.distance_to(verso))
			var dir := (verso - pos).normalized()
			pos += dir * passo_ora
			t += DT
			var giro := atan2(-dir.x, -dir.z)
			g.global_position = pos
			g.rotation.y = giro
			g.figura().global_position = pos
			g.figura().rotation.y = giro
			rig.imbardata = wrapf(giro + 0.9 * sin(t * 0.7), -PI, PI)
			rig.beccheggio = lerpf(-0.05, -1.0, 0.5 + 0.5 * sin(t * 0.43))
			rig.distanza = lerpf(1.8 * Giocatore.STATURA, TelecameraGiocatore.DISTANZA_MAX, 0.5 + 0.5 * sin(t * 0.29))
			var t0 := Time.get_ticks_usec()
			rig.aggiorna(DT)
			tempo_us += Time.get_ticks_usec() - t0
			fotogrammi += 1
			if rig.camera.global_position.distance_to(pos + Vector3.UP * g.altezza_occhi()) < ADDOSSO:
				vicina += 1
			_controlla("%s %s t %.1f s (%.1f, %.1f)" % [piano, nome, t, pos.x, pos.z], piano)
	print("  %s: %d fotogrammi, %d con qualcosa del soffitto davanti, %d con la telecamera a meno di %.1f m dalla testa" % [
		nome, fotogrammi, violazioni.size() - prima, vicina, ADDOSSO])
