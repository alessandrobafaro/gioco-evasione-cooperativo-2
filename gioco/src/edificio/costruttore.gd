extends RefCounted
## Costruttore — il contesto comune dei pezzi che costruiscono l'edificio: piani, fusori delle mesh, corpi di
## collisione per categoria, buchi nei solai, modelli già caricati. Lo usano muri.gd, solai.gd, scale.gd, via1.gd,
## esterno.gd, luci.gd.

const T = preload("res://src/edificio/tavolozza.gd")
const Fusore = preload("res://src/edificio/fusore.gd")
const R = preload("res://src/edificio/rettangoli.gd")

const H_MURO := 3.2               # altezza netta delle stanze (Mondo.ALTEZZA_MURO)
const SOLAIO := 0.3
## La scala delle altezze di porte, finestre, fasce e ringhiere (Mondo.SCALA_ALTEZZE): le misure vere per tanto.
const K: float = preload("res://src/nucleo/mondo.gd").SCALA_ALTEZZE
const ZOCCOLO := 1.2 * K
const STRATI_PIENI := 1 | 32      # Mondo.STRATO_MONDO | Mondo.STRATO_VISTA
const STRATI_RADI := 1            # vetri, sbarre, ringhiere: fermano i corpi, non lo sguardo
const STRATO_TELECAMERA := 64     # Mondo.STRATO_TELECAMERA: quello che pende dai soffitti, solo per la telecamera
const QUOTA := {"s": -3.5, "pt": 0.0, "p1": 3.5, "t": 7.0}
const PIANI := ["s", "pt", "p1", "t"]

var edificio: Node3D
var piante: Dictionary
var nodi_piano: Dictionary = {}      # piano → Node3D (Piano_s …), più "esterno"
var fusori: Dictionary = {}          # piano → Fusore
var corpi: Dictionary = {}           # "piano/categoria" → StaticBody3D
var fori: Dictionary = {"s": [], "pt": [], "p1": [], "t": []}   # buchi nel solaio che sta a quella quota (Rect2)
# buchi solo nel solaio disegnato, dove un modello fodera il foro (il telaio delle botole): collisione e occlusori
# restano quelli di `fori`
var fori_visti: Dictionary = {"s": [], "pt": [], "p1": [], "t": []}
var porte: Dictionary = {}           # id → Porta
var punti: Dictionary = {}           # nome → Vector3 (punti notevoli)
var scale_pioli: Array = []          # scale a pioli e alla marinara: { id, basso, alto, normale }
var collegamenti: Dictionary = {}    # id → { piani: [...], tratti: { "da>a": PackedVector3Array } }
var luci_stanze: Array = []          # OmniLight3D che si spengono al buio
var luci_emergenza: Array = []       # OmniLight3D che si accendono al buio
var materiali_luce: Array = []       # materiali luminosi da spegnere al buio
var forme := 0                       # forme di collisione create
var occlusori: Dictionary = {"s": [], "pt": [], "p1": [], "t": []}   # scatole (AABB) che nascondono quello che hanno dietro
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
			# Un materiale di Stile (lo shader cartone, come gli altri) ma TUTTO SUO: Stile.applica lascia stare i
			# ShaderMaterial che non ha fatto lui, e Stile.unisci_superfici non lo fonde con i colori pieni. Così il buio
			# ne cambia la «luce_propria». (Prima qui c'era una copia dello StandardMaterial3D: Stile.applica la
			# sostituiva con un suo materiale condiviso, e il buio cambiava una copia che nessuno disegnava più: i neon
			# restavano accesi e le lampade d'emergenza spente.)
			var sm: StandardMaterial3D = trovato
			var colore := sm.albedo_color
			colore.a = 1.0
			var e := sm.emission.srgb_to_linear() * (sm.emission_energy_multiplier if sm.emission_enabled else 1.0)
			var luce := Vector3(e.r, e.g, e.b)
			var copia: ShaderMaterial = Stile.materiale(colore).duplicate()
			copia.resource_name = "Luce_" + nome + ("_inversa" if inverso else "")
			copia.set_shader_parameter("colore", colore)
			copia.set_shader_parameter("luce_propria", Vector3.ZERO if inverso else luce)
			materiali_luce.append([copia, luce, inverso])
			_luminosi[k] = {nome: copia}
	return _luminosi[k]


