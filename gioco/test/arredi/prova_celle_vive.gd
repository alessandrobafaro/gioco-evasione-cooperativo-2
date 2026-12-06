extends Node
## Prova della vita nelle celle e dei giochi della sala comune (strumenti/arredi/aggiunte/celle.js e sala_comune.js),
## senza schermo: edificio e arredi, niente simulazione.
## Uso: strumenti/prova.sh res://test/arredi/prova_celle_vive.tscn [-- --dettagli]   (con --dettagli, su che cosa poggia
## ognuno e a che distanza)
##
## Gli oggetti provati sono gli arredi con l'etichetta «vita_in_cella» (modello M6-vita-celle, e le moke e il
## fornelletto in più di B15) e quelli del modello M7-sala-comune. Di ognuno si prende la scatola delle sue mesh, nel
## riferimento del modello (il davanti +Z, il retro degli oggetti appesi verso il muro). Controlla:
##  1. ogni voce di arredi.json c'è nella scena, con le sue mesh;
##  2. sta nella stanza giusta (il centro della scatola): la cella della sua etichetta, l'isolamento (dentro la cella
##     del suo numero), la sala comune del suo piano;
##  3. poggia su qualcosa: per quelli appesi il muro dell'edificio dietro, per gli altri il pavimento (quelli a terra)
##     o un mobile (quelli posati sopra: tavolo, mensola, fornelletto) sotto, a non più di APPOGGIO (raggi dal retro o
##     dal fondo, e la scatola spinta verso il muro o in giù); i giochi grandi a terra, come tutti i mobili, stanno a
##     quota 0 e possono affondare di non più di FINITURA nella finitura del pavimento (al primo piano 3,8 mm);
##     stampa per ogni modo di poggiare la distanza più corta e la più lunga;
##  4. non entra in niente: la scatola, stretta di MARGINE per lato, non tocca i triangoli veri delle mesh vicine
##     dell'edificio (muri, finestre, inferriate e porte chiuse, plafoniere, telecamere, cartelli, lettori di badge,
##     le bande d'ombra degli spigoli), degli altri arredi (televisore, letto, armadietti, gli altri oggetti nuovi…) e
##     delle loro macchie d'ombra; né quelli delle parti che si muovono a meno di VICINO metri (le porte dell'edificio
##     e le ante degli arredi apribili di oggetti.json, gli armadietti), in quattro posizioni fra chiusa e aperta;
##  5. le celle sono diverse: in ognuna delle 32 fra MINIMO e MASSIMO oggetti, due celle non hanno gli stessi; nelle
##     celle dell'isolamento solo tacche e scritte; nella sala niente appeso;
##  6. i giochi grandi (calcio balilla e ping pong) hanno la collisione, gli oggetti piccoli no e smettono di essere
##     disegnati da lontano (visibility range).
## Esce con 0 se va tutto bene.

const MARGINE := 0.0005                # la scatola si stringe di tanto per lato: poggiare non è entrare
const APPOGGIO := 0.02                 # fin dove si cerca il muro o il piano sotto (dal retro o dal fondo)
const PASSO_RAGGI := 0.004             # metri fra un raggio e l'altro di quelli che cercano l'appoggio
const FINITURA := 0.005                # i mobili a terra stanno a quota 0 e affondano nella finitura del pavimento
const STRATO_MESH := 1 << 19           # strato di prova per i triangoli veri delle mesh ferme
const STRATO_MOBILE := 1 << 18         # e per quelli delle parti che si muovono
const FRAZIONI := [0.25, 0.5, 0.75, 1.0]
const VICINO := 3.0                    # metri: le parti mobili così vicine a un oggetto si provano
const ATTORNO := 0.05                  # metri: le mesh così vicine alla scatola di un oggetto diventano corpi di prova
const GRANDE := 1.6                    # metri: sotto questa misura un oggetto è piccolo (niente collisione)
const MINIMO := 4
const MASSIMO := 7
const ISOLAMENTO_X0 := 13.0            # le quattro celle dell'isolamento, larghe 3,5 m da x 13
const SOLO_ISOLAMENTO := ["M6_Tacche", "M6_Scritta"]

