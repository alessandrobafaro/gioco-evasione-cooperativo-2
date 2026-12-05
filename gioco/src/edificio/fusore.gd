extends RefCounted
## Fusore — raccoglie la geometria ferma di un piano (pezzi generati e pezzi dei modelli) e la fonde in poche mesh:
## una per riquadro di pianta (13,5 × 11 m), con una superficie per materiale. Così un piano intero costa poche
## decine di chiamate di disegno, e ogni riquadro prende solo le luci che gli stanno vicino.

const LATO_X := 13.5
const LATO_Z := 11.0
const CON_LOD := true

# chiave del riquadro (Vector2i) → { materiale (Material) → [SurfaceTool, numero di vertici] }
var _riquadri: Dictionary = {}
var triangoli := 0


func _riquadro(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / LATO_X), floori(p.z / LATO_Z))


func _secchio(p: Vector3, m: Material) -> Array:
	var k := _riquadro(p)
	if not _riquadri.has(k):
		_riquadri[k] = {}
	var r: Dictionary = _riquadri[k]
	if not r.has(m):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		r[m] = [st, 0]
	return r[m]


## Un quadrilatero piano a, b, c, d (in giro) con la normale n verso chi lo guarda.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, m: Material) -> void:
	var s := _secchio((a + c) * 0.5, m)
	var st: SurfaceTool = s[0]
	var base: int = s[1]
	for v in [a, b, c, d]:
		st.set_normal(n)
		st.add_vertex(v)
	# Godot disegna le facce davanti in senso orario viste da davanti
	if (b - a).cross(c - a).dot(n) > 0.0:
		for i in [0, 2, 1, 0, 3, 2]:
			st.add_index(base + i)
	else:
		for i in [0, 1, 2, 0, 2, 3]:
			st.add_index(base + i)
	s[1] = base + 4
	triangoli += 2


## Scatola allineata agli assi. mat: Material per tutte le facce, oppure Dictionary con le chiavi
## "su", "giu", "lati" (o "+x", "-x", "+z", "-z"); una faccia con materiale null non si disegna.
func scatola(a: Vector3, b: Vector3, mat) -> void:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	var f := func(chiave: String) -> Material:
		if mat is Material:
			return mat
		var d: Dictionary = mat
		if d.has(chiave):
			return d[chiave]
		if chiave in ["+x", "-x", "+z", "-z"]:
			return d.get("lati", null)
		return null
	var m: Material = f.call("su")
	if m:
		quad(Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3.UP, m)
	m = f.call("giu")
	if m:
		quad(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3.DOWN, m)
	m = f.call("+x")
	if m:
		quad(Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3.RIGHT, m)
	m = f.call("-x")
	if m:
		quad(Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3.LEFT, m)
	m = f.call("+z")
	if m:
		quad(Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3.BACK, m)
	m = f.call("-z")
	if m:
		quad(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3.FORWARD, m)


## Scatola girata: centro, mezze misure e base (le colonne sono gli assi della scatola).
func scatola_girata(centro: Vector3, mezze: Vector3, base: Basis, m: Material) -> void:
	var xf := Transform3D(base, centro)
	var p := func(sx: float, sy: float, sz: float) -> Vector3:
		return xf * Vector3(sx * mezze.x, sy * mezze.y, sz * mezze.z)
	var facce := [
		[Vector3.UP, [p.call(-1, 1, -1), p.call(1, 1, -1), p.call(1, 1, 1), p.call(-1, 1, 1)]],
		[Vector3.DOWN, [p.call(-1, -1, -1), p.call(1, -1, -1), p.call(1, -1, 1), p.call(-1, -1, 1)]],
		[Vector3.RIGHT, [p.call(1, -1, -1), p.call(1, 1, -1), p.call(1, 1, 1), p.call(1, -1, 1)]],
		[Vector3.LEFT, [p.call(-1, -1, -1), p.call(-1, 1, -1), p.call(-1, 1, 1), p.call(-1, -1, 1)]],
		[Vector3.BACK, [p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, 1, 1), p.call(-1, 1, 1)]],
		[Vector3.FORWARD, [p.call(-1, -1, -1), p.call(1, -1, -1), p.call(1, 1, -1), p.call(-1, 1, -1)]],
	]
	for f in facce:
		var v: Array = f[1]
		quad(v[0], v[1], v[2], v[3], (base * f[0]).normalized(), m)


## Aggiunge una mesh (tutte le superfici, con i loro materiali) trasformata da xf. Il riquadro è quello del centro.
func mesh(me: Mesh, xf: Transform3D, sostituti: Dictionary = {}) -> void:
	if me == null:
		return
	var centro := xf * me.get_aabb().get_center()
	for i in me.get_surface_count():
		var m: Material = me.surface_get_material(i)
		if m == null:
			m = preload("res://src/edificio/tavolozza.gd").mat("cemento")
		if sostituti.has(m.resource_name):
			m = sostituti[m.resource_name]
		var s := _secchio(centro, m)
		var st: SurfaceTool = s[0]
		st.append_from(me, i, xf)
		s[1] = int(s[1]) + me.surface_get_array_len(i)
		var ni: int = me.surface_get_array_index_len(i)
		triangoli += (ni if ni > 0 else me.surface_get_array_len(i)) / 3


## Aggiunge tutte le MeshInstance3D sotto `nodo` (lui compreso), con le loro posizioni relative; xf è la
## posizione di `nodo` nel mondo. `salta`: nomi dei nodi da lasciar fuori (con i loro figli).
func nodo(n: Node, xf: Transform3D, salta: Array = [], sostituti: Dictionary = {}) -> void:
	if String(n.name) in salta:
		return
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		if mi.mesh and mi.visible:
			# rispetta i materiali sostituiti sull'istanza (se Stile li mette lì), ma non al posto di quelli chiesti da
			# chi fonde: le luci che il buio spegne (costruttore.luminoso) devono restare loro
			var me: Mesh = mi.mesh
			var sost := sostituti.duplicate()
			for i in me.get_surface_count():
				var o := mi.get_surface_override_material(i)
				if o and me.surface_get_material(i) and not sostituti.has(me.surface_get_material(i).resource_name):
					sost[me.surface_get_material(i).resource_name] = o
			mesh(me, xf, sost)
	for c in n.get_children():
		if c is Node3D:
			nodo(c, xf * (c as Node3D).transform, salta, sostituti)


## Crea le MeshInstance3D (una per riquadro) sotto `padre`. Restituisce quante sono.
func costruisci(padre: Node3D, nome: String) -> int:
	var chiavi := _riquadri.keys()
	chiavi.sort()
	var n := 0
	for k in chiavi:
		var r: Dictionary = _riquadri[k]
		var am := ArrayMesh.new()
		for m in r:
			var s: Array = r[m]
			if int(s[1]) == 0:
				continue
			var st: SurfaceTool = s[0]
			st.set_material(m)
			st.commit(am)
		if am.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "%s_%d_%d" % [nome, k.x, k.y]
		mi.mesh = _con_lod(am) if CON_LOD else am
		padre.add_child(mi)
		n += 1
		Rete.respira()
	_riquadri.clear()
	return n


## La stessa mesh con i livelli di dettaglio (come fa l'importatore per i .glb): da lontano finestre, porte,
## reti e ringhiere fuse costano molto meno. Circa 0,8 s per tutto l'edificio.
func _con_lod(am: ArrayMesh) -> ArrayMesh:
	var im := ImporterMesh.new()
	for i in am.get_surface_count():
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, am.surface_get_arrays(i), [], {}, am.surface_get_material(i), am.surface_get_name(i))
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()
