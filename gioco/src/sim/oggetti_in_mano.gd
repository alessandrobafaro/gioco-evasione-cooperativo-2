class_name SimOggetti
extends RefCounted
## Che cosa ha in mano (o davanti) una persona: la regola, sul server (contratto in ARCHITETTURA.md, «Gli oggetti in
## mano agli NPC»). I dati sono in res://dati/oggetti_in_mano.json; quello che si vede lo disegna
## src/sim/vista_in_mano.gd, su ogni computer.
##
## Solo lettura: guarda il comportamento in corso (il passo della mansione o del tempo libero, il pasto in mensa, le
## soste del portiere) e il carico (a.carry), e non cambia niente della simulazione. Ne esce un allestimento (una chiave
## di «allestimenti», o "") e uno stato 0–255: quanto è andato avanti il passo (il pasto mangiato, il pezzo lavorato),
## dall'attesa che il passo sta facendo; per il vassoio riportato al carrello 255 (vuoto).
##
## I dati si caricano una volta sola (dati(), dal thread principale: Sim.avvia e il primo uso dell'istantanea); dopo,
## il thread della simulazione li legge soltanto.

const FILE := "res://dati/oggetti_in_mano.json"
## Le scorte che viaggiano nell'istantanea, in quest'ordine (più "pasto": 0 nessuno, 1 colazione, 2 pranzo, 3 cena).
const SCORTE: Array[String] = ["pasto", "banco", "piattiPuliti", "carrello", "sporchi"]
const PASTI: Array[String] = ["", "colazione", "pranzo", "cena"]

static var _dati: Dictionary = {}
static var _elenco: Array[String] = []
static var _indice := {}           # allestimento → posizione in _elenco
static var _passi := {}            # testo «fai» → { va?, fa }
static var _porta := {}


