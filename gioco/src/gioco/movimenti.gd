extends Node
## Movimenti — gli spostamenti che il camminare non copre: scale a pioli, spostamenti guidati (cadere nello scivolo,
## stare stesi, essere portati a braccia, nascondersi in un carrello), spingere un carrello. Vive in Partita/Regole su
## ogni computer e si iscrive come `Gioco.movimenti`.
##
## COME FUNZIONA IN RETE. Il server decide e scrive lo stato "mov/<A-D>"; il computer che ha l'autorità sul personaggio
## (chi lo controlla, o il server se è libero) lo esegue: blocca il Giocatore (imposta_bloccato, con l'animazione),
## lo muove, e la posizione e l'animazione arrivano agli altri come sempre (Giocatore.stato_rete). Così funziona anche
## con chi entra a metà o cambia personaggio (Tab): il nuovo controllore riprende dallo stato. Quello che non viaggia con
## la posizione (il corpo nascosto, la figura agganciata a chi la porta, il carrello che segue chi lo spinge) lo fa ogni
## computer da sé, leggendo lo stesso stato.
##
## SCALE A PIOLI (Edificio.scale_a_pioli(): botola del cunicolo, botola della portineria, tombino, due marinare)
##   Ai due capi c'è un interagibile ("scala:<id>:basso" «Sali la scala a pioli», "scala:<id>:alto" «Scendi»). Agganciati
##   ai pioli, W sale e S scende (animazione sali_scala_a_pioli); in cima si esce se la botola è aperta, altrimenti ci
##   si ferma sotto e la si può aprire con E (la botola della portineria si apre da sotto); in fondo S fa scendere.
## CARRELLI: per quelli di SPINGIBILI (e per chi ne aggiunge con spingibile(id)) l'interagibile "carrello:<id>" ha
##   «Spingi il carrello» (E; W/S avanti e indietro, A/D gira, E lo lascia) e «Nasconditi nel carrello» (F; E per uscire).
##
## INTERFACCIA (tutti)
##   func movimento(personaggio) -> Dictionary      lo stato "mov/<P>" ({} se cammina normalmente)
##   func nascosto(personaggio) -> bool             func spinto_da(arredo) -> String       func scale() -> Array
##   func spingibile(arredo_id)                     (su tutti i computer: aggiunge l'interagibile del carrello)
## Solo server (i personaggi sono "A".."D"):
##   func sali_scala(personaggio, id_scala, dall_alto := false) -> String   ("" o il motivo)
##   func porta_lungo(personaggio, punti: Array[Vector3], durata, anim := "cade", poi := "")
##       lo porta lungo una spezzata in `durata` secondi con quell'animazione (lo scivolo: Edificio.punto(
##       "scivolo_dentro_pt") → Edificio.punto("scivolo_arrivo")); alla fine resta bloccato nella posa `poi`, o è libero
##   func blocca(personaggio, anim, posizione = null, rot_y := NAN, nascosto := false)   fermo in una posa (steso…)
##   func aggancia(personaggio, a: Dictionary, anim := "", nascosto := false)
##       lo attacca a qualcosa che si muove: { persona: id } (in braccio a una persona della simulazione, posa
##       "portato"), { arredo: id, alza: [x, y, z] } (dentro un carrello), { giocatore: "A", alza: [x, y, z] }
##   func spingi(personaggio, arredo, distanza := 0.95) -> String      lascia_arredo(personaggio)
##   func libera(personaggio, posizione = null, rot_y := NAN)            fine di ogni spostamento guidato
##   func ripristina()                     (a ogni Gioco.giorno_iniziato: tutti liberi, gli arredi spinti al loro posto)
##   signal finito(personaggio, tipo)      la scala lasciata, il percorso arrivato, il carrello lasciato
## STATO: "mov/<A-D>" { tipo: "scala"|"linea"|"fermo"|"aggancio"|"spinge", n, … }, "mov/arredo/<id>" { pos, rot }.
## RICHIESTE: "mov/fine" { n } (dal computer che ha eseguito), "mov/scala" { id, alto }, "mov/carrello" { id, cosa }.

signal finito(personaggio: String, tipo: String)

