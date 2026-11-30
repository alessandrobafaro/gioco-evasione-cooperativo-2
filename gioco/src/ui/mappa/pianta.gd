extends Control
## La pianta di un piano disegnata da piante.json: stanze (colorate secondo la classe per il personaggio che controllo:
## al suo posto, fuori posto, vietato), muri, porte, sbarre e finestre, scale, nomi delle stanze, e i quattro
## personaggi (il mio con un anello e la freccia della direzione). Niente agenti né telecamere.

const LARGHEZZA := 54.0
const PROFONDITA := 44.0
const COLORE_FONDO := Color("2b3240")
const COLORE_MURO := Color("1e2126")
const COLORE_STANZA := Color("e9e3d3")
const COLORE_CLASSE := {"permesso": Color("e9e3d3"), "fuori_posto": Color("f2cf7a"), "vietato": Color("e39a8c")}
const COLORE_VUOTO := Color("3a4354")
const COLORE_SCRITTA := Color("2d3138")
const COLORE_PORTA := Color("8a5a3b")
const COLORE_SBARRE := Color("5d6675")
const COLORE_VETRO := Color("6fb2d8")
## Parole da cui un nome accorciato non comincia («corridoio oltre il cancello dell’Ala D» → «cancello dell’Ala D»).
const VUOTE := ["il", "lo", "la", "i", "gli", "le", "di", "del", "della", "delle", "dei", "degli", "oltre", "e", "a", "da"]
const COLORI_PERSONAGGI := {"A": Color("e05a4a"), "B": Color("e9c24a"), "C": Color("5fa8e0"), "D": Color("6cc46f")}

var piano := "pt":
	set(v):
		piano = v
		queue_redraw()
var personaggio := ""                  # per i colori delle classi ("" = tutte uguali)

var _font: Font
var _grassetto: FontVariation
var _scala := 1.0
var _origine := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()
	_grassetto = FontVariation.new()
	_grassetto.base_font = _font
	_grassetto.variation_embolden = 0.8
	resized.connect(queue_redraw)


func a_schermo(x: float, y: float) -> Vector2:
	return _origine + Vector2(x, y) * _scala


func _draw() -> void:
	_scala = minf(size.x / LARGHEZZA, size.y / PROFONDITA)
	_origine = (size - Vector2(LARGHEZZA, PROFONDITA) * _scala) * 0.5
	var pianta: Dictionary = Mondo.pianta(piano)
	var s := _scala
	draw_rect(Rect2(_origine, Vector2(LARGHEZZA, PROFONDITA) * s), COLORE_FONDO)
	var tabella: Dictionary = Gioco.zone.tabella(personaggio).get(piano, {}) if (Gioco.zone and personaggio != "") else {}
	# stanze, dalla più grande alla più piccola (le stanze dentro altre stanze restano sopra)
	var stanze: Array = pianta.get("stanze", []).duplicate()
	stanze.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _area(a) > _area(b))
	for st in stanze:
		var r: Array = st["r"]
		var colore: Color = COLORE_CLASSE.get(tabella.get(st["id"], ""), COLORE_STANZA)
		draw_rect(Rect2(a_schermo(r[0], r[1]), Vector2(r[2] - r[0], r[3] - r[1]) * s), colore)
	for z in pianta.get("zone", []):
		if String(z[4]).begins_with("void"):
			_tratteggio(Rect2(a_schermo(z[0], z[1]), Vector2(z[2], z[3]) * s), COLORE_VUOTO)
	# scale e montacarichi
	for c in Mondo.piante.get("collegamenti", []):
		if c.get("piani", {}).has(piano):
			var g: Array = c["ingombro"]
			_scala_disegno(Rect2(a_schermo(g[0], g[1]), Vector2(g[2], g[3]) * s))
	# muri
	for m in pianta.get("muri", []):
		draw_rect(Rect2(a_schermo(m[0], m[1]), Vector2(m[2], m[3]) * s), COLORE_MURO)
	# aperture
	for a in pianta.get("aperture", []):
		_apertura(a)
	# nomi delle stanze
	for st in stanze:
		_nome(st)
	# i personaggi
	var fuori: Array = Gioco.giornata.fuori() if Gioco.giornata else []
	var mio := Gioco.mio()
	for g in Gioco.giocatori():
		if g.piano() != piano or g.personaggio in fuori:
			continue
		_personaggio(g, g.personaggio == mio)


static func _area(st: Dictionary) -> float:
	var r: Array = st["r"]
	return (r[2] - r[0]) * (r[3] - r[1])


func _tratteggio(r: Rect2, colore: Color) -> void:
	draw_rect(r, Color(colore, 0.55))
	var passo := 9.0
	var k := 0.0
	while k < r.size.x + r.size.y:
		var a := r.position + Vector2(minf(k, r.size.x), maxf(0.0, k - r.size.x))
		var b := r.position + Vector2(maxf(0.0, k - r.size.y), minf(k, r.size.y))
		draw_line(a, b, Color(colore.lightened(0.15), 0.8), 1.0)
		k += passo


func _scala_disegno(r: Rect2) -> void:
	draw_rect(r, Color("d2cbb8"))
	var gradini := maxi(3, int(maxf(r.size.x, r.size.y) / 7.0))
	for i in range(1, gradini):
		var t := float(i) / gradini
		if r.size.x >= r.size.y:
			var x := r.position.x + r.size.x * t
			draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color("9c9482"), 1.0)
		else:
			var y := r.position.y + r.size.y * t
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color("9c9482"), 1.0)
	draw_rect(r, Color("9c9482"), false, 1.0)


