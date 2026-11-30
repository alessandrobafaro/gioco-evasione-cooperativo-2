extends RefCounted
## Unione delle superfici di una mesh (la usa Stile.unisci_superfici).
##
## Un .glb ha una superficie per colore (un letto a castello: blu, gomma nera, ferro, materasso, righe) e ogni superficie
## è una chiamata di disegno. Qui le superfici opache senza luce propria diventano una sola, con il colore nei vertici
## e il materiale unico cartone_colori.gdshader, che fa la stessa ombreggiatura. Il colore sta nell'attributo CUSTOM0
## (un float: i tre byte sRGB della palette, vedi _colore_float), un dato che nessun renderer converte per conto suo;
## la conversione la fa lo shader come i renderer la fanno sui parametri «source_color». Le altre
## (vetri, luci, schermi) restano come sono. Le forme non cambiano: stessi vertici, stesse normali, stesse ossa.
##
## I livelli di dettaglio si conservano: per ogni soglia del livello unito ogni superficie usa il suo livello più
## grossolano che sta sotto quella soglia, cioè mai più grossolano di prima. Le soglie tenute distano almeno un fattore
## 1,5 l'una dall'altra, così gli indici dei livelli non si moltiplicano.

const PASSO_SOGLIE := 1.5


## La mesh unita, o null se non c'è niente da guadagnare (meno di due superfici da unire, forme di fusione, …).
## `materiali[i]`: il materiale con cui la superficie i resta da sola; `colori[i]`: il suo colore sRGB se si può unire,
## altrimenti null.
static func unisci(me: Mesh, materiali: Array, colori: Array, mat_colori: Material) -> ArrayMesh:
	if not (me is ArrayMesh) or me.get_blend_shape_count() > 0:
		return null
	var im := ImporterMesh.from_mesh(me)
	var n := im.get_surface_count()
	var gruppi := {}                      # formato compatibile → indici delle superfici
	for i in n:
		if colori[i] == null or im.get_surface_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var a := im.get_surface_arrays(i)
		if a[Mesh.ARRAY_NORMAL] == null or a[Mesh.ARRAY_VERTEX] == null:
			continue
		var k := "%s|%d" % [a[Mesh.ARRAY_BONES] != null, im.get_surface_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS]
		if not gruppi.has(k):
			gruppi[k] = []
		gruppi[k].append(i)
	var unite := {}
	for k in gruppi:
		if (gruppi[k] as Array).size() >= 2:
			for i in gruppi[k]:
				unite[i] = true
	if unite.is_empty():
		return null
	var out := ArrayMesh.new()
	for k in gruppi:
		if (gruppi[k] as Array).size() >= 2:
			_aggiungi_unite(out, im, gruppi[k], colori, mat_colori)
	for i in n:
		if not unite.has(i):
			_aggiungi_com_e(out, im, i, materiali[i])
	return out


static func _aggiungi_unite(out: ArrayMesh, im: ImporterMesh, gruppo: Array, colori: Array, mat_colori: Material) -> void:
	var vert := PackedVector3Array()
	var norm := PackedVector3Array()
	var col := PackedFloat32Array()
	var ossa := PackedInt32Array()
	var pesi := PackedFloat32Array()
	var pieni: Array[PackedInt32Array] = []      # indici completi di ogni superficie, già spostati
	var basi: Array[int] = []
	var con_ossa := false
	var flags := 0
	for i: int in gruppo:
		var a := im.get_surface_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var base := vert.size()
		basi.append(base)
		vert.append_array(v)
		norm.append_array(a[Mesh.ARRAY_NORMAL])
		col.append_array(_colore_float(colori[i], v.size()))
		if a[Mesh.ARRAY_BONES] != null:
			con_ossa = true
			ossa.append_array(a[Mesh.ARRAY_BONES])
			pesi.append_array(a[Mesh.ARRAY_WEIGHTS])
			flags = im.get_surface_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else _sequenza(v.size())
		pieni.append(_sposta(idx, base))
	var ind := PackedInt32Array()
	for p in pieni:
		ind.append_array(p)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vert
	arr[Mesh.ARRAY_NORMAL] = norm
	arr[Mesh.ARRAY_CUSTOM0] = col
	if con_ossa:
		arr[Mesh.ARRAY_BONES] = ossa
		arr[Mesh.ARRAY_WEIGHTS] = pesi
	arr[Mesh.ARRAY_INDEX] = ind
	# soglie dei livelli: quelle di tutte le superfici, tenute a passi di almeno PASSO_SOGLIE
	var tutte: Array[float] = []
	for i: int in gruppo:
		for l in im.get_surface_lod_count(i):
			tutte.append(im.get_surface_lod_size(i, l))
	tutte.sort()
	var soglie: Array[float] = []
	for t in tutte:
		if soglie.is_empty() or t >= soglie[-1] * PASSO_SOGLIE:
			soglie.append(t)
	var lods := {}
	for t in soglie:
		var li := PackedInt32Array()
		var ridotto := false
		for g in gruppo.size():
			var i: int = gruppo[g]
			var scelto := -1
			for l in im.get_surface_lod_count(i):
				if im.get_surface_lod_size(i, l) <= t:
					scelto = l
			if scelto < 0:
				li.append_array(pieni[g])
			else:
				li.append_array(_sposta(im.get_surface_lod_indices(i, scelto), basi[g]))
				ridotto = true
		if ridotto and li.size() < ind.size():
			lods[t] = li
	flags |= Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods, flags)
	var s := out.get_surface_count() - 1
	out.surface_set_material(s, mat_colori)
	out.surface_set_name(s, "colori")


static func _aggiungi_com_e(out: ArrayMesh, im: ImporterMesh, i: int, materiale: Material) -> void:
	var lods := {}
	for l in im.get_surface_lod_count(i):
		lods[im.get_surface_lod_size(i, l)] = im.get_surface_lod_indices(i, l)
	out.add_surface_from_arrays(im.get_surface_primitive_type(i), im.get_surface_arrays(i), [], lods,
		flag_formato(im.get_surface_format(i)))
	var s := out.get_surface_count() - 1
	out.surface_set_material(s, materiale)
	out.surface_set_name(s, im.get_surface_name(i))


## Della maschera di formato di una superficie, quello che va ripassato a add_surface_from_arrays: i formati degli
## attributi CUSTOM0–3 e le 8 ossa per vertice (il resto Godot lo ricava dagli array).
static func flag_formato(formato: int) -> int:
	var custom := 0
	for k in 4:
		custom |= Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM_BASE + k * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	return formato & (custom | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)


static func _sposta(idx: PackedInt32Array, base: int) -> PackedInt32Array:
	if base == 0:
		return idx
	var o := idx.duplicate()
	for k in o.size():
		o[k] += base
	return o


## n volte il colore, per ARRAY_CUSTOM0 in formato R_FLOAT: r·65536 + g·256 + b (byte sRGB), un intero sotto 2^24 che
## un float a 32 bit tiene esatto. Lo shader lo riscompone (cartone_colori.gdshader).
static func _colore_float(c: Color, n: int) -> PackedFloat32Array:
	var v := PackedFloat32Array()
	v.resize(n)
	v.fill(float(c.r8 * 65536 + c.g8 * 256 + c.b8))
	return v


static func _sequenza(n: int) -> PackedInt32Array:
	var o := PackedInt32Array()
	o.resize(n)
	for k in n:
		o[k] = k
	return o