const VELOCITA_SCALA := 0.6          # m/s sui pioli
const ANIM_SCALA := 1.4              # velocità dell'animazione mentre sale (0,43 m/s a 1)
const VELOCITA_SPINTA := 1.0         # m/s spingendo un carrello
const GIRO_SPINTA := 1.4             # rad/s
const SOTTO_BOTOLA := 1.85 * Giocatore.STATURA   # m fra i piedi e la botola chiusa, in cima ai pioli: la testa ci sta sotto
const K: float = preload("res://src/nucleo/mondo.gd").SCALA_ALTEZZE   # le altezze degli arredi (dove si prende un carrello)
const SPINGIBILI := ["lavanderia_carrello_1", "lavanderia_carrello_2", "lavanderia_carrello_3", "scivolo_carrello_arrivo",
	"scivolo_carrello_2", "biancheria_carrello_1", "biancheria_carrello_2"]

var _scale: Array = []               # [{ id, basso, alto, normale, botola }]
var _guida: Dictionary = {}          # personaggio → movimento che questo computer esegue (con i dati locali)
var _n := 0
var _scadenze: Dictionary = {}       # (server) personaggio → ms entro cui un percorso deve essere finito
var _iniziali: Dictionary = {}       # arredo → Transform3D di quando è stato costruito
var _spinti: Dictionary = {}         # arredo → personaggio che lo spinge
var _spingibili: Dictionary = {}


func _ready() -> void:
	Gioco.iscrivi("movimenti", self)
	process_priority = 100           # dopo i Giocatori: le figure agganciate si mettono dopo che loro si sono mosse
	process_physics_priority = 10
	var e := Gioco.edificio()
	if e:
		for s in e.scale_a_pioli():
			var v: Dictionary = (s as Dictionary).duplicate()
			v["botola"] = _botola_in_cima(e, v["alto"])
			_scale.append(v)
	Rete.stato_cambiato.connect(_su_stato)
	Rete.richiesta.connect(_su_richiesta)
	Rete.personaggi_cambiati.connect(_su_personaggi)
	Gioco.giorno_iniziato.connect(func(_g: int) -> void: ripristina())
	for k in Rete.stato:
		if String(k).begins_with("mov/"):
			_su_stato(k, Rete.stato[k])
	_collega.call_deferred()


func _collega() -> void:
	if Gioco.interazioni == null:
		return
	for s in _scale:
		_registra_scala(s)
	for a in SPINGIBILI:
		spingibile(a)


func _botola_in_cima(e: Edificio, alto: Vector3) -> String:
	for id in e.porte():
		var p: Porta = e.porte()[id]
		if p.tipo == "botola" and Vector2(p.global_position.x - alto.x, p.global_position.z - alto.z).length() < 0.9 \
				and absf(p.global_position.y - alto.y) < 0.4:
			return id
	return ""


# =====================================================================================================================
# Lettura
# =====================================================================================================================

func movimento(personaggio: String) -> Dictionary:
	var v: Variant = Rete.leggi_stato("mov/" + personaggio, null)
	return v if v is Dictionary else {}


func nascosto(personaggio: String) -> bool:
	return bool(movimento(personaggio).get("nascosto", false))


func spinto_da(arredo: String) -> String:
	return String(_spinti.get(arredo, ""))


func scale() -> Array:
	return _scale


func _scala(id: String) -> Dictionary:
	for s in _scale:
		if s["id"] == id:
			return s
	return {}


## Questo computer esegue i movimenti del personaggio (lo controlla, o è il server e il personaggio è libero).
func _guido(p: String) -> bool:
	var c := Rete.peer_di(p)
	return c == Rete.mio_id() or (c == 0 and Gioco.sono_server())


# =====================================================================================================================
# Server
# =====================================================================================================================

func _imposta(p: String, v: Variant) -> void:
	if v is Dictionary:
		_n += 1
		v["n"] = _n
	Rete.imposta_stato("mov/" + p, v)


func sali_scala(personaggio: String, id: String, dall_alto: bool = false) -> String:
	var s := _scala(id)
	var g := Gioco.giocatore(personaggio)
	if s.is_empty() or g == null:
		return "Non c'è."
	if not movimento(personaggio).is_empty():
		return "Non adesso."
	if dall_alto and s["botola"] != "" and not _botola_aperta(s):
		return "La botola è chiusa."
	_imposta(personaggio, {"tipo": "scala", "scala": id, "h": _altezza(s) if dall_alto else 0.0})
	return ""


