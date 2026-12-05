extends Node
## Fotografie delle cose di tutti i giorni nella partita vera (con lo schermo finto), da controllare a occhio:
##   strumenti/foto.sh res://test/scena/foto_scena.tscn [-- --solo mani,tv]
## - estintori: ogni estintore appeso (una foto per staffa, di sbieco lungo il muro, più un foglio con tutte), tre da
##   vicino
## - distributori: i tre gruppi di distributori con il loro cestino
## - armadietto: l'armadietto della C4 aperto, con dentro la roba
## - mani: A con in mano l'estintore (e intanto la staffa vuota), la bottiglia, l'asciugamano, il vassoio; da vicino
##   la mano con ognuna delle cose (più un foglio con tutte)
## - grandi: i quattro giocatori in fila con la stessa cosa grande (vassoio, cesta, lenzuola, estintore, mocio, piede
##   di porco), da davanti e di fianco, e A accovacciato (più un foglio con tutte)
## - tv: la tv della sala comune spenta e accesa, quella della C4
## - pose: A seduto a tavola in mensa con il vassoio, A sdraiato sul suo letto
## - rimprovero: con la telecamera del giocatore, A rimproverato (la frase nel riquadro, niente fumetto) e A che guarda
##   B rimproverato (il fumetto sopra l'agente, senza coprire i nomi)
## Le foto vanno in foto/scena_<nome>.png (la cartella foto/ non va nel repository). Esce con 0 se le ha fatte tutte.

const VICINE := ["staffa_estintore_mensa", "staffa_estintore_corr_b_1", "staffa_estintore_lavanderia"]

var _cam: Camera3D
var _partita: Node
var _fatte: Array[String] = []
var _mancate: Array[String] = []
var _immagini: Dictionary = {}
var _solo := PackedStringArray()


func _ready() -> void:
	_partita = load("res://scene/partita.tscn").instantiate()
	add_child(_partita)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.near = 0.05
	_cam.far = 300.0
	add_child(_cam)
	for k in 30:
		await get_tree().process_frame
	Rete.chiedi_personaggio("A")
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	if Gioco.via1:
		Gioco.via1.queue_free()
	_cam.make_current()
	await _attendi(1.0)
	var a := OS.get_cmdline_user_args()
	_solo = a[a.find("--solo") + 1].split(",") if a.has("--solo") and a.find("--solo") + 1 < a.size() else PackedStringArray()
	if _vuoi("estintori"):
		await _estintori()
	if _vuoi("distributori"):
		await _distributori()
	if _vuoi("armadietto"):
		await _armadietto()
	if _vuoi("mani"):
		await _mani()
	if _vuoi("grandi"):
		await _grandi()
	if _vuoi("tv"):
		await _tv()
	if _vuoi("pose"):
		await _pose()
	if _vuoi("rimprovero"):
		await _rimprovero()
	print("foto fatte: %d; mancate: %s" % [_fatte.size(), ", ".join(_mancate) if not _mancate.is_empty() else "nessuna"])
	Sim.ferma()
	get_tree().quit(0 if _mancate.is_empty() else 1)


func _vuoi(gruppo: String) -> bool:
	return _solo.is_empty() or gruppo in _solo


