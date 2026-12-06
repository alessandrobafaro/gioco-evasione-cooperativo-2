extends Node
## Oggetti — gli oggetti che si prendono, l'inventario dei personaggi e i contenitori (REGOLE.md, «Oggetti»).
## Vive in Partita/Regole su ogni computer e si iscrive come `Gioco.oggetti`. Decide solo il server; tutti disegnano
## dallo stato condiviso, quindi chi entra a partita iniziata trova ogni oggetto al suo posto.
##
## CATALOGO (res://dati/oggetti.json)
##   tipi:        tipo → { nome, con_articolo, descrizione, modello, nodo, icona, grande, rubato, prendibile (true),
##                etichette: [..] ("fermaporta" tiene aperte le porte, "morbido", "chiave"…), presa: {pos, rot},
##                a_terra: {alza, rot}, dove: gruppo di dati/scena.json → zone (dove lo si può avere in mano: fuori da
##                lì un agente che lo vede ferma; per gli oggetti di scena è il «dove» del blocco «scena»), frase: la
##                frase dell'agente (dati/scena.json → frasi) }. Un tipo nuovo è una voce in più. Grandi: solo in mano
##                (in tasca non entrano); piccoli: anche in tasca, dove non si vedono (li trova solo una perquisizione).
##   contenitori: id → { nome, con_articolo?, uno fra arredo: id | oggetto: id | porta: id | nel_mondo: [x, y, z],
##                capienza, accetta: [tipi, "piccolo", "grande" o etichette] (vuoto = tutto), contenuto: "sempre" |
##                "aperto" | "mai" (quando si vede che cosa c'è dentro), apribile: { parte, proprieta, corsa } (la parte
##                mobile del modello: "rotation:y" in gradi, "position:z" in metri), posti: [[x, y, z]…] (dove stanno gli
##                oggetti, nel riferimento del modello; [x, y, z, ry] posati e girati attorno a Y, [x, y, z, rx, ry, rz]
##                appesi così come sono, col centro nel punto), posti_tipo: { tipo: [posti] } (i posti di un tipo solo,
##                contati a parte: i listelli e le tavole sulla stessa rastrelliera), parti: { tipo: nome di una parte del modello che fa le veci
##                dell'oggetto quando è dentro }, punto: [x, y, z] (dove si interagisce, nel riferimento del modello),
##                uscita: altro contenitore dove gli oggetti cadono dopo `caduta` secondi (lo scivolo), metti: "Butta %s
##                nello scivolo" (testo dell'azione), prendi: false (non si prende niente da qui) }
##                Il riferimento è il nodo del modello dell'arredo (davanti +Z, come nel .glb; se l'arredo è specchiato
##                la X si gira da sé), il nodo Porta, il modello dell'oggetto, o un punto del mondo (nel_mondo).
##                Per gli oggetti di scena (Gioco.scena) anche: priorita (dell'interagibile "cont:<id>", 0),
##                raccolta: true (quello che ci si mette sparisce: cestini, portavassoi, scaffali), privato: true con
##                proprietari: [personaggi] (gli armadietti: chi non è proprietario fruga nella roba di un altro),
##                dotazione: [tipi] (gli oggetti che ci sono dentro: nascono la prima volta che lo si apre, così non
##                pesano sullo stato; finché non è «dotato» le parti del modello che fanno le veci si vedono tutte).
##   serie:       nome → { nodo: nodo del modello in arredi.json, contenitore: {...} come sopra, mattina: tipo,
##                proprietari: { etichetta dell'arredo: [personaggi] } }: un contenitore per ogni arredo con quel nodo
##                (id = id dell'arredo), e con `mattina` un oggetto di quel tipo dentro ogni mattina (gli estintori
##                nelle staffe).
##   mattina:     [{ id, tipo, posto }]: dove sta ogni oggetto all'inizio di ogni giornata.
##   Un tipo con il blocco «scena» è un oggetto di scena (vedi src/gioco/scena.gd): ha un'origine (dove torna quando
##   lo si rimette a posto: rimetti) ed entra solo nei contenitori che lo nominano in «accetta» (tipo o etichetta).
##
## STATO CONDIVISO (Rete.stato, lo scrive il server)
##   "ogg/<id>"   { tipo, posto, origine? }   un oggetto del mondo (null: non c'è più); origine: un posto
##   "cont/<id>"  { aperto, dotato?, da? }    un contenitore apribile (da: chi l'ha aperto)
##   "inv/<A-D>"  { mano: tipo|"", tasche: [tipi], id_mano: id|"", id_tasche: [id] }   (il contratto di gioco.gd + gli id)
##
## POSTI (dove sta un oggetto)
##   { a: "terra", pos: Vector3, rot: float }            a terra o appoggiato in un punto (posizione nel mondo, rot_y)
##   { a: "arredo", arredo: id, pos: [x, y, z], rot: gradi }   appoggiato su un arredo, nel riferimento del modello: lo segue
##   { a: "mano", chi: "A".."D" }                         in mano (si vede: Giocatore.in_mano)
##   { a: "tasca", chi: "A".."D" }                        in tasca (non si vede)
##   { a: "dentro", in: id contenitore }
##   { a: "porta", porta: id }                            posato sotto una porta (il fermaporta la tiene aperta)
##   { a: "persona", id: int }                            in mano a una persona della simulazione
##   { a: "nessuno" }                                     fuori dal mondo (sequestrato, consumato, nella borsa del tecnico…)
##   tasca e dentro hanno anche `n`, l'ordine di arrivo (lo mette il sistema).
##
## INTERFACCIA (su tutti i computer)
##   signal spostato(id, prima: Dictionary, dopo: Dictionary)      un oggetto ha cambiato posto (prima {} = nuovo)
##   signal contenitore_aperto(id: String, aperto: bool)
##   func posto(id) -> Dictionary            func tipo_di(id) -> String           func esiste(id) -> bool
##   func ids() -> Array                      func di_tipo(tipo) -> Array          func definizione(tipo) -> Dictionary
##   func nome(id_o_tipo) -> String           func con_articolo(id_o_tipo) -> String
##   func grande(id_o_tipo) -> bool           func rubato(id_o_tipo) -> bool       func ha_etichetta(id_o_tipo, e) -> bool
##   func di(personaggio) -> { mano: id, tasche: [id] }          func in_mano(personaggio) -> String (id o "")
##   func ha(personaggio, tipo) -> String     (id dell'oggetto di quel tipo in mano o in tasca, "" se non ce l'ha)
##   func chi_ha(id) -> String                (il personaggio che lo ha in mano o in tasca, "" se nessuno)
##   func contenuto(contenitore) -> Array     (id, nell'ordine in cui sono entrati)
##   func contenitore(id) -> Dictionary       func aperto(contenitore) -> bool      func nodo(id) -> Node3D (il modello)
##   func nodo_contenitore(id) -> Node3D      func punto_contenitore(id) -> Vector3  func nome_contenitore(id, articolo := false)
##   func prendibile(id_o_tipo) -> bool       func icona(id_o_tipo) -> String        func su_porta(porta) -> String (id o "")
##   func operazioni_contenitore(personaggio, contenitore) -> [{ testo, fai }]   (quello che i tasti E/F farebbero)
##   func aggiungi_contenitore(id, def)       (su TUTTI i computer, uguale: come una voce di «contenitori»)
##   func puo_prendere(personaggio, id) -> String     func accetta(contenitore, id_oggetto) -> String   ("" = sì; se no il motivo)
## Esempio (la via, su tutti i computer): un contenitore nuovo sotto il lettino dell'infermeria, dove si nasconde il lassativo
##   Gioco.oggetti.aggiungi_contenitore("lettino", {"nome": "Lettino", "con_articolo": "il lettino",
##       "arredo": "infermeria_lettino", "capienza": 1, "accetta": ["piccolo"], "contenuto": "mai",
##       "metti": "Nascondi %s sotto il materasso", "punto": [0, 0.8, 0]})
## Solo server (restituiscono "" se fatto, altrimenti il motivo da mostrare):
##   signal entrato(oggetto, contenitore, personaggio)   signal uscito(oggetto, contenitore, personaggio)
##   signal preso(oggetto, personaggio)   signal posato(oggetto, personaggio)   signal dato(oggetto, da, a)
##   func crea(tipo, posto, id := "") -> String           func togli(id)                func sposta(id, posto, chi := "")
##   func prendi(personaggio, id) -> String               func lascia(personaggio) -> String     (a terra, davanti)
##   func scorri(personaggio) -> String                   (Q: quello piccolo in mano va in tasca, se c'è posto, se no si
##                                                         scambia con il primo in tasca; a mano vuota il primo in tasca va in mano)
##   func dai(da, a) -> String                            (quello che `da` ha in mano; la distanza la controlla interazioni)
##   func metti_dentro(personaggio, contenitore, id := "") -> String      func prendi_da(personaggio, contenitore, id) -> String
##   func posa_su_porta(personaggio, porta, id := "") -> String
##   func apri_contenitore(id, si := true, chi := "")     func sequestra(personaggio) -> Array (i tipi tolti)
##   func rimetti(id)          all'origine (senza origine, o con origine «nessuno», sparisce)
##   func cambia_tipo(id, tipo)                            (la bottiglia bevuta diventa la bottiglia vuota)
##   func crea_addosso(personaggio, tipo, origine := {}) -> String   un oggetto nuovo in mano (o in tasca)
## Lettura degli oggetti di scena (tutti): origine(id), scena(id_o_tipo) -> Dictionary (il blocco «scena», {} se non
##   lo è), dotato(cont), aperto_da(cont), privato(cont), proprio(personaggio, cont) -> bool,
##   altrui(personaggio, id) -> bool (l'oggetto viene dalla roba privata di un altro).
## Dove può stare un oggetto (tutti, per Gioco.scena.infrazione): zona(id_o_tipo) -> String (il gruppo di zone,
##   "ovunque" se non lo dice), lecito(id_o_tipo) -> bool, frase_posto(id_o_tipo) -> String, ha_posto(id_o_tipo) -> bool.
##   func ripristina()                                    (com'era la mattina: lo fa da sé a ogni Gioco.giorno_iniziato)
## Le azioni dei giocatori passano da Gioco.interazioni: interagibili "ogg:<id>" (prendi), "cont:<id>" (apri, metti
## dentro, prendi), "gioc:<A-D>" (dai). G (lascia) e Q (oggetto_successivo) sono richieste "ogg/lascia" e "ogg/scorri".

