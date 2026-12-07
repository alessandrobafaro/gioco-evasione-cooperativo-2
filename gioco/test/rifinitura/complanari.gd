extends RefCounted
## Complanari — trova le superfici che si contendono i pixel (z-fighting): coppie di triangoli quasi sullo stesso
## piano, che guardano dalla stessa parte (o da parti opposte, se uno dei due si vede da tutte e due, come i vetri),
## con un pezzo in comune non trascurabile. Due superfici così, con colori diversi, sullo schermo fanno un retino a
## punti o a righe che sfarfalla quando la telecamera si muove. La usano test/rifinitura/prova_complanari.gd (il mondo
## intero, con le porte chiuse, a metà e aperte) e la stessa prova con `-- --modelli` (ogni modello da solo).
##
## Si usa così:
##   var c := Complanari.new()
##   c.aggiungi(mesh_instance, "descrizione", gruppo)    # i triangoli veri (LOD 0) nel mondo, con il loro colore
##   var coppie := c.cerca(solo_gruppo)                   # [{ i, j, area, distanza, centro }]
##   var casi := c.casi(coppie)                           # le coppie raccolte per sorgenti, colori e posto
##
## Come cerca: per ogni triangolo la normale «davanti» (quella da cui Godot lo disegna: le facce davanti girano in
## senso orario, e un riferimento specchiato le gira al contrario) e la distanza del suo piano dall'origine. Una chiave
## a 64 bit per triangolo (normale arrotondata, distanza a passi di 1 mm, indice) si ordina in un colpo solo
## (PackedInt64Array.sort): i triangoli sullo stesso piano finiscono vicini. Dentro ogni gruppo di piani vicini, una
## griglia di 25 cm nel piano dice chi può toccare chi; le coppie si provano con la distanza fra i piani e l'area
## dell'intersezione dei due triangoli proiettati (taglio di Sutherland–Hodgman). Le normali vicine al bordo di un
## secchio vanno anche nel secchio accanto: due piani paralleli entro `ANGOLO` gradi si trovano sempre.

const PASSO_D := 0.001             # m: secchi della distanza dei piani dall'origine
const PASSI_N := 32.0              # secchi delle componenti della normale (1/32: circa 1,8°)
const BORDO_N := 0.12              # frazione di secchio: più vicine di così al bordo, la normale va in tutti e due
const ANGOLO := 0.25               # gradi: oltre, due piani non si considerano paralleli
const CELLA := 0.25                # m: lato della griglia nel piano, per i gruppi grandi
const BITS_T := 24                 # bit della voce (triangolo × 2 + girato) nella chiave
const BITS_D := 20                 # bit della distanza (a passi di PASSO_D: ±524 m); la normale ne ha 19

## m: due piani più vicini di così, nella zona in comune, si contendono i pixel. Con near 0,05 m, far 300 m e 24 bit
## di profondità, un passo del depth buffer a d metri vale d² · 2⁻²⁴ / 0,05: 1 mm separa fino a ~29 m in teoria, ~14 m
## con un margine di 4 passi (vedi ARCHITETTURA.md, «Superfici che si contendono i pixel»).
var soglia := 0.005
## m²: le intersezioni più piccole non contano (un quadratino di 4,5 mm di lato).
var area_minima := 2e-5

# i triangoli: 3 vertici ciascuno, la normale davanti, la distanza del piano, il colore sRGB (0xRRGGBB), la sorgente,
# il gruppo (per cercare solo le coppie che toccano un gruppo), se si vede dalle due parti e se è un velo (trasparente:
# non scrive la profondità, e due veli non si contendono i pixel, si mescolano)
var v := PackedVector3Array()
var nrm := PackedVector3Array()
var dist := PackedFloat64Array()
var col := PackedInt32Array()
var src := PackedInt32Array()
var gruppo := PackedByteArray()
var doppia := PackedByteArray()
var vela := PackedByteArray()
# 1 se il triangolo ha la variante SEZIONE (Stile.variante_di): nella vista isometrica la sua faccia di dietro si vede,
# dentro il pezzo tagliato, come «testa» del taglio, ed è una voce girata come quelle che si vedono dalle due parti
var testa := PackedByteArray()
var sorgenti: PackedStringArray = []
var _indice_sorgente := {}

var _coseno := cos(deg_to_rad(ANGOLO))
## La testa dei pezzi tagliati nella vista isometrica (vedi cerca e _contesa): di quanto si sposta verso la telecamera
## (m, TESTA_AVANTI di cartone.gdshaderinc: la prova lo legge da lì), il margine lungo il raggio (tre passi della
## profondità e il rumore dei float) e la larghezza minima della fascia contesa.
var testa_avanti := 0.0
var margine_testa := 0.00002
var larghezza_contesa := 0.003
var _viste_iso: Array[Vector3] = viste_isometriche()
var _shader_colori: Shader = preload("res://src/stile/cartone_colori.gdshader")
var _shader_trasparente: Shader = preload("res://src/stile/cartone_trasparente.gdshader")
var _shader_opaco: Shader = preload("res://src/stile/cartone.gdshader")


func triangoli() -> int:
	return src.size()


## Il numero della sorgente `nome` (la crea la prima volta).
func sorgente(nome: String) -> int:
	if _indice_sorgente.has(nome):
		return _indice_sorgente[nome]
	sorgenti.append(nome)
	_indice_sorgente[nome] = sorgenti.size() - 1
	return sorgenti.size() - 1


