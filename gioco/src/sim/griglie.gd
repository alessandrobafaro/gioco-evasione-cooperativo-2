class_name SimGriglie
extends RefCounted
## Le griglie di navigazione della simulazione e la ricerca dei percorsi, riportate da strumenti/routine/motore.js.
##
## Ogni piano è una griglia di 216 × 176 celle da 25 cm (PackedByteArray: 0 libero, 1 pieno), una per profilo:
## "agente" (va ovunque), "detenuto" (stanze vietate e porte chiuse), "visitatore" (solo atrio, controllo, sala visite),
## più "vista", che non c'è nel motore JS: solo i muri, per la linea di vista (vetri, finestre e sbarre non la fermano,
## nemmeno le inferriate sui corridoi; quelle alte, sopra la testa, sì).
##
## A* è quello del JS, operazione per operazione: costi in Float32 come nei Float32Array, stessa coda con priorità,
## stesso taglio degli angoli. Così i percorsi escono identici. Per andare veloce in GDScript, senza cambiare i risultati:
##  - componenti connesse: se partenza e arrivo non sono collegati il JS esplora tutto per niente, qui si sa subito;
##  - memoria dei percorsi: il risultato dipende solo da (griglia, cella di partenza, cella d'arrivo), e si riusa.

const CELLA := 0.25
const GW := 216
const GH := 176
const N := GW * GH
const PROFILI: Array[String] = ["agente", "detenuto", "visitatore", "vista"]
const DX: Array[int] = [1, -1, 0, 0, 1, 1, -1, -1]
const DY: Array[int] = [0, 0, 1, -1, 1, -1, 1, -1]
const MAX_CACHE := 30000

static var SQRT2: float = sqrt(2.0)
static var DC: Array[float] = [1.0, 1.0, 1.0, 1.0, sqrt(2.0), sqrt(2.0), sqrt(2.0), sqrt(2.0)]

var piani: Array[String] = []          # nell'ordine di R.livelli
var griglie: Array[PackedByteArray] = []   # indice = piano * 4 + profilo
var originali: Array[PackedByteArray] = []
var conteggi: Array[PackedByteArray] = []  # quante chiusure (chiudi) coprono ogni cella
var versione := PackedInt32Array()
var componenti: Array[PackedInt32Array] = []
var cache := {}

# buffer di A*, come le variabili di modulo del JS
var _gS := PackedFloat32Array()
var _da := PackedInt32Array()
var _visto := PackedInt32Array()
var _chiuso := PackedInt32Array()
var _hI := PackedInt32Array()
var _hF := PackedFloat32Array()
var _gen := 0

# conti, per le misure di costo
var n_astar := 0
var n_espansi := 0
var n_cache := 0
var n_scartati := 0


func _init() -> void:
	_gS.resize(N)
	_da.resize(N)
	_visto.resize(N)
	_chiuso.resize(N)
	_hI.resize(N * 2)
	_hF.resize(N * 2)


## Indice della griglia di un piano e profilo (-1 se il piano non c'è).
func gid(piano: String, profilo: String) -> int:
	var p := piani.find(piano)
	if p < 0:
		return -1
	return p * 4 + PROFILI.find(profilo)


func griglia(piano: String, profilo: String) -> PackedByteArray:
	return griglie[gid(piano, profilo)]


# ------------------------------------------------------------------------------------------------ costruzione

static func _riempi(g: PackedByteArray, x: float, y: float, w: float, h: float, infl: float, v: int) -> void:
	var i0 := maxi(0, int(ceil((x - infl) / CELLA - 0.5)))
	var i1 := mini(GW - 1, int(floor((x + w + infl) / CELLA - 0.5)))
	var j0 := maxi(0, int(ceil((y - infl) / CELLA - 0.5)))
	var j1 := mini(GH - 1, int(floor((y + h + infl) / CELLA - 0.5)))
	for j in range(j0, j1 + 1):
		var r := j * GW
		for i in range(i0, i1 + 1):
			g[r + i] = v


## Il rettangolo occupato da un'apertura nel muro: [x, y, w, h].
static func rett_apertura(o: Dictionary) -> Array:
	var t: float = o["t"]
	if o["ax"] == "h":
		return [o["a"], o["c"] - t / 2, o["b"] - o["a"], t]
	return [o["c"] - t / 2, o["a"], t, o["b"] - o["a"]]