signal spostato(id: String, prima: Dictionary, dopo: Dictionary)
signal contenitore_aperto(id: String, aperto: bool)
signal entrato(oggetto: String, contenitore: String, personaggio: String)
signal uscito(oggetto: String, contenitore: String, personaggio: String)
signal preso(oggetto: String, personaggio: String)
signal posato(oggetto: String, personaggio: String)
signal dato(oggetto: String, da: String, a: String)

const FILE := "res://dati/oggetti.json"
const Vista := preload("res://src/gioco/oggetti/vista_oggetti.gd")

var tipi: Dictionary = {}
var contenitori: Dictionary = {}
var mattina: Array = []

var _oggetti: Dictionary = {}       # id → { tipo, posto, origine }: la copia dello stato
var _aperti: Dictionary = {}        # contenitore → bool
var _dotati: Dictionary = {}        # contenitore → true: la dotazione è già nata
var _aperto_da: Dictionary = {}     # contenitore → personaggio che l'ha aperto
var _vista: Node3D
var _n := 0                         # (server) ordine di arrivo in tasche e contenitori
var _sporchi: Dictionary = {}       # (server) personaggi con l'inventario da riscrivere
var _cadute := 0                    # (server) generazione delle cadute in corso (scivolo): ripristina le annulla


func _ready() -> void:
	Gioco.iscrivi("oggetti", self)
	_leggi_catalogo()
	_vista = Vista.new()
	_vista.name = "Vista"
	_vista.sistema = self
	add_child(_vista)
	for k in Rete.stato:
		if String(k).begins_with("ogg/") or String(k).begins_with("cont/"):
			_su_stato(k, Rete.stato[k])
	Rete.stato_cambiato.connect(_su_stato)
	Rete.richiesta.connect(_su_richiesta)
	Gioco.giorno_iniziato.connect(_su_giorno)
	if Gioco.sono_server():
		var vuoto := true
		for k in Rete.stato:
			if String(k).begins_with("ogg/"):
				vuoto = false
				_n = maxi(_n, int((Rete.stato[k] as Dictionary).get("posto", {}).get("n", 0)))
		if vuoto:
			ripristina()
		else:
			for p in Gioco.PERSONAGGI:
				_sporchi[p] = true
			_aggiorna_inventari()
	_collega.call_deferred()


