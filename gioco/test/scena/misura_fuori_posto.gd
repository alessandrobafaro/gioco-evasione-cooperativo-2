extends Node
## Misura (non è una prova: stampa e basta) — quanto si viene fermati portando in giro un oggetto fuori dal suo posto,
## nella partita vera (server locale, A), con le ronde vere.
##  1. geometria: un agente di prova fermo in cortile, guardando a est; A con l'oggetto in mano a varie distanze e
##     angoli: dopo quanti secondi l'indicatore si riempie e parte il rimprovero (con il solo agente di prova).
##  2. le ronde vere: A va avanti e indietro per il corridoio dell'Ala B (ronda A10) o dell'Ala D (ronda A11) con un
##     oggetto in mano (o in tasca): dopo quanti secondi, da chi e da quanto lontano viene fermato, e quanto un agente
##     l'aveva visto in tutto.
##  3. la strada della leva (via 1, passi 1–3): dalle 07:15 alle 11:00, quando non c'è nessun agente sulla strada di
##     D, dalla porta a sbarre dell'officina allo scivolo, e chi la occupa; e «corridori virtuali» con la leva in mano
##     partiti ogni mezzo secondo: quanti arrivano senza essere fermati, secondo che cosa si vedeva alla partenza.
## Uso: strumenti/prova.sh res://test/scena/misura_fuori_posto.tscn [-- --solo 1,2,3 --oggetto asciugamano|vassoio|piede_di_porco]

const Attrezzi := preload("res://test/via1/attrezzi.gd")
const Piedi := preload("res://test/collaudo/piedi.gd")

var att: Node
var S: Node
var O: Node
var SC: Node
var fermi: Array = []          # [t, personaggio, agente, motivo]
var _t0 := 0


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	att.interrompi_con_allarme = false
	add_child(att)
	await att.apri()
	S = Gioco.sguardo
	O = Gioco.oggetti
	SC = Gioco.scena
	SC.rimproverato.connect(func(p: String, ag: int, m: String) -> void: fermi.append([Time.get_ticks_msec(), p, ag, m]))
	var a := OS.get_cmdline_user_args()
	var solo := a[a.find("--solo") + 1].split(",") if a.has("--solo") else PackedStringArray(["1", "2"])
	if "1" in solo:
		await _geometria()
	if "2" in solo:
		await _giri()
	if "3" in solo:
		await _strada_della_leva()
	att.veloce(1.0)
	Sim.ferma()
	get_tree().quit(0)


func _tregua_via() -> void:
	if S._stato.has("A"):
		S._stato["A"]["tregua"] = 0.0


func _svuota(p: String) -> void:
	var d: Dictionary = O.di(p)
	for id in [d["mano"]] + d["tasche"]:
		if id != "":
			O.togli(id)
	await att.reale(0.15)


## 1. Un agente di prova fermo in cortile (15, 23) girato a est; A a distanza d e angolo a con l'asciugamano in mano.
func _geometria() -> void:
	print("\n=== 1. geometria (agente di prova fermo in cortile, guarda a est; A fermo con l'asciugamano in mano) ===")
	await att.fino_alle("08:40", 10.0)
	var id: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Ag. Misura", "piano": "pt", "x": 15.0, "y": 23.0, "dir": 0.0})
	await att.finche(func() -> bool: return Sim.persona_id(id).get("visibile", false), 3.0)
	S.filtro_osservatori = func(o: Dictionary) -> bool: return int(o["id"]) == id
	print("distanza | angolo | secondi al fermo (- = mai in 4 s)")
	for ang: float in [0.0, 30.0, 50.0, 54.0, 60.0, 90.0]:
		for d: float in [2.0, 6.0, 10.0, 13.5, 15.0]:
			var x: float = 15.0 + d * cos(deg_to_rad(ang))
			var y: float = 23.0 + d * sin(deg_to_rad(ang))
			if x > 40.5 or y > 33.5:
				continue
			await _svuota("A")
			_tregua_via()
			await att.metti("A", "pt", x, y, 180.0)
			O.crea_addosso("A", "asciugamano")
			var t0 := Time.get_ticks_msec()
			var n0 := fermi.size()
			var preso: bool = await att.finche(func() -> bool: return fermi.size() > n0, 4.0)
			var s := (Time.get_ticks_msec() - t0) / 1000.0
			print("%5.1f m | %3.0f° | %s" % [d, ang, ("%.2f" % s) if preso else "-"])
			if preso:
				await att.finche(func() -> bool: return S.indicatore("A")["fase"] == "", 6.0)
	S.filtro_osservatori = Callable()
	Sim.togli_persona(id)
	await _svuota("A")


