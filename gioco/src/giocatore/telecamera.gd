class_name TelecameraGiocatore
extends Node3D
## La telecamera in terza persona: una sola, segue il Giocatore che controllo e passa a un altro quando cambio
## personaggio. Gira con il mouse (catturato), la rotella avvicina e allontana, Esc (pausa) libera il mouse e un clic
## lo riprende.
##
## Pensata per gli spazi stretti del carcere (celle 3,5 × 3,8 m, corridoi da 2,4 m, soffitti a 3,2 m):
## - una sfera (SONDA) sta lontana dai muri: se un muro la spinge, la telecamera si avvicina in fretta ma morbida;
##   una più piccola (SONDA_MINIMA, ci sta il piano vicino della camera) non ci entra mai, e lì si avvicina di colpo;
## - la stessa sfera guarda anche dove sarà il braccio fra un attimo (mouse che gira, personaggio che cammina): così
##   l'avvicinamento comincia prima ed è quasi sempre morbido; si torna indietro solo dopo una pausa e piano, così
##   passando accanto a uno stipite non fa su e giù;
## - sotto un soffitto basso la telecamera scende invece di avvicinarsi (guarda più orizzontale); lo stesso quando il
##   braccio passa per una porta (l'architrave è alto come quello vero, Mondo.SCALA_ALTEZZE): scende quanto basta per
##   passarci sotto invece di farsi spingere addosso al personaggio (_sopra_architravi);
## - la spalla (la telecamera sta un po' a destra) si stringe contro un muro;
## - quando è addosso al personaggio lo sfuma, e sfuma anche gli arredi che stanno fra lei e il personaggio; in
##   compatibility (niente trasparenza per istanza) il personaggio sparisce, già a un passo dalla testa (NASCONDI_SOTTO);
## - le sonde vedono anche quello che pende dai soffitti (condotti, ventole, controsoffitti, plafoniere, bocchette …:
##   Mondo.STRATO_TELECAMERA, scatole che nient'altro vede): sotto un condotto la telecamera scende come sotto un
##   solaio basso, e niente del soffitto resta fra lei e il personaggio. Una plafoniera attaccata al soffitto (pende
##   meno di SOTTO_SOFFITTO − SONDA) non conta come soffitto più basso: la sfera, tenuta sotto il soffitto, non la
##   tocca comunque, e passandoci sotto la telecamera non fa su e giù.

const GRUPPO := "telecamera_giocatore"
# Le misure legate al corpo (distanze, spalla, sfumatura) vanno con la statura di gioco (Mondo.STATURA_GIOCO); il
# perno guarda gli occhi della figura che si vede (Giocatore.altezza_sguardo(), aspetto per aspetto). Sonde e soffitti
# sono misure dell'edificio e restano quelle.
const STATURA := Giocatore.STATURA
const DISTANZA_MIN := 0.9 * STATURA
const DISTANZA_MAX := 4.5 * STATURA
const DISTANZA_INIZIALE := 2.6 * STATURA
const PASSO_ROTELLA := 0.3 * STATURA
const BECCHEGGIO_MIN := -1.2           # rad: guardare in giù (≈ −69°)
const BECCHEGGIO_MAX := 0.5            # rad: guardare in su (≈ +29°)
const SPALLA := 0.35 * STATURA         # m a destra del personaggio
const SPAZIO_SPALLA := 0.5             # m liberi che la spalla lascia a destra del braccio (vedi aggiorna)
const SONDA := 0.16                    # raggio della sfera che la telecamera tiene lontana dai muri
const SONDA_MINIMA := 0.09             # e quella che non entra mai nei muri (il piano vicino della camera ci sta)
const SOTTO_SOFFITTO := 0.32           # distanza dal soffitto (con la SONDA passa sotto i neon, che pendono 14,5 cm)
const SENSIBILITA := 0.0025            # rad per pixel di mouse (per la sensibilità scelta nelle opzioni)
const SENSIBILITA_LEVETTA := 2.6       # rad/s con la levetta destra del gamepad tutta piegata
const SFUMA_DA := 0.85 * STATURA      # m fra telecamera e corpo: da qui il personaggio comincia a sfumare
const SFUMA_A := 0.4 * STATURA         # m: qui è quasi invisibile
## In compatibility la figura non sfuma (niente trasparenza per istanza: Giocatore._applica_sfumatura) e la testa
## grande delle figurine, con la telecamera a un passo, copre mezza scena (in cella, contro un muro): la figura sparisce
## quando la telecamera è più vicina di tanto agli occhi, e torna oltre RIAPPARE_OLTRE (così al limite non lampeggia).
const NASCONDI_SOTTO := 1.2 * STATURA
const RIAPPARE_OLTRE := 1.4 * STATURA
const PIEDI_CORPO := 0.3 * STATURA     # l'asse del corpo per la sfumatura: da qui sopra i piedi…
const SOPRA_OCCHI := 0.15 * STATURA    # …fino a tanto sopra gli occhi
const PETTO := 1.5 * STATURA           # all'altezza delle spalle: due giocatori si vedono? (passaggio morbido)
const VITA := 0.9 * STATURA            # e della vita: gli arredi che coprono il corpo si sfumano
const ANTICIPO := 0.25                 # s: la sonda guarda anche dove sarà il braccio girato dal mouse fra questo tempo
const ANTICIPO_MOTO := 0.45            # s: ... e dove sarà portato dal personaggio che cammina
const OSTACOLI := 1 | 64               # quello che le sonde evitano: Mondo.STRATO_MONDO | Mondo.STRATO_TELECAMERA

