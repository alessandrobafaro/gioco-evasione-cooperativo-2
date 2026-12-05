class_name SimMotore
extends RefCounted
## Il motore delle routine: la traduzione in GDScript di `Mondo` di strumenti/routine/motore.js, funzione per funzione,
## con gli stessi nomi dove si può (in italiano senza maiuscole: aggiornaRoutine → aggiorna_routine).
## Non tocca la scena: lavora su dati e coordinate di pianta. Lo fa girare l'autoload Sim, solo sul server.
## I comportamenti sono in comportamenti.gd (SimComportamenti); la regia (ordini, rumori, passaggi chiusi) in fondo.

signal registro(minuto: float, testo: String, tipo: String)
signal ordine_finito(persona: SimPersona, etichetta: String)
signal ordine_segnale(persona: SimPersona, etichetta: String, nome: String)
signal anagrafe_cambiata()

const ORDINE := {"s": 0, "pt": 1, "p1": 2, "t": 3}
## prenota «intorno» (il passeggio del tempo libero, variante): i posti fra cui scegliere a caso, in metri.
const INTORNO := 9.0


var R: Dictionary = {}
var piante: Dictionary = {}
var G: SimGriglie
var rng: SimCaso
var spm := 2.0
var t := 0.0
var dt := 0.1
var inizio := 0.0
var agenti: Array[SimPersona] = []
var log_righe: Array = []
var eventi: Array = []
var indagini: Array = []
var timers: Array = []
var visite: Array = []
var bagnato: Array = []
var scorte: Dictionary = {}
var capienza: Dictionary = {}
var posti: Dictionary = {}
var code: Dictionary = {}
var coda_mensa: Array[SimPersona] = []
var clienti: Array = []
var furgone := {"presente": false, "casse": 0, "vuoto_da": null}
var stats := {"piattiServiti": 0, "piattiLavati": 0, "casse": 0, "rumori": 0, "controlli": 0, "visite": 0, "bloccati": 0}
var basket := {"giocatori": [] as Array[SimPersona], "palla": null, "prossimo": 0, "punti": [0, 0], "ultimo": 0.0}
var nid_v := 0
var consegne_fatte := {}
var visite_fatte := {}
var fascia: Dictionary = {}
var lancia := false
var correzioni := false        # vedi variante.gd: corregge i difetti trovati nelle routine originali
var registro_max := 400

var _tok := 0
var _idn := 0
var _hhmm := {}
var _condizioni := {}
var _per_id := {}              # idn → SimPersona
var _per_codice := {}          # codice → SimPersona


## opz: seme (int), griglie (SimGriglie già costruite, per non rifarle), correzioni (bool),
## ostacoli (piano → [[x, y, w, h], …], vedi SimGriglie.costruisci).
func _init(routine: Dictionary, piante_json: Dictionary, opz: Dictionary = {}) -> void:
	R = routine
	piante = piante_json
	rng = SimCaso.new(opz.get("seme", 7) if opz.get("seme", 0) else 7)
	correzioni = opz.get("correzioni", false)
	if opz.has("griglie"):
		G = opz["griglie"]
	else:
		G = SimGriglie.new()
		G.costruisci(piante, R, opz.get("ostacoli", {}))
	spm = R["tempo"]["secondiPerMinuto"]
	t = 0.0
	dt = 0.1
	inizio = hhmm(R["tempo"]["inizio"])
	scorte = R["scorteIniziali"].duplicate()
	capienza = {"banco": R["mensa"]["scorte"]["maxBanco"], "carrello": 40, "piattiPuliti": 60}
	for id in R["luoghi"]:
		var arr := []
		arr.resize(R["luoghi"][id]["punti"].size())
		arr.fill("")
		posti[id] = arr
	crea_popolazione()
	fascia_corrente()
	aggiorna_routine(true)


# ================================================================================================ tempo e utilità

func hhmm(s: String) -> float:
	if _hhmm.has(s):
		return _hhmm[s]
	var p := s.split(":")
	var v := float(int(p[0]) * 60 + int(p[1]))
	_hhmm[s] = v
	return v


static func fmt(m: float) -> String:
	var n := ((int(floor(m)) % 1440) + 1440) % 1440
	return "%02d:%02d" % [n / 60, n % 60]


static func in_fascia(m: float, da: float, a: float) -> bool:
	return (m >= da and m < a) if da <= a else (m >= da or m < a)


static func rad(d: float) -> float:
	return d * PI / 180


func minuto() -> float:
	return inizio + t / spm


func ora() -> String:
	return fmt(minuto())


func giorno() -> int:
	return 1 + int(floor(minuto() / 1440))


func fascia_corrente() -> Dictionary:
	var m := fmod(minuto(), 1440.0)
	fascia = {}
	for f in R["fasce"]:
		if in_fascia(m, hhmm(f["da"]), hhmm(f["a"])):
			fascia = f
			break
	if fascia.is_empty():
		fascia = R["fasce"][0]
	return fascia


func registra(testo: String, tipo: String = "") -> void:
	log_righe.append({"ora": ora(), "testo": testo, "tipo": tipo, "t": t})
	if log_righe.size() > registro_max:
		log_righe = log_righe.slice(100)
	registro.emit(minuto(), testo, tipo)


## La stanza del JS (la prima che contiene il punto, bordi compresi).
func stanza(piano: String, x: float, y: float) -> Dictionary:
	for s in R["stanze"].get(piano, []):
		var r: Array = s["r"]
		if x >= r[0] and x <= r[2] and y >= r[1] and y <= r[3]:
			return s
	return {}


func nome_luogo(piano: String, x: float, y: float) -> String:
	var s := stanza(piano, x, y)
	return s["nome"] if not s.is_empty() else String(R["livelli"][piano]["nome"]).to_lower()


func caso() -> float:
	return rng.caso()


## rnd(a, b) o rnd([a, b]) del JS.
func rnd(a: Variant, b: Variant = null) -> float:
	if a is Array:
		return a[0] + (a[1] - a[0]) * rng.caso()
	return a + (b - a) * rng.caso()


func scegli(arr: Array) -> Variant:
	var k := int(floor(rng.caso() * arr.size()))
	return arr[k] if k < arr.size() else null


## testo() del JS: se fai è una lista ne sceglie una voce (e consuma un numero casuale).
func testo(fai: Variant) -> String:
	if fai is Array:
		return str(scegli(fai))
	return str(fai) if fai != null else ""


func nuovo_tok() -> int:
	_tok += 1
	return _tok


# ================================================================================================ popolazione

func crea_popolazione() -> void:
	var celle := {}
	for c in R["celle"]:
		celle[c["id"]] = c
	for d in R["detenuti"]:
		var c: Dictionary = celle[d["cella"]]
		var n := int(String(d["cella"]).substr(1))
		var letto: Array = c["letti"][int(d["letto"])]
		var a := nuova_persona({"tipo": "detenuto", "profilo": "detenuto", "codice": d["id"], "nome": d["nome"], "dati": d, "piano": c["piano"], "x": letto[0], "y": letto[1]})
		a.cella = c
		a.turno = "A" if n <= R["mensa"]["turni"]["A"]["celle"][1] else "B"
		var lav = d.get("lavoro")
		a.mansione = R["mansioni"][lav] if lav else {}
		a.ruolo = a.mansione["nome"] if not a.mansione.is_empty() else "Senza lavoro"
	# settori delle pulizie (se la variante li ha già scritti nei dati, valgono quelli)
	var settori: Array = R["mansioni"]["pulizie"]["settori"]
	var k := 0
	for a in agenti:
		if a.dati.get("lavoro") == "pulizie":
			a.settore = a.dati["settore"] if a.dati.has("settore") else settori[k % settori.size()]
			k += 1
	for g in R["agenti"]:
		var a := nuova_persona({"tipo": "agente", "profilo": "agente", "codice": g["id"], "nome": g["nome"], "dati": g})
		a.ruolo = g["ruolo"]
		_colloca(a, posizione_compito(g["base"]))
	# I civili partono dal compito dell'ora d'inizio: fuori scena solo se a quell'ora sono «fuori» (prima si
	# guardava la base, e chi partiva già nel suo orario girava invisibile fino alla sera).
	fascia_corrente()
	for g in R.get("civili", []):
		var a := nuova_persona({"tipo": "civile", "profilo": g.get("profilo", "agente"), "codice": g["id"], "nome": g["nome"], "dati": g})
		a.ruolo = g.get("ruolo", "")
		var c := compito_agente(a)
		var pos := posizione_compito(c)
		_colloca(a, pos if not pos.is_empty() else posizione_compito(g["base"]))
		if c.get("tipo") == "fuori":
			a.visibile = false
			a.fuori_scena = true


