extends SceneTree
## La guardia in mensa durante i pasti (SimVariante, punto 10), in una giornata della partita senza grafica.
## Uso: godot --headless -s res://test/sim/prova_presidio_mensa.gd [-- --seme 3 --semi 3,5 --solo-misura --dettagli]
##
## Fa girare la giornata del gioco (Sim.avvia senza «fedele», un minuto ogni Regole.SECONDI_PER_MINUTO secondi) dalle
## 06:50 alle 19:45 e ogni secondo di simulazione guarda la mensa. Per ogni pasto il periodo che conta va dal primo
## detenuto che entra in sala per mangiare (turno A) all'ultimo che esce (turno B): chi passa di lì nel tempo libero
## o a lavorare (il carrello dei vassoi, dopo) non conta; in quel periodo misura:
##   in sala   la quota dei campioni con almeno un agente dentro la sala (la stanza «mensa» delle routine);
##   cono      la quota dei campioni in cui gli agenti vedono almeno QUOTA_PUNTI dei punti della sala (i 24 posti ai
##             tavoli e i punti della fila dentro la sala), con la regola dello sguardo del gioco (sguardo.gd, vede: entro
##             Regole.VISTA_AGENTE_METRI, nel cono di Regole.VISTA_AGENTE_GRADI oppure entro 1 m, e con la linea libera
##             nella griglia della vista); in media quanti di quei punti vede;
##   anticipo  quanti minuti prima del primo detenuto c'era già un agente in sala.
## E controlla che l'agente fermo in sala non stia sulla strada di nessuno: lontano almeno DISTANZA_FILA dai punti
## della fila, DISTANZA_POSTI dai posti, DISTANZA_ARREDI dal carrello dei vassoi e dal banco, DISTANZA_CANCELLO dal
## cancello d'ingresso. Esce con 1 se in sala < QUOTA_IN_SALA, cono < QUOTA_CONO, anticipo < ANTICIPO_MINIMO o se
## l'agente intralcia (con --solo-misura stampa e basta).

const QUOTA_IN_SALA := 0.98
## Fermo in uno dei due punti vede sempre almeno QUOTA_PUNTI della sala; da un punto all'altro (5 m, un minuto e mezzo
## di gioco, tre o quattro volte a pasto) guarda dove cammina: misurato 89,6–91,6% (semi 3, 5, 7).
const QUOTA_CONO := 0.85
const QUOTA_PUNTI := 0.75
const ANTICIPO_MINIMO := 2.0     # minuti di gioco
const DISTANZA_FILA := 0.9
const DISTANZA_POSTI := 0.9
const DISTANZA_ARREDI := 0.6
const DISTANZA_CANCELLO := 1.5
const SALA := [0.0, 12.0, 10.6, 22.0]
const CARRELLO := [9.2, 19.9, 10.0, 21.2]
const BANCO := [3.0, 21.7, 8.0, 22.3]
const CANCELLO := [10.6, 15.0, 10.6, 16.8]
const PASTI := {"colazione": ["07:00", "08:45"], "pranzo": ["11:40", "13:45"], "cena": ["17:40", "19:45"]}

var errori: Array[String] = []
var S: Node
var M: SimMotore
var punti: Array[Vector2] = []
var fila: Array[Vector2] = []
var posti: Array[Vector2] = []


func ok(cond: bool, msg: String) -> void:
	print(("  ok  " if cond else "  NO  ") + msg)
	if not cond:
		errori.append(msg)


func _initialize() -> void:
	await process_frame
	S = root.get_node("Sim")
	var arg := OS.get_cmdline_user_args()
	var semi: Array = [3]
	for i in arg.size():
		if arg[i] == "--seme" and i + 1 < arg.size():
			semi = [int(arg[i + 1])]
		if arg[i] == "--semi" and i + 1 < arg.size():
			semi = Array(arg[i + 1].split(",")).map(func(s: String) -> int: return int(s))
	var solo_misura := arg.has("--solo-misura")
	for seme in semi:
		giornata(int(seme), arg.has("--dettagli"))
	if solo_misura:
		print("\n(solo misura)")
		quit(0)
		return
	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	quit(0 if errori.is_empty() else 1)


