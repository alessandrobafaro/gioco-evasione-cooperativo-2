extends SceneTree
## Prova delle istantanee per la rete: codifica e decodifica, e un client finto che si costruisce le persone
## dall'anagrafe e dalle istantanee del server (anche quando arriva un visitatore nuovo).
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
	var stato := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 200:
		var p := {"id": i + 1, "piano": SimIstantanea.PIANI[rng.randi() % 4], "x": rng.randf_range(0, 54), "y": rng.randf_range(0, 44),
			"dir": rng.randf_range(0, 360), "andatura": rng.randi() % 3, "posa": pose[rng.randi() % pose.size()], "visibile": rng.randf() < 0.8,
			"collegamento": "", "progresso": 0.0, "piano_da": "", "piano_a": ""}
		if i % 7 == 0:
			p["collegamento"] = collegamenti[rng.randi() % collegamenti.size()]
			p["progresso"] = rng.randf()
			p["piano_da"] = "pt"
			p["piano_a"] = "p1"
		stato.append(p)
	var b := SimIstantanea.codifica(1234.5, 812.25, 2.0, stato, collegamenti)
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
		for k in ["id", "piano", "andatura", "posa", "visibile", "collegamento", "piano_da", "piano_a"]:
			if s[k] != q[k]:
				diversi += 1
	print("1. 200 persone (28 sulle scale): %d byte, %.1f a persona; errore massimo %.2f mm, %.2f°, salita %.2f%%" % [b.size(), (b.size() - 24) / 200.0, e_pos * 1000, e_dir, e_prog * 100])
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
