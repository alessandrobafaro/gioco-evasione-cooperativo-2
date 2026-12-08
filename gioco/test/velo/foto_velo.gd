extends Node
## Fotografie delle stanze in cui non si è (src/edificio/velo_stanze.gd), da guardare a occhio: la partita vera senza
## rete, con una telecamera ortogonale tutta mia (imbardata 45°, 50° sopra l'orizzonte), i piani di sopra nascosti
## (cull_mask della mia telecamera, con Visibilita spenta) e i muri, le porte e gli arredi del mio piano tagliati alla
## quota della vista isometrica (Mondo.TAGLIO_ISOMETRICA) con copie dei materiali di Edificio e Arredi a cui aggiungo
## un `discard` sopra il taglio. Niente di questo tocca il gioco: lo fa solo questo strumento.
## Per ogni vista la simulazione parte 25 minuti prima dell'ora (seme 3) e corre a salti fino all'ora; poi si ferma
## e si scatta due volte: senza velo (<vista>_senza.png: si vede chi c'è dappertutto) e con il velo (<vista>.png).
## Per ogni foto scrive quanti corpi si disegnano e in che stanze, e se qualcuno si disegna fuori dalla mia stanza
## senza essere sulla sua soglia, in una stanza che guardo da una grata (o sulle sue soglie) o un'eccezione (non deve
## succedere). Controlla anche INSTANCE_CUSTOM dei veli, che le prove senza schermo non possono leggere.
## Uso: strumenti/foto.sh res://test/velo/foto_velo.tscn [-- --solo mensa]
##      (Forward+: strumenti/foto.sh --rendering-method forward_plus --rendering-driver vulkan res://test/velo/foto_velo.tscn)
## Le foto: foto/velo_<vista>.png e foto/velo_<vista>_senza.png.

const Velo := preload("res://src/edificio/velo_stanze.gd")
const Visibilita := preload("res://src/edificio/visibilita.gd")

const VISTE := [
	# nome, ora, piano, x, y del mio personaggio (A), gradi di pianta verso cui guarda, metri inquadrati in altezza
	["cella", "09:15", "pt", 25.25, 2.2, 90.0, 22.0],
	["sala_comune", "09:20", "pt", 27.0, 6.0, 0.0, 26.0],
	["sotterraneo", "09:15", "s", 7.5, 21.0, 0.0, 24.0],
	["cortile", "10:45", "pt", 24.0, 22.0, 0.0, 30.0],
	["corridoio", "12:05", "pt", 11.8, 20.0, 90.0, 24.0],
	["mensa", "12:35", "pt", 7.0, 17.5, 180.0, 24.0],
]
## A metà della dissolvenza: alla fine della vista della mensa esco dal cancello nel corridoio dell'Ala B (a piedi, non
## un salto) e si scatta quando il velo è andato avanti di META_DISSOLVENZA secondi.
const META_DISSOLVENZA := 0.12
const IMBARDATA := 45.0
const ELEVAZIONE := 50.0
const DISTANZA := 40.0
const RISCALDA := 25           # minuti di simulazione prima dell'ora della vista

var cam: Camera3D
var partita: Node
var velo: Node
var pop: Node
var io: Giocatore
var _tagli := {}               # materiale originale → copia con il taglio
var _shader_tagliati := {}     # Shader originale → Shader con il taglio
var _materiali_taglio: Array[ShaderMaterial] = []
var _nascosti_sopra: Array = []   # [nodo, layers di prima]: tutto sopra il taglio
var problemi := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var solo := ""
	if a.has("--solo") and a.find("--solo") + 1 < a.size():
		solo = a[a.find("--solo") + 1]
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	Sim.usa_thread = false
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.5
	cam.far = 200.0
	add_child(cam)
	for k in 30:
		await get_tree().process_frame
	velo = Gioco.velo
	pop = partita.get_node("Popolazione")
	io = partita.get_node("Giocatori/A")
	io.set_physics_process(false)
	Gioco.sguardo.set_process(false)
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	for c in partita.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var vis: Node = Gioco.edificio().get_node("Visibilita")
	vis.set("attiva", false)
	vis.set_process(false)
	get_viewport().use_occlusion_culling = false
	cam.make_current()
	_prepara_taglio()
	print("renderer: %s" % RenderingServer.get_current_rendering_method())
	for v in VISTE:
		if solo != "" and v[0] != solo:
			continue
		await _vista(v)
	print("")
	print("foto_velo: " + ("nessun corpo disegnato fuori posto" if problemi == 0 else "%d problemi" % problemi))
	get_tree().quit()