## L'apertura più vicina al punto, entro 80 cm (o {}).
static func apertura_vicina(pianta: Dictionary, x: float, y: float) -> Dictionary:
	var best := {}
	var bd := 1e9
	for o in pianta.get("aperture", []):
		var r := rett_apertura(o)
		var cx := maxf(r[0], minf(x, r[0] + r[2]))
		var cy := maxf(r[1], minf(y, r[1] + r[3]))
		var d := SimMat.ipot(cx - x, cy - y)
		if d < bd:
			bd = d
			best = o
	return best if bd < 0.8 else {}


static func _classe(c: Variant) -> String:
	return str(c).split(" ")[0]


## costruisciGriglie del JS. piante = Mondo.piante (piante.json), R = Mondo.routine (routine.json).
## ostacoli: ostacoli in più che piante.json non ha (piano → [[x, y, w, h], …]), per esempio i mobili delle tavole di
## dettaglio messi dal modulo arredi; si allargano di 8 cm come gli arredi e valgono per tutti i profili (non per la vista).
## Senza ostacoli le griglie sono identiche a quelle del JS.
func costruisci(piante: Dictionary, R: Dictionary, ostacoli: Dictionary = {}) -> void:
	piani.clear()
	griglie.clear()
	for piano in R["livelli"].keys():
		piani.append(piano)
	for piano in piani:
		var G: Dictionary = piante["piani"].get(piano, {})
		var base := PackedByteArray()
		base.resize(N)
		for f in G.get("arredi", []):
			if _classe(f[4]) == "f":
				_riempi(base, f[0], f[1], f[2], f[3], 0.08, 1)
		for c in G.get("cerchi", []):
			var r: float = c[2]
			if _classe(c[3]) == "f" and r >= 0.4:
				_riempi(base, c[0] - r * 0.85, c[1] - r * 0.85, r * 1.7, r * 1.7, 0.08, 1)
		for o in ostacoli.get(piano, []):
			_riempi(base, o[0], o[1], o[2], o[3], 0.08, 1)
		for z in G.get("zone", []):
			if z[4] == "void" or z[4] == "void-b":
				_riempi(base, z[0], z[1], z[2], z[3], 0.05, 1)
		for l in R["collegamenti"]:
			if l["piani"].has(piano):
				var ig: Array = l["ingombro"]
				_riempi(base, ig[0], ig[1], ig[2], ig[3], 0, 0)
		for m in G.get("muri", []):
			_riempi(base, m[0], m[1], m[2], m[3], 0.14, 1)
		for o in G.get("aperture", []):
			if o["k"] == "w" or o["k"] == "gl":
				var r := rett_apertura(o)
				_riempi(base, r[0], r[1], r[2], r[3], 0.14, 1)
		for gf in R["accessi"]["grateFisse"]:
			if gf[0] == piano:
				var o := apertura_vicina(G, gf[1], gf[2])
				if not o.is_empty():
					var r := rett_apertura(o)
					_riempi(base, r[0], r[1], r[2], r[3], 0.14, 1)
		# detenuti
		var det := base.duplicate()
		var vietate: Array = R["accessi"]["detenuto"]["vietate"].get(piano, [])
		for s in R["stanze"][piano]:
			if s["id"] in vietate:
				var q: Array = s["r"]
				_riempi(det, q[0], q[1], q[2] - q[0], q[3] - q[1], 0, 1)
		for pc in R["accessi"]["detenuto"]["porteChiuse"]:
			if pc[0] == piano:
				var o := apertura_vicina(G, pc[1], pc[2])
				if not o.is_empty():
					var r := rett_apertura(o)
					_riempi(det, r[0] - 0.2, r[1] - 0.2, r[2] + 0.4, r[3] + 0.4, 0.1, 1)
		# visitatori
		var vis := PackedByteArray()
		vis.resize(N)
		vis.fill(1)
		var solo: Array = R["accessi"]["visitatore"]["solo"].get(piano, [])
		for s in R["stanze"][piano]:
			if s["id"] in solo:
				var q: Array = s["r"]
				_riempi(vis, q[0], q[1], q[2] - q[0], q[3] - q[1], 0, 0)
		for k in N:
			vis[k] = vis[k] | base[k]
		# vista: solo i muri (più spessi di 8 cm, così anche un tramezzo da 10 cm copre almeno una fila di celle)
		var vista := PackedByteArray()
		vista.resize(N)
		for m in G.get("muri", []):
			_riempi(vista, m[0], m[1], m[2], m[3], 0.08, 1)
		# le inferriate sui corridoi lasciano passare lo sguardo (il muro lì è tagliato), tranne quelle alte, sopra la
		# testa (docce, spogliatoio): da lì non si vede dentro, come da un muro
		for o in G.get("aperture", []):
			if o.get("alta", false):
				var r := rett_apertura(o)
				_riempi(vista, r[0], r[1], r[2], r[3], 0.08, 1)
		for g in [base, det, vis, vista]:
			griglie.append(g)
	originali.clear()
	conteggi.clear()
	componenti.clear()
	for g in griglie:
		originali.append(g.duplicate())
		var c := PackedByteArray()
		c.resize(N)
		conteggi.append(c)
		componenti.append(PackedInt32Array())
	versione.resize(griglie.size())
	versione.fill(0)
	cache.clear()


