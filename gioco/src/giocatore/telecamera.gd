class_name TelecameraGiocatore
extends Node3D
## La telecamera della vista isometrica: una sola, segue il Giocatore che controllo e passa a un altro quando cambio
## personaggio (Tab). Ortografica, dall'alto e di sbieco, sulle diagonali della pianta: si gira a scatti di 90° (Z e
## X, i dorsali del gamepad, la rotella del mouse premuta), la rotella girata (o la levetta destra) avvicina e
## allontana. Il mouse per il resto non la muove ed è sempre libero (il cursore indica le cose: interazioni/puntatore.gd).
##
## LA ROTELLA PREMUTA: tenendola premuta e trascinando di lato la vista gira di uno scatto ogni PIXEL_SCATTO pixel
## contati da dove la si è premuta, nel verso del trascinamento (VERSO_TRASCINA: a destra come Z, «si prende il mondo e
## lo si gira», come nei programmi di modellazione); tornando al punto di partenza si torna alla vista di partenza.
## Premuta e lasciata senza trascinare (meno di SOGLIA_CLIC pixel in tutto) gira di uno scatto come X. Il movimento in
## alto e in basso non conta.
##
## Come è fatta:
## - la Camera3D sta NEL fuoco (i piedi del personaggio, un po' alzati), con il piano vicino negativo: con una
##   proiezione ortografica si vede lo stesso tutto quello che c'è fra −PROFONDITA e +PROFONDITA lungo la vista. Così
##   tutto quello che Godot misura dalla posizione della telecamera resta misurato dal personaggio: le distanze di
##   disegno degli arredi (visibility_range), le lampade accese (le più vicine, Edificio._aggiorna_luci), le ombre di
##   contatto e i nomi sopra le teste che spariscono da lontano;
## - il piano guardato è quello dei piedi del personaggio (con un po' di isteresi sulle scale, ISTERESI: niente
##   avanti e indietro sul gradino di confine), e c'è anche il fondo del cunicolo (PAVIMENTI). La telecamera lo scrive
##   nel suo meta "piano_vista" (lo legge Visibilita, che decide quali piani disegnare) e mette i parametri globali
##   del taglio (src/stile/taglio.gdshaderinc): taglio_quota = pavimento + Mondo.TAGLIO_ISOMETRICA, sopra si taglia
##   tutto ciò che è edificio o arredo; taglio_tetto è la stessa cosa nelle trombe delle scale e nel montacarichi
##   (taglio_mappa, Scale.maschera_taglio, che mette Edificio), ma contata dai piedi del personaggio se sta più in alto
##   del pavimento: le rampe che sale si vedono fin sopra i suoi piedi, e non di più;
## - le persone non si tagliano (Stile.intero) e i giocatori del piano guardato si vedono anche dietro un muro, come
##   sagoma del loro colore (Stile.sagoma, accesa qui fotogramma per fotogramma: spenta per chi sta su un altro piano).

