class_name SimPersona
extends RefCounted
## Una persona della simulazione (l'«agente» `a` del motore JS): detenuto, agente, visitatore o civile.
## Le coordinate sono di pianta; dir è in radianti (come nel JS). Il dizionario pubblico per gli altri moduli
## (Sim.persone) lo scrive SimMotore.pubblica().

var idn := 0                  # id intero, quello del contratto
var codice := ""              # "D12", "A4", "V1", "T1"… (è l'id del JS)
var tipo := ""                # "detenuto" | "agente" | "visitatore" | "civile"
var profilo := ""             # griglia con cui cammina: "agente" | "detenuto" | "visitatore"
var nome := ""
var dati: Dictionary = {}     # la voce di routine.json (detenuti / agenti) o la definizione data dalla regia
var aspetto := ""

var piano := "pt"
var x := 0.0
var y := 0.0
var dir := 0.0
var vel := 1.3
var stack: Array[SimLivello] = []
var carry := ""               # che cosa ha in mano ("" = niente)
var anim := "fermo"
var desc := ""
var visibile := true
var route: SimRotta = null
var tok := 0                  # 0 = nessun percorso valido (null nel JS)

# detenuti
var cella: Dictionary = {}
var turno := ""
var mansione: Dictionary = {}
var ruolo := ""
var settore := ""
var attivita := ""
var ramo := ""
var preso := ""
var carico := 0

# scale e montacarichi
var transito: SimTratto = null
var transito_t := 0.0

# uscita di scena dei visitatori
var via := false
var via_t := 0.0

# basket
var squadra := 0
var ha_meta := false
var meta_x := 0.0
var meta_y := 0.0

# regia
var fuori_scena := false      # sparito per un ordine o per un compito "fuori"
var ordini_in_attesa: Array[SimLivello] = []   # ordini arrivati mentre era sulle scale
var px_prima := 0.0           # posizione al passo prima, per l'andatura
var py_prima := 0.0
var piano_prima := ""
var pubblica: Dictionary = {}  # la voce in Sim.persone

# sosta (Sim.trattieni, SimMotore.trattieni): la pila resta ferma dov'era finché la sosta non finisce
var trattenuto_fino := 0.0     # t del motore fino a cui resta ferma (0 = nessuna sosta)
var trattenuto_verso := 0.0    # dove guarda mentre è ferma (radianti)
var trattenuto_rigira := false # la sosta è finita: si rigira com'era, poi riparte
var trattenuto_dir := 0.0      # com'era prima della sosta: direzione, animazione, attività
var trattenuto_anim := ""
var trattenuto_desc := ""


func top() -> SimLivello:
	return stack[stack.size() - 1] if not stack.is_empty() else null


func base() -> SimLivello:
	return stack[0] if not stack.is_empty() else null
