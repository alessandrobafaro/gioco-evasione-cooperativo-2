extends Node3D
## Tempo — gli arredi che cambiano con l'ora del gioco, uguali su ogni computer (anche per chi entra a partita
## iniziata). Uno solo per tutti, figlio di Arredi; si aggiorna una volta al secondo, mai a ogni fotogramma, e cambia
## qualcosa solo quando cambia quello che mostra:
##  - gli orologi da muro (arredi «orologio», Q2-orologio): le lancette di tutti gli orologi di un piano sono due
##    MultiMesh (ore e minuti) sotto Piano_<p>/DecoriTempo, rimesse a posto quando cambia il minuto di Sim.minuto() (sul
##    client arriva con l'istantanea della simulazione);
##  - la lavagna del menù in mensa (arredi «lavagna_menu», Q3_LavagnaMenu): delle quattro scritte (Q3_Menu*) ha la mesh
##    solo quella del pasto, da Sim.scorte_viste(): il pasto in corso; finito il pasto, finché sul banco restano vassoi,
##    l'ultimo pasto cominciato, come i vassoi che VistaScorte mostra sul banco (VistaScorte.ultimo_pasto: colazione
##    dalle 7:30, pranzo dalle 12, cena dalle 18); a banco vuoto fuori dai pasti «CHIUSO»;
##  - i cartelli gialli del pavimento bagnato (Q3_CartelloBagnato): li decide il server, dove passa il mocio un NPC
##    delle pulizie (Sim.persone con l'oggetto «mocio») o un giocatore (scena.gd, «pulisci»), e li mette in
##    Rete.stato["decori/bagnato"] = [[piano, x, y, dir], …]: ogni computer li disegna con un MultiMesh per piano.
##    Un cartello nuovo quando chi pulisce è a più di DISTANZA_CARTELLI da quelli che ci sono, accanto al muro più
##    vicino; sparisce ASCIUGA secondi dopo l'ultima passata lì vicino (il pavimento bagnato della simulazione:
##    strumenti/routine/dati.js, reazioni.pavimentoBagnato).
## I vassoi sporchi che si accumulano durante i pasti non sono qui: sono le scorte «carrello» e «sporchi» di
## VistaScorte (src/sim/vista_scorte.gd).

const Visibilita := preload("res://src/edificio/visibilita.gd")
const VistaScorte := preload("res://src/sim/vista_scorte.gd")
const ValoriRete := preload("res://src/rete/valori_rete.gd")
const _Solai := preload("res://src/edificio/solai.gd")
const K: float = preload("res://src/nucleo/mondo.gd").SCALA_ALTEZZE
const CHIAVE_BAGNATO := "decori/bagnato"
const CONTENITORE := "DecoriTempo"   # sotto ogni Piano_<p>: lancette e cartelli di quel piano
const MODELLO_CARTELLO := "Q3-lavagna-cartello"
const NODO_CARTELLO := "Q3_CartelloBagnato"
const LANCETTE := {"ore": "Q2_LancettaOre", "minuti": "Q2_LancettaMinuti"}
const MENU := ["Q3_MenuChiuso", "Q3_MenuColazione", "Q3_MenuPranzo", "Q3_MenuCena"]   # nell'ordine di SimOggetti.PASTI
const INTERVALLO := 1.0
const ASCIUGA := 90.0              # secondi (se la simulazione non dice altro)
const DISTANZA_CARTELLI := 5.0     # m: più vicino di così a un cartello, chi pulisce lo tiene acceso
const MAX_CARTELLI := 12
const MURO_ENTRO := 1.6            # m: il cartello va accanto al muro (o a un arredo) se ce n'è uno entro così
const DAL_MURO := 0.3              # m: il centro del cartello dal muro

var _lancette := {}                # piano → { "ore"/"minuti": [MultiMeshInstance3D, a riposo, adesso] } (Array[Transform3D])
var _minuto_mostrato := -1
var _lavagne: Array = []           # [ { indice → [MeshInstance3D, Mesh] } ]
var _menu_mostrato := -1
var _piani := {}                   # piano → Node3D (Piano_<p> degli arredi)
var _cartelli := {}                # piano → MultiMeshInstance3D
var _cartelli_xf := {}             # piano → Array[Transform3D] (quello che c'è nel MultiMesh: senza schermo non si rilegge)
var _mesh_cartello: Mesh = null
var _finiture := {}                # piano → indice delle finiture dei pavimenti (Solai)
var _bagnati: Array = []           # (server) [ { piano, x, y, dir, fino } ]
var _bagnati_mostrati: Variant = null
var _tempo_sim := -1.0            # (server) il tempo della simulazione all'ultimo controllo di chi pulisce
var _timer: Timer


