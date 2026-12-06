extends Node
## Lavagna (Gioco.lavagna) — la lavagna dei turni nel box agenti (REGOLE.md, «Gli oggetti che servono a giocare»).
## Vive in Partita/Regole su ogni computer (l'interagibile è di tutti); i conti li fa solo il server.
##
## DOVE: l'arredo «box_lavagna_turni» (modello R2_LavagnaTurni) sulla parete est del box agenti, al piano terra. Il box
##   è chiuso (porta a badge): la lavagna si legge da fuori, dal vetro sul lato sud del box (nel nodo est), entro
##   Regole.LAVAGNA_RAGGIO metri; il vetro non ferma lo sguardo, i muri sì (la linea di vista di Gioco.interazioni).
## «Leggi la lavagna» (E, tenuto Regole.LAVAGNA_SECONDI): il server scrive la lavagna DI ADESSO dai dati veri della
##   simulazione (Sim.ronde) e la manda solo a chi l'ha letta (&"lavagna", pannello del HUD src/ui/hud/lavagna_turni.gd).
##   Per ogni pattuglia: chi è, il suo giro, in che stanze guarda dentro, ogni quanto passa (la durata di un giro,
##   calcolata sulle strade vere della simulazione: tappe, soste, affacci, scale), dove sta adesso e che cosa fa, e i
##   prossimi passaggi nei punti chiave (gli affacci e le soste) con l'ora prevista, fino al prossimo cambio d'orario.
##   In fondo il presidio della mensa, chi sta in cortile all'ora d'aria e chi fa le conte.
##   Quello che la lavagna NON dice (lo dice il rapporto, REGOLE.md): le pause degli agenti e il cambio del portiere a
##   pranzo (sono cose della via 1, che la lavagna non deve rendere più facile per caso): lì scrive solo «fuori dal
##   giro», senza orari; la pattuglia del sotterraneo (ESCLUSI) non c'è, perché la via 1 la manda alla baia di carico.
## IL RISCHIO: chi tiene premuto per leggere, e per Regole.LAVAGNA_SOSPETTO_SECONDI dopo se resta entro
##   Regole.LAVAGNA_SOSPETTO_METRI da dove l'ha letta, «sta sbirciando nel box»: rimprovero, se lo vede un agente (le
##   ronde passano lì davanti: la posta, il nodo est). L'agente del box guarda verso il quadro delle chiavi (nord): il
##   vetro gli sta alle spalle.
##
## INTERFACCIA
##   dati() -> Dictionary          (server) la lavagna di adesso, con i numeri: { ora, minuto, ronde: [ { id, codice,
##                                 nome, giro, percorso, stanze: [nomi], periodo_s, adesso, in_giro, prossimi: [ { dt,
##                                 t: Sim.tempo() previsto, minuto, ora, tipo: "affaccio"|"sosta", porta, luogo,
##                                 i: la tappa, j: l'affaccio dopo la tappa (-1 per la sosta) } ],
##                                 poi } ], mensa, aria, conte } (vedi _pannello per il testo)
##   piano_giro(percorso) -> Dictionary   (server) { eventi: [ { t, tipo, i, j, porta, luogo, sosta } ], tappe: [t],
##                                 periodo } i tempi di un giro dalla tappa 1 (secondi della simulazione)
##   leggi(personaggio)            (server) l'azione: manda la lavagna a chi la legge
##   infrazione(personaggio) -> Dictionary   (server) la chiede Gioco.scena.infrazione
##   signal letta(personaggio, dati)          (server)
## EVENTI: &"lavagna" { a: personaggio, pannello: { ora, righe: [ { nome, giro, guarda, adesso, prossimi } ], note } }

signal letta(personaggio: String, dati: Dictionary)

const ID := "lavagna:turni"
const ARREDO := "box_lavagna_turni"
const ESCLUSI := ["A12"]
const PROSSIMI := 3                  # quanti passaggi per agente
const ORIZZONTE_S := 1200.0          # secondi della simulazione: più in là non si prevede
const ORDINE_PIANI := {"s": 0, "pt": 1, "p1": 2, "t": 3}
const FRASE := "Che cosa guardi? Nel box non si sbircia. In cella, subito!"
const MOTIVO := "Stai sbirciando la lavagna del box agenti"
const PRIORITA := 3.0

