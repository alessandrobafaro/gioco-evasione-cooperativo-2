extends RefCounted
## Fuori e sopra: terreno, strada davanti al portone, cortile passeggi (H1, H6), tetto basso dell'Ala B (parapetto,
## pali della rete, lucernari, camino, UTA, scale alla marinara), tetti alti (lucernario della sala comune, torrini,
## impianti H2/H3, altane e faro H4) e la rete anti-lancio sopra il cortile (A24).

const C = preload("res://src/edificio/costruttore.gd")
const T = preload("res://src/edificio/tavolozza.gd")
const R = preload("res://src/edificio/rettangoli.gd")
const Via1 = preload("res://src/edificio/via1.gd")

const CORTILE := Rect2(13.15, 12.15, 27.7, 21.7)
const LUCERNARI_MENSA := [Rect2(3, 16, 2, 3), Rect2(7, 16, 2, 3)]
const LUCERNARIO_BAIA := Rect2(3, 37.5, 3, 4)
const CAMPATA := 2.8               # campate del lucernario sulla sala comune (14,4 … 39,6)
const LUCE_CAMPATA := 2.55
# strada: marciapiede davanti all'edificio, due corsie, marciapiede di fronte
const MARCIAPIEDE := Vector2(44.2, 46.0)
const CARREGGIATA := Vector2(46.0, 53.0)
const MARCIAPIEDE_2 := Vector2(53.0, 54.8)
const STRADA_X := Vector2(-60.0, 114.0)
const Q_STRADA := -0.16


static func prepara(ctx: C) -> void:
	for r in LUCERNARI_MENSA:
		ctx.fori["p1"].append(r)
	ctx.fori["p1"].append(LUCERNARIO_BAIA)
	for k in 9:
		var cx := 14.4 + CAMPATA * (k + 0.5)
		ctx.fori["t"].append(Rect2(cx - LUCE_CAMPATA * 0.5, 5.0, LUCE_CAMPATA, 2.0))


static func costruisci(ctx: C) -> void:
	_terreno(ctx)
	_strada(ctx)
	_cortile(ctx)
	_tetto_basso(ctx)
	_tetti(ctx)


static func _base(z: Vector3) -> Basis:
	return Basis(Vector3(z.z, 0, -z.x), Vector3.UP, z)


static func _terreno(ctx: C) -> void:
	var f := ctx.fusore("esterno")
	var tutto := Rect2(-60, -60, 174, 164)
	var pezzi := R.sottrai_tutti([tutto], [Rect2(-0.2, -0.2, 54.4, 44.4), Rect2(STRADA_X.x, MARCIAPIEDE.x, STRADA_X.y - STRADA_X.x, MARCIAPIEDE_2.y - MARCIAPIEDE.x)])
	for r: Rect2 in pezzi:
		f.quad(Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.position.y), Vector3(r.end.x, 0, r.end.y), Vector3(r.position.x, 0, r.end.y), Vector3.UP, T.mat("erba"))
		ctx.solido_da("esterno", "esterno", Vector3(r.position.x, -1.0, r.position.y), Vector3(r.end.x, 0, r.end.y))


