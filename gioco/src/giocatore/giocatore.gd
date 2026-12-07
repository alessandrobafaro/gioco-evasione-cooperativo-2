class_name Giocatore
extends CharacterBody3D
## Giocatore — uno dei quattro detenuti giocabili (A, B, C, D). Il contratto è in ARCHITETTURA.md.
##
## Lo muove chi lo controlla (Rete.controllori[personaggio]): sul suo computer il movimento è fisico (camminata, corsa,
## accovacciarsi, gradini, rampe, gravità) e una sola telecamera, quella della vista isometrica (TelecameraGiocatore),
## lo segue: il movimento è rispetto allo schermo (W verso l'alto, qualunque delle quattro viste) e il corpo si gira
## verso dove va.
## Sugli altri computer segue lo stato che arriva dalla rete (stato_rete / applica_stato_rete), con un piccolo ritardo
## e l'interpolazione fra un pacchetto e l'altro. Chi non è controllato da nessuno sta fermo dov'è.
##
## Per il modulo delle regole: piano(), pianta(), rumoroso(), telecamera(), direzione_sguardo(), punto_davanti(),
## in_mano(nodo), suona_azione(nome), imposta_bloccato(si), imposta_aspetto(nome), teletrasporta(posizione, rot_y).

## Finita un'azione chiesta con suona_azione().
signal azione_finita(nome: String)
## Il corpo è passato da in piedi ad accovacciato o viceversa.
signal accovacciato_cambiato(si: bool)

## Il gruppo di tutti i Giocatore (la telecamera ci cerca chi deve avere la sagoma accesa).
const GRUPPO := "giocatori"
## Il colore di ogni personaggio: nomi sopra le teste, sagoma dietro i muri (Stile.sagoma).
const COLORI := {"A": Color("e05a4a"), "B": Color("e9c24a"), "C": Color("5fa8e0"), "D": Color("6cc46f")}

const ASPETTI_INIZIALI := {
	"A": "M1_Rosso_Lavorante", "B": "M1_Giallo_Lavorante", "C": "M1_Azzurro_Lavorante", "D": "M1_Verde_Lavorante",
}

const VELOCITA_PASSO := 1.6           # m/s
const VELOCITA_CORSA := 3.2
const VELOCITA_ACCOVACCIATO := 0.9
const ACCELERAZIONE := 8.0            # m/s²: da fermo al passo in 0,2 s, alla corsa in 0,4 s
const FRENATA := 11.0
const RAPIDITA_GIRO := 12.0           # quanto in fretta il corpo si gira verso dove va (1/s)
const GRAVITA := 14.0                 # un po' più della vera: i salti giù dai gradini non sembrano lunari
# Le misure del corpo di gioco: quelle di una persona di 1,75 m per la statura di gioco (Mondo.STATURA_GIOCO, 0,82:
# 1,44 m). Le velocità e il gradino restano quelli: sono del gioco e dell'edificio, non della persona. La figurina che
# si vede (Personaggio, Mondo.SCALA_PERSONE) è fra 1,25 e 1,54 m nel mondo: la capsula sta nel mezzo.
const _Mondo := preload("res://src/nucleo/mondo.gd")
const _Visibilita := preload("res://src/edificio/visibilita.gd")
const STATURA: float = _Mondo.STATURA_GIOCO
const RAGGIO := 0.28 * STATURA
const ALTEZZA := 1.75 * STATURA
const ALTEZZA_ACCOVACCIATO := 1.0 * STATURA   # passa sotto 1,1 m (anche sotto 0,9 m: vedi ARCHITETTURA.md)
const OCCHI := 1.58 * STATURA         # altezza dello sguardo, in piedi
const OCCHI_ACCOVACCIATO := 0.9 * STATURA
const MANI := 1.0 * STATURA           # da dove arriva con le mani (interazioni), in piedi
const MANI_ACCOVACCIATO := 0.6 * STATURA
const PETTO := 1.15 * STATURA         # dove lo si tocca (interazioni con lui), in piedi
const PETTO_ACCOVACCIATO := 0.7 * STATURA
const GRADINO := 0.3                  # il gradino più alto che si sale camminando (le alzate delle scale: 17,5 cm)
const RITARDO_RETE := 0.15            # s: chi guarda un giocatore remoto lo vede con questo ritardo, senza scatti
const PRENDI_STATO := 3.0             # s: per tanto, dopo averne preso il controllo, si accetta lo stato del server

