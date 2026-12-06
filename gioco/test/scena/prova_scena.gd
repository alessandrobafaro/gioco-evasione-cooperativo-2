extends Node
## Prova senza schermo delle cose di tutti i giorni (Gioco.scena, REGOLE.md «Le cose di tutti i giorni» e «Il
## rimprovero»), nella partita intera aperta da sola (server locale, A). Input simulato (E, F, G, S) e chiamate dirette.
## Gli agenti della prova li mette la prova (Sim.aggiungi_persona) e con Gioco.sguardo.filtro_osservatori si tengono
## solo loro (le ronde vere girano per conto loro).
##  1. il mondo: 21 staffe con l'estintore appeso (altezza, contro il muro, niente davanti, lontano dalle porte), un
##     cestino accanto a ogni gruppo di distributori
##  2. l'estintore: si stacca (la staffa resta, vuota) e si riappende
##  3. il distributore (si sceglie), la merendina mangiata, la cartaccia nel cestino
##  4. la cartaccia per terra davanti a un agente → rimprovero: la frase nel riquadro (il fumetto no: è per gli altri),
##     fermo, in cella, la cartaccia sparisce, la cesta spostata torna al suo posto, gli oggetti della via restano in
##     tasca; tregua
##  5. non visto → niente; un rifiuto lasciato in giro, visto da un agente, torna al suo posto; il personale e le
##     telecamere non rimproverano
##  6. l'estintore in mano davanti a un agente → rimprovero, l'estintore torna sulla staffa; la tregua
##  7. la precedenza: allarme > richiamo > rimprovero; durante un richiamo niente rimprovero; la perquisizione
##     restituisce l'estintore
##  8. gli armadietti: il proprio (si apre, dentro asciugamano, bottiglia, foto), quello di un altro (frugare →
##     rimprovero, si richiude), la roba di un altro in mano
##  9. il vassoio: solo ai pasti, seduti a tavola si mangia, ci si alza, si riporta sul carrello; fuori dalla mensa →
##     rimprovero
## 10. la cella e gli scaffali: sgabello, letto (il proprio sì, quello di un'altra cella no), lavandino, tv, libro,
##     asciugamano
## 11. un giorno nuovo rimette tutto a posto
## Uso: strumenti/prova.sh res://test/scena/prova_scena.tscn [-- --solo 3,4]

const K: float = preload("res://src/nucleo/mondo.gd").SCALA_ALTEZZE

var errori: PackedStringArray = []
var registro := Registro.new()
var partita: Node
var S: Node
var O: Node
var SC: Node
var ui: Node
var rimproveri: Array = []      # [personaggio, agente, motivo]
var richiami: Array = []
var perquisiti: Array = []
var _agenti: Array = []


class Registro extends Logger:
	var errori: Array[String] = []
	var _m := Mutex.new()

	func _log_error(funzione: String, file: String, riga: int, codice: String, motivo: String, _n: bool, tipo: int, _b: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_WARNING:
			return
		_m.lock()
		errori.append("%s (%s:%d %s)" % [motivo if motivo != "" else codice, file.get_file(), riga, funzione])
		_m.unlock()

	func _log_message(_messaggio: String, _errore: bool) -> void:
		pass


func ok(cond: bool, cosa: String) -> bool:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)
	return cond


func aspetta(secondi: float) -> void:
	await get_tree().create_timer(secondi).timeout


