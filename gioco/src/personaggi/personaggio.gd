class_name Personaggio
extends Node3D
## Personaggio — il corpo visibile di un detenuto, di un agente o di un altro personaggio: modello con scheletro e
## animazioni. Il contratto è in ARCHITETTURA.md (modulo «personaggi»).
##
## Il davanti del nodo è -Z, l'origine è a terra fra i piedi. Il modello (res://modelli/personaggi/<aspetto>.glb,
## fatto da asset/blender/esporta_personaggi.py) è un figlio girato di 180°, perché i .glb guardano verso +Z.
##
## Statura: il modello (il figlio «Modello», non il nodo) è rimpicciolito di Mondo.SCALA_PERSONE, uguale per tutti.
## Il nodo resta a scala 1, così chi lo mette a posto con global_transform (Giocatore, Movimenti, Popolazione) non
## tocca la statura. Le misure qui sotto sono quelle del modello: nel mondo valgono SCALA_PERSONE volte tanto.
## mano() ha nel mondo la scala delle altezze (Mondo.SCALA_ALTEZZE): un oggetto in mano è grande come quelli posati;
## punto_portato() ha scala 1 (chi è portato ha già la sua statura). Le andature mantengono la loro velocità a terra.
##
## I corpi sono figurine-giocattolo (asset/blender/personaggi.py): testa grande uguale per tutti, gambe corte, braccia
## lunghe uguali per tutti (0,52 m dalla spalla alla punta delle dita). Le misure di ogni aspetto (cima, occhi, spalle,
## mento, pancia) sono in aspetti.gd: misura() le dà nel mondo, dal_riferimento() porta su questo corpo un punto
## pensato per il corpo di riferimento (chi mette oggetti in mano o davanti).
##
## Animazioni: una sola AnimationLibrary per tutti (res://modelli/personaggi/animazioni.tres, fatta da
## asset/blender/animazioni.py) sul corpo di riferimento (ASPETTO_RIFERIMENTO: 1,60 m, corporatura media). Tutti i
## personaggi hanno le stesse 22 ossa con la stessa rotazione di riposo; le tracce sono di sola rotazione, più la
## posizione del bacino, che Skeleton3D.motion_scale moltiplica per la scala del personaggio (l'altezza dell'anca
## sull'anca del riferimento, fra 0,97 e 1,11: le gambe di tutti sono quelle del riferimento in scala, così i piedi
## restano a terra). Così un alto e un basso, un magro e un tondo usano le stesse animazioni.
##
## Pose a terra e sedute, rispetto all'origine del nodo (misure del modello: nel mondo × SCALA_PERSONE):
##   seduto, mangia_seduto, scrivi_seduto   sedile alto SEDILE (44 cm) centrato sull'origine, seduti sul davanti
##                                          (bacino 10 cm avanti) con le punte dei piedi (quasi) a terra; tavolo o
##                                          scrivania (piano a 76 cm veri) davanti, a partire da 29 cm
##   sdraiato, dorme                        bacino sull'origine, appoggiato alla quota del nodo (mettere il nodo
##                                          sul materasso); testa dietro (+Z), piedi davanti (-Z)
##   a_terra (e la fine di cade)            steso sul pavimento all'indietro: bacino 15 cm dietro l'origine, testa
##                                          dietro (+Z), piedi poco davanti all'origine
##   lavora_in_piedi                        banco alto 88 cm del modello (90 veri), bordo a 29 cm davanti: le mani
##                                          sul piano (Mani le mette lì per ogni corpo)
##   sali_scala_a_pioli                     pioli a 30 cm davanti all'origine, uno ogni 29 cm; il nodo va fatto salire
##                                          di VELOCITA_A_TERRA["sali_scala_a_pioli"] m/s per la velocità data
##   portato                                il nodo va messo in punto_portato() di chi porta (porta_in_braccio)
##   porta_borsa                            cammina con la borsa attaccata a mano(): il braccio destro pende teso,
##                                          quindi la borsa va modellata appesa verso -Z di mano()

signal animazione_finita(nome: String)

const _Aspetti = preload("res://src/personaggi/aspetti.gd")
const _Mondo = preload("res://src/nucleo/mondo.gd")
const _Mani = preload("res://src/personaggi/mani.gd")