# ------------------------------------------------------------------------------------------------ passaggi chiusi

## Chiude (o riapre) un rettangolo su un piano, per i profili dati. Il rettangolo si allarga di 14 cm come i muri,
## così una porta chiusa ferma davvero il passaggio. Le chiusure si sommano: una cella torna libera quando tutte le
## chiusure che la coprono sono state riaperte (e se era libera in origine).
func chiudi(piano: String, x: float, y: float, w: float, h: float, chiuso: bool, profili: Array) -> void:
	for prof in profili:
		var id := gid(piano, prof)
		if id < 0:
			continue
		var g := griglie[id]
		var o := originali[id]
		var c := conteggi[id]
		var i0 := maxi(0, int(ceil((x - 0.14) / CELLA - 0.5)))
		var i1 := mini(GW - 1, int(floor((x + w + 0.14) / CELLA - 0.5)))
		var j0 := maxi(0, int(ceil((y - 0.14) / CELLA - 0.5)))
		var j1 := mini(GH - 1, int(floor((y + h + 0.14) / CELLA - 0.5)))
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var k := j * GW + i
				if chiuso:
					c[k] = mini(255, c[k] + 1)
				elif c[k] > 0:
					c[k] = c[k] - 1
				g[k] = 1 if (o[k] != 0 or c[k] > 0) else 0
		versione[id] += 1
		componenti[id] = PackedInt32Array()


# ------------------------------------------------------------------------------------------------ componenti

## Etichette delle componenti connesse (4 vicini: A* passa in diagonale solo se i due lati sono liberi).
func _componenti(id: int) -> PackedInt32Array:
	var comp := componenti[id]
	if comp.size() == N:
		return comp
	comp = PackedInt32Array()
	comp.resize(N)
	comp.fill(-1)
	var g := griglie[id]
	var coda := PackedInt32Array()
	coda.resize(N)
	var etichetta := 0
	for k0 in N:
		if g[k0] != 0 or comp[k0] >= 0:
			continue
		var testa := 0
		var fondo := 1
		coda[0] = k0
		comp[k0] = etichetta
		while testa < fondo:
			var c := coda[testa]
			testa += 1
			var cx := c % GW
			if cx + 1 < GW and g[c + 1] == 0 and comp[c + 1] < 0:
				comp[c + 1] = etichetta
				coda[fondo] = c + 1
				fondo += 1
			if cx > 0 and g[c - 1] == 0 and comp[c - 1] < 0:
				comp[c - 1] = etichetta
				coda[fondo] = c - 1
				fondo += 1
			if c + GW < N and g[c + GW] == 0 and comp[c + GW] < 0:
				comp[c + GW] = etichetta
				coda[fondo] = c + GW
				fondo += 1
			if c - GW >= 0 and g[c - GW] == 0 and comp[c - GW] < 0:
				comp[c - GW] = etichetta
				coda[fondo] = c - GW
				fondo += 1
		etichetta += 1
	componenti[id] = comp
	return comp


func collegate(id: int, s: int, t: int) -> bool:
	var comp := _componenti(id)
	return comp[s] == comp[t]


# ------------------------------------------------------------------------------------------------ A*

