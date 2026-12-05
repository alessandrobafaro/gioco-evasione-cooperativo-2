extends RefCounted
## Quello che serve alla via di fuga 1, «Il cunicolo» (strumenti/gen4.js): lo scivolo della biancheria, la botola
## in fondo al corridoio di servizio del sotterraneo, il cunicolo impianti sotto l'Ala D con il ramo cieco del
## tombino del cortile, il pozzo con la scala a pioli che sale nella portineria.
##
## Quote (vedi il rapporto): il cunicolo corre SOTTO il pavimento del sotterraneo, perché passa sotto il muro di
## contenimento a x = 13 senza aprirlo e dalla botola «si scende». Pavimento del cunicolo a −5,80, soffitto a
## −4,00 (luce 1,20 × 1,80 come A20), soletta fino a −3,80, subito sotto il pavimento del sotterraneo (−3,80…−3,50).
## Dalla botola del sotterraneo si scende di 2,30 m, alla portineria e al tombino si sale di 5,80 m: in tutti e tre
## i pozzi c'è una scala a pioli (pioli arancioni come in A20, ogni 30 cm).

const C = preload("res://src/edificio/costruttore.gd")
const T = preload("res://src/edificio/tavolozza.gd")
const R = preload("res://src/edificio/rettangoli.gd")

const FONDO := -5.8               # pavimento del cunicolo
const CIELO := -4.0               # soffitto del cunicolo
const SOLETTA := -3.8             # sopra la soletta del cunicolo comincia il solaio del sotterraneo
const SP := 0.2                   # pareti e solette del cunicolo
const DRITTO := Rect2(11.35, 34.4, 37.75, 1.2)          # cunicolo principale (luce), da ovest a est
const RAMO := Rect2(26.4, 30.3, 1.2, 4.1)               # ramo verso il tombino
const POZZO_OVEST := Rect2(11.35, 34.6, 0.8, 0.8)       # sotto la botola del sotterraneo (centro 11,75; 35,0)
const POZZO_EST := Rect2(48.3, 34.6, 0.8, 0.8)          # sotto la botola della portineria (centro 48,7; 35,0)
const POZZO_TOMBINO := Rect2(26.65, 30.3, 0.7, 0.7)     # sotto il tombino del cortile (centro 27,0; 30,65)

# scivolo della biancheria: asse del condotto, piano della bocca (verso ovest), stanzino che lo chiude
const ASSE := Vector2(10.05, 11.3)
const BOCCA_X := 9.35
const FORO_SCIVOLO := Rect2(9.6, 10.85, 0.9, 0.9)

# vasca delle pompe di sollevamento nel locale pompe (G8_Pozzetto, messo dal modulo arredi in 11,825; 42,9, girato
# a nord): 1,50 × 0,80, profonda 0,90. Qui il foro nel solaio e il fondo di collisione.
const POZZETTO_POMPE := Rect2(11.075, 42.5, 1.5, 0.8)
const FONDO_POMPE := 0.9

# Le botole e il tombino (A18, A28) hanno un telaio largo 1,08-1,10 m con il collare che fodera il pozzo e la battuta
# del coperchio alla quota del pavimento: il solaio disegnato si ferma sotto la cornice (CORNICE_BOTOLA di lato), se no
# il pavimento starebbe sullo stesso piano della battuta e i fianchi del foro su quello del collare (z-fighting). La
# collisione resta quella del foro del pozzo.
const CORNICE_BOTOLA := 1.07
# la bocca dello scivolo (A21) ha il condotto che fodera il vano del tramezzo, largo come il vano (pareti da ±0,40 a
# ±0,425 del modello, cornice da ±0,405 a ±0,445): il vano disegnato è più largo di VANO_BOCCA per lato, così le sue
# mazzette stanno dentro lo spessore del condotto e della cornice; la bocca sta RISVOLTO_BOCCA fuori dal muro
const VANO_BOCCA := 0.012
const RISVOLTO_BOCCA := 0.005


