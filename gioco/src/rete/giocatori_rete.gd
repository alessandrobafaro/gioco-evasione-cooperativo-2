extends Node3D
## Giocatori — il nodo di partita.tscn che tiene i quattro detenuti giocabili A, B, C, D (res://scene/giocatore.tscn).
##
## - In _ready li crea (o usa quelli che trova già con quei nomi) davanti alla cella dei giocatori, cioè la zona
##   `zone-you` del piano terra di piante.json, nei punti di partenza del modulo delle regole (GiornataPartenza: in
##   fila dalla porta verso il centro della sala comune, girati lungo la sala) o, se non c'è, in fila a 1,2 m dalla
##   porta, rivolti verso la sala.
## - 20 volte al secondo prende `stato_rete()` da chi controlla ogni personaggio e lo fa arrivare a tutti gli altri
##   con `applica_stato_rete()`: il client manda il suo al server (canale non affidabile); il server tiene l'ultimo
##   stato di ognuno, aggiunge quelli di cui ha l'autorità (il suo, se ospita, e i personaggi liberi) e li rimanda a
##   ogni client, tranne quello del personaggio che il client controlla. Il server scarta gli stati mandati da chi non
##   controlla quel personaggio (vedi Rete._stato_giocatore).
## - Aperta da sola (dall'editor, senza sessione) fa giocare da soli con A.

const SCENA_GIOCATORE := "res://scene/giocatore.tscn"
const DISTANZA_DALLA_PORTA := 1.2      # metri fra la porta della cella e la fila dei giocatori
const INTERVALLO := 0.8                # metri fra un giocatore e l'altro
const PARTENZA_REGOLE := "res://src/gioco/giornata_partenza.gd"
const ValoriRete := preload("res://src/rete/valori_rete.gd")

## La scena istanziata per ogni giocatore. Le prove di rete ci mettono un giocatore finto prima che la partita si carichi.
static var scena_giocatore := SCENA_GIOCATORE

var _nodi: Dictionary = {}             # "A".."D" → Node3D
var _avvisato: Dictionary = {}         # personaggi con uno stato_rete() non valido già segnalato


func _ready() -> void:
	var scena: PackedScene = load(scena_giocatore)
	var punti := punti_di_partenza()
	for i in Rete.PERSONAGGI.size():
		var p: String = Rete.PERSONAGGI[i]
		var g := get_node_or_null(p) as Node3D
		if g == null:
			g = scena.instantiate() as Node3D
			g.name = p
			if "personaggio" in g:
				g.set("personaggio", p)
			g.position = punti[i].posizione
			g.rotation.y = punti[i].rotazione
			add_child(g)
		_nodi[p] = g
	Rete.registra_giocatori(self)
	if not Rete.in_sessione():
		Rete.prepara_partita_locale()


func _exit_tree() -> void:
	if Rete._nodo_giocatori == self:
		Rete.registra_giocatori(null)


## Il nodo del personaggio "A".."D" (null se non c'è).
func giocatore(personaggio: String) -> Node3D:
	return _nodi.get(personaggio)


## Lo stato di un personaggio da spedire, o null se il nodo non ne dà uno valido.
func stato_di(personaggio: String) -> Variant:
	var g: Node = _nodi.get(personaggio)
	if g == null or not g.has_method("stato_rete"):
		return null
	var s: Variant = g.call("stato_rete")
	if s is Array and s.size() <= 32 and ValoriRete.semplice(s, ValoriRete.LIMITE_GIOCATORE):
		return s
	if not _avvisato.has(personaggio):
		_avvisato[personaggio] = true
		push_warning("Giocatori: stato_rete() di %s non è un Array piccolo di tipi semplici: non lo spedisco" % personaggio)
	return null


## Applica uno stato arrivato dalla rete (lo chiama Rete).
func applica_stato(personaggio: String, s: Array) -> void:
	var g: Node = _nodi.get(personaggio)
	if g != null and g.has_method("applica_stato_rete"):
		g.call("applica_stato_rete", s)


