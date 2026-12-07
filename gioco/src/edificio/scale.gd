extends RefCounted
## Scale, ballatoi e montacarichi.
##
## S1, S2, S3, S4 sono scale a due rampe per piano che girano attorno a un pozzo (modelli A13, scalati dove la
## tromba è più stretta), con rampe di collisione lisce sotto i gradini; la scala del blocco celle (SC) è la scala
## aperta A14; il montacarichi (MC) è un vano con una piattaforma che si muove (montacarichi.gd).
## Ogni scala è descritta in un suo riferimento: u è la direzione in cui sale la prima rampa, v = u × alto il lato;
## u = 0 è dove partono le rampe (davanti c'è il pianerottolo del piano), la prima rampa sta a v < 0.

const C = preload("res://src/edificio/costruttore.gd")
const T = preload("res://src/edificio/tavolozza.gd")
const R = preload("res://src/edificio/rettangoli.gd")
const Montacarichi = preload("res://src/edificio/montacarichi.gd")

const DISLIVELLO := 3.5
## Le ringhiere (delle scale e dei ballatoi) sono alte come le vere per la scala delle altezze (Mondo.SCALA_ALTEZZE);
## i gradini no: le scale vanno da un solaio all'altro.
const ALTO_RINGHIERA := 1.0 * C.K
const ALTO_RINGHIERA_BALLATOIO := 1.1 * C.K

# id, piani, origine (pianta), u (pianta), L rampa, W rampa, pozzo, P1 pianerottolo intermedio fino al muro,
# P0 pianerottolo di piano, [vmin, vmax] della stanza (dove finisce il pavimento intorno)
const SCALE := [
	{"id": "S1", "piani": ["s", "pt", "p1", "t"], "o": Vector2(2.5, 7.45), "u": Vector2(0, 1), "L": 2.7, "W": 1.2, "pozzo": 0.4, "P1": 1.75, "P0": 1.6, "stanza": [-2.4, 2.3]},
	{"id": "S2", "piani": ["pt", "p1", "t"], "o": Vector2(51.5, 7.45), "u": Vector2(0, 1), "L": 2.7, "W": 1.2, "pozzo": 0.4, "P1": 1.75, "P0": 1.6, "stanza": [-2.3, 2.4]},
	{"id": "S3", "piani": ["pt", "p1", "t"], "o": Vector2(50.4, 35.3), "u": Vector2(1, 0), "L": 2.4, "W": 1.0, "pozzo": 0.2, "P1": 1.0, "P0": 0.9, "stanza": [-1.2, 3.2]},
	{"id": "S4", "piani": ["s", "pt"], "o": Vector2(9.4, 38.5), "u": Vector2(1, 0), "L": 2.4, "W": 1.0, "pozzo": 0.2, "P1": 1.1, "P0": 0.9, "stanza": [-2.0, 2.0]},
]

# montacarichi: vano interno e porte di piano (le aperture "r" sul muro x = 8,4)
const VANO_MC := Rect2(8.5, 40.7, 2.2, 3.1)


static func prepara(ctx: C) -> void:
	for s in SCALE:
		var piani: Array = s["piani"]
		for i in range(1, piani.size()):
			ctx.fori[piani[i]].append(_rett(s, 0.0, s["L"] + s["P1"], -_mezza(s), _mezza(s)))
	ctx.fori["pt"].append(VANO_MC)


## La scala della mappa del taglio della vista isometrica: metri per texel.
const PASSO_MASCHERA := 0.25
## Il rettangolo (pianta) delle rampe della scala delle celle, fra le due ringhiere (vedi _scala_celle).
const RAMPE_SC := Rect2(35.2, 5.37, 5.0, 1.26)