static var _unica: TelecameraGiocatore

var bersaglio: Giocatore
var camera: Camera3D
var imbardata := 0.0                   # rad, attorno a Y (0: la telecamera guarda verso −Z)
var beccheggio := -0.35                # rad, negativo guarda in giù
var distanza := DISTANZA_INIZIALE      # quella voluta (rotella)
## Se false non legge mouse e gamepad (menu aperti). La cattura del mouse la gestisce cattura_mouse().
var comandi_attivi := true

var _dist := DISTANZA_INIZIALE         # quella attuale
var _perno := Vector3.ZERO
var _spalla := SPALLA
var _libero_da := 0.0                  # da quanto la distanza voluta non è più accorciata da un ostacolo
var _passaggio := 0.0                  # s di passaggio morbido a un altro personaggio
var _salta := true
var _sonda := SphereShape3D.new()
var _sonda_minima := SphereShape3D.new()
var _sfumati: Dictionary = {}          # GeometryInstance3D → true
var _conta_ostacoli := 0.0
var _imbardata_prima := 0.0
var _beccheggio_prima := 0.0
var _vel_imbardata := 0.0
var _vel_beccheggio := 0.0
var _vel_perno := Vector3.ZERO
var _vel_dist := 0.0
var _sopra := -1.0                     # spazio libero sopra il braccio (smussato)
var _vani: Array = []                  # le porte: [centro a terra, asse del muro, mezza luce, quota dell'architrave]
var _perno_prima := Vector3.ZERO
var _nascosta := false                 # compatibility: la figura è nascosta perché la telecamera le sta addosso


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


func _init() -> void:
	top_level = true
	process_priority = 100             # dopo i giocatori: la figura è già al suo posto
	add_to_group(GRUPPO)
	_sonda.radius = SONDA
	_sonda_minima.radius = SONDA_MINIMA
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 70.0
	camera.near = 0.05
	camera.far = 300.0
	add_child(camera)


func _ready() -> void:
	if bersaglio:
		camera.make_current()


func _exit_tree() -> void:
	_ripristina_ostacoli({})
	if _unica == self:
		_unica = null


## Comincia a seguire un altro giocatore: passaggio morbido se è vicino e si vede, altrimenti stacco.
func segui(g: Giocatore) -> void:
	var prima := bersaglio
	if prima and is_instance_valid(prima) and prima != g:
		prima.imposta_sfumatura(0.0)
	bersaglio = g
	if g == null:
		return
	if prima == null or not is_instance_valid(prima) or prima == g:
		imbardata = g.rotation.y
		salta_al_bersaglio()
	elif prima.global_position.distance_to(g.global_position) > 8.0 or not _si_vedono(prima, g):
		imbardata = g.rotation.y
		salta_al_bersaglio()
	else:
		_passaggio = 0.7
	if is_inside_tree():
		camera.make_current()
	cattura_mouse(true)


## Il moltiplicatore della sensibilità scelto nelle opzioni (Stile.opzioni(), «sensibilita»; 1 se non ci sono).
static func sensibilita() -> float:
	var albero := Engine.get_main_loop() as SceneTree
	var stile: Node = albero.root.get_node_or_null(^"Stile") if albero else null
	var o: Node = stile.call("opzioni") if stile and stile.has_method("opzioni") else null
	return float(o.call("valore", "sensibilita")) if o else 1.0


