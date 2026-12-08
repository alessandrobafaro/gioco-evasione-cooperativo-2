extends RefCounted
## Muri, finestre, vetri e porte dei quattro livelli, dai `muri` e dalle `aperture` di piante.json.
## I muri sono scatole generate (una per rettangolo della pianta, come la griglia della simulazione); sopra porte e
## varchi l'architrave, sotto e sopra le finestre il davanzale e l'architrave; nei vani i modelli della serie A.

const C = preload("res://src/edificio/costruttore.gd")
const T = preload("res://src/edificio/tavolozza.gd")
const R = preload("res://src/edificio/rettangoli.gd")

const H_TORRINO := 2.7          # muri dei torrini delle scale sui tetti
const H_PARAPETTO := 1.0 * C.K  # parapetti dei tetti alti

# luce e altezza dei vani dei modelli: le misure vere per la scala delle altezze (C.K = Mondo.SCALA_ALTEZZE), come i
# modelli delle porte e delle finestre (scala_y)
const ALTO_PORTA := 2.18 * C.K
const ALTO_PORTONE := 2.68 * C.K
const ALTO_CANCELLO := 2.45 * C.K
const ALTO_VARCO := 2.4 * C.K
const FINESTRE := {              # davanzale, cima, luce nominale
	"Cella": [1.2 * C.K, 2.3 * C.K, 1.0],
	"Mensa": [2.1 * C.K, 2.8 * C.K, 2.0],
	"Ufficio": [0.9 * C.K, 2.3 * C.K, 1.5],
	"Grata": [1.0 * C.K, 2.1 * C.K, 1.8],
}
const VETRO := [1.0 * C.K, 2.1 * C.K, 1.4]
## Di quanto lo stipite del telaio di una porta sta dentro il vano, davanti alla mazzetta del muro. Nei modelli la faccia
## interna dello stipite è sul bordo della luce nominale: scalato a tutta larghezza del vano, cadrebbe proprio sulla
## mazzetta (le due facce, tutte e due verso il vano, sullo stesso piano si contendono i pixel: la fascia alta e stretta
## a righe accanto all'anta aperta). Il modello si stringe quindi di 2 × RISVOLTO (l'anta 1 cm più stretta del vano,
## a vista non cambia nulla); collisione e passaggio restano quelli del vano. 5 mm reggono, guardati di fronte, fino a
## ~32 m (vedi ARCHITETTURA.md, «Superfici che si contendono i pixel»).
const RISVOLTO := 0.005
# nel cancello scorrevole (A4_Cancello) l'anta scorre col filo esterno a 20 cm dal piano del muro (+Z del modello):
# accanto a un muro da 40 cm (quello del vano o uno vicino, dove l'anta scorre) starebbe sulla faccia del muro, quindi
# il cancello si sposta sempre fuori di SPOSTA_CANCELLO (più quanto serve, se il muro del vano è più spesso). 1 cm e non
# 5 mm: la costa di gomma dell'anta sta 6 mm dentro il filo, e la cornice dalla parte opposta, che in un muro da 20 cm
# sta 6 mm fuori dalla faccia, così ci entra di 4 mm (con 5 mm resterebbero tutte e due a 1 mm da un muro)
const FILO_ANTA_CANCELLO := 0.2
const SPOSTA_CANCELLO := 2.0 * RISVOLTO
# l'inferriata delle celle (A3 senza il blindo)
const GRADI_INFERRIATA := 100.0     # di quanto si apre, verso il corridoio
const OLTRE_CORNICE := 0.1305       # nel telaio A3, i pezzi del blindo sono quelli più in là di così sul −Z del modello
const TARGA := Vector3(0.30 * C.K, 0.16 * C.K, 0.012)   # la targhetta col numero sopra il vano: larga, alta, spessa
const TARGA_SOPRA := 0.06 * C.K     # quanto sopra la cima del vano comincia
const TARGA_LETTERE := 0.10 * C.K   # altezza delle lettere
## Porte a battente che a 100° entrano in un arredo: si aprono di meno (gradi). Le trova l'elenco in fondo a
## test/edificio/prova_celle.tscn, con l'angolo fino a cui l'anta è libera.
const GRADI_PORTE := {
	"p1:72": 90.0,      # sala ristoro agenti: oltre, l'anta a vetri entra nel cestino accanto al cardine
	"pt:95": 85.0,      # portineria: oltre, l'anta entra nella bacheca delle chiavi (e a 100° nel muro)
}


static func costruisci(ctx: C) -> void:
	for piano in C.PIANI:
		_muri(ctx, piano)
		var ap: Array = ctx.pianta(piano).get("aperture", [])
		Rete.respira()
		for i in ap.size():
			_apertura(ctx, piano, i, ap[i])
			Rete.respira()


## Altezza dei muri di un piano (sui tetti dipende dal pezzo).
static func altezza(ctx: C, piano: String, r: Rect2) -> float:
	if piano != "t":
		return C.H_MURO
	var spessore := minf(r.size.x, r.size.y)
	if spessore > 0.25 and spessore < 0.35:
		return H_PARAPETTO
	return H_TORRINO


static func _muri(ctx: C, piano: String) -> void:
	var q := ctx.quota(piano)
	for m in ctx.pianta(piano).get("muri", []):
		var r := R.da_array(m)
		var spessore := minf(r.size.x, r.size.y)
		if absf(spessore - 0.5) < 0.01 and piano in ["p1", "t"]:
			if piano == "p1":
				_muro_cinta(ctx, r)
			continue          # sui tetti è lo stesso muro di cinta del primo piano
		if piano == "t" and absf(spessore - 0.3) < 0.01:
			# parapetto, che diventa muro pieno dove chiude un torrino
			var dentro: Array = []
			var fuori: Array = [r]
			for tr: Rect2 in ctx.torrini():
				var g := tr.grow(0.25)
				if r.intersects(g):
					dentro.append(r.intersection(g))
					fuori = R.sottrai(fuori, g)
			for p: Rect2 in fuori:
				_blocco(ctx, piano, p, q, q + H_PARAPETTO)
			for p: Rect2 in dentro:
				_blocco(ctx, piano, p, q, q + H_TORRINO)
			continue
		_blocco(ctx, piano, r, q, q + altezza(ctx, piano, r))