## Durate (s) delle azioni se chi le chiede non dice niente.
const DURATE := {
	"interagisci": 0.8, "raccogli": 1.0, "pugno": 0.7, "colpo_con_attrezzo": 1.0, "spingi": 1.2, "parla": 1.5,
	"lavora_in_piedi": 2.0,
}

@export var personaggio := "A"

## Se false il giocatore non legge i comandi (per esempio mentre si scrive nella chat). Lo gestisce l'interfaccia.
var comandi_attivi := true

var aspetto := ""
var accovacciato := false
var bloccato := false
var animazione := "fermo"

var _corpo: Personaggio
var _forma: CollisionShape3D
var _forma_in_piedi: CylinderShape3D
var _forma_bassa: CylinderShape3D
static var _passo_ultimo_cambio := -1
var _t_fisica_ms := 0                 # quando (tempo della fisica) è stata calcolata la posizione
var _vuole_accovacciarsi := false
var _corre := false
var _velocita_anim := 1.0
var _azione := ""
var _azione_resta := 0.0
var _anim_bloccato := ""
var _in_mano: Node3D
var _ero_mio := false

# interpolazione della figura fra un passo di fisica e l'altro (se il progetto non ha l'interpolazione della fisica)
var _xf_prima := Transform3D.IDENTITY
var _xf_ora := Transform3D.IDENTITY
var _scarto_y := 0.0                  # alzata di un gradino ancora da smaltire nella figura
var _piano_strato := ""               # il piano dello strato di resa della figura (vedi _aggiorna_strato)

# stato ricevuto dalla rete: [tempo del mittente (s), posizione, rot_y, animazione, velocità animazione, accovacciato]
var _pacchetti: Array = []
var _scarti: Array[float] = []
var _t_rete := -1.0
var _teletrasporto_punto := Vector3.ZERO
var _teletrasporto_fino := 0
var _prendi_stato_fino := 0           # ms: fino a quando lo stato che arriva per il mio personaggio dice dove sta
var _mio := false                     # lo controllavo all'ultimo cambio dei controllori


func _ready() -> void:
	add_to_group(GRUPPO)
	collision_layer = Mondo.STRATO_GIOCATORI
	collision_mask = Mondo.STRATO_MONDO
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = GRADINO + 0.05
	floor_constant_speed = true
	floor_stop_on_slope = true
	safe_margin = 0.002
	_forma = $Forma
	_corpo = $Personaggio
	# forme proprie (la risorsa della scena è condivisa fra A, B, C, D). Un cilindro e non una capsula: il fondo
	# piatto si appoggia sugli spigoli dei gradini (vedi _sali_gradino) e non scivola giù dai bordi.
	_forma_in_piedi = CylinderShape3D.new()
	_forma_in_piedi.radius = RAGGIO
	_forma_in_piedi.height = ALTEZZA
	_forma_bassa = CylinderShape3D.new()
	_forma_bassa.radius = RAGGIO
	_forma_bassa.height = ALTEZZA_ACCOVACCIATO
	_imposta_forma(false)
	_corpo.top_level = true
	_corpo.global_transform = global_transform
	if aspetto == "":
		aspetto = ASPETTI_INIZIALI.get(personaggio, "M1_Rosso_Lavorante")
	_corpo.imposta_aspetto(aspetto)
	Stile.applica(_corpo)
	_applica_materiali()
	_corpo.imposta_animazione("fermo")
	_xf_prima = global_transform
	_xf_ora = global_transform
	Rete.personaggi_cambiati.connect(_controllo_cambiato)
	_controllo_cambiato()


