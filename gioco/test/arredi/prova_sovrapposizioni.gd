extends Node
## Prova generale delle sovrapposizioni degli arredi, senza schermo:
##   strumenti/prova.sh res://test/arredi/prova_sovrapposizioni.tscn [-- --solo <prefisso di id>] [--tutti]
## Costruisce edificio e arredi (i decori dei muri uno per uno: Decori.attivo = false) e cerca:
##  1. le coppie di arredi che si compenetrano per più di TOLL (un vertice dell'uno dentro il solido dell'altro: la
##     profondità è la distanza dalla superficie più vicina);
##  2. gli arredi che entrano nei muri o nelle finestre e nelle inferriate (le scatole di collisione dell'edificio,
##     categorie «muro» e «finestra», che sono i muri e i vani veri) per più di TOLL_MURO;
##  3. gli arredi che entrano nelle porte, nei cancelli e nelle loro cornici, chiusi, a metà e aperti (il battente che
##     gira ci deve passare) per più di TOLL_PORTA.
## Per ognuno stampa gli id, le stanze, di quanto e dove. I casi voluti stanno in ECCEZIONI con il perché; quelli
## già noti di stanze che hanno altri (da correggere lì, non qui) in NOTI: si stampano sempre, ma non fanno fallire.
## La prova fallisce per ogni caso che non è in nessuna delle due liste, e alla fine elenca le voci che non servono
## più (da togliere).
## --solo <prefisso>: solo i casi in cui c'entra un arredo il cui id comincia così (per correggere un gruppo).
## --tutti: elenca anche i casi ammessi (ECCEZIONI).
##
## Come si misura «dentro»: dal vertice si tirano sei raggi lungo gli assi della mesh dell'altro; se tutti la
## colpiscono e almeno cinque escono da una faccia (la faccia colpita guarda come il raggio: davanti è la parte da cui
## i vertici girano in senso orario, come nel resto di Godot; la normale che dà intersect_ray guarda sempre verso chi
## tira, e non serve), il vertice è dentro. Le mesh aperte (fogli, veli) quasi mai passano questa prova: i loro casi
## non si vedono. Per gli arredi grandi si guarda al più MAX_PUNTI vertici, presi a passo regolare. Prima di tutto la
## prova controlla il metodo su due scatole messe apposta una dentro l'altra.