## La mappa del taglio della vista isometrica (src/stile/taglio.gdshaderinc, taglio_mappa): un texel ogni
## PASSO_MASCHERA metri sulla pianta (54 × 44 m), 1 dove ci sono le rampe delle scale e il vano del montacarichi.
## Lì il taglio segue i piedi di chi gioca (taglio_tetto, vedi TelecameraGiocatore): salendo le rampe si vedono, sotto
## i piedi e davanti, invece di sparire alla quota del taglio. I muri attorno restano fuori (i rettangoli si stringono
## di 5 cm) e si tagliano come gli altri.
static func maschera_taglio() -> ImageTexture:
	# la pianta è 54 × 44 m (Mondo.LARGHEZZA, Mondo.PROFONDITA; TAGLIO_PIANTA dello shader)
	var w := ceili(54.0 / PASSO_MASCHERA)
	var h := ceili(44.0 / PASSO_MASCHERA)
	var img := Image.create(w, h, false, Image.FORMAT_R8)
	for r in rettangoli_taglio():
		var dentro := r.grow(-0.05)
		for i in range(maxi(0, floori(dentro.position.x / PASSO_MASCHERA)), mini(w, ceili(dentro.end.x / PASSO_MASCHERA))):
			for k in range(maxi(0, floori(dentro.position.y / PASSO_MASCHERA)), mini(h, ceili(dentro.end.y / PASSO_MASCHERA))):
				if dentro.has_point(Vector2((i + 0.5) * PASSO_MASCHERA, (k + 0.5) * PASSO_MASCHERA)):
					img.set_pixel(i, k, Color(1, 1, 1))
	return ImageTexture.create_from_image(img)


## I rettangoli (pianta) della mappa del taglio: le rampe di ogni scala, quelle della scala delle celle, il vano del
## montacarichi.
static func rettangoli_taglio() -> Array[Rect2]:
	var rett: Array[Rect2] = [RAMPE_SC, VANO_MC]
	for s in SCALE:
		rett.append(_rett(s, 0.0, s["L"] + s["P1"], -_mezza(s), _mezza(s)))
	return rett


static func costruisci(ctx: C) -> void:
	for s in SCALE:
		_scala(ctx, s)
	_scala_celle(ctx)
	_ballatoi(ctx)
	_montacarichi(ctx)


static func _mezza(s: Dictionary) -> float:
	return float(s["pozzo"]) * 0.5 + float(s["W"])


## La quota della faccia di sopra del gradino sotto il punto p, se p sta su una rampa delle scale S1–S4 o della scala
## delle celle; altrimenti NAN. Sulle scale i corpi scivolano su rampe lisce, un po' sopra o sotto i gradini disegnati:
## chi vuole appoggiare qualcosa sul gradino vero (l'ombra di una persona, Stile.ombre_contatto()) usa questa.
## I gradini sono quelli dei modelli, misurati: A13 ha 10 alzate per rampa (la decima è il pianerottolo), pedate da
## 30 cm per la scala della rampa (L / 2,7) a partire da 1,2 cm; A14 ha 18 alzate, pedate da 23,5 cm da x = 35,586.
static func quota_gradino(p: Vector3) -> float:
	for s in SCALE:
		var piani: Array = s["piani"]
		var du: Vector2 = s["u"]
		var dv := Vector2(-du.y, du.x)
		var d := Vector2(p.x, p.z) - (s["o"] as Vector2)
		var u := d.dot(du)
		var v := d.dot(dv)
		var L: float = s["L"]
		if u < -0.05 or u > L + 0.05:
			continue
		var pozzo := float(s["pozzo"]) * 0.5
		var m := _mezza(s)
		var prima := v >= -m and v <= -pozzo
		var seconda := v >= pozzo and v <= m
		if not (prima or seconda):
			continue
		var sz := L / 2.7
		var alzata := DISLIVELLO / 20.0
		for i in range(piani.size() - 1):
			var y := float(C.QUOTA[piani[i]])
			var ym := y + DISLIVELLO * 0.5
			if prima and p.y > y - 0.4 and p.y < ym + 0.4:
				return y + alzata * clampi(floori((u - 0.012 * sz) / (0.3 * sz)) + 1, 0, 10)
			if seconda and p.y > ym - 0.4 and p.y < y + DISLIVELLO + 0.4:
				return ym + alzata * clampi(floori((L - 0.012 * sz - u) / (0.3 * sz)) + 1, 0, 10)
	# la scala aperta delle celle (A14), dalla sala comune al ballatoio di testata est
	if absf(p.z - 6.0) <= 0.6 and p.x > 35.3 and p.x < 39.9 and p.y > -0.4 and p.y < DISLIVELLO + 0.4:
		return DISLIVELLO / 18.0 * clampi(floori((p.x - 35.586) / 0.2353) + 1, 0, 18)
	return NAN