func finche(cond: Callable, secondi: float) -> bool:
	var fine := Time.get_ticks_msec() + int(secondi * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > fine:
			return false
		await get_tree().process_frame
	return true


func premi(azione: String, secondi: float = 0.0) -> void:
	await get_tree().process_frame
	Input.action_press(azione)
	if secondi > 0.0:
		await aspetta(secondi)
	else:
		await get_tree().process_frame
		await get_tree().process_frame
	Input.action_release(azione)
	await get_tree().process_frame


func metti(p: String, piano: String, x: float, y: float, dir: float) -> void:
	if ui and ui.modale_aperto():
		ui.chiudi_riquadri()
	var g := Gioco.giocatore(p)
	g.teletrasporta(Mondo.a_mondo(piano, x, y, 0.02), Mondo.rot_y(dir))
	var rig := TelecameraGiocatore.di(g)
	if rig and rig.bersaglio == g:
		rig.imbardata = g.rotation.y
	await aspetta(0.35)


func a_tiro() -> String:
	return String(Gioco.interazioni.a_tiro().get("id", ""))


func azioni_a_tiro() -> Array:
	var out := []
	for a in Gioco.interazioni.a_tiro().get("azioni", []):
		out.append("%s:%s%s" % [a["tasto"], a["testo"], "" if a["attiva"] else " (no: %s)" % a["no"]])
	return out


func mano(p: String) -> String:
	return String(Gioco.inventario(p).get("mano", ""))


func fase(p: String) -> String:
	return String(S.indicatore(p)["fase"])


## Un agente fermo in un punto, girato verso `gradi`.
func agente(piano: String, x: float, y: float, gradi: float, tipo := "agente") -> int:
	var id: int = Sim.aggiungi_persona({"tipo": tipo, "nome": "Ag. Prova" if tipo == "agente" else "Dott. Prova", "piano": piano, "x": x, "y": y, "dir": gradi})
	await finche(func() -> bool: return not Sim.persona_id(id).is_empty() and Sim.persona_id(id).get("visibile", false), 3.0)
	_agenti.append(id)
	return id


func solo(ids: Array, telecamere: bool = false) -> void:
	S.filtro_osservatori = func(o: Dictionary) -> bool:
		return (o["tipo"] == "telecamera" and telecamere) or (o["tipo"] != "telecamera" and int(o["id"]) in ids)


func nessuno() -> void:
	S.filtro_osservatori = func(_o: Dictionary) -> bool: return false


func via_agenti() -> void:
	nessuno()
	for id in _agenti:
		Sim.togli_persona(id)
	_agenti.clear()
	await aspetta(0.2)


## Per capire perché un interagibile non è a tiro: dove sta, quanto è lontano, se si vede, che azioni ha.
func spiega(id: String) -> String:
	var ia: Node = Gioco.interazioni
	var d: Dictionary = ia.definizione(id)
	if d.is_empty():
		return "%s: non c'è" % id
	var g := Gioco.giocatore("A")
	var o := g.global_position + Vector3.UP * g.altezza_mani()
	var t: Vector3 = ia._punto(d, -1, o)
	var ctx := {"id": id, "persona": -1, "peer": Rete.mio_id(), "chi_tutti": ["A"]}
	var vista: bool = t != Vector3.INF and ia._si_vede(g.global_position + Vector3.UP * g.altezza_occhi(), t, ia._bersaglio_vista(d, -1))
	return "%s: punto %s, a %.2f m, visibile %s, si vede %s, azioni %s" % [id, t, o.distance_to(t) if t != Vector3.INF else -1.0,
		ia._visibile(d, "A", ctx), vista, ia._azioni_per(d, "A", ctx)]


func in_cella(p: String) -> bool:
	var q: Array = SC.dati["cella"]["posti"][p]
	var g := Gioco.giocatore(p)
	return g.piano() == "pt" and g.pianta().distance_to(Vector2(float(q[0]), float(q[1]))) < 0.4


## Aspetta che il rimprovero di `p` cominci e finisca (in cella, libero): true se è andato così.
func rimprovero_completo(p: String, max_inizio: float = 3.5) -> bool:
	if not await finche(func() -> bool: return fase(p) == "rimprovero", max_inizio):
		return false
	return await finche(func() -> bool: return fase(p) == "" and in_cella(p) and Gioco.movimenti.movimento(p).is_empty(), 6.0)


## Svuota le mani di A (gli oggetti tornano al loro posto) e chiude i riquadri.
func pulisci() -> void:
	for p in Gioco.PERSONAGGI:
		var d: Dictionary = O.di(p)
		for id in [d["mano"]] + d["tasche"]:
			if id != "":
				if O.scena(id).is_empty():
					O.togli(id)
				else:
					O.rimetti(id)
	if ui and ui.modale_aperto():
		ui.chiudi_riquadri()
	await aspetta(0.2)


func _ready() -> void:
	OS.add_logger(registro)
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await aspetta(1.0)
	S = Gioco.sguardo
	O = Gioco.oggetti
	SC = Gioco.scena
	ui = Gioco.interfaccia
	ok(SC != null, "Gioco.scena c'è")
	if SC == null:
		get_tree().quit(1)
		return
	nessuno()
	Gioco.giornata.durata_esito = 1.0
	Gioco.giornata.durata_notte = 1.0
	SC.rimproverato.connect(func(p: String, ag: int, m: String) -> void: rimproveri.append([p, ag, m]))
	Gioco.richiamo.connect(func(p: String, ag: int, m: String) -> void: richiami.append([p, ag, m]))
	Gioco.perquisito.connect(func(p: String, ag: int, seq: Array) -> void: perquisiti.append([p, ag, seq]))
	Rete.chiedi_personaggio("A")
	await aspetta(0.3)
	var a := OS.get_cmdline_user_args()
	var scelte := a[a.find("--solo") + 1].split(",") if a.has("--solo") and a.find("--solo") + 1 < a.size() else PackedStringArray()
	var prove := [_mondo, _estintore, _distributore, _rifiuto_visto, _non_visto, _estintore_visto, _precedenza,
		_armadietti, _vassoio, _cella_e_scaffali, _giorno_nuovo]
	for i in prove.size():
		if scelte.is_empty() or str(i + 1) in scelte:
			await prove[i].call()
			await via_agenti()
			await pulisci()
			# ogni parte comincia da capo: niente tregua lasciata da un rimprovero della parte prima
			if S._stato.has("A"):
				S._stato["A"]["tregua"] = 0.0
	for e in registro.errori:
		errori.append("errore durante la prova: " + e)
	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	Sim.ferma()
	get_tree().quit(0 if errori.is_empty() else 1)


# =====================================================================================================================

static func _aabb_mondo(n: Node3D) -> AABB:
	var box := AABB()
	var primo := true
	for vi in n.find_children("*", "VisualInstance3D", true, false) + ([n] if n is VisualInstance3D else []):
		var b: AABB = (vi as VisualInstance3D).global_transform * (vi as VisualInstance3D).get_aabb()
		box = b if primo else box.merge(b)
		primo = false
	return box


func _raggio(da: Vector3, a: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(da, a, Mondo.STRATO_MONDO)
	return get_viewport().world_3d.direct_space_state.intersect_ray(q)


func _mondo() -> void:
	print("\n1. il mondo: estintori appesi, cestini accanto ai distributori")
	var staffe: Array = Gioco.arredi().con_etichetta("staffa")
	ok(staffe.size() == 21, "21 staffe (%d)" % staffe.size())
	var petto := Giocatore.PETTO
	var porte: Array = Gioco.edificio().porte().values()
	var buone := 0
	for s: Node3D in staffe:
		var c := String(s.name)
		var piano := String(s.get_meta("piano"))
		var q0 := float(Mondo.QUOTA[piano])
		var dentro: Array = O.contenuto(c)
		var problemi := []
		if absf(s.global_position.y - q0 - 0.52 * K) > 0.02:
			problemi.append("staffa a %.2f m" % (s.global_position.y - q0))
		var est: Node3D = O.nodo(dentro[0]) if dentro.size() == 1 and O.tipo_di(dentro[0]) == "estintore" else null
		if est == null or not est.is_visible_in_tree():
			problemi.append("niente estintore")
		else:
			var b := _aabb_mondo(est)
			var giu := b.position.y - q0
			var su := b.end.y - q0
			if giu < 0.3 or su < petto - 0.15 or su > petto + 0.25:
				problemi.append("estintore da %.2f a %.2f m (petto %.2f)" % [giu, su, petto])
			var avanti := -s.global_basis.z.slide(Vector3.UP).normalized()
			var centro := b.get_center()
			var dietro := _raggio(centro, centro - avanti * 0.4)
			if dietro.is_empty() or (dietro["position"] as Vector3).distance_to(centro) > 0.3:
				problemi.append("il muro non è dietro (%s)" % ("niente" if dietro.is_empty() else "%.2f m" % (dietro["position"] as Vector3).distance_to(centro)))
			var davanti := _raggio(centro + avanti * 0.9, centro + avanti * 0.12)
			if not davanti.is_empty():
				problemi.append("qualcosa davanti (%s)" % (davanti["collider"] as Node).get_parent().name)
			for porta: Porta in porte:
				if absf(porta.global_position.y - s.global_position.y) < 2.0 \
						and Vector2(porta.global_position.x - centro.x, porta.global_position.z - centro.z).length() < porta.larghezza * 0.5 + 0.35:
					problemi.append("davanti alla porta %s" % porta.id)
		if problemi.is_empty():
			buone += 1
		else:
			ok(false, "%s: %s" % [c, ", ".join(problemi)])
	ok(buone == staffe.size(), "%d estintori su %d appesi bene (staffa a %.2f m, sopra all'altezza del petto, contro il muro, niente davanti, lontano dalle porte)" % [buone, staffe.size(), 0.52 * K])
	# i distributori a gruppi (a meno di 2 m l'uno dall'altro): accanto a ogni gruppo un cestino
	var cestini: Array = Gioco.arredi().con_etichetta("cestino")
	var gruppi: Array = []
	for d: Node3D in Gioco.arredi().con_etichetta("distributore"):
		var messo := false
		for gr: Array in gruppi:
			if (gr[0] as Node3D).global_position.distance_to(d.global_position) < 2.0:
				gr.append(d)
				messo = true
		if not messo:
			gruppi.append([d])
	ok(gruppi.size() == 3, "tre gruppi di distributori (sala comune, sala visite, ristoro agenti): %d" % gruppi.size())
	for gr: Array in gruppi:
		var vicino := INF
		for d: Node3D in gr:
			for c: Node3D in cestini:
				if absf(c.global_position.y - d.global_position.y) < 1.0:
					vicino = minf(vicino, c.global_position.distance_to(d.global_position))
		ok(vicino < 1.2, "un cestino accanto ai distributori %s (%.2f m)" % [gr.map(func(d: Node3D) -> String: return String(d.name)), vicino])
	var zona: Dictionary = Gioco.zone.descrivi("A", "pt", 29.2, 7.0)
	ok(zona["stanza"] == "sala_comune" and zona["classe"] == "permesso", "i distributori con il cestino in sala comune: ci si va (%s, %s)" % [zona["stanza"], zona["classe"]])


func _estintore() -> void:
	print("\n2. l'estintore si stacca e si riappende")
	var st := "staffa_estintore_mensa"
	await metti("A", "pt", 9.95, 13.6, 0.0)
	ok(await finche(func() -> bool: return a_tiro() == "cont:" + st, 1.0), "a tiro c'è la staffa (%s)" % a_tiro())
	ok("E:Prendi l'estintore" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return mano("A") == "estintore", 1.0), "A ha in mano l'estintore")
	ok(O.contenuto(st).is_empty() and Gioco.arredi().trova(st).is_visible_in_tree(), "la staffa resta al muro, vuota")
	ok(String(SC.infrazione("A").get("frase", "")).contains("estintore"), "in mano è un'infrazione: «%s»" % SC.infrazione("A").get("frase", ""))
	await aspetta(0.2)
	ok("E:Riappendi l'estintore alla staffa" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return O.contenuto(st).size() == 1 and mano("A") == "", 1.0), "riappeso")


