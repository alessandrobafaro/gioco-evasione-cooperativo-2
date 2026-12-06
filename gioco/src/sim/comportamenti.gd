class_name SimComportamenti
extends RefCounted
## I comportamenti di detenuti, agenti e visitatori: uno per ogni funzione generatrice di strumenti/routine/motore.js,
## nello stesso ordine e con lo stesso nome. Come leggerli (vedi SimCompito):
##   - ogni `pc` è un punto da cui il generatore JS ripartiva dopo uno `yield`;
##   - `return chiama(X.new(...), n)` è `yield* x(...)` e poi si riprende da `n` (il valore restituito è in `ricevuto`);
##   - `return resta(n)` è `yield`;  `return fine(v)` è `return v`;
##   - i `match pc` cadono da un caso al successivo con `pc = n` + `continue` dentro un `while true`.
## In fondo ci sono i comportamenti nuovi del gioco: Fuori, Resta, Steso, Ordine (la regia), Portato, Accompagnato.
## Per cambiare una routine di solito basta routine.json; qui si tocca solo per un comportamento nuovo.

const RESTA := SimCompito.RESTA
const FINE := SimCompito.FINE
const CHIAMA := SimCompito.CHIAMA


## Se un ciclo viene interrotto a metà, quello che la persona aveva preso torna dove stava.
static func restituisci(M: SimMotore, a: SimPersona) -> void:
	if a.preso != "":
		M.scorte[a.preso] = M.scorte.get(a.preso, 0) + a.carico
		a.preso = ""
		a.carico = 0
	a.carry = ""


static func dest(piano: String, x: float, y: float, dir: Variant = null) -> Dictionary:
	return {"piano": piano, "x": x, "y": y, "dir": dir}


static func attivita_aperta(M: SimMotore, att: Dictionary, chiave: String, a: SimPersona) -> bool:
	if not (chiave in att["fasce"]):
		return false
	var m := fmod(M.minuto(), 1440.0)
	if att.get("a") and m >= M.hhmm(att["a"]):
		return false
	if att.get("soloPiano") and a.cella.get("piano") != att["soloPiano"]:
		return false
	if att.get("aperto") == "spesino":
		var aperto := false
		for x in M.agenti:
			if x.dati.get("lavoro") == "spesino" and not x.stack.is_empty() and x.stack[0].chiave == "lavoro:spaccio":
				aperto = true
				break
		if not aperto:
			return false
	return true


## Sceglie un'attività pesata per gusto (svago e aria del JS). `ripeti` = quanto pesa rifare l'ultima.
static func scegli_attivita(M: SimMotore, a: SimPersona, elenco: Array, ultima: String, ripeti: float) -> Dictionary:
	var pesi: Array[float] = []
	var somma := 0.0
	for x in elenco:
		var gusto: float = x.get("gusti", {}).get(a.dati.get("gusto", ""), 0)
		var p: float = x["peso"] * (gusto if gusto else 1.0) * (ripeti if x["id"] == ultima else 1.0)
		pesi.append(p)
	for p in pesi:
		somma += p
	var r := M.caso() * somma
	var att: Dictionary = elenco[0]
	for k in elenco.size():
		r -= pesi[k]
		if r <= 0:
			att = elenco[k]
			break
	return att


# ================================================================================================ di base

## aspetta(sec, ferma): true se il tempo è passato, false se `ferma` è diventata vera prima.
class Aspetta extends SimCompito:
	var t := 0.0
	var ferma: Callable

	func _init(sec: float, f: Callable = Callable()) -> void:
		t = sec
		ferma = f

	func passo(M: SimMotore, _a: SimPersona, _b: SimLivello) -> int:
		if t > 0:
			if ferma.is_valid() and ferma.call():
				return fine(false)
			t -= M.dt
			return RESTA
		return fine(true)


