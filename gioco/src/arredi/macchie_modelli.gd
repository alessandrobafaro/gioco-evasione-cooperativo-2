extends RefCounted
## MacchieModelli — dove stanno le cose posate DENTRO un modello, per le loro ombre di contatto (l'occlusione ambientale
## ferma, src/stile/ombre.gd): i libri sugli scaffali, le cassette della dispensa, le pile di vassoi della stazione
## della mensa, gli oggetti sulla scrivania del direttore. Lo stesso per i pezzi che poggiano sulla base di un modello
## che si posa su un altro arredo (la torre, la tastiera e il monitor di F10_PC sulla scrivania, il pentolone sui
## fuochi, le carte sul tavolo della cella).
##
## Come, per ogni nodo radice di un modello (il «prototipo» di Arredi, sempre una mesh con le parti figlie):
##   1. le isole di geometria della mesh della radice e di ogni parte figlia (i triangoli opachi, i vertici saldati a
##      SALDA: ogni oggetto che in Blender era a sé resta un'isola anche dopo l'unione delle mesh). Le parti (ante,
##      cassetti, coperchi, le pile della lavanderia, le parti che fanno le veci di un oggetto delle regole) vanno e
##      vengono: un pezzo di una parte ha la sua macchia (la voce dice quale parte), che Arredi accende solo finché la
##      parte si vede ed è al suo posto; e una parte non fa da piano a nessun altro (quello che ci sta sopra resta
##      senza macchia);
##   2. i piani: le facce delle altre isole che guardano in su (PENDENZA: anche le facce in alto di una barra tonda),
##      in una griglia di pianta; più la base del modello, un piano senza bordi a quota della faccia più bassa;
##   3. un'isola poggia sul piano più alto, fra SOTTO_MAX sotto la sua base e DENTRO_MAX sopra (un pezzo annegato di
##      2–3 mm, una pentola sulla griglia del fornello, un PC sui piedini), che ha sotto almeno COPERTURA dei punti
##      della sua impronta (9 × 9); se nessuno basta, sul più alto che la regge da tutte le parti anche se a tratti
##      (RETE: le barre di uno scaffale a griglia, una griglia del fornello senza niente sotto). Non conta se è uno
##      strato del mobile (più di STRATO del piano sotto: il piano di lavoro sul mobile, il coperchio sulla pentola),
##      se è piatta (ALTO_MIN: fogli, etichette, tappetini), minuscola (AREA_MIN: le clip dei ripiani) o sottile
##      (SOTTILE: fili, aste, pagine, i pannelli appesi);
##   4. le isole che poggiano sullo stesso piano e si toccano diventano un pezzo solo (una fila di libri, una pila di
##      piatti, la torre con i suoi piedini), con l'impronta del loro inviluppo convesso: il rettangolo più piccolo che
##      lo contiene, tonda se l'inviluppo ne riempie meno di TONDA; se il gruppo copre dall'alto meno di PIENO_GRUPPO
##      dell'inviluppo (una fila di libri e il leggio accanto) si torna alle isole una per una. Non conta un pezzo che
##      copre dall'alto meno di PIENO della sua impronta (una cornice, la base a stella di una sedia), né uno aperto
##      sopra col fondo raso al piano (CAVO, FONDO: una cassetta, un vassoio: la macchia si vedrebbe dentro);
##   5. «dentro» (i piani del modello): non i pezzi grandi quanto il modello (GRANDE: l'intelaiatura di uno scaffale, i
##      montanti), non quelli quasi a terra (BASSO: lì c'è la macchia del modello) e solo quello che si vede da fuori:
##      almeno uno dei raggi che partono dal piano accanto al pezzo verso le viste dall'alto (ELEVAZIONE, otto
##      direzioni) esce dal modello senza trovare niente (le ante chiuse contano: dentro un armadietto chiuso niente
##      macchie); «base» (sulla base del modello) servono a chi posa il modello su un altro arredo (Arredi guarda che
##      sotto ci sia davvero un piano).
##
## Ogni macchia è una riga di numeri nel riferimento del prototipo (VOCE): centro dell'impronta e quota del piano,
## l'asse lungo, le due metà dell'impronta, quanto è alto il pezzo e quanto sta sopra il piano (fino a SOTTO_MAX:
## la griglia del fornello), se è tonda, il rettangolo del piano sotto, oltre il quale la macchia non va (resterebbe
## per aria davanti al bordo), e di chi è il pezzo (-1 la radice, k la parte "parti"[k] del nodo). Forza e sfumatura
## le decide chi le mette (Arredi), con le misure vere del mondo.
##
## Il conto costa (alcuni secondi per i prototipi del gioco): lo fa una volta per tutti lo strumento
## strumenti/arredi/macchie-modelli.gd (dalla cartella gioco/: godot --headless -s ../strumenti/arredi/macchie-modelli.gd),
## che scrive FILE (generato: non si modifica a mano) con la firma (md5) di ogni .glb. Arredi legge FILE e, se la firma
## di un modello non torna (un modello rifatto e reimportato senza rifare il file), rifà il conto di quel modello al
## caricamento e avvisa: si rigenera da solo, e lo strumento lo rimette in pari.

