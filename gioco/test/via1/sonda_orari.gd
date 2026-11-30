extends SceneTree
## Sonda (non è una prova): dove sono le persone che contano per la via 1 nelle ore della giornata.
## Uso: strumenti/prova.sh res://test/via1/sonda_orari.gd [-- --seme 1 --passo 5]


func _initialize() -> void:
	await process_frame
	var S: Node = root.get_node("Sim")
	var seme := 1
	var passo := 5.0
	var a := OS.get_cmdline_user_args()
	if "--seme" in a:
		seme = int(a[a.find("--seme") + 1])
	if "--passo" in a:
		passo = float(a[a.find("--passo") + 1])
	S.usa_thread = false
	S.avvia(seme, {"ora": "06:50"})
	S.secondi_per_minuto = 3.0
	S.attiva = false
	var codici := ["A4", "A5", "A11", "A12", "A13", "A10", "A9", "A8", "T1", "M1", "K1"]
	var ids := {}
	for c in codici:
		ids[c] = S.persona_da_codice(c)
	var t0 := Time.get_ticks_msec()
	while S.minuto() < 15 * 60 + 40:
		S.avanza_subito(3.0 * passo)
		var riga: String = S.ora() + " "
		for c in codici:
			var p: Dictionary = S.persona_id(ids[c])
			var st: String = S.motore.stanza(p["piano"], p["x"], p["y"]).get("id", "?")
			riga += "| %s %s:%s(%.0f,%.0f)%s %s " % [c, p["piano"], st, p["x"], p["y"], "" if p["visibile"] else "*", String(p.get("attivita", "")).substr(0, 22)]
		print(riga)
	print("ms: ", Time.get_ticks_msec() - t0)
	quit(0)
