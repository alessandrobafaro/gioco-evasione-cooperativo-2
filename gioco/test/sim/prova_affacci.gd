extends SceneTree
## Gli affacci delle ronde (SimVariante, punto 9; SimComportamenti.Ronda) nella giornata della partita, senza grafica.
## Uso: godot --headless -s res://test/sim/prova_affacci.gd [-- --seme 3 --solo-misura --dettagli]
##
## 1. La geometria di ogni affaccio: il punto davanti alla porta («fuori») libero nella griglia degli agenti, la soglia
##    nel vano (entro NEL_VANO dal vano, come porte.gd: una persona lì tiene la porta aperta).
## 2. La giornata (Sim.avvia senza «fedele», un minuto ogni Regole.SECONDI_PER_MINUTO secondi) dalle 06:50 alle 21:00.
##    Un'«occhiata» è un agente sulla soglia (a meno di 10 cm), con b.affaccio, fermo, con la ronda in cima alla pila;
##    ogni passo se ne prende un campione (posizione, direzione, posa). Per ogni stanza controlla:
##    - che ci sia stata almeno un'occhiata, e che durante ognuna la posa sia «guarda» (Sim.posa_di) e la direzione
##      resti entro ±(osc + 1)° da quella della stanza;
##    - che finita l'occhiata l'agente si allontani dal vano oltre RAGGIO_PERSONE entro PORTA_SECONDI (la porta, che si
##      apre per chi le cammina vicino e resta aperta per chi è nel vano, si richiude: porte.gd);
##    - gli angoli ciechi: le celle libere della stanza (griglia degli agenti, con le otto vicine libere: ci sta in
##      piedi una persona) che nessun campione ha visto con la regola dello sguardo del gioco (sguardo.gd, vede: entro
##      Regole.VISTA_AGENTE_METRI, nel cono di Regole.VISTA_AGENTE_GRADI o entro 1 m, linea libera nella griglia della
##      vista, con le altre porte piene chiuse come le tiene sguardo.gd): almeno CELLE_CIECHE;
##    - il punto della stanza davanti alla porta (a 1,5 m dalla soglia, o a metà stanza se è più corta) visto;
##    - quanto passa fra due occhiate nella stessa stanza finché l'agente resta sulla stessa ronda (le pause, le conte,
##      l'aria e la portineria la interrompono: lì non conta): al massimo MINUTI_MASSIMI minuti di gioco, tranne le
##      stanze di RONDE_LUNGHE (MINUTI_MASSIMI_LUNGA).
## 3. Le interruzioni durante un'occhiata di A8: un rumore, Sim.trattieni (le chiacchiere), un ordine della regia di
##    priorità 7 (come il richiamo dello sguardo o il rimprovero), un cambio d'orario (come all'inizio di una conta):
##    dopo l'agente non è incastrato (si allontana dalla porta e la ronda va avanti, o c'è la routine nuova).
## Esce con 1 se qualcosa non va (con --solo-misura stampa e basta).

const NEL_VANO := 0.55            # porte.gd
const RAGGIO_PERSONE := 1.5       # porte.gd
const PORTA_SECONDI := 4.0        # secondi di simulazione
const CELLE_CIECHE := 2
## Ogni stanza a ogni giro: l'intervallo è il giro della ronda. Senza affacci i giri durano (seme 3, dalle 06:50) 24,5
## (A10), 29,7 (A9), 27,7–30,5 (A8) e 71–80 minuti (A11); con gli affacci 28,5, 30,5, 32,8 e 86,5. La mezz'ora la
## rispettano solo A10 e, quasi, A9: per A8 servirebbe togliere soste in sala comune (vedi ARCHITETTURA.md).
const MINUTI_MASSIMI := 34.0
## Un intervallo in cui l'agente ha passato più di tanti secondi di simulazione con qualcos'altro sopra la ronda (una
## visita da accompagnare, un rumore, un ordine della regia) non conta: la ronda era sospesa.
const SERVIZIO_SECONDI := 20.0
## La ronda delle Ali C e D (A11) fa un giro di 71 minuti su due piani: le sue stanze le vede una volta a giro.
const RONDE_LUNGHE := ["ala_cd"]
const MINUTI_MASSIMI_LUNGA := 90.0
const PORTE_TRASPARENTI := ["p1:72"]   # sguardo.gd

