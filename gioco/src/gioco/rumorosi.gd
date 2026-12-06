extends Node
## Rumorosi (Gioco.rumorosi) — gli oggetti che cadono se ci si va addosso: il secchio di lamiera (in cucina e nel
## deposito del sotterraneo) e la pila dei vassoi di scorta (in mensa). REGOLE.md, «Gli oggetti che servono a giocare».
## Vive in Partita/Regole su ogni computer; decide solo il server, tutti disegnano dallo stato condiviso (anche chi
## entra a partita iniziata trova il secchio per terra).
##
## GLI OGGETTI: gli arredi con l'etichetta «rumoroso» (strumenti/arredi/aggiunte/gioco.js, modello R1); per terra si
##   mostra il nodo di CADUTI (stesso file, stessa origine) al posto di quello in piedi, senza collisione.
## LA REGOLA (server, ogni CONTROLLO secondi): un giocatore in piedi (non accovacciato) che tocca l'oggetto (il suo
##   corpo a meno di Regole.RUMOROSO_CONTATTO dalla scatola di collisione) andando ad almeno Regole.RUMOROSO_VELOCITA
##   (a passo o di corsa: la velocità si misura dagli spostamenti, così vale uguale per i giocatori degli altri computer)
##   lo fa cadere. Lo stato cambia, su tutti i computer suona la caduta, e nella simulazione c'è un rumore (Sim.rumore,
##   tipo Regole.RUMOROSO_TIPO) nel punto libero davanti all'oggetto (punto_rumore): la pattuglia più vicina che lo
##   sente a piedi va a controllare, come per ogni rumore (la simulazione sceglie chi). Accovacciati ci si passa
##   accanto senza farlo cadere. Le persone della simulazione non lo urtano mai: non toccano i corpi fisici, e i posti
##   sono fuori dai loro cammini (in una giornata intera nessuno passa a meno di 0,9 m dal centro di un oggetto senza
##   un muro in mezzo: test/gioco_oggetti/prova_lavagna.gd).
## RIMESSO A POSTO: quando un agente gli arriva a meno di Regole.RUMOROSO_RIMETTE_METRI (di solito quello venuto a
##   controllare), o dopo Regole.RUMOROSO_RIMESSO_SECONDI se non viene nessuno, o a giorno nuovo. Rimesso, per
##   Regole.RUMOROSO_ATTESA_SECONDI non cade più: un rumore per volta, niente fracasso doppio né agenti richiamati a
##   ripetizione dallo stesso secchio. I tempi sono quelli della simulazione (Sim.tempo).
##
## INTERFACCIA
##   oggetti() -> Array                    (tutti) gli id degli oggetti rumorosi
##   caduto(id) -> bool                    (tutti) è per terra adesso
##   punto_rumore(id) -> Vector2           (tutti) dove la simulazione sente il rumore (e dove va a guardare l'agente)
##   fai_cadere(id, personaggio) -> bool   (server) lo fa cadere come se ci fosse andato addosso (prove); false se è
##                                         già per terra o rimesso da poco
##   rimetti(id, agente := -1)             (server) lo rimette in piedi (e comincia l'attesa)
##   signal caduto_ora(id, personaggio, sentito: Array)   (server) è caduto; sentito: gli id delle persone che hanno
##                                         sentito il rumore (Sim.rumore: agenti e detenuti)
##   signal rimesso(id, agente: int)       (server) è di nuovo in piedi (agente -1: nessuno, è passato il tempo)
## STATO: "rumorosi/<id>" { caduto: true, da: personaggio, t: Sim.tempo() } per terra, { fino: Sim.tempo() } rimesso da
##   poco (fino ad allora non cade); manca = in piedi.
## EVENTI: &"rumoroso" { id, cosa: "cade" | "rimesso" }   i suoni, una volta (non per chi entra dopo)

signal caduto_ora(id: String, personaggio: String, sentito: Array)
signal rimesso(id: String, agente: int)

