extends SceneTree
## Prova di parità con il motore JS e controlli di strumenti/routine/prova.js.
## Uso: strumenti/prova.sh res://test/sim/prova_giornata.gd
##
## Rifà quello che fa prova.js (raggiungibilità con il seme 1, una giornata intera con il seme 3, un rumore alle 09:10 e
## uno dopo le 22:00) e lo confronta con test/sim/riferimento_seme3.json, scritto da test/sim/riferimento.js con Node:
##  - la lunghezza di ognuno dei 610 percorsi della prova di raggiungibilità (bit per bit);
##  - a ogni passo (29.200) una somma di controllo delle posizioni di tutti: dice il primo passo in cui le due
##    simulazioni si separano, se succede;
##  - ogni riga del registro (istante, ora, testo, tipo);
##  - dieci fotografie di tutte le persone (piano, x, y, che cosa fanno, pila) e statistiche e scorte finali.
## Poi controlla le stesse cose di prova.js. Esce con 0 se tutto va bene.

const RIF := "res://test/sim/riferimento_seme3.json"

var errori: Array[String] = []
var avvisi: Array[String] = []


func ok(cond: bool, msg: String) -> void:
	if not cond:
		errori.append(msg)


static func hex(v: float) -> String:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_double(0, v)
	return b.hex_encode()


static func leggi_json(p: String) -> Variant:
	var f := FileAccess.open(p, FileAccess.READ)
	return JSON.parse_string(f.get_as_text())


