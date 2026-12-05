extends RefCounted
## Le ombre degli spigoli delle stanze: l'occlusione ambientale ferma dell'Edificio (il materiale e il quadrato sono di
## Stile.ombre_contatto(), src/stile/ombre.gd). Per ogni piano un MultiMeshInstance3D "Ombre" sotto Piano_<piano>, con
## lo strato di resa della struttura di quel piano: una chiamata di disegno per piano.
##
## Le fasce stanno lungo gli spigoli concavi, ricavati dalla pianta (gli stessi rettangoli con cui muri.gd fa i muri):
##   - sul pavimento lungo i muri, e sul muro appena sopra il pavimento (dove davanti c'è pavimento);
##   - sul muro appena sotto il soffitto, e sul soffitto lungo i muri (dove sopra c'è un solaio; nelle stanze con il
##     controsoffitto, alla sua quota);
##   - negli angoli verticali fra due muri, dal pavimento al soffitto.
## Le facce di un muro si prendono dove davanti non c'è altro muro: dove due rettangoli si toccano non c'è spigolo.
## I davanzali delle finestre contano come muro a terra (la fascia continua sotto la finestra), gli architravi come
## muro al soffitto. I vani di porte, cancelli e varchi no: niente fascia attraverso un passaggio, e le mazzette non
## hanno fasce. Le grate e le cancellate (solo sbarre) non fanno ombra. Dove un muro finisce libero (lo stipite di
## una porta, la testa di un muro) la fascia sfuma; dove gira in un angolo concavo le due fasce si sovrappongono e
## l'angolo viene più scuro; sopra un buco del solaio (scale, vuoto della sala comune, montacarichi) la fascia si
## taglia, e se il buco comincia a pochi centimetri dal muro la fascia si restringe fino al suo bordo.
## All'aperto (cortile, tetti, piedi dei muri esterni) le fasce sono più leggere (FUORI).

const C = preload("res://src/edificio/costruttore.gd")
const R = preload("res://src/edificio/rettangoli.gd")
const Muri = preload("res://src/edificio/muri.gd")
const Solai = preload("res://src/edificio/solai.gd")
const Soffitti = preload("res://src/edificio/soffitti.gd")
const Via1 = preload("res://src/edificio/via1.gd")
const Visibilita = preload("res://src/edificio/visibilita.gd")
const Ombre = preload("res://src/stile/ombre.gd")

## Larghezza (m) e forza delle fasce, dentro; all'aperto la forza è moltiplicata per FUORI.
const PAVIMENTO := [0.36, 0.30]
const PARETE_BASSA := [0.28, 0.22]
const PARETE_ALTA := [0.26, 0.15]
const SOFFITTO := [0.30, 0.15]
const ANGOLO := [0.22, 0.15]
const FUORI := 0.5
## Dove stanno le fasce: sopra il pavimento che si vede (la finitura della stanza davanti al muro, Solai.alza_pavimento:
## se stessero più in alto, viste di taglio la riga scura salirebbe sul muro), davanti ai muri (le fughe delle
## piastrelle sono a 2 mm), sotto il soffitto. Lo z-fighting lo evita lo shader (tira i vertici verso l'occhio).
const SOPRA_PAVIMENTO := 0.003
const DAVANTI_PARETE := 0.004
const SOTTO_SOFFITTO := 0.005
## Tratti di spigolo più corti di così non si disegnano.
const CORTO := 0.12
## Di quanto sfuma una fascia dove il muro finisce libero.
const SFUMA_CAPO := 0.3
## Il calpestio dei ballatoi del primo piano (non hanno la lastra: vedi Scale._ballatoi).
const BALLATOI := [Rect2(13.05, 3.9, 27.9, 1.15), Rect2(13.05, 6.95, 27.9, 1.15), Rect2(13.05, 5.05, 1.35, 1.9),
	Rect2(39.6, 5.05, 1.35, 1.9), Rect2(24.0, 5.05, 1.2, 1.9)]
