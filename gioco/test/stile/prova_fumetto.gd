extends Node
## Prova dello stile fumetto (ARCHITETTURA.md, «Lo stile fumetto»): i materiali di Stile hanno il ramo del fumetto,
## i parametri globali ci sono, nessuno shader legge lo schermo o la profondità tranne la passata delle linee, le
## regole sui nomi e sui colori, il sole che gira con la vista, le opzioni che accendono e spengono lo stile e le
## linee; sul server senza schermo niente linee né grana, e con le linee spente niente legge la profondità.
##   strumenti/prova.sh res://test/stile/prova_fumetto.tscn     (senza schermo: niente linee né grana)
##   strumenti/foto.sh res://test/stile/prova_fumetto.tscn      (con lo schermo finto: le linee e le loro opzioni)
## Non salva le opzioni (imposta(…, false)) e alla fine le rimette com'erano.

const Fumetto := preload("res://src/stile/fumetto.gd")
const Linee := preload("res://src/stile/linee.gd")
## Gli shader dei materiali di Stile: i due rami (fumetto e cartone) in ogni variante.
const OPACHI := ["cartone", "cartone_sezione", "cartone_intero", "cartone_posato", "cartone_colori",
	"cartone_colori_sezione", "cartone_colori_intero", "cartone_colori_posato"]
