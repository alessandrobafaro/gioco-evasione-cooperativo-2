extends RefCounted
## Soffitti e quello che ci sta appeso, stanza per stanza (le stanze sono quelle di piante.json):
##   - controsoffitto a quadrotti A2_Soffitto_200 a 3,00 m negli uffici, in infermeria, in sala controllo;
##   - plafoniere al neon I3_Neon a passo regolare (≈ 3,6 m), in fila nei corridoi; nelle celle e negli stanzini la
##     plafoniera tonda I7_Plafoniera, se il modello c'è;
##   - luci vere (OmniLight3D senza ombre) sotto una plafoniera ogni ≈ 6,5 m: al buio si spengono e le plafoniere
##     restano lì, spente;
##   - condotti d'aerazione A19 a vista: dorsali lungo i corridoi lunghi e nei locali grandi (mensa, cucina, lavanderia,
##     officina, sala comune), bocchette A19_Bocchetta sul muro delle stanze;
##   - I7-soffitto (se c'è): ventilatori a pale nei locali grandi e negli uffici, estrattori nei bagni, nelle docce,
##     in cucina e nei locali tecnici, rilevatori di fumo nei corridoi; pale e giranti girano (ventole.gd);
##   - lampade d'emergenza I3_LampadaEmergenza sopra le porte delle vie di fuga, con le sole luci che restano accese
##     al buio.
## Niente pende sotto i 2,40 m nei passaggi (i condotti hanno il fondo a 2,45), e niente di quassù ferma i corpi, la
## simulazione o lo sguardo. Ogni pezzo però (controsoffitti, dorsali, ventole, estrattori, plafoniere, rilevatori,
## bocchette con il loro tronco di condotto, lampade d'emergenza) ha una scatola di collisione che vede solo la
## telecamera del giocatore (STRATO_TELECAMERA, corpo «soffitto» fra le Collisioni del piano; dorsali e controsoffitti
## fino al solaio, una scatola sola per dorsale): la telecamera ci passa sotto come sotto un solaio basso e non se li
## trova davanti. La scatola si fa qui, dove si mette il pezzo: dopo, le mesh fuse e unite non sanno più che cosa c'era.

const C = preload("res://src/edificio/costruttore.gd")
const R = preload("res://src/edificio/rettangoli.gd")
const T = preload("res://src/edificio/tavolozza.gd")
const Solai = preload("res://src/edificio/solai.gd")
const Muri = preload("res://src/edificio/muri.gd")
const Ventole = preload("res://src/edificio/ventole.gd")

const PASSO_NEON := 3.6
const PASSO_LUCI := 6.5
const H_DORSALE := 2.45
const H_CONTROSOFFITTO := 3.0 * C.K   # più basso dei solai: alto come il vero per la scala delle altezze (C.K)
const I7 := "I7-soffitto"
const SALTA := ["cortile", "tetto_basso", "tetto_a", "tetto_c", "tetto_d", "altana_no", "altana_se"]
const SCALE := ["s1", "s2", "s3", "s4"]
const CORRIDOI := ["corr_b", "corr_c", "corr_d", "corr_d_est", "nodo_ovest", "nodo_est", "corr_serv", "corr_c1", "corr_d1",
	"nodo_ovest_p1", "bussola", "disimpegno_o", "disimpegno_e", "disimpegno_s", "disimpegno_p1", "disimpegno_p1o", "pian_s4"]
const CORRIDOI_CON_DORSALE := ["corr_b", "corr_c", "corr_d", "corr_serv", "corr_c1", "corr_d1"]
# locali grandi con la dorsale: [lungo x?, coordinata trasversale dell'asse]
const DORSALI_STANZE := {"mensa": [false, 5.95], "cucina": [true, 22.8], "lavanderia": [false, 3.0], "officina": [true, 37.0]}
const CONTROSOFFITTO := ["infermeria", "degenza", "matricola", "uffici", "direttore", "segreteria", "sala_controllo",
	"sala_controllo_b", "tvcc", "comandante"]