func _colloca(a: SimPersona, pos: Dictionary) -> void:
	if pos.has("piano"):
		a.piano = pos["piano"]
		a.x = pos["x"]
		a.y = pos["y"]
	if pos.has("dir"):
		a.dir = pos["dir"]


func nuova_persona(o: Dictionary) -> SimPersona:
	var a := SimPersona.new()
	_idn += 1
	a.idn = _idn
	a.tipo = o["tipo"]
	a.profilo = o["profilo"]
	a.codice = o["codice"]
	a.nome = o["nome"]
	a.dati = o.get("dati", {})
	a.piano = o.get("piano", "pt")
	a.x = o.get("x", 0.0)
	a.y = o.get("y", 0.0)
	agenti.append(a)
	_per_id[a.idn] = a
	_per_codice[a.codice] = a
	anagrafe_cambiata.emit()
	return a


func posizione_compito(c: Dictionary) -> Dictionary:
	match c.get("tipo"):
		"posto":
			var p := punto_compito(c)
			return {"piano": p["piano"], "x": p["x"], "y": p["y"], "dir": rad(p["dir"] if p["dir"] != null else 0.0)}
		"ronda":
			var tp: Array = R["percorsi"][c["percorso"]]["tappe"][0]
			return {"piano": tp[0], "x": tp[1], "y": tp[2]}
		"fuori":
			return {"piano": c["piano"], "x": c["x"], "y": c["y"]}
		"giro":
			var g := punto(c["passi"][0]["luogo"], 0)
			return {"piano": g["piano"], "x": g["x"], "y": g["y"], "dir": rad(g["dir"] if g["dir"] != null else 0.0)}
	return {}


## Il punto di un compito «posto»: un luogo (c.luogo) oppure un punto esplicito (c.punto = [piano, x, y, dir]).
func punto_compito(c: Dictionary) -> Dictionary:
	if c.has("punto"):
		var p: Array = c["punto"]
		return {"piano": p[0], "x": p[1], "y": p[2], "dir": p[3] if p.size() > 3 else null}
	return punto(c["luogo"], 0)


func persona_id(idn: int) -> SimPersona:
	return _per_id.get(idn)


func persona_codice(codice: String) -> SimPersona:
	return _per_codice.get(codice)


# ================================================================================================ posti e code

func prenota(id: String, a: SimPersona, modo: String = "vicino") -> int:
	var p: Array = posti[id]
	var L: Dictionary = R["luoghi"][id]
	var liberi: Array[int] = []
	for k in p.size():
		if p[k] == "":
			liberi.append(k)
	if liberi.is_empty():
		return -1
	if modo == "gruppo":
		# (solo nei dati della variante) i posti sono a gruppi di L.gruppo consecutivi (un tavolo, un capannello): fra
		# quelli liberi si tengono quelli dei gruppi con più persone già sedute (o in piedi), purché ce ne sia almeno
		# una; poi il più vicino, come «vicino». Così chi arriva si mette con gli altri invece che da solo.
		var piu := 0
		var scelti: Array[int] = []
		for q in liberi:
			var n := compagni(id, q)
			if n > piu:
				piu = n
				scelti = [q]
			elif n == piu and n > 0:
				scelti.append(q)
		if not scelti.is_empty():
			liberi = scelti
	elif modo == "intorno":
		# (solo nei dati della variante: il passeggio) un posto libero a caso fra quelli entro INTORNO metri (ma non
		# quello dove si è già), se ce ne sono: chi passeggia si ferma qua e là senza attraversare ogni volta la sala
		var vicini: Array[int] = []
		for q in liberi:
			var pt: Array = L["punti"][q]
			var d := SimMat.ipot(pt[0] - a.x, pt[1] - a.y)
			if L["piano"] == a.piano and d <= INTORNO and d > 0.5:
				vicini.append(q)
		if not vicini.is_empty():
			liberi = vicini
		modo = "caso"
	var k: int
	if modo == "caso":
		k = scegli(liberi)
	else:
		k = liberi[0]
		var bd := 1e9
		for q in liberi:
			var pt: Array = L["punti"][q]
			var d := SimMat.ipot(pt[0] - a.x, pt[1] - a.y) + (0.0 if L["piano"] == a.piano else 30.0) + rng.caso() * 1.5
			if d < bd:
				bd = d
				k = q
	p[k] = a.codice
	return k


## Quante persone occupano gli altri posti del gruppo del posto k (luoghi con «gruppo»: i posti a gruppi di quel
## numero, consecutivi); 0 per i luoghi senza gruppi.
func compagni(id: String, k: int) -> int:
	var n_g := int(R["luoghi"][id].get("gruppo", 0))
	if n_g <= 0 or k < 0:
		return 0
	var p: Array = posti[id]
	var da := (k / n_g) * n_g
	var n := 0
	for j in range(da, mini(da + n_g, p.size())):
		if j != k and p[j] != "":
			n += 1
	return n


func libera(id: String, k: int, a: SimPersona) -> void:
	if k >= 0 and posti[id][k] == a.codice:
		posti[id][k] = ""


func liberi(id: String) -> int:
	var n := 0
	for o in posti[id]:
		if o == "":
			n += 1
	return n


## { piano, x, y, dir } del posto k di un luogo (dir = null se il luogo non la dice).
func punto(id: String, k: int) -> Dictionary:
	var L: Dictionary = R["luoghi"][id]
	var pp: Array = L["punti"]
	var p: Array = pp[maxi(0, mini(k, pp.size() - 1))]
	return {"piano": L["piano"], "x": p[0], "y": p[1], "dir": p[2] if p.size() > 2 else null}


# ================================================================================================ percorsi

func griglia_id(piano: String, profilo: String) -> int:
	return G.gid(piano, profilo)


func link_permessi(a: SimPersona, via: Variant) -> Array:
	var ids: Array = R["accessi"][a.profilo]["collegamenti"]
	var out := []
	for l in R["collegamenti"]:
		if l["id"] in ids and (via == null or l["id"] in via):
			out.append(l)
	return out


## pianifica del JS: un percorso da dove sta `a` fino a dest, anche su un altro piano; null se non c'è.
func pianifica(a: SimPersona, dest: Dictionary, opz: Dictionary = {}) -> SimRotta:
	if a.piano == dest["piano"]:
		var pts := G.cammino(griglia_id(a.piano, a.profilo), a.x, a.y, dest["x"], dest["y"])
		if not pts.is_empty():
			var r := SimRotta.new()
			var l := SimTratto.new()
			l.tipo = "c"
			l.piano = a.piano
			l.pts = pts
			r.legs.append(l)
			return r
	# catene di collegamenti (al massimo tre), ordinate per stima di lunghezza
	var links := link_permessi(a, opz.get("via"))
	var catene := []
	_esplora(links, a.piano, a.x, a.y, [], 0.0, dest, catene)
	# sort stabile come quello di V8: a parità di stima resta l'ordine in cui sono state trovate
	for i in catene.size():
		catene[i]["n"] = i
	catene.sort_custom(func(p, q): return p["s"] < q["s"] or (p["s"] == q["s"] and p["n"] < q["n"]))
	for ci in mini(6, catene.size()):
		var c: Array = catene[ci]["c"]
		var r := SimRotta.new()
		var piano: String = a.piano
		var x := a.x
		var y := a.y
		var ok := true
		for step in c:
			var lp: Array = step["l"]["piani"][step["da"]]
			var pts := G.cammino(griglia_id(piano, a.profilo), x, y, lp[0], lp[1])
			if pts.is_empty():
				ok = false
				break
			var lc := SimTratto.new()
			lc.tipo = "c"
			lc.piano = piano
			lc.pts = pts
			r.legs.append(lc)
			var ll := SimTratto.new()
			ll.tipo = "l"
			ll.link = step["l"]
			ll.da = step["da"]
			ll.a = step["a"]
			ll.tempo = step["l"]["tempo"] * absi(ORDINE[step["a"]] - ORDINE[step["da"]])
			r.legs.append(ll)
			piano = step["a"]
			var arrivo: Array = step["l"]["piani"][step["a"]]
			x = arrivo[0]
			y = arrivo[1]
		if not ok:
			continue
		var pts := G.cammino(griglia_id(piano, a.profilo), x, y, dest["x"], dest["y"])
		if pts.is_empty():
			continue
		var lf := SimTratto.new()
		lf.tipo = "c"
		lf.piano = piano
		lf.pts = pts
		r.legs.append(lf)
		return r
	return null


