extends Control
## L'indicatore dello sguardo, in alto a destra: un occhio e una barra. Vuoto: l'occhio è chiuso e tenue. Si riempie:
## l'occhio si apre, giallo, e la barra cresce. Pieno: rosso (allarme), arancio (richiamo) o ambra (rimprovero, anche
## quello che rimanda al posto di lavoro: gravità «lavoro»), con il
## perché scritto sotto («Sei in un luogo vietato: …», «Il piede di porco si tiene in mano solo in officina»). Durante un
## richiamo, una perquisizione o un rimprovero lo dice (il rimprovero con il suo perché e la conseguenza). Legge Gioco.sguardo.indicatore(personaggio) (lo stato "sguardo/<P>" che manda il server) del
## personaggio che controllo.

const Tema := preload("res://src/ui/menu/tema_menu.gd")
const LARGHEZZA := 360.0
const ALTEZZA_BASE := 92.0
const MARGINE := 22.0
const OCCHIO := 30.0                  # mezza larghezza dell'occhio
const AMBRA := Color("e6b43c")        # il rimprovero: più leggero del richiamo

var livello := 0.0                    # quello mostrato (va verso quello dello stato, morbido)
var info: Dictionary = {}
var _pulsa := 0.0
var _font: Font
var _grassetto: FontVariation


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = get_theme_default_font()
	_grassetto = FontVariation.new()
	_grassetto.base_font = _font
	_grassetto.variation_embolden = 0.8


func _process(dt: float) -> void:
	var p := Gioco.mio()
	var nuovo: Dictionary = Gioco.sguardo.indicatore(p) if (Gioco.sguardo and p != "") else {}
	visible = p != "" and Gioco.sguardo != null
	var obiettivo := float(nuovo.get("livello", 0.0))
	livello = move_toward(livello, obiettivo, dt * 2.5)
	_pulsa += dt
	if nuovo != info or livello != obiettivo or _pieno():
		info = nuovo
		queue_redraw()


func _pieno() -> bool:
	return livello >= 0.999 and info.get("gravita", "") != ""


func _colore() -> Color:
	if info.get("fase", "") == "perquisizione" or info.get("fase", "") == "richiamo":
		return Color("f08a3c")
	if info.get("fase", "") == "rimprovero":
		return AMBRA
	if _pieno():
		match info.get("gravita", ""):
			"allarme":
				return Tema.ROSSO.darkened(0.05)
			"rimprovero", "lavoro":
				return AMBRA
		return Color("f08a3c")
	if livello > 0.01:
		return Tema.GIALLO
	return Tema.TENUE.darkened(0.25)


func _draw() -> void:
	var w := LARGHEZZA
	var testo_sotto := _testo_sotto()
	var righe := 0 if testo_sotto == "" else clampi(ceili(_font.get_string_size(testo_sotto, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x * 1.08 / (w - 40)), 1, 3)
	var h := ALTEZZA_BASE + righe * 22.0
	var r := Rect2(size.x - w - MARGINE, MARGINE, w, h)
	var c := _colore()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(Tema.SFONDO, 0.86)
	fondo.border_color = c if livello > 0.01 or info.get("fase", "") != "" else Color(Tema.BORDO, 0.9)
	fondo.set_border_width_all(3 if _pieno() else 2)
	fondo.set_corner_radius_all(14)
	fondo.anti_aliasing = true
	draw_style_box(fondo, r)
	# l'occhio
	var centro := r.position + Vector2(20 + OCCHIO, 46)
	var apertura := 0.18 + 0.82 * clampf(livello * 1.4, 0.0, 1.0)
	if info.get("fase", "") != "":
		apertura = 1.0
	_occhio(centro, apertura, c)
	# titolo e barra
	var x0 := centro.x + OCCHIO + 18
	var titolo := _titolo()
	draw_string(_grassetto, Vector2(x0, r.position.y + 36), titolo, HORIZONTAL_ALIGNMENT_LEFT, r.end.x - x0 - 14, 22, Tema.TESTO)
	var barra := Rect2(x0, r.position.y + 52, r.end.x - x0 - 18, 14)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Tema.RIQUADRO, 1.0)
	sb.border_color = Tema.BORDO
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(7)
	draw_style_box(sb, barra)
	if livello > 0.01:
		var pieno := barra
		pieno.size.x = maxf(14.0, barra.size.x * clampf(livello, 0.0, 1.0))
		var sp := StyleBoxFlat.new()
		sp.bg_color = c
		sp.set_corner_radius_all(7)
		if _pieno():
			sp.bg_color = c.lerp(Color.WHITE, 0.25 * (0.5 + 0.5 * sin(_pulsa * 9.0)))
		draw_style_box(sp, pieno)
	# il perché
	if testo_sotto != "":
		var colore_testo := Tema.TESTO if _pieno() or info.get("fase", "") != "" else Tema.TENUE
		draw_multiline_string(_font, Vector2(r.position.x + 18, r.position.y + ALTEZZA_BASE + 4), testo_sotto,
			HORIZONTAL_ALIGNMENT_LEFT, w - 36, 17, 3, colore_testo)


