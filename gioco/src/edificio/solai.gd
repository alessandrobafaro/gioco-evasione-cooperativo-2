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


## La faccia di sotto di una lastra è il soffitto del piano di sotto e sta nelle sue mesh (dove quel piano c'è): così
## chi sta in un piano vede il suo soffitto anche quando il piano di sopra non si disegna (Visibilita).
const SOTTO := {"pt": "s", "p1": "pt", "t": "p1"}


static func costruisci(ctx: C) -> void:
	for piano in C.PIANI:
		var q := ctx.quota(piano)
		var su := T.mat("asfalto") if piano == "t" else (T.mat("cemento") if piano == "s" else T.mat("pavimento"))
		var giu: Material = null if piano == "s" else T.mat("intonaco")
		var f := ctx.fusore(piano)
		var sotto: String = SOTTO.get(piano, "")
		for r: Rect2 in lastre(ctx, piano):
			if r.get_area() < 1e-4:
				continue
			var a := Vector3(r.position.x, q - C.SOLAIO, r.position.y)
			var b := Vector3(r.end.x, q, r.end.y)
			f.scatola(a, b, {"su": su, "lati": T.mat("cemento")})
			if giu:
				# il soffitto: nel piano di sotto dove c'è (il sotterraneo c'è solo sotto le ali A e B), altrimenti qui
				var dentro: Array = [r] if sotto != "s" else []
				var fuori: Array = [] if sotto != "s" else [r]
				if sotto == "s":
					for imp: Rect2 in _impronta_sotterraneo():
						if r.intersects(imp):
							dentro.append(r.intersection(imp))
					fuori = R.sottrai_tutti([r], _impronta_sotterraneo())
				for d: Rect2 in dentro:
					if d.get_area() > 1e-4:
						ctx.fusore(sotto).scatola(Vector3(d.position.x, q - C.SOLAIO, d.position.y), Vector3(d.end.x, q, d.end.y), {"giu": giu})
				for d: Rect2 in fuori:
					if d.get_area() > 1e-4:
						f.scatola(Vector3(d.position.x, q - C.SOLAIO, d.position.y), Vector3(d.end.x, q, d.end.y), {"giu": giu})
			ctx.solido_da(piano, "solaio", a, b)
			ctx.occlusore(piano, a, b)
		if piano != "t":
			_finiture(ctx, piano)


## Dove c'è il sotterraneo, in pianta (le sue lastre senza i buchi).
static func _impronta_sotterraneo() -> Array:
	return [Rect2(-0.25, -0.25, 13.5, 44.5), Rect2(13.25, -0.25, 14.0, 12.5)]


## Le finiture del pavimento stanza per stanza (un velo sopra la lastra, ritagliato sui buchi).
static func _finiture(ctx: C, piano: String) -> void:
	var q := ctx.quota(piano)
	var stanze: Array = ctx.pianta(piano).get("stanze", []).duplicate()
	stanze.sort_custom(func(s1, s2):
		var r1: Array = s1["r"]
		var r2: Array = s2["r"]
		return (r1[2] - r1[0]) * (r1[3] - r1[1]) > (r2[2] - r2[0]) * (r2[3] - r2[1]))
	var lastre_piano := lastre(ctx, piano)
	var f := ctx.fusore(piano)
	var k := 0
	for s in stanze:
		var id: String = s["id"]
		if id in SALTA:
			continue
		var nome := _finitura(piano, id)
		if nome == "":
			continue
		k += 1
		var r: Array = s["r"]
		var rs := Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])
		var y := q + 0.004 + 0.0004 * k
		for l: Rect2 in lastre_piano:
			if not l.intersects(rs):
				continue
			var i := l.intersection(rs)
			if i.get_area() < 1e-4:
				continue
			f.quad(Vector3(i.position.x, y, i.position.y), Vector3(i.end.x, y, i.position.y), Vector3(i.end.x, y, i.end.y), Vector3(i.position.x, y, i.end.y), Vector3.UP, T.mat(nome))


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