func _vista(v: Array) -> void:
	var nome: String = v[0]
	var piano: String = v[2]
	# la simulazione: dall'ora meno RISCALDA minuti fino all'ora
	var hm := String(v[1]).split(":")
	var minuti := int(hm[0]) * 60 + int(hm[1])
	var da := minuti - RISCALDA
	Sim.avvia(3, {"ora": "%02d:%02d" % [da / 60, da % 60]})
	Sim.attiva = false
	while fmod(Sim.minuto(), 1440.0) < float(minuti):
		Sim.avanza_subito(10.0)
		await get_tree().process_frame
	# io, la telecamera, il taglio
	io.teletrasporta(Mondo.a_mondo(piano, v[3], v[4]), Mondo.rot_y(v[5]))
	var bersaglio := Mondo.a_mondo(piano, v[3], v[4], 1.0)
	cam.rotation = Vector3(deg_to_rad(-ELEVAZIONE), deg_to_rad(IMBARDATA), 0.0)
	cam.size = v[6]
	# le lampade accese sono le più vicine alla telecamera: si scelgono con la telecamera dove sto io, poi si ferma
	# Edificio e la telecamera va al suo posto
	var ed := Gioco.edificio()
	ed.set_process(true)
	cam.position = bersaglio
	for k in 3:
		await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	ed.set_process(false)
	cam.position = bersaglio + cam.global_transform.basis.z * DISTANZA
	_taglia(piano)
	pop.call("salta")
	velo.attivo = false
	await _aspetta()
	await _scatta("velo_%s_senza" % nome, piano)
	velo.attivo = true
	velo.aggiorna_subito()
	await _aspetta()
	print("%s alle %s: io in %s (%s)" % [nome, Sim.ora(), velo.stanza_mia(), velo.nome_stanza(velo.stanza_mia())])
	_controlla_custom(piano)
	await _scatta("velo_%s" % nome, piano)
	if nome == "mensa":
		await _dissolvenza(piano)


## Dalla mensa al corridoio dell'Ala B per il cancello (pt:73, x = 10,6): il velo si ferma a metà (il suo _process
## spento, un passo a mano di META_DISSOLVENZA secondi) e si scatta.
func _dissolvenza(piano: String) -> void:
	io.teletrasporta(Mondo.a_mondo(piano, 10.0, 15.9), Mondo.rot_y(0.0))
	await _aspetta()
	velo.set_process(false)
	io.teletrasporta(Mondo.a_mondo(piano, 11.4, 15.9), Mondo.rot_y(0.0))
	await get_tree().process_frame
	velo.call("_process", 0.0001)               # la stanza cambia (non è un salto: 1,4 m); dt 0 farebbe tutto subito
	velo.call("_process", META_DISSOLVENZA)
	print("dissolvenza: io in %s; mensa %.2f, corridoio %.2f (pieno %.2f)" % [velo.stanza_mia(), velo.opacita("pt:mensa"),
		velo.opacita("pt:corr_b"), Velo.OPACITA])
	await _scatta("velo_dissolvenza", piano)
	velo.set_process(true)


func _aspetta() -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 1200:
		await get_tree().process_frame