static func prepara(ctx: C) -> void:
	ctx.fori["s"].append(POZZETTO_POMPE)
	ctx.fori["pt"].append(FORO_SCIVOLO)
	ctx.fori["p1"].append(FORO_SCIVOLO)
	ctx.fori["s"].append(POZZO_OVEST)
	ctx.fori["pt"].append(POZZO_EST)
	ctx.fori_visti["s"].append(cornice_botola(POZZO_OVEST.get_center()))
	ctx.fori_visti["pt"].append(cornice_botola(POZZO_EST.get_center()))
	# la vasca G8_Pozzetto fodera il suo foro (pareti da 12 cm, cornice larga 1,92 × 1,24 m sopra il pavimento): il
	# solaio disegnato si ferma contro la faccia esterna delle pareti
	ctx.fori_visti["s"].append(POZZETTO_POMPE.grow(0.12))


## Il quadrato sotto la cornice di una botola o del tombino (centro in pianta): lì il pavimento non si disegna.
static func cornice_botola(centro: Vector2) -> Rect2:
	return Rect2(centro - Vector2.ONE * CORNICE_BOTOLA * 0.5, Vector2.ONE * CORNICE_BOTOLA)


static func costruisci(ctx: C) -> void:
	var v := POZZETTO_POMPE
	ctx.solido_da("s", "speciale", Vector3(v.position.x, -3.5 - FONDO_POMPE - 0.1, v.position.y), Vector3(v.end.x, -3.5 - FONDO_POMPE, v.end.y))
	ctx.punto("pozzetto_pompe", Vector3(v.get_center().x, -3.5, v.get_center().y))
	_scivolo(ctx)
	_cunicolo(ctx)
	_botole(ctx)
	ctx.punto("botola_cunicolo", Vector3(11.75, -3.5, 35.0))
	ctx.punto("cunicolo_ovest", Vector3(11.75, FONDO, 35.0))
	ctx.punto("cunicolo_bivio", Vector3(27.0, FONDO, 35.0))
	ctx.punto("cunicolo_tombino", Vector3(27.0, FONDO, 30.65))
	ctx.punto("cunicolo_est", Vector3(48.7, FONDO, 35.0))
	ctx.punto("botola_portineria", Vector3(48.7, 0.0, 35.0))
	ctx.punto("tombino_cortile", Vector3(27.0, 0.0, 30.65))
	ctx.punto("portineria", Vector3(47.7, 0.0, 36.4))
	ctx.punto("porta_generatore", Vector3(8.4, -3.5, 35.2))
	ctx.punto("porta_atrio", Vector3(48.65, 0.0, 38.6))
	ctx.punto("portone", Vector3(50.0, 0.0, 44.0))
	ctx.punto("strada", Vector3(50.0, 0.0, 47.0))


# ------------------------------------------------------------------ scivolo

