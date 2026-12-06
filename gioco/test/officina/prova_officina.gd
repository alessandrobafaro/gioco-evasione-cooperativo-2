extends Node
## L'officina nella partita vera, in un processo solo (server locale):
##   1. nessun arredo dell'officina entra in un altro: per ogni coppia di arredi i cui ingombri si toccano, i lati dei
##      triangoli di ognuno contro le facce dell'altro (un lato che passa da parte a parte una faccia è un incrocio);
##      e le facce gialle delle sagome guardano la stanza (girate verso il muro non si vedrebbero);
##   2. il corridoio (dalla porta a sbarre fino alla porta della gabbia) e gli spazi davanti alle porte sono liberi:
##      niente ingombri di pianta (dati/arredi.json), niente modelli fra 5 cm e 2 m da terra, nessuna cella piena nella
##      griglia della simulazione, nessun posto di lavoro dentro; e la larghezza libera fra le due file;
##   3. i posti di lavoro (luoghi della routine, il capo d'arte, il tecnico) e i posti davanti ai contenitori si
##      raggiungono con l'A* della simulazione dal corridoio dell'Ala D;
##   4. C, un giocatore vero con le collisioni, entra dalla porta a sbarre e va a ogni posto di lavoro e davanti a ogni
##      contenitore; con i tasti veri prende e rimette ogni oggetto (E «Prendi …», o «Prendi qualcosa» e la scelta; E
##      «Rimetti …»/«Posa …»): preso, l'oggetto è suo e il suo posto è vuoto (la sagoma resta), rimesso torna com'era;
##      uno lo posa a terra e lo riprende, uno lo dà a D;
##   5. da fuori della gabbia (lungo le due grate e davanti alla sua porta chiusa) non si arriva a niente di dentro;
##   6. il piede di porco (via 1) si prende e si rimette come prima: la sua sagoma resta, la parte si nasconde;
##   7. misure: i modelli degli oggetti dell'officina (mesh, triangoli) e i byte del loro stato in rete;
##   8. la mattina della simulazione: chi lavora in officina si ferma sui posti di lavoro, mai nel corridoio.
## Nessuno guarda (Gioco.sguardo.filtro_osservatori): qui si prova la stanza, non le regole su chi vede.
## Uso:  strumenti/prova.sh res://test/officina/prova_officina.tscn [-- --senza-giornata] [--solo-stanza]

const Attrezzi := preload("res://test/via1/attrezzi.gd")
const Piedi := preload("res://test/collaudo/piedi.gd")
const M := preload("res://test/proporzioni/misure.gd")

const STANZA := Rect2(13.0, 36.4, 13.0, 7.6)
## Il corridoio: dalla porta a sbarre (pt:84, muro nord) verso sud, poi verso est lungo la stanza fino alla gabbia.
const CORRIDOIO := {
	"ingresso dalla porta a sbarre": Rect2(14.4, 36.45, 1.2, 2.15),
	"corridoio fra macchine e banchi": Rect2(14.5, 38.6, 10.9, 1.7),
}
## Gli spazi davanti alle porte (profondi 0,9 m, larghi quanto la porta), dalla parte dell'officina e della gabbia.
const DAVANTI_PORTE := {
	"porta a sbarre pt:84 (dentro)": Rect2(14.0, 36.45, 1.2, 0.9),
	"porta di servizio pt:83 (dentro)": Rect2(13.05, 41.6, 0.9, 0.9),
	"porta della gabbia pt:91 (fuori)": Rect2(24.5, 39.85, 0.9, 0.9),
	"porta della gabbia pt:91 (dentro)": Rect2(24.5, 40.85, 0.9, 0.9),
}
const DENTRO_GABBIA := ["porta della gabbia pt:91 (dentro)"]
const LARGHEZZA_MINIMA := 1.2
const FINE_BANCHI := 22.45           # x della grata ovest della gabbia: fin qui le due file (macchine e banchi)
const CORPO := 0.25                 # metri: il mezzo ingombro di una persona ferma sul suo posto

## I posti di lavoro sono i luoghi «officina.*» della simulazione (dati/routine.json e src/sim/variante.gd): sui
## sedili ci si arriva accanto; quelli nella gabbia sono degli agenti (il capo d'arte), la porta della gabbia è sicura.
const LUOGHI_SEDUTI := ["officina.banchi", "officina.capo"]
## Metri: a un sedile C punta dietro di lui, a questa distanza dal centro (mezzo sgabello, 0,17, più il raggio di chi
## cammina, 0,23: a contatto). Piedi si ferma entro Piedi.ARRIVO (0,2) dalla meta, quindi C finisce sotto i 0,6 m.
const ACCANTO := 0.4
const LUOGHI_GABBIA := ["officina.capo", "officina.pannello"]
## Parti di uno stesso arredo, messe come due: la sagoma del piede di porco (D11) ha l'origine del pannello (D12), la
## sua lastra gialla comincia 4 mm dentro la tavola e il suo piolo ci è piantato (asset/blender/d11_*.py).
const STESSO_ARREDO := [["officina_pannello_attrezzi", "officina_sagoma_piede_di_porco"]]