## La statura di tutte le persone rispetto ai loro modelli (l'unico numero sta in Mondo.SCALA_PERSONE).
const SCALA_PERSONE: float = _Mondo.SCALA_PERSONE
## La scala degli oggetti in mano nel mondo (Mondo.SCALA_ALTEZZE, come gli arredi e gli oggetti posati).
const SCALA_OGGETTI: float = _Mondo.SCALA_ALTEZZE
## Sedile delle pose sedute (seduto, mangia_seduto, scrivi_seduto) per il corpo di riferimento: nel mondo è
## SEDILE × scala_mondo() (0,38 m per il riferimento, il sedile vero di 45 cm per la scala delle altezze). Il bacino
## e le gambe di ogni corpo sono quelli del riferimento in scala (scala()), quindi la posa seduta scala con loro.
const SEDILE := 0.44
## Le pose sedute: chi le mette su un sedile vero alza il nodo di quota_sedile − SEDILE × scala_mondo().
const POSE_SEDUTE: Array[String] = ["seduto", "mangia_seduto", "scrivi_seduto"]
## Le pose sdraiate sul nodo (il nodo va messo sul materasso).
const POSE_SDRAIATE: Array[String] = ["sdraiato", "dorme"]

## I nomi degli aspetti disponibili (un .glb ciascuno in res://modelli/personaggi/).
const ASPETTI: Array[String] = _Aspetti.NOMI

const ANIMAZIONI: Array[String] = [
	"fermo", "cammina", "corri", "accovacciato", "accovacciato_cammina", "interagisci", "raccogli", "pugno", "colpo_con_attrezzo",
	"a_terra", "seduto", "sdraiato", "lavora_in_piedi", "spingi", "porta_in_braccio", "portato", "sali_scala_a_pioli", "parla",
	# in più
	"spingi_fermo", "porta_in_braccio_fermo", "guarda", "in_guardia", "perquisito", "perquisisce", "strofina",
	"mangia_seduto", "scrivi_seduto", "dorme", "corri_urgente", "cade", "porta_borsa",
]

## Azioni singole: si suonano una volta e poi si torna all'animazione di prima (segnale animazione_finita).
const AZIONI: Array[String] = ["interagisci", "raccogli", "pugno", "colpo_con_attrezzo"]
## Si suonano una volta e poi si resta nell'animazione indicata.
const SEGUITI := {"cade": "a_terra"}

## Velocità a terra dei cicli che si spostano, in m/s, con velocita = 1 (uguali per tutti i personaggi: i piedi
## non scivolano). Le stesse di VELOCITA in asset/blender/animazioni.py. Per un personaggio che va a v m/s:
## imposta_animazione(nome, v / VELOCITA_A_TERRA[nome]), oppure imposta_andatura(nome, v).
const VELOCITA_A_TERRA := {
	"cammina": 1.3, "corri": 2.1, "accovacciato_cammina": 0.7, "spingi": 1.0, "porta_in_braccio": 1.0,
	"strofina": 0.45, "corri_urgente": 2.1, "sali_scala_a_pioli": 0.43, "porta_borsa": 1.3,
}
## Che cosa suonare quando un ciclo che si sposta ha velocità zero.
const DA_FERMO := {
	"cammina": "fermo", "corri": "fermo", "corri_urgente": "fermo", "strofina": "fermo", "porta_borsa": "fermo",
	"accovacciato_cammina": "accovacciato", "spingi": "spingi_fermo", "porta_in_braccio": "porta_in_braccio_fermo",
}

const LIBRERIA := "res://modelli/personaggi/animazioni.tres"
const DIR_MODELLI := "res://modelli/personaggi/%s.glb"
const ASPETTO_PREDEFINITO := "M4_Detenuto_01"
const SFUMATURA := 0.2
const SFUMATURE := {"seduto": 0.45, "mangia_seduto": 0.45, "scrivi_seduto": 0.45, "sdraiato": 0.6, "dorme": 0.6,
	"a_terra": 0.5, "portato": 0.4, "accovacciato": 0.3, "sali_scala_a_pioli": 0.3}