# ---------------------------------------------------------------- contratto

func controllato_da_me() -> bool:
	return Rete.controllori.get(personaggio, 0) == Rete.mio_id()


## Quello che gli altri devono sapere di questo giocatore, in un Array piccolo. Lo legge e lo spedisce Rete.
## [tempo del mittente in ms (passi di fisica), posizione, rot_y, indice dell'animazione, velocità dell'animazione,
## accovacciato, aspetto]
func stato_rete() -> Array:
	var i := Personaggio.ANIMAZIONI.find(animazione)
	return [_t_fisica_ms, global_position, rotation.y, maxi(i, 0), snappedf(_velocita_anim, 0.01),
			accovacciato, aspetto]


## Applica lo stato arrivato dalla rete. Se non lo controllo io, lo riproduce con un ritardo di RITARDO_RETE,
## interpolando fra i pacchetti con i tempi del mittente (vedi _segui_rete). Se lo controllo io lo stato conta solo
## appena ne ho preso il controllo (entrando a partita iniziata, o prendendo un personaggio libero): è dove il
## personaggio sta davvero sul server, e ci si mette lì, una volta (vedi PRENDI_STATO).
func applica_stato_rete(a: Array) -> void:
	if a.size() < 7:
		return
	if controllato_da_me():
		if Time.get_ticks_msec() < _prendi_stato_fino and a[1] is Vector3:
			_prendi_stato_fino = 0
			_prendi_stato(a)
		return
	var t := float(a[0]) / 1000.0
	if not _pacchetti.is_empty() and t <= float(_pacchetti[-1][0]):
		return      # vecchio o doppio
	# subito dopo un teletrasporto possono arrivare pacchetti partiti prima: quelli lontani dal punto si buttano
	if Time.get_ticks_msec() < _teletrasporto_fino and (a[1] as Vector3).distance_to(_teletrasporto_punto) > 4.0:
		return
	# lo scarto fra l'orologio del mittente e il nostro: il più piccolo degli ultimi 3 s (il pacchetto meno ritardato)
	_scarti.append(Time.get_ticks_msec() / 1000.0 - t)
	if _scarti.size() > 60:
		_scarti.pop_front()
	var anim: String = Personaggio.ANIMAZIONI[clampi(int(a[3]), 0, Personaggio.ANIMAZIONI.size() - 1)]
	_pacchetti.append([t, a[1] as Vector3, float(a[2]), anim, float(a[4]), bool(a[5])])
	while _pacchetti.size() > 40:
		_pacchetti.pop_front()
	if String(a[6]) != aspetto:
		imposta_aspetto(String(a[6]))


## Per il server: mette il giocatore in un punto (e lo gira verso rot_y, se è un numero) su tutti i computer.
func teletrasporta(posizione: Vector3, rot_y: float = NAN) -> void:
	if _in_rete():
		_teletrasporto.rpc(posizione, rot_y)
	else:
		_teletrasporto(posizione, rot_y)


@rpc("any_peer", "call_local", "reliable")
func _teletrasporto(posizione: Vector3, rot_y: float) -> void:
	var mittente := multiplayer.get_remote_sender_id()
	if mittente != 0 and mittente != 1 and mittente != multiplayer.get_unique_id():
		return      # solo il server
	global_position = posizione
	if not is_nan(rot_y):
		rotation.y = rot_y
	velocity = Vector3.ZERO
	_pacchetti.clear()
	_scarti.clear()
	_t_rete = -1.0
	_teletrasporto_punto = posizione
	_teletrasporto_fino = Time.get_ticks_msec() + 600
	_xf_prima = global_transform
	_xf_ora = global_transform
	_scarto_y = 0.0
	_corpo.global_transform = global_transform
	var rig := TelecameraGiocatore.di(self)
	if rig and rig.bersaglio == self:
		rig.salta_al_bersaglio()