## Aggiunge i triangoli (LOD 0) di una MeshInstance3D, nel mondo, con il colore delle sue superfici. Lascia fuori le
## superfici che non si contendono la profondità (le ombre di contatto, l'evidenziatura). `dentro`: se non è vuoto,
## solo i triangoli che toccano una di queste scatole (nel mondo). Restituisce quanti ne ha aggiunti.
func aggiungi(mi: MeshInstance3D, nome: String, gr: int = 0, dentro: Array = [], xf_dato: Variant = null) -> int:
	if mi.mesh == null:
		return 0
	var xf: Transform3D = mi.global_transform if xf_dato == null else xf_dato
	var specchio := xf.basis.determinant() < 0.0
	var s_id := sorgente(nome)
	var prima := src.size()
	var me := mi.mesh
	for s in me.get_surface_count():
		if me is ArrayMesh and (me as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var mat := mi.get_active_material(s)
		var tipo := _tipo_materiale(mat)
		if tipo < 0:
			continue
		var arr := me.surface_get_arrays(s)
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vv.size()))
		var colori := PackedFloat32Array()
		var colore := _colore_materiale(mat)
		if tipo == 1:
			var c0: Variant = arr[Mesh.ARRAY_CUSTOM0]
			if c0 is PackedFloat32Array:
				colori = c0
		var due := 1 if tipo == 2 else 0
		var velo := 1 if _velo(mat) else 0
		var sez := 1 if due == 0 and Stile.variante_di(mat) == Stile.SEZIONE else 0
		var mondo := PackedVector3Array()
		mondo.resize(vv.size())
		for k in vv.size():
			mondo[k] = xf * vv[k]
		for t in range(0, ind.size() - 2, 3):
			var a := mondo[ind[t]]
			var b := mondo[ind[t + 1]]
			var c := mondo[ind[t + 2]]
			if not dentro.is_empty():
				var box := AABB(a, Vector3.ZERO).expand(b).expand(c).grow(soglia)
				var tocca := false
				for d: AABB in dentro:
					if d.intersects(box):
						tocca = true
						break
				if not tocca:
					continue
			var g := (b - a).cross(c - a)
			var l := g.length()
			if l < 2e-8:
				continue
			var n := g / (l if specchio else -l)
			v.append(a)
			v.append(b)
			v.append(c)
			nrm.append(n)
			dist.append(n.dot(a))
			col.append(int(colori[ind[t]]) if not colori.is_empty() else colore)
			src.append(s_id)
			gruppo.append(gr)
			doppia.append(due)
			vela.append(velo)
			testa.append(sez)
	return src.size() - prima


## -1 da lasciare fuori, 0 opaco con il colore nel materiale, 1 opaco con il colore nei vertici (superfici unite),
## 2 trasparente (si vede dalle due parti: cull_disabled). Le varianti della vista isometrica (Stile.variante: la
## «sezione», che disegna anche il retro come testa del taglio, e l'«intera») contano come il loro materiale di base.
func _tipo_materiale(m: Material) -> int:
	m = Stile.base_di(m)
	if m is ShaderMaterial:
		var sh := (m as ShaderMaterial).shader
		if sh == _shader_colori:
			return 1
		if sh == _shader_trasparente:
			return 2
		if sh == _shader_opaco:
			return 0
		var codice := sh.code if sh else ""
		if "blend_mul" in codice or "blend_add" in codice or "depth_draw_never" in codice:
			return -1          # ombre di contatto, evidenziatura: non scrivono la profondità
		return 2 if "cull_disabled" in codice else 0
	if m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return 2
		return 2 if b.cull_mode == BaseMaterial3D.CULL_DISABLED else 0
	return 0


## true se il materiale è trasparente e non scrive la profondità (vetri, acqua, pellicole): contro un opaco si contende
## i pixel (il test di profondità lo fa vedere o no a caso), contro un altro velo no.
func _velo(m: Material) -> bool:
	m = Stile.base_di(m)
	if m is ShaderMaterial:
		var sh := (m as ShaderMaterial).shader
		if sh == _shader_trasparente:
			return true
		var codice := sh.code if sh else ""
		return "blend_mix" in codice and not "depth_draw_always" in codice
	if m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		return b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and b.depth_draw_mode != BaseMaterial3D.DEPTH_DRAW_ALWAYS
	return false


func _colore_materiale(m: Material) -> int:
	var c := Color(0.5, 0.5, 0.5)
	if m is ShaderMaterial:
		var p: Variant = (m as ShaderMaterial).get_shader_parameter("colore")
		if p is Color:
			c = p
	elif m is BaseMaterial3D:
		c = (m as BaseMaterial3D).albedo_color
	return c.r8 * 65536 + c.g8 * 256 + c.b8


