extends RefCounted
## Fotografie delle porte delle celle in partita (le inferriate, senza il blindo), con lo schermo finto. Si entra come un
## giocatore nuovo (Ospita, Inizia); alle 06:50 le celle sono chiuse e i detenuti dentro (la «notte»): la cella dei
## giocatori da dentro, la sala comune dell'Ala B dai due lati. Poi il tempo corre fino alle 07:40 e si aprono tutte le
## porte delle celle (il «giorno»): le stesse viste, un ballatoio del primo piano dai due capi, le celle d'isolamento
## del sotterraneo, il numero di una cella da vicino e la vista del giocatore davanti alla sua cella.
## Le viste con «da», «a» sono fatte con una telecamera libera (senza interfaccia); «cella_giocatori» ha l'inquadratura
## di foto/partita_cella_giocatori.png (test/integrazione/foto_partita.gd). Le foto vanno in foto/celle_*.png.
## Uso (dalla cartella gioco/):
##   strumenti/foto.sh -s res://test/gioco_base/attore_gioco.gd -- --copione res://test/collaudo/copioni/foto_celle.gd \
##       --nome Foto --dir /tmp/foto_celle --porta 24810 --limite 1500

const Aiuto := preload("res://test/collaudo/copioni/aiuto.gd")

const NOTTE := [
	# nome, piano, occhio x, y, altezza, guarda x, y, altezza
	["cella_giocatori_chiusa", "pt", 26.6, 3.4, 1.7, 24.0, 0.6, 1.0],
	["cella_giocatori_porta_chiusa", "pt", 25.6, 1.2, 1.6, 24.35, 5.0, 1.2],
	["ala_nord_chiuse", "pt", 19.0, 7.6, 1.7, 32.0, 3.0, 1.2],
	["ala_sud_chiuse", "pt", 36.0, 4.4, 1.7, 22.0, 9.0, 1.2],
]
const GIORNO := [
	["cella_giocatori_aperta", "pt", 26.6, 3.4, 1.7, 24.0, 0.6, 1.0],
	["cella_giocatori_porta_aperta", "pt", 25.6, 1.2, 1.6, 24.35, 5.0, 1.2],
	["ala_nord_aperte", "pt", 19.0, 7.6, 1.7, 32.0, 3.0, 1.2],
	["ala_sud_aperte", "pt", 36.0, 4.4, 1.7, 22.0, 9.0, 1.2],
	["ala_fila_aperte", "pt", 40.4, 5.9, 2.2, 14.0, 4.6, 0.9],
	["ballatoio_nord_aperte", "p1", 14.8, 4.5, 1.7, 34.0, 3.4, 1.2],
	["ballatoio_nord_da_est", "p1", 39.2, 4.6, 1.8, 20.0, 4.4, 0.9],
	["ballatoio_sud_dall_alto", "p1", 30.0, 5.6, 2.6, 26.0, 8.3, 0.0],
	["isolamento_aperte", "s", 15.0, 6.4, 1.75, 17.5, 4.4, 1.7],
	["isolamento_cella", "s", 18.3, 6.2, 1.6, 17.45, 1.5, 0.9],
	["numero_da_vicino", "pt", 24.35, 5.3, 1.9, 24.35, 3.8, 2.3],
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
		campo.text = "Celle"
	menu.call("_su_ospita")
	await a.aspetta(func() -> bool: return a.rete.in_sessione(), 20.0, "ospito")
	await a.pausa(1.0)
	menu.call("_su_inizia")
	await a.aspetta(func() -> bool: return a.in_partita(), 40.0, "la partita comincia")
	await a.pausa(3.0)
	a.nota("in partita con %s, alle %s" % [a.mio(), Sim.ora()])
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	var celle: Array = []
	for p: Porta in Gioco.edificio().porte().values():
		if p.tipo == "bd" and p.modello == "A3-porta-cella":
			celle.append(p.id)
	a.controlla(celle.size() == 36, "36 porte di cella (sono %d)" % celle.size())
	# --- la «notte»: prima delle 07:00 le celle sono chiuse ----------------------------------------------------------
	var chiuse := 0
	for id in celle:
		if not Gioco.porte.aperta_qui(id):
			chiuse += 1
	a.nota("alle %s porte delle celle chiuse: %d su %d" % [Sim.ora(), chiuse, celle.size()])
	await foto("vista_giocatore_chiusa")
	await _libere(NOTTE)
	# --- il «giorno»: si va alle 07:40 e si aprono tutte ------------------------------------------------------------
	_telecamera_giocatore(true)
	Engine.time_scale = 10.0
	await a.aspetta(func() -> bool: return fmod(Sim.minuto(), 1440.0) >= 7 * 60 + 40, 120.0, "le 07:40")
	Engine.time_scale = 1.0
	for id in celle:
		Gioco.porte.apri(id, 0.0)
	await a.pausa(1.5)
	var aperte := 0
	for id in celle:
		if Gioco.porte.aperta_qui(id) and Gioco.porte.porta(id).progresso() > 0.99:
			aperte += 1
	a.controlla(aperte == celle.size(), "alle %s tutte le porte delle celle aperte (%d)" % [Sim.ora(), aperte])
	# il giocatore davanti alla sua cella, con la telecamera sua
	await h.metti(a.mio(), "pt", 25.6, 5.6, 24.35, 3.8)
	await a.pausa(1.0)
	await foto("vista_giocatore_aperta")
	await _libere(GIORNO)
	_telecamera_giocatore(true)
	for id in celle:
		Gioco.porte.chiudi(id)
	await a.pausa(1.0)
	a.nota("foto delle celle fatte")


## Le viste con la telecamera libera, senza interfaccia.
func _libere(viste: Array) -> void:
	_telecamera_giocatore(false)
	for v in viste:
		cam.global_position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
		cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
		var vis: Node = Gioco.edificio().get_node_or_null("Visibilita")
		if vis and vis.has_method("aggiorna_subito"):
			vis.aggiorna_subito()
		await a.pausa(0.8)
		await foto(v[0])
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
	img.save_png("res://foto/celle_%s.png" % nome)
	a.nota("foto celle_%s (%s)" % [nome, Sim.ora()])