func _esplora(links: Array, piano: String, x: float, y: float, catena: Array, stima: float, dest: Dictionary, catene: Array) -> void:
	if catena.size() > 3:
		return
	for l in links:
		if not l["piani"].has(piano):
			continue
		var usato := false
		for c in catena:
			if is_same(c["l"], l):
				usato = true
				break
		if usato:
			continue
		var lp: Array = l["piani"][piano]
		for p2 in l["piani"].keys():
			if p2 == piano:
				continue
			var s: float = stima + SimMat.ipot(lp[0] - x, lp[1] - y) + l["tempo"] * absi(ORDINE[p2] - ORDINE[piano]) * 1.3
			var c2 := catena.duplicate()
			c2.append({"l": l, "da": piano, "a": p2})
			var e: Array = l["piani"][p2]
			if p2 == dest["piano"]:
				catene.append({"c": c2, "s": s + SimMat.ipot(dest["x"] - e[0], dest["y"] - e[1])})
			else:
				_esplora(links, p2, e[0], e[1], c2, s, dest, catene)


func lunghezza_percorso(route: SimRotta) -> float:
	if route == null:
		return 1e9
	return route.lunghezza()


## muovi del JS: fa avanzare la persona lungo il suo percorso; true quando è arrivata.
func muovi(a: SimPersona, passo_dt: float) -> bool:
	var r := a.route
	if r == null:
		return true
	var resto := a.vel * passo_dt
	while r.i < r.legs.size():
		var leg := r.legs[r.i]
		if leg.tipo == "l":
			if a.transito == null:
				a.transito = leg
				a.transito_t = leg.tempo
				a.visibile = false
				a.anim = "scala"
			a.transito_t -= passo_dt
			if a.transito_t > 0:
				return false
			a.piano = leg.a
			var e: Array = leg.link["piani"][leg.a]
			a.x = e[0]
			a.y = e[1]
			a.transito = null
			a.visibile = not a.fuori_scena
			r.i += 1
			r.k = 1
			continue
		if leg.piano != a.piano:
			r.i += 1
			r.k = 1
			continue
		var p := leg.pts
		var np := p.size() / 2
		while r.k < np:
			var tx := p[r.k * 2]
			var ty := p[r.k * 2 + 1]
			var dx := tx - a.x
			var dy := ty - a.y
			var d := SimMat.ipot(dx, dy)
			if d > 1e-6:
				a.dir = SimMat.atan2_v8(dy, dx)
			if d <= resto:
				a.x = tx
				a.y = ty
				resto -= d
				r.k += 1
			else:
				a.x += dx / d * resto
				a.y += dy / d * resto
				return false
		r.i += 1
		r.k = 1
		if resto <= 0:
			return r.i >= r.legs.size()
	return true


# ================================================================================================ condizioni

## valuta del JS: "furgone > 0 && !pasto || caso < 40". Le condizioni si leggono una volta e si tengono da parte.
func valuta(cond: String, _a: SimPersona = null) -> bool:
	var albero: Array = _condizioni.get(cond, [])
	if albero.is_empty():
		albero = _leggi_condizione(cond)
		_condizioni[cond] = albero
	for o in albero:
		var tutti := true
		for at in o:
			if not _atomo(at):
				tutti = false
				break
		if tutti:
			return true
	return false


static var _re_cmp: RegEx = null


func _leggi_condizione(cond: String) -> Array:
	if _re_cmp == null:
		_re_cmp = RegEx.new()
		_re_cmp.compile("^([\\w.]+)\\s*(>=|<=|>|<|==)\\s*(-?\\d+(?:\\.\\d+)?)$")
	var out := []
	for o in cond.split("||"):
		var e := []
		for s0 in o.split("&&"):
			var s := s0.strip_edges()
			var neg := false
			if s.begins_with("!"):
				neg = true
				s = s.substr(1).strip_edges()
			var m := _re_cmp.search(s)
			if m:
				e.append({"neg": neg, "k": "cmp", "nome": m.get_string(1), "op": m.get_string(2), "n": float(m.get_string(3))})
			elif s == "pasto":
				e.append({"neg": neg, "k": "pasto"})
			else:
				e.append({"neg": neg, "k": "scorta", "nome": s})
		out.append(e)
	return out


func _atomo(at: Dictionary) -> bool:
	var v: bool
	match at["k"]:
		"cmp":
			var x: float = rng.caso() * 100 if at["nome"] == "caso" else float(scorte.get(at["nome"], 0))
			var n: float = at["n"]
			match at["op"]:
				">=": v = x >= n
				"<=": v = x <= n
				">": v = x > n
				"<": v = x < n
				_: v = x == n
		"pasto":
			v = fascia.get("tipo") == "pasto"
		_:
			var s = scorte.get(at["nome"], 0)
			v = s != null and s != 0 and s != 0.0
	return not v if at["neg"] else v


# ================================================================================================ pile di comportamenti

## installa del JS: mette `att` in fondo alla pila, al posto della routine di prima (che si chiude).
func installa(a: SimPersona, att: Dictionary) -> void:
	var b := SimLivello.new(att["crea"].call())
	b.nome = att["nome"]
	b.etichetta = att.get("etichetta", att["nome"])
	b.prio = 0
	b.chiave = att["chiave"]
	b.morbido = att.get("morbido", false)
	b.reagisce = att.get("reagisce", true) != false
	b.compito = att.get("compito", {})
	b.stop = false
	if not a.stack.is_empty():
		termina(a.stack[0], a)
		a.stack[0] = b
	else:
		a.stack.append(b)
	a.tok = 0
	a.attivita = ""
	a.ramo = ""


func termina(b: SimLivello, a: SimPersona) -> void:
	b.termina(self, a)
	if a and b.prio == 0:
		SimComportamenti.restituisci(self, a)


## interrompi del JS: impila un comportamento sopra quello che sta facendo, se ha priorità più alta.
func interrompi(a: SimPersona, nome: String, prio: int, compito: SimCompito, etichetta: String = "") -> bool:
	var top := a.top()
	if a.transito != null or (top and top.prio >= prio):
		return false
	var b := SimLivello.new(compito)
	b.nome = nome
	b.etichetta = etichetta if etichetta != "" else nome
	b.prio = prio
	b.stop = false
	b.chiave = nome
	b.reagisce = false
	a.stack.append(b)
	a.route = null
	a.tok = 0
	return true


func rimuovi(a: SimPersona) -> void:
	a.via = true
	a.visibile = false
	anagrafe_cambiata.emit()


## Scioglie i riferimenti circolari fra persone, comportamenti e motore (una persona tiene i suoi comportamenti, che
## tengono funzioni che tengono la persona, la coda, la visita o il motore): senza, un motore buttato via non viene
## mai liberato. Sim.avvia lo chiama sul motore vecchio prima di crearne uno nuovo; dopo, il motore non si usa più.
## Non tocca i dizionari delle routine (sono condivisi con il motore nuovo): toglie solo i riferimenti.
func smonta() -> void:
	for a in agenti:
		for b in a.stack:
			_smonta_livello(b)
		for b in a.ordini_in_attesa:
			_smonta_livello(b)
		a.stack.clear()
		a.ordini_in_attesa.clear()
		a.route = null
		a.transito = null
	agenti.clear()
	coda_mensa.clear()
	for k in code:
		code[k] = []
	code = {}
	clienti = []
	visite = []
	indagini = []
	eventi = []
	timers = []
	basket = {}
	furgone = {}
	_per_id = {}
	_per_codice = {}
	_condizioni = {}


static func _smonta_livello(b: SimLivello) -> void:
	for c in b.chiamate:
		_smonta_compito(c)
	b.chiamate.clear()
	b.compito = {}
	b.prossima = {}


## Toglie a un comportamento i riferimenti a oggetti e funzioni (le funzioni possono tenere il comportamento stesso).
static func _smonta_compito(c: SimCompito) -> void:
	if c == null:
		return
	var figlio := c.figlio
	for p in c.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		match typeof(c.get(p["name"])):
			TYPE_OBJECT:
				c.set(p["name"], null)
			TYPE_CALLABLE:
				c.set(p["name"], Callable())
	_smonta_compito(figlio)