## Si mette dove dice lo stato `a` (vedi stato_rete): posizione, direzione, accovacciato, aspetto. Solo in locale.
func _prendi_stato(a: Array) -> void:
	global_position = a[1]
	rotation.y = float(a[2])
	velocity = Vector3.ZERO
	_pacchetti.clear()
	_scarti.clear()
	_t_rete = -1.0
	_scarto_y = 0.0
	imposta_accovacciato(bool(a[5]))
	if String(a[6]) != aspetto and not String(a[6]).is_empty():
		imposta_aspetto(String(a[6]))
	_xf_prima = global_transform
	_xf_ora = global_transform
	_corpo.global_transform = global_transform
	var rig := TelecameraGiocatore.di(self)
	if rig and rig.bersaglio == self:
		rig.salta_al_bersaglio()


## Cambia il modello (travestimenti): un nome di res://modelli/personaggi/ senza estensione.
func imposta_aspetto(nome: String) -> void:
	aspetto = nome
	if _corpo:
		_corpo.imposta_aspetto(nome)
		Stile.applica(_corpo)
		_applica_materiali()


## Fa un'azione (un nome di Personaggio.ANIMAZIONI) e blocca il movimento per la sua durata (s; se < 0 quella di
## DURATE, o 1 s). Alla fine emette azione_finita(nome).
func suona_azione(nome: String, durata: float = -1.0) -> void:
	_azione = nome
	_azione_resta = durata if durata >= 0.0 else float(DURATE.get(nome, 1.0))
	velocity = Vector3(0, velocity.y, 0)
	_imposta_animazione(nome, 1.0)


## Blocca il giocatore (steso, portato a braccia, nascosto in un carrello): non si muove, non cade, non legge i comandi
## di movimento; la telecamera gira ancora. Chi lo blocca lo può spostare liberamente (position/teletrasporta).
## `animazione` è la posa da tenere ("a_terra", "portato", "sdraiato"…; "" lascia quella che c'è).
func imposta_bloccato(si: bool, animazione_bloccato: String = "") -> void:
	bloccato = si
	_anim_bloccato = animazione_bloccato if si else ""
	velocity = Vector3.ZERO
	if si and animazione_bloccato != "":
		_imposta_animazione(animazione_bloccato, 1.0)


## Il piano dove sta il giocatore ("s", "pt", "p1", "t").
func piano() -> String:
	return Mondo.piano_di(global_position.y)


## Dove sta il giocatore, in coordinate di pianta.
func pianta() -> Vector2:
	return Mondo.a_pianta(global_position)


## true se sta correndo (si sente: agenti e detenuti vicini se ne accorgono).
func rumoroso() -> bool:
	return _corre and Vector2(velocity.x, velocity.z).length() > VELOCITA_PASSO + 0.2


## La telecamera che guarda questo giocatore, se è quello che controllo io; altrimenti null.
func telecamera() -> Camera3D:
	var rig := TelecameraGiocatore.di(self)
	if rig and rig.bersaglio == self:
		return rig.camera
	return null


## Il colore del personaggio (COLORI).
func colore() -> Color:
	return COLORI.get(personaggio, Color.WHITE)


## Dove guarda: il davanti del corpo (nella vista isometrica la telecamera guarda dall'alto, non dove guarda lui).
func direzione_sguardo() -> Vector3:
	return davanti()


## Il davanti del corpo, orizzontale (−Z del nodo).
func davanti() -> Vector3:
	return -global_basis.z.slide(Vector3.UP).normalized()


## Un punto davanti al giocatore, all'altezza delle mani: serve a scegliere con che cosa interagire («a tiro»). Conta
## solo il davanti del corpo, che si gira verso dove si cammina: per scegliere una cosa fra due vicine ci si gira
## verso quella (un passo, anche solo un tocco del tasto di quella direzione).
func punto_davanti(distanza: float = 0.8) -> Vector3:
	return global_position + davanti() * distanza + Vector3.UP * altezza_mani()