var edificio: Node
var arredi: Node
var fallite: PackedStringArray = []
var _miei: Array[Dictionary] = []      # { id, voce, arredo, c, assi, h, aabb }
var _griglia: Dictionary = {}          # Vector2i (metri di x, z) → indici in _miei
var _nomi: Dictionary = {}             # RID del corpo di prova → descrizione
var _di: Dictionary = {}               # nodo arredo → [RID dei suoi corpi]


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

	# --- 1. ci sono tutti -----------------------------------------------------------------------------------------
	var voci := _voci()
	var mancano := PackedStringArray()
	for v in voci:
		var id := String(v["id"])
		var a: Node3D = arredi.trova(id)
		var o := _scatola(a) if a else {}
		if o.is_empty():
			mancano.append(id)
			continue
		o.merge({"id": id, "voce": v, "arredo": a})
		_miei.append(o)
	ok(voci.size() > 200 and mancano.is_empty(), "le %d voci nuove sono nella scena con le loro mesh%s" % [voci.size(), _elenco(mancano)])

	# --- 2. nella stanza giusta -----------------------------------------------------------------------------------
	var fuori := PackedStringArray()
	for o in _miei:
		var v: Dictionary = o["voce"]
		var c: Vector3 = o["c"]
		var piano := String(v["piano"])
		var et: Array = v.get("etichette", [])
		var st := String(Mondo.stanza(piano, c.x, c.z).get("id", "?"))
		var giusta := ""
		if "isolamento" in et:
			giusta = "isolamento"
			var k := int(String(o["id"]).get_slice("_", 2))
			if c.x < ISOLAMENTO_X0 + 3.5 * (k - 1) or c.x > ISOLAMENTO_X0 + 3.5 * k:
				st = "fuori dalla cella %d (x %.2f)" % [k, c.x]
		elif String(v["modello"]) == "M7-sala-comune":
			giusta = "sala_comune" if piano == "pt" else "sala_comune_p1"
		else:
			giusta = String(et[1])
		if st != giusta:
			fuori.append("%s in %s invece che in %s" % [o["id"], st, giusta])
	ok(fuori.is_empty(), "ogni oggetto sta nella sua stanza%s" % _elenco(fuori))

	# --- corpi di prova: i triangoli veri di quello che c'è attorno -----------------------------------------------
	for i in _miei.size():
		var g: AABB = (_miei[i]["aabb"] as AABB).grow(ATTORNO)
		for gx in range(floori(g.position.x), floori(g.end.x) + 1):
			for gz in range(floori(g.position.z), floori(g.end.z) + 1):
				var chiave := Vector2i(gx, gz)
				if not _griglia.has(chiave):
					_griglia[chiave] = []
				(_griglia[chiave] as Array).append(i)
	var t1 := Time.get_ticks_msec()
	var n := _prepara_corpi()
	for k in 2:
		await get_tree().physics_frame
	print("%d corpi di prova in %d ms" % [n, Time.get_ticks_msec() - t1])
	var spazio := get_viewport().world_3d.direct_space_state

	# --- 3. poggia su qualcosa ------------------------------------------------------------------------------------
	var sospesi := PackedStringArray()
	var supporti := {}
	var distanze := {"appeso": [], "a terra": [], "sopra un mobile": []}
	for o in _miei:
		var v: Dictionary = o["voce"]
		var appeso := "appeso" in (v.get("etichette", []) as Array)
		var r := _appoggio(spazio, o, appeso)
		var tipo := "appeso" if appeso else ("a terra" if float(v.get("alza", 0.0)) < 0.05 else "sopra un mobile")
		var cosa := String(r[1])
		var vuole := "edificio" if tipo != "sopra un mobile" else "arredo"
		var giu := -float(r[0]) if tipo == "a terra" and "gioco" in (v.get("etichette", []) as Array) else 0.0
		if r[0] > APPOGGIO or not cosa.begins_with(vuole) or giu > FINITURA:
			sospesi.append("%s (%s): %s" % [o["id"], tipo, "niente" if r[0] > APPOGGIO else "%s a %.1f mm" % [cosa, r[0] * 1000.0]])
			continue
		if giu > 0.0:
			o["affonda"] = giu     # quanto della scatola, dal fondo, sta nella finitura: non conta per gli urti
		(distanze[tipo] as Array).append([r[0], o["id"]])
		if "--dettagli" in OS.get_cmdline_user_args():
			print("          %-34s %-16s %-36s %5.1f mm" % [o["id"], tipo, cosa, r[0] * 1000.0])
		var di := cosa.get_slice(" ", 0) + " " + (cosa.get_slice(" ", 1).get_slice("_", 2) if vuole == "arredo" else "")
		supporti[di.strip_edges()] = int(supporti.get(di.strip_edges(), 0)) + 1
	for tipo in distanze:
		var d: Array = distanze[tipo]
		if not d.is_empty():
			d.sort()
			print("        %s: %d, distanza dal muro o dal piano fra %.1f (%s) e %.1f mm (%s)" % [tipo, d.size(),
				d[0][0] * 1000.0, d[0][1], d[-1][0] * 1000.0, d[-1][1]])
	print("        su che cosa: %s" % str(supporti))
	ok(sospesi.is_empty(), "ogni oggetto poggia sul muro, sul pavimento o su un mobile a meno di %d mm%s" % [int(APPOGGIO * 1000), _elenco(sospesi)])

	# --- 4. non entra in niente -----------------------------------------------------------------------------------
	var dentro := PackedStringArray()
	for o in _miei:
		var esc: Array[RID] = []
		esc.assign(_di.get(o["arredo"], []))
		var urti := _urti(spazio, o, STRATO_MESH, esc)
		if not urti.is_empty():
			dentro.append("%s: %s, %s" % [o["id"], ", ".join(urti), _dove(spazio, o, STRATO_MESH, esc)])
	ok(dentro.is_empty(), "nessun oggetto entra nelle mesh dell'edificio o degli arredi (porte chiuse)%s" % _elenco(dentro))

	var mobili := _mobili()
	print("        parti mobili vicine: %d" % mobili.size())
	var urti_mobili := {}
	for f in FRAZIONI:
		var corpi: Array[Node] = []
		for m in mobili:
			_muovi(m, f)
		for m in mobili:
			for parte: Node3D in m["parti"]:
				var mesh: Array = parte.find_children("*", "MeshInstance3D", true, false)
				if parte is MeshInstance3D:
					mesh.append(parte)
				for mi: MeshInstance3D in mesh:
					if mi.mesh and mi.is_visible_in_tree():
						var corpo := _corpo(_facce(mi.mesh.get_faces(), mi.global_transform), String(m["nome"]), null, STRATO_MOBILE)
						if corpo:
							corpi.append(corpo)
		await get_tree().physics_frame
		await get_tree().physics_frame
		spazio = get_viewport().world_3d.direct_space_state
		for o in _miei:
			for u in _urti(spazio, o, STRATO_MOBILE, []):
				var chiave := "%s: %s" % [o["id"], u]
				if not urti_mobili.has(chiave):
					urti_mobili[chiave] = f
		for corpo in corpi:
			_nomi.erase((corpo as StaticBody3D).get_rid())
			corpo.queue_free()
		await get_tree().physics_frame
	for m in mobili:
		_muovi(m, 0.0)
	var mossi := PackedStringArray()
	for chiave in urti_mobili:
		mossi.append("%s (aperta al %d%%)" % [chiave, int(float(urti_mobili[chiave]) * 100.0)])
	ok(mossi.is_empty(), "nessun oggetto è nella corsa delle porte e delle ante vicine%s" % _elenco(mossi))

	# --- 5. celle diverse -----------------------------------------------------------------------------------------
	var per_cella := {}
	var in_isolamento := PackedStringArray()
	var appesi_in_sala := PackedStringArray()
	for o in _miei:
		var v: Dictionary = o["voce"]
		var et: Array = v.get("etichette", [])
		if "isolamento" in et:
			if not String(v["nodo"]) in SOLO_ISOLAMENTO:
				in_isolamento.append("%s (%s)" % [o["id"], v["nodo"]])
		elif "cella" in et:
			var c := String(et[1])
			if not per_cella.has(c):
				per_cella[c] = []
			(per_cella[c] as Array).append(String(v["nodo"]))
		elif "appeso" in et:
			appesi_in_sala.append(o["id"])
	ok(per_cella.size() == 32, "oggetti in tutte le 32 celle: %d" % per_cella.size())
	var fuori_misura := PackedStringArray()
	var firme := {}
	var doppie := PackedStringArray()
	var conta := {}
	for c in per_cella:
		var nodi: Array = per_cella[c]
		conta[nodi.size()] = int(conta.get(nodi.size(), 0)) + 1
		if nodi.size() < MINIMO or nodi.size() > MASSIMO:
			fuori_misura.append("%s: %d" % [c, nodi.size()])
		nodi.sort()
		var firma := ",".join(nodi)
		if firme.has(firma):
			doppie.append("%s come %s" % [c, firme[firma]])
		firme[firma] = c
	print("        celle per numero di oggetti: %s" % str(conta))
	ok(fuori_misura.is_empty(), "in ogni cella fra %d e %d oggetti%s" % [MINIMO, MASSIMO, _elenco(fuori_misura)])
	ok(doppie.is_empty(), "non ci sono due celle con gli stessi oggetti%s" % _elenco(doppie))
	ok(in_isolamento.is_empty(), "nell'isolamento solo tacche e scritte%s" % _elenco(in_isolamento))
	ok(appesi_in_sala.is_empty(), "niente appeso nelle sale comuni%s" % _elenco(appesi_in_sala))

	# --- 6. collisione e distanza di disegno ----------------------------------------------------------------------
	var senza := PackedStringArray()
	var grandi := 0
	for o in _miei:
		var a: Node3D = o["arredo"]
		var h: Vector3 = o["h"]
		var et: Array = o["voce"].get("etichette", [])
		var corpo := a.get_node_or_null("Collisione")
		if maxf(h.x, maxf(h.y, h.z)) * 2.0 >= GRANDE or "calcio_balilla" in et or "ping_pong" in et:
			grandi += 1
			if corpo == null or not (corpo is StaticBody3D):
				senza.append("%s: grande senza collisione" % o["id"])
			continue
		if corpo:
			senza.append("%s: piccolo con la collisione" % o["id"])
		for g: GeometryInstance3D in a.find_children("*", "GeometryInstance3D", true, false):
			if g is MeshInstance3D and g.visibility_range_end <= 0.0:
				senza.append("%s: %s senza visibility range" % [o["id"], g.name])
	ok(grandi == 2 and senza.is_empty(), "i %d giochi grandi hanno la collisione, i piccoli no e hanno la distanza di disegno%s" % [grandi, _elenco(senza)])

	print("\n%s (%d ms)" % ["TUTTO A POSTO" if fallite.is_empty() else "%d CONTROLLI FALLITI" % fallite.size(), Time.get_ticks_msec() - t0])
	get_tree().quit(0 if fallite.is_empty() else 1)