func dentro(x: float, y: float, r: Array) -> bool:
	return x >= r[0] and x <= r[2] and y >= r[1] and y <= r[3]


func dist_rett(q: Vector2, r: Array) -> float:
	var dx := maxf(maxf(r[0] - q.x, 0.0), q.x - r[2])
	var dy := maxf(maxf(r[1] - q.y, 0.0), q.y - r[3])
	return sqrt(dx * dx + dy * dy)


## La regola dello sguardo del gioco per un agente (sguardo.gd, vede), senza telecamere.
func vede(a: SimPersona, q: Vector2) -> bool:
	var d := SimMat.ipot(q.x - a.x, q.y - a.y)
	if d > Regole.VISTA_AGENTE_METRI:
		return false
	if d > 1.0:
		var diff := absf(wrapf(rad_to_deg(atan2(q.y - a.y, q.x - a.x)) - rad_to_deg(a.dir), -180.0, 180.0))
		if diff > Regole.VISTA_AGENTE_GRADI * 0.5:
			return false
	return S.linea_libera(a.piano, a.x, a.y, q.x, q.y)


func giornata(seme: int, dettagli: bool) -> void:
	S.usa_thread = false
	S.avvia(seme, {"ora": "06:50"})
	S.attiva = false
	S.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	M = S.motore
	punti.clear()
	fila.clear()
	posti.clear()
	for p in M.R["luoghi"]["mensa.posti"]["punti"]:
		posti.append(Vector2(p[0], p[1]))
	for p in M.R["luoghi"]["mensa.coda"]["punti"]:
		if dentro(p[0], p[1], SALA):
			fila.append(Vector2(p[0], p[1]))
	punti.append_array(posti)
	punti.append_array(fila)
	print("\n=== seme %d: %d punti della sala (%d posti, %d della fila)" % [seme, punti.size(), posti.size(), fila.size()])
	for nome in ["colazione", "pranzo", "cena"]:
		pasto(nome, PASTI[nome][0], PASTI[nome][1], dettagli)


