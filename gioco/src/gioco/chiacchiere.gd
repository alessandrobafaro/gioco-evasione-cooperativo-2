extends Node
## Chiacchiere (Gioco.chiacchiere) — fermarsi a parlare con le guardie (REGOLE.md, «Parlare con le guardie»). Vive in
## Partita/Regole su ogni computer (gli interagibili sono di tutti); decide SOLO il server.
##
## E «Parla» su un agente (interagibile "chiacchiere:agenti"): l'agente si ferma dov'è, si gira verso chi gli parla e
## dice una battuta (dati/chiacchiere.json), nel pannello delle frasi dell'HUD di chi parla e dei compagni vicini. Resta
## fermo Regole.CHIACCHIERA_SECONDI, o finché nessuno di quelli che gli hanno parlato è più entro
## Regole.CHIACCHIERA_DISTANZA sullo stesso piano, poi riprende la sua giornata da dove era (o il compito nuovo, se
## intanto è cambiato l'orario): Sim.trattieni / Sim.rilascia. Un'altra battuta (anche di un altro giocatore, verso cui
## l'agente si gira) rinnova la sosta, ma una chiacchierata dura al più Regole.CHIACCHIERA_MASSIMO_SECONDI; finita, per
## Regole.CHIACCHIERA_PAUSA_SECONDI quell'agente non si ferma più («Non ho tempo, circola.»).
## Non si ferma mai durante un allarme, un inseguimento o una perquisizione, una conta, una scorta, una visita, il
## controllo di un rumore o un ordine della regia (Sim.impegno), né con chi è richiamato: risponde con una battuta secca
## e tira dritto. Mentre parla continua a guardare: lo sguardo non cambia (è girato verso chi gli parla).
## Il personale (tecnico, medico, capo d'arte: "chiacchiere:personale:<codice>") risponde senza fermarsi.
## Le battute: dell'agente, del suo compito, della fascia dell'orario, generiche; ogni tanto una utile (il prossimo
## appuntamento dell'orario, dove si sta adesso, il lavoro di chi parla). Si scelgono con un generatore casuale tutto
## suo: la simulazione non ne risente.
##
## La via può avere i suoi dialoghi con gli agenti (via1:agenti, via1:portineria, priorità 0 contro il -1 di qui):
## dice lei la frase e chiama ferma() perché anche lì l'agente si fermi (con gli stessi limiti).
##
## INTERFACCIA (solo server)
##   parla(personaggio, id_persona)               l'azione «Parla» su un agente: si ferma (se può) e dice una battuta
##   parla_personale(personaggio, id_persona)     l'azione «Parla» sul personale: una battuta, senza fermarsi
##   ferma(personaggio, id_persona) -> bool       ferma l'agente per una chiacchierata con il personaggio (se può:
##                                                limiti compresi); false se non si ferma
##   motivo(personaggio, id_persona) -> String    perché adesso non si fermerebbe: "" (si ferma), "pausa" (si è già
##                                                fermato da poco o la chiacchierata è al massimo), "allarme",
##                                                "richiamo" o il motivo di Sim.impegno
##   in_corso(id_persona) -> Dictionary           { chi: l'ultimo che gli ha parlato, tutti: {personaggio: true},
##                                                inizio, fine (Sim.tempo()) } o {} se non sta chiacchierando
##   pausa_fino(id_persona) -> float              fino a quando (Sim.tempo()) non si ferma più (0 se si ferma)
##   signal chiacchierata(personaggio, id_persona, frase, fermo: bool)   dopo ogni battuta
##   signal finita(id_persona)                    la chiacchierata è finita (l'agente riparte)
## Tutto si azzera a ogni Gioco.giorno_iniziato (la simulazione ricomincia).

signal chiacchierata(personaggio: String, id_persona: int, frase: String, fermo: bool)
signal finita(id_persona: int)