## Un pezzo di muro: geometria e collisione (categoria "muro", piena).
static func _blocco(ctx: C, piano: String, r: Rect2, y0: float, y1: float, categoria: String = "muro") -> void:
	if r.size.x < 0.005 or r.size.y < 0.005 or y1 - y0 < 0.005:
		return
	ctx.blocco_muro(piano, r.position.x, r.position.y, r.end.x, r.end.y, y0, y1, ctx.quota(piano))
	ctx.solido_da(piano, categoria, Vector3(r.position.x, y0, r.position.y), Vector3(r.end.x, y1, r.end.y))


## Muro di cinta sul tetto basso (+3,50 → +7,00, con il filo spinato): moduli A24 e una scatola di collisione.
static func _muro_cinta(ctx: C, r: Rect2) -> void:
	var y0 := ctx.quota("p1")
	ctx.solido_da("p1", "muro", Vector3(r.position.x, y0, r.position.y), Vector3(r.end.x, y0 + 3.5, r.end.y))
	# il filo spinato: ferma chi salta, non lo sguardo
	ctx.solido_da("p1", "ringhiera", Vector3(r.position.x - 0.5, y0 + 3.5, r.position.y - 0.5), Vector3(r.end.x + 0.5, y0 + 4.4, r.end.y + 0.5), C.STRATI_RADI)
	var lungo_x := r.size.x > r.size.y
	var lunghezza := (r.size.x if lungo_x else r.size.y) - 0.5
	var n := maxi(1, ceili(lunghezza / 4.0 - 0.05))
	var passo := lunghezza / n
	var dentro := Vector3(0, 0, -1) if lungo_x else Vector3(1, 0, 0)      # verso il tetto basso
	var zl := dentro
	var xl := Vector3(zl.z, 0, -zl.x)
	var base := Basis(xl * (passo / 4.0), Vector3.UP, zl)
	for i in n:
		var s := (r.position.x + 0.25 if lungo_x else r.position.y + 0.25) + passo * (i + 0.5)
		var p := Vector3(s, y0, r.get_center().y) if lungo_x else Vector3(r.get_center().x, y0, s)
		ctx.fondi("p1", "A24-muro-cinta", "A24_MuroCinta", Transform3D(base, p))


## Il riferimento di un'apertura: centro (pianta), asse lungo il muro u, normale n, luce w.
static func telaio(o: Dictionary) -> Dictionary:
	var a := float(o["a"])
	var b := float(o["b"])
	var c := float(o["c"])
	var m := (a + b) * 0.5
	var d := {}
	if o["ax"] == "h":
		d["centro"] = Vector2(m, c)
		d["u"] = Vector3(1, 0, 0)
		d["n"] = Vector3(0, 0, 1)
	else:
		d["centro"] = Vector2(c, m)
		d["u"] = Vector3(0, 0, 1)
		d["n"] = Vector3(1, 0, 0)
	d["w"] = b - a
	d["t"] = float(o["t"])
	d["a"] = a
	d["b"] = b
	return d


## Base di un modello con il suo +Z locale verso `z` (orizzontale), specchiato in X se serve, con le scale date.
static func base_modello(z: Vector3, specchio: bool, scala: Vector3) -> Basis:
	var x := Vector3(z.z, 0, -z.x)
	if specchio:
		x = -x
	return Basis(x * scala.x, Vector3.UP * scala.y, z * scala.z)


static func _apertura(ctx: C, piano: String, i: int, o: Dictionary) -> void:
	var tf := telaio(o)
	var q := ctx.quota(piano)
	var k: String = o["k"]
	var hm := H_TORRINO if piano == "t" else C.H_MURO
	var centro: Vector2 = tf["centro"]
	var u: Vector3 = tf["u"]
	var t: float = tf["t"]
	var a: float = tf["a"]
	var b: float = tf["b"]
	var c := float(o["c"])
	# rettangolo del vano in pianta
	var vano := Rect2(a, c - t / 2, b - a, t) if o["ax"] == "h" else Rect2(c - t / 2, a, t, b - a)
	match k:
		"w":
			if o.get("f", "") == "inferriata":
				_inferriata(ctx, piano, tf, vano, bool(o.get("alta", false)))
				return
			var tipo := _tipo_finestra(ctx, piano, tf)
			var dati: Array = FINESTRE[tipo]
			_blocco(ctx, piano, vano, q, q + dati[0])
			_blocco(ctx, piano, vano, q + dati[1], q + hm)
			var dentro := _lato_dentro(ctx, piano, tf)
			if tipo == "Grata":
				# la grata del posto agente dell'isolamento (A29): muro interno da 20, simmetrica
				ctx.fondi(piano, "A29-grata-posto-agente", "A29_Grata", Transform3D(base_modello(dentro, false, Vector3(tf["w"] / dati[2], C.K, 1)), Vector3(centro.x, q, centro.y)))
			else:
				var base := base_modello(dentro, false, Vector3(tf["w"] / dati[2], C.K, t / 0.4))
				ctx.fondi(piano, "A9-finestre", "A9_%s_Telaio" % tipo, Transform3D(base, Vector3(centro.x, q, centro.y)))
			ctx.solido(piano, "finestra", Vector3(centro.x, q + (dati[0] + dati[1]) * 0.5, centro.y), _misure(tf, dati[1] - dati[0]), Basis.IDENTITY, C.STRATI_RADI)
		"gl":
			_blocco(ctx, piano, vano, q, q + VETRO[0])
			_blocco(ctx, piano, vano, q + VETRO[1], q + hm)
			var base := base_modello(tf["n"], false, Vector3(tf["w"] / VETRO[2], C.K, 1))
			ctx.fondi(piano, "A10-vetro-blindato", "A10_Telaio", Transform3D(base, Vector3(centro.x, q, centro.y)))
			ctx.solido(piano, "finestra", Vector3(centro.x, q + (VETRO[0] + VETRO[1]) * 0.5, centro.y), _misure(tf, VETRO[1] - VETRO[0]), Basis.IDENTITY, C.STRATI_RADI)
		"o":
			_blocco(ctx, piano, vano, q + ALTO_VARCO, q + hm)
		"d", "bd", "g", "r":
			var porta := _porta(ctx, piano, i, o, tf)
			var cima: float = porta.get_meta("cima", ALTO_PORTA)
			if porta.modello != "":
				# l'intradosso disegnato sta RISVOLTO sopra la testa del telaio (come gli stipiti: vedi RISVOLTO), la
				# collisione resta alla cima del vano
				if hm - cima - RISVOLTO >= 0.005:
					ctx.blocco_muro(piano, vano.position.x, vano.position.y, vano.end.x, vano.end.y, q + cima + RISVOLTO, q + hm, q)
				if hm - cima >= 0.005:
					ctx.solido_da(piano, "muro", Vector3(vano.position.x, q + cima, vano.position.y), Vector3(vano.end.x, q + hm, vano.end.y))
			else:
				_blocco(ctx, piano, vano, q + cima, q + hm)