# Le voci di arredi.json di questa prova.
func _voci() -> Array:
	var f := FileAccess.open("res://dati/arredi.json", FileAccess.READ)
	var tutte: Variant = JSON.parse_string(f.get_as_text()) if f else []
	var out: Array = []
	for v in tutte:
		if "vita_in_cella" in (v.get("etichette", []) as Array) or String(v.get("modello", "")) == "M7-sala-comune":
			out.append(v)
	return out


# La scatola delle mesh di un arredo nel riferimento del suo modello (il primo figlio: il davanti +Z, già girato e
# scalato), orientata nel mondo: centro, assi (unitari), mezze misure, e la scatola allineata agli assi del mondo.
func _scatola(a: Node3D) -> Dictionary:
	var m := a.get_child(0) as Node3D
	if m == null:
		return {}
	var inv := m.global_transform.affine_inverse()
	var box := AABB()
	var vuoto := true
	var mesh: Array = m.find_children("*", "MeshInstance3D", true, false)
	if m is MeshInstance3D:
		mesh.append(m)
	for mi: MeshInstance3D in mesh:
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b := (inv * mi.global_transform) * mi.mesh.get_aabb()
		box = b if vuoto else box.merge(b)
		vuoto = false
	if vuoto:
		return {}
	var bas := m.global_transform.basis
	var assi: Array[Vector3] = [bas.x.normalized(), bas.y.normalized(), bas.z.normalized()]
	return {"c": m.global_transform * box.get_center(), "assi": assi,
		"h": box.size * 0.5 * Vector3(bas.x.length(), bas.y.length(), bas.z.length()),
		"aabb": m.global_transform * box}