## Le coppie di triangoli che si contendono i pixel. `solo`: se ≥ 0, solo le coppie con almeno un triangolo di quel
## gruppo. Ogni coppia: { i, j, area (m²), distanza (m, la più grande fra i piani nella zona in comune), centro,
## opposte (le due facce si guardano le spalle: conta solo perché una delle due si vede da tutte e due le parti),
## testa (bool) }.
##
## Ogni triangolo è una «voce» (indice × 2); quelli che si vedono dalle due parti sono anche una voce girata
## (indice × 2 + 1) con la normale e la distanza opposte, così si incontrano con le facce che li guardano da dietro.
## Anche quelli con la variante SEZIONE: la loro faccia di dietro è la testa del taglio nella vista isometrica, e
## dove il pezzo ne tocca un altro sta sullo stesso piano della faccia davanti di quello (le facce si guardano). Una
## coppia così ha `testa` = true, `h` (il triangolo della testa), e `scarto_min`, `scarto_max`: di quanto (m, lungo la
## normale) la faccia davanti sta più vicina alla telecamera della testa (negativo: dietro). Nel gioco la testa si
## sposta verso la telecamera (TESTA_AVANTI in cartone.gdshaderinc, qui `testa_avanti`): `contesa` dice se dopo lo
## spostamento le due si contendono ancora i pixel (_contesa).
func cerca(solo: int = -1) -> Array:
	var n_t := src.size()
	assert(n_t * 2 < (1 << BITS_T), "troppi triangoli per la chiave")
	var chiavi := PackedInt64Array()
	var meta_d := 1 << (BITS_D - 1)
	for i in n_t:
		var giri := 2 if doppia[i] == 1 or testa[i] == 1 else 1
		for giro in giri:
			var s := 1.0 if giro == 0 else -1.0
			var db := clampi(floori(dist[i] * s / PASSO_D), -meta_d, meta_d - 1) + meta_d
			var q := nrm[i] * (PASSI_N * s)
			var basi: Array[Vector3i] = [Vector3i(roundi(q.x), roundi(q.y), roundi(q.z))]
			for k in 3:
				var f := q[k] - floorf(q[k])
				if absf(f - 0.5) < BORDO_N:
					var altre: Array[Vector3i] = []
					for b: Vector3i in basi:
						var b2 := b
						b2[k] = floori(q[k]) + 1 if b[k] == floori(q[k]) else floori(q[k])
						altre.append(b2)
					basi.append_array(altre)
			for b: Vector3i in basi:
				var nb := ((b.x + 32) * 65 + (b.y + 32)) * 65 + (b.z + 32)
				chiavi.append((nb << (BITS_D + BITS_T)) | (db << BITS_T) | (i * 2 + giro))
	chiavi.sort()
	var coppie: Array = []
	var viste := {}
	var maschera_t := (1 << BITS_T) - 1
	var maschera_d := (1 << BITS_D) - 1
	var finestra := int(ceilf((soglia + 0.0005) / PASSO_D)) + 1
	var k := 0
	var n := chiavi.size()
	while k < n:
		var nb := chiavi[k] >> (BITS_D + BITS_T)
		var fine := k + 1
		var d_prec := (chiavi[k] >> BITS_T) & maschera_d
		while fine < n and (chiavi[fine] >> (BITS_D + BITS_T)) == nb and ((chiavi[fine] >> BITS_T) & maschera_d) - d_prec <= finestra:
			d_prec = (chiavi[fine] >> BITS_T) & maschera_d
			fine += 1
		if fine - k >= 2:
			var voci := PackedInt32Array()
			for q in range(k, fine):
				voci.append(int(chiavi[q] & maschera_t))
			_gruppo_piano(voci, solo, coppie, viste)
		k = fine
	return coppie


## Le coppie dentro un gruppo di voci quasi sullo stesso piano.
func _gruppo_piano(voci: PackedInt32Array, solo: int, coppie: Array, viste: Dictionary) -> void:
	var m := voci.size()
	if m <= 24:
		for a in m:
			for b in range(a + 1, m):
				_prova(voci[a], voci[b], solo, coppie, viste)
		return
	# griglia nel piano: i due assi più lontani dalla normale della prima voce
	var n0: Vector3 = nrm[voci[0] >> 1]
	var asse := _asse(n0)
	var u := (asse + 1) % 3
	var w := (asse + 2) % 3
	var celle := {}
	for a in m:
		var t := voci[a] >> 1
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q in 3:
			var p := v[t * 3 + q]
			lo = lo.min(Vector2(p[u], p[w]))
			hi = hi.max(Vector2(p[u], p[w]))
		var i0 := floori(lo.x / CELLA)
		var i1 := floori(hi.x / CELLA)
		var j0 := floori(lo.y / CELLA)
		var j1 := floori(hi.y / CELLA)
		if (i1 - i0 + 1) * (j1 - j0 + 1) > 16384:
			# triangoli enormi (la strada, i piazzali): celle più grandi, per non riempire la memoria
			var passo := ceili(sqrt((i1 - i0 + 1) * (j1 - j0 + 1) / 16384.0))
			for i in range(i0, i1 + 1, passo):
				for j in range(j0, j1 + 1, passo):
					for di in passo:
						for dj in passo:
							_in_cella(celle, (i + di) * 100003 + (j + dj), a)
			continue
		for i in range(i0, i1 + 1):
			for j in range(j0, j1 + 1):
				_in_cella(celle, i * 100003 + j, a)
	var fatte := {}
	for ck in celle:
		var lista: PackedInt32Array = celle[ck]
		for x in lista.size():
			for y in range(x + 1, lista.size()):
				var a := lista[x]
				var b := lista[y]
				var kk := mini(a, b) * 4194304 + maxi(a, b)
				if fatte.has(kk):
					continue
				fatte[kk] = true
				_prova(voci[a], voci[b], solo, coppie, viste)


## (Attenzione: `(celle[ck] as PackedInt32Array).append(a)` cambierebbe una copia: un array compatto si cambia da una
## variabile tipizzata, e lo si rimette nel dizionario.)
static func _in_cella(celle: Dictionary, ck: int, a: int) -> void:
	var lista: PackedInt32Array = celle.get(ck, PackedInt32Array())
	lista.append(a)
	celle[ck] = lista


## L'asse più vicino alla normale (0 x, 1 y, 2 z): si proietta sugli altri due.
static func _asse(n: Vector3) -> int:
	if absf(n.y) >= absf(n.x) and absf(n.y) >= absf(n.z):
		return 1
	if absf(n.z) >= absf(n.x):
		return 2
	return 0