## Prende lancette e scritte dagli arredi (prima che Decori fonda il resto) e prepara i nodi da disegnare.
func prepara(arredi: Node, piani: Dictionary) -> void:
	_piani = piani
	add_to_group("tempo_arredi")
	_prepara_orologi(arredi)
	_prepara_lavagne(arredi)
	_timer = Timer.new()
	_timer.name = "Timer"
	_timer.wait_time = INTERVALLO
	_timer.autostart = true
	_timer.timeout.connect(_aggiorna)
	add_child(_timer)
	var rete := get_node_or_null("/root/Rete")
	if rete:
		rete.stato_cambiato.connect(_su_stato)
		# chi entra a partita iniziata ha già lo stato quando costruisce la scena
		_su_stato(CHIAVE_BAGNATO, rete.call("leggi_stato", CHIAVE_BAGNATO))
	_aggiorna()


func _prepara_orologi(arredi: Node) -> void:
	var raccolte := {}             # piano → tipo → [Mesh, Array[Transform3D]]
	for a: Node3D in arredi.call("con_etichetta", "orologio"):
		var piano := String(a.get_meta("piano", ""))
		if not _piani.has(piano):
			continue
		for tipo in LANCETTE:
			var mi := a.find_child(LANCETTE[tipo], true, false) as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			if not raccolte.has(piano):
				raccolte[piano] = {}
			if not raccolte[piano].has(tipo):
				# il materiale di Stile (nella mesh c'è quello importato): così le lancette si tagliano con il muro
				# nella vista isometrica (src/stile/taglio.gdshaderinc)
				raccolte[piano][tipo] = [mi.mesh, [], mi.get_active_material(0)]
			raccolte[piano][tipo][1].append(_nel_piano(mi, _piani[piano]))
			mi.mesh = null
	for piano in raccolte:
		_lancette[piano] = {}
		for tipo in raccolte[piano]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = raccolte[piano][tipo][0]
			mm.instance_count = raccolte[piano][tipo][1].size()
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Lancette_" + tipo
			mmi.multimesh = mm
			mmi.material_override = raccolte[piano][tipo][2]
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_contenitore(piano).add_child(mmi)
			_lancette[piano][tipo] = [mmi, raccolte[piano][tipo][1], (raccolte[piano][tipo][1] as Array).duplicate()]


func _prepara_lavagne(arredi: Node) -> void:
	for a: Node3D in arredi.call("con_etichetta", "lavagna_menu"):
		var scritte := {}
		for i in MENU.size():
			var mi := a.find_child(MENU[i], true, false) as MeshInstance3D
			if mi and mi.mesh:
				scritte[i] = [mi, mi.mesh]
				mi.mesh = null
		if not scritte.is_empty():
			_lavagne.append(scritte)


# La trasformazione di un nodo nel riferimento di un suo antenato.
static func _nel_piano(n: Node3D, antenato: Node) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent()
	while p != null and p != antenato:
		if p is Node3D:
			xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


func _contenitore(piano: String) -> Node3D:
	var pn: Node3D = _piani[piano]
	var c := pn.get_node_or_null(CONTENITORE) as Node3D
	if c == null:
		c = Node3D.new()
		c.name = CONTENITORE
		pn.add_child(c)
	return c


# ================================================================================================ ogni secondo

func _aggiorna() -> void:
	var sim := get_node_or_null("/root/Sim")
	if sim == null:
		return
	_aggiorna_orologi(int(sim.call("minuto")))
	_aggiorna_lavagne(sim)
	if _sono_server():
		_controlla_bagnato(sim)


func _aggiorna_orologi(minuto: int) -> void:
	if minuto == _minuto_mostrato:
		return
	_minuto_mostrato = minuto
	var angoli := {"ore": float(posmod(minuto, 720)) / 720.0 * TAU, "minuti": float(posmod(minuto, 60)) / 60.0 * TAU}
	for piano in _lancette:
		for tipo in _lancette[piano]:
			var mmi: MultiMeshInstance3D = _lancette[piano][tipo][0]
			var riposo: Array = _lancette[piano][tipo][1]
			var adesso: Array = _lancette[piano][tipo][2]
			# nel glb il quadrante guarda +Z: in senso orario, visto da davanti, è un giro negativo attorno a +Z
			var giro := Transform3D(Basis(Vector3.BACK, -float(angoli[tipo])), Vector3.ZERO)
			for i in riposo.size():
				adesso[i] = (riposo[i] as Transform3D) * giro
				mmi.multimesh.set_instance_transform(i, adesso[i])


## L'indice in MENU della scritta da mostrare (0 «CHIUSO», 1 colazione, 2 pranzo, 3 cena): dipende solo da quello che
## arriva a tutti (pasto e banco delle scorte, l'ora), così chi entra tardi vede la stessa lavagna.
static func menu_per(scorte: Dictionary, minuto: int) -> int:
	var pasto := clampi(int(scorte.get("pasto", 0)), 0, 3)
	if pasto > 0:
		return pasto
	if int(scorte.get("banco", 0)) > 0:
		return VistaScorte.ultimo_pasto(minuto)       # i vassoi rimasti sul banco
	return 0


