extends Node
## Prova degli oggetti del mestiere nei locali di lavoro (mensa, cucina, dispensa, baia, docce, pulizie, lavanderia,
## deposito, corridoio di servizio, centrale termica, gruppo elettrogeno): gli arredi di arredi.json con l'etichetta
## "oggetti_del_mestiere" (strumenti/arredi/aggiunte/{mensa_cucina,igiene,seminterrato}.js, modelli N1-N4).
## Uso (da gioco/):  bash strumenti/prova.sh res://test/arredi/prova_locali_di_lavoro.tscn [-- --senza-giornata]
##                   [-- --seme 3 --fine 23:00 --dettagli]
##
## Costruisce l'edificio e gli arredi veri (scene/edificio.tscn, scene/arredi.tscn) e controlla, per ognuno:
##   1. che esista nella scena con le sue mesh, che le mesh siano poche e condivise (al massimo MESH_DISTINTE mesh
##      diverse, una superficie ciascuna, TRIANGOLI_OGGETTO triangoli per oggetto) e che i piccoli spariscano da lontano
##      (visibility_range_end, Arredi.DISTANZE);
##   2. che stia nella stanza del suo prefisso (il centro e i quattro angoli dell'ingombro, rientrati di 3 cm);
##   3. che sia appoggiato: a terra (il fondo fra -3,5 e +1,2 cm dal pavimento), sopra un arredo (il punto più alto
##      sotto l'ingombro, Arredi.quota_appoggio con l'oggetto nascosto, entro 2 cm sotto il fondo) o al muro (il muro
##      vero, cioè le mesh dell'edificio, a meno di 1,5 cm dal dorso, sui due muri per le ragnatele negli angoli);
##   4. che non entri in niente: i suoi triangoli (scostati di SCOSTA dalla parte da cui appoggia, così il contatto
##      voluto non conta) contro quelli di tutto il resto, cioè edificio, porte, arredi, finestre, luci, telecamere,
##      cartelli, estintori, lettori di badge e gli altri oggetti del mestiere; poi di nuovo con le porte a metà e
##      aperte (Porta._applica) e con ante, sportelli e cassetti degli arredi aperti (oggetti.json, «apribile»);
##   5. che non stia in un passaggio (solo le cose a terra e appese, con l'ingombro «solido»: i vertici fra SOLIDO_DA e
##      SOLIDO_FINO sopra il pavimento; i tappetini, le ciabatte e le trappole sono piatti): fuori dalle soglie delle
##      porte (SOGLIA_LATO oltre gli stipiti, SOGLIA_FONDO dalle due parti), fuori dai fianchi delle porte per le cose
##      appese (FIANCO), fuori dalla corsa delle ante (un quarto di cerchio dal cardine, piante.json), lontano dai
##      luoghi della simulazione (DAI_LUOGHI), dalle tappe delle ronde e dai loro affacci (DALLE_TAPPE);
##   6. la giornata della simulazione (seme 3, dalle 06:50 a --fine): nessuna persona visibile più vicina di DAL_CORPO
##      all'ingombro solido di una cosa a terra o appesa; i carrelli e i secchi spinti (pezzi «spinta») non ci entrano;
##      le cose che gli NPC posano (pezzi «appoggio» e le scorte) non ci finiscono dentro né sopra: la loro quota
##      (Arredi.quota_appoggio) è la stessa con e senza gli oggetti del mestiere.
## Esce con 1 se qualcosa non va.

const _Mondo := preload("res://src/nucleo/mondo.gd")
const K: float = _Mondo.SCALA_ALTEZZE
const ETICHETTA := "oggetti_del_mestiere"
## il prefisso dell'id → [piano, stanza di piante.json]
const STANZE := {
	"mensa": ["pt", "mensa"], "cucina": ["pt", "cucina"], "dispensa": ["pt", "dispensa"], "baia": ["pt", "baia"],
	"docce": ["pt", "docce"], "pulizie": ["pt", "pulizie"], "lavanderia": ["s", "lavanderia"],
	"deposito": ["s", "deposito"], "corr_serv": ["s", "corr_serv"], "centrale": ["s", "centrale"],
	"generatore": ["s", "generatore"],
}
const ATTESI := 49
const MESH_DISTINTE := 40
const TRIANGOLI_OGGETTO := 900
const SCOSTA := 0.008             # m: di quanto si scostano i triangoli dalla parte dell'appoggio
const SCOSTA_DAVANTI := 0.004     # m: le cose a terra anche in avanti (il dorso contro il muro)
const SOLIDO_DA := 0.05
const SOLIDO_FINO := 1.9
const SOGLIA_LATO := 0.15
const SOGLIA_FONDO := 0.9
const FIANCO := 0.3
const DAI_LUOGHI := 0.3
const DALLE_TAPPE := 0.4
const DAL_CORPO := 0.2
const PORTE := ["d", "bd", "g", "gl", "o", "r"]
## luoghi che sono il posto di una cosa, non di una persona
const LUOGHI_DI_COSE := ["mensa.banco"]

var errori: Array[String] = []
var edificio: Node3D
var arredi: Node3D
var oggetti: Array = []           # un Dictionary per oggetto (vedi _prepara)
var mie := {}                     # MeshInstance3D degli oggetti del mestiere → true
var etichette_fonte: PackedStringArray = []
var _indice_fonte := {}
var _triangoli_mesh := {}         # Mesh → TriangleMesh (per il muro dietro le cose appese)
var mesh_edificio: Array = []
var _colpiti_ultima := 0           # dall'ultima _passata
var _vicini_ultima := 0