func _leggi_catalogo() -> void:
	var f := FileAccess.open(FILE, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	if not d is Dictionary:
		push_error("Oggetti: non riesco a leggere %s" % FILE)
		return
	tipi = d.get("tipi", {})
	contenitori = d.get("contenitori", {})
	mattina = d.get("mattina", [])
	_espandi_serie(d.get("serie", {}))


## Le serie del catalogo: un contenitore per ogni arredo con quel nodo (e il suo oggetto della mattina).
func _espandi_serie(serie: Dictionary) -> void:
	if serie.is_empty():
		return
	var arredi: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dati/arredi.json"))
	if not arredi is Array:
		return
	for nome in serie:
		if not serie[nome] is Dictionary:
			continue          # le note
		var s: Dictionary = serie[nome]
		var proprietari: Dictionary = s.get("proprietari", {})
		for v in arredi:
			if String(v.get("nodo", "")) != String(s.get("nodo", "")):
				continue
			var id := String(v["id"])
			var c: Dictionary = (s.get("contenitore", {}) as Dictionary).duplicate(true)
			c["arredo"] = id
			c["serie"] = nome
			c["piano"] = String(v.get("piano", "pt"))
			if c.get("privato", false):
				var chi: Array = []
				for e in v.get("etichette", []):
					chi.append_array(proprietari.get(String(e), []))
				c["proprietari"] = chi
			contenitori[id] = c
			if s.has("mattina"):
				var t := String(s["mattina"])
				var p := {"a": "dentro", "in": id}
				mattina.append({"id": "%s_in_%s" % [t, id], "tipo": t, "posto": p, "origine": p})


## Quando tutti i sistemi ci sono: gli interagibili generici (prendere, contenitori, dare).
func _collega() -> void:
	_vista.prepara_contenitori()
	var ia: Node = Gioco.interazioni
	if ia == null:
		return
	for c in contenitori:
		_registra_contenitore(c)
	for p in Gioco.PERSONAGGI:
		_registra_giocatore(p)
	for id in _oggetti:
		_aggiorna_interagibile(id)


# =====================================================================================================================
# Lettura (tutti)
# =====================================================================================================================

func posto(id: String) -> Dictionary:
	return (_oggetti[id]["posto"] as Dictionary).duplicate(true) if _oggetti.has(id) else {}


func tipo_di(id: String) -> String:
	return String(_oggetti[id]["tipo"]) if _oggetti.has(id) else ""


func esiste(id: String) -> bool:
	return _oggetti.has(id)


func ids() -> Array:
	return _oggetti.keys()


func di_tipo(tipo: String) -> Array:
	var out := []
	for id in _oggetti:
		if _oggetti[id]["tipo"] == tipo:
			out.append(id)
	return out


func definizione(tipo: String) -> Dictionary:
	return tipi.get(tipo, {})


func _def(id_o_tipo: String) -> Dictionary:
	if tipi.has(id_o_tipo):
		return tipi[id_o_tipo]
	return tipi.get(tipo_di(id_o_tipo), {})


func nome(id_o_tipo: String) -> String:
	return String(_def(id_o_tipo).get("nome", id_o_tipo))


func con_articolo(id_o_tipo: String) -> String:
	var d := _def(id_o_tipo)
	return String(d.get("con_articolo", String(d.get("nome", id_o_tipo)).to_lower()))


func grande(id_o_tipo: String) -> bool:
	return bool(_def(id_o_tipo).get("grande", false))


func rubato(id_o_tipo: String) -> bool:
	return bool(_def(id_o_tipo).get("rubato", false))


func prendibile(id_o_tipo: String) -> bool:
	return bool(_def(id_o_tipo).get("prendibile", true))


func ha_etichetta(id_o_tipo: String, etichetta: String) -> bool:
	return etichetta in _def(id_o_tipo).get("etichette", [])


func icona(id_o_tipo: String) -> String:
	return String(_def(id_o_tipo).get("icona", ""))


## Il blocco «scena» del tipo ({} se non è un oggetto di scena).
func scena(id_o_tipo: String) -> Dictionary:
	return _def(id_o_tipo).get("scena", {})


## Dove l'oggetto può stare in mano a un detenuto, un gruppo di dati/scena.json → zone: il «dove» del blocco «scena»
## (gli oggetti di scena, anche quelli che si aggiungono: «officina», «mensa»…) o il «dove» del tipo (gli oggetti della
## via: il piede di porco «officina», le chiavi del tecnico «nessuna»); "ovunque" se il tipo non dice niente.
func zona(id_o_tipo: String) -> String:
	var d := _def(id_o_tipo)
	var sc: Dictionary = d.get("scena", {})
	return String(sc.get("dove", d.get("dove", "ovunque")))


## Tenerlo in mano è lecito (false: sempre un'infrazione, come l'estintore).
func lecito(id_o_tipo: String) -> bool:
	var d := _def(id_o_tipo)
	return bool((d.get("scena", {}) as Dictionary).get("lecito", d.get("lecito", true)))


## La frase dell'agente che lo vede fuori posto (una chiave di dati/scena.json → frasi), "" = quella comune.
func frase_posto(id_o_tipo: String) -> String:
	var d := _def(id_o_tipo)
	return String((d.get("scena", {}) as Dictionary).get("frase", d.get("frase", "")))


## L'oggetto ha un posto (un oggetto di scena, o un tipo con «dove»): fuori da lì, in mano, è un'infrazione.
func ha_posto(id_o_tipo: String) -> bool:
	return not scena(id_o_tipo).is_empty() or _def(id_o_tipo).has("dove")


## Dove torna l'oggetto quando lo si rimette a posto ({} se non ha un'origine).
func origine(id: String) -> Dictionary:
	return (_oggetti[id].get("origine", {}) as Dictionary).duplicate(true) if _oggetti.has(id) else {}


func dotato(cont: String) -> bool:
	return bool(_dotati.get(cont, false))


func aperto_da(cont: String) -> String:
	return String(_aperto_da.get(cont, "")) if aperto(cont) else ""


func privato(cont: String) -> bool:
	return bool(contenitore(cont).get("privato", false))


## Il contenitore è roba del personaggio (o di nessuno in particolare).
func proprio(personaggio: String, cont: String) -> bool:
	return not privato(cont) or personaggio in contenitore(cont).get("proprietari", [])


## L'oggetto viene dalla roba privata di qualcun altro (un armadietto non suo).
func altrui(personaggio: String, id: String) -> bool:
	var o := origine(id)
	return o.get("a") == "dentro" and not proprio(personaggio, String(o.get("in", "")))


## { mano: id o "", tasche: [id] } (le tasche nell'ordine in cui ci sono entrati gli oggetti).
func di(personaggio: String) -> Dictionary:
	var mano := ""
	var tasche := []
	for id in _oggetti:
		var p: Dictionary = _oggetti[id]["posto"]
		if p.get("chi", "") != personaggio:
			continue
		if p.get("a") == "mano":
			mano = id
		elif p.get("a") == "tasca":
			tasche.append(id)
	tasche.sort_custom(func(x: String, y: String) -> bool: return _ordine(x) < _ordine(y))
	return {"mano": mano, "tasche": tasche}


func in_mano(personaggio: String) -> String:
	return String(di(personaggio)["mano"])


func ha(personaggio: String, tipo: String) -> String:
	var d := di(personaggio)
	for id in [d["mano"]] + d["tasche"]:
		if id != "" and tipo_di(id) == tipo:
			return id
	return ""


func chi_ha(id: String) -> String:
	var p := posto(id)
	return String(p.get("chi", "")) if p.get("a", "") in ["mano", "tasca"] else ""


func contenuto(cont: String) -> Array:
	var out := []
	for id in _oggetti:
		var p: Dictionary = _oggetti[id]["posto"]
		if p.get("a") == "dentro" and p.get("in") == cont:
			out.append(id)
	out.sort_custom(func(x: String, y: String) -> bool: return _ordine(x) < _ordine(y))
	return out


func _ordine(id: String) -> int:
	return int(_oggetti[id]["posto"].get("n", 0)) if _oggetti.has(id) else 0


func contenitore(id: String) -> Dictionary:
	return contenitori.get(id, {})


func aperto(cont: String) -> bool:
	var d := contenitore(cont)
	if d.is_empty():
		return false
	if not d.has("apribile"):
		return true
	return bool(_aperti.get(cont, false))


## Il modello 3D dell'oggetto, dove sta adesso (null se non si vede).
func nodo(id: String) -> Node3D:
	return _vista.nodo(id)


## Il nodo di riferimento di un contenitore (il modello dell'arredo, la porta, il modello dell'oggetto).
func nodo_contenitore(cont: String) -> Node3D:
	return _vista.riferimento(cont)


## Il punto dove si interagisce con un contenitore, nel mondo.
func punto_contenitore(cont: String) -> Vector3:
	return _vista.punto_contenitore(cont)


## Un contenitore nuovo (o ridefinito): va chiamato su TUTTI i computer con gli stessi dati.
func aggiungi_contenitore(id: String, def: Dictionary) -> void:
	contenitori[id] = def
	if is_inside_tree():
		_vista.prepara_contenitore(id)
		if Gioco.interazioni:
			_registra_contenitore(id)


func nome_contenitore(cont: String, articolo: bool = false) -> String:
	var d := contenitore(cont)
	var n := String(d.get("nome", cont))
	return String(d.get("con_articolo", n.to_lower())) if articolo else n


## "" se il personaggio può prendere l'oggetto (a terra, posato, in mano a nessuno), altrimenti il motivo.
func puo_prendere(personaggio: String, id: String) -> String:
	if not _oggetti.has(id):
		return "Non c'è più."
	if not prendibile(id):
		return "Non è roba tua."
	var p := posto(id)
	if p.get("a") in ["mano", "tasca", "persona", "nessuno"]:
		return "Non si può prendere."
	return _spazio_per(personaggio, id)


## Dove andrebbe l'oggetto preso: "" se c'è posto (in mano, o in tasca se è piccolo), altrimenti il motivo.
func _spazio_per(personaggio: String, id: String) -> String:
	var d := di(personaggio)
	if d["mano"] == "":
		return ""
	var tasche_piene: bool = d["tasche"].size() >= Regole.TASCHE
	if not grande(d["mano"]) and not tasche_piene:
		return ""
	if not grande(id) and not tasche_piene:
		return ""
	if tasche_piene:
		return "Hai le mani occupate e le tasche piene."
	return "Hai già in mano %s." % con_articolo(d["mano"])


## "" se il contenitore accetta l'oggetto (tipo, capienza), altrimenti il motivo.
func accetta(cont: String, id: String) -> String:
	var d := contenitore(cont)
	if d.is_empty():
		return "Non c'è."
	if d.has("apribile") and not aperto(cont):
		return "È chiuso."
	var lista: Array = d.get("accetta", [])
	var t := tipo_di(id)
	var di_scena := not scena(id).is_empty()
	if not lista.is_empty() or di_scena:
		# gli oggetti di scena entrano solo dove sono nominati (il tipo o un'etichetta), non in «piccolo» o «tutto»
		var va := t in lista or (not di_scena and (("piccolo" in lista and not grande(id)) or ("grande" in lista and grande(id))))
		for e in _def(id).get("etichette", []):
			if e in lista:
				va = true
		if not va:
			return "%s qui non ci va." % nome(id)
	if not d.get("raccolta", false) and contenuto(cont).size() >= int(d.get("capienza", 1)):
		return "È pieno."
	return ""


# =====================================================================================================================
# Server: oggetti
# =====================================================================================================================

## Crea un oggetto nel mondo e ne restituisce l'id (quello dato, o "<tipo>_<n>"). `origine`: dove torna quando lo
## si rimette a posto (gli oggetti di scena; {} = da nessuna parte: rimesso a posto, sparisce).
func crea(tipo: String, posto_: Dictionary, id: String = "", origine_: Dictionary = {}) -> String:
	if not Gioco.sono_server():
		push_error("Oggetti.crea: solo il server")
		return ""
	if not tipi.has(tipo):
		push_warning("Oggetti.crea: tipo sconosciuto %s" % tipo)
	if id.is_empty():
		var k := 1
		while _oggetti.has("%s_%d" % [tipo, k]):
			k += 1
		id = "%s_%d" % [tipo, k]
	var p := _con_ordine(posto_)
	_scrivi(id, tipo, p, origine_)
	_segna(p)
	_aggiorna_inventari()
	if p.get("a") == "dentro":
		entrato.emit(id, String(p["in"]), "")
	return id


## Un oggetto nuovo di quel tipo addosso al personaggio (in mano, o in tasca come prendi): "" o il motivo.
func crea_addosso(personaggio: String, tipo: String, origine_: Dictionary = {}) -> String:
	if not Gioco.sono_server():
		return "Solo il server."
	var motivo := _spazio_per(personaggio, tipo)
	if motivo != "":
		return motivo
	var id := crea(tipo, {"a": "nessuno"}, "", origine_)
	_metti_addosso(personaggio, id, personaggio)
	_aggiorna_inventari()
	preso.emit(id, personaggio)
	return ""


## Rimette l'oggetto dov'era all'origine (la staffa, l'armadietto, il banco); senza origine sparisce.
func rimetti(id: String) -> void:
	if not Gioco.sono_server() or not _oggetti.has(id):
		return
	var o := origine(id)
	if o.is_empty() or o.get("a", "nessuno") == "nessuno":
		togli(id)
		return
	if o.get("a") == "dentro" and contenitore(String(o.get("in", ""))).get("raccolta", false):
		togli(id)
		return
	if o.get("a") == "dentro" and posto(id).get("a") == "dentro" and posto(id).get("in", "") == o.get("in", ""):
		return          # è già nel suo contenitore
	if o.get("a") == "dentro":
		# se al suo posto c'è un altro oggetto venuto da fuori (l'estintore di un'altra staffa), quello torna al suo
		var c := String(o.get("in", ""))
		for x in contenuto(c):
			if contenuto(c).size() >= int(contenitore(c).get("capienza", 1)) and String(origine(x).get("in", "")) != c:
				rimetti(x)
	_sposta(id, o)
	_aggiorna_inventari()


## Lo stesso oggetto diventa un altro tipo, dove sta (la bottiglia bevuta, il vassoio mangiato).
func cambia_tipo(id: String, tipo: String) -> void:
	if not Gioco.sono_server() or not _oggetti.has(id):
		return
	var p := posto(id)
	_scrivi(id, tipo, p, origine(id))
	_segna(p)
	_aggiorna_inventari()


## Toglie un oggetto dal mondo (la chiave sparisce dallo stato).
func togli(id: String) -> void:
	if not Gioco.sono_server() or not _oggetti.has(id):
		return
	var p := posto(id)
	Rete.imposta_stato("ogg/" + id, null)
	_segna(p)
	_aggiorna_inventari()
	if p.get("a") == "dentro":
		uscito.emit(id, String(p["in"]), "")


## Mette un oggetto in un posto qualsiasi (per la regia). `chi` è il personaggio che lo fa, per i segnali.
func sposta(id: String, posto_: Dictionary, chi: String = "") -> void:
	if not Gioco.sono_server():
		push_error("Oggetti.sposta: solo il server")
		return
	_sposta(id, posto_, chi)
	_aggiorna_inventari()


func _sposta(id: String, posto_: Dictionary, chi: String = "") -> void:
	if not _oggetti.has(id):
		push_warning("Oggetti: non c'è l'oggetto %s" % id)
		return
	var prima := posto(id)
	var dopo := _con_ordine(posto_)
	_scrivi(id, tipo_di(id), dopo, origine(id))
	_segna(prima)
	_segna(dopo)
	var era_in := String(prima.get("in", "")) if prima.get("a") == "dentro" else ""
	var ora_in := String(dopo.get("in", "")) if dopo.get("a") == "dentro" else ""
	if era_in != ora_in:
		if era_in != "":
			uscito.emit(id, era_in, chi)
		if ora_in != "":
			entrato.emit(id, ora_in, chi)


func _con_ordine(p: Dictionary) -> Dictionary:
	var q := p.duplicate(true)
	if q.get("a") in ["tasca", "dentro"] and not q.has("n"):
		_n += 1
		q["n"] = _n
	if q.get("a") == "terra" and q.get("pos") is Array:
		var a: Array = q["pos"]
		q["pos"] = Vector3(float(a[0]), float(a[1]), float(a[2]))
	return q


func _scrivi(id: String, tipo: String, p: Dictionary, origine_: Dictionary = {}) -> void:
	var v := {"tipo": tipo, "posto": p}
	if not origine_.is_empty():
		v["origine"] = origine_
	Rete.imposta_stato("ogg/" + id, v)


func _segna(p: Dictionary) -> void:
	var c := String(p.get("chi", ""))
	if c != "":
		_sporchi[c] = true


func _aggiorna_inventari() -> void:
	for c in _sporchi:
		var d := di(c)
		var tasche := []
		for id in d["tasche"]:
			tasche.append(tipo_di(id))
		Rete.imposta_stato("inv/" + c, {"mano": tipo_di(d["mano"]) if d["mano"] != "" else "", "tasche": tasche,
			"id_mano": d["mano"], "id_tasche": d["tasche"]})
	_sporchi.clear()


## In mano a `chi`: se la mano è occupata da un oggetto piccolo, quello va in tasca; se l'oggetto nuovo è piccolo e la
## mano è occupata da uno grande, il nuovo va in tasca.
func _metti_addosso(chi: String, id: String, da_chi: String = "") -> String:
	var motivo := _spazio_per(chi, id)
	if motivo != "":
		return motivo
	var d := di(chi)
	if d["mano"] == "":
		_sposta(id, {"a": "mano", "chi": chi}, da_chi)
	elif not grande(d["mano"]) and d["tasche"].size() < Regole.TASCHE:
		_sposta(d["mano"], {"a": "tasca", "chi": chi}, da_chi)
		_sposta(id, {"a": "mano", "chi": chi}, da_chi)
	else:
		_sposta(id, {"a": "tasca", "chi": chi}, da_chi)
	return ""


func prendi(personaggio: String, id: String) -> String:
	var motivo := puo_prendere(personaggio, id)
	if motivo != "":
		return motivo
	motivo = _metti_addosso(personaggio, id, personaggio)
	_aggiorna_inventari()
	if motivo == "":
		preso.emit(id, personaggio)
	return motivo


## Posa a terra, davanti ai piedi, quello che il personaggio ha in mano.
func lascia(personaggio: String) -> String:
	var id := in_mano(personaggio)
	if id == "":
		return "Non hai niente in mano."
	var g := Gioco.giocatore(personaggio)
	if g == null:
		return "Non c'è il personaggio."
	# (il server non vede `bloccato` dei giocatori degli altri: guarda i movimenti guidati)
	if g.bloccato or (Gioco.movimenti != null and not Gioco.movimenti.movimento(personaggio).is_empty()):
		return "Non adesso."
	var dove := _di_qua(g.global_position, g.global_position + g.davanti() * 0.45)
	dove.y = _pavimento(dove, g.global_position.y)
	_sposta(id, {"a": "terra", "pos": dove, "rot": g.rotation.y}, personaggio)
	_aggiorna_inventari()
	posato.emit(id, personaggio)
	return ""


## Il punto dove posare, di qua da quello che c'è fra i piedi e `a` (un muro, le sbarre di un'inferriata, un mobile):
## a un passo da un muro sottile o da un'inferriata, 45 cm davanti ai piedi sono già dall'altra parte.
func _di_qua(da: Vector3, a: Vector3) -> Vector3:
	var mondo := get_viewport().world_3d if get_viewport() else null
	if mondo == null:
		return a
	var su := Vector3.UP * 0.3
	var r := mondo.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(da + su, a + su, Mondo.STRATO_MONDO))
	if r.is_empty():
		return a
	var verso := Vector3(a.x - da.x, 0.0, a.z - da.z).normalized()
	var p: Vector3 = (r["position"] as Vector3) - su - verso * 0.12
	return Vector3(p.x, a.y, p.z) if (p - da).dot(verso) > 0.0 else Vector3(da.x, a.y, da.z)


