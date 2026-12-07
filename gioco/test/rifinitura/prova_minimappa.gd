extends Node
## La minimappa (src/ui/hud/minimappa.gd) nella partita vera: c'è, in basso a destra senza coprire le altre parti del
## HUD; segue il mio personaggio (centro, freccia di dove guardo col nord in alto); mette gli altri giocatori al punto
## giusto (la trasformazione pianta → minimappa su punti noti, la stessa del foglio disegnato), attenuati con su/giù
## se sono su un altro piano e sul bordo se sono lontani; cambia piano quando il giocatore cambia piano (di colpo e
## scendendo e risalendo la S4 a piedi, con i tasti); non ridisegna il foglio del piano mentre ci si muove; si
## nasconde con mappa, taccuino, riquadro di lettura, menu di pausa, schermate della giornata e con l'opzione spenta;
## con Tab segue il personaggio nuovo. Le opzioni stanno in un file suo (user://opzioni_prova_minimappa.cfg).
## Uso: strumenti/prova.sh res://test/rifinitura/prova_minimappa.tscn

const Attrezzi := preload("res://test/via1/attrezzi.gd")
const Piedi := preload("res://test/collaudo/piedi.gd")
const Opzioni := preload("res://src/stile/opzioni.gd")
const PannelloOpzioni := preload("res://src/ui/menu/pannello_opzioni.gd")
const Indicatore := preload("res://src/ui/schermate/indicatore.gd")
const FILE_PROVA := "user://opzioni_prova_minimappa.cfg"

var att: Node
var mm: CanvasLayer


func _ready() -> void:
	var o: Node = Stile.opzioni()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE_PROVA))
	o.file = FILE_PROVA
	o.carica()
	att = Attrezzi.new()
	att.name = "Attrezzi"
	add_child(att)
	await att.apri()
	# la prova mette i personaggi di colpo anche in luoghi vietati: nessuno li vede
	Gioco.sguardo.filtro_osservatori = func(_x: Dictionary) -> bool: return false
	await att.controlla("A")
	ok(bool(o.valore("minimappa")), "l'opzione «minimappa» c'è ed è accesa senza file (predefinita sì)")
	mm = Gioco.interfaccia.get("minimappa") if Gioco.interfaccia else null
	ok(mm != null, "il HUD ha la minimappa (Gioco.interfaccia.minimappa)")
	if mm == null:
		_fine()
		return
	await _fotogrammi(3)
	ok(mm.mostrata(), "in partita la minimappa si vede")
	await _posto_nel_hud()
	await _segue()
	await _altri()
	await _piani()
	await _a_piedi()
	await _si_nasconde()
	await _opzione(o)
	await _tab()
	await _giornata()
	o.file = Opzioni.FILE
	o.carica()
	o.applica_tutto()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE_PROVA))
	_fine()


func ok(cond: bool, cosa: String) -> bool:
	return att.ok(cond, cosa)


func _fotogrammi(n: int) -> void:
	for k in n:
		await get_tree().process_frame


## Aspetta che la minimappa si sia aggiornata (lo fa AGGIORNAMENTI volte al secondo: senza schermo i fotogrammi sono
## molti di più, quindi si aspetta in secondi veri).
func _aggiornata() -> void:
	await att.reale(1.5 / mm.AGGIORNAMENTI)
	await _fotogrammi(2)


func _vicino(a: Vector2, b: Vector2, tolleranza: float = 0.6) -> bool:
	return a.distance_to(b) <= tolleranza


func _segnalino(p: String) -> Dictionary:
	for s in mm.segnalini():
		if s["personaggio"] == p:
			return s
	return {}


# --------------------------------------------------------------------------------------------- dove sta

