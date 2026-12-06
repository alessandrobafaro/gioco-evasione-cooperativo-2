extends Node
## Fotografie delle ronde che si affacciano nelle stanze e della guardia in mensa (SimVariante, punti 9 e 10), per
## guardarle a occhio. La partita intera senza rete (seme 3): la simulazione corre a salti (Sim.avanza_subito) finché
## l'agente non è fermo sulla soglia della stanza; poi si ferma e si scatta da due punti: dal corridoio alle sue
## spalle e da dentro la stanza. Per la mensa si salta all'ora del pasto e si scatta dalla sala.
## Uso: strumenti/foto.sh res://test/integrazione/foto_ronde.tscn [-- --solo dispensa]
## Le foto: foto/ronde_<nome>_<punto>.png.

const AFFACCI := [
	# nome, agente, porta, soglia, [punto, occhio x, y, altezza, guarda x, y, altezza]...
	["dispensa", "A10", "pt:76", Vector2(7.95, 29.90), [
		["corridoio", 9.0, 28.0, 1.75, 7.6, 31.5, 1.1],
		["dentro", 7.7, 33.0, 1.6, 7.95, 29.9, 1.3],
		["angolo", 3.0, 32.0, 1.55, 7.95, 29.9, 1.3]]],
	["pulizie", "A8", "pt:44", Vector2(11.75, 3.90), [
		["corridoio", 12.7, 5.7, 1.75, 11.6, 2.6, 1.0],
		["dentro", 12.3, 2.0, 1.5, 11.75, 3.9, 1.3]]],
	["uffici", "A11", "p1:77", Vector2(45.45, 36.30), [
		["corridoio", 46.6, 34.6, 1.75, 45.2, 38.5, 1.1],
		["dentro", 46.4, 39.5, 1.6, 45.45, 36.3, 1.3]]],
]
const MENSA := [
	# nome, ora, occhio x, y, altezza, guarda x, y, altezza
	["mensa_cancello", "12:20", 10.2, 15.9, 1.8, 1.0, 16.5, 1.0],
	["mensa_dall_alto", "12:35", 10.2, 21.5, 2.6, 1.0, 14.0, 0.6],
]

var cam: Camera3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var solo := ""
	if a.has("--solo") and a.find("--solo") + 1 < a.size():
		solo = a[a.find("--solo") + 1]
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	Sim.usa_thread = false
	Sim.avvia(3, {"ora": "08:40"})
	cam = Camera3D.new()
	cam.fov = 70
	add_child(cam)
	for k in 30:
		await get_tree().process_frame
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	for c in partita.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	cam.make_current()
	for f in AFFACCI:
		if solo != "" and f[0] != solo:
			continue
		if not await fino_alla_soglia(f[1], f[2], f[3]):
			print("%s: %s non è arrivato sulla soglia" % [f[0], f[1]])
			continue
		await scatta_affaccio(f)
	for m in MENSA:
		if solo != "" and not String(m[0]).begins_with(solo):
			continue
		while fmod(Sim.minuto(), 1440.0) < Sim.motore.hhmm(m[1]):
			Sim.avanza_subito(10.0)
			await get_tree().process_frame
		await scatta(m[0], "pt", Vector3(m[2], m[3], m[4]), Vector3(m[5], m[6], m[7]))
	get_tree().quit()


## Fa correre la simulazione finché l'agente non è fermo sulla soglia della porta (affaccio in corso), al massimo
## due ore di gioco.
func fino_alla_soglia(codice: String, porta: String, soglia: Vector2) -> bool:
	var fatti := 0.0
	while fatti < 7200.0:
		var p: SimPersona = Sim.motore.persona_codice(codice)
		var b: SimLivello = p.base() if p else null
		if b and b.affaccio == porta and Vector2(p.x, p.y).distance_to(soglia) < 0.05 and p.anim == "guarda_in_giro":
			return true
		Sim.avanza_subito(0.1 if b and b.affaccio == porta else 1.0)
		fatti += 0.1 if b and b.affaccio == porta else 1.0
		if int(fatti) % 30 == 0:
			await get_tree().process_frame
	return false


func scatta_affaccio(f: Array) -> void:
	var piano: String = String(f[2]).split(":")[0]
	# ancora un secondo di simulazione (la porta si apre dopo 0,8 s), poi ferma, e le persone si mettono a posto
	Sim.avanza_subito(1.0)
	Sim.attiva = false
	var p: SimPersona = Sim.motore.persona_codice(f[1])
	print("%s alle %s: %s in (%.2f, %.2f) dir %.0f°, anim %s" % [f[0], Sim.ora(), f[1], p.x, p.y, rad_to_deg(p.dir), p.anim])
	for v in f[4]:
		await scatta("%s_%s" % [f[0], v[0]], piano, Vector3(v[1], v[2], v[3]), Vector3(v[4], v[5], v[6]))
	Sim.attiva = true


func scatta(nome: String, piano: String, occhio: Vector3, guarda: Vector3) -> void:
	cam.position = Mondo.a_mondo(piano, occhio.x, occhio.y, occhio.z)
	cam.look_at(Mondo.a_mondo(piano, guarda.x, guarda.y, guarda.z))
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 1500:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://foto/ronde_%s.png" % nome)
	print("foto ronde_%s.png alle %s" % [nome, Sim.ora()])