func attesa_detenuto(a: SimPersona) -> Dictionary:
	var F := fascia
	var m := fmod(minuto(), 1440.0)
	var rel := fmod(m - hhmm(F["da"]) + 1440, 1440.0)
	var dur := fmod(hhmm(F["a"]) - hhmm(F["da"]) + 1440, 1440.0)
	if F["tipo"] == "notte":
		return {"chiave": "notte", "nome": "Notte in cella", "crea": func(): return SimComportamenti.Notte.new()}
	if not a.mansione.is_empty():
		for tu in a.mansione["turni"]:
			if not (F["id"] in tu["fasce"]):
				continue
			if tu.has("da") and tu["da"] and not (m >= hhmm(tu["da"])):
				continue
			if tu.has("a") and tu["a"] and not (m < hhmm(tu["a"])):
				continue
			if tu.get("finoA") != null and not (rel < dur + tu["finoA"]):
				continue
			if tu.get("ultimi") != null and not (rel >= dur - tu["ultimi"]):
				continue
			if tu.has("se") and tu["se"] and not valuta(tu["se"], a):
				continue
			var ciclo: String = tu["ciclo"]
			var c: Dictionary = a.mansione["cicli"][ciclo]
			return {"chiave": "lavoro:" + ciclo, "nome": a.mansione["nome"] + " · " + c["nome"], "morbido": true, "crea": func(): return SimComportamenti.Lavoro.new(ciclo)}
	if F["tipo"] == "conta":
		return {"chiave": "conta:" + F["id"], "nome": F["nome"], "crea": func(): return SimComportamenti.Conta.new()}
	if F["tipo"] == "aria":
		return {"chiave": "aria", "nome": "Ora d’aria", "crea": func(): return SimComportamenti.Aria.new()}
	if F["tipo"] == "pasto":
		var rit: float = 0.0 if a.turno == "A" else float(R["mensa"]["turni"]["B"]["ritardo"][F["pasto"]])
		var lav := str(a.dati.get("lavoro", ""))
		if rel >= rit and not (not a.mansione.is_empty() and (lav.contains("cuoco") or lav.contains("lavapiatti"))):
			return {"chiave": "pasto:" + F["id"], "nome": F["nome"] + " (turno " + a.turno + ")", "morbido": true, "crea": func(): return SimComportamenti.Pasto.new()}
		return {"chiave": "libero:pasto", "nome": "Tempo libero in sezione", "crea": func(): return SimComportamenti.Svago.new("pasto")}
	if F["tipo"] == "sezione":
		return {"chiave": "libero:sezione", "nome": "Socialità in sezione", "crea": func(): return SimComportamenti.Svago.new("sezione")}
	var fid: String = F["id"]
	return {"chiave": "libero:" + fid, "nome": "Tempo libero", "crea": func(): return SimComportamenti.Svago.new(fid)}


func compito_agente(a: SimPersona) -> Dictionary:
	var F := fascia
	var m := fmod(minuto(), 1440.0)
	for o in a.dati.get("orario", []):
		if o.has("fasce") and o["fasce"] and not (F["id"] in o["fasce"]):
			continue
		if o.has("da") and o["da"] and not in_fascia(m, hhmm(o["da"]), hhmm(o["a"])):
			continue
		if o.has("se") and o["se"] and not valuta(o["se"], a):
			continue
		return o["compito"]
	return a.dati["base"]


func attesa_agente(a: SimPersona) -> Dictionary:
	var c := compito_agente(a)
	match c.get("tipo"):
		"posto":
			var chiave: String = "posto:" + (c["luogo"] if c.has("luogo") else str(c["punto"]))
			return {"chiave": chiave, "nome": a.ruolo, "compito": c, "reagisce": c.get("reagisce", true), "crea": func(): return SimComportamenti.Posto.new(c)}
		"ronda":
			var nome: String = R["percorsi"][c["percorso"]]["nome"]
			return {"chiave": "ronda:" + c["percorso"], "nome": nome, "compito": c, "reagisce": c.get("reagisce", true), "crea": func(): return SimComportamenti.Ronda.new(c), "etichetta": nome.substr(0, 1).to_lower() + nome.substr(1)}
		"pausa", "pranzo":
			return {"chiave": "pausa:" + c["tipo"], "nome": "Pranzo nella sala ristoro" if c["tipo"] == "pranzo" else "Pausa nella sala ristoro", "compito": c, "reagisce": false, "crea": func(): return SimComportamenti.PausaAgente.new(c)}
		"fuori":
			return {"chiave": "fuori:%s:%s:%s" % [c["piano"], c["x"], c["y"]], "nome": c.get("nome", "Fuori scena"), "compito": c, "reagisce": false, "crea": func(): return SimComportamenti.Fuori.new(c)}
		"resta":
			return {"chiave": "resta", "nome": c.get("nome", "Resta dov'è"), "compito": c, "reagisce": c.get("reagisce", false), "crea": func(): return SimComportamenti.Resta.new(c)}
		"giro":
			return {"chiave": "giro:" + str(c.get("id", "")), "nome": c.get("nome", "Giro"), "compito": c, "reagisce": c.get("reagisce", false), "crea": func(): return SimComportamenti.Giro.new(c)}
	push_error("Sim: compito sconosciuto %s" % [c])
	return {"chiave": "resta", "nome": "Resta dov'è", "compito": {}, "reagisce": false, "crea": func(): return SimComportamenti.Resta.new({})}


## La routine che spetta ora alla persona (attesaDetenuto o attesaAgente del JS).
func attesa(a: SimPersona) -> Dictionary:
	if a.tipo == "detenuto":
		return attesa_detenuto(a)
	if a.tipo == "agente" or a.tipo == "civile":
		return attesa_agente(a)
	return {}


func aggiorna_routine(forza: bool = false) -> void:
	for a in agenti:
		if a.via or a.tipo == "visitatore":
			continue
		var att := attesa(a)
		var b := a.base()
		if b == null:
			installa(a, att)
			continue
		if b.chiave == att["chiave"]:
			continue
		if b.morbido and not b.fatto and not forza:
			if not b.stop:
				b.stop = true
				b.stop_at = t
				b.prossima = att
			else:
				b.prossima = att
			if t - b.stop_at < 60:
				continue
		installa(a, att)


# ================================================================================================ rumore, telecamere, radio

## Distanza a piedi fra il rumore e chi lo può sentire (campoSonoro + distanzaSonora del JS).
func _distanze_sonore(piano: String, x: float, y: float, raggio: float, chi: Array) -> Array:
	var id := griglia_id(piano, "agente")
	var celle := {}
	var di := []
	for a in chi:
		var k := G.libero(id, a.x, a.y, 4)
		di.append(k)
		if k >= 0:
			celle[k] = true
	var campo := G.campo_sonoro(id, x, y, raggio, celle)
	var out := []
	for i in chi.size():
		var k: int = di[i]
		out.append(campo[k] if k >= 0 and campo.has(k) else INF)
	return out


## disponibile del JS: chi può lasciare quello che fa per un rumore o una visita.
func disponibile(g: SimPersona, prio_max: int = 3, piano: Variant = null) -> bool:
	if g.tipo != "agente" or g.transito != null or g.via:
		return false
	if not g.dati.get("pattuglia", false) and not (g.dati.get("vicino", 0) and piano == g.piano):
		return false
	var top := g.top()
	var b := g.base()
	if top == null or top.prio >= prio_max:
		return false
	if b.chiave.begins_with("pausa"):
		return false
	return top.prio > 0 or b.reagisce