func _initialize() -> void:
	var R: Dictionary = leggi_json("res://dati/routine.json")
	var P: Dictionary = leggi_json("res://dati/piante.json")
	var rif: Dictionary = leggi_json(RIF)
	var t_avvio := Time.get_ticks_msec()
	var G := SimGriglie.new()
	G.costruisci(P, R)
	print("griglie costruite in %d ms" % (Time.get_ticks_msec() - t_avvio))

	# ---- 1. raggiungibilità ----
	var M0 := SimMotore.new(R, P, {"seme": 1, "griglie": G})
	var re_ag := RegEx.create_from_string("^(box|controllo\\.console|tvcc|portineria|isolamento|altana|ristoro|bagni|generatore|visite\\.(scrivania|porta)|perquisizione\\.agente|controllo\\.agente|cortile\\.agente|mensa\\.agente)")
	var re_vis := RegEx.create_from_string("^(atrio|controllo\\.(armadietti|metal|visitatore)|visite\\.visitatore)")
	var partenza := {"detenuto": ["pt", 14.7, 2.8], "agente": ["pt", 42.2, 6.0], "visitatore": ["pt", 50.0, 43.5]}
	var percorsi: Array = []
	var raggiungi := func(profilo: String, piano: String, x: float, y: float, via: Variant = null) -> SimRotta:
		var a := SimPersona.new()
		a.profilo = profilo
		a.piano = partenza[profilo][0]
		a.x = partenza[profilo][1]
		a.y = partenza[profilo][2]
		var r := M0.pianifica(a, {"piano": piano, "x": x, "y": y}, {"via": via})
		percorsi.append([hex(M0.lunghezza_percorso(r)) if r else null, r.legs.size() if r else 0])
		return r
	var t1 := Time.get_ticks_msec()
	for id in R["luoghi"]:
		var L: Dictionary = R["luoghi"][id]
		var profilo := "agente" if re_ag.search(id) else ("visitatore" if re_vis.search(id) else "detenuto")
		for k in L["punti"].size():
			var p: Array = L["punti"][k]
			ok(raggiungi.call(profilo, L["piano"], p[0], p[1]) != null, "luogo %s[%d] non raggiungibile da un %s" % [id, k, profilo])
	for id in R["percorsi"]:
		var prof := "detenuto" if (id.begins_with("pulizia") or id.begins_with("baia") or id.begins_with("passeggio")) else "agente"
		var tappe: Array = R["percorsi"][id]["tappe"]
		for k in tappe.size():
			ok(raggiungi.call(prof, tappe[k][0], tappe[k][1], tappe[k][2]) != null, "percorso %s tappa %d non raggiungibile da un %s" % [id, k + 1, prof])
	for c in R["celle"]:
		for p in c["letti"] + c["inPiedi"]:
			ok(raggiungi.call("detenuto", c["piano"], p[0], p[1]) != null, "cella %s punto %s non raggiungibile" % [c["id"], p])
	ok(raggiungi.call("detenuto", "pt", 50.0, 41.0) == null, "un detenuto arriva nell’atrio")
	ok(raggiungi.call("detenuto", "p1", 47.0, 26.0) == null, "un detenuto arriva al ristoro agenti")
	ok(raggiungi.call("visitatore", "pt", 20.0, 35.2) == null, "un visitatore arriva in corridoio")
	ok(raggiungi.call("detenuto", "s", 7.3, 25.75, ["MC"]) != null, "il deposito non si raggiunge col montacarichi")
	var diversi := 0
	for i in mini(percorsi.size(), rif["percorsi"].size()):
		var j: Array = rif["percorsi"][i]
		if percorsi[i][0] != j[5] or percorsi[i][1] != int(j[6]):
			diversi += 1
			if diversi <= 5:
				print("  percorso diverso: ", j.slice(0, 5), " GD ", percorsi[i], " JS ", [j[5], j[6]])
	ok(percorsi.size() == rif["percorsi"].size(), "numero di percorsi diverso: %d contro %d" % [percorsi.size(), rif["percorsi"].size()])
	ok(diversi == 0, "%d percorsi su %d diversi dal JS" % [diversi, percorsi.size()])
	print("raggiungibilità: %d punti provati in %d ms, %d diversi dal JS" % [percorsi.size(), Time.get_ticks_msec() - t1, diversi])

	# ---- 2. una giornata intera ----
	var M := SimMotore.new(R, P, {"seme": 3, "griglie": G})
	M.lancia = true
	var registro: Array = []
	M.registro.connect(func(_m: float, testo: String, tipo: String) -> void: registro.append([hex(M.t), M.ora(), testo, tipo]))
	var passi := int(SimMat.arrotonda(((24 * 60 + 20) * M.spm) / 0.1))
	var somme: String = rif["somme"]
	var primo_diverso := -1
	var fotografie_diverse := 0
	var ord_piano := {"s": 1, "pt": 2, "p1": 3, "t": 4}
	var controlli := ["07:15", "07:55", "09:30", "11:00", "12:20", "13:45", "15:00", "17:45", "18:40", "20:00", "23:00"]
	var istantanee := {}
	var mangiato := {"colazione": {}, "pranzo": {}, "cena": {}}
	var portiere := M.persona_codice("A4")
	var sostituto := M.persona_codice("A11")
	var isol := M.persona_codice("A5")
	var rumore_fatto := false
	var rumore_guardia: SimPersona = null
	var rumore_base := ""
	var ripresa := {}
	var pranzo_visto := {}
	var sotto_abusivi := {}
	var isol_partenza := Vector2.INF
	var isol_max := 0.0
	var isol_indagine := false
	var rumore_isol := false
	var posto_isol: Array = R["luoghi"]["isolamento.posto"]["punti"][0]
	var tempi := PackedFloat64Array()
	var t_giorno := Time.get_ticks_msec()
	for k in passi:
		var u0 := Time.get_ticks_usec()
		M.passo(0.1)
		tempi.append((Time.get_ticks_usec() - u0) / 1000.0)
		var s := 0.0
		for a in M.agenti:
			s += a.x + 2 * a.y + ord_piano[a.piano]
		if primo_diverso < 0 and hex(s) != somme.substr(k * 16, 16):
			primo_diverso = k
			print("  prima differenza al passo %d (%s)" % [k, M.ora()])
		if k % 3000 == 2999:
			var f: Dictionary = rif["fotografie"][k / 3000]
			var persone: Array = f["persone"]
			var nd := 0
			for i in mini(persone.size(), M.agenti.size()):
				var a := M.agenti[i]
				var j: Array = persone[i]
				var pila := ">".join(a.stack.map(func(b: SimLivello) -> String: return b.chiave))
				if j[0] != a.codice or j[1] != a.piano or j[2] != hex(a.x) or j[3] != hex(a.y) or j[4] != a.desc or j[5] != pila:
					nd += 1
					if nd <= 3:
						print("  %s, %s: GD %s JS %s" % [M.ora(), a.codice, [a.piano, a.x, a.y, a.desc, pila], j])
			if nd or persone.size() != M.agenti.size():
				fotografie_diverse += 1
		var ora := M.ora()
		if ora in controlli and not istantanee.has(ora):
			var c := {}
			for a in M.agenti:
				var cat := M.categoria(a)
				c[cat] = c.get(cat, 0) + 1
			istantanee[ora] = c
		for a in M.agenti:
			if a.tipo == "detenuto" and a.desc == "mangia" and mangiato.has(M.fascia.get("pasto", "")):
				mangiato[M.fascia["pasto"]][a.codice] = true
		if not rumore_fatto and ora == "09:10":
			rumore_fatto = true
			M.rumore("pt", 11.8, 20, "vassoio")
			for a in M.agenti:
				if a.stack.any(func(b: SimLivello) -> bool: return b.nome == "indagine"):
					rumore_guardia = a
					break
			if rumore_guardia:
				rumore_base = rumore_guardia.stack[0].chiave
		if ora == "13:40" and pranzo_visto.is_empty():
			pranzo_visto = {"portiere": M.stanza(portiere.piano, portiere.x, portiere.y).get("id"), "desc": portiere.desc, "sostituto": M.stanza(sostituto.piano, sostituto.x, sostituto.y).get("id")}
		if k % 20 == 0:
			for a in M.agenti:
				if a.tipo == "detenuto" and a.piano == "s" and a.dati.get("lavoro") != "lavanderia":
					sotto_abusivi[a.nome + " (" + a.desc + ", " + ora + ")"] = true
		if not rumore_isol and ora >= "22:00" and SimMat.ipot(isol.x - posto_isol[0], isol.y - posto_isol[1]) < 0.5:
			rumore_isol = true
			isol_partenza = Vector2(isol.x, isol.y)
			M.rumore("s", 11.8, 19, "bidone")
		var isol_indaga := isol.stack.any(func(b: SimLivello) -> bool: return b.nome == "indagine")
		if isol_partenza != Vector2.INF and isol_indaga:
			isol_indagine = true
			isol_max = maxf(isol_max, SimMat.ipot(isol.x - isol_partenza.x, isol.y - isol_partenza.y))
		if rumore_guardia and ripresa.is_empty() and rumore_fatto and not rumore_guardia.stack.any(func(b: SimLivello) -> bool: return b.nome == "indagine"):
			ripresa = {"ora": ora, "base": rumore_guardia.stack[0].chiave, "n": rumore_guardia.stack.size()}
	var ms_giorno := Time.get_ticks_msec() - t_giorno
	print("giornata simulata in %.1f s (%d passi)" % [ms_giorno / 1000.0, passi])

	# ---- confronto ----
	var reg_rif: Array = rif["registro"]
	var righe_diverse := 0
	for i in maxi(registro.size(), reg_rif.size()):
		var g: Array = registro[i] if i < registro.size() else []
		var j: Array = reg_rif[i] if i < reg_rif.size() else []
		if g != j:
			righe_diverse += 1
			if righe_diverse <= 5:
				print("  registro %d: GD %s | JS %s" % [i, g, j])
	ok(primo_diverso < 0, "le posizioni si separano da quelle del JS al passo %d" % primo_diverso)
	ok(righe_diverse == 0, "%d righe di registro diverse dal JS (su %d)" % [righe_diverse, reg_rif.size()])
	ok(fotografie_diverse == 0, "%d fotografie su 10 diverse dal JS" % fotografie_diverse)
	var stats_ok := true
	for k in rif["fine"]["stats"]:
		if float(M.stats.get(k, -1)) != float(rif["fine"]["stats"][k]):
			stats_ok = false
	ok(stats_ok, "statistiche diverse: GD %s JS %s" % [M.stats, rif["fine"]["stats"]])
	var scorte_ok := true
	for k in rif["fine"]["scorte"]:
		if float(M.scorte.get(k, -1)) != float(rif["fine"]["scorte"][k]):
			scorte_ok = false
	ok(scorte_ok, "scorte finali diverse: GD %s JS %s" % [M.scorte, rif["fine"]["scorte"]])
	print("parità: posizioni %s, registro %d/%d righe uguali, fotografie %d/10 uguali" % ["uguali a ogni passo" if primo_diverso < 0 else "diverse dal passo %d" % primo_diverso, reg_rif.size() - righe_diverse, reg_rif.size(), 10 - fotografie_diverse])

	# ---- controlli di prova.js ----
	for ora in istantanee:
		print("  ", ora, " ", istantanee[ora])
	var non_cucina := 0
	for d in R["detenuti"]:
		var lav := str(d.get("lavoro", ""))
		if not (lav.contains("cuoco") or lav.contains("lavapiatti")):
			non_cucina += 1
	for k in mangiato:
		ok(mangiato[k].size() >= non_cucina - 1, "%s: hanno mangiato in mensa %d detenuti su %d" % [k, mangiato[k].size(), non_cucina])
	ok(istantanee.has("11:00") and istantanee["11:00"].get("aria", 0) >= 40, "all’ora d’aria non sono tutti in cortile")
	ok(istantanee.has("23:00") and istantanee["23:00"].get("cella", 0) == R["detenuti"].size(), "di notte non sono tutti in cella")
	ok(rumore_guardia != null, "nessun agente è andato a controllare il rumore delle 09:10")
	ok(not ripresa.is_empty() and ripresa["base"] == rumore_base and ripresa["n"] == 1, "l’agente non ha ripreso la sua routine dopo il rumore: %s %s" % [rumore_base, ripresa])
	ok(M.stats["visite"] >= 3, "meno di tre visite")
	var chiuse := 0
	for v in M.visite:
		if v["chiusa"]:
			chiuse += 1
	ok(chiuse == M.visite.size(), "qualche visita non si è chiusa")
	ok(M.stats["bloccati"] == 0, "%d volte qualcuno non ha trovato la strada" % M.stats["bloccati"])
	ok(M.stats["casse"] >= 20, "scaricate solo %s casse" % M.stats["casse"])
	ok(pranzo_visto.get("portiere") == "ristoro", "alle 13:40 il portiere non è nella sala ristoro: %s" % pranzo_visto)
	ok(pranzo_visto.get("sostituto") == "portineria", "alle 13:40 in portineria non c’è il sostituto: %s" % pranzo_visto)
	ok(sotto_abusivi.is_empty(), "nel sotterraneo ci sono detenuti che non lavorano in lavanderia: %s" % [sotto_abusivi.keys().slice(0, 5)])
	ok(isol_indagine and isol_max <= float(M.persona_codice("A5").dati["vicino"]) + 1, "l’agente dell’isolamento non reagisce al rumore o si allontana troppo (%.1f m)" % isol_max)
	ok(float(M.scorte["montacarichi"]) == 0.0, "a fine giornata nel montacarichi restano %s casse" % M.scorte["montacarichi"])
	print("pasti: colazione %d · pranzo %d · cena %d | statistiche: %s" % [mangiato["colazione"].size(), mangiato["pranzo"].size(), mangiato["cena"].size(), M.stats])
	print("portiere alle 13:40: %s | isolamento: si allontana al massimo %.1f m" % [pranzo_visto.get("desc"), isol_max])

	# ---- costo (solo un'indicazione: qui il passo è intero, nel gioco Sim lo spezza su più fotogrammi) ----
	var ord := tempi.duplicate()
	ord.sort()
	var somma := 0.0
	for x in tempi:
		somma += x
	print("costo del passo (0,1 s di gioco, 57 persone): medio %.3f ms, mediano %.3f, 99%% %.2f, 99,9%% %.2f, massimo %.1f ms" % [somma / tempi.size(), ord[ord.size() / 2], ord[int(ord.size() * 0.99)], ord[int(ord.size() * 0.999)], ord[ord.size() - 1]])
	print("A*: %d ricerche, %d celle espanse, %d percorsi presi dalla memoria, %d scartati subito (non collegati)" % [G.n_astar, G.n_espansi, G.n_cache, G.n_scartati])

	if errori.is_empty():
		print("\ntutto a posto")
		quit(0)
	else:
		print("\nPROBLEMI:")
		for e in errori:
			print(" - ", e)
		quit(1)