static func _misure(tf: Dictionary, alto: float) -> Vector3:
	var u: Vector3 = tf["u"]
	var n: Vector3 = tf["n"]
	return (u * float(tf["w"]) + n * float(tf["t"])).abs() + Vector3(0, alto, 0)


## Il lato "dentro" di un muro (dove c'è una stanza e non il cortile, il tetto o la strada).
static func _lato_dentro(ctx: C, piano: String, tf: Dictionary) -> Vector3:
	var c: Vector2 = tf["centro"]
	var n: Vector3 = tf["n"]
	var piu := ctx.esterno(piano, c.x + n.x * 0.45, c.y + n.z * 0.45)
	var meno := ctx.esterno(piano, c.x - n.x * 0.45, c.y - n.z * 0.45)
	if piu and not meno:
		return -n
	return n


static func _stanze_ai_lati(ctx: C, piano: String, tf: Dictionary) -> Array:
	var c: Vector2 = tf["centro"]
	var n: Vector3 = tf["n"]
	return [ctx.stanza(piano, c.x + n.x * 0.45, c.y + n.z * 0.45), ctx.stanza(piano, c.x - n.x * 0.45, c.y - n.z * 0.45)]


static func _tipo_finestra(ctx: C, piano: String, tf: Dictionary) -> String:
	return tipo_finestra(piano, _stanze_ai_lati(ctx, piano, tf))


## Il tipo di una finestra (`w` senza `f`), una chiave di FINESTRE, dagli id delle stanze ai suoi due lati (a 45 cm dal
## centro del vano; "" fuori). Lo usa anche il velo delle stanze (velo_stanze.gd) per sapere dove comincia il vano.
static func tipo_finestra(piano: String, lati: Array) -> String:
	if piano == "s":
		return "Grata"          # l'unica finestra del sotterraneo: la grata del posto agente sul corridoio
	for s: String in lati:
		if s.begins_with("C") and s.substr(1).is_valid_int():
			return "Cella"
		if s == "mensa":
			return "Mensa"
	return "Ufficio"


static func _e_cella(s: String) -> bool:
	return s.begins_with("C") and s.substr(1).is_valid_int()


