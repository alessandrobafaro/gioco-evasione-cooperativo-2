extends RefCounted
## Costruttore — il contesto comune dei pezzi che costruiscono l'edificio: piani, fusori delle mesh, corpi di
## collisione per categoria, buchi nei solai, modelli già caricati. Lo usano muri.gd, solai.gd, scale.gd, via1.gd,
## esterno.gd, luci.gd.

const T = preload("res://src/edificio/tavolozza.gd")
const Fusore = preload("res://src/edificio/fusore.gd")
const R = preload("res://src/edificio/rettangoli.gd")

const H_MURO := 3.2               # altezza netta delle stanze (Mondo.ALTEZZA_MURO)
const SOLAIO := 0.3
const ZOCCOLO := 1.2
const STRATI_PIENI := 1 | 32      # Mondo.STRATO_MONDO | Mondo.STRATO_VISTA
const STRATI_RADI := 1            # vetri, sbarre, ringhiere: fermano i corpi, non lo sguardo
const QUOTA := {"s": -3.5, "pt": 0.0, "p1": 3.5, "t": 7.0}
const PIANI := ["s", "pt", "p1", "t"]

var edificio: Node3D
var piante: Dictionary
var nodi_piano: Dictionary = {}      # piano → Node3D (Piano_s …), più "esterno"
var fusori: Dictionary = {}          # piano → Fusore
var corpi: Dictionary = {}           # "piano/categoria" → StaticBody3D
var fori: Dictionary = {"s": [], "pt": [], "p1": [], "t": []}   # buchi nel solaio che sta a quella quota (Rect2)
var porte: Dictionary = {}           # id → Porta
var punti: Dictionary = {}           # nome → Vector3 (punti notevoli)
var scale_pioli: Array = []          # scale a pioli e alla marinara: { id, basso, alto, normale }
var collegamenti: Dictionary = {}    # id → { piani: [...], tratti: { "da>a": PackedVector3Array } }
var luci_stanze: Array = []          # OmniLight3D che si spengono al buio
var luci_emergenza: Array = []       # OmniLight3D che si accendono al buio
var materiali_luce: Array = []       # materiali luminosi da spegnere al buio
var forme := 0                       # forme di collisione create
var conteggio: Dictionary = {}       # triangoli fusi per pezzo di modello (per tenere d'occhio il peso)
var _pezzi: Dictionary = {}          # "file/nodo" → Node3D (istanza tenuta da parte, per fondere i pezzi dei modelli)
var _scene: Dictionary = {}          # file → PackedScene


func _init(e: Node3D, p: Dictionary) -> void:
	edificio = e
	piante = p
	for piano in PIANI:
		var n := Node3D.new()
		n.name = "Piano_" + piano
		e.add_child(n)
		nodi_piano[piano] = n
		fusori[piano] = Fusore.new()
	var es := Node3D.new()
	es.name = "Esterno"
	e.add_child(es)
	nodi_piano["esterno"] = es
	fusori["esterno"] = Fusore.new()
	# il cunicolo ha mesh sue (dentro Piano_s): così le sue poche luci non si mischiano con quelle delle stanze
	fusori["cunicolo"] = Fusore.new()


func quota(piano: String) -> float:
	return QUOTA[piano]


func pianta(piano: String) -> Dictionary:
	return piante.get("piani", {}).get(piano, {})


## Un sotto-nodo del piano, creato la prima volta (Porte, Luci, Telecamere …).
func gruppo(piano: String, nome: String) -> Node3D:
	var p: Node3D = nodi_piano[piano]
	var n := p.get_node_or_null(nome)
	if n == null:
		n = Node3D.new()
		n.name = nome
		p.add_child(n)
	return n


func fusore(piano: String) -> Fusore:
	return fusori[piano]


## Il corpo statico di una categoria (muro, solaio, finestra, scala, ringhiera, speciale, esterno) su un piano.
func corpo(piano: String, categoria: String, strati: int = STRATI_PIENI) -> StaticBody3D:
	var k := "%s/%s/%d" % [piano, categoria, strati]
	if corpi.has(k):
		return corpi[k]
	var b := StaticBody3D.new()
	b.name = "Solido_%s_%d" % [categoria, strati]
	b.collision_layer = strati
	b.collision_mask = 0
	b.set_meta("categoria", categoria)
	b.set_meta("piano", piano)
	gruppo(piano, "Collisioni").add_child(b)
	corpi[k] = b
	return b