const GRUPPO := "telecamera_giocatore"
## Gradi sopra l'orizzonte da cui si guarda.
const ELEVAZIONE := 50.0
## L'imbardata della prima delle quattro viste (radianti; 0 vuol dire che si guarda verso −Z, il nord): −45° guarda
## verso nord-est, cioè dalla parte da cui viene il sole, e si vedono le facce illuminate.
const IMBARDATA_INIZIALE := -PI / 4.0
## Quanti metri di mondo ci stanno dall'alto in basso dello schermo (Camera3D.size): da poco più della stanza dove si
## sta a buona parte del piano. Quello iniziale si sceglie nelle opzioni («zoom»).
const ZOOM_MIN := 6.0
const ZOOM_MAX := 30.0
const ZOOM_INIZIALE := 12.0
const PASSO_ZOOM := 1.15              # uno scatto della rotella
const PIXEL_SCATTO := 80.0            # px di trascinamento con la rotella premuta per uno scatto di 90°
const SOGLIA_CLIC := 6.0              # px: muovendosi meno di così la rotella premuta e lasciata è un clic (come X)
## Il verso dello scatto trascinando a destra con la rotella premuta (−1: come Z; +1: come X).
const VERSO_TRASCINA := -1
const ZOOM_LEVETTA := 1.6             # quante volte al secondo, con la levetta destra tutta piegata
const PROFONDITA := 60.0              # m davanti e dietro il fuoco che si disegnano
const ALZA_FUOCO := 0.9               # m sopra i piedi: il centro dello schermo
const RAPIDITA := 9.0                 # 1/s: quanto in fretta il fuoco raggiunge il personaggio
const RAPIDITA_GIRO := 9.0            # 1/s: lo scatto di 90° dura circa un terzo di secondo
const RAPIDITA_ZOOM := 10.0
const PASSAGGIO := 0.6                # s: il passaggio morbido a un altro personaggio non lontano (Tab)
const LONTANO := 25.0                 # m: più lontano di così il passaggio è uno stacco
## I pavimenti che si possono guardare (il fondo del cunicolo e i quattro piani: Stile.PAVIMENTI_TAGLIO) e il piano di
## Visibilita di ciascuno.
const PAVIMENTI: Array[float] = [-5.8, -3.5, 0.0, 3.5, 7.0]
const PIANI_VISTA: Array[String] = ["s", "s", "pt", "p1", "t"]
const SOGLIA := 0.6                   # si guarda il piano di sopra quando i piedi arrivano a tanto sotto il suo pavimento
const ISTERESI := 0.3                 # e si torna a quello di sotto solo tanto più giù
## Guardando il sotterraneo (o il cunicolo) il terreno di fuori sta sopra il taglio e non si disegna: attorno alle
## stanze si vedrebbe il cielo. Lì sotto c'è invece una distesa del colore della terra, a questa quota (sotto il fondo
## del cunicolo: con la vista ortografica la quota non cambia come si vede).
const QUOTA_TERRA := -7.0
const COLORE_TERRA := Color(0.2, 0.18, 0.16)
## Lo strato (CanvasLayer.layer) della grana della carta dello stile fumetto: sopra la scena 3D, sotto i nomi sopra le
## teste (15) e il HUD (20).
const STRATO_CARTA := 14
const _Mondo := preload("res://src/nucleo/mondo.gd")
const _Linee := preload("res://src/stile/linee.gd")
const _SHADER_CARTA := preload("res://src/stile/carta.gdshader")

static var _unica: TelecameraGiocatore

var bersaglio: Giocatore
var camera: Camera3D
## L'imbardata di adesso (radianti, 0: la telecamera guarda verso −Z): quella del movimento (W è l'alto dello schermo).
var imbardata := IMBARDATA_INIZIALE
## Quale delle quattro viste (0–3): l'imbardata voluta è IMBARDATA_INIZIALE + quarto · 90°.
var quarto := 0
## Lo zoom voluto (m di mondo in altezza sullo schermo, fra ZOOM_MIN e ZOOM_MAX).
var zoom := ZOOM_INIZIALE
## Se false non legge tastiera, rotella e gamepad (menu e pagine aperte).
var comandi_attivi := true

var _zoom := ZOOM_INIZIALE            # quello di adesso
var _fuoco := Vector3.ZERO
var _salta := true
var _livello := 2                     # indice in PAVIMENTI del piano guardato
var _passaggio := 0.0                 # s che restano del passaggio a un altro personaggio
var _da := Vector3.ZERO               # da dove è partito il passaggio
var _terra: MeshInstance3D
var _premuta := false                 # la rotella del mouse è premuta (da quando, con i comandi attivi)
var _trascina := 0.0                  # px di lato da dove è stata premuta (a destra positivi)
var _trascina_tutto := 0.0            # px percorsi in tutto da quando è premuta
var _scatti_trascina := 0             # scatti di adesso rispetto alla vista di quando è stata premuta (a destra positivi)
var _mossa := false                   # trascinando ha girato almeno una volta
var _imbardata_sole := NAN            # l'imbardata data a Stile.orienta_sole l'ultima volta
var _linee: MeshInstance3D            # le linee d'inchiostro del fumetto (src/stile/linee.gd), figlie della camera
var _carta: CanvasLayer               # la grana della carta del fumetto (src/stile/carta.gdshader)
var _materiale_carta: ShaderMaterial
var _zoom_linee := -1.0


