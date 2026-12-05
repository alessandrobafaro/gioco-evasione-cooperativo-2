extends RefCounted
## Solai, pavimenti e soffitti: una lastra da 30 cm sotto ogni piano, bucata dove ci sono il cortile, le scale, il
## vuoto della sala comune, lo scivolo, le botole e i lucernari (ctx.fori). Sopra la lastra, le finiture per
## stanza (piastrelle, linoleum, cemento); sotto, l'intonaco del soffitto del piano di sotto.

const C = preload("res://src/edificio/costruttore.gd")
const T = preload("res://src/edificio/tavolozza.gd")
const R = preload("res://src/edificio/rettangoli.gd")

# il cortile visto dall'interno dei suoi muri (che sono spessi 30 cm, centrati su 13, 41, 12, 34)
const CORTILE := Rect2(13.15, 12.15, 27.7, 21.7)
const IMPRONTA := Rect2(-0.2, -0.2, 54.4, 44.4)
const SALA_COMUNE := Rect2(13.05, 3.9, 27.9, 4.2)

const PIASTRELLE := ["docce", "bagni_p1", "cucina", "infermeria", "degenza", "dispensa", "pulizie"]
const LINOLEUM := ["uffici", "direttore", "segreteria", "archivio", "comandante", "sala_controllo", "sala_controllo_b",
	"tvcc", "ristoro", "biblioteca", "matricola", "posta", "spaccio", "spogliatoio", "disimpegno_p1", "sala_comune_p1"]
const CEMENTO := ["officina", "baia", "pian_s4", "s4", "mc", "quadro", "s1", "s2", "s3", "tetto_basso", "armeria", "deposito_p1"]
const SALTA := ["cortile", "ballatoi", "tetto_a", "tetto_c", "tetto_d", "altana_no", "altana_se"]
const ALZA_FINITURE := 0.005       # m: di quanto le finiture stanno sopra la lastra (tutte uguali, vedi finiture())


## Le lastre di ciascun piano, in pianta, già bucate.
static func lastre(ctx: C, piano: String) -> Array:
	var base: Array = []
	match piano:
		"s":
			base = [Rect2(-0.25, -0.25, 13.5, 44.5), Rect2(13.25, -0.25, 14.0, 12.5)]
		"pt":
			base = R.sottrai([IMPRONTA], CORTILE)
		"p1":
			base = R.sottrai_tutti([IMPRONTA], [CORTILE, SALA_COMUNE])
		"t":
			# tetti alti delle ali A, C e D, più il tetto dell'ufficio del comandante (sul tetto basso, contro l'Ala A)
			base = [Rect2(-0.2, -0.2, 54.4, 12.4), Rect2(40.85, 12.2, 13.35, 21.65), Rect2(12.8, 33.85, 41.4, 10.35),
				Rect2(-0.25, 12.2, 6.55, 3.6)]
	return R.sottrai_tutti(base, ctx.fori[piano])


static func costruisci(ctx: C) -> void:
	for piano in C.PIANI:
		var q := ctx.quota(piano)
		var su := T.mat("asfalto") if piano == "t" else (T.mat("cemento") if piano == "s" else T.mat("pavimento"))
		var giu: Material = null if piano == "s" else T.mat("intonaco")
		var f := ctx.fusore(piano)
		var piene := lastre(ctx, piano)
		for r: Rect2 in R.sottrai_tutti(piene, ctx.fori_visti[piano]):
			if r.get_area() >= 1e-4:
				f.scatola(Vector3(r.position.x, q - C.SOLAIO, r.position.y), Vector3(r.end.x, q, r.end.y), {"su": su, "giu": giu, "lati": T.mat("cemento")})
		for r: Rect2 in piene:
			if r.get_area() < 1e-4:
				continue
			var a := Vector3(r.position.x, q - C.SOLAIO, r.position.y)
			var b := Vector3(r.end.x, q, r.end.y)
			ctx.solido_da(piano, "solaio", a, b)
			ctx.occlusore(piano, a, b)
		if piano != "t":
			_finiture(ctx, piano)