var _giri := {}                      # (server) percorso → piano_giro
var _da_fare: Array = []             # (server) percorsi da preparare, un tratto per fotogramma
var _in_corso := {}                  # (server) il piano che si sta preparando: { percorso, tratti, tempi }
var _preparati := false              # (server) la coda dei giri da preparare è già stata fatta
var _letture := {}                   # (server) personaggio → { fino, q, piano }


func _ready() -> void:
	Gioco.iscrivi("lavagna", self)
	Gioco.giorno_iniziato.connect(func(_g: int) -> void: _letture.clear())
	_collega.call_deferred()


func _exit_tree() -> void:
	if Gioco.interazioni:
		Gioco.interazioni.togli(ID)


func _collega() -> void:
	if Gioco.interazioni == null or Gioco.arredi() == null or Gioco.arredi().trova(ARREDO) == null:
		return
	# priorità 3 (1,8 m di vantaggio, vedi Gioco.interazioni): da dietro il vetro la lavagna è a 3 m, la porta del box
	# (chiusa a chiave) a un metro e mezzo, e guardando la lavagna deve vincere lei
	Gioco.interazioni.aggiungi(ID, {
		"arredo": ARREDO, "nome": "Lavagna dei turni", "raggio": Regole.LAVAGNA_RAGGIO, "priorita": PRIORITA,
		"azioni": [{"testo": "Leggi la lavagna", "durata": Regole.LAVAGNA_SECONDI, "anim": "guarda",
			"fai": func(chi: String) -> void: leggi(chi)}]})


# =====================================================================================================================
# Server
# =====================================================================================================================

func leggi(chi: String) -> void:
	if not Gioco.sono_server():
		return
	var d := dati()
	var g := Gioco.giocatore(chi)
	if g:
		_letture[chi] = {"fino": Sim.tempo() + Regole.LAVAGNA_SOSPETTO_SECONDI, "q": g.pianta(), "piano": g.piano()}
	Rete.annuncia(&"lavagna", {"a": chi, "pannello": _pannello(d)})
	letta.emit(chi, d)


func infrazione(personaggio: String) -> Dictionary:
	var tiene: Array = (Rete.leggi_stato("int/tieni", {}) as Dictionary).get(ID + "|0", [])
	var sbircia := personaggio in tiene
	if not sbircia and _letture.has(personaggio):
		var l: Dictionary = _letture[personaggio]
		var g := Gioco.giocatore(personaggio)
		if Sim.tempo() > float(l["fino"]) or g == null:
			_letture.erase(personaggio)
		elif g.piano() == l["piano"] and g.pianta().distance_to(l["q"]) <= Regole.LAVAGNA_SOSPETTO_METRI:
			sbircia = true
	if not sbircia:
		return {}
	return {"gravita": "rimprovero", "motivo": MOTIVO, "racconto": "%s: %s" % [personaggio, MOTIVO.to_lower()],
		"frase": FRASE, "oggetto": ""}


## I giri si preparano un tratto per fotogramma (un A* della simulazione ciascuno), così la prima lettura è subito.
func _process(_dt: float) -> void:
	if not Gioco.sono_server() or not Sim.attiva or Sim.get("motore") == null:
		return
	if _in_corso.is_empty():
		if _da_fare.is_empty():
			if _preparati:
				set_process(false)
				return
			_da_fare = _percorsi_da_preparare()
			_preparati = true
			return
		var p := String(_da_fare.pop_front())
		if _giri.has(p):
			return
		_in_corso = {"percorso": p, "tratti": _tratti(p), "tempi": []}
	var c: Dictionary = _in_corso
	if c["tempi"].size() < c["tratti"].size():
		c["tempi"].append(_tempo_tratto(c["tratti"][c["tempi"].size()]))
	if c["tempi"].size() >= c["tratti"].size():
		_giri[c["percorso"]] = _componi(String(c["percorso"]), c["tempi"])
		_in_corso = {}