static func _scivolo(ctx: C) -> void:
	for piano in ["pt", "p1"]:
		var y0 := ctx.quota(piano)
		# stanzino del condotto: tramezzo con la bocca (x 9,35…9,45) e tramezzo a nord (y 10,75…10,85); il vano
		# della bocca (y 10,9…11,7) disegnato è più largo di VANO_BOCCA per lato (il quarto elemento: di quanto
		# si sposta ciascun lato del pezzo disegnato rispetto alla collisione)
		var rb := VANO_BOCCA
		var pezzi := [
			[Rect2(BOCCA_X, 10.75, 0.1, 0.15), y0, y0 + C.H_MURO, Vector2(0, -rb)],
			[Rect2(BOCCA_X, 11.7, 0.1, 0.2), y0, y0 + C.H_MURO, Vector2(rb, 0)],
			[Rect2(BOCCA_X, 10.9, 0.1, 0.8), y0, y0 + 0.7, Vector2(-rb, rb)],
			[Rect2(BOCCA_X, 10.9, 0.1, 0.8), y0 + 1.5, y0 + C.H_MURO, Vector2(-rb, rb)],
			[Rect2(BOCCA_X + 0.1, 10.75, 10.5 - BOCCA_X - 0.1, 0.1), y0, y0 + C.H_MURO, Vector2.ZERO],
		]
		for p in pezzi:
			var r: Rect2 = p[0]
			var d: Vector2 = p[3]
			ctx.blocco_muro(piano, r.position.x, r.position.y + d.x, r.end.x, r.end.y + d.y, p[1], p[2], y0)
			ctx.solido_da(piano, "speciale", Vector3(r.position.x, p[1], r.position.y), Vector3(r.end.x, p[2], r.end.y))
		# la bocca con lo sportello a ribalta: è una Porta (tipo "sportello")
		var porta := Porta.new()
		porta.name = "Scivolo_" + piano
		porta.id = piano + ":scivolo"
		porta.piano = piano
		porta.tipo = "sportello"
		porta.larghezza = 0.8
		porta.centro = Vector2(BOCCA_X, ASSE.y)
		porta.durata = 0.5
		porta.modello = "A21-scivolo-biancheria"
		porta.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3(BOCCA_X, y0, ASSE.y))
		var bocca := ctx.modello("A21-scivolo-biancheria", "A21_Bocca")
		if bocca:
			bocca.name = "Modello"
			bocca.position = Vector3(0, 0, RISVOLTO_BOCCA)        # fuori dal muro (il +Z della porta guarda a ovest)
			porta.add_child(bocca)
			var sp := bocca.find_child("A21_Sportello", true, false) as Node3D
			if sp:
				porta.aggiungi_parte(sp, "rotation:x", 0.0, deg_to_rad(85.0))
		_battente(ctx, porta, Vector3(0, 1.1, 0.0), Vector3(0.8, 0.8, 0.1), true)
		ctx.punto("scivolo_bocca_" + piano, Vector3(BOCCA_X - 0.25, y0 + 1.1, ASSE.y))
		ctx.punto("scivolo_dentro_" + piano, Vector3(ASSE.x, y0 + 0.25, ASSE.y))
	# arrivo in fondo, sotto il soffitto del sotterraneo, con il becco verso il carrello (ovest)
	var b := Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0))
	ctx.fondi("s", "A21-scivolo-biancheria", "A21_Arrivo", Transform3D(b, Vector3(ASSE.x, -0.5, ASSE.y)))
	# condotto di collisione: quattro pareti di lamiera, la parete ovest aperta dove ci sono le bocche
	var hi := 5.2
	var lo := -1.6
	var x0 := ASSE.x - 0.425
	var x1 := ASSE.x + 0.425
	var z0 := ASSE.y - 0.425
	var z1 := ASSE.y + 0.425
	ctx.solido_da("s", "speciale", Vector3(x1 - 0.025, lo, z0), Vector3(x1, hi, z1))
	ctx.solido_da("s", "speciale", Vector3(x0, lo, z0), Vector3(x1, hi, z0 + 0.025))
	ctx.solido_da("s", "speciale", Vector3(x0, lo, z1 - 0.025), Vector3(x1, hi, z1))
	for tratto in [[-0.95, 0.7], [1.5, 4.2], [5.0, hi]]:
		ctx.solido_da("s", "speciale", Vector3(x0, tratto[0], z0), Vector3(x0 + 0.025, tratto[1], z1))
	# il becco: devia verso il carrello quello che si butta nello scivolo. È sullo strato degli oggetti (16):
	# lenzuola, leve e fermaporta ci scivolano sopra, un personaggio (alto 1,75 m) cade dritto sotto il condotto.
	var becco := StaticBody3D.new()
	becco.name = "Becco_scivolo"
	becco.collision_layer = 16
	becco.collision_mask = 0
	becco.set_meta("categoria", "speciale")
	ctx.gruppo("s", "Collisioni").add_child(becco)
	var da := Vector3(x1, -1.0, ASSE.y)
	var a := Vector3(ASSE.x - 0.85, -1.75, ASSE.y)
	var d := a - da
	var avanti := d.normalized()
	var lato := avanti.cross(Vector3.UP).normalized()
	var su := lato.cross(avanti).normalized()
	if su.y < 0:
		su = -su
		lato = -lato
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.8, 0.05, d.length())
	cs.shape = bs
	cs.transform = Transform3D(Basis(lato, su, -avanti), (da + a) * 0.5 - su * 0.025)
	becco.add_child(cs)
	ctx.forme += 1
	ctx.punto("scivolo_arrivo", Vector3(ASSE.x, -3.5, ASSE.y))
	ctx.punto("carrello_scivolo", Vector3(8.85, -3.5, 11.15))


