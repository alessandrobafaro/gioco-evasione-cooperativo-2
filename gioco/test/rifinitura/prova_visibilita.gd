extends Node
## Prova della regia della visibilità (src/edificio/visibilita.gd) nella partita intera, senza schermo:
## dai punti di vista giusti si disegnano i piani giusti (sala comune con i ballatoi, cortile, tetti, scala S1 in su e
## in giù, sotterraneo, tombino aperto), il cambio di personaggio (Tab) sposta la vista sul piano del nuovo personaggio,
## le persone e gli arredi hanno lo strato del loro piano anche quando cambiano piano, e la simulazione va avanti.
## Uso: strumenti/prova.sh res://test/rifinitura/prova_visibilita.tscn

const V := preload("res://src/edificio/visibilita.gd")

var errori: PackedStringArray = []
var vis: V
var cam: Camera3D


func ok(cond: bool, cosa: String) -> void:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)


func aspetta(secondi: float) -> void:
	await get_tree().create_timer(secondi).timeout


## Mette la telecamera della prova in un punto (coordinate di pianta, altezze dal pavimento del piano) e rifà il conto.
func guarda(piano: String, x: float, y: float, h: float, gx: float, gy: float, gh: float) -> void:
	cam.make_current()
	cam.global_position = Mondo.a_mondo(piano, x, y, h)
	cam.look_at(Mondo.a_mondo(piano, gx, gy, gh))
	vis.aggiorna_subito()


func piani(d: Dictionary) -> String:
	var o := PackedStringArray()
	for p in V.PIANI:
		if d.get(p, false):
			o.append(p)
	return ",".join(o)


func vista(nome: String, struttura: String, contenuto: String) -> void:
	ok(piani(vis.piani_struttura) == struttura and piani(vis.piani_contenuto) == contenuto,
		"%s: struttura [%s] (attesa [%s]), contenuto [%s] (atteso [%s]), %d raggi in %.2f ms" % [nome,
		piani(vis.piani_struttura), struttura, piani(vis.piani_contenuto), contenuto, vis.raggi, vis.tempo_us / 1000.0])
	# la maschera della telecamera è coerente con il conto
	var m := 0
	for p in V.PIANI:
		if vis.piani_struttura[p]:
			m |= V.STRUTTURA[p]
		if vis.piani_contenuto[p]:
			m |= V.CONTENUTO[p]
	var cm := get_viewport().get_camera_3d().cull_mask
	if cm & V.TUTTI != m:
		ok(false, "%s: maschera della telecamera %x invece di %x" % [nome, cm & V.TUTTI, m])