func porta_lungo(personaggio: String, punti: Array, durata: float, anim: String = "cade", poi: String = "") -> void:
	if punti.is_empty():
		return
	var pp := []
	for q in punti:
		pp.append(q as Vector3)
	_imposta(personaggio, {"tipo": "linea", "punti": pp, "durata": maxf(durata, 0.05), "anim": anim, "poi": poi})
	_scadenze[personaggio] = Time.get_ticks_msec() + int((durata + 3.0) * 1000.0)


func blocca(personaggio: String, anim: String, posizione: Variant = null, rot_y: float = NAN, nascosto_: bool = false) -> void:
	var v := {"tipo": "fermo", "anim": anim, "nascosto": nascosto_}
	if posizione is Vector3:
		v["pos"] = posizione
	if not is_nan(rot_y):
		v["rot"] = rot_y
	_imposta(personaggio, v)


func aggancia(personaggio: String, a: Dictionary, anim: String = "", nascosto_: bool = false) -> void:
	if anim == "":
		anim = "portato" if a.has("persona") else "accovacciato"
	_imposta(personaggio, {"tipo": "aggancio", "a": a.duplicate(true), "anim": anim, "nascosto": nascosto_})


func spingi(personaggio: String, arredo: String, distanza: float = 0.95) -> String:
	if not movimento(personaggio).is_empty():
		return "Non adesso."
	if spinto_da(arredo) != "":
		return "Lo spinge già %s." % spinto_da(arredo)
	if Gioco.inventario(personaggio).get("mano", "") != "":
		return "Per spingerlo servono tutte e due le mani."
	var a: Node3D = Gioco.arredi().trova(arredo) if Gioco.arredi() else null
	var g := Gioco.giocatore(personaggio)
	if a == null or g == null:
		return "Non c'è."
	# da quale capo lo si spinge (il lato lungo del carrello è la sua X)
	var verso := -1 if (a.global_transform.affine_inverse() * g.global_position).x > 0.0 else 1
	_imposta(personaggio, {"tipo": "spinge", "arredo": arredo, "dist": distanza, "verso": verso})
	return ""


func lascia_arredo(personaggio: String) -> void:
	var m := movimento(personaggio)
	if m.get("tipo") != "spinge":
		return
	var ar: Node3D = Gioco.arredi().trova(String(m["arredo"])) if Gioco.arredi() else null
	var g := Gioco.giocatore(personaggio)
	if ar and g:
		var xf := _xf_spinto(g, m)
		Rete.imposta_stato("mov/arredo/" + String(m["arredo"]), {"pos": xf.origin, "rot": xf.basis.get_euler().y})
	_imposta(personaggio, null)
	finito.emit(personaggio, "spinge")


func libera(personaggio: String, posizione: Variant = null, rot_y: float = NAN) -> void:
	var m := movimento(personaggio)
	_scadenze.erase(personaggio)
	if m.get("tipo") == "spinge":
		lascia_arredo(personaggio)
	else:
		_imposta(personaggio, null)
	var g := Gioco.giocatore(personaggio)
	if g and posizione is Vector3:
		g.teletrasporta(posizione, rot_y)
	if not m.is_empty() and m.get("tipo") != "spinge":
		finito.emit(personaggio, String(m.get("tipo", "")))


func ripristina() -> void:
	if not Gioco.sono_server():
		return
	_scadenze.clear()
	for p in Gioco.PERSONAGGI:
		_imposta(p, null)
	for k in Rete.stato.keys():
		if String(k).begins_with("mov/arredo/"):
			Rete.imposta_stato(k, null)


func _su_richiesta(peer: int, azione: StringName, arg: Dictionary) -> void:
	if not String(azione).begins_with("mov/"):
		return
	var chi := Rete.giocatore_di(peer)
	match azione:
		&"mov/fine":
			# chi ha eseguito il movimento dice che è finito (il controllore, o il server per i personaggi liberi)
			for p in Gioco.PERSONAGGI:
				var m := movimento(p)
				if m.is_empty() or int(m.get("n", -1)) != int(arg.get("n", -2)):
					continue
				if Rete.peer_di(p) != peer and not (Rete.peer_di(p) == 0 and peer == 1):
					continue
				_finisci(p, m)
		&"mov/scala":
			if chi != "":
				var motivo := sali_scala(chi, String(arg.get("id", "")), bool(arg.get("alto", false)))
				if motivo != "":
					Gioco.messaggio(motivo, chi, "avviso")