const ETICHETTA := "rumoroso"
const MODELLO := "R1-oggetti-rumorosi"
## Il nodo da caduto per ogni nodo in piedi.
const CADUTI := {"R1_Secchio": "R1_SecchioCaduto", "R1_PilaVassoi": "R1_VassoiCaduti"}
## [suono della caduta, suono di quando lo rimettono a posto] (dati/suoni.json)
const SUONI := {"R1_Secchio": ["cade_duro", "posa_metallo"], "R1_PilaVassoi": ["vassoi_cadono", "metti_vassoi"]}
## [il nome, come cade] per il messaggio a chi l'ha urtato
const NOMI := {"R1_Secchio": ["il secchio", "è caduto"], "R1_PilaVassoi": ["la pila dei vassoi", "è caduta"]}
const CONTROLLO := 0.1               # secondi veri fra un controllo degli urti e l'altro
const CONTROLLO_CADUTI := 0.25       # e fra un controllo degli oggetti per terra e l'altro
const DAVANTI := 0.9                 # metri davanti all'oggetto: il punto del rumore
const SALTO := 1.0                   # metri in un controllo: più di così è un teletrasporto, non una camminata
const Visibilita := preload("res://src/edificio/visibilita.gd")
const DISTANZE: Array = preload("res://src/arredi/arredi.gd").DISTANZE

var _oggetti := {}                   # id → { nodo, piano, modello: nodo in piedi, caduto: nodo per terra o null,
                                     #        forme: [CollisionShape3D], tipo }
var _prototipi := {}                 # nodo da caduto → prototipo (copie che condividono mesh e materiali)
var _scena: Node3D = null            # il glb R1 (tiene vivi i prototipi)
var _prima := {}                     # (server) personaggio → [piano, Vector2] all'ultimo controllo
var _attesa := 0.0
var _attesa_caduti := 0.0


func _ready() -> void:
	Gioco.iscrivi("rumorosi", self)
	Rete.stato_cambiato.connect(_su_stato)
	Rete.evento.connect(_su_evento)
	Gioco.giorno_iniziato.connect(_su_giorno)
	_collega.call_deferred()


func _exit_tree() -> void:
	if _scena:
		_scena.free()
		_scena = null


func _collega() -> void:
	var ar := Gioco.arredi()
	if ar == null:
		return
	for a: Node3D in ar.con_etichetta(ETICHETTA):
		var nodo := String(a.get_meta("nodo", ""))
		if not CADUTI.has(nodo):
			continue
		var forme := []
		var corpo := a.get_node_or_null("Collisione")
		if corpo:
			for c in corpo.get_children():
				if c is CollisionShape3D:
					forme.append(c)
		_oggetti[String(a.name)] = {"nodo": a, "piano": String(a.get_meta("piano", "pt")), "tipo": nodo,
			"modello": a.get_node_or_null(NodePath(nodo)), "caduto": null, "forme": forme}
	for id in _oggetti:
		_disegna(id)


# =====================================================================================================================
# Lettura (tutti)
# =====================================================================================================================

func oggetti() -> Array:
	return _oggetti.keys()


func caduto(id: String) -> bool:
	var v: Variant = Rete.leggi_stato("rumorosi/" + id, null)
	return v is Dictionary and bool((v as Dictionary).get("caduto", false))


func punto_rumore(id: String) -> Vector2:
	var o: Dictionary = _oggetti.get(id, {})
	if o.is_empty():
		return Vector2.INF
	var a: Node3D = o["nodo"]
	var avanti := -a.global_basis.z
	var f := Vector2(avanti.x, avanti.z).normalized()
	return Mondo.a_pianta(a.global_position) + f * DAVANTI


## La distanza (in pianta) fra un punto e la scatola di collisione dell'oggetto in piedi.
func _distanza(o: Dictionary, p: Vector3) -> float:
	var d := INF
	for cs: CollisionShape3D in o["forme"]:
		if not is_instance_valid(cs) or not (cs.shape is BoxShape3D):
			continue
		var mezzo: Vector3 = (cs.shape as BoxShape3D).size / 2.0
		var loc := cs.global_transform.affine_inverse() * Vector3(p.x, cs.global_position.y, p.z)
		var vicino := cs.global_transform * Vector3(clampf(loc.x, -mezzo.x, mezzo.x), loc.y, clampf(loc.z, -mezzo.z, mezzo.z))
		d = minf(d, Vector2(vicino.x - p.x, vicino.z - p.z).length())
	if d == INF:
		d = Mondo.a_pianta((o["nodo"] as Node3D).global_position).distance_to(Mondo.a_pianta(p)) - 0.2
	return d


