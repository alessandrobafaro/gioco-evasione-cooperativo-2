extends Node
## Zone (Gioco.zone) — dove può stare ogni personaggio: per ogni personaggio e ogni stanza di piante.json una classe,
## permesso, fuori posto o vietato (REGOLE.md, «I quattro personaggi» e «Farsi vedere»). Le classi vengono da
## dati/zone.json (regole più eccezioni leggibili, vedi lì come si legge) e da routine.json (accessi dei detenuti).
## Vale su ogni computer (le eccezioni a partita in corso arrivano dallo stato); le decide il server.
##
## INTERFACCIA
##   const PERMESSO := "permesso", FUORI_POSTO := "fuori_posto", VIETATO := "vietato"
##   signal classi_cambiate()       su tutti: è cambiata un'eccezione a partita in corso
##   classe(personaggio, piano, x, y) -> String
##       la classe del punto per quel personaggio. Tiene conto dell'abito: chi sta in una stanza del suo lavoro senza
##       l'abito da lavoro (aspetto "…_Lavorante", vedi dati/zone.json → divisa) è fuori posto.
##   classe_stanza(personaggio, piano, id) -> String   la classe della stanza (senza guardare l'abito)
##   descrivi(personaggio, piano, x, y) -> Dictionary
##       { classe, piano, stanza: id o "", nome: nome della stanza, perche: frase per lo schermo ("Sei in un luogo
##       vietato: la sala ristoro agenti"), motivo: "vietata"|"lavoro_altri"|"comune"|"lavoro"|"eccezione"|"partita"|
##       "fuori"|"divisa" }
##   imposta_classe(personaggio, piano, id, classe, perche = "")   SOLO server: a partita in corso cambia la classe di
##       una stanza per un personaggio (chi viene portato in infermeria è al suo posto finché non lo dimettono).
##       Vale fino a togli_classe o fino al giorno nuovo. Stato condiviso "zone/eccezioni".
##   togli_classe(personaggio, piano, id)    SOLO server: torna alla classe dei dati
##   tabella(personaggio) -> Dictionary      piano → id della stanza → classe (dati più eccezioni a partita in corso)
##   stanze(piano) -> Array                  [{ id, nome, r: [x1, y1, x2, y2] }] da piante.json
##   divisa(personaggio, aspetto) -> bool    l'aspetto è l'abito da lavoro di quel personaggio
##   nome_stanza(piano, id) -> String

signal classi_cambiate()

const PERMESSO := "permesso"
const FUORI_POSTO := "fuori_posto"
const VIETATO := "vietato"
const DATI := "res://dati/zone.json"
const PIANI: Array[String] = ["s", "pt", "p1", "t"]
const CHIAVE := "zone/eccezioni"
## Oltre questa distanza dal bordo di una stanza un punto è «fuori dalle stanze» (vani delle porte, muri spessi).
const TOLLERANZA := 0.35

var dati: Dictionary = {}
var _tabelle := {}            # personaggio → piano → id → [classe, motivo, perche]
var _nomi := {}               # "piano:id" → nome
var _partita := {}            # personaggio → { "piano:id": [classe, perche] }  (stato "zone/eccezioni")


func _ready() -> void:
	carica()
	Gioco.iscrivi("zone", self)
	Rete.stato_cambiato.connect(_su_stato)
	_su_stato(CHIAVE, Rete.leggi_stato(CHIAVE, {}))
	Gioco.giorno_iniziato.connect(func(_g: int) -> void:
		if Gioco.sono_server():
			Rete.imposta_stato(CHIAVE, null))