func _prova(va: int, vb: int, solo: int, coppie: Array, viste: Dictionary) -> void:
	var i := va >> 1
	var j := vb >> 1
	var gi := va & 1
	var gj := vb & 1
	if i == j or (gi == 1 and gj == 1):
		return              # due voci girate sono la stessa coppia delle due dritte
	if solo >= 0 and gruppo[i] != solo and gruppo[j] != solo:
		return
	# la testa di un pezzo tagliato (la voce girata di un triangolo con SEZIONE) contro una faccia davanti, anche di un
	# velo: il velo si disegna dopo, solo dove sta davanti alla testa
	var ti := gi == 1 and testa[i] == 1
	var tj := gj == 1 and testa[j] == 1
	if not ti and not tj and vela[i] == 1 and vela[j] == 1:
		return              # due veli non scrivono la profondità: si mescolano, non si contendono i pixel
	var ni := nrm[i] * (-1.0 if gi == 1 else 1.0)
	var nj := nrm[j] * (-1.0 if gj == 1 else 1.0)
	if ni.dot(nj) < _coseno:
		return
	var di := dist[i] * (-1.0 if gi == 1 else 1.0)
	var dj := dist[j] * (-1.0 if gj == 1 else 1.0)
	if absf(di - dj) > soglia + 0.0002:
		return
	# (la coppia testa/faccia è un'altra coppia, anche se i due triangoli sono gli stessi: una faccia girata di un velo)
	var ki := (mini(i, j) * 16777216 + maxi(i, j)) * 2 + (1 if ti or tj else 0)
	if viste.has(ki):
		return
	# area in comune: i due triangoli proiettati sui due assi più lontani dalla normale di i
	var asse := _asse(ni)
	var u := (asse + 1) % 3
	var w := (asse + 2) % 3
	var pa: Array[Vector2] = []
	var pb: Array[Vector2] = []
	for q in 3:
		var p := v[i * 3 + q]
		pa.append(Vector2(p[u], p[w]))
		var r := v[j * 3 + q]
		pb.append(Vector2(r[u], r[w]))
	var la := pa[0].min(pa[1]).min(pa[2])
	var ha := pa[0].max(pa[1]).max(pa[2])
	var lb := pb[0].min(pb[1]).min(pb[2])
	var hb := pb[0].max(pb[1]).max(pb[2])
	if la.x >= hb.x or lb.x >= ha.x or la.y >= hb.y or lb.y >= ha.y:
		return
	var poli := _interseca(pa, pb)
	if poli.size() < 3:
		return
	var area2 := 0.0
	for q in poli.size():
		var p0: Vector2 = poli[q]
		var p1: Vector2 = poli[(q + 1) % poli.size()]
		area2 += p0.cross(p1)
	var area := absf(area2) * 0.5 / maxf(absf(ni[asse]), 1e-6)     # dalla proiezione al piano vero
	if area < area_minima:
		return
	# la distanza fra i due piani sui vertici della zona in comune (e per la testa, con il segno: quanto la faccia
	# davanti sta più vicina alla telecamera; i punti x sono sul piano di i)
	var peggio := 0.0
	var centro := Vector3.ZERO
	var s_min := INF
	var s_max := -INF
	var y_min := INF
	var punti: Array[Vector3] = []
	for p: Vector2 in poli:
		var x := _sul_piano(p, ni, di, asse, u, w)
		peggio = maxf(peggio, absf(nj.dot(x) - dj))
		centro += x
		y_min = minf(y_min, x.y)
		punti.append(x)
		if ti:
			var s := (nrm[j].dot(x) - dist[j]) / nrm[j].dot(nrm[i])
			s_min = minf(s_min, s)
			s_max = maxf(s_max, s)
		elif tj:
			var s := dist[j] - nrm[j].dot(x)
			s_min = minf(s_min, s)
			s_max = maxf(s_max, s)
	centro /= poli.size()
	if peggio > soglia:
		return
	viste[ki] = true
	var coppia := {"i": i, "j": j, "area": area, "distanza": peggio, "centro": centro, "opposte": gi != gj,
		"testa": ti or tj}
	if ti or tj:
		coppia["h"] = i if ti else j
		coppia["scarto_min"] = s_min
		coppia["scarto_max"] = s_max
		coppia["y_min"] = y_min
		var estensione := 0.0
		for a in punti.size():
			for b in range(a + 1, punti.size()):
				estensione = maxf(estensione, punti[a].distance_to(punti[b]))
		coppia["contesa"] = _contesa(nrm[int(coppia["h"])], s_min, s_max, estensione)
	coppie.append(coppia)


## La testa e la faccia di una coppia si contendono i pixel nella vista isometrica? Da qualcuno dei quarti da cui la
## testa si vede, lungo il raggio la faccia sta davanti alla testa di scarto / coseno, e dopo lo spostamento della testa
## (testa_avanti) la differenza resta, per qualche punto della zona in comune, entro margine_testa da zero. Se le due
## facce sono un po' inclinate l'una sull'altra (si incrociano dentro la zona) la fascia contesa è una riga lungo
## l'incrocio, come uno spigolo: conta solo se è larga almeno larghezza_contesa.
func _contesa(n: Vector3, s_min: float, s_max: float, estensione: float) -> bool:
	for d: Vector3 in _viste_iso:
		var c := absf(d.dot(n))
		if c < VISTA_MINIMA:
			continue
		if s_min / c - testa_avanti > margine_testa or s_max / c - testa_avanti < -margine_testa:
			continue
		var pendenza := (s_max - s_min) / maxf(estensione, 1e-6)   # m di scarto per m nel piano
		if pendenza < 1e-9 or 2.0 * margine_testa * c / pendenza >= larghezza_contesa:
			return true
	return false


## Il punto del piano (n · x = d) che proiettato sui due assi u, w dà p.
static func _sul_piano(p: Vector2, n: Vector3, d: float, asse: int, u: int, w: int) -> Vector3:
	var x := Vector3.ZERO
	x[u] = p.x
	x[w] = p.y
	x[asse] = (d - n[u] * p.x - n[w] * p.y) / n[asse]
	return x


