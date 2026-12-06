extends SceneTree
## La lavagna dei turni (src/gioco/lavagna.gd) contro la giornata simulata, senza grafica, e i posti degli oggetti
## rumorosi (src/gioco/rumorosi.gd) lontani dai cammini delle persone della simulazione.
## Uso: strumenti/prova.sh res://test/gioco_oggetti/prova_lavagna.gd      [-- --seme 3 --solo-misura --dettagli]
##
## La giornata della partita (Sim.avvia come Gioco.giornata, un minuto ogni Regole.SECONDI_PER_MINUTO secondi) dalle
## 06:50 alle 21:00. Ogni CAMPIONE minuti di gioco (dalle 07:40) si scrive la lavagna (Gioco.lavagna.dati(), come quando
## la legge un giocatore) e si segnano le previsioni: per ogni ronda in giro i prossimi passaggi (le soste e gli
## affacci) con il loro istante. Intanto si guarda che cosa fanno davvero le ronde, passo per passo (SimComportamenti.
## Ronda: l'arrivo a una tappa, l'inizio di una sosta, l'arrivo davanti alla porta di un affaccio). Alla fine:
##  1. ogni previsione con la ronda rimasta indisturbata fino al passaggio (niente sopra la routine, non trattenuta,
##     sempre la stessa ronda) ha l'errore entro max(TOLLERANZA_S, TOLLERANZA_QUOTA · anticipo);
##  2. la durata del giro scritta sulla lavagna contro i giri veri (fra due arrivi alla stessa tappa senza disturbi):
##     entro TOLLERANZA_GIRO;
##  3. la via 1 non diventa più facile: la lavagna non scrive mai le pause degli agenti, il portiere o la pattuglia del
##     sotterraneo (A12); il «poi» di ogni ronda è uno dei testi ammessi (POI_AMMESSI: le pause e la portineria sono
##     solo «poi fuori dal giro per un po'», senza ora) e non prevede passaggi oltre il prossimo cambio d'orario;
##  4. nessuna persona della simulazione passa a meno di RUMOROSI_METRI dal centro degli oggetti rumorosi
##     (dati/arredi.json, etichetta «rumoroso») senza un muro in mezzo: in piedi un oggetto è largo al più mezzo metro
##     (R1_PilaVassoi) e una persona ha 25 cm di raggio, quindi resta sempre aria fra i due.
## Esce con 1 se qualcosa non va (con --solo-misura stampa e basta).

const ESCLUSI := ["A12"]           # come Lavagna.ESCLUSI
const CAMPIONE := 25.0             # minuti di gioco fra una lettura della lavagna e l'altra
const DA := "07:40"
const FINE := "21:00"
const TOLLERANZA_S := 6.0          # secondi della simulazione (2 minuti di gioco)
const TOLLERANZA_QUOTA := 0.05     # dell'anticipo della previsione
const TOLLERANZA_GIRO := 0.04
const RUMOROSI_METRI := 0.9
const PAROLE_VIETATE := ["pausa", "portier", "Benedetti", "sotterraneo", "caffè", "bagni"]
const POI_AMMESSI := ["^$", "^riprende il giro alle \\d\\d:\\d\\d$", "^dalle \\d\\d:\\d\\d alle \\d\\d:\\d\\d presidio della mensa$",
	"^dalle \\d\\d:\\d\\d in cortile per l'aria$", "^alle \\d\\d:\\d\\d la conta$", "^poi fuori dal giro per un po'$"]