func _finisci(p: String, m: Dictionary) -> void:
	_scadenze.erase(p)
	var tipo := String(m.get("tipo", ""))
	if tipo == "linea" and String(m.get("poi", "")) != "":
		_imposta(p, {"tipo": "fermo", "anim": m["poi"], "nascosto": false})
	else:
		_imposta(p, null)
	finito.emit(p, tipo)


# =====================================================================================================================
# Stato → ogni computer
# =====================================================================================================================

func _su_stato(chiave: String, valore: Variant) -> void:
	if chiave.begins_with("mov/arredo/"):
		_metti_arredo(chiave.substr(11), valore)
	elif chiave.begins_with("mov/"):
		_applica(chiave.substr(4))


func _su_personaggi() -> void:
	for p in Gioco.PERSONAGGI:
		_applica(p)


## Lo stato "mov/<p>" è cambiato (o è cambiato chi lo controlla): ogni computer aggiorna quello che vede, chi ha
## l'autorità comincia (o smette) di eseguirlo.
func _applica(p: String) -> void:
	var g := Gioco.giocatore(p)
	var m := movimento(p)
	for a in _spinti.keys():
		if _spinti[a] == p:
			_spinti.erase(a)
	if m.get("tipo") == "spinge":
		var ar := String(m["arredo"])
		_spinti[ar] = p
		_ricorda_arredo(ar)
	if g == null:
		return
	var fig := g.figura() if g.has_method("figura") else null
	if fig:
		fig.visible = not bool(m.get("nascosto", false))
	var prima: Dictionary = _guida.get(p, {})
	if not _guido(p) or m.is_empty():
		if not prima.is_empty():
			_smetti(p, g, prima)
		_guida.erase(p)
		return
	if not prima.is_empty() and int(prima.get("n", -1)) == int(m.get("n", -2)):
		return
	if not prima.is_empty():
		_smetti(p, g, prima)
	var v := m.duplicate(true)
	v["t"] = 0.0
	_guida[p] = v
	match String(m.get("tipo", "")):
		"scala":
			var s := _scala(String(m["scala"]))
			if s.is_empty():
				_guida.erase(p)
				return
			g.imposta_bloccato(true, "sali_scala_a_pioli")
			_metti_su_scala(g, s, float(m.get("h", 0.0)))
		"linea":
			g.imposta_bloccato(true, String(m.get("anim", "cade")))
			var punti: Array = m["punti"]
			g.global_position = punti[0]
		"fermo":
			if m.has("pos"):
				g.global_position = m["pos"]
			if m.has("rot"):
				g.rotation.y = float(m["rot"])
			g.velocity = Vector3.ZERO
			g.imposta_bloccato(true, String(m.get("anim", "fermo")))
		"aggancio":
			g.imposta_bloccato(true, String(m.get("anim", "portato")))
		"spinge":
			g.imposta_bloccato(true, "spingi_fermo")
			var corpo := _corpo_arredo(String(m["arredo"]))
			if corpo:
				g.add_collision_exception_with(corpo)
			# chi spinge si mette al capo del carrello, così il carrello non salta
			var a: Node3D = Gioco.arredi().trova(String(m["arredo"])) if Gioco.arredi() else null
			if a:
				var avanti := a.global_basis.x.slide(Vector3.UP).normalized() * float(m.get("verso", 1))
				var dove := a.global_position - avanti * float(m.get("dist", 0.95))
				dove.y = g.global_position.y
				g.global_position = dove
				g.rotation.y = atan2(-avanti.x, -avanti.z)


## Smette di eseguire un movimento su questo computer.
func _smetti(_p: String, g: Giocatore, v: Dictionary) -> void:
	if v.get("tipo") == "spinge":
		var corpo := _corpo_arredo(String(v["arredo"]))
		if corpo:
			g.remove_collision_exception_with(corpo)
	g.imposta_bloccato(false)
	if g.has_method("figura") and g.figura():
		g.figura().visible = true


func _ricorda_arredo(id: String) -> void:
	if _iniziali.has(id) or Gioco.arredi() == null:
		return
	var a: Node3D = Gioco.arredi().trova(id)
	if a:
		_iniziali[id] = a.global_transform