func _distributore() -> void:
	print("\n3. distributore, merendina, cartaccia nel cestino")
	await metti("A", "pt", 28.825, 6.95, 90.0)
	ok(await finche(func() -> bool: return a_tiro() == "scena:distributori", 1.0), "a tiro c'è il distributore (%s)" % a_tiro())
	await premi("interagisci")
	ok(await finche(func() -> bool: return ui.contenuto()["scelta"].get("opzioni", []) == ["Bottiglia d'acqua", "Merendina", "Caffè"], 1.0),
		"si sceglie: %s" % [ui.contenuto()["scelta"].get("opzioni", [])])
	await premi("muovi_indietro")
	await premi("interagisci")
	ok(await finche(func() -> bool: return mano("A") == "merendina", 1.0), "A ha in mano la merendina")
	await metti("A", "pt", 27.6, 5.4, 90.0)
	ok(await finche(func() -> bool: return a_tiro() == "scena:se:A", 1.0), "a tiro c'è la merendina in mano (%s)" % a_tiro())
	ok("E:Mangia la merendina" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci", 1.9)
	ok(await finche(func() -> bool: return mano("A") == "cartaccia", 1.5), "mangiata: resta la cartaccia (%s)" % mano("A"))
	await metti("A", "pt", 30.26, 7.25, 90.0)
	ok(await finche(func() -> bool: return a_tiro() == "cont:cestino_sala_comune", 1.0), "a tiro c'è il cestino (%s)" % a_tiro())
	ok("E:Butta la cartaccia nel cestino" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return mano("A") == "" and O.di_tipo("cartaccia").is_empty(), 1.0), "nel cestino: sparita")
	# il caffè, bevuto in piedi, e il bicchierino per terra senza nessuno che guarda
	await metti("A", "pt", 29.625, 6.95, 90.0)
	ok(await finche(func() -> bool: return a_tiro() == "scena:distributori", 1.0), "il distributore del caffè (%s)" % a_tiro())
	await premi("interagisci")
	await finche(func() -> bool: return not ui.contenuto()["scelta"].is_empty(), 1.0)
	await premi("interagisci")
	ok(await finche(func() -> bool: return mano("A") == "caffe", 1.0), "A ha il caffè (%s)" % mano("A"))
	await metti("A", "pt", 27.6, 5.4, 90.0)
	await premi("interagisci", 1.6)
	ok(await finche(func() -> bool: return mano("A") == "bicchierino", 1.5), "bevuto: resta il bicchierino")
	await premi("lascia")
	ok(await finche(func() -> bool: return mano("A") == "" and O.di_tipo("bicchierino").size() == 1, 1.0), "per terra, e nessuno l'ha visto")
	await aspetta(1.5)
	ok(rimproveri.is_empty() and fase("A") == "", "niente rimprovero")
	for id in O.di_tipo("bicchierino"):
		O.togli(id)


