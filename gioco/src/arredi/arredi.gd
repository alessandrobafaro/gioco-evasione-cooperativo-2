extends Node3D
## Arredi — i modelli nelle stanze (vedi ARCHITETTURA.md, sezione «arredi»).
##
## In _ready() legge res://dati/arredi.json e mette ogni arredo sotto il nodo del suo piano (Piano_s, Piano_pt, …):
##   Arredi
##   ├─ Piano_pt
##   │  └─ <id>  (Node3D, gruppo "arredi", meta "modello", "nodo", "etichette", "piano", "fonte"; davanti verso -Z)
##   │     ├─ <nodo del modello>   (es. B1_LettoACastello, girato di 180°: nel glb il davanti è +Z)
##   │     │  └─ parti mobili e biancheria con i loro nomi (B1_MaterassoSotto, B2_Anta, …)
##   │     └─ Collisione  (StaticBody3D su Mondo.STRATO_MONDO, più STRATO_VISTA se è alto più di 1,5 m)
##   └─ Punti
##      └─ <id>  (Marker3D, gruppo "arredi_punti"): punti segnati per le regole (porte dell'edificio, botole, …)
##
## quota_appoggio(piano, x, y, da, a): il piano di seduta o il materasso sotto un punto (vedi la funzione).
##
## Le voci di arredi.json (le scrive strumenti/arredi/genera.js) hanno i campi del contratto
## { id, modello, nodo, piano, x, y, dir, alza, collisione, etichette } e, in più:
##   collisione  "scatola" (l'ingombro del modello), "nessuna", o una lista di scatole nello spazio del modello
##               ["scatola", cx, cy, cz, larghezza X, altezza Y, profondità Z] (tavoli con gli sgabelli, gabbie, cella frigo);
##   scala       [sx, sy, sz], facoltativa; sx negativo = modello specchiato (i letti delle celle nord); i nodi
##               con «Scritta» nel nome si spostano ma non si specchiano (la gabbia degli attrezzi, D3_Scritta);
##               si moltiplica per la scala delle proporzioni (sotto);
##   togli       nomi di nodi del modello da togliere (la parete in comune fra due box doccia);
##   ingombro    il rettangolo di pianta [x, y, w, h] (o il cerchio [x, y, r]) che l'arredo rappresenta;
##   fonte       "pianta" (ingombro di piante.json), "dettaglio" (solo nelle tavole di gen3.js: la simulazione non lo
##               conosce), "aggiunto" (estintori, cartelli, lettori di badge, cestini, oggetti di scena).
## Proporzioni (res://dati/proporzioni.json, ARCHITETTURA.md «La statura delle persone»): ogni arredo è alto
## Mondo.SCALA_ALTEZZE volte la sua misura vera; «solo_altezza» (1, K, 1: l'ingombro in pianta resta, il modo di chi non
## è nominato) o «uniforme» (K, K, K); l'«alza» di arredi.json si moltiplica per K (quello che sta sopra un arredo resta
## appoggiato); «soffitto» [da, fino]: le mesh si allungano sopra «da» perché quello che sta sopra «fino» (condotti,
## tubi, tiranti) resti dov'era, al soffitto. La quota dei sedili, dei materassi e dei piani segue da sé (i triangoli).
## Le soglie in altezza (ALTEZZA_VISTA, SENZA_COLLISIONE) hanno la stessa scala: si comportano come prima.
## I modelli vengono da Stile.modello() una volta per file; ogni arredo ne è una copia, che condivide mesh e materiali.
## Gli oggetti piccoli smettono di essere disegnati da lontano (visibility range), così i 32 blocchi di celle e le
## decine di tavoli costano poco quando non si vedono. Le superfici di colore pieno di ogni modello sono unite in una
## (Stile.unisci_superfici) e ogni piano ha il suo strato di resa (Visibilita.CONTENUTO): la telecamera disegna solo
## gli arredi dei piani che si possono vedere. Nodi, nomi e visibilità restano quelli di sempre.

