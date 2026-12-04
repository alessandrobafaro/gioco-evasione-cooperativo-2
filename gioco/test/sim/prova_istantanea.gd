extends SceneTree
## Prova delle istantanee per la rete: codifica e decodifica, e un client finto che si costruisce le persone
## dall'anagrafe e dalle istantanee del server (anche quando arriva un visitatore nuovo), con gli oggetti in mano e le
## scorte della mensa (ARCHITETTURA.md, «Gli oggetti in mano agli NPC»).
## Uso: strumenti/prova.sh res://test/sim/prova_istantanea.gd

var errori: Array[String] = []


func ok(cond: bool, msg: String) -> void:
	if not cond:
		errori.append(msg)
		print("   NO: ", msg)


func _initialize() -> void:
	await process_frame
	# ---- 1. codifica e decodifica su dati a caso
	var collegamenti := ["S1", "S2", "S3", "S4", "MC", "SC"]
	var pose: Array = SimIstantanea.POSE
	var oggetti: Array[String] = SimOggetti.elenco()
	var stato := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 200:
		var p := {"id": i + 1, "piano": SimIstantanea.PIANI[rng.randi() % 4], "x": rng.randf_range(0, 54), "y": rng.randf_range(0, 44),
			"dir": rng.randf_range(0, 360), "andatura": rng.randi() % 3, "posa": pose[rng.randi() % pose.size()], "visibile": rng.randf() < 0.8,
			"collegamento": "", "progresso": 0.0, "piano_da": "", "piano_a": "", "oggetto": "", "oggetto_stato": 0}
		if i % 3 == 0 and p["visibile"]:
			p["oggetto"] = oggetti[rng.randi() % oggetti.size()]
			p["oggetto_stato"] = rng.randi() % 256
		if i % 7 == 0:
			p["collegamento"] = collegamenti[rng.randi() % collegamenti.size()]
			p["progresso"] = rng.randf()
			p["piano_da"] = "pt"
			p["piano_a"] = "p1"
		stato.append(p)
	var scorte := [2, 5, 47, 40, 255]
	var b := SimIstantanea.codifica(1234.5, 812.25, 2.0, stato, collegamenti, scorte)
	var d := SimIstantanea.decodifica(b, collegamenti)
	var e_pos := 0.0
	var e_dir := 0.0
	var e_prog := 0.0
	var diversi := 0
	for i in stato.size():
		var s: Dictionary = stato[i]
		var q: Dictionary = d["persone"][i]
		e_pos = maxf(e_pos, maxf(absf(s["x"] - q["x"]), absf(s["y"] - q["y"])))
		e_dir = maxf(e_dir, absf(wrapf(s["dir"] - q["dir"], -180, 180)))
		e_prog = maxf(e_prog, absf(s["progresso"] - q["progresso"]))
		for k in ["id", "piano", "andatura", "posa", "visibile", "collegamento", "piano_da", "piano_a", "oggetto", "oggetto_stato"]:
			if s[k] != q[k]:
				diversi += 1
	var con_oggetto := stato.filter(func(p: Dictionary) -> bool: return p["oggetto"] != "").size()
	print("1. 200 persone (28 sulle scale, %d con un oggetto): %d byte, %.1f a persona; errore massimo %.2f mm, %.2f°, salita %.2f%%" % [con_oggetto, b.size(), (b.size() - 30) / 200.0, e_pos * 1000, e_dir, e_prog * 100])
	ok(con_oggetto > 30, "troppo poche persone con un oggetto nella prova")
	ok(d.get("scorte", []) == scorte, "scorte diverse dopo la decodifica: %s" % [d.get("scorte")])
	ok(diversi == 0, "%d campi diversi dopo la decodifica" % diversi)
	ok(e_pos <= 0.0005 + 1e-9 and e_dir <= 0.71 and e_prog <= 0.002, "errori di quantizzazione troppo grandi")
	ok(d["t"] == 1234.5 and d["minuto"] == 812.25 and d["spm"] == 2.0, "intestazione sbagliata")
	ok(SimIstantanea.decodifica(PackedByteArray([1, 2, 3]), collegamenti).is_empty(), "byte non validi accettati")

	# ---- 2. server vero e client finto
	var S: Node = root.get_node("Sim")
	S.usa_thread = false
	S.avvia(3, {"ora": "10:50"})
	S.attiva = false
	S.avanza_subito(30)
	var cl: Node = load("res://src/sim/sim.gd").new()
	cl.name = "SimClient"
	cl.finto_client = true
	root.add_child(cl)
	cl.applica_anagrafe(S.anagrafe())
	var ist: PackedByteArray = S.istantanea()
	cl.applica_istantanea(ist)
	var n_vis := 0
	var max_err := 0.0
	var pose_diverse := 0
	for p in S.persone:
		var q: Dictionary = cl.persona_id(p["id"])
		if q.is_empty():
			errori.append("il client non ha %s" % p["codice"])
			continue
		if p["visibile"]:
			n_vis += 1
		max_err = maxf(max_err, maxf(absf(p["x"] - q["x"]), absf(p["y"] - q["y"])))
		if p["posa"] != q["posa"] or p["visibile"] != q["visibile"] or p["piano"] != q["piano"] or p["codice"] != q["codice"] or p["aspetto"] != q["aspetto"]:
			pose_diverse += 1
	print("2. server alle %s: %d persone (%d visibili), istantanea di %d byte; sul client minuto %.2f (server %.2f), errore %.2f mm" % [S.ora(), S.persone.size(), n_vis, ist.size(), cl.minuto(), S.minuto(), max_err * 1000])
	ok(cl.persone.size() == S.persone.size(), "il client ha %d persone, il server %d" % [cl.persone.size(), S.persone.size()])
	ok(pose_diverse == 0, "%d persone con posa, piano, codice o aspetto diversi sul client" % pose_diverse)
	var con_oggetti := _confronta_oggetti(S, cl)
	ok(absf(cl.minuto() - S.minuto()) < 0.05, "il minuto del client non torna")
	ok(cl.ora() == S.ora(), "l'ora del client non torna")
	# un visitatore nuovo: l'anagrafe passa da Rete.stato["sim/anagrafe"]
	var arrivato := false
	for k in 30000:
		S.avanza_subito(0.1)
		if S.persona("V1").size() > 0:
			arrivato = true
			break
	S.avanza_subito(1)
	cl.applica_istantanea(S.istantanea())
	var v1: Dictionary = cl.persona("V1")
	print("3. alle %s arriva il visitatore: sul client %s" % [S.ora(), v1.get("nome", "non c'è") + " (" + v1.get("aspetto", "") + ")" if not v1.is_empty() else "non c'è"])
	ok(arrivato and not v1.is_empty() and v1["visibile"], "il client non vede il visitatore nuovo")
	con_oggetti += _confronta_oggetti(S, cl)
	ok(con_oggetti > 0, "nessuno ha un oggetto in mano, né alle 11:05 né quando arriva il visitatore")
	# sulle scale: qualcuno che sale o scende ha collegamento e avanzamento anche sul client
	var visto_scale := false
	for k in 3000:
		S.avanza_subito(0.1)
		var ist2: PackedByteArray = S.istantanea()
		cl.applica_istantanea(ist2)
		for p in cl.persone:
			if p["collegamento"] != "" and p["visibile"] and p["progresso"] > 0.2 and p["progresso"] < 0.8:
				visto_scale = true
				print("4. %s sulla %s da %s a %s, %.0f%% (istantanea di %d byte)" % [p["codice"], p["collegamento"], p["piano_da"], p["piano_a"], p["progresso"] * 100, ist2.size()])
				break
		if visto_scale:
			break
	ok(visto_scale, "nessuno sulle scale in 5 minuti di gioco")
	cl.queue_free()
	if errori.is_empty():
		print("\ntutto a posto")
		quit(0)
	else:
		print("\nPROBLEMI:")
		for e in errori:
			print(" - ", e)
		quit(1)


## Gli oggetti in mano e le scorte della mensa: uguali sul server e sul client. Rende quante persone hanno un oggetto.
func _confronta_oggetti(S: Node, cl: Node) -> int:
	var diversi := 0
	var n := 0
	for p in S.persone:
		var q: Dictionary = cl.persona_id(p["id"])
		if q.is_empty():
			continue
		if p["oggetto"] != q.get("oggetto") or p["oggetto_stato"] != q.get("oggetto_stato"):
			diversi += 1
		if p["oggetto"] != "":
			n += 1
	print("   alle %s %d persone con un oggetto in mano; scorte sul server %s, sul client %s" % [S.ora(), n, S.scorte_viste(), cl.scorte_viste()])
	ok(diversi == 0, "alle %s %d persone con l'oggetto in mano diverso sul client" % [S.ora(), diversi])
	ok(not S.scorte_viste().is_empty() and cl.scorte_viste() == S.scorte_viste(), "alle %s le scorte del client non sono quelle del server" % S.ora())
	return n