func ok(cond: bool, msg: String) -> bool:
	print(("  ok  " if cond else "  NO  ") + msg)
	if not cond:
		errori.append(msg)
	return cond


func _ready() -> void:
	var arg := OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	await _mondo()
	print("edificio e arredi in %d ms" % (Time.get_ticks_msec() - t0))
	_esistono()
	_stanze()
	_appoggi()
	await _compenetrazioni()
	var S: Node = get_node("/root/Sim")
	var seme := 3
	var fine := "23:00"
	for i in arg.size():
		if arg[i] == "--seme" and i + 1 < arg.size():
			seme = int(arg[i + 1])
		if arg[i] == "--fine" and i + 1 < arg.size():
			fine = arg[i + 1]
	S.usa_thread = false
	S.avvia(seme, {"ora": "06:50"})
	S.attiva = false
	S.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	_passaggi(S.motore)
	if not arg.has("--senza-giornata"):
		_giornata(S.motore, fine, arg.has("--dettagli"))
	S.ferma()
	print("\n%d errori (%d s)" % [errori.size(), (Time.get_ticks_msec() - t0) / 1000])
	for e in errori:
		print("  - " + e)
	get_tree().quit(1 if errori.size() > 0 else 0)


func _mondo() -> void:
	edificio = load("res://scene/edificio.tscn").instantiate()
	add_child(edificio)
	arredi = load("res://scene/arredi.tscn").instantiate()
	add_child(arredi)
	for k in 3:
		await get_tree().physics_frame
	for c in arredi.get_children():
		if c is Node3D:
			(c as Node3D).visible = true
	for mi in edificio.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).is_visible_in_tree() and (mi as MeshInstance3D).mesh != null:
			mesh_edificio.append(mi)


# ------------------------------------------------------------------------------------------------ 1. esistono

func _esistono() -> void:
	print("\n--- 1. gli oggetti")
	var f := FileAccess.open("res://dati/arredi.json", FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text())
	var voci: Array = d if d is Array else (d as Dictionary).get("arredi", [])
	var distinte := {}
	var istanze := 0
	for v in voci:
		if not (ETICHETTA in v.get("etichette", [])):
			continue
		var id := String(v["id"])
		var n: Node3D = arredi.trova(id)
		if not ok(n != null, "%s: c'è nella scena" % id):
			continue
		var lista: Array = []
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).mesh != null and (mi as MeshInstance3D).is_visible_in_tree():
				lista.append(mi)
		if not ok(not lista.is_empty(), "%s: ha delle mesh" % id):
			continue
		var o := _prepara(v, n, lista)
		oggetti.append(o)
		for mi: MeshInstance3D in lista:
			mie[mi] = true
			distinte[mi.mesh] = true
			istanze += 1
			if mi.mesh.get_surface_count() > 1:
				ok(false, "%s: una superficie per mesh (%s ne ha %d)" % [id, mi.name, mi.mesh.get_surface_count()])
		ok(int(o["triangoli"]) <= TRIANGOLI_OGGETTO, "%s: %d triangoli (al massimo %d)" % [id, o["triangoli"], TRIANGOLI_OGGETTO])
		var lato := maxf((o["box"] as AABB).size.x, (o["box"] as AABB).size.z)
		if lato < 1.6:
			var lontano := true
			for mi: MeshInstance3D in lista:
				lontano = lontano and mi.visibility_range_end > 0.0
			ok(lontano, "%s: sparisce da lontano (lato %.2f m)" % [id, lato])
	ok(oggetti.size() == ATTESI, "%d oggetti del mestiere (attesi %d)" % [oggetti.size(), ATTESI])
	ok(distinte.size() <= MESH_DISTINTE, "%d mesh diverse in %d istanze (al massimo %d diverse)" % [distinte.size(), istanze, MESH_DISTINTE])
	var tri := 0
	for o in oggetti:
		tri += int(o["triangoli"])
	print("  triangoli in tutto: %d" % tri)


## I dati di un oggetto: id, piano, quota del pavimento, nodo, mesh, tipo (terra, sopra, appeso), la scatola nel mondo,
## il davanti, i muri (le direzioni che ne escono, per le cose appese), i triangoli scostati, l'ingombro solido.
func _prepara(v: Dictionary, n: Node3D, lista: Array) -> Dictionary:
	var piano := String(v.get("piano", "pt"))
	var q0 := float(Mondo.QUOTA[piano])
	var o := {"id": String(v["id"]), "voce": v, "piano": piano, "q0": q0, "nodo": n, "mesh": lista}
	var box := AABB()
	var primo := true
	var mondo := PackedVector3Array()
	for mi: MeshInstance3D in lista:
		var xf := mi.global_transform
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vv.size()))
			for t in ind.size():
				var p := xf * vv[ind[t]]
				mondo.append(p)
				if primo:
					box = AABB(p, Vector3.ZERO)
					primo = false
				else:
					box = box.expand(p)
	o["box"] = box
	o["triangoli"] = mondo.size() / 3
	# il riferimento del modello è quello delle sue mesh (fra il nodo dell'arredo e il modello c'è il mezzo giro di
	# «davanti −Z»): il davanti è il +Z del modello (glTF), il +X va verso destra guardandolo
	var b := (lista[0] as MeshInstance3D).global_transform.basis
	var davanti := Vector3(b.z.x, 0.0, b.z.z).normalized()
	o["davanti"] = davanti
	var tipo := "terra"
	if float(v.get("alza", 0.0)) > 0.0:
		tipo = "appeso" if box.position.y < n.global_position.y - 0.01 else "sopra"
	o["tipo"] = tipo
	var muri: Array = []
	if tipo == "appeso":
		muri.append(davanti)
		if String(v.get("nodo", "")) == "N4_Ragnatela":
			muri.append(Vector3(b.x.x, 0.0, b.x.z).normalized())
	o["muri"] = muri
	var scosta := Vector3.ZERO
	match tipo:
		"terra":
			scosta = Vector3(0, SCOSTA, 0) + davanti * SCOSTA_DAVANTI
		"sopra":
			scosta = Vector3(0, SCOSTA, 0)
		"appeso":
			for m: Vector3 in muri:
				scosta += m * SCOSTA
	var tri := PackedVector3Array()
	tri.resize(mondo.size())
	var solido := Rect2()
	var c_solido := false
	for k in mondo.size():
		var p := mondo[k]
		tri[k] = p + scosta
		var h := p.y - q0
		if h >= SOLIDO_DA and h <= SOLIDO_FINO:
			if not c_solido:
				solido = Rect2(p.x, p.z, 0, 0)
				c_solido = true
			else:
				solido = solido.expand(Vector2(p.x, p.z))
	o["tri"] = tri
	var scatole: Array = []
	for t in range(0, tri.size(), 3):
		scatole.append(AABB(tri[t], Vector3.ZERO).expand(tri[t + 1]).expand(tri[t + 2]).grow(0.0005))
	o["scatole"] = scatole
	o["scatola_tri"] = AABB(box.position + scosta, box.size).grow(0.002)
	o["solido"] = solido if (c_solido and tipo != "sopra") else null
	o["pianta"] = Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	return o