# I corpi di prova di quello che sta attorno agli oggetti: le mesh dell'edificio e degli arredi (anche gli oggetti
# nuovi fra loro), le bande d'ombra dell'edificio e le macchie degli arredi (MultiMesh, istanza per istanza).
func _prepara_corpi() -> int:
	var n := 0
	for radice: Node in [edificio, arredi]:
		for mi: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or not mi.is_visible_in_tree() or not _attorno(mi.global_transform * mi.mesh.get_aabb()):
				continue
			var a := _arredo_di(mi)
			var nome := ("arredo %s" % a.name) if a else "edificio %s/%s" % [mi.get_parent().name, mi.name]
			if _corpo(_facce(mi.mesh.get_faces(), mi.global_transform), nome, a, STRATO_MESH):
				n += 1
		var di_macchia := {}
		for voce: Array in (arredi.get("_ombre_ferme") as Array):
			di_macchia[[voce[1], int(voce[2])]] = voce[0]
		for mmi: MultiMeshInstance3D in radice.find_children("*", "MultiMeshInstance3D", true, false):
			var mm := mmi.multimesh
			if mm == null or mm.mesh == null or not mmi.is_visible_in_tree():
				continue
			var facce := mm.mesh.get_faces()
			var ab := mm.mesh.get_aabb()
			var quante := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
			for i in quante:
				var xf := mmi.global_transform * mm.get_instance_transform(i)
				if not _attorno(xf * ab):
					continue
				var a: Node = di_macchia.get([mm, i])
				var nome := ("macchia di %s" % a.name) if a else "%s %d" % [mmi.name, i]
				if _corpo(_facce(facce, xf), nome, a, STRATO_MESH):
					n += 1
	return n