## L'intersezione di due triangoli 2D (Sutherland–Hodgman), in qualunque verso girino.
static func _interseca(a: Array[Vector2], b: Array[Vector2]) -> Array:
	var verso := signf((b[1] - b[0]).cross(b[2] - b[0]))
	if verso == 0.0:
		return []
	var out: Array = a.duplicate()
	for e in 3:
		var p0: Vector2 = b[e]
		var p1: Vector2 = b[(e + 1) % 3]
		var lato := p1 - p0
		var inp := out
		out = []
		if inp.is_empty():
			break
		for q in inp.size():
			var s: Vector2 = inp[q]
			var t: Vector2 = inp[(q + 1) % inp.size()]
			var ds := verso * lato.cross(s - p0)
			var dt := verso * lato.cross(t - p0)
			if ds >= 0.0:
				out.append(s)
			if (ds >= 0.0) != (dt >= 0.0):
				out.append(s.lerp(t, ds / (ds - dt)))
	return out


## Le coppie raccolte in casi: stesse due sorgenti, stessi due colori, stesso piano, zona in comune entro 40 cm (il
## piano conta: il fondo di una forma di formaggio posato sul ripiano e la sua cima 2 mm sotto la faccia tagliata sono
## due casi, uno sepolto e uno no). Ogni caso:
## { a, b (sorgenti), ca, cb (colori), area, distanza (la più grande), minima, centro,
## coppie, opposte, normale (della prima coppia), testa }; con la testa anche normale_testa, scarto_min, scarto_max,
## y_min (il punto più basso della zona in comune) e contesa (di almeno una coppia), e la testa sta in «a». In ordine
## di area.
func casi(coppie: Array) -> Array:
	var per_chiave := {}
	for c: Dictionary in coppie:
		var i: int = c["i"]
		var j: int = c["j"]
		var sa := src[i]
		var sb := src[j]
		var ca := col[i]
		var cb := col[j]
		var h := int(c.get("h", -1))
		if (h < 0 and (sa > sb or (sa == sb and ca > cb))) or h == j:
			# la testa sta sempre in «a» (e la faccia che tocca in «b»)
			var t := sa
			sa = sb
			sb = t
			t = ca
			ca = cb
			cb = t
		var centro: Vector3 = c["centro"]
		var cella := Vector3i((centro / 0.4).floor())
		var k := _chiave_caso_coppia(c)
		if not per_chiave.has(k):
			per_chiave[k] = []
		var lista: Array = per_chiave[k]
		var messo := false
		for caso: Dictionary in lista:
			if (caso["centro"] as Vector3).distance_to(centro) < 0.4 or (caso["celle"] as Dictionary).has(cella):
				var a0: float = caso["area"]
				var a1: float = c["area"]
				caso["centro"] = ((caso["centro"] as Vector3) * a0 + centro * a1) / (a0 + a1)
				caso["area"] = a0 + a1
				caso["distanza"] = maxf(caso["distanza"], c["distanza"])
				caso["minima"] = minf(caso["minima"], c["distanza"])
				caso["coppie"] = int(caso["coppie"]) + 1
				(caso["celle"] as Dictionary)[cella] = true
				if c["testa"]:
					caso["scarto_min"] = minf(caso["scarto_min"], c["scarto_min"])
					caso["scarto_max"] = maxf(caso["scarto_max"], c["scarto_max"])
					caso["y_min"] = minf(caso["y_min"], c["y_min"])
					caso["contesa"] = caso["contesa"] or c["contesa"]
				messo = true
				break
		if not messo:
			var nuovo := {"a": sa, "b": sb, "ca": ca, "cb": cb, "chiave": k, "area": c["area"], "distanza": c["distanza"],
				"minima": c["distanza"], "centro": centro, "coppie": 1, "opposte": c["opposte"], "celle": {cella: true},
				"normale": nrm[i], "testa": c["testa"]}
			if c["testa"]:
				nuovo["normale_testa"] = nrm[h]
				nuovo["scarto_min"] = c["scarto_min"]
				nuovo["scarto_max"] = c["scarto_max"]
				nuovo["y_min"] = c["y_min"]
				nuovo["contesa"] = c["contesa"]
			lista.append(nuovo)
	var out: Array = []
	for k in per_chiave:
		out.append_array(per_chiave[k])
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["area"]) > float(y["area"]))
	return out


## Quali casi stanno dentro un solido e non si vedono da nessuna parte: per ogni caso, da qualche punto della zona in
## comune (i centri delle sue coppie, fino a 4), cinque raggi verso fuori (lungo la normale e inclinati di 50° nelle
## quattro direzioni) partono 6 mm davanti alla superficie: se ne esce al più uno (entro 1,5 m gli altri colpiscono
## qualcosa: dentro un muro alto 3,5 m o lungo 4, il raggio che va per il lungo non trova niente, quelli inclinati sì
## escono dai fianchi) e almeno tre colpiscono per prima una faccia da dietro (sono dentro un muro, dentro un altro pezzo), una faccia davanti
## a meno di ACCOSTATO (il fondo di un piedino sul pavimento: lì in mezzo non ci sta nessuno) o una faccia davanti che
## nello stesso punto ne ha una da dietro sullo stesso piano (_gemella_da_dietro) il punto è sepolto; il
## caso è sepolto se lo sono tutti i suoi punti. I raggi
## sono quelli della fisica, su corpi di prova fatti con i triangoli opachi vicini ai casi (strato STRATO_PROVA, figli di
## `nodo`, tolti alla fine). Mette `sepolto` (bool) in ogni caso. Vuole le coppie da cui vengono i casi.
##
## Sepolto non vuol dire nascosto nella vista isometrica: il taglio apre i pezzi che attraversa, e dall'alto si guarda
## dentro un muro tagliato (fin dove la testa lo copre). Per i casi sepolti più vicini di `soglia_iso` (quelli che la
## profondità della vista isometrica non separa) mette anche `scoperto` (bool): da qualche punto del caso, il raggio
## verso la telecamera di uno dei quattro quarti (TelecameraGiocatore) arriva alla quota del taglio del suo piano senza
## trovare una faccia che si disegna (una faccia davanti per quella telecamera, o la testa di un pezzo con SEZIONE; le
## facce di dietro degli altri non si disegnano e il raggio va oltre). Con la quota più bassa: nelle trombe delle
## scale il taglio sale con i piedi di chi gioca, e scopre di meno.
const STRATO_PROVA := 1 << 20
const CELLA_RAGGI := 0.5
const BLOCCO_RAGGI := 4            # celle per lato di un corpo di prova (2 m)
const ACCOSTATO := 0.01
const VISTA_MINIMA := 0.05         # coseno fra la normale e il raggio sotto cui una faccia non si guarda (di taglio)
const RAGGI_ACCANTO := 0.0015      # m fra i tre raggi paralleli dello «scoperto»