const VENTILATORI := ["mensa", "officina", "lavanderia", "ristoro", "uffici", "direttore", "segreteria"]
# stanze con le plafoniere e i ventilatori messi a mano, dove la griglia regolare cadrebbe male (in pianta: x, y).
# Officina: una plafoniera sopra ogni banco (muro sud), due sulle macchine (muro nord, oltre la dorsale), una sui
# materiali, una in mezzo, una davanti alla gabbia e una dentro, sulla scrivania del capo d'arte; i due ventilatori nel
# passaggio, lontani dalla gabbia (la rete arriva al soffitto) e dalle plafoniere
const LUCI_STANZE := {"officina": [Vector2(16.125, 43.0), Vector2(17.875, 43.0), Vector2(19.625, 43.0), Vector2(21.375, 43.0),
	Vector2(16.9, 38.1), Vector2(20.4, 38.1), Vector2(14.45, 39.6), Vector2(18.75, 40.4), Vector2(24.2, 38.6), Vector2(23.9, 42.3)]}
const VENTILATORI_STANZE := {"officina": [Vector2(16.6, 39.6), Vector2(20.8, 39.6)]}
const ESTRATTORI := ["docce", "bagni_p1", "cucina", "centrale", "contatori", "generatore", "pompe", "quadro"]
const SENZA_BOCCHETTA := ["sala_comune", "ballatoi", "mc", "docce", "bagni_p1", "isolamento"]
const ACCANTO_INFERRIATA := 0.52      # m dal bordo di un'inferriata al centro di una bocchetta (mezza bocchetta e 10 cm)
const COLORE := Color(1.0, 0.95, 0.86)
const COLORE_EMERGENZA := Color(1.0, 0.82, 0.5)


static func prepara(_ctx: C) -> void:
	pass


static func costruisci(ctx: C) -> void:
	ctx.alleggerisci("I3-luci-sirena", "I3_Neon", 0.35)
	ctx.alleggerisci("I3-luci-sirena", "I3_LampadaEmergenza", 0.5)
	ctx.alleggerisci("A19-condotti-aria", "A19_Dritto", 0.5)
	ctx.alleggerisci("A19-condotti-aria", "A19_Bocchetta", 0.5)
	ctx.alleggerisci("A2-pavimenti", "A2_Soffitto_200", 0.5)
	var neon := ctx.luminoso("I3-luci-sirena", "I3_Neon", "M_luce_neon")
	var ventole := Ventole.new()
	ventole.name = "Ventole"
	ctx.edificio.add_child(ventole)
	var stato := {"ventole": ventole, "neon": neon, "conta": {}}
	var sopra := {"s": "pt", "pt": "p1", "p1": "t"}
	for piano in ["s", "pt", "p1"]:
		var soffitto := Solai.lastre(ctx, sopra[piano])
		for s in ctx.pianta(piano).get("stanze", []):
			var id: String = s["id"]
			if id in SALTA:
				continue
			var r: Array = s["r"]
			_stanza(ctx, piano, id, Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), soffitto, stato)
			Rete.respira()
		if piano == "pt":
			_stanza(ctx, piano, "bagno_atrio", C.BAGNO_ATRIO, soffitto, stato)
	_torrini(ctx, stato)
	_emergenza(ctx)
	ctx.set_meta("soffitti", stato["conta"])


static func _conta(stato: Dictionary, cosa: String, stanza: String) -> void:
	var c: Dictionary = stato["conta"]
	if not c.has(cosa):
		c[cosa] = {}
	c[cosa][stanza] = int(c[cosa].get(stanza, 0)) + 1


static func _e_cella(id: String) -> bool:
	return id.begins_with("C") and id.substr(1).is_valid_int()


static func _coperto(soffitto: Array, x: float, y: float, m: float = 0.4) -> bool:
	for l: Rect2 in soffitto:
		if R.contiene(l, x, y, m):
			return true
	return false


