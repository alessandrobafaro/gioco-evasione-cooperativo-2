extends SceneTree
## Prova delle soste di Sim (trattieni / rilascia / impegno, contratto in testa a src/sim/sim.gd, «TRATTENERE»):
##   1. un agente di ronda che cammina si ferma dov'è, si gira piano verso il punto, resta fermo, si rigira e riparte
##      sullo stesso percorso (stessa tappa, stesso percorso a metà: niente ricalcoli), senza salti;
##   2. una nuova chiamata rinnova la sosta; rilascia la chiude subito;
##   3. chi è seduto resta seduto e non si gira;
##   4. un ordine più importante chiude la sosta e, finito l'ordine, la posa non resta «parla»;
##   5. chi è impegnato non si ferma (ordine della regia, richiamo, conta, scale, id sconosciuto);
##   6. il motore non cambia niente quando nessuno è trattenuto: due giornate uguali con e senza le chiamate a vuoto.
## Uso: godot --headless -s res://test/sim/prova_trattieni.gd

var errori: Array[String] = []
var S: Node


func ok(cond: bool, msg: String) -> void:
	if not cond:
		errori.append(msg)
		print("   NO: ", msg)


func p(id: int) -> Dictionary:
	return S.persona_id(id)


func avanza_fino(cond: Callable, max_secondi: float) -> bool:
	for k in int(max_secondi / 0.1):
		S.avanza_subito(0.1)
		if cond.call():
			return true
	return false


func pos(id: int) -> Vector2:
	return Vector2(float(p(id)["x"]), float(p(id)["y"]))


## Un agente di pattuglia al piano terra che sta camminando nella sua ronda e si può fermare.
## I metri che restano alla persona sul percorso che sta facendo (solo i tratti a piedi sul suo piano).
func resto_percorso(a: SimPersona) -> float:
	var r := a.route
	if r == null or r.i >= r.legs.size():
		return 0.0
	var leg := r.legs[r.i]
	if leg.tipo != "c" or leg.piano != a.piano:
		return 0.0
	var resto := 0.0
	var x := a.x
	var y := a.y
	for k in range(r.k, leg.pts.size() / 2):
		resto += Vector2(leg.pts[k * 2] - x, leg.pts[k * 2 + 1] - y).length()
		x = leg.pts[k * 2]
		y = leg.pts[k * 2 + 1]
	return resto


func agente_in_cammino(esclusi: Array = [], min_resto: float = 0.0) -> int:
	var trovato := {"id": -1}          # (la lambda ha una copia delle variabili: si cambia il dizionario)
	avanza_fino(func() -> bool:
		for c in ["A8", "A10", "A11", "A13"]:
			var id: int = S.persona_da_codice(c)
			var q := p(id)
			if id in esclusi or q.get("trattenuto", false):
				continue
			if q.get("visibile", false) and int(q.get("andatura", 0)) > 0 and String(q.get("collegamento", "")) == "" \
					and S.impegno(str(id)) == "" and resto_percorso(S.motore.persona_id(id)) >= min_resto:
				trovato["id"] = id
				return true
		return false, 120.0)
	return int(trovato["id"])