## Punto del riferimento della scala (u, v) in pianta → mondo, alla quota y.
static func _p(s: Dictionary, u: float, v: float, y: float) -> Vector3:
	var o: Vector2 = s["o"]
	var du: Vector2 = s["u"]
	var dv := Vector2(-du.y, du.x)      # v = u × alto, in pianta: (ux, uy) → (-uy, ux)
	var p := o + du * u + dv * v
	return Vector3(p.x, y, p.y)


static func _rett(s: Dictionary, u0: float, u1: float, v0: float, v1: float) -> Rect2:
	var a := _p(s, u0, v0, 0)
	var b := _p(s, u1, v1, 0)
	return R.da_angoli(a.x, a.z, b.x, b.z)


static func _assi(s: Dictionary) -> Array:
	var du: Vector2 = s["u"]
	return [Vector3(du.x, 0, du.y), Vector3(-du.y, 0, du.x)]


static func _scala(ctx: C, s: Dictionary) -> void:
	var piani: Array = s["piani"]
	var L: float = s["L"]
	var W: float = s["W"]
	var P1: float = s["P1"]
	var P0: float = s["P0"]
	var m := _mezza(s)
	var v1 := -(float(s["pozzo"]) * 0.5 + W * 0.5)
	var v2 := -v1
	var assi := _assi(s)
	var u3: Vector3 = assi[0]
	var v3: Vector3 = assi[1]
	var sx := W / 1.2
	var sz := L / 2.7
	var stanza: Array = s["stanza"]
	var tratti := {}
	var nodo := ctx.gruppo(piani[0], "Scale")
	for i in range(piani.size() - 1):
		var pa: String = piani[i]
		var pb: String = piani[i + 1]
		var y := ctx.quota(pa)
		var ym := y + DISLIVELLO * 0.5
		var yb := y + DISLIVELLO
		# rampe e pianerottolo intermedio (A13), nel piano di partenza
		var b1 := Basis(v3 * sx, Vector3.UP, -u3 * sz)
		var b2 := Basis(-v3 * sx, Vector3.UP, u3 * sz)
		ctx.fondi(pa, "A13-scala-rampe", "A13_Rampa", Transform3D(b1, _p(s, L * 0.5, v1, y)))
		ctx.fondi(pa, "A13-scala-rampe", "A13_Rampa", Transform3D(b2, _p(s, L * 0.5, v2, ym)))
		var prof := minf(P1, 1.2)
		var bp := Basis(v3 * ((2.0 * m) / 2.8), Vector3.UP, -u3 * (prof / 1.2))
		ctx.fondi(pa, "A13-scala-rampe", "A13_Pianerottolo", Transform3D(bp, _p(s, L + prof * 0.5, 0, ym)))
		if P1 > prof + 0.02:
			var a := _p(s, L + prof, -m, ym - 0.22)
			var b := _p(s, L + P1, m, ym)
			ctx.fusore(pa).scatola(a, b, {"su": T.mat("cemento"), "giu": T.mat("intonaco"), "lati": T.mat("cemento")})
		# collisioni: rampe lisce, pianerottolo
		ctx.rampa(pa, _p(s, -0.25, v1, y - 0.25 * (DISLIVELLO * 0.5) / L), _p(s, L, v1, ym), W)
		ctx.rampa(pa, _p(s, L + 0.3, v2, ym - 0.3 * (DISLIVELLO * 0.5) / L), _p(s, 0, v2, yb), W)
		var la := _p(s, L, -m, ym - 0.22)
		var lb := _p(s, L + P1, m, ym)
		ctx.solido_da(pa, "scala", Vector3(minf(la.x, lb.x), la.y, minf(la.z, lb.z)), Vector3(maxf(la.x, lb.x), lb.y, maxf(la.z, lb.z)))
		# ringhiere sui lati esterni, se fra la scala e il muro resta un vuoto
		if float(stanza[0]) < -m - 0.15:
			_ringhiera_inclinata(ctx, pa, _p(s, 0, -m, y), _p(s, L, -m, ym))
			_ringhiera(ctx, pa, _p(s, L, -m, ym), _p(s, L + P1, -m, ym))
			_ringhiera(ctx, pb, _p(s, 0.0, -m, yb), _p(s, L + P1, -m, yb))
		if float(stanza[1]) > m + 0.15:
			_ringhiera_inclinata(ctx, pa, _p(s, L, m, ym), _p(s, 0, m, yb))
			_ringhiera(ctx, pa, _p(s, L, m, ym), _p(s, L + P1, m, ym))
			_ringhiera(ctx, pb, _p(s, 0.3, m, yb), _p(s, L + P1, m, yb))
		# in cima: niente rampa che riparte, si chiude il lato della prima rampa
		if i == piani.size() - 2:
			_ringhiera(ctx, pb, _p(s, 0.0, -m, yb), _p(s, 0.0, 0.0, yb))
		# la linea da seguire, in salita (in discesa è la stessa al contrario)
		var u0 := -minf(0.5, P0 * 0.5)
		var um := L + P1 * 0.5
		var su := PackedVector3Array([
			_p(s, u0, v1, y), _p(s, 0, v1, y), _p(s, L, v1, ym), _p(s, um, v1, ym),
			_p(s, um, v2, ym), _p(s, L, v2, ym), _p(s, 0, v2, yb), _p(s, u0, v2, yb)])
		tratti[pa + ">" + pb] = su
		var giu := su.duplicate()
		giu.reverse()
		tratti[pb + ">" + pa] = giu
	ctx.collegamenti[s["id"]] = {"piani": piani, "tratti": tratti}
	nodo.set_meta("scale", true)