static func _libero(ingombri: Array, p: Vector2, raggio: float) -> bool:
	for g: Rect2 in ingombri:
		if g.grow(raggio).has_point(p):
			return false
	return true


static func _stanza(ctx: C, piano: String, id: String, stanza: Rect2, soffitto: Array, stato: Dictionary) -> void:
	var q := ctx.quota(piano)
	var rect := stanza.grow(-0.15)
	if rect.size.x < 0.4 or rect.size.y < 0.4:
		return
	var lungo_x := rect.size.x >= rect.size.y
	var hc := q + C.H_MURO
	var ingombri: Array = []
	var sala := id == "sala_comune" and piano == "pt"
	if sala:
		hc = q + 3.4                  # sotto i ballatoi
	# controsoffitto
	if id in CONTROSOFFITTO:
		hc = q + H_CONTROSOFFITTO
		var r2 := stanza.grow(-0.1)
		var nx := maxi(1, ceili(r2.size.x / 2.0))
		var nz := maxi(1, ceili(r2.size.y / 2.0))
		var b := Basis.IDENTITY.scaled(Vector3(r2.size.x / (2.0 * nx), 1, r2.size.y / (2.0 * nz)))
		for i in nx:
			for j in nz:
				var c := r2.position + Vector2(r2.size.x * (i + 0.5) / nx, r2.size.y * (j + 0.5) / nz)
				ctx.fondi(piano, "A2-pavimenti", "A2_Soffitto_200", Transform3D(b, Vector3(c.x, hc, c.y)))
		# per la telecamera il soffitto è il controsoffitto: una lastra sola fino al solaio
		ctx.ingombro_telecamera(piano, AABB(Vector3(r2.position.x, hc, r2.position.y), Vector3(r2.size.x, q + C.H_MURO - hc, r2.size.y)))
		_conta(stato, "controsoffitto", id)
	# dorsale dell'aria
	var dorsale := Rect2()
	if id in CORRIDOI_CON_DORSALE:
		var lat := (rect.position.y if lungo_x else rect.position.x) + 0.42
		dorsale = _dorsale(ctx, piano, lungo_x, lat, (rect.position.x if lungo_x else rect.position.y) - 0.1, (rect.end.x if lungo_x else rect.end.y) + 0.1, q + H_DORSALE, hc)
	elif DORSALI_STANZE.has(id):
		var d: Array = DORSALI_STANZE[id]
		var lx: bool = d[0]
		dorsale = _dorsale(ctx, piano, lx, d[1], (rect.position.x if lx else rect.position.y) - 0.1, (rect.end.x if lx else rect.end.y) + 0.1, q + H_DORSALE, hc)
	elif id == "ballatoi":
		# 4,32 e non 4,33: con 4,33 il fianco della dorsale cadeva a z = 4,00, sullo stesso piano della testata del
		# motore del cancello A4 che le passa dentro, e i due grigi si contendevano i pixel. Comincia a 13,055 e non a
		# 13,05: lì le facce del primo collare cadevano a mezzo millimetro da quelle del cancello A4
		dorsale = _dorsale(ctx, piano, true, 4.32, 13.055, 40.95, q + H_DORSALE, hc)
	if dorsale.size != Vector2.ZERO:
		ingombri.append(dorsale)
		_conta(stato, "dorsale", id)
	# ventilatori a pale, estrattori, plafoniere tonde (I7, se c'è)
	if (id in VENTILATORI or sala) and ctx.ha_pezzo(I7, "I7_VentolaPale"):
		var posti: Array = []
		if sala:
			posti = [Vector2(20.0, 6.0), Vector2(28.4, 6.0), Vector2(36.8, 6.0)]
		elif VENTILATORI_STANZE.has(id) and piano == "pt":
			posti = VENTILATORI_STANZE[id]
		else:
			var n := clampi(roundi(rect.get_area() / 45.0), 1, 3)
			for k in n:
				var t := (k + 0.5) / n
				var p := Vector2(rect.position.x + rect.size.x * t, rect.get_center().y) if lungo_x else Vector2(rect.get_center().x, rect.position.y + rect.size.y * t)
				if not _libero(ingombri, p, 0.7):
					p += (Vector2(0, rect.size.y * 0.25) if lungo_x else Vector2(rect.size.x * 0.25, 0))
				posti.append(p)
		for p: Vector2 in posti:
			var y := (ctx.quota("p1") + C.H_MURO) if sala else hc
			if y - q < 3.05 and not sala:
				# sotto un controsoffitto la ventola (pende 0,60 m) scenderebbe sotto i 2,45: c'è l'estrattore
				if _girevole(ctx, piano, "I7_Estrattore", "I7_Girante", Vector3(p.x, y, p.y), 7.0, stato):
					ingombri.append(Rect2(p - Vector2(0.4, 0.4), Vector2(0.8, 0.8)))
					_conta(stato, "estrattore", id)
			elif _girevole(ctx, piano, "I7_VentolaPale", "I7_Pale", Vector3(p.x, y, p.y), 2.2, stato):
				ingombri.append(Rect2(p - Vector2(0.75, 0.75), Vector2(1.5, 1.5)))
				_conta(stato, "ventilatore", id)
	if (id in ESTRATTORI or id == "bagno_atrio") and ctx.ha_pezzo(I7, "I7_Estrattore"):
		var n := 2 if rect.get_area() > 50.0 else 1
		for k in n:
			var t := (k + 0.5) / n
			var p := rect.position + rect.size * Vector2(t if lungo_x else 0.7, 0.7 if lungo_x else t)
			if _girevole(ctx, piano, "I7_Estrattore", "I7_Girante", Vector3(p.x, hc, p.y), 7.0, stato):
				ingombri.append(Rect2(p - Vector2(0.4, 0.4), Vector2(0.8, 0.8)))
				_conta(stato, "estrattore", id)
	var tonda := (_e_cella(id) or rect.get_area() < 8.0) and ctx.ha_pezzo(I7, "I7_Plafoniera")
	# plafoniere: in fila nei corridoi, a griglia nelle stanze, mai dove sopra non c'è solaio o c'è già qualcosa
	var posti_luce: Array = []
	if id in CORRIDOI or (lungo_x and rect.size.y < 2.6) or (not lungo_x and rect.size.x < 2.6):
		var lunghezza := rect.size.x if lungo_x else rect.size.y
		var n := maxi(1, roundi(lunghezza / PASSO_NEON))
		var lat0 := rect.position.y if lungo_x else rect.position.x
		var lat1 := rect.end.y if lungo_x else rect.end.x
		if dorsale.size != Vector2.ZERO:
			lat0 = (dorsale.end.y if lungo_x else dorsale.end.x)
		var lat := (lat0 + lat1) * 0.5
		for k in n:
			var s := (rect.position.x if lungo_x else rect.position.y) + lunghezza * (k + 0.5) / n
			posti_luce.append(Vector2(s, lat) if lungo_x else Vector2(lat, s))
	elif LUCI_STANZE.has(id) and piano == "pt":
		posti_luce = LUCI_STANZE[id].duplicate()
	elif sala:
		var x := 14.4
		while x < 40.5:
			posti_luce.append(Vector2(x, 4.5))
			posti_luce.append(Vector2(x, 7.5))
			x += PASSO_NEON
	elif id == "ballatoi":
		var x := 15.0
		while x < 40.5:
			posti_luce.append(Vector2(x, 4.85))
			posti_luce.append(Vector2(x, 7.5))
			x += PASSO_NEON
	else:
		var nx := maxi(1, roundi(rect.size.x / PASSO_NEON))
		var nz := maxi(1, roundi(rect.size.y / PASSO_NEON))
		for i in nx:
			for j in nz:
				posti_luce.append(rect.position + Vector2(rect.size.x * (i + 0.5) / nx, rect.size.y * (j + 0.5) / nz))
	var plafoniere: Array = []
	var di_traverso := sala or not lungo_x
	if id == "ballatoi":
		di_traverso = false
	for p: Vector2 in posti_luce:
		var q2 := p
		var ingombro := Vector2(0.3, 1.4) if di_traverso else Vector2(1.4, 0.3)
		if tonda:
			ingombro = Vector2(0.4, 0.4)
		if not _libero(ingombri, q2, 0.1) or _tocca_muro(ctx, piano, Rect2(q2 - ingombro * 0.5, ingombro)):
			q2 = p + (Vector2(0.9, 0) if lungo_x else Vector2(0, 0.9))
			if not _libero(ingombri, q2, 0.1) or _tocca_muro(ctx, piano, Rect2(q2 - ingombro * 0.5, ingombro)):
				continue
		if not sala and not _coperto(soffitto, q2.x, q2.y, 0.12):
			continue
		var y := hc
		if tonda:
			_appendi(ctx, piano, I7, "I7_Plafoniera", Transform3D(Basis.IDENTITY, Vector3(q2.x, y, q2.y)), _luminosi_i7(ctx))
			_conta(stato, "plafoniera tonda", id)
		else:
			# lungo la stanza; nella sala comune di traverso, fra le mensole dei ballatoi
			var b := Basis(Vector3.UP, PI / 2.0) if di_traverso else Basis.IDENTITY
			_appendi(ctx, piano, "I3-luci-sirena", "I3_Neon", Transform3D(b, Vector3(q2.x, y, q2.y)), stato["neon"])
			_conta(stato, "neon", id)
		plafoniere.append(Vector3(q2.x, y, q2.y))
	# luci vere: una sotto la plafoniera più vicina a ogni nodo di una griglia da ~6,5 m
	var nx := maxi(1, ceili(rect.size.x / PASSO_LUCI))
	var nz := maxi(1, ceili(rect.size.y / PASSO_LUCI))
	var portata := maxf(3.5, Vector2(rect.size.x / nx, rect.size.y / nz).length() * 0.85 + 1.0)
	var usate := {}
	for i in nx:
		for j in nz:
			var c := rect.position + Vector2(rect.size.x * (i + 0.5) / nx, rect.size.y * (j + 0.5) / nz)
			var pos := Vector3(c.x, q + 2.85, c.y)
			var migliore := -1
			var dmin := INF
			for k in plafoniere.size():
				var pk: Vector3 = plafoniere[k]
				var dd := Vector2(pk.x - c.x, pk.z - c.y).length()
				if dd < dmin:
					dmin = dd
					migliore = k
			if migliore >= 0:
				if usate.has(migliore):
					continue
				usate[migliore] = true
				var pk: Vector3 = plafoniere[migliore]
				pos = pk - Vector3(0, 0.35, 0)
			_luce(ctx, piano, id, pos, portata)
	# rilevatori di fumo nei corridoi, fra una plafoniera e l'altra
	if id in CORRIDOI and ctx.ha_pezzo(I7, "I7_RilevatoreFumo"):
		var lunghezza := rect.size.x if lungo_x else rect.size.y
		var n := maxi(1, floori(lunghezza / 8.0))
		for k in n:
			var s := (rect.position.x if lungo_x else rect.position.y) + lunghezza * (k + 0.5) / n + 1.0
			var lat := (rect.end.y - 0.4) if lungo_x else (rect.end.x - 0.4)
			var p := Vector2(s, lat) if lungo_x else Vector2(lat, s)
			if _coperto(soffitto, p.x, p.y):
				_appendi(ctx, piano, I7, "I7_RilevatoreFumo", Transform3D(Basis.IDENTITY, Vector3(p.x, hc, p.y)))
				_conta(stato, "rilevatore", id)
	# bocchetta dell'aria sul muro
	if not (id in CORRIDOI or id in SCALE or id in SENZA_BOCCHETTA or _e_cella(id) or id == "bagno_atrio") and rect.get_area() >= 8.0:
		if _bocchetta(ctx, piano, stanza, hc):
			_conta(stato, "bocchetta", id)