func _arredo_di(n: Node) -> Node:
	while n and not n.is_in_group("arredi"):
		n = n.get_parent()
	return n


# Se una scatola del mondo è vicina (ATTORNO) a quella di uno degli oggetti; le mesh molto grandi (i piani) sempre.
func _attorno(b: AABB) -> bool:
	if b.size.x > 12.0 or b.size.z > 12.0:
		return true
	for gx in range(floori(b.position.x), floori(b.end.x) + 1):
		for gz in range(floori(b.position.z), floori(b.end.z) + 1):
			for i: int in _griglia.get(Vector2i(gx, gz), []):
				if (_miei[i]["aabb"] as AABB).grow(ATTORNO).intersects(b):
					return true
	return false


func _facce(facce: PackedVector3Array, xf: Transform3D) -> PackedVector3Array:
	var out := facce.duplicate()
	for i in out.size():
		out[i] = xf * out[i]
	return out


func _corpo(facce: PackedVector3Array, nome: String, arredo: Node, strato: int) -> StaticBody3D:
	if facce.is_empty():
		return null
	var forma := ConcavePolygonShape3D.new()
	forma.set_faces(facce)
	forma.backface_collision = true
	var corpo := StaticBody3D.new()
	corpo.collision_layer = strato
	corpo.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	add_child(corpo)
	_nomi[corpo.get_rid()] = nome
	if arredo:
		if not _di.has(arredo):
			_di[arredo] = []
		(_di[arredo] as Array).append(corpo.get_rid())
	return corpo