func _estintori() -> void:
	var O: Node = Gioco.oggetti
	var staffe: Array = Gioco.arredi().con_etichetta("staffa")
	var nomi_staffe: Array[String] = []
	for s: Node3D in staffe:
		var c := String(s.name)
		var centro := _centro(s, O)
		var avanti := -s.global_basis.z.slide(Vector3.UP).normalized()
		var lungo := avanti.cross(Vector3.UP).normalized()
		var q0 := float(Mondo.QUOTA[String(s.get_meta("piano"))])
		var occhio := Vector3.INF
		for prova: Vector3 in [avanti * 1.5 + lungo * 2.2, avanti * 1.5 - lungo * 2.2, avanti * 2.2, avanti * 1.3]:
			var e := Vector3(centro.x + prova.x, q0 + 1.65, centro.z + prova.z)
			if _libera(centro + avanti * 0.3, e):
				occhio = e
				break
		if occhio == Vector3.INF:
			occhio = Vector3(centro.x + avanti.x * 1.0, q0 + 1.6, centro.z + avanti.z * 1.0)
		await _foto("estintore_" + c.trim_prefix("staffa_estintore_"), occhio, centro + Vector3.DOWN * 0.25, 70.0)
		nomi_staffe.append("estintore_" + c.trim_prefix("staffa_estintore_"))
	_foglio("estintori_tutti", nomi_staffe, 3)
	for c in VICINE:
		var s: Node3D = Gioco.arredi().trova(c)
		var centro := _centro(s, O)
		var avanti := -s.global_basis.z.slide(Vector3.UP).normalized()
		var lungo := avanti.cross(Vector3.UP).normalized()
		await _foto("estintore_vicino_" + c.trim_prefix("staffa_estintore_"), centro + avanti * 0.95 + lungo * 0.45 + Vector3.UP * 0.1, centro, 55.0)


func _distributori() -> void:
	var gruppi: Array = []
	for d: Node3D in Gioco.arredi().con_etichetta("distributore"):
		var messo := false
		for gr: Array in gruppi:
			if (gr[0] as Node3D).global_position.distance_to(d.global_position) < 2.0:
				gr.append(d)
				messo = true
		if not messo:
			gruppi.append([d])
	for gr: Array in gruppi:
		var centro := Vector3.ZERO
		for d: Node3D in gr:
			centro += d.global_position
		centro /= gr.size()
		var d0: Node3D = gr[0]
		var avanti := -d0.global_basis.z.slide(Vector3.UP).normalized()
		var lungo := avanti.cross(Vector3.UP).normalized()
		var occhio := centro + avanti * 2.6 + lungo * 0.9 + Vector3.UP * 1.6
		if not _libera(centro + avanti * 0.6 + Vector3.UP * 1.0, occhio):
			occhio = centro + avanti * 1.8 + Vector3.UP * 1.6
		await _foto("distributori_" + String(d0.get_meta("piano")) + "_" + String(d0.name).get_slice("_", 0), occhio, centro + Vector3.UP * 0.9, 70.0)


func _armadietto() -> void:
	var O: Node = Gioco.oggetti
	var arm := "cella_C4_armadietto_1"
	O.apri_contenitore(arm, true, "A")
	await _attendi(1.2)
	var an: Node3D = Gioco.arredi().trova(arm)
	var av_arm := -an.global_basis.z.slide(Vector3.UP).normalized()
	var lato_arm := av_arm.cross(Vector3.UP).normalized()
	await _foto("armadietto_aperto", an.global_position + av_arm * 1.7 + lato_arm * 0.5 + Vector3.UP * 1.55, an.global_position + Vector3.UP * 0.9, 65.0)
	O.apri_contenitore(arm, false)


