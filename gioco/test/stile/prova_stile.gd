extends Node
## Prova senza schermo di Stile: materiali condivisi, trasparenze e luci proprie conservate, personaggi con lo
## scheletro, ambiente, sole e buio.
##   strumenti/prova.sh res://test/stile/prova_stile.tscn

var falliti := 0
var controlli := 0


func _ready() -> void:
	_esegui.call_deferred()


func _verifica(ok: bool, cosa: String) -> void:
	controlli += 1
	if not ok:
		falliti += 1
	print("%s  %s" % ["ok  " if ok else "NO  ", cosa])


func _esegui() -> void:
	# --- tutti i modelli
	var nomi: Array[String] = []
	for f in DirAccess.get_files_at("res://modelli"):
		if f.ends_with(".glb"):
			nomi.append(f.get_basename())
	var superfici := 0
	var non_mie := 0
	var t0 := Time.get_ticks_usec()
	var radici: Array[Node3D] = []
	for n in nomi:
		var m := Stile.modello(n)
		radici.append(m)
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			for s in (mi as MeshInstance3D).mesh.get_surface_count():
				superfici += 1
				var mat := (mi as MeshInstance3D).get_active_material(s)
				if not Stile.e_mio(mat):
					non_mie += 1
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var materiali: int = Stile._per_chiave.size()
	_verifica(non_mie == 0, "%d modelli, %d superfici: tutte con un materiale di Stile (%d no)" % [nomi.size(), superfici, non_mie])
	_verifica(materiali < 380, "materiali condivisi: %d per %d superfici" % [materiali, superfici])
	print("      caricare e applicare lo stile a tutti i modelli: %.0f ms" % ms)
	# una seconda copia non crea materiali nuovi
	var prima: int = Stile._per_chiave.size()
	var t1 := Time.get_ticks_usec()
	var altri: Array[Node3D] = []
	for n in nomi:
		altri.append(Stile.modello(n))
	print("      la seconda volta: %.0f ms" % ((Time.get_ticks_usec() - t1) / 1000.0))
	_verifica(Stile._per_chiave.size() == prima, "la seconda copia dei modelli usa gli stessi materiali")
	# applica due volte non cambia niente
	var letto := Stile.modello("B1-letto-a-castello")
	var mi0: MeshInstance3D = letto.find_children("*", "MeshInstance3D", true, false)[0]
	var m0 := mi0.get_active_material(0)
	Stile.applica(letto)
	_verifica(mi0.get_active_material(0) == m0, "applicare due volte non cambia niente")
	# trasparenze e luce propria
	var vetro_ok := false
	var led_ok := false
	for r in radici:
		for mi in r.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			for s in mesh.get_surface_count():
				var orig := mesh.surface_get_material(s) as BaseMaterial3D
				var mia := (mi as MeshInstance3D).get_active_material(s) as ShaderMaterial
				if orig == null or mia == null:
					continue
				if orig.resource_name == "M_vetro":
					var c: Color = mia.get_shader_parameter("colore")
					vetro_ok = mia.shader.resource_path.ends_with("cartone_trasparente.gdshader") and absf(c.a - 0.35) < 0.01 \
						and c.to_html(false) == orig.albedo_color.to_html(false)
				if orig.resource_name == "M_led_rosso":
					var e: Vector3 = mia.get_shader_parameter("luce_propria")
					led_ok = e.x > 5.0
	_verifica(vetro_ok, "il vetro resta trasparente (opacità 0,35) e dello stesso colore")
	_verifica(led_ok, "il LED rosso conserva la luce propria")
	# materiale() per chi genera geometria
	var a := Stile.materiale(Color("#EEE7D6"))
	_verifica(a == Stile.materiale(Color("#EEE7D6")) and a == Stile.materiale_palette("intonaco"), "materiale() e materiale_palette() condivisi")
	_verifica(Stile.materiale(Color("#A8D4E6"), 0.0, 0.35).shader.resource_path.ends_with("trasparente.gdshader"), "materiale() trasparente")
	# personaggio con lo scheletro
	var sk := Skeleton3D.new()
	sk.add_bone("radice")
	var corpo := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#2F4A6E")
	cap.material = mat
	corpo.mesh = cap
	sk.add_child(corpo)
	corpo.skeleton = NodePath("..")
	var skin := Skin.new()
	skin.add_bind(0, Transform3D.IDENTITY)
	corpo.skin = skin
	add_child(sk)
	Stile.applica(sk)
	_verifica(Stile.e_mio(corpo.get_active_material(0)), "applica funziona sui MeshInstance3D con lo scheletro")
	# ambiente, sole, buio
	var we := Stile.ambiente()
	add_child(we)
	var sole := Stile.sole()
	add_child(sole)
	var env := we.environment
	_verifica(we.get_node_or_null("Contorni") == null, "l'ambiente non disegna contorni neri")
	var quadro := we.get_node_or_null("OcclusioneAmbientale") as MeshInstance3D
	_verifica(quadro != null and quadro.visible and quadro.material_override is ShaderMaterial,
			"l'ambiente porta con sé l'occlusione ambientale")
	Stile.imposta_occlusione_ambientale(0)
	_verifica(quadro != null and not quadro.visible and Stile.livello_occlusione_ambientale() == 0, "l'occlusione ambientale si spegne")
	Stile.imposta_occlusione_ambientale(1)
	_verifica(quadro != null and quadro.visible and int((quadro.material_override as ShaderMaterial).get_shader_parameter("campioni")) == Stile.CAMPIONI_OCCLUSIONE[1],
			"leggera: si riaccende con meno campioni (%d)" % Stile.CAMPIONI_OCCLUSIONE[1])
	Stile.imposta_occlusione_ambientale(2)
	_verifica(is_equal_approx(env.ambient_light_energy, Stile.AMBIENTE_GIORNO) and env.tonemap_mode == Environment.TONE_MAPPER_LINEAR,
			"luce ambiente %.2f, tono lineare" % env.ambient_light_energy)
	Stile.imposta_buio(true)
	_verifica(Stile.buio() and env.ambient_light_energy < 0.3 and not sole.visible and (we.get_node("LuceDelBuio") as Light3D).visible,
			"al buio: ambiente %.2f, sole spento, luce fioca accesa" % env.ambient_light_energy)
	Stile.imposta_buio(false)
	_verifica(is_equal_approx(env.ambient_light_energy, Stile.AMBIENTE_GIORNO) and sole.visible, "e di nuovo giorno")
	var l := Stile.lampada(5.0)
	_verifica(not l.shadow_enabled and is_equal_approx(l.omni_range, 5.0), "lampada senza ombre")
	for r in radici + altri:
		r.free()
	letto.free()
	print("\n%d controlli, %d falliti" % [controlli, falliti])
	get_tree().quit(1 if falliti > 0 else 0)