## L'altezza dello sguardo sopra i piedi (in piedi o accovacciato), quella del corpo di gioco: per le regole.
func altezza_occhi() -> float:
	return OCCHI_ACCOVACCIATO if accovacciato else OCCHI


## L'altezza degli occhi della figura che si vede (Personaggio, aspetto per aspetto), in piedi o accovacciata: il punto
## che guarda la telecamera. Le figurine sono più basse del corpo di gioco e diverse fra loro (gli occhi fra 1,0 e
## 1,21 m nel mondo); sta sempre dentro la capsula, sotto altezza_occhi().
func altezza_sguardo() -> float:
	if _corpo == null or _corpo.aspetto == "":
		return altezza_occhi()
	var o := minf(_corpo.misura(Personaggio.OCCHI), OCCHI)
	return o * (OCCHI_ACCOVACCIATO / OCCHI) if accovacciato else o


## L'altezza delle mani sopra i piedi, da dove si arriva alle cose (in piedi o accovacciato).
func altezza_mani() -> float:
	return MANI_ACCOVACCIATO if accovacciato else MANI


## L'altezza del petto sopra i piedi, dove gli altri lo toccano (in piedi o accovacciato).
func altezza_petto() -> float:
	return PETTO_ACCOVACCIATO if accovacciato else PETTO


## Mostra un oggetto nella mano del Personaggio (il giocatore ne diventa padrone). null toglie e libera quello che c'era.
func in_mano(nodo: Node3D) -> void:
	if _in_mano and is_instance_valid(_in_mano):
		_in_mano.queue_free()
	_in_mano = nodo
	if nodo:
		if nodo.get_parent():
			nodo.get_parent().remove_child(nodo)
		_corpo.mano().add_child(nodo)
		Stile.applica(nodo)
		_applica_materiali()


func oggetto_in_mano() -> Node3D:
	return _in_mano if is_instance_valid(_in_mano) else null


## La figura (il Personaggio), per chi ci deve attaccare qualcosa.
func figura() -> Personaggio:
	return _corpo


## Rimette i materiali della vista isometrica e lo strato di resa su tutta la figura (chi le attacca pezzi nuovi, come
## gli oggetti in mano, la richiama).
func aggiorna_materiali() -> void:
	_applica_materiali()


# ---------------------------------------------------------------- movimento

func _physics_process(dt: float) -> void:
	_xf_prima = _xf_ora
	if _azione != "":
		_azione_resta -= dt
		if _azione_resta <= 0.0:
			var finita := _azione
			_azione = ""
			azione_finita.emit(finita)
	if controllato_da_me():
		_ero_mio = true
		if not bloccato:
			_muovi(dt)
		else:
			_corre = false
		# una sola richiesta per passo: il giocatore che riceve il controllo in questo stesso passo vede ancora il tasto
		if comandi_attivi and not bloccato and Input.is_action_just_pressed("cambia_personaggio") \
				and _passo_ultimo_cambio != Engine.get_physics_frames():
			_passo_ultimo_cambio = Engine.get_physics_frames()
			chiedi_prossimo_personaggio()
	elif _ero_mio:
		_ero_mio = false
		_ferma()
	_xf_ora = global_transform
	# il tempo della fisica, non quello dell'orologio: la posizione è stata calcolata a questo passo
	_t_fisica_ms = int(Engine.get_physics_frames() * 1000.0 / Engine.physics_ticks_per_second)
	if controllato_da_me():
		_aggiorna_animazione()


func _process(dt: float) -> void:
	if not controllato_da_me() and not _pacchetti.is_empty():
		_segui_rete(dt)
	_scarto_y = move_toward(_scarto_y, 0.0, maxf(absf(_scarto_y) * 14.0, 0.6) * dt)
	# la figura: interpolata fra i passi di fisica quando la muove la fisica, altrimenti dov'è il corpo
	var xf := global_transform
	if controllato_da_me() and not bloccato:
		if get_tree().physics_interpolation:
			xf = get_global_transform_interpolated()      # se il progetto la accende, la fa il motore
		else:
			xf = _xf_prima.interpolate_with(_xf_ora, Engine.get_physics_interpolation_fraction())
	xf.origin.y += _scarto_y
	_corpo.global_transform = xf
	_aggiorna_strato(false)