## La quota del pavimento sotto un punto (o `predefinita` se non lo trova).
func _pavimento(p: Vector3, predefinita: float) -> float:
	var mondo := get_viewport().world_3d if get_viewport() else null
	if mondo == null:
		return predefinita
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p + Vector3.DOWN * 1.2, Mondo.STRATO_MONDO)
	var r := mondo.direct_space_state.intersect_ray(q)
	return float((r["position"] as Vector3).y) if not r.is_empty() else predefinita


## Q: quello che si ha in mano va in tasca (se è piccolo e c'è posto: la mano resta vuota); a mano vuota il primo
## oggetto della tasca va in mano; con le tasche piene si scambiano (la mano in fondo alla tasca, il primo in mano).
## Così in tasca si può sempre mettere via un oggetto piccolo, anche il primo (in tasca non si vede: REGOLE.md).
func scorri(personaggio: String) -> String:
	var d := di(personaggio)
	var tasche: Array = d["tasche"]
	if d["mano"] == "" and tasche.is_empty():
		return "Non hai niente."
	if d["mano"] != "" and grande(d["mano"]):
		return "%s non entra in tasca." % nome(d["mano"])
	if d["mano"] != "":
		_sposta(d["mano"], {"a": "tasca", "chi": personaggio}, personaggio)
		if tasche.size() < Regole.TASCHE:
			_aggiorna_inventari()
			return ""
	_sposta(tasche[0], {"a": "mano", "chi": personaggio}, personaggio)
	_aggiorna_inventari()
	return ""


