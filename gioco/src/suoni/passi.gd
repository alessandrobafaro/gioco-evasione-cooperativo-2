extends Node
## Passi — un passo a ogni appoggio del piede, per i giocatori e per le persone della simulazione vicine
## (figlio di Gioco.suoni). Vedi dati/suoni.json → «passi» e «superfici».
##
## A TEMPO CON L'ANIMAZIONE. Non c'è un nodo per persona: a ogni fotogramma si legge la fase del ciclo che il corpo sta
## suonando (AnimationPlayer: posizione / durata) e quando passa per una delle «fasi» di quel ciclo (il tallone che
## tocca, misurate con test/suoni/sonda_passi.gd) suona un passo. Le animazioni dei giocatori e delle persone arrivano
## a tutti i computer (stato dei giocatori, istantanee della simulazione): ogni computer sente gli stessi passi da sé,
## senza nessun messaggio di rete. Chi sta fermo (ciclo «fermo»), seduto o sdraiato non fa passi.
##
## LE PERSONE: ogni RINFRESCO secondi si cercano, fra quelle visibili, le «persone_massimo» più vicine all'ascoltatore
## entro «persone_metri»; a ogni fotogramma si guardano solo quelle. Con 40 detenuti e 15 agenti ne restano una decina.
##
## LA SUPERFICIE (superficie(pos)): rettangoli di suoni.json (la scala di ferro del cortile, il campo, la strada),
## poi la stanza (Mondo.stanza → «stanze»), poi la finitura del pavimento della stanza (le liste di Solai: piastrelle,
## linoleum, cemento), poi il piano; fuori dall'edificio «fuori» (l'erba). Sotto «cunicolo_sotto» (il cunicolo) è terra.
## Gli agenti sui pavimenti duri hanno gli scarponi.

const Solai := preload("res://src/edificio/solai.gd")
const RINFRESCO := 0.25

var dati: Dictionary = {}
var superfici: Dictionary = {}
var persone: Array = []           # [{ id, corpo, agente }] le più vicine, rifatte ogni RINFRESCO
var _fasi: Dictionary = {}        # instance id del corpo → [animazione, fase]
var _attesa := 0.0
var _pop: Node = null


func _ready() -> void:
	dati = Suoni.sezione("passi")
	superfici = Suoni.sezione("superfici")


func _process(dt: float) -> void:
	var sp: Node = get_parent()
	if sp and sp.has_method("zitto_tutto") and sp.zitto_tutto():
		return
	var t0 := Time.get_ticks_usec()
	for g in Gioco.giocatori():
		var f := g.figura()
		if f and g.visible:
			_guarda(f, g.global_position, false, g.piano())
	_attesa -= dt
	if _attesa <= 0.0:
		_attesa = RINFRESCO
		_rinfresca()
	for v in persone:
		# senza tipo: un corpo tolto dal mondo fra un rinfresco e l'altro (fine giornata, uscita) è un'istanza liberata,
		# e assegnarla a una variabile con il tipo è un errore
		var c: Variant = v["corpo"]
		if is_instance_valid(c) and (c as Node3D).visible:
			_guarda(c as Node3D, (c as Node3D).global_position, v["agente"], "")
	Suoni.conta_costo(Time.get_ticks_usec() - t0)


## Le persone più vicine all'ascoltatore (vedi in cima).
func _rinfresca() -> void:
	persone.clear()
	if Suoni.ascolto == Vector3.INF:
		return
	if _pop == null or not is_instance_valid(_pop):
		var p := Gioco.partita()
		_pop = p.get_node_or_null("Popolazione") if p else null
		if _pop == null:
			return
	var metri := float(dati.get("persone_metri", 14.0))
	var massimo := int(dati.get("persone_massimo", 10))
	var tipi: Array = dati.get("agenti", {}).get("tipi", ["agente"])
	var a := Suoni.ascolto
	var vicine := []
	for pe in Sim.persone:
		if not pe.get("visibile", false):
			continue
		var pos := Vector3(float(pe["x"]), float(Mondo.QUOTA.get(String(pe.get("piano", "pt")), 0.0)) + 1.6, float(pe["y"]))
		var d := pos.distance_squared_to(a)
		if d <= metri * metri:
			vicine.append([d, pe])
	vicine.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for i in mini(massimo, vicine.size()):
		var pe: Dictionary = vicine[i][1]
		var c: Node3D = _pop.call("corpo", int(pe["id"]))
		if c:
			persone.append({"id": int(pe["id"]), "corpo": c, "agente": String(pe.get("tipo", "")) in tipi})
	# dimentica le fasi dei corpi che non si guardano più
	if _fasi.size() > 64:
		_fasi.clear()