func _posto_nel_hud() -> void:
	var r: Rect2 = mm.riquadro()
	var schermo := get_viewport().get_visible_rect().size
	ok(r.end.x <= schermo.x - 15.0 and r.end.y <= schermo.y - 15.0 and r.position.x > schermo.x * 0.7 and r.position.y > schermo.y * 0.55,
		"in basso a destra: %s in uno schermo di %s" % [r, schermo])
	# le altre parti del HUD, con dentro qualcosa: la bacheca a tiro, messaggi, una frase lunga
	await att.metti("A", "pt", 29.4, 4.9, 270.0)
	var hud: Node = Gioco.interfaccia
	hud.mostra_messaggio("Una riga di prova per i messaggi, abbastanza lunga da andare a capo almeno una volta.", "info")
	hud.mostra_messaggio("Ehi, tu! Che ci fai qui a quest'ora? Torna subito nella sala comune, e non farti vedere ancora.", "frase", "Agente")
	await att.reale(0.3)
	ok(not hud.contenuto()["azioni"].is_empty() and not hud.contenuto()["frase"].is_empty(), "a tiro c'è la bacheca e c'è una frase")
	var pezzi := {"ora e personaggi": hud.get("_personaggi").get_parent().get_parent(), "messaggi": hud.get("_messaggi"),
		"mano e tasche": hud.get("_mano").get_parent().get_parent().get_parent(), "frase": hud.get("_frase"),
		"azioni a tiro": hud.get("_azioni")}
	r = mm.riquadro()
	for nome in pezzi:
		var rc := (pezzi[nome] as Control).get_global_rect()
		ok(rc.size.x > 10.0 and not rc.intersects(r.grow(4.0)), "la minimappa non copre %s (%s)" % [nome, rc])
	# l'indicatore dello sguardo, in alto a destra, con due righe di spiegazione sotto
	var ri := Rect2(schermo.x - Indicatore.MARGINE - Indicatore.LARGHEZZA, Indicatore.MARGINE, Indicatore.LARGHEZZA,
		Indicatore.ALTEZZA_BASE + 2.0 * 22.0)
	ok(not ri.intersects(r), "la minimappa non copre l'indicatore dello sguardo (%s)" % ri)
	hud.get("_frase").visible = false


# --------------------------------------------------------------------------------------------- segue me

func _segue() -> void:
	await att.metti("A", "pt", 11.8, 26.0, 270.0)
	await _fotogrammi(3)
	var g: Giocatore = att.g("A")
	var meta: Vector2 = mm.riquadro().size * 0.5
	ok(mm.piano == "pt" and _vicino(mm.centro, g.pianta(), 0.05), "nel corridoio dell'Ala B: piano terra, centrata su A (%s, %s)" % [mm.piano, mm.centro])
	ok(_vicino(mm.a_minimappa(g.pianta()), meta, 0.01), "il mio punto è al centro del riquadro")
	ok(mm.freccia().distance_to(Vector2(0, -1)) < 0.05, "guardando a nord la freccia va in su (%s)" % mm.freccia())
	# il foglio disegnato e i segnalini usano la stessa trasformazione: lo spigolo del cortile (13, 12)
	var f: Control = mm.foglio
	var spigolo := Vector2(13.0, 12.0)
	var atteso := meta + (spigolo - g.pianta()) * float(mm.scala)
	ok(_vicino(mm.a_minimappa(spigolo), atteso, 0.01) and _vicino(mm.punto_foglio(spigolo), atteso, 1.0),
		"lo spigolo del cortile (13, 12) è a %s nel riquadro, e lì lo disegna il foglio (%s)" % [atteso, mm.punto_foglio(spigolo)])
	# (UPDATE_ONCE: si disegna una volta e poi si ferma; il nodo continua a dire ONCE)
	var modo := (f.get_parent() as SubViewport).render_target_update_mode if f.get_parent() is SubViewport else -1
	ok(modo == SubViewport.UPDATE_ONCE or modo == SubViewport.UPDATE_DISABLED,
		"il foglio sta in una texture che si disegna solo quando serve (SubViewport %s)" % modo)
	ok(mm.scala > 6.0 and mm.scala < 11.0, "la scala è da minimappa: %.1f pixel per metro (raggio %.0f m)" % [mm.scala, meta.x / mm.scala])
	await att.metti("A", "pt", 20.0, 30.0, 0.0)
	await _fotogrammi(3)
	ok(_vicino(mm.centro, g.pianta(), 0.05) and mm.freccia().distance_to(Vector2(1, 0)) < 0.05,
		"spostato nel cortile la segue (%s) e guardando a est la freccia va a destra (%s)" % [mm.centro, mm.freccia()])
	await att.metti("A", "pt", 20.0, 30.0, 90.0)
	await _fotogrammi(3)
	ok(mm.freccia().distance_to(Vector2(0, 1)) < 0.05, "guardando a sud va in giù (%s)" % mm.freccia())
	# la freccia è il corpo (da lì si prende quello che è a tiro), non la vista: girando la vista non cambia, girando
	# il corpo verso ovest va a sinistra
	var rig := TelecameraGiocatore.di(g)
	rig.ruota_vista(1)
	await _aggiornata()
	ok(mm.freccia().distance_to(Vector2(0, 1)) < 0.05, "girando la vista la freccia resta dove guarda il corpo (%s)" % mm.freccia())
	rig.ruota_vista(-1)
	g.rotation.y = Mondo.rot_y(180.0)
	await _aggiornata()
	ok(mm.freccia().distance_to(Vector2(-1, 0)) < 0.1, "girando il corpo verso ovest la freccia va a sinistra (%s)" % mm.freccia())