## Dove sta la presa della mano destra nel riferimento dell'osso, nel modello: il centro del pugno (le mani sono
## grandi uguali per tutti).
const PRESA := Vector3(-0.078, -0.006, 0.0)
## Dove va il bacino di chi è portato, nel riferimento del petto (UpperChest) di chi porta, nel modello (le braccia
## sono corte e la pancia grande: il portato sta alto, davanti alla faccia).
const PUNTO_PORTATO := Vector3(0.0, 0.05, 0.36)

## L'aspetto che ha il corpo di riferimento delle animazioni (RIFERIMENTO in asset/blender/scheletro.py: 1,60 m,
## corporatura media) e le sue misure: dal_riferimento() porta i punti pensati per lui sugli altri corpi.
const ASPETTO_RIFERIMENTO := "M4_Detenuto_08"
## Gli indici delle misure di un aspetto in aspetti.gd (MISURE[nome]), per misura().
const ALTEZZA_NOMINALE := 0     # cima del cranio
const CIMA := 1                 # cima vera, capelli e cappello compresi
const SCALA := 2                # scala delle animazioni (motion_scale)
const OCCHI := 3
const SPALLE := 4               # l'asse delle braccia
const MENTO := 5
const PANCIA := 6               # fin dove arriva il davanti del corpo (abiti compresi), fra il cavallo e le spalle

var aspetto := ""
var animazione := "fermo"
var velocita := 1.0

var _modello: Node3D
var _scheletro: Skeleton3D
var _animatore: AnimationPlayer
var _mano: BoneAttachment3D
var _presa: Node3D
var _petto: BoneAttachment3D
var _portato: Node3D
var _mani: SkeletonModifier3D        # i polsi sul banco e sul manico del carrello (src/personaggi/mani.gd)
var _scala := 1.0
var _corrente := ""           # l'animazione che sta suonando davvero (può essere il fermo di un ciclo)
var _in_azione := false
var _ritorno := "fermo"
var _ritorno_velocita := 1.0

static var _libreria: AnimationLibrary


func _init() -> void:
	_animatore = AnimationPlayer.new()
	_animatore.name = "Animatore"
	add_child(_animatore)
	_animatore.add_animation_library("", libreria())
	_animatore.playback_default_blend_time = SFUMATURA
	_animatore.animation_finished.connect(_finita)
	_mano = _aggancio("Mano", "RightHand")
	_presa = Node3D.new()
	_presa.name = "Presa"
	# +Y verso il pollice (lungo il manico, verso la testa dell'attrezzo), -Z verso la punta delle dita (dove va il
	# colpo), +X il dorso della mano
	_presa.basis = Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))
	# il modello è rimpicciolito di SCALA_PERSONE: la presa lo compensa, l'oggetto in mano ha la scala degli oggetti
	_presa.scale = Vector3.ONE * (SCALA_OGGETTI / SCALA_PERSONE)
	_mano.add_child(_presa)
	_petto = _aggancio("Petto", "UpperChest")
	_portato = Node3D.new()
	_portato.name = "PuntoPortato"
	_portato.basis = Basis(Vector3.UP, PI)
	_portato.scale = Vector3.ONE / SCALA_PERSONE      # chi è portato ha già la sua statura
	_petto.add_child(_portato)
	_mani = _Mani.new()
	_mani.set("corpo", self)


func _ready() -> void:
	if _modello == null:
		imposta_aspetto(aspetto if aspetto != "" else ASPETTO_PREDEFINITO)
	if _corrente == "":
		imposta_animazione(animazione, velocita)


# L'ombra morbida sotto i piedi (l'occlusione ambientale ferma di Stile, src/stile/ombre.gd): la disegna Stile per
# tutti insieme, finché il personaggio è nell'albero; segue il nodo, sta sul gradino vero sulle scale, si rimpicciolisce
# da seduti e sparisce da sdraiati (lì c'è quella del letto), in braccio e sulle scale a pioli.
func _enter_tree() -> void:
	var ombre := _ombre()
	if ombre:
		ombre.aggiungi_persona(self)


func _exit_tree() -> void:
	var ombre := _ombre()
	if ombre:
		ombre.togli_persona(self)