## Dove si mette chi usa un contenitore: [x, y] di pianta (davanti, dalla parte libera).
const STAZIONI := {
	"officina_scaffale": [14.15, 38.5],
	"officina_rastrelliera": [14.2, 40.0],
	"officina_carrello": [13.45, 42.85],       # la metà ovest: nell'altra lavora il tecnico (officina.tecnico)
	"officina_banco_1": [15.575, 42.45],
	"officina_banco_2": [17.325, 42.45],
	"officina_banco_3": [19.075, 42.45],
	"officina_banco_4": [20.825, 42.45],
	"officina_scrivania": [23.6, 42.3],
	"officina_pannello_metro": [25.01, 43.3],
	"officina_pannello_lima": [24.82, 43.3],
	"officina_pannello_scalpello": [24.63, 43.3],
	"officina_pannello_cacciavite_2": [24.44, 43.3],
	"officina_pannello_cacciavite_1": [24.25, 43.3],
	"officina_pannello_pinze": [24.06, 43.3],
	"officina_pannello_chiave_inglese": [23.87, 43.3],
	"officina_pannello_trapano_a_mano": [23.68, 43.3],
	"officina_pannello_martello": [23.49, 43.3],
	"officina_pannello_squadra": [23.30, 43.3],
	"officina_pannello_seghetto": [23.11, 43.3],
	"officina_pannello_sega": [22.92, 43.3],
	"officina_pannello": [25.4, 42.95],
}
const NELLA_GABBIA := ["officina_scrivania", "officina_pannello"]
## Da dove si prova a raggiungere la gabbia da fuori: [x, y] (le grate ovest e nord, la porta chiusa).
const FUORI_GABBIA := [[22.2, 41.3], [22.2, 42.45], [22.85, 40.5], [23.5, 40.5], [24.2, 40.5], [24.95, 40.45]]
const DAL_CORRIDOIO := Vector2(14.6, 35.6)        # nel corridoio dell'Ala D, davanti alla porta a sbarre

var att: Node
var piedi: Piedi
var o: Node
var _tm := {}            # Mesh → TriangleMesh
var _posizioni := {}     # contenitore → posizioni (pianta e quota) dei modelli dentro, la mattina


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	att.prefisso_foto = "officina_prova"
	add_child(att)
	piedi = Piedi.new(att)
	add_child(piedi)
	await att.apri()
	o = Gioco.oggetti
	Gioco.sguardo.filtro_osservatori = func(_x: Dictionary) -> bool: return false
	var args := OS.get_cmdline_user_args()
	print("\n— 1. arredi che entrano in altri")
	_compenetrazioni()
	_sagome_verso_la_stanza()
	print("\n— 2. corridoio e porte")
	_spazi_liberi()
	print("\n— 3. A* della simulazione")
	_astar()
	print("\n— 7. misure")
	_misure()
	if not "--solo-stanza" in args:
		_ricorda_posizioni()
		print("\n— 4. C a piedi: posti di lavoro e contenitori")
		await _a_piedi()
		print("\n— 5. da fuori della gabbia")
		await _da_fuori()
		if not "--senza-giornata" in args:
			print("\n— 8. la mattina della simulazione")
			await _giornata()
	get_tree().quit(att.chiudi())


# =====================================================================================================================
# 1. Arredi che entrano in altri
# =====================================================================================================================

func _compenetrazioni() -> void:
	var nodi: Array = []
	for n in Gioco.arredi().con_etichetta("officina"):
		nodi.append(n)
	var box := {}
	for n: Node3D in nodi:
		box[n] = M.ingombro(n)
	var coppie := 0
	var incroci: Array = []
	var parti: Array = []
	for i in nodi.size():
		for j in range(i + 1, nodi.size()):
			var a: Node3D = nodi[i]
			var b: Node3D = nodi[j]
			var ba: AABB = box[a]
			var bb: AABB = box[b]
			if not _stretto(ba, 0.002).intersects(_stretto(bb, 0.002)):
				continue
			coppie += 1
			var zona := ba.intersection(bb).grow(0.002)
			var k := _incroci(a, b, zona) + _incroci(b, a, zona)
			if k == 0:
				continue
			var stesso := STESSO_ARREDO.any(func(s: Array) -> bool: return String(a.name) in s and String(b.name) in s)
			(parti if stesso else incroci).append("%s × %s (%d lati)" % [a.name, b.name, k])
	att.ok(nodi.size() > 20, "%d arredi dell'officina" % nodi.size())
	att.ok(incroci.is_empty(), "nessun arredo entra in un altro (%d coppie con gli ingombri che si toccano, controllate triangolo per triangolo) %s" % [coppie, incroci])
	if not parti.is_empty():
		att.nota("parti di uno stesso arredo, che si toccano per costruzione: %s" % [parti])


