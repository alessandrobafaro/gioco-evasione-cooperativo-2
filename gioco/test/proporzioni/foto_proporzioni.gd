extends Node
## Fotografie delle proporzioni: persone accanto a porte, arredi e oggetti, sempre con le stesse inquadrature, per
## confrontare a occhio prima e dopo un ritocco di Mondo.SCALA_PERSONE, di Mondo.SCALA_ALTEZZE o di
## dati/proporzioni.json. La partita intera (edificio, arredi, persone della simulazione alle 12:40, a pranzo, i quattro
## giocatori messi accanto alle cose); le foto vanno in foto/proporzioni_<prefisso><nome>.png.
## Uso (dalla cartella gioco/):
##   strumenti/foto.sh res://test/proporzioni/foto_proporzioni.tscn [-- --prefisso dopo_] [--solo cella_letto] [--ora 12:00 --anticipo 40]

# nome, piano, occhio x, y, altezza, guarda x, y, altezza, [giocatori: [chi, x, y, verso x, verso y]]
# (la telecamera è libera; i giocatori stanno sullo stesso piano della vista)
const VISTE := [
	["ala_inferriate", "pt", 20.6, 6.9, 1.45, 25.6, 3.6, 1.0, [["A", 24.85, 4.35, 24.85, 6.0], ["B", 23.2, 4.6, 26.0, 4.6]]],
	["cella_letto", "pt", 24.3, 3.55, 1.5, 26.6, 0.6, 0.8, [["A", 25.9, 2.5, 24.5, 2.0]]],
	["cella_lavabo", "pt", 26.6, 3.4, 1.5, 24.0, 0.6, 0.9, [["A", 24.9, 1.6, 26.6, 2.6]]],
	["mensa", "pt", 9.9, 12.9, 1.7, 3.5, 19.0, 0.8, [["A", 6.8, 15.4, 4.0, 15.4]]],
	["cucina", "pt", 9.8, 29.0, 1.6, 3.0, 24.0, 1.0, [["A", 5.6, 26.3, 4.0, 26.3]]],
	["lavanderia", "s", 9.8, 13.0, 1.6, 2.0, 22.0, 0.8, [["A", 4.2, 16.2, 2.0, 16.2], ["B", 6.6, 20.2, 6.6, 22.0]]],
	["officina", "pt", 14.0, 37.5, 1.6, 24.0, 43.0, 1.0, [["C", 17.6, 39.2, 17.6, 41.0]]],
	["docce", "pt", 9.8, 5.0, 1.6, 2.0, 1.0, 1.0, [["A", 5.5, 3.2, 3.0, 3.2]]],
	["infermeria", "pt", 44.0, 13.0, 1.6, 48.5, 21.0, 0.9, [["A", 45.6, 15.0, 45.6, 17.0]]],
	["sala_comune", "pt", 15.0, 6.0, 1.6, 30.0, 6.0, 1.2, [["A", 18.4, 5.0, 20.0, 5.0]]],
	["biblioteca", "pt", 44.0, 22.6, 1.6, 53.0, 28.5, 0.9, [["A", 47.0, 24.3, 49.0, 24.3]]],
	["corridoio_servizio", "s", 11.8, 12.0, 1.6, 11.8, 4.0, 1.0, [["B", 11.4, 5.4, 11.4, 4.0, "M1_Giallo_Agente"]]],
	["ballatoio", "p1", 16.0, 4.75, 1.6, 26.0, 5.6, 1.0, [["A", 19.0, 4.55, 19.0, 6.0]]],
	["scale", "pt", 33.4, 6.4, 1.5, 38.0, 6.0, 1.6, [["A", 35.6, 6.6, 37.0, 6.6]]],
	["portineria", "pt", 46.6, 34.6, 1.6, 49.0, 38.4, 0.9, [["A", 48.0, 36.2, 48.0, 37.5]]],
	["atrio_portone", "pt", 47.0, 39.4, 1.6, 52.0, 43.8, 1.2, [["A", 49.2, 43.0, 50.0, 43.8]]],
	["generatore", "s", 7.6, 35.2, 1.6, 1.5, 40.0, 1.0, [["B", 5.0, 37.0, 3.0, 38.0]]],
	["contatori", "s", 12.6, 3.5, 1.5, 11.0, 0.4, 1.0, [["A", 11.2, 2.4, 11.2, 0.5]]],
	["centrale", "s", 10.2, 5.2, 1.6, 2.0, 1.0, 1.0, [["B", 7.0, 3.6, 7.0, 1.0]]],
	["cortile", "pt", 15.0, 32.0, 2.0, 30.0, 20.0, 1.0, [["A", 18.0, 29.0, 18.0, 27.0]]],
	["visite", "pt", 30.0, 37.0, 1.6, 40.0, 43.0, 0.8, [["A", 32.0, 39.0, 33.0, 39.0]]],
	["spaccio", "pt", 43.8, 8.4, 1.6, 48.5, 11.6, 1.0, [["A", 46.0, 9.5, 46.0, 11.6]]],
	["ufficio", "p1", 35.0, 37.0, 1.6, 46.0, 43.5, 0.8, [["A", 38.0, 39.0, 40.0, 39.0]]],
	["porta_ufficio", "p1", 35.6, 34.9, 1.4, 38.7, 36.4, 1.0, [["A", 37.75, 35.95, 36.0, 35.0]]],
	["cancello_corridoio", "pt", 11.9, 19.8, 1.4, 10.6, 15.9, 1.0, [["B", 11.25, 16.75, 11.9, 19.8, "M1_Giallo_Agente"]]],
]

const TastiVista := preload("res://test/isometrica/tasti_vista.gd")