## Dà a `a` quello che `da` ha in mano (va nella mano di `a`, o in tasca se ha la mano occupata e l'oggetto è piccolo).
func dai(da: String, a: String) -> String:
	if da == a:
		return "Non puoi darlo a te stesso."
	var id := in_mano(da)
	if id == "":
		return "Non hai niente in mano."
	var motivo := _spazio_per(a, id)
	if motivo != "":
		return "%s non può prenderlo: %s" % [a, motivo.to_lower()]
	_metti_addosso(a, id, da)
	_aggiorna_inventari()
	dato.emit(id, da, a)
	return ""


## Mette in un contenitore quello che il personaggio ha in mano (o l'oggetto `id` che ha addosso).
func metti_dentro(personaggio: String, cont: String, id: String = "") -> String:
	if id == "":
		id = in_mano(personaggio)
	if id == "" or chi_ha(id) != personaggio:
		return "Non hai niente in mano."
	var motivo := accetta(cont, id)
	if motivo != "":
		return motivo
	_sposta(id, {"a": "dentro", "in": cont}, personaggio)
	_aggiorna_inventari()
	var d := contenitore(cont)
	if d.get("raccolta", false):
		togli(id)          # nel cestino, sul portavassoi, nello scaffale: non si vede più e non si riprende
		return ""
	if d.has("porta") and Gioco.porte and not Gioco.porte.aperta(String(d["porta"])):
		Gioco.porte.apri(String(d["porta"]), 1.2)       # lo sportello dello scivolo si apre e ricade
	if d.has("uscita"):
		_cadi(id, cont, String(d["uscita"]), float(d.get("caduta", 1.0)), personaggio)
	return ""


