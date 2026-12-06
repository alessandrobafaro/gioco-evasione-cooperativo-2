extends RefCounted
## Decori — i decori dei muri e dei pavimenti (gli arredi con l'etichetta «decoro»: targhe, manifesti, termosifoni,
## prese, macchie, linee a terra…, vedi strumenti/arredi/aggiunte/pareti.js) fusi in poche mesh per piano: una per
## riquadro di pianta, lo stesso riquadro del Fusore dell'edificio (13,5 × 11 m), così ogni mesh prende le luci che
## le stanno vicino come muri e solai. Sono centinaia di oggetti piccoli: uno per uno costerebbero centinaia di
## chiamate di disegno (e il renderer Compatibility ripassa ogni oggetto per ogni luce che lo tocca).
##
## Le superfici con lo stesso materiale e gli stessi attributi diventano una: quelle unite da Stile.unisci_superfici
## (col colore nei vertici) tutte insieme, e con loro le mesh di una superficie sola di un colore pieno (le linee a
## terra, le macchie…), che Stile non unisce e qui prendono il colore nei vertici come le altre. Resta a parte solo la
## luce che l'edificio accende al buio (la lampadina delle lampade d'emergenza, costruttore.luminoso «inverso»): prende
## il suo materiale, così si accende e si spegne con le sue (Edificio.materiale_luce). Le altre luci proprie dei decori
## (il LED verde di carica delle stesse lampade, pochi millimetri) diventano colori pieni: ogni materiale a parte è una
## chiamata di disegno in più per riquadro, e per ogni luce che lo tocca. Gli arredi restano, con i loro nomi, le etichette e le ombre di contatto: a
## loro si toglie solo la mesh (mesh = null; il nodo resta visibile, perché l'ombra ferma segue la visibilità
## dell'arredo). Restano fuori le parti che si muovono con l'ora (lancette, scritte della lavagna: src/arredi/tempo.gd).
##
## `attivo = false` (prima di costruire gli arredi) lascia gli arredi come sono: per le prove che guardano gli arredi
## uno per uno (test/arredi/prova_sovrapposizioni).

const Unione := preload("res://src/stile/unione.gd")
const ETICHETTA := "decoro"
const LATO_X := 13.5
const LATO_Z := 11.0
## i nodi da lasciare come sono (li muove tempo.gd)
const SALTA := ["Q2_Lancetta", "Q3_Menu"]
## da quanto lontano si smette di disegnarli (dal centro del riquadro, che è largo 13,5 m)
const DISTANZA := 40.0
## gli attributi copiati (gli altri le superfici dei decori non li hanno)
const ATTRIBUTI := [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR, Mesh.ARRAY_CUSTOM0]

static var attivo := true


## Fonde i decori di `elenco` (arredi, figli diretti dei nodi dei piani in `piani`: piano → Node3D) e mette le mesh
## fuse in un nodo «Decori» sotto ogni piano. `edificio` (se c'è) dà i materiali delle luci che il buio accende.
## Restituisce { arredi, mesh, superfici, triangoli, per_piano }.
static func unisci(elenco: Array, piani: Dictionary, edificio: Node = null) -> Dictionary:
	var esito := {"arredi": 0, "mesh": 0, "superfici": 0, "triangoli": 0, "per_piano": {}}
	if not attivo:
		return esito
	# piano → riquadro → chiave (materiale e attributi) → { materiale, formato, vertici: [pezzi], …, indici: [pezzi] }
	var secchi := {}
	var fatti: Array[MeshInstance3D] = []
	var materiali := {}     # materiale degli arredi → quello da usare (stesso, colori nei vertici, luce dell'edificio)
	for a: Node3D in elenco:
		var piano := String(a.get_meta("piano", ""))
		if not piani.has(piano) or a.get_parent() != piani[piano]:
			continue
		if not secchi.has(piano):
			secchi[piano] = {}
		var o := a.transform.origin
		var rq := Vector2i(floori(o.x / LATO_X), floori(o.z / LATO_Z))
		if not secchi[piano].has(rq):
			secchi[piano][rq] = {}
		if _raccogli(a, a.transform, secchi[piano][rq], fatti, materiali, edificio):
			esito["arredi"] += 1
		Rete.respira()
	for mi in fatti:
		mi.mesh = null
	for piano in secchi:
		var cont := Node3D.new()
		cont.name = "Decori"
		(piani[piano] as Node3D).add_child(cont)
		var conta := {"mesh": 0, "triangoli": 0}
		var chiavi: Array = secchi[piano].keys()
		chiavi.sort()
		for rq: Vector2i in chiavi:
			# con i livelli di dettaglio, come il Fusore dell'edificio e l'importatore dei .glb (che le mesh fuse
			# perderebbero): da lontano scritte, griglie dei termosifoni e lampade costano molto meno
			var im := ImporterMesh.new()
			var tri := 0
			for k in secchi[piano][rq]:
				var s: Dictionary = secchi[piano][rq][k]
				var arr := []
				arr.resize(Mesh.ARRAY_MAX)
				arr[Mesh.ARRAY_VERTEX] = _concatena(s["pezzi"][Mesh.ARRAY_VERTEX])
				for t in ATTRIBUTI:
					if s["pezzi"].has(t):
						arr[t] = _concatena(s["pezzi"][t])
				arr[Mesh.ARRAY_INDEX] = _concatena(s["indici"])
				im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, s["materiale"], "", int(s["formato"]))
				tri += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			if im.get_surface_count() == 0:
				continue
			im.generate_lods(25.0, 60.0, [])
			var am := im.get_mesh()
			var mi := MeshInstance3D.new()
			mi.name = "Decori_%d_%d" % [rq.x, rq.y]
			mi.mesh = am
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = DISTANZA
			mi.visibility_range_end_margin = 2.0
			cont.add_child(mi)
			conta["mesh"] += 1
			conta["triangoli"] += tri
			esito["superfici"] += am.get_surface_count()
			Rete.respira()
		esito["mesh"] += conta["mesh"]
		esito["triangoli"] += conta["triangoli"]
		esito["per_piano"][piano] = conta
	return esito


