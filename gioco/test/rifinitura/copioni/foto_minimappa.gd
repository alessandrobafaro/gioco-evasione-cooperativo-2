extends RefCounted
## Fotografie della minimappa in una partita vera, come un giocatore: dal menu iniziale (dove la minimappa non c'è)
## Ospita e Inizia; poi l'inizio nella sala comune dell'Ala A, il corridoio dell'Ala B, la mensa, il cortile, il
## sotterraneo, il primo piano, i tetti; con mappa, taccuino, menu di pausa e schermata dell'allarme aperti (la
## minimappa sparisce). Le foto vanno in foto/minimappa_partita_<prefisso><nome>.png.
## Uso (dalla cartella gioco/):
##   strumenti/foto.sh -s res://test/gioco_base/attore_gioco.gd -- --copione res://test/rifinitura/copioni/foto_minimappa.gd \
##       --nome Foto --dir /tmp/foto_minimappa --porta 24810 --limite 600 [--prefisso 720_]
## (a 1280×720: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --resolution 1280x720 -s … )

const Aiuto := preload("res://test/collaudo/copioni/aiuto.gd")
const VISTE := [
	# nome, piano, x, y, guarda verso x, y
	["corridoio_ala_b", "pt", 11.8, 27.0, 11.8, 20.0],
	["mensa", "pt", 8.5, 14.0, 3.0, 19.0],
	["cortile", "pt", 18.0, 30.0, 30.0, 18.0],
	["sotterraneo", "s", 11.8, 12.0, 11.8, 30.0],
	["primo_piano", "p1", 16.0, 35.2, 40.0, 35.2],
	["tetti", "t", 24.0, 6.0, 10.0, 6.0],
]

var a: Object
var h: RefCounted
var prefisso := ""


func esegui(attore: Object) -> void:
	a = attore
	h = Aiuto.new(a)
	prefisso = String(a.arg.get("prefisso", ""))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	a.change_scene_to_file("res://scene/principale.tscn")
	await a.aspetta(func() -> bool: return a.current_scene != null and a.current_scene.has_method("_su_ospita"), 20.0, "il menu iniziale c'è")
	var menu: Node = a.current_scene
	await a.pausa(1.0)
	a.controlla(a.root.find_child("Minimappa", true, false) == null, "nel menu iniziale la minimappa non c'è")
	await foto("menu")
	var campo: LineEdit = menu.get("_campo_nome")
	if campo:
		campo.text = "Collaudo"
	var campo_porta: Range = menu.get("_campo_porta")
	var porta_di_prima: int = int(campo_porta.value) if campo_porta else 0
	if campo_porta and int(a.porta) > 0:
		campo_porta.value = int(a.porta)      # (non quella di sempre: altre prove possono girare insieme)
	menu.call("_su_ospita")
	await a.aspetta(func() -> bool: return a.rete.in_sessione(), 20.0, "ospito")
	if campo_porta and porta_di_prima > 0:
		campo_porta.value = porta_di_prima    # nelle impostazioni salvate resta la porta di prima
		menu.call("_salva_impostazioni")
	menu.call("_su_inizia")
	await a.aspetta(func() -> bool: return a.in_partita(), 40.0, "la partita comincia")
	await a.pausa(4.0)
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	var mm: Node = Gioco.interfaccia.minimappa
	a.controlla(mm.mostrata(), "in partita la minimappa si vede")
	await foto("inizio")
	# gli altri tre restano davanti alle celle; io giro per i piani
	for v in VISTE:
		await h.metti("A", v[1], v[2], v[3], v[4], v[5])
		await a.pausa(1.0)
		a.controlla(mm.mostrata() and mm.piano == v[1], "%s: la minimappa mostra il piano %s (%s)" % [v[0], v[1], mm.piano])
		await foto(v[0])
	# le pagine, il menu di pausa, la schermata dell'allarme: niente minimappa
	await h.metti("A", "pt", 11.8, 27.0, 11.8, 20.0)
	for pagina in ["mappa", "taccuino"]:
		var ev := InputEventAction.new()
		ev.action = pagina
		ev.pressed = true
		Input.parse_input_event(ev)
		await a.pausa(0.8)
		a.controlla(not mm.mostrata(), "con %s aperto la minimappa non si vede" % pagina)
		await foto("con_" + pagina)
		for p in a.get_nodes_in_group("pagine_regole"):
			if p.call("aperta"):
				p.call("chiudi")
		await a.pausa(0.3)
	var mp: Node = a.current_scene.get_node_or_null("MenuPartita")
	mp.call("apri")
	await a.pausa(0.8)
	a.controlla(not mm.mostrata(), "con il menu di pausa aperto la minimappa non si vede")
	await foto("con_pausa")
	mp.call("chiudi")
	await a.pausa(0.5)
	a.controlla(mm.mostrata(), "richiuso il menu si rivede")
	Gioco.giornata.durata_esito = 3.0
	Gioco.giornata.durata_notte = 3.0
	Gioco.giornata.allarme("Collaudo della minimappa.", "A")
	await a.pausa(1.2)
	a.controlla(not mm.mostrata(), "con la schermata dell'allarme la minimappa non si vede")
	await foto("con_allarme")
	await a.aspetta(func() -> bool: return Gioco.giornata.in_corso(), 15.0, "il giorno 2")
	await a.pausa(1.5)
	a.controlla(mm.mostrata(), "il giorno dopo si rivede")
	await foto("giorno2")
	a.nota("foto fatte")


func foto(nome: String) -> void:
	for k in 3:
		await a.process_frame
	await RenderingServer.frame_post_draw
	var img: Image = a.root.get_viewport().get_texture().get_image()
	img.save_png("res://foto/minimappa_partita_%s%s.png" % [prefisso, nome])
	a.nota("foto minimappa_partita_%s%s (%s)" % [prefisso, nome, Sim.ora()])