const SOPRA := {"s": "pt", "pt": "p1", "p1": "t"}
const CELLA := 2.0                    # m, la griglia per cercare i rettangoli vicini


## Mette le fasce di tutti i piani (lo chiama Edificio, dopo aver messo gli strati di resa ai piani). Restituisce
## quante fasce ha messo per piano.
static func costruisci(ctx: C) -> Dictionary:
	var conta := {}
	var ombre: Node = Stile.ombre_contatto()
	for piano in C.PIANI:
		var voci := fasce(ctx, piano)
		conta[piano] = voci.size()
		if voci.is_empty():
			continue
		var n: MultiMeshInstance3D = ombre.nodo("Ombre", voci)
		(ctx.nodi_piano[piano] as Node3D).add_child(n)
		Visibilita.etichetta(n, Visibilita.STRUTTURA[piano])
	return conta


## Le fasce di un piano: [Transform3D, Color] per Stile.ombre_contatto().nodo().
static func fasce(ctx: C, piano: String) -> Array:
	var q := ctx.quota(piano)
	var hm := Muri.H_TORRINO if piano == "t" else C.H_MURO
	var bassi: Array = []           # rettangoli che toccano il pavimento
	var alti_bassi: Array = []      # e quanto sono alti
	var alti: Array = []            # rettangoli che toccano il soffitto
	var varchi: Array = []          # vani di porte, cancelli, varchi
	for m in ctx.pianta(piano).get("muri", []):
		var r := R.da_array(m)
		var sp := minf(r.size.x, r.size.y)
		if absf(sp - 0.5) < 0.01 and piano in ["p1", "t"]:
			if piano == "p1":
				bassi.append(r)          # il muro di cinta sul tetto basso (sui tetti è lo stesso muro)
				alti_bassi.append(3.5)
			continue
		var h := Muri.altezza(ctx, piano, r)
		bassi.append(r)
		alti_bassi.append(h)
		if h >= hm - 0.01:
			alti.append(r)
	var ap: Array = ctx.pianta(piano).get("aperture", [])
	for i in ap.size():
		var o: Dictionary = ap[i]
		var tf := Muri.telaio(o)
		var t: float = tf["t"]
		var c := float(o["c"])
		var vano := Rect2(tf["a"], c - t / 2, tf["w"], t) if o["ax"] == "h" else Rect2(c - t / 2, tf["a"], t, tf["w"])
		match String(o["k"]):
			"w", "gl":
				bassi.append(vano)         # il davanzale (almeno 63 cm)
				alti_bassi.append(Muri.DAVANZALE_INFERRIATA)
				alti.append(vano)          # l'architrave
			"o":
				varchi.append(vano)
				alti.append(vano)
			_:
				varchi.append(vano)
				var p: Node = ctx.porte.get("%s:%d" % [piano, i])
				var cima: float = p.get_meta("cima", Muri.ALTO_PORTA) if p else Muri.ALTO_PORTA
				if cima < hm - 0.3:
					alti.append(vano)      # l'architrave; le cancellate a tutta altezza non ce l'hanno
	var pav: Array = Solai.lastre(ctx, piano)
	match piano:
		"pt":
			pav = pav + R.sottrai([Solai.CORTILE], Via1.POZZO_TOMBINO) + R.sottrai([Rect2(-60, -60, 174, 164)], Solai.IMPRONTA)
		"p1":
			pav = pav + BALLATOI
	var sof: Array = Solai.lastre(ctx, SOPRA[piano]) if SOPRA.has(piano) else []
	var fin := Solai.indice_finiture(ctx.pianta(piano), piano)
	var griglia_bassi := _griglia(bassi)
	var griglia_alti := _griglia(alti)
	var out: Array = []
	# ---- a terra: pavimento, piede del muro, angoli verticali
	for f in _unisci(_facce(bassi, griglia_bassi, varchi)):
		var asse: int = f[0]
		var verso: int = f[1]
		var c: float = f[2]
		var s0: float = f[3]
		var s1: float = f[4]
		if s1 - s0 < CORTO:
			continue
		var mezzo := _punto(asse, verso, c, (s0 + s1) * 0.5, 0.3)
		var k := FUORI if ctx.esterno(piano, mezzo.x, mezzo.y) else 1.0
		var capo0 := _capo(asse, verso, c, s0, -1, bassi, griglia_bassi)
		var capo1 := _capo(asse, verso, c, s1, 1, bassi, griglia_bassi)
		var u := _lungo(asse)
		var n := _normale(asse, verso)
		var pezzi := _profondita(asse, verso, c, s0, s1, pav, float(PAVIMENTO[0]))
		for pz in pezzi:
			var prof: float = pz[2]
			if prof < 0.1 or float(pz[1]) - float(pz[0]) < CORTO * 0.5:
				continue
			# un tratto per finitura del pavimento davanti al muro: la fascia sta sul pavimento che si vede
			for tr in _calpestio(asse, verso, c, pz[0], pz[1], fin):
				var a: float = tr[0]
				var b: float = tr[1]
				var sf0 := SFUMA_CAPO if absf(a - s0) < 0.002 and int(capo0[0]) == 0 else 0.0
				var sf1 := SFUMA_CAPO if absf(b - s1) < 0.002 and int(capo1[0]) == 0 else 0.0
				var p0 := _punto(asse, verso, c, a, 0.0)
				var y := q + float(tr[2]) + SOPRA_PAVIMENTO
				out.append(Ombre.bordo(Vector3(p0.x, y, p0.y), u * (b - a), n * prof, float(PAVIMENTO[1]) * k, sf0, sf1))
				out.append(Ombre.bordo(Vector3(p0.x, y, p0.y) + n * DAVANTI_PARETE, u * (b - a),
					Vector3.UP * float(PARETE_BASSA[0]), float(PARETE_BASSA[1]) * k, sf0, sf1))
		# angoli verticali: ai capi dove un altro muro chiude l'angolo, se davanti c'è pavimento
		for capo in [[s0, -1, capo0], [s1, 1, capo1]]:
			var se: float = capo[0]
			var delta: int = capo[1]
			var info: Array = capo[2]
			if int(info[0]) != 1 or pezzi.is_empty():
				continue
			var pz_capo: Array = pezzi[0] if delta < 0 else pezzi[-1]
			if absf(float(pz_capo[0 if delta < 0 else 1]) - se) > 0.002 or float(pz_capo[2]) < 0.1:
				continue
			var questo := _dentro(bassi, griglia_bassi, _punto(asse, verso, c, se - delta * 0.03, -0.03))
			var h := float(alti_bassi[int(info[1])])
			if questo >= 0:
				h = minf(h, float(alti_bassi[questo]))
			var pc := _punto(asse, verso, c, se, 0.0)
			var sa := se - delta * 0.2
			var con_soffitto := not _profondita(asse, verso, c, minf(se, sa), maxf(se, sa), sof, 0.2).is_empty()
			if con_soffitto:
				h = minf(h, _altezza_soffitto(ctx, piano, _punto(asse, verso, c, se - delta * 0.3, 0.3)))
			if h < 1.0:
				continue
			var piede := _punto(asse, verso, c, se - delta * 0.15, 0.15)
			var base := Solai.alza_pavimento(fin, piede.x, piede.y) + SOPRA_PAVIMENTO
			out.append(Ombre.bordo(Vector3(pc.x, q + base, pc.y) + n * DAVANTI_PARETE, Vector3.UP * (h - base),
				u * (-delta * float(ANGOLO[0])), float(ANGOLO[1]) * k, 0.0, 0.0 if con_soffitto else SFUMA_CAPO))
	# ---- al soffitto: piede del soffitto lungo il muro, cima del muro
	if not sof.is_empty():
		for f in _unisci(_facce(alti, griglia_alti, varchi)):
			var asse: int = f[0]
			var verso: int = f[1]
			var c: float = f[2]
			var s0: float = f[3]
			var s1: float = f[4]
			if s1 - s0 < CORTO:
				continue
			var mezzo := _punto(asse, verso, c, (s0 + s1) * 0.5, 0.3)
			if ctx.esterno(piano, mezzo.x, mezzo.y):
				continue
			var hc := _altezza_soffitto(ctx, piano, mezzo)
			var capo0 := _capo(asse, verso, c, s0, -1, alti, griglia_alti)
			var capo1 := _capo(asse, verso, c, s1, 1, alti, griglia_alti)
			var u := _lungo(asse)
			var n := _normale(asse, verso)
			for pz in _profondita(asse, verso, c, s0, s1, sof, float(SOFFITTO[0])):
				var a: float = pz[0]
				var b: float = pz[1]
				var prof: float = pz[2]
				if prof < 0.1 or b - a < CORTO * 0.5:
					continue
				var sf0 := SFUMA_CAPO if absf(a - s0) < 0.002 and int(capo0[0]) == 0 else 0.0
				var sf1 := SFUMA_CAPO if absf(b - s1) < 0.002 and int(capo1[0]) == 0 else 0.0
				var p0 := _punto(asse, verso, c, a, 0.0)
				var y := q + hc
				out.append(Ombre.bordo(Vector3(p0.x, y - SOTTO_SOFFITTO, p0.y), u * (b - a), n * prof, float(SOFFITTO[1]), sf0, sf1))
				out.append(Ombre.bordo(Vector3(p0.x, y, p0.y) + n * DAVANTI_PARETE, u * (b - a), Vector3.DOWN * float(PARETE_ALTA[0]),
					float(PARETE_ALTA[1]), sf0, sf1))
	return out