func _rifiuto_visto() -> void:
	print("\n4. la cartaccia per terra davanti a un agente → rimprovero")
	# prima A ha spostato la cesta del bucato (in lavanderia: si può), e ha il lassativo della via in tasca
	O.prendi("A", "cesta_1")
	O.sposta("cesta_1", {"a": "terra", "pos": Mondo.a_mondo("s", 1.7, 13.6, 0.0), "rot": 0.0})
	var lassativo: String = O.crea("lassativo", {"a": "tasca", "chi": "A"})
	await metti("A", "pt", 24.0, 6.0, 0.0)
	var ag: int = await agente("pt", 27.5, 6.0, 180.0)
	solo([ag])
	O.crea_addosso("A", "cartaccia")
	await aspetta(1.6)
	ok(fase("A") == "" and SC.infrazione("A").is_empty(), "la cartaccia in mano non è un'infrazione")
	var n := rimproveri.size()
	await premi("lascia")
	ok(await finche(func() -> bool: return fase("A") == "rimprovero", 3.0), "per terra: l'indicatore si riempie, rimprovero")
	ok(rimproveri.size() == n + 1 and rimproveri[-1][1] == ag, "lo fa l'agente che l'ha visto (%s)" % [rimproveri.slice(n)])
	var corpo: Node3D = partita.get_node("Popolazione").corpo(ag)
	ok(corpo != null and corpo.get_node_or_null("Fumetto") == null, "A è il rimproverato: sopra l'agente, sul suo computer, niente fumetto")
	var hud: Node = Gioco.interfaccia
	var riquadro: Dictionary = hud.contenuto().get("frase", {}) if hud else {}
	ok(String(riquadro.get("testo", "")).contains("cestino") and String(riquadro.get("chi", "")) == String(Sim.persona_id(ag).get("nome", "?")),
		"la frase nel riquadro: %s" % riquadro)
	ok(Gioco.movimenti.movimento("A").get("tipo") == "fermo" and Gioco.giocatore("A").bloccato, "A è fermo")
	var pe: Dictionary = Sim.persona_id(ag)
	var verso := rad_to_deg(Vector2(24.0 - float(pe["x"]), 6.0 - float(pe["y"])).angle())
	ok(absf(wrapf(float(pe["dir"]) - verso, -180.0, 180.0)) < 30.0, "l'agente è girato verso A (%.0f°, A a %.0f°)" % [pe["dir"], verso])
	await aspetta(Regole.RIMPROVERO_SECONDI - 0.4)
	ok(not in_cella("A") and fase("A") == "rimprovero", "per %.0f secondi resta lì" % Regole.RIMPROVERO_SECONDI)
	ok(await finche(func() -> bool: return in_cella("A"), 2.5), "poi è nella sua cella")
	ok(O.di_tipo("cartaccia").is_empty(), "la cartaccia non c'è più")
	var c: Vector3 = O.posto("cesta_1").get("pos", Vector3.INF)
	ok(c.distance_to(Mondo.a_mondo("s", 0.85, 12.45, 0.0)) < 0.05, "la cesta che aveva spostato è tornata al suo posto")
	ok(O.ha("A", "lassativo") == lassativo, "il lassativo della via è ancora in tasca (il rimprovero non perquisisce)")
	ok(await finche(func() -> bool: return fase("A") == "" and not Gioco.giocatore("A").bloccato, 2.0), "finito: A è libero, indicatore vuoto")
	# la tregua: subito dopo, un'altra cartaccia per terra davanti allo stesso agente non conta
	await metti("A", "pt", 24.0, 6.0, 0.0)
	O.crea_addosso("A", "cartaccia")
	await premi("lascia")
	await aspetta(2.5)
	ok(fase("A") == "" and rimproveri.size() == n + 1, "nella tregua (%.0f s) niente rimprovero" % Regole.TREGUA_RIMPROVERO_SECONDI)
	for id in O.di_tipo("cartaccia"):
		O.togli(id)
	O.togli(lassativo)


func _non_visto() -> void:
	print("\n5. non visto → niente; lasciato in giro → torna a posto; personale e telecamere niente")
	await metti("A", "pt", 24.0, 6.0, 0.0)
	var ag: int = await agente("pt", 27.5, 6.0, 0.0)      # guarda dall'altra parte
	solo([ag])
	var n := rimproveri.size()
	O.crea_addosso("A", "bottiglia_vuota")
	await premi("lascia")
	await aspetta(2.5)
	ok(rimproveri.size() == n and fase("A") == "" and O.di_tipo("bottiglia_vuota").size() == 1, "alle spalle dell'agente: niente, e la bottiglia resta per terra")
	for id in O.di_tipo("bottiglia_vuota"):
		O.togli(id)
	# un rifiuto lasciato in giro (non appena buttato), visto da un agente: torna al suo posto (sparisce)
	await metti("A", "pt", 18.0, 4.3, 0.0)
	var x: String = O.crea("cartaccia", {"a": "terra", "pos": Mondo.a_mondo("pt", 25.0, 6.0, 0.0), "rot": 0.0})
	await via_agenti()
	ag = await agente("pt", 28.0, 6.0, 180.0)
	solo([ag])
	ok(await finche(func() -> bool: return not O.esiste(x), 3.5), "l'agente la vede: la cartaccia lasciata lì sparisce")
	ok(rimproveri.size() == n, "e nessuno è rimproverato")
	await via_agenti()
	# il personale (un civile) e le telecamere non rimproverano
	await metti("A", "pt", 24.0, 6.0, 0.0)
	var civ: int = await agente("pt", 27.5, 6.0, 180.0, "civile")
	solo([civ], true)
	O.crea_addosso("A", "cartaccia")
	await premi("lascia")
	await aspetta(2.5)
	ok(not S.chi_vede("A").is_empty() and S.chi_vede("A")[0]["tipo"] == "personale", "il personale vede A (%s)" % [S.chi_vede("A")])
	ok(rimproveri.size() == n and fase("A") == "" and S.indicatore("A")["livello"] == 0.0, "ma non fa niente")
	for id in O.di_tipo("cartaccia"):
		O.togli(id)