func _initialize() -> void:
	await process_frame
	S = root.get_node("Sim")
	S.usa_thread = false

	# ---- 1. un agente di ronda si ferma, si gira, riparte sullo stesso percorso ---------------------------------------
	S.avvia(7, {"ora": "08:40"})
	S.attiva = false
	var id := agente_in_cammino([], 4.0)       # con almeno 4 m di strada davanti: ripartendo è ancora per via
	ok(id >= 0, "nessun agente di ronda in cammino")
	if id < 0:
		_fine()
		return
	var a: SimPersona = S.motore.persona_id(id)
	var q0 := p(id)
	var dir0 := float(q0["dir"])
	var p0 := pos(id)
	var rotta0 := a.route
	var ri0 := a.route.i if a.route else -1
	var rk0 := a.route.k if a.route else -1
	var tappa0 := a.base().tappa
	var pila0: Array = S.descrivi(id)["pila"]
	# il punto verso cui girarsi: due metri alla sua sinistra (90° rispetto a dove guarda)
	var verso_rad := deg_to_rad(dir0 - 90.0)
	var verso := p0 + Vector2(cos(verso_rad), sin(verso_rad)) * 2.0
	print("1. %s (%s) alle %s a %.2f,%.2f verso %.0f° «%s», %.1f m alla tappa: trattieni 5 s verso %.2f,%.2f" % [q0["codice"], q0["nome"], S.ora(), p0.x, p0.y, dir0, q0["attivita"], resto_percorso(a), verso.x, verso.y])
	ok(S.has_method("trattieni") and S.has_method("rilascia"), "Sim non ha trattieni / rilascia")
	ok(S.trattieni(str(id), verso, 5.0), "trattieni restituisce false per un agente di ronda libero")
	var t0: float = S.tempo()
	var max_giro := 0.0
	var dir_prima := dir0
	var spostato := 0.0
	var girato_a := -1.0
	var posa_ok := true
	while S.tempo() - t0 < 4.95:
		S.avanza_subito(0.1)
		var q := p(id)
		var d := float(q["dir"])
		max_giro = maxf(max_giro, absf(wrapf(d - dir_prima, -180.0, 180.0)))
		dir_prima = d
		spostato = maxf(spostato, pos(id).distance_to(p0))
		posa_ok = posa_ok and q["posa"] == "parla" and int(q["andatura"]) == 0 and q.get("trattenuto", false)
		if girato_a < 0.0 and absf(wrapf(d - (dir0 - 90.0), -180.0, 180.0)) < 1.0:
			girato_a = S.tempo() - t0
	print("   fermo per %.1f s: spostato al massimo di %.3f m, girato verso il punto in %.1f s (al massimo %.0f° in 0,1 s), posa «%s», attività «%s»" % [S.tempo() - t0, spostato, girato_a, max_giro, p(id)["posa"], p(id)["attivita"]])
	ok(spostato < 0.001, "durante la sosta l'agente si sposta (%.3f m)" % spostato)
	ok(posa_ok, "durante la sosta la posa non è sempre «parla», ferma e trattenuta")
	ok(girato_a > 0.0 and girato_a <= 0.5, "non si gira verso il punto entro mezzo secondo (%.1f s)" % girato_a)
	ok(max_giro <= 41.0, "si gira di scatto (%.0f° in 0,1 s)" % max_giro)
	ok(a.route == rotta0 and a.route != null and a.route.i == ri0 and a.route.k == rk0, "durante la sosta il percorso cambia")
	ok(a.base().tappa == tappa0, "durante la sosta la ronda cambia tappa")
	# finita la sosta: si rigira e riparte, senza salti, sulla stessa strada
	var ripartito := avanza_fino(func() -> bool: return int(p(id)["andatura"]) > 0, 2.0)
	var t_via: float = S.tempo() - t0
	ok(ripartito, "finita la sosta l'agente non riparte")
	ok(t_via >= 5.0 and t_via <= 5.8, "riparte %.1f s dopo (5 s di sosta più il giro indietro)" % t_via)
	ok(not p(id).get("trattenuto", true) and p(id)["posa"] != "parla", "ripartito è ancora trattenuto o in posa «parla»")
	var prima := pos(id)
	S.avanza_subito(0.1)
	var mossa := pos(id) - prima
	ok(absf(wrapf(float(p(id)["dir"]) - rad_to_deg(mossa.angle()), -180.0, 180.0)) < 5.0, "riparte girato da un'altra parte (%.0f°, ma va verso %.0f°)" % [p(id)["dir"], rad_to_deg(mossa.angle())])
	ok(a.route == rotta0 and a.base().tappa == tappa0, "ripartendo ricalcola il percorso o cambia tappa")
	ok(S.descrivi(id)["pila"] == pila0, "dopo la sosta la pila è diversa: %s invece di %s" % [S.descrivi(id)["pila"], pila0])
	var salto := 0.0
	var ultimo := pos(id)
	for k in 30:
		S.avanza_subito(0.1)
		if String(p(id)["collegamento"]) == "" and p(id)["piano"] == q0["piano"]:
			salto = maxf(salto, pos(id).distance_to(ultimo))
			ultimo = pos(id)
	print("   riparte dopo %.1f s verso %.0f° «%s»; nei 3 s dopo, al massimo %.2f m in 0,1 s" % [t_via, p(id)["dir"], p(id)["attivita"], salto])
	ok(salto < 0.2, "ripartendo fa un salto (%.2f m in 0,1 s)" % salto)
	# e torna sul suo giro: arriva alla tappa verso cui andava e poi prosegue con la successiva
	var proseguito := avanza_fino(func() -> bool: return a.base().tappa != tappa0, 90.0)
	print("   poi alle %s passa dalla tappa %d alla %d («%s»)" % [S.ora(), tappa0, a.base().tappa, p(id)["attivita"]])
	ok(proseguito and (a.base().tappa == tappa0 + 1 or a.base().tappa == 0), "dopo la sosta non prosegue il giro dalla tappa %d (%d)" % [tappa0, a.base().tappa])

	# ---- 2. rinnovo e rilascio ---------------------------------------------------------------------------------------
	var id2 := agente_in_cammino()
	ok(id2 >= 0, "2. nessun agente in cammino")
	if id2 >= 0:
		var p2 := pos(id2)
		ok(S.trattieni(str(id2), p2 + Vector2(1.5, 0.0), 2.0), "2. trattieni (2 s)")
		var t2: float = S.tempo()
		avanza_fino(func() -> bool: return S.tempo() - t2 >= 1.45, 3.0)
		ok(S.trattieni(S.persona_id(id2)["codice"], p2 + Vector2(0.0, 1.5), 2.0), "2. trattieni con il codice, per rinnovare")
		avanza_fino(func() -> bool: return S.tempo() - t2 >= 3.2, 3.0)
		ok(p(id2).get("trattenuto", false) and pos(id2).distance_to(p2) < 0.001, "2. rinnovata a 1,5 s, a 3,2 s non è più ferma")
		ok(absf(wrapf(float(p(id2)["dir"]) - 90.0, -180.0, 180.0)) < 1.0, "2. rinnovando non si gira verso il punto nuovo (%.0f°)" % p(id2)["dir"])
		var riparte := avanza_fino(func() -> bool: return int(p(id2)["andatura"]) > 0, 2.0)
		print("2. rinnovata: riparte %.1f s dopo la prima chiamata" % [S.tempo() - t2])
		ok(riparte and S.tempo() - t2 >= 3.45 and S.tempo() - t2 <= 4.3, "2. dopo il rinnovo non riparte quando deve (%.1f s)" % [S.tempo() - t2])
		# rilascia
		var id3 := agente_in_cammino()
		if id3 >= 0:
			ok(S.trattieni(str(id3), pos(id3) + Vector2(1.0, 1.0), 30.0), "2. trattieni (30 s)")
			S.avanza_subito(1.0)
			ok(p(id3).get("trattenuto", false), "2. dopo 1 s non è trattenuto")
			S.rilascia(str(id3))
			var t3: float = S.tempo()
			var via := avanza_fino(func() -> bool: return int(p(id3)["andatura"]) > 0, 3.0)
			print("2. rilascia: riparte %.1f s dopo" % [S.tempo() - t3])
			ok(via and S.tempo() - t3 <= 0.8, "2. dopo rilascia non riparte subito (%.1f s)" % [S.tempo() - t3])
			S.rilascia(str(id3))       # niente da rilasciare: non fa niente
			S.avanza_subito(0.5)
			ok(int(p(id3)["andatura"]) > 0, "2. un rilascia a vuoto ferma l'agente")

	# ---- 3. chi è seduto resta seduto ----------------------------------------------------------------------------------
	var box: int = S.persona_da_codice("A1")
	var qb := p(box)
	ok(qb["posa"] == "seduto", "3. alle %s l'agente del box non è seduto (%s)" % [S.ora(), qb["posa"]])
	ok(S.trattieni(str(box), pos(box) + Vector2(-1.0, 0.0), 2.0), "3. trattieni l'agente seduto")
	S.avanza_subito(1.0)
	print("3. %s seduto: posa «%s», %.0f° (prima %.0f°), «%s»" % [qb["codice"], p(box)["posa"], p(box)["dir"], qb["dir"], p(box)["attivita"]])
	ok(p(box)["posa"] == "seduto" and absf(float(p(box)["dir"]) - float(qb["dir"])) < 0.5, "3. chi è seduto si alza o si gira")
	S.avanza_subito(1.5)
	ok(not p(box).get("trattenuto", true) and p(box)["attivita"] == qb["attivita"], "3. finita la sosta, l'attività non torna quella di prima")

	# ---- 4. un ordine più importante chiude la sosta ---------------------------------------------------------------------
	var id4 := agente_in_cammino()
	if id4 >= 0:
		var desc4 := String(p(id4)["attivita"])
		ok(S.trattieni(str(id4), pos(id4) + Vector2(1.0, 0.0), 8.0), "4. trattieni")
		S.avanza_subito(0.5)
		S.ordina(id4, [{"vai": [p(id4)["piano"], pos(id4).x + 1.0, pos(id4).y], "desc": "va a vedere"}, {"aspetta": 1.0}], 7, "prova")
		S.avanza_subito(0.2)
		print("4. ordine durante la sosta: trattenuto %s, posa «%s», «%s», impegno «%s»" % [p(id4)["trattenuto"], p(id4)["posa"], p(id4)["attivita"], S.impegno(str(id4))])
		ok(not p(id4)["trattenuto"] and S.impegno(str(id4)) == "servizio", "4. l'ordine non chiude la sosta")
		ok(not S.trattieni(str(id4), pos(id4), 3.0), "4. con un ordine in corso trattieni restituisce true")
		avanza_fino(func() -> bool: return not "prova" in S.persona_id(id4)["pila"], 20.0)
		S.avanza_subito(0.3)
		print("   finito l'ordine: posa «%s», «%s» (prima «%s»)" % [p(id4)["posa"], p(id4)["attivita"], desc4])
		ok(p(id4)["posa"] != "parla" and String(p(id4)["attivita"]) != "si è fermato a parlare", "4. finito l'ordine resta la posa o l'attività della sosta")
		S.ordina(id4, [{"aspetta": 5.0}], 7, "richiamo")
		S.avanza_subito(0.1)
		ok(S.impegno(str(id4)) == "inseguimento", "4. un ordine «richiamo» non è un inseguimento (%s)" % S.impegno(str(id4)))
		S.annulla_ordine(id4, "richiamo")

	# ---- 5. chi è impegnato non si ferma -------------------------------------------------------------------------------
	ok(not S.trattieni("9999", Vector2.ZERO, 3.0) and S.impegno("9999") == "assente", "5. un id sconosciuto si ferma")
	ok(not S.trattieni("A8", Vector2.ZERO, 0.0), "5. zero secondi: si ferma")
	S.avvia(7, {"ora": "13:31"})
	S.attiva = false
	S.avanza_subito(1.0)
	var a1: int = S.persona_da_codice("A1")
	print("5. alle %s %s: «%s», impegno «%s»" % [S.ora(), p(a1)["codice"], p(a1)["attivita"], S.impegno(str(a1))])
	ok(S.impegno(str(a1)) == "conta" and not S.trattieni(str(a1), pos(a1), 3.0), "5. durante la conta l'agente si ferma")
	# sulle scale
	var sulle_scale := {"id": -1}
	avanza_fino(func() -> bool:
		for pe in S.persone:
			if String(pe.get("collegamento", "")) != "":
				sulle_scale["id"] = int(pe["id"])
				return true
		return false, 120.0)
	var ids := str(sulle_scale["id"])
	print("5. sulle scale: %s, impegno «%s»" % [S.persona_id(int(ids)).get("codice", "?"), S.impegno(ids)])
	ok(int(ids) >= 0 and S.impegno(ids) == "scale" and not S.trattieni(ids, Vector2.ZERO, 3.0), "5. chi è sulle scale si ferma")

	# ---- 6. parità: le chiamate a vuoto non cambiano niente -------------------------------------------------------------
	var tracce := []
	for giro in 2:
		S.avvia(3, {"ora": "08:20"})
		S.attiva = false
		var traccia := PackedFloat64Array()
		for k in 900:
			if giro == 1 and k % 7 == 0:
				S.rilascia("A8")                       # niente da rilasciare
				S.trattieni("A1", Vector2.ZERO, 0.0)   # zero secondi: no
				S.impegno("A10")
			S.avanza_subito(0.1)
		for pe in S.persone:
			traccia.append_array([float(pe["x"]), float(pe["y"]), float(pe["dir"])])
		tracce.append(traccia)
	ok(tracce[0] == tracce[1], "6. le chiamate a vuoto cambiano la giornata")
	_fine()


func _fine() -> void:
	S.ferma()
	if errori.is_empty():
		print("PROVA TRATTIENI: TUTTO OK")
		quit(0)
	else:
		print("PROVA TRATTIENI: %d ERRORI" % errori.size())
		for e in errori:
			print("  - ", e)
		quit(1)