## Crea il nodo Porta per un'apertura d, bd, g, r, con il modello giusto, le parti mobili e la collisione.
static func _porta(ctx: C, piano: String, i: int, o: Dictionary, tf: Dictionary) -> Porta:
	var k: String = o["k"]
	var q := ctx.quota(piano)
	var centro: Vector2 = tf["centro"]
	var n: Vector3 = tf["n"]
	var u: Vector3 = tf["u"]
	var w: float = tf["w"]
	var t: float = tf["t"]
	var sv = o.get("s")
	var verso := n * (float(sv) if sv != null else 1.0)                    # verso d'apertura
	var cardine := -u if o.get("h") == "s" else u                          # dal centro verso il cardine
	var lati := _stanze_ai_lati(ctx, piano, tf)
	var p := Porta.new()
	p.name = "Porta_%s_%d" % [piano, i]
	p.id = "%s:%d" % [piano, i]
	p.piano = piano
	p.tipo = k
	p.centro = centro
	p.larghezza = w
	p.sicura = o.get("sec") == true
	p.position = Vector3(centro.x, q, centro.y)
	var file := ""
	var telaio_n := ""
	var nominale := 0.9
	var zl := verso                    # dove guarda il +Z del modello
	var cima := ALTO_PORTA
	var pieno := true                  # ferma anche lo sguardo
	var scala_y := C.K                 # i modelli delle porte sono a misura vera: la scala delle altezze
	var parti: Array = []              # [nome nodo, proprietà, chiusa, aperta, da, a]
	var inferriata := false            # la porta di una cella: solo il cancello a sbarre del modello A3
	if k == "bd":
		var cella := _e_cella(lati[0]) or _e_cella(lati[1]) or piano == "s"
		if cella:
			# La porta di una cella è la sola inferriata (A3_Cancello): il blindo del modello si toglie (_solo_inferriata).
			# Nel modello il cancello sta sul filo del muro dalla parte del +Z e si apre verso il +Z: il +Z guarda il
			# corridoio (il ballatoio, la sala comune), così l'inferriata aperta sta fuori dalla cella e non entra negli
			# armadietti. Il cardine è quello della pianta (il modello si specchia: sul cancello non ci sono scritte).
			# Una grata non ferma lo sguardo.
			file = "A3-porta-cella"
			telaio_n = "A3_Telaio"
			inferriata = true
			pieno = false
			if piano == "s":
				zl = Vector3(0, 0, 1)           # le celle d'isolamento stanno a nord del corridoio
			else:
				zl = -n if _e_cella(lati[0]) else n
			parti = [["A3_Cancello", "rotation:y", 0.0, deg_to_rad(-GRADI_INFERRIATA)]]
		else:
			file = "A5-porta-sbarre"
			telaio_n = "A5_Telaio"
			parti = [["A5_Anta", "rotation:y", 0.0, deg_to_rad(-100.0)]]
			pieno = false
	elif k == "d" and _grata_fissa(ctx, piano, centro):
		# la porta della gabbia degli attrezzi: la disegna (e la apre) la gabbia del modulo arredi, D3_Porta;
		# qui la collisione e il resto della Porta, come per le grate fisse accanto (vedi collega_porte_arredi)
		file = "-"
		p.set_meta("porta_di_arredo", {"modello": "D3-gabbia-attrezzi", "parte": "D3_Porta", "gradi": 100.0})
	elif k == "d":
		var esterno_muro := t > 0.35
		if p.id == "pt:17" or (esterno_muro and w > 1.3 and piano == "pt"):
			file = "A12-portone"
			telaio_n = "A12_Telaio"
			nominale = 1.4
			cima = ALTO_PORTONE
			parti = [["A12_AntaSx", "rotation:y", 0.0, deg_to_rad(-90.0)], ["A12_AntaDx", "rotation:y", 0.0, deg_to_rad(90.0)]]
			p.durata = 1.2
		elif p.sicura and esterno_muro:
			file = "A8-uscita-sicurezza"
			telaio_n = "A8_Telaio"
			nominale = 1.2
			zl = -verso               # il modello si apre verso il suo -Z (fuori)
			parti = [["A8_Anta", "rotation:y", 0.0, deg_to_rad(100.0)], ["A8_AntaPiccola", "rotation:y", 0.0, deg_to_rad(-100.0)]]
		elif p.sicura:
			file = "A6-porta-blindata"
			telaio_n = "A6_Telaio"
			parti = [["A6_Anta", "rotation:y", 0.0, deg_to_rad(-100.0)]]
		else:
			var vetri := false
			for s: String in lati:
				if s in ["infermeria", "degenza", "matricola", "ristoro", "posta", "spaccio", "biblioteca", "tvcc"]:
					vetri = true
			var legno := false
			for s: String in lati:
				if s in ["direttore", "segreteria", "uffici", "comandante", "archivio", "bagni_p1", "atrio", "controllo", "sala_comune_p1", "deposito_p1", "biancheria_p1", "disimpegno_p1o", "spogliatoio"]:
					legno = true
			if vetri:
				file = "A7-porte-ufficio"
				telaio_n = "A7_Vetri_Telaio"
				parti = [["A7_Vetri_Anta", "rotation:y", 0.0, deg_to_rad(-100.0)]]
				pieno = false
			elif legno:
				file = "A7-porte-ufficio"
				telaio_n = "A7_Legno_Telaio"
				parti = [["A7_Legno_Anta", "rotation:y", 0.0, deg_to_rad(-100.0)]]
			else:
				file = "A6-porta-blindata"
				telaio_n = "A6_Telaio"
				parti = [["A6_Anta", "rotation:y", 0.0, deg_to_rad(-100.0)]]
	elif k == "g":
		pieno = false
		p.durata = 1.6
		zl = n
		p.fissa = _grata_fissa(ctx, piano, centro)
		# l'anta del cancello scorre verso -X davanti al muro: ci deve essere muro per (quasi) la sua larghezza
		var serve := w + 0.3
		var muro_meno := _muro_lungo(ctx, piano, centro, -Vector2(u.x, u.z), w * 0.5, serve)
		var muro_piu := _muro_lungo(ctx, piano, centro, Vector2(u.x, u.z), w * 0.5, serve)
		if p.fissa:
			# grata fissa a tutta altezza (la gabbia degli attrezzi): la disegna il modulo arredi (D3_Gabbia),
			# qui resta solo la collisione
			file = "-"
			cima = C.H_MURO
		elif "portineria" in lati and w < 1.5:
			# l'inferriata della portineria (A30): sportello fisso con il vetro, il passavoce e le sbarre;
			# il lato del corridoio (il +Z del modello) guarda fuori dalla portineria
			file = "A30-inferriata-portineria"
			telaio_n = "A30_Inferriata"
			nominale = 1.2
			cima = 2.4 * C.K
			zl = n if lati[1] == "portineria" else -n
			p.fissa = true
		elif w > 3.5 or not (muro_meno or muro_piu) or w > 2.5:
			# cancellata con metà fissa: l'anta scorre dentro il vano, non serve muro accanto
			file = "A4-cancello-scorrevole"
			telaio_n = "A4_Cancellata_Telaio"
			nominale = 4.2
			cima = C.H_MURO
			scala_y = 1.0              # a tutta altezza
			parti = [["A4_Cancellata_Anta", "position:x", 0.99, 0.99 - 2.04]]
		else:
			file = "A4-cancello-scorrevole"
			telaio_n = "A4_Cancello_Telaio"
			nominale = 1.8
			cima = ALTO_CANCELLO
			# aperta, l'anta scorre 5 mm oltre la corsa del modello: dove finisce dentro un muro di traverso (pt:68 e il
			# cancello sopra, al primo piano) una sbarra resterebbe a 0,7 mm dalla faccia del muro
			parti = [["A4_Cancello_Anta", "position:x", -0.005, -0.005 - 1.855]]
			cardine = -u if muro_meno else u
	elif k == "r":
		pieno = true
		if w > 3.0:
			file = "A11-serranda"
			telaio_n = "A11_Telaio"
			nominale = 4.0
			scala_y = 0.75
			cima = 3.6 * scala_y
			zl = _lato_dentro(ctx, piano, tf)
			parti = [["A11_Telo", "scale:y", 1.0, 0.04]]
			p.durata = 3.0
		else:
			file = "A22-montacarichi"
			telaio_n = "A22_PortaPiano"
			nominale = 1.8
			# la porta del montacarichi ha la luce più bassa delle altre (2,04 m vera): scala un po' meno, perché
			# anche il cuoco col cappello ci passi sotto
			scala_y = 0.88
			cima = 2.15 * scala_y
			# la cornice guarda il pianerottolo, la cabina sta dietro
			zl = -n if (lati[0] == "mc") else n
			# aperte, le ante si infilano nel muro: un centimetro oltre la corsa del modello, perché la testa
			# dell'anta non resti sulla mazzetta (il telaio è stretto di RISVOLTO)
			parti = [["A22_AntaSx", "position:x", -0.45, -1.36], ["A22_AntaDx", "position:x", 0.45, 1.36]]
			p.durata = 1.5
	if GRADI_PORTE.has(p.id):
		for pp in parti:
			if pp[1] == "rotation:y":
				pp[3] = signf(pp[3]) * deg_to_rad(GRADI_PORTE[p.id])
	# specchio: il cardine del modello (a -X) deve cadere dal lato del cardine della pianta
	var xl := Vector3(zl.z, 0, -zl.x)
	# si specchiano solo il cancello scorrevole (deve scorrere verso il muro) e l'inferriata delle celle (il cardine
	# della pianta); gli altri hanno scritte e targhe: meglio il cardine dal lato opposto della pianta che una targa
	# al contrario
	var specchio := (telaio_n == "A4_Cancello_Telaio" or inferriata) and (-xl).dot(cardine) < 0.0
	p.modello = file
	var mod: Node3D = null
	if file == "":
		mod = _grata(w, cima, t)
		nominale = w
	elif file != "-":
		mod = ctx.modello(file, telaio_n)
	else:
		p.modello = ""
	if mod:
		mod.name = "Modello"
		var sx := w / nominale if file == "" else (w - 2.0 * RISVOLTO) / nominale       # la grata generata è già giusta
		mod.transform = Transform3D(base_modello(zl, specchio, Vector3(sx, scala_y, 1.0)), Vector3.ZERO)
		if telaio_n == "A4_Cancello_Telaio":
			mod.position = zl * (maxf(0.0, t * 0.5 - FILO_ANTA_CANCELLO) + SPOSTA_CANCELLO)
		if mod is GeometryInstance3D:
			(mod as GeometryInstance3D).visibility_range_end = 90.0
		p.add_child(mod)
		for pp in parti:
			var nodo := mod.find_child(pp[0], true, false) as Node3D
			if nodo:
				if nodo is GeometryInstance3D:
					(nodo as GeometryInstance3D).visibility_range_end = 90.0
				p.aggiungi_parte(nodo, pp[1], pp[2], pp[3])
	if file == "A6-porta-blindata" and "generatore" in lati and mod:
		_chiudiporta(ctx, p, mod)
	if inferriata and mod:
		_solo_inferriata(mod)
		_targa_sopra(p, _targa_cella(ctx, piano, lati, centro), zl, t, cima)
	# collisione a porta chiusa e presa per le interazioni
	var corpo := StaticBody3D.new()
	corpo.name = "Battente"
	corpo.collision_layer = C.STRATI_PIENI if pieno else C.STRATI_RADI
	corpo.collision_mask = 0
	corpo.set_meta("categoria", "porta")
	corpo.set_meta("piano", piano)
	corpo.set_meta("porta", p)
	p.add_child(corpo)
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var spessore := maxf(t, 0.08)
	box.size = (u * w + n * spessore).abs() + Vector3(0, cima, 0)
	forma.shape = box
	forma.position = Vector3(0, cima * 0.5, 0)
	corpo.add_child(forma)
	p.aggiungi_forma(forma)
	ctx.forme += 1
	var presa := Area3D.new()
	presa.name = "Presa"
	presa.collision_layer = 8          # Mondo.STRATO_INTERAGIBILI
	presa.collision_mask = 0
	presa.monitoring = false
	presa.set_meta("porta", p)
	var fp := CollisionShape3D.new()
	var bp := BoxShape3D.new()
	bp.size = (u * w + n * (spessore + 0.3)).abs() + Vector3(0, cima, 0)
	fp.shape = bp
	fp.position = Vector3(0, cima * 0.5, 0)
	presa.add_child(fp)
	p.add_child(presa)
	p.set_meta("cima", cima)
	p.add_to_group("porte")
	ctx.gruppo(piano, "Porte").add_child(p)
	ctx.porte[p.id] = p
	return p