func _cadi(id: String, da: String, a: String, secondi: float, chi: String) -> void:
	var gen := _cadute
	await get_tree().create_timer(secondi, false).timeout
	if gen != _cadute or not _oggetti.has(id):
		return
	var p := posto(id)
	if p.get("a") == "dentro" and p.get("in") == da:
		_sposta(id, {"a": "dentro", "in": a}, chi)
		_aggiorna_inventari()


## Prende un oggetto da un contenitore (il primo che si può prendere, se `id` è vuoto).
func prendi_da(personaggio: String, cont: String, id: String = "") -> String:
	var d := contenitore(cont)
	if d.is_empty():
		return "Non c'è."
	if d.has("apribile") and not aperto(cont):
		return "È chiuso."
	if d.get("prendi", true) == false:
		return "Da qui non si prende niente."
	var dentro := contenuto(cont).filter(func(x: String) -> bool: return prendibile(x))
	if id == "":
		if dentro.is_empty():
			return "È vuoto."
		id = dentro[0]
	if not id in dentro:
		return "Non c'è."
	var motivo := _spazio_per(personaggio, id)
	if motivo != "":
		return motivo
	_metti_addosso(personaggio, id, personaggio)
	_aggiorna_inventari()
	preso.emit(id, personaggio)
	return ""