# L'altezza del soffitto sopra il pavimento davanti al punto di pianta: quella del controsoffitto nelle sue stanze.
static func _altezza_soffitto(ctx: C, piano: String, p: Vector2) -> float:
	return Soffitti.H_CONTROSOFFITTO if ctx.stanza(piano, p.x, p.y) in Soffitti.CONTROSOFFITTO else C.H_MURO


# I tratti [a, b, alza] del pavimento davanti al tratto [a, b] di una faccia: alza è quanto sta sopra la lastra il
# pavimento che si vede 15 cm davanti al muro (Solai.alza_pavimento); un tratto nuovo dove cambia la finitura.
static func _calpestio(asse: int, verso: int, c: float, a: float, b: float, fin: Dictionary) -> Array:
	var d := c + verso * 0.15
	var tagli: Array = [a, b]
	for v: Array in fin["voci"]:
		var r: Rect2 = v[0]
		var lo := r.position.x if asse == 0 else r.position.y
		var hi := r.end.x if asse == 0 else r.end.y
		if d < lo or d > hi:
			continue
		for e: float in ([r.position.y, r.end.y] if asse == 0 else [r.position.x, r.end.x]):
			if e > a + 0.005 and e < b - 0.005:
				tagli.append(e)
	tagli.sort()
	var out: Array = []
	for i in tagli.size() - 1:
		var t0: float = tagli[i]
		var t1: float = tagli[i + 1]
		if t1 - t0 < 0.0005:
			continue
		var p := _punto(asse, verso, c, (t0 + t1) * 0.5, 0.15)
		var h := Solai.alza_pavimento(fin, p.x, p.y)
		if not out.is_empty() and absf(float(out[-1][2]) - h) < 0.0001:
			out[-1][1] = t1
		else:
			out.append([t0, t1, h])
	return out


