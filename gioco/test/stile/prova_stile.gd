extends Node
## Prova senza schermo di Stile: materiali condivisi, trasparenze e luci proprie conservate, personaggi con lo
## scheletro, ambiente, ombre di contatto (l'occlusione ambientale), sole e buio.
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
	# un materiale per colore: con i modelli dell'arricchimento delle stanze (M6–M7, N, P, Q, L25, D12) i colori sono
	# passati da 361 a 484 per 5427 superfici; il limite segue, restando ben sotto una superficie su dieci
	_verifica(materiali < 560 and materiali * 10 < superfici, "materiali condivisi: %d per %d superfici" % [materiali, superfici])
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
	_verifica(we.find_children("*", "MeshInstance3D", true, false).is_empty(), "l'ambiente non ha quadrati a schermo intero")
	# occlusione ambientale: ombre di geometria (src/stile/ombre.gd), non più un passaggio a schermo
	var ombre: Node = Stile.ombre_contatto()
	_verifica(ombre != null and ombre.get_parent() == Stile and ombre == Stile.ombre_contatto(), "Stile.ombre_contatto() è un figlio fisso di Stile")
	var o_mat: ShaderMaterial = ombre.materiale()
	_verifica(o_mat.shader.resource_path.ends_with("ombra_contatto.gdshader") and o_mat.render_priority == Material.RENDER_PRIORITY_MIN,
			"le ombre hanno un materiale solo, disegnato per primo fra i trasparenti")
	var codice := o_mat.shader.code
	_verifica(not codice.contains("hint_depth_texture") and not codice.contains("hint_screen_texture") and not codice.contains("dFd")
			and not codice.contains("fwidth"), "lo shader delle ombre non legge profondità né schermo e non usa derivate")
	var o_n: MultiMeshInstance3D = ombre.nodo("OmbreProva", [ombre.bordo(Vector3.ZERO, Vector3(2, 0, 0), Vector3(0, 0, 0.3), 0.3),
		ombre.macchia(Vector3(0, 0, 1), Vector3(0.6, 0, 0), Vector3(0, 0, 0.4), 0.4, 0.08)])
	add_child(o_n)
	_verifica(o_n.multimesh.instance_count == 2 and o_n.multimesh.mesh == ombre.quadrato() and o_n.material_override == o_mat
			and o_n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and o_n.visible, "nodo(): un MultiMesh con il quadrato e il materiale comuni")
	# (il buffer e non get_instance_custom_data: senza schermo il renderer finto non risponde a quello)
	var buf: PackedFloat32Array = ombre.buffer([ombre.bordo(Vector3.ZERO, Vector3(2, 0, 0), Vector3(0, 0, 0.3), 0.3),
		ombre.macchia(Vector3(0, 0, 1), Vector3(0.6, 0, 0), Vector3(0, 0, 0.4), 0.4, 0.08)])
	_verifica(buf.size() == 32 and absf(buf[12] - 0.3) < 0.001 and buf[15] < 0.5 and absf(buf[28] - 0.4) < 0.001 and buf[31] > 0.5
			and Vector3(buf[19], buf[23], buf[27]).is_equal_approx(Vector3(-0.3, 0, 0.8)) and is_equal_approx(buf[16], 0.6),
			"bordo() e macchia(): forza e tipo nei dati per istanza, la macchia centrata")
	Stile.imposta_occlusione_ambientale(0)
	_verifica(not o_n.visible and not ombre.attive() and Stile.livello_occlusione_ambientale() == 0, "l'occlusione ambientale si spegne (le ombre si nascondono)")
	var o_spento: MultiMeshInstance3D = ombre.nodo("OmbreProva2", [])
	_verifica(not o_spento.visible, "un nodo di ombre creato a ombre spente nasce nascosto")
	o_spento.free()
	Stile.imposta_occlusione_ambientale(1)
	_verifica(o_n.visible and ombre.attive() and Stile.livello_occlusione_ambientale() == 1, "e si riaccende")
	Stile.imposta_occlusione_ambientale(7)
	_verifica(Stile.livello_occlusione_ambientale() == 1, "livelli fuori misura si tagliano (7 → 1)")
	o_n.free()
	# nella plastica (il predefinito) e nel fumetto niente luce ambiente (la luce la fanno i materiali) e un colore pieno per
	# sfondo; nel cartone la luce ambiente e il cielo (ARCHITETTURA.md, «Lo stile plastica lucida» e «Lo stile fumetto»)
	var stile_prima: String = Stile.stile()
	Stile.imposta_stile("plastica")
	_verifica(Stile.plastica() and not Stile.fumetto() and env.ambient_light_energy == 0.0 and env.background_mode == Environment.BG_COLOR
			and env.tonemap_mode == Environment.TONE_MAPPER_LINEAR and env.background_color.get_luminance() > 0.5,
			"plastica: niente luce ambiente, sfondo chiaro, tono lineare")
	Stile.imposta_buio(true)
	_verifica(env.ambient_light_energy == 0.0 and not sole.visible and env.background_color.get_luminance() < 0.3,
			"al buio nella plastica: sole spento, sfondo scuro")
	Stile.imposta_buio(false)
	Stile.imposta_stile("acquerello")
	_verifica(Stile.plastica(), "uno stile che non c'è non cambia niente")
	Stile.imposta_stile("fumetto")
	_verifica(Stile.fumetto() and not Stile.plastica() and env.ambient_light_energy == 0.0 and env.background_mode == Environment.BG_COLOR
			and env.tonemap_mode == Environment.TONE_MAPPER_LINEAR, "fumetto: niente luce ambiente, la carta per sfondo, tono lineare")
	Stile.imposta_stile("cartone")
	_verifica(is_equal_approx(env.ambient_light_energy, Stile.AMBIENTE_GIORNO) and env.background_mode == Environment.BG_SKY,
			"cartone: luce ambiente %.2f e il cielo" % env.ambient_light_energy)
	Stile.imposta_buio(true)
	_verifica(Stile.buio() and env.ambient_light_energy < 0.3 and not sole.visible and (we.get_node("LuceDelBuio") as Light3D).visible,
			"al buio: ambiente %.2f, sole spento, luce fioca accesa" % env.ambient_light_energy)
	var i_buio := float(o_mat.get_shader_parameter("intensita"))
	_verifica(i_buio > 0.3 and i_buio < 1.0, "al buio le ombre si attenuano (intensità %.2f)" % i_buio)
	Stile.imposta_stile("fumetto")
	_verifica(Stile.buio() and env.ambient_light_energy == 0.0 and not sole.visible and env.background_color.get_luminance() < 0.3,
			"al buio nel fumetto: sole spento, la carta scura")
	Stile.imposta_buio(false)
	_verifica(env.ambient_light_energy == 0.0 and sole.visible and env.background_color.get_luminance() > 0.7, "e di nuovo giorno (la carta chiara)")
	Stile.imposta_stile("cartone")
	_verifica(is_equal_approx(env.ambient_light_energy, Stile.AMBIENTE_GIORNO) and sole.visible, "e di giorno nel cartone")
	Stile.imposta_stile(stile_prima)
	_verifica(is_equal_approx(float(o_mat.get_shader_parameter("intensita")), 1.0), "e le ombre tornano piene")
	var l := Stile.lampada(5.0)
	_verifica(not l.shadow_enabled and is_equal_approx(l.omni_range, 5.0), "lampada senza ombre")
	for r in radici + altri:
		r.free()
	letto.free()
	print("\n%d controlli, %d falliti" % [controlli, falliti])
	get_tree().quit(1 if falliti > 0 else 0)
