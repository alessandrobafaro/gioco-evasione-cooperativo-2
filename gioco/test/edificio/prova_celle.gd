extends Node
## Prova delle porte delle celle (le inferriate), senza schermo: edificio e arredi, niente simulazione.
## Uso: strumenti/prova.sh res://test/edificio/prova_celle.tscn
##
## Per ognuna delle 36 porte di cella (C1–C32 dell'Ala, le quattro dell'isolamento):
##  1. il blindo non c'è più: né il battente A3_Blindo né le sue cerniere sul telaio (niente della porta sporge nella
##     cella oltre la cornice); resta l'inferriata A3_Cancello;
##  2. l'inferriata si apre verso il corridoio: a porta aperta il centro dell'anta sta dalla parte opposta alla cella,
##     a più di 30 cm dall'asse del muro;
##  3. l'anta (otto scatole orientate, a fette fra cardine e battuta, strette di 1,5 cm), in cinque posizioni fra
##     chiusa e aperta, non entra in niente: le collisioni di muri, ringhiere e arredi, i triangoli veri delle mesh dei
##     piani (muri, ballatoi, tubi, targhe…) e degli arredi vicini, le ante delle altre porte aperte e le scatole delle
##     porte chiuse (con l'inferriata girata verso la cella, come prima, la prova fallisce sugli armadietti di 32 celle);
##  4. chiusa ferma il passaggio (un raggio sullo strato del mondo la colpisce) ma non lo sguardo (sullo strato della
##     vista no), aperta lascia passare;
##  5. ha la sua targhetta col numero (A 1 … A 32, I 1 … I 4, nessuno doppio) sul muro sopra il vano, dalla parte del
##     corridoio, dritta (non specchiata) e girata verso il corridoio, che non tocca niente e che l'anta non copre.
## In più stampa, senza farla fallire, le altre porte a battente che aperte (o mentre si aprono) entrano in qualcosa,
## lasciando stare i 15 cm attorno al cardine (dove anta e telaio si toccano per costruzione), con l'angolo fino a cui
## l'anta è libera (a passi di 5°): da lì vengono le eccezioni di Muri.GRADI_PORTE.
## Esce con 0 se va tutto bene.

const C = preload("res://src/edificio/costruttore.gd")

const MARGINE := 0.015                 # l'anta si stringe di tanto per lato: toccare non è entrare
const STRATO_MESH := 1 << 19           # strato di prova per i triangoli veri delle mesh
const FRAZIONI := [0.2, 0.4, 0.6, 0.8, 1.0]
const VICINO := 3.0                    # metri: gli arredi così vicini a una porta si provano con i loro triangoli
const ZONA_CARDINE := 0.15             # per le altre porte (solo nell'elenco): urti così vicini al cardine non contano

var edificio: Node
var arredi: Node
var fallite: PackedStringArray = []
var _corpi_mesh: Dictionary = {}       # RID del corpo di prova → descrizione
var _di_arredo: Dictionary = {}        # nodo arredo → [RID dei suoi corpi]
var _lontano: Dictionary = {}          # nome dell'urto → contatto più lontano dal cardine (m), per l'elenco


func ok(cond: bool, testo: String) -> bool:
	print(("  ok    " if cond else "  NO    ") + testo)
	if not cond:
		fallite.append(testo)
	return cond