## 2. Le ronde vere: A va avanti e indietro per un corridoio (1,3 m/s, a passi di teletrasporto: niente incastri) con
## l'oggetto, finché un agente non lo ferma o non passano `durata` secondi; si stampano i secondi al fermo, chi e da
## quanto lontano, e quanto un agente l'ha visto prima.
func _giri() -> void:
	var args := OS.get_cmdline_user_args()
	var solo_ogg := String(args[args.find("--oggetto") + 1]) if args.has("--oggetto") else ""
	print("\n=== 2. le ronde vere: A avanti e indietro per un corridoio con l'oggetto ===")
	await att.fino_alle("09:00", 10.0)
	var corr_b := ["pt", Vector2(11.8, 13.0), Vector2(11.8, 32.0)]       # la ronda dell'Ala B (A10)
	var corr_d := ["pt", Vector2(15.0, 35.2), Vector2(39.0, 35.2)]       # la ronda delle ali C e D (A11)
	var prove := [
		["asciugamano in mano, corridoio Ala B", "asciugamano", corr_b, false, 100.0],
		["vassoio in mano, corridoio Ala B", "vassoio", corr_b, false, 100.0],
		["piede di porco in mano, corridoio Ala B", "piede_di_porco", corr_b, false, 100.0],
		["libro in mano, corridoio Ala B (al suo posto: niente)", "libro", corr_b, false, 70.0],
		["lassativo in tasca, corridoio Ala B (in tasca: niente)", "lassativo", corr_b, true, 70.0],
		["asciugamano in mano, corridoio Ala D", "asciugamano", corr_d, false, 100.0],
		["piede di porco in mano, corridoio Ala D", "piede_di_porco", corr_d, false, 100.0],
	]
	for pr in prove:
		if solo_ogg != "" and pr[1] != solo_ogg:
			continue
		await _avanti_indietro(pr[0], pr[1], pr[2], pr[3], pr[4])


func _avanti_indietro(nome: String, tipo: String, tratto: Array, tasca: bool, durata: float) -> void:
	await att.controlla("A")
	await _svuota("A")
	_tregua_via()
	var piano: String = tratto[0]
	var a: Vector2 = tratto[1]
	var b: Vector2 = tratto[2]
	await att.metti("A", piano, a.x, a.y, 0.0)
	var id: String = O.crea_addosso("A", tipo)
	if tasca:
		O.scorri("A")
	var n0 := fermi.size()
	var t0 := Time.get_ticks_msec()
	var visto := 0.0
	var primo_visto := -1.0
	var s := 0.0                      # metri percorsi sul tratto (avanti e indietro)
	var lungo := a.distance_to(b)
	var ultimo := Time.get_ticks_msec()
	var g: Giocatore = att.g("A")
	while fermi.size() == n0 and (Time.get_ticks_msec() - t0) / 1000.0 < durata:
		await get_tree().physics_frame
		var adesso := Time.get_ticks_msec()
		var dt := (adesso - ultimo) / 1000.0
		ultimo = adesso
		if S.indicatore("A")["fase"] != "":
			continue
		s += 1.3 * dt
		var k := fmod(s, 2.0 * lungo)
		var verso := 1.0 if k < lungo else -1.0
		var q := a.lerp(b, k / lungo if k < lungo else 2.0 - k / lungo)
		var dir := (b - a) * verso
		g.teletrasporta(Mondo.a_mondo(piano, q.x, q.y, 0.02), Mondo.rot_y(rad_to_deg(atan2(dir.y, dir.x))))
		var agenti: Array = S.chi_vede("A").filter(func(o: Dictionary) -> bool: return o["tipo"] == "agente")
		if not agenti.is_empty():
			visto += dt
			if primo_visto < 0.0:
				primo_visto = (adesso - t0) / 1000.0
	var t := (Time.get_ticks_msec() - t0) / 1000.0
	var esito := "nessun fermo in %.0f s" % t
	if fermi.size() > n0:
		var f: Array = fermi[n0]
		var pe: Dictionary = Sim.persona_id(int(f[2]))
		var dist: float = g.pianta().distance_to(Vector2(float(pe.get("x", 0)), float(pe.get("y", 0))))
		esito = "FERMATO dopo %.1f s da %s a %.1f m («%s»)" % [t, pe.get("codice", "?"), dist, f[3]]
		await att.finche(func() -> bool: return S.indicatore("A")["fase"] == "", 8.0)
	print("%s (%s): %s; visto da un agente %.1f s in tutto (la prima volta dopo %.1f s)" % [nome, Sim.ora(), esito, visto, primo_visto])
	if O.esiste(id):
		O.togli(id)
	await _svuota("A")


