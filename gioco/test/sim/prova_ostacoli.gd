extends SceneTree
## Gli ostacoli in più del modulo arredi (i mobili delle tavole di dettaglio che piante.json non ha) e la
## raggiungibilità: ogni luogo, ogni tappa e ogni punto delle celle deve restare raggiungibile come senza.
## Uso: strumenti/prova.sh res://test/sim/prova_ostacoli.gd
## Legge res://dati/arredi.json se c'è; altrimenti test/sim/arredi_fuori_pianta.json, una copia delle 241 voci
## "fuori_pianta" con collisione presa dal ramo principale il 30/11 (da togliere quando arredi.json è in questa copia).
## Per ogni punto che si chiude cerca quali arredi lo chiudono, togliendoli uno alla volta.

var errori: Array[String] = []
var SimScript: GDScript


func ok(cond: bool, msg: String) -> void:
	if not cond:
		errori.append(msg)


static func leggi(p: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(p))


func _initialize() -> void:
	SimScript = load("res://src/sim/sim.gd")
	var R0: Dictionary = leggi("res://dati/routine.json")
	var P: Dictionary = leggi("res://dati/piante.json")
	var fonte := "res://dati/arredi.json" if FileAccess.file_exists("res://dati/arredi.json") else "res://test/sim/arredi_fuori_pianta.json"
	var lista: Array = leggi(fonte)
	var da: Dictionary = SimScript.ostacoli_da_arredi(lista)
	var ost: Dictionary = da["ostacoli"]
	var voci := []          # [piano, rettangolo, id] per cercare i colpevoli
	for piano in ost:
		for i in ost[piano].size():
			voci.append([piano, ost[piano][i], da["ids"][piano][i]])
	print("arredi da %s: %d ostacoli in più (%s); passabili come le sedie delle piante (cerchi sotto i 40 cm): %d; senza misure, messi come quadrati da 50 cm: %s" % [fonte, voci.size(), ost.keys().map(func(k): return "%s %d" % [k, ost[k].size()]), da["seduti"].size(), da["presunti"]])
	var R := SimVariante.applica(R0, P)
	var G0 := SimGriglie.new()
	G0.costruisci(P, R)
	var G1 := SimGriglie.new()
	G1.costruisci(P, R, ost)
	var M0 := SimMotore.new(R, P, {"griglie": G0})
	var M1 := SimMotore.new(R, P, {"griglie": G1})
	# i punti da provare, con i profili di prova.js (i luoghi nuovi della variante: profilo degli agenti)
	var re_ag := RegEx.create_from_string("^(box|controllo\\.console|tvcc|portineria|isolamento|altana|ristoro|bagni|generatore|visite\\.(scrivania|porta)|perquisizione\\.agente|controllo\\.agente|cortile\\.agente|mensa\\.agente)")
	var re_vis := RegEx.create_from_string("^(atrio|controllo\\.(armadietti|metal|visitatore)|visite\\.visitatore)")
	var punti := []
	for id in R["luoghi"]:
		var L: Dictionary = R["luoghi"][id]
		var prof := "agente" if (re_ag.search(id) or SimVariante.LUOGHI.has(id)) else ("visitatore" if re_vis.search(id) else "detenuto")
		for k in L["punti"].size():
			punti.append([prof, L["piano"], L["punti"][k][0], L["punti"][k][1], "luogo %s[%d]" % [id, k]])
	for id in R["percorsi"]:
		var prof := "detenuto" if (id.begins_with("pulizia") or id.begins_with("baia") or id.begins_with("passeggio")) else "agente"
		var tp: Array = R["percorsi"][id]["tappe"]
		for k in tp.size():
			punti.append([prof, tp[k][0], tp[k][1], tp[k][2], "tappa %s %d" % [id, k + 1]])
	for c in R["celle"]:
		var lp: Array = c["letti"] + c["inPiedi"]
		for k in lp.size():
			punti.append(["detenuto", c["piano"], lp[k][0], lp[k][1], "cella %s punto %d" % [c["id"], k]])
	var partenza := {"detenuto": ["pt", 14.7, 2.8], "agente": ["pt", 42.2, 6.0], "visitatore": ["pt", 50.0, 43.5]}
	var chiusi := []
	var dentro := []
	for q in punti:
		var a := SimPersona.new()
		a.profilo = q[0]
		a.piano = partenza[q[0]][0]
		a.x = partenza[q[0]][1]
		a.y = partenza[q[0]][2]
		var prima := M0.pianifica(a, {"piano": q[1], "x": q[2], "y": q[3]}) != null
		var dopo := M1.pianifica(a, {"piano": q[1], "x": q[2], "y": q[3]}) != null
		if prima and not dopo:
			chiusi.append(q)
		for v in voci:
			var r: Array = v[1]
			if v[0] == q[1] and q[2] >= r[0] - 0.08 and q[2] <= r[0] + r[2] + 0.08 and q[3] >= r[1] - 0.08 and q[3] <= r[1] + r[3] + 0.08:
				dentro.append("%s dentro %s" % [q[4], v[2]])
	print("punti provati: %d; chiusi dagli ostacoli in più: %d; punti dentro un arredo (+8 cm): %d %s" % [punti.size(), chiusi.size(), dentro.size(), dentro])
	for q in chiusi:
		# chi lo chiude: si toglie un arredo alla volta fra quelli a meno di 4 m
		var colpevoli := []
		for i in voci.size():
			var v: Array = voci[i]
			var r: Array = v[1]
			if v[0] != q[1] or SimMat.ipot(r[0] + r[2] / 2 - q[2], r[1] + r[3] / 2 - q[3]) > 4.0:
				continue
			var senza := {}
			for j in voci.size():
				if j != i:
					if not senza.has(voci[j][0]):
						senza[voci[j][0]] = []
					senza[voci[j][0]].append(voci[j][1])
			var G2 := SimGriglie.new()
			G2.costruisci(P, R, senza)
			var M2 := SimMotore.new(R, P, {"griglie": G2})
			var a := SimPersona.new()
			a.profilo = q[0]
			a.piano = partenza[q[0]][0]
			a.x = partenza[q[0]][1]
			a.y = partenza[q[0]][2]
			if M2.pianifica(a, {"piano": q[1], "x": q[2], "y": q[3]}) != null:
				colpevoli.append(v[2])
		print("  chiuso: %s (%s %.2f, %.2f, profilo %s) — lo chiude: %s" % [q[4], q[1], q[2], q[3], q[0], colpevoli if not colpevoli.is_empty() else "più arredi insieme"])
		errori.append("%s chiuso da %s" % [q[4], colpevoli])

	# una giornata del gioco con gli ostacoli: nessuno resta bloccato
	var M := SimMotore.new(R, P, {"seme": 3, "correzioni": true, "griglie": G1})
	var righe := []
	M.registro.connect(func(_m, testo, tipo): if tipo == "errore": righe.append(M.ora() + " " + testo))
	var mangiato := {}
	for k in 14600:
		M.passo(0.1)
		for a in M.agenti:
			if a.tipo == "detenuto" and a.desc == "mangia":
				mangiato[M.fascia.get("pasto", "") + a.codice] = true
	print("giornata con gli ostacoli: %s, pasti consumati %d (su 3 × 36), righe di errore %d %s" % [M.stats, mangiato.size(), righe.size(), righe.slice(0, 5)])
	ok(M.stats["bloccati"] == 0, "con gli ostacoli in più qualcuno non trova la strada %d volte" % M.stats["bloccati"])
	ok(mangiato.size() >= 3 * 35, "con gli ostacoli in più mangiano solo %d volte" % mangiato.size())
	if errori.is_empty():
		print("\ntutto a posto")
		quit(0)
	else:
		print("\nPROBLEMI:")
		for e in errori:
			print(" - ", e)
		quit(1)