## Una dorsale di condotti A19 (moduli da 2 m) lungo x o lungo z, con il fondo alla quota `y`; `cima` è la quota del
## soffitto, fin dove arriva la scatola della telecamera (una sola per tutta la dorsale).
static func _dorsale(ctx: C, piano: String, lungo_x: bool, lat: float, da: float, a: float, y: float, cima: float) -> Rect2:
	var l := a - da
	if l < 0.5:
		return Rect2()
	var n := maxi(1, ceili(l / 2.0 - 0.05))
	var passo := l / n
	var xl := Vector3(1, 0, 0) if lungo_x else Vector3(0, 0, 1)
	var zl := xl.cross(Vector3.UP)
	var b := Basis(xl * (passo / 2.04), Vector3.UP, zl)
	var modulo := ctx.ingombro_pezzo("A19-condotti-aria", "A19_Dritto")
	var tutta := AABB()
	for k in n:
		var s := da + passo * (k + 0.5)
		var p := Vector3(s, y, lat) if lungo_x else Vector3(lat, y, s)
		ctx.fondi(piano, "A19-condotti-aria", "A19_Dritto", Transform3D(b, p))
		var pezzo := Transform3D(b, p) * modulo
		tutta = pezzo if k == 0 else tutta.merge(pezzo)
	ctx.ingombro_telecamera(piano, _fino_a(tutta, cima))
	return Rect2(da, lat - 0.4, l, 0.8) if lungo_x else Rect2(lat - 0.4, da, 0.8, l)


