extends RefCounted
## Fotografie delle inferriate sui corridoi (strumenti/inferriate.js) in una partita vera, con lo schermo finto. Si
## entra come un giocatore nuovo (Ospita, Inizia) e, con nessuno che guarda (filtro dello sguardo), si fotografa:
##  - in terza persona, con la telecamera del giocatore e l'interfaccia (la minimappa, con le inferriate): A nel
##    corridoio dell'Ala B davanti alla mensa, D nel corridoio dell'Ala C davanti alla biblioteca, B nel corridoio di
##    servizio del sotterraneo davanti alla lavanderia;
##  - con una telecamera libera all'altezza degli occhi, dai corridoi verso le stanze e dalle stanze verso i corridoi:
##    mensa e cucina, lavanderia, officina, biblioteca, infermeria, sala comune del primo piano, i corridoi del primo
##    piano (uffici, ristoro, sala controllo, spogliatoio), il sotterraneo, l'atrio e la portineria, le docce;
##  - le stesse di alcuni posti al buio (il blackout della via, Rete «buio»); la minimappa e la mappa grande (M) del
##    piano terra, del primo piano e del sotterraneo.
## Alle 06:50 (le celle chiuse, la «notte» del gioco: le luci sono quelle del giorno) e poi alle 09:30, con la gente in
## giro. Le foto vanno in foto/inferriate_<nome>.png.
## Uso (dalla cartella gioco/):
##   strumenti/foto.sh -s res://test/gioco_base/attore_gioco.gd -- --copione res://test/collaudo/copioni/foto_inferriate.gd \
##       --nome Foto --dir /tmp/foto_inferriate --porta 24830 --limite 1500

const Aiuto := preload("res://test/collaudo/copioni/aiuto.gd")

## nome, piano, occhio x, y, altezza, guarda x, y, altezza (altezze dal pavimento del piano)
const LIBERE := [
	["ala_b_mensa", "pt", 12.2, 21.6, 1.45, 8.0, 18.9, 0.9],
	["ala_b_cucina", "pt", 12.15, 24.7, 1.45, 8.0, 22.6, 1.0],
	["ala_b_corridoio", "pt", 12.2, 33.2, 1.6, 11.0, 17.0, 1.2],
	["mensa_dentro", "pt", 5.0, 19.0, 1.5, 10.6, 18.9, 1.4],
	["lavanderia_corridoio", "s", 12.1, 23.6, 1.45, 7.0, 20.5, 0.9],
	["lavanderia_dentro", "s", 6.0, 19.0, 1.5, 10.6, 21.1, 1.4],
	["scivolo_corridoio", "s", 12.2, 12.8, 1.45, 8.0, 10.0, 0.9],
	["sotterraneo_corridoio", "s", 12.2, 33.2, 1.6, 11.3, 10.0, 1.2],
	["officina_corridoio", "pt", 21.6, 35.0, 1.45, 23.8, 39.5, 0.9],
	["officina_dentro", "pt", 22.4, 39.6, 1.5, 24.0, 36.4, 1.4],
	["corridoio_ala_d", "pt", 40.2, 35.4, 1.6, 14.0, 35.8, 1.2],
	["visite_corridoio", "pt", 33.6, 35.0, 1.45, 31.6, 39.0, 0.9],
	["controllo_matricola", "pt", 41.8, 35.4, 1.5, 45.0, 34.2, 1.3],
	["biblioteca_corridoio", "pt", 42.9, 31.2, 1.45, 46.0, 27.3, 1.0],
	["biblioteca_dentro", "pt", 50.0, 26.4, 1.5, 43.4, 27.9, 1.3],
	["infermeria_lettino", "pt", 42.0, 13.2, 1.45, 45.6, 13.4, 0.8],
	["infermeria_corridoio", "pt", 42.1, 22.4, 1.5, 45.0, 19.0, 0.9],
	["infermeria_dentro", "pt", 46.6, 18.0, 1.5, 43.4, 20.3, 1.4],
	["corridoio_ala_c", "pt", 42.2, 33.4, 1.6, 42.4, 13.0, 1.2],
	["atrio_portineria", "pt", 51.0, 41.4, 1.6, 46.6, 36.8, 1.2],
	["docce_alta", "pt", 7.4, 7.2, 1.5, 7.4, 5.6, 1.9],
	["spaccio_posta", "pt", 48.4, 6.8, 1.5, 44.8, 6.8, 1.2],
	["sala_comune_p1", "p1", 9.6, 7.2, 1.5, 7.3, 3.0, 0.9],
	["corridoio_uffici_p1", "p1", 46.4, 35.4, 1.6, 30.0, 36.8, 1.2],
	["uffici_dentro_p1", "p1", 40.8, 40.0, 1.5, 40.8, 36.4, 1.4],
	["corridoio_agenti_p1", "p1", 42.2, 34.6, 1.6, 42.6, 18.0, 1.2],
	["ristoro_corridoio_p1", "p1", 42.1, 26.6, 1.45, 47.0, 24.2, 1.0],
	["sala_controllo_p1", "p1", 44.0, 7.2, 1.45, 46.5, 3.0, 1.0],
	["direttore_p1", "p1", 25.4, 35.0, 1.45, 23.4, 39.0, 0.9],
]
const AL_BUIO := ["ala_b_mensa", "officina_corridoio", "lavanderia_corridoio", "infermeria_lettino", "corridoio_uffici_p1"]
## in terza persona: personaggio, piano, dove, verso dove guarda
const GIOCATORE := [
	["A", "pt", 11.7, 22.8, 9.0, 19.6],
	["D", "pt", 42.2, 31.8, 45.5, 27.8],
	["B", "s", 12.0, 25.6, 8.0, 21.6],
	["C", "pt", 20.2, 35.6, 23.6, 38.5],
	["A", "p1", 44.0, 35.2, 40.8, 37.5],
	["A", "pt", 10.98, 19.8, 13.0, 19.8],          # spalle all'inferriata della mensa: la telecamera resta di qua
]

