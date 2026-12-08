extends Node3D
## La parte visibile del sistema degli oggetti (src/gioco/oggetti.gd), uguale su ogni computer: un modello per ogni
## oggetto che sta in un posto che si vede (a terra, su un arredo, sotto una porta, in mano a un giocatore o a una
## persona, dentro un contenitore che mostra il contenuto), le parti degli arredi che fanno le veci di un oggetto
## (il piede di porco sul pannello, il mazzo nella borsa) e le parti mobili dei contenitori (sportelli, porte).
## Misura: ogni oggetto è grande Mondo.SCALA_ALTEZZE volte il suo modello, come gli arredi e come in mano
## (Personaggio.mano() ha già quella scala): appoggiato su un arredo scalato in altezza, la sua scala compensa quella
## dell'arredo (_a_misura); i posti dei contenitori, nel riferimento del modello, seguono da sé i piani scalati.
##
## In mano ai giocatori: come agli NPC (src/sim/vista_in_mano.gd, dati/oggetti_in_mano.json). Il tipo dice nel catalogo
## (oggetti.json, «in_mano») quale allestimento mostrare in ogni posa del giocatore ("" in piedi, "accovacciato",
## "seduto", o il nome di un'animazione, come "strofina"), e «in_mano_stato» il livello dei pezzi a livelli (il vassoio
## sporco è il vassoio pieno all'ultimo livello). I pezzi li mette VistaInMano (quella di Popolazione, o una sua se non
## c'è), sul corpo del giocatore, ogni fotogramma, con la stessa regola degli NPC: in mano (mano()), davanti alla pancia
## con le due mani sui fianchi (braccia), attaccati al corpo con le prese delle mani (corpo), sul tavolo davanti (appoggio).
## Tutto viene da cose che ogni computer sa già (il posto dell'oggetto, l'animazione e l'aspetto del giocatore): tutti
## vedono lo stesso. Il nodo dell'oggetto in mano al giocatore (Giocatore.in_mano) resta, vuoto: dice di chi è.
## Ombra di contatto: un oggetto posato (a terra, su un arredo, sotto una porta, nei posti di un contenitore) ha la sua
## macchia morbida sotto (_ombra: Ombre.aggiungi_cosa, nelle chiamate di disegno delle macchie delle persone); in mano a
## qualcuno, appeso alle sagome del pannello o in cima a una pila no.

const DURATA_APERTURA := 0.5
const K: float = preload("res://src/nucleo/mondo.gd").SCALA_ALTEZZE
const Visibilita := preload("res://src/edificio/visibilita.gd")
const VistaInMano := preload("res://src/sim/vista_in_mano.gd")
const Ombre := preload("res://src/stile/ombre.gd")
## Le animazioni dei giocatori in cui ci si muove (per i pezzi che oscillano, come il mocio).
const IN_MOTO: Array[String] = ["cammina", "corri", "accovacciato_cammina", "strofina", "corri_urgente"]
const ACCOVACCIATO: Array[String] = ["accovacciato", "accovacciato_cammina"]

var sistema: Node                    # oggetti.gd

var _nodi: Dictionary = {}           # id → Node3D (il contenitore del modello, dove sta l'oggetto)
var _in_mano: Dictionary = {}        # personaggio → id mostrato in mano
var _proto: Dictionary = {}          # "modello|nodo" → Node3D prototipo
var _su_arredo: Dictionary = {}      # id → true: oggetti appoggiati su arredi
var _preparati: Dictionary = {}      # contenitore → { parte, proprieta, chiusa, aperta, tween }
var _segnaposto: Dictionary = {}     # contenitore → Marker3D (contenitori su un punto del mondo)
var _specchiati: Dictionary = {}     # id arredo → true se in arredi.json ha la scala X negativa (modello specchiato)
var _allestiti: Dictionary = {}      # personaggio → {id, tipo, aspetto}: oggetti in mano mostrati con un allestimento
var _vista_mani: VistaInMano = null  # la propria, solo se non c'è Popolazione


func _exit_tree() -> void:
	for k in _proto:
		if is_instance_valid(_proto[k]):
			(_proto[k] as Node).free()
	_proto.clear()


func prepara_contenitori() -> void:
	for c in sistema.contenitori:
		prepara_contenitore(c)