# La scatola dell'oggetto stretta di MARGINE (al più 4/10 della mezza misura, per le cose sottili come le tacche).
func _domanda(o: Dictionary, strato: int, escludi: Array[RID]) -> PhysicsShapeQueryParameters3D:
	var h: Vector3 = o["h"]
	var a: Array = o["assi"]
	var c: Vector3 = o["c"]
	var giu := float(o.get("affonda", 0.0))
	if giu > 0.0:
		h.y -= giu * 0.5
		c += (a[1] as Vector3) * giu * 0.5
	var box := BoxShape3D.new()
	box.size = (h - Vector3(minf(MARGINE, h.x * 0.4), minf(MARGINE, h.y * 0.4), minf(MARGINE, h.z * 0.4))) * 2.0
	var x: Vector3 = a[0]
	if x.cross(a[1]).dot(a[2]) < 0.0:
		x = -x
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = Transform3D(Basis(x, a[1], a[2]), c)
	q.collision_mask = strato
	q.exclude = escludi
	return q


# Quello che tocca la scatola.
func _urti(spazio: PhysicsDirectSpaceState3D, o: Dictionary, strato: int, escludi: Array[RID]) -> PackedStringArray:
	var out := PackedStringArray()
	for r in spazio.intersect_shape(_domanda(o, strato, escludi), 32):
		var nome := String(_nomi.get(r["rid"], str(r["collider"])))
		if not nome in out:
			out.append(nome)
	return out


# Dove la tocca (per chi corregge): i primi punti di contatto, in pianta e in altezza sul pavimento del piano.
func _dove(spazio: PhysicsDirectSpaceState3D, o: Dictionary, strato: int, escludi: Array[RID]) -> String:
	var q := float(Mondo.QUOTA[String(o["voce"]["piano"])])
	var punti := spazio.collide_shape(_domanda(o, strato, escludi), 4)
	var out := PackedStringArray()
	for i in range(0, punti.size(), 2):
		var p: Vector3 = punti[i]
		out.append("(%.3f, %.3f) a %.3f m" % [p.x, p.z, p.y - q])
	return "contatto in " + " ".join(out)


# Il muro dietro (appesi) o il piano sotto (gli altri), in due modi: una griglia di raggi dal retro o dal fondo, uno ogni
# PASSO_RAGGI (al più 25 × 25), che partono un centimetro dentro la scatola e arrivano APPOGGIO oltre (sanno dire anche
# di quanto un mobile affonda nella finitura del pavimento); e la scatola stessa spinta fino a APPOGGIO verso il muro o
# in giù (trova anche gli spigoli sottili: la moka poggia sui denti a cresta della griglia del fornelletto).
# Restituisce [distanza più corta dal retro o dal fondo, che cosa].
func _appoggio(spazio: PhysicsDirectSpaceState3D, o: Dictionary, appeso: bool) -> Array:
	var a: Array = o["assi"]
	var h: Vector3 = o["h"]
	var c: Vector3 = o["c"]
	var verso: Vector3 = -(a[2] as Vector3) if appeso else Vector3.DOWN
	var base := c + verso * (h.z if appeso else h.y)
	var u: Vector3 = (a[0] as Vector3) * h.x
	var w: Vector3 = (a[1] as Vector3) * h.y if appeso else (a[2] as Vector3) * h.z
	var esc: Array[RID] = []
	esc.assign(_di.get(o["arredo"], []))
	var meglio := [INF, ""]
	var nu := clampi(ceili(u.length() * 2.0 / PASSO_RAGGI), 2, 24)
	var nw := clampi(ceili(w.length() * 2.0 / PASSO_RAGGI), 2, 24)
	for i in nu + 1:
		for j in nw + 1:
			var p := base + u * (0.98 * (2.0 * i / nu - 1.0)) + w * (0.98 * (2.0 * j / nw - 1.0))
			var q := PhysicsRayQueryParameters3D.create(p - verso * 0.01, p + verso * APPOGGIO, STRATO_MESH, esc)
			q.hit_back_faces = false
			var r := spazio.intersect_ray(q)
			if r.is_empty():
				continue
			var d := ((r["position"] as Vector3) - p).dot(verso)
			if d < meglio[0]:
				meglio = [d, String(_nomi.get(r["rid"], "?"))]
	var q := _domanda(o, STRATO_MESH, esc)
	var stretta := (h - (q.shape as BoxShape3D).size * 0.5).dot(Vector3(0, 0, 1) if appeso else Vector3(0, 1, 0))
	q.motion = verso * APPOGGIO
	var moto := spazio.cast_motion(q)
	if moto[0] < 1.0 and moto[0] > 0.0:
		var d := float(moto[0]) * APPOGGIO - stretta
		if d < meglio[0]:
			q.transform.origin += verso * APPOGGIO * float(moto[1])
			q.motion = Vector3.ZERO
			meglio = [d, String(_nomi.get(spazio.get_rest_info(q).get("rid", RID()), "?"))]
	return meglio