func _ombre() -> Node:
	var albero := Engine.get_main_loop() as SceneTree
	var stile: Node = albero.root.get_node_or_null(^"Stile") if albero else null
	return stile.call("ombre_contatto") if stile and stile.has_method("ombre_contatto") else null


## La libreria delle animazioni, caricata una volta sola e condivisa da tutti i personaggi.
static func libreria() -> AnimationLibrary:
	if _libreria == null:
		_libreria = load(LIBRERIA)
	return _libreria


## Sceglie il modello: uno di ASPETTI (es. "M1_Rosso_Lavorante", "M2_Agente", "M5_Portiere"). Si può chiamare
## prima di metterlo nell'albero o dopo, anche più volte (il travestimento è un cambio d'aspetto): l'animazione
## continua da dove era, e quello che è attaccato a mano() resta attaccato.
func imposta_aspetto(nome: String) -> void:
	if not _Aspetti.MISURE.has(nome):
		push_warning("Personaggio: aspetto sconosciuto «%s»" % nome)
		if _modello != null:
			return
		nome = ASPETTO_PREDEFINITO
	if nome == aspetto and _modello != null:
		return
	var scena: PackedScene = load(DIR_MODELLI % nome)
	var nuovo: Node3D = scena.instantiate()
	nuovo.rotation.y = PI
	nuovo.scale = Vector3.ONE * SCALA_PERSONE
	nuovo.name = "Modello"
	var vecchio := _modello
	if vecchio != null:
		remove_child(vecchio)
	add_child(nuovo)
	move_child(nuovo, 0)
	_modello = nuovo
	aspetto = nome
	_stile(nuovo)
	_scheletro = nuovo.get_node("Armatura/Skeleton3D")
	_scala = _Aspetti.MISURE[nome][SCALA]
	_scheletro.motion_scale = _scala
	# gli agganci (con quello che c'è attaccato) e il modificatore delle mani passano allo scheletro nuovo
	for a in [_mano, _petto, _mani]:
		if a.get_parent() != null:
			a.get_parent().remove_child(a)
		_scheletro.add_child(a)
	# le pose che toccano il mondo sono fatte per le spalle del riferimento: le mani salgono o scendono di tanto
	_mani.set("alza", float(_Aspetti.MISURE[ASPETTO_RIFERIMENTO][SPALLE]) - float(_Aspetti.MISURE[nome][SPALLE]))
	_mani.set("palmo", PRESA.length())
	if vecchio != null:
		vecchio.queue_free()
	_presa.position = PRESA
	_portato.position = PUNTO_PORTATO
	_animatore.root_node = _animatore.get_path_to(_modello)
	if _corrente != "":
		_animatore.speed_scale = _velocita_di(_corrente, velocita if not _in_azione else 1.0)
		_animatore.seek(_animatore.current_animation_position, true)


## Fa partire un'animazione di ANIMAZIONI, sfumando dalla precedente. Nomi sconosciuti → "fermo".
## velocita moltiplica la velocità di riproduzione; per i cicli che si spostano (VELOCITA_A_TERRA) 1 vuol dire la
## velocità a terra scritta lì, con i piedi che non scivolano, e 0 fa suonare la posa ferma corrispondente (DA_FERMO).
## I cicli continuano finché non se ne chiede un altro (chiedere di nuovo lo stesso cambia solo la velocità).
## Le AZIONI si suonano una volta e poi si torna all'animazione di prima; se nel frattempo se ne chiede una che non
## è un'azione, si torna a quella. Alla fine di un'azione (e di "cade") c'è il segnale animazione_finita(nome).
func imposta_animazione(nome: String, velocita_: float = 1.0) -> void:
	if not nome in ANIMAZIONI:
		push_warning("Personaggio: animazione sconosciuta «%s»" % nome)
		nome = "fermo"
	if nome in AZIONI:
		if not _in_azione:
			_ritorno = animazione
			_ritorno_velocita = velocita
		_in_azione = true
		animazione = nome
		velocita = velocita_
		_suona(nome, velocita_, true)
		return
	if _in_azione:
		_ritorno = nome
		_ritorno_velocita = velocita_
		return
	animazione = nome
	velocita = velocita_
	_suona(nome, velocita_, false)