## astar del JS: la lista delle celle da s a t (vuota se non c'è strada).
func astar(id: int, s: int, t: int) -> PackedInt32Array:
	if s == t:
		return PackedInt32Array([s])
	n_astar += 1
	if not collegate(id, s, t):
		n_scartati += 1
		return PackedInt32Array()
	var g := griglie[id]
	_gen += 1
	var gen := _gen
	# i buffer passano a variabili locali (più veloci); i membri restano vuoti finché non li si rimette a posto
	var gS := _gS
	var da := _da
	var visto := _visto
	var chiuso := _chiuso
	var hI := _hI
	var hF := _hF
	_gS = PackedFloat32Array()
	_da = PackedInt32Array()
	_visto = PackedInt32Array()
	_chiuso = PackedInt32Array()
	_hI = PackedInt32Array()
	_hF = PackedFloat32Array()
	var hN := 0
	var ti := t % GW
	var tj := t / GW
	var q2 := SQRT2 - 2.0
	var trovato := false
	var espansi := 0
	# push(s, h(s))
	var hx := absi(s % GW - ti)
	var hy := absi(s / GW - tj)
	gS[s] = 0.0
	visto[s] = gen
	da[s] = -1
	hI[0] = s
	hF[0] = float(hx + hy) + q2 * float(mini(hx, hy))
	hN = 1
	while hN > 0:
		# pop
		var c := hI[0]
		hN -= 1
		var li := hI[hN]
		var lf := hF[hN]
		var k := 0
		while true:
			var f := 2 * k + 1
			if f >= hN:
				break
			if f + 1 < hN and hF[f + 1] < hF[f]:
				f += 1
			if hF[f] >= lf:
				break
			hI[k] = hI[f]
			hF[k] = hF[f]
			k = f
		hI[k] = li
		hF[k] = lf
		if chiuso[c] == gen:
			continue
		chiuso[c] = gen
		espansi += 1
		if c == t:
			trovato = true
			break
		var cx := c % GW
		var cy := c / GW
		var gc: float = gS[c]
		for d in 8:
			var nx := cx + DX[d]
			var ny := cy + DY[d]
			if nx < 0 or ny < 0 or nx >= GW or ny >= GH:
				continue
			var n := ny * GW + nx
			if g[n] != 0 or chiuso[n] == gen:
				continue
			if d >= 4 and (g[cy * GW + nx] != 0 or g[ny * GW + cx] != 0):
				continue
			var ng := gc + DC[d]
			if visto[n] != gen or ng < gS[n]:
				visto[n] = gen
				gS[n] = ng
				da[n] = c
				hx = absi(nx - ti)
				hy = absi(ny - tj)
				var fn := ng + (float(hx + hy) + q2 * float(mini(hx, hy)))
				# push(n, fn)
				var kk := hN
				hN += 1
				while kk > 0:
					var p := (kk - 1) >> 1
					if hF[p] <= fn:
						break
					hI[kk] = hI[p]
					hF[kk] = hF[p]
					kk = p
				hI[kk] = n
				hF[kk] = fn
	var out := PackedInt32Array()
	if trovato:
		var kq := t
		while kq != -1:
			out.append(kq)
			kq = da[kq]
		out.reverse()
	_gS = gS
	_da = da
	_visto = visto
	_chiuso = chiuso
	_hI = hI
	_hF = hF
	n_espansi += espansi
	return out


## libero del JS: la cella libera più vicina al punto, entro raggio celle (-1 se non ce n'è).
func libero(id: int, x: float, y: float, raggio: int = 6) -> int:
	var g := griglie[id]
	var i := int(floor(x / CELLA))
	var j := int(floor(y / CELLA))
	if i >= 0 and j >= 0 and i < GW and j < GH and g[j * GW + i] == 0:
		return j * GW + i
	var best := -1
	var bd := 1000000000
	var r := 1
	while r <= raggio and best < 0:
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				if maxi(absi(di), absi(dj)) != r:
					continue
				var a := i + di
				var b := j + dj
				if a < 0 or b < 0 or a >= GW or b >= GH or g[b * GW + a] != 0:
					continue
				var d := di * di + dj * dj
				if d < bd:
					bd = d
					best = b * GW + a
		r += 1
	return best


## visibile del JS: nessuna cella piena sulla linea fra i due punti (campionata ogni 8 cm).
func visibile(id: int, x0: float, y0: float, x1: float, y1: float) -> bool:
	return _visibile(griglie[id], x0, y0, x1, y1)


static func _visibile(g: PackedByteArray, x0: float, y0: float, x1: float, y1: float) -> bool:
	var d := SimMat.ipot(x1 - x0, y1 - y0)
	var n := int(ceil(d / 0.08))
	var ddx := x1 - x0
	var ddy := y1 - y0
	for k in range(1, n):
		var x := x0 + ddx * k / n
		var y := y0 + ddy * k / n
		var idx := int(floor(y / CELLA)) * GW + int(floor(x / CELLA))
		# fuori dall'array il JS legge undefined, cioè libero
		if idx >= 0 and idx < N and g[idx] != 0:
			return false
	return true


