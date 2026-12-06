extends Node
## Fotografie dei posti degli oggetti che servono a giocare (REGOLE.md, «Gli oggetti che servono a giocare»), da
## guardare a occhio prima e dopo:
##   strumenti/foto.sh res://test/gioco_oggetti/foto_giocare.tscn -- [--prefisso prima] [--vista nome] [--ora 10:40]
##        [--senza-oggetti] [--caduti] [--radio] [--lavagna]
## La partita vera: la simulazione gira qualche secondo all'ora data, poi si ferma e persone, giocatori e interfaccia
## si nascondono. --senza-oggetti: la stessa partita senza la lavagna, la pila, i secchi, la mensola e la radio (il
## «prima»). --caduti: la pila e i secchi per terra. --radio: la radio accesa (la spia). --lavagna: in più la foto
## dello schermo con la lavagna letta (foto/giocare_<prefisso>_lavagna_hud.png), l'interfaccia accesa.
## Le foto vanno in foto/giocare_<prefisso>_<vista>.png.

const NUOVI := ["box_lavagna_turni", "mensa_pila_vassoi", "cucina_secchio_lamiera", "deposito_secchio_lamiera",
	"sala_comune_mensola_radio", "sala_comune_radio"]

## nome, piano, occhio x, y, altezza, guarda x, y, altezza (altezze dal pavimento del piano)
const VISTE := [
	["box_vetro", "pt", 41.25, 4.3, 1.65, 43.25, 1.95, 1.5],
	["box_spalle", "pt", 41.3, 5.6, 2.0, 43.25, 1.95, 1.4],
	["mensa_pila", "pt", 10.0, 14.8, 1.6, 8.7, 12.3, 0.35],
	["mensa_largo", "pt", 4.0, 17.5, 1.8, 9.0, 12.4, 0.6],
	["cucina_secchio", "pt", 8.2, 27.5, 1.55, 9.36, 29.7, 0.2],
	["deposito_secchio", "s", 8.2, 28.4, 1.55, 10.3, 29.6, 0.2],
	["sala_comune_radio", "pt", 21.2, 6.6, 1.6, 22.6, 4.0, 1.5],
	["sala_comune_largo", "pt", 15.5, 7.6, 1.8, 25.0, 4.0, 1.2],
]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var prefisso := _arg(a, "--prefisso", "dopo")
	var solo := _arg(a, "--vista", "")
	var ora := _arg(a, "--ora", "10:40")
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	Sim.avvia(3, {"ora": ora})
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 6000:
		await get_tree().process_frame
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	cam.far = 300.0
	add_child(cam)
	cam.make_current()
	var vis: Node = partita.get_node("Edificio").get_node_or_null("Visibilita")
	var edificio: Node = partita.get_node_or_null("Edificio")
	if a.has("--lavagna") and Gioco.lavagna:
		# lo schermo di chi ha appena letto la lavagna dal vetro del box (la simulazione ancora accesa)
		Rete.chiedi_personaggio("A")
		while Gioco.mio() != "A":
			await get_tree().process_frame
		Gioco.lavagna.leggi("A")
		await _scatta(cam, vis, edificio, VISTE[0], "res://foto/giocare_%s_lavagna_hud.png" % prefisso)
		Gioco.interfaccia.chiudi_riquadri()
	Sim.ferma()
	partita.get_node("Popolazione").visible = false
	partita.get_node("Giocatori").visible = false
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var arredi: Node = partita.get_node("Arredi")
	if a.has("--senza-oggetti"):
		for id in NUOVI:
			var n: Node3D = arredi.call("trova", id)
			if n:
				n.visible = false
	if a.has("--caduti") and Gioco.rumorosi:
		for id: String in Gioco.rumorosi.oggetti():
			Rete.imposta_stato("rumorosi/" + id, {"caduto": true, "da": "", "t": Sim.tempo()})
	if a.has("--radio") and Gioco.distrazioni:
		Gioco.distrazioni.accendi("sala_comune_radio", true)
	for k in 30:
		await get_tree().process_frame
	var fatte := 0
	for v in VISTE:
		if solo != "" and v[0] != solo:
			continue
		await _scatta(cam, vis, edificio, v, "res://foto/giocare_%s_%s.png" % [prefisso, v[0]])
		fatte += 1
	get_tree().quit(0 if fatte > 0 else 1)


func _scatta(cam: Camera3D, vis: Node, edificio: Node, v: Array, file: String) -> void:
	cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
	cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
	if vis and vis.has_method("aggiorna_subito"):
		vis.aggiorna_subito()
	if edificio and edificio.has_method("_aggiorna_luci"):
		edificio.call("_aggiorna_luci", true)
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)
	print("foto: ", file.trim_prefix("res://"))


func _arg(a: PackedStringArray, nome: String, predefinito: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else predefinito