static func _strada(ctx: C) -> void:
	var f := ctx.fusore("esterno")
	var x0 := STRADA_X.x
	var x1 := STRADA_X.y
	for m in [MARCIAPIEDE, MARCIAPIEDE_2]:
		f.scatola(Vector3(x0, Q_STRADA - 0.3, m.x), Vector3(x1, 0, m.y), {"su": T.mat("cemento"), "lati": T.mat("cemento_scuro")})
		ctx.solido_da("esterno", "esterno", Vector3(x0, -1.0, m.x), Vector3(x1, 0, m.y))
	f.quad(Vector3(x0, Q_STRADA, CARREGGIATA.x), Vector3(x1, Q_STRADA, CARREGGIATA.x), Vector3(x1, Q_STRADA, CARREGGIATA.y), Vector3(x0, Q_STRADA, CARREGGIATA.y), Vector3.UP, T.mat("asfalto"))
	ctx.solido_da("esterno", "esterno", Vector3(x0, -1.0, CARREGGIATA.x), Vector3(x1, Q_STRADA, CARREGGIATA.y))
	# mezzeria tratteggiata
	var mz := (CARREGGIATA.x + CARREGGIATA.y) * 0.5
	var x := x0 + 1.0
	while x < x1 - 3.0:
		f.quad(Vector3(x, Q_STRADA + 0.004, mz - 0.06), Vector3(x + 3.0, Q_STRADA + 0.004, mz - 0.06), Vector3(x + 3.0, Q_STRADA + 0.004, mz + 0.06), Vector3(x, Q_STRADA + 0.004, mz + 0.06), Vector3.UP, T.mat("intonaco"))
		x += 6.0
	# lampioni sul marciapiede davanti al carcere (braccio verso la strada) e qualche cartello: oggetti liberi, alti come
	# i veri per la scala delle altezze (C.K, uniforme)
	var k := Basis.IDENTITY.scaled(Vector3.ONE * C.K)
	for lx in [-8.0, 8.0, 24.0, 40.0, 58.0, 74.0]:
		ctx.fondi("esterno", "H5-strada", "H5_Lampione", Transform3D(k, Vector3(lx, 0, MARCIAPIEDE.y - 0.35)))
		ctx.solido_da("esterno", "esterno", Vector3(lx - 0.12, 0, MARCIAPIEDE.y - 0.47), Vector3(lx + 0.12, 6.5 * C.K, MARCIAPIEDE.y - 0.23), C.STRATI_RADI)
	ctx.fondi("esterno", "H5-strada", "H5_Divieto", Transform3D(k, Vector3(44.5, 0, MARCIAPIEDE.y - 0.3)))
	ctx.fondi("esterno", "H5-strada", "H5_SensoUnico", Transform3D(k, Vector3(12.0, 0, MARCIAPIEDE.y - 0.3)))
	ctx.fondi("esterno", "H5-strada", "H5_Pericolo", Transform3D(_base(Vector3(0, 0, -1)).scaled(Vector3.ONE * C.K), Vector3(30.0, 0, MARCIAPIEDE_2.x + 0.3)))
	# chi esce dal portone ed è sulla strada: Edificio.giocatore_in_strada
	var area := Area3D.new()
	area.name = "Strada"
	area.collision_layer = 0
	area.collision_mask = 2 | 4          # giocatori e personaggi non giocanti
	area.monitorable = false
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(x1 - x0, 5.0, 16.0)
	cs.shape = b
	cs.position = Vector3((x0 + x1) * 0.5, 1.5, 44.7 + 8.0)
	area.add_child(cs)
	ctx.gruppo("esterno", "Aree").add_child(area)
	area.body_entered.connect(ctx.edificio._segnala_strada)
	ctx.punto("fuori", Vector3(50.0, 0.0, 49.5))


static func _cortile(ctx: C) -> void:
	var f := ctx.fusore("pt")
	var buco := Via1.POZZO_TOMBINO
	# disegnato, il cortile si ferma sotto la cornice del tombino (vedi Via1.CORNICE_BOTOLA)
	for r: Rect2 in R.sottrai([CORTILE], Via1.cornice_botola(buco.get_center())):
		f.scatola(Vector3(r.position.x, -0.3, r.position.y), Vector3(r.end.x, 0, r.end.y), {"su": T.mat("cemento"), "lati": T.mat("cemento")})
	for r: Rect2 in R.sottrai([CORTILE], buco):
		ctx.solido_da("pt", "esterno", Vector3(r.position.x, -0.3, r.position.y), Vector3(r.end.x, 0, r.end.y))
		ctx.occlusore("pt", Vector3(r.position.x, -0.3, r.position.y), Vector3(r.end.x, 0, r.end.y))
	# campo da calcetto: fondo verde, righe H6, porte H1 con il filo dei pali sulle linee di fondo (x = 19 e 35)
	f.quad(Vector3(19, 0.002, 16.5), Vector3(35, 0.002, 16.5), Vector3(35, 0.002, 26.5), Vector3(19, 0.002, 26.5), Vector3.UP, T.mat("campo_verde"))
	ctx.fondi("pt", "H6-cortile-campo", "H6_Righe", Transform3D(Basis.IDENTITY, Vector3(27, 0.003, 21.5)))
	# porte, tettoia, fontanella e sbarra: alte come le vere per la scala delle altezze (C.K; le porte, la fontanella e
	# la sbarra uniformi, la tettoia con la panca solo in altezza)
	var k := Vector3.ONE * C.K
	ctx.fondi("pt", "H1-cortile", "H1_Porta", Transform3D(_base(Vector3(1, 0, 0)).scaled(k), Vector3(18.55, 0, 21.5)))
	ctx.fondi("pt", "H1-cortile", "H1_Porta", Transform3D(_base(Vector3(-1, 0, 0)).scaled(k), Vector3(35.45, 0, 21.5)))
	for gx in [18.1, 35.9]:
		ctx.solido("pt", "esterno", Vector3(gx, 1.0 * C.K, 21.5), Vector3(0.9 * C.K, 2.0 * C.K, 3.2 * C.K), Basis.IDENTITY, C.STRATI_RADI)
	# tettoia con la panca (sul fondo, verso il muro sud), fontanella, sbarra per le trazioni
	ctx.fondi("pt", "H1-cortile", "H1_Tettoia", Transform3D(_base(Vector3(0, 0, -1)).scaled(Vector3(1, C.K, 1)), Vector3(17.0, 0, 30.8)))
	ctx.solido("pt", "esterno", Vector3(17.0, 0.25 * C.K, 32.6), Vector3(4.4, 0.5 * C.K, 0.5))
	ctx.fondi("pt", "H1-cortile", "H1_Fontanella", Transform3D(Basis.IDENTITY.scaled(k), Vector3(34.0, 0, 33.4)))
	ctx.solido("pt", "esterno", Vector3(34.0, 0.5 * C.K, 33.4), Vector3(0.6 * C.K, 1.0 * C.K, 0.6 * C.K))
	ctx.fondi("pt", "H6-cortile-campo", "H6_Sbarra", Transform3D(Basis.IDENTITY.scaled(k), Vector3(36.8, 0, 32.6)))
	for px in [35.8, 37.8, 38.8]:
		ctx.solido("pt", "esterno", Vector3(36.8 + (px - 36.8) * C.K, 1.1 * C.K, 32.6), Vector3(0.12, 2.2 * C.K, 0.12), Basis.IDENTITY, C.STRATI_RADI)