# ---------------------------------------------------------------- facce

# Una faccia è [asse, verso, c, s0, s1]: asse 0 è una faccia sul piano x = c, lunga in z da s0 a s1; asse 1 sul piano
# z = c (y di pianta), lunga in x. verso ±1 è la sua normale (verso dove guarda, cioè la stanza).

# Il punto di pianta sulla faccia alla coordinata s, `d` metri davanti (negativo: dietro).
static func _punto(asse: int, verso: int, c: float, s: float, d: float) -> Vector2:
	return Vector2(c + verso * d, s) if asse == 0 else Vector2(s, c + verso * d)


static func _lungo(asse: int) -> Vector3:
	return Vector3(0, 0, 1) if asse == 0 else Vector3(1, 0, 0)


static func _normale(asse: int, verso: int) -> Vector3:
	return Vector3(verso, 0, 0) if asse == 0 else Vector3(0, 0, verso)


# Le parti scoperte delle facce dei rettangoli: dove subito davanti non c'è un altro rettangolo né un vano.
static func _facce(rr: Array, griglia: Dictionary, vani: Array) -> Array:
	var out: Array = []
	for i in rr.size():
		var r: Rect2 = rr[i]
		for lato in [[0, -1, r.position.x], [0, 1, r.end.x], [1, -1, r.position.y], [1, 1, r.end.y]]:
			var asse: int = lato[0]
			var verso: int = lato[1]
			var c: float = lato[2]
			var s0 := r.position.y if asse == 0 else r.position.x
			var s1 := r.end.y if asse == 0 else r.end.x
			var p := c + verso * 0.005
			var coperti: Array = []
			var vicini := _vicini(griglia, _rett_faccia(asse, c, s0, s1, 0.01))
			for j in vicini:
				if j != i:
					_copre(rr[j], asse, p, s0, s1, coperti)
			for v: Rect2 in vani:
				_copre(v, asse, p, s0, s1, coperti)
			for seg in _sottrai_intervalli(s0, s1, coperti):
				out.append([asse, verso, c, seg.x, seg.y])
	return out