## m: due facce più vicine di così, la vista isometrica non le separa (quattro passi della profondità, 120 m su 24 bit,
## e il rumore dei float).
var soglia_iso := 0.00003


## Le direzioni in cui guardano le telecamere dei quattro quarti della vista isometrica.
static func viste_isometriche() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for q in 4:
		out.append(-TelecameraGiocatore.base_di(TelecameraGiocatore.imbardata_di(q)).z)
	return out


## La quota del taglio della vista isometrica guardando il piano che ha il punto all'altezza `y`.
static func quota_taglio(y: float) -> float:
	var pav: float = Stile.PAVIMENTI_TAGLIO[0]
	for q: float in Stile.PAVIMENTI_TAGLIO:
		if q <= y + 0.05:
			pav = maxf(pav, q)
	return pav + Mondo.TAGLIO_ISOMETRICA


func segna_sepolti(casi: Array, coppie: Array, nodo: Node) -> void:
	if casi.is_empty():
		return
	# i punti di ogni caso
	var punti_di := {}                 # caso (indice) → [[punto, normale]]
	for ci in casi.size():
		punti_di[ci] = []
	var per_coppia := {}
	for c: Dictionary in coppie:
		var kc := _chiave_caso_coppia(c)
		if not per_coppia.has(kc):
			per_coppia[kc] = []
		(per_coppia[kc] as Array).append(c)
	for ci in casi.size():
		var caso: Dictionary = casi[ci]
		if caso.get("testa", false):
			continue                       # la testa sta dentro il pezzo per costruzione: la prova la guarda a parte
		var lista: Array = []
		for c: Dictionary in per_coppia.get(caso["chiave"], []):
			if (c["centro"] as Vector3).distance_to(caso["centro"]) < 1.0:
				lista.append(c)
		lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["area"]) > float(y["area"]))
		for c: Dictionary in lista.slice(0, 4):
			punti_di[ci].append([c["centro"], nrm[int(c["i"])]])
	# le celle che servono (quelle attorno ai punti dei casi) e i corpi di prova con i triangoli opachi che le toccano
	var servono := {}
	for ci in punti_di:
		for pn: Array in punti_di[ci]:
			var p: Vector3 = pn[0]
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					for dz in [-1, 0, 1]:
						servono[Vector3i((p / CELLA_RAGGI).floor()) + Vector3i(dx, dy, dz)] = true
	var tri_di := {}                   # RID del corpo → PackedInt32Array
	var corpi := _corpi_di_prova(servono, nodo, tri_di)
	await nodo.get_tree().physics_frame
	await nodo.get_tree().physics_frame
	var spazio := (nodo.get_viewport() as Viewport).find_world_3d().direct_space_state
	var da_scoprire: Array[int] = []   # i casi sepolti che la vista isometrica non separa
	for ci in casi.size():
		var tutti := not (punti_di[ci] as Array).is_empty()
		for pn: Array in punti_di[ci]:
			if not _punto_sepolto(spazio, pn[0], pn[1], tri_di):
				tutti = false
				break
		(casi[ci] as Dictionary)["sepolto"] = tutti
		if tutti and float((casi[ci] as Dictionary)["minima"]) < soglia_iso:
			da_scoprire.append(ci)
	for corpo in corpi:
		corpo.queue_free()
	if da_scoprire.is_empty():
		return
	# il taglio li scopre? Altri corpi di prova, con le celle lungo i raggi verso le telecamere isometriche (a parte:
	# con altre celle caricate, il controllo dei sepolti di sopra cambierebbe esito per qualche caso)
	var viste := viste_isometriche()
	for ci in da_scoprire:
		for pn: Array in punti_di[ci]:
			var p: Vector3 = pn[0]
			var taglio := quota_taglio(p.y)
			for d: Vector3 in viste:
				if d.dot(pn[1]) < -VISTA_MINIMA and p.y < taglio:
					var l := (taglio - p.y) / -d.y
					for k in range(1, ceili(l / (CELLA_RAGGI * 0.8)) + 1):
						var k0 := Vector3i(((p - d * minf(l, k * CELLA_RAGGI * 0.8)) / CELLA_RAGGI).floor())
						for dx in [-1, 0, 1]:
							for dy in [-1, 0, 1]:
								for dz in [-1, 0, 1]:
									servono[k0 + Vector3i(dx, dy, dz)] = true
	await nodo.get_tree().physics_frame
	tri_di = {}
	var per_cella := {}
	corpi = _corpi_di_prova(servono, nodo, tri_di, per_cella)
	await nodo.get_tree().physics_frame
	await nodo.get_tree().physics_frame
	spazio = (nodo.get_viewport() as Viewport).find_world_3d().direct_space_state
	for ci in da_scoprire:
		for pn: Array in punti_di[ci]:
			if not _sotto_una_testa(pn[0], pn[1], per_cella) and _scoperto(spazio, pn[0], pn[1], tri_di, viste):
				(casi[ci] as Dictionary)["scoperto"] = true
				break
	for corpo in corpi:
		corpo.queue_free()