## rumore del JS. Restituisce l'evento: { piano, x, y, raggio, t, nome, sentito: [codici] }.
func rumore(piano: String, x: float, y: float, tipo_id: String) -> Dictionary:
	var tipo: Dictionary = R["rumori"][0]
	for r in R["rumori"]:
		if r["id"] == tipo_id:
			tipo = r
			break
	stats["rumori"] += 1
	var ev := {"piano": piano, "x": x, "y": y, "raggio": tipo["raggio"], "t": t, "nome": tipo["nome"], "sentito": []}
	eventi.append(ev)
	var dove := nome_luogo(piano, x, y)
	var cand := []
	for a in agenti:
		if a.piano == piano and a.visibile and not a.via:
			cand.append(a)
	var dd := _distanze_sonore(piano, x, y, tipo["raggio"], cand)
	var sentono := []
	for i in cand.size():
		if dd[i] <= tipo["raggio"]:
			sentono.append({"a": cand[i], "d": dd[i]})
	for o in sentono:
		ev["sentito"].append(o["a"].codice)
	# curiosità dei detenuti vicini
	for o in sentono:
		if o["a"].tipo == "detenuto" and o["d"] <= R["reazioni"]["curiosita"]["raggio"]:
			interrompi(o["a"], "curiosita", 2, SimComportamenti.Curiosita.new(ev), "curiosità")
	# c'è già qualcuno che controlla lì vicino?
	for i in indagini:
		if not i["finita"] and i["piano"] == piano and SimMat.ipot(i["x"] - x, i["y"] - y) <= R["reazioni"]["unione"]:
			i["x"] = x
			i["y"] = y
			i["ver"] += 1
			registra(tipo["nome"] + " (" + dove + "): " + i["agente"].nome + ", che stava già controllando lì vicino, si sposta sul nuovo punto.", "rumore")
			return ev
	var pattuglie := []
	for o in sentono:
		if disponibile(o["a"], 3, piano):
			pattuglie.append(o)
	_ordina_stabile(pattuglie, "d")
	pattuglie = pattuglie.slice(0, int(tipo["agenti"]))
	for o in pattuglie:
		var a: SimPersona = o["a"]
		manda(a, ev, "%s (%s): %s lo sente a %s m a piedi e va a controllare." % [tipo["nome"], dove, a.nome, SimMat.fisso(o["d"], 0)])
	if pattuglie.is_empty():
		var fissi := []
		for o in sentono:
			if o["a"].tipo == "agente":
				fissi.append(o)
		for o in fissi:
			var fa: SimPersona = o["a"]
			if not fa.top().prio:
				fa.dir = SimMat.atan2_v8(y - fa.y, x - fa.x)
		if not fissi.is_empty():
			var chi: SimPersona = fissi[0]["a"]
			var g := piu_vicino(piano, x, y)
			if g:
				manda(g, ev, "%s (%s): lo sente %s (%s), che resta al suo posto e chiama via radio %s." % [tipo["nome"], dove, chi.nome, chi.ruolo.to_lower(), g.nome])
			else:
				registra("%s (%s): lo sente %s, ma non c’è nessuna pattuglia libera da mandare." % [tipo["nome"], dove, chi.nome], "rumore")
		else:
			registra("%s (%s): nessun agente lo sente" % [tipo["nome"], dove] + (" (solo " + str(sentono.size()) + " detenuti si girano)." if not sentono.is_empty() else "."), "rumore")
	# telecamere
	var tvcc: SimPersona = null
	for a in agenti:
		if a.dati.has("base") and a.dati["base"] is Dictionary and a.dati["base"].get("telecamere", false):
			tvcc = a
			break
	var in_quadro := false
	var gid_ag := griglia_id(piano, "agente")
	for cam in piante["piani"][piano].get("telecamere", []):
		var cx: float = cam[0]
		var cy: float = cam[1]
		var d := SimMat.ipot(x - cx, y - cy)
		if d > cam[3]:
			continue
		var da: float = SimMat.atan2_v8(y - cy, x - cx) * 180 / PI - cam[2]
		da = fmod(da + 540, 360.0) - 180
		if absf(da) <= cam[4] / 2 and G.visibile(gid_ag, cx + (x - cx) * 0.05, cy + (y - cy) * 0.05, x, y):
			in_quadro = true
			break
	if in_quadro and tvcc:
		timers.append({"t": t + R["reazioni"]["telecamere"]["ritardo"], "tipo": "tvcc", "tvcc": tvcc, "piano": piano, "x": x, "y": y, "ev": ev, "dove": dove})
	return ev


func _timer_tvcc(tm: Dictionary) -> void:
	var tvcc: SimPersona = tm["tvcc"]
	var top := tvcc.top()
	if top == null or top.prio != 0 or tvcc.anim != "seduto":
		return
	for i in indagini:
		if not i["finita"] and i["piano"] == tm["piano"] and SimMat.ipot(i["x"] - tm["x"], i["y"] - tm["y"]) <= R["reazioni"]["unione"]:
			return
	var g := piu_vicino(tm["piano"], tm["x"], tm["y"])
	if g:
		manda(g, tm["ev"], "%s vede il punto del rumore sui monitor (%s) e manda %s." % [tvcc.nome, tm["dove"], g.nome])


func piu_vicino(piano: String, x: float, y: float, esclusi: Array = []) -> SimPersona:
	var best: SimPersona = null
	var bd := 1e9
	for g in agenti:
		if not disponibile(g) or g in esclusi:
			continue
		var d := lunghezza_percorso(pianifica(g, {"piano": piano, "x": x, "y": y}))
		if d < bd:
			bd = d
			best = g
	return best


func manda(g: SimPersona, ev: Dictionary, msg: String) -> bool:
	var ind := {"piano": ev["piano"], "x": ev["x"], "y": ev["y"], "ver": 0, "finita": false, "agente": g, "limite": g.dati.get("vicino", 0), "meta": false}
	if not interrompi(g, "indagine", 3, SimComportamenti.Indagine.new(ind), "controllo di un rumore"):
		return false
	indagini.append(ind)
	stats["controlli"] += 1
	registra(msg, "rumore")
	return true


## Ordina per un campo numerico tenendo l'ordine di partenza a pari valore (come Array.prototype.sort di V8).
static func _ordina_stabile(arr: Array, campo: String) -> void:
	for i in arr.size():
		arr[i]["_n"] = i
	arr.sort_custom(func(p, q): return p[campo] < q[campo] or (p[campo] == q[campo] and p["_n"] < q["_n"]))


# ================================================================================================ visite

const NOMI_VISITATORI: Array[String] = ["Sig.ra Lodi", "Sig. Caputo", "Sig.ra Ferretti", "Sig. Villa", "Sig.ra Ruggiero", "Sig. Monti", "Sig.ra Sartori", "Sig. Pagano"]


func nuova_visita() -> Dictionary:
	var F := fascia
	if F["tipo"] == "notte" or F["tipo"] == "conta":
		registra("Un visitatore si presenta fuori orario: la portineria lo rimanda indietro.", "visita")
		return {}
	var tavolo: int = posti["visite.visitatore"].find("")
	if tavolo < 0:
		registra("Un visitatore arriva ma tutti i tavoli della sala visite sono occupati: torna un’altra volta.", "visita")
		return {}
	nid_v += 1
	var id := "V" + str(nid_v)
	var v := {"id": id, "tavolo": tavolo, "stato": "attesa", "vis": null, "det": null, "agD": null, "agV": null,
		"avvisato": false, "visPronto": false, "visPerquisito": false, "visSeduto": false, "visUscito": false,
		"agDPerq": false, "detPronto": false, "detPerquisito": false, "detSeduto": false, "detPronto2": false, "detLibero": false,
		"colloquio": false, "tFine": 0.0, "chiusa": false}
	posti["visite.visitatore"][tavolo] = id
	posti["visite.detenuto"][tavolo] = id
	var p := punto("atrio.ingresso", 0)
	var a := nuova_persona({"tipo": "visitatore", "profilo": "visitatore", "codice": id, "nome": NOMI_VISITATORI[(nid_v - 1) % NOMI_VISITATORI.size()], "dati": {}, "piano": "pt", "x": p["x"], "y": p["y"]})
	a.ruolo = "Visitatore"
	v["vis"] = a
	visite.append(v)
	installa(a, {"chiave": "visita", "nome": "Visita", "crea": func(): return SimComportamenti.Visitatore.new(v)})
	registra(a.nome + " arriva all’ingresso per un colloquio.", "visita")
	stats["visite"] += 1
	return v


func assegna_visita(v: Dictionary) -> bool:
	var liberi_ag := []
	for g in agenti:
		if disponibile(g, 3) and g.stack.size() == 1:
			liberi_ag.append(g)
	if liberi_ag.size() < int(R["visite"]["agenti"]):
		if not v["avvisato"]:
			registra("Visita in attesa: non ci sono due pattuglie libere.", "visita")
			v["avvisato"] = true
		return false
	var meta := punto("controllo.agente", 0)
	var lista := []
	for g in liberi_ag:
		lista.append({"g": g, "d": lunghezza_percorso(pianifica(g, meta))})
	_ordina_stabile(lista, "d")
	var vicini := []
	for o in lista.slice(0, 2):
		vicini.append(o["g"])
	if vicini.size() < 2:
		return false
	var cand := []
	# (variante del gioco, punto 7) i colleghi di A e B in lavanderia non ricevono visite: l'agente che va a prenderli
	# scenderebbe in lavanderia, dove gioca la via 1. Con i dati veri la lista non c'è.
	var senza_visite: Array = R.get("giocatori", {}).get("colleghi_lavanderia", [])
	for d in agenti:
		if d.tipo == "detenuto" and d.transito == null and d.stack.size() == 1 and not (d.codice in senza_visite):
			var ch := d.stack[0].chiave
			if not (ch.begins_with("pasto") or ch.begins_with("conta") or ch.begins_with("notte")):
				cand.append(d)
	if cand.is_empty():
		return false
	var det: SimPersona = scegli(cand)
	var d0 := lunghezza_percorso(pianifica(vicini[0], {"piano": det.piano, "x": det.x, "y": det.y}))
	var d1 := lunghezza_percorso(pianifica(vicini[1], {"piano": det.piano, "x": det.x, "y": det.y}))
	var g1: SimPersona = vicini[0] if d0 <= d1 else vicini[1]
	var g2: SimPersona = vicini[1] if d0 <= d1 else vicini[0]
	v["det"] = det
	v["agD"] = g1
	v["agV"] = g2
	interrompi(g1, "visitaDetenuto", 4, SimComportamenti.ServizioDetenuto.new(v), "servizio visite")
	interrompi(g2, "visitaVisitatore", 4, SimComportamenti.ServizioVisitatore.new(v), "servizio visite")
	registra("Visita per %s: si attivano le due pattuglie più vicine. %s va a prendere il detenuto, %s va al controllo visitatori." % [det.nome, g1.nome, g2.nome], "visita")
	return true