## cammino del JS: i punti [x0, y0, x1, y1, ...] da (x0, y0) a (x1, y1), già raddrizzati; vuoto se non c'è strada.
func cammino(id: int, x0: float, y0: float, x1: float, y1: float) -> PackedFloat64Array:
	var s := libero(id, x0, y0)
	var t := libero(id, x1, y1)
	if s < 0 or t < 0:
		return PackedFloat64Array()
	var chiave := ((id * 65536 + versione[id]) * N + s) * N + t
	var anc: PackedFloat64Array
	if cache.has(chiave):
		anc = cache[chiave]
		n_cache += 1
	else:
		var celle := astar(id, s, t)
		if celle.is_empty():
			return PackedFloat64Array()
		anc = _ancore(griglie[id], celle)
		if cache.size() >= MAX_CACHE:
			cache.clear()
		cache[chiave] = anc
	# out = [partenza] + ancore + [arrivo], poi si tolgono i punti a meno di 2 cm dal precedente
	var out := PackedFloat64Array()
	out.append(x0)
	out.append(y0)
	var qx := x0
	var qy := y0
	for k in range(0, anc.size(), 2):
		if SimMat.ipot(anc[k] - qx, anc[k + 1] - qy) > 0.02:
			qx = anc[k]
			qy = anc[k + 1]
			out.append(qx)
			out.append(qy)
	if SimMat.ipot(x1 - qx, y1 - qy) > 0.02:
		out.append(x1)
		out.append(y1)
	return out


## I centri delle celle che restano dopo il raddrizzamento (dipendono solo dalla griglia e dalle celle).
static func _ancore(g: PackedByteArray, celle: PackedInt32Array) -> PackedFloat64Array:
	var n := celle.size()
	var px := PackedFloat64Array()
	var py := PackedFloat64Array()
	px.resize(n)
	py.resize(n)
	for k in n:
		px[k] = (celle[k] % GW + 0.5) * CELLA
		py[k] = (celle[k] / GW + 0.5) * CELLA
	var out := PackedFloat64Array([px[0], py[0]])
	var ax := px[0]
	var ay := py[0]
	for k in range(1, n):
		if k == n - 1 or not _visibile(g, ax, ay, px[k + 1], py[k + 1]):
			ax = px[k]
			ay = py[k]
			out.append(ax)
			out.append(ay)
	return out


## campoSonoro del JS: distanza a piedi dal punto, entro raggio metri. Restituisce cella → metri, ma solo per le celle
## in `bersagli` (cella → true): appena le ha trovate tutte si ferma, perché il resto non serve a nessuno.
func campo_sonoro(id: int, x: float, y: float, raggio: float, bersagli: Dictionary) -> Dictionary:
	var dist := {}
	var s := libero(id, x, y, 6)
	if s < 0:
		return dist
	var g := griglie[id]
	_gen += 1
	var gen := _gen
	var gS := _gS
	var visto := _visto
	var chiuso := _chiuso
	var hI := _hI
	var hF := _hF
	_gS = PackedFloat32Array()
	_visto = PackedInt32Array()
	_chiuso = PackedInt32Array()
	_hI = PackedInt32Array()
	_hF = PackedFloat32Array()
	var mancano := bersagli.size()
	var hN := 1
	gS[s] = 0.0
	visto[s] = gen
	hI[0] = s
	hF[0] = 0.0
	var mx := raggio / CELLA
	while hN > 0 and mancano > 0:
		var c := hI[0]
		hN -= 1
		var li := hI[hN]
		var lf := hF[hN]
		var k := 0
		while true:
			var f := 2 * k + 1
			if f >= hN:
				break
			if f + 1 < hN and hF[f + 1] < hF[f]:
				f += 1
			if hF[f] >= lf:
				break
			hI[k] = hI[f]
			hF[k] = hF[f]
			k = f
		hI[k] = li
		hF[k] = lf
		if chiuso[c] == gen:
			continue
		chiuso[c] = gen
		if bersagli.has(c):
			dist[c] = gS[c] * CELLA
			mancano -= 1
		var cx := c % GW
		var cy := c / GW
		var gc: float = gS[c]
		for d in 8:
			var nx := cx + DX[d]
			var ny := cy + DY[d]
			if nx < 0 or ny < 0 or nx >= GW or ny >= GH:
				continue
			var n := ny * GW + nx
			if g[n] != 0 or chiuso[n] == gen:
				continue
			if d >= 4 and (g[cy * GW + nx] != 0 or g[ny * GW + cx] != 0):
				continue
			var ng := gc + DC[d]
			if ng > mx:
				continue
			if visto[n] != gen or ng < gS[n]:
				visto[n] = gen
				gS[n] = ng
				var kk := hN
				hN += 1
				while kk > 0:
					var p := (kk - 1) >> 1
					if hF[p] <= ng:
						break
					hI[kk] = hI[p]
					hF[kk] = hF[p]
					kk = p
				hI[kk] = n
				hF[kk] = ng
	_gS = gS
	_visto = visto
	_chiuso = chiuso
	_hI = hI
	_hF = hF
	return dist