# =====================================================================================================================
# Server
# =====================================================================================================================

func fai_cadere(id: String, chi: String) -> bool:
	if not Gioco.sono_server() or not _oggetti.has(id) or not _puo_cadere(id):
		return false
	var o: Dictionary = _oggetti[id]
	Rete.imposta_stato("rumorosi/" + id, {"caduto": true, "da": chi, "t": Sim.tempo()})
	Rete.annuncia(&"rumoroso", {"id": id, "cosa": "cade"})
	var q := punto_rumore(id)
	var r: Dictionary = Sim.rumore(String(o["piano"]), q.x, q.y, Regole.RUMOROSO_TIPO)
	if chi != "":
		var nome: Array = NOMI.get(o["tipo"], ["qualcosa", "è caduto"])
		Gioco.messaggio("Hai urtato %s: %s con un gran fracasso." % nome, chi, "avviso")
	caduto_ora.emit(id, chi, r.get("sentito", []))
	return true


func rimetti(id: String, agente: int = -1) -> void:
	if not Gioco.sono_server() or not caduto(id):
		return
	Rete.imposta_stato("rumorosi/" + id, {"fino": Sim.tempo() + Regole.RUMOROSO_ATTESA_SECONDI})
	Rete.annuncia(&"rumoroso", {"id": id, "cosa": "rimesso"})
	rimesso.emit(id, agente)


func _puo_cadere(id: String) -> bool:
	var v: Variant = Rete.leggi_stato("rumorosi/" + id, null)
	if not v is Dictionary:
		return true
	var d: Dictionary = v
	return not d.get("caduto", false) and Sim.tempo() >= float(d.get("fino", 0.0))


func _process(dt: float) -> void:
	if _oggetti.is_empty() or not Gioco.sono_server():
		return
	_attesa -= dt
	if _attesa <= 0.0:
		var passo := CONTROLLO - _attesa
		_attesa = CONTROLLO
		_controlla_urti(passo)
	_attesa_caduti -= dt
	if _attesa_caduti <= 0.0:
		_attesa_caduti = CONTROLLO_CADUTI
		_controlla_caduti()


## Chi va addosso a un oggetto in piedi lo fa cadere (vedi in cima).
func _controlla_urti(passo: float) -> void:
	for p in Gioco.PERSONAGGI:
		var g := Gioco.giocatore(p)
		if g == null or not g.is_inside_tree():
			_prima.erase(p)
			continue
		var piano := g.piano()
		var q := g.pianta()
		var prima: Array = _prima.get(p, [])
		_prima[p] = [piano, q]
		if prima.is_empty() or prima[0] != piano or g.accovacciato:
			continue
		var spostamento := q.distance_to(prima[1])
		if spostamento > SALTO or spostamento / maxf(passo, 0.02) < Regole.RUMOROSO_VELOCITA:
			continue
		for id in _oggetti:
			var o: Dictionary = _oggetti[id]
			if o["piano"] != piano or not _puo_cadere(id):
				continue
			if _distanza(o, g.global_position) - Giocatore.RAGGIO <= Regole.RUMOROSO_CONTATTO:
				fai_cadere(id, p)


## Gli oggetti per terra: li rimette a posto un agente che arriva lì, o il tempo.
func _controlla_caduti() -> void:
	var ora := Sim.tempo()
	for id in _oggetti:
		var v: Variant = Rete.leggi_stato("rumorosi/" + id, null)
		if not v is Dictionary:
			continue
		var d: Dictionary = v
		if not d.get("caduto", false):
			if ora >= float(d.get("fino", 0.0)):
				Rete.imposta_stato("rumorosi/" + id, null)       # l'attesa è finita: di nuovo come la mattina
			continue
		if ora - float(d.get("t", ora)) >= Regole.RUMOROSO_RIMESSO_SECONDI or ora < float(d.get("t", 0.0)):
			rimetti(id, -1)
			continue
		var o: Dictionary = _oggetti[id]
		var c := Mondo.a_pianta((o["nodo"] as Node3D).global_position)
		for pe in Sim.persone:
			if pe.get("tipo") == "agente" and pe.get("visibile", false) and String(pe.get("piano", "")) == o["piano"] \
					and Vector2(float(pe["x"]), float(pe["y"])).distance_to(c) <= Regole.RUMOROSO_RIMETTE_METRI:
				rimetti(id, int(pe["id"]))
				break