# --------------------------------------------------------------------------------------------- gli altri

func _altri() -> void:
	await att.metti("A", "pt", 11.8, 26.0, 270.0)
	att.g("B").teletrasporta(Mondo.a_mondo("pt", 16.8, 23.0, 0.02), Mondo.rot_y(0.0))
	att.g("C").teletrasporta(Mondo.a_mondo("p1", 11.8, 18.0, 0.02), Mondo.rot_y(0.0))
	att.g("D").teletrasporta(Mondo.a_mondo("s", 11.8, 30.0, 0.02), Mondo.rot_y(0.0))
	await att.reale(0.5)
	await _fotogrammi(3)
	var meta: Vector2 = mm.riquadro().size * 0.5
	var s := float(mm.scala)
	var nomi := []
	for x in mm.segnalini():
		nomi.append(x["personaggio"])
	ok(nomi.size() == 3 and not ("A" in nomi), "tre segnalini, non il mio (%s)" % [nomi])
	var b := _segnalino("B")
	ok(not b.is_empty() and _vicino(b["punto"], meta + Vector2(5.0, -3.0) * s) and b["dentro"] and b["verso"] == 0,
		"B 5 m a est e 3 m a nord di me, sul mio piano: a %s (atteso %s)" % [b.get("punto"), meta + Vector2(5.0, -3.0) * s])
	var c := _segnalino("C")
	ok(not c.is_empty() and _vicino(c["punto"], meta + Vector2(0.0, -8.0) * s) and c["dentro"] and c["verso"] == 1,
		"C al primo piano, 8 m a nord: a %s, segnato «più su» (verso %s)" % [c.get("punto"), c.get("verso")])
	var d := _segnalino("D")
	ok(not d.is_empty() and _vicino(d["punto"], meta + Vector2(0.0, 4.0) * s) and d["verso"] == -1,
		"D nel sotterraneo, 4 m a sud: a %s, segnato «più giù» (verso %s)" % [d.get("punto"), d.get("verso")])
	# lontano: sul bordo, nella sua direzione
	att.g("D").teletrasporta(Mondo.a_mondo("pt", 50.0, 26.0, 0.02), Mondo.rot_y(0.0))
	att.g("B").teletrasporta(Mondo.a_mondo("pt", 2.0, 2.0, 0.02), Mondo.rot_y(0.0))
	await att.reale(0.5)
	await _fotogrammi(3)
	var lato: float = mm.riquadro().size.x
	d = _segnalino("D")
	ok(not d.is_empty() and not d["dentro"] and d["punto"].x > lato - 20.0 and absf(d["punto"].y - meta.y) < 1.0
		and (d["direzione"] as Vector2).distance_to(Vector2(1, 0)) < 0.01,
		"D lontano a est (38 m): sul bordo destro, alla mia altezza (%s)" % d.get("punto"))
	b = _segnalino("B")
	var dir_b: Vector2 = (Vector2(2.0, 2.0) - Vector2(11.8, 26.0)).normalized()
	ok(not b.is_empty() and not b["dentro"] and (b["direzione"] as Vector2).distance_to(dir_b) < 0.01
		and (b["punto"].x < 20.0 or b["punto"].y < 20.0) and (b["punto"] - meta).normalized().distance_to(dir_b) < 0.01,
		"B lontano a nord-ovest: sul bordo, lungo la sua direzione (%s)" % b.get("punto"))
	# chi è già fuori sulla strada non c'è (come nella mappa)
	Rete.imposta_stato("giornata/fuori", ["D"])
	await _fotogrammi(3)
	ok(_segnalino("D").is_empty(), "D già fuori sulla strada: niente segnalino")
	Rete.imposta_stato("giornata/fuori", null)
	# niente persone della simulazione: solo i quattro giocatori
	ok(mm.segnalini().size() == 3, "solo i giocatori, niente agenti né detenuti (%d segnalini)" % mm.segnalini().size())


