extends Control
## I nomi sopra la testa dei compagni: la lettera del personaggio con il suo colore e il nome di chi lo gioca («libero»
## se non lo controlla nessuno). Più piccoli e più tenui da lontano; sbiaditi se un muro è in mezzo; niente oltre
## DISTANZA_MAX, alle spalle della telecamera o per chi è già fuori sulla strada.
## Un compagno su un altro piano (Giocatore.piano(), rispetto al mio personaggio) ha il nome solo se lo si vede davvero
## (dal vuoto della sala comune, dal cortile, lungo una scala): attraverso un solaio, o un muro di un altro piano, no.
## I nomi si disegnano sopra la scena, quindi gli strati dei piani (Visibilita) non li nascondono: lo si fa qui.
## Con la vista isometrica (telecamera ortografica col fuoco sul mio personaggio) «davanti» vuol dire nell'inquadratura,
## il raggio per i muri parte dalla quota del taglio sulla retta di vista (sopra non c'è niente che si veda) e la
## grandezza va con lo zoom: TelecameraGiocatore.inquadra, occhio_verso, vicinanza.

const Tema := preload("res://src/ui/menu/tema_menu.gd")
const DISTANZA_MAX := 40.0
const SOPRA := 0.13                            # metri sopra la cima della figura (capelli e cappello compresi)
const SOPRA_SENZA := 2.05 * Giocatore.STATURA  # metri sopra i piedi, se la figura non c'è ancora
const SPALLE := 1.5 * Giocatore.STATURA        # il punto del corpo che si guarda per i muri in mezzo, se non c'è la figura
const COLORI := Giocatore.COLORI

var _grassetto: FontVariation
var _vista := {}                       # personaggio → c'è un muro in mezzo (aggiornato ogni tanto)
var _attesa := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grassetto = FontVariation.new()
	_grassetto.base_font = get_theme_default_font()
	_grassetto.variation_embolden = 0.7


func _process(dt: float) -> void:
	_attesa -= dt
	if _attesa <= 0.0:
		_attesa = 0.2
		_controlla_muri()
	queue_redraw()


func _controlla_muri() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not cam.is_inside_tree():
		return
	var spazio := cam.get_world_3d().direct_space_state
	for g in Gioco.giocatori():
		var occhi := g.global_position + Vector3.UP * _occhi(g)
		var q := PhysicsRayQueryParameters3D.create(TelecameraGiocatore.occhio_verso(cam, occhi), occhi, Mondo.STRATO_VISTA)
		_vista[g.personaggio] = not spazio.intersect_ray(q).is_empty()


## Dove va il nome di `g`, in metri sopra i suoi piedi: poco sopra la cima della sua figura (le figure sono alte fra
## 1,25 e 1,72 m nel mondo, cappelli compresi).
func sopra(g: Giocatore) -> float:
	var f: Personaggio = g.figura()
	return f.altezza() + SOPRA if f and f.aspetto != "" else SOPRA_SENZA


## Il punto della figura che si guarda per i muri in mezzo: gli occhi.
func _occhi(g: Giocatore) -> float:
	var f: Personaggio = g.figura()
	return f.misura(Personaggio.OCCHI) if f and f.aspetto != "" else SPALLE


## Si disegna il nome di `g`? Non è il mio personaggio né è già fuori, sta davanti alla telecamera entro DISTANZA_MAX,
## e se è su un altro piano l'ultimo controllo (ogni 0,2 s) l'ha visto senza niente in mezzo, né solai né muri.
func si_vede(g: Giocatore, cam: Camera3D) -> bool:
	var mio := Gioco.mio()
	var p := g.personaggio
	if p == mio or (Gioco.giornata and p in Gioco.giornata.fuori()):
		return false
	var io: Giocatore = Gioco.giocatore(mio) if mio != "" else null
	var mio_piano: String = io.piano() if io else Mondo.piano_di(cam.global_position.y - 1.0)
	if g.piano() != mio_piano and (not _vista.has(p) or _vista[p]):
		return false
	# la vista isometrica non disegna i piani sopra quello che si guarda
	if cam.has_meta("piano_vista") and float(Mondo.QUOTA.get(g.piano(), 0.0)) > float(Mondo.QUOTA.get(String(cam.get_meta("piano_vista")), 0.0)):
		return false
	var punto := g.global_position + Vector3.UP * sopra(g)
	return TelecameraGiocatore.inquadra(cam, punto) and cam.global_position.distance_to(punto) <= DISTANZA_MAX


## Rifà subito il controllo dei muri (per le prove).
func controlla_subito() -> void:
	_controlla_muri()


## Dove stanno sullo schermo i nomi che si disegnano adesso (pallino e contorno compresi): i fumetti (fumetti.gd) li
## evitano.
func rettangoli(cam: Camera3D) -> Array[Rect2]:
	var r: Array[Rect2] = []
	for g in Gioco.giocatori():
		var e := _etichetta(g, cam)
		if not e.is_empty():
			r.append(e["rett"])
	return r


## Il nome di `g` com'è da disegnare ({} se non si disegna): base della scritta, testo, misura, trasparenza, colore,
## e il rettangolo che occupa.
func _etichetta(g: Giocatore, cam: Camera3D) -> Dictionary:
	var p := g.personaggio
	if _grassetto == null or not si_vede(g, cam):
		return {}
	var punto := g.global_position + Vector3.UP * sopra(g)
	var s := cam.unproject_position(punto)
	var vicino := TelecameraGiocatore.vicinanza(cam, punto, DISTANZA_MAX)
	var misura := int(lerpf(15.0, 21.0, vicino))
	var chi := Rete.peer_di(p)
	var nome := "libero" if chi == 0 else Rete.nome_di(chi)
	var testo := "%s · %s" % [p, nome] if nome != "" else p
	var larg := _grassetto.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura).x
	var base := s + Vector2(-larg * 0.5 + 8.0, 0)
	var raggio := misura * 0.33
	var sinistra := base.x - 14.0 - raggio - 3.0
	var rett := Rect2(sinistra, base.y - misura * 0.95, base.x + larg + 3.0 - sinistra, misura * 1.25)
	return {"base": base, "testo": testo, "misura": misura, "rett": rett, "colore": COLORI.get(p, Tema.ACCENTO),
		"alfa": lerpf(0.55, 1.0, vicino) * (0.55 if _vista.get(p, false) else 1.0)}


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for g in Gioco.giocatori():
		var e := _etichetta(g, cam)
		if e.is_empty():
			continue
		var base: Vector2 = e["base"]
		var misura: int = e["misura"]
		var alfa: float = e["alfa"]
		var testo: String = e["testo"]
		draw_circle(base + Vector2(-14.0, -misura * 0.34), misura * 0.33, Color(e["colore"], alfa))
		draw_circle(base + Vector2(-14.0, -misura * 0.34), misura * 0.33, Color(0.1, 0.12, 0.16, alfa), false, 2.0, true)
		draw_string_outline(_grassetto, base, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, 6, Color(0.08, 0.1, 0.14, 0.85 * alfa))
		draw_string(_grassetto, base, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, Color(Tema.TESTO, alfa))
