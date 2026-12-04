extends SceneTree
## Foto da vicino degli oggetti attaccati al corpo degli NPC (dati/oggetti_in_mano.json, «braccia», «corpo», «spinta»):
## per ogni allestimento tre corpi (il più basso e largo, quello di riferimento, il più alto e stretto), ognuno visto di
## tre quarti e di profilo, nella posa in cui lo si porta camminando; sul pavimento a quadri da 50 cm. Per guardare a
## occhio mani, pancia, testa e altezze (la prova sta in prova_oggetti.gd, punto 4).
## Uso: strumenti/foto.sh -s res://test/oggetti_in_mano/foto_addosso.gd [-- --prefisso dopo_ --solo cassa,mocio --fermi]
## (--fermi: nella posa da fermi invece che camminando). Le immagini vanno in res://foto/addosso_<prefisso><allestimento>.png.

const VistaInMano := preload("res://src/sim/vista_in_mano.gd")
const CORPI := ["M1_Azzurro_Medico", "M4_Detenuto_08", "M1_Giallo_Propri"]
const PORTA := {"braccia": "porta_in_braccio", "spinta": "spingi", "corpo": "cammina"}


func _initialize() -> void:
	_foto.call_deferred()


func _foto() -> void:
	var a := OS.get_cmdline_user_args()
	var prefisso := ""
	var solo: PackedStringArray = []
	for i in a.size():
		if a[i] == "--prefisso" and i + 1 < a.size():
			prefisso = a[i + 1]
		elif a[i] == "--solo" and i + 1 < a.size():
			solo = a[i + 1].split(",")
	var fermi := a.has("--fermi")
	root.size = Vector2i(1600, 900)
	var stile: Node = root.get_node("Stile")
	var mondo := Node3D.new()
	mondo.name = "Mondo3D"
	root.add_child(mondo)
	mondo.add_child(stile.ambiente())
	mondo.add_child(stile.sole())
	for x in range(-8, 8):
		for z in range(-4, 4):
			var q := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(0.5, 0.5)
			q.mesh = pm
			q.position = Vector3(x * 0.5 + 0.25, 0.0, z * 0.5 + 0.25)
			q.material_override = stile.materiale_palette("pavimento" if (x + z) % 2 == 0 else "intonaco")
			mondo.add_child(q)
	var pop := Node3D.new()
	pop.name = "Popolazione"
	mondo.add_child(pop)
	var vista := VistaInMano.new(pop)
	var corpi: Array[Personaggio] = []
	for i in CORPI.size() * 2:
		var p := Personaggio.new()
		p.aspetto = CORPI[i / 2]
		p.position = Vector3(-2.75 + i * 1.1, 0.0, 0.0)
		p.rotation.y = deg_to_rad(150.0 if i % 2 == 0 else 90.0)    # (il davanti è -Z: 180 guarda la telecamera)
		pop.add_child(p)
		corpi.append(p)
	var cam := Camera3D.new()
	cam.fov = 50
	mondo.add_child(cam)
	cam.position = Vector3(0.0, 1.45, 4.3)
	cam.look_at(Vector3(0.0, 0.55, 0.0))
	cam.make_current()
	await process_frame
	var D := SimOggetti.dati()
	var fatte := 0
	for ogg: String in D["allestimenti"]:
		if not solo.is_empty() and not ogg in solo:
			continue
		var def: Dictionary = D["allestimenti"][ogg]
		var porta := ""
		for pz: Dictionary in def.get("pezzi", []):
			if not pz.has("su") and PORTA.has(String(pz.get("dove", "corpo"))):
				porta = PORTA[String(pz.get("dove", "corpo"))]
		if porta == "":
			continue
		var posa := vista.posa(ogg, "fermo" if fermi else porta, 0 if fermi else 1)
		for i in corpi.size():
			corpi[i].imposta_animazione(posa)
			vista.aggiorna(i, corpi[i], ogg, 128, "pt", posa, not fermi, 0.0)
		for k in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://foto/addosso_%s%s.png" % [prefisso, ogg])
		fatte += 1
		for i in corpi.size():
			vista.togli(i, corpi[i])
	print("foto_addosso: %d foto" % fatte)
	quit(0 if fatte > 0 else 1)