const DATI := "res://dati/chiacchiere.json"
const ID_AGENTI := "chiacchiere:agenti"
const ID_PERSONALE := "chiacchiere:personale:"
const POSE_ASSENTI := ["a_terra", "portato", "sdraiato", "dorme", "cade"]
const RAGGIO := 1.8
const CONTROLLO := 0.2              # secondi fra un controllo e l'altro delle chiacchierate in corso
const GIRATO_METRI := 0.4           # chi gli parla si è spostato tanto: l'agente si rigira verso di lui
const RECENTI := 4                  # lo stesso agente non ripete le sue ultime battute

var dati: Dictionary = {}
var _chiacchiere := {}              # (server) id → { chi, tutti, inizio, fine, verso: Vector2 }
var _pausa := {}                    # (server) id → Sim.tempo() fino a cui non si ferma
var _recenti := {}                  # (server) id → [ultime battute]
var _rng := RandomNumberGenerator.new()
var _attesa := 0.0


func _ready() -> void:
	Gioco.iscrivi("chiacchiere", self)
	carica()
	_rng.randomize()
	Gioco.giorno_iniziato.connect(func(_g: int) -> void: ripristina())
	_collega.call_deferred()


func _exit_tree() -> void:
	var ia: Node = Gioco.interazioni
	if ia == null:
		return
	ia.togli(ID_AGENTI)
	for codice in dati.get("personale_titoli", {}):
		ia.togli(ID_PERSONALE + String(codice))