## Ringhiera dritta e orizzontale da a a b (alla quota dei punti): corrimano, montanti, collisione.
static func _ringhiera(ctx: C, piano: String, a: Vector3, b: Vector3, alto: float = ALTO_RINGHIERA) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.05:
		return
	var f := ctx.fusore(piano)
	var dir := d / l
	var lato := dir.cross(Vector3.UP).normalized()
	var base := Basis(lato, Vector3.UP, -dir)
	f.scatola_girata((a + b) * 0.5 + Vector3(0, alto, 0), Vector3(0.025, 0.025, l * 0.5), base, T.mat("blu_letto"))
	f.scatola_girata((a + b) * 0.5 + Vector3(0, alto * 0.5, 0), Vector3(0.012, 0.012, l * 0.5), base, T.mat("ferro_scuro"))
	var n := maxi(1, ceili(l / 1.0))
	for k in n + 1:
		var p := a + d * (float(k) / n)
		f.scatola_girata(p + Vector3(0, alto * 0.5, 0), Vector3(0.02, alto * 0.5, 0.02), base, T.mat("ferro_scuro"))
	ctx.solido(piano, "ringhiera", (a + b) * 0.5 + Vector3(0, alto * 0.5, 0), Vector3(0.06, alto, l), base, C.STRATI_RADI)


## Ringhiera che segue una rampa da a (in basso) a b (in alto).
static func _ringhiera_inclinata(ctx: C, piano: String, a: Vector3, b: Vector3, alto: float = ALTO_RINGHIERA) -> void:
	var d := b - a
	var l := d.length()
	var f := ctx.fusore(piano)
	var avanti := d / l
	var lato := avanti.cross(Vector3.UP).normalized()
	var su := lato.cross(avanti).normalized()
	if su.y < 0:
		su = -su
		lato = -lato
	var base := Basis(lato, su, -avanti)
	f.scatola_girata((a + b) * 0.5 + Vector3(0, alto, 0), Vector3(0.025, 0.025, l * 0.5), base, T.mat("blu_letto"))
	var n := maxi(1, ceili(Vector2(d.x, d.z).length() / 1.0))
	var bv := Basis(lato, Vector3.UP, lato.cross(Vector3.UP))
	for k in n + 1:
		var p := a + d * (float(k) / n)
		f.scatola_girata(p + Vector3(0, alto * 0.5, 0), Vector3(0.02, alto * 0.5, 0.02), bv, T.mat("ferro_scuro"))
	# collisione: una lastra inclinata alta quanto la ringhiera più 30 cm sotto la rampa, con le teste verticali sui
	# due capi. (Era una scatola inclinata, con le teste perpendicolari alla rampa: sporgeva di 30 cm oltre i capi, e in
	# fondo alla S4, nel sotterraneo, fra il pianerottolo e la porta restavano 3 cm per il centro del corpo.)
	var sp := lato_orizzontale(d) * 0.03
	var giu := Vector3(0, -0.3, 0)
	var sopra := Vector3(0, alto, 0)
	var lastra := ConvexPolygonShape3D.new()
	lastra.points = PackedVector3Array([a + giu - sp, a + giu + sp, a + sopra - sp, a + sopra + sp,
		b + giu - sp, b + giu + sp, b + sopra - sp, b + sopra + sp])
	var forma := CollisionShape3D.new()
	forma.shape = lastra
	ctx.corpo(piano, "ringhiera", C.STRATI_RADI).add_child(forma)
	ctx.forme += 1