## Fonde un pezzo appeso (plafoniera, rilevatore, bocchetta, lampada) e gli dà la sua scatola della telecamera.
static func _appendi(ctx: C, piano: String, file: String, nodo: String, xf: Transform3D, sostituti: Dictionary = {}) -> void:
	ctx.fondi(piano, file, nodo, xf, [], sostituti)
	ctx.ingombro_telecamera(piano, xf * ctx.ingombro_pezzo(file, nodo))


## L'ingombro allungato in su fino alla quota `cima` (il soffitto): fra il pezzo e il solaio la telecamera non passa.
static func _fino_a(a: AABB, cima: float) -> AABB:
	if a.size == Vector3.ZERO:
		return a
	if a.end.y < cima:
		a.size.y = cima - a.position.y
	return a


## Un pezzo di I7 con una parte che gira (pale, girante): resta un nodo a sé, la parte va in Ventole.
static func _girevole(ctx: C, piano: String, nodo: String, parte: String, p: Vector3, velocita: float, stato: Dictionary) -> bool:
	if not ctx.ha_pezzo(I7, nodo):
		return false
	var m := ctx.modello(I7, nodo)
	if m == null:
		return false
	m.position = p
	ctx.gruppo(piano, "Soffitti").add_child(m)
	var g := m.find_child(parte, true, false) as Node3D
	if g:
		(stato["ventole"] as Node).call("aggiungi", g, velocita)
	# la scatola della telecamera: quadrata quanto il giro delle pale, dal fondo al soffitto
	var a := ctx.ingombro_pezzo(I7, nodo)
	var r := maxf(maxf(absf(a.position.x), absf(a.end.x)), maxf(absf(a.position.z), absf(a.end.z)))
	ctx.ingombro_telecamera(piano, AABB(p + Vector3(-r, a.position.y, -r), Vector3(2.0 * r, a.size.y, 2.0 * r)))
	return true