## A con le cose in mano (in sala comune, girato verso la foto; gli altri tre in cella, fuori dai piedi).
func _mani() -> void:
	var O: Node = Gioco.oggetti
	var g := Gioco.giocatore("A")
	_altri_via()
	await _metti("pt", 24.0, 6.0, 90.0)
	var lato_a := g.davanti().cross(Vector3.UP).normalized()
	var occhio_a := g.global_position + g.davanti() * 1.8 + lato_a * 0.45 + Vector3.UP * 1.45
	var petto_a := g.global_position + Vector3.UP * 1.0
	O.prendi_da("A", "staffa_estintore_mensa")
	await _attendi(0.5)
	await _foto("in_mano_estintore", occhio_a, petto_a, 60.0)
	# intanto la staffa della mensa è vuota
	var sm: Node3D = Gioco.arredi().trova("staffa_estintore_mensa")
	var av_sm := -sm.global_basis.z.slide(Vector3.UP).normalized()
	var lato_sm := av_sm.cross(Vector3.UP).normalized()
	var c_sm := sm.global_position + Vector3.UP * 0.25
	await _foto("staffa_vuota", c_sm + av_sm * 0.95 + lato_sm * 0.45 + Vector3.UP * 0.1, c_sm, 55.0)
	O.rimetti(O.in_mano("A"))
	for tipo in ["bottiglia_acqua", "asciugamano", "vassoio"]:
		var motivo: String = O.crea_addosso("A", tipo)
		if motivo != "":
			print("%s: %s" % [tipo, motivo])
		await _attendi(0.5)
		await _foto("in_mano_" + tipo.get_slice("_", 0), occhio_a, petto_a, 60.0)
		O.togli(O.in_mano("A"))
	# da vicino, la mano con ognuna delle cose piccole (e un foglio con tutte)
	var vicine: Array[String] = []
	for tipo in ["bottiglia_acqua", "bottiglia_vuota", "merendina", "cartaccia", "caffe", "bicchierino", "foto", "libro",
			"asciugamano", "chiavi_tecnico", "lassativo", "fermaporta", "piede_di_porco", "estintore", "mocio", "vassoio_colazione"]:
		O.crea_addosso("A", tipo)
		await _attendi(0.4)
		var mano: Node3D = g.figura().mano() if g.figura() else null
		var h: Vector3 = mano.global_position if mano else g.global_position + Vector3.UP * 0.8
		await _foto("mano_" + tipo, h + g.davanti() * 0.75 + lato_a * 0.35 + Vector3.UP * 0.15, h + Vector3.DOWN * 0.08, 50.0)
		vicine.append("mano_" + tipo)
		O.togli(O.in_mano("A"))
	_foglio("mani_tutte", vicine, 4)


## I quattro giocatori in fila con in mano la stessa cosa grande, da davanti e di fianco, e accovacciati.
func _grandi() -> void:
	var O: Node = Gioco.oggetti
	var chi := ["A", "B", "C", "D"]
	await _metti("pt", 25.0, 22.0, 90.0)          # in cortile: c'è spazio
	var g := Gioco.giocatore("A")
	var av := g.davanti()
	var lato := av.cross(Vector3.UP).normalized()
	var centro := g.global_position + lato * 1.8
	var verso_foto := Mondo.rot_y(90.0)
	# di fianco: girati a sinistra, il fianco destro (la mano che tiene) verso la foto
	var di_fianco := atan2(lato.x, lato.z)
	var posti: Array[Vector3] = []
	for i in 4:
		posti.append(centro + lato * (float(i) - 1.5) * 1.2)
	var fatte: Array[String] = []
	for tipo in ["vassoio", "cesta", "lenzuola_sporche", "estintore", "mocio", "piede_di_porco"]:
		for i in 4:
			Gioco.giocatore(chi[i]).teletrasporta(posti[i], verso_foto)
			O.crea_addosso(chi[i], tipo)
		await _attendi(0.6)
		await _foto("grandi_%s_davanti" % tipo, centro + av * 3.6 + Vector3.UP * 1.3, centro + Vector3.UP * 0.6, 62.0)
		for i in 4:
			Gioco.giocatore(chi[i]).teletrasporta(posti[i], di_fianco)
		await _attendi(0.6)
		await _foto("grandi_%s_fianco" % tipo, centro + av * 3.6 + Vector3.UP * 1.3, centro + Vector3.UP * 0.6, 62.0)
		# accovacciato (solo A: gli altri non sono comandati da nessuno su questo computer)
		_altri_via()
		g.teletrasporta(posti[0], verso_foto)
		g.imposta_accovacciato(true)
		await _attendi(0.8)
		await _foto("grandi_%s_accovacciato" % tipo, posti[0] + av * 1.0 + lato * 1.7 + Vector3.UP * 0.7, posti[0] + av * 0.3 + Vector3.UP * 0.3, 60.0)
		g.imposta_accovacciato(false)
		for c in chi:
			O.togli(O.in_mano(c))
		await _attendi(0.5)
		fatte.append_array(["grandi_%s_davanti" % tipo, "grandi_%s_fianco" % tipo, "grandi_%s_accovacciato" % tipo])
	_foglio("grandi_tutte", fatte, 3)
	_altri_via()