func _percorsi_da_preparare() -> Array:
	var out := []
	for r in Sim.ronde():
		if String(r.get("codice", "")) == "" or String(r["codice"]) in ESCLUSI:
			continue
		var p := String((r.get("base", {}) as Dictionary).get("percorso", ""))
		if p != "" and not p in out and not _giri.has(p):
			out.append(p)
	return out


func piano_giro(percorso: String) -> Dictionary:
	if _giri.has(percorso):
		return _giri[percorso]
	if _perc(percorso).is_empty():
		return {}
	var tratti := _tratti(percorso)
	var tempi := []
	for t in tratti:
		tempi.append(_tempo_tratto(t))
	_giri[percorso] = _componi(percorso, tempi)
	return _giri[percorso]


## Il percorso come lo usa la simulazione (con le correzioni della variante): da Sim.ronde().
func _perc(percorso: String) -> Dictionary:
	var r := Sim.ronde()
	if r.is_empty():
		return {}
	return (r[r.size() - 1].get("percorsi", {}) as Dictionary).get(percorso, {})


## Le strade di un giro, nell'ordine: verso ogni tappa (dalla fine della tappa prima) e verso ogni affaccio.
## [ [piano, x, y, piano2, x2, y2], … ]
func _tratti(percorso: String) -> Array:
	var p := _perc(percorso)
	var tappe: Array = p.get("tappe", [])
	var out := []
	if tappe.is_empty():
		return out
	var fine := _fine_tappa(p, tappe.size() - 1)
	for i in tappe.size():
		var t: Array = tappe[i]
		out.append([fine[0], fine[1], fine[2], String(t[0]), float(t[1]), float(t[2])])
		var da := [String(t[0]), float(t[1]), float(t[2])]
		for f in _affacci(p, i):
			out.append([da[0], da[1], da[2], String(f["piano"]), float(f["fuori"][0]), float(f["fuori"][1])])
			da = [String(f["piano"]), float(f["fuori"][0]), float(f["fuori"][1])]
		fine = da
	return out


static func _affacci(p: Dictionary, i: int) -> Array:
	return (p.get("affacci", []) as Array).filter(func(f: Dictionary) -> bool: return int(f["dopo"]) == i)


## Dove finisce la tappa i: la tappa stessa, o il «fuori» dell'ultimo affaccio dopo di lei.
static func _fine_tappa(p: Dictionary, i: int) -> Array:
	var t: Array = p["tappe"][i]
	var af := _affacci(p, i)
	if af.is_empty():
		return [String(t[0]), float(t[1]), float(t[2])]
	var f: Dictionary = af[af.size() - 1]
	return [String(f["piano"]), float(f["fuori"][0]), float(f["fuori"][1])]


## Il tempo di una strada a passo di ronda: l'A* della simulazione, con le scale (il loro «tempo» per piano).
func _tempo_tratto(t: Array) -> float:
	var vel := float(Mondo.routine.get("velocita", {}).get("ronda", 1.1))
	var cam: Array = Sim.percorso(String(t[0]), float(t[1]), float(t[2]), String(t[3]), float(t[4]), float(t[5]), "agente")
	if cam.is_empty():
		return Vector2(float(t[1]), float(t[2])).distance_to(Vector2(float(t[4]), float(t[5]))) / vel
	var secondi := 0.0
	var prima := Vector2(float(t[1]), float(t[2]))
	var piano := String(t[0])
	for w in cam:
		var q := Vector2(float(w["x"]), float(w["y"]))
		if w.has("collegamento"):
			secondi += _tempo_scala(String(w["collegamento"])) * absi(int(ORDINE_PIANI.get(String(w["piano"]), 0)) - int(ORDINE_PIANI.get(piano, 0)))
		elif String(w["piano"]) == piano:
			secondi += prima.distance_to(q) / vel
		prima = q
		piano = String(w["piano"])
	return secondi


static func _tempo_scala(id: String) -> float:
	for c in Mondo.routine.get("collegamenti", []):
		if String(c.get("id", "")) == id:
			return float(c.get("tempo", 7.0))
	return 7.0