# --------------------------------------------------------------------------------------------- i piani

func _piani() -> void:
	var g: Giocatore = att.g("A")
	await att.metti("A", "pt", 11.8, 26.0, 270.0)
	await _aggiornata()
	var prima: int = mm.ridisegni_foglio
	var segni_prima: int = mm.ridisegni_segni
	await att.reale(0.3)
	ok(mm.ridisegni_segni == segni_prima, "da fermo i segnalini non si ridisegnano (%d → %d)" % [segni_prima, mm.ridisegni_segni])
	# muovendosi sullo stesso piano il foglio non si ridisegna: si sposta
	for q in [[12.0, 22.0], [12.0, 18.0], [20.0, 20.0], [30.0, 30.0]]:
		g.teletrasporta(Mondo.a_mondo("pt", q[0], q[1], 0.02), NAN)
		await _aggiornata()
	ok(mm.ridisegni_foglio == prima, "spostandosi sullo stesso piano il foglio non si ridisegna (%d → %d)" % [prima, mm.ridisegni_foglio])
	ok(mm.ridisegni_segni > segni_prima, "i segnalini sì")
	for v in [["s", 11.8, 20.0], ["p1", 25.0, 35.2], ["t", 20.0, 10.5], ["p1", 8.0, 25.0], ["pt", 11.8, 26.0]]:
		var n: int = mm.ridisegni_foglio
		await att.metti("A", v[0], v[1], v[2], 90.0)
		await _fotogrammi(4)
		ok(mm.piano == v[0] and g.piano() == v[0] and mm.foglio.piano == v[0] and _vicino(mm.centro, Vector2(v[1], v[2]), 0.1),
			"A al piano %s in (%.1f, %.1f): la minimappa mostra il piano %s centrata in %s" % [v[0], v[1], v[2], mm.piano, mm.centro])
		ok(mm.ridisegni_foglio - n >= 1 and mm.ridisegni_foglio - n <= 2, "  e il foglio si è ridisegnato una volta (%d)" % (mm.ridisegni_foglio - n))
	# il cunicolo (sotto il sotterraneo) è sotterraneo, come per la mappa
	await att.metti("A", "s", 20.0, 35.0, 0.0, -5.78)
	await _fotogrammi(4)
	ok(mm.piano == "s" and g.piano() == "s", "nel cunicolo la minimappa mostra il sotterraneo (%s)" % mm.piano)