# ------------------------------------------------------------------------------------------------ 2. stanze

func _stanze() -> void:
	print("\n--- 2. le stanze")
	var per_stanza := {}
	for o in oggetti:
		var id: String = o["id"]
		var atteso: Array = []
		for pre: String in STANZE:
			if id.begins_with(pre + "_"):
				atteso = STANZE[pre]
		if not ok(not atteso.is_empty(), "%s: il prefisso è una stanza dei locali di lavoro" % id):
			continue
		per_stanza[atteso[1]] = int(per_stanza.get(atteso[1], 0)) + 1
		ok(o["piano"] == atteso[0], "%s: sul piano %s" % [id, atteso[0]])
		var r: Rect2 = (o["pianta"] as Rect2).grow(-0.03)
		var punti := [r.get_center(), r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]
		var tutti := true
		var visto := ""
		for p: Vector2 in punti:
			var s := String(Mondo.stanza(o["piano"], p.x, p.y).get("id", ""))
			if s != atteso[1]:
				tutti = false
				visto = s
		ok(tutti, "%s: tutto nella stanza %s%s" % [id, atteso[1], "" if tutti else " (un angolo in «%s»)" % visto])
	for pre: String in STANZE:
		ok(int(per_stanza.get(STANZE[pre][1], 0)) > 0, "c'è almeno un oggetto in %s (%d)" % [STANZE[pre][1], per_stanza.get(STANZE[pre][1], 0)])


# ------------------------------------------------------------------------------------------------ 3. appoggi

func _appoggi() -> void:
	print("\n--- 3. gli appoggi")
	for o in oggetti:
		var id: String = o["id"]
		var box: AABB = o["box"]
		var fondo := box.position.y - float(o["q0"])
		match String(o["tipo"]):
			"terra":
				ok(fondo >= -0.035 and fondo <= 0.012, "%s: a terra (fondo a %+.1f cm dal pavimento)" % [id, fondo * 100.0])
				# i grandi (con la collisione) stanno contro un muro: il dorso, a metà altezza, ci tocca
				if String((o["voce"] as Dictionary).get("collisione", "")) != "nessuna":
					var d: Vector3 = o["davanti"]
					var c := box.get_center()
					var p := c - d * (absf(d.x) * box.size.x + absf(d.z) * box.size.z) * 0.5
					var s := _muro(p, d)
					ok(not is_nan(s) and absf(s) <= 0.012, "%s: col dorso contro il muro (il muro a %s dal dorso)" % [id, "?" if is_nan(s) else "%+.1f cm" % (s * 100.0)])
			"sopra":
				var n: Node3D = o["nodo"]
				n.visible = false
				var c := box.get_center()
				var mezzo := box.size * 0.3
				var migliore := NAN
				for p: Vector2 in [Vector2(c.x, c.z), Vector2(c.x + mezzo.x, c.z), Vector2(c.x - mezzo.x, c.z),
						Vector2(c.x, c.z + mezzo.z), Vector2(c.x, c.z - mezzo.z), Vector2(c.x + mezzo.x, c.z + mezzo.z),
						Vector2(c.x - mezzo.x, c.z - mezzo.z), Vector2(c.x + mezzo.x, c.z - mezzo.z), Vector2(c.x - mezzo.x, c.z + mezzo.z)]:
					var q: float = arredi.quota_appoggio(o["piano"], p.x, p.y, fondo + 0.05, fondo - 0.1)
					if not is_nan(q) and (is_nan(migliore) or q > migliore):
						migliore = q
				n.visible = true
				ok(not is_nan(migliore) and migliore >= fondo - 0.02 and migliore <= fondo + 0.004,
					"%s: appoggiato su un arredo (fondo %.3f, piano sotto %s)" % [id, fondo, "nessuno" if is_nan(migliore) else "%.3f" % migliore])
			"appeso":
				var n: Node3D = o["nodo"]
				var c := box.get_center()
				for m: Vector3 in o["muri"]:
					var p := c - m * (c - n.global_position).dot(m)
					var s := _muro(p, m)
					ok(not is_nan(s) and absf(s) <= 0.015, "%s: appeso al muro (il muro a %s dal dorso)" % [id, "?" if is_nan(s) else "%+.1f cm" % (s * 100.0)])