static func _tetto_basso(ctx: C) -> void:
	var y := ctx.quota("p1")
	# parapetto verso il cortile, sul muro a x = 13, con i pali della rete
	var z0 := 12.2
	var z1 := 33.85
	var n := 6
	var passo := (z1 - z0) / n
	var b := Basis(Vector3(0, 0, 1) * (passo / 4.0), Vector3.UP * C.K, Vector3(-1, 0, 0))     # alto come un parapetto vero (C.K)
	for k in n:
		ctx.fondi("p1", "A24-muro-cinta", "A24_Parapetto", Transform3D(b, Vector3(13.0, y, z0 + passo * (k + 0.5))))
	ctx.solido_da("p1", "esterno", Vector3(12.875, y, z0), Vector3(13.125, y + 1.1 * C.K, z1))
	var zp := 13.0
	while zp < 34.0:
		ctx.fondi("p1", "A24-muro-cinta", "A24_PaloRete", Transform3D(Basis.IDENTITY, Vector3(13.0, y + 1.1 * C.K, zp)))
		zp += 2.0
	# lucernari della mensa (piccoli, girati: la luce lunga 3 m sta lungo y) e della baia (grande)
	var giro := _base(Vector3(1, 0, 0))
	for r: Rect2 in LUCERNARI_MENSA:
		var c := r.get_center()
		ctx.fondi("p1", "A17-lucernario", "A17_LucernarioPiccolo", Transform3D(giro, Vector3(c.x, y, c.y)))
		ctx.solido("p1", "esterno", Vector3(c.x, y + 0.18, c.y), Vector3(2.3, 0.36, 3.3), Basis.IDENTITY, C.STRATI_RADI)
	var cb := LUCERNARIO_BAIA.get_center()
	ctx.fondi("p1", "A17-lucernario", "A17_LucernarioGrande", Transform3D(giro, Vector3(cb.x, y, cb.y)))
	ctx.solido("p1", "esterno", Vector3(cb.x, y + 0.18, cb.y), Vector3(3.3, 0.36, 4.3), Basis.IDENTITY, C.STRATI_RADI)
	# camino della cappa e macchina del trattamento aria
	ctx.fondi("p1", "H2-uta-camino", "H2_Camino", Transform3D(Basis.IDENTITY, Vector3(6.7, y, 25.6)))
	ctx.solido("p1", "esterno", Vector3(6.7, y + 1.15, 25.6), Vector3(0.8, 2.3, 0.6))
	ctx.fondi("p1", "H2-uta-camino", "H2_UTA", Transform3D(Basis.IDENTITY, Vector3(3.2, y, 29.8)))
	ctx.solido("p1", "esterno", Vector3(3.27, y + 1.04, 29.8), Vector3(3.2, 2.08, 1.66))
	# scale alla marinara verso i tetti alti: contro l'Ala A (muro a y = 12,2) e contro l'Ala D (muro a x = 12,8)
	ctx.fondi("p1", "A16-scala-marinara", "A16_ScalaMarinara", Transform3D(Basis.IDENTITY, Vector3(9.1, y, 12.2)))
	ctx.fondi("p1", "A16-scala-marinara", "A16_ScalaMarinara", Transform3D(_base(Vector3(-1, 0, 0)), Vector3(12.8, y, 38.7)))
	ctx.scale_pioli.append({"id": "marinara_ala_a", "basso": Vector3(9.1, y, 12.55), "alto": Vector3(9.1, 7.0, 12.55), "normale": Vector3(0, 0, 1)})
	ctx.scale_pioli.append({"id": "marinara_ala_d", "basso": Vector3(12.45, y, 38.7), "alto": Vector3(12.45, 7.0, 38.7), "normale": Vector3(-1, 0, 0)})