## I dati di oggetti_in_mano.json (caricati la prima volta).
static func dati() -> Dictionary:
	if _dati.is_empty():
		var f := FileAccess.open(FILE, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		if not (d is Dictionary):
			push_error("SimOggetti: non riesco a leggere %s" % FILE)
			d = {"allestimenti": {}, "porta": {}, "passi": {}, "pasto": {}, "scorte": {}}
		_dati = d
		var chiavi: Array = (_dati["allestimenti"] as Dictionary).keys()
		chiavi.sort()
		_elenco.assign(chiavi)
		for i in _elenco.size():
			_indice[_elenco[i]] = i
		_porta = _dati.get("porta", {})
		for gruppo: String in _dati.get("passi", {}):
			var regole: Dictionary = _dati["passi"][gruppo]
			for fai: String in regole:
				if _passi.has(fai) and _passi[fai] != regole[fai]:
					push_warning("SimOggetti: il passo «%s» ha due regole diverse" % fai)
				_passi[fai] = regole[fai]
	return _dati


## Gli allestimenti in ordine: nell'istantanea un allestimento è la sua posizione qui (server e client leggono lo stesso
## file, quindi contano allo stesso modo).
static func elenco() -> Array[String]:
	dati()
	return _elenco


static func indice(allestimento: String) -> int:
	dati()
	return int(_indice.get(allestimento, -1))


## La definizione di un allestimento ({} se non c'è).
static func allestimento(id: String) -> Dictionary:
	return dati()["allestimenti"].get(id, {})


## La regola di un passo dal suo testo «fai» ({} se non c'è).
static func regola(fai: String) -> Dictionary:
	dati()
	return _passi.get(fai, {})


## [allestimento, stato 0–255] della persona adesso (con _mx tenuto: lo chiama Sim._stato_persona).
static func di(M: SimMotore, a: SimPersona) -> Array:
	if _dati.is_empty():
		return ["", 0]
	var b := a.top()
	if b != null:
		var ch: Array[SimCompito] = b.chiamate
		for i in range(ch.size() - 1, -1, -1):
			var c := ch[i]
			var figlio: SimCompito = ch[i + 1] if i + 1 < ch.size() else null
			if c is SimComportamenti.EseguiPasso:
				return _passo(M, a, (c as SimComportamenti.EseguiPasso).p, c.pc >= 13, figlio)
			if c is SimComportamenti.Percorri:
				return _passo(M, a, (c as SimComportamenti.Percorri).p, true, figlio)
			if c is SimComportamenti.Pasto:
				return _pasto(M, c as SimComportamenti.Pasto, figlio)
			if c is SimComportamenti.Soste:
				var q: Dictionary = (c as SimComportamenti.Soste).q
				if c.pc == 2 or c.pc == 3:
					return _passo(M, a, q, true, figlio)
				break
	return [_dal_carico(a), 0]


## Un passo di mansione, di tempo libero o una sosta: la regola del suo «fai» (va mentre ci va, fa mentre lo fa).
## Un passo senza regola non mostra niente: il carico che una persona si porta dietro da un'attività interrotta
## (l'asciugamano di una doccia finita a metà) non le resta in mano mentre gioca a carte.
static func _passo(M: SimMotore, a: SimPersona, p: Dictionary, fa: bool, figlio: SimCompito) -> Array:
	var fai: Variant = p.get("fai")
	var r: Dictionary = _passi.get(fai, {}) if fai is String else {}
	if r.is_empty():
		return ["", 0]
	var chiave := "fa" if fa else "va"
	if not r.has(chiave):
		return [_dal_carico(a), 0]
	var id := _con_pasto(String(r[chiave]), M.fascia.get("pasto", ""))
	if not _indice.has(id):
		return ["", 0]
	return [id, _avanzamento(M, figlio) if fa else 0]


## Il pasto in mensa (SimComportamenti.Pasto, vedi i suoi pc): prende il vassoio dal banco (4), lo porta al posto (5),
## mangia (7), lo riporta al carrello (8) e ce lo mette (9).
static func _pasto(M: SimMotore, c: SimComportamenti.Pasto, figlio: SimCompito) -> Array:
	var pa: Dictionary = _dati.get("pasto", {})
	var pasto: String = c.F.get("pasto", "")
	var id := ""
	var stato := 0
	match c.pc:
		4:
			id = pa.get("prende", "")
		5:
			id = pa.get("porta", "")
		7:
			if figlio is SimComportamenti.Aspetta:
				id = pa.get("mangia", "")
				stato = _avanzamento(M, figlio)
		8:
			id = pa.get("riporta", "")
			stato = 255
		9:
			id = pa.get("al_carrello", "")
			stato = 255
	id = _con_pasto(id, pasto)
	return [id, stato] if _indice.has(id) else ["", 0]


## {pasto} nel nome dell'allestimento diventa colazione o pranzo (la cena si mangia come il pranzo).
static func _con_pasto(id: String, pasto: String) -> String:
	if not id.contains("{pasto}"):
		return id
	var pasti: Dictionary = _dati.get("pasto", {}).get("pasti", {})
	return id.replace("{pasto}", String(pasti.get(pasto, "pranzo")))


## Quello che si vede per il carico, quando il passo non dice niente.
static func _dal_carico(a: SimPersona) -> String:
	if a.carry == "":
		return ""
	var lav := str(a.dati.get("lavoro", "")) if a.dati else ""
	var id: String = _porta.get(lav + "/" + a.carry, _porta.get(a.carry, ""))
	return id if _indice.has(id) else ""


## Quanto è andata avanti l'attesa `figlio` (0–255), se è un'attesa: la prima volta che la si vede si segna quanto
## doveva durare. Cresce soltanto.
static func _avanzamento(M: SimMotore, figlio: SimCompito) -> int:
	if not (figlio is SimComportamenti.Aspetta):
		return 0
	var asp := figlio as SimComportamenti.Aspetta
	if not asp.has_meta("t0"):
		asp.set_meta("t0", maxf(asp.t + M.dt, 0.001))
	var t0: float = asp.get_meta("t0")
	return clampi(int((1.0 - asp.t / t0) * 255.0), 0, 255)


## Le scorte per l'istantanea (SCORTE, ognuna 0–255).
static func scorte(M: SimMotore) -> Array:
	var out := []
	for nome in SCORTE:
		if nome == "pasto":
			out.append(maxi(0, PASTI.find(String(M.fascia.get("pasto", "")))))
		else:
			out.append(clampi(int(M.scorte.get(nome, 0)), 0, 255))
	return out