var prefisso := ""
var solo := ""
var cam: Camera3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.has("--prefisso") and a.find("--prefisso") + 1 < a.size():
		prefisso = a[a.find("--prefisso") + 1]
	if a.has("--solo") and a.find("--solo") + 1 < a.size():
		solo = a[a.find("--solo") + 1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	var ora := "12:40"
	if a.has("--ora") and a.find("--ora") + 1 < a.size():
		ora = a[a.find("--ora") + 1]
	Sim.avvia(3, {"ora": ora})
	# --anticipo M: la simulazione corre M minuti di gioco in fretta (la mensa piena: --ora 12:00 --anticipo 40)
	if a.has("--anticipo") and a.find("--anticipo") + 1 < a.size():
		var fino := Sim.minuto() + float(a[a.find("--anticipo") + 1])
		Sim.secondi_per_minuto = 0.2
		while Sim.minuto() < fino:
			await get_tree().process_frame
		Sim.secondi_per_minuto = 3.0
	cam = Camera3D.new()
	cam.fov = 70
	add_child(cam)
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 5000:
		await get_tree().process_frame
	# le foto mettono i giocatori di colpo anche dove è vietato: nessuno li vede
	if Gioco.sguardo:
		Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	var rig: TelecameraGiocatore = get_tree().get_first_node_in_group("telecamera_giocatore")
	# niente HUD, nomi e minimappa: si guardano le proporzioni
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	# --- con la vista isometrica del gioco: attraverso la porta della cella, poi con la leva in mano
	if _vuole("porta_isometrica"):
		await _metti("A", "pt", 24.35, 5.0, 24.35, 1.0)
		rig.quarto = 0
		rig.salta_al_bersaglio()
		Gioco.porte.apri("pt:48", 0.0)
		await _cammina("A", Vector2(0, -1), 1.15)
		await _foto("porta_isometrica")
		await _cammina("A", Vector2(0, -1), 0.6)
		await _foto("porta_isometrica_2")
	if _vuole("in_mano"):
		Gioco.oggetti.sposta("piede_di_porco", {"a": "mano", "chi": "A"})
		await _metti("A", "pt", 30.0, 6.0, 33.0, 6.0)
		rig.quarto = 1
		rig.zoom = 8.0
		rig.salta_al_bersaglio()
		await _pausa(0.8)
		await _foto("in_mano_isometrica")
		rig.zoom = TelecameraGiocatore.zoom_scelto()
	rig.set_process(false)
	rig.set_physics_process(false)
	cam.make_current()
	if _vuole("in_mano"):
		_inquadra("pt", 31.2, 5.0, 1.25, 30.0, 6.0, 0.9)
		await _foto("in_mano")
		Gioco.oggetti.sposta("piede_di_porco", {"a": "dentro", "in": "officina_pannello"})
	if _vuole("carrello"):
		await _metti("D", "pt", 5.87, 9.75, 5.87, 11.0)
		Gioco.movimenti.spingi("D", "biancheria_carrello_1")
		await _pausa(0.8)
		var d := Gioco.giocatore("D")
		_inquadra("pt", d.global_position.x + 1.6, d.global_position.z + 1.3, 1.2, d.global_position.x, d.global_position.z - 0.5, 0.7)
		await _foto("carrello")
		Gioco.movimenti.lascia_arredo("D")
	for v in VISTE:
		if not _vuole(v[0]):
			continue
		for g in v[8]:
			var nome: String = g[0]
			if g.size() > 5:
				Gioco.giocatore(nome).imposta_aspetto(g[5])
			await _metti(nome, v[1], g[1], g[2], g[3], g[4])
		await _pausa(0.6)
		_inquadra(v[1], v[2], v[3], v[4], v[5], v[6], v[7])
		await _foto(v[0])
		# i giocatori tornano in fondo alla sala comune, fuori dalle viste che seguono
		var k := 0
		for g in v[8]:
			await _metti(g[0], "pt", 40.0, 4.3 + k * 0.9, 41.0, 4.3 + k * 0.9)
			k += 1
	get_tree().quit()


func _vuole(nome: String) -> bool:
	return solo == "" or solo == nome


func _gira(da: Vector2, a: Vector2) -> float:
	return Mondo.rot_y(rad_to_deg(atan2(a.y - da.y, a.x - da.x)))


func _metti(chi: String, piano: String, x: float, y: float, gx: float, gy: float) -> void:
	var g := Gioco.giocatore(chi)
	if g == null:
		return
	g.teletrasporta(Mondo.a_mondo(piano, x, y, 0.02), _gira(Vector2(x, y), Vector2(gx, gy)))
	await _pausa(0.3)


## Fa camminare il personaggio che controllo nella direzione di pianta data per `secondi`, con i tasti veri (quelli
## che nella vista di adesso vanno da quella parte).
func _cammina(chi: String, dir: Vector2, secondi: float) -> void:
	TastiVista.premi_vettore(Vector3(dir.x, 0.0, dir.y), TastiVista.imbardata_per(Gioco.giocatore(chi)))
	await _pausa(secondi)
	TastiVista.lascia()
	await _pausa(0.15)


func _inquadra(piano: String, x: float, y: float, h: float, gx: float, gy: float, gh: float) -> void:
	cam.global_position = Mondo.a_mondo(piano, x, y, h)
	cam.look_at(Mondo.a_mondo(piano, gx, gy, gh))


func _pausa(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(s * 1000.0):
		await get_tree().process_frame


func _foto(nome: String) -> void:
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://foto/proporzioni_%s%s.png" % [prefisso, nome])
	print("foto proporzioni_%s%s" % [prefisso, nome])