func tick_visite() -> void:
	for v in visite:
		if v["chiusa"]:
			continue
		if not v["colloquio"] and v["detSeduto"] and v["visSeduto"]:
			v["colloquio"] = true
			v["tFine"] = t + R["visite"]["durata"] * spm
			registra("Inizia il colloquio di %s con %s." % [v["det"].nome, v["vis"].nome], "visita")
		if v["colloquio"] and v["stato"] != "fine" and t >= v["tFine"]:
			v["stato"] = "fine"
			registra("Finisce il colloquio di %s." % v["det"].nome, "visita")
		if v["stato"] == "fine" and v["detLibero"] and v["vis"].via:
			v["chiusa"] = true
			posti["visite.visitatore"][v["tavolo"]] = ""
			posti["visite.detenuto"][v["tavolo"]] = ""


# ================================================================================================ basket

func tick_basket() -> void:
	var B := basket
	var Gi: Array = B["giocatori"]
	var Co: Dictionary = R["cortile"]
	var campo: Array = Co["campo"]
	var cx: float = campo[0]
	var cy: float = campo[1]
	var cw: float = campo[2]
	var ch: float = campo[3]
	if Gi.is_empty():
		B["palla"] = null
		return
	if B["palla"] == null:
		B["palla"] = {"chi": Gi[0], "x": Gi[0].x, "y": Gi[0].y, "volo": null, "attacco": 0, "tenuta": 0.0}
	var pa: Dictionary = B["palla"]
	var pieno := Gi.size() >= 4
	if pa["volo"] != null:
		var vo: Dictionary = pa["volo"]
		vo["t"] += dt
		var u := minf(1.0, vo["t"] / vo["T"])
		pa["x"] = vo["da"][0] + (vo["a"][0] - vo["da"][0]) * u
		pa["y"] = vo["da"][1] + (vo["a"][1] - vo["da"][1]) * u
		if u >= 1:
			pa["volo"] = null
			if vo["tiro"]:
				if rng.caso() < 0.45 and pieno:
					B["punti"][pa["attacco"]] += 2
				var altri := []
				if pieno:
					for g in Gi:
						if g.squadra != pa["attacco"]:
							altri.append(g)
				else:
					altri = Gi.duplicate()
				pa["chi"] = scegli(altri if not altri.is_empty() else Gi)
				pa["attacco"] = pa["chi"].squadra
			else:
				pa["chi"] = vo["verso"]
			pa["tenuta"] = 0.0
	elif pa["chi"] != null and pa["chi"] in Gi:
		var chi: SimPersona = pa["chi"]
		pa["x"] = chi.x + 0.25
		pa["y"] = chi.y
		pa["tenuta"] += dt
		pa["attacco"] = chi.squadra
		var hoop: Dictionary = Co["canestri"][1 if pa["attacco"] == 0 else 0] if pieno else Co["canestri"][1]
		var dh := SimMat.ipot(hoop["x"] - chi.x, hoop["y"] - chi.y)
		if pa["tenuta"] > 1.2 + rng.caso() * 2:
			var compagni := []
			for g in Gi:
				if g != chi and (not pieno or g.squadra == pa["attacco"]):
					compagni.append(g)
			if dh < 5 or compagni.is_empty():
				pa["volo"] = {"da": [pa["x"], pa["y"]], "a": [hoop["x"], hoop["y"]], "t": 0.0, "T": 0.9, "tiro": true}
			else:
				var v: SimPersona = scegli(compagni)
				pa["volo"] = {"da": [pa["x"], pa["y"]], "a": [v.x, v.y], "t": 0.0, "T": 0.5, "tiro": false, "verso": v}
	else:
		pa["chi"] = Gi[0]
	# posizioni: ogni tanto ciascuno sceglie dove andare
	if t - B["ultimo"] < 0.7:
		return
	B["ultimo"] = t
	var att := []
	var dif := []
	for g in Gi:
		if not pieno or g.squadra == pa["attacco"]:
			att.append(g)
	if pieno:
		for g in Gi:
			if g.squadra != pa["attacco"]:
				dif.append(g)
	var hoop: Dictionary = Co["canestri"][1 if pa["attacco"] == 0 else 0] if pieno else Co["canestri"][1]
	var hx: float = hoop["x"]
	var hy: float = hoop["y"]
	for k in att.size():
		var g: SimPersona = att[k]
		if g == pa["chi"]:
			var d := SimMat.ipot(hx - g.x, hy - g.y)
			var r := maxf(2.5, d - 1.5)
			var ang := SimMat.atan2_v8(g.y - hy, g.x - hx)
			_meta(g, hx + r * SimMat.coseno(ang), hy + r * SimMat.seno(ang), cx, cy, cw, ch)
			continue
		var ang2 := (float(k) / maxi(1, att.size())) * PI - PI / 2 + (rng.caso() - 0.5) * 0.6
		var r2 := 2.5 + rng.caso() * 3.5
		var s: float = hoop["lato"]
		_meta(g, hx + s * r2 * SimMat.coseno(ang2), hy + r2 * SimMat.seno(ang2), cx, cy, cw, ch)
	for k in dif.size():
		var g: SimPersona = dif[k]
		var o: SimPersona = att[k % maxi(1, att.size())] if not att.is_empty() else g
		var ox := o.meta_x if o.ha_meta else o.x
		var oy := o.meta_y if o.ha_meta else o.y
		var d := SimMat.ipot(hx - ox, hy - oy)
		if d == 0.0:
			d = 1.0
		_meta(g, ox + (hx - ox) / d * 0.9, oy + (hy - oy) / d * 0.9, cx, cy, cw, ch)


static func _meta(g: SimPersona, x: float, y: float, cx: float, cy: float, cw: float, ch: float) -> void:
	g.ha_meta = true
	g.meta_x = maxf(cx + 0.4, minf(cx + cw - 0.4, x))
	g.meta_y = maxf(cy + 0.4, minf(cy + ch - 0.4, y))


# ================================================================================================ passo

func bloccato(a: SimPersona, dest: Dictionary) -> void:
	stats["bloccati"] += 1
	if stats["bloccati"] < 40:
		registra("%s non trova la strada verso %s (%s %s, %s)." % [a.nome, nome_luogo(dest["piano"], dest["x"], dest["y"]), dest["piano"], SimMat.fisso(dest["x"], 1), SimMat.fisso(dest["y"], 1)], "errore")


## Il pezzo iniziale del passo: orologio, orario, furgone, visite, timer. Poi i comportamenti (passo_persona per
## ognuno, nell'ordine di `agenti`), poi fine_passo(). passo() fa tutto insieme; Sim lo spezza su più fotogrammi.
func inizio_passo(passo_dt: float) -> void:
	dt = passo_dt
	t += passo_dt
	var m := fmod(minuto(), 1440.0)
	var f0 := fascia
	fascia_corrente()
	if not is_same(f0, fascia):
		registra("Inizia: " + fascia["nome"] + ".", "orario")
	if floor((t - passo_dt) / 0.5) != floor(t / 0.5) or not is_same(f0, fascia):
		aggiorna_routine()
	# furgone
	for cons in R["furgone"]["consegne"]:
		var k: String = str(giorno()) + cons[0]
		if not consegne_fatte.has(k) and m >= hhmm(cons[0]) and m < hhmm(cons[0]) + 30:
			consegne_fatte[k] = true
			scorte["furgone"] += cons[1]
			furgone["presente"] = true
			furgone["vuoto_da"] = null
			registra("Il furgone entra in baia con %d casse." % int(cons[1]), "lavoro")
	if furgone["presente"] and scorte["furgone"] <= 0:
		if furgone["vuoto_da"] == null:
			furgone["vuoto_da"] = t
		elif t - furgone["vuoto_da"] > 15:
			furgone["presente"] = false
			registra("Il furgone è vuoto e riparte.", "lavoro")
	# visite programmate
	for o in R["visite"]["programmate"]:
		var k: String = str(giorno()) + o
		if not visite_fatte.has(k) and m >= hhmm(o) and m < hhmm(o) + 10:
			visite_fatte[k] = true
			nuova_visita()
	# timer (telecamere)
	var k2 := timers.size() - 1
	while k2 >= 0:
		if k2 < timers.size() and t >= timers[k2]["t"]:
			var tm: Dictionary = timers[k2]
			timers.remove_at(k2)
			_timer_tvcc(tm)
		k2 -= 1