## Dove sta il muro vero (le mesh dell'edificio) lungo -m dal punto p del dorso: la distanza, positiva se il muro
## sporge davanti al dorso; NAN se entro 6 cm non c'è niente.
func _muro(p: Vector3, m: Vector3) -> float:
	var da := p + m * 0.06
	var fino := p - m * 0.06
	var seg := AABB(da, Vector3.ZERO).expand(fino).grow(0.01)
	var migliore := NAN
	for mi: MeshInstance3D in mesh_edificio:
		if not (mi.global_transform * mi.get_aabb()).intersects(seg):
			continue
		if not _triangoli_mesh.has(mi.mesh):
			_triangoli_mesh[mi.mesh] = mi.mesh.generate_triangle_mesh()
		var tm: TriangleMesh = _triangoli_mesh[mi.mesh]
		if tm == null:
			continue
		var inv := mi.global_transform.affine_inverse()
		var r := tm.intersect_segment(inv * da, inv * fino)
		if r.is_empty():
			continue
		var s := (mi.global_transform * (r["position"] as Vector3) - p).dot(m)
		if is_nan(migliore) or s > migliore:
			migliore = s
	return migliore


# ------------------------------------------------------------------------------------------------ 4. compenetrazioni

func _compenetrazioni() -> void:
	print("\n--- 4. le compenetrazioni")
	var t0 := Time.get_ticks_msec()
	var tutte: Array = []
	for mi in edificio.find_children("*", "MeshInstance3D", true, false) + arredi.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).is_visible_in_tree() and (mi as MeshInstance3D).mesh != null:
			tutte.append(mi)
	var altre: Array = []
	for mi in tutte:
		if not mie.has(mi):
			altre.append(mi)
	# gli altri oggetti del mestiere contano come il resto (non scostati)
	var tra_loro: Array = []
	for o in oggetti:
		tra_loro.append_array(o["mesh"])
	var n := _passata(altre + tra_loro, "fermo, porte chiuse", true)
	print("  %d mesh, %d coppie da provare, %d ms" % [tutte.size(), n, Time.get_ticks_msec() - t0])
	# la scatola di ogni oggetto è scostata dal suo appoggio, quindi di solito intorno non c'è niente: la prova a vuoto
	# spinge tre oggetti di 3 cm dentro quello su cui poggiano (il muro dietro, il piano del tavolo sotto) e deve
	# accorgersene
	var veri := oggetti
	for prova: Array in [["deposito_scatoloni_1", "muro"], ["cucina_barra_utensili", "muro"], ["cucina_bilancia", "giù"]]:
		var o: Variant = null
		for v: Dictionary in veri:
			if v["id"] == prova[0]:
				o = v
		if not ok(o != null, "prova a vuoto: c'è %s" % prova[0]):
			continue
		var d: Vector3 = Vector3(0, -0.03, 0) if prova[1] == "giù" else -(o["davanti"] as Vector3) * 0.03
		oggetti = [_spostato(o, d)]
		_passata(altre + tra_loro, "prova a vuoto", false, true)
		ok(_colpiti_ultima == 1, "prova a vuoto: %s spinto di 3 cm %s si vede (%d triangoli vicini)" %
			[prova[0], "verso il basso" if prova[1] == "giù" else "dentro il muro", _vicini_ultima])
	oggetti = veri

	var porte: Array = edificio.porte().values()
	var mobili: Array = []
	for p: Porta in porte:
		for mi in p.find_children("*", "MeshInstance3D", true, false):
			if not mobili.has(mi):
				mobili.append(mi)
		for q in p._parti:
			var nq: Node3D = q["nodo"]
			for mi in [nq] + nq.find_children("*", "MeshInstance3D", true, false):
				if mi is MeshInstance3D and not mobili.has(mi):
					mobili.append(mi)
	for f: float in [0.5, 1.0]:
		for p: Porta in porte:
			p._applica(f)
		await get_tree().process_frame
		_passata(mobili, "porte %s" % ("a metà" if f < 1.0 else "aperte"), false)
	for p: Porta in porte:
		p._applica(0.0)
	var aperti := _apri_arredi()
	await get_tree().process_frame
	_passata(aperti.keys(), "ante e cassetti degli arredi aperti (%d mesh)" % aperti.size(), false)
	print("  in tutto %d ms" % (Time.get_ticks_msec() - t0))


## Una copia dei dati dell'oggetto con i triangoli spostati di d (per la prova a vuoto).
func _spostato(o: Dictionary, d: Vector3) -> Dictionary:
	var c := o.duplicate()
	var tri: PackedVector3Array = (o["tri"] as PackedVector3Array).duplicate()
	for k in tri.size():
		tri[k] += d
	c["tri"] = tri
	var scatole: Array = []
	for s: AABB in o["scatole"]:
		scatole.append(AABB(s.position + d, s.size))
	c["scatole"] = scatole
	var st: AABB = o["scatola_tri"]
	c["scatola_tri"] = AABB(st.position + d, st.size)
	return c