func _estintore_visto() -> void:
	print("\n6. l'estintore in mano davanti a un agente → rimprovero, torna sulla staffa; tregua")
	var st := "staffa_estintore_mensa"
	var est: String = O.contenuto(st)[0]
	await metti("A", "pt", 9.95, 13.6, 0.0)
	var ag: int = await agente("pt", 5.5, 12.7, 0.0)
	solo([ag])
	var n := rimproveri.size()
	O.prendi_da("A", st)
	ok(mano("A") == "estintore", "A stacca l'estintore")
	ok(await rimprovero_completo("A"), "rimprovero, e A è nella sua cella")
	ok(rimproveri.size() == n + 1, "uno solo")
	ok(O.contenuto(st) == [est] and mano("A") == "", "l'estintore è di nuovo sulla staffa")
	# subito dopo, nella tregua: niente; finita la tregua, sì
	await metti("A", "pt", 9.95, 13.6, 0.0)
	O.prendi_da("A", st)
	await aspetta(2.0)
	ok(fase("A") == "" and rimproveri.size() == n + 1, "nella tregua l'agente lo vede e non fa niente")
	ok(await finche(func() -> bool: return fase("A") == "rimprovero", Regole.TREGUA_RIMPROVERO_SECONDI + 2.0), "finita la tregua sì")
	ok(await finche(func() -> bool: return fase("A") == "" and in_cella("A"), 6.0), "e torna in cella")
	ok(O.contenuto(st) == [est], "con l'estintore sulla staffa")


func _precedenza() -> void:
	print("\n7. allarme > richiamo > rimprovero")
	nessuno()
	var st := "staffa_estintore_officina"
	O.prendi_da("A", st)
	await metti("A", "pt", 42.2, 1.9, 0.0)
	ok(S.infrazione("A").get("gravita", "") == "allarme", "in un luogo vietato con l'estintore: allarme (%s)" % S.infrazione("A").get("gravita", ""))
	await metti("A", "pt", 17.0, 40.0, 0.0)
	ok(S.infrazione("A").get("gravita", "") == "richiamo", "fuori posto (l'officina è di C) con l'estintore: richiamo")
	await metti("A", "pt", 24.0, 6.0, 0.0)
	ok(S.infrazione("A").get("gravita", "") == "rimprovero", "al suo posto con l'estintore: rimprovero")
	# fuori posto davanti a un agente: richiamo e perquisizione, non rimprovero; la perquisizione restituisce l'estintore
	await metti("A", "pt", 17.0, 40.0, 0.0)
	var ag: int = await agente("pt", 21.0, 40.0, 180.0)
	solo([ag])
	var n := rimproveri.size()
	var nr := richiami.size()
	var np := perquisiti.size()
	# (la prova di prima è finita con un rimprovero: nella sua tregua anche i richiami aspettano)
	ok(await finche(func() -> bool: return richiami.size() > nr, Regole.TREGUA_RIMPROVERO_SECONDI + 3.0), "richiamo")
	ok(await finche(func() -> bool: return fase("A") == "perquisizione" or perquisiti.size() > np, 8.0), "l'agente lo raggiunge e lo perquisisce")
	ok(rimproveri.size() == n and fase("A") != "rimprovero", "durante il richiamo nessun rimprovero")
	ok(await finche(func() -> bool: return perquisiti.size() > np, 6.0), "perquisizione finita")
	await aspetta(0.2)
	ok(O.contenuto(st).size() == 1 and mano("A") == "", "l'estintore è tornato sulla sua staffa")
	await aspetta(0.5)
	ok(rimproveri.size() == n, "e nessun rimprovero dopo")