func prepara_contenitore(c: String) -> void:
	_preparati.erase(c)
	_prepara(c)
	_disponi(c)


func _prepara(c: String) -> Dictionary:
	if _preparati.has(c):
		return _preparati[c]
	var d: Dictionary = sistema.contenitore(c)
	var info := {}
	var rif := riferimento(c)
	if rif != null and d.has("apribile"):
		var ap: Dictionary = d["apribile"]
		var parte := rif.find_child(String(ap.get("parte", "")), true, false) as Node3D
		if parte:
			var prop := String(ap.get("proprieta", "rotation:y"))
			var chiusa: float = float(parte.get_indexed(prop))
			var corsa := float(ap.get("corsa", 0.0))
			if prop.begins_with("rotation"):
				corsa = deg_to_rad(corsa)
				# in un modello specchiato le rotazioni attorno a Y e a Z cambiano verso (vedi arredi.gd)
				if _specchiato(c) and (prop.ends_with(":y") or prop.ends_with(":z")):
					corsa = -corsa
			info = {"parte": parte, "proprieta": prop, "chiusa": chiusa, "aperta": chiusa + corsa, "tween": null}
			parte.set_indexed(prop, info["aperta"] if sistema.aperto(c) else chiusa)
	if rif != null:
		_preparati[c] = info
	return info


## Se il contenitore si vede. Per un arredo conta l'arredo, non il suo modello: il portavassoi della mensa nasconde il
## modello e al suo posto mette il carrello vuoto con i vassoi (vista_scorte.gd).
func visibile(c: String) -> bool:
	var d: Dictionary = sistema.contenitore(c)
	if d.has("arredo"):
		var ar: Node3D = Gioco.arredi().trova(String(d["arredo"])) if Gioco.arredi() else null
		return ar != null and ar.is_visible_in_tree()
	var r := riferimento(c)
	return r != null and r.is_visible_in_tree()


## Il nodo di riferimento di un contenitore: il modello dell'arredo, la porta, il modello dell'oggetto, un segnaposto.
func riferimento(c: String) -> Node3D:
	var d: Dictionary = sistema.contenitore(c)
	if d.has("arredo"):
		var ar: Node3D = Gioco.arredi().trova(String(d["arredo"])) if Gioco.arredi() else null
		if ar == null:
			return null
		var m := ar.get_node_or_null(NodePath(String(ar.get_meta("nodo", "")))) as Node3D
		return m if m else ar
	if d.has("porta"):
		return Gioco.edificio().porta(String(d["porta"])) if Gioco.edificio() else null
	if d.has("oggetto"):
		var n := nodo(String(d["oggetto"]))
		return _modello_in(n) if n else null
	if d.has("nel_mondo"):
		if not _segnaposto.has(c):
			var m := Marker3D.new()
			m.name = "Contenitore_" + c
			var a: Array = d["nel_mondo"]
			add_child(m)
			m.global_position = Vector3(float(a[0]), float(a[1]), float(a[2]))
			_segnaposto[c] = m
			return m
		return _segnaposto[c]
	return null


## Che cosa si illumina quando il contenitore è a tiro: la parte che fa le veci di un oggetto, se ce n'è una in vista
## e il contenitore non ha altri posti (il piede di porco sul pannello); l'oggetto, se il contenitore è il posto di un
## oggetto solo (un posto, capienza 1: gli attrezzi dell'officina) e l'oggetto c'è; se no l'arredo intero, la porta,
## il modello.
func evidenziabile(c: String) -> Node3D:
	var d: Dictionary = sistema.contenitore(c)
	var rif := riferimento(c)
	if rif and d.has("parti") and not d.has("posti"):
		for t in d["parti"]:
			var parte := rif.find_child(String(d["parti"][t]), true, false) as Node3D
			if parte and parte.visible:
				return parte
	if rif and (d.get("posti", []) as Array).size() == 1 and int(d.get("capienza", 0)) == 1:
		var dentro: Array = sistema.contenuto(c)
		if dentro.size() == 1:
			var n := nodo(String(dentro[0]))
			if n and n.is_inside_tree():
				return n
		# il posto vuoto: niente da illuminare (la sagoma resta com'è); a tiro c'è solo per rimetterlo
		return null
	if d.has("arredo") and Gioco.arredi():
		return Gioco.arredi().trova(String(d["arredo"]))
	if d.has("porta"):
		var p := riferimento(c)
		return p.get_node_or_null("Modello") as Node3D if p else null
	return riferimento(c)