## 3. La strada della leva (via 1, passi 1–3). Due misure nello stesso giro, dalle 07:15 alle 11:00:
##  - quando i tratti della strada (rettangoli al piano terra) sono senza agenti, e chi li occupa;
##  - «corridori virtuali»: ogni mezzo secondo parte un D immaginario dalla porta a sbarre dell'officina con la leva in
##    mano e corre per la strada vera (la griglia della simulazione: porta del cortile, nodo ovest, disimpegno, scivolo)
##    a 3 m/s, fermandosi 1,5 s alla porta del cortile per il fermaporta e 1 s a ogni porta da aprire; il suo indicatore
##    si riempie come quello vero (1,2 s di sguardo di un agente, 2,4 s per svuotarsi): arriva o è fermato. Per ogni
##    partenza si annota che cosa avrebbe visto chi gioca in quel momento (gli agenti sui corridoi, chi guarda la
##    strada), per scegliere la regola d'attesa della prova a piedi (test/collaudo/prova_a_piedi.gd).
const STRADA := {
	"corridoio Ala D": Rect2(13, 34, 28, 2.4), "pianerottolo S4": Rect2(8.4, 34, 4.6, 2.4),
	"corridoio Ala B e nodo ovest": Rect2(10.6, 3.8, 2.4, 30.2), "mensa e cucina": Rect2(0, 12, 10.6, 18),
	"biancheria e disimpegno": Rect2(5, 5.6, 5.6, 6.4), "sala comune, ovest": Rect2(13, 3.8, 8, 4.4),
}
const CORRIDOI := ["corridoio Ala D", "pianerottolo S4", "corridoio Ala B e nodo ovest"]
const CORSA := 3.0