## I corpi di prova (figli di `nodo`, strato STRATO_PROVA) con i triangoli opachi che toccano le celle `servono`;
## riempie `tri_di` (RID del corpo → i triangoli delle sue facce) e, se c'è, `per_cella` (cella → i triangoli).
func _corpi_di_prova(servono: Dictionary, nodo: Node, tri_di: Dictionary, per_cella: Variant = null) -> Array[Node]:
	var facce := {}                    # cella → PackedVector3Array
	var indici: Dictionary = per_cella if per_cella != null else {}   # cella → PackedInt32Array (il triangolo di ogni faccia)
	for t in src.size():
		if doppia[t] == 1:
			continue
		var a := v[t * 3]
		var b := v[t * 3 + 1]
		var c := v[t * 3 + 2]
		var lo := Vector3i((a.min(b).min(c) / CELLA_RAGGI).floor())
		var hi := Vector3i((a.max(b).max(c) / CELLA_RAGGI).floor())
		if (hi - lo).x > 8 or (hi - lo).y > 8 or (hi - lo).z > 8:
			# triangoli grandi: solo le celle che servono dentro la loro scatola
			for k: Vector3i in servono:
				if k.x >= lo.x and k.x <= hi.x and k.y >= lo.y and k.y <= hi.y and k.z >= lo.z and k.z <= hi.z:
					_in_cella_raggi(facce, indici, k, a, b, c, t)
			continue
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y, hi.y + 1):
				for z in range(lo.z, hi.z + 1):
					var k := Vector3i(x, y, z)
					if servono.has(k):
						_in_cella_raggi(facce, indici, k, a, b, c, t)
	# un corpo per blocco di BLOCCO_RAGGI celle di lato, non uno per cella: con decine di migliaia di corpi (più di
	# 65 mila) la fisica ne perde qualcuno, i raggi passano dove c'è un muro e un caso sepolto risulta in vista
	var facce_blocco := {}             # blocco → PackedVector3Array
	var indici_blocco := {}            # blocco → PackedInt32Array
	for k: Vector3i in facce:
		var bl := Vector3i(floori(k.x / float(BLOCCO_RAGGI)), floori(k.y / float(BLOCCO_RAGGI)), floori(k.z / float(BLOCCO_RAGGI)))
		var fb: PackedVector3Array = facce_blocco.get(bl, PackedVector3Array())
		fb.append_array(facce[k])
		facce_blocco[bl] = fb
		var ib: PackedInt32Array = indici_blocco.get(bl, PackedInt32Array())
		ib.append_array(indici[k])
		indici_blocco[bl] = ib
	var corpi: Array[Node] = []
	for k in facce_blocco:
		var forma := ConcavePolygonShape3D.new()
		forma.set_faces(facce_blocco[k])
		forma.backface_collision = true
		var corpo := StaticBody3D.new()
		corpo.collision_layer = STRATO_PROVA
		corpo.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = forma
		corpo.add_child(cs)
		nodo.add_child(corpo)
		corpi.append(corpo)
		tri_di[corpo.get_rid()] = indici_blocco[k]
	return corpi


## true se il punto `p` (su una faccia con la normale `n`) si vede nella vista isometrica da almeno uno dei quarti
## (vedi segna_sepolti): tre raggi paralleli verso la telecamera, a RAGGI_ACCANTO l'uno dall'altro sulla faccia,
## arrivano tutti alla quota del taglio senza trovare una faccia che si disegna. Tre e non uno: un raggio che passa
## proprio sullo spigolo fra due triangoli (lo smusso di un frontale) a volte non ne colpisce nessuno.
func _scoperto(spazio: PhysicsDirectSpaceState3D, p: Vector3, n: Vector3, tri_di: Dictionary, viste: Array[Vector3]) -> bool:
	var taglio := quota_taglio(p.y)
	if p.y >= taglio:
		return false
	for d: Vector3 in viste:
		var dn := d.dot(n)
		if dn > -VISTA_MINIMA:
			continue                       # la faccia non guarda quella telecamera
		var u := -d
		var o := p + u * (0.004 / -dn)     # 4 mm lungo la normale: oltre l'altra faccia della coppia
		var accanto := n.cross(u).normalized() * RAGGI_ACCANTO
		if _raggio_libero(spazio, o, u, taglio, tri_di) and _raggio_libero(spazio, o + accanto, u, taglio, tri_di) \
				and _raggio_libero(spazio, o - accanto, u, taglio, tri_di):
			return true
	return false


## true se il raggio da `o` lungo `u` arriva alla quota `taglio` senza trovare una faccia che si disegna: una faccia
## davanti per quella telecamera, una testa, o una faccia di dietro con una gemella girata nello stesso punto (dove un
## pezzo ne tocca un altro, la maniglia sul frontale di un cassetto, la fisica dà una sola delle due facce: quella
## di davanti c'è lo stesso). Le altre facce di dietro non si disegnano: il raggio va oltre.
func _raggio_libero(spazio: PhysicsDirectSpaceState3D, o: Vector3, u: Vector3, taglio: float, tri_di: Dictionary) -> bool:
	for passo in 16:
		if o.y >= taglio:
			return true
		var q := PhysicsRayQueryParameters3D.create(o, o + u * ((taglio - o.y) / u.y), STRATO_PROVA)
		q.hit_back_faces = true
		var r := spazio.intersect_ray(q)
		if r.is_empty():
			return true
		var lista: PackedInt32Array = tri_di.get(r["rid"], PackedInt32Array())
		var fi: int = r.get("face_index", -1)
		if fi < 0 or fi >= lista.size():
			return false
		var f := lista[fi]
		var h: Vector3 = r["position"]
		if nrm[f].dot(u) > 0.0 or testa[f] == 1 or _gemella_da_dietro(lista, f, h):
			return false
		o = h + u * 0.0005
	return true