static func _muro_in(ctx: C, piano: String, p: Vector2) -> bool:
	for m in ctx.pianta(piano).get("muri", []):
		if R.contiene(R.da_array(m), p.x, p.y, -0.05):
			return true
	return false


## C'è muro accanto al vano, dalla parte `dir`, da `da` a `da + lungo` metri dal centro?
static func _muro_lungo(ctx: C, piano: String, centro: Vector2, dir: Vector2, da: float, lungo: float) -> bool:
	var s := da + 0.1
	while s < da + lungo:
		if not _muro_in(ctx, piano, centro + dir * s):
			return false
		s += 0.2
	return true


## Grata fissa generata (montanti, traversi, sbarre ogni 12 cm) larga w, alta h, nel riferimento della porta.
static func _grata(w: float, h: float, t: float) -> Node3D:
	var f := preload("res://src/edificio/fusore.gd").new()
	var m := T.mat("ferro_scuro")
	var hw := w * 0.5
	f.scatola(Vector3(-hw, 0, -0.03), Vector3(-hw + 0.06, h, 0.03), m)
	f.scatola(Vector3(hw - 0.06, 0, -0.03), Vector3(hw, h, 0.03), m)
	for y in [0.05, 1.1 * C.K, h - 0.05]:
		f.scatola(Vector3(-hw, y - 0.03, -0.025), Vector3(hw, y + 0.03, 0.025), m)
	var x := -hw + 0.12
	while x < hw - 0.06:
		f.scatola(Vector3(x - 0.012, 0, -0.012), Vector3(x + 0.012, h, 0.012), m)
		x += 0.12
	var n := Node3D.new()
	f.costruisci(n, "Grata")
	Stile.applica(n)
	return n