## Prova i triangoli di ogni oggetto del mestiere contro quelli delle mesh date. Restituisce le coppie provate; in
## _colpiti_ultima quanti oggetti entrano in qualcosa, in _vicini_ultima i triangoli vicini. Muta: senza esiti.
func _passata(lista: Array, nome: String, con_ok: bool, muta := false) -> int:
	# indice dell'oggetto → [vertici dei triangoli, fonti] (Array e non array compatti: un array compatto dentro un
	# altro contenitore si cambierebbe in una copia)
	var candidati := {}
	for k in oggetti.size():
		candidati[k] = [[], []]
	for mi: MeshInstance3D in lista:
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var xf := mi.global_transform
		var gbox := xf * mi.get_aabb()
		var vicini: Array = []
		for k in oggetti.size():
			var o: Dictionary = oggetti[k]
			if (o["mesh"] as Array).has(mi):
				continue
			if (o["scatola_tri"] as AABB).intersects(gbox):
				vicini.append(k)
		if vicini.is_empty():
			continue
		var inv := xf.affine_inverse()
		var locali: Array = []
		for k in vicini:
			locali.append(inv * (oggetti[k]["scatola_tri"] as AABB))
		var fonte := _fonte(mi)
		for s in mi.mesh.get_surface_count():
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arr := mi.mesh.surface_get_arrays(s)
			var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vv.size()))
			for t in range(0, ind.size() - 2, 3):
				var a := vv[ind[t]]
				var b := vv[ind[t + 1]]
				var c := vv[ind[t + 2]]
				var tb := AABB(a, Vector3.ZERO).expand(b).expand(c).grow(0.0005)
				for j in vicini.size():
					if (locali[j] as AABB).intersects(tb):
						var cv: Array = candidati[vicini[j]][0]
						cv.append(xf * a)
						cv.append(xf * b)
						cv.append(xf * c)
						(candidati[vicini[j]][1] as Array).append(fonte)
	var coppie := 0
	var vicini_tutti := 0
	var colpiti := 0
	for k in oggetti.size():
		var o: Dictionary = oggetti[k]
		var cv: Array = candidati[k][0]
		var cf: Array = candidati[k][1]
		var tri: PackedVector3Array = o["tri"]
		var scatole: Array = o["scatole"]
		var colpite := {}                 # fonte → punto
		for j in cf.size():
			if colpite.has(cf[j]):
				continue
			var b0: Vector3 = cv[j * 3]
			var b1: Vector3 = cv[j * 3 + 1]
			var b2: Vector3 = cv[j * 3 + 2]
			var cb := AABB(b0, Vector3.ZERO).expand(b1).expand(b2).grow(0.0005)
			for i in scatole.size():
				if not (scatole[i] as AABB).intersects(cb):
					continue
				coppie += 1
				var p: Variant = _tri_tri(tri[i * 3], tri[i * 3 + 1], tri[i * 3 + 2], b0, b1, b2)
				if p != null:
					colpite[cf[j]] = p
					break
		vicini_tutti += cf.size()
		if not colpite.is_empty():
			colpiti += 1
		if muta:
			continue
		if colpite.is_empty():
			if con_ok:
				ok(true, "%s: non entra in niente (%d triangoli vicini)" % [o["id"], cf.size()])
			continue
		for f: int in colpite:
			var p: Vector3 = colpite[f]
			ok(false, "%s entra in %s (%s): punto (%.2f, %.2f, %.2f)" % [o["id"], etichette_fonte[f], nome, p.x, p.y, p.z])
	_colpiti_ultima = colpiti
	_vicini_ultima = vicini_tutti
	if not con_ok and not muta:
		ok(colpiti == 0, "%s: nessun oggetto ci entra (%d triangoli vicini, %d coppie provate)" % [nome, vicini_tutti, coppie])
	return coppie


## Il punto in cui due triangoli si tagliano (un lato dell'uno che passa per l'altro), o null.
static func _tri_tri(a0: Vector3, a1: Vector3, a2: Vector3, b0: Vector3, b1: Vector3, b2: Vector3) -> Variant:
	for l in [[a0, a1, b0, b1, b2], [a1, a2, b0, b1, b2], [a2, a0, b0, b1, b2],
			[b0, b1, a0, a1, a2], [b1, b2, a0, a1, a2], [b2, b0, a0, a1, a2]]:
		var p: Variant = Geometry3D.segment_intersects_triangle(l[0], l[1], l[2], l[3], l[4])
		if p != null:
			return p
	return null


## Il numero della descrizione di una mesh: «porta <modello>», «arredo <id> (<modello>/<mesh>)» o il percorso sotto
## l'edificio.
func _fonte(mi: Node) -> int:
	var nome := ""
	var x := mi
	while x and x != edificio and x != arredi:
		if x is Porta:
			nome = "porta %s/%s" % [(x as Porta).modello if (x as Porta).modello != "" else "grata", mi.name]
			break
		if x.is_in_group("arredi"):
			nome = "arredo %s (%s/%s)" % [x.name, x.get_meta("modello", "?"), mi.name]
			break
		x = x.get_parent()
	if nome == "":
		nome = String(edificio.get_path_to(mi)) if edificio.is_ancestor_of(mi) else String(mi.name)
	if _indice_fonte.has(nome):
		return _indice_fonte[nome]
	etichette_fonte.append(nome)
	_indice_fonte[nome] = etichette_fonte.size() - 1
	return etichette_fonte.size() - 1