func _a_piedi() -> void:
	var piedi := Piedi.new(att)
	add_child(piedi)
	await att.metti("A", "pt", 10.4, 35.2, 90.0)
	await _fotogrammi(4)
	var visti: Array = [mm.piano]
	var sbagli := [0]
	var guarda := func() -> void:
		if mm.piano != visti[-1]:
			visti.append(mm.piano)
		if mm.piano != att.g("A").piano():
			sbagli[0] += 1
	get_tree().process_frame.connect(guarda)
	var giu: bool = await piedi.vai("A", "s", 10.4, 35.2)
	await _fotogrammi(4)
	ok(giu and visti == ["pt", "s"], "scendendo a piedi la S4 la minimappa passa dal piano terra al sotterraneo (%s)" % [visti])
	var su: bool = await piedi.vai("A", "pt", 10.4, 35.2)
	await _fotogrammi(4)
	get_tree().process_frame.disconnect(guarda)
	ok(su and visti == ["pt", "s", "pt"], "e risalendo torna al piano terra (%s)" % [visti])
	# cambiando piano si aggiorna subito: al più un fotogramma per passaggio (questo controllo guarda prima del suo
	# _process, nello stesso fotogramma in cui A ha passato la soglia)
	ok(sbagli[0] <= 2, "fotogrammi in cui la minimappa mostrava un piano diverso da quello di A: %d" % sbagli[0])
	piedi.queue_free()


# --------------------------------------------------------------------------------------------- quando si nasconde

func _si_nasconde() -> void:
	await att.metti("A", "pt", 11.8, 26.0, 270.0)
	await _fotogrammi(2)
	ok(mm.mostrata(), "si vede")
	Gioco.mappa.apri()
	await _fotogrammi(2)
	ok(not mm.mostrata(), "con la mappa aperta (M) no")
	Gioco.mappa.chiudi()
	await _fotogrammi(2)
	ok(mm.mostrata(), "richiusa la mappa sì")
	var taccuino: Node = null
	for p in get_tree().get_nodes_in_group("pagine_regole"):
		if p != Gioco.mappa:
			taccuino = p
	ok(taccuino != null, "c'è la pagina del taccuino")
	if taccuino:
		taccuino.apri()
		await _fotogrammi(2)
		ok(not mm.mostrata(), "con il taccuino aperto (J) no")
		taccuino.chiudi()
		await _fotogrammi(2)
		ok(mm.mostrata(), "richiuso il taccuino sì")
	var menu: Node = att.partita.get_node("MenuPartita")
	menu.apri()
	await _fotogrammi(2)
	ok(not mm.mostrata(), "con il menu di pausa (Esc) no")
	menu.chiudi()
	await _fotogrammi(2)
	ok(mm.mostrata(), "richiuso il menu sì")
	Gioco.interfaccia.mostra_testo("Prova", "Un testo da leggere.")
	await _fotogrammi(2)
	ok(not mm.mostrata(), "con un riquadro da leggere aperto no")
	Gioco.interfaccia.chiudi_riquadri()
	await _fotogrammi(3)
	ok(mm.mostrata(), "chiuso il riquadro sì")