## Le grate fisse disegnate come cancelli (routine.json, accessi.grateFisse): la gabbia degli attrezzi.
static func _grata_fissa(ctx: C, piano: String, centro: Vector2) -> bool:
	var grate: Array = Mondo.routine.get("accessi", {}).get("grateFisse", [])
	for g in grate:
		if g[0] == piano and Vector2(float(g[1]), float(g[2])).distance_to(centro) < 1.6:
			return true
	return false


## Le porte che disegna un arredo (la porta della gabbia degli attrezzi, D3_Porta): quando gli arredi ci sono, la
## parte mobile dell'arredo più vicino con quel modello diventa il battente della Porta, che la apre e la chiude come
## tutte le altre (Rete.imposta_stato("porta/<id>", …)). Il verso è quello che porta l'anta fuori dalla gabbia (il
## modello può essere specchiato). Lo chiama Edificio appena gli arredi sono pronti.
static func collega_porte_arredi(porte: Dictionary, albero: SceneTree) -> int:
	var fatte := 0
	for p: Porta in porte.values():
		if not p.has_meta("porta_di_arredo"):
			continue
		var d: Dictionary = p.get_meta("porta_di_arredo")
		var migliore: Node3D = null
		var dmin := 4.0
		for a in albero.get_nodes_in_group("arredi"):
			if String((a as Node).get_meta("modello", "")) != String(d["modello"]):
				continue
			var dist := Vector2((a as Node3D).global_position.x, (a as Node3D).global_position.z).distance_to(p.centro)
			if dist < dmin:
				dmin = dist
				migliore = a
		if migliore == null:
			continue                    # niente arredi (l'edificio da solo, nelle prove): resta la sola collisione
		var parte := migliore.find_child(String(d["parte"]), true, false) as Node3D
		if parte == null:
			push_warning("Edificio: la porta %s non trova %s in %s" % [p.id, d["parte"], migliore.name])
			continue
		# fuori dalla gabbia = dalla parte opposta al centro dell'arredo, rispetto alla porta
		var fuori := Vector2(p.centro.x, p.centro.y) - Vector2(migliore.global_position.x, migliore.global_position.z)
		var r0 := parte.rotation.y
		var angolo := deg_to_rad(float(d["gradi"]))
		var meglio := angolo
		var punteggio := -INF
		for segno in [1.0, -1.0]:
			parte.rotation.y = r0 + segno * angolo
			var c := parte.global_transform * _centro_mesh(parte)
			var v := Vector2(c.x, c.z) - Vector2(p.centro.x, p.centro.y)
			if v.dot(fuori) > punteggio:
				punteggio = v.dot(fuori)
				meglio = segno * angolo
		parte.rotation.y = r0
		p.aggiungi_parte(parte, "rotation:y", r0, r0 + meglio)
		fatte += 1
	return fatte


static func _centro_mesh(n: Node3D) -> Vector3:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		return (n as MeshInstance3D).mesh.get_aabb().get_center()
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh:
			return (c as Node3D).transform * (c as MeshInstance3D).mesh.get_aabb().get_center()
	return Vector3.ZERO


## Il testo della targhetta di una porta di cella: «A 1» … «A 32» per le celle C1–C32 (Ala A), «I 1» … «I 4» per le
## celle dell'isolamento, da ovest a est.
static func _targa_cella(ctx: C, piano: String, lati: Array, centro: Vector2) -> String:
	for s: String in lati:
		if _e_cella(s):
			return "A " + s.substr(1)
	var xs: Array = []
	for o in ctx.pianta(piano).get("aperture", []):
		if o["k"] == "bd" and o["ax"] == "h":
			xs.append((float(o["a"]) + float(o["b"])) * 0.5)
	xs.sort()
	var i := 0
	for x in xs:
		if float(x) < centro.x - 0.01:
			i += 1
	return "I %d" % (i + 1)


## La porta della cella senza il blindo: via il battente A3_Blindo (con lo sportello e la vecchia targhetta, figli suoi)
## e, dal telaio, le cerniere, le alette e i riscontri dei catenacci del blindo, cioè i triangoli che sporgono oltre la
## cornice dalla parte del −Z del modello (la cella). Il telaio alleggerito si fa una volta e lo usano tutte le celle.
static var _telai_alleggeriti: Dictionary = {}     # mesh del telaio → mesh senza i pezzi del blindo

static func _solo_inferriata(mod: Node3D) -> void:
	var blindo := mod.find_child("A3_Blindo", true, false)
	if blindo:
		blindo.get_parent().remove_child(blindo)
		blindo.free()
	var telaio := mod as MeshInstance3D
	if telaio == null or telaio.mesh == null:
		return
	var me := telaio.mesh
	if not _telai_alleggeriti.has(me):
		_telai_alleggeriti[me] = _senza_oltre(me, -OLTRE_CORNICE)
	telaio.mesh = _telai_alleggeriti[me]
	Stile.applica(telaio)


## Una copia della mesh senza i triangoli che hanno un vertice con z < `z_min` (riferimento della mesh).
static func _senza_oltre(me: Mesh, z_min: float) -> ArrayMesh:
	var nuova := ArrayMesh.new()
	nuova.resource_name = me.resource_name
	for s in me.get_surface_count():
		var arr := me.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var nuovo_di := PackedInt32Array()
		nuovo_di.resize(v.size())
		nuovo_di.fill(-1)
		var vecchi := PackedInt32Array()       # i vertici che restano, nell'ordine nuovo
		var tenuti := PackedInt32Array()
		for i in range(0, ind.size() - 2, 3):
			if v[ind[i]].z < z_min or v[ind[i + 1]].z < z_min or v[ind[i + 2]].z < z_min:
				continue
			for k in 3:
				var q := ind[i + k]
				if nuovo_di[q] < 0:
					nuovo_di[q] = vecchi.size()
					vecchi.append(q)
				tenuti.append(nuovo_di[q])
		if tenuti.is_empty():
			continue
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = _scegli(arr[Mesh.ARRAY_VERTEX], vecchi, 1)
		for tipo in [[Mesh.ARRAY_NORMAL, 1], [Mesh.ARRAY_TANGENT, 4], [Mesh.ARRAY_COLOR, 1], [Mesh.ARRAY_TEX_UV, 1], [Mesh.ARRAY_TEX_UV2, 1]]:
			if arr[tipo[0]] != null:
				out[tipo[0]] = _scegli(arr[tipo[0]], vecchi, tipo[1])
		out[Mesh.ARRAY_INDEX] = tenuti
		nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		nuova.surface_set_material(nuova.get_surface_count() - 1, me.surface_get_material(s))
		nuova.surface_set_name(nuova.get_surface_count() - 1, me.surface_get_name(s))
	return nuova