var _esiste: Dictionary = {}

## C'è il pezzo `nodo` nel modello `file`? Senza avvisi se manca (per i modelli che possono non esserci ancora).
func ha_pezzo(file: String, nodo: String) -> bool:
	var k := file + "/" + nodo
	if _esiste.has(k):
		return _esiste[k]
	var ok := false
	var percorso := "res://modelli/%s.glb" % file
	if ResourceLoader.exists(percorso):
		var ps := load(percorso) as PackedScene
		if ps:
			var r := ps.instantiate()
			ok = r.find_child(nodo, true, false) != null
			r.free()
	_esiste[k] = ok
	return ok


var _leggeri: Dictionary = {}

## Alleggerisce un pezzo tenuto da parte (quelli che si ripetono a centinaia: plafoniere, griglie, condotti):
## al posto della mesh piena usa il livello di dettaglio con circa `rapporto` dei triangoli.
func alleggerisci(file: String, nodo: String, rapporto: float) -> void:
	var k := file + "/" + nodo
	if _leggeri.has(k):
		return
	_leggeri[k] = true
	var p := pezzo(file, nodo)
	if p == null:
		return
	for mi in [p] + p.find_children("*", "MeshInstance3D", true, false):
		if not (mi is MeshInstance3D) or (mi as MeshInstance3D).mesh == null:
			continue
		var me: Mesh = (mi as MeshInstance3D).mesh
		var im := ImporterMesh.new()
		for i in me.get_surface_count():
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, me.surface_get_arrays(i), [], {}, me.surface_get_material(i))
		im.generate_lods(25.0, 60.0, [])
		var nuova := ArrayMesh.new()
		for i in im.get_surface_count():
			var arr := im.get_surface_arrays(i)
			var pieni: int = (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
			var scelto: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for lod in im.get_surface_lod_count(i):
				var ind := im.get_surface_lod_indices(i, lod)
				if ind.size() >= pieni * rapporto:
					scelto = ind
			arr[Mesh.ARRAY_INDEX] = scelto
			nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			nuova.surface_set_material(nuova.get_surface_count() - 1, im.get_surface_material(i))
		(mi as MeshInstance3D).mesh = nuova


## Misura (AABB) di un pezzo, nel suo riferimento.
func misura_pezzo(file: String, nodo: String) -> AABB:
	var p := pezzo(file, nodo)
	if p is MeshInstance3D and (p as MeshInstance3D).mesh:
		return (p as MeshInstance3D).mesh.get_aabb()
	return AABB()


var _ingombri: Dictionary = {}

## L'ingombro (AABB) di tutte le mesh di un pezzo di modello, figli compresi, nel riferimento del pezzo.
## Vuoto (size zero) se il pezzo non c'è.
func ingombro_pezzo(file: String, nodo: String) -> AABB:
	var k := file + "/" + nodo
	if not _ingombri.has(k):
		var p := pezzo(file, nodo)
		_ingombri[k] = ingombro_nodo(p) if p else AABB()
	return _ingombri[k]


## L'ingombro (AABB) di tutte le mesh sotto `radice` (lei compresa), nel riferimento di `radice`.
static func ingombro_nodo(radice: Node3D) -> AABB:
	var tot := AABB()
	var primo := true
	var pila: Array = [[radice, Transform3D.IDENTITY]]
	while not pila.is_empty():
		var v: Array = pila.pop_back()
		var n: Node3D = v[0]
		var xf: Transform3D = v[1]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var a: AABB = xf * (n as MeshInstance3D).mesh.get_aabb()
			tot = a if primo else tot.merge(a)
			primo = false
		for c in n.get_children():
			if c is Node3D:
				pila.append([c, xf * (c as Node3D).transform])
	return tot


## Una scatola di collisione che vede SOLO la telecamera del giocatore (STRATO_TELECAMERA, categoria «soffitto»): per
## le cose appese ai soffitti, che non fermano né i corpi né lo sguardo ma non devono finire davanti alla telecamera.
func ingombro_telecamera(piano: String, a: AABB) -> void:
	if a.size.x <= 0.0 or a.size.y <= 0.0 or a.size.z <= 0.0:
		return
	solido_da(piano, "soffitto", a.position, a.end, STRATO_TELECAMERA)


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


## Locali con le pareti piastrellate fino a 2 m (come B8 e F12) e locali tecnici in cemento a vista.
const PIASTRELLATE := ["docce", "bagni_p1", "cucina"]
const BAGNO_ATRIO := Rect2(51.2, 42.3, 2.8, 1.7)          # il bagno di guardie e visitatori, dentro la stanza "atrio"
const TECNICI := {"s": ["centrale", "contatori", "generatore", "pompe", "mc", "deposito"], "pt": ["quadro", "baia", "mc"]}
const ALTO_PIASTRELLE := 2.0 * K
const FUGA := 0.25                                         # piastrelle da 25 cm


## Che finitura ha la parete che dà sul punto di pianta: "esterno", "piastrelle", "tecnico" o "normale".
func finitura_muro(piano: String, x: float, y: float) -> String:
	if esterno(piano, x, y):
		return "esterno"
	if piano == "pt" and R.contiene(BAGNO_ATRIO, x, y):
		return "piastrelle"
	var s := stanza(piano, x, y)
	if s in PIASTRELLATE:
		return "piastrelle"
	if s in TECNICI.get(piano, []):
		return "tecnico"
	return "normale"


## Le facce di un muro, spezzate dove cambia la stanza che ci sta davanti. Fuori: cemento. Dentro: zoccolo verde fino
## a 1,20 m e intonaco sopra (come il «plastico» delle anteprime), con lo stacco alla stessa quota dappertutto, anche
## nelle mazzette di porte e finestre; nei bagni e nelle docce piastrelle chiare a griglia fino a 2 m; nei locali
## tecnici cemento scuro sotto e cemento sopra.
func faccia_muro(f: Fusore, piano: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, y0: float) -> void:
	# a, b in basso; c, d in alto (a→b→c→d in giro)
	var lungo := b - a
	var l := lungo.length()
	if l < 1e-4:
		return
	var dir := lungo / l
	var tagli: Array[float] = [0.0, l]
	var lungo_x := absf(dir.x) > 0.5
	var fila := a.z if lungo_x else a.x           # la coordinata costante della faccia
	for s in pianta(piano).get("stanze", []):
		var r: Array = s["r"]
		var lato_lo: float = r[1] if lungo_x else r[0]
		var lato_hi: float = r[3] if lungo_x else r[2]
		if fila < lato_lo - 0.6 or fila > lato_hi + 0.6:
			continue
		for v in ([r[0], r[2]] if lungo_x else [r[1], r[3]]):
			var t: float = (float(v) - (a.x if lungo_x else a.z)) * (1.0 if (dir.x if lungo_x else dir.z) > 0 else -1.0)
			if t > 0.02 and t < l - 0.02:
				tagli.append(t)
	if piano == "pt":
		for v in ([BAGNO_ATRIO.position.x, BAGNO_ATRIO.end.x] if lungo_x else [BAGNO_ATRIO.position.y, BAGNO_ATRIO.end.y]):
			var t: float = (float(v) - (a.x if lungo_x else a.z)) * (1.0 if (dir.x if lungo_x else dir.z) > 0 else -1.0)
			if t > 0.02 and t < l - 0.02:
				tagli.append(t)
	tagli.sort()
	var y_lo := a.y
	var y_hi := d.y
	for i in tagli.size() - 1:
		var t0: float = tagli[i]
		var t1: float = tagli[i + 1]
		if t1 - t0 < 1e-3:
			continue
		var p0 := a + dir * t0
		var p1 := a + dir * t1
		var sonda := (p0 + p1) * 0.5 + n * 0.35
		match finitura_muro(piano, sonda.x, sonda.z):
			"esterno":
				_fascia(f, p0, p1, y_lo, y_hi, n, T.mat("cemento"))
			"tecnico":
				_fascia(f, p0, p1, y_lo, minf(y_hi, y0 + ZOCCOLO), n, T.mat("cemento_scuro"))
				_fascia(f, p0, p1, maxf(y_lo, y0 + ZOCCOLO), y_hi, n, T.mat("cemento"))
			"piastrelle":
				var cima := minf(y_hi, y0 + ALTO_PIASTRELLE)
				_fascia(f, p0, p1, y_lo, cima, n, T.mat("piastrella"))
				_fascia(f, p0, p1, maxf(y_lo, y0 + ALTO_PIASTRELLE), y_hi, n, T.mat("intonaco"))
				_fughe(f, p0, p1, y_lo, cima, n, y0, lungo_x)
			_:
				_fascia(f, p0, p1, y_lo, minf(y_hi, y0 + ZOCCOLO), n, T.mat("zoccolo"))
				_fascia(f, p0, p1, maxf(y_lo, y0 + ZOCCOLO), y_hi, n, T.mat("intonaco"))


## Una fascia orizzontale di parete fra le quote y0 e y1 (niente se è vuota).
func _fascia(f: Fusore, p0: Vector3, p1: Vector3, y0: float, y1: float, n: Vector3, m: Material) -> void:
	if y1 - y0 < 1e-3:
		return
	f.quad(Vector3(p0.x, y0, p0.z), Vector3(p1.x, y0, p1.z), Vector3(p1.x, y1, p1.z), Vector3(p0.x, y1, p0.z), n, m)


## Le fughe delle piastrelle: righe sottili ogni 25 cm, allineate alla griglia del mondo (così girano gli angoli).
func _fughe(f: Fusore, p0: Vector3, p1: Vector3, y0: float, y1: float, n: Vector3, y_pav: float, lungo_x: bool) -> void:
	if y1 - y0 < 0.05:
		return
	var m := T.mat("cemento")
	var off := n * 0.002
	var w := 0.007
	var h := y_pav + FUGA
	while h < y1 + 0.001:
		if h > y0 + 0.01:
			f.quad(Vector3(p0.x, h - w, p0.z) + off, Vector3(p1.x, h - w, p1.z) + off, Vector3(p1.x, h + w, p1.z) + off, Vector3(p0.x, h + w, p0.z) + off, n, m)
		h += FUGA
	var s0 := minf(p0.x, p1.x) if lungo_x else minf(p0.z, p1.z)
	var s1 := maxf(p0.x, p1.x) if lungo_x else maxf(p0.z, p1.z)
	var s := ceilf(s0 / FUGA + 0.01) * FUGA
	while s < s1 - 0.01:
		var q0 := Vector3(s - w, 0, p0.z) if lungo_x else Vector3(p0.x, 0, s - w)
		var q1 := Vector3(s + w, 0, p0.z) if lungo_x else Vector3(p0.x, 0, s + w)
		f.quad(Vector3(q0.x, y0, q0.z) + off, Vector3(q1.x, y0, q1.z) + off, Vector3(q1.x, y1, q1.z) + off, Vector3(q0.x, y1, q0.z) + off, n, m)
		s += FUGA


## Un blocco di muro dritto (allineato agli assi) da y0 a y1, con le facce colorate come i muri e la testa scura.
func blocco_muro(piano: String, x0: float, z0: float, x1: float, z1: float, y0: float, y1: float, y_pavimento: float) -> void:
	var f := fusore(piano)
	var lo := Vector3(minf(x0, x1), y0, minf(z0, z1))
	var hi := Vector3(maxf(x0, x1), y1, maxf(z0, z1))
	occlusore(piano, lo, hi)
	# la testa dei muri sotto un solaio non si vede mai, se non togliendo i piani di sopra: scura, come nelle piante
	var testa := T.mat("ferro_scuro") if absf(y1 - (y_pavimento + H_MURO)) < 0.01 and piano != "t" else T.mat("cemento_scuro")
	f.quad(Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3.UP, testa)
	if y0 > y_pavimento + 0.05:
		f.quad(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3.DOWN, T.mat("intonaco"))
	faccia_muro(f, piano, Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3.RIGHT, y_pavimento)
	faccia_muro(f, piano, Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, hi.y, lo.z), Vector3.LEFT, y_pavimento)
	faccia_muro(f, piano, Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3.BACK, y_pavimento)
	faccia_muro(f, piano, Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3.FORWARD, y_pavimento)