func _metti_arredo(id: String, v: Variant) -> void:
	if Gioco.arredi() == null:
		return
	var a: Node3D = Gioco.arredi().trova(id)
	if a == null:
		return
	_ricorda_arredo(id)
	if v is Dictionary:
		a.global_transform = Transform3D(Basis(Vector3.UP, float(v.get("rot", 0.0))), v.get("pos", a.global_position) as Vector3)
	elif _iniziali.has(id):
		a.global_transform = _iniziali[id]


func _corpo_arredo(id: String) -> StaticBody3D:
	var a: Node3D = Gioco.arredi().trova(id) if Gioco.arredi() else null
	return a.get_node_or_null("Collisione") as StaticBody3D if a else null


# =====================================================================================================================
# Esecuzione (fisica, sul computer che ha l'autorità) e figure (ogni computer)
# =====================================================================================================================

func _physics_process(dt: float) -> void:
	for p in _guida.keys():
		var g := Gioco.giocatore(p)
		if g == null:
			continue
		var v: Dictionary = _guida[p]
		v["t"] = float(v["t"]) + dt
		match String(v.get("tipo", "")):
			"scala":
				_passo_scala(p, g, v, dt)
			"linea":
				_passo_linea(p, g, v)
			"aggancio":
				var xf: Variant = _xf_aggancio(v["a"])
				if xf is Transform3D:
					g.global_position = (xf as Transform3D).origin
					g.rotation.y = (xf as Transform3D).basis.get_euler().y
			"spinge":
				_passo_spinta(p, g, v, dt)
	if Gioco.sono_server():
		var ora := Time.get_ticks_msec()
		for p in _scadenze.keys():
			if ora > int(_scadenze[p]):
				# il computer che doveva eseguirlo non ha risposto: il server lo porta in fondo
				var m := movimento(p)
				_scadenze.erase(p)
				if m.get("tipo") == "linea":
					var g := Gioco.giocatore(p)
					if g:
						g.teletrasporta((m["punti"] as Array).back())
					_finisci(p, m)


func _process(_dt: float) -> void:
	# su ogni computer: la figura di chi è agganciato sta dove deve stare (anche dove non c'è la sua fisica), e gli
	# arredi spinti seguono chi li spinge
	for p in Gioco.PERSONAGGI:
		var m := movimento(p)
		if m.is_empty():
			continue
		var g := Gioco.giocatore(p)
		if g == null or not g.has_method("figura"):
			continue
		if m.get("tipo") == "aggancio":
			var xf: Variant = _xf_aggancio(m["a"])
			if xf is Transform3D and g.figura():
				g.figura().global_transform = xf
		elif m.get("tipo") == "spinge":
			var a: Node3D = Gioco.arredi().trova(String(m["arredo"])) if Gioco.arredi() else null
			if a:
				a.global_transform = _xf_spinto(g, m)


## Dove va chi è agganciato a qualcosa (null se quel qualcosa qui non c'è).
func _xf_aggancio(a: Dictionary) -> Variant:
	if a.has("persona"):
		var pop := Gioco.partita().get_node_or_null("Popolazione") if Gioco.partita() else null
		var corpo: Node3D = pop.call("corpo", int(a["persona"])) if pop and pop.has_method("corpo") else null
		if corpo == null:
			return null
		if corpo.has_method("punto_portato") and corpo.call("punto_portato") is Node3D:
			return (corpo.call("punto_portato") as Node3D).global_transform
		return corpo.global_transform
	var base: Node3D = null
	if a.has("arredo") and Gioco.arredi():
		base = Gioco.arredi().trova(String(a["arredo"]))
	elif a.has("giocatore"):
		var gg := Gioco.giocatore(String(a["giocatore"]))
		base = gg.figura() if gg and gg.has_method("figura") else gg
	if base == null:
		return null
	var alza: Array = a.get("alza", [0, 0, 0])
	return base.global_transform * Transform3D(Basis.IDENTITY, Vector3(float(alza[0]), float(alza[1]), float(alza[2])))


## Dove sta il carrello spinto: davanti a chi spinge, con il lato lungo (la sua X) nella direzione in cui va.
func _xf_spinto(g: Giocatore, m: Dictionary) -> Transform3D:
	var b := Basis(Vector3.UP, g.rotation.y)
	var verso := float(m.get("verso", 1))
	return Transform3D(b * Basis(Vector3.UP, verso * PI / 2.0), g.global_position + b * Vector3(0, 0, -float(m.get("dist", 0.95))))


func _altezza(s: Dictionary) -> float:
	return (s["alto"] as Vector3).y - (s["basso"] as Vector3).y