func punto_contenitore(c: String) -> Vector3:
	var d: Dictionary = sistema.contenitore(c)
	var rif := riferimento(c)
	if rif == null:
		return Vector3.INF
	if d.has("punto"):
		var a: Array = d["punto"]
		return rif.global_transform * _locale(c, Vector3(float(a[0]), float(a[1]), float(a[2])))
	if _segnaposto.has(c):
		return rif.global_position
	return rif.global_position + Vector3.UP * (0.8 * K)


## Un punto nel riferimento del modello di un contenitore, come sta davvero (con la X girata se l'arredo è specchiato).
func _locale(c: String, v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z) if _specchiato(c) else v


func _specchiato(c: String) -> bool:
	var ar := String(sistema.contenitore(c).get("arredo", ""))
	return ar != "" and _arredo_specchiato(ar)


## true se l'arredo è specchiato (in arredi.json ha la scala X negativa): le parti del modello hanno la X girata.
func _arredo_specchiato(id: String) -> bool:
	if _specchiati.is_empty():
		_specchiati["_letto"] = true
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dati/arredi.json"))
		if d is Array:
			for v in d:
				var s: Variant = v.get("scala")
				if s is Array and float(s[0]) < 0.0:
					_specchiati[String(v["id"])] = true
	return _specchiati.has(id)


func nodo(id: String) -> Node3D:
	var n: Node3D = _nodi.get(id)
	return n if is_instance_valid(n) else null


## Dove sta l'oggetto (per le interazioni): il suo modello, o la parte che ne fa le veci.
func posizione(id: String) -> Vector3:
	var n := nodo(id)
	if n:
		return n.global_position + Vector3.UP * (0.12 * K)
	return Vector3.INF


# ---------------------------------------------------------------------------------------------------------- aggiorna

## L'oggetto ha cambiato posto (o è nato, o non c'è più): rifà il suo modello.
func aggiorna(id: String, prima: Dictionary) -> void:
	_togli(id)
	if prima.get("a") == "dentro":
		_disponi(String(prima.get("in", "")))
	var o: Variant = sistema._oggetti.get(id)
	if o == null:
		return
	var tipo := String(o["tipo"])
	var p: Dictionary = o["posto"]
	match String(p.get("a", "")):
		"terra":
			var n := _crea(id, tipo, "a_terra")
			add_child(n)
			n.global_transform = Transform3D(Basis(Vector3.UP, float(p.get("rot", 0.0))), p.get("pos", Vector3.ZERO) as Vector3)
			_a_misura(n)
			_strato(n)
			_ombra(n, true)
		"arredo":
			var ar: Node3D = Gioco.arredi().trova(String(p.get("arredo", ""))) if Gioco.arredi() else null
			if ar:
				var rif := ar.get_node_or_null(NodePath(String(ar.get_meta("nodo", "")))) as Node3D
				var n := _crea(id, tipo, "a_terra")
				(rif if rif else ar).add_child(n)
				var a: Array = p.get("pos", [0, 0, 0])
				var q := Vector3(float(a[0]), float(a[1]), float(a[2]))
				if _arredo_specchiato(String(p.get("arredo", ""))):
					q.x = -q.x
				n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(p.get("rot", 0.0)))), q)
				_a_misura(n)
				_strato(n)
				_ombra(n, false)
		"porta":
			var porta: Porta = Gioco.edificio().porta(String(p.get("porta", ""))) if Gioco.edificio() else null
			if porta:
				var n := _crea(id, tipo, "a_terra")
				porta.add_child(n)
				n.transform = _sotto_porta(porta)
				_a_misura(n)
				_strato(n)
				_ombra(n, true)
		"mano":
			var chi := String(p.get("chi", ""))
			var g := Gioco.giocatore(chi)
			if g and g.has_method("in_mano"):
				var allestito := not (sistema.definizione(tipo).get("in_mano", {}) as Dictionary).is_empty()
				var n := _crea(id, tipo, "presa", allestito)
				g.in_mano(n)
				_in_mano[chi] = id
				if allestito:
					_allestiti[chi] = {"id": id, "tipo": tipo, "aspetto": ""}
					_allestisci(chi, 0.0)
		"persona":
			var pop := Gioco.partita().get_node_or_null("Popolazione") if Gioco.partita() else null
			var corpo: Node = pop.call("corpo", int(p.get("id", -1))) if pop and pop.has_method("corpo") else null
			if corpo and corpo.has_method("mano"):
				var n := _crea(id, tipo, "presa")
				(corpo.call("mano") as Node3D).add_child(n)
				Stile.applica(n)
		"dentro":
			_disponi(String(p.get("in", "")))
	# un oggetto che è anche un contenitore (la borsa): rimette a posto il suo contenuto sul modello nuovo
	for c in sistema.contenitori:
		if String(sistema.contenitori[c].get("oggetto", "")) == id:
			_preparati.erase(c)
			_disponi(c)