func _muovi(dt: float) -> void:
	var leggi := comandi_attivi and _azione == ""
	var v_in := Input.get_vector("muovi_sinistra", "muovi_destra", "muovi_avanti", "muovi_indietro") if leggi else Vector2.ZERO
	if leggi and Input.is_action_just_pressed("accovacciati"):
		_vuole_accovacciarsi = not _vuole_accovacciarsi
	_aggiorna_accovacciato()
	# direzione rispetto alla telecamera
	var imbardata := rotation.y
	var rig := TelecameraGiocatore.di(self)
	if rig and rig.bersaglio == self:
		imbardata = rig.imbardata
	var dir := Vector3(v_in.x, 0.0, v_in.y).rotated(Vector3.UP, imbardata)
	var forza := minf(1.0, dir.length())
	_corre = leggi and Input.is_action_pressed("corri") and not accovacciato and forza > 0.1
	var vmax := VELOCITA_ACCOVACCIATO if accovacciato else (VELOCITA_CORSA if _corre else VELOCITA_PASSO)
	var voluta := dir.normalized() * vmax * forza if forza > 0.05 else Vector3.ZERO
	var orizz := Vector3(velocity.x, 0.0, velocity.z)
	var acc := ACCELERAZIONE if voluta.length() > orizz.length() + 0.01 or voluta.dot(orizz) < 0.0 else FRENATA
	orizz = orizz.move_toward(voluta, acc * dt)
	# il corpo si gira verso dove va
	if voluta.length() > 0.05:
		var verso := atan2(-voluta.x, -voluta.z)
		rotation.y = lerp_angle(rotation.y, verso, 1.0 - exp(-RAPIDITA_GIRO * dt))
	var a_terra := is_on_floor()
	velocity.x = orizz.x
	velocity.z = orizz.z
	velocity.y = 0.0 if a_terra and velocity.y < 0.0 else velocity.y - GRAVITA * dt
	velocity.y = maxf(velocity.y, -20.0)
	var prima := global_position
	move_and_slide()
	if a_terra and orizz.length() > 0.05:
		# un gradino: si voleva andare avanti e un muro basso ci ha fermato
		var fatto := (global_position - prima).slide(Vector3.UP).length()
		if fatto < orizz.length() * dt * 0.6:
			if _sali_gradino(prima, orizz * dt):
				velocity = orizz          # il muro del gradino aveva azzerato la velocità
		# sceso un gradino (l'aggancio al pavimento ci ha tirato giù di colpo): la figura scende piano
		elif is_on_floor() and prima.y - global_position.y > 0.06:
			_scarto_y += prima.y - global_position.y


## Sale un gradino: dal punto di partenza su (fino a GRADINO), avanti di quanto si voleva andare, poi giù fino al piano
## del gradino. Il corpo è un cilindro: il suo fondo piatto si appoggia sullo spigolo del gradino appena lo supera.
## La figura sale piano (_scarto_y).
func _sali_gradino(da: Vector3, moto: Vector3) -> bool:
	var xf := Transform3D(global_basis, da)
	var su := _prova_moto(xf, Vector3.UP * GRADINO)
	if su.moto.y < 0.05:
		return false      # niente spazio sopra la testa
	xf.origin += su.moto
	var avanti := _prova_moto(xf, moto)
	if avanti.urta and avanti.moto.length() < moto.length() * 0.5:
		return false      # anche lassù c'è un muro: non è un gradino
	xf.origin += avanti.moto
	var giu := _prova_moto(xf, Vector3.DOWN * (su.moto.y + 0.02))
	if not giu.urta or (giu.normale as Vector3).y < cos(floor_max_angle):
		return false      # sotto non c'è un piano dove stare
	xf.origin += giu.moto
	var alzata := xf.origin.y - da.y
	if alzata < -0.005:
		return false      # (anche pochi millimetri vanno bene: l'attacco di una rampa)
	global_position = xf.origin
	velocity.y = 0.0
	_scarto_y -= alzata
	return true