func _altri_via() -> void:
	for q: Array in [["B", 28.8, 1.0], ["C", 32.0, 1.0], ["D", 33.0, 1.0]]:
		Gioco.giocatore(q[0]).teletrasporta(Mondo.a_mondo("pt", q[1], q[2], 0.02), Mondo.rot_y(90.0))


## La tv spenta e accesa (da vicino, in sala comune), e quella della cella.
func _tv() -> void:
	var tv_sc: Node3D = Gioco.arredi().trova("sala_comune_tv")
	var av_tv := -tv_sc.global_basis.z.slide(Vector3.UP).normalized()
	var occhio_tv := tv_sc.global_position + av_tv * 1.4 + av_tv.cross(Vector3.UP) * 0.4 + Vector3.DOWN * 0.15
	# la tv della sala comune parte accesa (Scena.TV_ACCESE): nello stato ci va chi l'ha spenta
	Rete.imposta_stato("scena/tv", {"sala_comune_tv": true})
	await _attendi(0.3)
	await _foto("tv_spenta", occhio_tv, tv_sc.global_position + av_tv * 0.2, 50.0)
	Rete.imposta_stato("scena/tv", {"cella_C4_tv": true})
	await _attendi(0.3)
	await _foto("tv_accesa", occhio_tv, tv_sc.global_position + av_tv * 0.2, 50.0)
	await _foto("tv_sala_comune", Mondo.a_mondo("pt", 30.5, 7.0, 1.6), tv_sc.global_position, 65.0)
	var tv_c4: Node3D = Gioco.arredi().trova("cella_C4_tv")
	await _foto("tv_cella", Mondo.a_mondo("pt", 25.9, 3.4, 1.6), tv_c4.global_position + Vector3.DOWN * 0.1, 70.0)
	Rete.imposta_stato("scena/tv", null)


## Seduto a tavola in mensa con il vassoio, sdraiato sul suo letto.
func _pose() -> void:
	var O: Node = Gioco.oggetti
	var SC: Node = Gioco.scena
	var g := Gioco.giocatore("A")
	var sgabello: Dictionary = {}
	for v in SC._voci["sedili"]:
		if String(v["chiave"]).begins_with("sedile:mensa_tavolo_5:"):
			sgabello = v
			break
	var tavolo: Node3D = Gioco.arredi().trova("mensa_tavolo_5")
	var ps: Vector3 = sgabello["pos"]
	var fuori := (ps - tavolo.global_position).slide(Vector3.UP).normalized()
	var da := Mondo.a_pianta(ps + fuori * 0.6)
	await _metti("pt", da.x, da.y, rad_to_deg((Mondo.a_pianta(ps) - da).angle()))
	O.crea_addosso("A", "vassoio_colazione")
	SC._siedi("A", sgabello)
	await _attendi(0.8)
	var lato_t := fuori.cross(Vector3.UP).normalized()
	await _foto("seduto_mensa", ps + fuori * 1.6 + lato_t * 1.4 + Vector3.UP * 1.6, ps + Vector3.UP * 0.7, 65.0)
	# di fianco (gambe sotto il tavolo, sgabello) e da davanti, oltre il tavolo (il vassoio davanti a lui)
	var av_g := -g.figura().global_basis.z.slide(Vector3.UP).normalized()
	var lato_g := av_g.cross(Vector3.UP).normalized()
	await _foto("seduto_mensa_fianco", ps + lato_g * 2.3 + av_g * 0.2 + Vector3.UP * 1.0, ps + av_g * 0.25 + Vector3.UP * 0.6, 60.0)
	await _foto("seduto_mensa_davanti", ps + av_g * 2.2 + Vector3.UP * 1.5, ps + av_g * 0.3 + Vector3.UP * 0.6, 60.0)
	# mangia: il vassoio resta sul tavolo
	SC._usa("A")
	await _attendi(1.0)
	await _foto("mangia_mensa", ps + fuori * 1.6 + lato_t * 1.4 + Vector3.UP * 1.6, ps + Vector3.UP * 0.7, 65.0)
	SC._alzati("A")
	await _attendi(0.3)
	O.togli(O.in_mano("A"))
	await _metti("pt", 24.8, 1.6, 180.0)
	SC._stendi("A", SC._vicina("letti", SC._mani("A")))
	await _attendi(0.8)
	await _foto("sdraiato", Mondo.a_mondo("pt", 26.3, 3.2, 1.7), g.global_position + Vector3.UP * 0.2, 70.0)
	var av_l := -g.figura().global_basis.z.slide(Vector3.UP).normalized()
	var lato_l := av_l.cross(Vector3.UP).normalized()
	var su_letto := g.figura().global_position
	var occhio_l := su_letto + lato_l * 1.3 + Vector3.UP * 0.35
	if not _libera(su_letto + Vector3.UP * 0.3, occhio_l):
		occhio_l = su_letto - lato_l * 1.3 + Vector3.UP * 0.35
	await _foto("sdraiato_fianco", occhio_l, su_letto + Vector3.UP * 0.25, 70.0)
	SC._alzati("A")
	await _attendi(0.3)