## Posa sotto una porta l'oggetto `id` che il personaggio ha addosso (o il primo fermaporta che ha, o quello in mano).
func posa_su_porta(personaggio: String, porta: String, id: String = "") -> String:
	if id == "":
		for x in [in_mano(personaggio)] + di(personaggio)["tasche"]:
			if x != "" and ha_etichetta(x, "fermaporta"):
				id = x
				break
	if id == "":
		id = in_mano(personaggio)
	if id == "" or chi_ha(id) != personaggio:
		return "Non hai niente da posare."
	for x in _oggetti:
		var p: Dictionary = _oggetti[x]["posto"]
		if p.get("a") == "porta" and p.get("porta") == porta:
			return "C'è già %s." % con_articolo(x)
	_sposta(id, {"a": "porta", "porta": porta}, personaggio)
	_aggiorna_inventari()
	posato.emit(id, personaggio)
	return ""


## L'oggetto posato sotto una porta ("" se non ce n'è).
func su_porta(porta: String) -> String:
	for x in _oggetti:
		var p: Dictionary = _oggetti[x]["posto"]
		if p.get("a") == "porta" and p.get("porta") == porta:
			return x
	return ""


func apri_contenitore(cont: String, si: bool = true, chi: String = "") -> void:
	var d := contenitore(cont)
	if not Gioco.sono_server() or not d.has("apribile"):
		return
	var v := {"aperto": si}
	if d.has("dotazione"):
		if si and not dotato(cont):
			# la dotazione nasce la prima volta che lo si apre (dentro, con l'origine qui)
			for t in d["dotazione"]:
				crea(String(t), {"a": "dentro", "in": cont}, "", {"a": "dentro", "in": cont})
		if si or dotato(cont):
			v["dotato"] = true
	if si and chi != "":
		v["da"] = chi
	Rete.imposta_stato("cont/" + cont, v)


## Toglie al personaggio gli oggetti rubati (mano e tasche): spariscono per la giornata. Restituisce i loro tipi.
func sequestra(personaggio: String) -> Array:
	var tolti := []
	var d := di(personaggio)
	for id in [d["mano"]] + d["tasche"]:
		if id != "" and rubato(id):
			tolti.append(tipo_di(id))
			_sposta(id, {"a": "nessuno"})
	_aggiorna_inventari()
	return tolti


## Tutto com'era la mattina: gli oggetti di `mattina` al loro posto, gli altri via, i contenitori chiusi.
func ripristina() -> void:
	if not Gioco.sono_server():
		return
	_cadute += 1
	var tenere := {}
	for v in mattina:
		tenere[String(v["id"])] = true
	for id in _oggetti.keys():
		if not tenere.has(id):
			Rete.imposta_stato("ogg/" + id, null)
	for v in mattina:
		_scrivi(String(v["id"]), String(v["tipo"]), _con_ordine(v["posto"]), v.get("origine", {}))
	for k in Rete.stato.keys():
		if String(k).begins_with("cont/"):
			Rete.imposta_stato(k, null)
	for p in Gioco.PERSONAGGI:
		_sporchi[p] = true
	_aggiorna_inventari()


func _su_giorno(_giorno: int) -> void:
	ripristina()


# =====================================================================================================================
# Stato e richieste
# =====================================================================================================================

func _su_stato(chiave: String, valore: Variant) -> void:
	if chiave.begins_with("ogg/"):
		var id := chiave.substr(4)
		var prima := posto(id)
		if valore is Dictionary:
			_oggetti[id] = {"tipo": String(valore.get("tipo", "")), "posto": (valore.get("posto", {}) as Dictionary).duplicate(true)}
			if valore.get("origine") is Dictionary:
				_oggetti[id]["origine"] = (valore["origine"] as Dictionary).duplicate(true)
		else:
			_oggetti.erase(id)
		var dopo := posto(id)
		_vista.aggiorna(id, prima)
		if is_inside_tree() and Gioco.interazioni:
			_aggiorna_interagibile(id)
		spostato.emit(id, prima, dopo)
	elif chiave.begins_with("cont/"):
		var c := chiave.substr(5)
		var si := valore is Dictionary and bool(valore.get("aperto", false))
		_aperti[c] = si
		_dotati[c] = valore is Dictionary and bool(valore.get("dotato", false))
		_aperto_da[c] = String(valore.get("da", "")) if valore is Dictionary else ""
		_vista.anima_contenitore(c, si)
		contenitore_aperto.emit(c, si)


func _su_richiesta(peer: int, azione: StringName, _arg: Dictionary) -> void:
	var chi := Rete.giocatore_di(peer)
	var motivo := ""
	match azione:
		&"ogg/lascia":
			motivo = lascia(chi) if chi != "" else "Non controlli nessuno."
		&"ogg/scorri":
			motivo = scorri(chi) if chi != "" else "Non controlli nessuno."
		_:
			return
	if motivo != "" and chi != "":
		Gioco.messaggio(motivo, chi, "avviso")


