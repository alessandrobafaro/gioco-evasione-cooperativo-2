extends Node3D
## Quanto costa lo stile: tutti i 131 modelli più 60 personaggi in una griglia, 16 lampade e il sole, visti da una
## telecamera che li ha quasi tutti in quadro. Si fa girare una volta per modo e si confrontano i tempi.
##   ... costo.tscn -- importati          materiali importati (StandardMaterial3D), niente contorno
##   ... costo.tscn -- cartone            materiali di Stile, niente contorno
##   ... costo.tscn -- cartone+contorni   come nel gioco
##   ... costo.tscn -- guscio             materiali di Stile + contorno col guscio rovesciato (l'alternativa scartata)
## Scrive una riga in foto/stile/costo.txt e una foto in foto/stile/costo-<modo>.png.

const FOTOGRAMMI := 150

var _modo := "cartone+contorni"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_modo = a
	get_window().size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto/stile"))
	# ambiente
	if _modo == "importati":
		var we := WorldEnvironment.new()
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("#DCE2E6")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color.WHITE
		env.ambient_light_energy = 0.56
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		we.environment = env
		add_child(we)
	else:
		var we := Stile.ambiente()
		add_child(we)
		if _modo != "cartone+contorni":
			we.get_node("Contorni").visible = false
	add_child(Stile.sole())
	# modelli
	var nomi: Array[String] = []
	for f in DirAccess.get_files_at("res://modelli"):
		if f.ends_with(".glb"):
			nomi.append(f.get_basename())
	nomi.sort()
	var t0 := Time.get_ticks_usec()
	var applica_us := 0
	var i := 0
	for n in nomi:
		var m: Node3D = (load("res://modelli/%s.glb" % n) as PackedScene).instantiate()
		_metti(m, i)
		i += 1
		var ta := Time.get_ticks_usec()
		if _modo != "importati":
			Stile.applica(m)
		applica_us += Time.get_ticks_usec() - ta
	# 60 personaggi (i 27 corpi dei modelli M1, M2, M3, a giro)
	var corpi: Array[MeshInstance3D] = []
	for f in ["M1-detenuti", "M2-agente", "M3-personaggi-non-giocanti"]:
		var m: Node3D = (load("res://modelli/%s.glb" % f) as PackedScene).instantiate()
		for c in m.get_children():
			if c is MeshInstance3D:
				corpi.append(c)
	for k in 60:
		var mi := (corpi[k % corpi.size()] as MeshInstance3D).duplicate() as MeshInstance3D
		var ta := Time.get_ticks_usec()
		if _modo != "importati":
			Stile.applica(mi)
		applica_us += Time.get_ticks_usec() - ta
		var p := Node3D.new()
		p.add_child(mi)
		p.position = Vector3(-6.0 + (k % 10) * 1.2, 0, -4.0 - (k / 10) * 1.5)
		add_child(p)
	var carica_ms := (Time.get_ticks_usec() - t0) / 1000.0
	# guscio: una seconda passata su ogni materiale di Stile
	if _modo == "guscio":
		var g := ShaderMaterial.new()
		g.shader = load("res://test/stile/guscio_confronto.gdshader")
		var visti := {}
		for mi in find_children("*", "MeshInstance3D", true, false):
			for s in (mi as MeshInstance3D).get_surface_override_material_count():
				var mat := (mi as MeshInstance3D).get_surface_override_material(s)
				if mat and not visti.has(mat):
					visti[mat] = true
					mat.next_pass = g
	# lampade
	for k in 16:
		var l := Stile.lampada(8.0)
		l.position = Vector3((k % 4) * 12.0 + 2.0, 3.0, (k / 4) * 11.0 + 2.0)
		add_child(l)
	var pav := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(70, 70)
	pav.mesh = pm
	pav.position = Vector3(20, -0.01, 18)
	pav.material_override = Stile.materiale_palette("pavimento") if _modo != "importati" else null
	add_child(pav)
	var cam := Camera3D.new()
	cam.fov = 70
	cam.far = 200
	add_child(cam)
	cam.position = Vector3(-9, 14, -10)
	cam.look_at(Vector3(18, 0, 16))
	cam.make_current()
	await _misura(carica_ms, applica_us / 1000.0)


func _metti(m: Node3D, i: int) -> void:
	m.position = Vector3((i % 12) * 4.0, 0, (i / 12) * 4.0)
	add_child(m)


func _misura(carica_ms: float, applica_ms: float) -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for k in 30:
		await get_tree().process_frame
	var cpu := 0.0
	var gpu := 0.0
	var tot := 0.0
	var t0 := Time.get_ticks_usec()
	for k in FOTOGRAMMI:
		await RenderingServer.frame_post_draw
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	tot = (Time.get_ticks_usec() - t0) / 1000.0 / FOTOGRAMMI
	var chiamate := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var oggetti := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var triangoli := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var vram := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
	var mesh := find_children("*", "MeshInstance3D", true, false).size()
	var riga := "%-10s %-17s mesh %4d  materiali Stile %3d  chiamate %5d  oggetti %5d  triangoli %8d  " % [
		RenderingServer.get_current_rendering_method(), _modo, mesh, Stile._per_chiave.size(), chiamate, oggetti, triangoli]
	riga += "cpu %6.2f ms  gpu %7.2f ms  fotogramma %7.2f ms  vram %5.0f MB  caricamento %5.0f ms (applica %4.0f ms)" % [
		cpu / FOTOGRAMMI, gpu / FOTOGRAMMI, tot, vram, carica_ms, applica_ms]
	print(riga)
	var f := FileAccess.open("res://foto/stile/costo.txt", FileAccess.READ_WRITE if FileAccess.file_exists("res://foto/stile/costo.txt") else FileAccess.WRITE)
	f.seek_end()
	f.store_line(riga)
	f.close()
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://foto/stile/costo-%s-%s.png" % [_modo.replace("+", "_"), RenderingServer.get_current_rendering_method()])
	get_tree().quit()