func _botola_aperta(s: Dictionary) -> bool:
	if s["botola"] == "":
		return true
	return Gioco.porte.aperta(s["botola"]) if Gioco.porte else bool(Rete.leggi_stato("porta/" + String(s["botola"]), false))


func _metti_su_scala(g: Giocatore, s: Dictionary, h: float) -> void:
	var n: Vector3 = s["normale"]
	g.global_position = (s["basso"] as Vector3) + Vector3.UP * h
	g.rotation.y = atan2(n.x, n.z)
	g.velocity = Vector3.ZERO


func _passo_scala(p: String, g: Giocatore, v: Dictionary, dt: float) -> void:
	var s := _scala(String(v["scala"]))
	var alto := _altezza(s)
	var su := 0.0
	if Rete.peer_di(p) == Rete.mio_id() and g.comandi_attivi and not _modale():
		su = Input.get_axis("muovi_indietro", "muovi_avanti")
	var massimo := alto if _botola_aperta(s) else maxf(alto - SOTTO_BOTOLA, 0.0)
	var h := float(v.get("h", 0.0))
	if su > 0.1 and h >= alto - 0.02 and _botola_aperta(s):
		_esci(p, g, v, s, true)
		return
	if su < -0.1 and h <= 0.0:
		_esci(p, g, v, s, false)
		return
	h = clampf(h + su * VELOCITA_SCALA * dt, 0.0, massimo)
	v["h"] = h
	_metti_su_scala(g, s, h)
	if g.figura():
		g.figura().imposta_animazione("sali_scala_a_pioli", absf(su) * ANIM_SCALA if absf(su) > 0.1 else 0.0)


func _esci(p: String, g: Giocatore, v: Dictionary, s: Dictionary, in_cima: bool) -> void:
	var n: Vector3 = s["normale"]
	var base: Vector3 = s["alto"] if in_cima else s["basso"]
	var prove: Array = [base + n * 0.85, base - n * 0.75, base + n * 0.6, base + n * 1.1] if in_cima else [base + n * 0.45, base + n * 0.3, base + n * 0.7]
	var dove := Vector3.INF
	for q in prove:
		dove = _posto_libero(g, q)
		if dove != Vector3.INF:
			break
	if dove == Vector3.INF:
		return          # non c'è dove mettere i piedi: resta sui pioli
	_guida.erase(p)
	g.imposta_bloccato(false)
	g.global_position = dove
	g.velocity = Vector3.ZERO
	# girato dalla parte opposta ai pioli (e al buco): chi tiene premuto W si allontana
	var via := Vector3(dove.x - base.x, 0, dove.z - base.z)
	if via.length() > 0.1:
		g.rotation.y = atan2(-via.x, -via.z)
		var rig := TelecameraGiocatore.di(g)
		if rig and rig.bersaglio == g:
			rig.imbardata = g.rotation.y
	Rete.chiedi(&"mov/fine", {"n": int(v.get("n", -1))})


## Un punto dove si sta in piedi vicino a `q` (alla stessa quota, ±0,5 m), o INF.
func _posto_libero(g: Giocatore, q: Vector3) -> Vector3:
	var mondo := g.get_world_3d()
	if mondo == null:
		return Vector3.INF
	var spazio := mondo.direct_space_state
	var r := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.5, q + Vector3.DOWN * 0.6, Mondo.STRATO_MONDO))
	if r.is_empty():
		return Vector3.INF
	var piede := r["position"] as Vector3
	# il corpo in piedi, da 20 cm sopra i piedi (i gradini e le soglie non contano) fino a 5 cm sotto la cima
	var forma := CylinderShape3D.new()
	forma.radius = Giocatore.RAGGIO
	forma.height = Giocatore.ALTEZZA - 0.25
	var par := PhysicsShapeQueryParameters3D.new()
	par.shape = forma
	par.transform = Transform3D(Basis.IDENTITY, piede + Vector3.UP * (0.2 + forma.height * 0.5))
	par.collision_mask = Mondo.STRATO_MONDO
	par.exclude = [g.get_rid()]
	if not spazio.intersect_shape(par, 1).is_empty():
		return Vector3.INF
	return piede + Vector3.UP * 0.02