func _aggiorna_lavagne(sim: Node) -> void:
	if not sim.has_method("scorte_viste"):            # le simulazioni finte delle prove di rete non hanno scorte
		return
	var s: Dictionary = sim.call("scorte_viste")
	var scelto := menu_per(s, int(sim.call("minuto"))) if not s.is_empty() else 0
	if scelto == _menu_mostrato:
		return
	_menu_mostrato = scelto
	for scritte: Dictionary in _lavagne:
		for i in scritte:
			(scritte[i][0] as MeshInstance3D).mesh = scritte[i][1] if i == scelto else null


## La scritta che si vede adesso sulla lavagna (per le prove): "Q3_MenuPranzo"…, o "" se non c'è lavagna.
func menu_mostrato() -> String:
	return MENU[_menu_mostrato] if _menu_mostrato >= 0 and not _lavagne.is_empty() else ""


## L'angolo (gradi, in senso orario da mezzogiorno) delle lancette mostrate (per le prove).
func lancette_mostrate() -> Dictionary:
	if _minuto_mostrato < 0:
		return {}
	return {"ore": float(posmod(_minuto_mostrato, 720)) / 2.0, "minuti": float(posmod(_minuto_mostrato, 60)) * 6.0,
		"minuto": _minuto_mostrato}


## Le trasformazioni nel piano delle lancette di un tipo ("ore"/"minuti") su un piano (per le prove).
func lancette_di(piano: String, tipo: String) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var v: Array = _lancette.get(piano, {}).get(tipo, [])
	if not v.is_empty():
		out.assign(v[2])
	return out


## Le trasformazioni dei cartelli del pavimento bagnato disegnati su un piano (per le prove).
func cartelli_di(piano: String) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	out.assign(_cartelli_xf.get(piano, []))
	return out


# ================================================================================================ pavimento bagnato

func _sono_server() -> bool:
	var rete := get_node_or_null("/root/Rete")
	return rete == null or bool(rete.call("sono_server"))


## (server) Un cartello del pavimento bagnato in (x, y) di pianta per `secondi` (o li rinnova a chi c'è già vicino).
func metti_bagnato(piano: String, x: float, y: float, secondi: float = -1.0) -> void:
	if not _sono_server():
		return
	var fino := Time.get_ticks_msec() / 1000.0 + (secondi if secondi > 0.0 else _asciuga())
	var vicino := false
	for b: Dictionary in _bagnati:
		if b["piano"] == piano and Vector2(b["x"], b["y"]).distance_to(Vector2(x, y)) < DISTANZA_CARTELLI:
			b["fino"] = maxf(float(b["fino"]), fino)
			vicino = true
	if not vicino:
		var posto := _accanto_al_muro(piano, x, y)
		_bagnati.append({"piano": piano, "x": posto.x, "y": posto.y, "dir": posto.z, "fino": fino})
		while _bagnati.size() > MAX_CARTELLI:
			_bagnati.pop_front()
	_pubblica()


## (server) Dove passa il mocio un giocatore (posizione nel mondo): lo chiama scena.gd.
func bagnato_qui(pos: Vector3) -> void:
	var piano: String = Mondo.piano_di(pos.y)
	var p: Vector2 = Mondo.a_pianta(pos)
	metti_bagnato(piano, p.x, p.y)


func _asciuga() -> float:
	var sim := get_node_or_null("/root/Sim")
	var mo: Variant = sim.get("motore") if sim else null
	if mo is Object and (mo as Object).get("R") is Dictionary:
		return float((mo as Object).get("R").get("reazioni", {}).get("pavimentoBagnato", ASCIUGA))
	return ASCIUGA


func _controlla_bagnato(sim: Node) -> void:
	# chi pulisce, solo se la simulazione è andata avanti dall'ultima volta (ferma, le persone restano dove sono)
	var t := float(sim.call("tempo"))
	if t != _tempo_sim:
		_tempo_sim = t
		for p: Dictionary in sim.get("persone"):
			if p.get("visibile", false) and String(p.get("oggetto", "")) == "mocio":
				metti_bagnato(String(p["piano"]), float(p["x"]), float(p["y"]))
	var ora := Time.get_ticks_msec() / 1000.0
	var prima := _bagnati.size()
	_bagnati = _bagnati.filter(func(b: Dictionary) -> bool: return float(b["fino"]) > ora)
	if _bagnati.size() != prima:
		_pubblica()


