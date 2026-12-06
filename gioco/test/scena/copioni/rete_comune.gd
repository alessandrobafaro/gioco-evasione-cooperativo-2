extends RefCounted
## Le cose che servono a tutti e tre i copioni della prova in rete delle cose di tutti i giorni (prova_scena_rete.sh).

const ARMADIETTO := "cella_C4_armadietto_1"
const TV := "cella_C4_tv"
const STAFFA := "staffa_estintore_mensa"
const SGABELLO := Vector2(25.1, 1.8)         # davanti allo sgabello della C4 (girati a 270°)
const PANNELLO := Vector3(25.4, 42.95, 90.0)  # davanti al pannello degli attrezzi dell'officina (x, y, dir)
const CORR_D := Vector3(20.0, 35.2, 180.0)    # B con la leva nel corridoio dell'Ala D, girato a ovest
const AGENTE_CORR_D := Vector3(24.0, 35.2, 180.0)   # l'agente 4 m dietro, girato verso B


## Il piede di porco è sul pannello dell'officina (nella copia dello stato di questo computer).
static func leva_sul_pannello() -> bool:
	return Gioco.oggetti.posto("piede_di_porco").get("in", "") == "officina_pannello"


## L'anta dell'armadietto è aperta (più di 60°)?
static func anta_aperta() -> bool:
	var a: Node3D = Gioco.arredi().trova(ARMADIETTO)
	var anta: Node3D = a.find_child("B2_Anta", true, false) as Node3D if a else null
	return anta != null and absf(anta.rotation_degrees.y) > 60.0


## Dentro l'armadietto ci sono asciugamano, bottiglia e foto, e si vedono.
static func contenuto_giusto() -> bool:
	var o: Node = Gioco.oggetti
	var tipi: Array = o.contenuto(ARMADIETTO).map(func(x: String) -> String: return o.tipo_di(x))
	tipi.sort()
	for x in o.contenuto(ARMADIETTO):
		if o.nodo(x) == null or not o.nodo(x).is_visible_in_tree():
			return false
	return tipi == ["asciugamano", "bottiglia_acqua", "foto"]


## La tv della C4 è accesa: niente schermo scuro davanti al paesaggio (spenta ce l'ha).
static func schermo_acceso() -> bool:
	var a: Node3D = Gioco.arredi().trova(TV)
	var s: Node = a.find_child("SchermoSpento", true, false) if a else null
	return a != null and Gioco.scena.tv_accesa(TV) and (s == null or s.is_queued_for_deletion())


## B è seduto sullo sgabello della C4, fermo (fermo lo tiene chi lo controlla; gli altri vedono la posa e l'animazione).
static func b_seduto() -> bool:
	var g: Giocatore = Gioco.giocatore("B")
	return Gioco.scena.posa("B").get("tipo", "") == "seduto" and (g.bloccato or Gioco.mio() != "B") and g.animazione == "seduto" \
		and g.pianta().distance_to(SGABELLO) < 0.8


## Com'è B qui (per capire una prova fallita).
static func descrivi_b() -> String:
	var g: Giocatore = Gioco.giocatore("B")
	return "posa %s, bloccato %s, animazione %s, in %s, movimento %s" % [Gioco.scena.posa("B"), g.bloccato, g.animazione, g.pianta(),
		Gioco.movimenti.movimento("B")]


## B è nel suo posto della cella, libero, con le mani vuote.
static func b_in_cella() -> bool:
	var q: Array = Gioco.scena.dati["cella"]["posti"]["B"]
	var g: Giocatore = Gioco.giocatore("B")
	return g.piano() == "pt" and g.pianta().distance_to(Vector2(float(q[0]), float(q[1]))) < 0.4 and not g.bloccato \
		and Gioco.movimenti.movimento("B").is_empty() and Gioco.inventario("B").get("mano", "") == ""


## Il fumetto sopra la testa di qualcuno su questo computer, con il suo testo ("" se non c'è).
static func fumetto() -> String:
	for n in Gioco.scena.get_tree().get_nodes_in_group("scena_fumetti"):
		if n.is_inside_tree() and String(n.get_meta("testo", "")) != "":
			return String(n.get_meta("testo"))
	return ""


## La frase nel riquadro del HUD (quello che legge chi è rimproverato; "" se non c'è).
static func riquadro() -> String:
	var hud: Node = Gioco.interfaccia
	return String(hud.contenuto().get("frase", {}).get("testo", "")) if hud and hud.has_method("contenuto") else ""


## Lo schermo che si oscura (solo sul computer di chi è rimproverato).
static func dissolvenza() -> bool:
	return Gioco.scena.get_node_or_null("DissolvenzaRimprovero") != null