## La chiave del caso di una coppia: le due sorgenti, i due colori e il piano (la normale a 1/20 e la distanza
## dall'origine a 5 mm, presi dal triangolo della prima sorgente).
func _chiave_caso_coppia(c: Dictionary) -> String:
	var i: int = c["i"]
	var j: int = c["j"]
	var h := int(c.get("h", -1))
	if (h < 0 and (src[i] > src[j] or (src[i] == src[j] and col[i] > col[j]))) or h == j:
		var t := i
		i = j
		j = t
	var nq := Vector3i((nrm[i] * 20.0).round())
	return "%d|%d|%d|%d|%d,%d,%d|%d%s" % [src[i], src[j], col[i], col[j], nq.x, nq.y, nq.z, roundi(dist[i] / 0.005),
		"|testa" if c.get("testa", false) else ""]


static func _in_cella_raggi(facce: Dictionary, indici: Dictionary, k: Vector3i, a: Vector3, b: Vector3, c: Vector3, t: int) -> void:
	var f: PackedVector3Array = facce.get(k, PackedVector3Array())
	f.append(a)
	f.append(b)
	f.append(c)
	facce[k] = f
	var ind: PackedInt32Array = indici.get(k, PackedInt32Array())
	ind.append(t)
	indici[k] = ind


func _punto_sepolto(spazio: PhysicsDirectSpaceState3D, p: Vector3, n: Vector3, tri_di: Dictionary) -> bool:
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := n.cross(t1)
	var dirs := [n]
	for t: Vector3 in [t1, -t1, t2, -t2]:
		dirs.append((n * cos(deg_to_rad(50.0)) + t * sin(deg_to_rad(50.0))).normalized())
	var o := p + n * 0.006
	var dentro := 0
	var fuori := 0
	for d: Vector3 in dirs:
		var q := PhysicsRayQueryParameters3D.create(o, o + d * 1.5, STRATO_PROVA)
		q.hit_back_faces = true
		var r := spazio.intersect_ray(q)
		if r.is_empty():
			fuori += 1
			if fuori > 1:
				return false      # escono: da lì si vede
			continue              # uno solo può essere quello che corre dentro un solido lungo
		var lista: PackedInt32Array = tri_di.get(r["rid"], PackedInt32Array())
		var fi: int = r.get("face_index", -1)
		if fi < 0 or fi >= lista.size():
			return false
		var h: Vector3 = r["position"]
		if nrm[lista[fi]].dot(d) > 0.0 or o.distance_to(h) <= ACCOSTATO or _gemella_da_dietro(lista, lista[fi], h):
			dentro += 1
	# basta la maggioranza: dentro un solido un raggio può colpire per prima una faccia davanti che sta sullo stesso
	# piano di una da dietro (la testa di un muro sotto la faccia di sotto del solaio, alla stessa quota)
	return dentro >= 3


## true se fra i triangoli `lista` ce n'è uno sullo stesso piano di `f`, girato al contrario, che contiene `h`: il raggio
## che colpisce `f` da davanti in `h` esce in quel punto da un pezzo che tocca quello di `f` (la faccia di dietro di
## una specchiatura sulla faccia di un'anta, al di là dell'anta), quindi partiva da dentro.
func _gemella_da_dietro(lista: PackedInt32Array, f: int, h: Vector3) -> bool:
	for g in lista:
		if g == f or nrm[g].dot(nrm[f]) > -0.999 or absf(dist[g] + dist[f]) > 0.00005:
			continue
		if _contiene(g, h):
			return true
	return false


## true se il punto `p` di un caso (con la normale `n`) sta sotto una testa: la faccia di dietro di un pezzo con SEZIONE,
## girata come il caso (la sua normale al contrario) e entro `soglia_iso` dal suo piano. Con TESTA_AVANTI vince lei e
## il caso non si vede: il quadro delle chiavi B7 appeso al muro tagliato, con il fondo sul piano del muro (i raggi di
## _scoperto partono qualche millimetro davanti al caso, e quella testa non la incontrano).
func _sotto_una_testa(p: Vector3, n: Vector3, per_cella: Dictionary) -> bool:
	for g in per_cella.get(Vector3i((p / CELLA_RAGGI).floor()), PackedInt32Array()):
		if testa[g] == 1 and nrm[g].dot(n) < -0.999 and absf(nrm[g].dot(p) - dist[g]) < soglia_iso and _contiene(g, p):
			return true
	return false


## true se il triangolo `g` contiene il punto `h` (preso sul suo piano).
func _contiene(g: int, h: Vector3) -> bool:
	var a := v[g * 3]
	var e0 := v[g * 3 + 1] - a
	var e1 := v[g * 3 + 2] - a
	var w := h - a
	var d00 := e0.dot(e0)
	var d01 := e0.dot(e1)
	var d11 := e1.dot(e1)
	var den := d00 * d11 - d01 * d01
	if den < 1e-14:
		return false
	var bv := (d11 * w.dot(e0) - d01 * w.dot(e1)) / den
	var bw := (d00 * w.dot(e1) - d01 * w.dot(e0)) / den
	return bv >= -1e-4 and bw >= -1e-4 and bv + bw <= 1.0001


## Quanto sono diversi due colori sRGB (0xRRGGBB): la differenza più grande fra i tre canali, da 0 a 255.
static func differenza(a: int, b: int) -> int:
	var dr := absi(((a >> 16) & 255) - ((b >> 16) & 255))
	var dg := absi(((a >> 8) & 255) - ((b >> 8) & 255))
	var dbl := absi((a & 255) - (b & 255))
	return maxi(dr, maxi(dg, dbl))


## Il nome del colore nella palette di Stile (o #rrggbb).
static func nome_colore(c: int) -> String:
	var html := "#%06X" % c
	for nome in Stile.PALETTA:
		if String(Stile.PALETTA[nome][0]).to_upper() == html:
			return nome
	return html.to_lower()
