extends SceneTree
## Tutti gli aspetti in fila, fermi e di fronte, fra una porta di cella (A3) e un tavolo della mensa con i suoi
## sgabelli (C1), alla misura che hanno in gioco: le persone a Mondo.SCALA_PERSONE, porta e tavolo alti
## Mondo.SCALA_ALTEZZE volte il vero (come li mettono muri.gd e arredi.gd), con lo stile, la luce e le ombre del gioco.
## Dodici aspetti per foto, nell'ordine di Personaggio.ASPETTI; sotto i piedi il pavimento a quadri da 50 cm.
## Uso: strumenti/foto.sh -s res://test/personaggi/foto_fila.gd [-- --prefisso dopo_]
## Le immagini vanno in res://foto/fila_<prefisso><n>.png (fuori dal repository).

const PER_FOTO := 12
const PASSO := 0.82


func _initialize() -> void:
	_foto.call_deferred()


func _foto() -> void:
	var a := OS.get_cmdline_user_args()
	var prefisso := ""
	for i in a.size():
		if a[i] == "--prefisso" and i + 1 < a.size():
			prefisso = a[i + 1]
	var stile: Node = root.get_node("Stile")
	var vista := SubViewport.new()
	vista.size = Vector2i(2560, 1000)
	vista.msaa_3d = root.msaa_3d
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vista)
	var mondo := Node3D.new()
	mondo.name = "Mondo3D"
	vista.add_child(mondo)
	mondo.add_child(stile.ambiente())
	mondo.add_child(stile.sole())
	var largo := PASSO * PER_FOTO + 3.6
	for x in range(-int(largo), int(largo) + 1):
		for z in range(-4, 4):
			var q := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(0.5, 0.5)
			q.mesh = pm
			q.position = Vector3(x * 0.5 + 0.25, 0.0, z * 0.5 + 0.25)
			q.material_override = stile.materiale_palette("pavimento" if (x + z) % 2 == 0 else "intonaco")
			mondo.add_child(q)
	var k := Mondo.SCALA_ALTEZZE
	var x0 := -PASSO * (PER_FOTO - 1) / 2.0
	var porta: Node3D = stile.modello("A3-porta-cella")
	porta.scale = Vector3(1.0, k, 1.0)
	porta.position = Vector3(x0 - 1.05, 0.0, -0.2)
	mondo.add_child(porta)
	var tavolo: Node3D = stile.modello("C1-tavolo-mensa")
	tavolo.scale = Vector3(1.0, k, 1.0)
	tavolo.position = Vector3(-x0 + 1.35, 0.0, -0.2)
	mondo.add_child(tavolo)
	var cam := Camera3D.new()
	cam.fov = 25
	mondo.add_child(cam)
	cam.position = Vector3(0.3, 1.6, 12.2)
	cam.look_at(Vector3(0.3, 0.8, 0.0))
	cam.make_current()
	var fatte := 0
	var aspetti: Array = Personaggio.ASPETTI
	for g in ceili(aspetti.size() / float(PER_FOTO)):
		var qui: Array[Node3D] = []
		for i in PER_FOTO:
			var n := g * PER_FOTO + i
			if n >= aspetti.size():
				break
			var p := Personaggio.new()
			p.aspetto = aspetti[n]
			p.position = Vector3(x0 + i * PASSO, 0.0, 0.0)
			p.rotation.y = PI          # il davanti è -Z: così guarda la telecamera
			mondo.add_child(p)
			qui.append(p)
			var l := Label3D.new()
			l.text = String(aspetti[n]).replace("_", " ").replace("Detenuto ", "D").replace("Agente ", "A")
			l.font_size = 40
			l.pixel_size = 0.0018
			l.outline_size = 8
			l.modulate = Color(0.08, 0.08, 0.1)
			l.outline_modulate = Color(1, 1, 1, 0.85)
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.position = Vector3(x0 + i * PASSO, p.altezza() + 0.12, 0.0)
			mondo.add_child(l)
			qui.append(l)
		for f in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		vista.get_texture().get_image().save_png("res://foto/fila_%s%d.png" % [prefisso, g + 1])
		fatte += 1
		for c in qui:
			c.queue_free()
		await process_frame
	print("foto_fila: %d foto" % fatte)
	quit(0 if fatte > 0 else 1)