## Il rimprovero, con la telecamera del giocatore. A con l'estintore in mano davanti all'agente: A, il rimproverato,
## legge la frase nel riquadro e il fumetto non ce l'ha (rimprovero_rimproverato). Poi B con l'estintore, C poco
## dietro l'agente, e A che guarda di lato: il fumetto sopra l'agente, senza coprire i nomi (rimprovero_visto).
func _rimprovero() -> void:
	var O: Node = Gioco.oggetti
	_altri_via()
	await _metti("pt", 24.0, 6.0, 0.0)
	var ag: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Ag. Rossi", "piano": "pt", "x": 26.6, "y": 6.0, "dir": 180.0})
	var t0 := Time.get_ticks_msec()
	while (Sim.persona_id(ag).is_empty() or not Sim.persona_id(ag).get("visibile", false)) and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
	var rig := TelecameraGiocatore.di()
	rig.set_process(true)
	rig.set_physics_process(true)
	rig.camera.make_current()
	rig.imbardata = Mondo.rot_y(0.0) + 0.5
	rig.beccheggio = -0.12
	rig.salta_al_bersaglio()
	Gioco.sguardo.filtro_osservatori = func(o: Dictionary) -> bool: return o["tipo"] != "telecamera" and int(o["id"]) == ag
	O.prendi_da("A", "staffa_estintore_mensa")
	t0 = Time.get_ticks_msec()
	while Gioco.sguardo.indicatore("A")["fase"] != "rimprovero" and Time.get_ticks_msec() - t0 < 6000:
		await get_tree().process_frame
	await _attendi(0.8)
	if Gioco.sguardo.indicatore("A")["fase"] != "rimprovero":
		_mancate.append("rimprovero (A non è stato rimproverato)")
	if not get_tree().get_nodes_in_group("scena_fumetti").is_empty():
		_mancate.append("rimprovero (il rimproverato ha il fumetto)")
	await _foto_gioco("rimprovero_rimproverato")
	t0 = Time.get_ticks_msec()
	while Gioco.sguardo.indicatore("A")["fase"] != "" and Time.get_ticks_msec() - t0 < 12000:
		await get_tree().process_frame
	# B rimproverato, visto da A
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	await _metti("pt", 23.2, 7.6, 0.0)
	var b := Gioco.giocatore("B")
	var c := Gioco.giocatore("C")
	b.teletrasporta(Mondo.a_mondo("pt", 25.0, 6.0, 0.02), Mondo.rot_y(0.0))
	c.teletrasporta(Mondo.a_mondo("pt", 27.4, 6.5, 0.02), Mondo.rot_y(180.0))
	O.prendi_da("B", "staffa_estintore_mensa")
	await _attendi(0.5)
	Gioco.scena.rimprovera("B", ag, Gioco.scena.infrazione("B"))
	rig.imbardata = Mondo.rot_y(0.0) + 0.45
	rig.salta_al_bersaglio()
	await _attendi(0.8)
	if get_tree().get_nodes_in_group("scena_fumetti").is_empty():
		_mancate.append("rimprovero (chi guarda non ha il fumetto)")
	await _foto_gioco("rimprovero_visto")
	t0 = Time.get_ticks_msec()
	while Gioco.sguardo.indicatore("B")["fase"] != "" and Time.get_ticks_msec() - t0 < 12000:
		await get_tree().process_frame
	rig.set_process(false)
	rig.set_physics_process(false)
	_cam.make_current()


