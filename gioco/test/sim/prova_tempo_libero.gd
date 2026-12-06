extends SceneTree
## Che cosa fanno i detenuti della simulazione durante la giornata del gioco, fascia per fascia (senza grafica).
## Uso: godot --headless -s res://test/sim/prova_tempo_libero.gd [-- --seme 3 --semi 3,5,7 --dettagli --solo-misura]
##
## Fa girare la giornata della partita (Sim.avvia senza «fedele», un minuto ogni Regole.SECONDI_PER_MINUTO secondi, come
## nel gioco) dalle 06:50 alle 21:30 e ogni secondo di simulazione guarda ogni detenuto (i quattro giocatori non ci
## sono): che cosa fa per la simulazione (categoria del motore: lavoro, pasto, aria, cella, libero) e che cosa si vede
## (la posa che arriva ai corpi, con quella degli oggetti in mano: Sim.posa_di e l'allestimento). Stampa, per fascia,
## quanti detenuti in media sono:
##   cammina   si sposta (andatura > 0)
##   seduto    in una posa seduta (seduto, mangia_seduto, scrivi_seduto)
##   branda    sdraiato (in branda o sulla panca piana)
##   attivo    in piedi ma facendo qualcosa che si vede (lavora_in_piedi, spingi, interagisci, guarda, parla, …) o con
##             un oggetto in mano che lo spiega (il caffè, il mocio fermo…)
##   fila      fermo in una fila (mensa, spaccio, docce, telefoni) o in attesa di un posto
##   conta     fermo in cella per la conta
##   FERMO     in piedi, in posa «fermo», senza oggetti e senza un motivo fra quelli sopra: «impalato»
##   VUOTO     in una posa seduta dove non c'è niente su cui sedersi (nessun arredo «sedia» di dati/arredi.json, nessuna
##             panca del cortile): nel gioco sta a mezz'aria su un sedile che non c'è
## e, per i FERMI e i VUOTI, dove stanno (cella, corridoio, sala comune, mensa, cortile, altro) e le descrizioni più
## frequenti.
## Poi controlla (esce con 1 se qualcosa non va):
##   - nelle fasce di lavoro ogni lavorante passa almeno QUOTA_LAVORO del suo turno alla mansione;
##   - a ogni pasto ogni detenuto che non lavora in cucina passa dalla mensa (mangia seduto);
##   - di notte e alle conte tutti in cella; all'ora d'aria quasi tutti in cortile;
##   - nel tempo libero i FERMI restano sotto QUOTA_FERMI e nessuno resta FERMO più di FERMO_MAX secondi di fila;
##   - in sala comune, nel tempo libero, ci sono in media almeno SALA_MINIMA detenuti; e qualcuno va ai distributori.
## Con --solo-misura stampa e basta (esce con 0).

const QUOTA_LAVORO := 0.6        # nelle fasce dei suoi turni, al lavoro (categoria «lavoro») almeno per questa quota
const QUOTA_FERMI := 0.12        # nel tempo libero, i FERMI (in media) al massimo questa quota dei detenuti liberi
const FERMO_MAX := 90.0          # secondi di simulazione di fila FERMO nel tempo libero (fuori da file e conte)
const SALA_MINIMA := 4.0         # detenuti in media in sala comune (piano terra) nelle fasce di tempo libero
## Minuti di gioco dall'inizio di una conta (o della notte) entro cui tutti sono in cella: chi lavora finisce il passo
## che sta facendo (fino a 60 s di simulazione, 20 minuti) e poi cammina fino alla cella.
const MINUTI_PER_RIENTRARE := 22.0
const STATI: Array[String] = ["cammina", "seduto", "branda", "attivo", "fila", "conta", "FERMO", "VUOTO"]
const CATEGORIE: Array[String] = ["libero", "lavoro", "pasto", "aria", "cella", "visita", "altro"]
const LUOGHI: Array[String] = ["cella", "corridoio", "sala", "mensa", "cortile", "altro"]
const POSE_ATTIVE: Array[String] = ["lavora_in_piedi", "spingi", "spingi_fermo", "interagisci", "raccogli", "guarda",
	"parla", "strofina", "porta_in_braccio_fermo", "in_guardia", "perquisito", "perquisisce"]