## vai(dest, opz): cammina fino a dest; ricalcola il percorso se nel frattempo un'altra azione l'ha spostato.
## opz: finche (Callable), via (Array di collegamenti), vel (m/s), anim.
class Vai extends SimCompito:
	var d: Dictionary
	var opz: Dictionary
	var tok := 0
	var falliti := 0

	func _init(dest_: Dictionary, opz_: Dictionary = {}) -> void:
		d = dest_
		opz = opz_

	func passo(M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		if tok == 0:
			tok = M.nuovo_tok()
		var finche: Callable = opz.get("finche", Callable())
		if finche.is_valid() and not finche.call():
			return fine(false)
		if a.tok != tok:
			a.tok = tok
			a.route = M.pianifica(a, d, opz)
			if a.route == null:
				falliti += 1
				a.tok = 0
				a.anim = "fermo"
				if falliti == 1:
					M.bloccato(a, d)
				if falliti > 4:
					return fine(false)
				return chiama(Aspetta.new(1.5), 0)
		var v: float = opz.get("vel", 0.0)
		a.vel = v if v else float(M.R["velocita"]["passo"])
		var an: String = opz.get("anim", "")
		a.anim = an if an != "" else "cammina"
		if M.muovi(a, M.dt):
			a.route = null
			a.anim = "fermo"
			if d.get("dir") != null:
				a.dir = SimMotore.rad(d["dir"])
			return fine(true)
		return RESTA


## segui(chi, opz): segue un'altra persona (anche se cambia piano) finché opz.finche resta vera.
## opz: dist (1,2 m), finche, arrivo (finisce appena è vicino), vel.
class Segui extends SimCompito:
	var chi: SimPersona
	var opz: Dictionary
	var dist := 1.2
	var tok := 0
	var meta: Dictionary = {}
	var t0 := -9.0

	func _init(chi_: SimPersona, opz_: Dictionary = {}) -> void:
		chi = chi_
		opz = opz_
		var d: float = opz.get("dist", 0.0)
		dist = d if d else 1.2

	func passo(M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		var finche: Callable = opz.get("finche", Callable())
		if finche.is_valid() and not finche.call():
			return fine(true)
		if not chi.visibile and chi.transito == null and chi.via:
			return fine(false)
		var vicino := chi.transito == null and chi.piano == a.piano and SimMat.ipot(chi.x - a.x, chi.y - a.y) < dist
		if vicino:
			a.anim = "fermo"
			a.dir = SimMat.atan2_v8(chi.y - a.y, chi.x - a.x)
			a.route = null
			a.tok = 0
			if opz.get("arrivo", false):
				return fine(true)
			return RESTA
		var nm: Dictionary
		if chi.transito != null:
			var e: Array = chi.transito.link["piani"][chi.transito.a]
			nm = {"piano": chi.transito.a, "x": e[0], "y": e[1]}
		else:
			nm = {"piano": chi.piano, "x": chi.x, "y": chi.y}
		if meta.is_empty() or a.tok != tok or meta["piano"] != nm["piano"] or SimMat.ipot(meta["x"] - nm["x"], meta["y"] - nm["y"]) > 1.5 or M.t - t0 > 3:
			meta = nm
			t0 = M.t
			tok = M.nuovo_tok()
			a.tok = tok
			a.route = M.pianifica(a, meta, opz)
			if a.route == null:
				return chiama(Aspetta.new(1), 0)
		var v: float = opz.get("vel", 0.0)
		a.vel = v if v else float(M.R["velocita"]["passo"])
		a.anim = "cammina"
		M.muovi(a, M.dt)
		return RESTA


# ================================================================================================ interprete dei passi

## eseguiPassi(passi, ctx): mansioni, tempo libero, ora d'aria. Restituisce null, "stop", "tempo" o "salta".
## Un passo con «sempre» (solo nei dati della variante: il tempo libero del gioco) si fa anche se il tempo è finito o la
## routine sta cambiando, e se non trova posto («salta») si passa al successivo: chi ha preso il caffè al distributore
## va comunque a buttare il bicchierino nel cestino.
class EseguiPassi extends SimCompito:
	var passi: Array
	var ctx: Dictionary
	var i := 0

	func _init(passi_: Array, ctx_: Dictionary) -> void:
		passi = passi_
		ctx = ctx_

	func passo(M: SimMotore, a: SimPersona, b: SimLivello) -> int:
		if pc == 1:
			if ricevuto and not (ricevuto == "salta" and passi[i].get("sempre", false)):
				return fine(ricevuto)
			i += 1
			pc = 0
		while i < passi.size():
			var p: Dictionary = passi[i]
			var sempre: bool = p.get("sempre", false)
			if b.stop and a.preso == "" and not sempre:
				return fine("stop")
			var f: float = ctx.get("fine", 0.0)
			if f and M.t >= f and a.preso == "" and not sempre:
				return fine("tempo")
			if p.has("ramo"):
				var r: Dictionary = {}
				for x in p["ramo"]:
					if not x.get("se") or M.valuta(x["se"], a):
						r = x
						break
				if not r.is_empty():
					a.ramo = r["nome"]
					return chiama(EseguiPassi.new(r["passi"], ctx), 1)
				i += 1
				continue
			if p.has("percorso"):
				return chiama(Percorri.new(p, ctx), 1)
			return chiama(EseguiPasso.new(p, ctx), 1)
		return fine(null)


## percorri(p, ctx): un giro di tappe a velocità ridotta (pulizie, passeggio); con p.bagna lascia il pavimento bagnato.
class Percorri extends SimCompito:
	var p: Dictionary
	var ctx: Dictionary
	var perc: Dictionary
	var giri := 1
	var vel := 1.3
	var i0 := 0
	var g := 0
	var n := 0
	var ux := 0.0
	var uy := 0.0

	func _init(p_: Dictionary, ctx_: Dictionary) -> void:
		p = p_
		ctx = ctx_

	func passo(M: SimMotore, a: SimPersona, b: SimLivello) -> int:
		if pc == 0:
			var id: String = a.settore if p["percorso"] == "settore" else p["percorso"]
			perc = M.R["percorsi"][id]
			giri = int(SimMat.arrotonda(M.rnd(p["giri"]))) if p.get("giri") else 1
			var nv: String = p.get("velocita", "")
			vel = M.R["velocita"][nv if nv != "" else "passo"]
			a.desc = M.testo(p.get("fai")) + ((" (" + perc["nome"] + ")") if p["percorso"] == "settore" else "")
			var bd := 1e9
			var tappe: Array = perc["tappe"]
			for k in tappe.size():
				var t: Array = tappe[k]
				var d := (0.0 if t[0] == a.piano else 50.0) + SimMat.ipot(t[1] - a.x, t[2] - a.y)
				if d < bd:
					bd = d
					i0 = k
			g = 0
			n = 0
			pc = 2
		elif pc == 1:
			if not ricevuto and b.stop:
				return fine("stop")
			n += 1
			pc = 2
		var tappe: Array = perc["tappe"]
		while g < giri:
			if n < tappe.size():
				if b.stop:
					return fine("stop")
				var f: float = ctx.get("fine", 0.0)
				if f and M.t >= f:
					return fine("tempo")
				var t: Array = tappe[(i0 + n) % tappe.size()]
				ux = a.x
				uy = a.y
				var bagna: bool = p.get("bagna", false)
				var fin := func() -> bool:
					if bagna and SimMat.ipot(a.x - ux, a.y - uy) > 0.5:
						ux = a.x
						uy = a.y
						M.bagnato.append({"piano": a.piano, "x": a.x, "y": a.y, "t": M.t})
					return not b.stop
				return chiama(Vai.new(SimComportamenti.dest(t[0], t[1], t[2]), {"vel": vel, "anim": "straccio" if bagna else "cammina", "finche": fin}), 1)
			n = 0
			g += 1
		return fine(null)


## eseguiPasso(p, ctx): va in un luogo (prenotando un posto, facendo la fila se serve), fa la cosa, prende e mette scorte.
class EseguiPasso extends SimCompito:
	var p: Dictionary
	var ctx: Dictionary
	var id := ""
	var slot := -1
	var d: Dictionary = {}
	var in_coda := false
	var coda: Array = []
	var cliente: Dictionary = {}
	var L: Dictionary = {}
	var pazienza := 0.0
	var limite := 0.0
	var fine_cliente := 0.0

	func _init(p_: Dictionary, ctx_: Dictionary) -> void:
		p = p_
		ctx = ctx_

	func _vicino(a: SimPersona) -> bool:
		if a.piano != L["piano"]:
			return false
		for q in L["punti"]:
			if SimMat.ipot(q[0] - a.x, q[1] - a.y) < 3:
				return true
		return false

	func _vel(M: SimMotore, a: SimPersona) -> float:
		if p.get("velocita"):        # solo nei dati della variante (il passeggio del tempo libero, a passo di ronda)
			return M.R["velocita"][p["velocita"]]
		return M.R["velocita"]["carico"] if a.carry == "cassa" or a.carry == "carrello" else M.R["velocita"]["passo"]

	## Come si prenota il posto: «caso» (un posto libero a caso), «gruppo» e «intorno» (solo nei dati della variante:
	## vicino a chi c'è già, a caso nei dintorni; vedi SimMotore.prenota) o il più vicino.
	func _modo() -> String:
		if p.get("caso"):
			return "caso"
		if p.get("gruppo"):
			return "gruppo"
		return "intorno" if p.get("intorno") else "vicino"

	func passo(M: SimMotore, a: SimPersona, b: SimLivello) -> int:
		while true:
			match pc:
				0:
					id = p.get("vai", "")
					if id == "cella.letto":
						var l: Array = a.cella["letti"][int(a.dati["letto"])]
						d = SimComportamenti.dest(a.cella["piano"], l[0], l[1], l[2])
						pc = 10
						continue
					L = M.R["luoghi"][id]
					if not _vicino(a):
						var q0: Array = L["punti"][0]
						var bd := 1e9
						for q in L["punti"]:
							var dq := SimMat.ipot(q[0] - a.x, q[1] - a.y)
							if dq < bd:
								bd = dq
								q0 = q
						a.desc = M.testo(p.get("fai"))
						return chiama(Vai.new(SimComportamenti.dest(L["piano"], q0[0], q0[1]), {"via": p.get("via"), "vel": _vel(M, a), "finche": func() -> bool: return not _vicino(a)}), 1)
					pc = 1
				1:
					slot = M.prenota(id, a, _modo())
					if slot < 0 and p.get("coda"):
						if not M.code.has(id):
							M.code[id] = []
						coda = M.code[id]
						coda.append(a)
						in_coda = true
						pazienza = M.t + 60
						pc = 2
					else:
						pc = 4
				2:
					var f: float = ctx.get("fine", 0.0)
					if b.stop or M.t > pazienza or (f and M.t > f + 20):
						return fine("stop")
					var pos := coda.find(a)
					if pos == 0:
						slot = M.prenota(id, a)
						if slot >= 0:
							coda.remove_at(coda.find(a))
							in_coda = false
							pc = 4
							continue
					var q := M.punto(p["coda"], pos)
					a.desc = "aspetta il suo turno: " + M.R["luoghi"][id]["nome"]
					if SimMat.ipot(q["x"] - a.x, q["y"] - a.y) > 0.15 or q["piano"] != a.piano:
						var cd := coda
						var luogo := id
						return chiama(Vai.new(q, {"finche": func() -> bool: return cd.find(a) == pos and not (pos == 0 and M.liberi(luogo) > 0)}), 2)
					a.anim = "fermo"
					if q["dir"] != null:
						a.dir = SimMotore.rad(q["dir"])
					return resta(2)
				4:
					limite = M.t + 20
					pc = 5
				5:
					if slot < 0 and M.t < limite and not b.stop:
						a.desc = "aspetta che si liberi: " + M.R["luoghi"][id]["nome"]
						a.anim = "fermo"
						return chiama(Aspetta.new(0.5), 6)
					pc = 7
				6:
					slot = M.prenota(id, a, _modo())
					pc = 5
				7:
					if slot < 0:
						return fine("salta")
					d = M.punto(id, slot)
					pc = 10
				10:
					a.desc = M.testo(p.get("fai"))
					return chiama(Vai.new(d, {"via": p.get("via"), "vel": _vel(M, a)}), 11)
				11:
					if not ricevuto:
						return fine("salta")
					pc = 12 if p.get("prendi") else 13
				12:
					var pr: String = p["prendi"]
					var salta := false
					if M.scorte.get(pr, 0) <= 0:
						if p.get("seVuoto") == "salta":
							salta = true
						else:
							a.desc = "aspetta: " + M.testo(p.get("fai"))
							a.anim = "fermo"
							if b.stop:
								return fine("stop")
							return resta(12)
					if not salta:
						var qn: float = p.get("quanti", 0)
						var nn: float = minf(qn if qn else 1.0, M.scorte[pr])
						M.scorte[pr] -= nn
						a.preso = pr
						a.carico = nn
					pc = 13
				13:
					if p.get("prendiTutto"):
						var pt: String = p["prendiTutto"]
						a.carico = M.scorte[pt]
						M.scorte[pt] = 0
						a.preso = pt
					if p.get("porta"):
						a.carry = p["porta"]
					a.desc = M.testo(p.get("fai"))
					if p.get("anim"):
						a.anim = p["anim"]
					elif id.contains("sedie") or id.contains("posti") or id.contains("panche") or id.ends_with("banco") or id.contains("sedia") or id.contains("letto"):
						a.anim = "sdraiato" if id == "cella.letto" else "seduto"
					else:
						a.anim = "lavora"
					if id == "mensa.carrello" or id == "spaccio.banco":
						a.anim = "fermo"
					if p.get("cliente"):
						cliente = {"a": a, "servito": false}
						M.clienti.append(cliente)
						M.scorte["clienti"] = M.clienti.size()
						fine_cliente = M.t + 45
						pc = 14
					else:
						pc = 15
				14:
					if not cliente["servito"] and M.t < fine_cliente and not b.stop:
						a.desc = "aspetta al banco dello spaccio"
						return resta(14)
					a.desc = "paga e se ne va" if cliente["servito"] else "si stanca di aspettare"
					pc = 15
				15:
					var durata: float
					var ferma := Callable()
					var resto: bool = p.get("durata") is String and p["durata"] == "resto"
					if resto:
						var f: float = ctx.get("fine", 0.0)
						durata = maxf(2, (f if f else M.t + 20) - M.t)
						ferma = func() -> bool: return b.stop
					else:
						durata = M.rnd(p["durata"])
					if p.has("anim_da_solo"):
						# (solo nei dati della variante) la posa cambia con la compagnia: chi chiacchiera in piedi da solo
						# si guarda intorno finché non arriva qualcuno nel suo gruppo di posti
						var luogo := id
						var k := slot
						ferma = func() -> bool:
							a.anim = p["anim"] if M.compagni(luogo, k) > 0 else p["anim_da_solo"]
							return resto and b.stop
						ferma.call()
					return chiama(Aspetta.new(durata, ferma), 16)
				16:
					pc = 17 if p.get("metti") else 18
				17:
					var mt: String = p["metti"]
					if M.scorte.get(mt, 0) >= M.capienza.get(mt, 1e9):
						a.desc = "aspetta che si liberi posto: " + M.testo(p.get("fai"))
						a.anim = "fermo"
						return resta(17)
					M.scorte[mt] = M.scorte.get(mt, 0) + (a.carico if a.preso != "" else 1)
					if mt == "piattiPuliti":
						M.stats["piattiLavati"] += a.carico if a.carico else 1
					if mt == "deposito" or mt == "viveri":
						M.stats["casse"] += a.carico if a.preso != "" else 1
					a.preso = ""
					a.carico = 0
					pc = 18
				18:
					if p.get("mettiTutto"):
						var mt2: String = p["mettiTutto"]
						M.scorte[mt2] = M.scorte.get(mt2, 0) + (a.carico if a.carico else 0)
						a.preso = ""
						a.carico = 0
					if p.get("posa"):
						a.carry = ""
						if not p.get("metti") and not p.get("mettiTutto"):
							a.preso = ""
					if p.get("servi"):
						for c in M.clienti:
							if not c["servito"]:
								c["servito"] = true
								break
					return fine(null)
		return FINE

	func chiudi(M: SimMotore, a: SimPersona) -> void:
		if slot >= 0:
			M.libera(id, slot, a)
			slot = -1
		if not cliente.is_empty():
			var k := M.clienti.find(cliente)
			if k >= 0:
				M.clienti.remove_at(k)
			M.scorte["clienti"] = M.clienti.size()
			cliente = {}
		if in_coda:
			var k := coda.find(a)
			if k >= 0:
				coda.remove_at(k)
			in_coda = false


# ================================================================================================ routine dei detenuti

class Notte extends SimCompito:
	func passo(_M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		match pc:
			0:
				var l: Array = a.cella["letti"][int(a.dati["letto"])]
				a.desc = "torna in cella"
				return chiama(Vai.new(SimComportamenti.dest(a.cella["piano"], l[0], l[1], l[2])), 1)
			1:
				a.desc = "dorme"
				a.anim = "sdraiato"
		return resta(2)


class Conta extends SimCompito:
	func passo(_M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		match pc:
			0:
				var p: Array = a.cella["inPiedi"][int(a.dati["letto"])]
				a.desc = "rientra in cella per la conta"
				return chiama(Vai.new(SimComportamenti.dest(a.cella["piano"], p[0], p[1], p[2])), 1)
			1:
				a.desc = "in piedi accanto al blindo, aspetta la conta"
				a.anim = "fermo"
		return resta(2)


## svago(chiave): tempo libero, un'attività dopo l'altra finché la routine non cambia.
class Svago extends SimCompito:
	var chiave := ""
	var ultima := ""

	func _init(c: String) -> void:
		chiave = c

	func passo(M: SimMotore, a: SimPersona, b: SimLivello) -> int:
		if pc == 1:
			a.attivita = ""
			return chiama(Aspetta.new(M.rnd(0.5, 2)), 0)
		if b.stop:
			return fine()
		var elenco := []
		for x in M.R["tempoLibero"]:
			if SimComportamenti.attivita_aperta(M, x, chiave, a):
				elenco.append(x)
		if elenco.is_empty():
			a.desc = "resta in cella"
			return chiama(EseguiPasso.new({"vai": "cella.letto", "fai": "resta in cella", "durata": [20, 30]}, {}), 0)
		var att: Dictionary = SimComportamenti.scegli_attivita(M, a, elenco, ultima, 0.25)
		ultima = att["id"]
		a.attivita = att["nome"]
		var ctx := {"fine": M.t + M.rnd(att["minuti"]) * M.spm}
		return chiama(EseguiPassi.new(att["passi"], ctx), 1)


## lavoro(ciclo): ripete il ciclo della mansione; a fine turno, se ha qualcosa in mano, fa il passo di chiusura.
class Lavoro extends SimCompito:
	var ciclo_id := ""
	var ciclo: Dictionary
	var primo := true
	var entrato := false

	func _init(c: String) -> void:
		ciclo_id = c

	func passo(M: SimMotore, a: SimPersona, b: SimLivello) -> int:
		while true:
			match pc:
				0:
					ciclo = a.mansione["cicli"][ciclo_id]
					entrato = true
					pc = 1
				1:
					if b.stop:
						pc = 5
						continue
					var passi := []
					for p in ciclo["passi"]:
						if not p.get("inizioTurno", false) or primo:
							passi.append(p)
					primo = false
					return chiama(EseguiPassi.new(passi, {}), 2)
				2:
					if ricevuto == "stop":
						pc = 5
						continue
					if ricevuto == "salta":
						SimComportamenti.restituisci(M, a)
						return chiama(Aspetta.new(1), 3)
					return resta(1)
				3:
					return resta(1)
				5:
					if ciclo.has("fine") and a.carry != "":
						b.stop = false
						return chiama(EseguiPasso.new(ciclo["fine"], {}), 6)
					return fine()
				_:
					return fine()
		return FINE

	func chiudi(M: SimMotore, a: SimPersona) -> void:
		if entrato:
			SimComportamenti.restituisci(M, a)


## pasto + pastoInMensa: fila, piatto, sgabello, vassoio sul carrello, poi tempo libero in sezione.
class Pasto extends SimCompito:
	var F: Dictionary
	var punti: Array
	var in_coda := false
	var k := -1
	var in_posto := false

	func _esci_coda(M: SimMotore, a: SimPersona) -> void:
		var i := M.coda_mensa.find(a)
		if i >= 0:
			M.coda_mensa.remove_at(i)
		in_coda = false

	func passo(M: SimMotore, a: SimPersona, b: SimLivello) -> int:
		while true:
			match pc:
				0:
					F = M.fascia
					punti = M.R["luoghi"]["mensa.coda"]["punti"]
					a.desc = "va in mensa per la " + F["pasto"]
					return chiama(Vai.new(SimComportamenti.dest("pt", 11.8, 15.9)), 1)
				1:
					M.coda_mensa.append(a)
					in_coda = true
					pc = 2
				2:
					var i := M.coda_mensa.find(a)
					var q: Array = punti[mini(i, punti.size() - 1)]
					var dq := SimMat.ipot(q[0] - a.x, q[1] - a.y)
					var pronto: bool = i == 0 and M.scorte["banco"] > 0 and M.liberi("mensa.posti") > 0
					if pronto and dq < 0.2:
						pc = 3
						continue
					var fermo := dq <= 0.2
					if i > 0:
						a.desc = "in fila per la " + F["pasto"] + " (" + str(i + 1) + "°)"
					elif not fermo:
						a.desc = "arriva in testa alla fila"
					elif M.scorte["banco"] <= 0:
						a.desc = "in testa alla fila: aspetta il piatto"
					else:
						a.desc = "in testa alla fila: aspetta che si liberi uno sgabello"
					if dq > 0.15:
						var cm := M.coda_mensa
						return chiama(Vai.new(SimComportamenti.dest("pt", q[0], q[1], q[2]), {"finche": func() -> bool: return cm.find(a) == i}), 2)
					a.anim = "fermo"
					a.dir = SimMotore.rad(90)
					return resta(2)
				3:
					a.desc = "prende il piatto dal banco"
					a.dir = SimMotore.rad(90)
					return chiama(Aspetta.new(0.8), 4)
				4:
					M.scorte["banco"] -= 1
					M.stats["piattiServiti"] += 1
					a.carry = "vassoio"
					_esci_coda(M, a)
					k = M.prenota("mensa.posti", a)
					in_posto = true
					if k >= 0:
						a.desc = "cerca posto"
						return chiama(Vai.new(M.punto("mensa.posti", k)), 5)
					pc = 7
				5:
					a.desc = "mangia"
					a.anim = "seduto"
					return chiama(Aspetta.new(M.rnd(M.R["mensa"]["mangiare"][F["pasto"]])), 7)
				7:
					M.libera("mensa.posti", k, a)
					in_posto = false
					a.desc = "riporta il vassoio sul carrello"
					return chiama(Vai.new(M.punto("mensa.carrello", 0)), 8)
				8:
					return chiama(Aspetta.new(0.8), 9)
				9:
					a.carry = ""
					M.scorte["carrello"] += 1
					b.fatto = true
					return chiama(Svago.new("pasto"), 10)
				_:
					return fine()
		return FINE

	func chiudi(M: SimMotore, a: SimPersona) -> void:
		if in_coda:
			_esci_coda(M, a)
		if in_posto:
			M.libera("mensa.posti", k, a)
			in_posto = false
		if a.carry == "vassoio":
			a.carry = ""
			M.scorte["carrello"] += 1


# ================================================================================================ ora d'aria

class Aria extends SimCompito:
	var ultima := ""

	func passo(M: SimMotore, a: SimPersona, b: SimLivello) -> int:
		if pc == 0:
			a.desc = "esce in cortile"
			return chiama(Vai.new(M.punto("cortile.ingresso", 0)), 1)
		if pc == 2:
			a.attivita = ""
			return chiama(Aspetta.new(M.rnd(0.5, 1.5)), 1)
		if b.stop:
			return fine()
		var elenco := []
		for x in M.R["aria"]:
			if x["id"] != "basket" or M.basket["giocatori"].size() < x["max"]:
				elenco.append(x)
		var att: Dictionary = SimComportamenti.scegli_attivita(M, a, elenco, ultima, 0.2)
		ultima = att["id"]
		a.attivita = att["nome"]
		var ctx := {"fine": M.t + M.rnd(att["minuti"]) * M.spm}
		if att["id"] == "basket":
			return chiama(Basket.new(ctx), 2)
		return chiama(EseguiPassi.new(att["passi"], ctx), 2)


## basket(ctx): in campo ci si muove in linea retta verso il punto scelto da tick_basket, senza percorsi.
## Difetto del JS, riportato com'è: se la strada per il campo non c'è (porta del cortile chiusa) la persona entra in
## partita lo stesso e attraversa i muri per raggiungere il suo punto. Con M.correzioni rinuncia alla partita.
class Basket extends SimCompito:
	var ctx: Dictionary
	var in_campo := false

	func _init(ctx_: Dictionary) -> void:
		ctx = ctx_

	func passo(M: SimMotore, a: SimPersona, b: SimLivello) -> int:
		var B: Dictionary = M.basket
		if pc == 0:
			var campo: Array = M.R["cortile"]["campo"]
			a.desc = "va al campo da basket"
			var x: float = campo[0] + 1 + M.caso() * (campo[2] - 2)
			var y: float = campo[1] + 0.8 + M.caso() * (campo[3] - 1.6)
			return chiama(Vai.new(SimComportamenti.dest("pt", x, y)), 1)
		if pc == 1:
			if M.correzioni and not ricevuto:
				return fine()
			B["giocatori"].append(a)
			a.squadra = B["prossimo"] % 2
			B["prossimo"] += 1
			a.ha_meta = false
			in_campo = true
			pc = 2
		if not b.stop and M.t < ctx["fine"]:
			var n: int = B["giocatori"].size()
			a.desc = ("gioca a basket (" + str(ceili(n / 2.0)) + " contro " + str(n / 2) + ")") if n >= 4 else "tira a canestro"
			a.anim = "basket"
			if a.ha_meta:
				var dx := a.meta_x - a.x
				var dy := a.meta_y - a.y
				var d := SimMat.ipot(dx, dy)
				var s: float = M.R["velocita"]["gioco"] * M.dt
				if d > 0.05:
					a.dir = SimMat.atan2_v8(dy, dx)
					if d <= s:
						a.x = a.meta_x
						a.y = a.meta_y
					else:
						a.x += dx / d * s
						a.y += dy / d * s
			return RESTA
		return fine()

	func chiudi(M: SimMotore, a: SimPersona) -> void:
		if not in_campo:
			return
		var B: Dictionary = M.basket
		var k: int = B["giocatori"].find(a)
		if k >= 0:
			B["giocatori"].remove_at(k)
		if B["palla"] != null and B["palla"]["chi"] == a:
			B["palla"]["chi"] = B["giocatori"][0] if not B["giocatori"].is_empty() else null
		a.ha_meta = false
		in_campo = false


# ================================================================================================ routine degli agenti

## posto(c): va al suo posto e ci resta (seduto, o in piedi a scrutare dalle altane).
class Posto extends SimCompito:
	var c: Dictionary
	var d0 := 0.0
	var punto: Dictionary = {}
	var arrivo := Vector3.INF       # dove si è fermato davvero (x, y, indice del piano): il punto può cadere su un ostacolo

	func _init(c_: Dictionary) -> void:
		c = c_

	func passo(M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		if pc == 0:
			var p := M.punto_compito(c)
			punto = p
			d0 = p["dir"] if p["dir"] != null else 0.0
			a.desc = "va al suo posto: " + _nome(M)
			return chiama(Vai.new(p), 1)
		# correzione del gioco: chi è stato portato via dal suo posto da un ordine della regia (un richiamo dello
		# sguardo, una perquisizione) ci torna. Nel motore JS un posto fisso non si muoveva mai da lì.
		if pc == 2 and M.correzioni and not punto.is_empty() and a.transito == null \
				and (SimMotore.ORDINE.get(a.piano, -1) != int(arrivo.z) or SimMat.ipot(a.x - arrivo.x, a.y - arrivo.y) > 0.6):
			a.desc = "torna al suo posto: " + _nome(M)
			return chiama(Vai.new(punto), 1)
		if pc == 1:
			arrivo = Vector3(a.x, a.y, SimMotore.ORDINE.get(a.piano, -1))
			a.anim = "guarda" if c.get("scruta", false) else "seduto"
			if c.has("anim"):
				a.anim = c["anim"]
			if c.get("fai"):
				a.desc = c["fai"]
			elif c.get("telecamere", false):
				a.desc = "guarda i monitor delle telecamere"
			elif c.get("scruta", false):
				a.desc = "scruta i tetti e il cortile"
			else:
				a.desc = "al suo posto: " + _nome(M)
			pc = 2
		if c.get("scruta", false):
			a.dir = SimMotore.rad(d0 + 55 * SimMat.seno(M.t / 4))
		return RESTA

	func _nome(M: SimMotore) -> String:
		return M.R["luoghi"][c["luogo"]]["nome"] if c.has("luogo") else str(c.get("nome", "posto"))


## ronda(c): un giro di tappe in loop; a certe tappe si ferma e guarda in una direzione.
## Nella variante del gioco (SimVariante, punti 9 e 10), con dati che le routine non hanno, in più:
##  - una tappa può avere un sesto numero, l'ampiezza: durante la sosta lo sguardo spazia di tanti gradi a destra e a
##    sinistra della direzione, in posa «guarda» (anim «guarda_in_giro», vedi Scruta);
##  - il percorso può avere «affacci»: dopo la sosta della tappa `dopo` va davanti alla porta di una stanza («fuori»),
##    fa un passo sulla soglia, guarda dentro `durata` secondi con lo sguardo che oscilla di `osc` gradi e torna davanti
##    alla porta; poi la tappa seguente. La porta la apre e la richiude il gioco (porte.gd: chi sta nel vano la tiene
##    aperta). b.affaccio è l'id della porta da quando arriva davanti a quando ci torna. Un'interruzione (un rumore, un
##    ordine, un inseguimento) lo porta via: al ritorno, se era già sulla soglia, salta il resto dell'affaccio; se ci stava
##    andando, ci va.
class Ronda extends SimCompito:
	const VEL_SOGLIA := 0.8       # m/s: il passo sulla soglia e indietro, più piano della ronda (1,1)
	var c: Dictionary
	var perc: Dictionary
	var T: Array
	var i := 0
	var af: Array = []            # gli affacci dopo la tappa i
	var j := 0

	func _init(c_: Dictionary) -> void:
		c = c_

	func passo(M: SimMotore, a: SimPersona, b: SimLivello) -> int:
		while true:
			match pc:
				0:
					perc = M.R["percorsi"][c["percorso"]]
					T = perc["tappe"]
					var bd := 1e9
					for k in T.size():
						var t: Array = T[k]
						var d := (0.0 if t[0] == a.piano else 80.0) + SimMat.ipot(t[1] - a.x, t[2] - a.y)
						if d < bd:
							bd = d
							i = k
					b.tappa = i
					pc = 1
				1:
					var t: Array = T[i]
					a.desc = perc["nome"] + ": verso la tappa " + str(i + 1) + " di " + str(T.size()) + " (" + M.nome_luogo(t[0], t[1], t[2]) + ")"
					return chiama(Vai.new(SimComportamenti.dest(t[0], t[1], t[2]), {"vel": M.R["velocita"]["ronda"]}), 2)
				2:
					var t: Array = T[i]
					pc = 3
					if t.size() > 3 and t[3]:
						a.desc = perc["nome"] + ": sosta e controlla (" + M.nome_luogo(t[0], t[1], t[2]) + ")"
						a.anim = "guarda"
						if t.size() > 4 and t[4] != null:
							a.dir = SimMotore.rad(t[4])
						if t.size() > 5 and t[5]:
							a.anim = "guarda_in_giro"
							return chiama(Scruta.new(t[3], t[4] if t[4] != null else rad_to_deg(a.dir), t[5], 19.0), 3)
						return chiama(Aspetta.new(t[3]), 3)
				3:
					af = []
					j = 0
					for f in perc.get("affacci", []):
						if int(f["dopo"]) == i:
							af.append(f)
					pc = 4
				4:
					if j >= af.size():
						b.affaccio = ""
						i = (i + 1) % T.size()
						b.tappa = i
						pc = 1
						continue
					var f: Dictionary = af[j]
					a.desc = perc["nome"] + ": va a guardare in " + M.nome_luogo(f["piano"], f["soglia"][0], f["soglia"][1])
					b.affaccio = ""
					return chiama(Vai.new(SimComportamenti.dest(f["piano"], f["fuori"][0], f["fuori"][1]), {"vel": M.R["velocita"]["ronda"]}), 5)
				5:
					var f: Dictionary = af[j]
					b.affaccio = f["porta"]
					a.desc = perc["nome"] + ": apre la porta e si affaccia (" + M.nome_luogo(f["piano"], f["soglia"][0], f["soglia"][1]) + ")"
					return chiama(Vai.new(SimComportamenti.dest(f["piano"], f["soglia"][0], f["soglia"][1], f["dir"]), {"vel": VEL_SOGLIA}), 6)
				6:
					var f: Dictionary = af[j]
					a.anim = "guarda_in_giro"
					a.desc = perc["nome"] + ": guarda dentro (" + M.nome_luogo(f["piano"], f["soglia"][0], f["soglia"][1]) + ")"
					return chiama(Scruta.new(f["durata"], f["dir"], f["osc"], f["durata"]), 7)
				7:
					if ricevuto == false:
						# un'interruzione l'ha portato via dalla soglia: il resto dell'affaccio si salta
						j += 1
						pc = 4
						continue
					var f: Dictionary = af[j]
					a.desc = perc["nome"] + ": torna indietro e riprende il giro"
					return chiama(Vai.new(SimComportamenti.dest(f["piano"], f["fuori"][0], f["fuori"][1]), {"vel": VEL_SOGLIA}), 8)
				8:
					j += 1
					pc = 4
		return FINE


## scruta(sec, d0, ampiezza, periodo): fermo per sec secondi, lo sguardo che va e viene fra d0 − ampiezza e d0 + ampiezza
## (gradi; comincia da d0 e va verso + ampiezza) con un'oscillazione ogni `periodo` secondi. Finisce prima, con false,
## se qualcosa lo ha portato via da lì (più di 40 cm o un altro piano: un ordine, un inseguimento); se no true.
class Scruta extends SimCompito:
	var t := 0.0
	var d0 := 0.0
	var amp := 0.0
	var periodo := 1.0
	var trascorso := 0.0
	var piano := ""
	var x := 0.0
	var y := 0.0

	func _init(sec: float, d0_: float, amp_: float, periodo_: float) -> void:
		t = sec
		d0 = d0_
		amp = amp_
		periodo = maxf(periodo_, 0.5)

	func passo(M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		if pc == 0:
			piano = a.piano
			x = a.x
			y = a.y
			pc = 1
		if a.piano != piano or SimMat.ipot(a.x - x, a.y - y) > 0.4:
			return fine(false)
		if t <= 0:
			return fine(true)
		a.dir = SimMotore.rad(d0 + amp * SimMat.seno(TAU * trascorso / periodo))
		t -= M.dt
		trascorso += M.dt
		return RESTA


## soste(passi): pausa e pranzo, soste una dopo l'altra; l'ultima dura finché non finisce la finestra d'orario.
## Difetto delle routine originali, riportato com'è: un gruppo annidato (i bagni, con prob) finisce con «in pausa» per
## sempre, così chi passa dai bagni non arriva mai al caffè. Con M.correzioni il gruppo annidato torna al chiamante.
class Soste extends SimCompito:
	var passi: Array
	var annidata := false
	var i := 0
	var q: Dictionary = {}
	var k := -1
	var attivo := false

	func _init(p: Array, ann: bool = false) -> void:
		passi = p
		annidata = ann

	func passo(M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		while true:
			match pc:
				0:
					while i < passi.size():
						var p: Dictionary = passi[i]
						var ultima := i == passi.size() - 1
						if p.get("prob") != null and M.caso() * 100 >= p["prob"]:
							i += 1
							continue
						if p.has("passi"):
							return chiama(Soste.new(p["passi"], true), 5)
						if p.has("tra"):
							var l := []
							for o in p["tra"]:
								if M.liberi(o["luogo"]) > 0:
									l.append(o)
							var s = M.scegli(l)
							q = s if s != null else p["tra"][0]
						else:
							q = p
						k = M.prenota(q["luogo"], a)
						if k < 0 and not ultima:
							i += 1
							continue
						attivo = true
						a.desc = "va: " + M.R["luoghi"][q["luogo"]]["nome"]
						return chiama(Vai.new(M.punto(q["luogo"], maxi(0, k))), 1)
					if annidata and M.correzioni:
						return fine()
					a.desc = "in pausa"
					a.anim = "fermo"
					return resta(9)
				1:
					a.desc = q["fai"]
					a.anim = q.get("anim", "fermo")
					if q.get("durata"):
						return chiama(Aspetta.new(M.rnd(q["durata"])), 2)
					return resta(3)
				2:
					M.libera(q["luogo"], k, a)
					attivo = false
					i += 1
					pc = 0
				3:
					return resta(3)
				5:
					i += 1
					pc = 0
				_:
					return resta(9)
		return FINE

	func chiudi(M: SimMotore, a: SimPersona) -> void:
		if attivo:
			M.libera(q["luogo"], k, a)
			attivo = false


class PausaAgente extends SimCompito:
	var c: Dictionary

	func _init(c_: Dictionary) -> void:
		c = c_

	func passo(M: SimMotore, _a: SimPersona, _b: SimLivello) -> int:
		if pc == 0:
			var lista: Array = (M.R["pranzo"] if c["tipo"] == "pranzo" else M.R["pausa"])["passi"]
			return chiama(Soste.new(lista), 1)
		return fine()


# ================================================================================================ interruzioni

class Curiosita extends SimCompito:
	var ev: Dictionary

	func _init(e: Dictionary) -> void:
		ev = e

	func passo(M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		if pc == 0:
			a.dir = SimMat.atan2_v8(ev["y"] - a.y, ev["x"] - a.x)
			a.anim = "guarda"
			a.desc = "si gira verso il rumore"
			return chiama(Aspetta.new(M.rnd(M.R["reazioni"]["curiosita"]["secondi"])), 1)
		return fine()


## indagine(ind): un agente va sul punto del rumore, ispeziona qualche punto attorno e torna a quello che faceva.
## Se nel frattempo arriva un altro rumore lì vicino (ind.ver cambia) ricomincia dal punto nuovo; chi ha un limite
## (l'agente dell'isolamento) si ferma a quella distanza dal posto e guarda.
class Indagine extends SimCompito:
	var ind: Dictionary
	var x0 := 0.0
	var y0 := 0.0
	var ver := 0
	var n := 0
	var spostato := false

	func _init(i_: Dictionary) -> void:
		ind = i_

	func _lontano(a: SimPersona) -> bool:
		return ind["limite"] and SimMat.ipot(a.x - x0, a.y - y0) >= ind["limite"]

	func passo(M: SimMotore, a: SimPersona, b: SimLivello) -> int:
		var I: Dictionary = M.R["reazioni"]["ispezione"]
		while true:
			match pc:
				0:
					x0 = a.x
					y0 = a.y
					pc = 1
				1:
					ver = ind["ver"]
					a.desc = "ha sentito un rumore: va a controllare (" + M.nome_luogo(ind["piano"], ind["x"], ind["y"]) + ")"
					var vc := ver
					return chiama(Vai.new(SimComportamenti.dest(ind["piano"], ind["x"], ind["y"]), {"vel": M.R["velocita"][I["velocita"]], "anim": "corre", "finche": func() -> bool: return ind["ver"] == vc and not _lontano(a)}), 2)
				2:
					if ind["ver"] != ver:
						pc = 1
						continue
					if _lontano(a):
						a.anim = "guarda"
						a.dir = SimMat.atan2_v8(ind["y"] - a.y, ind["x"] - a.x)
						a.desc = "si ferma a metà strada e guarda verso il rumore"
						return chiama(Aspetta.new(M.rnd(I["sosta"]) * 2), 3)
					if not ricevuto:
						pc = 9
						continue
					spostato = false
					n = 0
					pc = 4
				3:
					ind["meta"] = true
					pc = 9
				4:
					if n < I["punti"] and not spostato:
						var gi := M.griglia_id(ind["piano"], "agente")
						var q: Dictionary = {}
						var tent := 0
						while tent < 12 and q.is_empty():
							var ang := M.caso() * PI * 2
							var r: float = 0.8 + M.caso() * (I["raggio"] - 0.8)
							var x: float = ind["x"] + SimMat.coseno(ang) * r
							var y: float = ind["y"] + SimMat.seno(ang) * r
							var kc := M.G.libero(gi, x, y, 0)
							if kc >= 0 and M.G.visibile(gi, ind["x"], ind["y"], x, y):
								q = SimComportamenti.dest(ind["piano"], x, y)
							tent += 1
						a.desc = "ispeziona la zona del rumore"
						if not q.is_empty():
							var vc2 := ver
							return chiama(Vai.new(q, {"vel": M.R["velocita"]["passo"], "finche": func() -> bool: return ind["ver"] == vc2}), 5)
						pc = 5
						continue
					if not spostato:
						pc = 9
					else:
						pc = 1
				5:
					if ind["ver"] != ver:
						spostato = true
						pc = 1
						continue
					a.anim = "guarda"
					a.dir = M.caso() * PI * 2
					return chiama(Aspetta.new(M.rnd(I["sosta"])), 6)
				6:
					if ind["ver"] != ver:
						spostato = true
					n += 1
					pc = 4
				9:
					ind["finita"] = true
					var sotto: SimLivello = a.stack[a.stack.size() - 2] if a.stack.size() >= 2 else null
					if ind["meta"]:
						M.registra(a.nome + " si ferma a metà strada, guarda e torna indietro: non lascia il posto scoperto.", "rumore")
					else:
						M.registra(a.nome + ": niente di strano, riprende " + ("«" + sotto.etichetta + "»" if sotto else "il suo giro") + ".", "rumore")
					return fine()
		return FINE


# ================================================================================================ visite

class Visitatore extends SimCompito:
	var v: Dictionary
	var k0 := -1

	func _init(v_: Dictionary) -> void:
		v = v_

	func passo(M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		while true:
			match pc:
				0:
					k0 = M.prenota("atrio.attesa", a)
					a.desc = "entra e aspetta sulla panca dell’atrio"
					return chiama(Vai.new(M.punto("atrio.attesa", maxi(0, k0))), 1)
				1:
					a.anim = "seduto"
					pc = 2
				2:
					if v["agV"] == null:
						a.desc = "aspetta che arrivino gli agenti"
						return chiama(Aspetta.new(2.5, func() -> bool: return v["agV"] != null), 3)
					pc = 4
				3:
					if not ricevuto:
						pc = 4
						continue
					M.assegna_visita(v)
					pc = 2
				4:
					if v["stato"] != "controllo":
						a.desc = "aspetta l’agente al controllo"
						return resta(4)
					M.libera("atrio.attesa", k0, a)
					a.desc = "lascia borsa e telefono nell’armadietto"
					return chiama(Vai.new(M.punto("controllo.armadietti", 0)), 5)
				5:
					return chiama(Aspetta.new(4), 6)
				6:
					a.desc = "passa il metal detector"
					return chiama(Vai.new(M.punto("controllo.metal", 0)), 7)
				7:
					return chiama(Aspetta.new(2.5), 8)
				8:
					a.desc = "si fa perquisire"
					return chiama(Vai.new(M.punto("controllo.visitatore", 0)), 9)
				9:
					v["visPronto"] = true
					a.anim = "perquisito"
					pc = 10
				10:
					if not v["visPerquisito"]:
						return resta(10)
					a.desc = "va al tavolo " + str(v["tavolo"] + 1) + " della sala visite"
					return chiama(Vai.new(M.punto("visite.visitatore", v["tavolo"])), 11)
				11:
					a.anim = "seduto"
					v["visSeduto"] = true
					pc = 12
				12:
					if v["stato"] != "fine":
						a.desc = ("colloquio con " + v["det"].nome) if v["colloquio"] else "aspetta il detenuto al tavolo"
						a.anim = "seduto"
						return resta(12)
					a.desc = "esce"
					return chiama(Vai.new(M.punto("controllo.visitatore", 0)), 13)
				13:
					v["visUscito"] = true
					return chiama(Vai.new(M.punto("atrio.ingresso", 0)), 14)
				14:
					M.rimuovi(a)
					M.registra(a.nome + " è uscito.", "visita")
					return resta(15)
				_:
					return resta(15)
		return FINE


class ServizioVisitatore extends SimCompito:
	var v: Dictionary

	func _init(v_: Dictionary) -> void:
		v = v_

	func passo(M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		while true:
			match pc:
				0:
					a.desc = "chiamato per una visita: va al controllo visitatori"
					return chiama(Vai.new(M.punto("controllo.agente", 0), {"vel": M.R["velocita"]["passo"]}), 1)
				1:
					v["stato"] = "controllo"
					pc = 2
				2:
					if not v["visPronto"]:
						a.desc = "aspetta il visitatore al metal detector"
						a.anim = "fermo"
						return resta(2)
					a.desc = "perquisisce il visitatore"
					a.anim = "perquisisce"
					var vis: SimPersona = v["vis"]
					a.dir = SimMat.atan2_v8(vis.y - a.y, vis.x - a.x)
					return chiama(Aspetta.new(5), 3)
				3:
					v["visPerquisito"] = true
					a.desc = "accompagna il visitatore al tavolo"
					return chiama(Segui.new(v["vis"], {"finche": func() -> bool: return not v["visSeduto"], "dist": 1.4}), 4)
				4:
					a.desc = "sorveglia il colloquio dalla porta dei visitatori"
					return chiama(Vai.new(M.punto("visite.porta", 0)), 5)
				5:
					if v["stato"] != "fine":
						a.anim = "guarda"
						return resta(5)
					a.desc = "riaccompagna il visitatore all’uscita"
					return chiama(Segui.new(v["vis"], {"finche": func() -> bool: return not v["visUscito"] and v["vis"].visibile, "dist": 1.4}), 6)
				6:
					M.registra(a.nome + " ha accompagnato fuori il visitatore e torna alla ronda.", "visita")
					return fine()
		return FINE


class ServizioDetenuto extends SimCompito:
	var v: Dictionary
	var d: SimPersona

	func _init(v_: Dictionary) -> void:
		v = v_

	func passo(M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		while true:
			match pc:
				0:
					d = v["det"]
					a.desc = "va a prendere " + d.nome + " per il colloquio"
					pc = 1
				1:
					return chiama(Segui.new(d, {"dist": 1.6, "arrivo": true, "vel": M.R["velocita"]["passo"]}), 2)
				2:
					var top := d.top()
					if d.transito != null or (top and top.prio >= 4):
						return resta(1)
					M.interrompi(d, "colloquio", 4, Colloquio.new(v), "colloquio con un visitatore")
					M.registra(a.nome + " prende " + d.nome + " (" + M.nome_luogo(d.piano, d.x, d.y) + ") e lo porta in perquisizione.", "visita")
					a.desc = "scorta " + d.nome + " alla perquisizione"
					return chiama(Vai.new(M.punto("perquisizione.agente", 0), {"vel": M.R["velocita"]["scorta"]}), 3)
				3:
					v["agDPerq"] = true
					pc = 4
				4:
					if not v["detPronto"]:
						a.desc = "aspetta che " + d.nome + " arrivi in perquisizione"
						a.anim = "fermo"
						return resta(4)
					a.desc = "perquisisce " + d.nome
					a.anim = "perquisisce"
					a.dir = SimMotore.rad(270)
					return chiama(Aspetta.new(8), 5)
				5:
					v["detPerquisito"] = true
					a.desc = "sorveglia il colloquio dalla scrivania"
					return chiama(Vai.new(M.punto("visite.scrivania", 0)), 6)
				6:
					a.anim = "seduto"
					pc = 7
				7:
					if v["stato"] != "fine":
						return resta(7)
					a.desc = "riporta " + d.nome + " in perquisizione"
					return chiama(Vai.new(M.punto("perquisizione.agente", 0)), 8)
				8:
					if not v["detPronto2"]:
						a.anim = "fermo"
						return resta(8)
					a.desc = "perquisisce " + d.nome + " all’uscita dal colloquio"
					a.anim = "perquisisce"
					return chiama(Aspetta.new(6), 9)
				9:
					v["detLibero"] = true
					M.registra(a.nome + " ha finito la perquisizione di uscita e torna alla ronda.", "visita")
					return fine()
		return FINE


## colloquio + colloquioScortato: il detenuto segue l'agente, viene perquisito, va al tavolo e poi torna. Scortato,
## cammina con il profilo degli agenti (i cancelli li apre l'agente); alla fine riparte la sua routine (riavvia).
class Colloquio extends SimCompito:
	var v: Dictionary
	var entrato := false

	func _init(v_: Dictionary) -> void:
		v = v_

	func passo(M: SimMotore, a: SimPersona, b: SimLivello) -> int:
		while true:
			match pc:
				0:
					SimComportamenti.restituisci(M, a)
					b.riavvia = true
					a.profilo = "agente"
					entrato = true
					a.desc = "segue " + v["agD"].nome + " verso la sala visite"
					return chiama(Segui.new(v["agD"], {"finche": func() -> bool: return not v["agDPerq"], "dist": 1.1, "vel": M.R["velocita"]["scorta"]}), 1)
				1:
					a.desc = "entra in perquisizione"
					return chiama(Vai.new(M.punto("perquisizione.detenuto", 0)), 2)
				2:
					v["detPronto"] = true
					a.anim = "perquisito"
					a.desc = "braccia aperte, viene perquisito"
					pc = 3
				3:
					if not v["detPerquisito"]:
						return resta(3)
					a.desc = "passa in sala visite"
					return chiama(Vai.new(M.punto("visite.detenuto", v["tavolo"])), 4)
				4:
					v["detSeduto"] = true
					a.anim = "seduto"
					pc = 5
				5:
					if v["stato"] != "fine":
						a.desc = ("colloquio con " + v["vis"].nome) if v["colloquio"] else "aspetta il visitatore al tavolo"
						a.anim = "seduto"
						return resta(5)
					a.desc = "torna in perquisizione"
					return chiama(Vai.new(M.punto("perquisizione.detenuto", 0)), 6)
				6:
					v["detPronto2"] = true
					a.anim = "perquisito"
					a.desc = "perquisizione di uscita"
					pc = 7
				7:
					if not v["detLibero"]:
						return resta(7)
					a.desc = "riprende la sua giornata"
					a.route = null
					a.tok = 0
					return fine()
		return FINE

	func chiudi(_M: SimMotore, a: SimPersona) -> void:
		if entrato:
			a.profilo = "detenuto"
			entrato = false


# ================================================================================================ nuovi (gioco)

## Compito «fuori»: la persona va al punto e sparisce (fuori scena). Se un ordine la fa ricomparire, finito l'ordine
## ci torna e sparisce di nuovo. Quando la routine cambia ricompare dov'è.
class Fuori extends SimCompito:
	var c: Dictionary

	func _init(c_: Dictionary) -> void:
		c = c_

	func passo(_M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		while true:
			match pc:
				0:
					if a.fuori_scena:
						pc = 2
						continue
					a.desc = c.get("fai", "se ne va")
					return chiama(Vai.new(SimComportamenti.dest(c["piano"], c["x"], c["y"])), 1)
				1:
					a.fuori_scena = true
					a.visibile = false
					a.anim = "fermo"
					pc = 2
				2:
					if not a.fuori_scena:
						pc = 0
						continue
					a.desc = c.get("desc", "fuori scena")
					return RESTA
		return FINE

	func chiudi(_M: SimMotore, a: SimPersona) -> void:
		if a.fuori_scena:
			a.fuori_scena = false
			a.visibile = a.transito == null


## Compito «giro»: un giro di soste in loop, ognuna in un luogo con fai, durata e posa (medico, capo d'arte).
## c.passi = [{ luogo, fai, durata: [min, max], anim, caso }]; il posto si prenota come per le mansioni.
class Giro extends SimCompito:
	var c: Dictionary
	var i := 0
	var k := -1
	var luogo := ""

	func _init(c_: Dictionary) -> void:
		c = c_

	func passo(M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		while true:
			match pc:
				0:
					var p: Dictionary = c["passi"][i % c["passi"].size()]
					luogo = p["luogo"]
					k = M.prenota(luogo, a, "caso" if p.get("caso", false) else "vicino")
					a.desc = "va: " + M.R["luoghi"][luogo]["nome"]
					return chiama(Vai.new(M.punto(luogo, maxi(0, k))), 1)
				1:
					var p: Dictionary = c["passi"][i % c["passi"].size()]
					a.anim = p.get("anim", "fermo")
					a.desc = M.testo(p.get("fai", ""))
					return chiama(Aspetta.new(M.rnd(p.get("durata", [5, 10]))), 2)
				_:
					M.libera(luogo, k, a)
					k = -1
					i += 1
					pc = 0
		return FINE

	func chiudi(M: SimMotore, a: SimPersona) -> void:
		if k >= 0:
			M.libera(luogo, k, a)
			k = -1


## Compito «resta»: (va al punto, se c'è) e resta lì, con la posa data.
class Resta extends SimCompito:
	var c: Dictionary

	func _init(c_: Dictionary) -> void:
		c = c_

	func passo(_M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		if pc == 0:
			pc = 1
			if c.has("punto"):
				var p: Array = c["punto"]
				return chiama(Vai.new(SimComportamenti.dest(p[0], p[1], p[2], p[3] if p.size() > 3 else null)), 1)
		if pc == 1:
			a.anim = c.get("anim", "fermo")
			a.desc = c.get("fai", "")
			pc = 2
		return RESTA


## Steso: a terra, privo di sensi, per `secondi` (o finché la regia non lo rialza, se secondi <= 0).
class Steso extends SimCompito:
	var t := 0.0
	var finito := false

	func _init(sec: float) -> void:
		t = sec

	func passo(M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		if pc == 0:
			pc = 1
			a.route = null
			a.tok = 0
			a.carry = ""
		if finito:
			a.anim = "fermo"
			return fine()
		a.anim = "a_terra"
		a.desc = "a terra, privo di sensi"
		if t > 0:
			t -= M.dt
			if t <= 0:
				a.anim = "fermo"
				return fine()
		return RESTA


## Portato a braccia: segue la posizione di chi lo porta finché non viene lasciato.
class Portato extends SimCompito:
	var capo: SimPersona
	var lasciato := false
	var posa_dopo := "fermo"

	func _init(c: SimPersona) -> void:
		capo = c

	func passo(_M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		if lasciato or capo.via:
			a.transito = null
			a.anim = posa_dopo
			a.visibile = not a.fuori_scena
			return fine()
		a.route = null
		a.piano = capo.piano
		a.x = capo.x
		a.y = capo.y
		a.dir = capo.dir
		a.transito = capo.transito
		a.transito_t = capo.transito_t
		a.visibile = capo.visibile
		a.anim = "portato"
		a.desc = "portato a braccia da " + capo.nome
		return RESTA

	func chiudi(_M: SimMotore, a: SimPersona) -> void:
		a.transito = null


## Accompagnato: segue chi lo accompagna (a 1 m) finché non viene lasciato.
class Accompagnato extends SimCompito:
	var capo: SimPersona
	var lasciato := false

	func _init(c: SimPersona) -> void:
		capo = c

	func passo(_M: SimMotore, a: SimPersona, _b: SimLivello) -> int:
		if pc == 0:
			a.desc = "accompagnato da " + capo.nome
			return chiama(Segui.new(capo, {"dist": 1.0, "finche": func() -> bool: return not lasciato}), 1)
		return fine()


## Un ordine della regia: una sequenza di passi-dati (vedi sim.gd, «ordina»).
class Ordine extends SimCompito:
	var passi: Array
	var i := 0
	var legati := {}          # idn → SimCompito (Portato o Accompagnato) delle persone portate o accompagnate
	var desc_prima := ""      # finito l'ordine si rimettono testo e posa di prima
	var anim_prima := ""

	func _init(p: Array) -> void:
		passi = p

	func passo(M: SimMotore, a: SimPersona, b: SimLivello) -> int:
		if pc == 0:
			pc = 1
			desc_prima = a.desc
			anim_prima = a.anim
			if a.fuori_scena:
				a.fuori_scena = false
				a.visibile = a.transito == null
		while i < passi.size():
			var p: Dictionary = passi[i]
			i += 1
			if p.has("desc"):
				a.desc = p["desc"]
			if p.has("vai"):
				var d := M.risolvi_meta(p["vai"], a, p)
				if d.is_empty():
					M.registra("Ordine «%s» per %s: non capisco dove andare (%s)." % [b.etichetta, a.nome, p["vai"]], "errore")
					continue
				return chiama(Vai.new(d, M.opz_ordine(p)), 1)
			if p.has("aspetta"):
				return chiama(Aspetta.new(float(p["aspetta"])), 1)
			if p.has("fino"):
				return chiama(AspettaFino.new(M.minuto_prossimo(p["fino"])), 1)
			if p.has("posa"):
				a.anim = p["posa"]
				if p.has("secondi"):
					return chiama(Aspetta.new(float(p["secondi"])), 1)
				continue
			if p.has("guarda"):
				M.gira_verso(a, p["guarda"])
				continue
			if p.has("segui") or p.has("raggiungi"):
				var chi := M.persona_id(int(p.get("segui", p.get("raggiungi"))))
				if chi == null:
					continue
				var opz := M.opz_ordine(p)
				opz["dist"] = float(p.get("distanza", 1.2))
				opz["arrivo"] = p.has("raggiungi")
				var fino_t: float = M.t + float(p["secondi"]) if p.has("secondi") else INF
				opz["finche"] = func() -> bool: return M.t < fino_t
				return chiama(Segui.new(chi, opz), 1)
			if p.has("porta") or p.has("accompagna"):
				var chi := M.persona_id(int(p.get("porta", p.get("accompagna"))))
				if chi == null or chi == a:
					continue
				var c: SimCompito = Portato.new(a) if p.has("porta") else Accompagnato.new(a)
				var lb := SimLivello.new(c)
				lb.nome = "portato" if p.has("porta") else "accompagnato"
				lb.etichetta = lb.nome
				lb.chiave = lb.nome
				lb.prio = 10
				lb.reagisce = false
				M.ordina(chi, lb)
				legati[chi.idn] = c
				if p.has("porta"):
					a.carry = "persona"
				continue
			if p.has("lascia"):
				_lascia(a, int(p["lascia"]) if not (p["lascia"] is String) else -1, p.get("posa_dopo", "fermo"))
				continue
			if p.has("sparisci"):
				a.fuori_scena = true
				a.visibile = false
				continue
			if p.has("riappari"):
				a.fuori_scena = false
				a.visibile = a.transito == null
				continue
			if p.has("colloca"):
				M.colloca(a, p["colloca"])
				continue
			if p.has("tieni"):
				a.carry = str(p["tieni"])
				continue
			if p.has("segnale"):
				M.ordine_segnale.emit(a, b.etichetta, str(p["segnale"]))
				continue
			if p.has("registro"):
				M.registra(str(p["registro"]), str(p.get("tipo", "regia")))
				continue
		_lascia(a, -1, "fermo")
		return fine()

	func _lascia(a: SimPersona, idn: int, posa: String) -> void:
		for k in legati.keys():
			if idn >= 0 and k != idn:
				continue
			var c: SimCompito = legati[k]
			if c is Portato:
				c.lasciato = true
				c.posa_dopo = posa
			elif c is Accompagnato:
				c.lasciato = true
			legati.erase(k)
		if legati.is_empty() and a.carry == "persona":
			a.carry = ""

	func chiudi(_M: SimMotore, a: SimPersona) -> void:
		_lascia(a, -1, "fermo")
		if pc != 0:
			a.desc = desc_prima
			a.anim = anim_prima


## Aspetta finché il tempo della simulazione non arriva a un certo minuto (assoluto, dalla mezzanotte del primo giorno).
class AspettaFino extends SimCompito:
	var m := 0.0

	func _init(minuto_: float) -> void:
		m = minuto_

	func passo(M: SimMotore, _a: SimPersona, _b: SimLivello) -> int:
		if M.minuto() >= m:
			return fine(true)
		return RESTA