# ------------------------------------------------------------------ cunicolo

static func _cunicolo(ctx: C) -> void:
	var f := ctx.fusore("cunicolo")
	var pav := {"su": T.mat("cemento_scuro"), "lati": T.mat("cemento")}
	var muro := T.mat("cemento")
	# collisioni e pezzi generati: pavimento, soletta (bucata sui pozzi), pareti
	var fondo := [DRITTO.grow(SP), RAMO.grow_individual(SP, SP, SP, 0)]
	for r: Rect2 in fondo:
		ctx.solido_da("s", "speciale", Vector3(r.position.x, FONDO - SP, r.position.y), Vector3(r.end.x, FONDO, r.end.y))
	var cielo := R.sottrai_tutti([DRITTO.grow(SP), Rect2(RAMO.position.x - SP, RAMO.position.y - SP, RAMO.size.x + 2 * SP, RAMO.size.y + SP - SP)], [POZZO_OVEST, POZZO_EST, POZZO_TOMBINO])
	for r: Rect2 in cielo:
		ctx.solido_da("s", "speciale", Vector3(r.position.x, CIELO, r.position.y), Vector3(r.end.x, SOLETTA, r.end.y))
	var pareti := [
		Rect2(DRITTO.position.x - SP, DRITTO.end.y, DRITTO.size.x + 2 * SP, SP),                 # sud
		Rect2(DRITTO.position.x - SP, DRITTO.position.y - SP, RAMO.position.x - DRITTO.position.x + SP, SP),   # nord, ovest del ramo
		Rect2(RAMO.end.x, DRITTO.position.y - SP, DRITTO.end.x - RAMO.end.x + SP, SP),          # nord, est del ramo
		Rect2(DRITTO.position.x - SP, DRITTO.position.y, SP, DRITTO.size.y),                   # testa ovest
		Rect2(DRITTO.end.x, DRITTO.position.y, SP, DRITTO.size.y),                             # testa est
		Rect2(RAMO.position.x - SP, RAMO.position.y - SP, SP, RAMO.size.y + SP),               # ramo, ovest
		Rect2(RAMO.end.x, RAMO.position.y - SP, SP, RAMO.size.y + SP),                         # ramo, est
		Rect2(RAMO.position.x, RAMO.position.y - SP, RAMO.size.x, SP),                         # ramo, fondo nord
	]
	for r: Rect2 in pareti:
		ctx.solido_da("s", "speciale", Vector3(r.position.x, FONDO, r.position.y), Vector3(r.end.x, CIELO, r.end.y))
	# i tubi lungo la parete nord del dritto (A20: impianti sulla parete di sinistra) e la passerella dei cavi
	for tr in [[POZZO_OVEST.end.x, RAMO.position.x], [RAMO.end.x, POZZO_EST.position.x]]:
		ctx.solido_da("s", "speciale", Vector3(tr[0], FONDO + 0.12, DRITTO.position.y), Vector3(tr[1], FONDO + 1.18, DRITTO.position.y + 0.32))
		ctx.solido_da("s", "speciale", Vector3(tr[0], FONDO + 1.42, DRITTO.position.y), Vector3(tr[1], FONDO + 1.6, DRITTO.position.y + 0.36))
	ctx.solido_da("s", "speciale", Vector3(RAMO.end.x - 0.32, FONDO + 0.12, POZZO_TOMBINO.end.y), Vector3(RAMO.end.x, FONDO + 1.18, DRITTO.position.y))
	# moduli A20 sui tratti dritti
	_moduli(ctx, Vector3(1, 0, 0), POZZO_OVEST.end.x, RAMO.position.x, DRITTO.get_center().y)
	_moduli(ctx, Vector3(1, 0, 0), RAMO.end.x, POZZO_EST.position.x, DRITTO.get_center().y)
	_moduli(ctx, Vector3(0, 0, 1), POZZO_TOMBINO.end.y, DRITTO.position.y, RAMO.get_center().x)
	# camere generate: testa ovest (sotto la botola), incrocio, testa est (sotto la portineria), fondo del ramo
	var camere := [
		Rect2(DRITTO.position.x, DRITTO.position.y, POZZO_OVEST.size.x, DRITTO.size.y),
		Rect2(RAMO.position.x, DRITTO.position.y, RAMO.size.x, DRITTO.size.y),
		Rect2(POZZO_EST.position.x, DRITTO.position.y, POZZO_EST.size.x, DRITTO.size.y),
		Rect2(RAMO.position.x, RAMO.position.y, RAMO.size.x, POZZO_TOMBINO.size.y),
	]
	for r: Rect2 in camere:
		f.scatola(Vector3(r.position.x, FONDO - SP, r.position.y), Vector3(r.end.x, FONDO - 0.003, r.end.y), pav)
		for p: Rect2 in R.sottrai_tutti([r], [POZZO_OVEST, POZZO_EST, POZZO_TOMBINO]):
			f.scatola(Vector3(p.position.x, CIELO + 0.003, p.position.y), Vector3(p.end.x, SOLETTA, p.end.y), {"giu": muro})
	# pareti delle camere (solo le facce verso dentro)
	var facce := [
		[Rect2(DRITTO.position.x - SP, DRITTO.position.y, SP, DRITTO.size.y), "+x"],
		[Rect2(DRITTO.end.x, DRITTO.position.y, SP, DRITTO.size.y), "-x"],
		[Rect2(DRITTO.position.x, DRITTO.end.y, POZZO_OVEST.size.x, SP), "-z"],
		[Rect2(DRITTO.position.x, DRITTO.position.y - SP, POZZO_OVEST.size.x, SP), "+z"],
		[Rect2(POZZO_EST.position.x, DRITTO.end.y, POZZO_EST.size.x, SP), "-z"],
		[Rect2(POZZO_EST.position.x, DRITTO.position.y - SP, POZZO_EST.size.x, SP), "+z"],
		[Rect2(RAMO.position.x, DRITTO.end.y, RAMO.size.x, SP), "-z"],
		[Rect2(RAMO.position.x, RAMO.position.y - SP, RAMO.size.x, SP), "+z"],
		[Rect2(RAMO.position.x - SP, RAMO.position.y, SP, POZZO_TOMBINO.size.y), "+x"],
		[Rect2(RAMO.end.x, RAMO.position.y, SP, POZZO_TOMBINO.size.y), "-x"],
	]
	for fa in facce:
		var r: Rect2 = fa[0]
		var d := {"+x": Vector2(-0.003, 0), "-x": Vector2(0.003, 0), "+z": Vector2(0, -0.003), "-z": Vector2(0, 0.003)}[fa[1]] as Vector2
		f.scatola(Vector3(r.position.x + d.x, FONDO, r.position.y + d.y), Vector3(r.end.x + d.x, CIELO, r.end.y + d.y), {fa[1]: muro})
	# pozzi verso la portineria e verso il cortile: pareti dalla soletta fino sotto il solaio di sopra. Nel pozzo del
	# tombino le pareti disegnate si fermano sotto il collare di A18_Tombino (fodera il pozzo fino a −0,50, sullo stesso
	# piano); in quello della portineria il collare di A18_Botola sta 6 cm più fuori, e le pareti hanno la testa
	# (sopra c'è il solaio disegnato solo fuori dalla cornice: vedi CORNICE_BOTOLA)
	for pz in [POZZO_EST, POZZO_TOMBINO]:
		var r: Rect2 = pz
		var anello := R.sottrai([r.grow(0.15)], r)
		for p: Rect2 in anello:
			ctx.solido_da("s", "speciale", Vector3(p.position.x, SOLETTA, p.position.y), Vector3(p.end.x, -0.3, p.end.y))
		var tombino: bool = pz == POZZO_TOMBINO
		var cima := -0.5 if tombino else -0.3
		var testa: Material = null if tombino else muro
		f.scatola(Vector3(r.position.x - 0.15, SOLETTA, r.position.y - 0.15), Vector3(r.end.x + 0.15, cima, r.position.y), {"+z": muro, "su": testa})
		f.scatola(Vector3(r.position.x - 0.15, SOLETTA, r.end.y), Vector3(r.end.x + 0.15, cima, r.end.y + 0.15), {"-z": muro, "su": testa})
		f.scatola(Vector3(r.position.x - 0.15, SOLETTA, r.position.y), Vector3(r.position.x, cima, r.end.y), {"+x": muro, "su": testa})
		f.scatola(Vector3(r.end.x, SOLETTA, r.position.y), Vector3(r.end.x + 0.15, cima, r.end.y), {"-x": muro, "su": testa})
	# scale a pioli nei tre pozzi
	_pioli(ctx, "botola_cunicolo", Vector3(POZZO_OVEST.position.x, 0, 35.0), Vector3(1, 0, 0), FONDO, -3.5)
	_pioli(ctx, "botola_portineria", Vector3(POZZO_EST.end.x, 0, 35.0), Vector3(-1, 0, 0), FONDO, 0.0)
	_pioli(ctx, "tombino_cortile", Vector3(27.0, 0, POZZO_TOMBINO.position.y), Vector3(0, 0, 1), FONDO, 0.0)
	# luci del cunicolo (si spengono al buio, come le plafoniere dei moduli)
	var luci := ctx.gruppo("s", "Luci")
	var posti: Array = [Vector2(11.9, 35.1), Vector2(48.6, 35.1), Vector2(27.0, 31.4)]
	var x := 15.0
	while x < DRITTO.end.x - 2.0:
		posti.append(Vector2(x, 35.2))
		x += 6.0
	for q: Vector2 in posti:
		var l := OmniLight3D.new()
		l.name = "Luce_cunicolo_%d_%d" % [roundi(q.x), roundi(q.y)]
		l.position = Vector3(q.x, CIELO - 0.35, q.y)
		l.light_color = Color("#FFE7A0")
		l.light_energy = 1.0
		l.omni_range = 5.0
		l.shadow_enabled = false
		luci.add_child(l)
		ctx.luci_stanze.append(l)