func _armadietti() -> void:
	print("\n8. gli armadietti")
	var mio := "cella_C4_armadietto_1"
	await metti("A", "pt", 24.45, 2.764, 180.0)
	ok(await finche(func() -> bool: return a_tiro() == "cont:" + mio, 1.0), "a tiro l'armadietto di A (%s)" % a_tiro())
	ok("E:Apri l'armadietto" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return O.aperto(mio), 1.0), "aperto")
	var dentro: Array = O.contenuto(mio).map(func(x: String) -> String: return O.tipo_di(x))
	dentro.sort()
	ok(dentro == ["asciugamano", "bottiglia_acqua", "foto"], "dentro: %s" % [dentro])
	await aspetta(1.0)
	var anta: Node3D = Gioco.arredi().trova(mio).find_child("B2_Anta", true, false)
	ok(anta and absf(anta.rotation_degrees.y) > 60.0, "l'anta è aperta (%.0f°)" % (anta.rotation_degrees.y if anta else 0.0))
	ok(O.nodo(O.contenuto(mio)[0]) != null and O.nodo(O.contenuto(mio)[0]).is_visible_in_tree(), "il contenuto si vede")
	ok("E:Prendi qualcosa" in azioni_a_tiro() and "F:Chiudi l'armadietto" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return not ui.contenuto()["scelta"].is_empty(), 1.0), "che cosa prendi? %s" % [ui.contenuto()["scelta"].get("opzioni", [])])
	await premi("interagisci")
	ok(await finche(func() -> bool: return mano("A") != "", 1.0), "A ha in mano %s" % mano("A"))
	ok(SC.infrazione("A").is_empty(), "è roba sua: niente infrazione")
	await aspetta(0.2)
	ok(azioni_a_tiro().any(func(t: String) -> bool: return t.begins_with("E:Metti")), "si rimette dentro: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return mano("A") == "" and O.contenuto(mio).size() == 3, 1.0), "rimesso")
	await premi("azione_alternativa")
	ok(await finche(func() -> bool: return not O.aperto(mio), 1.0), "F: chiuso")
	# la foto: si guarda
	O.apri_contenitore(mio, true, "A")
	O.prendi_da("A", mio, O.contenuto(mio).filter(func(x: String) -> bool: return O.tipo_di(x) == "foto")[0])
	await metti("A", "pt", 25.4, 2.4, 90.0)
	ok(await finche(func() -> bool: return a_tiro() == "scena:se:A" and "E:Guarda la foto" in azioni_a_tiro(), 1.0), "la foto in mano: %s %s" % [a_tiro(), azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return String(ui.contenuto()["lettura"].get("titolo", "")) == "Foto di casa", 1.0), "si guarda la foto")
	ui.chiudi_riquadri()
	O.rimetti(O.in_mano("A"))
	O.apri_contenitore(mio, false)
	# l'armadietto di un altro, davanti a un agente: frugare → rimprovero, l'armadietto si richiude
	var altro := "cella_C5_armadietto_1"
	await metti("A", "pt", 27.95, 2.764, 180.0)
	var ag: int = await agente("pt", 28.3, 6.6, 270.0)
	solo([ag])
	ok(await finche(func() -> bool: return a_tiro() == "cont:" + altro, 1.0), "a tiro l'armadietto della C5 (%s)" % a_tiro())
	var n := rimproveri.size()
	await premi("interagisci")
	ok(await finche(func() -> bool: return O.aperto(altro), 1.0), "lo apre")
	ok(SC.infrazione("A").get("motivo", "").contains("frugando"), "fruga: «%s»" % SC.infrazione("A").get("motivo", ""))
	ok(await rimprovero_completo("A"), "l'agente lo vede: rimprovero, in cella")
	ok(rimproveri.size() == n + 1 and not O.aperto(altro), "l'armadietto si è richiuso")
	await via_agenti()
	# la roba di un altro in mano (nessuno guarda): infrazione; rimessa a posto torna nel suo armadietto
	var terzo := "cella_C6_armadietto_1"
	O.apri_contenitore(terzo, true, "A")
	var foto: String = O.contenuto(terzo).filter(func(x: String) -> bool: return O.tipo_di(x) == "foto")[0]
	O.prendi_da("A", terzo, foto)
	await metti("A", "pt", 24.0, 6.0, 0.0)
	ok(SC.infrazione("A").get("frase", "").contains("non è tua"), "la foto di un altro in mano: «%s»" % SC.infrazione("A").get("frase", ""))
	SC.rimetti_a_posto("A")
	ok(O.posto(foto).get("in", "") == terzo and not O.aperto(terzo), "rimessa a posto: la foto è nel suo armadietto, chiuso")


func _vassoio() -> void:
	print("\n9. il vassoio")
	await metti("A", "pt", 4.25, 21.0, 90.0)
	if Sim.fascia().get("tipo", "") != "pasto":
		ok(await finche(func() -> bool: return a_tiro() != "scena:fonte:vassoi", 0.6), "fuori dai pasti il banco non dà vassoi (%s)" % a_tiro())
		Sim.avanza_subito((7 * 60 + 31 - Sim.minuto()) * Sim.secondi_per_minuto)
		await finche(func() -> bool: return Sim.fascia().get("tipo", "") == "pasto", 3.0)
		await metti("A", "pt", 4.25, 21.0, 90.0)
	ok(Sim.fascia().get("pasto", "") == "colazione", "è l'ora della colazione (%s)" % Sim.ora())
	ok(await finche(func() -> bool: return a_tiro() == "scena:fonte:vassoi", 1.0), "a tiro il banco (%s)" % a_tiro())
	ok("E:Prendi il vassoio" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return mano("A") == "vassoio_colazione", 1.0), "il vassoio della colazione")
	ok(SC.infrazione("A").is_empty(), "in mensa va bene")
	# a tavola
	var sgabello: Dictionary = {}
	for v in SC._voci["sedili"]:
		if String(v["chiave"]).begins_with("sedile:mensa_tavolo_5:"):
			sgabello = v
			break
	var tavolo: Node3D = Gioco.arredi().trova("mensa_tavolo_5")
	var p: Vector3 = sgabello["pos"]
	var fuori := (p - tavolo.global_position).slide(Vector3.UP).normalized()
	var da := Mondo.a_pianta(p + fuori * 0.6)
	await metti("A", "pt", da.x, da.y, rad_to_deg((Mondo.a_pianta(p) - da).angle()))
	if not ok(await finche(func() -> bool: return a_tiro() == "scena:sedili", 1.0), "a tiro lo sgabello (%s)" % a_tiro()):
		print("      ", spiega("scena:sedili"), " (sgabello %s, A in %s)" % [sgabello, Gioco.giocatore("A").global_position])
	await premi("interagisci")
	ok(await finche(func() -> bool: return SC.posa("A").get("tipo", "") == "seduto", 1.0), "seduto")
	await aspetta(0.3)
	var g := Gioco.giocatore("A")
	ok(Vector2(g.global_position.x - p.x, g.global_position.z - p.z).length() < 0.05 and g.bloccato, "sullo sgabello, fermo")
	ok(absf(wrapf(g.rotation.y - float(sgabello["rot"]), -PI, PI)) < 0.05, "girato verso il tavolo")
	# dritto verso il bordo del tavolo (non di sbieco verso il centro), con il vassoio sul tavolo davanti a sé
	var av_g := Vector3(-sin(g.rotation.y), 0.0, -cos(g.rotation.y))
	var asse_t := tavolo.global_basis.z.slide(Vector3.UP).normalized()
	ok(absf(av_g.dot(asse_t)) > 0.99, "di fronte al bordo del tavolo (%.2f)" % absf(av_g.dot(asse_t)))
	var vo: Node = O.get("_vista")
	ok(await finche(func() -> bool: return vo.allestimento_in_mano("A") == "mangia_colazione", 1.0), "il vassoio sul tavolo (%s)" % vo.allestimento_in_mano("A"))
	var pezzi: Array = vo.pezzi_in_mano("A")
	if ok(pezzi.size() == 1, "un pezzo: il vassoio"):
		var vp: Vector3 = (pezzi[0] as Node3D).global_position - g.global_position
		var piano_t := tavolo.global_position.y + 0.76 * Mondo.SCALA_ALTEZZE
		ok(absf((pezzi[0] as Node3D).global_position.y - piano_t) < 0.06 and vp.slide(Vector3.UP).dot(av_g) > 0.3,
			"il vassoio è sul piano, davanti (quota %.2f, il piano a %.2f; %.2f m avanti)" % [(pezzi[0] as Node3D).global_position.y, piano_t, vp.slide(Vector3.UP).dot(av_g)])
	ok(await finche(func() -> bool: return a_tiro() == "scena:se:A", 1.0), "a tiro: %s" % a_tiro())
	ok(azioni_a_tiro() == ["E:Fai colazione", "F:Alzati"], "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return String(Gioco.movimenti.movimento("A").get("anim", "")) == "mangia_seduto", 1.0), "mangia seduto")
	ok(await finche(func() -> bool: return mano("A") == "vassoio_sporco", 4.0), "finito: il vassoio è sporco")
	ok(String(Gioco.movimenti.movimento("A").get("anim", "")) == "seduto", "di nuovo seduto")
	# il vassoio sporco non si usa: resta solo «Alzati», su E
	ok(await finche(func() -> bool: return azioni_a_tiro() == ["E:Alzati"], 1.0), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return SC.posa("A").is_empty() and not g.bloccato, 1.0), "si alza")
	ok(Mondo.a_pianta(g.global_position).distance_to(da) < 0.1, "dove stava prima di sedersi")
	await metti("A", "pt", 10.55, 20.55, 180.0)
	if not ok(await finche(func() -> bool: return a_tiro() == "cont:mensa_portavassoi", 1.0), "a tiro il carrello dei vassoi (%s)" % a_tiro()):
		print("      ", spiega("cont:mensa_portavassoi"), " (A in %s)" % Gioco.giocatore("A").global_position)
	ok("E:Rimetti il vassoio sporco sul carrello" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return mano("A") == "" and O.di_tipo("vassoio_sporco").is_empty(), 1.0), "riportato: sparito")
	# fuori dalla mensa, davanti a un agente
	await metti("A", "pt", 11.8, 26.0, 90.0)
	var ag: int = await agente("pt", 11.8, 30.0, 270.0)
	solo([ag])
	var n := rimproveri.size()
	O.crea_addosso("A", "vassoio")
	ok(SC.infrazione("A").get("motivo", "") == "Il vassoio si tiene in mano solo in mensa", "fuori dalla mensa: «%s»" % SC.infrazione("A").get("motivo", ""))
	ok(await rimprovero_completo("A"), "rimprovero, in cella")
	ok(rimproveri.size() == n + 1 and O.di_tipo("vassoio").is_empty(), "il vassoio è sparito (tornato al banco)")