var errori: Array[String] = []
var S: Node
var M: SimMotore
var affacci: Dictionary = {}      # porta → dati dell'affaccio (con «percorso»)
var campioni: Dictionary = {}     # porta → [[x, y, dir in gradi]]
var occhiate: Dictionary = {}     # porta → [{agente, t0, t1, minuto, chiave, posa_ok, dir_ok}]
var in_corso: Dictionary = {}     # idn agente → occhiata in corso
var cambi: Dictionary = {}        # idn agente → [t dei cambi di routine]
var chiave_prima: Dictionary = {}
var fuori_ronda: Dictionary = {}  # idn agente → [t dei passi con qualcos'altro sopra la routine (servizi, ordini, rumori)]
var chiusure: Array = []          # [agente, porta, t di fine occhiata] da controllare
var dettagli_intervalli := false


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
	S.usa_thread = false
	S.avvia(seme, {"ora": "06:50"})
	S.attiva = false
	S.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	M = S.motore
	print("=== seme %d" % seme)
	dettagli_intervalli = arg.has("--dettagli")
	geometria()
	giornata(arg.has("--dettagli"))
	angoli_ciechi()
	intervalli()
	interruzioni(seme)
	if arg.has("--solo-misura"):
		print("\n(solo misura)")
		quit(0)
		return
	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	quit(0 if errori.is_empty() else 1)


# ------------------------------------------------------------------------------------------------ 1. geometria

func apertura(porta: String) -> Dictionary:
	var p := porta.split(":")
	return M.piante["piani"][p[0]]["aperture"][int(p[1])]


## La distanza dal vano come la misura porte.gd: dal segmento lungo l'asse della porta, largo la porta meno 60 cm.
func dal_vano(porta: String, q: Vector2) -> float:
	var o := apertura(porta)
	var m := (float(o["a"]) + float(o["b"])) / 2.0
	var mezzo := maxf((float(o["b"]) - float(o["a"])) * 0.5 - 0.3, 0.0)
	var c := Vector2(m, o["c"]) if o["ax"] == "h" else Vector2(o["c"], m)
	var u := Vector2(1, 0) if o["ax"] == "h" else Vector2(0, 1)
	var t := clampf((q - c).dot(u), -mezzo, mezzo)
	return q.distance_to(c + u * t)


func geometria() -> void:
	print("\n--- 1. geometria")
	for perc in M.R["percorsi"]:
		for f: Dictionary in M.R["percorsi"][perc].get("affacci", []):
			var g := f.duplicate()
			g["percorso"] = perc
			affacci[f["porta"]] = g
			campioni[f["porta"]] = []
			occhiate[f["porta"]] = []
			var gid := M.G.gid(f["piano"], "agente")
			var fx: float = f["fuori"][0]
			var fy: float = f["fuori"][1]
			var cella := int(floor(fy / SimGriglie.CELLA)) * SimGriglie.GW + int(floor(fx / SimGriglie.CELLA))
			var sog := Vector2(f["soglia"][0], f["soglia"][1])
			print("  %s %s (%s, dopo la tappa %d): fuori (%.2f, %.2f), soglia (%.2f, %.2f), direzione %.0f° ± %.0f°, %.0f s" % [
				f["porta"], f["stanza"], perc, f["dopo"], fx, fy, sog.x, sog.y, f["dir"], f["osc"], f["durata"]])
			ok(M.G.griglie[gid][cella] == 0, "%s: il punto davanti alla porta è libero nella griglia degli agenti" % f["porta"])
			ok(dal_vano(f["porta"], sog) <= NEL_VANO, "%s: la soglia è nel vano (%.2f m, al massimo %.2f)" % [f["porta"], dal_vano(f["porta"], sog), NEL_VANO])
	ok(affacci.size() >= 5, "almeno cinque stanze controllate (%d)" % affacci.size())


# ------------------------------------------------------------------------------------------------ 2. giornata