## Moduli A20_Dritto da `da` a `a` lungo `dir` (asse x o z), alla coordinata trasversale `t`.
static func _moduli(ctx: C, dir: Vector3, da: float, a: float, t: float) -> void:
	var n := maxi(1, roundi((a - da) / 2.0))
	var passo := (a - da) / n
	var xl := dir                          # X del modulo lungo il cunicolo
	var zl := xl.cross(Vector3.UP)         # base destrorsa: i tubi (lato -Z del modulo) a nord o a ovest
	var base := Basis(xl * (passo / 2.0), Vector3.UP, zl)
	var dispari := Basis(xl * (passo / 2.0), Vector3.UP * 1.003, zl * 1.006)
	for k in n:
		var s := da + passo * (k + 0.5)
		var p := Vector3(s, FONDO, t) if dir.x != 0 else Vector3(t, FONDO, s)
		if k % 2 == 1:
			p.y -= 0.004
		ctx.fondi("cunicolo", "A20-cunicolo", "A20_Dritto", Transform3D(dispari if k % 2 == 1 else base, p), [], ctx.luminoso("A20-cunicolo", "A20_Dritto", "M_luce_gialla"))


## Scala a pioli su una parete: `muro` è un punto sulla faccia della parete, `normale` va dalla parete verso chi sale.
static func _pioli(ctx: C, id: String, muro: Vector3, normale: Vector3, da: float, a: float) -> void:
	var f := ctx.fusore("cunicolo")
	var lato := normale.cross(Vector3.UP).normalized()
	var y := da + 0.3
	while y < a - 0.05:
		var c := muro + normale * 0.09 + Vector3(0, y, 0)
		var mezze := (lato * 0.22 + normale * 0.02).abs() + Vector3(0, 0.017, 0)
		f.scatola(c - mezze, c + mezze, T.mat("arancio"))
		for s: float in [-1.0, 1.0]:
			var g := muro + normale * 0.05 + lato * 0.2 * s + Vector3(0, y, 0)
			var m2 := (lato * 0.015 + normale * 0.05).abs() + Vector3(0, 0.015, 0)
			f.scatola(g - m2, g + m2, T.mat("arancio"))
		y += 0.3
	var basso := muro + normale * 0.35 + Vector3(0, da, 0)
	var alto := muro + normale * 0.35 + Vector3(0, a, 0)
	ctx.scale_pioli.append({"id": id, "basso": basso, "alto": alto, "normale": normale})