## Guarda un corpo (Personaggio): se il ciclo che suona è passato per un appoggio del piede, un passo.
func _guarda(c: Node, pos: Vector3, agente: bool, piano: String) -> void:
	var anim := String(c.get("animazione"))
	var chiave := c.get_instance_id()
	var fasi: Array = dati.get("fasi", {}).get(anim, [])
	if fasi.is_empty():
		_fasi.erase(chiave)
		return
	var an: AnimationPlayer = c.call("animatore")
	if an == null or not an.is_playing():
		return
	var lung := an.current_animation_length
	if lung <= 0.0:
		return
	var f := fposmod(an.current_animation_position / lung, 1.0)
	var prima: Array = _fasi.get(chiave, [])
	_fasi[chiave] = [anim, f]
	if prima.is_empty() or prima[0] != anim:
		return
	for x in fasi:
		if attraversa(float(prima[1]), f, float(x)):
			passo(anim, pos, agente, piano)
			return


## La fase è passata per x andando da a a b (b < a: il ciclo è ricominciato)?
static func attraversa(a: float, b: float, x: float) -> bool:
	if b >= a:
		return a < x and x <= b
	return x > a or x <= b


## Suona un passo dell'andatura `anim` in `pos` (i piedi).
func passo(anim: String, pos: Vector3, agente: bool, piano: String = "") -> void:
	var sup := superficie(pos)
	var ev := String(superfici.get("eventi", {}).get(sup, "passo_cemento"))
	var andatura: Dictionary = dati.get("andature", {}).get(anim, {})
	if andatura.has("evento"):
		ev = String(andatura["evento"])
	elif agente and sup in dati.get("agenti", {}).get("superfici", []):
		ev = String(dati.get("agenti", {}).get("evento", ev))
	var sp: Node = get_parent()
	var opz := {"volume": float(andatura.get("volume", 0.0)), "distanza": float(andatura.get("distanza", 1.0)), "piano": piano}
	if sp and sp.has_method("suona_mondo"):
		sp.suona_mondo(ev, pos + Vector3.UP * 0.05, opz, true)
	else:
		Suoni.suona(ev, pos + Vector3.UP * 0.05, opz)


## Su che cosa si cammina in `pos` (vedi in cima): una chiave di «superfici.eventi».
func superficie(pos: Vector3) -> String:
	if pos.y < float(superfici.get("cunicolo_sotto", -4.2)):
		return "terra"
	var piano := Mondo.piano_di(pos.y + 0.3)
	var p := Vector2(pos.x, pos.z)
	for r: Dictionary in superfici.get("rettangoli", []):
		var pr := String(r.get("piano", "*"))
		if pr != "*" and pr != piano:
			continue
		var q: Array = r.get("quota", [-INF, INF])
		var rr: Array = r["r"]
		if p.x >= float(rr[0]) and p.x <= float(rr[2]) and p.y >= float(rr[1]) and p.y <= float(rr[3]) \
				and pos.y >= float(q[0]) and pos.y <= float(q[1]):
			return String(r["superficie"])
	var id := Suoni.stanza_di(piano, p)
	if id == "":
		return String(superfici.get("fuori", "erba")) if piano == "pt" else String(superfici.get("piani", {}).get(piano, "cemento"))
	var stanze: Dictionary = superfici.get("stanze", {})
	if stanze.has(id):
		return String(stanze[id])
	var finitura := ""
	if piano != "s":
		if id in Solai.PIASTRELLE:
			finitura = "piastrella"
		elif id in Solai.LINOLEUM:
			finitura = "linoleum"
		elif id in Solai.CEMENTO:
			finitura = "cemento"
	if finitura != "" and superfici.get("finiture", {}).has(finitura):
		return String(superfici["finiture"][finitura])
	return String(superfici.get("piani", {}).get(piano, "cemento"))
