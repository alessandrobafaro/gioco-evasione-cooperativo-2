extends SceneTree
## Sonda (non è una prova): il piano di un giro secondo la lavagna e quello che fa davvero la ronda.
## Uso: godot --headless -s res://test/gioco_oggetti/sonda_giro.gd -- A10 14:20 [secondi]

func _initialize() -> void:
	await process_frame
	var S: Node = root.get_node("Sim")
	var arg := OS.get_cmdline_user_args()
	var codice := arg[0] if arg.size() > 0 else "A10"
	var ora := arg[1] if arg.size() > 1 else "14:20"
	var secondi := float(arg[2]) if arg.size() > 2 else 120.0
	S.usa_thread = false
	S.avvia(3, {"ora": Regole.ORA_INIZIO})
	S.attiva = false
	S.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	var M: SimMotore = S.motore
	var L: Node = (load("res://src/gioco/lavagna.gd") as GDScript).new()
	root.add_child(L)
	await process_frame
	while fmod(M.minuto(), 1440.0) < M.hhmm(ora):
		M.passo(S.DT)
	S._passo_intero()
	S._raccogli()
	var a := M.persona_codice(codice)
	var base := String(a.dati["base"]["percorso"])
	var pg: Dictionary = L.piano_giro(base)
	print("giro %s, periodo %.1f" % [base, pg["periodo"]])
	for e in pg["eventi"]:
		print("  t %6.1f  %-8s i %d j %d  sosta %.1f  %s %s" % [e["t"], e["tipo"], e["i"], e["j"], e["sosta"], e["porta"], e["luogo"]])
	print("tappe: ", pg["tappe"])
	var d: Dictionary = L.dati()
	for v in d["ronde"]:
		if v["codice"] == codice:
			print("adesso: ", v["adesso"])
			for p in v["prossimi"]:
				print("  previsto t %.1f (dt %.1f) %s i %d j %d %s" % [p["t"], p["dt"], p["tipo"], p["i"], p["j"], p["luogo"]])
	for r in S.ronde():
		if r.get("codice", "") == codice:
			print("stato: tappa %d fase %d affaccio_n %s resto %.1f cima «%s»" % [r["tappa"], r["fase"], r.get("affaccio_n", "-"), r["resto_s"], r["cima"]])
	var prima := []
	var t0 := M.t
	while M.t - t0 < secondi:
		M.passo(S.DT)
		var b := a.base()
		var j: Variant = b.chiamate[0].get("j") if not b.chiamate.is_empty() else null
		var adesso := [b.tappa, b.chiamate[0].pc if not b.chiamate.is_empty() else -1, j, a.top() == b]
		if adesso != prima:
			print("  t %.1f  tappa %d pc %d j %s  in cima la ronda: %s  (%.1f, %.1f) %s" % [M.t, adesso[0], adesso[1], adesso[2], adesso[3], a.x, a.y, a.desc])
			prima = adesso
	S.ferma()
	quit(0)
