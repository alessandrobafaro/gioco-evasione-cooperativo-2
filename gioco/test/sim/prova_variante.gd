extends SceneTree
## La giornata del gioco: le routine con la variante (giocatori, posti vacanti, tecnico, medico, capo d'arte).
## Uso: strumenti/prova.sh res://test/sim/prova_variante.gd
## Controlla che cicli e scorte reggano senza i quattro lavoranti tolti e che le persone nuove facciano la loro giornata.

var errori: Array[String] = []


func ok(cond: bool, msg: String) -> void:
	if not cond:
		errori.append(msg)


static func leggi_json(p: String) -> Variant:
	return JSON.parse_string(FileAccess.open(p, FileAccess.READ).get_as_text())


func _initialize() -> void:
	var R0: Dictionary = leggi_json("res://dati/routine.json")
	var P: Dictionary = leggi_json("res://dati/piante.json")
	var R := SimVariante.applica(R0, P)
	var gio: Dictionary = R["giocatori"]
	print("cella dei giocatori: %s · tolti: %s · senza lavoro: %s" % [gio["cella"], gio["tolti"], gio["senza_lavoro"]])
	ok(gio["cella"] == "C4", "la cella segnata zone-you dovrebbe essere la C4, è «%s»" % gio["cella"])
	ok(gio["tolti"].size() == 4, "dovevano essere tolti quattro detenuti: %s" % [gio["tolti"]])
	ok(R["detenuti"].size() == R0["detenuti"].size() - 4, "detenuti rimasti: %d" % R["detenuti"].size())
	var lavori := {}
	for d in R["detenuti"]:
		var l = d.get("lavoro")
		if l:
			lavori[l] = lavori.get(l, 0) + 1
	print("lavoranti rimasti: ", lavori)
	ok(not lavori.has("lavanderia"), "in lavanderia c'è ancora qualcuno")
	ok(lavori.get("officina", 0) == 2 and lavori.get("pulizie", 0) == 2, "officina e pulizie dovevano perdere un lavorante ciascuna")

	var M := SimMotore.new(R, P, {"seme": 5, "correzioni": true})
	# i luoghi nuovi si raggiungono (agenti e civili dall'atrio)
	for id in SimVariante.LUOGHI:
		var L: Dictionary = R["luoghi"][id]
		for p in L["punti"]:
			var a := SimPersona.new()
			a.profilo = "agente"
			a.piano = "pt"
			a.x = 50.0
			a.y = 43.5
			ok(M.pianifica(a, {"piano": L["piano"], "x": p[0], "y": p[1]}) != null, "luogo nuovo %s (%s) non raggiungibile" % [id, p])
	# ogni scala si raggiunge dalle altre dello stesso piano (con i dati originali S3 e S4 erano murate)
	for piano in ["s", "pt", "p1", "t"]:
		var lp := []
		for l in R["collegamenti"]:
			if l["piani"].has(piano):
				lp.append([l["id"], l["piani"][piano]])
		for i in lp.size():
			for j in range(i + 1, lp.size()):
				var c := M.G.cammino(M.G.gid(piano, "agente"), lp[i][1][0], lp[i][1][1], lp[j][1][0], lp[j][1][1])
				ok(not c.is_empty(), "%s: le scale %s e %s non sono collegate" % [piano, lp[i][0], lp[j][0]])
	# correzione delle soste annidate: chi passa dai bagni poi arriva al caffè (con i dati originali restava ai lavabi)
	for corr in [true, false]:
		var Mc := SimMotore.new(R, P, {"seme": 5, "correzioni": corr, "griglie": M.G})
		var g := Mc.persona_codice("A9")
		var bl := SimLivello.new(SimComportamenti.Soste.new([
			{"prob": 100, "passi": [{"luogo": "bagni.p1", "fai": "è in bagno", "durata": [1, 1]}, {"luogo": "bagni.lavabi", "fai": "si lava le mani", "durata": [1, 1]}]},
			{"luogo": "ristoro.caffe", "fai": "si fa un caffè al cucinotto", "durata": [1, 1]},
			{"luogo": "ristoro.sedie", "fai": "beve il caffè al tavolo", "anim": "seduto"}]))
		bl.prio = 5
		bl.nome = "prova"
		Mc.ordina(g, bl)
		var visti := {}
		for k in 1500:
			Mc.passo(0.1)
			visti[g.desc] = true
		print("soste annidate, correzioni %s: %s" % [corr, visti.keys().filter(func(d): return not d.begins_with("va") and not d.contains("tappa"))])
		if corr:
			ok(visti.has("beve il caffè al tavolo"), "con le correzioni l'agente non arriva al caffè dopo i bagni")
		else:
			ok(not visti.has("si fa un caffè al cucinotto"), "senza correzioni il difetto non si vede più: va tolta la correzione?")
	var settori := {}
	for a in M.agenti:
		if a.dati.get("lavoro") == "pulizie":
			settori[a.settore] = a.codice
	print("settori delle pulizie coperti: ", settori)
	ok(not settori.has("pulizia_bd") and settori.size() == 2, "il settore di D (corridoi delle Ali B e D) dovrebbe essere libero: %s" % settori)

	var tec := M.persona_codice("T1")
	var med := M.persona_codice("M1")
	var cap := M.persona_codice("K1")
	var portiere := M.persona_codice("A4")
	var sostituto := M.persona_codice("A11")
	var a12 := M.persona_codice("A12")
	var mangiato := {"colazione": {}, "pranzo": {}, "cena": {}}
	var conta := {}
	var tec_ore := {}
	var tec_visibile_ore := {}
	var med_ore := {}
	var cap_ore := {}
	var a12_generatore := 0
	var portiere_passi := []
	var pause_caffe := {}
	var bagno_poi_caffe := 0
	var sotto := {}
	var passi := int(SimMat.arrotonda(((24 * 60 + 20) * M.spm) / 0.1))
	var t0 := Time.get_ticks_msec()
	for k in passi:
		M.passo(0.1)
		var ora := M.ora()
		for a in M.agenti:
			if a.tipo == "detenuto" and a.desc == "mangia" and mangiato.has(M.fascia.get("pasto", "")):
				mangiato[M.fascia["pasto"]][a.codice] = true
		if ora in ["11:00", "23:00", "09:30", "15:00"] and not conta.has(ora):
			var c := {}
			for a in M.agenti:
				var cat := M.categoria(a)
				c[cat] = c.get(cat, 0) + 1
			conta[ora] = c
		if k % 50 == 0:
			var h := ora.substr(0, 2)
			# Il tecnico lavora in officina (piano terra) dalle 06:55 alle 17:00:
			# arriva a piedi dall'ingresso e la sera se ne va.
			if tec.visibile:
				tec_visibile_ore[h] = true
				if M.stanza(tec.piano, tec.x, tec.y).get("id", "") == "officina":
					tec_ore[h] = true
			if med.visibile and M.stanza(med.piano, med.x, med.y).get("id", "") in ["infermeria", "degenza"]:
				med_ore[h] = true
			if cap.visibile and M.stanza(cap.piano, cap.x, cap.y).get("id", "") == "officina":
				cap_ore[h] = true
			for a in M.agenti:
				if a.tipo == "detenuto" and a.piano == "s":
					sotto[a.nome] = true
		if not a12.stack.is_empty() and a12.stack[0].chiave == "posto:generatore.agente":
			a12_generatore += 1
		if ora >= "12:58" and ora <= "14:25" and (portiere_passi.is_empty() or portiere_passi[portiere_passi.size() - 1][1] != portiere.desc):
			portiere_passi.append([ora, portiere.desc, M.stanza(portiere.piano, portiere.x, portiere.y).get("id", "")])
		if ora == "14:10" and not conta.has("14:10"):
			conta["14:10"] = {"portineria": M.stanza(sostituto.piano, sostituto.x, sostituto.y).get("id") == "portineria" or M.stanza(portiere.piano, portiere.x, portiere.y).get("id") == "portineria"}
		if ora == "13:40" and not conta.has("13:40"):
			conta["13:40"] = {"portiere": M.stanza(portiere.piano, portiere.x, portiere.y).get("id"), "sostituto": M.stanza(sostituto.piano, sostituto.x, sostituto.y).get("id")}
		for a in M.agenti:
			if a.tipo == "agente" and not a.stack.is_empty() and a.stack[0].chiave == "pausa:pausa":
				var st: Dictionary = pause_caffe.get(a.codice, {})
				if a.desc == "è in bagno":
					st["bagno"] = true
				if a.desc.begins_with("si fa un caffè") and st.get("bagno", false) and not st.get("caffe", false):
					st["caffe"] = true
					bagno_poi_caffe += 1
				pause_caffe[a.codice] = st
	print("giornata del gioco simulata in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	for o in conta:
		print("  ", o, " ", conta[o])
	print("pasti: colazione %d · pranzo %d · cena %d | %s" % [mangiato["colazione"].size(), mangiato["pranzo"].size(), mangiato["cena"].size(), M.stats])
	print("scorte a fine giornata: ", M.scorte)
	print("portiere fra le 13 e le 14:25:")
	for p in portiere_passi:
		print("   ", p)
	print("medico in infermeria nelle ore: ", med_ore.keys())
	print("capo d'arte in officina nelle ore: ", cap_ore.keys())
	print("tecnico in officina nelle ore: ", tec_ore.keys(), " · visibile nelle ore: ", tec_visibile_ore.keys())
	print("agenti passati dal bagno e poi al caffè in questa giornata: ", bagno_poi_caffe)

	var detenuti: int = R["detenuti"].size()
	var non_cucina := 0
	for d in R["detenuti"]:
		if not (str(d.get("lavoro", "")) in ["cuoco", "lavapiatti"]):
			non_cucina += 1
	for k in mangiato:
		ok(mangiato[k].size() >= non_cucina - 1, "%s: hanno mangiato %d detenuti su %d" % [k, mangiato[k].size(), non_cucina])
	ok(conta.get("11:00", {}).get("aria", 0) >= detenuti - 4, "all’ora d’aria non sono tutti in cortile")
	ok(conta.get("23:00", {}).get("cella", 0) == detenuti, "di notte non sono tutti in cella")
	ok(M.stats["bloccati"] == 0, "%d volte qualcuno non ha trovato la strada" % M.stats["bloccati"])
	ok(M.stats["visite"] >= 3, "meno di tre visite")
	ok(float(M.scorte["furgone"]) == 0.0 and M.stats["casse"] >= 8, "il furgone non è stato scaricato: %s casse in dispensa, %s nel furgone" % [M.stats["casse"], M.scorte["furgone"]])
	ok(M.stats["piattiServiti"] >= 3 * (non_cucina - 1), "piatti serviti: %s" % M.stats["piattiServiti"])
	ok(a12_generatore == 0, "l'agente del sotterraneo è rimasto al gruppo elettrogeno per %d passi" % a12_generatore)
	ok(sotto.is_empty(), "detenuti nel sotterraneo senza lavoranti della lavanderia: %s" % [sotto.keys()])
	var tec_mancanti := []
	for h in ["07", "08", "09", "10", "11", "12", "13", "14", "15", "16"]:
		if not tec_ore.has(h):
			tec_mancanti.append(h)
	ok(tec_mancanti.is_empty(), "il tecnico non è in officina nelle ore del suo orario: %s" % [tec_mancanti])
	ok(not tec_visibile_ore.has("05") and not tec_visibile_ore.has("19") and not tec_visibile_ore.has("22") and not tec_visibile_ore.has("02"), "il tecnico è in giro fuori orario: %s" % [tec_visibile_ore.keys()])
	ok(med_ore.has("08") and med_ore.has("15") and not med_ore.has("06") and not med_ore.has("22"), "orario del medico sbagliato: %s" % [med_ore.keys()])
	ok(cap_ore.has("09") and cap_ore.has("16") and not cap_ore.has("07") and not cap_ore.has("19"), "orario del capo d'arte sbagliato: %s" % [cap_ore.keys()])
	ok(conta.get("13:40", {}).get("portiere") == "ristoro" and conta.get("13:40", {}).get("sostituto") == "portineria", "pranzo del portiere: %s" % conta.get("13:40"))
	ok(conta.get("14:10", {}).get("portineria", false), "alle 14:10 la portineria è vuota")
	var frigo := false
	var micro := false
	for p in portiere_passi:
		frigo = frigo or p[1].contains("frigorifero")
		micro = micro or p[1].contains("microonde")
	ok(frigo and micro, "il portiere non è passato da frigorifero e microonde")
	ok(portiere_passi.size() > 0 and portiere_passi[portiere_passi.size() - 1][2] == "portineria", "alle 14:25 il portiere non è tornato in portineria")

	if errori.is_empty():
		print("\ntutto a posto")
		quit(0)
	else:
		print("\nPROBLEMI:")
		for e in errori:
			print(" - ", e)
		quit(1)