static func _copre(b: Rect2, asse: int, p: float, s0: float, s1: float, coperti: Array) -> void:
	var lo := b.position.x if asse == 0 else b.position.y
	var hi := b.end.x if asse == 0 else b.end.y
	if p <= lo or p >= hi:
		return
	var t0 := maxf(s0, b.position.y if asse == 0 else b.position.x)
	var t1 := minf(s1, b.end.y if asse == 0 else b.end.x)
	if t1 > t0:
		coperti.append(Vector2(t0, t1))


static func _rett_faccia(asse: int, c: float, s0: float, s1: float, m: float) -> Rect2:
	return Rect2(c - m, s0 - m, 2 * m, s1 - s0 + 2 * m) if asse == 0 else Rect2(s0 - m, c - m, s1 - s0 + 2 * m, 2 * m)


static func _sottrai_intervalli(s0: float, s1: float, via: Array) -> Array:
	via.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.x < y.x)
	var out: Array = []
	var cur := s0
	for v: Vector2 in via:
		if v.x > cur + 0.001:
			out.append(Vector2(cur, minf(v.x, s1)))
		cur = maxf(cur, v.y)
		if cur >= s1:
			break
	if cur < s1 - 0.001:
		out.append(Vector2(cur, s1))
	return out


# Le facce sulla stessa retta, con lo stesso verso, che si toccano diventano una (i muri spezzati ai davanzali, i
# rettangoli in fila): così la fascia corre senza giunte.
static func _unisci(facce: Array) -> Array:
	var per_retta := {}
	for f in facce:
		var k := "%d|%d|%d" % [f[0], f[1], roundi(float(f[2]) * 1000.0)]
		if not per_retta.has(k):
			per_retta[k] = []
		per_retta[k].append(f)
	var out: Array = []
	for k in per_retta:
		var lista: Array = per_retta[k]
		lista.sort_custom(func(x: Array, y: Array) -> bool: return float(x[3]) < float(y[3]))
		var cur: Array = (lista[0] as Array).duplicate()
		for i in range(1, lista.size()):
			var f: Array = lista[i]
			if float(f[3]) <= float(cur[4]) + 0.01:
				cur[4] = maxf(float(cur[4]), float(f[4]))
			else:
				out.append(cur)
				cur = f.duplicate()
		out.append(cur)
	return out