# ------------------------------------------------------------------ botole

static func _botole(ctx: C) -> void:
	# la botola del corridoio è A28 (chiusino di ghisa con la scritta, si legge da nord, dal corridoio)
	_botola(ctx, "s:botola", "s", Vector2(11.75, 35.0), "A28_Botola", Vector3(0, 0, -1), "A28-botola-cunicolo")
	_botola(ctx, "pt:botola", "pt", Vector2(48.7, 35.0), "A18_Botola", Vector3(0, 0, 1))
	_botola(ctx, "pt:tombino", "pt", Vector2(27.0, 30.65), "A18_Tombino", Vector3(0, 0, 1))


## Botola o tombino come Porta (tipo "botola"). `zl`: dove guarda il +Z del modello (il cardine del coperchio
## della botola sta a -Z).
static func _botola(ctx: C, id: String, piano: String, centro: Vector2, nodo: String, zl: Vector3, file: String = "A18-botola-tombino") -> void:
	var y := ctx.quota(piano)
	var p := Porta.new()
	p.name = "Botola_" + id.replace(":", "_")
	p.id = id
	p.piano = piano
	p.tipo = "botola"
	p.centro = centro
	p.larghezza = 0.8
	p.sicura = false
	p.durata = 1.0
	p.modello = file
	var xl := Vector3(zl.z, 0, -zl.x)
	p.transform = Transform3D(Basis(xl, Vector3.UP, zl), Vector3(centro.x, y, centro.y))
	var m := ctx.modello(file, nodo)
	if m:
		m.name = "Modello"
		p.add_child(m)
		var coperchio := m.find_child("*BotolaCoperchio", true, false) as Node3D
		if coperchio:
			p.aggiungi_parte(coperchio, "rotation:x", 0.0, deg_to_rad(-105.0))
		var grata := m.find_child("A18_Grata", true, false) as Node3D
		if grata:
			p.aggiungi_parte(grata, "position:y", 0.0, 0.06, 0.0, 0.3)
			p.aggiungi_parte(grata, "position:x", 0.0, 0.75, 0.3, 1.0)
	_battente(ctx, p, Vector3(0, -0.04, 0), Vector3(0.8, 0.08, 0.8), true)
	p.add_to_group("porte")
	ctx.gruppo(piano, "Porte").add_child(p)
	ctx.porte[p.id] = p


