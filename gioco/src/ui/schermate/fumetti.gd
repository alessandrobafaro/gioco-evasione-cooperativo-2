extends Control
## I fumetti sopra la testa delle persone (Gioco.scena: la frase del rimprovero, «E questo cosa ci fa qui?»): un
## riquadro di carta con il testo a capo e la punta verso la testa, disegnato sopra la scena come i nomi dei compagni
## (nomi.gd), della stessa misura sullo schermo (un po' più piccolo da lontano) e messo dove non copre i nomi.
## Ogni computer li disegna dai nodi del gruppo «scena_fumetti», che Gioco.scena attacca ai corpi di Popolazione (con
## la frase nella meta «testo»). Chi è rimproverato non ha il fumetto: legge la frase nel riquadro del HUD.
## Un fumetto si vede se la telecamera disegna il corpo di chi parla (il suo strato del piano), se gli sta davanti
## ed entro DISTANZA_MAX; sbiadito se fra la telecamera e la testa c'è un muro, come i nomi (con la vista isometrica:
## TelecameraGiocatore.inquadra, occhio_verso, vicinanza).

const Pezzi := preload("res://src/ui/hud/pezzi_hud.gd")
const GRUPPO := "scena_fumetti"
const DISTANZA_MAX := 30.0
const SOPRA := 0.12                    # m sopra la cima della figura (capelli e cappello compresi)
const SOPRA_SENZA := 1.75              # m sopra i piedi, se il corpo non sa quanto è alto
const LARGHEZZA_MAX := 250.0           # px di testo per riga, al massimo
const MARGINE := Vector2(10, 6)        # px fra il bordo del riquadro e il testo
const PUNTA := 12.0                    # px fra la testa e il fondo del riquadro
const BORDO := 8.0                     # px dal bordo dello schermo
const PASSO := 12.0                    # px: gli spostamenti che si provano per non coprire i nomi

var nomi: Node                         # i nomi dei compagni (nomi.gd), da non coprire
var _vista := {}                       # fumetto → [la telecamera disegna il corpo, c'è un muro in mezzo]
var _attesa := 0.0
var _scatola: StyleBoxFlat
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var f := FontVariation.new()
	f.base_font = get_theme_default_font()
	f.variation_embolden = 0.4
	_font = f
	_scatola = StyleBoxFlat.new()
	_scatola.set_border_width_all(2)
	_scatola.set_corner_radius_all(10)
	_scatola.anti_aliasing = true


func _process(dt: float) -> void:
	_attesa -= dt
	# subito anche quando arriva un fumetto nuovo, che se no aspetterebbe il prossimo controllo per farsi vedere
	if _attesa <= 0.0 or get_tree().get_node_count_in_group(GRUPPO) != _vista.size():
		_attesa = 0.2
		_controlla()
	queue_redraw()


## Ogni tanto: per ogni fumetto, la telecamera disegna il corpo di chi parla? C'è un muro in mezzo?
func _controlla() -> void:
	var cam := get_viewport().get_camera_3d()
	_vista.clear()
	if cam == null or not cam.is_inside_tree():
		return
	var spazio := cam.get_world_3d().direct_space_state
	for n in get_tree().get_nodes_in_group(GRUPPO):
		var corpo := n.get_parent() as Node3D
		if corpo == null:
			_vista[n] = [false, false]
			continue
		var disegnato := false
		for gi in corpo.find_children("*", "GeometryInstance3D", true, false):
			if (gi as GeometryInstance3D).is_visible_in_tree() and ((gi as GeometryInstance3D).layers & cam.cull_mask) != 0:
				disegnato = true
				break
		var q := PhysicsRayQueryParameters3D.create(TelecameraGiocatore.occhio_verso(cam, _punto(corpo)), _punto(corpo), Mondo.STRATO_VISTA)
		_vista[n] = [disegnato, not spazio.intersect_ray(q).is_empty()]


## Rifà subito i controlli (per le prove).
func controlla_subito() -> void:
	_controlla()


## Il punto sopra la testa di chi parla, dove arriva la punta.
func _punto(corpo: Node3D) -> Vector3:
	var cima: float = corpo.call("altezza") if corpo.has_method("altezza") else SOPRA_SENZA
	return corpo.global_position + Vector3.UP * (cima + SOPRA)


## I fumetti da disegnare adesso, già messi al loro posto: [{ testo, testa (dove punta), rett, misura, alfa }].
## Uno dopo l'altro: ognuno evita i nomi e i fumetti messi prima.
func disposti(cam: Camera3D) -> Array:
	var fuori: Array = []
	if cam == null or _font == null:
		return fuori
	var occupati: Array[Rect2] = []
	if nomi and nomi.has_method("rettangoli"):
		occupati.assign(nomi.call("rettangoli", cam))
	for n in get_tree().get_nodes_in_group(GRUPPO):
		var d := _disponi(n, cam, occupati)
		if not d.is_empty():
			fuori.append(d)
			occupati.append(d["rett"])
	return fuori