func _ready() -> void:
	get_tree().create_timer(600.0, true, false, true).timeout.connect(func() -> void:
		print("TEMPO SCADUTO")
		get_tree().quit(1))
	var t0 := Time.get_ticks_msec()
	edificio = load("res://scene/edificio.tscn").instantiate()
	add_child(edificio)
	arredi = load("res://scene/arredi.tscn").instantiate()
	add_child(arredi)
	for k in 3:
		await get_tree().physics_frame
	print("edificio e arredi in %d ms" % (Time.get_ticks_msec() - t0))
	var celle: Array = []
	var battenti: Array = []          # [porta, anta] di tutte le porte con una parte che gira
	for p: Porta in edificio.porte().values():
		if p.tipo == "bd" and p.modello == "A3-porta-cella":
			celle.append(p)
		for q in p._parti:
			if q["proprieta"] == "rotation:y" and not q.has("tempi"):
				battenti.append([p, q["nodo"]])
	celle.sort_custom(func(a: Porta, b: Porta) -> bool: return a.id.naturalnocasecmp_to(b.id) < 0)
	ok(celle.size() == 36, "36 porte di cella (32 dell'Ala e 4 dell'isolamento): %d" % celle.size())
	_prepara_mesh(battenti)
	await get_tree().physics_frame
	await get_tree().physics_frame

	# --- 1, 4 (chiusa) e 5: a porte chiuse ---------------------------------------------------------------------------
	var targhe := {}
	for p: Porta in celle:
		var dir := _verso_corridoio(p)
		var c3 := p.global_position
		var t := _spessore(p)
		ok(p.find_child("A3_Blindo", true, false) == null and p.find_child("A3_Cancello", true, false) != null,
			"%s: niente blindo, c'è l'inferriata" % p.id)
		var dentro := _quanto_dentro(p, dir)
		ok(dentro <= t * 0.5 + 0.035, "%s: niente della porta sporge nella cella oltre la cornice (%.3f m dall'asse del muro)" % [p.id, dentro])
		for h: float in [1.0, 1.6]:
			var da: Vector3 = c3 + dir * 0.8 + Vector3.UP * h
			var a: Vector3 = c3 - dir * 0.25 + Vector3.UP * h
			var r_mondo := _raggio(da, a, Mondo.STRATO_MONDO)
			var colpita: bool = not r_mondo.is_empty() and (r_mondo["collider"] as Node).has_meta("porta") and (r_mondo["collider"] as Node).get_meta("porta") == p
			ok(colpita, "%s chiusa: a %.1f m da terra ferma il passaggio" % [p.id, h])
			ok(_raggio(da, a, Mondo.STRATO_VISTA).is_empty(), "%s chiusa: a %.1f m da terra non ferma lo sguardo" % [p.id, h])
		# la targhetta
		var targa := p.get_node_or_null("A3_Numero") as MeshInstance3D
		if not ok(targa != null and targa.has_meta("targa"), "%s: ha la targhetta col numero" % p.id):
			continue
		var testo := String(targa.get_meta("targa"))
		targhe[testo] = int(targhe.get(testo, 0)) + 1
		ok(testo == _numero_atteso(p, dir), "%s: la targhetta dice «%s» (atteso «%s»)" % [p.id, testo, _numero_atteso(p, dir)])
		var gx := targa.global_transform
		var fuori := (gx.origin - c3).dot(dir)
		ok(gx.basis.determinant() > 0.0 and gx.basis.z.normalized().dot(dir) > 0.99 and fuori > t * 0.5 - 0.005 and fuori < t * 0.5 + 0.05
			and gx.origin.y - c3.y > float(p.get_meta("cima", 2.18)),
			"%s: targhetta sopra il vano, sul muro dalla parte del corridoio, dritta (%.3f m dall'asse, %.2f m da terra)" % [p.id, fuori, gx.origin.y - c3.y])
		var ot := _obb(gx, targa.mesh.get_aabb(), 0.003)
		var urti := _urti(ot, [], null)
		ok(urti.is_empty(), "%s: la targhetta non entra in niente %s" % [p.id, "" if urti.is_empty() else ": " + ", ".join(urti)])
		p.set_meta("_prova_targa", ot)
	ok(targhe.size() == 36, "36 numeri diversi: %s" % ", ".join(_ordinati(targhe.keys())))
	for testo in targhe:
		if int(targhe[testo]) > 1:
			ok(false, "il numero %s è su %d porte" % [testo, targhe[testo]])

	# --- tutte aperte: 2, 3 e 4 (aperta) -----------------------------------------------------------------------------
	for p: Porta in edificio.porte().values():
		p.imposta_subito(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var aperte := {}                  # anta → le sue scatole ad anta aperta
	for b in battenti:
		aperte[b[1]] = _obb_anta(b[1])
	var chiusi := _scatole_chiuse()
	for p: Porta in celle:
		var dir := _verso_corridoio(p)
		var anta := p.find_child("A3_Cancello", true, false) as Node3D
		if anta == null:
			continue
		var c := anta.global_transform * C.ingombro_nodo(anta).get_center()
		var fuori := (c - p.global_position).dot(dir)
		ok(fuori > 0.3, "%s aperta: l'anta sta dalla parte del corridoio (centro a %.2f m dall'asse del muro)" % [p.id, fuori])
		var r := _raggio(p.global_position + dir * 0.8 + Vector3.UP, p.global_position - dir * 0.25 + Vector3.UP, Mondo.STRATO_MONDO)
		ok(r.is_empty() or not ((r["collider"] as Node).has_meta("porta") and (r["collider"] as Node).get_meta("porta") == p),
			"%s aperta: si passa" % p.id)
		var urti := _spazzata(p, anta, aperte, chiusi, true)
		ok(urti.is_empty(), "%s (%s): l'anta, mentre si apre e aperta, non entra in niente %s" % [p.id, _numero_atteso(p, dir), "" if urti.is_empty() else ": " + ", ".join(urti)])
		var ot: Variant = p.get_meta("_prova_targa", null)
		if ot != null:
			var coperta := false
			for f in FRAZIONI:
				p._applica(f)
				coperta = coperta or _toccano(_obb_anta(anta, 0.0), [ot])
			p._applica(1.0)
			ok(not coperta, "%s: l'anta non copre la targhetta" % p.id)

	# --- le altre porte a battente (solo l'elenco) -------------------------------------------------------------------
	print("\nAltre porte a battente che, aperte o mentre si aprono, entrano in qualcosa (oltre %d cm dal cardine):" % int(ZONA_CARDINE * 100))
	var n_altre := 0
	for b in battenti:
		var p: Porta = b[0]
		if p in celle:
			continue
		var urti := _spazzata(p, b[1], aperte, chiusi, false)
		if not urti.is_empty():
			n_altre += 1
			print("  - %s %s (%s, %s, fra %s; libera fino a %d°): %s" % [p.id, p.modello, b[1].name, _gradi(p, b[1]),
				" / ".join(_stanze(p)), _angolo_libero(p, b[1], aperte, chiusi), ", ".join(urti)])
	if n_altre == 0:
		print("  nessuna")

	print("")
	if fallite.is_empty():
		print("prova_celle: tutto a posto")
	else:
		print("prova_celle: %d controlli falliti" % fallite.size())
	get_tree().quit(0 if fallite.is_empty() else 1)


# ===================================================================================================== geometria

## Dalla porta verso il corridoio (in pianta, come Vector3 orizzontale): dalla parte opposta alla cella. Le celle
## d'isolamento stanno a nord del corridoio del reparto (pianta s).
func _verso_corridoio(p: Porta) -> Vector3:
	var n := _normale(p)
	if p.piano == "s":
		return Vector3(0, 0, 1)
	var piu := String(Mondo.stanza(p.piano, p.centro.x + n.x * 0.6, p.centro.y + n.z * 0.6).get("id", ""))
	return -n if _e_cella(piu) else n


func _normale(p: Porta) -> Vector3:
	var o: Dictionary = Mondo.pianta(p.piano)["aperture"][int(p.id.split(":")[1])]
	return Vector3(0, 0, 1) if o["ax"] == "h" else Vector3(1, 0, 0)


func _spessore(p: Porta) -> float:
	var o: Dictionary = Mondo.pianta(p.piano)["aperture"][int(p.id.split(":")[1])]
	return float(o["t"])


static func _e_cella(s: String) -> bool:
	return s.begins_with("C") and s.substr(1).is_valid_int()


func _numero_atteso(p: Porta, dir: Vector3) -> String:
	if p.piano != "s":
		var s := String(Mondo.stanza(p.piano, p.centro.x - dir.x * 0.6, p.centro.y - dir.z * 0.6).get("id", ""))
		return "A " + s.substr(1)
	var prima := 0
	for q: Porta in edificio.porte().values():
		if q.piano == "s" and q.tipo == "bd" and q.centro.x < p.centro.x - 0.01:
			prima += 1
	return "I %d" % (prima + 1)


## Quanto entra nella cella la porta chiusa: la distanza massima dall'asse del muro, dalla parte della cella, dei
## vertici delle sue mesh.
func _quanto_dentro(p: Porta, dir: Vector3) -> float:
	var peggio := -INF
	for mi in p.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var xf := m.global_transform
		for s in m.mesh.get_surface_count():
			for v: Vector3 in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				peggio = maxf(peggio, -((xf * v) - p.global_position).dot(dir))
	return peggio


## Scatola orientata: centro, tre assi unitari, mezze misure (strette di `margine`).
func _obb(xf: Transform3D, a: AABB, margine: float) -> Dictionary:
	var b := xf.basis
	var assi := [b.x.normalized(), b.y.normalized(), b.z.normalized()]
	var h := Vector3(a.size.x * 0.5 * b.x.length(), a.size.y * 0.5 * b.y.length(), a.size.z * 0.5 * b.z.length())
	h = (h - Vector3.ONE * margine).max(Vector3.ONE * 0.002)
	return {"c": xf * a.get_center(), "a": assi, "h": h}


## L'anta come FETTE scatole orientate, una per fetta larga 1/FETTE dell'anta (fra il cardine e la battuta): una
## scatola sola sarebbe spessa quanto la maniglia o la serratura per tutta la larghezza, e vicino al cardine
## «entrerebbe» nel muro senza che l'anta ci entri davvero.
func _obb_anta(anta: Node3D, margine: float = MARGINE) -> Array:
	var out: Array = []
	for a: AABB in _fette(anta):
		out.append(_obb(anta.global_transform, a, margine))
	return out


const FETTE := 8
var _fette_di: Dictionary = {}         # anta → [AABB] nel suo riferimento

func _fette(anta: Node3D) -> Array:
	if _fette_di.has(anta):
		return _fette_di[anta]
	# i triangoli dell'anta (con le mesh figlie: il chiudiporta), nel riferimento dell'anta
	var tri := PackedVector3Array()
	var pila: Array = [[anta, Transform3D.IDENTITY]]
	while not pila.is_empty():
		var v: Array = pila.pop_back()
		var n: Node3D = v[0]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var xf: Transform3D = v[1]
			for f in (n as MeshInstance3D).mesh.get_faces():
				tri.append(xf * f)
		for c in n.get_children():
			if c is Node3D:
				pila.append([c, (v[1] as Transform3D) * (c as Node3D).transform])
	var tutto := C.ingombro_nodo(anta)
	var k := 0 if tutto.size.x >= tutto.size.z else 2         # le fette lungo la larghezza dell'anta
	var lo := tutto.position[k]
	var passo := tutto.size[k] / FETTE
	var fette: Array = []
	for i in FETTE:
		var a0 := lo + passo * i
		var a1 := a0 + passo
		var box := AABB()
		var vuota := true
		for t in range(0, tri.size(), 3):
			var poli := _taglia(_taglia([tri[t], tri[t + 1], tri[t + 2]], k, a0, 1.0), k, a1, -1.0)
			for q: Vector3 in poli:
				if vuota:
					box = AABB(q, Vector3.ZERO)
					vuota = false
				else:
					box = box.expand(q)
		if not vuota:
			fette.append(box)
	_fette_di[anta] = fette
	return fette


## Il poligono tagliato dal piano coordinata[k] = valore: resta la parte con segno * (coordinata - valore) >= 0.
static func _taglia(poli: Array, k: int, valore: float, segno: float) -> Array:
	var out: Array = []
	for i in poli.size():
		var a: Vector3 = poli[i]
		var b: Vector3 = poli[(i + 1) % poli.size()]
		var da := segno * (a[k] - valore)
		var db := segno * (b[k] - valore)
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


## Una delle scatole di `aa` tocca una di quelle di `bb`?
func _toccano(aa: Array, bb: Array) -> bool:
	for a in aa:
		for b in bb:
			if _obb_toccano(a, b):
				return true
	return false


## Due scatole orientate si toccano? (assi separatori)
func _obb_toccano(A: Dictionary, B: Dictionary) -> bool:
	var assi: Array = []
	for i in 3:
		assi.append(A["a"][i])
		assi.append(B["a"][i])
	for i in 3:
		for j in 3:
			var x: Vector3 = (A["a"][i] as Vector3).cross(B["a"][j])
			if x.length_squared() > 1e-8:
				assi.append(x.normalized())
	var d: Vector3 = B["c"] - A["c"]
	for l: Vector3 in assi:
		var ra := 0.0
		var rb := 0.0
		for k in 3:
			ra += absf((A["a"][k] as Vector3).dot(l)) * (A["h"] as Vector3)[k]
			rb += absf((B["a"][k] as Vector3).dot(l)) * (B["h"] as Vector3)[k]
		if absf(d.dot(l)) > ra + rb:
			return false
	return true


## Le scatole di collisione delle porte (com'erano chiuse), per provare un'anta contro le porte vicine chiuse.
func _scatole_chiuse() -> Array:
	var out: Array = []
	for p: Porta in edificio.porte().values():
		for f: CollisionShape3D in p.forme():
			if f.shape is BoxShape3D:
				var s := (f.shape as BoxShape3D).size
				out.append([p, _obb(f.global_transform, AABB(-s * 0.5, s), 0.0)])
	return out


# ===================================================================================================== urti

## I corpi di prova con i triangoli veri: le mesh dei piani (Struttura) e gli arredi vicini alle porte con un battente.
func _prepara_mesh(battenti: Array) -> void:
	var t0 := Time.get_ticks_msec()
	var n := 0
	for piano in ["s", "pt", "p1", "t"]:
		var st := edificio.get_node_or_null("Piano_%s/Struttura" % piano)
		if st:
			for mi in st.find_children("*", "MeshInstance3D", true, false):
				n += _corpo_mesh(mi, "mesh di %s" % piano, null)
	var centri: Array = []
	for b in battenti:
		centri.append((b[0] as Porta).global_position)
	for a in get_tree().get_nodes_in_group("arredi"):
		var pa := (a as Node3D).global_position
		var vicino := false
		for c: Vector3 in centri:
			if absf(c.y - pa.y) < 2.0 and Vector2(c.x - pa.x, c.z - pa.z).length() < VICINO:
				vicino = true
				break
		if not vicino:
			continue
		for mi in (a as Node).find_children("*", "MeshInstance3D", true, false):
			n += _corpo_mesh(mi, "arredo %s" % a.name, a)
	print("triangoli veri: %d corpi di prova in %d ms" % [n, Time.get_ticks_msec() - t0])


func _corpo_mesh(mi: MeshInstance3D, nome: String, arredo: Node) -> int:
	if mi.mesh == null or not mi.is_visible_in_tree():
		return 0
	var facce := mi.mesh.get_faces()
	if facce.is_empty():
		return 0
	var xf := mi.global_transform
	if xf != Transform3D.IDENTITY:
		for i in facce.size():
			facce[i] = xf * facce[i]
	var forma := ConcavePolygonShape3D.new()
	forma.set_faces(facce)
	forma.backface_collision = true
	var corpo := StaticBody3D.new()
	corpo.collision_layer = STRATO_MESH
	corpo.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	add_child(corpo)
	_corpi_mesh[corpo.get_rid()] = nome
	if arredo:
		if not _di_arredo.has(arredo):
			_di_arredo[arredo] = []
		_di_arredo[arredo].append(corpo.get_rid())
	return 1


## Che cosa tocca la scatola orientata (corpi del mondo e triangoli veri), con i punti di contatto. `escludi`: RID.
## Se `cardine` non è null, i contatti tutti entro ZONA_CARDINE dall'asse verticale per `cardine` non contano.
func _urti(o: Dictionary, escludi: Array[RID], cardine: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	var box := BoxShape3D.new()
	box.size = (o["h"] as Vector3) * 2.0
	var a: Array = o["a"]
	var x: Vector3 = a[0]
	if x.cross(a[1]).dot(a[2]) < 0.0:
		x = -x
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = Transform3D(Basis(x, a[1], a[2]), o["c"])
	q.collision_mask = Mondo.STRATO_MONDO | STRATO_MESH
	q.exclude = escludi
	var spazio := get_viewport().world_3d.direct_space_state
	for r in spazio.intersect_shape(q, 32):
		var rid: RID = r["rid"]
		if cardine != null:
			# i punti di contatto con quel corpo: se stanno tutti attorno al cardine non conta
			var q2 := PhysicsShapeQueryParameters3D.new()
			q2.shape = box
			q2.transform = q.transform
			q2.collision_mask = q.collision_mask
			var tutti: Array[RID] = escludi.duplicate()
			for r2 in spazio.intersect_shape(q, 64):
				if r2["rid"] != rid:
					tutti.append(r2["rid"])
			q2.exclude = tutti
			var punti := spazio.collide_shape(q2, 64)
			var lontano := punti.is_empty()
			var piu := 0.0
			for pt: Vector3 in punti:
				var cv: Vector3 = cardine
				piu = maxf(piu, Vector2(pt.x - cv.x, pt.z - cv.z).length())
			lontano = lontano or piu > ZONA_CARDINE
			if not lontano:
				continue
			_lontano[_nome_urto(r)] = maxf(float(_lontano.get(_nome_urto(r), 0.0)), piu)
		out.append(_nome_urto(r))
	return out


func _nome_urto(r: Dictionary) -> String:
	var rid: RID = r["rid"]
	if _corpi_mesh.has(rid):
		return String(_corpi_mesh[rid])
	var n := r["collider"] as Node
	var cerca := n
	while cerca and not cerca.is_in_group("arredi"):
		cerca = cerca.get_parent()
	if cerca:
		return "collisione di %s" % cerca.name
	if n.has_meta("porta"):
		return "porta %s" % (n.get_meta("porta") as Porta).id
	return "%s %s" % [n.get_meta("categoria", n.name), n.get_meta("piano", "")]


## L'anta in cinque posizioni contro tutto: mondo, triangoli veri, ante aperte e scatole chiuse delle altre porte.
func _spazzata(p: Porta, anta: Node3D, aperte: Dictionary, chiusi: Array, severa: bool) -> PackedStringArray:
	var out := PackedStringArray()
	var dal := {}                       # urto → la prima frazione d'apertura in cui c'è
	_lontano.clear()
	var escludi := _escludi(anta)
	for f in FRAZIONI:
		p._applica(f)
		var o := _obb_anta(anta)
		var qui: Array = []
		for fetta in o:
			qui.append_array(Array(_urti(fetta, escludi, null if severa else anta.global_position)))
		for altra in aperte:
			if _porta_di(altra) != p and _toccano(o, aperte[altra]):
				qui.append("anta aperta di %s" % _porta_di(altra).id)
		for ch in chiusi:
			if ch[0] != p and _toccano(o, [ch[1]]):
				qui.append("porta chiusa %s" % (ch[0] as Porta).id)
		for u: String in qui:
			if not u in out:
				out.append(u)
				dal[u] = f
	p._applica(1.0)
	for i in out.size():
		var u := out[i]
		out[i] = "%s (dal %d%% dell'apertura%s)" % [u, roundi(float(dal[u]) * 100.0),
			", fino a %.2f m dal cardine" % float(_lontano[u]) if _lontano.has(u) else ""]
	return out


## I corpi che l'anta può toccare: quelli dell'arredo che disegna la porta (la gabbia degli attrezzi).
func _escludi(anta: Node3D) -> Array[RID]:
	var escludi: Array[RID] = []
	var arredo: Node = anta
	while arredo and not arredo.is_in_group("arredi"):
		arredo = arredo.get_parent()
	if arredo:
		for rid in _di_arredo.get(arredo, []):
			escludi.append(rid)
		for b in arredo.find_children("*", "StaticBody3D", true, false):
			escludi.append((b as StaticBody3D).get_rid())
	return escludi


## Fin dove l'anta si apre senza entrare in niente (a passi di 5°, con la stessa tolleranza attorno al cardine
## dell'elenco): l'angolo, in gradi.
func _angolo_libero(p: Porta, anta: Node3D, aperte: Dictionary, chiusi: Array) -> int:
	var q: Dictionary = {}
	for x in p._parti:
		if x["nodo"] == anta:
			q = x
	var tot := absf(rad_to_deg(float(q["aperta"]) - float(q["chiusa"])))
	var escludi := _escludi(anta)
	var libero := 0
	var g := 5
	while g <= roundi(tot):
		anta.set_indexed(q["proprieta"], lerpf(q["chiusa"], q["aperta"], g / tot))
		var o := _obb_anta(anta)
		var urta := false
		for fetta in o:
			urta = urta or not _urti(fetta, escludi, anta.global_position).is_empty()
		for altra in aperte:
			urta = urta or (_porta_di(altra) != p and _toccano(o, aperte[altra]))
		for ch in chiusi:
			urta = urta or (ch[0] != p and _toccano(o, [ch[1]]))
		if urta:
			break
		libero = g
		g += 5
	p._applica(1.0)
	return libero


func _porta_di(n: Node) -> Porta:
	var x := n
	while x and not (x is Porta):
		x = x.get_parent()
	if x == null:
		# un'anta disegnata da un arredo: la porta che la muove
		for p: Porta in edificio.porte().values():
			for q in p._parti:
				if q["nodo"] == n:
					return p
	return x as Porta


func _raggio(da: Vector3, a: Vector3, maschera: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(da, a, maschera)
	return get_viewport().world_3d.direct_space_state.intersect_ray(q)


func _stanze(p: Porta) -> Array:
	var n := _normale(p)
	var out: Array = []
	for s in [1.0, -1.0]:
		var st: Dictionary = Mondo.stanza(p.piano, p.centro.x + n.x * 0.6 * s, p.centro.y + n.z * 0.6 * s)
		out.append(String(st.get("nome", "?")))
	return out


func _gradi(p: Porta, anta: Node3D) -> String:
	for q in p._parti:
		if q["nodo"] == anta:
			return "%d°" % roundi(rad_to_deg(float(q["aperta"]) - float(q["chiusa"])))
	return "?"


func _ordinati(a: Array) -> Array:
	var b := a.duplicate()
	b.sort_custom(func(x: String, y: String) -> bool: return x.naturalnocasecmp_to(y) < 0)
	return b