## Una scatola piena e opaca (muro, solaio) che fa da occlusore: quello che le sta tutto dietro non si disegna
## (occlusione di Godot, rendering/occlusion_culling/use_occlusion_culling). Si stringe di qualche centimetro perché
## un oggetto appoggiato al muro o al pavimento non risulti mai «dietro».
func occlusore(piano: String, a: Vector3, b: Vector3) -> void:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)) + Vector3(0.03, 0.01, 0.03)
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z)) - Vector3(0.03, 0.01, 0.03)
	if hi.x - lo.x < 0.05 or hi.y - lo.y < 0.05 or hi.z - lo.z < 0.05:
		return
	if occlusori.has(piano):
		occlusori[piano].append(AABB(lo, hi - lo))


## Due OccluderInstance3D per piano: Piano_<piano>/Occlusori con le scatole dei muri e Piano_<piano>/Occlusori_solai
## con quelle basse (i solai, il cortile). La vista isometrica taglia i muri del piano che si guarda e non disegna i
## piani di sopra: lì Visibilita spegne gli occlusori dei muri di quel piano e tutti quelli dei piani di sopra, e
## lascia i solai fino al piano guardato (il suo pavimento nasconde ancora quello che c'è sotto).
func _crea_occlusori() -> void:
	for piano in occlusori:
		var muri: Array = []
		var solai: Array = []
		for a: AABB in occlusori[piano]:
			# un solaio è basso e largo nei due versi; l'architrave sopra una finestra è basso ma sottile
			var solaio := a.size.y < 0.5 and minf(a.size.x, a.size.z) > 0.6
			(solai if solaio else muri).append(a)
		for coppia in [["Occlusori", muri], ["Occlusori_solai", solai]]:
			var scatole: Array = coppia[1]
			if scatole.is_empty():
				continue
			var v := PackedVector3Array()
			var ind := PackedInt32Array()
			for a: AABB in scatole:
				var base := v.size()
				for k in 8:
					v.append(a.get_endpoint(k))
				# le sei facce (gli angoli di get_endpoint: bit 0 = x, bit 1 = y, bit 2 = z)
				for f in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
					ind.append_array(PackedInt32Array([base + f[0], base + f[1], base + f[2], base + f[0], base + f[2], base + f[3]]))
			var occ := ArrayOccluder3D.new()
			occ.set_arrays(v, ind)
			var oi := OccluderInstance3D.new()
			oi.name = coppia[0]
			oi.occluder = occ
			(nodi_piano[piano] as Node3D).add_child(oi)


## Fonde le mesh di tutti i piani e applica lo stile. Restituisce il numero di MeshInstance3D create.
func finisci() -> int:
	var n := 0
	_crea_occlusori()
	Rete.respira()
	for piano in fusori:
		var struttura := gruppo("s", "Struttura_cunicolo") if piano == "cunicolo" else gruppo(piano, "Struttura")
		n += (fusori[piano] as Fusore).costruisci(struttura, "Mesh_" + piano)
		Rete.respira()
		Stile.applica(struttura)
		Rete.respira()
	for k in _pezzi:
		if _pezzi[k]:
			(_pezzi[k] as Node).free()
	_pezzi.clear()
	return n


## Registra un punto notevole (nome → posizione nel mondo).
func punto(nome: String, p: Vector3) -> void:
	punti[nome] = p