## Collisione a porta chiusa e presa per le interazioni, nel riferimento della porta.
static func _battente(ctx: C, p: Porta, centro: Vector3, misure: Vector3, pieno: bool) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "Battente"
	corpo.collision_layer = C.STRATI_PIENI if pieno else C.STRATI_RADI
	corpo.collision_mask = 0
	corpo.set_meta("categoria", p.tipo)       # "botola" o "sportello": non sono nelle piante
	corpo.set_meta("piano", p.piano)
	corpo.set_meta("porta", p)
	p.add_child(corpo)
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = misure
	forma.shape = box
	forma.position = centro
	corpo.add_child(forma)
	p.aggiungi_forma(forma)
	ctx.forme += 1
	var presa := Area3D.new()
	presa.name = "Presa"
	presa.collision_layer = 8
	presa.collision_mask = 0
	presa.monitoring = false
	presa.set_meta("porta", p)
	var fp := CollisionShape3D.new()
	var bp := BoxShape3D.new()
	bp.size = misure + Vector3(0.3, 0.3, 0.3)
	fp.shape = bp
	fp.position = centro
	presa.add_child(fp)
	p.add_child(presa)
	if p.get_parent() == null and p.tipo != "botola":
		p.add_to_group("porte")
		ctx.gruppo(p.piano, "Porte").add_child(p)
		ctx.porte[p.id] = p