## Il verso orizzontale perpendicolare a d (in pianta), lungo 1.
static func lato_orizzontale(d: Vector3) -> Vector3:
	return Vector3(d.x, 0.0, d.z).normalized().cross(Vector3.UP).normalized()


## La scala aperta del blocco celle (A14): dalla sala comune (35,2; 6,0) al ballatoio di testata est (40,2; 6,0).
static func _scala_celle(ctx: C) -> void:
	var z := Vector3(-1, 0, 0)            # il modello sale verso il suo -Z: deve salire verso +x
	var x := Vector3(z.z, 0, -z.x)
	ctx.fondi("pt", "A14-scala-ballatoi", "A14_ScalaBallatoi", Transform3D(Basis(x, Vector3.UP, z), Vector3(37.6, 0, 6.0)))
	# rampa liscia un po' più lunga dei gradini (39°, sotto i 45° che un personaggio sale)
	ctx.rampa("pt", Vector3(35.3, 0.0, 6.0), Vector3(39.6, 3.5, 6.0), 1.2)
	for yv in [5.37, 6.63]:
		var lastra_a := Vector3(35.3, 0.0, yv)
		var lastra_b := Vector3(39.6, 3.5, yv)
		var d := lastra_b - lastra_a
		var l := d.length()
		var avanti := d / l
		var lato := avanti.cross(Vector3.UP).normalized()
		var su := lato.cross(avanti).normalized()
		var base := Basis(lato, su, -avanti)
		var cos_t := 4.3 / l
		ctx.solido("pt", "ringhiera", (lastra_a + lastra_b) * 0.5 + Vector3(0, 0.35, 0), Vector3(0.06, 1.3 * cos_t, l), base, C.STRATI_RADI)
	var su := PackedVector3Array([Vector3(35.2, 0, 6.0), Vector3(35.4, 0.0, 6.0), Vector3(39.6, 3.5, 6.0), Vector3(40.2, 3.5, 6.0)])
	var giu := su.duplicate()
	giu.reverse()
	ctx.collegamenti["SC"] = {"piani": ["pt", "p1"], "tratti": {"pt>p1": su, "p1>pt": giu}}