## Il rettangolo di pianta tocca un muro? (una plafoniera non deve finire a cavallo di un tramezzo)
static func _tocca_muro(ctx: C, piano: String, r: Rect2) -> bool:
	for m in ctx.pianta(piano).get("muri", []):
		if R.da_array(m).intersects(r):
			return true
	return false


static func _luminosi_i7(ctx: C) -> Dictionary:
	var d := ctx.luminoso(I7, "I7_Plafoniera", "M_luce_neon").duplicate()
	d.merge(ctx.luminoso(I7, "I7_Plafoniera", "M_luce_gialla"))
	return d


static func _luce(ctx: C, piano: String, id: String, pos: Vector3, portata: float) -> void:
	var l := OmniLight3D.new()
	l.name = "Luce_%s_%d_%d" % [id, roundi(pos.x * 10), roundi(pos.z * 10)]
	l.position = pos
	l.light_color = COLORE
	l.light_energy = 1.6
	l.omni_range = portata
	l.omni_attenuation = 1.2
	l.shadow_enabled = false
	l.light_specular = 0.2
	ctx.gruppo(piano, "Luci").add_child(l)
	ctx.luci_stanze.append(l)


## Bocchetta A19 sul muro della stanza che dà su un corridoio (o sul primo muro interno), lontano dalle porte.
static func _bocchetta(ctx: C, piano: String, stanza: Rect2, hc: float) -> bool:
	var q := ctx.quota(piano)
	var lati := [
		[Vector2(stanza.get_center().x, stanza.position.y), Vector2(0, -1), true],
		[Vector2(stanza.get_center().x, stanza.end.y), Vector2(0, 1), true],
		[Vector2(stanza.position.x, stanza.get_center().y), Vector2(-1, 0), false],
		[Vector2(stanza.end.x, stanza.get_center().y), Vector2(1, 0), false],
	]
	var scelto: Array = []
	for lt in lati:
		var fuori: Vector2 = lt[0] + lt[1] * 0.6
		if ctx.stanza(piano, fuori.x, fuori.y) in CORRIDOI:
			scelto = lt
			break
	if scelto.is_empty():
		for lt in lati:
			var fuori: Vector2 = lt[0] + lt[1] * 0.6
			if not ctx.esterno(piano, fuori.x, fuori.y):
				scelto = lt
				break
	if scelto.is_empty():
		return false
	var dir: Vector2 = scelto[1]
	var lungo: bool = scelto[2]                 # il muro corre lungo x
	var semi := (stanza.size.x if lungo else stanza.size.y) * 0.5 - 0.6
	for spost in [0.0, 1.0, -1.0, 2.0, -2.0]:
		if absf(spost) > semi:
			continue
		var punto: Vector2 = scelto[0] + (Vector2(spost, 0) if lungo else Vector2(0, spost))
		if _porta_vicina(ctx, piano, punto, 0.8):
			continue
		# la faccia del muro: da dentro la stanza verso fuori, finché si entra nel muro
		var dentro := punto - dir * 0.3
		var faccia := Vector2.INF
		var t := 0.0
		while t < 0.6:
			var p := dentro + dir * t
			for m in ctx.pianta(piano).get("muri", []):
				if R.contiene(R.da_array(m), p.x, p.y):
					faccia = p
					break
			if faccia != Vector2.INF:
				break
			t += 0.01
		if faccia == Vector2.INF:
			continue
		var zl := Vector3(-dir.x, 0, -dir.y)
		var xl := Vector3(zl.z, 0, -zl.x)
		# (il tronco di condotto dietro la griglia passa il muro ed esce di ~40 cm nel locale accanto: anche quello è
		# nella scatola della telecamera)
		_appendi(ctx, piano, "A19-condotti-aria", "A19_Bocchetta", Transform3D(Basis(xl, Vector3.UP, zl), Vector3(faccia.x, hc - 0.47, faccia.y)))
		return true
	return false