const VERSIONE := 3
const FILE := "res://dati/macchie-modelli.json"
## I numeri di una macchia, in quest'ordine.
const VOCE := ["cx", "y", "cz", "ux", "uz", "eu", "ev", "alto", "scarto", "tonda", "x0", "z0", "x1", "z1", "parte"]
const SALDA := 0.0002
const PENDENZA := 0.5
const SOTTO_MAX := 0.05
const DENTRO_MAX := 0.004
const LIVELLO := 0.003
const COPERTURA := 0.5
const RETE := 0.6
const STRATO := 0.7
const ALTO_MIN := 0.006
const AREA_MIN := 0.001
## Più stretti di così (metà del lato corto, m) sono fogli, fili, aste, pannelli di taglio: niente macchia.
const SOTTILE := 0.004
## «dentro» più in basso di così sulla base del modello (m): i piedi sui loro dischi, le colonne sulle loro piastre.
## Lì c'è già la macchia del modello sul pavimento.
const BASSO := 0.03
## Aste e pannelli in piedi (più alti di SNELLO volte il lato corto, se è sotto SNELLO_LATO m): parti del mobile.
const SNELLO := 6.0
const SNELLO_LATO := 0.05
## Un pezzo vuoto dentro (una cornice, un anello, la base a stella di una sedia) copre dall'alto meno di PIENO della sua
## impronta: la sua macchia starebbe sotto il vuoto.
const PIENO := 0.5
## Più pezzi che si toccano fanno una macchia sola se il loro insieme copre almeno PIENO_GRUPPO del suo inviluppo; se
## no, una macchia per pezzo.
const PIENO_GRUPPO := 0.8
## Un pezzo aperto sopra (una cassetta, un vassoio) che mostra dall'alto più di CAVO della sua impronta con il fondo a
## meno di FONDO m sopra il piano: niente macchia, si vedrebbe dentro.
const CAVO := 0.15
const FONDO := 0.006
## L'alone della macchia deve cadere sul piano: dei punti a ANELLO_FUORI m attorno al pezzo (dentro il rettangolo del
## piano) almeno ANELLO hanno sotto una faccia del piano a quella quota (le barre di una griglia, i binari di un telaio,
## il bordo di un piano stretto no: la macchia resterebbe per aria fra una barra e l'altra).
const ANELLO := 0.75
const ANELLO_FUORI := 0.02
const GRANDE := 0.6
const TONDA := 0.86
const TOCCA := 0.003
const ELEVAZIONE := 50.0
const CELLA := 0.1
## m oltre il bordo del pezzo da cui partono i raggi della vista; lunghezza dei raggi
const FUORI_RAGGI := 0.02
const LUNGO_RAGGI := 4.0
## Un piano che non finisce (la base del modello).
const SENZA_BORDO := 1000.0


## Le macchie dei nodi radice di un modello: { nodo: { "dentro": [voci], "base": [voci], "parti": [percorsi] } }.
## `nodi`: i nomi dei nodi da guardare (vuoto: tutte le radici).
static func analizza_modello(file: String, nodi: Array = []) -> Dictionary:
	var percorso := "res://modelli/%s.glb" % file
	if not ResourceLoader.exists(percorso):
		return {}
	var radice: Node = (load(percorso) as PackedScene).instantiate()
	var out := {}
	var scelti: Array = nodi if not nodi.is_empty() else radice.get_children().map(func(c: Node) -> String: return String(c.name))
	for nome in scelti:
		var p: Node3D = null
		if String(nome) != "":
			p = radice.get_node_or_null(NodePath(String(nome))) as Node3D
		elif radice.get_child_count() == 1:
			p = radice.get_child(0) as Node3D
		if p == null:
			continue
		var xf0 := p.transform
		p.transform = Transform3D.IDENTITY
		out[String(nome)] = analizza(p)
		p.transform = xf0
	radice.free()
	return out


## Le macchie di un prototipo (la sua radice all'identità): { "dentro": [voci], "base": [voci], "parti": [percorsi] }.
## L'ultimo numero di una voce («parte») dice di chi è il pezzo: -1 la mesh della radice, k la parte figlia
## parti[k] (percorso dal prototipo), la cui macchia c'è finché la parte si vede ed è al suo posto.
static func analizza(proto: Node3D) -> Dictionary:
	if not proto is MeshInstance3D or (proto as MeshInstance3D).mesh == null:
		return {"dentro": [], "base": [], "parti": []}
	var tri := _triangoli_opachi(proto as MeshInstance3D, Transform3D.IDENTITY)
	var di_chi := PackedInt32Array()
	di_chi.resize(tri.size() / 3)
	di_chi.fill(-1)
	var parti: Array = []
	for mi: MeshInstance3D in proto.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var x: Node = mi
		while x != proto and x is Node3D:
			xf = (x as Node3D).transform * xf
			x = x.get_parent()
		var facce := _triangoli_opachi(mi, xf)
		if facce.size() < 9:
			continue
		var k := parti.size()
		parti.append(String(proto.get_path_to(mi)))
		tri.append_array(facce)
		var n0 := di_chi.size()
		di_chi.resize(n0 + facce.size() / 3)
		for t in range(n0, di_chi.size()):
			di_chi[t] = k
	if tri.size() < 9:
		return {"dentro": [], "base": [], "parti": []}
	var out := _macchie(tri, _isole(tri, di_chi), proto, di_chi)
	# solo le parti che hanno una macchia, numerate di nuovo
	var nuovo := {}
	var usate: Array = []
	for chi in ["dentro", "base"]:
		for r: Array in out[chi]:
			var k := int(r[-1])
			if k < 0:
				continue
			if not nuovo.has(k):
				nuovo[k] = usate.size()
				usate.append(parti[k])
			r[-1] = nuovo[k]
	out["parti"] = usate
	return out