func _opzione(o: Node) -> void:
	o.imposta("minimappa", false)
	await _fotogrammi(2)
	ok(not mm.mostrata(), "con l'opzione spenta non si vede")
	var c := ConfigFile.new()
	c.load(FILE_PROVA)
	ok(c.get_value("opzioni", "minimappa", true) == false, "e la scelta è salvata (%s)" % FILE_PROVA)
	var nuove: Node = Opzioni.new()
	nuove.file = FILE_PROVA
	add_child(nuove)
	ok(nuove.valore("minimappa") == false, "un avvio nuovo la rilegge spenta")
	nuove.queue_free()
	# il pannello delle opzioni
	var tema := Control.new()
	tema.theme = preload("res://src/ui/menu/tema_menu.gd").crea()
	add_child(tema)
	var p: PanelContainer = PannelloOpzioni.new()
	tema.add_child(p)
	await _fotogrammi(1)
	var interruttore: CheckButton = p.get("_minimappa")
	ok(interruttore != null and not interruttore.button_pressed, "il pannello Opzioni ha «Minimappa», qui spenta")
	if interruttore:
		interruttore.button_pressed = true
	await _fotogrammi(2)
	ok(bool(o.valore("minimappa")) and mm.mostrata(), "accesa dal pannello: la minimappa torna")
	tema.queue_free()
	# il contatore dei fotogrammi sta anche lui in basso a destra: la minimappa sale
	var giu: float = mm.riquadro().end.y
	o.imposta("contatore_fps", true, false)
	await _fotogrammi(2)
	ok(mm.riquadro().end.y < giu - 30.0, "con il contatore dei fotogrammi acceso la minimappa sale (%.0f → %.0f)" % [giu, mm.riquadro().end.y])
	o.imposta("contatore_fps", false, false)
	await _fotogrammi(2)
	ok(is_equal_approx(mm.riquadro().end.y, giu), "spento, torna giù")


func _tab() -> void:
	att.g("B").teletrasporta(Mondo.a_mondo("s", 5.0, 18.0, 0.02), Mondo.rot_y(0.0))
	await att.reale(0.3)
	await att.controlla("B")
	await _fotogrammi(4)
	var gb: Giocatore = att.g("B")
	ok(Gioco.mio() == "B" and mm.piano == "s" and _vicino(mm.centro, gb.pianta(), 0.05) and _vicino(mm.centro, Vector2(5.0, 18.0), 1.5),
		"passato a B (Tab) la minimappa segue lui: piano %s, centro %s (B è in %s)" % [mm.piano, mm.centro, gb.pianta()])
	ok(not _segnalino("A").is_empty() and _segnalino("B").is_empty(), "e A diventa uno degli altri")
	ok(mm.foglio.personaggio == "B", "i colori delle stanze sono quelli di B")
	await att.controlla("A")
	await _fotogrammi(4)


func _giornata() -> void:
	ok(mm.mostrata(), "prima dell'allarme si vede")
	# conta i fotogrammi delle schermate (fine, notte) e quelli in cui la minimappa si vedeva lo stesso (al più uno per
	# cambio di fase: la minimappa guarda la fase nel suo _process, dopo questo controllo)
	var conti := {"schermate": 0, "vista": 0}
	var guarda := func() -> void:
		if not Gioco.giornata.in_corso():
			conti["schermate"] += 1
			if mm.mostrata():
				conti["vista"] += 1
	await _fotogrammi(1)
	get_tree().process_frame.connect(guarda)
	att.interrompi_con_allarme = false
	Gioco.giornata.allarme("Prova della minimappa.", "A")
	await att.finche(func() -> bool: return Gioco.giornata.fase() == Gioco.giornata.FASE_NOTTE, 10.0)
	await att.finche(func() -> bool: return Gioco.giornata.in_corso(), 15.0)
	await _fotogrammi(3)
	get_tree().process_frame.disconnect(guarda)
	att.interrompi_con_allarme = true
	ok(conti["schermate"] > 20 and conti["vista"] <= 2,
		"con le schermate della giornata (allarme, «Giorno 2») è nascosta (%d fotogrammi, vista in %d)" % [conti["schermate"], conti["vista"]])
	ok(Gioco.giornata.in_corso() and mm.mostrata(), "il giorno dopo si rivede")
	var g: Giocatore = att.g("A")
	ok(mm.piano == g.piano() and _vicino(mm.centro, g.pianta(), 0.1), "centrata su A al punto di partenza (%s)" % mm.centro)


func _fine() -> void:
	get_tree().quit(att.chiudi() if att else 1)