## La telecamera che segue `g`, se c'è (null altrimenti).
static func di(_g: Node = null) -> TelecameraGiocatore:
	if _unica != null and is_instance_valid(_unica):
		return _unica
	return null


## La telecamera unica: la crea (accanto al giocatore) se non c'è ancora.
static func per(g: Giocatore) -> TelecameraGiocatore:
	var t := di(g)
	if t:
		return t
	t = TelecameraGiocatore.new()
	t.name = "TelecameraGiocatore"
	_unica = t
	var padre := g.get_parent() if g.get_parent() else g
	padre.add_child.call_deferred(t)
	return t


## Lo zoom iniziale scelto nelle opzioni (Stile.opzioni(), «zoom»; ZOOM_INIZIALE se non ci sono).
static func zoom_scelto() -> float:
	var albero := Engine.get_main_loop() as SceneTree
	var stile: Node = albero.root.get_node_or_null(^"Stile") if albero else null
	var o: Node = stile.call("opzioni") if stile and stile.has_method("opzioni") else null
	return clampf(float(o.call("valore", "zoom")), ZOOM_MIN, ZOOM_MAX) if o else ZOOM_INIZIALE


## L'imbardata della vista `q` (0–3).
static func imbardata_di(q: int) -> float:
	return wrapf(IMBARDATA_INIZIALE + posmod(q, 4) * PI * 0.5, -PI, PI)


## La base della telecamera con quell'imbardata: guarda giù di ELEVAZIONE gradi.
static func base_di(imb: float) -> Basis:
	return Basis.from_euler(Vector3(-deg_to_rad(ELEVAZIONE), imb, 0.0))


func _init() -> void:
	top_level = true
	process_priority = 100             # dopo i giocatori: la figura è già al suo posto
	add_to_group(GRUPPO)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = ZOOM_INIZIALE
	camera.near = -PROFONDITA
	camera.far = PROFONDITA
	add_child(camera)
	_terra = MeshInstance3D.new()
	_terra.name = "Terra"
	var piano := PlaneMesh.new()
	piano.size = Vector2.ONE * 4.0 * PROFONDITA
	_terra.mesh = piano
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = COLORE_TERRA
	_terra.material_override = m
	_terra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_terra.top_level = true
	_terra.visible = false
	add_child(_terra)
	zoom = zoom_scelto()
	_zoom = zoom


func _ready() -> void:
	var o := _opzioni()
	if o and o.has_signal("cambiate"):
		o.cambiate.connect(_opzione_cambiata)
	var stile := get_node_or_null(^"/root/Stile")
	if stile and stile.has_signal("stile_cambiato"):
		stile.stile_cambiato.connect(aggiorna_stile)
	aggiorna_stile()
	if bersaglio:
		camera.make_current()


## Le linee d'inchiostro e la grana della carta dello stile fumetto (ARCHITETTURA.md, «Lo stile fumetto»): accese nel
## fumetto (Stile.fumetto()), le linee anche secondo le opzioni «linee», «linee_tremano» e la qualità; mai sul server
## senza schermo. Si chiama da sé quando cambiano lo stile o le opzioni.
func aggiorna_stile() -> void:
	var stile := get_node_or_null(^"/root/Stile")
	var o := _opzioni()
	var fumetto: bool = stile != null and stile.has_method("fumetto") and stile.fumetto()
	var schermo := _Linee.possibili()
	var con_linee := fumetto and schermo and (o == null or bool(o.valore("linee")))
	if con_linee and _linee == null:
		_linee = _Linee.new()
		camera.add_child(_linee)
		_zoom_linee = -1.0
	if _linee:
		_linee.visible = con_linee
		if con_linee:
			var q: int = int(o.qualita().get("linee", 2)) if o else 2
			_linee.imposta(q, o != null and bool(o.valore("linee_tremano")))
	var con_carta := fumetto and schermo
	if con_carta and _carta == null:
		_carta = CanvasLayer.new()
		_carta.name = "Carta"
		_carta.layer = STRATO_CARTA
		var velo := ColorRect.new()
		velo.name = "Grana"
		velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_materiale_carta = ShaderMaterial.new()
		_materiale_carta.shader = _SHADER_CARTA
		velo.material = _materiale_carta
		_carta.add_child(velo)
		add_child(_carta)
	if _carta:
		_carta.visible = con_carta