## Mette subito la telecamera al suo posto dietro il bersaglio, senza movimenti morbidi.
func salta_al_bersaglio() -> void:
	_salta = true


## Gira la telecamera (radianti): positivo a sinistra e in su.
func ruota(d_imbardata: float, d_beccheggio: float) -> void:
	imbardata = wrapf(imbardata + d_imbardata, -PI, PI)
	beccheggio = clampf(beccheggio + d_beccheggio, BECCHEGGIO_MIN, BECCHEGGIO_MAX)


## Cattura (gioco) o libera (menu, pausa) il mouse.
func cattura_mouse(si: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if si else Input.MOUSE_MODE_VISIBLE


func _unhandled_input(e: InputEvent) -> void:
	if bersaglio == null or not comandi_attivi:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := e as InputEventMouseMotion
		var k := SENSIBILITA * sensibilita()
		ruota(-m.relative.x * k, -m.relative.y * k)
	elif e is InputEventMouseButton and e.pressed:
		var b := e as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_WHEEL_UP:
			distanza = maxf(DISTANZA_MIN, distanza - 0.3)
		elif b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distanza = minf(DISTANZA_MAX, distanza + 0.3)
		elif b.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			cattura_mouse(true)
	elif e.is_action_pressed("pausa"):
		cattura_mouse(false)


func _process(dt: float) -> void:
	if bersaglio == null or not is_instance_valid(bersaglio) or not bersaglio.is_inside_tree():
		return
	if not camera.current:
		camera.make_current()
	if comandi_attivi:
		var lx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
		var ly := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		if absf(lx) > 0.15 or absf(ly) > 0.15:
			var k := SENSIBILITA_LEVETTA * sensibilita() * dt
			ruota(-lx * k, -ly * k * 0.6)
	aggiorna(dt)


## Un passo della telecamera (lo chiama _process; le prove lo chiamano a mano).
func aggiorna(dt: float) -> void:
	var g := bersaglio
	var su := Vector3.UP
	var occhi := g.altezza_sguardo()                           # gli occhi della figura che si vede
	var testa_vera := g.global_position + su * occhi           # sempre dentro la capsula: è nello spazio libero
	var testa := g.figura().global_position + su * occhi       # quella disegnata (interpolata, gradini morbidi)
	if _salta:
		_perno = testa
	else:
		var k_o := 1.0 - exp(-dt * (5.0 if _passaggio > 0.0 else 20.0))
		var k_v := 1.0 - exp(-dt * (5.0 if _passaggio > 0.0 else 10.0))
		_perno = Vector3(lerpf(_perno.x, testa.x, k_o), lerpf(_perno.y, testa.y, k_v), lerpf(_perno.z, testa.z, k_o))
	_passaggio = maxf(0.0, _passaggio - dt)
	if _salta:
		_vel_perno = Vector3.ZERO
	elif dt > 0.0:
		_vel_perno = _vel_perno.lerp((_perno - _perno_prima) / dt, 1.0 - exp(-dt * 8.0))
	_perno_prima = _perno
	# il perno deve stare nello spazio libero: lo si raggiunge dalla testa vera
	var base := testa_vera.lerp(_perno, maxf(0.0, _frazione_libera(testa_vera, _perno, _sonda)))
	# quanto in fretta gira (per prevedere dove sarà fra ANTICIPO secondi)
	if _salta:
		_vel_imbardata = 0.0
		_vel_beccheggio = 0.0
	elif dt > 0.0:
		_vel_imbardata = lerpf(_vel_imbardata, wrapf(imbardata - _imbardata_prima, -PI, PI) / dt, 1.0 - exp(-dt * 12.0))
		_vel_beccheggio = lerpf(_vel_beccheggio, (beccheggio - _beccheggio_prima) / dt, 1.0 - exp(-dt * 12.0))
	_imbardata_prima = imbardata
	_beccheggio_prima = beccheggio
	var orbita := Basis.from_euler(Vector3(beccheggio, imbardata, 0.0))
	var destra := orbita.x.slide(su).normalized()
	# spalla: a destra, ma solo se a destra c'è spazio. Si tiene sempre SPAZIO_SPALLA fra il braccio e il muro di
	# destra: in un corridoio largo la telecamera sta sopra la spalla, su una scala stretta o rasente un muro sta dietro
	# la testa, così girandola il braccio non sbatte di continuo contro il muro
	var libero := 1.0 * maxf(0.0, _frazione_libera(base, base + destra * 1.0, _sonda))
	var spalla_ok := clampf(libero - SPAZIO_SPALLA, 0.0, SPALLA)
	_spalla = spalla_ok if spalla_ok < _spalla or _salta else lerpf(_spalla, spalla_ok, 1.0 - exp(-dt * 4.0))
	var occhio := base + destra * _spalla
	# l'altezza libera sopra la testa, smussata: passando sotto un solaio la telecamera scende piano, non di colpo
	var sopra := minf(minf(_soffitto(occhio) - occhio.y, 6.0), _sopra_architravi(occhio, occhio + orbita.z * distanza))
	if _salta or _sopra < 0.0:
		_sopra = sopra
	else:
		_sopra = lerpf(_sopra, sopra, 1.0 - exp(-dt * (12.0 if sopra < _sopra else 3.0)))
	var voluta := _sotto_il_soffitto(occhio, occhio + orbita.z * distanza, _sopra)
	var verso := voluta - occhio
	var lung := verso.length()
	var dir := verso / lung if lung > 0.001 else orbita.z
	var limite := lung * maxf(0.0, _frazione_libera(occhio, voluta, _sonda))
	# il limite vero è una sfera più piccola (ci sta ancora il piano vicino della camera): fra le due la telecamera
	# si può muovere morbida anche quando un ostacolo arriva di colpo
	var limite_duro := maxf(limite, lung * maxf(0.0, _frazione_libera(occhio, voluta, _sonda_minima)))
	# dove sarà il braccio fra ANTICIPO s (il mouse che gira, il personaggio che cammina): se lì sbatte, la telecamera
	# comincia ad avvicinarsi adesso, piano, invece di farsi spingere di colpo quando ci arriva
	var obiettivo := limite
	var orbita_poi := Basis.from_euler(Vector3(clampf(beccheggio + _vel_beccheggio * ANTICIPO, BECCHEGGIO_MIN, BECCHEGGIO_MAX),
			imbardata + _vel_imbardata * ANTICIPO, 0.0))
	var occhio_poi := occhio + _vel_perno * ANTICIPO_MOTO
	if _frazione_libera(occhio, occhio_poi, _sonda) < 1.0:
		occhio_poi = occhio
	var voluta_poi := _sotto_il_soffitto(occhio_poi, occhio_poi + orbita_poi.z * distanza,
			minf(_sopra, _soffitto(occhio_poi) - occhio_poi.y))
	var f_poi := _frazione_libera(occhio_poi, voluta_poi, _sonda)
	if f_poi >= 0.0:
		obiettivo = minf(obiettivo, occhio_poi.distance_to(voluta_poi) * f_poi)
	# la distanza è una molla smorzata (niente partenze di colpo): verso dentro in fretta, verso fuori solo dopo una
	# pausa e piano
	if _salta:
		_dist = obiettivo
		_vel_dist = 0.0
	elif obiettivo < _dist - 0.02:
		_libero_da = 0.0
		_dist = _molla(_dist, obiettivo, 0.12, dt)
	else:
		_libero_da += dt
		if _libero_da > 0.4:
			_dist = _molla(_dist, obiettivo, 0.45, dt)
		else:
			_vel_dist = 0.0
	if _dist > limite_duro:
		_dist = limite_duro
		_vel_dist = minf(_vel_dist, 0.0)
	_dist = maxf(_dist, 0.0)
	# la sfera piccola non sta mai dentro niente: di rado il motore fisico lascia passare la sonda (sotto la scatola di
	# un solaio più basso di quello che c'è sopra il personaggio, con il braccio che sale ripido); allora si torna
	# indietro fin dove la sfera piccola arriva davvero
	if _dist > 0.0 and _tocca(occhio + dir * _dist, _sonda_minima):
		_dist *= maxf(0.0, _frazione_libera(occhio, occhio + dir * _dist, _sonda_minima))
		_vel_dist = minf(_vel_dist, 0.0)
	# il personaggio si deve vedere dalla telecamera: niente spigoli fra lei e la testa
	var pos := occhio + dir * _dist
	for i in 8:
		var q := PhysicsRayQueryParameters3D.create(testa_vera, pos, OSTACOLI)
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			break
		_dist = 0.0 if i == 7 else _dist * 0.6
		_vel_dist = 0.0
		pos = occhio + dir * _dist
	_salta = false
	global_position = pos
	camera.position = Vector3.ZERO
	camera.global_basis = Basis.looking_at(-dir, su)
	# sfuma il personaggio quando la telecamera gli è addosso
	var d := _distanza_dal_corpo(global_position, g)
	var sf := clampf((SFUMA_DA - d) / (SFUMA_DA - SFUMA_A), 0.0, 1.0)
	if Stile.compatibility():
		var dt_occhi := global_position.distance_to(testa)
		_nascosta = dt_occhi < (RIAPPARE_OLTRE if _nascosta else NASCONDI_SOTTO) or sf >= 0.65
		g.imposta_sfumatura(1.0 if _nascosta else 0.0)
	else:
		# poco sfumato non serve (e un corpo appena trasparente mostra i contorni di quello che ha dietro)
		g.imposta_sfumatura(0.0 if sf < 0.25 else sf * 0.92)
	# arredi fra telecamera e personaggio
	_conta_ostacoli -= dt
	if _conta_ostacoli <= 0.0:
		_conta_ostacoli = 0.1
		_sfuma_ostacoli(g, testa_vera)


## Molla smorzata criticamente (come SmoothDamp): porta `da` verso `a` in circa `tempo` s, con velocità continua.
func _molla(da: float, a: float, tempo: float, dt: float) -> float:
	var w := 2.0 / tempo
	var x := w * dt
	var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var scarto := da - a
	var t := (_vel_dist + w * scarto) * dt
	_vel_dist = (_vel_dist - w * t) * e
	return a + (scarto + t) * e


## Sotto un soffitto basso la telecamera scende (resta lontana) invece di farsi spingere addosso al personaggio.
func _sotto_il_soffitto(occhio: Vector3, voluta: Vector3, sopra: float) -> Vector3:
	var sotto := occhio.y + sopra - SOTTO_SOFFITTO
	if sotto > occhio.y + 0.05 and voluta.y > sotto:
		voluta.y = sotto
	return voluta


## La distanza fra la telecamera e l'asse del corpo (dai piedi alla testa).
func _distanza_dal_corpo(p: Vector3, g: Giocatore) -> float:
	var a := g.global_position + Vector3.UP * PIEDI_CORPO
	var b := g.global_position + Vector3.UP * (g.altezza_sguardo() + SOPRA_OCCHI)
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b))


