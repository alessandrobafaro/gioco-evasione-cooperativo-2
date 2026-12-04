extends Node
## Fotografie dei personaggi, da guardare a occhio: strumenti/foto.sh res://test/personaggi/foto_personaggi.tscn [-- tavole]
## Tavole (senza argomenti le fa tutte):
##   fila         tutti gli aspetti in fila, fermi, di fronte e di tre quarti (foto/personaggi_fila_*.png)
##   anim:<nome>  un'animazione in 6 istanti su quattro corporature (foto/personaggi_anim_<nome>.png); anim:tutte
##   giunture     gomiti, ginocchia e spalle da vicino nelle pose estreme (foto/personaggi_giunture_*.png)
##   mano         un attrezzo finto attaccato a mano() in alcune pose (foto/personaggi_mano.png)
##   portato      chi porta e chi è portato (foto/personaggi_portato.png)
## Le immagini vanno in res://foto/ (fuori dal repository).

const SCENA := preload("res://scene/personaggio.tscn")
const CORPORATURE := ["M1_Rosso_Propri", "M1_Giallo_Propri", "M1_Azzurro_Propri", "M5_Agente_01"]

var _vista: SubViewport
var _mondo: Node3D
var _cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		args = ["fila", "anim:tutte", "giunture", "mano", "portato"]
	_prepara()
	for a in args:
		if a == "fila":
			await _fila()
		elif a == "anim:tutte":
			for n in Personaggio.ANIMAZIONI:
				await _tavola_animazione(n, CORPORATURE)
		elif a.begins_with("anim:"):
			await _tavola_animazione(a.substr(5), CORPORATURE)
		elif a.begins_with("posa:"):
			# posa:<animazione>:<tempo>:<aspetti separati da virgola>:<azimut>
			var p := a.split(":")
			await _posa(p[1], float(p[2]), p[3].split(","), float(p[4]) if p.size() > 4 else 30.0,
				float(p[5]) if p.size() > 5 else 0.9, float(p[6]) if p.size() > 6 else 0.0)
		elif a.begins_with("rassegna:"):
			# rassegna:<aspetto>: tutte le animazioni, una riga ciascuna, sei per immagine
			var lista: Array = Personaggio.ANIMAZIONI.duplicate()
			var n := 0
			while not lista.is_empty():
				await _rassegna(a.substr(9), lista.slice(0, 6), n)
				lista = lista.slice(6)
				n += 1
		elif a == "giunture":
			await _giunture()
		elif a == "mano":
			await _mano()
		elif a == "portato":
			await _portato()
	get_tree().quit()


func _prepara() -> void:
	_vista = SubViewport.new()
	_vista.size = Vector2i(2400, 1350)
	_vista.msaa_3d = Viewport.MSAA_4X
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vista)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.86, 0.89, 0.91)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.78)
	env.environment.ambient_light_energy = 0.9
	_vista.add_child(env)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-50, -35, 0)
	sole.light_energy = 1.1
	sole.shadow_enabled = true
	_vista.add_child(sole)
	var terra := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	terra.mesh = pm
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.78, 0.76, 0.7)
	terra.material_override = tm
	_vista.add_child(terra)
	_cam = Camera3D.new()
	_vista.add_child(_cam)
	_mondo = Node3D.new()
	_vista.add_child(_mondo)


func _svuota() -> void:
	for c in _mondo.get_children():
		_mondo.remove_child(c)
		c.free()


func _personaggio(aspetto: String, pos: Vector3, dir_gradi: float = 0.0) -> Personaggio:
	var p: Personaggio = SCENA.instantiate()
	p.imposta_aspetto(aspetto)
	p.position = pos
	p.rotation_degrees.y = dir_gradi
	_mondo.add_child(p)
	return p


## Ferma il personaggio nell'animazione nome al tempo t (in secondi del ciclo del riferimento, scala 1).
func _ferma(p: Personaggio, nome: String, t: float) -> void:
	var a := p.animatore()
	a.play(nome, 0.0)
	a.seek(t, true)
	a.pause()