## Le finiture del pavimento stanza per stanza (un velo sopra la lastra, ritagliato sui buchi).
static func _finiture(ctx: C, piano: String) -> void:
	var q := ctx.quota(piano)
	var lastre_piano := R.sottrai_tutti(lastre(ctx, piano), ctx.fori_visti[piano])
	var f := ctx.fusore(piano)
	for v: Array in finiture(ctx.pianta(piano), piano):
		var rs: Rect2 = v[0]
		var y := q + float(v[1])
		var nome: String = v[2]
		for l: Rect2 in lastre_piano:
			if not l.intersects(rs):
				continue
			var i := l.intersection(rs)
			if i.get_area() < 1e-4:
				continue
			f.quad(Vector3(i.position.x, y, i.position.y), Vector3(i.end.x, y, i.position.y), Vector3(i.end.x, y, i.end.y), Vector3(i.position.x, y, i.end.y), Vector3.UP, T.mat(nome))


## Le finiture dei pavimenti di un piano (la sua pianta): [Rect2, quanto sta sopra la lastra in metri, materiale].
## Tutte alla stessa quota (ALZA_FINITURE) e senza sovrapporsi: dove due stanze si sovrappongono si vede la più piccola,
## quindi alla più grande si toglie il rettangolo di ogni stanza più piccola che ha una finitura sua (una stanza può
## restare in più pezzi). Due finiture una sull'altra, o una a mezzo millimetro dall'altra, si contenderebbero i pixel
## (z-fighting); la lastra sta ALZA_FINITURE più sotto, le soglie delle porte (1-1,3 cm) qualche millimetro più su.
static func finiture(pianta_piano: Dictionary, piano: String) -> Array:
	var stanze: Array = pianta_piano.get("stanze", []).duplicate()
	stanze.sort_custom(func(s1, s2):
		var r1: Array = s1["r"]
		var r2: Array = s2["r"]
		return (r1[2] - r1[0]) * (r1[3] - r1[1]) > (r2[2] - r2[0]) * (r2[3] - r2[1]))
	var voci: Array = []               # [Rect2 della stanza, materiale], dalla più grande alla più piccola
	for s in stanze:
		var id: String = s["id"]
		if id in SALTA:
			continue
		var nome := _finitura(piano, id)
		if nome == "":
			continue
		var r: Array = s["r"]
		voci.append([Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), nome])
	var out: Array = []
	for i in voci.size():
		var pezzi: Array = [voci[i][0]]
		for j in range(i + 1, voci.size()):
			pezzi = R.sottrai(pezzi, voci[j][0])
		for pezzo: Rect2 in pezzi:
			if pezzo.get_area() >= 1e-4:
				out.append([pezzo, ALZA_FINITURE, voci[i][1]])
	return out


## Le finiture di un piano pronte da cercare per punto con alza_pavimento: {"voci": finiture(), "celle": Vector2i →
## indici delle voci che toccano la cella di 1 m}. Le usano le ombre di contatto, per stare sul pavimento che si vede.
static func indice_finiture(pianta_piano: Dictionary, piano: String) -> Dictionary:
	var voci := finiture(pianta_piano, piano)
	var celle := {}
	for i in voci.size():
		var r: Rect2 = voci[i][0]
		for cx in range(floori(r.position.x), floori(r.end.x) + 1):
			for cy in range(floori(r.position.y), floori(r.end.y) + 1):
				var k := Vector2i(cx, cy)
				if not celle.has(k):
					celle[k] = []
				celle[k].append(i)
	return {"voci": voci, "celle": celle}


## Di quanto sta sopra la lastra il pavimento che si vede nel punto di pianta (x, y): la finitura più alta che lo
## copre, 0 dove non ce n'è (indice: da indice_finiture).
static func alza_pavimento(indice: Dictionary, x: float, y: float) -> float:
	var alza := 0.0
	var voci: Array = indice["voci"]
	var p := Vector2(x, y)
	for i in (indice["celle"] as Dictionary).get(Vector2i(floori(x), floori(y)), []):
		var v: Array = voci[i]
		if (v[0] as Rect2).has_point(p):
			alza = maxf(alza, float(v[1]))
	return alza


## Il materiale del pavimento di una stanza, o "" se è quello normale.
static func _finitura(piano: String, id: String) -> String:
	if piano == "s":
		return "pavimento" if id == "isolamento" else ""
	if id in PIASTRELLE:
		return "piastrella"
	if id in LINOLEUM:
		return "linoleum"
	if id in CEMENTO:
		return "cemento"
	if id.begins_with("C") and id.substr(1).is_valid_int():
		return ""
	return ""