## Il piano di un giro dai tempi delle strade: quando arriva a ogni tappa e davanti a ogni porta, partendo dalla
## tappa 1 (come SimComportamenti.Ronda: strada, sosta, poi gli affacci dopo la tappa; ogni affaccio è la strada fino
## a «fuori», la soglia a VEL_SOGLIA, lo sguardo per «durata», e indietro).
func _componi(percorso: String, tempi: Array) -> Dictionary:
	var p := _perc(percorso)
	var tappe: Array = p.get("tappe", [])
	var vel_soglia: float = SimComportamenti.Ronda.VEL_SOGLIA
	var eventi := []
	var arrivi := []
	var t := 0.0
	var k := 0
	var primo := 0.0
	for i in tappe.size():
		var tp: Array = tappe[i]
		t += float(tempi[k]) if k < tempi.size() else 0.0
		k += 1
		if i == 0:
			primo = t
		arrivi.append(t)
		var sosta := float(tp[3]) if tp.size() > 3 and tp[3] != null and tp[3] else 0.0
		eventi.append({"t": t, "tipo": "sosta" if sosta > 0.0 else "tappa", "i": i, "j": -1, "porta": "",
			"luogo": _luogo(String(tp[0]), float(tp[1]), float(tp[2])), "sosta": sosta})
		t += sosta
		var af := _affacci(p, i)
		for j in af.size():
			var f: Dictionary = af[j]
			t += float(tempi[k]) if k < tempi.size() else 0.0
			k += 1
			var soglia := Vector2(float(f["fuori"][0]), float(f["fuori"][1])).distance_to(Vector2(float(f["soglia"][0]), float(f["soglia"][1])))
			eventi.append({"t": t, "tipo": "affaccio", "i": i, "j": j, "porta": String(f["porta"]),
				"luogo": _stanza(f), "sosta": float(f["durata"]), "soglia_s": soglia / vel_soglia})
			t += soglia / vel_soglia * 2.0 + float(f["durata"])
	# i tempi partono dall'arrivo alla tappa 1: il primo tratto (dalla fine dell'ultima tappa) chiude il giro
	for e in eventi:
		e["t"] = float(e["t"]) - primo
	for i in arrivi.size():
		arrivi[i] = float(arrivi[i]) - primo
	return {"eventi": eventi, "tappe": arrivi, "periodo": t, "percorso": percorso}


func _luogo(piano: String, x: float, y: float) -> String:
	var s := Mondo.stanza(piano, x, y)
	return String(s.get("nome", s.get("id", "")))


## Il nome della stanza in cui l'agente guarda (oltre la soglia).
func _stanza(f: Dictionary) -> String:
	var d := deg_to_rad(float(f["dir"]))
	return _luogo(String(f["piano"]), float(f["soglia"][0]) + 0.8 * cos(d), float(f["soglia"][1]) + 0.8 * sin(d))