func _etichetta(testo: String, pos: Vector3, grande := 1.0) -> void:
	var l := Label3D.new()
	l.text = testo
	l.position = pos
	l.pixel_size = 0.0022 * grande
	l.font_size = 48
	l.outline_size = 8
	l.modulate = Color(0.1, 0.1, 0.12)
	l.outline_modulate = Color(1, 1, 1, 0.8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	_mondo.add_child(l)


func _inquadra(centro: Vector3, distanza: float, azimut: float, quota: float, fov := 30.0) -> void:
	var a := deg_to_rad(azimut)
	var q := deg_to_rad(quota)
	# azimut 0 = da davanti (i personaggi guardano verso -Z), cresce girando verso la loro destra (+X)
	var dir := Vector3(sin(a) * cos(q), sin(q), -cos(a) * cos(q))
	_cam.fov = fov
	_cam.position = centro + dir * distanza
	_cam.look_at(centro, Vector3.UP)


func _salva(nome: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := _vista.get_texture().get_image()
	img.save_png("res://foto/%s.png" % nome)
	print("foto: ", nome)


# ---------------------------------------------------------------- tavole
func _fila() -> void:
	var gruppi := [Personaggio.ASPETTI.slice(0, 20), Personaggio.ASPETTI.slice(20)]
	for g in gruppi.size():
		for vista in [["fronte", 0.0], ["tre_quarti", 35.0]]:
			_svuota()
			var lista: Array = gruppi[g]
			var per_riga := 10 if lista.size() <= 20 else 13
			var righe := ceili(lista.size() / float(per_riga))
			for i in lista.size():
				var r := i / per_riga
				var c := i % per_riga
				var x := -(c - (per_riga - 1) / 2.0) * 0.95
				var z := (r - (righe - 1) / 2.0) * 3.0
				var p := _personaggio(lista[i], Vector3(x, 0, z), -vista[1])
				_ferma(p, "fermo", 0.0)
				_etichetta(String(lista[i]).replace("_", " "), Vector3(x, 2.12, z), 0.55)
			_inquadra(Vector3(0, 0.9, 0.4), 11.5 + righe * 1.5, 0.0, 20.0 if righe > 1 else 6.0)
			await _salva("personaggi_fila_%d_%s" % [g + 1, vista[0]])


func _tavola_animazione(nome: String, aspetti: Array, az := -1.0) -> void:
	# una striscia per corporatura, vista di lato con la camera ortogonale, poi le strisce una sotto l'altra
	var lib := Personaggio.libreria()
	var anim := lib.get_animation(nome)
	var durata := anim.length
	var istanti := 6
	var passo := 1.5
	var quota := 8.0
	if nome in ["sdraiato", "a_terra", "dorme", "portato"]:
		istanti = 4
		passo = 2.4
		quota = 28.0
	if az < 0.0:
		az = 90.0
		if nome in ["interagisci", "raccogli", "pugno", "colpo_con_attrezzo", "lavora_in_piedi", "parla", "guarda", "perquisito",
				"perquisisce", "mangia_seduto", "scrivi_seduto", "spingi_fermo", "porta_in_braccio_fermo", "in_guardia", "fermo",
				"accovacciato", "seduto"]:
			az = 50.0
		if nome in ["sdraiato", "a_terra", "dorme", "cade"]:
			az = 90.0
	var w := 2400
	var h := 560
	var tavola := Image.create(w, h * aspetti.size() + 70, false, Image.FORMAT_RGBA8)
	tavola.fill(Color(0.86, 0.89, 0.91))
	_vista.size = Vector2i(w, h)
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 2.45
	for r in aspetti.size():
		_svuota()
		for c in istanti:
			var t := durata * c / float(istanti if anim.loop_mode != Animation.LOOP_NONE else istanti - 1)
			var x := -(c - (istanti - 1) / 2.0) * passo
			var p := _personaggio(aspetti[r], Vector3(x, 0, 0), az)
			_ferma(p, nome, t)
			_attrezzi_scena(p, nome, t)
			_etichetta("%s  %.2f s" % [nome if c == 0 else "", t], Vector3(x, 2.08, 0), 0.75)
		_cam.position = Vector3(0, 1.0 + 6.0 * sin(deg_to_rad(quota)), -6.0 * cos(deg_to_rad(quota)))
		_cam.look_at(Vector3(0, 1.0, 0), Vector3.UP)
		for f in 3:
			await RenderingServer.frame_post_draw
		var img := _vista.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		tavola.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(0, r * h))
	tavola.save_png("res://foto/personaggi_anim_%s.png" % nome)
	print("foto: personaggi_anim_", nome)
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	_vista.size = Vector2i(2400, 1350)


func _rassegna(aspetto: String, nomi: Array, n: int) -> void:
	var w := 2000
	var h := 380
	var tavola := Image.create(w, h * nomi.size(), false, Image.FORMAT_RGBA8)
	_vista.size = Vector2i(w, h)
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 2.3
	for r in nomi.size():
		_svuota()
		var anim := Personaggio.libreria().get_animation(nomi[r])
		var stesi: bool = nomi[r] in ["sdraiato", "a_terra", "dorme", "portato"]
		var istanti := 4 if stesi else 6
		var passo := 2.6 if stesi else 1.5
		for c in istanti:
			var t := anim.length * c / float(istanti if anim.loop_mode != Animation.LOOP_NONE else istanti - 1)
			var x := -(c - (istanti - 1) / 2.0) * passo
			var p := _personaggio(aspetto, Vector3(x, 0, 0), 90.0 if not nomi[r] in ["parla", "guarda", "perquisito", "interagisci", "pugno"] else 50.0)
			_ferma(p, nomi[r], t)
			_attrezzi_scena(p, nomi[r], t)
			_etichetta("%s  %.2f" % [nomi[r] if c == 0 else "", t], Vector3(x, 2.0, 0), 0.9)
		var q := 30.0 if stesi else 6.0
		_cam.position = Vector3(0, 1.0 + 6.0 * sin(deg_to_rad(q)), -6.0 * cos(deg_to_rad(q)))
		_cam.look_at(Vector3(0, 1.0, 0), Vector3.UP)
		for f in 3:
			await RenderingServer.frame_post_draw
		var img := _vista.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		tavola.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(0, r * h))
	tavola.save_png("res://foto/personaggi_rassegna_%d.png" % n)
	print("foto: personaggi_rassegna_%d" % n)
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	_vista.size = Vector2i(2400, 1350)


