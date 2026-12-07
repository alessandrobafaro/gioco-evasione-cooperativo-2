extends Node3D
## VistaScorte — le scorte della mensa e della cucina che si vedono, su ogni computer (contratto in ARCHITETTURA.md,
## «Gli oggetti in mano agli NPC»): i vassoi pronti sul banco della distribuzione (scorta «banco», 0–5), le due pile di
## piatti puliti sul banco dal lato della cucina («piattiPuliti»), i vassoi sporchi sul portavassoi della mensa
## («carrello») e le pile di vassoi sporchi accanto al lavaggio («sporchi»). I numeri sono quelli di Sim.scorte_viste()
## (sul client arrivano con l'istantanea), le misure in res://dati/oggetti_in_mano.json, «scorte».
## Ogni gruppo è un MultiMeshInstance3D (una chiamata di disegno), con tutte le copie già messe a posto: cambiare un
## numero cambia solo quante se ne disegnano. Il portavassoi dell'arredo (che ha i vassoi nel modello) si nasconde e
## al suo posto c'è lo stesso portavassoi vuoto (L24_PortavassoiVuoto), con i vassoi della scorta.
## Solo grafica: niente collisioni né ostacoli, la simulazione e lo sguardo degli NPC non cambiano.

const Visibilita := preload("res://src/edificio/visibilita.gd")
const K: float = preload("res://src/nucleo/mondo.gd").SCALA_ALTEZZE

var _sim: Node
var _mondo: Node
var _in_mano: RefCounted          # VistaInMano, per i prototipi
var _def: Dictionary
var _pronta := false
var _gruppi := {}                 # nome → { "pranzo"/"colazione"/"": MultiMeshInstance3D }
var _ultimi := {}                 # nome → ultimo numero mostrato (e pasto)


## L'ultimo pasto cominciato all'ora `minuto` (1 colazione dalle 7:30, 2 pranzo dalle 12, 3 cena dalle 18: le fasce
## di strumenti/routine/dati.js): di quel pasto sono i vassoi che restano sul banco e sul portavassoi fra un pasto e
## l'altro.
static func ultimo_pasto(minuto: int) -> int:
	var m := posmod(minuto, 1440)
	if m < 7 * 60 + 30 or m >= 18 * 60:
		return 3
	return 1 if m < 12 * 60 else 2


## I vassoi da mostrare ("colazione" o "pranzo": la cena si mangia come il pranzo) con il pasto delle scorte (0–3).
static func tipo_vassoi(pasto: int, minuto: int) -> String:
	return "colazione" if (pasto if pasto > 0 else ultimo_pasto(minuto)) == 1 else "pranzo"


func prepara(sim: Node, mondo: Node, in_mano: RefCounted) -> void:
	_sim = sim
	_mondo = mondo
	_in_mano = in_mano
	_def = SimOggetti.dati().get("scorte", {})
	top_level = true
	name = "Scorte"


## Rimette i numeri (lo chiama Popolazione a ogni aggiornamento di Sim).
func aggiorna() -> void:
	if _sim == null or not _sim.has_method("scorte_viste"):
		return
	var s: Dictionary = _sim.scorte_viste()
	if s.is_empty():
		return
	if not _pronta:
		if not _costruisci():
			return
	# i vassoi del banco e del portavassoi sono del pasto in corso e, fra un pasto e l'altro, dell'ultimo cominciato
	# (prima erano «pranzo» fuori dai pasti e quelli del portavassoi dipendevano da che cosa si era visto prima, così
	# chi entrava tardi poteva vederne altri): dipende solo dalle scorte e dall'ora, che arrivano a tutti. La lavagna
	# del menù in mensa segue la stessa regola (src/arredi/tempo.gd).
	var tipo := tipo_vassoi(int(s.get("pasto", 0)), int(_sim.call("minuto")) if _sim.has_method("minuto") else 0)
	_mostra("banco", int(s.get("banco", 0)), tipo)
	_mostra("piattiPuliti", int(s.get("piattiPuliti", 0)), "")
	_mostra("carrello", int(s.get("carrello", 0)), tipo)
	var per_pila := maxi(1, int(_def.get("sporchi", {}).get("per_pila", 4)))
	_mostra("sporchi", ceili(float(int(s.get("sporchi", 0))) / per_pila), "")


