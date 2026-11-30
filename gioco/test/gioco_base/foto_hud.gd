extends Node
## Fotografie dell'interfaccia di base in gioco, a 1600×900 e a 1280×720: una cosa a tiro evidenziata con le sue
## azioni, l'inventario pieno, un cartello letto, una scelta fra risposte, una frase di un personaggio.
## Uso: strumenti/foto.sh res://test/gioco_base/foto_hud.tscn        (le immagini vanno in foto/hud_*.png)

const RISOLUZIONI := [Vector2i(1600, 900), Vector2i(1280, 720)]

var partita: Node


func _ready() -> void:
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await _attesa(1.0)
	var o: Node = Gioco.oggetti
	var ia: Node = Gioco.interazioni

	# 1. a tiro: il piede di porco sul pannello dell'officina, con un messaggio e un avviso nel registro
	await _metti("A", "pt", 25.85, 43.0, 90.0, -0.25)
	Gioco.messaggio("Alle 12:00 il capo d'arte controlla gli attrezzi.", "", "info")
	Gioco.messaggio("Chiusa a chiave.", "A", "avviso")
	await _foto("a_tiro")

	# 2. inventario pieno, davanti alla porta del generatore (chiavi in tasca: si apre; il fermaporta: F)
	o.crea("piede_di_porco", {"a": "mano", "chi": "A"}, "leva_foto")
	o.sposta("fermaporta", {"a": "tasca", "chi": "A"})
	o.sposta("chiavi_tecnico", {"a": "tasca", "chi": "A"})
	o.sposta("lassativo", {"a": "tasca", "chi": "A"})
	Gioco.porte.apri("s:7", 0.0)
	await _metti("A", "s", 9.5, 35.0, 200.0, -0.3)
	await _foto("inventario")

	# 3. un cartello letto
	await _metti("A", "pt", 29.4, 4.9, 270.0, -0.1)
	ia.mostra_testo("A", "Regolamento della sezione", "Art. 7 — Il detenuto che si fa male viene accompagnato in " +
		"infermeria dagli agenti. Il medico decide se trattenerlo in osservazione.\n\nArt. 12 — Gli attrezzi dell'officina " +
		"si restituiscono a fine turno. Il capo d'arte li controlla alle 12:00.")
	await _foto("cartello")
	Gioco.interfaccia.chiudi_riquadri()

	# 4. una scelta: in quale pranzo mettere la dose (frigorifero aperto, pranzi in vista)
	o.apri_contenitore("ristoro_frigo", true)
	await _metti("A", "p1", 53.05, 25.35, 270.0, -0.35)
	await _foto("frigo")
	var nomi := []
	for id in o.contenuto("ristoro_frigo"):
		nomi.append(o.nome(id))
	ia.scegli("A", "In quale pranzo metti la dose?", nomi, func(_i: int) -> void: pass)
	await _foto("scelta")
	Gioco.interfaccia.chiudi_riquadri()

	# 5. una frase: il portiere all'inferriata
	await _metti("A", "pt", 44.7, 35.2, 0.0, -0.15)
	ia.dici("A", "Il portiere", "«Io sono vegano, lo sai? Da sei anni. Mai stato meglio.»")
	await _foto("frase")

	Sim.ferma()
	get_tree().quit()


func _attesa(secondi: float) -> void:
	await get_tree().create_timer(secondi).timeout


func _metti(p: String, piano: String, x: float, y: float, dir: float, beccheggio: float) -> void:
	var g := Gioco.giocatore(p)
	g.teletrasporta(Mondo.a_mondo(piano, x, y, 0.02), Mondo.rot_y(dir))
	var rig := TelecameraGiocatore.di(g)
	if rig:
		rig.imbardata = g.rotation.y
		rig.beccheggio = beccheggio
		rig.salta_al_bersaglio()
	await _attesa(1.2)


func _foto(nome: String) -> void:
	for r: Vector2i in RISOLUZIONI:
		get_window().size = r
		for k in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("res://foto/hud_%s_%d.png" % [nome, r.x])
		print("foto hud_%s_%d.png (%dx%d)" % [nome, r.x, img.get_width(), img.get_height()])