static func _porta_vicina(ctx: C, piano: String, p: Vector2, raggio: float) -> bool:
	for o in ctx.pianta(piano).get("aperture", []):
		var tf := Muri.telaio(o)
		var c: Vector2 = tf["centro"]
		# un'inferriata sul corridoio (muri.gd) non ha telaio sporgente né lampade sopra: basta che la bocchetta, larga
		# 83 cm, non le stia sopra
		var r := ACCANTO_INFERRIATA if o.get("f", "") == "inferriata" else raggio
		if c.distance_to(p) < r + float(tf["w"]) * 0.5:
			return true
	return false


## Una plafoniera e una luce in ogni torrino delle scale sui tetti.
static func _torrini(ctx: C, stato: Dictionary) -> void:
	var y := ctx.quota("t") + 2.7
	for r: Rect2 in ctx.torrini():
		var c := r.get_center()
		_appendi(ctx, "t", "I3-luci-sirena", "I3_Neon", Transform3D(Basis.IDENTITY, Vector3(c.x, y, c.y - 1.8)), stato["neon"])
		_luce(ctx, "t", "torrino", Vector3(c.x, y - 0.35, c.y - 1.8), 4.5)
		_conta(stato, "neon", "torrino")


## Lampade d'emergenza sopra le porte delle vie di fuga (porte delle scale, uscite di sicurezza, portone, porte della
## via 1), dal lato da cui ci si arriva; le loro luci sono le sole accese al buio.
static func _emergenza(ctx: C) -> void:
	var gialla := ctx.luminoso("I3-luci-sirena", "I3_LampadaEmergenza", "M_luce_gialla", true)
	var lati_fissi := {"pt:17": "atrio", "pt:95": "portineria", "s:7": "pian_s4"}
	for p: Porta in ctx.porte.values():
		if p.piano == "t" or not (p.tipo in ["d", "bd", "g"]):
			continue
		var parti := p.id.split(":")
		var ap: Array = ctx.pianta(p.piano).get("aperture", [])
		if parti.size() != 2 or not parti[1].is_valid_int() or int(parti[1]) >= ap.size():
			continue
		var tf := Muri.telaio(ap[int(parti[1])])
		var c: Vector2 = tf["centro"]
		var n: Vector3 = tf["n"]
		var lato_piu := ctx.stanza(p.piano, c.x + n.x * 0.45, c.y + n.z * 0.45)
		var lato_meno := ctx.stanza(p.piano, c.x - n.x * 0.45, c.y - n.z * 0.45)
		var verso := Vector3.ZERO
		if lati_fissi.has(p.id):
			verso = n if lato_piu == lati_fissi[p.id] else -n
		elif lato_piu in SCALE and not (lato_meno in SCALE) and lato_meno != "":
			verso = -n
		elif lato_meno in SCALE and not (lato_piu in SCALE) and lato_piu != "":
			verso = n
		elif p.modello == "A8-uscita-sicurezza":
			verso = -n if ctx.esterno(p.piano, c.x + n.x * 0.45, c.y + n.z * 0.45) else n
		if verso == Vector3.ZERO:
			continue
		var q := ctx.quota(p.piano)
		var cima: float = p.get_meta("cima", 2.18)
		var muro := Vector3(c.x, q + cima + 0.22, c.y) + verso * (float(tf["t"]) * 0.5)
		var xl := Vector3(verso.z, 0, -verso.x)
		_appendi(ctx, p.piano, "I3-luci-sirena", "I3_LampadaEmergenza", Transform3D(Basis(xl, Vector3.UP, verso), muro), gialla)
		var e := OmniLight3D.new()
		e.name = "Emergenza_" + p.id.replace(":", "_")
		e.position = muro + verso * 0.3 - Vector3(0, 0.15, 0)
		e.light_color = COLORE_EMERGENZA
		e.light_energy = 0.4
		e.omni_range = 7.0
		e.omni_attenuation = 1.4
		e.shadow_enabled = false
		e.light_specular = 0.0
		e.visible = false
		ctx.gruppo(p.piano, "Luci").add_child(e)
		ctx.luci_emergenza.append(e)