func sulla_soglia(a: SimPersona) -> String:
	var b := a.base()
	if b == null or b.affaccio == "" or a.top() != b or a.transito != null or not affacci.has(b.affaccio):
		return ""
	var f: Dictionary = affacci[b.affaccio]
	if a.piano != f["piano"] or SimMat.ipot(a.x - f["soglia"][0], a.y - f["soglia"][1]) > 0.1:
		return ""
	if SimMat.ipot(a.x - a.px_prima, a.y - a.py_prima) > 0.005:
		return ""
	return b.affaccio


func giornata(dettagli: bool) -> void:
	print("\n--- 2. giornata")
	var fine := M.hhmm("21:00")
	while fmod(M.minuto(), 1440.0) < fine:
		M.passo(0.1)
		for a in M.agenti:
			if a.tipo != "agente" or a.via:
				continue
			var b := a.base()
			var ch := b.chiave if b else ""
			if b and a.top() != b:
				if not fuori_ronda.has(a.idn):
					fuori_ronda[a.idn] = []
				fuori_ronda[a.idn].append(M.t)
			if chiave_prima.get(a.idn, "") != ch:
				chiave_prima[a.idn] = ch
				if not cambi.has(a.idn):
					cambi[a.idn] = []
				cambi[a.idn].append(M.t)
			var porta := sulla_soglia(a)
			var oc: Dictionary = in_corso.get(a.idn, {})
			if porta != "":
				var f: Dictionary = affacci[porta]
				var dg := rad_to_deg(a.dir)
				if oc.is_empty() or oc["porta"] != porta:
					oc = {"agente": a.codice, "idn": a.idn, "porta": porta, "t0": M.t, "t1": M.t, "minuto": fmod(M.minuto(), 1440.0),
						"chiave": ch, "posa_ok": true, "dir_ok": true, "dmin": 999.0, "dmax": -999.0}
					in_corso[a.idn] = oc
				oc["t1"] = M.t
				var diff := wrapf(dg - float(f["dir"]), -180.0, 180.0)
				oc["dmin"] = minf(oc["dmin"], diff)
				oc["dmax"] = maxf(oc["dmax"], diff)
				if S.posa_di(a, 0) != "guarda":
					oc["posa_ok"] = false
				if absf(diff) > float(f["osc"]) + 1.0:
					oc["dir_ok"] = false
				campioni[porta].append([a.x, a.y, dg])
			elif not oc.is_empty():
				occhiate[oc["porta"]].append(oc)
				chiusure.append([a, oc["porta"], M.t, -1.0])
				in_corso.erase(a.idn)
		# chi ha finito un'occhiata: quando si allontana dal vano oltre RAGGIO_PERSONE
		for c in chiusure:
			if c[3] < 0.0:
				var a: SimPersona = c[0]
				if a.piano != affacci[c[1]]["piano"] or dal_vano(c[1], Vector2(a.x, a.y)) > RAGGIO_PERSONE:
					c[3] = M.t
	for porta in affacci:
		var l: Array = occhiate[porta]
		var f: Dictionary = affacci[porta]
		var durate := l.map(func(o: Dictionary) -> float: return o["t1"] - o["t0"])
		print("  %s %s: %d occhiate (%s), alle %s" % [porta, f["stanza"], l.size(), ", ".join(l.map(func(o: Dictionary) -> String: return o["agente"])).substr(0, 40),
			", ".join(l.map(func(o: Dictionary) -> String: return hm(o["minuto"])))])
		if dettagli:
			for o in l:
				print("      %s %s %.1f s, direzione da %+.1f° a %+.1f°, posa %s" % [hm(o["minuto"]), o["agente"], o["t1"] - o["t0"], o["dmin"], o["dmax"], "guarda" if o["posa_ok"] else "SBAGLIATA"])
		ok(not l.is_empty(), "%s: almeno un'occhiata nella giornata" % porta)
		var posa := l.all(func(o: Dictionary) -> bool: return o["posa_ok"])
		var dir := l.all(func(o: Dictionary) -> bool: return o["dir_ok"])
		var lunghe := durate.all(func(d: float) -> bool: return d >= float(f["durata"]) - 0.5)
		ok(posa, "%s: durante le occhiate la posa è «guarda»" % porta)
		ok(dir, "%s: la direzione resta entro ±%.0f° da quella della stanza" % [porta, float(f["osc"]) + 1.0])
		ok(lunghe, "%s: ogni occhiata dura almeno %.1f s (le più corte: %s)" % [porta, float(f["durata"]) - 0.5,
			", ".join(durate.filter(func(d: float) -> bool: return d < float(f["durata"]) - 0.5).map(func(d: float) -> String: return "%.1f" % d))])
	var lente: Array[String] = []
	for c in chiusure:
		var dt: float = c[3] - c[2] if c[3] >= 0.0 else INF
		if dt > PORTA_SECONDI:
			lente.append("%s da %s: %.1f s" % [c[0].codice, c[1], dt])
	ok(lente.is_empty(), "dopo ogni occhiata l'agente esce dal raggio della porta entro %.0f s (la porta si richiude)%s" % [
		PORTA_SECONDI, "" if lente.is_empty() else ": " + ", ".join(lente.slice(0, 5))])