func _titolo() -> String:
	match info.get("fase", ""):
		"richiamo":
			return "Un agente ti raggiunge"
		"perquisizione":
			return "Perquisizione"
		"rimprovero":
			return "Rimprovero"
	if _pieno():
		return "Allarme!" if info.get("gravita", "") == "allarme" else "Ti hanno visto!"
	if livello > 0.01:
		return "Ti stanno guardando…"
	return "Nessuno ti nota"


func _testo_sotto() -> String:
	var m := String(info.get("motivo", ""))
	if info.get("fase", "") == "perquisizione":
		return "Resta fermo: ti stanno perquisendo."
	if info.get("fase", "") == "richiamo":
		return "Fermati e lasciati perquisire: corre più di te, e se scappi è allarme."
	if info.get("fase", "") == "rimprovero":
		if info.get("gravita", "") == "lavoro":
			return (m + ". " if m != "" else "") + "Torni al tuo posto di lavoro, e quello che hai spostato torna a posto."
		return (m + ". " if m != "" else "") + "Torni in cella, e quello che hai spostato torna a posto."
	if livello > 0.01 and m != "":
		return m
	return ""


## Un occhio a mandorla: `apertura` 0 chiuso (una riga), 1 tutto aperto, con la pupilla.
func _occhio(c: Vector2, apertura: float, colore: Color) -> void:
	var punti := PackedVector2Array()
	var n := 18
	var alto := 20.0 * apertura
	for i in n + 1:
		var t := float(i) / n
		var x := lerpf(-OCCHIO, OCCHIO, t)
		punti.append(c + Vector2(x, -alto * sin(t * PI)))
	for i in range(n - 1, 0, -1):
		var t := float(i) / n
		var x := lerpf(-OCCHIO, OCCHIO, t)
		punti.append(c + Vector2(x, alto * sin(t * PI)))
	if apertura > 0.25:
		draw_colored_polygon(punti, Color(Tema.TESTO, 0.95))
		var raggio := minf(alto * 0.78, 13.0)
		draw_circle(c, raggio, colore)
		draw_circle(c, raggio * 0.45, Tema.SFONDO)
		draw_circle(c + Vector2(-raggio * 0.3, -raggio * 0.35), raggio * 0.18, Color(1, 1, 1, 0.9))
	var bordo := punti.duplicate()
	bordo.append(punti[0])
	draw_polyline(bordo, colore, 3.0, true)
	if apertura <= 0.25:
		# ciglia dell'occhio chiuso
		for k in [-0.55, 0.0, 0.55]:
			var base := c + Vector2(OCCHIO * k, 3.0)
			draw_line(base, base + Vector2(OCCHIO * k * 0.25, 8.0), colore, 3.0, true)