func _strada_della_leva() -> void:
	print("\n=== 3. la strada della leva: dalla porta a sbarre dell'officina allo scivolo, con la leva in mano ===")
	var piedi := Piedi.new(att)
	add_child(piedi)
	# la strada vera: dalla porta a sbarre alla porta del cortile, poi allo scivolo
	await att.metti("D", "pt", 14.6, 35.75, 180.0)
	var punti: Array = []
	for tr in piedi.tratti("D", "pt", 12.25, 14.2):
		punti.append_array(tr["punti"])
	var s_cortile := 0.0
	for k in range(punti.size() - 1):
		s_cortile += (punti[k] as Vector2).distance_to(punti[k + 1])
	await att.metti("D", "pt", 12.25, 14.2, 180.0)
	for tr in piedi.tratti("D", "pt", 8.35, 11.3):
		punti.append_array((tr["punti"] as Array).slice(1))
	await att.metti("D", "pt", 24.35, 6.95, 0.0)
	var soste: Array = [[s_cortile, 1.5]]
	for pr in piedi.porte_sul_cammino(["pt"], punti):
		soste.append([float(pr["s"]), 1.0])
	soste.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var lungo: Array = [0.0]
	for k in range(punti.size() - 1):
		lungo.append(float(lungo[k]) + (punti[k] as Vector2).distance_to(punti[k + 1]))
	var tot: float = lungo[lungo.size() - 1]
	print("la strada: %.1f m, soste %s; %s" % [tot, soste.map(func(x: Array) -> String: return "%.1f m (%.1f s)" % [x[0], x[1]]),
		" ".join(punti.map(func(v: Vector2) -> String: return "(%.1f,%.1f)" % [v.x, v.y]))])
	var campioni: Array = []                 # punti della strada ogni metro (chi la guarda adesso)
	var s_c := 0.0
	while s_c <= tot:
		campioni.append(_punto_su(punti, lungo, s_c))
		s_c += 1.0
	await att.fino_alle("07:15", 10.0)
	att.veloce(4.0)
	var libera_da := -1.0
	var ora_da := ""
	var finestre: Array = []
	var chi_blocca: Dictionary = {}
	var corridori: Array = []                # { t0, ora, s, sosta, prossima, l, esito, chi, regole: {nome: bool} }
	var finiti: Array = []
	var t_prima: float = Sim.tempo()
	var prossimo := t_prima
	while fmod(Sim.minuto(), 1440.0) < 11.0 * 60.0 and Gioco.giornata.in_corso():
		await get_tree().process_frame
		var t: float = Sim.tempo()
		var dt := t - t_prima
		t_prima = t
		var agenti: Array = S.osservatori().filter(func(o: Dictionary) -> bool: return o["tipo"] == "agente" and o["piano"] == "pt")
		# chi c'è sui tratti
		var sopra: Array = []
		var sui_corridoi := false
		for o in agenti:
			var q := Vector2(float(o["x"]), float(o["y"]))
			for nome: String in STRADA:
				if (STRADA[nome] as Rect2).has_point(q):
					sopra.append("%s @ %s" % [Sim.persona_id(int(o["id"])).get("codice", "?"), nome])
					sui_corridoi = sui_corridoi or nome in CORRIDOI
					break
		for s: String in sopra:
			chi_blocca[s] = float(chi_blocca.get(s, 0.0)) + dt
		if sopra.is_empty() and libera_da < 0.0:
			libera_da = t
			ora_da = Sim.ora()
		elif not sopra.is_empty() and libera_da >= 0.0:
			finestre.append([ora_da, t - libera_da, sopra])
			libera_da = -1.0
		# un corridore nuovo ogni mezzo secondo
		if t >= prossimo:
			prossimo = t + 0.5
			var guardata := false
			for q: Vector2 in campioni:
				if agenti.any(func(o: Dictionary) -> bool: return S.vede(o, "pt", q.x, q.y)):
					guardata = true
					break
			# la regola della prova a piedi (_strada_della_leva_libera): A10 a ovest del corridoio che va verso ovest, e
			# nessun altro agente con la strada nel cono (senza contare i muri)
			var se_ne_va := true
			for o in agenti:
				var cod := String(Sim.persona_id(int(o["id"])).get("codice", ""))
				if cod == "A10":
					se_ne_va = se_ne_va and float(o["x"]) < 10.6 and absf(wrapf(float(o["dir"]), -180.0, 180.0)) > 135.0
				else:
					se_ne_va = se_ne_va and not campioni.any(func(q: Vector2) -> bool:
						var dd := q.distance_to(Vector2(float(o["x"]), float(o["y"])))
						return dd <= Regole.VISTA_AGENTE_METRI and (dd < 1.0 or absf(wrapf(rad_to_deg(atan2(q.y - float(o["y"]), q.x - float(o["x"]))) - float(o["dir"]), -180.0, 180.0)) <= Regole.VISTA_AGENTE_GRADI * 0.5))
			corridori.append({"t0": t, "ora": Sim.ora(), "s": 0.0, "sosta": 0.0, "prossima": 0, "l": 0.0, "esito": "", "chi": "",
				"regole": {"sempre": true, "nessuno sui corridoi": not sui_corridoi, "nessuno su tutta la strada": sopra.is_empty(),
					"nessuno guarda la strada": not guardata, "nessuno sui corridoi e nessuno guarda": not sui_corridoi and not guardata,
					"A10 se ne va, nessun altro ha la strada nel cono": se_ne_va},
				"a10": _dove_va("A10"), "a13": _dove_va("A13"), "corr_d": not sopra.any(func(x: String) -> bool: return x.ends_with("Ala D")),
				"agenti": agenti.map(func(o: Dictionary) -> String: return "%s@%.1f,%.1f,%.0f" % [Sim.persona_id(int(o["id"])).get("codice", "?"), o["x"], o["y"], o["dir"]])})
		for c: Dictionary in corridori:
			if float(c["sosta"]) > 0.0:
				c["sosta"] = float(c["sosta"]) - dt
			else:
				c["s"] = float(c["s"]) + CORSA * dt
				if int(c["prossima"]) < soste.size() and float(c["s"]) >= float(soste[int(c["prossima"])][0]):
					c["sosta"] = float(soste[int(c["prossima"])][1])
					c["prossima"] = int(c["prossima"]) + 1
			var q := _punto_su(punti, lungo, minf(float(c["s"]), tot))
			var chi := ""
			for o in agenti:
				if S.vede(o, "pt", q.x, q.y):
					chi = Sim.persona_id(int(o["id"])).get("codice", "?")
					break
			if chi != "":
				c["l"] = float(c["l"]) + dt / 1.2
				c["chi"] = chi
			else:
				c["l"] = maxf(0.0, float(c["l"]) - dt / 2.4)
			if float(c["l"]) >= 1.0:
				c["esito"] = "fermato da %s a %.0f m" % [chi, c["s"]]
			elif float(c["s"]) >= tot:
				c["esito"] = "arrivato"
		finiti.append_array(corridori.filter(func(c: Dictionary) -> bool: return c["esito"] != ""))
		corridori = corridori.filter(func(c: Dictionary) -> bool: return c["esito"] == "")
	att.veloce(1.0)
	print("tratti senza agenti per almeno 5 s (ora, secondi della simulazione, chi li richiude):")
	for f in finestre:
		if float(f[1]) >= 5.0:
			print("  %s  %5.1f s  (poi %s)" % [f[0], f[1], ", ".join(f[2])])
	print("chi occupa la strada (secondi della simulazione, 07:15–11:00):")
	var chiavi := chi_blocca.keys()
	chiavi.sort_custom(func(x: String, y: String) -> bool: return float(chi_blocca[x]) > float(chi_blocca[y]))
	for c: String in chiavi.slice(0, 12):
		print("  %-45s %6.0f s" % [c, chi_blocca[c]])
	if finiti.is_empty():
		return
	print("corridori virtuali (partenze ogni 0,5 s): quanti arrivano, secondo che cosa si vedeva alla partenza")
	for regola: String in finiti[0]["regole"]:
		var quali := finiti.filter(func(c: Dictionary) -> bool: return c["regole"][regola])
		var arrivati := quali.filter(func(c: Dictionary) -> bool: return c["esito"] == "arrivato")
		var primo := ""
		for c in quali:
			if c["esito"] == "arrivato":
				primo = c["ora"]
				break
		print("  %-42s partenze %5d, arrivati %5d (%3.0f%%); il primo che arriva parte alle %s" % [regola, quali.size(), arrivati.size(),
			100.0 * arrivati.size() / maxf(1.0, quali.size()), primo])
	print("le partenze con «nessuno sui corridoi e nessuno guarda» (ora: esito):")
	var righe: Array = []
	for c in finiti:
		if c["regole"]["nessuno sui corridoi e nessuno guarda"]:
			righe.append("%s %s" % [c["ora"], "ok" if c["esito"] == "arrivato" else c["esito"]])
	print("  " + "; ".join(righe.slice(0, 80)))
	var fermi: Dictionary = {}
	for c in finiti:
		if c["esito"] != "arrivato":
			fermi[c["chi"]] = int(fermi.get(c["chi"], 0)) + 1
	print("chi ferma i corridori: %s" % [fermi])
	if "--elenco" in OS.get_cmdline_user_args():
		for c in finiti:
			print("CORRIDORE;%s;%s;%s" % [c["ora"], c["esito"], " ".join(c["agenti"])])
	# secondo dov'è e dove va la ronda dell'Ala B (A10) alla partenza, e se il corridoio dell'Ala D è vuoto
	for chiave: String in ["a10", "a13"]:
		var gruppi: Dictionary = {}
		for c in finiti:
			var k := "%s %s, corr. Ala D %s" % [chiave.to_upper(), c[chiave], "vuoto" if c["corr_d"] else "con agenti"]
			var gr: Array = gruppi.get(k, [0, 0])
			gr[0] += 1
			gr[1] += 1 if c["esito"] == "arrivato" else 0
			gruppi[k] = gr
		var nomi := gruppi.keys().filter(func(k: String) -> bool: return int(gruppi[k][0]) >= 6)
		nomi.sort_custom(func(x: String, y: String) -> bool: return float(gruppi[x][1]) / gruppi[x][0] > float(gruppi[y][1]) / gruppi[y][0])
		print("secondo %s alla partenza (almeno 6 partenze):" % chiave.to_upper())
		for k: String in nomi:
			print("  %-60s partenze %4d, arrivati %3.0f%%" % [k, gruppi[k][0], 100.0 * gruppi[k][1] / gruppi[k][0]])
	piedi.queue_free()


## Dov'è un agente (stanza al piano terra, o il piano) e verso dove guarda (n, s, e, o).
func _dove_va(codice: String) -> String:
	var pe: Dictionary = Sim.persona_id(Sim.persona_da_codice(codice))
	if pe.is_empty() or not pe.get("visibile", false):
		return "assente"
	if pe.get("piano") != "pt":
		return "al piano %s" % pe.get("piano")
	var st := String(Mondo.stanza("pt", float(pe["x"]), float(pe["y"])).get("id", "?"))
	var d := wrapf(float(pe.get("dir", 0.0)), -180.0, 180.0)
	var verso := "e" if absf(d) <= 45.0 else ("s" if d > 45.0 and d < 135.0 else ("n" if d < -45.0 and d > -135.0 else "o"))
	return "%s→%s" % [st, verso]


static func _punto_su(punti: Array, lungo: Array, s: float) -> Vector2:
	for k in range(punti.size() - 1):
		if s <= float(lungo[k + 1]):
			var seg := float(lungo[k + 1]) - float(lungo[k])
			return (punti[k] as Vector2).lerp(punti[k + 1], (s - float(lungo[k])) / seg if seg > 0.0 else 0.0)
	return punti[punti.size() - 1]