# ------------------------------------------------------------------------------------------------ angoli ciechi

func vede(x: float, y: float, dir: float, piano: String, q: Vector2) -> bool:
	var d := SimMat.ipot(q.x - x, q.y - y)
	if d > Regole.VISTA_AGENTE_METRI:
		return false
	if d > 1.0:
		var diff := absf(wrapf(rad_to_deg(atan2(q.y - y, q.x - x)) - dir, -180.0, 180.0))
		if diff > Regole.VISTA_AGENTE_GRADI * 0.5:
			return false
	return S.linea_libera(piano, x, y, q.x, q.y)


## Le porte piene del piano, chiuse (o riaperte) nella griglia della vista, come le tiene sguardo.gd; tranne `tranne`.
func porte_vista(piano: String, tranne: String, chiuse: bool) -> void:
	var ap: Array = M.piante["piani"][piano]["aperture"]
	for k in ap.size():
		var id := "%s:%d" % [piano, k]
		if id == tranne or id in PORTE_TRASPARENTI or not (String(ap[k]["k"]) in ["d", "r"]):
			continue
		S.chiudi_porta(id, chiuse, ["vista"])


func angoli_ciechi() -> void:
	print("\n--- angoli ciechi")
	for porta in affacci:
		var f: Dictionary = affacci[porta]
		var piano: String = f["piano"]
		var r: Array = []
		for s in M.R["stanze"][piano]:
			if s["id"] == f["stanza"]:
				r = s["r"]
		var gid := M.G.gid(piano, "agente")
		var g: PackedByteArray = M.G.griglie[gid]
		# i campioni, ridotti (stessa posizione e direzione al decimo di grado)
		var visti := {}
		for c in campioni[porta]:
			visti["%.2f %.2f %.1f" % [c[0], c[1], c[2]]] = c
		var punti: Array = visti.values()
		porte_vista(piano, porta, true)
		var celle := 0
		var cieche: Array[Vector2] = []
		var C := SimGriglie.CELLA
		for j in range(int(r[1] / C), int(ceil(r[3] / C))):
			for i in range(int(r[0] / C), int(ceil(r[2] / C))):
				if not in_piedi(g, i, j):
					continue
				var q := Vector2((i + 0.5) * C, (j + 0.5) * C)
				if q.x < r[0] or q.x > r[2] or q.y < r[1] or q.y > r[3]:
					continue
				celle += 1
				var visto := false
				for p in punti:
					if vede(p[0], p[1], p[2], piano, q):
						visto = true
						break
				if not visto:
					cieche.append(q)
		# il punto davanti alla porta
		var n := Vector2.from_angle(deg_to_rad(f["dir"]))
		var sog := Vector2(f["soglia"][0], f["soglia"][1])
		var prof: float = (float(r[3]) - float(r[1])) if absf(n.y) > 0.5 else (float(r[2]) - float(r[0]))
		var davanti := sog + n * minf(1.5, prof * 0.5)
		var visto_davanti := false
		for p in punti:
			if vede(p[0], p[1], p[2], piano, davanti):
				visto_davanti = true
				break
		porte_vista(piano, porta, false)
		print("  %s %s: %d celle dove si sta in piedi, %d cieche (%.0f%%) %s" % [porta, f["stanza"], celle, cieche.size(),
			100.0 * cieche.size() / maxi(celle, 1), descrivi(cieche)])
		ok(not punti.is_empty(), "%s: ci sono campioni dell'occhiata" % porta)
		ok(cieche.size() >= CELLE_CIECHE, "%s: almeno %d celle dove nascondersi non viste (%d)" % [porta, CELLE_CIECHE, cieche.size()])
		ok(visto_davanti, "%s: il punto davanti alla porta, (%.2f, %.2f), è visto" % [porta, davanti.x, davanti.y])