func _scatta(file: String, piano: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://foto/%s.png" % file)
	# chi si disegna, e dove
	var stanze := {}
	var fuori := []
	var nascosti := 0
	for p in Sim.persone:
		var c: Node3D = pop.call("corpo", int(p["id"]))
		if c == null or not c.visible:
			continue
		if not _disegnato(c):
			nascosti += 1
			continue
		var pc := Mondo.piano_di(c.position.y)
		if not velo.attivo and pc != piano:
			continue
		var k: String = velo.stanza_in(pc, c.position.x, c.position.z)
		stanze[k] = int(stanze.get(k, 0)) + 1
		if velo.attivo and k != velo.stanza_mia():
			var perche: String = velo.eccezione(int(p["id"]))
			var soglia := _soglia_di(pc, Vector2(c.position.x, c.position.z))
			var riga := "%s %s in %s (%.1f, %.1f): " % [p.get("codice", ""), p.get("nome", ""), k, c.position.x, c.position.z]
			if perche != "":
				print("    fuori dalla mia stanza, eccezione «%s»: %s" % [perche, riga])
			elif velo.rivelata(k) and pc == velo.piano_mio():
				print("    fuori dalla mia stanza, in una stanza che guardo dalla grata %s: %s" % [velo.grata_di(k), riga])
			elif soglia != "":
				print("    fuori dalla mia stanza, sulla soglia del passaggio %s: %s" % [soglia, riga])
			else:
				fuori.append(riga)
	print("foto %s.png: si disegnano %s; non disegnati %d" % [file, stanze, nascosti])
	for f in fuori:
		print("    PROBLEMA: si disegna fuori dalla mia stanza, non sulla soglia, senza eccezione: %s" % f)
		problemi += 1


## (controllo indipendente da velo_stanze.gd) Il passaggio di piante.json (porta, cancello, varco…) della mia stanza,
## o di una che guardo da una grata (sul mio piano), sulla cui soglia sta il punto: entro 0,6 m oltre il filo del muro e
## 15 cm oltre i lati del vano. "" se nessuno.
func _soglia_di(piano: String, q: Vector2) -> String:
	var aperture: Array = Mondo.pianta(piano).get("aperture", [])
	for i in aperture.size():
		var ap: Dictionary = aperture[i]
		if not String(ap.get("k", "")) in ["d", "bd", "g", "r", "o"]:
			continue
		var t := float(ap.get("t", 0.2))
		var lungo := q.x if ap["ax"] == "h" else q.y
		var attraverso := q.y if ap["ax"] == "h" else q.x
		if lungo < float(ap["a"]) - 0.15 or lungo > float(ap["b"]) + 0.15 or absf(attraverso - float(ap["c"])) > t * 0.5 + 0.6:
			continue
		var m := (float(ap["a"]) + float(ap["b"])) * 0.5
		var d := t * 0.5 + 0.15
		var lati := [Vector2(m, float(ap["c"]) - d), Vector2(m, float(ap["c"]) + d)] if ap["ax"] == "h" \
				else [Vector2(float(ap["c"]) - d, m), Vector2(float(ap["c"]) + d, m)]
		for l: Vector2 in lati:
			var k: String = velo.stanza_in(piano, l.x, l.y)
			if k == velo.stanza_mia() or (piano == velo.piano_mio() and velo.rivelata(k)):
				return "%s:%d (%s)" % [piano, i, ap["k"]]
	return ""


## Il corpo si disegna con la mia telecamera?
func _disegnato(n: Node) -> bool:
	for gi: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		if gi.is_visible_in_tree() and (gi.layers & cam.cull_mask) != 0:
			return true
	return false


## Con uno schermo vero il MultiMesh tiene i valori: 0 per la mia stanza, 1 per le altre.
func _controlla_custom(piano: String) -> void:
	var mmi: MultiMeshInstance3D = velo.veli(piano)
	if mmi == null:
		print("    nessun MultiMesh per il piano %s" % piano)
		problemi += 1
		return
	var sbagliati := 0
	var pezzi: Array = velo.pezzi_velo(piano)
	for i in pezzi.size():
		var k: String = pezzi[i][0]
		var atteso := 0.0 if k == velo.stanza_mia() or velo.rivelata(k) or (k.begins_with("vuoto:") and (pezzi[i][1] as Rect2).has_point(Vector2(io.global_position.x, io.global_position.z))) else 1.0
		if not is_equal_approx(mmi.multimesh.get_instance_custom_data(i).r, atteso):
			sbagliati += 1
	print("    INSTANCE_CUSTOM dei %d pezzi del piano %s: %s" % [pezzi.size(), piano, "giusti" if sbagliati == 0 else "%d sbagliati" % sbagliati])
	if sbagliati > 0:
		problemi += 1


# =====================================================================================================================
# Il taglio (solo per queste foto)
# =====================================================================================================================

## Una volta: a ogni GeometryInstance3D di Edificio e Arredi dà copie dei suoi materiali con il taglio.
func _prepara_taglio() -> void:
	var fatti := 0
	var saltati := {}
	for radice: Node in [Gioco.edificio(), Gioco.arredi()]:
		if radice == null:
			continue
		for gi: GeometryInstance3D in radice.find_children("*", "GeometryInstance3D", true, false):
			if gi is MeshInstance3D and (gi as MeshInstance3D).mesh:
				var mi := gi as MeshInstance3D
				if mi.material_override:
					mi.material_override = _con_taglio(mi.material_override, saltati)
					fatti += 1
				else:
					for s in mi.mesh.get_surface_count():
						var m := mi.get_active_material(s)
						if m:
							mi.set_surface_override_material(s, _con_taglio(m, saltati))
							fatti += 1
			elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh and (gi as MultiMeshInstance3D).multimesh.mesh:
				var mm := gi as MultiMeshInstance3D
				if mm.material_override:
					mm.material_override = _con_taglio(mm.material_override, saltati)
					fatti += 1
				else:
					var mesh: Mesh = mm.multimesh.mesh.duplicate()
					for s in mesh.get_surface_count():
						var m := mesh.surface_get_material(s)
						if m:
							mesh.surface_set_material(s, _con_taglio(m, saltati))
							fatti += 1
					mm.multimesh = mm.multimesh.duplicate()
					mm.multimesh.mesh = mesh
	print("taglio: %d superfici con il taglio, %d shader, %d materiali senza (%s)" % [fatti, _shader_tagliati.size(), saltati.size(), saltati.keys().slice(0, 6)])


func _con_taglio(m: Material, saltati: Dictionary) -> Material:
	if _tagli.has(m):
		return _tagli[m]
	var sm := m as ShaderMaterial
	if sm == null or sm.shader == null:
		saltati[m.get_class() + ":" + m.resource_name] = true
		_tagli[m] = m
		return m
	if not _shader_tagliati.has(sm.shader):
		var sh := Shader.new()
		sh.code = _codice_con_taglio(sm.shader.code)
		_shader_tagliati[sm.shader] = sh
	var copia := sm.duplicate() as ShaderMaterial
	copia.shader = _shader_tagliati[sm.shader]
	copia.set_shader_parameter("taglio_y", 100000.0)
	_tagli[m] = copia
	_materiali_taglio.append(copia)
	return copia


## Il codice dello shader con un `discard` sopra la quota taglio_y (del mondo) e senza togliere le facce di dietro.
static func _codice_con_taglio(codice: String) -> String:
	var c := codice
	var i := c.find("render_mode")
	if i >= 0:
		var fine := c.find(";", i)
		if not c.substr(i, fine - i).contains("cull_disabled"):
			c = c.substr(0, fine) + ", cull_disabled" + c.substr(fine)
	else:
		c = c.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;")
	c = c.replace("shader_type spatial;", "shader_type spatial;\nuniform float taglio_y = 100000.0;\nvarying float taglio_mondo_y;")
	var calcolo := "\n\ttaglio_mondo_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;"
	if c.contains("void vertex() {"):
		c = c.replace("void vertex() {", "void vertex() {" + calcolo)
	else:
		c += "\nvoid vertex() {" + calcolo + "\n}\n"
	c = c.replace("void fragment() {", "void fragment() {\n\tif (taglio_mondo_y > taglio_y) {\n\t\tdiscard;\n\t}")
	return c


## Il taglio alla quota del piano: i materiali tagliati, la cull_mask della mia telecamera (i piani di sopra no).
func _taglia(piano: String) -> void:
	var y := float(Mondo.QUOTA[piano]) + Mondo.TAGLIO_ISOMETRICA
	for m in _materiali_taglio:
		m.set_shader_parameter("taglio_y", y)
	var maschera := (1 << 10) - 1          # gli strati 1–10: giocatori, oggetti delle regole, strada…
	for q: String in Visibilita.PIANI:
		maschera |= Visibilita.STRUTTURA[q] | Visibilita.CONTENUTO[q]
		if q == piano:
			break
	cam.cull_mask = maschera | Velo.STRATO_VELI