func _prova_moto(xf: Transform3D, moto: Vector3) -> Dictionary:
	var p := PhysicsTestMotionParameters3D.new()
	p.from = xf
	p.motion = moto
	p.margin = safe_margin
	var r := PhysicsTestMotionResult3D.new()
	var urta := PhysicsServer3D.body_test_motion(get_rid(), p, r)
	return {"urta": urta, "moto": r.get_travel() if urta else moto, "normale": r.get_collision_normal() if urta else Vector3.ZERO}


func _aggiorna_accovacciato() -> void:
	if _vuole_accovacciarsi == accovacciato:
		return
	if not _vuole_accovacciarsi and not _ci_sta_in_piedi():
		return      # c'è qualcosa sopra: resta giù
	accovacciato = _vuole_accovacciarsi
	_imposta_forma(accovacciato)
	accovacciato_cambiato.emit(accovacciato)


func _ci_sta_in_piedi() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CylinderShape3D.new()
	c.radius = RAGGIO - 0.02
	c.height = ALTEZZA - 0.04
	q.shape = c
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (ALTEZZA * 0.5 + 0.02))
	q.collision_mask = Mondo.STRATO_MONDO
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _imposta_forma(basso: bool) -> void:
	var c := _forma_bassa if basso else _forma_in_piedi
	_forma.shape = c
	_forma.position = Vector3(0, c.height * 0.5, 0)


## Accovacciarsi o alzarsi da fuori (per esempio per le prove o per il modulo delle regole).
func imposta_accovacciato(si: bool) -> void:
	_vuole_accovacciarsi = si
	_aggiorna_accovacciato()


func _ferma() -> void:
	velocity = Vector3.ZERO
	_corre = false
	if not bloccato and _azione == "":
		_imposta_animazione("accovacciato" if accovacciato else "fermo", 1.0)


func _aggiorna_animazione() -> void:
	if _azione != "":
		return
	if bloccato:
		if _anim_bloccato != "":
			_imposta_animazione(_anim_bloccato, 1.0)
		return
	# la velocità dell'animazione è quella vera a terra (Personaggio.VELOCITA_A_TERRA): i piedi non scivolano, con
	# qualunque statura (Personaggio fa i passi più fitti per i corpi più piccoli)
	var v := Vector2(velocity.x, velocity.z).length()
	if accovacciato:
		if v > 0.1:
			_imposta_animazione("accovacciato_cammina", v / Personaggio.VELOCITA_A_TERRA["accovacciato_cammina"])
		else:
			_imposta_animazione("accovacciato", 1.0)
	elif v > VELOCITA_PASSO + 0.3:
		_imposta_animazione("corri", v / Personaggio.VELOCITA_A_TERRA["corri"])
	elif v > 0.1:
		_imposta_animazione("cammina", v / Personaggio.VELOCITA_A_TERRA["cammina"])
	else:
		_imposta_animazione("fermo", 1.0)


func _imposta_animazione(nome: String, velocita: float) -> void:
	velocita = clampf(velocita, 0.3, 1.6)
	if nome == animazione and absf(velocita - _velocita_anim) < 0.08:
		return
	animazione = nome
	_velocita_anim = velocita
	_corpo.imposta_animazione(nome, velocita)


# ---------------------------------------------------------------- rete e controllo

func _in_rete() -> bool:
	var peer := multiplayer.multiplayer_peer
	return peer != null and not (peer is OfflineMultiplayerPeer) \
		and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


## Chiede a Rete il prossimo personaggio libero dopo questo (A → B → C → D → A).
func chiedi_prossimo_personaggio() -> void:
	var tutti: Array = ["A", "B", "C", "D"]
	var i := tutti.find(personaggio)
	for k in range(1, 4):
		var p: String = tutti[(i + k) % 4]
		if int(Rete.controllori.get(p, 0)) == 0:
			Rete.chiedi_personaggio(p)
			return