## Le facce gialle delle sagome (pannello D12 e piede di porco D11) guardano la stanza: con le facce posteriori scartate,
## una sagoma girata verso il muro non si vede (era successo a quelle di D12, che si vedevano solo nelle anteprime).
## Una faccia guarda la stanza se mezzo metro davanti a lei, lungo la sua normale, si è ancora nella stanza.
func _sagome_verso_la_stanza() -> void:
	for nome in ["officina_pannello_attrezzi", "officina_sagoma_piede_di_porco"]:
		var n: Node3D = Gioco.arredi().trova(nome)
		if n == null:
			att.ok(false, "%s: arredo non trovato" % nome)
			continue
		var avanti := 0
		var dietro := 0
		for mi: MeshInstance3D in M.mesh_di(n):
			if not _parte_dell_arredo(mi, n):
				continue
			var xf := mi.global_transform
			var nb := xf.basis.inverse().transposed()
			for s in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				# il colore: nei vertici se la superficie è unita (Stile, CUSTOM0 = r·65536 + g·256 + b), se no nel materiale;
				# il giallo delle sagome è #F2C230 (asset/blender/d12_*.py e d11_*.py)
				var nei_vertici: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0] if a[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array else PackedFloat32Array()
				var mat := mi.get_active_material(s)
				var tinta := -1
				if mat is BaseMaterial3D:
					var c: Color = (mat as BaseMaterial3D).albedo_color
					tinta = c.r8 * 65536 + c.g8 * 256 + c.b8
				elif mat is ShaderMaterial and (mat as ShaderMaterial).get_shader_parameter("colore") is Color:
					var c: Color = (mat as ShaderMaterial).get_shader_parameter("colore")
					tinta = c.r8 * 65536 + c.g8 * 256 + c.b8
				var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
				for t in range(0, idx.size(), 3):
					var c := int(nei_vertici[idx[t]]) if nei_vertici.size() == v.size() else tinta
					if c < 0 or absi((c >> 16) - 0xF2) > 3 or absi(((c >> 8) & 255) - 0xC2) > 3 or absi((c & 255) - 0x30) > 3:
						continue
					var w := (nb * (nn[idx[t]] + nn[idx[t + 1]] + nn[idx[t + 2]])).normalized()
					if absf(w.y) > 0.7:
						continue
					var davanti := Mondo.a_pianta(xf * ((v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0) + w * 0.5)
					if STANZA.has_point(davanti):
						avanti += 1
					else:
						dietro += 1
		# la sagoma di D11 è una lastra chiusa (facce davanti e dietro), quelle di D12 sono facce sole: ne conta che ce ne
		# siano verso la stanza
		att.ok(avanti > 0, "%s: le facce gialle delle sagome guardano la stanza (%d verso la stanza, %d verso il muro)" % [nome, avanti, dietro])


## Se `mi` è dell'arredo `n` e non di un oggetto appeso o posato su di lui (i nodi «Ogg_<id>» di vista_oggetti).
func _parte_dell_arredo(mi: Node, n: Node) -> bool:
	var p := mi
	while p != null and p != n:
		if String(p.name).begins_with("Ogg_"):
			return false
		p = p.get_parent()
	return p == n


## L'ingombro ristretto di `m` per lato, ma non sotto zero (un calendario è spesso pochi millimetri).
func _stretto(b: AABB, m: float) -> AABB:
	var d := Vector3(minf(m, b.size.x * 0.5), minf(m, b.size.y * 0.5), minf(m, b.size.z * 0.5))
	return AABB(b.position + d, b.size - d * 2.0)


## Quanti lati dei triangoli di `a` (dentro `zona`) passano da parte a parte una faccia di `b`.
func _incroci(a: Node3D, b: Node3D, zona: AABB) -> int:
	var di_b: Array = []
	for mb: MeshInstance3D in M.mesh_di(b):
		if not _tm.has(mb.mesh):
			_tm[mb.mesh] = mb.mesh.generate_triangle_mesh()
		if _tm[mb.mesh] != null and zona.intersects(mb.global_transform * mb.mesh.get_aabb()):
			di_b.append([_tm[mb.mesh], mb.global_transform, mb.global_transform.affine_inverse()])
	if di_b.is_empty():
		return 0
	var n := 0
	for ma: MeshInstance3D in M.mesh_di(a):
		var xf := ma.global_transform
		if not zona.intersects(xf * ma.mesh.get_aabb()):
			continue
		var f: PackedVector3Array = ma.mesh.get_faces()
		for t in range(0, f.size(), 3):
			var p := [xf * f[t], xf * f[t + 1], xf * f[t + 2]]
			for e in 3:
				var p0: Vector3 = p[e]
				var p1: Vector3 = p[(e + 1) % 3]
				var s := AABB(p0, Vector3.ZERO).expand(p1)
				if not zona.intersects(s.grow(0.001)):
					continue
				for x in di_b:
					var inv: Transform3D = x[2]
					var r: Dictionary = (x[0] as TriangleMesh).intersect_segment(inv * p0, inv * p1)
					if r.is_empty():
						continue
					var q: Vector3 = (x[1] as Transform3D) * (r["position"] as Vector3)
					# un vertice appoggiato su una faccia non è un incrocio
					if q.distance_to(p0) > 0.003 and q.distance_to(p1) > 0.003:
						n += 1
						break
	return n


# =====================================================================================================================
# 2. Corridoio e spazi davanti alle porte
# =====================================================================================================================

func _spazi_liberi() -> void:
	var dati: Array = _arredi_json()
	var rettangoli := {}
	rettangoli.merge(CORRIDOIO)
	rettangoli.merge(DAVANTI_PORTE)
	var lavoro := _posti_di_lavoro()
	var g_det: PackedByteArray = Sim.motore.G.griglia("pt", "detenuto")
	var g_age: PackedByteArray = Sim.motore.G.griglia("pt", "agente")
	for nome in rettangoli:
		var r: Rect2 = rettangoli[nome]
		# ingombri di pianta
		var dentro: Array = []
		for v in dati:
			var ing: Array = v.get("ingombro", [])
			if ing.size() == 4 and Rect2(float(ing[0]), float(ing[1]), float(ing[2]), float(ing[3])).intersects(r):
				dentro.append(v["id"])
			elif ing.size() == 3 and _cerchio_in(r, Vector2(float(ing[0]), float(ing[1])), float(ing[2])):
				dentro.append(v["id"])
		# modelli (fra 5 cm e 2 m da terra); la gabbia conta solo da fuori (dentro le sue grate sono i muri)
		for n: Node3D in Gioco.arredi().con_etichetta("officina"):
			if n.name == "officina_gabbia" and nome in DENTRO_GABBIA:
				continue
			for mi: MeshInstance3D in M.mesh_di(n, ["D3_Porta"] if n.name == "officina_gabbia" else []):
				var b: AABB = mi.global_transform * mi.mesh.get_aabb()
				if b.end.y < 0.05 or b.position.y > 2.0:
					continue
				var rb := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
				if n.name == "officina_gabbia":
					# la gabbia è vuota dentro: conta la sua superficie, non la scatola
					var v := _gabbia_dentro(mi, r)
					if v != "":
						dentro.append("%s/%s %s" % [n.name, mi.name, v])
						break
				elif rb.grow(-0.005).intersects(r):
					dentro.append(String(n.name))
					break
		# griglia della simulazione: le celle col centro dentro, a più di 20 cm dai bordi (lì la griglia gonfia muri e
		# stipiti del raggio di chi cammina: una cella accanto allo stipite è piena anche con la porta spalancata)
		var piene := 0
		var celle := 0
		var dove: Array = []
		var ri := r.grow(-0.2)
		for j in range(int(floor(ri.position.y / 0.25)), int(ceil(ri.end.y / 0.25))):
			for i in range(int(floor(ri.position.x / 0.25)), int(ceil(ri.end.x / 0.25))):
				var c := Vector2((i + 0.5) * 0.25, (j + 0.5) * 0.25)
				if not ri.has_point(c):
					continue
				celle += 1
				var g := g_age if nome in DENTRO_GABBIA else g_det
				if g[j * SimGriglie.GW + i] != 0:
					piene += 1
					dove.append("(%.3f, %.3f)=%d" % [c.x, c.y, g[j * SimGriglie.GW + i]])
		# posti di lavoro (una persona ferma lì occupa CORPO intorno)
		var posti: Array = []
		for p in lavoro:
			if _cerchio_in(r, p[1], CORPO):
				posti.append(p[0])
		att.ok(dentro.is_empty() and piene == 0 and posti.is_empty(),
			"%s (%.1f × %.1f m) libero: arredi %s, celle piene %d su %d %s, posti di lavoro %s" % [nome, r.size.x, r.size.y, dentro, piene, celle, dove, posti])
	_larghezza(dati, lavoro)


## La larghezza libera del corridoio fra le macchine (con chi ci lavora in piedi) e i banchi (con chi siede agli sgabelli).
func _larghezza(dati: Array, lavoro: Array) -> void:
	var r: Rect2 = CORRIDOIO["corridoio fra macchine e banchi"]
	var nord := -INF
	var sud := INF
	var chi_n := ""
	var chi_s := ""
	var mezzo := r.get_center().y
	var cose: Array = []
	for v in dati:
		var ing: Array = v.get("ingombro", [])
		if ing.size() == 4:
			cose.append([String(v["id"]), Rect2(float(ing[0]), float(ing[1]), float(ing[2]), float(ing[3]))])
		elif ing.size() == 3:
			var rr := float(ing[2])
			cose.append([String(v["id"]), Rect2(float(ing[0]) - rr, float(ing[1]) - rr, rr * 2.0, rr * 2.0)])
	for p in lavoro:
		var q: Vector2 = p[1]
		cose.append([String(p[0]), Rect2(q.x - CORPO, q.y - CORPO, CORPO * 2.0, CORPO * 2.0)])
	for c in cose:
		var rc: Rect2 = c[1]
		if rc.end.x <= r.position.x or rc.position.x >= FINE_BANCHI or not STANZA.encloses(rc):
			continue
		if rc.get_center().y < mezzo and rc.end.y > nord:
			nord = rc.end.y
			chi_n = c[0]
		elif rc.get_center().y >= mezzo and rc.position.y < sud:
			sud = rc.position.y
			chi_s = c[0]
	var w := sud - nord
	att.ok(w >= LARGHEZZA_MINIMA, "fra le due file restano %.2f m liberi (almeno %.1f): a nord %s fino a %.2f, a sud %s da %.2f" % [
		w, LARGHEZZA_MINIMA, chi_n, nord, chi_s, sud])


## Un vertice della gabbia (fra 5 cm e 2 m da terra) dentro il rettangolo: "x, y, quota", o "".
func _gabbia_dentro(mi: MeshInstance3D, r: Rect2) -> String:
	var f: PackedVector3Array = mi.mesh.get_faces()
	var xf := mi.global_transform
	var rr := r.grow(-0.05)       # 5 cm dai bordi: gli stipiti della porta della gabbia sporgono di 3 cm dalla grata
	for v in f:
		var w: Vector3 = xf * v
		if w.y > 0.05 and w.y < 2.0 and rr.has_point(Vector2(w.x, w.z)):
			return "(%.3f, %.3f, %.2f)" % [w.x, w.z, w.y]
	return ""


func _cerchio_in(r: Rect2, c: Vector2, raggio: float) -> bool:
	var q := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
	return q.distance_to(c) < raggio - 0.001


func _arredi_json() -> Array:
	var tutti: Array = JSON.parse_string(FileAccess.get_file_as_string("res://dati/arredi.json"))
	return tutti.filter(func(v: Dictionary) -> bool:
		return String(v.get("piano", "")) == "pt" and STANZA.grow(0.3).has_point(Vector2(float(v["x"]), float(v["y"]))))


## [nome, Vector2, seduto, profilo, verso in gradi] per ogni posto di lavoro dell'officina.
func _posti_di_lavoro() -> Array:
	var out: Array = []
	var luoghi: Dictionary = Sim.motore.R.get("luoghi", {})
	for k in luoghi:
		if not String(k).begins_with("officina."):
			continue
		var i := 0
		for p in luoghi[k]["punti"]:
			i += 1
			out.append(["%s %d" % [k, i], Vector2(float(p[0]), float(p[1])), k in LUOGHI_SEDUTI, "agente" if k in LUOGHI_GABBIA else "detenuto",
				float(p[2]) if p.size() > 2 else 0.0])
	return out


# =====================================================================================================================
# 3. A* della simulazione
# =====================================================================================================================

func _astar() -> void:
	var mete: Array = []
	for p in _posti_di_lavoro():
		mete.append([p[0], p[1], 0.5 if p[2] else 0.3, p[3]])
	for c in STAZIONI:
		var s: Array = STAZIONI[c]
		mete.append(["davanti a " + c, Vector2(float(s[0]), float(s[1])), 0.3, "agente" if _nella_gabbia(c) else "detenuto"])
	var lontani: Array = []
	for m in mete:
		var q: Vector2 = m[1]
		var r: Array = Sim.percorso("pt", DAL_CORRIDOIO.x, DAL_CORRIDOIO.y, "pt", q.x, q.y, m[3])
		var d := INF
		if not r.is_empty():
			d = Vector2(float(r[-1]["x"]), float(r[-1]["y"])).distance_to(q)
		if d > float(m[2]):
			lontani.append("%s (%s): %s" % [m[0], m[3], "nessuna strada" if r.is_empty() else "arriva a %.2f m" % d])
	att.ok(lontani.is_empty(), "l'A* della simulazione arriva a tutti i %d posti di lavoro e davanti a tutti i contenitori %s" % [mete.size(), lontani])


func _nella_gabbia(c: String) -> bool:
	return c in NELLA_GABBIA or c.begins_with("officina_pannello")


# =====================================================================================================================
# 4. C a piedi
# =====================================================================================================================

func _ricorda_posizioni() -> void:
	for c in STAZIONI:
		_posizioni[c] = _modelli_in(c)


## Le posizioni (mondo) dei modelli degli oggetti dentro il contenitore, in ordine, arrotondate al centimetro.
func _modelli_in(c: String) -> Array:
	var out: Array = []
	for id in o.contenuto(c):
		var n: Node3D = o.nodo(id)
		if n:
			var p := n.global_position
			out.append("%s %.2f %.2f %.2f" % [o.tipo_di(id), p.x, p.y, p.z])
	out.sort()
	return out


func _a_piedi() -> void:
	await att.controlla("C")
	await att.metti("C", "pt", DAL_CORRIDOIO.x, DAL_CORRIDOIO.y, 90.0)
	att.ok(await _vai(14.6, 37.3), "C entra dalla porta a sbarre (porte aperte: %s)" % [piedi.ultimo.get("porte", [])])
	# i posti di lavoro fuori dalla gabbia
	for p in _posti_di_lavoro():
		if p[3] == "agente":
			continue
		await _al_posto(p)
	# i contenitori fuori dalla gabbia
	for c in STAZIONI:
		if not _nella_gabbia(c):
			await _svuota_e_riempi(c)
	# nella gabbia
	att.ok(await _vai(24.95, 40.15), "C va alla porta della gabbia")
	if not Gioco.porte.aperta_qui("pt:91"):
		att.ok(await piedi.apri_porta("C", "pt:91"), "C apre la porta della gabbia")
	att.ok(await _vai(24.95, 41.4), "C entra nella gabbia")
	for p in _posti_di_lavoro():
		if p[3] == "agente":
			await _al_posto(p)
	for c in STAZIONI:
		if _nella_gabbia(c) and c != "officina_pannello":
			await _svuota_e_riempi(c)
	await _a_terra_e_dato()
	await _piede_di_porco()
	# fuori dalla gabbia
	att.ok(await _vai(24.95, 41.45), "C torna alla porta della gabbia")
	if not Gioco.porte.aperta_qui("pt:91"):
		att.ok(await piedi.apri_porta("C", "pt:91"), "C riapre la porta della gabbia da dentro")
	att.ok(await _vai(24.95, 40.1), "C esce dalla gabbia")
	att.ok(await att.finche(func() -> bool: return not Gioco.porte.aperta_qui("pt:91"), 20.0), "la porta della gabbia si richiude")


func _vai(x: float, y: float) -> bool:
	return await piedi.vai("C", "pt", x, y, false)


func _al_posto(p: Array) -> void:
	var q: Vector2 = p[1]
	# a un sedile si va dietro di lui, dalla parte da cui ci si siede (il verso del posto è dove guarda chi siede):
	# puntando al centro del sedile, chi cammina lo urtava e ci girava intorno per minuti
	var meta := q - Vector2.from_angle(deg_to_rad(float(p[4]))) * ACCANTO if p[2] else q
	var ok := await _vai(meta.x, meta.y)
	var d: float = att.g("C").pianta().distance_to(q)
	var max_d := 0.6 if p[2] else 0.3
	if not att.ok(ok and d <= max_d, "C arriva al posto «%s»%s: a %.2f m (%.1f m di strada)" % [p[0], " (seduto: accanto)" if p[2] else "", d,
			float(piedi.ultimo.get("metri", 0.0))]):
		att.nota(_stato_di_c())


## Com'è C quando non arriva: per distinguere un incastro fra gli arredi da un giocatore fermato (da un movimento, da
## un'azione, dalla fase della giornata) o non più controllato da qui.
func _stato_di_c() -> String:
	var g: Giocatore = att.g("C")
	var q := g.pianta()
	return "C a %.2f, %.2f: bloccato %s, animazione «%s», controllato da qui %s (mio: %s), movimento %s, fase «%s», a terra %s, velocità %s" % [
		q.x, q.y, g.bloccato, g.animazione, g.controllato_da_me(), Gioco.mio(), Gioco.movimenti.movimento("C"),
		Gioco.giornata.fase(), g.is_on_floor(), g.velocity]


## Va davanti al contenitore, prende uno per uno gli oggetti e li rimette.
func _svuota_e_riempi(c: String) -> void:
	var s: Array = STAZIONI[c]
	var arrivato := await _vai(float(s[0]), float(s[1]))
	var q: Vector2 = att.g("C").pianta()
	if not att.ok(arrivato and q.distance_to(Vector2(float(s[0]), float(s[1]))) < 0.35, "C davanti a %s (a %.2f m dal posto)" % [c, q.distance_to(Vector2(float(s[0]), float(s[1])))]):
		att.nota(_stato_di_c())
		return
	var pc := Mondo.a_pianta(o.punto_contenitore(c))
	await att.guarda("C", pc.x, pc.y)
	var mattina: Array = o.contenuto(c).duplicate()
	for id in mattina:
		await _prendi_e_rimetti(c, id)
	att.ok(o.contenuto(c).size() == mattina.size() and _modelli_in(c) == _posizioni.get(c, []),
		"%s: alla fine c'è tutto e i modelli sono dove erano la mattina (%s)" % [c, ", ".join(o.contenuto(c))])


func _prendi_e_rimetti(c: String, id: String) -> void:
	var g: Giocatore = att.g("C")
	if not await _prendi(c, id):
		return
	var p: Dictionary = o.posto(id)
	var n: Node3D = o.nodo(id)
	var allest: String = o._vista.allestimento_in_mano("C")
	att.ok(p.get("chi") == "C" and p.get("a") == "mano" and not id in o.contenuto(c) and n != null and g.is_ancestor_of(n),
		"%s: C ha in mano %s (allestimento «%s»); nel contenitore non c'è più (%d dentro)" % [c, id, allest, o.contenuto(c).size()])
	att.ok(allest == "" or allest.begins_with(o.tipo_di(id)) or allest.begins_with("mano_" + o.tipo_di(id)),
		"%s in mano si vede con il suo allestimento («%s»)" % [id, allest])
	if c.begins_with("officina_pannello_"):
		var pannello: Node3D = Gioco.arredi().trova("officina_pannello_attrezzi")
		att.ok(pannello.is_visible_in_tree() and o.contenuto(c).is_empty() and _modelli_in(c).is_empty(),
			"il posto di %s sul pannello è vuoto, la sagoma resta (il pannello si vede)" % id)
	var testo := String(o.contenitore(c).get("metti", "Metti %s qui")).split(" ")[0]
	att.ok(await _usa("cont:" + c, testo), "C: E «%s %s» (%s)" % [testo, id, c])
	att.ok(o.posto(id).get("a") == "dentro" and o.posto(id).get("in") == c and o.in_mano("C") == "",
		"%s è di nuovo in %s" % [id, c])


## Prende `id` dal contenitore: E «Prendi …» se è l'unico, «Prendi qualcosa» e la scelta se no.
func _prendi(c: String, id: String) -> bool:
	var dentro: Array = o.contenuto(c).filter(func(x: String) -> bool: return o.prendibile(x))
	if dentro.size() == 1:
		return att.ok(await _usa("cont:" + c, "Prendi"), "C: E «Prendi %s» da %s" % [o.con_articolo(id), c])
	if not att.ok(await _usa("cont:" + c, "Prendi qualcosa"), "C: E «Prendi qualcosa» da %s" % c):
		return false
	return att.ok(await att.rispondi(dentro.find(id)), "C sceglie %s" % id)


## att.usa con un passo avanti se a tiro non c'è ancora (fino a tre), come fa chi gioca.
func _usa(id: String, testo: String) -> bool:
	for passo in 3:
		if await att.finche(func() -> bool: return att.a_tiro() == id, 0.8):
			break
		Input.action_press("muovi_avanti")
		await att.reale(0.1)
		Input.action_release("muovi_avanti")
		await att.reale(0.2)
	return await att.usa(id, testo, 1.0)


## Uno a terra e ripreso, uno dato a D (che poi lo ridà), poi rimessi.
func _a_terra_e_dato() -> void:
	var c := "officina_pannello_martello"
	var s: Array = STAZIONI[c]
	await _vai(float(s[0]), float(s[1]))
	var pc := Mondo.a_pianta(o.punto_contenitore(c))
	await att.guarda("C", pc.x, pc.y)
	if not await _prendi(c, "martello"):
		return
	await att.guarda("C", 23.5, 42.0)
	await att.premi("lascia")
	await att.reale(0.3)
	var p: Dictionary = o.posto("martello")
	var n: Node3D = o.nodo("martello")
	att.ok(p.get("a") == "terra" and n != null and absf(n.global_position.y) < 0.15, "C posa il martello a terra (%s, a %.2f m da terra)" % [
		p.get("a"), n.global_position.y if n else NAN])
	att.ok(await _usa("ogg:martello", "Prendi"), "C: E «Prendi il martello» da terra")
	att.ok(o.in_mano("C") == "martello", "C ha di nuovo in mano il martello")
	# D accanto a C, davanti a lui: C glielo dà (E «Dai il martello a D»)
	var d: Giocatore = att.g("D")
	var q: Vector2 = att.g("C").pianta()
	d.teletrasporta(Mondo.a_mondo("pt", q.x, q.y - 0.7, 0.02), 0.0)
	await att.reale(0.4)
	await att.guarda("C", q.x, q.y - 0.7)
	att.ok(await _usa("gioc:D", "Dai"), "C: E «Dai il martello a D»")
	att.ok(o.in_mano("D") == "martello" and o.in_mano("C") == "", "D ha in mano il martello")
	att.ok(o.dai("D", "C") == "", "D lo ridà a C")
	d.teletrasporta(Mondo.a_mondo("pt", 40.0, 4.3, 0.02), 0.0)
	await _vai(float(s[0]), float(s[1]))
	await att.guarda("C", pc.x, pc.y)
	att.ok(await _usa("cont:" + c, "Rimetti"), "C rimette il martello sul pannello")
	att.ok(o.posto("martello").get("in") == c and _modelli_in(c) == _posizioni.get(c, []), "il martello è al suo posto, come la mattina")


func _piede_di_porco() -> void:
	var c := "officina_pannello"
	var s: Array = STAZIONI[c]
	await _vai(float(s[0]), float(s[1]))
	await att.guarda("C", 25.4, 44.0)
	var sagoma: Node3D = Gioco.arredi().trova("officina_sagoma_piede_di_porco")
	var parte: Node3D = sagoma.find_child("D11_PiedeDiPorco", true, false) as Node3D
	att.ok(await _usa("cont:" + c, "Prendi"), "C: E «Prendi il piede di porco» dal pannello")
	att.ok(o.in_mano("C") == "piede_di_porco", "C ha in mano il piede di porco")
	att.ok(sagoma.is_visible_in_tree() and parte != null and not parte.visible, "la sagoma resta, il piede di porco disegnato no")
	att.ok(await _usa("cont:" + c, "Rimetti"), "C: E «Rimetti il piede di porco al suo posto»")
	att.ok(o.posto("piede_di_porco").get("in") == c and parte.visible, "il piede di porco è di nuovo sulla sua sagoma")


# =====================================================================================================================
# 5. Da fuori della gabbia
# =====================================================================================================================

func _da_fuori() -> void:
	var dentro: Array = []
	for c in STAZIONI:
		if _nella_gabbia(c):
			dentro.append("cont:" + c)
	var visti: Array = []
	for f in FUORI_GABBIA:
		var ok := await _vai(float(f[0]), float(f[1]))
		var q: Vector2 = att.g("C").pianta()
		if not att.ok(ok and q.distance_to(Vector2(float(f[0]), float(f[1]))) < 0.35, "C fuori dalla gabbia a %.2f, %.2f" % [q.x, q.y]):
			continue
		# girato verso ognuna delle cose di dentro: a tiro non c'è mai
		for c in STAZIONI:
			if not _nella_gabbia(c):
				continue
			var pc := Mondo.a_pianta(o.punto_contenitore(c))
			var g: Giocatore = att.g("C")
			g.rotation.y = Mondo.rot_y(rad_to_deg(atan2(pc.y - q.y, pc.x - q.x)))
			await get_tree().physics_frame
			await get_tree().process_frame
			await get_tree().process_frame
			if att.a_tiro() in dentro:
				visti.append("%s da %.2f,%.2f" % [att.a_tiro(), q.x, q.y])
	att.ok(visti.is_empty(), "da fuori della gabbia non si arriva a niente di dentro (%d punti lungo le grate e la porta) %s" % [FUORI_GABBIA.size(), visti])


# =====================================================================================================================
# 7. Misure
# =====================================================================================================================

func _misure() -> void:
	var ids: Array = []
	for v in o.mattina:
		var p: Dictionary = v["posto"]
		if String(p.get("in", "")).begins_with("officina_"):
			ids.append(String(v["id"]))
	var mesh := 0
	var tri := 0
	var distinte := {}
	for id in ids:
		var n: Node3D = o.nodo(id)
		if n == null:
			continue
		for mi: MeshInstance3D in M.mesh_di(n):
			mesh += 1
			distinte[mi.mesh] = true
			tri += mi.mesh.get_faces().size() / 3
	att.nota("oggetti dell'officina: %d, %d modelli (%d mesh distinte), %d triangoli in tutto" % [ids.size(), mesh, distinte.size(), tri])
	var byte := 0
	var tutti := 0
	for k in Rete.stato:
		var b := var_to_bytes([k, Rete.stato[k]]).size()
		tutti += b
		if String(k).begins_with("ogg/") and String(k).substr(4) in ids:
			byte += b
	var uno := var_to_bytes(["ogg/martello", {"tipo": "martello", "posto": {"a": "mano", "chi": "C", "ordine": 123}, "origine": {"a": "dentro", "in": "officina_pannello_martello"}}]).size()
	att.nota("stato in rete: gli oggetti dell'officina %d byte su %d di tutto lo stato (%d chiavi); uno spostamento ~%d byte" % [byte, tutti, Rete.stato.size(), uno])
	att.ok(ids.size() >= 29 and mesh > 0, "ci sono i modelli degli oggetti dell'officina")


# =====================================================================================================================
# 8. La mattina della simulazione
# =====================================================================================================================

func _giornata() -> void:
	await att.metti("C", "pt", 40.0, 4.3, 0.0)
	var posti: Array = _posti_di_lavoro()
	var corridoio: Rect2 = CORRIDOIO["corridoio fra macchine e banchi"]
	var visti := {}
	var fuori: Array = []
	var nel_corridoio: Array = []
	var campioni := {"n": 0}
	var ultimo := {"t": -1.0}
	var guarda := func() -> bool:
		var t: float = Sim.minuto()
		if t - float(ultimo["t"]) < 0.5:
			return false
		ultimo["t"] = t
		for pe in Sim.persone:
			if not pe.get("visibile", false) or pe.get("piano") != "pt" or int(pe.get("andatura", 0)) != 0:
				continue
			var q := Vector2(float(pe["x"]), float(pe["y"]))
			if not STANZA.has_point(q):
				continue
			campioni["n"] = int(campioni["n"]) + 1
			var vicino := ""
			for p in posti:
				if q.distance_to(p[1]) <= 0.35:
					vicino = p[0]
			if vicino != "":
				visti[vicino] = true
			elif fuori.size() < 12:
				fuori.append("%s %s (%.2f, %.2f) %s" % [Sim.ora(), pe.get("codice", ""), q.x, q.y, pe.get("attivita", "")])
			if corridoio.has_point(q) and nel_corridoio.size() < 12:
				nel_corridoio.append("%s %s (%.2f, %.2f) %s" % [Sim.ora(), pe.get("codice", ""), q.x, q.y, pe.get("attivita", "")])
		return false
	await att.fino_alle("10:20", 10.0, guarda)
	att.nota("fermi in officina dalle 06:50 alle %s: %d campioni; posti usati %s" % [Sim.ora(), int(campioni["n"]), visti.keys()])
	att.ok(fuori.is_empty(), "chi si ferma in officina sta su un posto di lavoro %s" % [fuori])
	att.ok(nel_corridoio.is_empty(), "nessuno si ferma nel corridoio %s" % [nel_corridoio])
	att.ok(visti.has("officina.tecnico 1") and visti.has("officina.capo 1") and visti.keys().any(func(k: String) -> bool: return k.begins_with("officina.banchi")),
		"il tecnico al carrello, il capo d'arte alla scrivania e i falegnami ai banchi")