func _pubblica() -> void:
	var lista := []
	for b: Dictionary in _bagnati:
		lista.append([b["piano"], snappedf(b["x"], 0.01), snappedf(b["y"], 0.01), snappedf(b["dir"], 1.0)])
	var rete := get_node_or_null("/root/Rete")
	if rete:
		rete.call("imposta_stato", CHIAVE_BAGNATO, lista if not lista.is_empty() else null)
	else:
		_mostra_bagnati(lista)


# (server) Il punto (x, y) e il verso (z, gradi) del cartello: a DAL_MURO dal muro o dall'arredo più vicino entro
# MURO_ENTRO, con i pannelli girati lungo il muro (si leggono da chi arriva lungo il corridoio); senza niente vicino,
# dove si è passato il mocio.
func _accanto_al_muro(piano: String, x: float, y: float) -> Vector3:
	var mondo := get_world_3d()
	if mondo == null or not is_inside_tree():
		return Vector3(x, y, 0.0)
	var spazio := mondo.direct_space_state
	var da: Vector3 = Mondo.a_mondo(piano, x, y, 0.4)
	var migliore := INF
	var verso := Vector2.ZERO
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0)
		var q := PhysicsRayQueryParameters3D.create(da, da + Vector3(d.x, 0.0, d.y) * MURO_ENTRO, Mondo.STRATO_MONDO)
		var r := spazio.intersect_ray(q)
		if r.is_empty():
			continue
		var dist := da.distance_to(r["position"])
		if dist < migliore:
			migliore = dist
			var n: Vector3 = r["normal"]
			verso = -Vector2(n.x, n.z).normalized() if Vector2(n.x, n.z).length() > 0.1 else d
	if migliore == INF:
		return Vector3(x, y, 0.0)
	var c := Vector2(x, y) + verso * maxf(0.0, migliore - DAL_MURO)
	# il davanti dei pannelli lungo il muro: perpendicolare a chi guarda il muro
	return Vector3(c.x, c.y, fposmod(rad_to_deg(verso.angle()) + 90.0, 360.0))


func _su_stato(chiave: String, valore: Variant) -> void:
	if chiave == CHIAVE_BAGNATO:
		_mostra_bagnati(valore if valore is Array else [])


func _mostra_bagnati(lista: Array) -> void:
	if _bagnati_mostrati != null and ValoriRete.uguali(_bagnati_mostrati, lista):
		return
	_bagnati_mostrati = lista.duplicate(true)
	var per_piano := {}
	for v in lista:
		if not (v is Array) or (v as Array).size() < 4 or not _piani.has(String(v[0])):
			continue
		if not per_piano.has(String(v[0])):
			per_piano[String(v[0])] = []
		per_piano[String(v[0])].append(v)
	for piano in _piani:
		var l: Array = per_piano.get(piano, [])
		var mmi: MultiMeshInstance3D = _cartelli.get(piano)
		if l.is_empty():
			_cartelli_xf.erase(piano)
			if mmi:
				mmi.visible = false
				mmi.multimesh.instance_count = 0
			continue
		if mmi == null:
			mmi = _nuovo_cartelli(piano)
			if mmi == null:
				return
		mmi.multimesh.instance_count = l.size()
		var xfs: Array[Transform3D] = []
		for i in l.size():
			xfs.append(_posa_cartello(piano, float(l[i][1]), float(l[i][2]), float(l[i][3])))
			mmi.multimesh.set_instance_transform(i, xfs[i])
		_cartelli_xf[piano] = xfs
		mmi.visible = true


func _posa_cartello(piano: String, x: float, y: float, dir: float) -> Transform3D:
	if not _finiture.has(piano):
		_finiture[piano] = _Solai.indice_finiture(Mondo.piante.get("piani", {}).get(piano, {}), piano)
	var alza := _Solai.alza_pavimento(_finiture[piano], x, y)
	var base := Basis(Vector3.UP, Mondo.rot_y(dir) + PI).scaled(Vector3(K, K, K))
	return Transform3D(base, Mondo.a_mondo(piano, x, y, alza))


func _nuovo_cartelli(piano: String) -> MultiMeshInstance3D:
	if _mesh_cartello == null:
		var r: Node3D = Stile.modello(MODELLO_CARTELLO)
		if r == null:
			return null
		var c := r.find_child(NODO_CARTELLO, true, false) as MeshInstance3D
		if c:
			Stile.unisci_superfici(c)
			_mesh_cartello = c.mesh
		r.free()
		if _mesh_cartello == null:
			return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _mesh_cartello
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "CartelliBagnato"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_contenitore(piano).add_child(mmi)
	if Visibilita.CONTENUTO.has(piano):
		Visibilita.etichetta(mmi, Visibilita.CONTENUTO[piano])
	_cartelli[piano] = mmi
	return mmi


## I cartelli che si vedono adesso (per le prove): [[piano, x, y, dir], …].
func cartelli_mostrati() -> Array:
	return _bagnati_mostrati.duplicate(true) if _bagnati_mostrati != null else []