var errori: Array[String] = []
var S: Node
var M: SimMotore
var L: Node
var solo_misura := false
var dettagli := false
var previsioni: Array = []         # { idn, codice, t0, t, dt, tipo, i, j, n, luogo }
var eventi: Dictionary = {}        # idn → [ { t, tipo: "arrivo"|"sosta"|"affaccio", i, j } ]
var disturbi: Dictionary = {}      # idn → [ [t0, t1] ] intervalli con la ronda disturbata
var disturbo_da: Dictionary = {}   # idn → t d'inizio del disturbo in corso
var prima: Dictionary = {}         # idn → [tappa, fase, j]
var periodo_scritto: Dictionary = {}   # codice → secondi (dalla lavagna)
var rumorosi: Array = []           # [ { id, piano, x, y, min, chi, ora } ]
var letture := 0
var limiti_superati := 0
var poi_ammessi: Array[RegEx] = []
var fine_t := 0.0


func ok(cond: bool, msg: String) -> bool:
	print(("  ok  " if cond else "  NO  ") + msg)
	if not cond:
		errori.append(msg)
	return cond


func _initialize() -> void:
	await process_frame
	S = root.get_node("Sim")
	var arg := OS.get_cmdline_user_args()
	var seme := 3
	for i in arg.size():
		if arg[i] == "--seme" and i + 1 < arg.size():
			seme = int(arg[i + 1])
	solo_misura = arg.has("--solo-misura")
	dettagli = arg.has("--dettagli")
	S.usa_thread = false
	S.avvia(seme, {"ora": Regole.ORA_INIZIO})
	S.attiva = false
	S.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	M = S.motore
	L = (load("res://src/gioco/lavagna.gd") as GDScript).new()
	root.add_child(L)
	await process_frame
	print("=== seme %d" % seme)
	_carica_rumorosi()
	for r in POI_AMMESSI:
		poi_ammessi.append(RegEx.create_from_string(r))
	var t0 := Time.get_ticks_msec()
	_giornata()
	print("giornata simulata in %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_controlla_previsioni()
	_controlla_giri()
	_controlla_rumorosi()
	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	L.queue_free()
	S.ferma()
	quit(0 if errori.is_empty() or solo_misura else 1)


func _carica_rumorosi() -> void:
	var f := FileAccess.open("res://dati/arredi.json", FileAccess.READ)
	var lista: Array = JSON.parse_string(f.get_as_text())
	for a in lista:
		if "rumoroso" in a.get("etichette", []):
			# il punto da cui si guarda se c'è un muro in mezzo: 30 cm davanti (l'oggetto sta contro un muro)
			var av := Vector2.from_angle(deg_to_rad(float(a["dir"]))) * 0.3
			rumorosi.append({"id": String(a["id"]), "piano": String(a["piano"]), "x": float(a["x"]), "y": float(a["y"]),
				"fx": float(a["x"]) + av.x, "fy": float(a["y"]) + av.y, "min": INF, "chi": "", "ora": ""})
	ok(rumorosi.size() == 3, "tre oggetti rumorosi in dati/arredi.json (%s)" % ", ".join(rumorosi.map(func(r: Dictionary) -> String: return r["id"])))


# =====================================================================================================================
# La giornata
# =====================================================================================================================

func _giornata() -> void:
	var fine := M.hhmm(FINE)
	var prossima := M.hhmm(DA)
	var n := 0
	while fmod(M.minuto(), 1440.0) < fine:
		if fmod(M.minuto(), 1440.0) >= prossima:
			S._passo_intero()
			S._raccogli()                # Sim.tempo() e Sim.minuto() di adesso, come li legge la lavagna
			_leggi_lavagna()
			prossima += CAMPIONE
		else:
			M.passo(S.DT)
		_osserva()
		n += 1
		if n % 3 == 0:
			_misura_rumorosi()
	for idn in disturbo_da:
		disturbi[idn].append([float(disturbo_da[idn]), M.t + 1.0])
	disturbo_da.clear()
	fine_t = M.t


func _leggi_lavagna() -> void:
	var d: Dictionary = L.dati()
	letture += 1
	var pannello: Dictionary = L._pannello(d)
	var testo := JSON.stringify(pannello)
	for p in PAROLE_VIETATE:
		if p.to_lower() in testo.to_lower():
			ok(false, "%s: la lavagna scrive «%s»: %s" % [d["ora"], p, testo])
	if dettagli or letture == 1:
		print("\n--- la lavagna delle %s" % d["ora"])
		for r in pannello["righe"]:
			print("  %s — %s\n     Adesso: %s\n     %s\n     Prossimi passaggi: %s" % [r["nome"], r["giro"], r["adesso"], r["guarda"], r["prossimi"]])
		for nt in pannello["note"]:
			print("  " + nt)
	var ronde_sim := {}
	for r in S.ronde():
		ronde_sim[String(r.get("codice", ""))] = r
	for v: Dictionary in d["ronde"]:
		var codice := String(v["codice"])
		if codice in ESCLUSI:
			ok(false, "%s: sulla lavagna c'è %s" % [d["ora"], codice])
		if float(v["periodo_s"]) > 0.0:
			periodo_scritto[codice] = float(v["periodo_s"])
		if not poi_ammessi.any(func(re: RegEx) -> bool: return re.search(String(v["poi"])) != null):
			ok(false, "%s: il «poi» di %s non è fra quelli ammessi: «%s»" % [d["ora"], codice, v["poi"]])
		# niente previsioni oltre il prossimo cambio d'orario
		var r: Dictionary = ronde_sim.get(codice, {})
		var cambio: Dictionary = L._prossimo_cambio(r, float(d["minuto"]), (S.ronde().back() as Dictionary).get("fasce", []))
		var visti := {}
		for p: Dictionary in v["prossimi"]:
			if not cambio.is_empty() and float(p["minuto"]) > float(cambio["minuto"]) + 0.01:
				limiti_superati += 1
				ok(false, "%s: %s previsto alle %s, dopo il cambio d'orario delle %s" % [d["ora"], codice, p["ora"], L._hhmm(float(cambio["minuto"]))])
			var chiave := "%d:%d" % [int(p["i"]), int(p["j"])]
			visti[chiave] = int(visti.get(chiave, 0)) + 1
			previsioni.append({"idn": int(v["id"]), "codice": codice, "t0": M.t, "t": M.t + float(p["dt"]), "dt": float(p["dt"]),
				"tipo": String(p["tipo"]), "i": int(p["i"]), "j": int(p["j"]), "n": int(visti[chiave]), "luogo": String(p["luogo"]),
				"ora": String(d["ora"]), "ora_prevista": String(p["ora"])})


## Che cosa fanno davvero le ronde, a ogni passo.
func _osserva() -> void:
	for a in M.agenti:
		if a.tipo != "agente" or not a.dati.get("pattuglia", false) or a.codice in ESCLUSI:
			continue
		var b := a.base()
		var ronda: bool = b != null and b.chiave.begins_with("ronda:") and not b.chiamate.is_empty() and b.chiamate[0] != null
		var disturbato: bool = not ronda or a.top() != b or a.trattenuto_fino > M.t or not a.visibile
		if ronda:
			var base := String((a.dati.get("base", {}) as Dictionary).get("percorso", ""))
			disturbato = disturbato or b.chiave != "ronda:" + base
		if disturbato and not disturbo_da.has(a.idn):
			disturbo_da[a.idn] = M.t
		elif not disturbato and disturbo_da.has(a.idn):
			if not disturbi.has(a.idn):
				disturbi[a.idn] = []
			disturbi[a.idn].append([float(disturbo_da[a.idn]), M.t])
			disturbo_da.erase(a.idn)
		if not disturbi.has(a.idn):
			disturbi[a.idn] = []
		if not ronda:
			prima.erase(a.idn)
			continue
		var j: Variant = b.chiamate[0].get("j")
		var adesso := [int(b.tappa), int(b.chiamate[0].pc), int(j) if j != null else 0]
		var p: Array = prima.get(a.idn, [])
		prima[a.idn] = adesso
		if p.is_empty():
			continue
		if not eventi.has(a.idn):
			eventi[a.idn] = []
		var ev: Array = eventi[a.idn]
		if int(p[1]) == 2 and (adesso[1] != 2 or adesso[0] != int(p[0])):
			ev.append({"t": M.t, "tipo": "arrivo", "i": int(p[0]), "j": -1})
		if adesso[1] == 3 and (int(p[1]) != 3 or int(p[0]) != adesso[0]):
			ev.append({"t": M.t, "tipo": "sosta", "i": adesso[0], "j": -1})
		if adesso[1] == 6 and (int(p[1]) != 6 or int(p[2]) != adesso[2]):
			ev.append({"t": M.t, "tipo": "affaccio", "i": adesso[0], "j": adesso[2]})


func _misura_rumorosi() -> void:
	for a in M.agenti:
		if not a.visibile or a.via:
			continue
		for r: Dictionary in rumorosi:
			if a.piano != r["piano"] or absf(a.x - float(r["x"])) > 3.0 or absf(a.y - float(r["y"])) > 3.0:
				continue
			var d := Vector2(a.x, a.y).distance_to(Vector2(float(r["x"]), float(r["y"])))
			if d < float(r["min"]) and S.linea_libera(a.piano, float(r["fx"]), float(r["fy"]), a.x, a.y):
				r["min"] = d
				r["chi"] = "%s (%s, %s)" % [a.codice, a.tipo, a.desc]
				r["ora"] = M.ora() if M.has_method("ora") else str(M.minuto())


func _disturbato(idn: int, t0: float, t1: float) -> bool:
	for iv in disturbi.get(idn, []):
		if float(iv[0]) <= t1 and float(iv[1]) >= t0:
			return true
	return false


# =====================================================================================================================
# I controlli
# =====================================================================================================================

func _controlla_previsioni() -> void:
	print("\n--- 1. le previsioni (%d letture della lavagna, %d previsioni)" % [letture, previsioni.size()])
	var per_agente := {}
	var valide := 0
	var dentro := 0
	var entro_1 := 0
	var somma := 0.0
	var massimo := 0.0
	var peggiore := ""
	var non_viste := 0
	for p: Dictionary in previsioni:
		var idn := int(p["idn"])
		var t_vero := -1.0
		var conta := 0
		for e: Dictionary in eventi.get(idn, []):
			if float(e["t"]) < float(p["t0"]) - 0.05 or e["tipo"] != p["tipo"] or int(e["i"]) != int(p["i"]) or int(e["j"]) != int(p["j"]):
				continue
			conta += 1
			if conta == int(p["n"]):
				t_vero = float(e["t"])
				break
		var fino := t_vero if t_vero >= 0.0 else float(p["t"])
		if _disturbato(idn, float(p["t0"]), fino):
			continue
		if t_vero < 0.0 and float(p["t"]) > fine_t - TOLLERANZA_S:
			continue                      # dopo la fine della giornata simulata
		if t_vero < 0.0:
			non_viste += 1
			ok(false, "%s: %s doveva %s alle %s (%s) e non c'è passato" % [p["ora"], p["codice"], "guardare in" if p["tipo"] == "affaccio" else "sostare in", p["ora_prevista"], p["luogo"]])
			continue
		valide += 1
		var err := t_vero - float(p["t"])
		var tol := maxf(TOLLERANZA_S, TOLLERANZA_QUOTA * float(p["dt"]))
		somma += absf(err)
		if absf(err) > massimo:
			massimo = absf(err)
			peggiore = "%s alle %s per le %s (%s, anticipo %.0f s): %+.1f s" % [p["codice"], p["ora"], p["ora_prevista"], p["luogo"], p["dt"], err]
		if absf(err) <= tol:
			dentro += 1
		if absf(err) <= Regole.SECONDI_PER_MINUTO:
			entro_1 += 1
		var c := String(p["codice"])
		if not per_agente.has(c):
			per_agente[c] = {"n": 0, "somma": 0.0, "max": 0.0}
		per_agente[c]["n"] += 1
		per_agente[c]["somma"] += absf(err)
		per_agente[c]["max"] = maxf(per_agente[c]["max"], absf(err))
		if dettagli or absf(err) > tol:
			print("     %s %s alle %s → %s %s (%s): previsto fra %.0f s, errore %+.1f s%s" % ["  " if absf(err) <= tol else "!!",
				c, p["ora"], p["ora_prevista"], p["tipo"], p["luogo"], p["dt"], err, "" if absf(err) <= tol else " (tolleranza %.1f)" % tol])
	for c in per_agente:
		var x: Dictionary = per_agente[c]
		print("  %s: %d previsioni verificate, errore medio %.1f s, massimo %.1f s" % [c, x["n"], x["somma"] / maxf(x["n"], 1), x["max"]])
	print("  scartate perché la ronda è stata disturbata (rumori, chiacchiere, servizi) o dopo le %s: %d" % [FINE, previsioni.size() - valide - non_viste])
	print("  errore medio %.1f s (%.2f minuti di gioco), massimo %.1f s: %s" % [somma / maxf(valide, 1), somma / maxf(valide, 1) / Regole.SECONDI_PER_MINUTO, massimo, peggiore])
	print("  entro un minuto di gioco: %d su %d (%.0f%%)" % [entro_1, valide, 100.0 * entro_1 / maxf(valide, 1)])
	ok(valide >= 40, "almeno 40 previsioni verificate con la ronda indisturbata (%d)" % valide)
	ok(dentro == valide, "tutte entro max(%.0f s, %.0f%% dell'anticipo): %d su %d" % [TOLLERANZA_S, TOLLERANZA_QUOTA * 100, dentro, valide])
	ok(limiti_superati == 0, "nessuna previsione oltre il prossimo cambio d'orario")


func _controlla_giri() -> void:
	print("\n--- 2. la durata del giro")
	for a in M.agenti:
		if a.tipo != "agente" or not periodo_scritto.has(a.codice):
			continue
		var arrivi := []
		for e: Dictionary in eventi.get(a.idn, []):
			if e["tipo"] == "arrivo" and int(e["i"]) == 0:
				arrivi.append(float(e["t"]))
		var giri := []
		for k in range(1, arrivi.size()):
			if not _disturbato(a.idn, float(arrivi[k - 1]), float(arrivi[k])):
				giri.append(float(arrivi[k]) - float(arrivi[k - 1]))
		var scritto := float(periodo_scritto[a.codice])
		if giri.is_empty():
			print("  %s: nessun giro intero senza disturbi (scritto %.0f s)" % [a.codice, scritto])
			continue
		var peggio := 0.0
		var somma := 0.0
		for g in giri:
			somma += g
			peggio = maxf(peggio, absf(g - scritto) / scritto)
		print("  %s: giro scritto %.0f s (%.1f minuti di gioco), veri %s: scarto massimo %.1f%%" % [a.codice, scritto,
			scritto / Regole.SECONDI_PER_MINUTO, ", ".join(giri.map(func(g: float) -> String: return "%.0f" % g)), peggio * 100.0])
		ok(peggio <= TOLLERANZA_GIRO, "%s: la durata del giro sulla lavagna è giusta entro il %.0f%% (%.1f%%)" % [a.codice, TOLLERANZA_GIRO * 100, peggio * 100.0])


func _controlla_rumorosi() -> void:
	print("\n--- 4. gli oggetti rumorosi e le persone della simulazione (muri esclusi)")
	for r: Dictionary in rumorosi:
		var m := float(r["min"])
		ok(m > RUMOROSI_METRI, "%s: nessuno passa a meno di %.1f m (il più vicino: %s m, %s alle %s)" % [r["id"], RUMOROSI_METRI,
			"%.2f" % m if m < INF else "oltre 3", r["chi"], r["ora"]])