## Lo stato di un personaggio quando si entra a partita iniziata, anche per quello che controllo io: il personaggio
## deve ripartire da lì. Lo fa Giocatore.applica_stato_rete (appena preso il controllo accetta lo stato del server);
## per un nodo il cui stato comincia con posizione (Vector3) e rotazione (float), come il giocatore finto delle prove,
## le metto io.
func applica_stato_iniziale(personaggio: String, s: Array) -> void:
	applica_stato(personaggio, s)
	var g := _nodi.get(personaggio) as Node3D
	if g == null or Rete.peer_di(personaggio) != Rete.mio_id():
		return
	if s.size() >= 1 and s[0] is Vector3:
		g.position = s[0]
	if s.size() >= 2 and (s[1] is float or s[1] is int):
		g.rotation.y = float(s[1])
	if g is CharacterBody3D:
		(g as CharacterBody3D).velocity = Vector3.ZERO


func _physics_process(_dt: float) -> void:
	var passo := maxi(1, Engine.physics_ticks_per_second / Rete.FREQUENZA_GIOCATORI)
	if Engine.get_physics_frames() % passo != 0 or not Rete.in_sessione():
		return
	if Rete.sono_server():
		var propri := {}
		var io := Rete.mio_id()
		for p in Rete.PERSONAGGI:
			var c := Rete.peer_di(p)
			if c == 0 or c == io:
				var s: Variant = stato_di(p)
				if s != null:
					propri[p] = s
		Rete.spedisci_stati_server(propri)
	else:
		var p := Rete.mio_personaggio()
		if not p.is_empty():
			var s: Variant = stato_di(p)
			if s != null:
				Rete.spedisci_mio_stato(p, s)


## I quattro punti di partenza: [{ posizione: Vector3, rotazione: float }] per A, B, C, D. Si calcolano da piante.json:
## la porta della cella `zone-you` (piano terra), poi una fila parallela al muro, dalla parte della sala comune.
static func punti_di_partenza() -> Array[Dictionary]:
	# se c'è, decide il modulo delle regole (dove ricomincia anche ogni giornata): davanti alla cella, girati lungo la
	# sala comune, con la telecamera libera alle spalle
	if ResourceLoader.exists(PARTENZA_REGOLE):
		return load(PARTENZA_REGOLE).punti()
	var pianta: Dictionary = Mondo.pianta("pt")
	var cella: Array = []
	for z in pianta.get("zone", []):
		if z.size() >= 5 and z[4] == "zone-you":
			cella = z
			break
	var porta := Vector2(25.25, 3.8)      # di riserva, se mancano i dati: davanti alla cella C4
	var fuori := Vector2(0, 1)            # verso la sala comune
	if not cella.is_empty():
		var x: float = cella[0]
		var y: float = cella[1]
		var w: float = cella[2]
		var h: float = cella[3]
		var centro := Vector2(x + w / 2.0, y + h / 2.0)
		porta = centro
		fuori = Vector2(0, 1)
		for a in pianta.get("aperture", []):
			if not ["d", "bd", "g", "o"].has(a.get("k", "")):
				continue
			var c: float = a.c
			var da: float = a.a
			var fino: float = a.b
			if a.ax == "h" and (absf(c - y) < 0.3 or absf(c - (y + h)) < 0.3) and da >= x - 0.1 and fino <= x + w + 0.1:
				porta = Vector2((da + fino) / 2.0, c)
				fuori = Vector2(0, signf(c - centro.y))
				break
			if a.ax == "v" and (absf(c - x) < 0.3 or absf(c - (x + w)) < 0.3) and da >= y - 0.1 and fino <= y + h + 0.1:
				porta = Vector2(c, (da + fino) / 2.0)
				fuori = Vector2(signf(c - centro.x), 0)
				break
	var lato := Vector2(absf(fuori.y), absf(fuori.x))     # lungo il muro, A dalla parte di x (o y) più piccola
	var base := porta + fuori * DISTANZA_DALLA_PORTA
	var gradi := rad_to_deg(atan2(fuori.y, fuori.x))      # 0 est, 90 sud, come le piante
	var out: Array[Dictionary] = []
	for i in 4:
		var q := base + lato * (float(i) - 1.5) * INTERVALLO
		out.append({"posizione": Mondo.a_mondo("pt", q.x, q.y, 0.05), "rotazione": Mondo.rot_y(gradi)})
	return out