func _apertura(a: Dictionary) -> void:
	var s := _scala
	var t: float = a["t"]
	var p0: Vector2
	var p1: Vector2
	if a["ax"] == "h":
		p0 = a_schermo(a["a"], a["c"])
		p1 = a_schermo(a["b"], a["c"])
	else:
		p0 = a_schermo(a["c"], a["a"])
		p1 = a_schermo(a["c"], a["b"])
	var spessore := maxf(2.0, t * s * 0.45)
	match a.get("k", ""):
		"d", "r":
			draw_line(p0, p1, COLORE_PORTA, spessore)
		"bd", "g":
			var n := maxi(2, int(p0.distance_to(p1) / 5.0))
			for i in n:
				var q0 := p0.lerp(p1, (i + 0.15) / n)
				var q1 := p0.lerp(p1, (i + 0.75) / n)
				draw_line(q0, q1, COLORE_SBARRE, spessore)
		"w", "gl":
			draw_line(p0, p1, COLORE_VETRO, maxf(2.0, spessore * 0.8))


func _nome(st: Dictionary) -> void:
	var r: Array = st["r"]
	var rect := Rect2(a_schermo(r[0], r[1]), Vector2(r[2] - r[0], r[3] - r[1]) * _scala).grow(-3.0)
	if rect.size.x < 14.0 or rect.size.y < 10.0:
		return
	# il nome intero, se no l'ultima parola («locale contatori» → «contatori»); in orizzontale, o in verticale se la
	# stanza è stretta e lunga (o se in orizzontale non ci sta); la scritta più grande che ci sta, se no niente
	var nome: String = st.get("nome", st["id"])
	var parole := nome.split(" ")
	var candidati := [nome]
	for k in range(1, parole.size()):
		var resto := " ".join(parole.slice(k))
		if resto.length() > 2 and not (parole[k].to_lower() in VUOTE) and not parole[k].to_lower().begins_with("dell"):
			candidati.append(resto)
	var prima_verticale := rect.size.y > rect.size.x * 1.8
	var scelta := []
	for testo in candidati:
		for verticale in ([prima_verticale, not prima_verticale]):
			var lungo := rect.size.y if verticale else rect.size.x
			var corto := rect.size.x if verticale else rect.size.y
			for misura in range(15, 8, -1):
				if _ci_sta(testo, lungo, corto, misura):
					scelta = [testo, verticale, lungo, corto, misura]
					break
			if not scelta.is_empty():
				break
		if not scelta.is_empty():
			break
	if scelta.is_empty():
		return
	var testo: String = scelta[0]
	var verticale: bool = scelta[1]
	var lungo: float = scelta[2]
	var misura: int = scelta[4]
	var alto := _font.get_multiline_string_size(testo, HORIZONTAL_ALIGNMENT_CENTER, lungo, misura, 3).y
	var centro := rect.get_center()
	if verticale:
		draw_set_transform(centro, -PI / 2.0)
	else:
		draw_set_transform(centro)
	var base := Vector2(-lungo * 0.5, -alto * 0.5 + _font.get_ascent(misura))
	draw_multiline_string(_font, base, testo, HORIZONTAL_ALIGNMENT_CENTER, lungo, misura, 3, COLORE_SCRITTA)
	draw_set_transform(Vector2.ZERO)


## Ogni parola sta nella larghezza e tutte le righe (al più 3) nell'altezza.
func _ci_sta(testo: String, lungo: float, corto: float, misura: int) -> bool:
	for p in testo.split(" "):
		if _font.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, misura).x > lungo:
			return false
	var dim := _font.get_multiline_string_size(testo, HORIZONTAL_ALIGNMENT_CENTER, lungo, misura, 3)
	return dim.y <= corto + 1.0 and _font.get_multiline_string_size(testo, HORIZONTAL_ALIGNMENT_CENTER, lungo, misura).y <= corto + 1.0


func _personaggio(g: Giocatore, mio: bool) -> void:
	var q := g.pianta()
	var c := a_schermo(q.x, q.y)
	var raggio := maxf(10.0, 0.5 * _scala)
	var colore: Color = COLORI_PERSONAGGI.get(g.personaggio, Color.WHITE)
	if mio:
		var gradi := deg_to_rad(Mondo.gradi_da_rot_y(g.rotation.y))
		var u := Vector2(cos(gradi), sin(gradi))
		var v := Vector2(-u.y, u.x)
		var punta := c + u * raggio * 2.6
		var freccia := PackedVector2Array([punta, c + u * raggio * 0.8 + v * raggio * 0.95, c + u * raggio * 0.8 - v * raggio * 0.95])
		draw_colored_polygon(freccia, COLORE_MURO)
		draw_circle(c, raggio + 6.0, COLORE_MURO)
		draw_circle(c, raggio + 3.5, Color.WHITE)
	draw_circle(c, raggio, colore)
	draw_circle(c, raggio, COLORE_MURO, false, 2.0, true)
	var misura := int(raggio * 1.25)
	var larg := _grassetto.get_string_size(g.personaggio, HORIZONTAL_ALIGNMENT_LEFT, -1, misura).x
	draw_string(_grassetto, c + Vector2(-larg * 0.5, misura * 0.36), g.personaggio, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, COLORE_MURO)
