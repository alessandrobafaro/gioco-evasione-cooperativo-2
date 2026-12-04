extends RefCounted
## Fotografie della statura delle persone nella partita vera, dalla telecamera del giocatore (con lo schermo finto):
## i quattro all'inizio, nella cella, nel corridoio dell'Ala B, accovacciati, sui pioli sotto la botola della
## portineria e appena usciti, D che spinge il carrello della biancheria, in mensa accanto ai tavoli, A accanto a un
## agente. Sempre le stesse inquadrature: si confrontano prima e dopo un ritocco di Mondo.SCALA_PERSONE. Le foto vanno
## in foto/statura_gioco_<prefisso><nome>.png.
## Uso (dalla cartella gioco/):
##   strumenti/foto.sh -s res://test/gioco_base/attore_gioco.gd -- --copione res://test/collaudo/copioni/foto_statura.gd \
##       --nome Foto --dir /tmp/foto_statura --porta 24810 --limite 900 [--prefisso dopo_] [--solo cella]
## (--solo cella: solo i quattro all'inizio e la cella, girandosi in quattro direzioni)

const Aiuto := preload("res://test/collaudo/copioni/aiuto.gd")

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
	var campo: LineEdit = menu.get("_campo_nome")
	if campo:
		campo.text = "Statura"
	menu.call("_su_ospita")
	await a.aspetta(func() -> bool: return a.rete.in_sessione(), 20.0, "ospito")
	menu.call("_su_inizia")
	await a.aspetta(func() -> bool: return a.in_partita(), 40.0, "la partita comincia")
	await a.pausa(4.0)
	# le foto mettono i personaggi di colpo anche in luoghi vietati: nessuno li vede
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	var g: Giocatore = Gioco.giocatore(a.mio())
	var rig := TelecameraGiocatore.di(g)
	await foto("inizio")
	rig.imbardata += PI
	await a.pausa(0.8)
	await foto("inizio_girato")
	rig.imbardata -= PI
	# nella cella dei giocatori, verso il letto a castello e lo scrittoio
	await h.metti("A", "pt", 26.3, 3.1, 24.2, 1.2)
	await a.pausa(1.0)
	await foto("cella")
	if String(a.arg.get("solo", "")) == "cella":
		# anche girandosi nella cella, verso la porta e verso il lavandino
		for giro in [PI * 0.5, PI * 0.5, PI * 0.5]:
			rig.imbardata += giro
			await a.pausa(1.0)
			await foto("cella_%d" % roundi(wrapf(rig.imbardata, 0.0, TAU) * 180.0 / PI))
		a.nota("foto della cella fatte")
		return
	# davanti alla porta della cella, dalla sala comune, con B accanto
	await h.metti("B", "pt", 24.0, 4.35, 24.0, 7.0)
	await h.metti("A", "pt", 24.9, 4.4, 24.9, 2.0)
	rig.imbardata += PI
	await a.pausa(1.0)
	await foto("porta_cella")
	# nel corridoio dell'Ala B, verso sud
	await h.metti("A", "pt", 11.8, 14.0, 11.8, 30.0)
	await a.pausa(1.2)
	await foto("corridoio")
	# accovacciato vicino a un tavolo della sala comune
	await h.metti("A", "pt", 18.4, 6.0, 16.6, 6.0)
	await a.premi("accovacciati")
	await a.pausa(1.0)
	await foto("accovacciato")
	await a.premi("accovacciati")
	# in mensa, fra i tavoli
	await h.metti("A", "pt", 5.3, 13.4, 3.2, 17.4)
	await a.pausa(1.0)
	await foto("mensa")
	# accanto a un agente fermo al piano terra (il primo che c'è), visti di fianco
	var ag := _agente_fermo()
	if not ag.is_empty():
		await h.metti("A", "pt", float(ag.x) + 0.9, float(ag.y), float(ag.x), float(ag.y))
		rig.imbardata += PI * 0.45
		await a.pausa(0.8)
		await foto("agente")
		rig.imbardata -= PI * 0.45
	# B sui pioli del pozzo della portineria, sotto la botola chiusa, poi aperta e fuori
	await h.prendi("B")
	await h.metti("B", "s", 48.1, 35.0, 48.7, 35.0, -5.78)
	await h.usa("scala:botola_portineria:basso", "Sali")
	await h.pioli("B", true, 25.0, func() -> bool: return Gioco.giocatore("B").global_position.y > -2.2)
	await a.premi("muovi_avanti", 4.0)          # fino in cima, sotto la botola chiusa
	await a.pausa(0.5)
	await foto("pioli_sotto_botola")
	Gioco.porte.apri("pt:botola", 0.0)
	await a.pausa(1.0)
	await h.pioli("B", true)
	await a.pausa(0.8)
	await foto("uscito_in_portineria")
	Gioco.porte.chiudi("pt:botola")
	# D spinge il carrello della biancheria
	await h.prendi("D")
	await h.metti("D", "pt", 5.87, 9.75, 5.87, 11.0)
	await h.usa("carrello:biancheria_carrello_1", "Spingi")
	await a.pausa(0.8)
	var rig_d := TelecameraGiocatore.di(Gioco.giocatore("D"))
	rig_d.imbardata += PI * 0.6
	await a.pausa(1.0)
	await foto("carrello")
	a.nota("foto della statura fatte")


## Un agente visibile e fermo al piano terra, non sulle scale né seduto ({} se non ce n'è).
func _agente_fermo() -> Dictionary:
	for pe in Sim.persone:
		if pe.get("tipo") == "agente" and pe.get("visibile", false) and pe.get("piano") == "pt" \
				and int(pe.get("andatura", 1)) == 0 and pe.get("collegamento", "") == "" \
				and not String(pe.get("posa", "")) in ["a_terra", "seduto"]:
			return pe
	return {}


func foto(nome: String) -> void:
	for k in 3:
		await a.process_frame
	await RenderingServer.frame_post_draw
	var img: Image = a.root.get_viewport().get_texture().get_image()
	img.save_png("res://foto/statura_gioco_%s%s.png" % [prefisso, nome])
	var g: Giocatore = Gioco.giocatore(a.mio())
	var rig := TelecameraGiocatore.di(g)
	var cam := rig.global_position if rig else Vector3.INF
	a.nota("foto statura_gioco_%s%s (%s, %s; telecamera a %.2f m dagli occhi, figura %s)" % [prefisso, nome,
		Sim.ora() if Sim.has_method("ora") else "", a.mio(), cam.distance_to(g.global_position + Vector3.UP * g.altezza_sguardo()),
		"nascosta" if g.figura() and not _si_vede(g.figura()) else "visibile"])


func _si_vede(n: Node) -> bool:
	for gi in n.find_children("*", "GeometryInstance3D", true, false):
		if (gi as GeometryInstance3D).is_visible_in_tree():
			return true
	return false