func _ready() -> void:
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	Sim.avvia(3, {"ora": "12:20"})
	await aspetta(1.0)
	var edificio: Node = partita.get_node("Edificio")
	var arredi: Node = partita.get_node("Arredi")
	var pop: Node = partita.get_node("Popolazione")
	vis = edificio.get_node("Visibilita")
	ok(vis != null, "Edificio ha il figlio Visibilita")
	ok(vis.portali().size() >= 6, "%d portali fra il sotterraneo e i piani di sopra" % vis.portali().size())
	cam = Camera3D.new()
	add_child(cam)
	# la telecamera del giocatore si rimette corrente da sola a ogni fotogramma: per i punti di vista fissi la si ferma
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)

	# ---- strati messi a tutto
	ok((edificio.get_node("Piano_s/Struttura").get_child(0) as GeometryInstance3D).layers == V.STRUTTURA["s"], "struttura del sotterraneo sul suo strato")
	ok((edificio.get_node("Piano_p1/Porte").get_child(0).get_node("Modello") as Node3D) != null, "le porte hanno il modello")
	var porta_p1: GeometryInstance3D = edificio.get_node("Piano_p1/Porte").find_children("*", "GeometryInstance3D", true, false)[0]
	ok(porta_p1.layers == V.CONTENUTO["p1"], "porte del primo piano sul loro strato")
	var letto: Node3D = arredi.get_node("Piano_pt").get_child(0)
	var g_letto: GeometryInstance3D = letto.find_children("*", "GeometryInstance3D", true, false)[0]
	ok(g_letto.layers == V.CONTENUTO["pt"], "arredi del piano terra sul loro strato (%s)" % letto.name)
	ok((edificio.get_node("Piano_s/Scale/Montacarichi").find_children("*", "GeometryInstance3D", true, false)[0] as GeometryInstance3D).layers == 1,
		"il montacarichi (va fra due piani) si disegna sempre")

	# ---- punti di vista fissi
	guarda("pt", 15.0, 6.0, 1.9, 30.0, 6.0, 1.6)
	vista("sala comune", "pt,p1,t", "pt,p1,t")
	guarda("pt", 9.9, 12.9, 1.9, 3.5, 19.0, 0.9)
	vista("mensa", "pt,p1,t", "pt,p1,t")
	guarda("pt", 18.0, 40.0, 1.7, 24.0, 43.0, 1.0)
	vista("officina", "pt,p1,t", "pt,p1,t")
	guarda("pt", 15.0, 32.0, 2.2, 30.0, 20.0, 1.0)
	vista("cortile", "pt,p1,t", "pt,p1,t")
	guarda("s", 11.8, 6.0, 1.7, 11.8, 30.0, 1.2)
	vista("corridoio del sotterraneo", "s,pt", "s")
	guarda("s", 9.8, 13.0, 1.8, 2.0, 22.0, 0.8)
	vista("lavanderia", "s,pt", "s")
	guarda("s", 11.8, 30.0, 1.7, 11.8, 38.0, 1.5)
	vista("corridoio del sotterraneo verso la S4 (il buco della scala non si vede, lo copre il solaio)", "s,pt", "s")
	guarda("s", 9.0, 39.0, 1.6, 11.0, 38.5, 4.0)
	vista("sotterraneo, ai piedi della S4 (guarda su)", "s,pt,p1,t", "s,pt,p1,t")
	guarda("pt", 3.0, 30.0, 1.7, 3.0, 24.0, 1.0)
	vista("cucina", "pt,p1,t", "pt,p1,t")
	guarda("s", 4.4, 11.2, 1.5, 2.2, 7.5, 4.5)
	vista("sotterraneo, in fondo alla S1 (guarda su)", "s,pt,p1,t", "s,pt,p1,t")
	guarda("pt", 4.6, 11.0, 1.8, 2.0, 7.0, -2.5)
	vista("piano terra, in cima alla S1 (guarda giù)", "s,pt,p1,t", "s,pt,p1,t")
	guarda("p1", 16.0, 6.4, 1.8, 30.0, 6.4, -1.8)
	vista("ballatoio", "pt,p1,t", "pt,p1,t")
	guarda("p1", 20.0, 35.2, 1.7, 45.0, 35.2, 1.4)
	vista("corridoio degli uffici (finestre sul cortile)", "pt,p1,t", "pt,p1,t")
	guarda("t", 20.0, 10.5, 1.9, 27.0, 24.0, -4.0)
	vista("tetto dell'Ala A", "pt,p1,t", "pt,p1,t")
	guarda("pt", 27.5, 31.4, 1.6, 27.0, 30.65, -2.0)
	vista("cortile accanto al tombino chiuso (lo copre)", "pt,p1,t", "pt,p1,t")
	guarda("s", 27.0, 34.95, -2.0, 27.0, 33.0, -1.0)
	var botole_chiuse := vis.piani_contenuto.duplicate()
	vista("cunicolo sotto il ramo del tombino", "s,pt", "s")
	# il tombino: da sopra si vede sempre (sta nel portale); aperto, dal cunicolo si vede il cortile
	var tombino: Node = edificio.porta("pt:tombino")
	tombino.imposta_subito(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	guarda("s", 27.0, 31.2, -2.0, 27.0, 30.65, 2.0)
	vista("cunicolo, in fondo al pozzo del tombino aperto (guarda su)", "s,pt,p1,t", "s,pt,p1,t")
	guarda("pt", 27.5, 31.4, 1.6, 27.0, 30.65, -2.0)
	vista("cortile accanto al tombino aperto (guarda giù)", "s,pt,p1,t", "s,pt,p1,t")
	tombino.imposta_subito(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	guarda("s", 27.0, 31.2, -2.0, 27.0, 30.65, 2.0)
	vista("cunicolo, in fondo al pozzo del tombino chiuso (lo vede da sotto)", "s,pt,p1,t", "s,pt,p1,t")
	ok(not botole_chiuse.is_empty(), "(conti fatti)")

	# ---- persone: lo strato del loro piano, disegnate solo se il piano si vede
	guarda("s", 11.8, 6.0, 1.7, 11.8, 30.0, 1.2)
	await aspetta(1.2)
	var coerenti := 0
	var nascoste := 0
	var incoerenti := PackedStringArray()
	for c in pop.get_children():
		if not (c is Node3D and (c as Node3D).visible):
			continue
		var piano := V.piano_di((c as Node3D).position.y + 0.35)
		var gs: Array = c.find_children("*", "GeometryInstance3D", true, false)
		if gs.is_empty():
			continue
		var l: int = (gs[0] as GeometryInstance3D).layers
		if l == V.CONTENUTO[piano]:
			coerenti += 1
		else:
			incoerenti.append("%s (%s, strato %x)" % [c.name, piano, l])
		if l & get_viewport().get_camera_3d().cull_mask == 0:
			nascoste += 1
	ok(incoerenti.is_empty() and coerenti > 20, "ogni persona ha lo strato del suo piano (%d; sbagliate: %s)" % [coerenti, ", ".join(incoerenti)])
	ok(nascoste > 20, "dal sotterraneo non si disegnano le persone dei piani di sopra (%d nascoste)" % nascoste)
	var m0: float = Sim.minuto()
	await aspetta(1.5)
	ok(Sim.minuto() > m0, "la simulazione va avanti (minuto %.2f → %.2f)" % [m0, Sim.minuto()])

	# ---- un arredo portato a un altro piano (un carrello giù per il montacarichi) cambia strato
	var carrello: Node3D = arredi.trova("biancheria_carrello_1")
	if carrello:
		var prima := carrello.global_transform
		carrello.global_position = Mondo.a_mondo("s", 9.6, 42.3)
		await aspetta(1.3)
		var gc: GeometryInstance3D = carrello.find_children("*", "GeometryInstance3D", true, false)[0]
		ok(gc.layers == V.CONTENUTO["s"], "il carrello portato nel sotterraneo prende lo strato del sotterraneo")
		carrello.global_transform = prima
		await aspetta(1.3)
		ok(gc.layers == V.CONTENUTO["pt"], "riportato su, torna sul piano terra")
	else:
		ok(false, "c'è il carrello della biancheria")

	# ---- il giocatore vero e il cambio di personaggio
	if rig:
		rig.set_process(true)
	cam.current = false
	var giocatori: Node = partita.get_node("Giocatori")
	var a: Giocatore = giocatori.get_node("A")
	var b: Giocatore = giocatori.get_node("B")
	# (la vista isometrica: dal piano terra il sotterraneo si disegna solo con un buco del solaio nell'inquadratura,
	# e qui non ce ne sono; le regole della vista isometrica le prova test/isometrica/prova_isometrica)
	a.teletrasporta(Mondo.a_mondo("pt", 30.0, 6.0), 0.0)
	b.teletrasporta(Mondo.a_mondo("s", 11.8, 20.0), 0.0)
	await aspetta(0.6)
	var pcam: Camera3D = a.telecamera()
	ok(pcam != null and pcam.current, "la telecamera del giocatore segue A")
	vis.aggiorna_subito()
	ok(not vis.piani_contenuto["s"] and vis.piani_contenuto["pt"] and not vis.piani_contenuto["p1"],
		"con A in sala comune si disegna il piano terra e non il sotterraneo né il primo piano (%s)" % piani(vis.piani_struttura))
	ok(pcam.cull_mask & V.CONTENUTO["s"] == 0 and pcam.cull_mask & V.CONTENUTO["pt"] != 0, "maschera della telecamera del giocatore")
	Rete.chiedi_personaggio("B")
	await aspetta(0.8)
	ok(Rete.mio_personaggio() == "B", "Tab: ora controllo B (%s)" % Rete.mio_personaggio())
	ok(b.telecamera() != null, "la telecamera segue B")
	ok(vis.piani_contenuto["s"] and not vis.piani_contenuto["pt"] and not vis.piani_struttura["p1"],
		"con B nel sotterraneo si disegna il sotterraneo (e il suo soffitto) e non i piani di sopra (struttura %s, contenuto %s)" % [piani(vis.piani_struttura), piani(vis.piani_contenuto)])
	Rete.chiedi_personaggio("A")
	await aspetta(0.8)
	ok(Rete.mio_personaggio() == "A" and not vis.piani_contenuto["s"], "di nuovo A: il sotterraneo torna nascosto")

	# ---- spenta: si disegna tutto
	vis.attiva = false
	ok(get_viewport().get_camera_3d().cull_mask & V.TUTTI == V.TUTTI, "Visibilita.attiva = false: si disegna tutto")
	vis.attiva = true

	print("")
	if errori.is_empty():
		print("prova_visibilita: tutto a posto")
	else:
		print("prova_visibilita: %d errori" % errori.size())
	get_tree().quit(0 if errori.is_empty() else 1)