func _disponi(n: Node, cam: Camera3D, occupati: Array[Rect2]) -> Dictionary:
	var corpo := n.get_parent() as Node3D
	var testo := String(n.get_meta("testo", ""))
	var v: Array = _vista.get(n, [false, false])
	if corpo == null or testo == "" or not bool(v[0]) or not corpo.is_visible_in_tree():
		return {}
	var punto := _punto(corpo)
	var d := cam.global_position.distance_to(punto)
	if not TelecameraGiocatore.inquadra(cam, punto) or d > DISTANZA_MAX:
		return {}
	var vicino := TelecameraGiocatore.vicinanza(cam, punto, DISTANZA_MAX)
	var misura := int(lerpf(14.0, 17.0, vicino))
	# righe della stessa lunghezza, non una lunga e l'ultima con una parola
	var una_riga := _font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura).x
	var larg := minf(LARGHEZZA_MAX, ceilf(una_riga / ceilf(una_riga / LARGHEZZA_MAX) * 1.08) + 2.0)
	var dim := _font.get_multiline_string_size(testo, HORIZONTAL_ALIGNMENT_CENTER, larg, misura)
	var misure := Vector2(maxf(dim.x, 40.0), dim.y) + MARGINE * 2.0
	var testa := cam.unproject_position(punto)
	var base := Rect2(testa + Vector2(-misure.x * 0.5, -PUNTA - misure.y), misure)
	# il posto più vicino a quello giusto che non copre i nomi (né i fumetti già messi)
	var meglio := base
	var costo_min := INF
	for dy in [0, 1, 2, 3, 4, 6, 8, 11]:
		for dx in [0, 1, -1, 2, -2, 3, -3, 5, -5, 8, -8, 12, -12]:
			var r := _dentro(Rect2(base.position + Vector2(dx, -dy) * PASSO, misure))
			var costo := _coperto(r, testa, occupati) * 50.0 + absf(r.position.x - base.position.x) + absf(r.position.y - base.position.y) * 1.5
			if costo < costo_min:
				costo_min = costo
				meglio = r
	return {"testo": testo, "testa": testa, "rett": meglio, "larghezza": larg, "misura": misura,
		"alfa": lerpf(0.75, 1.0, vicino) * (0.6 if bool(v[1]) else 1.0)}


## Il riquadro dentro lo schermo.
func _dentro(r: Rect2) -> Rect2:
	var schermo := get_viewport_rect().size
	r.position.x = clampf(r.position.x, BORDO, maxf(BORDO, schermo.x - BORDO - r.size.x))
	r.position.y = clampf(r.position.y, BORDO, maxf(BORDO, schermo.y - BORDO - r.size.y))
	return r


## Quanto (px²) il riquadro e la sua punta coprono quello che c'è già.
func _coperto(r: Rect2, testa: Vector2, occupati: Array[Rect2]) -> float:
	var x := clampf(testa.x, r.position.x + 16.0, r.end.x - 16.0)
	var punta := Rect2(minf(x, testa.x) - 6.0, r.end.y, absf(testa.x - x) + 12.0, maxf(testa.y - r.end.y, 0.0))
	var tot := 0.0
	for o in occupati:
		tot += r.grow(3.0).intersection(o).get_area() + punta.intersection(o).get_area()
	return tot


func _draw() -> void:
	for d in disposti(get_viewport().get_camera_3d()):
		var r: Rect2 = d["rett"]
		var testa: Vector2 = d["testa"]
		var alfa: float = d["alfa"]
		var carta := Color(Pezzi.CARTA, 0.97 * alfa)
		var inchiostro := Color(Pezzi.INCHIOSTRO, alfa)
		_scatola.bg_color = carta
		_scatola.border_color = inchiostro
		draw_style_box(_scatola, r)
		# la punta, dal fondo del riquadro verso la testa (copre il bordo fra i due attacchi)
		var x := clampf(testa.x, r.position.x + 16.0, r.end.x - 16.0)
		var a := Vector2(x - 7.0, r.end.y - 2.0)
		var b := Vector2(x + 7.0, r.end.y - 2.0)
		var p := testa if testa.y > r.end.y + 2.0 else Vector2(x, r.end.y + 8.0)
		draw_colored_polygon(PackedVector2Array([a, b, p]), carta)
		draw_line(a, p, inchiostro, 2.0, true)
		draw_line(b, p, inchiostro, 2.0, true)
		var misura: int = d["misura"]
		var larg: float = d["larghezza"]
		var testo_pos := Vector2(r.get_center().x - larg * 0.5, r.position.y + MARGINE.y + _font.get_ascent(misura))
		draw_multiline_string(_font, testo_pos, String(d["testo"]), HORIZONTAL_ALIGNMENT_CENTER, larg, misura, -1, inchiostro)