# Le parti che si muovono a meno di VICINO da un oggetto: le porte dell'edificio (Porta._applica) e le parti apribili
# degli arredi (quelle di oggetti.json, con la loro corsa; nei modelli specchiati gira al contrario).
func _mobili() -> Array:
	var out: Array = []
	for p: Porta in edificio.porte().values():
		if p._parti.is_empty() or not _vicino_pianta(p.piano, p.centro):
			continue
		var parti: Array[Node3D] = []
		for q in p._parti:
			parti.append(q["nodo"])
		out.append({"nome": "porta %s" % p.id, "porta": p, "parti": parti})
	var apribili := {}
	_cerca_apribili(_leggi_json("res://dati/oggetti.json"), apribili)
	var specchiati := {}
	for v in _leggi_json("res://dati/arredi.json"):
		if v.has("scala") and float(v["scala"][0]) < 0.0:
			specchiati[String(v["id"])] = true
	for a: Node3D in get_tree().get_nodes_in_group("arredi"):
		if not _vicino_pianta(String(a.get_meta("piano", "")), Vector2(a.global_position.x, a.global_position.z)):
			continue
		for parte_nome in apribili:
			var parte := a.find_child(parte_nome, true, false) as Node3D
			if parte == null:
				continue
			var ap: Dictionary = apribili[parte_nome]
			var prop := String(ap.get("proprieta", "rotation:y"))
			var corsa := float(ap.get("corsa", 0.0))
			if prop.begins_with("rotation"):
				corsa = deg_to_rad(corsa)
				if specchiati.has(String(a.name)) and (prop.ends_with(":y") or prop.ends_with(":z")):
					corsa = -corsa
			var chiusa := float(parte.get_indexed(prop))
			var parti: Array[Node3D] = [parte]
			out.append({"nome": "%s di %s" % [parte_nome, a.name], "parte": parte, "prop": prop, "chiusa": chiusa,
				"aperta": chiusa + corsa, "parti": parti})
	return out


func _cerca_apribili(d: Variant, out: Dictionary) -> void:
	if d is Dictionary:
		if d.has("apribile") and d["apribile"] is Dictionary:
			out[String(d["apribile"].get("parte", ""))] = d["apribile"]
		for k in d:
			_cerca_apribili(d[k], out)
	elif d is Array:
		for e in d:
			_cerca_apribili(e, out)


func _muovi(m: Dictionary, f: float) -> void:
	if m.has("porta"):
		(m["porta"] as Porta)._applica(f)
	else:
		(m["parte"] as Node3D).set_indexed(String(m["prop"]), lerpf(float(m["chiusa"]), float(m["aperta"]), f))


func _vicino_pianta(piano: String, p: Vector2) -> bool:
	for o in _miei:
		var c: Vector3 = o["c"]
		if String(o["voce"]["piano"]) == piano and Vector2(c.x - p.x, c.z - p.y).length() < VICINO:
			return true
	return false


func _leggi_json(p: String) -> Variant:
	var f := FileAccess.open(p, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else null


func _elenco(cose: PackedStringArray) -> String:
	if cose.is_empty():
		return ""
	var righe := Array(cose).slice(0, 40)
	return ":\n          " + "\n          ".join(righe) + ("\n          … e altri %d" % (cose.size() - 40) if cose.size() > 40 else "")