## Il nodo delle linee d'inchiostro (null se non ci sono mai state).
func linee() -> MeshInstance3D:
	return _linee


## La grana della carta (null se non c'è mai stata).
func carta() -> CanvasLayer:
	return _carta


func _exit_tree() -> void:
	if _unica == self:
		_unica = null
		# niente più taglio: una scena senza la vista isometrica (le prove, le foto) si vede intera
		RenderingServer.global_shader_parameter_set("taglio_quota", 10000.0)
		RenderingServer.global_shader_parameter_set("taglio_tetto", 10000.0)


## Comincia a seguire un altro giocatore: passaggio morbido se è vicino, altrimenti stacco.
func segui(g: Giocatore) -> void:
	var prima := bersaglio
	bersaglio = g
	if g == null:
		return
	if prima == null or not is_instance_valid(prima) or prima == g \
			or prima.global_position.distance_to(g.global_position) > LONTANO:
		salta_al_bersaglio()
	else:
		_passaggio = PASSAGGIO
		_da = _fuoco
	if is_inside_tree():
		camera.make_current()


## Mette subito la telecamera al suo posto sul bersaglio, senza movimenti morbidi (anche il giro e lo zoom).
func salta_al_bersaglio() -> void:
	_salta = true


## Gira la vista di 90°: con verso +1 la telecamera gira attorno al personaggio verso la sua destra (visto da sopra,
## in senso antiorario: guardando a nord passa da sud a est), −1 il contrario. Lo scatto è morbido (RAPIDITA_GIRO) e
## il movimento lo segue subito: W va sempre verso l'alto dello schermo.
func ruota_vista(verso: int) -> void:
	quarto = posmod(quarto + signi(verso), 4)


## L'imbardata voluta (dove arriva lo scatto in corso).
func imbardata_voluta() -> float:
	return imbardata_di(quarto)


## Avvicina (fattore < 1) o allontana (> 1) lo zoom voluto, fra ZOOM_MIN e ZOOM_MAX.
func cambia_zoom(fattore: float) -> void:
	zoom = clampf(zoom * fattore, ZOOM_MIN, ZOOM_MAX)


## Lo zoom di adesso (m di mondo in altezza sullo schermo).
func zoom_attuale() -> float:
	return _zoom


## Il piano che si guarda ("s" anche dal cunicolo, "pt", "p1", "t").
func piano_vista() -> String:
	return PIANI_VISTA[_livello]


## La quota del pavimento che si guarda (anche il fondo del cunicolo).
func quota_vista() -> float:
	return PAVIMENTI[_livello]


## La quota del taglio di adesso (Mondo.TAGLIO_ISOMETRICA sopra il pavimento guardato).
func quota_taglio() -> float:
	return PAVIMENTI[_livello] + _Mondo.TAGLIO_ISOMETRICA


func _unhandled_input(e: InputEvent) -> void:
	if _rotella_premuta(e):
		return
	if not _comandi():
		return
	if e is InputEventMouseButton and e.pressed:
		var b := e as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_WHEEL_UP:
			cambia_zoom(1.0 / PASSO_ZOOM)
		elif b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cambia_zoom(PASSO_ZOOM)
	elif e.is_action_pressed("ruota_vista_destra", false, true):
		ruota_vista(1)
	elif e.is_action_pressed("ruota_vista_sinistra", false, true):
		ruota_vista(-1)
	elif e.is_action_pressed("avvicina", true, true):
		cambia_zoom(1.0 / PASSO_ZOOM)
	elif e.is_action_pressed("allontana", true, true):
		cambia_zoom(PASSO_ZOOM)