## Apre ante, sportelli e cassetti degli arredi (oggetti.json, «apribile»: come test/rifinitura/prova_complanari.gd).
## Restituisce le MeshInstance3D che si sono mosse → l'arredo.
func _apri_arredi() -> Dictionary:
	var f := FileAccess.open("res://dati/oggetti.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var regole: Array = []
	for k in d.get("contenitori", {}):
		var v: Dictionary = d["contenitori"][k]
		if v.has("apribile") and v.has("arredo"):
			regole.append([String(v["arredo"]), "", v["apribile"]])
	for k in d.get("serie", {}):
		var v: Variant = d["serie"][k]
		if v is Dictionary and (v as Dictionary).has("contenitore") and (v["contenitore"] as Dictionary).has("apribile"):
			regole.append(["", String(v["nodo"]), v["contenitore"]["apribile"]])
	var out := {}
	for a in get_tree().get_nodes_in_group("arredi"):
		for r in regole:
			if (r[0] != "" and String(a.name) != r[0]) or (r[1] != "" and String(a.get_meta("nodo", "")) != r[1]):
				continue
			var ap: Dictionary = r[2]
			var parte := (a as Node).find_child(String(ap["parte"]), true, false) as Node3D
			if parte == null:
				continue
			var prop := String(ap.get("proprieta", "rotation:y"))
			var corsa := float(ap.get("corsa", 0.0))
			if prop.begins_with("rotation"):
				corsa = deg_to_rad(corsa)
				if (a as Node3D).global_transform.basis.determinant() < 0.0 and (prop.ends_with(":y") or prop.ends_with(":z")):
					corsa = -corsa
			parte.set_indexed(prop, float(parte.get_indexed(prop)) + corsa)
			for mi in [parte] + parte.find_children("*", "MeshInstance3D", true, false):
				if mi is MeshInstance3D:
					out[mi] = a
	return out


# ------------------------------------------------------------------------------------------------ 5. passaggi

func _passaggi(M: SimMotore) -> void:
	print("\n--- 5. i passaggi")
	var piante: Dictionary = Mondo.piante
	for o in oggetti:
		if o["solido"] == null:
			continue
		var id: String = o["id"]
		var r: Rect2 = o["solido"]
		var piano: String = o["piano"]
		var tutto_ok := true
		for ap: Dictionary in piante["piani"][piano]["aperture"]:
			if not (String(ap["k"]) in PORTE):
				continue
			var a := float(ap["a"])
			var b := float(ap["b"])
			var c := float(ap["c"])
			var orizz := String(ap["ax"]) == "h"
			var soglia := _rett(orizz, a - SOGLIA_LATO, b + SOGLIA_LATO, c - SOGLIA_FONDO, c + SOGLIA_FONDO)
			if soglia.intersects(r):
				tutto_ok = ok(false, "%s: nella soglia della porta %s %.1f (%.1f–%.1f)" % [id, ap["ax"], c, a, b])
			if o["tipo"] == "appeso" and _rett(orizz, a - FIANCO, b + FIANCO, c - FIANCO, c + FIANCO).intersects(r):
				tutto_ok = ok(false, "%s: sul fianco della porta %s %.1f (%.1f–%.1f)" % [id, ap["ax"], c, a, b])
			if ap.has("h") and ap.has("s") and (o["box"] as AABB).position.y - float(o["q0"]) < 2.1:
				var cardine := Vector2(a, c) if orizz else Vector2(c, a)
				var verso := Vector2(1, 0) if orizz else Vector2(0, 1)
				if String(ap["h"]) != "s":
					cardine = Vector2(b, c) if orizz else Vector2(c, b)
					verso = -verso
				var lato := (Vector2(0, 1) if orizz else Vector2(1, 0)) * float(ap["s"])
				if _nella_corsa(r, cardine, verso, lato, b - a + 0.05):
					tutto_ok = ok(false, "%s: nella corsa dell'anta della porta %s %.1f (%.1f–%.1f)" % [id, ap["ax"], c, a, b])
		if o["tipo"] == "terra":
			for k: String in M.R["luoghi"]:
				if k in LUOGHI_DI_COSE:
					continue
				var l: Dictionary = M.R["luoghi"][k]
				if String(l.get("piano", "")) != piano:
					continue
				for p in l.get("punti", []):
					var d := _distanza(r, Vector2(float(p[0]), float(p[1])))
					if d < DAI_LUOGHI:
						tutto_ok = ok(false, "%s: a %.2f m dal luogo %s (%.2f, %.2f)" % [id, d, k, p[0], p[1]])
			for perc: String in M.R["percorsi"]:
				var pc: Dictionary = M.R["percorsi"][perc]
				for t in pc.get("tappe", []):
					if String(t[0]) == piano:
						var d := _distanza(r, Vector2(float(t[1]), float(t[2])))
						if d < DALLE_TAPPE:
							tutto_ok = ok(false, "%s: a %.2f m da una tappa della ronda %s (%.2f, %.2f)" % [id, d, perc, t[1], t[2]])
				for f: Dictionary in pc.get("affacci", []):
					if String(f["piano"]) != piano:
						continue
					for chiave in ["fuori", "soglia"]:
						var d := _distanza(r, Vector2(float(f[chiave][0]), float(f[chiave][1])))
						if d < DALLE_TAPPE:
							tutto_ok = ok(false, "%s: a %.2f m dall'affaccio %s (%s) della ronda %s" % [id, d, f["porta"], chiave, perc])
		if tutto_ok:
			ok(true, "%s: fuori dai passaggi (ingombro %.2f×%.2f m)" % [id, r.size.x, r.size.y])


static func _rett(orizz: bool, a0: float, a1: float, c0: float, c1: float) -> Rect2:
	return Rect2(a0, c0, a1 - a0, c1 - c0) if orizz else Rect2(c0, a0, c1 - c0, a1 - a0)


## true se il rettangolo tocca il quarto di cerchio di raggio `raggio` attorno al cardine, fra la direzione dell'anta
## chiusa (`verso`) e quella aperta (`lato`).
static func _nella_corsa(r: Rect2, cardine: Vector2, verso: Vector2, lato: Vector2, raggio: float) -> bool:
	var passo := 0.025
	var x := r.position.x
	while x <= r.end.x + 1e-6:
		var y := r.position.y
		while y <= r.end.y + 1e-6:
			var d := Vector2(x, y) - cardine
			if d.length() <= raggio and d.dot(verso) >= 0.0 and d.dot(lato) >= 0.0:
				return true
			y += passo
		x += passo
	return false


static func _distanza(r: Rect2, p: Vector2) -> float:
	var dx := maxf(maxf(r.position.x - p.x, 0.0), p.x - r.end.x)
	var dy := maxf(maxf(r.position.y - p.y, 0.0), p.y - r.end.y)
	return sqrt(dx * dx + dy * dy)


# ------------------------------------------------------------------------------------------------ 6. giornata

func _giornata(M: SimMotore, fine_hhmm: String, dettagli: bool) -> void:
	print("\n--- 6. la giornata (fino alle %s)" % fine_hhmm)
	var t0 := Time.get_ticks_msec()
	var fine := M.hhmm(fine_hhmm)
	var zone := {}                    # piano → Rect2 attorno agli oggetti (per scartare in fretta)
	for o in oggetti:
		var r: Rect2 = (o["pianta"] as Rect2).grow(2.0)
		zone[o["piano"]] = (zone[o["piano"]] as Rect2).merge(r) if zone.has(o["piano"]) else r
	var minimi := {}                  # id → [distanza, chi, ora]
	var spinti := {}                  # id → [chi, ora, allestimento]
	var posati := {}                  # chiave → [piano, x, y, da, a, rett orientato, alto, chi, ora, allestimento]
	var modelli := {}
	var passi := 0
	var vicini_corpo := 0
	while fmod(M.minuto(), 1440.0) < fine:
		M.passo(0.1)
		passi += 1
		var ora := _ora(M.minuto())
		for a: SimPersona in M.agenti:
			if a.via or a.fuori_scena or not a.visibile or a.transito != null or not zone.has(a.piano):
				continue
			var pos := Vector2(a.x, a.y)
			if not (zone[a.piano] as Rect2).has_point(pos):
				continue
			for o in oggetti:
				if o["solido"] == null or o["piano"] != a.piano:
					continue
				var d := _distanza(o["solido"], pos)
				if not minimi.has(o["id"]) or d < float(minimi[o["id"]][0]):
					minimi[o["id"]] = [d, "%s (%s)" % [a.codice, a.desc], ora]
				if d < DAL_CORPO:
					vicini_corpo += 1
			if passi % 5 != 0:
				continue
			var ogg: Array = SimOggetti.di(M, a)
			if String(ogg[0]) == "":
				continue
			var def := SimOggetti.allestimento(String(ogg[0]))
			var fronte := Vector2(cos(a.dir), sin(a.dir))
			var destra := Vector2(-sin(a.dir), cos(a.dir))
			for pz: Dictionary in def.get("pezzi", []):
				var dove := String(pz.get("dove", ""))
				if pz.has("su") or not (dove in ["spinta", "appoggio"]):
					continue
				var forma := _forma(pz, modelli)
				if forma.is_empty():
					continue
				var p: Array = pz.get("pos", [0, 0.5])
				var centro := pos + destra * float(p[0]) * K + fronte * float(p[1]) * K
				var giro := deg_to_rad(float(pz.get("giro", 0.0)))
				var rett := _orientato(centro, forma, fronte.rotated(giro), destra.rotated(giro))
				if dove == "spinta":
					for o in oggetti:
						if o["solido"] != null and o["piano"] == a.piano and _tocca(rett, o["solido"]):
							if not spinti.has(o["id"]):
								spinti[o["id"]] = [a.codice, ora, ogg[0]]
				else:
					var terra: bool = pz.get("terra", false)
					var qa: Array = pz.get("quota", [1.2, 0.3])
					var chiave := "%s|%d|%d|%d|%s" % [a.piano, roundi(centro.x * 50.0), roundi(centro.y * 50.0), roundi(a.dir * 20.0), ogg[0]]
					if not posati.has(chiave):
						posati[chiave] = [a.piano, centro.x, centro.y, -1.0 if terra else float(qa[0]), float(qa[1]), rett, (forma["alto"] as float), a.codice, ora, ogg[0]]
	print("  %d passi in %d ms; %d cose posate da controllare" % [passi, Time.get_ticks_msec() - t0, posati.size()])
	# le persone
	for o in oggetti:
		if o["solido"] == null:
			continue
		var m: Array = minimi.get(o["id"], [INF, "nessuno", ""])
		ok(float(m[0]) >= DAL_CORPO, "%s: nessuna persona più vicina di %.2f m (la più vicina %s m, %s alle %s)" % [
			o["id"], DAL_CORPO, "—" if is_inf(float(m[0])) else "%.2f" % m[0], m[1], m[2]])
	ok(spinti.is_empty(), "nessun carrello o secchio spinto dentro un oggetto%s" % ("" if spinti.is_empty() else ": %s" % str(spinti)))
	# le scorte (i piatti sul banco, le pile di vassoi sporchi): anche loro sono cose posate
	var sc: Dictionary = SimOggetti.dati().get("scorte", {})
	for k: String in sc:
		var s: Dictionary = sc[k]
		if not s.has("punti"):
			continue
		var qa: Array = s.get("quota", [1.2, 0.3])
		for p in s["punti"]:
			var forma := {"min": Vector2(-0.2, -0.2), "max": Vector2(0.2, 0.2), "alto": 0.2}
			var rett := _orientato(Vector2(float(p[0]), float(p[1])), forma, Vector2(1, 0), Vector2(0, 1))
			posati["scorta|%s|%s" % [k, str(p)]] = [String(s.get("piano", "pt")), float(p[0]), float(p[1]), float(qa[0]), float(qa[1]), rett, 0.2, "scorta", "", k]
	# le cose posate: la quota con e senza gli oggetti del mestiere, e l'ingombro
	var quote := {}
	for chiave: String in posati:
		var v: Array = posati[chiave]
		quote[chiave] = 0.0 if float(v[3]) < 0.0 else arredi.quota_appoggio(v[0], v[1], v[2], v[3], v[4])
	for o in oggetti:
		(o["nodo"] as Node3D).visible = false
	var sbagliate: Array = []
	for chiave: String in posati:
		var v: Array = posati[chiave]
		var senza: float = 0.0 if float(v[3]) < 0.0 else arredi.quota_appoggio(v[0], v[1], v[2], v[3], v[4])
		var con: float = quote[chiave]
		if not (is_nan(con) and is_nan(senza)) and (is_nan(con) != is_nan(senza) or absf(con - senza) > 0.001):
			sbagliate.append("%s di %s alle %s su un oggetto del mestiere (quota %.3f invece di %.3f)" % [v[9], v[7], v[8], con, senza])
			continue
		var q := 0.0 if is_nan(con) else con
		for o in oggetti:
			if o["piano"] != v[0]:
				continue
			var box: AABB = o["box"]
			var basso := box.position.y - float(o["q0"])
			var alto := basso + box.size.y
			if alto <= q + 0.005 or basso >= q + float(v[6]) * K:
				continue
			if _tocca(v[5], o["pianta"]):
				sbagliate.append("%s di %s alle %s dentro %s" % [v[9], v[7], v[8], o["id"]])
	for o in oggetti:
		(o["nodo"] as Node3D).visible = true
	ok(sbagliate.is_empty(), "le cose posate dagli NPC (%d posti) non toccano gli oggetti del mestiere" % posati.size())
	for s in sbagliate.slice(0, 20):
		print("        " + s)
	if dettagli:
		print("  passi con una persona a meno di %.2f m: %d" % [DAL_CORPO, vicini_corpo])
	for k in modelli:
		if modelli[k] is Node:
			(modelli[k] as Node).free()


## L'ingombro in pianta di un pezzo (nel riferimento del pezzo: x a destra, y in avanti, già per K) e la sua altezza,
## dalle mesh del suo nodo nel modello (tutti i livelli insieme); {} se non c'è.
func _forma(pz: Dictionary, modelli: Dictionary) -> Dictionary:
	var nomi: Array = []
	if pz.has("nodo"):
		nomi.append(pz["nodo"])
	for l in pz.get("livelli", []):
		if String(l) != "":
			nomi.append(l)
	var modello := String(pz.get("modello", SimOggetti.dati().get("modello", "")))
	var chiave := modello + "|" + "|".join(nomi)
	if modelli.has(chiave):
		return modelli[chiave]
	if not modelli.has(modello):
		var ps := load("res://modelli/%s.glb" % modello) as PackedScene
		modelli[modello] = ps.instantiate() if ps else null
	var radice: Node = modelli[modello]
	var box := AABB()
	var primo := true
	if radice:
		for nome in nomi:
			var n := radice.find_child(String(nome), true, false) as Node3D
			if n == null:
				continue
			for mi in [n] + n.find_children("*", "MeshInstance3D", true, false):
				if not (mi is MeshInstance3D) or (mi as MeshInstance3D).mesh == null:
					continue
				var xf := Transform3D.IDENTITY
				var x: Node = mi
				while x != n and x != null:
					xf = (x as Node3D).transform * xf
					x = x.get_parent()
				var b := xf * (mi as MeshInstance3D).get_aabb()
				box = b if primo else box.merge(b)
				primo = false
	var out := {}
	if not primo:
		# il davanti del modello (+Z) va verso chi lo tiene: in avanti è -Z
		out = {"min": Vector2(box.position.x, -box.end.z) * K, "max": Vector2(box.end.x, -box.position.z) * K, "alto": box.size.y}
	modelli[chiave] = out
	return out


## Il rettangolo orientato di un pezzo: i quattro angoli in pianta.
static func _orientato(centro: Vector2, forma: Dictionary, fronte: Vector2, destra: Vector2) -> PackedVector2Array:
	var mn: Vector2 = forma["min"]
	var mx: Vector2 = forma["max"]
	var out := PackedVector2Array()
	for c in [Vector2(mn.x, mn.y), Vector2(mx.x, mn.y), Vector2(mx.x, mx.y), Vector2(mn.x, mx.y)]:
		out.append(centro + destra * c.x + fronte * c.y)
	return out


## true se il poligono convesso (gli angoli) e il rettangolo si toccano (assi separatori).
static func _tocca(poli: PackedVector2Array, r: Rect2) -> bool:
	var rp := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	for forma in [poli, rp]:
		var fp: PackedVector2Array = forma
		var n := fp.size()
		for i in n:
			var e: Vector2 = fp[(i + 1) % n] - fp[i]
			var asse := Vector2(-e.y, e.x)
			var a0 := INF
			var a1 := -INF
			for p in poli:
				a0 = minf(a0, asse.dot(p))
				a1 = maxf(a1, asse.dot(p))
			var b0 := INF
			var b1 := -INF
			for p in rp:
				b0 = minf(b0, asse.dot(p))
				b1 = maxf(b1, asse.dot(p))
			if a1 <= b0 or b1 <= a0:
				return false
	return true


static func _ora(minuto: float) -> String:
	var m := int(fposmod(minuto, 1440.0))
	return "%02d:%02d" % [m / 60, m % 60]