## La lavagna di adesso (vedi in cima).
func dati() -> Dictionary:
	var ronde := Sim.ronde()
	var ora_min := fmod(Sim.minuto(), 1440.0)
	var spm: float = maxf(Sim.secondi_per_minuto, 0.01)
	var fine: Dictionary = ronde[ronde.size() - 1] if not ronde.is_empty() else {}
	var percorsi: Dictionary = fine.get("percorsi", {})
	var fasce: Array = fine.get("fasce", Mondo.routine.get("fasce", []))
	var out := {"ora": _hhmm(ora_min), "minuto": ora_min, "ronde": [], "mensa": "", "aria": "", "conte": ""}
	var mensa := []
	var aria := []
	for r: Dictionary in ronde:
		var codice := String(r.get("codice", ""))
		if codice == "" or codice in ESCLUSI:
			continue
		var base := String((r.get("base", {}) as Dictionary).get("percorso", ""))
		if base == "":
			continue
		var pg := piano_giro(base)
		var stanze := []
		for f in (percorsi.get(base, {}) as Dictionary).get("affacci", []):
			var n := _stanza(f)
			if not n in stanze:
				stanze.append(n)
		var v := {"id": int(r["id"]), "codice": codice, "nome": String(r["nome"]), "percorso": base,
			"giro": String((percorsi.get(base, {}) as Dictionary).get("nome", base)), "stanze": stanze,
			"periodo_s": float(pg.get("periodo", 0.0)), "in_giro": false, "adesso": "", "prossimi": [], "poi": ""}
		var chiave := String(r.get("chiave", ""))
		var cambio := _prossimo_cambio(r, ora_min, fasce)
		if r.get("trattenuto", false):
			v["adesso"] = "fermo a parlare con un detenuto (%s)" % String(r.get("luogo", ""))
		elif String(r.get("cima", "")) != "":
			v["adesso"] = "fuori dal giro: sta controllando qualcosa (%s)" % String(r.get("luogo", ""))
		elif chiave == "ronda:" + base:
			v["in_giro"] = true
			var tp: Array = ((percorsi.get(base, {}) as Dictionary).get("tappe", []) as Array)
			var k := int(r.get("tappa", -1))
			var verso := _luogo(String(tp[k][0]), float(tp[k][1]), float(tp[k][2])) if k >= 0 and k < tp.size() else ""
			v["adesso"] = "in giro (%s%s)" % [String(r.get("luogo", "")), (", verso " + verso) if verso != "" and verso != String(r.get("luogo", "")) else ""]
		elif chiave == "ronda:mensa":
			v["adesso"] = "presidio della mensa"
		elif chiave == "ronda:cortile":
			v["adesso"] = "in cortile (ora d'aria)"
		elif chiave.begins_with("ronda:conta"):
			v["adesso"] = "alla conta"
		else:
			v["adesso"] = "fuori dal giro"
		if v["in_giro"] or r.get("trattenuto", false) and chiave == "ronda:" + base:
			var limite := ORIZZONTE_S
			if not cambio.is_empty():
				limite = minf(limite, (float(cambio["minuto"]) - ora_min) * spm)
			v["prossimi"] = _prossimi(r, pg, limite, ora_min, spm)
		var ripresa := _fine_blocco(r, chiave, ora_min, fasce)
		if ripresa != "":
			v["poi"] = "riprende il giro alle %s" % ripresa
		elif not cambio.is_empty():
			v["poi"] = String(cambio["testo"])
		for e in r.get("orario", []):
			var c: Dictionary = e.get("compito", {})
			if String(c.get("percorso", "")) == "mensa" and e.has("da"):
				mensa.append([String(e["da"]), String(e["a"]), String(r["nome"])])
			if String(c.get("percorso", "")) == "cortile" and "aria" in e.get("fasce", []):
				aria.append(String(r["nome"]))
		out["ronde"].append(v)
	out["mensa"] = _testo_mensa(mensa)
	if not aria.is_empty():
		var fa := _fascia(fasce, "aria")
		out["aria"] = "Ora d'aria%s: in cortile %s." % [(" (%s–%s)" % [fa.get("da", ""), fa.get("a", "")]) if not fa.is_empty() else "", _elenco(aria)]
	out["conte"] = _testo_conte(fasce)
	return out