## Una scatola di collisione (centro e misure intere, base facoltativa).
func solido(piano: String, categoria: String, centro: Vector3, misure: Vector3, base: Basis = Basis.IDENTITY, strati: int = STRATI_PIENI) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = misure.abs()
	c.shape = s
	c.transform = Transform3D(base, centro)
	corpo(piano, categoria, strati).add_child(c)
	forme += 1
	return c


## Scatola di collisione da due angoli.
func solido_da(piano: String, categoria: String, a: Vector3, b: Vector3, strati: int = STRATI_PIENI) -> CollisionShape3D:
	return solido(piano, categoria, (a + b) * 0.5, (b - a).abs(), Basis.IDENTITY, strati)


## Rampa di collisione: la faccia di sopra passa per i punti `da` e `a` (in metri, nel mondo), larga `largo`.
## Spessa 0,2 m sotto la faccia.
func rampa(piano: String, da: Vector3, a: Vector3, largo: float, categoria: String = "scala") -> CollisionShape3D:
	var d := a - da
	var avanti := d.normalized()
	var lato := avanti.cross(Vector3.UP).normalized()
	var su := lato.cross(avanti).normalized()
	if su.y < 0:
		su = -su
		lato = -lato
	var base := Basis(lato, su, -avanti)
	var centro := (da + a) * 0.5 - su * 0.1
	return solido(piano, categoria, centro, Vector3(largo, 0.2, d.length()), base)


## Istanza (con lo stile) del modello `file`; se `nodo` è dato, solo quel pezzo del kit, staccato dagli altri.
func modello(file: String, nodo: String = "") -> Node3D:
	var radice: Node3D = Stile.modello(file)
	if radice == null:
		return null
	if nodo == "":
		return radice
	var pezzo := radice.find_child(nodo, true, false) as Node3D
	if pezzo == null:
		push_warning("Edificio: nel modello %s manca %s" % [file, nodo])
		radice.free()
		return null
	pezzo.get_parent().remove_child(pezzo)
	pezzo.transform = Transform3D.IDENTITY
	radice.free()
	return pezzo


## Un pezzo di modello tenuto da parte (istanziato una volta sola) da fondere nelle mesh dei piani.
func pezzo(file: String, nodo: String) -> Node3D:
	var k := file + "/" + nodo
	if not _pezzi.has(k):
		_pezzi[k] = modello(file, nodo)
	return _pezzi[k]


## Fonde un pezzo di modello nella mesh del piano, con la trasformazione xf (posizione nel mondo).
## `sostituti`: nome del materiale → materiale da usare al suo posto (per le luci che si spengono).
func fondi(piano: String, file: String, nodo: String, xf: Transform3D, salta: Array = [], sostituti: Dictionary = {}) -> void:
	var p := pezzo(file, nodo)
	if p:
		var f := fusore(piano)
		var prima := f.triangoli
		f.nodo(p, xf, salta, sostituti)
		var k := file + "/" + nodo
		conteggio[k] = conteggio.get(k, 0) + (f.triangoli - prima)


var _luminosi: Dictionary = {}

## Una copia del materiale luminoso `nome` (es. "M_luce_neon") del pezzo, registrata fra quelli che il buio
## spegne (o accende, se `inverso`). Restituisce i sostituti da passare a fondi().
func luminoso(file: String, nodo: String, nome: String, inverso: bool = false) -> Dictionary:
	var k := nome + ("/inv" if inverso else "")
	if not _luminosi.has(k):
		var trovato: Material = null
		var p := pezzo(file, nodo)
		for mi in ([p] + p.find_children("*", "MeshInstance3D", true, false)) if p else []:
			if mi is MeshInstance3D and (mi as MeshInstance3D).mesh:
				var me: Mesh = (mi as MeshInstance3D).mesh
				for i in me.get_surface_count():
					var m := me.surface_get_material(i)
					if m and m.resource_name == nome:
						trovato = m
		if trovato == null or not (trovato is StandardMaterial3D):
			_luminosi[k] = {}
		else:
			var copia: StandardMaterial3D = trovato.duplicate()
			var energia := copia.emission_energy_multiplier if copia.emission_enabled else 1.0
			if inverso:
				copia.emission_energy_multiplier = 0.0
			materiali_luce.append([copia, energia, inverso])
			_luminosi[k] = {nome: copia}
	return _luminosi[k]


## Misura (AABB) di un pezzo, nel suo riferimento.
func misura_pezzo(file: String, nodo: String) -> AABB:
	var p := pezzo(file, nodo)
	if p is MeshInstance3D and (p as MeshInstance3D).mesh:
		return (p as MeshInstance3D).mesh.get_aabb()
	return AABB()