func _controllo_cambiato() -> void:
	if not is_inside_tree():
		return
	_pacchetti.clear()
	_scarti.clear()
	_t_rete = -1.0
	if controllato_da_me():
		if not _mio:
			_prendi_stato_fino = Time.get_ticks_msec() + int(PRENDI_STATO * 1000.0)
		_mio = true
		_xf_prima = global_transform
		_xf_ora = global_transform
		var rig := TelecameraGiocatore.per(self)
		rig.segui(self)
	else:
		_mio = false
		if _ero_mio:
			_ero_mio = false
			_ferma()


## Riproduce lo stato remoto. Un orologio di riproduzione (_t_rete, nel tempo del mittente) va avanti con il nostro,
## RITARDO_RETE dietro al pacchetto più svelto, e si corregge piano (al massimo ±10 % di velocità): i ritardi variabili
## della rete non diventano scatti. Si interpola fra i due pacchetti attorno a _t_rete. Se i pacchetti non arrivano
## l'orologio si ferma sull'ultimo (niente estrapolazione: quando l'altro si ferma non scivola oltre) e poi recupera
## piano.
func _segui_rete(dt: float) -> void:
	var scarto: float = _scarti.min()
	var obiettivo := Time.get_ticks_msec() / 1000.0 - scarto - RITARDO_RETE
	if _t_rete < 0.0 or absf(obiettivo - _t_rete) > 0.6:
		_t_rete = obiettivo
	else:
		_t_rete += dt * (1.0 + clampf((obiettivo - _t_rete) * 2.0, -0.1, 0.1))
	_t_rete = clampf(_t_rete, float(_pacchetti[0][0]), float(_pacchetti[-1][0]))
	var t := _t_rete
	var a: Array = _pacchetti[-1]
	var b: Array = _pacchetti[-1]
	for i in range(_pacchetti.size() - 1):
		if float(_pacchetti[i + 1][0]) >= t:
			a = _pacchetti[i]
			b = _pacchetti[i + 1]
			break
	var f := 0.0
	if float(b[0]) > float(a[0]):
		f = clampf((t - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	var pos: Vector3 = (a[1] as Vector3).lerp(b[1], f)
	global_position = pos
	rotation.y = lerp_angle(float(a[2]), float(b[2]), f)
	var acc: bool = b[5] if f > 0.5 else a[5]
	if acc != accovacciato:
		accovacciato = acc
		_imposta_forma(acc)
		accovacciato_cambiato.emit(acc)
	var anim: String = b[3] if f > 0.5 else a[3]
	_imposta_animazione(anim, float(a[4]))
	# i pacchetti già passati non servono più (se ne tiene uno prima di t)
	while _pacchetti.size() > 2 and float(_pacchetti[1][0]) <= t:
		_pacchetti.pop_front()


## I materiali della figura per la vista isometrica: interi (il taglio non li tocca) e con la sagoma del colore del
## personaggio dietro i muri (Stile.intero, Stile.sagoma); e lo strato di resa del suo piano.
func _applica_materiali() -> void:
	if _corpo == null:
		return
	Stile.intero(_corpo, Stile.sagoma(colore()))
	_aggiorna_strato(true)


## Lo strato di resa della figura è quello del contenuto del piano dove sta (Visibilita.CONTENUTO), come per gli NPC:
## la telecamera disegna solo i piani che si vedono, e chi sta al piano di sopra non galleggia sopra le stanze di
## quello guardato. Si rimette quando cambia piano (o `sempre`, dopo che le si è attaccato qualcosa).
func _aggiorna_strato(sempre: bool) -> void:
	var p := Mondo.piano_di(global_position.y)
	if (p == _piano_strato and not sempre) or not _Visibilita.CONTENUTO.has(p):
		return
	_piano_strato = p
	_Visibilita.etichetta(_corpo, _Visibilita.CONTENUTO[p])