## Libera con le otto vicine libere: il centro sta ad almeno 50 cm dall'asse dei muri.
func in_piedi(g: PackedByteArray, i: int, j: int) -> bool:
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var a := i + di
			var b := j + dj
			if a < 0 or b < 0 or a >= SimGriglie.GW or b >= SimGriglie.GH or g[b * SimGriglie.GW + a] != 0:
				return false
	return true


## Le celle cieche raggruppate per vicinanza: «(x0–x1 × y0–y1, n celle)».
func descrivi(celle: Array[Vector2]) -> String:
	var gruppi: Array = []
	for q in celle:
		var messo := false
		for gr in gruppi:
			for p in gr:
				if p.distance_to(q) < 0.3:
					gr.append(q)
					messo = true
					break
			if messo:
				break
		if not messo:
			gruppi.append([q])
	var out: Array[String] = []
	for gr in gruppi:
		var x0 := 1e9
		var x1 := -1e9
		var y0 := 1e9
		var y1 := -1e9
		for p in gr:
			x0 = minf(x0, p.x)
			x1 = maxf(x1, p.x)
			y0 = minf(y0, p.y)
			y1 = maxf(y1, p.y)
		out.append("%.2f–%.2f × %.2f–%.2f (%d)" % [x0, x1, y0, y1, gr.size()])
	return "[" + "; ".join(out) + "]"


# ------------------------------------------------------------------------------------------------ intervalli

func intervalli() -> void:
	print("\n--- intervalli fra due occhiate nella stessa stanza (minuti di gioco, sulla stessa ronda)")
	for porta in affacci:
		var f: Dictionary = affacci[porta]
		var l: Array = occhiate[porta]
		var gap: Array[float] = []
		var interrotti := 0
		var serviti := 0
		for k in range(1, l.size()):
			var o0: Dictionary = l[k - 1]
			var o1: Dictionary = l[k]
			var spezzato: bool = o0["idn"] != o1["idn"]
			for t in cambi.get(o1["idn"], []):
				if t > o0["t0"] and t < o1["t0"]:
					spezzato = true
			if spezzato:
				interrotti += 1
				continue
			# più di SERVIZIO_SECONDI con qualcos'altro sopra la ronda (una visita da accompagnare, un rumore, un ordine)
			var altro := 0.0
			for t in fuori_ronda.get(o1["idn"], []):
				if t > o0["t0"] and t < o1["t0"]:
					altro += 0.1
			if altro > SERVIZIO_SECONDI:
				serviti += 1
				print("      (%s %s → %s: %.0f s di servizio sopra la ronda)" % [o1["agente"], hm(o0["minuto"]), hm(o1["minuto"]), altro])
				continue
			if dettagli_intervalli and altro > 0.0:
				print("      (%s %s → %s: %.1f s con qualcos'altro sopra la ronda)" % [o1["agente"], hm(o0["minuto"]), hm(o1["minuto"]), altro])
			gap.append((o1["t0"] - o0["t0"]) / M.spm)
		var massimo := 0.0
		var somma := 0.0
		for x in gap:
			massimo = maxf(massimo, x)
			somma += x
		var limite := MINUTI_MASSIMI_LUNGA if f["percorso"] in RONDE_LUNGHE else MINUTI_MASSIMI
		print("  %s %s (%s): %d intervalli, in media %.1f, al massimo %.1f; %d spezzati da pause, conte, aria o portineria, %d da servizi" % [
			porta, f["stanza"], f["percorso"], gap.size(), somma / maxi(gap.size(), 1), massimo, interrotti, serviti])
		ok(gap.is_empty() or massimo <= limite, "%s: fra due occhiate al massimo %.0f minuti (%.1f)" % [porta, limite, massimo])


