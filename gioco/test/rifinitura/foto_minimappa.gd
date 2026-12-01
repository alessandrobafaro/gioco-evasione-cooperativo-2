extends Node
## Fotografie della minimappa (src/ui/hud/minimappa.gd) nella partita vera, da guardare a occhio: il personaggio A in
## vari punti dei quattro livelli, girato in una direzione nota (la freccia deve puntare dove guarda la telecamera, col
## nord in alto), gli altri tre attorno (sullo stesso piano, su un altro piano, fuori dal riquadro), e una foto con
## tutto il HUD pieno (azioni a tiro, messaggi, una frase) per vedere che la minimappa non copra niente.
## Uso: strumenti/foto.sh res://test/rifinitura/foto_minimappa.tscn [-- --prefisso prima_]
## (per un'altra risoluzione: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3
##  --resolution 1280x720 res://test/rifinitura/foto_minimappa.tscn -- --prefisso 720_)
## Salva foto/minimappa_<prefisso><vista>.png.

const VISTE := [
	# nome, A [piano, x, y, verso in gradi di pianta (0 est, 90 sud, 180 ovest, 270 nord)], B, C, D [piano, x, y]
	["sala_comune", ["pt", 24.0, 6.0, 180.0], ["pt", 27.5, 6.3], ["p1", 18.0, 6.4], ["s", 11.8, 20.0]],
	["corridoio_ala_b", ["pt", 11.8, 26.0, 270.0], ["pt", 6.0, 17.0], ["p1", 11.8, 18.0], ["pt", 44.0, 30.0]],
	["mensa", ["pt", 6.0, 16.0, 90.0], ["pt", 4.0, 20.0], ["pt", 11.8, 24.0], ["p1", 47.0, 28.0]],
	["cortile", ["pt", 22.0, 24.0, 0.0], ["pt", 30.0, 20.0], ["pt", 27.0, 35.2], ["s", 5.0, 18.0]],
	["sotterraneo", ["s", 11.8, 20.0, 90.0], ["s", 5.0, 18.0], ["pt", 11.8, 26.0], ["p1", 25.0, 35.2]],
	["primo_piano", ["p1", 25.0, 35.2, 0.0], ["p1", 38.0, 40.0], ["pt", 25.0, 35.2], ["pt", 45.0, 8.0]],
	["tetto_basso", ["p1", 8.0, 25.0, 270.0], ["p1", 6.0, 32.0], ["pt", 6.0, 17.0], ["t", 20.0, 10.5]],
	["tetti", ["t", 24.0, 6.0, 180.0], ["t", 16.0, 9.0], ["p1", 24.0, 6.4], ["pt", 30.0, 24.0]],
]

var prefisso := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--prefisso")
	if i >= 0 and i + 1 < a.size():
		prefisso = a[i + 1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	for k in 30:
		await get_tree().process_frame
	# le foto mettono i personaggi di colpo anche in luoghi vietati: nessuno li vede
	if Gioco.sguardo:
		Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	await get_tree().create_timer(2.0).timeout
	await _foto("inizio")
	var rig := TelecameraGiocatore.di()
	for v in VISTE:
		var pa: Array = v[1]
		var g: Giocatore = partita.get_node("Giocatori/A")
		g.teletrasporta(Mondo.a_mondo(pa[0], pa[1], pa[2], 0.02), Mondo.rot_y(pa[3]))
		rig.imbardata = Mondo.rot_y(pa[3])
		rig.beccheggio = -0.3
		rig.salta_al_bersaglio()
		for j in 3:
			var q: Array = v[2 + j]
			var altro: Giocatore = partita.get_node("Giocatori/" + ["B", "C", "D"][j])
			altro.teletrasporta(Mondo.a_mondo(q[0], q[1], q[2], 0.02), Mondo.rot_y(90.0))
		await get_tree().create_timer(1.2).timeout
		await _foto(v[0])
	# il HUD pieno: la bacheca a tiro, due messaggi, una frase
	var g: Giocatore = partita.get_node("Giocatori/A")
	g.teletrasporta(Mondo.a_mondo("pt", 29.4, 4.9, 0.02), Mondo.rot_y(270.0))
	rig.imbardata = Mondo.rot_y(270.0)
	rig.beccheggio = -0.3
	rig.salta_al_bersaglio()
	await get_tree().create_timer(1.0).timeout
	Gioco.interfaccia.mostra_messaggio("Il turno in lavanderia comincia alle 8:00.", "info")
	Gioco.interfaccia.mostra_messaggio("Non puoi aprirla: serve la chiave del deposito.", "avviso")
	Gioco.interfaccia.mostra_messaggio("Ehi, tu! Che ci fai qui a quest'ora? Torna subito nella sala comune, e non farti vedere ancora.", "frase", "Agente Rossi")
	await get_tree().create_timer(0.5).timeout
	await _foto("hud_pieno")
	get_tree().quit(0)


func _foto(nome: String) -> void:
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://foto/minimappa_%s%s.png" % [prefisso, nome])
	var g: Giocatore = Gioco.giocatore(Gioco.mio())
	print("foto minimappa_%s%s: %s al piano %s in %s, la minimappa mostra %s" % [prefisso, nome, Gioco.mio(), g.piano() if g else "?",
		g.pianta() if g else Vector2.ZERO, Gioco.interfaccia.minimappa.piano if Gioco.interfaccia else "?"])