## Comodo per chi muove il personaggio a v m/s con un ciclo di VELOCITA_A_TERRA (cammina, corri...).
func imposta_andatura(nome: String, metri_al_secondo: float) -> void:
	imposta_animazione(nome, metri_al_secondo / VELOCITA_A_TERRA.get(nome, 1.0))


## Il punto dove si attacca l'oggetto tenuto in mano: un figlio del BoneAttachment3D sulla mano destra, al centro
## del pugno, con la scala SCALA_OGGETTI nel mondo (l'oggetto e la sua presa, dal catalogo, si rimpiccioliscono insieme). Assi: +Y lungo il manico verso il pollice (dove va la testa del martello, la lama, il fascio della
## torcia), -Z verso la punta delle dita (la direzione del colpo), +X il dorso della mano. Un attrezzo modellato
## dritto (manico lungo +Y, impugnatura nell'origine) sta dritto in mano. Non cambia col cambio d'aspetto.
func mano() -> Node3D:
	return _presa


## Il BoneAttachment3D sulla mano destra (segue l'osso RightHand).
func osso_mano() -> BoneAttachment3D:
	return _mano


## Dove devono andare le mani (il centro del pugno), nel riferimento di questo nodo e in metri del mondo: Vector3 o
## null (null = dove le mette l'animazione). Valgono in ogni posa finché non si cambiano; le braccia si piegano per
## arrivarci (src/personaggi/mani.gd). Le usa chi mette in mano agli NPC vassoi, casse, carrelli e mocio.
func imposta_prese(destra: Variant, sinistra: Variant) -> void:
	_mani.call("imposta_prese", destra, sinistra)


## Dove va messo chi è portato in braccio (animazione "portato") da questo personaggio (animazione
## "porta_in_braccio"): copiare ogni fotogramma la global_transform di questo nodo su quella del portato,
## oppure fare del portato un figlio di questo nodo con la trasformazione identità.
func punto_portato() -> Node3D:
	return _portato


## Altezza del personaggio nel mondo, in metri, dalla pianta dei piedi alla cima (capelli e cappello compresi), in
## piedi: la misura del modello per SCALA_PERSONE.
func altezza() -> float:
	return misura(CIMA)


## Una misura di questo aspetto (ALTEZZA_NOMINALE, CIMA, OCCHI, SPALLE, MENTO, PANCIA: quote sopra i piedi in piedi,
## e la pancia davanti all'origine) nel mondo, in metri.
func misura(quale: int) -> float:
	return misura_di(aspetto if aspetto != "" else ASPETTO_PREDEFINITO, quale) * SCALA_PERSONE


## La stessa misura di un aspetto qualunque, nel modello (senza SCALA_PERSONE).
static func misura_di(nome: String, quale: int) -> float:
	var m: Array = _Aspetti.MISURE.get(nome, _Aspetti.MISURE[ASPETTO_RIFERIMENTO])
	return float(m[quale])


## Un punto pensato per il corpo di riferimento (nelle misure del modello e nel riferimento del nodo: x a sinistra,
## y in su dai piedi, -Z davanti) portato su questo corpo, nel mondo: le quote sono moltiplicate per le spalle di
## questo corpo su quelle del riferimento (le braccia sono lunghe uguali per tutti: quello che si tiene con le mani
## segue le spalle; quello che sta a terra resta a terra) e quello che sta davanti alla pancia va avanti o indietro
## quanto la pancia di questo corpo sporge più o meno di quella del riferimento. Per gli oggetti in mano agli NPC.
func dal_riferimento(p: Vector3) -> Vector3:
	var nome := aspetto if aspetto != "" else ASPETTO_PREDEFINITO
	var y := p.y * misura_di(nome, SPALLE) / misura_di(ASPETTO_RIFERIMENTO, SPALLE)
	var z := p.z
	if p.z < 0.0:
		z -= misura_di(nome, PANCIA) - misura_di(ASPETTO_RIFERIMENTO, PANCIA)
	return Vector3(p.x, y, z) * SCALA_PERSONE


## Scala delle animazioni di questo aspetto (l'anca del modello su quella del riferimento): è la motion_scale dello
## scheletro, e la scala delle gambe e del bacino rispetto al riferimento.
func scala() -> float:
	return _scala