func _posa(nome: String, t: float, aspetti: Array, az: float, quota := 0.9, distanza := 0.0) -> void:
	_svuota()
	for i in aspetti.size():
		var x := -(i - (aspetti.size() - 1) / 2.0) * 1.2
		var p := _personaggio(aspetti[i], Vector3(x, 0, 0), -az)
		_ferma(p, nome, t)
	_inquadra(Vector3(0, quota, 0), distanza if distanza > 0.0 else 3.2 + aspetti.size() * 1.1, 0.0, 10.0)
	await _salva("personaggi_posa_%s_%d" % [nome, int(az)])


func _giunture() -> void:
	# per ogni posa estrema: tre corporature da vicino, ognuna da tre lati (una cella per vista)
	var casi := [["seduto", 0.0], ["accovacciato", 0.0], ["pugno", 0.33], ["a_terra", 0.0], ["colpo_con_attrezzo", 0.42],
		["raccogli", 0.6], ["sali_scala_a_pioli", 0.3], ["porta_in_braccio_fermo", 0.0], ["cammina", 0.2], ["corri", 0.1]]
	var aspetti := ["M1_Rosso_Medico", "M1_Azzurro_Propri", "M5_Agente_01"]
	var lato := 700
	_vista.size = Vector2i(lato, lato)
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	for caso in casi:
		var tavola := Image.create(lato * 3, lato * aspetti.size(), false, Image.FORMAT_RGBA8)
		for i in aspetti.size():
			for v in 3:
				_svuota()
				var az: float = [30.0, 100.0, 210.0][v]
				var p := _personaggio(aspetti[i], Vector3.ZERO, -az)
				_ferma(p, caso[0], caso[1])
				_attrezzi_scena(p, caso[0], caso[1])
				var stesi: bool = caso[0] in ["a_terra", "sdraiato", "dorme"]
				var centro := Vector3(0, 0.3, 0) if stesi else Vector3(0, 0.95 if caso[0] != "accovacciato" else 0.6, 0)
				if stesi:
					centro = p.to_global(Vector3(0, 0.25, 0.35))
				_cam.size = 1.9 if not stesi else 2.2
				var dir := Vector3(0, 0.35 if not stesi else 0.9, -1).normalized()
				_cam.position = centro + dir * 6.0
				_cam.look_at(centro, Vector3.UP)
				for f in 3:
					await RenderingServer.frame_post_draw
				var img := _vista.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				tavola.blit_rect(img, Rect2i(0, 0, lato, lato), Vector2i(v * lato, i * lato))
		tavola.save_png("res://foto/personaggi_giunture_%s.png" % caso[0])
		print("foto: personaggi_giunture_", caso[0])
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	_vista.size = Vector2i(2400, 1350)