func _passo_linea(p: String, g: Giocatore, v: Dictionary) -> void:
	var punti: Array = v["punti"]
	var f := clampf(float(v["t"]) / float(v["durata"]), 0.0, 1.0)
	var lunghezza := 0.0
	for i in range(1, punti.size()):
		lunghezza += (punti[i] as Vector3).distance_to(punti[i - 1])
	var resta := lunghezza * f
	var pos: Vector3 = punti[0]
	var dir := Vector3.ZERO
	for i in range(1, punti.size()):
		var a: Vector3 = punti[i - 1]
		var b: Vector3 = punti[i]
		var l := a.distance_to(b)
		dir = b - a
		if resta <= l and l > 0.0:
			pos = a.lerp(b, resta / l)
			break
		resta -= l
		pos = b
	g.global_position = pos
	var oriz := Vector2(dir.x, dir.z)
	if oriz.length() > 0.2:
		g.rotation.y = atan2(-dir.x, -dir.z)
	if f >= 1.0:
		_guida.erase(p)
		if String(v.get("poi", "")) != "":
			g.imposta_bloccato(true, String(v["poi"]))
		else:
			g.imposta_bloccato(false)
		Rete.chiedi(&"mov/fine", {"n": int(v.get("n", -1))})


func _passo_spinta(p: String, g: Giocatore, v: Dictionary, dt: float) -> void:
	var avanti := 0.0
	var giro := 0.0
	if Rete.peer_di(p) == Rete.mio_id() and g.comandi_attivi and not _modale():
		avanti = Input.get_axis("muovi_indietro", "muovi_avanti")
		giro = Input.get_axis("muovi_destra", "muovi_sinistra")
	var prima := g.global_transform
	g.rotation.y += giro * GIRO_SPINTA * dt
	var dir := -g.global_basis.z.slide(Vector3.UP).normalized()
	g.velocity = dir * avanti * VELOCITA_SPINTA + Vector3.DOWN * 2.0
	g.move_and_slide()
	g.velocity = Vector3.ZERO
	if not _carrello_libero(g, String(v["arredo"]), _xf_spinto(g, v)):
		g.global_transform = prima
	var muove := absf(avanti) > 0.1 or absf(giro) > 0.1
	var anim := "spingi" if muove else "spingi_fermo"
	if g.animazione != anim:
		g.imposta_bloccato(true, anim)


## Il carrello ci sta in quel posto (non entra nei muri o negli altri arredi)?
func _carrello_libero(g: Giocatore, arredo: String, xf: Transform3D) -> bool:
	var corpo := _corpo_arredo(arredo)
	if corpo == null:
		return true
	var spazio := g.get_world_3d().direct_space_state
	var a: Node3D = Gioco.arredi().trova(arredo)
	var rel := a.global_transform.affine_inverse() * corpo.global_transform
	for f in corpo.get_children():
		if not f is CollisionShape3D or (f as CollisionShape3D).shape == null:
			continue
		var par := PhysicsShapeQueryParameters3D.new()
		par.shape = (f as CollisionShape3D).shape
		par.transform = xf * rel * (f as CollisionShape3D).transform * Transform3D(Basis.IDENTITY, Vector3.UP * 0.04)
		par.collision_mask = Mondo.STRATO_MONDO
		par.exclude = [corpo.get_rid(), g.get_rid()]
		par.margin = 0.0
		if not spazio.intersect_shape(par, 1).is_empty():
			return false
	return true


func _modale() -> bool:
	var ui: Node = Gioco.interfaccia
	return ui != null and ui.has_method("modale_aperto") and ui.modale_aperto()


# =====================================================================================================================
# Interagibili: scale e carrelli
# =====================================================================================================================

func _registra_scala(s: Dictionary) -> void:
	var id := String(s["id"])
	var n: Vector3 = s["normale"]
	Gioco.interazioni.aggiungi("scala:%s:basso" % id, {
		"punto": (s["basso"] as Vector3) + Vector3.UP * (1.0 * K) + n * 0.05, "nome": "Scala a pioli", "vista": false,
		"raggio": 1.3, "evidenzia": false,
		"visibile": func(chi: String) -> bool: return movimento(chi).is_empty(),
		"azioni": [{"testo": "Sali la scala a pioli", "anim": "", "fai": func(chi: String) -> void: _esito(chi, sali_scala(chi, id, false))}],
	})
	Gioco.interazioni.aggiungi("scala:%s:alto" % id, {
		"punto": (s["alto"] as Vector3) + Vector3.UP * 0.4, "nome": "Scala a pioli", "vista": false,
		"raggio": 1.3, "evidenzia": false,
		"visibile": func(chi: String) -> bool: return movimento(chi).is_empty(),
		"azioni": [{"testo": "Scendi la scala a pioli", "anim": "",
			"se": func() -> bool: return _botola_aperta(s), "no": "La botola è chiusa.",
			"fai": func(chi: String) -> void: _esito(chi, sali_scala(chi, id, true))}],
	})