const Decori := preload("res://src/arredi/decori.gd")
const TOLL := 0.015               # m: compenetrazione fra arredi che non si segnala (appoggi, gambe sulle linee…)
const TOLL_MURO := 0.01           # m: dentro un muro (le cose appese hanno il dorso sul muro)
const TOLL_PORTA := 0.005         # m: dentro un battente o una cornice
const MAX_PUNTI := 1500
const CELLA := 2.0                # m: la griglia per trovare i vicini
const DIREZIONI: Array[Vector3] = [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
const STATI_PORTE := [[0.0, "chiusa"], [0.5, "a metà"], [1.0, "aperta"]]

## [modello di id, modello di id o di cosa ("muro", "finestra", "porta:<id porta>"), perché] (String.match: * e ?)
## Voluti: non sono sbagli.
const ECCEZIONI := [
	["centrale_tubazione_*", "centrale_caldaia_*", "le tubazioni entrano nella caldaia: è l'attacco"],
	["centrale_tubazione_*", "centrale_accumulo_*", "le tubazioni entrano nel serbatoio d'accumulo: è l'attacco"],
	["pompe_pompe", "pompe_pozzetto", "le pompe di sollevamento stanno dentro il pozzetto, sotto il pavimento"],
	["pompe_pompe", "muro", "il tubo di mandata delle pompe, in alto, passa nel muro"],
	["pompe_pozzetto", "muro", "il pozzetto è murato nel pavimento contro la parete (1 cm, al pavimento)"],
	["officina_gabbia", "muro", "il montante d'angolo della gabbia dell'officina è murato nel pilastrino della pianta (5 cm)"],
	["officina_gabbia", "porta:pt:91", "la gabbia dell'officina tocca il battente della sua porta a sbarre (pt:91, 1 cm)"],
]
## Già noti, in stanze o cose di altri (genera.js, le regole delle stanze, gli oggetti della via 1, l'officina dove
## nessuno mette mano): da correggere lì. Non fanno fallire la prova, ma si stampano a ogni giro.
const NOTI := [
	["uffici_scrivania_*", "uffici_pc_*", "uffici: il PC (alza 0,75) affonda 3 cm nel piano della scrivania"],
	["segreteria_scrivania", "segreteria_pc", "segreteria: il PC (alza 0,75) affonda 3 cm nel piano della scrivania"],
	["tvcc_scrivania_*", "tvcc_pc", "TVCC: il PC (alza 0,75) affonda 2 cm nel piano della scrivania"],
	["archivio_scaffale_5_*", "archivio_sedia", "archivio: la sedia entra 2 cm nello scaffale"],
	["deposito_scaffale_*", "deposito_*", "deposito: gli oggetti sui ripiani affondano 1,7 cm nel ripiano"],
	["spaccio_banco_*", "spaccio_registro", "spaccio: il registro (alza 0,92) entra 5 cm nel bancone"],
	["portineria_cartello_pausa", "muro", "via 1: il cartello della pausa della portineria entra 5 cm nel muro"],
	["spogliatoio_doccia_2", "muro", "spogliatoio agenti: il box doccia entra nel muro 1 mm oltre la tolleranza"],
	["generatore_targa", "porta:s:7", "via 1: la targa del generatore entra 7 mm nel telaio della porta blindata s:7"],
	["lettore_badge_pt_17", "porta:pt:17", "il lettore di badge del portone entra 4 cm nel telaio del portone"],
	["lettore_badge_s_5", "porta:s:5", "il lettore di badge entra 5 mm nel telaio della porta blindata s:5"],
]

var _solo := ""
var _tutti := false
var _arredi: Array = []           # [{ id, nodo, piano, stanza, aabb, punti: PackedVector3Array, mesh: [ { xf, inv, tm, aabb } ] }]
var _tm := {}                     # Mesh → TriangleMesh
var _facce := {}                  # Mesh → PackedVector3Array (i vertici dei triangoli di _tm, tre per faccia)
var _punti_mesh := {}             # Mesh → PackedVector3Array (vertici senza doppioni, nel riferimento della mesh)
var _casi := []                   # [testo, id, altro]
var _ammessi := []
var _noti := []
var _eccezioni_usate := {}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--solo")
	_solo = a[i + 1] if i >= 0 and i + 1 < a.size() else ""
	_tutti = a.has("--tutti")
	Decori.attivo = false
	if not _controlla_metodo():
		get_tree().quit(1)
		return
	var t0 := Time.get_ticks_msec()
	var edificio: Node3D = load("res://scene/edificio.tscn").instantiate()
	add_child(edificio)
	var arredi: Node3D = load("res://scene/arredi.tscn").instantiate()
	add_child(arredi)
	for k in 3:
		await get_tree().physics_frame
	print("edificio e arredi in %d ms" % (Time.get_ticks_msec() - t0))
	t0 = Time.get_ticks_msec()
	_raccogli(arredi)
	print("%d arredi, %d vertici guardati (%d ms)" % [_arredi.size(), _arredi.reduce(func(s, x): return s + (x["punti"] as PackedVector3Array).size(), 0), Time.get_ticks_msec() - t0])
	t0 = Time.get_ticks_msec()
	var n1 := _fra_arredi()
	print("\n1. arredi che si compenetrano per più di %.1f cm: %d (%d ms)" % [TOLL * 100, n1, Time.get_ticks_msec() - t0])
	_stampa("arredi")
	t0 = Time.get_ticks_msec()
	var n2 := _nei_muri(edificio)
	print("\n2. arredi nei muri, nelle finestre e nelle inferriate per più di %.1f cm: %d (%d ms)" % [TOLL_MURO * 100, n2, Time.get_ticks_msec() - t0])
	_stampa("muri")
	t0 = Time.get_ticks_msec()
	var n3 := _nelle_porte(edificio)
	print("\n3. arredi nelle porte e nei cancelli (chiusi, a metà, aperti) per più di %.1f cm: %d (%d ms)" % [TOLL_PORTA * 100, n3, Time.get_ticks_msec() - t0])
	_stampa("porte")
	if _tutti and not _ammessi.is_empty():
		print("\nammessi (ECCEZIONI): %d" % _ammessi.size())
		for s in _ammessi:
			print("  " + s)
	if not _noti.is_empty():
		_noti.sort()
		print("\nnoti, da correggere da chi ha quelle stanze (NOTI, non fanno fallire): %d" % _noti.size())
		for s in _noti:
			print("  " + s)
	var vecchie := []
	for e in ECCEZIONI + NOTI:
		if not _eccezioni_usate.has(str(e)) and _solo == "":
			vecchie.append("%s / %s" % [e[0], e[1]])
	if not vecchie.is_empty():
		print("\nvoci di ECCEZIONI o NOTI che non servono più (da togliere): %s" % ", ".join(vecchie))
	var falliti := _casi.size()
	print("\nprova_sovrapposizioni: %s (%d casi, %d ammessi, %d noti)" % ["tutto a posto" if falliti == 0 else "CI SONO SOVRAPPOSIZIONI", falliti, _ammessi.size(), _noti.size()])
	get_tree().quit(0 if falliti == 0 else 1)


# ================================================================================================ raccolta

func _raccogli(arredi: Node3D) -> void:
	for pn in arredi.get_children():
		if not String(pn.name).begins_with("Piano_"):
			continue
		for a in pn.get_children():
			if not a.is_in_group("arredi"):
				continue
			var voce := _voce(a, String(a.name), String(a.get_meta("piano", "pt")))
			if voce.is_empty():
				continue
			_arredi.append(voce)


# Le mesh visibili sotto `radice` (e sue parti), con i vertici nel mondo: {} se non ce n'è.
func _voce(radice: Node3D, id: String, piano: String) -> Dictionary:
	var mesh := []
	var punti := PackedVector3Array()
	var aabb := AABB()
	for mi: MeshInstance3D in ([radice] if radice is MeshInstance3D else []) + radice.find_children("*", "MeshInstance3D", true, false):
		var m := _mesh_voce(mi)
		if m.is_empty():
			continue
		mesh.append(m)
		aabb = m["aabb"] if aabb.size == Vector3.ZERO else aabb.merge(m["aabb"])
		punti.append_array((m["xf"] as Transform3D) * _punti_di(mi.mesh))
	if mesh.is_empty():
		return {}
	if punti.size() > MAX_PUNTI:
		var passo := float(punti.size()) / MAX_PUNTI
		var scelti := PackedVector3Array()
		for k in MAX_PUNTI:
			scelti.append(punti[int(k * passo)])
		punti = scelti
	var p2 := Mondo.a_pianta(radice.global_position)
	var st: Dictionary = Mondo.stanza(piano, p2.x, p2.y)
	return {"id": id, "nodo": radice, "piano": piano, "stanza": String(st.get("id", "?")), "aabb": aabb, "punti": punti,
		"mesh": mesh, "xy": p2}


func _mesh_voce(mi: MeshInstance3D) -> Dictionary:
	if mi.mesh == null or not mi.is_visible_in_tree():
		return {}
	if not _tm.has(mi.mesh):
		_tm[mi.mesh] = mi.mesh.generate_triangle_mesh()
		_facce[mi.mesh] = (_tm[mi.mesh] as TriangleMesh).get_faces() if _tm[mi.mesh] else PackedVector3Array()
	if _tm[mi.mesh] == null:
		return {}
	var xf := mi.global_transform
	return {"mi": mi, "xf": xf, "inv": xf.affine_inverse(), "tm": _tm[mi.mesh], "facce": _facce[mi.mesh],
		"aabb": xf * mi.mesh.get_aabb()}


func _punti_di(me: Mesh) -> PackedVector3Array:
	if _punti_mesh.has(me):
		return _punti_mesh[me]
	var visti := {}
	var out := PackedVector3Array()
	for v in me.get_faces():
		var k := Vector3i((v * 1000.0).round())
		if visti.has(k):
			continue
		visti[k] = true
		out.append(v)
	_punti_mesh[me] = out
	return out


# La profondità del punto (mondo) dentro la mesh m, o -1 se è fuori.
static func _dentro(p: Vector3, m: Dictionary) -> float:
	if not (m["aabb"] as AABB).has_point(p):
		return -1.0
	var inv: Transform3D = m["inv"]
	var xf: Transform3D = m["xf"]
	var tm: TriangleMesh = m["tm"]
	var f: PackedVector3Array = m["facce"]
	var pl := inv * p
	var escono := 0
	var minimo := INF
	for i in DIREZIONI.size():
		# lungo gli assi della mesh (gli arredi sono fatti di pezzi squadrati coi loro assi): la profondità è giusta
		var dl := DIREZIONI[i]
		var r := tm.intersect_ray(pl, dl)
		if r.is_empty():
			return -1.0
		var k: int = int(r["face_index"]) * 3
		# (b − a) × (c − a) guarda dietro la faccia: il raggio esce se va da quella parte
		if (f[k + 1] - f[k]).cross(f[k + 2] - f[k]).dot(dl) < 0.0:
			escono += 1
		minimo = minf(minimo, (xf * (r["position"] as Vector3)).distance_to(p))
		if escono + (DIREZIONI.size() - i - 1) < 5:
			return -1.0          # ormai non può più essere dentro
	return minimo


# Il metodo su due scatole: un vertice della piccola dentro la grande di 5 cm, uno fuori, uno a filo; e una mesh
# specchiata (scala negativa), come certi arredi.
func _controlla_metodo() -> bool:
	var ok := true
	for specchio in [1.0, -1.0]:
		var b := BoxMesh.new()
		b.size = Vector3(1.0, 0.8, 0.6)
		var tm := b.generate_triangle_mesh()
		var xf := Transform3D(Basis.from_euler(Vector3(0.0, 0.7, 0.0)).scaled(Vector3(specchio, 1.0, 1.0)), Vector3(3.0, 1.0, -2.0))
		var m := {"xf": xf, "inv": xf.affine_inverse(), "tm": tm, "facce": tm.get_faces(), "aabb": xf * b.get_aabb()}
		var dentro := _dentro(xf * Vector3(0.45, 0.1, 0.0), m)
		var fuori := _dentro(xf * Vector3(0.55, 0.1, 0.0), m)
		var centro := _dentro(xf * Vector3(0.0, 0.0, 0.0), m)
		var bene := absf(dentro - 0.05) < 0.002 and fuori < 0.0 and absf(centro - 0.3) < 0.002
		print("controllo del metodo%s: dentro 5 cm → %.3f, fuori → %.3f, al centro (30 cm dalla faccia più vicina) → %.3f: %s"
			% [" (specchiata)" if specchio < 0.0 else "", dentro, fuori, centro, "bene" if bene else "SBAGLIATO"])
		ok = ok and bene
	return ok


# La compenetrazione massima dei vertici di `a` nelle mesh in `mesh` (e dove).
static func _quanto(punti: PackedVector3Array, mesh: Array, box: AABB) -> Array:
	var peggio := 0.0
	var dove := Vector3.ZERO
	for p in punti:
		if not box.has_point(p):
			continue
		for m in mesh:
			var d := _dentro(p, m)
			if d > peggio:
				peggio = d
				dove = p
	return [peggio, dove]


# ================================================================================================ 1. fra arredi

func _fra_arredi() -> int:
	var griglia := {}
	for i in _arredi.size():
		for c in _celle(_arredi[i]["aabb"]):
			if not griglia.has(c):
				griglia[c] = []
			griglia[c].append(i)
	var viste := {}
	var n := 0
	for c in griglia:
		var l: Array = griglia[c]
		for x in l.size():
			for y in range(x + 1, l.size()):
				var i: int = mini(l[x], l[y])
				var j: int = maxi(l[x], l[y])
				var k := Vector2i(i, j)
				if viste.has(k):
					continue
				viste[k] = true
				var a: Dictionary = _arredi[i]
				var b: Dictionary = _arredi[j]
				if a["piano"] != b["piano"] or not _riguarda(a["id"], b["id"]):
					continue
				var inter := (a["aabb"] as AABB).intersection(b["aabb"])
				if inter.size.x < TOLL or inter.size.y < TOLL or inter.size.z < TOLL:
					continue
				var box := inter.grow(0.001)
				var q1 := _quanto(a["punti"], b["mesh"], box)
				var q2 := _quanto(b["punti"], a["mesh"], box)
				var q: Array = q1 if q1[0] >= q2[0] else q2
				if q[0] <= TOLL:
					continue
				if _caso("arredi", a["id"], b["id"], "%s (%s) e %s (%s): %.1f cm, %s" % [a["id"], a["stanza"], b["id"], b["stanza"], q[0] * 100.0, _dove(a["piano"], q[1])]):
					n += 1
	return n


func _celle(b: AABB) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var c0 := Vector3i((b.position / CELLA).floor())
	var c1 := Vector3i((b.end / CELLA).floor())
	for x in range(c0.x, c1.x + 1):
		for y in range(c0.y, c1.y + 1):
			for z in range(c0.z, c1.z + 1):
				out.append(Vector3i(x, y, z))
	return out


# ================================================================================================ 2. muri e finestre

func _nei_muri(edificio: Node3D) -> int:
	# le scatole di collisione dei muri e dei vani (finestre e inferriate), nella griglia
	var scatole := []
	var griglia := {}
	for corpo: StaticBody3D in edificio.find_children("*", "StaticBody3D", true, false):
		var cat := String(corpo.get_meta("categoria", ""))
		if cat != "muro" and cat != "finestra":
			continue
		for cs in corpo.get_children():
			if not (cs is CollisionShape3D) or not ((cs as CollisionShape3D).shape is BoxShape3D) or (cs as CollisionShape3D).disabled:
				continue
			var xf := (cs as CollisionShape3D).global_transform
			var meta := ((cs as CollisionShape3D).shape as BoxShape3D).size * 0.5
			var aabb := xf * AABB(-meta, meta * 2.0)
			var i := scatole.size()
			scatole.append({"cat": cat, "xf": xf, "inv": xf.affine_inverse(), "meta": meta, "aabb": aabb})
			for c in _celle(aabb):
				if not griglia.has(c):
					griglia[c] = []
				griglia[c].append(i)
	print("  %d scatole di muri e vani" % scatole.size())
	var n := 0
	for a: Dictionary in _arredi:
		if not _riguarda(a["id"], ""):
			continue
		var candidati := {}
		for c in _celle(a["aabb"]):
			for i in griglia.get(c, []):
				candidati[i] = true
		var peggio := {}                # categoria → [profondità, dove]
		for i in candidati:
			var s: Dictionary = scatole[i]
			if not (s["aabb"] as AABB).intersects(a["aabb"]):
				continue
			var inv: Transform3D = s["inv"]
			var meta: Vector3 = s["meta"]
			for p in a["punti"]:
				var l: Vector3 = inv * p
				var d := minf(meta.x - absf(l.x), minf(meta.y - absf(l.y), meta.z - absf(l.z)))
				if d > float(peggio.get(s["cat"], [0.0])[0]):
					peggio[s["cat"]] = [d, p]
		for cat in peggio:
			if float(peggio[cat][0]) <= TOLL_MURO:
				continue
			var cosa := "muro" if cat == "muro" else "finestra o inferriata"
			if _caso("muri", a["id"], cat, "%s (%s) nel %s: %.1f cm, %s" % [a["id"], a["stanza"], cosa, float(peggio[cat][0]) * 100.0, _dove(a["piano"], peggio[cat][1])]):
				n += 1
	return n


# ================================================================================================ 3. porte

func _nelle_porte(edificio: Node3D) -> int:
	var n := 0
	var porte: Array = edificio.call("porte").values()
	for st in STATI_PORTE:
		var trovati := {}
		for p: Porta in porte:
			p._applica(float(st[0]))
		for p: Porta in porte:
			var mesh := []
			var aabb := AABB()
			var radici: Array = [p]
			for q in p._parti:
				if not (q["nodo"] as Node).is_ancestor_of(p) and not p.is_ancestor_of(q["nodo"]):
					radici.append(q["nodo"])
			for r: Node in radici:
				for mi in ([r] if r is MeshInstance3D else []) + r.find_children("*", "MeshInstance3D", true, false):
					var m := _mesh_voce(mi)
					if m.is_empty():
						continue
					mesh.append(m)
					aabb = m["aabb"] if aabb.size == Vector3.ZERO else aabb.merge(m["aabb"])
			if mesh.is_empty():
				continue
			for a: Dictionary in _arredi:
				if not (a["aabb"] as AABB).intersects(aabb) or not _riguarda(a["id"], ""):
					continue
				var inter := (a["aabb"] as AABB).intersection(aabb)
				var q := _quanto(a["punti"], mesh, inter.grow(0.001))
				if q[0] <= TOLL_PORTA:
					continue
				var k := "%s|%s" % [a["id"], p.id]
				if trovati.has(k):
					continue
				trovati[k] = true
				if _caso("porte", a["id"], "porta:" + p.id, "%s (%s) nella porta %s (%s, %s) %s: %.1f cm, %s" % [a["id"], a["stanza"], p.id, p.tipo, p.modello, st[1], float(q[0]) * 100.0, _dove(a["piano"], q[1])]):
					n += 1
	for p: Porta in porte:
		p._applica(0.0)
	return n


# ================================================================================================ elenco

func _riguarda(id1: String, id2: String) -> bool:
	return _solo == "" or id1.begins_with(_solo) or id2.begins_with(_solo)


var _per_sezione := {}

# Un caso: ammesso (ECCEZIONI), noto (NOTI) o da segnalare. Restituisce true se è da segnalare.
func _caso(sezione: String, id: String, altro: String, testo: String) -> bool:
	for lista in [ECCEZIONI, NOTI]:
		for e in lista:
			if (id.match(e[0]) and altro.match(e[1])) or (altro.match(e[0]) and id.match(e[1])):
				_eccezioni_usate[str(e)] = true
				(_ammessi if lista == ECCEZIONI else _noti).append("%s — %s" % [testo, e[2]])
				return false
	_casi.append([testo, id, altro])
	if not _per_sezione.has(sezione):
		_per_sezione[sezione] = []
	_per_sezione[sezione].append(testo)
	return true


func _stampa(sezione: String) -> void:
	var l: Array = _per_sezione.get(sezione, [])
	l.sort()
	for s in l:
		print("  " + s)


func _dove(piano: String, p: Vector3) -> String:
	var q := Mondo.a_pianta(p)
	return "%s (%.2f, %.2f) a %.2f m" % [piano, q.x, q.y, p.y - float(Mondo.QUOTA.get(piano, 0.0))]