func _cella_e_scaffali() -> void:
	print("\n10. sgabello, letto, lavandino, tv, libro, asciugamano")
	await metti("A", "pt", 25.1, 1.8, 270.0)
	ok(await finche(func() -> bool: return a_tiro() == "scena:sedili", 1.0), "lo sgabello della cella (%s)" % a_tiro())
	await premi("interagisci")
	ok(await finche(func() -> bool: return SC.posa("A").get("tipo", "") == "seduto", 1.0), "seduto")
	ok(await finche(func() -> bool: return azioni_a_tiro() == ["E:Alzati"], 1.0), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return SC.posa("A").is_empty() and not Gioco.giocatore("A").bloccato, 1.0), "alzato")
	# il letto di sotto della C4
	await metti("A", "pt", 24.8, 1.6, 180.0)
	ok(await finche(func() -> bool: return a_tiro() == "scena:letti", 1.0), "il letto (%s)" % a_tiro())
	await premi("interagisci")
	ok(await finche(func() -> bool: return SC.posa("A").get("tipo", "") == "sdraiato", 1.0), "sdraiato")
	await aspetta(0.3)
	var g := Gioco.giocatore("A")
	ok(Mondo.a_pianta(g.global_position).distance_to(Vector2(24.05, 1.25)) < 0.05 and g.global_position.y > 0.2, "sul materasso (quota %.2f)" % g.global_position.y)
	ok(SC.infrazione("A").is_empty(), "il suo letto: va bene")
	await finche(func() -> bool: return a_tiro() == "scena:se:A", 1.0)
	await premi("interagisci")
	ok(await finche(func() -> bool: return SC.posa("A").is_empty(), 1.0), "alzato")
	# il letto della C5: infrazione
	await metti("A", "pt", 28.3, 1.6, 180.0)
	ok(await finche(func() -> bool: return a_tiro() == "scena:letti", 1.0), "il letto della C5 (%s)" % a_tiro())
	await premi("interagisci")
	await finche(func() -> bool: return SC.posa("A").get("tipo", "") == "sdraiato", 1.0)
	ok(SC.infrazione("A").get("frase", "").contains("non è il tuo letto"), "il letto di un'altra cella: «%s»" % SC.infrazione("A").get("frase", ""))
	await finche(func() -> bool: return a_tiro() == "scena:se:A", 1.0)
	await premi("interagisci")
	ok(await finche(func() -> bool: return SC.posa("A").is_empty(), 1.0), "alzato")
	# il lavandino
	var messaggi := []
	var su_evento := func(nome: StringName, a: Dictionary) -> void:
		if nome == &"messaggio":
			messaggi.append(String(a.get("testo", "")))
	Rete.evento.connect(su_evento)
	await metti("A", "pt", 26.0, 2.1, 0.0)
	ok(await finche(func() -> bool: return a_tiro() == "scena:lavabo", 1.0), "il lavandino (%s)" % a_tiro())
	ok(azioni_a_tiro() == ["E:Lavati le mani", "F:Bevi un sorso d'acqua"], "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci", 1.8)
	ok(await finche(func() -> bool: return messaggi.has("Ti sei lavato le mani."), 1.0), "lavate (%s)" % [messaggi])
	await premi("azione_alternativa", 1.3)
	ok(await finche(func() -> bool: return messaggi.has("Acqua fresca dal rubinetto."), 1.0), "bevuto")
	# la tv della cella
	await metti("A", "pt", 26.2, 1.4, 270.0)
	ok(await finche(func() -> bool: return a_tiro() == "scena:tv", 1.0), "la tv (%s)" % a_tiro())
	ok(azioni_a_tiro() == ["E:Accendi la tv"], "azioni: %s" % [azioni_a_tiro()])
	var tv: Node3D = Gioco.arredi().trova("cella_C4_tv")
	ok(tv.find_child("SchermoSpento", true, false) != null, "spenta, lo schermo è scuro")
	await premi("interagisci")
	ok(await finche(func() -> bool: return SC.tv_accesa("cella_C4_tv"), 1.0), "accesa")
	ok(await finche(func() -> bool: return tv.find_child("SchermoSpento", true, false) == null, 0.5), "lo schermo si accende (il paesaggio)")
	ok(await finche(func() -> bool: return azioni_a_tiro() == ["E:Spegni la tv"], 1.0), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return not SC.tv_accesa("cella_C4_tv"), 1.0), "spenta")
	ok(await finche(func() -> bool: return tv.find_child("SchermoSpento", true, false) != null, 0.5), "lo schermo è di nuovo scuro")
	# il libro
	var letti := []
	var su_letto := func(chi: String, _id: String, titolo: String, _t: String) -> void: letti.append([chi, titolo])
	Gioco.interazioni.letto.connect(su_letto)
	await metti("A", "pt", 49.95, 23.385, 180.0)
	ok(await finche(func() -> bool: return a_tiro() == "scena:fonte:libri", 1.0), "lo scaffale dei libri (%s)" % a_tiro())
	await premi("interagisci")
	ok(await finche(func() -> bool: return mano("A") == "libro", 1.0), "un libro in mano")
	await metti("A", "pt", 47.0, 25.5, 90.0)
	ok(await finche(func() -> bool: return a_tiro() == "scena:se:A" and "E:Leggi" in azioni_a_tiro(), 1.0), "a tiro: %s %s" % [a_tiro(), azioni_a_tiro()])
	await premi("interagisci")
	ok(await finche(func() -> bool: return not letti.is_empty(), 1.0), "letto: «%s»" % [letti])
	ui.chiudi_riquadri()
	ok(SC.infrazione("A").is_empty(), "in biblioteca va bene")
	await metti("A", "pt", 49.95, 23.385, 180.0)
	ok(await finche(func() -> bool: return "F:Rimetti il libro nello scaffale" in azioni_a_tiro(), 1.0), "azioni: %s" % [azioni_a_tiro()])
	await premi("azione_alternativa")
	ok(await finche(func() -> bool: return mano("A") == "" and O.di_tipo("libro").is_empty(), 1.0), "rimesso")
	Gioco.interazioni.letto.disconnect(su_letto)
	# l'asciugamano delle docce
	await metti("A", "pt", 9.25, 3.25, 270.0)
	ok(await finche(func() -> bool: return a_tiro() == "scena:fonte:asciugamani", 1.0), "lo scaffale degli asciugamani (%s)" % a_tiro())
	await premi("interagisci")
	ok(await finche(func() -> bool: return mano("A") == "asciugamano", 1.0), "un asciugamano")
	ok(SC.infrazione("A").is_empty(), "nelle docce va bene")
	await metti("A", "pt", 17.0, 40.0, 0.0)
	ok(String(SC.infrazione("A").get("frase", "")).contains("cosa ci fa qui"), "in officina no: «%s»" % SC.infrazione("A").get("frase", ""))
	Rete.evento.disconnect(su_evento)