func _scatola(padre: Node3D, dim: Vector3, centro: Vector3, colore: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = dim
	m.mesh = b
	m.position = centro
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colore
	m.material_override = mat
	padre.add_child(m)


## Gli oggetti con cui il personaggio lavora, per capire la posa: sgabello, tavolo, banco, scala, letto.
## Nel riferimento del personaggio (davanti -Z), quindi girano con lui.
func _attrezzi_scena(p: Personaggio, nome: String, t: float) -> void:
	var u := p.scala()
	# le misure delle pose sono quelle del personaggio a scala 1: nel mondo valgono per la statura delle persone
	var statura := Personaggio.SCALA_PERSONE
	var attrezzi := Node3D.new()
	attrezzi.scale = Vector3.ONE * statura
	p.add_child(attrezzi)
	var legno := Color(0.62, 0.46, 0.3)
	var grigio := Color(0.55, 0.58, 0.6)
	# il sedile delle pose scala con le gambe (Personaggio.SEDILE × scala); il tavolo sta 30 cm veri più su (per la
	# scala delle altezze), con il bordo a 29 cm davanti; il banco di «lavora_in_piedi» è a 0,88 m per tutti (Mani
	# porta le mani lì)
	var sedile := Personaggio.SEDILE * u
	var altezze := Mondo.SCALA_ALTEZZE / statura
	if nome in ["seduto", "mangia_seduto", "scrivi_seduto"]:
		_scatola(attrezzi, Vector3(0.42, sedile, 0.4), Vector3(0, sedile * 0.5, 0.04), grigio)
	if nome in ["mangia_seduto", "scrivi_seduto"]:
		_scatola(attrezzi, Vector3(0.9, 0.04, 0.5), Vector3(0, sedile + 0.30 * altezze - 0.02, -0.54), legno)
	if nome == "lavora_in_piedi":
		_scatola(attrezzi, Vector3(1.0, 0.06, 0.5), Vector3(0, 0.88 - 0.03, -0.54), legno)
	if nome in ["sdraiato", "dorme"]:
		p.position.y = 0.45 * statura
		_scatola(attrezzi, Vector3(0.85, 0.45, 1.95), Vector3(0, -0.225, 0.12), Color(0.85, 0.85, 0.8))
	if nome == "sali_scala_a_pioli":
		for lato in [-1, 1]:
			_scatola(attrezzi, Vector3(0.05, 3.2, 0.05), Vector3(0.24 * lato, 1.2, -0.30), legno)
		var v := 0.43
		for k in range(-2, 9):
			var y := fposmod(1.69 - v * t, 0.29) + 0.29 * (k - 1)
			_scatola(attrezzi, Vector3(0.48, 0.035, 0.035), Vector3(0, y * u, -0.30), legno)


func _attrezzo() -> Node3D:
	# un martello finto: manico lungo +Y con l'impugnatura nell'origine, testa rossa in cima, faccia verso -Z
	var n := Node3D.new()
	var manico := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.015
	cm.bottom_radius = 0.015
	cm.height = 0.36
	manico.mesh = cm
	manico.position = Vector3(0, 0.1, 0)
	n.add_child(manico)
	var testa := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, 0.14)
	testa.mesh = bm
	testa.position = Vector3(0, 0.27, -0.03)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.15, 0.1)
	testa.material_override = mat
	n.add_child(testa)
	return n


func _mano() -> void:
	_svuota()
	var casi := [["fermo", 0.0], ["colpo_con_attrezzo", 0.42], ["colpo_con_attrezzo", 0.58], ["pugno", 0.33], ["cammina", 0.2], ["interagisci", 0.45]]
	for i in casi.size():
		var x := -(i - (casi.size() - 1) / 2.0) * 1.3
		var p := _personaggio("M1_Giallo_Lavorante", Vector3(x, 0, 0), -60.0)
		_ferma(p, casi[i][0], casi[i][1])
		p.mano().add_child(_attrezzo())
		_etichetta("%s %.2f" % casi[i], Vector3(x, 2.1, 0), 0.6)
	_inquadra(Vector3(0, 1.0, 0), 9.5, 0.0, 10.0)
	await _salva("personaggi_mano")


func _portato() -> void:
	_svuota()
	var coppie := [["M1_Rosso_Propri", "M2_Agente"], ["M1_Giallo_Propri", "M5_Agente_01"], ["M1_Azzurro_Propri", "M4_Detenuto_06"]]
	for i in coppie.size():
		var x := -(i - 1) * 2.0
		var chi := _personaggio(coppie[i][0], Vector3(x, 0, 0), -30.0)
		_ferma(chi, "porta_in_braccio", 0.2)
		var p := _personaggio(coppie[i][1], Vector3.ZERO)
		_ferma(p, "portato", 0.0)
		await get_tree().process_frame
		p.global_transform = chi.punto_portato().global_transform
	_inquadra(Vector3(0, 1.0, 0), 9.0, 0.0, 12.0)
	await _salva("personaggi_portato")