const TRASPARENTI := ["cartone_trasparente", "cartone_trasparente_intero"]
const GLOBALI := ["stile_fumetto", "fumetto_inchiostro", "fumetto_carta", "fumetto_ombra", "fumetto_sole",
	"fumetto_soglia_luce", "fumetto_luce_piena", "fumetto_passo", "fumetto_spessore", "fumetto_saturazione",
	"fumetto_sbiadito", "fumetto_caldo", "fumetto_velo"]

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
	var o: Node = Stile.opzioni()
	var prima := {"stile": o.valore("stile"), "linee": o.valore("linee"), "linee_tremano": o.valore("linee_tremano"),
		"qualita": o.valore("qualita")}
	o.imposta("stile", "fumetto", false)
	o.imposta("linee", true, false)
	o.imposta("linee_tremano", false, false)
	o.imposta("qualita", "alta", false)

	# --- i materiali
	var senza_ramo: PackedStringArray = []
	for n in OPACHI:
		var c := _codice("res://src/stile/%s.gdshader" % n)
		if c.count("CARTONE_FUMETTO(") < 2 or not c.contains("fumetto_acceso()") or not c.contains("fumetto_luce("):
			senza_ramo.append(n)
	for n in TRASPARENTI:
		var c := _codice("res://src/stile/%s.gdshader" % n)
		if not c.contains("cartone_retino(") or not c.contains("fumetto_acceso()"):
			senza_ramo.append(n)
	_verifica(senza_ramo.is_empty(), "tutti gli shader di Stile (%d) hanno il ramo del fumetto %s" % [OPACHI.size() + TRASPARENTI.size(), senza_ramo])
	var tutti := OPACHI + TRASPARENTI
	var letto := Stile.modello("B1-letto-a-castello")
	var omino := Stile.modello("A10-vetro-blindato")
	var fuori: PackedStringArray = []
	var materiali: Array[Material] = []
	for r: Node in [letto, omino]:
		if r == null:
			continue
		for mi in r.find_children("*", "MeshInstance3D", true, false):
			for s in (mi as MeshInstance3D).mesh.get_surface_count():
				var m := (mi as MeshInstance3D).get_active_material(s)
				materiali.append(m)
				materiali.append(Stile.variante(m, Stile.SEZIONE))
				materiali.append(Stile.variante(m, Stile.INTERO))
				materiali.append(Stile.variante(m, Stile.INTERO, null, true))
	materiali.append(Stile.materiale(Color("#A8D4E6"), 0.0, 0.35))
	materiali.append(Stile.materiale_colori())
	for m in materiali:
		var sm := m as ShaderMaterial
		var nome := sm.shader.resource_path.get_file().get_basename() if sm and sm.shader else "?"
		if not nome in tutti:
			fuori.append(nome)
	_verifica(fuori.is_empty() and materiali.size() > 8, "i materiali di Stile e le loro varianti (%d) usano quegli shader %s" % [materiali.size(), fuori])
	letto.free()
	if omino:
		omino.free()
	_verifica(_codice("res://src/edificio/velo_stanze.gdshader").contains("fumetto_velo"), "il velo delle stanze sbiadisce verso la carta (fumetto_velo)")
	_verifica(_codice("res://src/stile/ombra_contatto.gdshader").contains("fumetto_acceso()"), "le ombre di contatto hanno il loro aspetto nel fumetto")

	# --- niente letture dello schermo o della profondità, tranne la passata delle linee
	var leggono: PackedStringArray = []
	for f in _shader_in("res://src"):
		var c := _senza_commenti(FileAccess.get_file_as_string(f))
		if c.contains("hint_depth_texture") or c.contains("hint_screen_texture") or c.contains("hint_normal_roughness_texture") \
				or c.contains("DEPTH_TEXTURE") or c.contains("SCREEN_TEXTURE"):
			leggono.append(f.get_file())
	_verifica(leggono == PackedStringArray(["linee.gdshader"]), "solo la passata delle linee legge la profondità, nessuno lo schermo (%s)" % ", ".join(leggono))
	var linee_codice := _senza_commenti(FileAccess.get_file_as_string("res://src/stile/linee.gdshader"))
	_verifica(not linee_codice.contains("dFd") and not linee_codice.contains("fwidth") and linee_codice.contains("texelFetch")
			and not linee_codice.contains("texture("), "le linee leggono la profondità a pixel interi (texelFetch), senza derivate né filtri")

	# --- i parametri globali
	var mancano: PackedStringArray = []
	for g in GLOBALI:
		if not ProjectSettings.has_setting("shader_globals/" + g):
			mancano.append(g)
	_verifica(mancano.is_empty(), "i parametri globali del fumetto ci sono in project.godot %s" % mancano)
	var carta: Dictionary = ProjectSettings.get_setting("shader_globals/fumetto_carta", {})
	var inch: Dictionary = ProjectSettings.get_setting("shader_globals/fumetto_inchiostro", {})
	_verifica(_uguale(carta.get("value"), Fumetto.CARTA) and _uguale(inch.get("value"), Fumetto.INCHIOSTRO),
			"la carta e l'inchiostro di project.godot sono quelli di Fumetto")

	# --- le regole
	var sbagliate: PackedStringArray = []
	for r: Dictionary in Fumetto.REGOLE:
		for e: String in r["esempi"]:
			if Fumetto.regola_nome(e) != r:
				sbagliate.append(e)
		if String(r.get("come", "")).is_empty():
			sbagliate.append(String(r["nome"]) + " (senza «come»)")
	_verifica(sbagliate.is_empty(), "ogni esempio delle regole (%d) prende la sua regola, e ogni regola dice come si fa %s" % [Fumetto.REGOLE.size(), sbagliate])
	var nodo := Node.new()
	nodo.name = "A26_Inferriata"
	var figlio := Node.new()
	figlio.name = "pezzo"
	nodo.add_child(figlio)
	_verifica(Fumetto.regola(figlio, nodo).get("linea", -1) == 1 and Fumetto.regola_nome("niente").is_empty(), "regola(): il nome dell'antenato, {} se nessuna")
	nodo.free()
	var colori_shader := _codice("res://src/stile/fumetto.gdshaderinc")
	var assenti: PackedStringArray = []
	for r: Dictionary in Fumetto.REGOLE_COLORI:
		for nome: String in r.get("colori", []):
			var c := Color(String(Stile.PALETTA[nome][0]))
			var v := "vec3(%d.0, %d.0, %d.0)" % [c.r8, c.g8, c.b8]
			if not colori_shader.contains(v):
				assenti.append(nome)
	_verifica(assenti.is_empty(), "i colori di REGOLE_COLORI sono quelli di fumetto_tratteggio_colore %s" % assenti)

	# --- il sole gira con la vista
	var sole := Stile.sole()
	add_child(sole)
	Stile.orienta_sole(TelecameraGiocatore.imbardata_di(0))
	var verso := -sole.global_basis.z
	_verifica(verso.is_equal_approx(Stile.SOLE.normalized()) or verso.distance_to(Stile.SOLE.normalized()) < 0.01,
			"nella vista di partenza il sole del fumetto è quello del cartone (%s)" % str(verso))
	Stile.orienta_sole(TelecameraGiocatore.imbardata_di(1))
	var girato := -sole.global_basis.z
	var atteso := Basis(Vector3.UP, PI * 0.5) * Stile.SOLE.normalized()
	_verifica(girato.distance_to(atteso) < 0.01, "girando la vista di un quarto il sole gira con lei")
	Stile.imposta_stile("cartone")
	_verifica((-sole.global_basis.z).distance_to(Stile.SOLE.normalized()) < 0.001, "nel cartone il sole resta fermo")
	Stile.imposta_stile("fumetto")
	sole.free()

	# --- le opzioni
	var segnali := [0]
	var conta := func() -> void: segnali[0] += 1
	Stile.stile_cambiato.connect(conta)
	# (il parametro globale stile_fumetto non si rilegge: global_shader_parameter_get è solo per l'editor)
	o.imposta("stile", "cartone", false)
	_verifica(not Stile.fumetto() and segnali[0] == 1, "l'opzione «stile» passa al cartone (e lo dice con stile_cambiato)")
	o.imposta("stile", "fumetto", false)
	_verifica(Stile.fumetto() and segnali[0] == 2, "e torna al fumetto")
	Stile.stile_cambiato.disconnect(conta)
	var a30 := Linee.spessore_di(30.0)
	_verifica(is_equal_approx(Linee.spessore_di(Linee.ZOOM_PIENO), 1.0) and a30 >= Linee.SPESSORE_MIN and a30 < 0.45
			and is_equal_approx(Linee.spessore_di(6.0), Linee.SPESSORE_MAX), "le linee più sottili da lontano (1 a 9 m, %.2f a 30 m)" % a30)

	# --- la telecamera: le linee e la grana
	var rig := TelecameraGiocatore.new()
	add_child(rig)
	await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		_verifica(rig.linee() == null and rig.carta() == null, "sul server senza schermo niente linee né grana")
		o.imposta("linee", true, false)
		_verifica(rig.linee() == null, "nemmeno accendendo l'opzione")
	else:
		var l: MeshInstance3D = rig.linee()
		var mat: ShaderMaterial = l.materiale if l else null
		_verifica(l != null and l.visible and l.get_parent() == rig.camera and mat.render_priority == Linee.PRIORITA
				and mat.render_priority > Material.RENDER_PRIORITY_MIN and int(mat.get_shader_parameter("qualita")) == 2,
				"le linee: figlie della telecamera, prima dei trasparenti dopo le ombre di contatto, qualità alta")
		var c: CanvasLayer = rig.carta()
		_verifica(c != null and c.visible and c.layer == TelecameraGiocatore.STRATO_CARTA and c.layer < 15,
				"la grana della carta sopra la scena e sotto i nomi (15) e il HUD (20)")
		o.imposta("qualita", "bassa", false)
		_verifica(int(mat.get_shader_parameter("qualita")) == 0, "qualità bassa: 5 letture per pixel")
		o.imposta("qualita", "media", false)
		_verifica(int(mat.get_shader_parameter("qualita")) == 1, "qualità media: 9 letture per pixel")
		o.imposta("qualita", "alta", false)
		_verifica(float(mat.get_shader_parameter("ribollio")) == 0.0 and float(mat.get_shader_parameter("tremolio")) > 0.0,
				"linee ferme: il tratto a mano c'è, ma non ribolle")
		o.imposta("linee_tremano", true, false)
		_verifica(is_equal_approx(float(mat.get_shader_parameter("ribollio")), Linee.RIBOLLIO), "«Linee che tremano»: ribollono %d volte al secondo" % int(Linee.RIBOLLIO))
		o.imposta("linee_tremano", false, false)
		o.imposta("linee", false, false)
		_verifica(not l.visible and c.visible, "«Linee d'inchiostro» spente: la passata non si disegna (la grana resta)")
		_verifica(_chi_legge_profondita(get_tree().root).is_empty(), "e niente di visibile legge la profondità")
		o.imposta("linee", true, false)
		_verifica(l.visible and rig.linee() == l, "e si riaccende (lo stesso nodo)")
		o.imposta("stile", "cartone", false)
		_verifica(not l.visible and not c.visible, "nel cartone niente linee né grana")
		_verifica(_chi_legge_profondita(get_tree().root).is_empty(), "e niente di visibile legge la profondità")
		o.imposta("stile", "fumetto", false)
		_verifica(l.visible and c.visible, "e tornano nel fumetto")
	rig.free()

	for k in prima:
		o.imposta(k, prima[k], false)
	print("\n%d controlli, %d falliti" % [controlli, falliti])
	get_tree().quit(1 if falliti > 0 else 0)