func _giorno_nuovo() -> void:
	print("\n11. un giorno nuovo rimette tutto a posto")
	O.prendi_da("A", "staffa_estintore_mensa")
	O.apri_contenitore("cella_C4_armadietto_2", true, "A")
	Rete.imposta_stato("scena/tv", {"sala_comune_tv": true})
	O.crea("cartaccia", {"a": "terra", "pos": Mondo.a_mondo("pt", 20.0, 6.0, 0.0), "rot": 0.0})
	var g0: int = Gioco.giornata.giorno()
	Gioco.giornata.allarme("Prova: giorno nuovo", "A")
	ok(await finche(func() -> bool: return Gioco.giornata.giorno() == g0 + 1 and Gioco.giornata.in_corso(), 8.0), "giorno %d" % Gioco.giornata.giorno())
	await aspetta(0.3)
	var staffe_piene: bool = Gioco.arredi().con_etichetta("staffa").all(func(s: Node3D) -> bool: return O.contenuto(String(s.name)).size() == 1)
	ok(staffe_piene and mano("A") == "", "tutti gli estintori sulle staffe")
	ok(not O.aperto("cella_C4_armadietto_2") and not O.dotato("cella_C4_armadietto_2"), "gli armadietti chiusi")
	ok(Rete.leggi_stato("scena/tv", null) == null and O.di_tipo("cartaccia").is_empty(), "tv come al mattino, niente cartacce")
	ok(SC.tv_accesa("sala_comune_tv") and not SC.tv_accesa("cella_C4_tv"), "accesa quella della sala comune, spente quelle delle celle")
	ok(Gioco.PERSONAGGI.all(func(p: String) -> bool: return SC.posa(p).is_empty()), "nessuno seduto")