## Gli elementi `quali` (indici di vertice) di un array di vertici, `passo` valori per vertice.
static func _scegli(a: Variant, quali: PackedInt32Array, passo: int) -> Variant:
	var out: Variant = a.duplicate()
	out.resize(quali.size() * passo)
	for i in quali.size():
		for k in passo:
			out[i * passo + k] = a[quali[i] * passo + k]
	return out


## La targhetta con il numero della cella (prima stava sul blindo): sul muro sopra il vano, dalla parte del corridoio,
## una lastrina color targhetta con il numero in rilievo (TextMesh di Godot, 6 mm, inchiostro), in una mesh sola. Il
## nodo si chiama A3_Numero, ha il meta "targa" (il testo) ed è figlio della Porta, non del modello (che può essere
## specchiato): così il numero si legge sempre dritto e non si muove con l'inferriata.
static func _targa_sopra(p: Porta, testo: String, zl: Vector3, t: float, cima: float) -> void:
	var lastra := BoxMesh.new()
	lastra.size = TARGA
	var tm := TextMesh.new()
	tm.text = testo
	tm.font = _font_targa()
	tm.font_size = 32
	tm.pixel_size = TARGA_LETTERE / 32.0
	tm.depth = 0.006
	# un'ArrayMesh come tutte le altre (chi conta i triangoli o unisce le superfici la tratta come le altre): la lastra
	# appoggiata al muro (z da 0 allo spessore), le lettere sopra
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _spostata(lastra.get_mesh_arrays(), Vector3(0, 0, TARGA.z * 0.5)))
	am.surface_set_material(0, Stile.materiale_palette("targhetta"))
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _spostata(tm.get_mesh_arrays(), Vector3(0, -0.004, TARGA.z + tm.depth * 0.5)))
	am.surface_set_material(1, Stile.materiale_palette("inchiostro"))
	am.resource_name = "Targa " + testo
	var mi := MeshInstance3D.new()
	mi.name = "A3_Numero"
	mi.mesh = am
	mi.set_meta("targa", testo)
	mi.visibility_range_end = 90.0
	var xl := Vector3(zl.z, 0, -zl.x)
	mi.transform = Transform3D(Basis(xl, Vector3.UP, zl), zl * (t * 0.5 + 0.001) + Vector3.UP * (cima + TARGA_SOPRA + TARGA.y * 0.5))
	p.add_child(mi)


static func _spostata(arr: Array, d: Vector3) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] += d
	arr[Mesh.ARRAY_VERTEX] = v
	return arr


## Il carattere delle targhe: quello di Godot, senza ingrassarlo (con variation_embolden i contorni delle lettere si
## incrociano e TextMesh non riesce a riempirle).
static func _font_targa() -> Font:
	return ThemeDB.fallback_font


## Chiudiporta A31 sulla porta blindata del gruppo elettrogeno («si richiude da sola»): il corpo gira con l'anta,
## la guida sta sul telaio, il braccio segue la tabella di a31_chiudiporta.py. La porta lo dice anche nei meta.
static func _chiudiporta(ctx: C, p: Porta, mod: Node3D) -> void:
	var anta := mod.find_child("A6_Anta", true, false) as Node3D
	var corpo := ctx.modello("A31-chiudiporta", "A31_Corpo")
	var guida := ctx.modello("A31-chiudiporta", "A31_Guida")
	if anta == null or corpo == null or guida == null:
		return
	anta.add_child(corpo)
	mod.add_child(guida)
	var braccio := corpo.find_child("A31_Braccio", true, false) as Node3D
	if braccio:
		# la formula di a31_chiudiporta.py (angolo_braccio), campionata ogni 2,5° dell'anta: il pattino resta nella guida
		var tempi: Array = []
		var valori: Array = []
		for i in 41:
			var f := i / 40.0
			tempi.append(f)
			valori.append(angolo_braccio(deg_to_rad(-100.0) * f))
		p.aggiungi_parte_tabella(braccio, "rotation:y", tempi, valori)
	p.set_meta("chiusura_automatica", true)


## L'angolo ψ del braccio del chiudiporta (rotazione rispetto al corpo, rad) per l'apertura θ dell'anta (rad, da 0 a
## -100°): la formula in testa ad asset/blender/a31_chiudiporta.py, che tiene il pattino nella guida.
##   Sx = 0,10·cos θ + 0,035·sin θ    Sy = 0,10·sin θ − 0,035·cos θ    φ = asin((−0,0425 − Sy) / 0,30)    ψ = φ − θ
static func angolo_braccio(theta: float) -> float:
	var sy := 0.10 * sin(theta) - 0.035 * cos(theta)
	var phi := asin(clampf((-0.0425 - sy) / 0.30, -1.0, 1.0))
	return phi - theta