const Unione := preload("res://src/stile/unione.gd")
const Visibilita := preload("res://src/edificio/visibilita.gd")
const FILE := "res://dati/arredi.json"
const FILE_PUNTI := "res://dati/arredi-punti.json"
const FILE_PROPORZIONI := "res://dati/proporzioni.json"
const _Mondo := preload("res://src/nucleo/mondo.gd")
const K: float = _Mondo.SCALA_ALTEZZE
const ALTEZZA_VISTA := 1.5 * K          # più alti di così bloccano anche lo sguardo
const SENZA_COLLISIONE := 1.8 * K       # quello che comincia più in alto di così (appeso) non ha collisione
## distanza oltre la quale un pezzo non si disegna più, secondo il suo lato più lungo
const DISTANZE := [[0.3, 14.0], [0.7, 24.0], [1.6, 40.0]]

var statistiche := {}

var _per_id := {}
var _per_etichetta := {}
var _scene := {}            # modello → nodo radice del glb (con i figli prototipo)
var _prototipi := {}        # "modello|nodo" → Node3D
var _ingombri := {}         # "modello|nodo" → AABB nello spazio del modello
var _forme := {}            # "x,y,z" → BoxShape3D condivisa
var _specchiati := {}       # "modello|nodo" → prototipo specchiato sull'asse X
var _triangoli := {}        # Mesh → triangoli
var _appoggi := {}          # arredo → [global_transform, ingombro nel mondo, MeshInstance3D] (per quota_appoggio)
var _triangoli_mesh := {}   # Mesh → TriangleMesh (per quota_appoggio)
var _proporzioni := {}      # "modello|nodo" → { modo, soffitto } (dati/proporzioni.json)
var _predefinito := "solo_altezza"
var _allungati := {}        # "modello|nodo" → prototipo con le mesh allungate fino al soffitto


func _ready() -> void:
	costruisci()


## Rifà tutto da capo (lo chiama _ready).
func costruisci() -> void:
	var t0 := Time.get_ticks_usec()
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_per_id.clear()
	_per_etichetta.clear()
	_appoggi.clear()
	var voci: Array = _leggi(FILE)
	_leggi_proporzioni()
	var piani := {}
	for p in Mondo.PIANI:
		var n := Node3D.new()
		n.name = "Piano_" + p
		add_child(n)
		piani[p] = n
	var fatti := 0
	for v in voci:
		var a := _crea(v)
		if a == null:
			continue
		(piani.get(String(v.get("piano", "pt")), piani["pt"]) as Node3D).add_child(a)
		fatti += 1
	# lo strato di resa del piano: la telecamera disegna solo i piani che si possono vedere (Edificio/Visibilita)
	for p in piani:
		if Visibilita.CONTENUTO.has(p):
			Visibilita.etichetta(piani[p], Visibilita.CONTENUTO[p])
	var cont_punti := Node3D.new()
	cont_punti.name = "Punti"
	add_child(cont_punti)
	for v in _leggi(FILE_PUNTI):
		cont_punti.add_child(_crea_punto(v))
	for k in _scene:
		(_scene[k] as Node).free()
	for k in _specchiati:
		(_specchiati[k] as Node).free()
	for k in _allungati:
		(_allungati[k] as Node).free()
	_scene.clear()
	_prototipi.clear()
	_specchiati.clear()
	_allungati.clear()
	statistiche = _conta(Time.get_ticks_usec() - t0, fatti, voci.size())


## L'arredo (o il punto) con quell'id, o null.
func trova(id: String) -> Node3D:
	return _per_id.get(id)