func _esito(chi: String, motivo: String) -> void:
	if motivo != "":
		Gioco.messaggio(motivo, chi, "avviso")


## Fa del carrello (un arredo) qualcosa che si spinge e in cui ci si nasconde. Su tutti i computer.
func spingibile(arredo: String) -> void:
	if _spingibili.has(arredo) or Gioco.interazioni == null or Gioco.arredi() == null or Gioco.arredi().trova(arredo) == null:
		return
	_spingibili[arredo] = true
	# se il carrello è anche un contenitore (oggetti.json) le sue operazioni vengono prima: un solo interagibile
	var cont := ""
	if Gioco.oggetti:
		for c in Gioco.oggetti.contenitori:
			if String(Gioco.oggetti.contenitori[c].get("arredo", "")) == arredo:
				cont = c
	var azione := func(i: int) -> Dictionary:
		return {
			"testo": func(chi: String) -> String:
				var ops := _operazioni_carrello(chi, arredo, cont)
				return String(ops[i]["testo"]) if i < ops.size() else "",
			"fai": func(chi: String) -> void:
				var ops := _operazioni_carrello(chi, arredo, cont)
				if i < ops.size():
					(ops[i]["fai"] as Callable).call(),
			"anim": "",
		}
	if cont != "":
		Gioco.interazioni.togli("cont:" + cont)      # lo sostituisce questo
	Gioco.interazioni.aggiungi("carrello:" + arredo, {
		"arredo": arredo, "alza": 0.75 * K, "priorita": 0,
		"nome": func() -> String: return Gioco.oggetti.nome_contenitore(cont) if cont != "" else "Carrello",
		"evidenzia": func() -> Node3D: return Gioco.arredi().trova(arredo),
		"azioni": [azione.call(0), azione.call(1)],
	})


## Che cosa si può fare con un carrello, nell'ordine dei tasti: le operazioni del contenitore (metti, prendi), poi
## spingerlo e nascondersi (solo a mani vuote); mentre lo si spinge, lasciarlo; da nascosti, uscire.
func _operazioni_carrello(chi: String, arredo: String, cont: String) -> Array:
	var m := movimento(chi)
	if m.get("tipo") == "spinge":
		return [{"testo": "Lascia il carrello", "fai": func() -> void: lascia_arredo(chi)}] if m.get("arredo") == arredo else []
	if m.get("tipo") == "aggancio":
		return [{"testo": "Esci dal carrello", "fai": func() -> void: _esci_da_carrello(chi, arredo)}] \
			if (m["a"] as Dictionary).get("arredo", "") == arredo else []
	if not m.is_empty():
		return []
	var ops := []
	if cont != "" and Gioco.oggetti:
		for op in Gioco.oggetti.operazioni_contenitore(chi, cont):
			if String(op.get("testo", "")) != "" and op.has("fai"):
				ops.append(op)
	if Gioco.inventario(chi).get("mano", "") == "":
		if spinto_da(arredo) == "":
			ops.append({"testo": "Spingi il carrello", "fai": func() -> void: _esito(chi, spingi(chi, arredo))})
		ops.append({"testo": "Nasconditi nel carrello",
			"fai": func() -> void: aggancia(chi, {"arredo": arredo, "alza": [0.0, 0.35 * K, 0.0]}, "accovacciato", true)})
	return ops


func _esci_da_carrello(chi: String, arredo: String) -> void:
	var a: Node3D = Gioco.arredi().trova(arredo)
	var g := Gioco.giocatore(chi)
	if a == null or g == null:
		libera(chi)
		return
	for lato in [Vector3(0, 0, 0.9), Vector3(0, 0, -0.9), Vector3(1.0, 0, 0), Vector3(-1.0, 0, 0)]:
		var q := _posto_libero(g, a.global_transform * lato)
		if q != Vector3.INF:
			libera(chi, q)
			return
	libera(chi, a.global_position + Vector3.UP * 0.05)