## Una foto dalla telecamera del giocatore, così com'è.
func _foto_gioco(nome: String) -> void:
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://foto/scena_%s.png" % nome)
	_immagini[nome] = img
	_fatte.append(nome)
	print("foto: scena_%s" % nome)


## Il centro dell'estintore appeso (o della staffa, se è vuota).
func _centro(s: Node3D, O: Node) -> Vector3:
	var dentro: Array = O.contenuto(String(s.name))
	var n: Node3D = O.nodo(dentro[0]) if dentro.size() == 1 else null
	if n == null:
		return s.global_position + Vector3.UP * 0.2
	var box := AABB()
	var primo := true
	for vi in n.find_children("*", "VisualInstance3D", true, false) + ([n] if n is VisualInstance3D else []):
		var b: AABB = (vi as VisualInstance3D).global_transform * (vi as VisualInstance3D).get_aabb()
		box = b if primo else box.merge(b)
		primo = false
	return box.get_center()


## Fra i due punti non c'è niente di solido (il punto di vista non è dietro un muro).
func _libera(da: Vector3, a: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(da, a, Mondo.STRATO_MONDO | Mondo.STRATO_VISTA)
	return _partita.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _metti(piano: String, x: float, y: float, gradi: float) -> void:
	var g := Gioco.giocatore("A")
	g.teletrasporta(Mondo.a_mondo(piano, x, y, 0.02), Mondo.rot_y(gradi))
	await _attendi(0.4)


func _foto(nome: String, occhio: Vector3, guarda: Vector3, fov: float) -> void:
	_cam.fov = fov
	_cam.global_position = occhio
	_cam.look_at(guarda)
	var pop := _partita.get_node_or_null("Popolazione")
	if pop and pop.has_method("salta"):
		pop.salta()
	var vis := _partita.get_node_or_null("Edificio/Visibilita")
	if vis and vis.has_method("aggiorna_subito"):
		vis.aggiorna_subito()
	var edificio: Node = _partita.get_node_or_null("Edificio")
	if edificio and edificio.has_method("_aggiorna_luci"):
		edificio.call("_aggiorna_luci", true)
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://foto/scena_%s.png" % nome)
	_immagini[nome] = img
	_fatte.append(nome)
	print("foto: scena_%s" % nome)


## Un foglio con più foto, rimpicciolite, `colonne` per riga.
func _foglio(nome: String, nomi: Array[String], colonne: int) -> void:
	if nomi.is_empty():
		return
	var w := 1600 / colonne
	var h := w * 9 / 16
	var righe := ceili(float(nomi.size()) / colonne)
	var foglio := Image.create(w * colonne, h * righe, false, Image.FORMAT_RGB8)
	for i in nomi.size():
		var im: Image = (_immagini[nomi[i]] as Image).duplicate()
		im.convert(Image.FORMAT_RGB8)
		im.resize(w - 4, h - 4, Image.INTERPOLATE_BILINEAR)
		foglio.blit_rect(im, Rect2i(0, 0, w - 4, h - 4), Vector2i((i % colonne) * w + 2, (i / colonne) * h + 2))
	foglio.save_png("res://foto/scena_%s.png" % nome)
	print("foglio: scena_%s (%s)" % [nome, ", ".join(nomi)])


func _attendi(secondi: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secondi * 1000.0:
		await get_tree().process_frame