func pasto(nome: String, da: String, a: String, dettagli: bool) -> void:
	while fmod(M.minuto(), 1440.0) < M.hhmm(da):
		M.passo(0.1)
	var fine := M.hhmm(a)
	var primo_agente := -1.0
	var primo_det := -1.0
	var ultimo_det := -1.0
	# campioni (uno al secondo di simulazione): [minuto, agente in sala, quota dei punti visti]
	var campioni: Array = []
	var intralci: Array[String] = []
	var soste := {}
	var k := 0
	while fmod(M.minuto(), 1440.0) < fine:
		M.passo(0.1)
		k += 1
		if k % 10 != 0:
			continue
		var m := fmod(M.minuto(), 1440.0)
		var det := false
		var in_sala: Array[SimPersona] = []
		var chi: Array[String] = []
		for p in M.agenti:
			if p.via or not p.visibile or p.transito != null or p.piano != "pt" or M.stanza(p.piano, p.x, p.y).get("id", "") != "mensa":
				continue
			if p.tipo == "detenuto":
				det = det or M.categoria(p) == "pasto"
				if dettagli:
					chi.append("%s %s «%s»" % [p.codice, M.categoria(p), p.desc])
			elif p.tipo == "agente":
				in_sala.append(p)
		if dettagli and k % 600 == 0:
			print("     %s in sala: %s" % [hm(m), ", ".join(chi)])
		if det:
			if primo_det < 0.0:
				primo_det = m
			ultimo_det = m
		if not in_sala.is_empty() and primo_agente < 0.0:
			primo_agente = m
		var visti := 0
		for q in punti:
			for g in in_sala:
				if vede(g, q):
					visti += 1
					break
		campioni.append([m, not in_sala.is_empty(), float(visti) / punti.size()])
		for g in in_sala:
			if SimMat.ipot(g.x - g.px_prima, g.y - g.py_prima) > 0.005:
				continue
			var q := Vector2(g.x, g.y)
			var chiave := "%s (%.1f, %.1f)" % [g.codice, g.x, g.y]
			soste[chiave] = soste.get(chiave, 0) + 1
			var df := 1e9
			for f in fila:
				df = minf(df, q.distance_to(f))
			var dp := 1e9
			for f in posti:
				dp = minf(dp, q.distance_to(f))
			var dc := dist_rett(q, CARRELLO)
			var db := dist_rett(q, BANCO)
			var dg := dist_rett(q, CANCELLO)
			if df < DISTANZA_FILA or dp < DISTANZA_POSTI or dc < DISTANZA_ARREDI or db < DISTANZA_ARREDI or dg < DISTANZA_CANCELLO:
				var s := "%s fermo a (%.2f, %.2f): fila %.2f, posti %.2f, carrello %.2f, banco %.2f, cancello %.2f m" % [
					g.codice, g.x, g.y, df, dp, dc, db, dg]
				if not (s in intralci):
					intralci.append(s)
	var n := 0
	var con_agente := 0
	var con_cono := 0
	var somma := 0.0
	for c in campioni:
		if c[0] < primo_det or c[0] > ultimo_det:
			continue
		n += 1
		if c[1]:
			con_agente += 1
		if c[2] >= QUOTA_PUNTI:
			con_cono += 1
		somma += c[2]
	var q_sala := float(con_agente) / maxi(n, 1)
	var q_cono := float(con_cono) / maxi(n, 1)
	var anticipo := primo_det - primo_agente if primo_agente >= 0.0 else -999.0
	print("%s: detenuti in sala dalle %s alle %s (%d minuti); primo agente in sala alle %s (anticipo %.1f minuti)" % [nome,
		hm(primo_det), hm(ultimo_det), int(ultimo_det - primo_det), hm(primo_agente) if primo_agente >= 0.0 else "--:--", anticipo])
	print("   in sala %.1f%% dei minuti, sala nel cono (almeno %d%% dei punti visti) %.1f%%, punti visti in media %.1f%%" % [
		q_sala * 100.0, int(QUOTA_PUNTI * 100), q_cono * 100.0, somma / maxi(n, 1) * 100.0])
	var elenco := soste.keys()
	elenco.sort_custom(func(x, y) -> bool: return soste[x] > soste[y])
	print("   dove sta fermo (secondi di simulazione): ", ", ".join(elenco.slice(0, 6).map(func(x) -> String: return "%s %d" % [x, soste[x]])))
	if dettagli:
		for c in campioni:
			if int(c[0] * 3.0) % 3 == 0:
				print("     %s agente %s, punti visti %.0f%%" % [hm(c[0]), c[1], c[2] * 100.0])
	ok(q_sala >= QUOTA_IN_SALA, "%s: un agente in sala per almeno il %d%% del pasto (%.1f%%)" % [nome, int(QUOTA_IN_SALA * 100), q_sala * 100.0])
	ok(q_cono >= QUOTA_CONO, "%s: la sala nel cono per almeno il %d%% del pasto (%.1f%%)" % [nome, int(QUOTA_CONO * 100), q_cono * 100.0])
	ok(anticipo >= ANTICIPO_MINIMO, "%s: l'agente arriva almeno %.0f minuti prima del primo detenuto (%.1f)" % [nome, ANTICIPO_MINIMO, anticipo])
	ok(intralci.is_empty(), "%s: l'agente fermo non intralcia fila, posti, carrello, banco e cancello%s" % [nome,
		"" if intralci.is_empty() else ": " + "; ".join(intralci.slice(0, 4))])


func hm(m: float) -> String:
	var mm := int(m)
	return "%02d:%02d" % [mm / 60, mm % 60]