func _togli(id: String) -> void:
	for chi in _allestiti.keys():
		if _allestiti[chi]["id"] == id:
			_smonta(chi)
	for chi in _in_mano.keys():
		if _in_mano[chi] == id:
			_in_mano.erase(chi)
			var g := Gioco.giocatore(chi)
			if g and g.has_method("in_mano") and g.oggetto_in_mano() == _nodi.get(id):
				g.in_mano(null)
	_libera(_nodi.get(id))
	_nodi.erase(id)


## Toglie un modello dal mondo; una parte di arredo che fa le veci di un oggetto si nasconde soltanto.
func _libera(n: Variant) -> void:
	if not is_instance_valid(n):
		return
	var nn := n as Node3D
	if nn.has_meta("fa_le_veci"):
		nn.visible = false
		return
	if nn.get_parent():
		nn.get_parent().remove_child(nn)
	nn.queue_free()


## Dispone il contenuto di un contenitore: le parti che fanno le veci degli oggetti, e i modelli nei posti.
func _disponi(c: String) -> void:
	if c == "" or sistema.contenitore(c).is_empty():
		return
	var d: Dictionary = sistema.contenitore(c)
	var rif := riferimento(c)
	_prepara(c)
	var dentro: Array = sistema.contenuto(c)
	for id in dentro:
		_libera(_nodi.get(id))
		_nodi.erase(id)
	var parti: Dictionary = d.get("parti", {})
	var presenti := {}
	var si_vede: bool = String(d.get("contenuto", "sempre")) == "sempre" or (String(d.get("contenuto", "")) == "aperto" and sistema.aperto(c))
	var posti: Array = d.get("posti", [])
	# i tipi con i posti loro (la rastrelliera: i listelli su un braccio, le tavole su un altro) li contano a parte
	var posti_tipo: Dictionary = d.get("posti_tipo", {})
	var k := 0
	var k_tipo := {}
	for id in dentro:
		var tipo: String = sistema.tipo_di(id)
		if parti.has(tipo) and not presenti.has(tipo):
			presenti[tipo] = id
			continue
		if not si_vede or rif == null:
			continue
		var suoi := posti_tipo.has(tipo)
		var lista: Array = posti_tipo[tipo] if suoi else posti
		var i: int = int(k_tipo.get(tipo, 0)) if suoi else k
		var a: Array = lista[i % lista.size()] if not lista.is_empty() else [0, 0.5, 0]
		# un posto con la rotazione: [x, y, z, ry] (gradi attorno a Y, l'oggetto posato come a terra) o
		# [x, y, z, rx, ry, rz] (l'oggetto girato così com'è, col centro nel punto: gli attrezzi appesi alle sagome)
		var n := _crea(id, tipo, "posto" if a.size() >= 6 else "a_terra")
		rif.add_child(n)
		n.position = _locale(c, Vector3(float(a[0]), float(a[1]) + 0.02 * int(i / maxi(lista.size(), 1)), float(a[2])))
		if a.size() >= 4:
			n.basis = _rotazione_posto(c, a)
		_a_misura(n)
		_strato(n)
		if a.size() < 6 and i < lista.size():
			_ombra(n, false)
		if suoi:
			k_tipo[tipo] = i + 1
		else:
			k += 1
	if rif:
		# un contenitore con la dotazione non ancora nata (l'armadietto mai aperto) mostra le parti com'è il modello
		var intatto: bool = d.has("dotazione") and not sistema.dotato(c)
		for tipo in parti:
			var parte := rif.find_child(String(parti[tipo]), true, false) as Node3D
			if parte:
				if not parte.has_meta("fa_le_veci"):
					Stile.intero_posato(parte)          # come gli oggetti: la vista isometrica non la taglia
				parte.set_meta("fa_le_veci", true)      # _libera la nasconde invece di toglierla
				parte.visible = presenti.has(tipo) or intatto
				if presenti.has(tipo):
					_nodi[presenti[tipo]] = parte