## I prossimi passaggi nei punti chiave (affacci e soste), entro `limite` secondi.
func _prossimi(r: Dictionary, pg: Dictionary, limite: float, ora_min: float, spm: float) -> Array:
	var eventi: Array = pg.get("eventi", [])
	var periodo := float(pg.get("periodo", 0.0))
	if eventi.is_empty() or periodo <= 1.0:
		return []
	var k := int(r.get("tappa", 0))
	var fase := int(r.get("fase", 0))
	var resto := float(r.get("resto_s", -1.0))
	var arrivi: Array = pg.get("tappe", [])
	if k < 0 or k >= arrivi.size():
		return []
	# a che punto del giro è adesso (secondi dall'arrivo alla tappa 1)
	var adesso := 0.0
	if fase <= 2:
		adesso = float(arrivi[k]) - maxf(resto, 0.0)
	else:
		var tappa_e: Dictionary = {}
		var aff_e: Dictionary = {}
		var j := int(r.get("affaccio_n", 0))
		for e in eventi:
			if int(e["i"]) == k and e["tipo"] != "affaccio":
				tappa_e = e
			if int(e["i"]) == k and e["tipo"] == "affaccio" and int(e["j"]) == j:
				aff_e = e
		if fase == 3 or aff_e.is_empty():
			adesso = float(tappa_e.get("t", arrivi[k])) + float(tappa_e.get("sosta", 0.0)) * 0.5
		else:
			var s := float(aff_e.get("soglia_s", 0.9))
			match fase:
				4, 5:
					adesso = float(aff_e["t"]) - maxf(resto, 0.0)
				6:
					adesso = float(aff_e["t"]) + s * 0.5
				7:
					adesso = float(aff_e["t"]) + s + float(aff_e["sosta"]) * 0.5
				_:
					adesso = float(aff_e["t"]) + s * 1.5 + float(aff_e["sosta"])
	# le prossime due volte di ogni punto chiave (questo giro, se non ci è ancora passato, e il seguente)
	var lista := []
	for e in eventi:
		if e["tipo"] == "tappa":
			continue
		var dt0 := fposmod(float(e["t"]) - adesso, periodo)
		for dt in [dt0, dt0 + periodo]:
			if dt <= limite:
				lista.append([dt, e])
	lista.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var out := []
	for x in lista:
		var dt := float(x[0])
		var e: Dictionary = x[1]
		var m := ora_min + dt / spm
		out.append({"dt": dt, "t": Sim.tempo() + dt, "minuto": m, "ora": _hhmm(m), "tipo": String(e["tipo"]),
			"porta": String(e["porta"]), "luogo": String(e["luogo"]), "i": int(e["i"]), "j": int(e["j"])})
		if out.size() >= PROSSIMI:
			break
	return out


## Il prossimo cambio nell'orario dell'agente (entro l'orizzonte): { minuto, testo }, o {}. Le pause e il portiere
## non hanno l'ora (vedi in cima).
func _prossimo_cambio(r: Dictionary, ora_min: float, fasce: Array) -> Dictionary:
	var migliore := {}
	for e in r.get("orario", []):
		if e.has("se"):
			continue
		var inizi := []
		if e.has("da"):
			inizi.append([_min(String(e["da"])), String(e["da"]), String(e.get("a", ""))])
		for fid in e.get("fasce", []):
			var fa := _fascia(fasce, String(fid))
			if not fa.is_empty():
				inizi.append([_min(String(fa["da"])), String(fa["da"]), String(fa.get("a", ""))])
		for x in inizi:
			var m := float(x[0])
			if m <= ora_min or m - ora_min > 240.0:
				continue
			if migliore.is_empty() or m < float(migliore["minuto"]):
				migliore = {"minuto": m, "testo": _testo_cambio(e.get("compito", {}), String(x[1]), String(x[2]))}
	return migliore


## Se l'agente è in un turno che la lavagna dice (la mensa, il cortile, la conta), quando finisce («HH:MM»); se no "".
func _fine_blocco(r: Dictionary, chiave: String, ora_min: float, fasce: Array) -> String:
	if not (chiave == "ronda:mensa" or chiave == "ronda:cortile" or chiave.begins_with("ronda:conta")):
		return ""
	var perc := chiave.substr(6)
	for e in r.get("orario", []):
		if String(e.get("compito", {}).get("percorso", "")) != perc:
			continue
		if e.has("da") and _min(String(e["da"])) <= ora_min and ora_min < _min(String(e["a"])):
			return String(e["a"])
		for fid in e.get("fasce", []):
			var fa := _fascia(fasce, String(fid))
			if not fa.is_empty() and _min(String(fa["da"])) <= ora_min and ora_min < _min(String(fa["a"])):
				return String(fa["a"])
	return ""


static func _testo_cambio(c: Dictionary, da: String, a: String) -> String:
	var perc := String(c.get("percorso", ""))
	if perc == "mensa":
		return "dalle %s alle %s presidio della mensa" % [da, a]
	if perc == "cortile":
		return "dalle %s in cortile per l'aria" % da
	if perc.begins_with("conta"):
		return "alle %s la conta" % da
	return "poi fuori dal giro per un po'"