# Le MeshInstance3D sotto `n` (lui compreso; xf: la sua trasformazione nel riferimento del piano) nei secchi del
# riquadro. Restituisce se ne ha preso qualcuna.
static func _raccogli(n: Node, xf: Transform3D, secchi: Dictionary, fatti: Array[MeshInstance3D], materiali: Dictionary,
		edificio: Node) -> bool:
	for p in SALTA:
		if String(n.name).begins_with(p):
			return false
	var preso := false
	if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as MeshInstance3D).visible:
		var mi := n as MeshInstance3D
		var me := mi.mesh
		for i in me.get_surface_count():
			var m: Material = mi.material_override
			if m == null:
				m = mi.get_surface_override_material(i)
			if m == null:
				m = me.surface_get_material(i)
			if not materiali.has(m):
				materiali[m] = _sostituto(m, edificio)
			_aggiungi(secchi, me, i, materiali[m], xf)
		fatti.append(mi)
		preso = true
	for c in n.get_children():
		if c is Node3D and (c as Node3D).visible:
			preso = _raccogli(c, xf * (c as Node3D).transform, secchi, fatti, materiali, edificio) or preso
	return preso


# Il materiale con cui fondere una superficie fatta col materiale `m`: un Color (va nelle superfici unite, col colore
# nei vertici), il materiale dell'edificio per le luci che il buio accende, o `m` stesso (trasparenze, materiali non
# di Stile).
static func _sostituto(m: Material, edificio: Node) -> Variant:
	if m == null or m == Stile.materiale_colori():
		return m
	var c: Variant = Stile._colore_unibile(m)
	if c is Color:
		return c
	if m is ShaderMaterial and (m as ShaderMaterial).shader == Stile.materiale(Color.WHITE).shader:
		var luce: Variant = (m as ShaderMaterial).get_shader_parameter("luce_propria")
		var colore: Variant = (m as ShaderMaterial).get_shader_parameter("colore")
		if luce is Vector3 and (luce as Vector3).length_squared() > 0.0 and colore is Color and (colore as Color).a >= 0.999:
			var l: Variant = edificio.call("materiale_luce", colore, luce, true) if edificio and edificio.has_method("materiale_luce") else null
			return l if l else colore
	return m


static func _aggiungi(secchi: Dictionary, me: Mesh, i: int, sost: Variant, xf: Transform3D) -> void:
	if me.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
		return
	var a := me.surface_get_arrays(i)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if v.is_empty():
		return
	var formato := Unione.flag_formato(me.surface_get_format(i)) & ~Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	var m: Material = sost if sost is Material else null
	if sost is Color and a[Mesh.ARRAY_NORMAL] != null:
		# un colore pieno: come le superfici di Stile.unisci_superfici (vertici, normali, colore in CUSTOM0)
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = v
		b[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
		b[Mesh.ARRAY_CUSTOM0] = Unione._colore_float(sost, v.size())
		b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
		a = b
		m = Stile.materiale_colori()
		formato = Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	elif sost is Color:
		m = Stile._materiale(sost, Vector3.ZERO)
	var chiave := "%d|%d" % [m.get_instance_id() if m else 0, formato]
	for t in ATTRIBUTI:
		chiave += "|%d" % int(a[t] != null)
	if not secchi.has(chiave):
		var pezzi := {Mesh.ARRAY_VERTEX: []}
		for t in ATTRIBUTI:
			if a[t] != null:
				pezzi[t] = []
		secchi[chiave] = {"materiale": m, "formato": formato, "pezzi": pezzi, "indici": [], "vertici": 0}
	var s: Dictionary = secchi[chiave]
	var base: int = s["vertici"]
	s["pezzi"][Mesh.ARRAY_VERTEX].append(xf * v)
	for t in ATTRIBUTI:
		if not s["pezzi"].has(t):
			continue
		if t == Mesh.ARRAY_NORMAL:
			# le normali con l'inversa trasposta (le linee a terra hanno scale diverse sui tre assi), di lunghezza 1
			var nb := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO)
			var nn: PackedVector3Array = nb * (a[t] as PackedVector3Array)
			for k in nn.size():
				nn[k] = nn[k].normalized()
			s["pezzi"][t].append(nn)
		else:
			s["pezzi"][t].append(a[t])
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else _sequenza(v.size())
	var gira := xf.basis.determinant() < 0.0
	var out := PackedInt32Array()
	out.resize(idx.size())
	for k in range(0, idx.size() - 2, 3):
		out[k] = idx[k] + base
		out[k + 1] = (idx[k + 2] if gira else idx[k + 1]) + base
		out[k + 2] = (idx[k + 1] if gira else idx[k + 2]) + base
	s["indici"].append(out)
	s["vertici"] = base + v.size()


# Un array impacchettato fatto dei pezzi in fila (tutti dello stesso tipo).
static func _concatena(pezzi: Array) -> Variant:
	var tot: Variant = pezzi[0].duplicate()
	for k in range(1, pezzi.size()):
		tot.append_array(pezzi[k])
	return tot


static func _sequenza(n: int) -> PackedInt32Array:
	var o := PackedInt32Array()
	o.resize(n)
	for k in n:
		o[k] = k
	return o