## Quanto si può andare da `da` verso `a` con la sfera senza toccare il mondo (0–1); −1 se la sfera è già dentro
## qualcosa alla partenza.
func _frazione_libera(da: Vector3, a: Vector3, forma: Shape3D) -> float:
	var moto := a - da
	if moto.length_squared() < 1e-6:
		return 1.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = Transform3D(Basis.IDENTITY, da)
	q.motion = moto
	q.collision_mask = OSTACOLI
	var spazio := get_world_3d().direct_space_state
	var r := spazio.cast_motion(q)
	if r.is_empty():
		return 1.0
	if r[0] <= 0.0:
		q.motion = Vector3.ZERO
		if not spazio.intersect_shape(q, 1).is_empty():
			return -1.0
	return clampf(r[0], 0.0, 1.0)


## La forma messa in `p` tocca qualcosa di quello che le sonde evitano?
func _tocca(p: Vector3, forma: Shape3D) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = Transform3D(Basis.IDENTITY, p)
	q.collision_mask = OSTACOLI
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## La quota del soffitto sopra `da` (INF se non c'è entro 4 m): anche il fondo di un condotto o di un controsoffitto,
## ma non una plafoniera attaccata al soffitto (vedi in testa): se sopra una scatola della telecamera c'è un'altra
## superficie a meno di SOTTO_SOFFITTO − SONDA, conta quella.
## Lo spazio sopra il perno che lascia passare il braccio sotto l'architrave di una porta che attraversa: se il braccio
## da `occhio` a `voluta` passa per il vano di una porta, la telecamera deve stare abbastanza in basso perché il braccio
## ci passi sotto con la sua sonda. Restituisce quel valore come «spazio sopra» per _sotto_il_soffitto (INF: nessuna).
func _sopra_architravi(occhio: Vector3, voluta: Vector3) -> float:
	if _vani.is_empty():
		for p in get_tree().get_nodes_in_group("porte"):
			var porta := p as Node3D
			var corpo := porta.get_node_or_null("Battente")
			var battente: CollisionShape3D = null
			for f in corpo.get_children() if corpo else []:
				if f is CollisionShape3D:
					battente = f
			if battente == null or not (battente.shape is BoxShape3D) or String(porta.get("tipo")) in ["botola", "sportello"]:
				continue
			var b := (battente.shape as BoxShape3D).size
			var asse := Vector3(1, 0, 0) if b.x >= b.z else Vector3(0, 0, 1)
			_vani.append([porta.global_position, asse, maxf(b.x, b.z) * 0.5, porta.global_position.y + float(porta.get_meta("cima", 2.0))])
		if _vani.is_empty():
			_vani.append([Vector3.INF, Vector3.ZERO, 0.0, 0.0])
	var migliore := INF
	for v in _vani:
		var c: Vector3 = v[0]
		if absf(c.x - occhio.x) > 4.0 or absf(c.z - occhio.z) > 4.0 or absf(c.y - occhio.y) > 2.5:
			continue
		var asse: Vector3 = v[1]
		var normale := Vector3(asse.z, 0.0, -asse.x)
		var d_o := (occhio - c).dot(normale)
		var d_v := (voluta - c).dot(normale)
		if d_o * d_v >= 0.0:
			continue
		var t := d_o / (d_o - d_v)
		var punto := occhio.lerp(voluta, t)
		if absf((punto - c).dot(asse)) > float(v[2]) + SONDA:
			continue
		var libero := float(v[3]) - SONDA - 0.03 - occhio.y
		if libero < 0.05:
			continue                       # più basso degli occhi: ci pensa la sonda (si avvicina)
		migliore = minf(migliore, libero / maxf(t, 0.05) + SOTTO_SOFFITTO)
	return migliore