# ------------------------------------------------------------------------------------------------ geometria

# I triangoli opachi della mesh (tre vertici per triangolo, nel riferimento `xf`): vetri e veli trasparenti no.
static func _triangoli_opachi(mi: MeshInstance3D, xf: Transform3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var me := mi.mesh
	for s in me.get_surface_count():
		var mat := mi.get_surface_override_material(s)
		if mat == null:
			mat = me.surface_get_material(s)
		if _trasparente(mat):
			continue
		var arr := me.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			for k in v.size():
				out.append(xf * v[k])
		else:
			for k in idx.size():
				out.append(xf * v[idx[k]])
	return out


static func _trasparente(m: Material) -> bool:
	if m is BaseMaterial3D:
		return (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and (m as BaseMaterial3D).albedo_color.a < 0.999
	if m is ShaderMaterial:
		var c: Variant = (m as ShaderMaterial).get_shader_parameter("colore")
		return c is Color and (c as Color).a < 0.999
	return false


# La normale di faccia del triangolo t (Godot: davanti è il verso orario, quindi (c − a) × (b − a)), non normalizzata.
static func _normale(tri: PackedVector3Array, t: int) -> Vector3:
	var a := tri[t * 3]
	return (tri[t * 3 + 2] - a).cross(tri[t * 3 + 1] - a)


# Le isole: per ogni triangolo il numero della sua isola (vertici saldati a SALDA, union-find; mai fra triangoli di
# parti diverse, `di_chi`). Torna { "di": PackedInt32Array (isola di ogni triangolo), "n": quante, "tri": [Array di
# triangoli per isola] }.
static func _isole(tri: PackedVector3Array, di_chi: PackedInt32Array = PackedInt32Array()) -> Dictionary:
	var nt := tri.size() / 3
	var id_di := {}
	var vid := PackedInt32Array()
	vid.resize(tri.size())
	var inv := 1.0 / SALDA
	for k in tri.size():
		var q := Vector4i(roundi(tri[k].x * inv), roundi(tri[k].y * inv), roundi(tri[k].z * inv),
			di_chi[k / 3] if not di_chi.is_empty() else -1)
		var i: Variant = id_di.get(q)
		if i == null:
			i = id_di.size()
			id_di[q] = i
		vid[k] = i
	var padre := PackedInt32Array()
	padre.resize(id_di.size())
	for i in padre.size():
		padre[i] = i
	for t in nt:
		var a := _radice(padre, vid[t * 3])
		var b := _radice(padre, vid[t * 3 + 1])
		if a != b:
			padre[b] = a
		var c := _radice(padre, vid[t * 3 + 2])
		if a != c and b != c:
			padre[c] = _radice(padre, a)
	var numero := {}
	var di := PackedInt32Array()
	di.resize(nt)
	var liste: Array = []
	for t in nt:
		var r := _radice(padre, vid[t * 3])
		var n: Variant = numero.get(r)
		if n == null:
			n = liste.size()
			numero[r] = n
			liste.append([])
		di[t] = n
		(liste[n] as Array).append(t)
	return {"di": di, "n": liste.size(), "tri": liste}


static func _radice(padre: PackedInt32Array, i: int) -> int:
	var r := i
	while padre[r] != r:
		r = padre[r]
	while padre[i] != r:
		var p := padre[i]
		padre[i] = r
		i = p
	return r


# Tutte le mesh del prototipo (parti mobili comprese, al loro posto di riposo: un'anta chiusa nasconde quello che c'è
# dietro), solo le facce opache: [TriangleMesh nel riferimento del prototipo].
static func _occlusori(proto: Node3D) -> Array:
	var out: Array = []
	var nodi: Array = [proto]
	nodi.append_array(proto.find_children("*", "MeshInstance3D", true, false))
	for n in nodi:
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var x: Node = mi
		while x != proto and x is Node3D:
			xf = (x as Node3D).transform * xf
			x = x.get_parent()
		var facce := _triangoli_opachi(mi, xf)
		if facce.size() < 3:
			continue
		var tm := TriangleMesh.new()
		if tm.create_from_faces(facce):
			out.append(tm)
	return out


# ------------------------------------------------------------------------------------------------ i pezzi posati

static func _macchie(tri: PackedVector3Array, isole: Dictionary, proto: Node3D, di_chi: PackedInt32Array) -> Dictionary:
	var n: int = isole["n"]
	var liste: Array = isole["tri"]
	var di: PackedInt32Array = isole["di"]
	var chi := PackedInt32Array()       # di chi è ogni isola (-1 la radice, k la parte k)
	chi.resize(n)
	for i in n:
		chi[i] = di_chi[int((liste[i] as Array)[0])]
	# scatole delle isole e del modello
	var scatole: Array = []
	var tutto := AABB()
	for i in n:
		var b := AABB(tri[int((liste[i] as Array)[0]) * 3], Vector3.ZERO)
		for t in liste[i]:
			for j in 3:
				b = b.expand(tri[t * 3 + j])
		scatole.append(b)
		tutto = b if i == 0 else tutto.merge(b)
	var y_base := tutto.position.y
	# le facce in su, in una griglia di pianta: Vector2i → [triangoli]
	var griglia := {}
	for t in tri.size() / 3:
		var nn := _normale(tri, t)
		var l := nn.length()
		if l < 1e-10 or nn.y / l < PENDENZA:
			continue
		var b := AABB(tri[t * 3], Vector3.ZERO).expand(tri[t * 3 + 1]).expand(tri[t * 3 + 2])
		for cx in range(floori(b.position.x / CELLA), floori(b.end.x / CELLA) + 1):
			for cz in range(floori(b.position.z / CELLA), floori(b.end.z / CELLA) + 1):
				var k := Vector2i(cx, cz)
				if not griglia.has(k):
					griglia[k] = []
				(griglia[k] as Array).append(t)
	# ogni isola: poggia? su che piano?
	var poggiate: Array = []        # [isola, quota del piano, isola del piano (-1: la base), rettangolo del piano, impronta]
	for i in n:
		var sc: AABB = scatole[i]
		if sc.size.y < ALTO_MIN:
			continue
		var imp := _impronta(tri, liste[i])
		if imp.is_empty() or float(imp["area"]) < AREA_MIN or float(imp["ev"]) < SOTTILE:
			continue
		var scelto := _piano_sotto(tri, di, griglia, i, sc.position.y, imp, y_base, chi)
		if scelto.is_empty():
			continue
		var isola_piano: int = scelto[1]
		var regione: Rect2 = scelto[2]
		if isola_piano >= 0 and float(imp["area"]) > STRATO * regione.get_area():
			continue                # uno strato del mobile, non una cosa posata
		poggiate.append([i, float(scelto[0]), isola_piano, regione, imp])
	# le isole sullo stesso piano che si toccano diventano un pezzo solo
	var padre := PackedInt32Array()
	padre.resize(poggiate.size())
	for k in padre.size():
		padre[k] = k
	for a in poggiate.size():
		for b in range(a + 1, poggiate.size()):
			if int(poggiate[a][2]) != int(poggiate[b][2]) or absf(float(poggiate[a][1]) - float(poggiate[b][1])) > LIVELLO:
				continue
			if chi[int(poggiate[a][0])] != chi[int(poggiate[b][0])]:
				continue            # una parte va e viene da sé: la sua macchia resta sua
			if (scatole[poggiate[a][0]] as AABB).grow(TOCCA).intersects(scatole[poggiate[b][0]]):
				var ra := _radice(padre, a)
				var rb := _radice(padre, b)
				if ra != rb:
					padre[rb] = ra
	var gruppi := {}
	for k in poggiate.size():
		var r := _radice(padre, k)
		if not gruppi.has(r):
			gruppi[r] = []
		gruppi[r].append(k)
	# i pezzi: i gruppi che riempiono il loro inviluppo, se no i loro membri uno per uno (una fila di libri, il leggio
	# e una pila più in là: l'inviluppo coprirebbe il vuoto fra l'uno e l'altro) → [membri, impronta, triangoli]
	var pezzi: Array = []
	for r in gruppi:
		var membri: Array = gruppi[r]
		if membri.size() > 1:
			var tutti: Array = []
			for k in membri:
				tutti.append_array(liste[poggiate[k][0]])
			var imp := _impronta(tri, tutti)
			if not imp.is_empty() and _pieno(tri, tutti, imp) >= PIENO_GRUPPO:
				pezzi.append([membri, imp, tutti])
				continue
		for k in membri:
			pezzi.append([[k], poggiate[k][4], liste[poggiate[k][0]]])
	var occlusori: Array = []
	var out := {"dentro": [], "base": []}
	var area_modello := tutto.size.x * tutto.size.z
	for pz in pezzi:
		var membri: Array = pz[0]
		var imp: Dictionary = pz[1]
		var tutti: Array = pz[2]
		var cima := -INF
		var fondo := INF
		var regione: Rect2 = poggiate[membri[0]][3]
		for k in membri:
			var sc: AABB = scatole[poggiate[k][0]]
			cima = maxf(cima, sc.end.y)
			fondo = minf(fondo, sc.position.y)
			regione = regione.merge(poggiate[k][3])
		var y: float = poggiate[membri[0]][1]
		var base := int(poggiate[membri[0]][2]) < 0
		if imp.is_empty() or _pieno(tri, tutti, imp) < PIENO:
			continue
		if _scoperto(tri, tutti, imp, y) > CAVO:
			continue
		if cima - y > SNELLO * 2.0 * float(imp["ev"]) and 2.0 * float(imp["ev"]) < SNELLO_LATO:
			continue
		if not base:
			# i pezzi grandi quanto il modello sono il modello (l'intelaiatura, i montanti), non cose posate
			if float(imp["area"]) > GRANDE * area_modello or cima - y > GRANDE * tutto.size.y or y - y_base < BASSO:
				continue
			if not _anello_regge(tri, di, griglia, int(poggiate[membri[0]][2]), y, imp, regione):
				continue
			if occlusori.is_empty():
				occlusori = _occlusori(proto)
			if not _si_vede(occlusori, imp, y, regione):
				continue
		var c: Vector2 = imp["centro"]
		var u: Vector2 = imp["u"]
		(out["base" if base else "dentro"] as Array).append([_r(c.x), _r(y), _r(c.y), _r(u.x), _r(u.y), _r(imp["eu"]), _r(imp["ev"]),
			_r(cima - y), _r(fondo - y), 1 if imp["tonda"] else 0,
			_r(regione.position.x), _r(regione.position.y), _r(regione.end.x), _r(regione.end.y), chi[int(poggiate[membri[0]][0])]])
	return out


static func _r(v: float) -> float:
	return snappedf(v, 0.0001)


# L'impronta di un insieme di triangoli: il rettangolo più piccolo che contiene l'inviluppo convesso dei vertici
# (centro, asse lungo u, metà lungo u e lungo v = u girato di 90°), l'inviluppo e la sua area, e se è tonda.
static func _impronta(tri: PackedVector3Array, lista: Array) -> Dictionary:
	var punti := PackedVector2Array()
	var visti := {}
	for t in lista:
		for j in 3:
			var p := tri[t * 3 + j]
			var q := Vector2i(roundi(p.x * 2000.0), roundi(p.z * 2000.0))
			if visti.has(q):
				continue
			visti[q] = true
			punti.append(Vector2(p.x, p.z))
	if punti.size() < 3:
		return {}
	var scafo := Geometry2D.convex_hull(punti)
	if scafo.size() < 4:
		return {}
	var area := 0.0
	for k in scafo.size() - 1:
		area += scafo[k].cross(scafo[k + 1])
	area = absf(area) * 0.5
	var migliore := INF
	var esito := {}
	for k in scafo.size() - 1:
		var lato := scafo[k + 1] - scafo[k]
		if lato.length_squared() < 1e-10:
			continue
		var u := lato.normalized()
		var v := Vector2(-u.y, u.x)
		var a0 := INF
		var a1 := -INF
		var b0 := INF
		var b1 := -INF
		for p in scafo:
			var pu := p.dot(u)
			var pv := p.dot(v)
			a0 = minf(a0, pu)
			a1 = maxf(a1, pu)
			b0 = minf(b0, pv)
			b1 = maxf(b1, pv)
		var ar := (a1 - a0) * (b1 - b0)
		if ar < migliore - 1e-9:
			migliore = ar
			var eu := (a1 - a0) * 0.5
			var ev := (b1 - b0) * 0.5
			var centro := u * (a0 + a1) * 0.5 + v * (b0 + b1) * 0.5
			# l'asse lungo per primo, verso +X (o +Z)
			if ev > eu:
				var tmp := eu
				eu = ev
				ev = tmp
				u = v
			if u.x < -0.0001 or (absf(u.x) < 0.0001 and u.y < 0.0):
				u = -u
			esito = {"centro": centro, "u": u, "eu": eu, "ev": ev}
	if esito.is_empty() or float(esito["eu"]) < 0.002 or float(esito["ev"]) < 0.0005:
		return {}
	# un asse quasi dritto si raddrizza (con le stesse misure: un grado su un libro non si vede)
	var u2: Vector2 = esito["u"]
	if absf(u2.y) < 0.03:
		esito["u"] = Vector2(1, 0)
	elif absf(u2.x) < 0.03:
		esito["u"] = Vector2(0, 1)
	esito["scafo"] = scafo
	esito["area"] = area
	esito["tonda"] = area / maxf(migliore, 1e-9) < TONDA and float(esito["eu"]) < 1.35 * float(esito["ev"])
	return esito


# Quanto dell'impronta il pezzo copre dall'alto (0–1): i punti della griglia 9 × 9 dell'impronta (quelli dentro
# l'inviluppo) che stanno dentro la proiezione di un suo triangolo.
static func _pieno(tri: PackedVector3Array, lista: Array, imp: Dictionary) -> float:
	var c: Vector2 = imp["centro"]
	var u: Vector2 = imp["u"]
	var v := Vector2(-u.y, u.x)
	var su := maxf(float(imp["eu"]) * 0.9, 1e-6) / 4.0
	var sv := maxf(float(imp["ev"]) * 0.9, 1e-6) / 4.0
	var scafo: PackedVector2Array = imp["scafo"]
	var stato := PackedByteArray()        # 0 fuori dall'inviluppo, 1 da coprire, 2 coperto
	stato.resize(81)
	var dentro := 0
	for k in 81:
		var p := c + u * su * (k / 9 - 4) + v * sv * (k % 9 - 4)
		if Geometry2D.is_point_in_polygon(p, scafo):
			stato[k] = 1
			dentro += 1
	if dentro == 0:
		return 0.0
	var coperti := 0
	for t in lista:
		var q: Array = []
		for j in 3:
			var p3 := tri[int(t) * 3 + j]
			var d := Vector2(p3.x, p3.z) - c
			q.append(Vector2(d.dot(u) / su + 4.0, d.dot(v) / sv + 4.0))
		var a0 := maxi(0, ceili(minf(q[0].x, minf(q[1].x, q[2].x))))
		var a1 := mini(8, floori(maxf(q[0].x, maxf(q[1].x, q[2].x))))
		var b0 := maxi(0, ceili(minf(q[0].y, minf(q[1].y, q[2].y))))
		var b1 := mini(8, floori(maxf(q[0].y, maxf(q[1].y, q[2].y))))
		for a in range(a0, a1 + 1):
			for b in range(b0, b1 + 1):
				var k := a * 9 + b
				if stato[k] == 1 and Geometry2D.point_is_inside_triangle(Vector2(a, b), q[0], q[1], q[2]):
					stato[k] = 2
					coperti += 1
	return float(coperti) / dentro


# Quanto dell'impronta mostra dall'alto un fondo a meno di FONDO sopra il piano (0–1): i punti della griglia 9 × 9
# dell'impronta in cui la faccia più alta del pezzo sta lì (l'interno di una cassetta aperta, di un vassoio, di una
# cornice col fondo sottile). La macchia, che sta appena sopra il piano, lì si vedrebbe dentro il pezzo.
static func _scoperto(tri: PackedVector3Array, lista: Array, imp: Dictionary, y: float) -> float:
	var c: Vector2 = imp["centro"]
	var u: Vector2 = imp["u"]
	var v := Vector2(-u.y, u.x)
	var su := maxf(float(imp["eu"]) * 0.9, 1e-6) / 4.0
	var sv := maxf(float(imp["ev"]) * 0.9, 1e-6) / 4.0
	var scafo: PackedVector2Array = imp["scafo"]
	var cima := PackedFloat32Array()
	cima.resize(81)
	var dentro := 0
	for k in 81:
		cima[k] = -INF
		if Geometry2D.is_point_in_polygon(c + u * su * (k / 9 - 4) + v * sv * (k % 9 - 4), scafo):
			cima[k] = -1e9
			dentro += 1
	if dentro == 0:
		return 0.0
	for t in lista:
		var nn := _normale(tri, int(t))
		if absf(nn.y) < 1e-12 or absf(nn.y) < 0.05 * nn.length():
			continue                # di taglio: le pareti
		var p0 := tri[int(t) * 3]
		var q: Array = []
		for j in 3:
			var d := Vector2(tri[int(t) * 3 + j].x, tri[int(t) * 3 + j].z) - c
			q.append(Vector2(d.dot(u) / su + 4.0, d.dot(v) / sv + 4.0))
		var a0 := maxi(0, ceili(minf(q[0].x, minf(q[1].x, q[2].x))))
		var a1 := mini(8, floori(maxf(q[0].x, maxf(q[1].x, q[2].x))))
		var b0 := maxi(0, ceili(minf(q[0].y, minf(q[1].y, q[2].y))))
		var b1 := mini(8, floori(maxf(q[0].y, maxf(q[1].y, q[2].y))))
		for a in range(a0, a1 + 1):
			for b in range(b0, b1 + 1):
				var k := a * 9 + b
				if cima[k] == -INF or not Geometry2D.point_is_inside_triangle(Vector2(a, b), q[0], q[1], q[2]):
					continue
				var p := c + u * su * (a - 4) + v * sv * (b - 4)
				var h := p0.y - (nn.x * (p.x - p0.x) + nn.z * (p.y - p0.z)) / nn.y
				cima[k] = maxf(cima[k], h)
	var bassi := 0
	for k in 81:
		if cima[k] > -1e8 and cima[k] < y + FONDO:
			bassi += 1
	return float(bassi) / dentro


# Regge l'alone? I 16 punti a ANELLO_FUORI attorno all'impronta che stanno dentro il rettangolo del piano: almeno
# ANELLO hanno sotto una faccia in su dell'isola del piano alla quota y (e devono essere almeno 4).
static func _anello_regge(tri: PackedVector3Array, di: PackedInt32Array, griglia: Dictionary, isola: int, y: float,
		imp: Dictionary, regione: Rect2) -> bool:
	var c: Vector2 = imp["centro"]
	var u: Vector2 = imp["u"]
	var v := Vector2(-u.y, u.x)
	var eu := float(imp["eu"]) + ANELLO_FUORI
	var ev := float(imp["ev"]) + ANELLO_FUORI
	var dentro := 0
	var retti := 0
	for s in [-1.0, 1.0]:
		for t in [-0.75, -0.25, 0.25, 0.75]:
			for p: Vector2 in [c + u * s * eu + v * t * ev, c + v * s * ev + u * t * eu]:
				if not regione.has_point(p):
					continue
				dentro += 1
				for k in griglia.get(Vector2i(floori(p.x / CELLA), floori(p.y / CELLA)), []):
					if di[k] != isola:
						continue
					var p0 := tri[k * 3]
					var p1 := tri[k * 3 + 1]
					var p2 := tri[k * 3 + 2]
					if not Geometry2D.point_is_inside_triangle(p, Vector2(p0.x, p0.z), Vector2(p1.x, p1.z), Vector2(p2.x, p2.z)):
						continue
					var nn := _normale(tri, k)
					var h := p0.y - (nn.x * (p.x - p0.x) + nn.z * (p.y - p0.z)) / nn.y
					if absf(h - y) <= LIVELLO:
						retti += 1
						break
	return dentro >= 4 and retti >= ANELLO * dentro


# Il piano su cui poggia l'isola `i` (base a quota y0, impronta `imp`): [quota, isola del piano (-1: la base del
# modello), rettangolo del piano] o [].
static func _piano_sotto(tri: PackedVector3Array, di: PackedInt32Array, griglia: Dictionary, i: int, y0: float,
		imp: Dictionary, y_base: float, chi: PackedInt32Array) -> Array:
	var mio := chi[i]
	var c: Vector2 = imp["centro"]
	var u: Vector2 = imp["u"]
	var v := Vector2(-u.y, u.x)
	var scafo: PackedVector2Array = imp["scafo"]
	var basso := y0 - SOTTO_MAX
	var alto := y0 + DENTRO_MAX
	# i punti dell'impronta (9 × 9 nel rettangolo, quelli dentro l'inviluppo) e, per ognuno, le quote delle facce in su
	# delle altre isole sotto di lui nella finestra: [punto, [[quota, isola, triangolo]…]]
	var punti: Array = []
	for a in 9:
		for b in 9:
			var p := c + u * float(imp["eu"]) * (a / 4.0 - 1.0) * 0.9 + v * float(imp["ev"]) * (b / 4.0 - 1.0) * 0.9
			if not Geometry2D.is_point_in_polygon(p, scafo):
				continue
			var sotto: Array = []
			for t in griglia.get(Vector2i(floori(p.x / CELLA), floori(p.y / CELLA)), []):
				if di[t] == i:
					continue
				var p0 := tri[t * 3]
				var p1 := tri[t * 3 + 1]
				var p2 := tri[t * 3 + 2]
				if maxf(p0.y, maxf(p1.y, p2.y)) < basso or minf(p0.y, minf(p1.y, p2.y)) > alto:
					continue
				if not Geometry2D.point_is_inside_triangle(p, Vector2(p0.x, p0.z), Vector2(p1.x, p1.z), Vector2(p2.x, p2.z)):
					continue
				var nn := _normale(tri, t)
				var y := p0.y - (nn.x * (p.x - p0.x) + nn.z * (p.y - p0.z)) / nn.y
				if y >= basso and y <= alto:
					sotto.append([y, di[t], t])
			if y0 - y_base <= SOTTO_MAX:
				sotto.append([y_base, -1, -1])
			punti.append(sotto)
	if punti.size() < 4:
		return []
	# le quote, dalla più alta: la prima che regge COPERTURA dei punti (con qualcosa lì o più su), se no la più alta
	# che regge da tutte le parti a tratti (RETE)
	var quote: Array = []
	for s in punti:
		for h in s:
			quote.append(float(h[0]))
	quote.sort()
	quote.reverse()
	var livelli: Array = []
	for q in quote:
		if livelli.is_empty() or float(livelli[-1]) - q > LIVELLO:
			livelli.append(q)
	for passo in 2:
		for q: float in livelli:
			var retti := 0
			var al_livello := PackedVector2Array()
			for k in punti.size():
				var preso := false
				for h in punti[k]:
					if float(h[0]) >= q - LIVELLO:
						preso = true
						if absf(float(h[0]) - q) <= LIVELLO:
							al_livello.append(Vector2(k / 9, k % 9))
						break
				if preso:
					retti += 1
			var regge := retti >= COPERTURA * punti.size()
			if passo == 1 and not regge and al_livello.size() >= 4:
				# a tratti: i punti presi a questa quota vanno da un capo all'altro dell'impronta nei due versi
				var r := Rect2(al_livello[0], Vector2.ZERO)
				for p in al_livello:
					r = r.expand(p)
				regge = r.size.x >= RETE * 8.0 and r.size.y >= RETE * 8.0
			if regge and (passo == 0 or retti < COPERTURA * punti.size()):
				var s := _scegli(tri, di, punti, q, imp)
				# su un'altra parte (un'anta, un cassetto, la pila sotto): quella può andarsene, niente macchia
				if int(s[1]) >= 0 and chi[int(s[1])] >= 0 and chi[int(s[1])] != mio:
					return []
				return s
	return []


# Il piano scelto alla quota q: [quota media delle facce lì, isola che ne ha di più (-1 la base), rettangolo delle
# sue facce a quella quota vicino al pezzo].
static func _scegli(tri: PackedVector3Array, di: PackedInt32Array, punti: Array, q: float, imp: Dictionary) -> Array:
	var conta := {}
	var somma := 0.0
	var quante := 0
	for s in punti:
		for h in s:
			if absf(float(h[0]) - q) <= LIVELLO:
				conta[int(h[1])] = int(conta.get(int(h[1]), 0)) + 1
				somma += float(h[0])
				quante += 1
	var isola := -1
	var piu := 0
	for k in conta:
		if int(conta[k]) > piu:
			piu = conta[k]
			isola = k
	var y := somma / maxf(quante, 1)
	if isola < 0:
		return [y, -1, Rect2(-SENZA_BORDO, -SENZA_BORDO, 2.0 * SENZA_BORDO, 2.0 * SENZA_BORDO)]
	# il rettangolo delle facce in su di quell'isola a quella quota, entro 25 cm dall'impronta
	var c: Vector2 = imp["centro"]
	var raggio := Vector2(float(imp["eu"]), float(imp["eu"])) + Vector2(0.25, 0.25)
	var vicino := Rect2(c - raggio, raggio * 2.0)
	var r := Rect2()
	var primo := true
	for t in tri.size() / 3:
		if di[t] != isola:
			continue
		var p0 := tri[t * 3]
		var p1 := tri[t * 3 + 1]
		var p2 := tri[t * 3 + 2]
		var ym := maxf(p0.y, maxf(p1.y, p2.y))
		if absf(ym - y) > LIVELLO:
			continue
		var nn := _normale(tri, t)
		if nn.length_squared() < 1e-20 or nn.y / nn.length() < PENDENZA:
			continue
		var rt := Rect2(Vector2(p0.x, p0.z), Vector2.ZERO).expand(Vector2(p1.x, p1.z)).expand(Vector2(p2.x, p2.z))
		if not rt.intersects(vicino, true):
			continue
		r = rt if primo else r.merge(rt)
		primo = false
	return [y, isola, r if not primo else Rect2(c - raggio, raggio * 2.0)]


# Si vede da qualche vista dall'alto il piano accanto al pezzo? I raggi partono dal piano (dentro `regione`: un
# cassetto chiuso ha davanti il suo frontale, non il ripiano).
static func _si_vede(occlusori: Array, imp: Dictionary, y: float, regione: Rect2) -> bool:
	var c: Vector2 = imp["centro"]
	var u: Vector2 = imp["u"]
	var v := Vector2(-u.y, u.x)
	var partenze: Array = []
	for s in [-1.0, 1.0]:
		partenze.append(c + u * s * (float(imp["eu"]) + FUORI_RAGGI))
		partenze.append(c + v * s * (float(imp["ev"]) + FUORI_RAGGI))
	var dentro := regione.grow(-0.002)
	if dentro.size.x > 0.0 and dentro.size.y > 0.0:
		for k in partenze.size():
			var p: Vector2 = partenze[k]
			partenze[k] = Vector2(clampf(p.x, dentro.position.x, dentro.end.x), clampf(p.y, dentro.position.y, dentro.end.y))
	var el := deg_to_rad(ELEVAZIONE)
	for p: Vector2 in partenze:
		var da := Vector3(p.x, y + 0.01, p.y)
		for k in 8:
			var az := k * PI / 4.0 + PI / 8.0
			var dir := Vector3(cos(el) * cos(az), sin(el), cos(el) * sin(az))
			var a := da + dir * LUNGO_RAGGI
			var libero := true
			for tm: TriangleMesh in occlusori:
				if not tm.intersect_segment(da, a).is_empty():
					libero = false
					break
			if libero:
				return true
	return false


# ------------------------------------------------------------------------------------------------ il file

## La firma di un modello: l'md5 del .glb com'è stato importato (dal file .md5 che Godot scrive accanto
## all'importato, se c'è; se no dal .glb stesso), o "" se non si sa (un gioco esportato: si crede al file).
static func firma(file: String) -> String:
	var glb := "res://modelli/%s.glb" % file
	var imp := ConfigFile.new()
	if imp.load(glb + ".import") == OK:
		var dest := String(imp.get_value("remap", "path", ""))
		if dest != "":
			var testo := FileAccess.get_file_as_string(dest.get_basename() + ".md5")
			var k := testo.find("source_md5=\"")
			if k >= 0:
				return testo.substr(k + 12, 32)
	if FileAccess.file_exists(glb):
		return FileAccess.get_md5(glb)
	return ""


## Il file delle macchie: { "versione", "modelli": { file: { "firma", "nodi": { nodo: { "dentro", "base", "parti" } } } } }, con
## le voci come Array di numeri; {} se manca o è di un'altra versione.
static func leggi() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if not d is Dictionary or int((d as Dictionary).get("versione", 0)) != VERSIONE:
		return {}
	return d