var errori: Array[String] = []
var S: Node
var sedili := {}        # piano → [[x, y, w, h] o [x, y, r]] degli arredi su cui ci si siede


func ok(cond: bool, msg: String) -> void:
	if not cond:
		errori.append(msg)


## Gli arredi su cui ci si siede: quelli con l'etichetta «sedia» di dati/arredi.json (tavoli con gli sgabelli, panche,
## sedie, divani: il loro ingombro) e le panche del cortile; più le panche piane (ci si sdraia) e i letti delle celle.
func prepara_sedili(R: Dictionary) -> void:
	sedili = {"s": [], "pt": [], "p1": [], "t": []}
	var l: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dati/arredi.json"))
	for a in l:
		if not (a is Dictionary) or not ("sedia" in a.get("etichette", [])):
			continue
		var g: Variant = a.get("ingombro")
		var piano := String(a.get("piano", "pt"))
		if g is Array and g.size() >= 4:
			sedili[piano].append([float(g[0]) - 0.1, float(g[1]) - 0.1, float(g[2]) + 0.2, float(g[3]) + 0.2])
		elif g is Array and g.size() == 3:
			sedili[piano].append([float(g[0]), float(g[1]), float(g[2]) + 0.15])
		else:
			sedili[piano].append([float(a["x"]), float(a["y"]), 0.35])
	for p in R["cortile"]["panche"]:
		sedili["pt"].append([float(p[0]) - 0.1, float(p[1]) - 0.2, float(p[2]) + 0.2, float(p[3]) + 0.4])


func su_un_sedile(piano: String, x: float, y: float) -> bool:
	for s: Array in sedili.get(piano, []):
		if s.size() == 3:
			if Vector2(x - s[0], y - s[1]).length() <= s[2]:
				return true
		elif x >= s[0] and x <= s[0] + s[2] and y >= s[1] and y <= s[1] + s[3]:
			return true
	return false


## Dove sta: cella, corridoio (corridoi, nodi, disimpegni, ballatoi), sala (le sale comuni), mensa, cortile, altro.
static func luogo(M: SimMotore, a: SimPersona) -> String:
	var s := M.stanza(a.piano, a.x, a.y)
	var id := String(s.get("id", ""))
	if id.length() > 1 and id.begins_with("C") and id.substr(1).is_valid_int():
		return "cella"
	if id == "sala_comune" or id == "sala_comune_p1":
		return "sala"
	if id == "ballatoi" or id.begins_with("corr") or id.begins_with("nodo") or id.begins_with("disimpegno") or id.begins_with("pian"):
		return "corridoio"
	if id == "mensa":
		return "mensa"
	if id == "cortile":
		return "cortile"
	return "altro"


## [stato, posa] di un detenuto adesso (vedi in testa). mosso: si è spostato in questo secondo.
func stato(M: SimMotore, a: SimPersona, andatura: int, cat: String) -> Array:
	var posa: String = S.posa_di(a, andatura)
	var ogg: Array = SimOggetti.di(M, a)
	if String(ogg[0]) != "":
		var d := SimOggetti.allestimento(String(ogg[0]))
		posa = String(d.get("posa_cammina" if andatura > 0 else "posa", posa))
	if andatura > 0 or a.transito != null:
		return ["cammina", posa]
	if posa in Personaggio.POSE_SEDUTE:
		return ["seduto" if su_un_sedile(a.piano, a.x, a.y) else "VUOTO", posa]
	if posa in Personaggio.POSE_SDRAIATE or posa == "a_terra":
		return ["branda", posa]
	if posa in POSE_ATTIVE or String(ogg[0]) != "":
		return ["attivo", posa]
	if cat == "cella" and (M.fascia.get("tipo") == "conta" or M.fascia.get("tipo") == "notte"):
		return ["conta", posa]
	var d := a.desc
	if d.begins_with("in fila") or d.begins_with("aspetta") or d.begins_with("in testa alla fila") or d.begins_with("arriva in testa"):
		return ["fila", posa]
	return ["FERMO", posa]