## La rotella premuta (vedi «LA ROTELLA PREMUTA»): true se l'evento era suo.
func _rotella_premuta(e: InputEvent) -> bool:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_MIDDLE:
		if e.pressed:
			_premuta = _comandi()
			_trascina = 0.0
			_trascina_tutto = 0.0
			_scatti_trascina = 0
			_mossa = false
		elif _premuta:
			_premuta = false
			if not _mossa and _trascina_tutto < SOGLIA_CLIC and _comandi():
				ruota_vista(1)
		return true
	if e is InputEventMouseMotion and _premuta:
		var m := e as InputEventMouseMotion
		if m.button_mask & MOUSE_BUTTON_MASK_MIDDLE == 0 or not _comandi():
			_premuta = false             # lasciata fuori dalla finestra, o si è aperto un menu: niente clic
			return false
		_trascina_tutto += m.relative.length()
		_trascina += m.relative.x
		var voluti := int(_trascina / PIXEL_SCATTO)      # verso lo zero: uno scatto ogni PIXEL_SCATTO pixel interi
		while _scatti_trascina != voluti:
			var s := signi(voluti - _scatti_trascina)
			ruota_vista(s * VERSO_TRASCINA)
			_scatti_trascina += s
			_mossa = true
	return false


func _comandi() -> bool:
	return comandi_attivi and bersaglio != null and is_instance_valid(bersaglio) and bersaglio.comandi_attivi


func _process(dt: float) -> void:
	if bersaglio == null or not is_instance_valid(bersaglio) or not bersaglio.is_inside_tree():
		return
	if not camera.current:
		camera.make_current()
	if _comandi():
		var ly := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		if absf(ly) > 0.2:
			cambia_zoom(pow(ZOOM_LEVETTA, ly * dt))
	aggiorna(dt)


## Un passo della telecamera (lo chiama _process; le prove lo chiamano a mano).
func aggiorna(dt: float) -> void:
	var g := bersaglio
	var piedi := g.figura().global_position if g.figura() else g.global_position
	var voluto := piedi + Vector3.UP * ALZA_FUOCO
	var imb_voluta := imbardata_voluta()
	if _salta:
		_fuoco = voluto
		imbardata = imb_voluta
		_zoom = zoom
		_passaggio = 0.0
	else:
		if _passaggio > 0.0:
			# il passaggio a un altro personaggio: dal punto di prima a lui, piano all'inizio e alla fine
			_passaggio = maxf(0.0, _passaggio - dt)
			_fuoco = _da.lerp(voluto, smoothstep(0.0, 1.0, 1.0 - _passaggio / PASSAGGIO))
		else:
			_fuoco = _fuoco.lerp(voluto, 1.0 - exp(-dt * RAPIDITA))
		imbardata = lerp_angle(imbardata, imb_voluta, 1.0 - exp(-dt * RAPIDITA_GIRO))
		if absf(angle_difference(imbardata, imb_voluta)) < 0.002:
			imbardata = imb_voluta
		_zoom = lerpf(_zoom, zoom, 1.0 - exp(-dt * RAPIDITA_ZOOM))
	_salta = false
	imbardata = wrapf(imbardata, -PI, PI)
	global_position = _fuoco
	global_basis = Basis.IDENTITY
	camera.position = Vector3.ZERO
	camera.basis = base_di(imbardata)
	camera.size = _zoom
	_aggiorna_livello(g.global_position.y)
	_metti_taglio(g.global_position.y)
	_aggiorna_sagome()
	if imbardata != _imbardata_sole:
		# nel fumetto il sole gira con la vista (Stile.orienta_sole)
		_imbardata_sole = imbardata
		var stile := get_node_or_null(^"/root/Stile")
		if stile and stile.has_method("orienta_sole"):
			stile.orienta_sole(imbardata)
	if _linee and _linee.visible and _zoom != _zoom_linee:
		_zoom_linee = _zoom
		_linee.zoom(_zoom)
	if _carta and _carta.visible and camera.is_inside_tree():
		# la grana va con il mondo: dove cade la sua origine sullo schermo, in frazioni dello schermo
		var vista := get_viewport().get_visible_rect().size
		_materiale_carta.set_shader_parameter("ancora", camera.unproject_position(Vector3.ZERO) / vista)
	_terra.visible = PIANI_VISTA[_livello] == "s"
	_terra.global_position = Vector3(_fuoco.x, QUOTA_TERRA, _fuoco.z)