## Legge dati/chiacchiere.json (si può richiamare dopo averlo cambiato).
func carica() -> void:
	var f := FileAccess.open(DATI, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	dati = d if d is Dictionary else {}
	if dati.is_empty():
		push_error("Chiacchiere: non riesco a leggere %s" % DATI)


func ripristina() -> void:
	_chiacchiere.clear()
	_pausa.clear()
	_recenti.clear()


## Gli interagibili (su tutti i computer): «Parla» sugli agenti e sul personale.
func _collega() -> void:
	var ia: Node = Gioco.interazioni
	if ia == null:
		return
	ia.aggiungi(ID_AGENTI, {
		"persone": func(pe: Dictionary) -> bool:
			return pe.get("tipo") == "agente" and not String(pe.get("posa", "")) in POSE_ASSENTI,
		"nome": "Agente", "raggio": RAGGIO, "priorita": -1,
		"azioni": [{"testo": "Parla", "anim": "parla", "fai": func(chi: String, ctx: Dictionary) -> void: parla(chi, int(ctx["persona"]))}],
	})
	var titoli: Dictionary = dati.get("personale_titoli", {})
	for codice: String in titoli:
		ia.aggiungi(ID_PERSONALE + codice, {
			"persone": func(pe: Dictionary) -> bool:
				return String(pe.get("codice", "")) == codice and not String(pe.get("posa", "")) in POSE_ASSENTI,
			"nome": String(titoli[codice]), "raggio": RAGGIO, "priorita": -1,
			"azioni": [{"testo": "Parla", "anim": "parla", "fai": func(chi: String, ctx: Dictionary) -> void: parla_personale(chi, int(ctx["persona"]))}],
		})


# =====================================================================================================================
# Server
# =====================================================================================================================

func parla(chi: String, pid: int) -> void:
	if not Gioco.sono_server():
		return
	var pe: Dictionary = Sim.persona_id(pid)
	if pe.is_empty():
		return
	var m := _ferma(chi, pid)
	var frase := ""
	if m == "":
		frase = _battuta(chi, pid, pe)
	elif m == "pausa":
		frase = _una(dati.get("pausa", []), pid)
	else:
		var occ: Dictionary = dati.get("occupato", {})
		frase = _una(occ.get(m, occ.get("altro", [])), pid)
	_dici(chi, pe, frase)
	chiacchierata.emit(chi, pid, frase, m == "")


func parla_personale(chi: String, pid: int) -> void:
	if not Gioco.sono_server():
		return
	var pe: Dictionary = Sim.persona_id(pid)
	if pe.is_empty():
		return
	var lista: Array
	if _impegno(pid) != "":
		lista = dati.get("personale_occupato", [])
	else:
		var per: Dictionary = dati.get("personale", {})
		lista = per.get(String(pe.get("codice", "")), per.get("altro", []))
	var frase := _una(lista, pid)
	_dici(chi, pe, frase)
	chiacchierata.emit(chi, pid, frase, false)


func ferma(chi: String, pid: int) -> bool:
	return Gioco.sono_server() and _ferma(chi, pid) == ""


func motivo(chi: String, pid: int) -> String:
	if String(Rete.leggi_stato("allarme", "")) != "":
		return "allarme"
	if Gioco.sguardo and Gioco.sguardo.richiamo_in_corso(chi):
		return "richiamo"
	var m := _impegno(pid)
	if m != "":
		return m
	var ora := Sim.tempo()
	var c: Dictionary = _chiacchiere.get(pid, {})
	if c.is_empty():
		return "pausa" if ora < float(_pausa.get(pid, 0.0)) else ""
	return "pausa" if float(c["inizio"]) + Regole.CHIACCHIERA_MASSIMO_SECONDI - ora < 0.5 else ""


func in_corso(pid: int) -> Dictionary:
	return _chiacchiere.get(pid, {})


func pausa_fino(pid: int) -> float:
	var f := float(_pausa.get(pid, 0.0))
	return f if f > Sim.tempo() else 0.0


## Ferma l'agente (o rinnova la chiacchierata); "" se si è fermato, se no il motivo (vedi motivo()).
func _ferma(chi: String, pid: int) -> String:
	var m := motivo(chi, pid)
	if m == "pausa" and not _chiacchiere.get(pid, {}).is_empty():
		_chiudi(pid)              # la chiacchierata è arrivata al massimo: riparte subito
	if m != "":
		return m
	var g := Gioco.giocatore(chi)
	if g == null:
		return "altro"
	var ora := Sim.tempo()
	var c: Dictionary = _chiacchiere.get(pid, {})
	var nuova := c.is_empty()
	if nuova:
		c = {"inizio": ora, "tutti": {}}
	var fine := minf(ora + Regole.CHIACCHIERA_SECONDI, float(c["inizio"]) + Regole.CHIACCHIERA_MASSIMO_SECONDI)
	var verso := g.pianta()
	if not Sim.trattieni(str(pid), verso, fine - ora):
		if not nuova:
			_chiudi(pid)
		return "altro"
	c["chi"] = chi
	c["tutti"][chi] = true
	c["fine"] = fine
	c["verso"] = verso
	_chiacchiere[pid] = c
	return ""


## Finisce la chiacchierata: l'agente riparte e per un po' non si ferma più.
func _chiudi(pid: int) -> void:
	if not _chiacchiere.has(pid):
		return
	_chiacchiere.erase(pid)
	_pausa[pid] = Sim.tempo() + Regole.CHIACCHIERA_PAUSA_SECONDI
	Sim.rilascia(str(pid))
	finita.emit(pid)


func _impegno(pid: int) -> String:
	return String(Sim.impegno(str(pid))) if Sim.has_method("impegno") else ""


## Controlla le chiacchierate in corso: finite, interrotte (qualcosa di più importante), lasciate (chi gli parlava se
## n'è andato); se chi gli ha parlato per ultimo si sposta, l'agente si gira verso di lui.
func _process(dt: float) -> void:
	if _chiacchiere.is_empty() or not Gioco.sono_server():
		return
	_attesa -= dt
	if _attesa > 0.0:
		return
	_attesa = CONTROLLO
	var ora := Sim.tempo()
	for pid: int in _chiacchiere.keys():
		var c: Dictionary = _chiacchiere[pid]
		var pe: Dictionary = Sim.persona_id(pid)
		if pe.is_empty() or ora >= float(c["fine"]) or (ora - float(c["inizio"]) > 0.5 and not pe.get("trattenuto", false)):
			_chiudi(pid)
			continue
		var qui := Vector2(float(pe["x"]), float(pe["y"]))
		var vicino := false
		for p: String in c["tutti"]:
			var g := Gioco.giocatore(p)
			if g != null and g.piano() == String(pe["piano"]) and g.pianta().distance_to(qui) <= Regole.CHIACCHIERA_DISTANZA:
				vicino = true
		if not vicino:
			_chiudi(pid)
			continue
		var g := Gioco.giocatore(String(c["chi"]))
		if g != null and g.piano() == String(pe["piano"]) and g.pianta().distance_to(c["verso"]) > GIRATO_METRI:
			c["verso"] = g.pianta()
			Sim.trattieni(str(pid), c["verso"], float(c["fine"]) - ora)


## La battuta a chi parla e ai compagni vicini (sullo stesso piano, entro CHIACCHIERA_DISTANZA).
func _dici(chi: String, pe: Dictionary, frase: String) -> void:
	if frase == "":
		return
	var nome := String(pe.get("nome", "L'agente"))
	Gioco.interazioni.dici(chi, nome, frase)
	var qui := Vector2(float(pe.get("x", 0.0)), float(pe.get("y", 0.0)))
	for p in Gioco.PERSONAGGI:
		var g := Gioco.giocatore(p)
		if p != chi and g != null and g.piano() == String(pe.get("piano", "")) and g.pianta().distance_to(qui) <= Regole.CHIACCHIERA_DISTANZA:
			Gioco.messaggio(frase, p, "frase", nome)


## Una battuta per l'agente: ogni tanto una utile, se no fra le sue, quelle del compito, della fascia e le generiche.
func _battuta(chi: String, pid: int, pe: Dictionary) -> String:
	var fascia: Dictionary = Sim.fascia() if Sim.has_method("fascia") else {}
	var fid := String(fascia.get("id", ""))
	if _rng.randf() < Regole.CHIACCHIERA_UTILI:
		var u := _utili(chi, fascia)
		var nuove := u.filter(func(f: String) -> bool: return not f in _recenti.get(pid, []))
		if not nuove.is_empty():
			return _ricorda(pid, String(nuove[_rng.randi() % nuove.size()]))
	var lista := []
	lista.append_array(dati.get("agenti", {}).get(String(pe.get("codice", "")), []))
	lista.append_array(dati.get("compiti", {}).get(String(pe.get("categoria", "")), []))
	lista.append_array(dati.get("fasi", {}).get(fid, []))
	lista.append_array(dati.get("generiche", []))
	return _una(lista, pid)


## Le battute utili di adesso: il prossimo appuntamento, dove si sta adesso, il lavoro di chi parla (nelle fasce di
## lavoro).
func _utili(chi: String, fascia: Dictionary) -> Array:
	var u: Dictionary = dati.get("utili", {})
	var out := []
	var fasce: Array = Mondo.routine.get("fasce", [])
	var i := -1
	for k in fasce.size():
		if fasce[k].get("id") == fascia.get("id"):
			i = k
	if i >= 0 and not fasce.is_empty():
		var dopo: Dictionary = fasce[(i + 1) % fasce.size()]
		var t := String(u.get("prossimo", {}).get(String(dopo.get("id", "")), ""))
		if t != "":
			out.append(t.replace("{ora}", String(dopo.get("da", ""))))
	var adesso := String(u.get("adesso", {}).get(String(fascia.get("id", "")), ""))
	if adesso != "":
		out.append(adesso)
	if fascia.get("tipo") == "giorno":
		var lavoro := String(u.get("lavoro", {}).get(String(Regole.LAVORO.get(chi, "")), ""))
		if lavoro != "":
			out.append(lavoro)
	return out


## Una battuta a caso della lista, che quella persona non abbia detto da poco (se si può).
func _una(lista: Array, pid: int) -> String:
	if lista.is_empty():
		return ""
	var recenti: Array = _recenti.get(pid, [])
	var nuove := lista.filter(func(f: Variant) -> bool: return not String(f) in recenti)
	var da := nuove if not nuove.is_empty() else lista
	return _ricorda(pid, String(da[_rng.randi() % da.size()]))


func _ricorda(pid: int, frase: String) -> String:
	var recenti: Array = _recenti.get(pid, [])
	recenti.append(frase)
	while recenti.size() > RECENTI:
		recenti.pop_front()
	_recenti[pid] = recenti
	return frase