func _initialize() -> void:
	await process_frame
	S = root.get_node("Sim")
	var arg := OS.get_cmdline_user_args()
	var semi: Array[int] = [3]
	var dettagli := arg.has("--dettagli")
	var solo_misura := arg.has("--solo-misura")
	for i in arg.size():
		if arg[i] == "--seme" and i + 1 < arg.size():
			semi = [int(arg[i + 1])]
		elif arg[i] == "--semi" and i + 1 < arg.size():
			semi.clear()
			for s in arg[i + 1].split(","):
				semi.append(int(s))
	for seme in semi:
		giornata(seme, dettagli)
	if solo_misura:
		print("\n(solo misura)")
		quit(0)
		return
	if errori.is_empty():
		print("\ntutto a posto")
		quit(0)
	else:
		print("\nPROBLEMI (%d):" % errori.size())
		for e in errori.slice(0, 60):
			print(" - ", e)
		quit(1)


func giornata(seme: int, dettagli: bool) -> void:
	S.usa_thread = false
	S.avvia(seme)
	S.attiva = false
	S.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
	var M: SimMotore = S.motore
	var detenuti: Array[SimPersona] = []
	for a in M.agenti:
		if a.tipo == "detenuto":
			detenuti.append(a)
	print("\n=== seme %d: %d detenuti (i giocatori non ci sono), un minuto ogni %.0f s ===" % [seme, detenuti.size(), M.spm])
	var t0 := Time.get_ticks_msec()
	# per fascia: campioni, somme per stato / categoria / luogo dei FERMI, descrizioni dei FERMI
	var fasce := {}
	var ordine_fasce: Array[String] = []
	# per persona e fascia: secondi al lavoro e secondi nella fascia (per i lavoranti), FERMO di fila
	var lavoro := {}            # codice → fascia → [secondi lavoro, secondi in un turno]
	var mangiato := {}          # pasto → { codice: true }
	var fermo_da := {}          # codice → secondi FERMO di fila (tempo libero)
	var fermo_max := {}         # codice → [secondi, ora, desc, luogo]
	var fuori_cella_notte := {}
	var distributori := 0       # secondi-persona ai distributori (desc con «distributor»)
	var visti_distributori := {}
	var posizioni := {}         # codice → Vector3 (piano, x, y) un secondo fa
	var vuoti := {}             # «desc · luogo (x, y)» → secondi seduti a mezz'aria
	var attivita := {}          # attività del tempo libero → [secondi-persona, di cui camminando] (fasce giorno e sezione)
	var stanze_lavoro := _stanze_lavoro(M)
	prepara_sedili(M.R)
	_raggiungibili(M, seme)
	var fine := M.hhmm("21:30")
	var passi_al_secondo := 10
	var k := 0
	while M.minuto() < fine:
		M.passo(0.1)
		k += 1
		if k % passi_al_secondo != 0:
			continue
		var F: Dictionary = M.fascia
		var fid: String = F["id"]
		if not fasce.has(fid):
			fasce[fid] = {"n": 0, "stati": {}, "cat": {}, "luoghi": {}, "desc": {}, "sala": 0, "sala_p1": 0, "ballatoi": 0, "pose": {}}
			ordine_fasce.append(fid)
		var fa: Dictionary = fasce[fid]
		fa["n"] += 1
		for a in detenuti:
			var p := Vector3(M.ORDINE[a.piano], a.x, a.y)
			var mosso: bool = posizioni.has(a.codice) and (posizioni[a.codice] as Vector3).distance_to(p) > 0.05
			posizioni[a.codice] = p
			var andatura := 1 if mosso else 0
			var cat := M.categoria(a)
			if not (cat in CATEGORIE):
				cat = "altro"
			var st := stato(M, a, andatura, cat)
			var s: String = st[0]
			var dove := luogo(M, a)
			fa["stati"][s] = fa["stati"].get(s, 0) + 1
			fa["cat"][cat] = fa["cat"].get(cat, 0) + 1
			if cat == "libero" or cat == "pasto":
				fa["pose"][st[1]] = fa["pose"].get(st[1], 0) + 1
			if cat == "libero" and (F["tipo"] == "giorno" or F["tipo"] == "sezione"):
				var att := a.attivita if a.attivita != "" else "(fra un'attività e l'altra)"
				if not attivita.has(att):
					attivita[att] = [0, 0]
				attivita[att][0] += 1
				if s == "cammina":
					attivita[att][1] += 1
			if dove == "sala" and a.piano == "pt":
				fa["sala"] += 1
			elif dove == "sala":
				fa["sala_p1"] += 1
			elif a.piano == "p1" and String(M.stanza(a.piano, a.x, a.y).get("id", "")) == "ballatoi":
				fa["ballatoi"] += 1
			if s == "FERMO":
				fa["luoghi"][dove] = fa["luoghi"].get(dove, 0) + 1
				var dk := "%s · %s" % [a.desc, dove]
				fa["desc"][dk] = fa["desc"].get(dk, 0) + 1
			elif s == "VUOTO":
				var dk := "%s · %s (%.1f, %.1f)" % [a.desc, dove, a.x, a.y]
				vuoti[dk] = vuoti.get(dk, 0) + 1
			if a.desc.contains("distributor"):
				distributori += 1
				visti_distributori[a.codice] = true
			# il lavoro nei turni: al lavoro (categoria «lavoro») e in una delle stanze della sua mansione; il tempo di un
			# colloquio (categoria «visita»: lo chiamano gli agenti, a caso) non conta, né dentro né fuori dal turno
			if not a.mansione.is_empty() and _in_turno(M, a) and cat != "visita":
				if not lavoro.has(a.codice):
					lavoro[a.codice] = {}
				var lv: Dictionary = lavoro[a.codice]
				if not lv.has(fid):
					lv[fid] = [0, 0]
				lv[fid][1] += 1
				# al lavoro: nella routine della mansione e o in una stanza della mansione, o con gli attrezzi in mano, o in
				# cammino (va al lavoro, da un posto di lavoro all'altro: la strada dal cortile alla cucina è lavoro)
				var stanza_id := String(M.stanza(a.piano, a.x, a.y).get("id", ""))
				var con_attrezzi := String(SimOggetti.di(M, a)[0]) != ""
				if cat == "lavoro" and (mosso or a.transito != null or con_attrezzi or stanza_id in stanze_lavoro.get(_chiave_lavoro(a), {})):
					lv[fid][0] += 1
				elif dettagli and k % 100 == 0:
					print("   fuori dal lavoro: %s %s %s alle %s: %s, %s (%s)" % [a.codice, a.dati.get("lavoro"), fid, M.ora(), cat, stanza_id, a.desc])
			# i pasti
			if F["tipo"] == "pasto" and a.desc == "mangia":
				if not mangiato.has(F["pasto"]):
					mangiato[F["pasto"]] = {}
				mangiato[F["pasto"]][a.codice] = true
			# in cella di notte e alle conte (dopo i primi MINUTI_PER_RIENTRARE della fascia, per finire quello che si stava
			# facendo e arrivarci), tranne chi lavora (i cuochi preparano la colazione durante la sveglia, i lavapiatti
			# lavano durante la conta)
			if (F["tipo"] == "conta" or F["tipo"] == "notte") and _minuti_dentro(M, F) > MINUTI_PER_RIENTRARE and dove != "cella" and cat != "lavoro":
				fuori_cella_notte["%s (%s, %s)" % [a.codice, fid, a.desc]] = true
			# FERMO di fila nel tempo libero
			if s == "FERMO" and cat == "libero":
				fermo_da[a.codice] = fermo_da.get(a.codice, 0.0) + 1.0
				if fermo_da[a.codice] > float(fermo_max.get(a.codice, [0.0])[0]):
					fermo_max[a.codice] = [fermo_da[a.codice], M.ora(), a.desc, dove]
			else:
				fermo_da[a.codice] = 0.0
	print("giornata simulata in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	# ---- la tabella
	var testa := "%-11s %5s | " % ["fascia", "min"]
	for s in STATI:
		testa += "%7s " % s
	testa += "| libero lavoro pasto aria cella | FERMI: cella corr sala mensa cort altro | sala pt  p1 ball."
	print(testa)
	var liberi_tot := 0.0
	var fermi_liberi := 0.0
	var sala_tot := 0.0
	var n_libere := 0
	for fid in ordine_fasce:
		var fa: Dictionary = fasce[fid]
		var n: float = fa["n"]
		var riga := "%-11s %5.0f | " % [fid, n / M.spm]
		for s in STATI:
			riga += "%7.1f " % (fa["stati"].get(s, 0) / n)
		riga += "| %6.1f %6.1f %5.1f %4.1f %5.1f | " % [fa["cat"].get("libero", 0) / n, fa["cat"].get("lavoro", 0) / n, fa["cat"].get("pasto", 0) / n, fa["cat"].get("aria", 0) / n, fa["cat"].get("cella", 0) / n]
		riga += "       %5.1f %4.1f %4.1f %5.1f %4.1f %5.1f" % [fa["luoghi"].get("cella", 0) / n, fa["luoghi"].get("corridoio", 0) / n, fa["luoghi"].get("sala", 0) / n, fa["luoghi"].get("mensa", 0) / n, fa["luoghi"].get("cortile", 0) / n, fa["luoghi"].get("altro", 0) / n]
		riga += " | %5.1f %4.1f %4.1f" % [fa["sala"] / n, fa["sala_p1"] / n, fa["ballatoi"] / n]
		print(riga)
		var tipo := _tipo(M, fid)
		if tipo == "giorno" or tipo == "sezione":
			n_libere += 1
			sala_tot += fa["sala"] / n
			liberi_tot += fa["cat"].get("libero", 0) / n
			# i FERMI liberi: quelli contati in luoghi, che sono solo FERMO; tutti i FERMO in queste fasce sono liberi
			# o lavoranti fermi: li contiamo tutti
			fermi_liberi += fa["stati"].get("FERMO", 0) / n
	var quota_fermi := fermi_liberi / maxf(liberi_tot, 0.001)
	var sala_media := sala_tot / maxi(n_libere, 1)
	print("tempo libero (fasce giorno e sezione): in media %.1f detenuti liberi, %.1f FERMI (%.0f%%); in sala comune %.1f" % [liberi_tot / maxi(n_libere, 1), fermi_liberi / maxi(n_libere, 1), quota_fermi * 100.0, sala_media])
	print("ai distributori: %d secondi-persona, %d detenuti diversi" % [distributori, visti_distributori.size()])
	# pose nel tempo libero
	var pose_tot := {}
	for fid in ordine_fasce:
		if _tipo(M, fid) in ["giorno", "sezione"]:
			for p in fasce[fid]["pose"]:
				pose_tot[p] = pose_tot.get(p, 0) + fasce[fid]["pose"][p]
	print("pose dei liberi (giorno e sezione): ", _primi(pose_tot, 12))
	if dettagli:
		var righe_att := []
		var tot_att := 0
		for att in attivita:
			tot_att += attivita[att][0]
		for att in attivita:
			righe_att.append([att, attivita[att][0], attivita[att][1]])
		righe_att.sort_custom(func(x, y): return x[1] > y[1])
		print("attività dei liberi (giorno e sezione), quota del tempo e quanto ne passano camminando:")
		for r in righe_att:
			print("   %-38s %4.1f%%  camminando %3.0f%%" % [r[0], 100.0 * r[1] / maxf(tot_att, 1), 100.0 * r[2] / maxf(r[1], 1)])
	if dettagli:
		for fid in ordine_fasce:
			if fasce[fid]["desc"].is_empty():
				continue
			print("  FERMI %s: %s" % [fid, _primi(fasce[fid]["desc"], 8)])
	var tot_vuoti := 0
	for kv in vuoti:
		tot_vuoti += vuoti[kv]
	print("seduti a mezz'aria: %d secondi-persona%s" % [tot_vuoti, (": " + _primi(vuoti, 10)) if tot_vuoti else ""])
	ok(tot_vuoti == 0, "seme %d: detenuti seduti dove non c'è un sedile per %d secondi-persona (%s)" % [seme, tot_vuoti, _primi(vuoti, 4)])
	# FERMO di fila: i peggiori
	var peggiori := []
	for c in fermo_max:
		peggiori.append([c] + fermo_max[c])
	peggiori.sort_custom(func(x, y): return x[1] > y[1])
	print("FERMO più a lungo di fila (s di simulazione): ", peggiori.slice(0, 8).map(func(x): return "%s %.0f s alle %s (%s, %s)" % x))
	# lavoro
	var righe_lavoro := []
	for c in lavoro:
		var a := M.persona_codice(c)
		for fid in lavoro[c]:
			var v: Array = lavoro[c][fid]
			if v[1] < 60:
				continue
			var q: float = float(v[0]) / float(v[1])
			righe_lavoro.append("%s %s %s %.0f%%" % [c, a.dati.get("lavoro"), fid, q * 100.0])
			ok(q >= QUOTA_LAVORO, "seme %d: %s (%s) nella fascia %s lavora solo il %.0f%% del turno" % [seme, c, a.dati.get("lavoro"), fid, q * 100.0])
	if dettagli:
		print("lavoro nei turni: ", righe_lavoro)
	# pasti
	var non_cucina := []
	for a in detenuti:
		var lav := str(a.dati.get("lavoro", ""))
		if not (lav.contains("cuoco") or lav.contains("lavapiatti")):
			non_cucina.append(a.codice)
	for pasto in ["colazione", "pranzo", "cena"]:
		var visti: Dictionary = mangiato.get(pasto, {})
		var mancano := non_cucina.filter(func(c): return not visti.has(c))
		print("%s: hanno mangiato in mensa %d su %d %s" % [pasto, visti.size(), non_cucina.size(), ("(mancano %s)" % [mancano]) if mancano else ""])
		ok(mancano.is_empty(), "seme %d: a %s non hanno mangiato in mensa %s" % [seme, pasto, mancano])
	ok(fuori_cella_notte.is_empty(), "seme %d: fuori cella alle conte o di notte: %s" % [seme, fuori_cella_notte.keys().slice(0, 6)])
	var aria: Dictionary = fasce.get("aria", {})
	if not aria.is_empty():
		var in_aria: float = aria["cat"].get("aria", 0) / float(aria["n"])
		ok(in_aria >= detenuti.size() * 0.85, "seme %d: all’ora d’aria in media solo %.1f detenuti su %d in cortile" % [seme, in_aria, detenuti.size()])
	# tempo libero
	ok(quota_fermi <= QUOTA_FERMI, "seme %d: nel tempo libero i detenuti fermi senza far niente sono il %.0f%% (al massimo %.0f%%)" % [seme, quota_fermi * 100.0, QUOTA_FERMI * 100.0])
	if not peggiori.is_empty():
		ok(float(peggiori[0][1]) <= FERMO_MAX, "seme %d: %s resta fermo senza far niente %.0f s di fila alle %s (%s, %s)" % [seme, peggiori[0][0], peggiori[0][1], peggiori[0][2], peggiori[0][3], peggiori[0][4]])
	ok(sala_media >= SALA_MINIMA, "seme %d: in sala comune nel tempo libero in media solo %.1f detenuti" % [seme, sala_media])
	ok(visti_distributori.size() >= 5, "seme %d: ai distributori sono andati solo %d detenuti" % [seme, visti_distributori.size()])


## I posti dei luoghi del tempo libero della variante (SimVariante.LUOGHI_TEMPO_LIBERO): ognuno in una cella libera
## della griglia dei detenuti (non dentro un arredo, non in una stanza vietata) e raggiungibile a piedi dalla sala comune.
## I posti sulla panca del primo piano stanno sulla panca, che in pianta è piena: basta una cella libera entro mezzo
## metro (il percorso arriva lì e poi fa l'ultimo pezzo dritto fino al posto, SimGriglie.cammino).
func _raggiungibili(M: SimMotore, seme: int) -> void:
	var sonda := SimPersona.new()
	sonda.profilo = "detenuto"
	sonda.piano = "pt"
	sonda.x = 24.0
	sonda.y = 6.0
	var n := 0
	for id: String in SimVariante.LUOGHI_TEMPO_LIBERO:
		var L: Dictionary = M.R["luoghi"][id]
		for q: Array in L["punti"]:
			n += 1
			var libero: bool = M.G.libero(M.griglia_id(L["piano"], "detenuto"), q[0], q[1], 2 if id.contains("panca") else 0) >= 0
			ok(libero, "seme %d: il posto (%.2f, %.2f) di «%s» non è in una cella libera della griglia dei detenuti" % [seme, q[0], q[1], id])
			if libero:
				ok(M.pianifica(sonda, {"piano": L["piano"], "x": q[0], "y": q[1]}) != null, "seme %d: il posto (%.2f, %.2f) di «%s» non si raggiunge dalla sala comune" % [seme, q[0], q[1], id])
	print("posti del tempo libero controllati: %d" % n)


func _tipo(M: SimMotore, fid: String) -> String:
	for f in M.R["fasce"]:
		if f["id"] == fid:
			return f["tipo"]
	return ""


func _minuti_dentro(M: SimMotore, F: Dictionary) -> float:
	return fmod(fmod(M.minuto(), 1440.0) - M.hhmm(F["da"]) + 1440.0, 1440.0)


## La chiave delle stanze di lavoro di una persona: la mansione, e per le pulizie anche il settore.
static func _chiave_lavoro(a: SimPersona) -> String:
	var lav := str(a.dati.get("lavoro", ""))
	return lav + ("/" + a.settore if lav == "pulizie" else "")


## Le stanze dove si fa ogni mansione (chiave come _chiave_lavoro → { id stanza: true }): quelle dei luoghi dei suoi
## passi (anche nei rami) e delle tappe dei suoi percorsi (il settore, per le pulizie).
func _stanze_lavoro(M: SimMotore) -> Dictionary:
	var out := {}
	for m: String in M.R["mansioni"]:
		var chiavi: Array = [m]
		if m == "pulizie":
			chiavi = (M.R["mansioni"][m]["settori"] as Array).map(func(s): return "pulizie/" + s)
		for ch: String in chiavi:
			var st := {}
			for c: String in M.R["mansioni"][m]["cicli"]:
				var ciclo: Dictionary = M.R["mansioni"][m]["cicli"][c]
				var passi: Array = ciclo["passi"].duplicate()
				if ciclo.has("fine"):
					passi.append(ciclo["fine"])
				while not passi.is_empty():
					var p: Dictionary = passi.pop_back()
					for r in p.get("ramo", []):
						passi.append_array(r.get("passi", []))
					var punti := []
					if p.get("vai", "") != "" and M.R["luoghi"].has(p["vai"]):
						var L: Dictionary = M.R["luoghi"][p["vai"]]
						for q in L["punti"]:
							punti.append([L["piano"], q[0], q[1]])
					if p.has("percorso"):
						var id: String = ch.get_slice("/", 1) if p["percorso"] == "settore" else p["percorso"]
						if M.R["percorsi"].has(id):
							punti.append_array(M.R["percorsi"][id]["tappe"])
					for q in punti:
						st[String(M.stanza(q[0], q[1], q[2]).get("id", ""))] = true
			out[ch] = st
	return out


## Se adesso la persona è in uno dei turni della sua mansione (la stessa scelta di SimMotore.attesa_detenuto).
func _in_turno(M: SimMotore, a: SimPersona) -> bool:
	var att := M.attesa_detenuto(a)
	return String(att["chiave"]).begins_with("lavoro:")


static func _primi(d: Dictionary, n: int) -> String:
	var l := []
	var tot := 0
	for k in d:
		l.append([k, d[k]])
		tot += d[k]
	l.sort_custom(func(x, y): return x[1] > y[1])
	return ", ".join(l.slice(0, n).map(func(x): return "%s %.0f%%" % [x[0], 100.0 * x[1] / maxf(tot, 1)]))