## La rotazione di un posto con 4 valori (gradi attorno a Y) o con 6 (gradi attorno a X, Y, Z, nell'ordine di
## Basis.from_euler: prima Z, poi X, poi Y). In un arredo specchiato (X girata) le rotazioni attorno a Y e a Z cambiano
## verso. Sotto un arredo scalato solo in altezza vanno bene solo le rotazioni attorno a Y (le altre lo storcerebbero):
## i posti a 6 valori stanno sugli arredi a scala uniforme (il pannello a sagome).
func _rotazione_posto(c: String, a: Array) -> Basis:
	var r := Vector3(0.0, float(a[3]), 0.0) if a.size() < 6 else Vector3(float(a[3]), float(a[4]), float(a[5]))
	if _specchiato(c):
		r = Vector3(r.x, -r.y, -r.z)
	return Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)))


## Apre o chiude la parte mobile di un contenitore (su ogni computer, quando cambia lo stato).
func anima_contenitore(c: String, si: bool) -> void:
	var info := _prepara(c)
	if not info.is_empty():
		var parte: Node3D = info["parte"]
		if info.get("tween") is Tween and (info["tween"] as Tween).is_valid():
			(info["tween"] as Tween).kill()
		if parte.is_inside_tree():
			var t := parte.create_tween()
			t.tween_property(parte, NodePath(String(info["proprieta"])), info["aperta"] if si else info["chiusa"], DURATA_APERTURA) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			info["tween"] = t
		else:
			parte.set_indexed(String(info["proprieta"]), info["aperta"] if si else info["chiusa"])
	_disponi(c)


# ---------------------------------------------------------------------------------------------------- in mano ai giocatori

func _process(dt: float) -> void:
	for chi in _allestiti.keys():
		_allestisci(chi, dt)


## L'allestimento che il tipo `tipo` mostra nella posa (animazione) `posa`: [allestimento, stato]; "" = niente.
func allestimento_per(tipo: String, posa: String) -> Array:
	var d: Dictionary = sistema.definizione(tipo)
	var m: Dictionary = d.get("in_mano", {})
	var chiave := ""
	if m.has(posa):
		chiave = posa
	elif posa in Personaggio.POSE_SEDUTE:
		chiave = "seduto"
	elif posa in ACCOVACCIATO:
		chiave = "accovacciato"
	return [String(m.get(chiave, m.get("", ""))), int(d.get("in_mano_stato", 0))]


## La chiave del giocatore in VistaInMano (gli NPC hanno id da 0 in su).
static func chiave_giocatore(chi: String) -> int:
	return -1 - maxi(0, "ABCD".find(chi))


## Mette (o aggiorna) i pezzi dell'oggetto in mano a `chi` secondo la sua posa di adesso.
func _allestisci(chi: String, dt: float) -> void:
	var a: Dictionary = _allestiti[chi]
	var g := Gioco.giocatore(chi)
	var vm := _vista_in_mano()
	if g == null or vm == null or not is_instance_valid(g.figura()):
		return
	var fig: Personaggio = g.figura()
	var k := chiave_giocatore(chi)
	# un altro aspetto (travestimento): i pezzi si rimettono sulle misure del corpo nuovo
	if String(a["aspetto"]) != fig.aspetto:
		vm.togli(k, fig)
		a["aspetto"] = fig.aspetto
	var al := allestimento_per(String(a["tipo"]), g.animazione)
	var prima: String = vm.allestimento_di(k)
	vm.aggiorna(k, fig, al[0], al[1], g.piano(), g.animazione, g.animazione in IN_MOTO, dt)
	if vm.allestimento_di(k) != prima and g.has_method("aggiorna_materiali"):
		g.aggiorna_materiali()