## Quanti oggetti si vedono adesso per una scorta (per le prove).
func quanti(nome: String) -> int:
	var n := 0
	for k in _gruppi.get(nome, {}):
		var mmi: MultiMeshInstance3D = _gruppi[nome][k]
		if mmi.visible:
			n += mmi.multimesh.visible_instance_count
	return n


## Il gruppo che mostra una scorta, per tipo ("pranzo", "colazione" o ""), per le prove.
func gruppo(nome: String, tipo: String = "") -> MultiMeshInstance3D:
	return _gruppi.get(nome, {}).get(tipo)


func _mostra(nome: String, n: int, tipo: String) -> void:
	var chiave := "%d|%s" % [n, tipo]
	if _ultimi.get(nome, "") == chiave:
		return
	_ultimi[nome] = chiave
	var g: Dictionary = _gruppi.get(nome, {})
	for k in g:
		var mmi: MultiMeshInstance3D = g[k]
		var mio: bool = k == tipo or (k == "" and tipo == "")
		mmi.visible = mio and n > 0
		if mio:
			mmi.multimesh.visible_instance_count = clampi(n, 0, mmi.multimesh.instance_count)


func _costruisci() -> bool:
	var arredi: Node = get_parent().get_parent().get_node_or_null("Arredi") if get_parent() and get_parent().get_parent() else null
	_pronta = true
	if _def.has("banco"):
		var d: Dictionary = _def["banco"]
		var punti := _punti(arredi, d)
		for tipo in ["pranzo", "colazione"]:
			_gruppi.get_or_add("banco", {})[tipo] = _gruppo(_chiave(d["nodi"][tipo]), punti, null)
	if _def.has("piattiPuliti"):
		var d: Dictionary = _def["piattiPuliti"]
		var base := _punti(arredi, d)
		var copie: Array = []
		var per_pila := int(d.get("per_pila", 24))
		for k in per_pila:
			for b: Transform3D in base:
				copie.append(b.translated(Vector3(0.0, float(d.get("spessore", 0.019)) * K * k, 0.0)) \
						.rotated_local(Vector3.UP, 0.7 * k))
		_gruppi["piattiPuliti"] = {"": _gruppo(_chiave(d["nodo"]), copie, null)}
	if _def.has("sporchi"):
		var d: Dictionary = _def["sporchi"]
		var base := _punti(arredi, d)
		var copie: Array = []
		for k in int(d.get("pile_su", 2)):
			for b: Transform3D in base:
				copie.append(b.translated(Vector3(0.0, float(d.get("piano_pila", 0.096)) * K * k, 0.0)).rotated_local(Vector3.UP, 0.08 * (k % 2)))
		# una pila ogni per_pila vassoi: si mostrano tante copie quante pile (arrotondate in su)
		_gruppi["sporchi"] = {"": _gruppo(_chiave(d["nodo"]), copie, null)}
	if _def.has("carrello") and arredi:
		_carrello(arredi, _def["carrello"])
	return true