# =====================================================================================================================
# Le inferriate sui corridoi (strumenti/inferriate.js, ARCHITETTURA.md «Le inferriate sui corridoi»): le aperture «w»
# con f = "inferriata". Sbarre senza vetro, nello stile della grata del posto agente (A29) e dei cancelli: telaio e
# sbarre tonde di ferro scuro, due piatti orizzontali, un davanzale d'acciaio dalle due parti. È geometria generata,
# fusa nella mesh del piano come i muri (nessuna mesh in più); i muri sotto e sopra sono blocchi come gli altri, con il
# loro occlusore. La collisione ferma i corpi e la telecamera del giocatore, non lo sguardo (STRATI_RADI).
# =====================================================================================================================

const DAVANZALE_INFERRIATA := 0.75 * C.K   # da terra (0,75 m veri, per la scala delle altezze); la cima è ALTO_PORTA
# m nel mondo, la cima della testa più alta (capelli compresi, cappelli no): con le figurine (Mondo.SCALA_PERSONE) è il
# detenuto Giallo, 1,79 × 0,86 = 1,54 m, come il più alto di prima (1,88 × 0,82). Fisso, perché l'inferriata non cambi.
const PERSONA_PIU_ALTA := 1.5416
const INFERRIATA_PROFILO := 0.06        # larghezza di montanti e traversi del telaio
const INFERRIATA_PASSO := 0.11          # da una sbarra all'altra (come A29)
const INFERRIATA_RAGGIO := 0.016        # sbarre tonde (come A29 e A5)
const INFERRIATA_LATI := 8              # lati della sezione di una sbarra
const INFERRIATA_DAVANZALE := Vector2(0.08, 0.032)   # davanzale d'acciaio, dalle due parti: sporgenza, spessore


## Davanzale e cima (da terra) di un'inferriata sul corridoio. Quella normale va da DAVANZALE_INFERRIATA alla cima
## delle porte (ALTO_PORTA): chi passa vede dentro comodamente. Quella «alta» (docce, spogliatoio) comincia sopra la
## testa della persona più alta (PERSONA_PIU_ALTA), così non si vede dentro: entrano solo luce e aria.
static func quote_inferriata(alta: bool) -> Vector2:
	if not alta:
		return Vector2(DAVANZALE_INFERRIATA, ALTO_PORTA)
	var dav := maxf(ALTO_PORTA - 0.45 * C.K, PERSONA_PIU_ALTA + 0.15)
	return Vector2(dav, maxf(ALTO_PORTA, dav + 0.3))


static func _inferriata(ctx: C, piano: String, tf: Dictionary, vano: Rect2, alta: bool) -> void:
	var q := ctx.quota(piano)
	var hm := H_TORRINO if piano == "t" else C.H_MURO
	var quote := quote_inferriata(alta)
	var y0 := quote.x
	var y1 := quote.y
	_blocco(ctx, piano, vano, q, q + y0)
	_blocco(ctx, piano, vano, q + y1, q + hm)
	var centro: Vector2 = tf["centro"]
	var u: Vector3 = tf["u"]
	var n: Vector3 = tf["n"]
	var w: float = tf["w"]
	var o := Vector3(centro.x, q, centro.y)
	var f := ctx.fusore(piano)
	var scuro := T.mat("ferro_scuro")
	var medio := T.mat("ferro_medio")
	var p := INFERRIATA_PROFILO
	var ym := float(tf["t"]) * 0.5 + 0.01      # il telaio sporge di un centimetro dalle facce del muro
	var hw := w * 0.5
	# una scatola nel riferimento del vano: lungo il muro (u), da terra, attraverso il muro (n)
	var scatola := func(u0: float, z0: float, n0: float, u1: float, z1: float, n1: float, m: Material) -> void:
		f.scatola(o + u * u0 + n * n0 + Vector3.UP * z0, o + u * u1 + n * n1 + Vector3.UP * z1, m)
	scatola.call(-hw, y0, -ym, -hw + p, y1, ym, scuro)              # montanti
	scatola.call(hw - p, y0, -ym, hw, y1, ym, scuro)
	scatola.call(-hw + p, y0, -ym, hw - p, y0 + p, ym, scuro)       # traversi
	scatola.call(-hw + p, y1 - p, -ym, hw - p, y1, ym, scuro)
	var dz := INFERRIATA_DAVANZALE
	for s: float in [-1.0, 1.0]:
		scatola.call(-hw - 0.03, y0 - 0.02, s * ym, hw + 0.03, y0 - 0.02 + dz.y, s * (ym + dz.x), medio)
	var luce := w - 2.0 * p
	var nb := maxi(2, roundi(luce / INFERRIATA_PASSO))
	for k in nb:
		_sbarra(f, o + u * (-hw + p + luce * (k + 0.5) / nb), y0 + p - 0.01, y1 - p + 0.01, scuro)
	if y1 - y0 > 0.8:
		for z: float in [y0 + (y1 - y0) / 3.0, y0 + (y1 - y0) * 2.0 / 3.0]:
			scatola.call(-hw + p, z - 0.022, -0.026, hw - p, z + 0.022, 0.026, scuro)    # piatti
	ctx.solido(piano, "finestra", Vector3(centro.x, q + (y0 + y1) * 0.5, centro.y), _misure(tf, y1 - y0), Basis.IDENTITY, C.STRATI_RADI)


## Una sbarra tonda verticale (prisma di INFERRIATA_LATI lati, senza tappi: le teste stanno nei traversi) con l'asse
## sul punto `base` (a terra), da `y0` a `y1` sopra.
static func _sbarra(f: RefCounted, base: Vector3, y0: float, y1: float, m: Material) -> void:
	var r := INFERRIATA_RAGGIO
	for i in INFERRIATA_LATI:
		var a0 := TAU * i / INFERRIATA_LATI
		var a1 := TAU * (i + 1) / INFERRIATA_LATI
		var d0 := Vector3(cos(a0), 0, sin(a0)) * r
		var d1 := Vector3(cos(a1), 0, sin(a1)) * r
		var am := (a0 + a1) * 0.5
		f.call("quad", base + d0 + Vector3.UP * y0, base + d1 + Vector3.UP * y0, base + d1 + Vector3.UP * y1,
			base + d0 + Vector3.UP * y1, Vector3(cos(am), 0, sin(am)), m)