func _smonta(chi: String) -> void:
	var g := Gioco.giocatore(chi)
	var vm := _vista_in_mano()
	if vm and g and is_instance_valid(g.figura()):
		vm.togli(chiave_giocatore(chi), g.figura())
	_allestiti.erase(chi)


## I pezzi di quello che `chi` ha in mano adesso (per le prove e le foto).
func pezzi_in_mano(chi: String) -> Array:
	var vm := _vista_in_mano()
	return vm.pezzi_di(chiave_giocatore(chi)) if vm and _allestiti.has(chi) else []


## L'allestimento mostrato adesso in mano a `chi` ("" se nessuno).
func allestimento_in_mano(chi: String) -> String:
	var vm := _vista_in_mano()
	return vm.allestimento_di(chiave_giocatore(chi)) if vm and _allestiti.has(chi) else ""


## La VistaInMano di Popolazione (stessi prototipi degli NPC), o una propria se la partita non ha Popolazione.
func _vista_in_mano() -> VistaInMano:
	var pop: Node = Gioco.partita().get_node_or_null("Popolazione") if Gioco.partita() else null
	if pop and pop.get("in_mano") is VistaInMano:
		return pop.get("in_mano")
	if _vista_mani == null:
		_vista_mani = VistaInMano.new(self)
	return _vista_mani


# ---------------------------------------------------------------------------------------------------------- modelli

## Un modello nuovo dell'oggetto: un Node3D con dentro il pezzo del .glb, messo come dice il catalogo (`come`:
## "a_terra" o "presa"). `vuoto`: solo il Node3D (in mano a un giocatore, quando i pezzi li mette l'allestimento).
func _crea(id: String, tipo: String, come: String, vuoto := false) -> Node3D:
	var radice := Node3D.new()
	radice.name = "Ogg_" + id
	if vuoto:
		radice.set_meta("allestito", true)
		_nodi[id] = radice
		return radice
	var d: Dictionary = sistema.definizione(tipo)
	var m := _modello(String(d.get("modello", "")), String(d.get("nodo", "")))
	if m == null:
		m = _segnaposto_modello()
	radice.add_child(m)
	var v: Dictionary = d.get(come, {})
	if come == "presa":
		var pos: Array = v.get("pos", [0, 0, 0])
		var rot: Array = v.get("rot", [0, 0, 0])
		m.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(rot[0])), deg_to_rad(float(rot[1])), deg_to_rad(float(rot[2])))),
			Vector3(float(pos[0]), float(pos[1]), float(pos[2])))
	else:
		var rot: Array = v.get("rot", [0, 0, 0])
		m.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(rot[0])), deg_to_rad(float(rot[1])), deg_to_rad(float(rot[2])))),
			Vector3(0, float(v.get("alza", 0.0)), 0))
	_nodi[id] = radice
	return radice


func _modello(file: String, nome_nodo: String) -> Node3D:
	if file.is_empty():
		return null
	var chiave := file + "|" + nome_nodo
	if not _proto.has(chiave):
		var proto: Node3D = null
		var radice: Node3D = Stile.modello(file)
		if radice:
			var n := radice.find_child(nome_nodo, true, false) as Node3D if nome_nodo != "" else radice
			if n and n != radice:
				n.get_parent().remove_child(n)
				radice.free()
			proto = n
			if proto:
				proto.transform = Transform3D.IDENTITY
				# gli oggetti delle regole non si tagliano nella vista isometrica (Stile.intero): sopra un armadio o
				# appesi al pannello degli attrezzi si vedono anche più in alto del taglio, e si possono scegliere
				Stile.intero_posato(proto)
		_proto[chiave] = proto
	var p: Node3D = _proto[chiave]
	return p.duplicate() as Node3D if p else null


## La scala di `n` perché nel mondo sia grande K volte il suo modello, qualunque sia la scala di chi lo porta (un arredo
## scalato solo in altezza, uno uniforme, una porta, la borsa in mano). Chi lo porta ha la X e la Z con la stessa scala,
## così una rotazione attorno a Y resta una rotazione.
func _a_misura(n: Node3D) -> void:
	var s := Vector3.ONE
	var x: Node = n.get_parent()
	while x is Node3D:
		s *= (x as Node3D).transform.basis.get_scale()
		x = x.get_parent()
	n.scale = Vector3(K / maxf(s.x, 0.001), K / maxf(s.y, 0.001), K / maxf(s.z, 0.001))