func passo_persona(a: SimPersona) -> void:
	if a.via:
		return
	if not a.ordini_in_attesa.is_empty() and a.transito == null:
		_applica_ordini_in_attesa(a)
	a.px_prima = a.x
	a.py_prima = a.y
	a.piano_prima = a.piano
	if a.trattenuto_fino > 0.0 and _passo_trattenuto(a):
		return
	var guardia := 0
	while not a.stack.is_empty() and guardia < 4:
		guardia += 1
		var b := a.top()
		if not b.avanza(self, a):
			break
		a.stack.pop_back()
		a.route = null
		a.tok = 0
		if b.ordine:
			ordine_finito.emit(a, b.etichetta)
		var att := {}
		if a.stack.is_empty() or b.riavvia:
			att = attesa(a)
		if not att.is_empty():
			installa(a, att)
			break
		if a.stack.is_empty():
			break


func fine_passo() -> void:
	var tenuti: Array[SimPersona] = []
	var tolti := false
	for a in agenti:
		if a.via:
			if a.via_t == 0.0:
				a.via_t = t
			if not (t - a.via_t < 1):
				tolti = true
				_per_id.erase(a.idn)
				_per_codice.erase(a.codice)
				continue
		tenuti.append(a)
	if tolti:
		agenti = tenuti
		anagrafe_cambiata.emit()
	tick_basket()
	tick_visite()
	# pulizia degli eventi vecchi
	if not eventi.is_empty() and t - eventi[0]["t"] > 6:
		eventi = eventi.filter(func(e): return t - e["t"] <= 6)
	if indagini.size() > 20:
		indagini = indagini.filter(func(i): return not i["finita"])
	var asciutto: float = R["reazioni"]["pavimentoBagnato"]
	if not bagnato.is_empty() and t - bagnato[0]["t"] > asciutto:
		bagnato = bagnato.filter(func(b): return t - b["t"] <= asciutto)


func passo(passo_dt: float) -> void:
	inizio_passo(passo_dt)
	for a in agenti:
		passo_persona(a)
	fine_passo()


func avanza(sec: float, passo_dt: float = 0.1) -> void:
	var n := int(SimMat.arrotonda(sec / passo_dt))
	for k in n:
		passo(passo_dt)


# ================================================================================================ per l'interfaccia

## categoria del JS: a che cosa serve la persona in questo momento (lavoro, pasto, aria, cella, …).
func categoria(a: SimPersona) -> String:
	var top := a.top()
	var b := a.base()
	if top == null:
		return "altro"
	if a.tipo == "visitatore":
		return "visitatore"
	if a.tipo == "agente":
		if top.nome == "indagine":
			return "indagine"
		if top.prio == 4:
			return "visita"
		if b.chiave.begins_with("pausa"):
			return "pausa"
		return "pattuglia" if b.compito.get("tipo") == "ronda" and b.compito.get("reagisce", false) else "posto"
	if a.tipo == "civile":
		return "civile"
	if top.prio == 4:
		return "visita"
	var k := b.chiave
	if k.begins_with("lavoro"):
		return "lavoro"
	if k.begins_with("pasto"):
		return "libero" if b.fatto else "pasto"
	if k == "aria":
		return "aria"
	if k == "notte" or k.begins_with("conta"):
		return "cella"
	return "libero"


func descrivi(a: SimPersona) -> Dictionary:
	var pila := []
	for b in a.stack:
		pila.append({"nome": b.etichetta if b.etichetta != "" else b.nome, "prio": b.prio, "ferma": b.stop})
	return {"nome": a.nome, "ruolo": a.ruolo, "tipo": a.tipo, "cella": a.cella.get("id"), "turno": a.turno, "gusto": a.dati.get("gusto"),
		"dove": ("sulla " + str(a.transito.link["nome"])) if a.transito != null else nome_luogo(a.piano, a.x, a.y), "piano": a.piano,
		"pila": pila, "ora": a.desc, "attivita": a.attivita, "ramo": a.ramo}


# ================================================================================================ regia

## Mette un ordine nella pila: sopra tutto se ha priorità almeno pari a quella in cima, altrimenti sotto i comportamenti
## più importanti (partirà quando finiscono). Chi è sulle scale lo riceve appena arriva.
func ordina(a: SimPersona, b: SimLivello) -> void:
	if a.transito != null:
		a.ordini_in_attesa.append(b)
		return
	_inserisci(a, b)


func _applica_ordini_in_attesa(a: SimPersona) -> void:
	var lista := a.ordini_in_attesa.duplicate()
	a.ordini_in_attesa.clear()
	for b in lista:
		_inserisci(a, b)


func _inserisci(a: SimPersona, b: SimLivello) -> void:
	if a.stack.is_empty():
		var att := attesa(a)
		if not att.is_empty():
			installa(a, att)
	var pos := a.stack.size()
	while pos > 1 and a.stack[pos - 1].prio > b.prio:
		pos -= 1
	if a.stack.is_empty():
		pos = 0
	a.stack.insert(pos, b)
	if pos == a.stack.size() - 1:
		a.route = null
		a.tok = 0


## Toglie dalla pila gli ordini con quell'etichetta (tutti gli ordini se è ""); true se ne ha tolto almeno uno.
func annulla(a: SimPersona, etichetta: String) -> bool:
	var tolto := false
	var lista := a.ordini_in_attesa.duplicate()
	for b in lista:
		if b.ordine and (etichetta == "" or b.etichetta == etichetta):
			a.ordini_in_attesa.erase(b)
			ordine_finito.emit(a, b.etichetta)
			tolto = true
	var i := a.stack.size() - 1
	while i >= 1:
		var b := a.stack[i]
		if b.ordine and (etichetta == "" or b.etichetta == etichetta):
			var in_cima := i == a.stack.size() - 1
			b.termina(self, a)
			a.stack.remove_at(i)
			if in_cima:
				a.route = null
				a.tok = 0
			ordine_finito.emit(a, b.etichetta)
			tolto = true
		i -= 1
	return tolto


# ================================================================================================ soste (Sim.trattieni)

## Quanto svelto si gira chi si ferma a parlare (verso chi gli parla, e poi indietro): ~400°/s, non di scatto.
const GIRO_SOSTA := 7.0
## Chi è seduto (o sdraiato) resta com'è: non si alza e non si gira sulla sedia.
const POSE_SOSTA_SEDUTE: Array[String] = ["seduto", "mangia_seduto", "scrivi_seduto", "sdraiato", "dorme"]
const DESC_SOSTA := "si è fermato a parlare"


## Che cosa tiene impegnata la persona, per chi la vuole fermare (trattieni): "" se è nella sua routine e si può
## fermare; se no il motivo: "assente" (fuori scena, andata via), "scale", "steso" (a terra, portato a braccia),
## "inseguimento" (l'ordine «richiamo» dello sguardo), "perquisizione", "conta", "scorta" (porta o accompagna
## qualcuno), "visita" (servizio visite, visitatori), "rumore" (controlla un rumore o si gira a guardare), "servizio"
## (un altro ordine della regia o un comportamento sopra la routine).
func impegno(a: SimPersona) -> String:
	if a == null or a.via or a.fuori_scena:
		return "assente"
	if a.transito != null or not a.ordini_in_attesa.is_empty():
		return "scale"
	if not a.visibile:
		return "assente"
	var top := a.top()
	if top == null:
		return "assente"
	if top.nome == "steso" or top.nome == "portato" or a.anim in ["a_terra", "portato"]:
		return "steso"
	if a.tipo == "visitatore" or top.nome == "accompagnato" or top.prio == 4:
		return "visita"
	if top.etichetta == "richiamo":
		return "inseguimento"
	if top.etichetta == "perquisizione":
		return "perquisizione"
	if a.carry == "persona":
		return "scorta"
	for c in top.chiamate:
		if c is SimComportamenti.Ordine and not (c as SimComportamenti.Ordine).legati.is_empty():
			return "scorta"
	if top.nome == "indagine" or top.nome == "curiosita":
		return "rumore"
	if top.prio > 0:
		return "servizio"
	if top.chiave.begins_with("conta") or top.chiave.begins_with("ronda:conta"):
		return "conta"
	return ""


