extends Node
## Taccuino (Gioco.taccuino) — gli indizi scoperti (REGOLE.md, «Indizi e taccuino»). È di tutti i giocatori e resta di
## giorno in giorno: lo stato "taccuino" non si azzera al giorno nuovo e chi entra a partita iniziata lo riceve intero.
## I testi sono in dati/indizi.json (trascritti da strumenti/gen4.js: indizi, frasi dei personaggi, oggetti). La pagina
## che li mostra è src/ui/taccuino.tscn (tasto J). Gli indizi li «scopre» la via, quando un giocatore legge un cartello
## o ascolta una frase.
##
## INTERFACCIA
##   signal scoperto(id: String)          su tutti, quando un indizio nuovo entra nel taccuino
##   scopri(id: String, chi := "") -> bool   SOLO server: aggiunge l'indizio (se c'è in indizi.json e non era già
##       scoperto) con giorno, ora e chi l'ha trovato ("A".."D" o ""), e lo dice a tutti. false se non ha fatto niente.
##   scoperti() -> Array        [{ id, giorno, ora, chi }] in ordine di scoperta
##   e_scoperto(id) -> bool
##   voce(id) -> Dictionary     { id, tipo: "indizio"|"frase"|"oggetto", titolo, dove, testo, significato, chi, quando,
##                                indizio } — la voce di indizi.json in una forma sola ({} se non c'è)
##   tutte() -> Array           tutte le voci di indizi.json, nella forma di voce()
##   OBIETTIVO                  lo scopo della partita, in una riga: la pagina lo tiene in cima, sempre; la mattina
##                              del giorno 1 arriva anche come messaggio (Giornata)
## STATO: "taccuino" [{ id, giorno, ora, chi }]

signal scoperto(id: String)

const DATI := "res://dati/indizi.json"
const CHIAVE := "taccuino"
const OBIETTIVO := "Portate A, B, C e D fuori dal portone, sulla strada: tutti e quattro."

var _voci := {}               # id → voce
var _ordine: Array = []       # gli id nell'ordine del file
var _noti := {}               # id già scoperti (per emettere `scoperto` una volta sola)


func _ready() -> void:
	_carica()
	for s in scoperti():
		_noti[String(s.get("id", ""))] = true
	Gioco.iscrivi("taccuino", self)
	Rete.stato_cambiato.connect(_su_stato)


func _carica() -> void:
	var f := FileAccess.open(DATI, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	if not (d is Dictionary):
		push_error("Taccuino: non riesco a leggere %s" % DATI)
		return
	var significati := {}
	for i in d.get("indizi", []):
		significati[i["id"]] = i.get("significato", "")
		_aggiungi({"id": i["id"], "tipo": "indizio", "titolo": i.get("dove", ""), "dove": i.get("dove", ""),
			"testo": i.get("testo", ""), "significato": i.get("significato", ""), "chi": "", "quando": "", "indizio": ""})
	for fr in d.get("frasi", []):
		var ind: String = fr.get("indizio", "")
		_aggiungi({"id": fr["id"], "tipo": "frase", "titolo": fr.get("chi", ""), "dove": fr.get("quando", ""),
			"testo": fr.get("testo", ""), "significato": significati.get(ind, ""), "chi": fr.get("chi", ""),
			"quando": fr.get("quando", ""), "indizio": ind})
	for o in d.get("oggetti", []):
		_aggiungi({"id": o["id"], "tipo": "oggetto", "titolo": o.get("nome", ""), "dove": "", "testo": o.get("descrizione", ""),
			"significato": "", "chi": "", "quando": "", "indizio": ""})


func _aggiungi(v: Dictionary) -> void:
	if _voci.has(v["id"]):
		push_error("Taccuino: id ripetuto in %s: %s" % [DATI, v["id"]])
	_voci[v["id"]] = v
	_ordine.append(v["id"])


func voce(id: String) -> Dictionary:
	return _voci.get(id, {})


func tutte() -> Array:
	return _ordine.map(func(id: String) -> Dictionary: return _voci[id])


func scoperti() -> Array:
	var v: Variant = Rete.leggi_stato(CHIAVE, [])
	return v if v is Array else []


func e_scoperto(id: String) -> bool:
	for s in scoperti():
		if s.get("id", "") == id:
			return true
	return false


func scopri(id: String, chi: String = "") -> bool:
	if not Gioco.sono_server():
		push_error("Taccuino.scopri: solo il server")
		return false
	if not _voci.has(id):
		push_warning("Taccuino.scopri: indizio sconosciuto «%s» (vedi %s)" % [id, DATI])
		return false
	if e_scoperto(id):
		return false
	var lista := scoperti()
	var giorno := int(Rete.leggi_stato("giorno", 1))
	var ora: String = Gioco.giornata.ora() if Gioco.giornata else (Sim.ora() if Sim.has_method("ora") else "")
	lista.append({"id": id, "giorno": giorno, "ora": ora, "chi": chi})
	Rete.imposta_stato(CHIAVE, lista)
	var v: Dictionary = _voci[id]
	var cosa: String = {"indizio": "Nuovo indizio", "frase": "Nuova frase", "oggetto": "Nuovo oggetto"}.get(v["tipo"], "Nuovo indizio")
	Gioco.messaggio("%s nel taccuino (J): %s" % [cosa, v["titolo"]], "", "info")
	return true


func _su_stato(chiave: String, valore: Variant) -> void:
	if chiave != CHIAVE or not (valore is Array):
		return
	for s in valore:
		var id := String(s.get("id", ""))
		if not _noti.has(id):
			_noti[id] = true
			scoperto.emit(id)