# Il codice di uno shader con gli #include espansi (ognuno una volta).
func _codice(percorso: String, visti: Dictionary = {}) -> String:
	if visti.has(percorso):
		return ""
	visti[percorso] = true
	var fuori := ""
	for riga in FileAccess.get_file_as_string(percorso).split("\n"):
		if riga.strip_edges().begins_with("#include"):
			fuori += _codice(riga.get_slice("\"", 1), visti) + "\n"
		else:
			fuori += riga + "\n"
	return fuori


func _senza_commenti(codice: String) -> String:
	var fuori := ""
	for riga in codice.split("\n"):
		var i := riga.find("//")
		fuori += (riga.substr(0, i) if i >= 0 else riga) + "\n"
	return fuori


# Tutti gli shader e gli include sotto una cartella.
func _shader_in(cartella: String) -> PackedStringArray:
	var fuori: PackedStringArray = []
	for f in DirAccess.get_files_at(cartella):
		if f.ends_with(".gdshader") or f.ends_with(".gdshaderinc"):
			fuori.append(cartella.path_join(f))
	for d in DirAccess.get_directories_at(cartella):
		fuori.append_array(_shader_in(cartella.path_join(d)))
	return fuori


# Le geometrie visibili con un materiale che legge la profondità.
func _chi_legge_profondita(radice: Node) -> Array[Node]:
	var fuori: Array[Node] = []
	for n in radice.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var m := gi.material_override as ShaderMaterial
		if m and m.shader and m.shader.code.contains("hint_depth_texture"):
			fuori.append(gi)
	return fuori


func _uguale(v: Variant, c: Color) -> bool:
	if v is Color:
		return (v as Color).is_equal_approx(c)
	if v is Vector4:
		var w := v as Vector4
		return Vector3(w.x, w.y, w.z).distance_to(Vector3(c.r, c.g, c.b)) < 0.0001
	return false