var a: Object
var h: RefCounted
var cam: Camera3D


func esegui(attore: Object) -> void:
	a = attore
	h = Aiuto.new(a)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	a.change_scene_to_file("res://scene/principale.tscn")
	await a.aspetta(func() -> bool: return a.current_scene != null and a.current_scene.has_method("_su_ospita"), 20.0, "il menu iniziale c'è")
	var menu: Node = a.current_scene
	await a.pausa(1.0)
	var campo: LineEdit = menu.get("_campo_nome")
	if campo:
		campo.text = "Inferriate"
	menu.call("_su_ospita")
	await a.aspetta(func() -> bool: return a.rete.in_sessione(), 20.0, "ospito")
	await a.pausa(1.0)
	menu.call("_su_inizia")
	await a.aspetta(func() -> bool: return a.in_partita(), 40.0, "la partita comincia")
	await a.pausa(3.0)
	a.nota("in partita con %s, alle %s" % [a.mio(), Sim.ora()])
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	# --- alle 06:50: la «notte» del gioco (celle chiuse, la gente a letto) --------------------------------------------
	await _libere(["ala_b_mensa", "lavanderia_corridoio", "corridoio_uffici_p1"], "notte_")
	# --- di giorno, con la gente in giro ------------------------------------------------------------------------------
	_telecamera_giocatore(true)
	Engine.time_scale = 10.0
	await a.aspetta(func() -> bool: return fmod(Sim.minuto(), 1440.0) >= 9 * 60 + 30, 200.0, "le 09:30")
	Engine.time_scale = 1.0
	for v in GIOCATORE:
		if a.mio() != v[0]:
			await h.prendi(v[0])
		await h.metti(v[0], v[1], v[2], v[3], v[4], v[5])
		await a.pausa(1.2)
		await foto("giocatore_%s_%s_%d" % [v[0], v[1], GIOCATORE.find(v)])
	var tutte: Array = []
	for v in LIBERE:
		tutte.append(v[0])
	await _libere(tutte, "")
	# --- la mappa grande (M) del piano dove sono: piano terra, primo piano, sotterraneo -------------------------------
	for m in [["A", "pt", 11.7, 22.8, 9.0, 19.6], ["A", "p1", 44.0, 35.2, 40.8, 37.5], ["B", "s", 12.0, 25.6, 8.0, 21.6]]:
		if a.mio() != m[0]:
			await h.prendi(m[0])
		await h.metti(m[0], m[1], m[2], m[3], m[4], m[5])
		await a.pausa(0.8)
		await foto("minimappa_" + m[1])
		var ev := InputEventAction.new()
		ev.action = "mappa"
		ev.pressed = true
		Input.parse_input_event(ev)
		await a.pausa(1.0)
		await foto("mappa_" + m[1])
		for p in a.get_nodes_in_group("pagine_regole"):
			if p.call("aperta"):
				p.call("chiudi")
		await a.pausa(0.5)
	# --- al buio (il blackout della via) ------------------------------------------------------------------------------
	Rete.imposta_stato("buio", true)
	await a.pausa(1.5)
	await _libere(AL_BUIO, "buio_")
	Rete.imposta_stato("buio", false)
	_telecamera_giocatore(true)
	await a.pausa(0.5)
	a.nota("foto delle inferriate fatte")


## Le viste con la telecamera libera, senza interfaccia.
func _libere(nomi: Array, prefisso: String) -> void:
	_telecamera_giocatore(false)
	for v in LIBERE:
		if not v[0] in nomi:
			continue
		cam.global_position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
		cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
		var vis: Node = Gioco.edificio().get_node_or_null("Visibilita")
		if vis and vis.has_method("aggiorna_subito"):
			vis.aggiorna_subito()
		var e: Node = Gioco.edificio()
		if e and e.has_method("_aggiorna_luci"):
			e.call("_aggiorna_luci", true)
		await a.pausa(0.8)
		await foto(prefisso + v[0])
	_telecamera_giocatore(true)


## Accende (true) la telecamera del giocatore e l'interfaccia, o le spegne e mette quella libera.
func _telecamera_giocatore(si: bool) -> void:
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 75.0
		cam.near = 0.05
		a.current_scene.add_child(cam)
	var rig: Node = a.get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(si)
		rig.set_physics_process(si)
	for c in a.current_scene.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = si
	if si:
		var c3 := rig.get("camera") as Camera3D if rig else null
		if c3:
			c3.make_current()
	else:
		cam.make_current()


func foto(nome: String) -> void:
	for k in 3:
		await a.process_frame
	await RenderingServer.frame_post_draw
	var img: Image = a.root.get_viewport().get_texture().get_image()
	img.save_png("res://foto/inferriate_%s.png" % nome)
	a.nota("foto inferriate_%s (%s)" % [nome, Sim.ora()])