## Ferma la persona dov'è per `secondi` (di simulazione), girata verso (x, y) di pianta: vedi Sim.trattieni.
## false se adesso non si può (impegno() non vuoto). Una nuova chiamata rinnova la sosta e il punto verso cui guarda.
func trattieni(a: SimPersona, x: float, y: float, secondi: float) -> bool:
	if a == null or secondi <= 0.0 or impegno(a) != "":
		return false
	if a.trattenuto_fino <= 0.0:
		a.trattenuto_dir = a.dir
		a.trattenuto_anim = a.anim
		a.trattenuto_desc = a.desc
		a.trattenuto_verso = a.dir
	a.trattenuto_fino = t + secondi
	a.trattenuto_rigira = false
	if SimMat.ipot(x - a.x, y - a.y) > 0.05:
		a.trattenuto_verso = atan2(y - a.y, x - a.x)
	return true


## La sosta finisce subito: si rigira com'era e riparte (Sim.rilascia).
func rilascia(a: SimPersona) -> void:
	if a != null and a.trattenuto_fino > 0.0:
		a.trattenuto_rigira = true


## La sosta in un passo (da passo_persona): true se la persona resta ferma. La pila non va avanti: niente percorsi
## nuovi, niente numeri casuali, le attese non scorrono, il percorso a metà resta quello. Finita la sosta si rigira
## com'era e riparte da dove era (o con il compito nuovo, se nel frattempo è cambiato l'orario). Se in cima alla pila
## arriva qualcosa di più importante (un rumore, un ordine, uno «steso», la conta) la sosta finisce subito: posa e
## attività tornano quelle di prima prima che parta il comportamento nuovo (un ordine se le segna per rimetterle).
func _passo_trattenuto(a: SimPersona) -> bool:
	if impegno(a) != "":
		_fine_sosta(a)
		return false
	var seduto := a.trattenuto_anim in POSE_SOSTA_SEDUTE
	if not a.trattenuto_rigira and t < a.trattenuto_fino - 1e-6:
		if not seduto:
			a.anim = "parla"
			_gira_sosta(a, a.trattenuto_verso)
		a.desc = DESC_SOSTA
		return true
	a.trattenuto_rigira = true
	if seduto or _gira_sosta(a, a.trattenuto_dir):
		_fine_sosta(a)
		return false
	return true


func _fine_sosta(a: SimPersona) -> void:
	if a.anim == "parla":
		a.anim = a.trattenuto_anim
	if a.desc == DESC_SOSTA:
		a.desc = a.trattenuto_desc
	a.trattenuto_fino = 0.0
	a.trattenuto_rigira = false


## Gira di un passo verso `verso` (radianti); true quando ci è arrivata.
func _gira_sosta(a: SimPersona, verso: float) -> bool:
	var diff := wrapf(verso - a.dir, -PI, PI)
	var giro := GIRO_SOSTA * dt
	if absf(diff) <= giro:
		a.dir = verso
		return true
	a.dir = wrapf(a.dir + signf(diff) * giro, -PI, PI)
	return false


## Chiude o riapre un tratto di griglia; chi stava camminando attraverso quel tratto ricalcola il percorso.
func chiudi_passaggio(piano: String, x: float, y: float, w: float, h: float, chiuso: bool, profili: Array) -> void:
	G.chiudi(piano, x, y, w, h, chiuso, profili)
	# Le strade cambiano solo con le griglie del cammino, non con quella della vista (lo sguardo la tiene allineata
	# alle porte che si aprono e si chiudono). Prima chi aveva quella porta lungo la strada, anche già passata,
	# ricalcolava la strada dal centro della sua cella, con un passetto in una direzione qualunque: il tecnico,
	# entrato in officina, per un attimo si girava verso il pannello degli attrezzi.
	if profili.all(func(pr) -> bool: return pr == "vista"):
		return
	for a in agenti:
		if a.route == null:
			continue
		for leg in a.route.legs:
			if leg.tipo == "c" and leg.piano == piano and _attraversa(leg.pts, x - 0.4, y - 0.4, w + 0.8, h + 0.8):
				a.tok = 0
				break


static func _attraversa(p: PackedFloat64Array, rx: float, ry: float, rw: float, rh: float) -> bool:
	for k in range(2, p.size(), 2):
		var x0 := p[k - 2]
		var y0 := p[k - 1]
		var x1 := p[k]
		var y1 := p[k + 1]
		var n := int(ceil(SimMat.ipot(x1 - x0, y1 - y0) / 0.1)) + 1
		for s in range(n + 1):
			var x := x0 + (x1 - x0) * s / n
			var y := y0 + (y1 - y0) * s / n
			if x >= rx and x <= rx + rw and y >= ry and y <= ry + rh:
				return true
	return false


## Il punto di arrivo di un passo «vai» di un ordine: un luogo di routine.json ("ristoro.frigo", con "posto": k),
## [x, y] sul piano della persona (o "piano" nel passo), [piano, x, y, dir], { piano, x, y, dir } o { persona: id }.
func risolvi_meta(v: Variant, a: SimPersona, p: Dictionary = {}) -> Dictionary:
	if v is String:
		if R["luoghi"].has(v):
			return punto(v, int(p.get("posto", 0)))
		return {}
	if v is Array:
		if v.size() >= 3 and v[0] is String:
			return {"piano": v[0], "x": float(v[1]), "y": float(v[2]), "dir": v[3] if v.size() > 3 else null}
		if v.size() >= 2:
			return {"piano": p.get("piano", a.piano), "x": float(v[0]), "y": float(v[1]), "dir": p.get("dir")}
	if v is Dictionary:
		if v.has("persona"):
			var chi := persona_id(int(v["persona"]))
			if chi:
				return {"piano": chi.piano, "x": chi.x, "y": chi.y, "dir": null}
			return {}
		if v.has("x"):
			return {"piano": v.get("piano", a.piano), "x": float(v["x"]), "y": float(v["y"]), "dir": v.get("dir")}
	return {}


## Le opzioni di cammino di un passo d'ordine: "velocita" ("passo", "corsa", "ronda", "scorta"… o m/s), "anim", "via".
func opz_ordine(p: Dictionary) -> Dictionary:
	var opz := {}
	var v: Variant = p.get("velocita", "passo")
	if v is String:
		opz["vel"] = float(R["velocita"].get(v, R["velocita"]["passo"]))
		if v == "corsa":
			opz["anim"] = "corre"
	else:
		opz["vel"] = float(v)
	if p.has("anim"):
		opz["anim"] = p["anim"]
	if p.has("via"):
		opz["via"] = p["via"]
	return opz


## Il prossimo istante (minuti dalla mezzanotte del primo giorno) in cui l'orologio segna "HH:MM".
func minuto_prossimo(s: String) -> float:
	var m := minuto()
	var x := floorf(m / 1440.0) * 1440.0 + hhmm(s)
	if x < m:
		x += 1440.0
	return x


## Gira la persona: verso un angolo di pianta (gradi), un punto [x, y] o una persona { persona: id }.
func gira_verso(a: SimPersona, g: Variant) -> void:
	if g is float or g is int:
		a.dir = rad(float(g))
	elif g is Array and g.size() >= 2:
		a.dir = SimMat.atan2_v8(float(g[1]) - a.y, float(g[0]) - a.x)
	elif g is Dictionary and g.has("persona"):
		var chi := persona_id(int(g["persona"]))
		if chi:
			a.dir = SimMat.atan2_v8(chi.y - a.y, chi.x - a.x)


## Sposta di colpo la persona: { piano, x, y, dir } (dir in gradi).
func colloca(a: SimPersona, c: Dictionary) -> void:
	a.piano = c.get("piano", a.piano)
	a.x = float(c["x"])
	a.y = float(c["y"])
	if c.has("dir"):
		a.dir = rad(float(c["dir"]))
	a.route = null
	a.tok = 0
	a.transito = null
	a.visibile = not a.fuori_scena