# Che cosa c'è oltre il capo `se` di una faccia (delta: -1 il capo iniziale, +1 quello finale): [0, -1] il muro finisce
# libero (la fascia sfuma), [1, i] un altro muro (il rettangolo i) chiude un angolo concavo, [2, i] il muro continua
# (un gradino di pochi centimetri fra muri di spessore diverso).
static func _capo(asse: int, verso: int, c: float, se: float, delta: int, rr: Array, griglia: Dictionary) -> Array:
	var avanti := _dentro(rr, griglia, _punto(asse, verso, c, se + delta * 0.03, 0.1))
	if avanti >= 0:
		return [1, avanti]
	var dietro := _dentro(rr, griglia, _punto(asse, verso, c, se + delta * 0.03, -0.08))
	if dietro >= 0:
		return [2, dietro]
	return [0, -1]


# Per il tratto [s0, s1] di una faccia, i pezzi [a, b, profondità] secondo quanto c'è davanti dei rettangoli `rects`
# (pavimento o soffitto) a partire dalla faccia, fino a `massima`. Dove non c'è niente il pezzo manca.
static func _profondita(asse: int, verso: int, c: float, s0: float, s1: float, rects: Array, massima: float) -> Array:
	var fascia := Rect2(minf(c, c + verso * massima), s0, massima, s1 - s0) if asse == 0 \
		else Rect2(s0, minf(c, c + verso * massima), s1 - s0, massima)
	var vicini: Array = []
	var tagli: Array = [s0, s1]
	for r: Rect2 in rects:
		if not r.intersects(fascia):
			continue
		vicini.append(r)
		var lo := r.position.y if asse == 0 else r.position.x
		var hi := r.end.y if asse == 0 else r.end.x
		if lo > s0 and lo < s1:
			tagli.append(lo)
		if hi > s0 and hi < s1:
			tagli.append(hi)
	tagli.sort()
	var out: Array = []
	for i in tagli.size() - 1:
		var a: float = tagli[i]
		var b: float = tagli[i + 1]
		if b - a < 0.005:
			continue
		var sm := (a + b) * 0.5
		var d := 0.0
		var avanti := true
		while avanti and d < massima:
			avanti = false
			var p := _punto(asse, verso, c, sm, d + 0.002)
			for r: Rect2 in vicini:
				if R.contiene(r, p.x, p.y, -0.0005):
					var lontano: float
					if asse == 0:
						lontano = (r.end.x - c) if verso > 0 else (c - r.position.x)
					else:
						lontano = (r.end.y - c) if verso > 0 else (c - r.position.y)
					if lontano > d + 0.001:
						d = lontano
						avanti = true
						break
		if d < 0.002:
			continue
		var prof := minf(d, massima)
		if not out.is_empty() and absf(float(out[-1][2]) - prof) < 0.01 and absf(float(out[-1][1]) - a) < 0.006:
			out[-1][1] = b
		else:
			out.append([a, b, prof])
	return out


# ---------------------------------------------------------------- griglia dei rettangoli

static func _griglia(rr: Array) -> Dictionary:
	var g := {}
	for i in rr.size():
		var r: Rect2 = rr[i]
		for cx in range(floori(r.position.x / CELLA), floori(r.end.x / CELLA) + 1):
			for cy in range(floori(r.position.y / CELLA), floori(r.end.y / CELLA) + 1):
				var k := Vector2i(cx, cy)
				if not g.has(k):
					g[k] = []
				g[k].append(i)
	return g


static func _vicini(g: Dictionary, r: Rect2) -> Array:
	var visti := {}
	for cx in range(floori(r.position.x / CELLA), floori(r.end.x / CELLA) + 1):
		for cy in range(floori(r.position.y / CELLA), floori(r.end.y / CELLA) + 1):
			for i in g.get(Vector2i(cx, cy), []):
				visti[i] = true
	return visti.keys()


# L'indice del rettangolo che contiene il punto, o -1.
static func _dentro(rr: Array, g: Dictionary, p: Vector2) -> int:
	for i in g.get(Vector2i(floori(p.x / CELLA), floori(p.y / CELLA)), []):
		if R.contiene(rr[i], p.x, p.y):
			return i
	return -1