## Il piano guardato, dai piedi del corpo (non della figura: è quello delle regole), con l'isteresi.
func _aggiorna_livello(y: float) -> void:
	var i := clampi(_livello, 0, PAVIMENTI.size() - 1)
	while i + 1 < PAVIMENTI.size() and y >= PAVIMENTI[i + 1] - SOGLIA:
		i += 1
	while i > 0 and y < PAVIMENTI[i] - SOGLIA - ISTERESI:
		i -= 1
	_livello = i
	camera.set_meta("piano_vista", PIANI_VISTA[i])
	camera.set_meta("quota_vista", PAVIMENTI[i])


func _metti_taglio(piedi: float) -> void:
	var q := PAVIMENTI[_livello]
	RenderingServer.global_shader_parameter_set("taglio_quota", q + _Mondo.TAGLIO_ISOMETRICA)
	RenderingServer.global_shader_parameter_set("taglio_tetto", maxf(q, piedi) + _Mondo.TAGLIO_ISOMETRICA)


## La sagoma dei giocatori dietro i muri: accesa per chi sta sul piano guardato.
func _aggiorna_sagome() -> void:
	var stile := get_node_or_null(^"/root/Stile")
	if stile == null or not stile.has_method("sagoma"):
		return
	for n in get_tree().get_nodes_in_group(Giocatore.GRUPPO):
		var g := n as Giocatore
		if g == null or not g.is_inside_tree():
			continue
		var s: ShaderMaterial = stile.sagoma(g.colore())
		var su := livello_di(g.global_position.y) == _livello
		if s.get_shader_parameter("attiva") != su:
			s.set_shader_parameter("attiva", su)


## Per chi disegna sopra la scena (nomi, fumetti): il punto `p` è nell'inquadratura di `cam`? Per la telecamera
## ortografica della vista isometrica, che ha il fuoco in mezzo alla scena, is_position_behind non dice niente.
static func inquadra(cam: Camera3D, p: Vector3) -> bool:
	if cam.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return cam.is_position_in_frustum(p)
	return not cam.is_position_behind(p)


## Da dove tirare il raggio «c'è qualcosa in mezzo?» verso il punto `p` visto da `cam`: per la vista isometrica il
## punto della retta di vista che arriva a `p` alla quota del taglio (sopra non si disegna niente che lo possa coprire:
## da lì in giù il raggio incontra solo quello che si vede); per le altre telecamere la telecamera.
static func occhio_verso(cam: Camera3D, p: Vector3) -> Vector3:
	if cam.projection != Camera3D.PROJECTION_ORTHOGONAL or not cam.has_meta("quota_vista"):
		return cam.global_position
	var dir := -cam.global_basis.z
	var taglio := float(cam.get_meta("quota_vista")) + _Mondo.TAGLIO_ISOMETRICA
	if dir.y > -0.05 or p.y >= taglio:
		return p
	return p - dir * ((taglio - p.y) / -dir.y)


## Quanto «vicino» si vede il punto `p` (1 vicino, 0 lontano), per la grandezza dei nomi e dei fumetti: con la vista
## isometrica conta lo zoom (tutto è della stessa misura), con le altre telecamere la distanza (da 4 m a `lontano`).
static func vicinanza(cam: Camera3D, p: Vector3, lontano: float) -> float:
	if cam.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return clampf(1.0 - (cam.size - ZOOM_INIZIALE) / (ZOOM_MAX - ZOOM_INIZIALE), 0.0, 1.0)
	return clampf(1.0 - (cam.global_position.distance_to(p) - 4.0) / (lontano - 4.0), 0.0, 1.0)


## L'indice in PAVIMENTI del pavimento su cui sta chi ha i piedi a quota `y` (senza isteresi).
static func livello_di(y: float) -> int:
	var i := 0
	while i + 1 < PAVIMENTI.size() and y >= PAVIMENTI[i + 1] - SOGLIA:
		i += 1
	return i


func _opzioni() -> Node:
	var stile := get_node_or_null(^"/root/Stile")
	return stile.call("opzioni") if stile and stile.has_method("opzioni") else null


func _opzione_cambiata(chiave: String) -> void:
	if chiave == "zoom":
		zoom = zoom_scelto()
	if chiave in ["linee", "linee_tremano", "qualita"]:
		aggiorna_stile()