func _su_giorno(_g: int) -> void:
	_prima.clear()
	if not Gioco.sono_server():
		return
	for id in _oggetti:
		Rete.imposta_stato("rumorosi/" + id, null)


# =====================================================================================================================
# Disegno e suoni (tutti)
# =====================================================================================================================

func _su_stato(chiave: String, _valore: Variant) -> void:
	if chiave.begins_with("rumorosi/"):
		_disegna(chiave.substr(9))


func _su_evento(nome: StringName, a: Dictionary) -> void:
	if nome != &"rumoroso":
		return
	var o: Dictionary = _oggetti.get(String(a.get("id", "")), {})
	if o.is_empty():
		return
	var suoni: Array = SUONI.get(o["tipo"], ["cade_duro", "posa_metallo"])
	var cade := String(a.get("cosa", "")) == "cade"
	var evento := String(suoni[0] if cade else suoni[1])
	var dove := (o["nodo"] as Node3D).global_position + Vector3.UP * 0.3
	if Gioco.suoni and Gioco.suoni.has_method("suona_mondo"):
		Gioco.suoni.suona_mondo(evento, dove, {"piano": String(o["piano"])})
	else:
		Suoni.suona(evento, dove, {"piano": String(o["piano"])})


## In piedi o per terra, secondo lo stato.
func _disegna(id: String) -> void:
	var o: Dictionary = _oggetti.get(id, {})
	if o.is_empty() or not is_instance_valid(o["nodo"]):
		return
	var giu := caduto(id)
	var m: Node3D = o["modello"]
	if m and is_instance_valid(m):
		m.visible = not giu
	for cs: CollisionShape3D in o["forme"]:
		if is_instance_valid(cs):
			cs.set_deferred("disabled", giu)
	if giu and o["caduto"] == null:
		o["caduto"] = _nodo_caduto(o)
	if o["caduto"] and is_instance_valid(o["caduto"]):
		(o["caduto"] as Node3D).visible = giu


## Il modello da caduto, figlio dell'arredo, messo come quello in piedi (una copia del prototipo: mesh condivise).
func _nodo_caduto(o: Dictionary) -> Node3D:
	var nome := String(CADUTI.get(o["tipo"], ""))
	if not _prototipi.has(nome):
		if _scena == null:
			_scena = Stile.modello(MODELLO)
			if _scena == null:
				return null
			Stile.unisci_superfici(_scena)
		var p: Node3D = _scena.get_node_or_null(NodePath(nome))
		if p == null:
			push_warning("Rumorosi: manca %s in %s" % [nome, MODELLO])
			return null
		p.transform = Transform3D.IDENTITY
		_distanze(p)
		_prototipi[nome] = p
	var c: Node3D = (_prototipi[nome] as Node3D).duplicate()
	c.name = nome
	var m: Node3D = o["modello"]
	if m and is_instance_valid(m):
		c.transform = m.transform
	else:
		c.rotation.y = PI
	(o["nodo"] as Node3D).add_child(c)
	var piano := String(o["piano"])
	if Visibilita.CONTENUTO.has(piano):
		Visibilita.etichetta(c, Visibilita.CONTENUTO[piano])
	return c


## Come gli arredi: i pezzi piccoli non si disegnano da lontano e non fanno ombra.
static func _distanze(n: Node) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var g := n as MeshInstance3D
		var s := g.mesh.get_aabb().size
		var lato := maxf(s.x, maxf(s.y, s.z))
		for d in DISTANZE:
			if lato < float(d[0]):
				g.visibility_range_end = float(d[1])
				g.visibility_range_end_margin = 1.0
				break
		if lato < 0.3:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_distanze(c)