## Lo strato di resa del piano dove sta l'oggetto posato (Visibilita.CONTENUTO), come gli arredi: così si disegna
## solo se il suo piano si vede (un estintore del sotterraneo non galleggia sopra il piano terra tolto di vista).
func _strato(n: Node3D) -> void:
	var x: Node = n.get_parent()
	while x != null and not x.has_meta("strato"):
		x = x.get_parent()
	var s := 0
	if x != null:
		s = int(x.get_meta("strato"))
	elif n.is_inside_tree():
		s = int(Visibilita.CONTENUTO.get(Visibilita.piano_di(n.global_position.y), 0))
	if s != 0:
		Visibilita.etichetta(n, s)


## La macchia di contatto di un oggetto posato, nel riferimento del suo nodo (dritto, con la base dell'oggetto
## all'origine): l'impronta del suo modello (Ombre.dettaglio_ingombro), e sparisce quando non si disegna più lui
## (visibility range). `a_terra`: sul calpestio che si vede (la finitura del pavimento sta qualche millimetro sopra la
## lastra su cui l'oggetto è posato). Se ne va con il nodo.
func _ombra(n: Node3D, a_terra: bool) -> void:
	if not n.is_inside_tree() or n.global_transform.basis.y.normalized().dot(Vector3.UP) < 0.95:
		return
	var box := AABB()
	var vuoto := true
	var distanza := 0.0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var x: Node = mi
		while x != n and x is Node3D:
			xf = (x as Node3D).transform * xf
			x = x.get_parent()
		var b := xf * mi.mesh.get_aabb()
		box = b if vuoto else box.merge(b)
		vuoto = false
		# la distanza della macchia: quella del pezzo che si vede più lontano (0 = sempre)
		if mi.visibility_range_end <= 0.0:
			distanza = -1.0
		elif distanza >= 0.0:
			distanza = maxf(distanza, mi.visibility_range_end)
	if vuoto:
		return
	var scala := n.global_transform.basis.get_scale().x
	var voce := Ombre.dettaglio_ingombro(box, scala, maxf(distanza, 0.0))
	if voce.is_empty():
		return
	if a_terra:
		var q: float = Stile.ombre_contatto().calpestio(n.global_position)
		if not is_nan(q) and q > n.global_position.y and q - n.global_position.y < 0.05:
			var t: Transform3D = voce[0]
			t.origin.y += (q - n.global_position.y) / maxf(scala, 0.001)
			voce[0] = t
	Stile.ombre_contatto().aggiungi_cosa(n, [voce])


func _segnaposto_modello() -> Node3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.15, 0.1, 0.15)
	mi.mesh = b
	mi.material_override = Stile.variante(Stile.materiale_palette("giallo_sicurezza"), Stile.INTERO, null, true)
	return mi


func _modello_in(radice: Node3D) -> Node3D:
	if radice.get_child_count() > 0 and radice.get_child(0) is Node3D:
		return radice.get_child(0)
	return radice


## Dove sta un oggetto posato sotto una porta: a terra nel vano, spostato verso il lato dove si apre il battente.
func _sotto_porta(p: Porta) -> Transform3D:
	if p.tipo == "botola" or p.tipo == "sportello":
		return Transform3D(Basis.IDENTITY, Vector3(0.5, 0.0, 0.0))
	var lungo := _asse_porta(p)
	var lato := Vector3(lungo.z, 0, -lungo.x)
	return Transform3D(Basis(Vector3.UP, atan2(lungo.x, lungo.z) + PI / 2.0), lato * 0.32 + lungo * (p.larghezza * 0.25))


## L'asse del vano di una porta (orizzontale), dalle piante.
static func _asse_porta(p: Porta) -> Vector3:
	var parti := p.id.split(":")
	if parti.size() == 2 and parti[1].is_valid_int():
		var ap: Array = Mondo.pianta(parti[0]).get("aperture", [])
		var i := int(parti[1])
		if i < ap.size():
			return Vector3(1, 0, 0) if ap[i].get("ax") == "h" else Vector3(0, 0, 1)
	return Vector3(1, 0, 0)