## Scala nel mondo: scala() × SCALA_PERSONE. Una misura delle gambe nelle animazioni (fatte sul riferimento) nel
## mondo è tanto; il passo e la posa seduta scalano così.
func scala_mondo() -> float:
	return _scala * SCALA_PERSONE


## Di quanto alzare il nodo perché chi è nella posa `nome` stia sul suo appoggio: `quota` è il piano del sedile (pose
## sedute) o del materasso (pose sdraiate) rispetto al pavimento; le altre pose stanno a terra (0).
func alzata_per(nome: String, quota: float) -> float:
	if nome in POSE_SEDUTE:
		return quota - SEDILE * scala_mondo()
	if nome in POSE_SDRAIATE:
		return quota
	return 0.0


func scheletro() -> Skeleton3D:
	return _scheletro


func animatore() -> AnimationPlayer:
	return _animatore


# ---------------------------------------------------------------- dentro
## Stile.applica sul modello. L'autoload si cerca nell'albero, così il personaggio funziona anche nelle prove
## lanciate con -s (dove gli autoload non sono nomi globali) e prima di essere nell'albero.
func _stile(modello: Node3D) -> void:
	var albero := Engine.get_main_loop() as SceneTree
	var stile: Node = albero.root.get_node_or_null(^"Stile") if albero else null
	if stile:
		stile.applica(modello)
		# una superficie sola per i colori pieni (pelle, divisa, capelli…): una chiamata di disegno invece di quindici
		if stile.has_method("unisci_superfici"):
			stile.unisci_superfici(modello)
		# le persone non si tagliano nella vista isometrica (Stile.intero; i giocatori ci aggiungono la sagoma)
		if stile.has_method("intero"):
			stile.intero(modello)


func _aggancio(nome: String, osso: String) -> BoneAttachment3D:
	# sta sotto lo Skeleton3D del modello; imposta_aspetto lo sposta sullo scheletro nuovo a ogni cambio
	var a := BoneAttachment3D.new()
	a.name = nome
	a.bone_name = osso
	return a


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_PREDELETE:
		for a in [_mano, _petto, _mani]:
			if is_instance_valid(a) and a.get_parent() == null:
				a.free()


func _velocita_di(nome: String, v: float) -> float:
	# un ciclo che si sposta percorre scala_mondo() volte la strada del riferimento: suonato più svelto, i piedi non
	# scivolano e la velocità a terra resta quella di VELOCITA_A_TERRA
	return v / scala_mondo() if VELOCITA_A_TERRA.has(nome) else v


func _suona(nome: String, v: float, da_capo: bool) -> void:
	var vera := nome
	if DA_FERMO.has(nome) and absf(v) < 0.01:
		vera = DA_FERMO[nome]
		v = 1.0
	_animatore.speed_scale = _velocita_di(vera, v)
	_mani.call("per_posa", vera)
	if vera == _corrente and not da_capo and _animatore.is_playing():
		return
	var fase := -1.0
	if VELOCITA_A_TERRA.has(vera) and VELOCITA_A_TERRA.has(_corrente) and _animatore.is_playing():
		# da un passo all'altro si riparte alla stessa fase, così i piedi non si incrociano nella sfumatura
		fase = _animatore.current_animation_position / maxf(0.001, _animatore.current_animation_length)
	var sf: float = SFUMATURE.get(vera, SFUMATURE.get(_corrente, SFUMATURA))
	if _corrente == "":
		sf = 0.0          # la prima volta niente sfumatura: partirebbe dalla posa di riposo (a T)
	_animatore.play(vera, sf)
	if da_capo:
		_animatore.seek(0.0)
	elif fase >= 0.0:
		_animatore.seek(fase * _animatore.current_animation_length)
	_corrente = vera


func _finita(n: StringName) -> void:
	var nome := String(n)
	if nome != _corrente:
		return
	if nome in AZIONI and _in_azione:
		_in_azione = false
		var r := _ritorno
		var rv := _ritorno_velocita
		animazione = r
		velocita = rv
		_suona(r, rv, false)
		animazione_finita.emit(nome)
	elif SEGUITI.has(nome):
		animazione = SEGUITI[nome]
		velocita = 1.0
		_suona(animazione, 1.0, false)
		animazione_finita.emit(nome)
