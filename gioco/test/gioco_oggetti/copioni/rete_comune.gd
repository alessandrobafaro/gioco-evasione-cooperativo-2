extends RefCounted
## Quello che guardano i tre attori della prova in rete degli oggetti che servono a giocare (prova_oggetti_rete.sh).

const PILA := "mensa_pila_vassoi"
const RADIO := "sala_comune_radio"
const LAVAGNA := Vector2(43.25, 1.95)
## Dove si sta per leggere la lavagna: nel nodo est, davanti al vetro del box (come prova_oggetti.gd).
const POSTI_LETTURA := [Vector2(41.6, 4.4), Vector2(41.8, 4.3), Vector2(41.5, 4.6), Vector2(42.0, 4.4)]
## A passo verso nord, da qui si va addosso alla pila dei vassoi.
const DAVANTI_PILA := Vector2(8.7, 13.6)
const DAVANTI_RADIO := Vector2(22.6, 5.0)


## La pila è per terra, e si vede così: i vassoi sparsi al posto della pila, niente collisione.
static func pila_giu() -> bool:
	var ru: Node = Gioco.rumorosi
	var o: Dictionary = ru._oggetti.get(PILA, {})
	if o.is_empty() or not ru.caduto(PILA):
		return false
	var m: Node3D = o["modello"]
	var c: Variant = o["caduto"]
	return m != null and not m.visible and c is Node3D and (c as Node3D).visible \
		and (o["forme"] as Array).all(func(cs: CollisionShape3D) -> bool: return cs.disabled)


static func pila_su() -> bool:
	var ru: Node = Gioco.rumorosi
	var o: Dictionary = ru._oggetti.get(PILA, {})
	if o.is_empty() or ru.caduto(PILA):
		return false
	var m: Node3D = o["modello"]
	var c: Variant = o["caduto"]
	return m != null and m.visible and (c == null or not (c as Node3D).visible) \
		and (o["forme"] as Array).all(func(cs: CollisionShape3D) -> bool: return not cs.disabled)


## La radio è accesa, e si vede e si sente: la spia verde e la musica (il ciclo «radio:<id>» di Suoni).
static func radio_accesa() -> bool:
	var di: Node = Gioco.distrazioni
	var spia: Variant = di._app.get(RADIO, {}).get("spia")
	return di.acceso(RADIO) and spia is Node3D and (spia as Node3D).visible and Suoni.ciclo_attivo("radio:" + RADIO)


static func radio_spenta() -> bool:
	var di: Node = Gioco.distrazioni
	var spia: Variant = di._app.get(RADIO, {}).get("spia")
	return not di.acceso(RADIO) and spia is Node3D and not (spia as Node3D).visible and not Suoni.ciclo_attivo("radio:" + RADIO)


## Il testo della lavagna aperta nel HUD di questo computer ("" se è chiusa).
static func lavagna_aperta() -> String:
	return String((Gioco.interfaccia.contenuto().get("lavagna", {}) as Dictionary).get("testo", ""))


## Il mio personaggio va davanti al vetro del box e tiene premuto E «Leggi la lavagna». true se l'ha tenuto.
static func leggi_lavagna(a: Object, p: String) -> bool:
	for q: Vector2 in POSTI_LETTURA:
		await a.metti(p, "pt", q.x, q.y, rad_to_deg((LAVAGNA - q).angle()))
		var fino := Time.get_ticks_msec() + 1500
		while a.a_tiro() != "lavagna:turni" and Time.get_ticks_msec() < fino:
			await a.pausa(0.1)
		if a.a_tiro() == "lavagna:turni":
			await a.pausa(0.6)
			await a.premi("interagisci", Regole.LAVAGNA_SECONDI + 0.8)
			return true
	a.nota("la lavagna non è a tiro (a tiro: «%s»)" % a.a_tiro())
	return false