## Tutti gli arredi (e i punti) che hanno quell'etichetta.
func con_etichetta(etichetta: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.assign(_per_etichetta.get(etichetta, []))
	return out


## Mostra o nasconde gli arredi di un piano (per chi vuole disegnare solo il piano dove sta la telecamera).
func mostra_piano(piano: String, si: bool) -> void:
	var n := get_node_or_null("Piano_" + piano) as Node3D
	if n:
		n.visible = si


## La quota, sopra il pavimento del piano, della superficie di arredo più alta sotto il punto di pianta (x, y),
## cercata scendendo da `da` fino ad `a` metri sopra il pavimento; NAN se lì non c'è niente. Guarda i triangoli dei
## modelli, non le scatole di collisione (troppo grossolane): serve a mettere chi siede sul sedile e chi è sdraiato
## sul materasso (Popolazione). Gli arredi si spostano solo se spinti (i carrelli): l'ingombro si ricalcola.
func quota_appoggio(piano: String, x: float, y: float, da: float, a: float) -> float:
	var n := get_node_or_null("Piano_" + piano) as Node3D
	if n == null:
		return NAN
	var q0 := float(Mondo.QUOTA.get(piano, 0.0))
	var inizio := Vector3(x, q0 + da, y)
	var fine := Vector3(x, q0 + a, y)
	var migliore := NAN
	for ar: Node3D in n.get_children():
		var voce: Array = _appoggi.get(ar, [])
		if voce.is_empty() or not (voce[0] as Transform3D).is_equal_approx(ar.global_transform):
			voce = [ar.global_transform, _ingombro_mondo(ar), ar.find_children("*", "MeshInstance3D", true, false)]
			_appoggi[ar] = voce
		var box: AABB = voce[1]
		if x < box.position.x or x > box.end.x or y < box.position.z or y > box.end.z \
				or box.position.y > inizio.y or box.end.y < fine.y:
			continue
		for mi: MeshInstance3D in voce[2]:
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			if not _triangoli_mesh.has(mi.mesh):
				_triangoli_mesh[mi.mesh] = mi.mesh.generate_triangle_mesh()
			var tm: TriangleMesh = _triangoli_mesh[mi.mesh]
			if tm == null:
				continue
			var inv := mi.global_transform.affine_inverse()
			var r := tm.intersect_segment(inv * inizio, inv * fine)
			if r.is_empty():
				continue
			var h := (mi.global_transform * (r["position"] as Vector3)).y - q0
			if is_nan(migliore) or h > migliore:
				migliore = h
	return migliore


func _ingombro_mondo(ar: Node3D) -> AABB:
	var out := AABB()
	var vuoto := true
	for mi: MeshInstance3D in ar.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		out = b if vuoto else out.merge(b)
		vuoto = false
	return out


# ------------------------------------------------------------------------------------------------ costruzione

func _crea(v: Dictionary) -> Node3D:
	var modello := String(v.get("modello", ""))
	var nodo := String(v.get("nodo", ""))
	var proto := _prototipo(modello, nodo)
	if proto == null:
		push_warning("Arredi: %s: manca %s/%s" % [v.get("id"), modello, nodo])
		return null
	var a := Node3D.new()
	a.name = String(v["id"])
	var piano := String(v.get("piano", "pt"))
	var alza := float(v.get("alza", 0.0)) * K
	a.position = Mondo.a_mondo(piano, float(v["x"]), float(v["y"]), alza)
	a.rotation.y = Mondo.rot_y(float(v.get("dir", 0.0)))
	var sc := _scala(v)
	var chiave := modello + "|" + nodo
	if _proporzione(chiave).has("soffitto"):
		var s0: Array = _proporzione(chiave)["soffitto"]
		proto = _allungato(chiave, proto, float(s0[0]), float(s0[1]))
		chiave += "|allungato"
	if sc.x < 0.0:
		proto = _specchiato(chiave, proto)
	var m: Node3D = proto.duplicate()
	m.rotation.y = PI        # nel glb il davanti è +Z, nel nodo di gioco è -Z
	m.scale = sc.abs()
	for t in v.get("togli", []):
		var via := m.find_child(String(t), true, false)
		if via:
			via.get_parent().remove_child(via)
			via.free()
	a.add_child(m)
	var corpo := _collisione(v, chiave, sc, alza)
	if corpo:
		a.add_child(corpo)
	var et := PackedStringArray(v.get("etichette", []))
	a.set_meta("modello", modello)
	a.set_meta("nodo", nodo)
	a.set_meta("etichette", et)
	a.set_meta("piano", piano)
	a.set_meta("fonte", String(v.get("fonte", "")))
	a.add_to_group("arredi")
	_indicizza(a, et)
	return a


func _crea_punto(v: Dictionary) -> Marker3D:
	var p := Marker3D.new()
	p.name = String(v["id"])
	var piano := String(v.get("piano", "pt"))
	p.position = Mondo.a_mondo(piano, float(v["x"]), float(v["y"]), float(v.get("alza", 0.0)) * K)
	p.rotation.y = Mondo.rot_y(float(v.get("dir", 0.0)))
	var et := PackedStringArray(v.get("etichette", []))
	p.set_meta("etichette", et)
	p.set_meta("piano", piano)
	if v.has("porta"):
		p.set_meta("porta", String(v["porta"]))
	if v.has("nota"):
		p.set_meta("nota", String(v["nota"]))
	p.add_to_group("arredi_punti")
	_indicizza(p, et)
	return p


func _indicizza(n: Node3D, et: PackedStringArray) -> void:
	if _per_id.has(String(n.name)):
		push_warning("Arredi: id doppio %s" % n.name)
	_per_id[String(n.name)] = n
	for e in et:
		if not _per_etichetta.has(e):
			_per_etichetta[e] = []
		_per_etichetta[e].append(n)


func _scala(v: Dictionary) -> Vector3:
	var s: Array = v.get("scala", [1, 1, 1])
	return Vector3(float(s[0]), float(s[1]), float(s[2])) * scala_proporzioni(String(v.get("modello", "")) + "|" + String(v.get("nodo", "")))


## La scala delle proporzioni di un arredo ("modello|nodo"): (1, K, 1) o (K, K, K), vedi dati/proporzioni.json;
## «ritocco» moltiplica l'altezza dei modelli che sono già più alti del vero (le sedute di alcune sedie).
func scala_proporzioni(chiave: String) -> Vector3:
	if _proporzioni.is_empty():
		_leggi_proporzioni()
	var p := _proporzione(chiave)
	var r := float(p.get("ritocco", 1.0))
	match String(p.get("modo", _predefinito)):
		"uniforme":
			return Vector3(K, K * r, K)
		"fisso":
			return Vector3(1.0, r, 1.0)
	return Vector3(1.0, K * r, 1.0)


func _proporzione(chiave: String) -> Dictionary:
	return _proporzioni.get("modelli", {}).get(chiave, {})


func _leggi_proporzioni() -> void:
	var f := FileAccess.open(FILE_PROPORZIONI, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	if not d is Dictionary:
		push_error("Arredi: non trovo %s" % FILE_PROPORZIONI)
		d = {"modelli": {}}
	_proporzioni = d
	_predefinito = String(d.get("predefinito", "solo_altezza"))


# Il prototipo con le mesh allungate verso il soffitto ("soffitto": [da, fino] in proporzioni.json), una volta sola.
# Il nodo dell'arredo ha poi la scala K in altezza: qui la quota y (nel riferimento del prototipo) diventa g(y), con
# g(y) = y fino a «da» (scalato come il resto), g(y) = y / K da «fino» in su (dopo la scala resta dov'era) e una retta in
# mezzo. Le parti mobili e i posti degli oggetti stanno sotto «da» e non cambiano.
func _allungato(chiave: String, proto: Node3D, da: float, fino: float) -> Node3D:
	if _allungati.has(chiave):
		return _allungati[chiave]
	var p: Node3D = proto.duplicate()
	var fatte := {}
	for mi: MeshInstance3D in [p] + p.find_children("*", "MeshInstance3D", true, false) if p is MeshInstance3D else p.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != p and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var k := "%d|%s" % [mi.mesh.get_instance_id(), var_to_str(xf)]
		if not fatte.has(k):
			var inv := xf.affine_inverse()
			var vertice := func(q: Vector3) -> Vector3:
				var r := xf * q
				r.y = allunga_quota(r.y, da, fino)
				return inv * r
			var normale := func(q: Vector3, nn: Vector3) -> Vector3:
				# la normale con la pendenza di g nel punto (la scala in altezza va divisa)
				var y := (xf * q).y
				var d := 1.0 if y <= da else (1.0 / K if y >= fino else (fino / K - da) / (fino - da))
				var nr := xf.basis * nn
				nr.y /= d
				return (inv.basis * nr).normalized()
			fatte[k] = _trasforma_mesh(mi.mesh, vertice, normale)
		mi.mesh = fatte[k]
	_allungati[chiave] = p
	_ingombri[chiave + "|allungato"] = _aabb(p, Transform3D.IDENTITY)
	return p


## g(y) di _allungato.
static func allunga_quota(y: float, da: float, fino: float) -> float:
	if y <= da:
		return y
	if y >= fino:
		return y / K
	return da + (y - da) * (fino / K - da) / (fino - da)


# Il pezzo `nodo` del file `modello`, preparato una volta: le copie condividono mesh e materiali.
func _prototipo(modello: String, nodo: String) -> Node3D:
	var chiave := modello + "|" + nodo
	if _prototipi.has(chiave):
		return _prototipi[chiave]
	if not _scene.has(modello):
		var s: Node3D = Stile.modello(modello)
		if s == null:
			return null
		Stile.unisci_superfici(s)
		_scene[modello] = s
	var radice: Node3D = _scene[modello]
	var p: Node3D = radice.get_node_or_null(NodePath(nodo)) if nodo != "" else (radice.get_child(0) if radice.get_child_count() == 1 else null)
	if p == null:
		return null
	p.transform = Transform3D.IDENTITY
	_prepara(p)
	_prototipi[chiave] = p
	_ingombri[chiave] = _aabb(p, Transform3D.IDENTITY)
	return p


# "scala" con la X negativa vuol dire specchiato. Una scala negativa sul nodo farebbe vedere le facce dal di dentro (nel
# renderer Compatibility i modelli diventano neri): si fa invece una copia del prototipo con le mesh specchiate davvero
# (vertici e normali con la X cambiata di segno, triangoli girati), una volta sola, che le copie condividono.
# Le parti mobili restano al loro posto specchiato: chi le ruota attorno a Y o a Z deve cambiare il segno dell'angolo
# (attorno a X no: il materasso del letto a castello si alza come prima).
func _specchiato(chiave: String, proto: Node3D) -> Node3D:
	if _specchiati.has(chiave):
		return _specchiati[chiave]
	var p: Node3D = proto.duplicate()
	var mesh_fatte := {}
	_specchia_nodo(p, true, mesh_fatte)
	_specchiati[chiave] = p
	if not _ingombri.has(chiave) and _ingombri.has(chiave.trim_suffix("|allungato")):
		_ingombri[chiave] = _aabb(p, Transform3D.IDENTITY)
	return p


func _specchia_nodo(n: Node, radice: bool, fatte: Dictionary) -> void:
	if n is Node3D and not radice and String(n.name).contains("Scritta"):
		# le scritte (D3_Scritta, il cartello ATTREZZI) si spostano dove va il loro posto ma non si specchiano:
		# si leggono sempre per il verso giusto
		var ts := (n as Node3D).transform
		ts.origin.x = -ts.origin.x
		(n as Node3D).transform = ts
		return
	if n is Node3D and not radice:
		var t := (n as Node3D).transform
		var m := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
		t.basis = m * t.basis * m
		t.origin.x = -t.origin.x
		(n as Node3D).transform = t
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mi := n as MeshInstance3D
		if not fatte.has(mi.mesh):
			fatte[mi.mesh] = _specchia_mesh(mi.mesh)
		mi.mesh = fatte[mi.mesh]
	for c in n.get_children():
		_specchia_nodo(c, false, fatte)


func _specchia_mesh(m: Mesh) -> ArrayMesh:
	return _trasforma_mesh(m, func(q: Vector3) -> Vector3: return Vector3(-q.x, q.y, q.z),
		func(_q: Vector3, nn: Vector3) -> Vector3: return Vector3(-nn.x, nn.y, nn.z), true)


# Una copia della mesh con i vertici mossi da `vertice(q)` e le normali da `normale(q, n)`; `specchia`: i triangoli si
# girano (e le tangenti) perché le facce restino davanti. Tiene gli altri attributi (anche quelli delle superfici unite)
# e i livelli di dettaglio (ImporterMesh).
func _trasforma_mesh(m: Mesh, vertice: Callable, normale: Callable, specchia := false) -> ArrayMesh:
	var im := ImporterMesh.from_mesh(m)
	var out := ArrayMesh.new()
	for i in im.get_surface_count():
		var arr := im.get_surface_arrays(i)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var prima := v.duplicate()
		for k in v.size():
			v[k] = vertice.call(v[k])
		arr[Mesh.ARRAY_VERTEX] = v
		if arr[Mesh.ARRAY_NORMAL] != null:
			var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for k in nn.size():
				nn[k] = normale.call(prima[k], nn[k])
			arr[Mesh.ARRAY_NORMAL] = nn
		if specchia and arr[Mesh.ARRAY_TANGENT] != null:
			var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
			for k in range(0, tg.size(), 4):
				tg[k] = -tg[k]
				tg[k + 3] = -tg[k + 3]
			arr[Mesh.ARRAY_TANGENT] = tg
		if specchia and arr[Mesh.ARRAY_INDEX] != null:
			arr[Mesh.ARRAY_INDEX] = _gira_triangoli(arr[Mesh.ARRAY_INDEX])
		var lods := {}
		for l in im.get_surface_lod_count(i):
			var ind := im.get_surface_lod_indices(i, l)
			lods[im.get_surface_lod_size(i, l)] = _gira_triangoli(ind) if specchia else ind
		out.add_surface_from_arrays(im.get_surface_primitive_type(i), arr, [], lods, Unione.flag_formato(im.get_surface_format(i)))
		out.surface_set_material(i, im.get_surface_material(i))
		out.surface_set_name(i, im.get_surface_name(i))
	return out


func _gira_triangoli(idx: PackedInt32Array) -> PackedInt32Array:
	for k in range(0, idx.size() - 2, 3):
		var a := idx[k + 1]
		idx[k + 1] = idx[k + 2]
		idx[k + 2] = a
	return idx


# Distanze di disegno e ombre dei pezzi piccoli, una volta sul prototipo.
func _prepara(n: Node) -> void:
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		var lato := 0.0
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			var s := (g as MeshInstance3D).mesh.get_aabb().size
			lato = maxf(s.x, maxf(s.y, s.z))
		for d in DISTANZE:
			if lato < float(d[0]):
				g.visibility_range_end = float(d[1])
				g.visibility_range_end_margin = 1.0
				break
		if lato < 0.3:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_prepara(c)


func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var vuoto := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out = xf * (n as MeshInstance3D).mesh.get_aabb()
		vuoto = false
	for c in n.get_children():
		if c is Node3D:
			var a := _aabb(c, xf * (c as Node3D).transform)
			if a.size != Vector3.ZERO:
				out = a if vuoto else out.merge(a)
				vuoto = false
	return out


# Collisione ferma: "scatola" (l'ingombro del modello), "nessuna", oppure una lista di scatole nello spazio del
# modello: ["scatola", cx, cy, cz, larghezza, altezza, profondità].
func _collisione(v: Dictionary, chiave: String, sc: Vector3, alza: float) -> StaticBody3D:
	var c: Variant = v.get("collisione", "scatola")
	var scatole := []          # [centro nel modello, dimensioni]
	if c is String:
		if c == "nessuna":
			return null
		var a: AABB = _ingombri.get(chiave, AABB())
		var y0 := maxf(a.position.y, -alza / maxf(sc.y, 0.001))     # non sotto il pavimento
		var y1 := a.end.y
		if a.size == Vector3.ZERO or y1 - y0 < 0.05 or y0 * sc.y + alza > SENZA_COLLISIONE:
			return null
		scatole.append([Vector3(a.get_center().x, (y0 + y1) / 2.0, a.get_center().z), Vector3(a.size.x, y1 - y0, a.size.z)])
	elif c is Array:
		for f in c:
			if f is Array and f.size() == 7 and String(f[0]) == "scatola":
				scatole.append([Vector3(f[1], f[2], f[3]), Vector3(f[4], f[5], f[6])])
	if scatole.is_empty():
		return null
	var corpo := StaticBody3D.new()
	corpo.name = "Collisione"
	corpo.collision_mask = 0
	var cima := 0.0
	for s in scatole:
		var centro: Vector3 = s[0]
		var dim: Vector3 = (s[1] as Vector3) * sc.abs()
		var cs := CollisionShape3D.new()
		cs.shape = _forma(dim)
		# dallo spazio del modello a quello dell'arredo: scala, poi mezzo giro attorno a Y
		cs.position = Vector3(-centro.x * sc.x, centro.y * sc.y, -centro.z * sc.z)
		corpo.add_child(cs)
		cima = maxf(cima, alza + cs.position.y + dim.y / 2.0)
	corpo.collision_layer = Mondo.STRATO_MONDO | (Mondo.STRATO_VISTA if cima > ALTEZZA_VISTA else 0)
	return corpo


func _forma(dim: Vector3) -> BoxShape3D:
	var k := "%.3f,%.3f,%.3f" % [dim.x, dim.y, dim.z]
	if not _forme.has(k):
		var b := BoxShape3D.new()
		b.size = dim
		_forme[k] = b
	return _forme[k]


func _leggi(percorso: String) -> Array:
	var f := FileAccess.open(percorso, FileAccess.READ)
	if f == null:
		push_error("Arredi: non trovo %s" % percorso)
		return []
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Array else []


# ------------------------------------------------------------------------------------------------ misure

func _conta(us: int, fatti: int, voci: int) -> Dictionary:
	var s := {"tempo_ms": us / 1000.0, "voci": voci, "arredi": fatti, "punti": get_tree().get_nodes_in_group("arredi_punti").size() if is_inside_tree() else 0,
		"mesh": 0, "superfici": 0, "triangoli": 0, "corpi": 0, "forme": 0, "forme_condivise": _forme.size(), "mesh_condivise": 0, "per_piano": {}}
	var risorse := {}
	for p in Mondo.PIANI:
		var n := get_node_or_null("Piano_" + p)
		if n == null:
			continue
		var c := {"arredi": n.get_child_count(), "mesh": 0, "superfici": 0, "triangoli": 0}
		_conta_nodo(n, c, s, risorse)
		s["per_piano"][p] = c
		s["mesh"] += c["mesh"]
		s["superfici"] += c["superfici"]
		s["triangoli"] += c["triangoli"]
	s["mesh_condivise"] = risorse.size()
	return s


func _conta_nodo(n: Node, c: Dictionary, s: Dictionary, risorse: Dictionary) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var m := (n as MeshInstance3D).mesh
		risorse[m] = true
		c["mesh"] += 1
		c["superfici"] += m.get_surface_count()
		c["triangoli"] += _tri(m)
	elif n is StaticBody3D:
		s["corpi"] += 1
		s["forme"] += n.get_child_count()
	for k in n.get_children():
		_conta_nodo(k, c, s, risorse)


func _tri(m: Mesh) -> int:
	if _triangoli.has(m):
		return _triangoli[m]
	var t := 0
	for i in m.get_surface_count():
		var arr := m.surface_get_arrays(i)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		t += (idx.size() if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	_triangoli[m] = t
	return t