## La stanza (id) che contiene il punto di pianta, o "" se fuori da tutte (vince la più piccola).
func stanza(piano: String, x: float, y: float) -> String:
	var migliore := ""
	var area := INF
	for s in pianta(piano).get("stanze", []):
		var r: Array = s["r"]
		if x >= float(r[0]) and x < float(r[2]) and y >= float(r[1]) and y < float(r[3]):
			var a: float = (float(r[2]) - float(r[0])) * (float(r[3]) - float(r[1]))
			if a < area:
				area = a
				migliore = s["id"]
	return migliore


## Il punto di pianta sta all'aperto (o nella terra, per il sotterraneo)? Decide il colore delle facce dei muri.
func esterno(piano: String, x: float, y: float) -> bool:
	if x < 0.0 or x > 54.0 or y < 0.0 or y > 44.0:
		return true
	var cortile := x > 13.0 and x < 41.0 and y > 12.0 and y < 34.0
	match piano:
		"s":
			return not ((x < 13.0) or (x < 27.0 and y < 12.0))
		"pt":
			return cortile
		"p1":
			if cortile:
				return true
			if x < 13.0 and y > 12.0:
				return not (x < 6.2 and y < 15.7)     # tetto basso, tranne l'ufficio del comandante
			return false
		"t":
			for r in torrini():
				if R.contiene(r, x, y):
					return false
			return true
	return false


## I torrini delle scale sui tetti (S1, S2, S3), in pianta.
func torrini() -> Array:
	return [Rect2(0, 5.6, 5, 6.4), Rect2(49, 5.6, 5, 6.4), Rect2(49.4, 34, 4.6, 4.6)]


## Materiali delle facce di un muro: verso fuori cemento, verso dentro zoccolo verde sotto e intonaco sopra.
func faccia_muro(f: Fusore, piano: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, y0: float) -> void:
	# a, b in basso; c, d in alto (a→b→c→d in giro)
	var mezzo := (a + c) * 0.5
	var sonda := mezzo + n * 0.35
	if esterno(piano, sonda.x, sonda.z):
		f.quad(a, b, c, d, n, T.mat("cemento"))
		return
	var hz := y0 + ZOCCOLO
	if a.y >= hz - 1e-3:
		f.quad(a, b, c, d, n, T.mat("intonaco"))
	elif d.y <= hz + 1e-3:
		f.quad(a, b, c, d, n, T.mat("zoccolo"))
	else:
		var a2 := Vector3(a.x, hz, a.z)
		var b2 := Vector3(b.x, hz, b.z)
		f.quad(a, b, b2, a2, n, T.mat("zoccolo"))
		f.quad(a2, b2, c, d, n, T.mat("intonaco"))


## Un blocco di muro dritto (allineato agli assi) da y0 a y1, con le facce colorate come i muri e la testa scura.
func blocco_muro(piano: String, x0: float, z0: float, x1: float, z1: float, y0: float, y1: float, y_pavimento: float) -> void:
	var f := fusore(piano)
	var lo := Vector3(minf(x0, x1), y0, minf(z0, z1))
	var hi := Vector3(maxf(x0, x1), y1, maxf(z0, z1))
	# la testa dei muri sotto un solaio non si vede mai, se non togliendo i piani di sopra: scura, come nelle piante
	var testa := T.mat("ferro_scuro") if absf(y1 - (y_pavimento + H_MURO)) < 0.01 and piano != "t" else T.mat("cemento_scuro")
	f.quad(Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3.UP, testa)
	if y0 > y_pavimento + 0.05:
		f.quad(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3.DOWN, T.mat("intonaco"))
	faccia_muro(f, piano, Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3.RIGHT, y_pavimento)
	faccia_muro(f, piano, Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, hi.y, lo.z), Vector3.LEFT, y_pavimento)
	faccia_muro(f, piano, Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3.BACK, y_pavimento)
	faccia_muro(f, piano, Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3.FORWARD, y_pavimento)


## Fonde le mesh di tutti i piani e applica lo stile. Restituisce il numero di MeshInstance3D create.
func finisci() -> int:
	var n := 0
	for piano in fusori:
		var struttura := gruppo("s", "Struttura_cunicolo") if piano == "cunicolo" else gruppo(piano, "Struttura")
		n += (fusori[piano] as Fusore).costruisci(struttura, "Mesh_" + piano)
		Stile.applica(struttura)
	for k in _pezzi:
		if _pezzi[k]:
			(_pezzi[k] as Node).free()
	_pezzi.clear()
	return n


## Registra un punto notevole (nome → posizione nel mondo).
func punto(nome: String, p: Vector3) -> void:
	punti[nome] = p