## Legge dati/zone.json e rifà le tabelle (si può richiamare dopo averlo cambiato, per mettere a punto giocando).
func carica() -> void:
	var f := FileAccess.open(DATI, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	dati = d if d is Dictionary else {}
	if dati.is_empty():
		push_error("Zone: non riesco a leggere %s" % DATI)
	_nomi.clear()
	for piano in PIANI:
		for s in stanze(piano):
			_nomi["%s:%s" % [piano, s["id"]]] = s["nome"]
	_tabelle.clear()
	for p in Gioco.PERSONAGGI:
		_tabelle[p] = _calcola(p)


func stanze(piano: String) -> Array:
	return Mondo.pianta(piano).get("stanze", [])


func nome_stanza(piano: String, id: String) -> String:
	return _nomi.get("%s:%s" % [piano, id], id)


## La tabella dei dati per un personaggio: piano → id → [classe, motivo, perche].
func _calcola(p: String) -> Dictionary:
	var vietate: Dictionary = Mondo.routine.get("accessi", {}).get("detenuto", {}).get("vietate", {})
	var in_piu: Dictionary = dati.get("vietate_in_piu", {})
	var lavoro_altri: Dictionary = dati.get("luoghi_di_lavoro", {})
	var out := {}
	for piano in PIANI:
		var t := {}
		for s in stanze(piano):
			var id: String = s["id"]
			if id in vietate.get(piano, []) or id in in_piu.get(piano, []):
				t[id] = [VIETATO, "vietata", ""]
			elif id in lavoro_altri.get(piano, []):
				t[id] = [FUORI_POSTO, "lavoro_altri", ""]
			else:
				t[id] = [PERMESSO, "comune", ""]
		out[piano] = t
	for nome in dati.get("lavori", {}):
		var l: Dictionary = dati["lavori"][nome]
		if not (p in l.get("chi", [])):
			continue
		for piano in l.get("stanze", {}):
			for id in l["stanze"][piano]:
				if out.get(piano, {}).has(id):
					out[piano][id] = [PERMESSO, "lavoro", ""]
	for e in dati.get("eccezioni", []):
		var chi: Variant = e.get("chi", "tutti")
		if not (chi is String and chi == "tutti") and not (chi is Array and p in chi):
			continue
		var piano: String = e.get("piano", "")
		if not out.has(piano):
			continue
		var quali: Array = out[piano].keys() if e.get("stanze") is String and e["stanze"] == "*" else e.get("stanze", [])
		for id in quali:
			if out[piano].has(id):
				out[piano][id] = [String(e.get("classe", PERMESSO)), "eccezione", String(e.get("perche", ""))]
	return out


func classe_stanza(personaggio: String, piano: String, id: String) -> String:
	return _voce(personaggio, piano, id)[0]


func _voce(personaggio: String, piano: String, id: String) -> Array:
	var extra: Dictionary = _partita.get(personaggio, {})
	var k := "%s:%s" % [piano, id]
	if extra.has(k):
		return [String(extra[k][0]), "partita", String(extra[k][1])]
	var v: Array = _tabelle.get(personaggio, {}).get(piano, {}).get(id, [])
	if v.is_empty():
		return [String(dati.get("fuori_dalle_stanze", VIETATO)), "fuori", ""]
	return v


func classe(personaggio: String, piano: String, x: float, y: float) -> String:
	return descrivi(personaggio, piano, x, y)["classe"]


## La stanza che contiene il punto, o la più vicina entro TOLLERANZA (un punto sul vano di una porta, nello spessore
## di un muro), o {}.
func stanza_di(piano: String, x: float, y: float) -> Dictionary:
	var s := Mondo.stanza(piano, x, y)
	if not s.is_empty():
		return s
	var migliore := {}
	var d_min := TOLLERANZA
	for q in stanze(piano):
		var r: Array = q["r"]
		var dx := maxf(maxf(float(r[0]) - x, 0.0), x - float(r[2]))
		var dy := maxf(maxf(float(r[1]) - y, 0.0), y - float(r[3]))
		var d := sqrt(dx * dx + dy * dy)
		if d < d_min:
			d_min = d
			migliore = q
	return migliore


func descrivi(personaggio: String, piano: String, x: float, y: float) -> Dictionary:
	var s := stanza_di(piano, x, y)
	var id: String = s.get("id", "")
	var nome: String = s.get("nome", "")
	var v := _voce(personaggio, piano, id) if id != "" else [String(dati.get("fuori_dalle_stanze", VIETATO)), "fuori", ""]
	var cl: String = v[0]
	var motivo: String = v[1]
	if cl == PERMESSO and motivo == "lavoro" and not divisa(personaggio, _aspetto(personaggio)):
		cl = FUORI_POSTO
		motivo = "divisa"
	return {"classe": cl, "piano": piano, "stanza": id, "nome": nome, "motivo": motivo, "perche": _perche(cl, motivo, nome, String(v[2]))}


func _perche(cl: String, motivo: String, nome: String, nota: String) -> String:
	var dove := (": " + nome) if nome != "" else ""
	match cl:
		VIETATO:
			return "Sei in un luogo vietato" + dove
		FUORI_POSTO:
			if motivo == "divisa":
				return "Non hai l'abito da lavoro" + dove
			return "Sei fuori posto" + dove
	return "Sei al tuo posto" + dove if nota == "" else nota


## L'aspetto è l'abito da lavoro (dati/zone.json → divisa)?
func divisa(_personaggio: String, aspetto: String) -> bool:
	if aspetto == "":
		return true
	return aspetto.ends_with(String(dati.get("divisa", {}).get("finisce_con", "_Lavorante")))


func _aspetto(personaggio: String) -> String:
	var g := Gioco.giocatore(personaggio)
	return g.aspetto if g else ""


func tabella(personaggio: String) -> Dictionary:
	var out := {}
	for piano in PIANI:
		var t := {}
		for id in _tabelle.get(personaggio, {}).get(piano, {}):
			t[id] = classe_stanza(personaggio, piano, id)
		out[piano] = t
	return out


func imposta_classe(personaggio: String, piano: String, id: String, cl: String, perche: String = "") -> void:
	if not Gioco.sono_server():
		push_error("Zone.imposta_classe: solo il server")
		return
	var tutte: Dictionary = Rete.leggi_stato(CHIAVE, {})
	var mie: Dictionary = tutte.get(personaggio, {})
	mie["%s:%s" % [piano, id]] = [cl, perche]
	tutte[personaggio] = mie
	Rete.imposta_stato(CHIAVE, tutte)


func togli_classe(personaggio: String, piano: String, id: String) -> void:
	if not Gioco.sono_server():
		push_error("Zone.togli_classe: solo il server")
		return
	var tutte: Dictionary = Rete.leggi_stato(CHIAVE, {})
	var mie: Dictionary = tutte.get(personaggio, {})
	mie.erase("%s:%s" % [piano, id])
	if mie.is_empty():
		tutte.erase(personaggio)
	else:
		tutte[personaggio] = mie
	Rete.imposta_stato(CHIAVE, tutte if not tutte.is_empty() else null)


func _su_stato(chiave: String, valore: Variant) -> void:
	if chiave != CHIAVE:
		return
	_partita = valore if valore is Dictionary else {}
	classi_cambiate.emit()