## Ballatoi del primo piano sopra la sala comune: passerelle A15 lungo le celle, ponte, teste; pavimento e
## ringhiere di collisione lungo il vuoto (zone void-b della pianta).
static func _ballatoi(ctx: C) -> void:
	var y := ctx.quota("p1")
	var f := ctx.fusore("p1")
	# passerelle lungo i due muri delle celle: nord (muro a y = 3,9, sporge verso sud) e sud (y = 8,1, verso nord)
	var tratti := [[14.4, 23.6, false], [23.6, 25.6, true], [25.6, 39.6, false]]
	for lato in [[3.9, Vector3(0, 0, 1)], [8.1, Vector3(0, 0, -1)]]:
		var zl: Vector3 = lato[1]
		var xl := Vector3(zl.z, 0, -zl.x)
		for t in tratti:
			var lunghezza: float = t[1] - t[0]
			var varco: bool = t[2]
			var n := maxi(1, roundi(lunghezza / 2.0))
			var passo := lunghezza / n
			for k in n:
				var cx: float = t[0] + passo * (k + 0.5)
				ctx.fondi("p1", "A15-ballatoio", "A15_Varco" if varco else "A15_Ballatoio", Transform3D(Basis(xl * (passo / 2.0), Vector3.UP * C.K, zl), Vector3(cx, y, lato[0])))
	# ponte a metà
	ctx.fondi("p1", "A15-ballatoio", "A15_Ponte", Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP * C.K, Vector3(1, 0, 0)), Vector3(24.6, y, 6.0)))
	# teste ovest ed est: grigliato a tutta larghezza
	for t in [[13.05, 14.4], [39.6, 40.95]]:
		f.scatola(Vector3(t[0], y - 0.06, 3.9), Vector3(t[1], y, 8.1), {"su": T.mat("acciaio_zincato"), "giu": T.mat("ferro_scuro"), "lati": T.mat("ferro_scuro")})
	# collisione del calpestio
	var pav := [Rect2(13.05, 3.9, 27.9, 1.15), Rect2(13.05, 6.95, 27.9, 1.15), Rect2(13.05, 5.05, 1.35, 1.9), Rect2(39.6, 5.05, 1.35, 1.9), Rect2(24.0, 5.05, 1.2, 1.9)]
	for r: Rect2 in pav:
		ctx.solido_da("p1", "scala", Vector3(r.position.x, y - 0.1, r.position.y), Vector3(r.end.x, y, r.end.y))
	# ringhiere sul vuoto (le passerelle A15 le hanno già disegnate; qui le teste e la collisione)
	for seg in [[14.4, 24.0], [25.2, 39.6]]:
		for zz in [5.12, 6.88]:
			ctx.solido("p1", "ringhiera", Vector3((seg[0] + seg[1]) * 0.5, y + ALTO_RINGHIERA_BALLATOIO * 0.5, zz), Vector3(seg[1] - seg[0], ALTO_RINGHIERA_BALLATOIO, 0.06), Basis.IDENTITY, C.STRATI_RADI)
	for xx in [24.0, 25.2]:
		ctx.solido("p1", "ringhiera", Vector3(xx, y + ALTO_RINGHIERA_BALLATOIO * 0.5, 6.0), Vector3(0.06, ALTO_RINGHIERA_BALLATOIO, 1.9), Basis.IDENTITY, C.STRATI_RADI)
	_ringhiera(ctx, "p1", Vector3(14.4, y, 5.05), Vector3(14.4, y, 6.95), ALTO_RINGHIERA_BALLATOIO)
	_ringhiera(ctx, "p1", Vector3(39.6, y, 5.05), Vector3(39.6, y, 5.37), ALTO_RINGHIERA_BALLATOIO)
	_ringhiera(ctx, "p1", Vector3(39.6, y, 6.63), Vector3(39.6, y, 6.95), ALTO_RINGHIERA_BALLATOIO)


## Il montacarichi: vano, guide, porte di piano (create da muri.gd) e la piattaforma che si muove.
static func _montacarichi(ctx: C) -> void:
	var f := ctx.fusore("s")
	var v := VANO_MC
	# guide agli angoli, dal fondo del sotterraneo al soffitto del piano terra
	for p in [v.position, Vector2(v.end.x, v.position.y), v.end, Vector2(v.position.x, v.end.y)]:
		var c := Vector2(clampf(p.x, v.position.x + 0.06, v.end.x - 0.06), clampf(p.y, v.position.y + 0.06, v.end.y - 0.06))
		f.scatola(Vector3(c.x - 0.05, -3.5, c.y - 0.05), Vector3(c.x + 0.05, 3.2, c.y + 0.05), T.mat("ferro_scuro"))
	var mc := Montacarichi.new()
	mc.name = "Montacarichi"
	mc.vano = v
	ctx.gruppo("s", "Scale").add_child(mc)
	mc.costruisci()
	ctx.forme += 2
	# linea da seguire: fuori dalla porta di piano, al centro della piattaforma, su, fuori
	var porta_x := 7.9
	var cz := 42.2
	var su := PackedVector3Array([Vector3(porta_x, -3.5, cz), Vector3(v.get_center().x, -3.5, cz), Vector3(v.get_center().x, 0.0, cz), Vector3(porta_x, 0.0, cz)])
	var giu := su.duplicate()
	giu.reverse()
	ctx.collegamenti["MC"] = {"piani": ["s", "pt"], "tratti": {"s>pt": su, "pt>s": giu}}