## I vassoi sul portavassoi della mensa: l'arredo resta (con la sua collisione), il suo modello si nasconde e al suo
## posto c'è il portavassoi vuoto, con i vassoi della scorta dall'alto in basso.
func _carrello(arredi: Node, d: Dictionary) -> void:
	var a: Node3D = arredi.call("trova", String(d.get("arredo", "")))
	if a == null or a.get_child_count() == 0:
		return
	var m := a.get_child(0) as Node3D
	if m == null:
		return
	var vuoto := _in_mano.call("prototipo", _chiave(d["vuoto"])) as Node3D
	if vuoto == null:
		return
	var strato := 0
	for g in m.find_children("*", "GeometryInstance3D", true, false):
		strato = (g as GeometryInstance3D).layers
		break
	if m is GeometryInstance3D:
		strato = (m as GeometryInstance3D).layers
	m.visible = false
	var r: Node3D = vuoto.duplicate()
	r.name = "PortavassoiVuoto"
	r.transform = m.transform
	a.add_child(r)
	if strato:
		Visibilita.etichetta(r, strato)
	# è un arredo: nella vista isometrica si taglia come gli altri, con la testa chiusa (il prototipo viene dagli oggetti
	# in mano, che non si tagliano)
	var stile := get_node_or_null(^"/root/Stile")
	if stile and stile.has_method("prepara_sezioni"):
		stile.ripristina(r)
		stile.prepara_sezioni(r)
	# le copie dei vassoi, nel riferimento dell'arredo: grandi K volte il modello in tutte le direzioni, sulle guide del
	# portavassoi (che ha le altezze scalate come l'arredo). La torre è aperta sui due lati lunghi e ogni guida tiene
	# due vassoi, uno per lato (vicini all'apertura, se no le fiancate li nascondono): prima il lato della mensa,
	# dall'alto in basso, una colonna e poi l'altra; poi l'altro lato; poi, a carrello pieno, un vassoio sull'altro
	var sc := m.scale
	var giro := m.basis.orthonormalized()
	var copie: Array = []
	var colonne: Array = d.get("colonne", [0.0])
	var ripiani: Array = d.get("ripiani", [0.5])
	var lati: Array = d.get("lati", [0.0])
	var perno := float(d.get("perno", 0.0))
	for k in int(d.get("per_ripiano", 1)):
		for z in lati:
			for ri in range(ripiani.size() - 1, -1, -1):
				for x in colonne:
					var p := Vector3((float(x) - perno) * sc.x, float(ripiani[ri]) * sc.y + k * float(d.get("spessore", 0.03)) * K,
							float(z) * sc.z)
					copie.append(Transform3D(giro.scaled(Vector3.ONE * K), m.position + giro * p))
	_gruppi["carrello"] = {}
	for tipo in ["pranzo", "colazione"]:
		var mmi := _gruppo(_chiave(d["nodi"][tipo]), copie, a)
		if strato and mmi:
			mmi.layers = strato
		_gruppi["carrello"][tipo] = mmi


## I punti di una scorta nel mondo: [x, y, dir?] in pianta, alla quota del piano che c'è lì.
func _punti(arredi: Node, d: Dictionary) -> Array:
	var piano := String(d.get("piano", "pt"))
	var qa: Array = d.get("quota", [1.0, 0.5])
	var out: Array = []
	for p: Array in d.get("punti", []):
		var x := float(p[0])
		var y := float(p[1])
		var q := NAN
		if arredi and arredi.has_method("quota_appoggio"):
			q = arredi.quota_appoggio(piano, x, y, float(qa[0]), float(qa[1]))
		if is_nan(q):
			q = float(d.get("alto", 0.75))
		var giro: float = _mondo.rot_y(float(p[2])) if p.size() > 2 and _mondo else 0.0
		var dove: Vector3 = _mondo.a_mondo(piano, x, y, q) if _mondo else Vector3(x, q, y)
		out.append(Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * K), dove))
	return out


func _chiave(nodo: String) -> String:
	return String(SimOggetti.dati().get("modello", "")) + "|" + nodo


## Un MultiMeshInstance3D con una copia di `chiave` per ogni trasformazione (nel mondo, o nel riferimento di `sotto`).
func _gruppo(chiave: String, copie: Array, sotto: Node3D) -> MultiMeshInstance3D:
	var proto := _in_mano.call("prototipo", chiave) as Node3D
	var mi: MeshInstance3D = proto if proto is MeshInstance3D else (proto.find_children("*", "MeshInstance3D", true, false)[0] if proto else null)
	if mi == null or mi.mesh == null:
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh
	mm.instance_count = copie.size()
	var scatola := AABB()
	for i in copie.size():
		mm.set_instance_transform(i, copie[i])
		var b: AABB = (copie[i] as Transform3D) * mi.mesh.get_aabb()
		scatola = b if i == 0 else scatola.merge(b)
	# la scatola di tutte le copie, fissa: quella calcolata da Godot segue le copie visibili e, rimasta vuota (zero
	# copie), finisce a terra sotto l'occlusore del pavimento e il gruppo non si disegna più
	mm.custom_aabb = scatola
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := mi.get_surface_override_material(0) if mi.mesh.get_surface_count() > 0 else null
	if mat == null and mi.material_override:
		mat = mi.material_override
	# le scorte stanno sugli arredi e si tagliano come loro nella vista isometrica (il prototipo, un oggetto in mano, no)
	var stile := get_node_or_null(^"/root/Stile")
	if mat and stile and stile.has_method("base_di"):
		mat = stile.base_di(mat)
	if mat:
		mmi.material_override = mat
	mmi.visible = false
	if sotto:
		sotto.add_child(mmi)
	else:
		add_child(mmi)
		Visibilita.etichetta(mmi, int(Visibilita.CONTENUTO.get("pt", 1)))
	return mmi