func _process(_dt: float) -> void:
	var g := Gioco.giocatore(Gioco.mio())
	if g == null or not g.comandi_attivi or g.bloccato:
		return
	if Gioco.interfaccia and Gioco.interfaccia.has_method("modale_aperto") and Gioco.interfaccia.modale_aperto():
		return
	var menu := Gioco.partita().get_node_or_null("MenuPartita") if Gioco.partita() else null
	if menu and menu.has_method("aperto") and menu.aperto():
		return
	if Input.is_action_just_pressed("lascia"):
		Rete.chiedi(&"ogg/lascia")
	if Input.is_action_just_pressed("oggetto_successivo"):
		Rete.chiedi(&"ogg/scorri")


# =====================================================================================================================
# Interagibili generici
# =====================================================================================================================

func _aggiorna_interagibile(id: String) -> void:
	var ia: Node = Gioco.interazioni
	var k := "ogg:" + id
	var p := posto(id)
	if p.is_empty() or not p.get("a") in ["terra", "arredo", "porta"] or not prendibile(id):
		ia.togli(k)
		return
	ia.aggiungi(k, {
		"priorita": -1 if p.get("a") == "porta" else 0,
		"nome": func() -> String: return nome(id),
		"posizione": func() -> Vector3: return _vista.posizione(id),
		"evidenzia": func() -> Node3D: return _vista.nodo(id),
		"raggio": Regole.DISTANZA_INTERAZIONE + 0.2,
		"azioni": [{
			"testo": func() -> String: return "Prendi " + con_articolo(id),
			"se": func(chi: String) -> bool: return puo_prendere(chi, id) == "",
			"no": func(chi: String) -> String: return puo_prendere(chi, id),
			"fai": func(chi: String) -> void: _esito(chi, prendi(chi, id)),
			"anim": "raccogli",
		}],
	})


func _esito(chi: String, motivo: String) -> void:
	if motivo != "":
		Gioco.messaggio(motivo, chi, "avviso")


## Le operazioni possibili su un contenitore per `chi`, nell'ordine in cui vanno sui tasti: [{ testo, fai }].
func operazioni_contenitore(chi: String, cont: String) -> Array:
	var d := contenitore(cont)
	var out := []
	var apribile := d.has("apribile")
	if apribile and not aperto(cont):
		out.append({"testo": "Apri " + nome_contenitore(cont, true), "fai": func() -> void: apri_contenitore(cont, true, chi)})
		return out
	var m := in_mano(chi)
	if m != "" and accetta(cont, m) == "":
		var modello := String(d.get("metti", "Metti %s qui"))
		out.append({"testo": modello % con_articolo(m), "fai": func() -> void: _esito(chi, metti_dentro(chi, cont, m))})
	if d.get("prendi", true) != false:
		var dentro := contenuto(cont).filter(func(x: String) -> bool: return prendibile(x))
		if dentro.size() == 1:
			var x: String = dentro[0]
			out.append({"testo": "Prendi " + con_articolo(x), "fai": func() -> void: _esito(chi, prendi_da(chi, cont, x))})
		elif dentro.size() > 1:
			out.append({"testo": "Prendi qualcosa", "fai": func() -> void: _scegli_da(chi, cont)})
	if apribile:
		out.append({"testo": "Chiudi " + nome_contenitore(cont, true), "fai": func() -> void: apri_contenitore(cont, false)})
	elif out.is_empty() and m != "":
		out.append({"testo": "", "no": accetta(cont, m)})
	return out


func _scegli_da(chi: String, cont: String) -> void:
	var dentro := contenuto(cont).filter(func(x: String) -> bool: return prendibile(x))
	var nomi := []
	for x in dentro:
		nomi.append(nome(x))
	Gioco.interazioni.scegli(chi, "Che cosa prendi?", nomi, func(i: int) -> void:
		if i >= 0 and i < dentro.size():
			_esito(chi, prendi_da(chi, cont, dentro[i])))


func _registra_contenitore(cont: String) -> void:
	var d := contenitore(cont)
	if d.is_empty():
		return
	var azione := func(i: int) -> Dictionary:
		return {
			"testo": func(chi: String) -> String:
				var ops := operazioni_contenitore(chi, cont)
				return String(ops[i]["testo"]) if i < ops.size() else "",
			"fai": func(chi: String) -> void:
				var ops := operazioni_contenitore(chi, cont)
				if i < ops.size() and ops[i].has("fai"):
					(ops[i]["fai"] as Callable).call(),
			"anim": "interagisci",
		}
	Gioco.interazioni.aggiungi("cont:" + cont, {
		"priorita": float(d.get("priorita", 0.0)),
		"nome": func() -> String: return nome_contenitore(cont),
		"posizione": func() -> Vector3: return _vista.punto_contenitore(cont),
		"evidenzia": func() -> Node3D: return _vista.evidenziabile(cont),
		"visibile": func() -> bool: return _vista.visibile(cont),
		"raggio": float(d.get("raggio", Regole.DISTANZA_INTERAZIONE + 0.3)),
		"azioni": [azione.call(0), azione.call(1)],
	})


func _registra_giocatore(p: String) -> void:
	Gioco.interazioni.aggiungi("gioc:" + p, {
		"giocatore": p, "priorita": 2,
		"nome": func() -> String: return "%s · %s" % [p, String(Rete.LAVORI.get(p, ""))],
		"visibile": func(chi: String) -> bool: return chi != p,
		"azioni": [{
			"testo": func(chi: String) -> String:
				var m := in_mano(chi)
				return "" if m == "" else "Dai %s a %s" % [con_articolo(m), p],
			"se": func(chi: String) -> bool: return _spazio_per(p, in_mano(chi)) == "",
			"no": func(chi: String) -> String: return "%s ha le mani occupate" % p if _spazio_per(p, in_mano(chi)) != "" else "",
			"fai": func(chi: String) -> void: _esito(chi, dai(chi, p)),
			"anim": "interagisci",
		}],
	})