static func _tetti(ctx: C) -> void:
	var y := ctx.quota("t")
	var f := ctx.fusore("t")
	# lucernario sulla sala comune: nove campate A17 piccole
	for k in 9:
		var cx := 14.4 + CAMPATA * (k + 0.5)
		ctx.fondi("t", "A17-lucernario", "A17_LucernarioPiccolo", Transform3D(Basis.IDENTITY.scaled(Vector3(LUCE_CAMPATA / 3.0, 1, 1)), Vector3(cx, y, 6.0)))
	ctx.solido("t", "esterno", Vector3(27.0, y + 0.18, 6.0), Vector3(25.2, 0.36, 2.3), Basis.IDENTITY, C.STRATI_RADI)
	# coperture dei torrini
	for r: Rect2 in ctx.torrini():
		var g := r.grow(0.15)
		f.scatola(Vector3(g.position.x, y + 2.7, g.position.y), Vector3(g.end.x, y + 2.9, g.end.y), {"su": T.mat("asfalto"), "giu": T.mat("intonaco"), "lati": T.mat("cemento")})
		ctx.solido_da("t", "solaio", Vector3(g.position.x, y + 2.7, g.position.y), Vector3(g.end.x, y + 2.9, g.end.y))
	# impianti
	var robe := [
		["H2-uta-camino", "H2_UTA", Vector3(8.5, y, 2.5), Vector3(3.2, 2.1, 1.7)],
		["H2-uta-camino", "H2_UTA", Vector3(45.5, y, 2.5), Vector3(3.2, 2.1, 1.7)],
		["H2-uta-camino", "H2_UTA", Vector3(35.5, y, 40.0), Vector3(3.2, 2.1, 1.7)],
		["H3-impianti-tetto", "H3_Antenna", Vector3(30.0, y, 9.8), Vector3(0.8, 4.8, 0.8)],
		["H3-impianti-tetto", "H3_Serbatoio", Vector3(46.5, y, 15.5), Vector3(2.2, 2.5, 2.2)],
		["H3-impianti-tetto", "H3_Serbatoio", Vector3(49.5, y, 15.5), Vector3(2.2, 2.5, 2.2)],
		["H3-impianti-tetto", "H3_Parabola", Vector3(19.5, y, 40.0), Vector3(1.1, 1.6, 1.1)],
		["H3-impianti-tetto", "H3_Parabola", Vector3(21.5, y, 40.0), Vector3(1.1, 1.6, 1.1)],
	]
	for i in 4:
		for fy in [21.2, 25.7]:
			robe.append(["H3-impianti-tetto", "H3_Fotovoltaico", Vector3(45.4 + 2.3 * i, y, fy), Vector3(2.0, 1.2, 3.3)])
	for r in robe:
		ctx.fondi("t", r[0], r[1], Transform3D(Basis.IDENTITY, r[2]))
		var m: Vector3 = r[3]
		ctx.solido("t", "esterno", r[2] + Vector3(0, m.y * 0.5, 0), m)
	# altane negli angoli (porta verso il tetto) e faro sul bordo dell'Ala D che guarda il cortile
	ctx.fondi("t", "H4-altana-faro", "H4_Altana", Transform3D(_base(Vector3(-1, 0, 0)), Vector3(1.8, y, 1.8)))
	ctx.fondi("t", "H4-altana-faro", "H4_Altana", Transform3D(_base(Vector3(1, 0, 0)), Vector3(52.2, y, 42.2)))
	for c in [Vector3(1.8, y, 1.8), Vector3(52.2, y, 42.2)]:
		ctx.solido("t", "esterno", c + Vector3(0, 1.8, 0), Vector3(2.8, 3.6, 2.8))
	ctx.fondi("t", "H4-altana-faro", "H4_Piedistallo", Transform3D(_base(Vector3(0, 0, -1)), Vector3(27.0, y, 34.6)))
	ctx.solido("t", "esterno", Vector3(27.0, y + 0.8, 34.6), Vector3(0.6, 1.6, 0.6))
	ctx.punto("altana_nordovest", Vector3(1.8, y, 1.8))
	ctx.punto("altana_sudest", Vector3(52.2, y, 42.2))
	# rete anti-lancio sopra il cortile, a +7,00: pannelli da 2 × 2 m
	for i in 14:
		for j in 11:
			ctx.fondi("t", "A24-muro-cinta", "A24_Rete", Transform3D(Basis.IDENTITY, Vector3(14.0 + 2.0 * i, y, 13.0 + 2.0 * j)))
	ctx.solido_da("t", "esterno", Vector3(13.0, y - 0.03, 12.0), Vector3(41.0, y + 0.03, 34.0), C.STRATI_RADI)