# ------------------------------------------------------------------------------------------------ 3. interruzioni

## Fa andare la simulazione finché A8 non è sulla soglia di una stanza da almeno un secondo; restituisce la porta.
func fino_all_occhiata(a: SimPersona, secondi_max: float) -> String:
	var fermo := 0.0
	var t0 := M.t
	while M.t - t0 < secondi_max:
		M.passo(0.1)
		if sulla_soglia(a) != "":
			fermo += 0.1
			if fermo >= 1.0:
				return a.base().affaccio
		else:
			fermo = 0.0
	return ""


## Dopo un'interruzione: entro `secondi` l'agente è lontano dalla porta (oltre RAGGIO_PERSONE) e la sua ronda è andata
## avanti (la tappa è cambiata) o ha un'altra routine; e non ha più l'affaccio in corso.
func ripreso(a: SimPersona, porta: String, tappa: int, chiave: String, secondi: float) -> bool:
	var t0 := M.t
	var lontano := false
	while M.t - t0 < secondi:
		M.passo(0.1)
		var b := a.base()
		if dal_vano(porta, Vector2(a.x, a.y)) > RAGGIO_PERSONE or a.piano != affacci[porta]["piano"]:
			lontano = true
		if lontano and b and a.top() == b and (b.chiave != chiave or (b.tappa != tappa and b.affaccio == "")):
			return true
	return false


func interruzioni(seme: int) -> void:
	print("\n--- 3. interruzioni durante un'occhiata (A8)")
	S.avvia(seme, {"ora": "08:40"})
	S.attiva = false
	S.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	M = S.motore
	var a := M.persona_codice("A8")
	var casi := ["rumore", "trattieni", "ordine", "orario"]
	for caso in casi:
		var porta := fino_all_occhiata(a, 200.0)
		if not ok(porta != "", "%s: A8 arriva su una soglia" % caso):
			continue
		var b := a.base()
		var tappa := b.tappa
		var chiave := b.chiave
		var f: Dictionary = affacci[porta]
		match caso:
			"rumore":
				# una lattina nel corridoio, 5 m davanti alla porta
				var q := Vector2(f["fuori"][0], f["fuori"][1]) - Vector2.from_angle(deg_to_rad(f["dir"])) * 4.0
				var ev: Dictionary = S.rumore(f["piano"], q.x, q.y, "lattina")
				ok(a.idn in ev.get("sentito", []), "rumore: A8 sente la lattina vicino a %s" % porta)
			"trattieni":
				var ok_t: bool = S.trattieni("A8", Vector2(f["fuori"][0], f["fuori"][1]), 3.0)
				ok(ok_t, "trattieni: A8 sulla soglia di %s si può trattenere (impegno «%s»)" % [porta, S.impegno("A8")])
				var x0 := a.x
				var y0 := a.y
				for k in 25:
					M.passo(0.1)
				ok(SimMat.ipot(a.x - x0, a.y - y0) < 0.05, "trattieni: resta fermo sulla soglia mentre gli si parla")
			"ordine":
				var q := Vector2(f["fuori"][0], f["fuori"][1]) - Vector2.from_angle(deg_to_rad(f["dir"])) * 0.8
				S.ordina(a.idn, [{"vai": [f["piano"], q.x, q.y], "velocita": "corsa"}, {"aspetta": 3.0}], 7, "richiamo")
			"orario":
				S.imposta_orario(a.idn, [{"da": "00:00", "a": "23:59", "compito": {"tipo": "posto", "punto": ["pt", 30.0, 6.0, 90], "fai": "prova", "reagisce": true}}])
		var bene := ripreso(a, porta, tappa, chiave, 120.0)
		ok(bene, "%s durante l'occhiata in %s: poi A8 si allontana dalla porta e riprende (ronda alla tappa %d, routine «%s»)" % [
			caso, porta, a.base().tappa if a.base() else -1, a.base().chiave if a.base() else "?"])
		if caso == "orario":
			S.ripristina_orario(a.idn)


func hm(m: float) -> String:
	var mm := int(m)
	return "%02d:%02d" % [mm / 60, mm % 60]