func _soffitto(da: Vector3) -> float:
	var spazio := get_world_3d().direct_space_state
	var cima := da + Vector3.UP * 4.0
	var q := PhysicsRayQueryParameters3D.create(da, cima, OSTACOLI)
	var hit := spazio.intersect_ray(q)
	if hit.is_empty():
		return INF
	var h := float(hit.position.y)
	for i in 3:
		var corpo := hit.collider as CollisionObject3D
		if corpo == null or corpo.collision_layer & Mondo.STRATO_MONDO:
			break
		# il raggio riparte da dentro la scatola, che così non si vede più (hit_from_inside è spento)
		q.from = Vector3(da.x, h + 0.005, da.z)
		var sopra := spazio.intersect_ray(q)
		if sopra.is_empty() or float(sopra.position.y) - h >= SOTTO_SOFFITTO - SONDA:
			break
		hit = sopra
		h = float(sopra.position.y)
	return h


func _si_vedono(a: Node3D, b: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a.global_position + Vector3.UP * PETTO, b.global_position + Vector3.UP * PETTO,
			Mondo.STRATO_MONDO)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Sfuma gli arredi (nodi del gruppo "arredi") che coprono il personaggio. Solo dove c'è la trasparenza per istanza.
func _sfuma_ostacoli(g: Giocatore, testa: Vector3) -> void:
	if Stile.compatibility():
		return
	var trovati: Dictionary = {}
	var spazio := get_world_3d().direct_space_state
	for verso in [testa, g.global_position + Vector3.UP * VITA]:
		var escludi: Array[RID] = []
		for i in 3:
			var q := PhysicsRayQueryParameters3D.create(global_position, verso, Mondo.STRATO_MONDO, escludi)
			var hit := spazio.intersect_ray(q)
			if hit.is_empty():
				break
			escludi.append(hit.rid)
			var arredo := _arredo_di(hit.collider)
			if arredo:
				for gi in arredo.find_children("*", "GeometryInstance3D", true, false):
					trovati[gi] = true
	_ripristina_ostacoli(trovati)
	for gi in trovati:
		(gi as GeometryInstance3D).transparency = 0.65
	_sfumati = trovati


func _ripristina_ostacoli(restano: Dictionary) -> void:
	for gi in _sfumati:
		if is_instance_valid(gi) and not restano.has(gi):
			(gi as GeometryInstance3D).transparency = 0.0


func _arredo_di(n: Object) -> Node3D:
	var x := n as Node
	while x != null:
		if x.is_in_group("arredi"):
			return x as Node3D
		x = x.get_parent()
	return null