func _testo_mensa(mensa: Array) -> String:
	if mensa.is_empty():
		return ""
	var per := {}
	for m in mensa:
		if not per.has(m[2]):
			per[m[2]] = []
		per[m[2]].append("%s–%s" % [m[0], m[1]])
	var parti := []
	for n in per:
		parti.append("%s %s" % [n, " · ".join(per[n])])
	return "Presidio della mensa: %s." % "; ".join(parti)


## Chi fa le conte (dall'orario di routine.json: le ronde «conta_*»), e quando.
func _testo_conte(fasce: Array) -> String:
	var chi := []
	var ore := []
	for a in Mondo.routine.get("agenti", []):
		for e in a.get("orario", []):
			var perc := String(e.get("compito", {}).get("percorso", ""))
			if not perc.begins_with("conta") or String(a.get("id", "")) in ESCLUSI:
				continue
			var nome_p := String(Mondo.routine.get("percorsi", {}).get(perc, {}).get("nome", perc))
			chi.append("%s, %s" % [nome_p.to_lower(), String(a.get("nome", ""))])
			for fid in e.get("fasce", []):
				var fa := _fascia(fasce, String(fid))
				if not fa.is_empty() and not String(fa["da"]) in ore:
					ore.append(String(fa["da"]))
	if chi.is_empty():
		return ""
	ore.sort()
	return "Conte alle %s: %s." % [", ".join(ore), "; ".join(chi)]


static func _fascia(fasce: Array, id: String) -> Dictionary:
	for f in fasce:
		if String(f.get("id", "")) == id:
			return f
	return {}


static func _elenco(nomi: Array) -> String:
	if nomi.size() <= 1:
		return "".join(nomi)
	return ", ".join(nomi.slice(0, nomi.size() - 1)) + " e " + String(nomi[nomi.size() - 1])


static func _min(hhmm: String) -> float:
	var p := hhmm.split(":")
	return float(int(p[0]) * 60 + int(p[1])) if p.size() == 2 else 0.0


static func _hhmm(m: float) -> String:
	var t := int(round(m)) % 1440
	return "%02d:%02d" % [t / 60, t % 60]


static func _durata(secondi: float, spm: float) -> String:
	var m := roundi(secondi / maxf(spm, 0.01) / 5.0) * 5
	if m < 60:
		return "%d minuti" % maxi(m, 5)
	var h := m / 60
	var r := m % 60
	return ("un'ora" if h == 1 else "%d ore" % h) + ("" if r == 0 else " e %d" % r)


## Il testo della lavagna (quello che il pannello mostra), dai dati.
func _pannello(d: Dictionary) -> Dictionary:
	var spm: float = maxf(Sim.secondi_per_minuto, 0.01)
	var righe := []
	for v: Dictionary in d["ronde"]:
		var guarda := ""
		if not (v["stanze"] as Array).is_empty():
			guarda = "Guarda dentro: %s. " % ", ".join(v["stanze"])
		guarda += "Un giro dura circa %s." % _durata(float(v["periodo_s"]), spm) if float(v["periodo_s"]) > 0.0 else ""
		var prossimi := []
		for p: Dictionary in v["prossimi"]:
			if p["tipo"] == "affaccio":
				prossimi.append("%s guarda in %s" % [p["ora"], p["luogo"]])
			else:
				prossimi.append("%s sosta (%s)" % [p["ora"], p["luogo"]])
		var testo_prossimi := " · ".join(prossimi)
		if String(v["poi"]) != "":
			testo_prossimi += ("; " if testo_prossimi != "" else "") + String(v["poi"])
		righe.append({"nome": String(v["nome"]), "giro": String(v["giro"]), "guarda": guarda,
			"adesso": String(v["adesso"]), "prossimi": testo_prossimi})
	var note := []
	for k in ["mensa", "aria", "conte"]:
		if String(d.get(k, "")) != "":
			note.append(String(d[k]))
	return {"ora": String(d["ora"]), "righe": righe, "note": note}
