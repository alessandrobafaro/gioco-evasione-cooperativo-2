extends Node
## Interazioni — che cosa si può fare con E (interagisci) e F (azione_alternativa), e chi lo decide (REGOLE.md).
## Vive in Partita/Regole su ogni computer e si iscrive come `Gioco.interazioni`.
##
## Un INTERAGIBILE è una cosa del mondo con un id, un raggio e fino a due azioni. Gli interagibili sono gli stessi su
## tutti i computer (nascono dallo stesso codice e dagli stessi dati, in _ready o in risposta allo stato); il computer di
## chi gioca sceglie quello «a tiro» (davanti, entro il raggio, non dietro un muro: le sbarre e i vetri non contano), lo
## illumina, mostra le azioni (HUD) e manda la richiesta; il server ricontrolla tutto (chi è, distanza, linea di vista,
## condizione) ed esegue l'effetto.
##
##   Gioco.interazioni.aggiungi("targa_generatore", {
##       "arredo": "generatore_targa", "nome": "Targa",
##       "leggi": {"titolo": "Targa", "testo": "Accesso riservato. La chiave è del tecnico della manutenzione."},
##   })
##   Gioco.interazioni.aggiungi("leva_quadro", {
##       "arredo": "generatore_quadro_scambio", "parte": "G9_Leva", "nome": "Quadro di scambio",
##       "azioni": [{"testo": "Sposta la leva", "se": func(chi): return not Rete.leggi_stato("via1/scambio", false),
##                   "no": "È già sul generatore", "fai": func(chi): Rete.imposta_stato("via1/scambio", true)}],
##   })
##   Gioco.interazioni.aggiungi("botola", {"porta": "s:botola", "priorita": 2, "azioni": [
##       {"testo": "Solleva la botola", "in_due": true, "durata": 2.0, "fai": func(chi, ctx): Gioco.porte.apri("s:botola", 0)}]})
##   Gioco.interazioni.aggiungi("agenti", {"persone": func(p): return p.tipo == "agente", "nome": "Agente", "azioni": [
##       {"testo": "Parla", "fai": func(chi, ctx): Gioco.interazioni.scegli(chi, "Che cosa dici?",
##           ["Niente", "Un detenuto è scivolato in doccia"], func(i): if i == 1: ...)}]})
##
## DEFINIZIONE (dizionario passato ad aggiungi)
##   dove, una di:  nodo: Node3D | arredo: id [+ parte: nome di una parte mobile] | porta: id | giocatore: "A".."D" |
##                  persona: id | persone: Callable(persona: Dictionary) -> bool (ogni persona della simulazione che…) |
##                  punto: Vector3 | segmento: [Vector3, Vector3] (il punto più vicino) | posizione: Callable() -> Vector3
##                  (o Callable(da: Vector3) -> Vector3: riceve le mani di chi cerca; così un interagibile solo vale per
##                  tanti arredi uguali, il più vicino: i sedili, i lavandini di Gioco.scena)
##   tutti: Callable() -> [[Node3D, Vector3]]   con `posizione`: tutti i posti (il nodo che si illumina e il punto), per
##                               il cursore e gli aloni (i sedili di Gioco.scena: un interagibile, centinaia di posti)
##   alza: float | Vector3       spostamento del punto rispetto al nodo (giocatori e persone: già all'altezza del petto)
##   nome: String | Callable     il titolo sopra le azioni
##   raggio: float               (Regole.DISTANZA_INTERAZIONE)
##   vista: bool (true)          serve la linea di vista dagli occhi (strato «vista»: muri pieni e porte chiuse)
##   visibile: Callable(chi) -> bool      l'interagibile c'è solo se…      solo: ["C"]: solo per questi personaggi
##   priorita: float (0)         a parità di posizione vince la priorità più alta (la via può coprire quelli generici)
##   evidenzia: Node3D | Callable() -> Node3D | false      che cosa si illumina (predefinito: il nodo)
##   leggi: { titolo, testo, azione: "Leggi" }             un'azione che mostra un testo a schermo (cartelli, targhe)
##   frasi: { chi: "Il portiere", frasi: [..], azione: "Parla", a_tutti: false }   una frase per volta, a turno (in ordine,
##                               lo stesso turno per tutti i giocatori; il contatore sta nello stato "int/frase/<id>")
##   azioni: [azione, azione]    la prima va su E, la seconda su F (o come dice `tasto`)
## AZIONE
##   testo: String | Callable(chi, ctx) -> String    "" = l'azione adesso non c'è
##   se: Callable(chi, ctx) -> bool                  false = c'è ma non si può: si mostra in grigio con `no`
##   no: String | Callable(chi, ctx) -> String       perché non si può ("Chiusa a chiave")
##   fai: Callable(chi, ctx)                         l'effetto: SOLO SUL SERVER, dopo i controlli
##   durata: float (0)           si tiene premuto il tasto per tanti secondi (barra); il server conta il tempo
##   in_due: bool                servono due personaggi che tengono premuto insieme (la botola): fai riceve ctx.chi_tutti.
##                               Il secondo può essere un personaggio libero (che nessuno controlla) fermo entro
##                               AIUTO_METRI da chi tiene premuto: così si gioca anche in meno di quattro
##   anim: String                l'animazione di chi la fa ("interagisci"; per quelle tenute "lavora_in_piedi")
##   tasto: "E" | "F"
## Le Callable possono avere meno argomenti (anche nessuno): ricevono solo quelli che dichiarano. ctx = { id, persona
## (id Sim per `persone`, -1 se no), peer, chi_tutti }. Le condizioni girano su tutti i computer: devono leggere solo lo
## stato condiviso (Rete.stato, Gioco.inventario, Gioco.oggetti, Gioco.porte...).
##
## INTERFACCIA
##   func aggiungi(id, def)   func togli(id)   func esiste(id) -> bool   func definizione(id) -> Dictionary
##   func parte_con_stato(chiave, arredo, parte, proprieta, spostamento, durata := 0.8)   una leva, un volantino, uno
##                                   sportello che seguono una chiave di stato (su tutti i computer, anche per chi entra dopo)
##   func a_tiro() -> Dictionary     (client) { id, nome, azioni: [{ indice, tasto, testo, attiva, no, durata, in_due }],
##                                   dal_cursore: true se l'ha scelto il cursore }
##   func tenuta() -> Dictionary     (client) { id, indice, testo, progresso: 0..1, aspetta: bool (serve un compagno) }
##   func sotto_cursore() -> Dictionary   (client) la cosa sotto il cursore del mouse ({} se niente): { id, nome, azioni
##                                   (come a_tiro), a_portata: bool (è a tiro adesso: E agisce su di lei), motivo (se non
##                                   lo è: "Avvicinati", "Non ci arrivi da qui", "Girati da quella parte"), schermo:
##                                   Vector2 (la punta del cursore) }
##   func voci() -> Array            (client) le cose che il cursore può indicare e gli aloni illuminare (puntatore.gd)
##   signal a_tiro_cambiato()        (client)
##   signal negata(id, motivo)       (client) ho premuto un'azione che adesso non si può (la porta chiusa a chiave: i suoni)
## IL CURSORE E GLI ALONI (client, src/gioco/interazioni/puntatore.gd e aloni.gd): passando il cursore su una cosa con
##   cui si può fare qualcosa, anche lontana, la si illumina e il HUD scrive vicino alla punta il nome e le azioni (con
##   «Avvicinati» se non è a tiro). Se è a tiro secondo le regole di sempre (distanza, linea di vista, e per gli
##   interagibili con «tutti» il posto che sceglierebbe anche il server) e il cursore conta (si è mosso dopo l'ultimo
##   passo con i tasti), E agisce su di lei al posto di quella scelta dal verso del corpo: la richiesta è la stessa e il
##   server la ricontrolla com'è. Gli aloni tenui segnano le cose della stanza in cui sono (non quelle delle stanze
##   velate), più forte quella a tiro.
## Solo server:
##   func mostra_testo(personaggio, titolo, testo, id := "")    a chi controlla il personaggio: riquadro di lettura
##   func dici(personaggio, chi_parla, frase, a_tutti := false)  una frase con il nome di chi parla
##   func scegli(personaggio, titolo, opzioni: Array, risposta: Callable(i: int)) -> int   una scelta fra più risposte
##                                (i = -1: annullata). Il giocatore risponde con i tasti 1–9 o frecce ed E.
##   signal letto(personaggio, id, titolo, testo)    signal detto(personaggio, chi_parla, frase)
##   signal fatto(personaggio, id, indice)           un'azione è stata eseguita
##   func ripristina()                               (lo fa da sé a ogni Gioco.giorno_iniziato)
## RICHIESTE (Rete.chiedi): "int/fai" {id, a}, "int/tieni" {id, a, si}, "int/risposta" {n, i}.
## STATO: "int/tieni" { "<id>|<a>": [personaggi che tengono premuto] }, "int/frase/<id>" int.

signal a_tiro_cambiato()
signal negata(id: String, motivo: String)
signal letto(personaggio: String, id: String, titolo: String, testo: String)
signal detto(personaggio: String, chi_parla: String, frase: String)
signal fatto(personaggio: String, id: String, indice: int)

const Evidenzia := preload("res://src/gioco/interazioni/evidenzia.gd")
const Puntatore := preload("res://src/gioco/interazioni/puntatore.gd")
const Aloni := preload("res://src/gioco/interazioni/aloni.gd")
const TOLLERANZA := 0.8          # metri in più che il server concede (la sua copia della posizione è un po' indietro)
const ATTESA_TENUTA := 0.8       # s: se il server non conferma la tenuta entro tanto, il client la lascia
const ANGOLO_MIN := 0.15         # coseno: quanto di lato può stare una cosa per essere «davanti»
const AIUTO_METRI := 1.5         # un personaggio libero così vicino a chi tiene premuta un'azione «in due» fa da secondo

var _registro: Dictionary = {}
var _a_tiro: Dictionary = {}       # client: { id, base, persona, nome, azioni }
var _tenuta: Dictionary = {}       # client: { id, a, t0, durata, in_due, testo, due_da, confermata }
var _bloccato_da_me := false
var _tenute: Dictionary = {}       # server: "id|a" → { chi: { personaggio: ms } }
var _scelte: Dictionary = {}       # server: n → { chi, risposta }
var _n_scelta := 0
var _evidenzia: Evidenzia
var _evidenzia_cursore: Evidenzia  # client: la cosa sotto il cursore, se non è quella a tiro
var _puntatore: Puntatore
var _aloni: Aloni
var _attesa := 0.0
var _attesa_server := 0.0
var _versione := 0                 # cresce a ogni aggiungi e togli: le voci del cursore si rifanno
var _voci: Array = []              # client: le voci (voci()), della versione _voci_versione
var _voci_versione := -1
var _voci_quando := 0.0
var _con_persone: Array = []       # gli id degli interagibili con `persone`
var _sotto: Dictionary = {}        # client: sotto_cursore()


func _ready() -> void:
	Gioco.iscrivi("interazioni", self)
	_evidenzia = Evidenzia.new()
	_evidenzia.name = "Evidenzia"
	add_child(_evidenzia)
	_evidenzia_cursore = Evidenzia.new(Evidenzia.COLORE_CURSORE, true)
	_evidenzia_cursore.name = "EvidenziaCursore"
	add_child(_evidenzia_cursore)
	_puntatore = Puntatore.new()
	_puntatore.name = "Puntatore"
	add_child(_puntatore)
	_aloni = Aloni.new()
	_aloni.name = "Aloni"
	add_child(_aloni)
	Rete.richiesta.connect(_su_richiesta)
	Gioco.giorno_iniziato.connect(func(_g: int) -> void: ripristina())


# =====================================================================================================================
# Registro
# =====================================================================================================================

func aggiungi(id: String, def: Dictionary) -> void:
	var d := def.duplicate()
	var azioni: Array = (d.get("azioni", []) as Array).duplicate()
	if d.has("leggi"):
		var l: Dictionary = d["leggi"]
		azioni.append({"testo": String(l.get("azione", "Leggi")), "anim": "",
			"fai": func(chi: String) -> void: mostra_testo(chi, String(l.get("titolo", "")), String(l.get("testo", "")), id)})
	if d.has("frasi"):
		var f: Dictionary = d["frasi"]
		azioni.append({"testo": String(f.get("azione", "Parla")), "anim": "parla",
			"fai": func(chi: String) -> void: _frase(chi, id, f)})
	for i in azioni.size():
		var a: Dictionary = (azioni[i] as Dictionary).duplicate()
		if not a.has("tasto"):
			a["tasto"] = "E" if i == 0 else "F"
		azioni[i] = a
	d["azioni"] = azioni
	_registro[id] = d
	_versione += 1
	if d.has("persone"):
		if not id in _con_persone:
			_con_persone.append(id)
	else:
		_con_persone.erase(id)


func togli(id: String) -> void:
	_registro.erase(id)
	_con_persone.erase(id)
	_versione += 1
	if not _a_tiro.is_empty() and _a_tiro.get("base", "") == id:
		_imposta_a_tiro({})


func esiste(id: String) -> bool:
	return _registro.has(id)


func definizione(id: String) -> Dictionary:
	return _registro.get(id, {})


func a_tiro() -> Dictionary:
	return _a_tiro


func tenuta() -> Dictionary:
	if _tenuta.is_empty():
		return {}
	var ora := Time.get_ticks_msec() / 1000.0
	var p := 0.0
	var aspetta := false
	if _tenuta["in_due"]:
		if float(_tenuta["due_da"]) < 0.0:
			aspetta = true
		else:
			p = (ora - float(_tenuta["due_da"])) / maxf(float(_tenuta["durata"]), 0.01)
	else:
		p = (ora - float(_tenuta["t0"])) / maxf(float(_tenuta["durata"]), 0.01)
	return {"id": _tenuta["id"], "indice": _tenuta["a"], "testo": _tenuta["testo"], "progresso": clampf(p, 0.0, 1.0), "aspetta": aspetta}


# =====================================================================================================================
# Valutazione (tutti i computer)
# =====================================================================================================================

static func _chiama(c: Callable, argomenti: Array) -> Variant:
	if not c.is_valid():
		return null
	var n := c.get_argument_count()
	return c.callv(argomenti.slice(0, mini(n, argomenti.size())))


static func _valore(v: Variant, argomenti: Array) -> Variant:
	return _chiama(v, argomenti) if v is Callable else v


func _visibile(ia: Dictionary, chi: String, ctx: Dictionary) -> bool:
	if ia.has("solo") and not chi in ia["solo"]:
		return false
	if ia.has("visibile"):
		return bool(_valore(ia["visibile"], [chi, ctx]))
	return true


## Le azioni che adesso ci sono per `chi`: [{ indice, tasto, testo, attiva, no, durata, in_due, anim }].
func _azioni_per(ia: Dictionary, chi: String, ctx: Dictionary) -> Array:
	var out := []
	var azioni: Array = ia["azioni"]
	for i in azioni.size():
		var az: Dictionary = azioni[i]
		var testo := String(_valore(az.get("testo", ""), [chi, ctx]))
		if testo.is_empty():
			continue
		var attiva := bool(_valore(az["se"], [chi, ctx])) if az.has("se") else true
		var no := "" if attiva else String(_valore(az.get("no", "Non si può"), [chi, ctx]))
		out.append({"indice": i, "tasto": String(az["tasto"]), "testo": testo, "attiva": attiva, "no": no,
			"durata": float(az.get("durata", 0.0)), "in_due": bool(az.get("in_due", false)),
			"anim": String(az.get("anim", "lavora_in_piedi" if float(az.get("durata", 0.0)) > 0.0 or az.get("in_due", false) else "interagisci"))})
	return out


func _corpo_persona(pid: int) -> Node3D:
	var p := Gioco.partita()
	var pop := p.get_node_or_null("Popolazione") if p else null
	if pop and pop.has_method("corpo"):
		return pop.call("corpo", pid) as Node3D
	return null


## Il punto dell'interagibile più vicino a `da` (Vector3.INF se adesso non c'è).
func _punto(ia: Dictionary, pid: int, da: Vector3) -> Vector3:
	var p := Vector3.INF
	if ia.has("posizione"):
		p = _valore(ia["posizione"], [da]) as Vector3
	elif ia.has("segmento"):
		var s: Array = ia["segmento"]
		p = Geometry3D.get_closest_point_to_segment(da, s[0], s[1])
	elif ia.has("porta"):
		var porta: Porta = Gioco.edificio().porta(String(ia["porta"])) if Gioco.edificio() else null
		if porta:
			if porta.tipo == "botola" or porta.tipo == "sportello":
				p = porta.global_position + (Vector3.UP * 0.15 if porta.tipo == "botola" else Vector3.ZERO)
			else:
				var asse := _asse_porta(porta) * maxf(porta.larghezza * 0.5 - 0.2, 0.0)
				var c := porta.global_position + Vector3.UP * (1.1 * Mondo.SCALA_ALTEZZE)     # la maniglia
				p = Geometry3D.get_closest_point_to_segment(da, c - asse, c + asse)
	elif ia.has("giocatore"):
		var g := Gioco.giocatore(String(ia["giocatore"]))
		if g and g.is_inside_tree():
			p = g.global_position + Vector3.UP * g.altezza_petto()
	elif pid >= 0:
		var c := _corpo_persona(pid)
		if c and c.visible:
			p = c.global_position + Vector3.UP * Giocatore.PETTO      # il petto delle persone: la statura è la stessa
	else:
		var n := _nodo(ia)
		if n and n.is_inside_tree():
			p = n.global_position
		elif ia.has("punto"):
			p = ia["punto"]
	if p == Vector3.INF:
		return p
	var alza: Variant = ia.get("alza", 0.0)
	return p + (alza as Vector3 if alza is Vector3 else Vector3.UP * float(alza))


func _nodo(ia: Dictionary) -> Node3D:
	if ia.has("nodo"):
		var n: Variant = ia["nodo"]
		return n if is_instance_valid(n) else null
	if ia.has("arredo") and Gioco.arredi():
		var a: Node3D = Gioco.arredi().trova(String(ia["arredo"]))
		if a and ia.has("parte"):
			return a.find_child(String(ia["parte"]), true, false) as Node3D
		return a
	return null


## Che cosa si illumina.
func _da_evidenziare(ia: Dictionary, pid: int) -> Node3D:
	if ia.has("evidenzia"):
		var e: Variant = ia["evidenzia"]
		if e is Callable:
			e = _chiama(e, [])
		return e if e is Node3D and is_instance_valid(e) else null
	if ia.has("porta") and Gioco.edificio():
		var porta: Porta = Gioco.edificio().porta(String(ia["porta"]))
		return porta.get_node_or_null("Modello") as Node3D if porta else null
	if ia.has("giocatore"):
		var g := Gioco.giocatore(String(ia["giocatore"]))
		return g.figura() if g and g.has_method("figura") else g
	if pid >= 0:
		return _corpo_persona(pid)
	return _nodo(ia)


static func _asse_porta(p: Porta) -> Vector3:
	var parti := p.id.split(":")
	if parti.size() == 2 and parti[1].is_valid_int():
		var ap: Array = Mondo.pianta(parti[0]).get("aperture", [])
		var i := int(parti[1])
		if i < ap.size():
			return Vector3(1, 0, 0) if ap[i].get("ax") == "h" else Vector3(0, 0, 1)
	return Vector3(1, 0, 0)


## Linea di vista dagli occhi al punto: la fermano solo i muri pieni e le porte chiuse (strato «vista»), non le sbarre
## e i vetri; un urto sul bersaglio stesso o vicinissimo al punto non conta.
func _si_vede(da: Vector3, a: Vector3, bersaglio: Node, porta_id: String = "") -> bool:
	var vp := get_viewport()
	if vp == null or vp.world_3d == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(da, a, Mondo.STRATO_VISTA)
	q.hit_from_inside = false
	var r := vp.world_3d.direct_space_state.intersect_ray(q)
	if r.is_empty():
		return true
	var c: Object = r.get("collider")
	if (r["position"] as Vector3).distance_to(a) < 0.45:
		return true
	if c is Node:
		if bersaglio and (c == bersaglio or bersaglio.is_ancestor_of(c)):
			return true
		var arredo := c as Node
		while arredo and not arredo.is_in_group("arredi"):
			arredo = arredo.get_parent()
		if arredo and bersaglio and (arredo == bersaglio or arredo.is_ancestor_of(bersaglio)):
			return true
		if porta_id != "" and (c as Node).has_meta("porta") and ((c as Node).get_meta("porta") as Porta).id == porta_id:
			return true
	return false


## Chi gioca su questo computer: il suo personaggio sceglie che cosa è a tiro.
func _cerca(g: Giocatore, chi: String) -> Dictionary:
	var origine := g.global_position + Vector3.UP * g.altezza_mani()
	var occhi := g.global_position + Vector3.UP * g.altezza_occhi()
	var avanti := g.punto_davanti(0.8) - origine
	var av := Vector2(avanti.x, avanti.z).normalized()
	var candidati := []
	var velo: Node = Gioco.get("velo")
	if velo != null and not velo.attivo:
		velo = null
	for id in _registro:
		var ia: Dictionary = _registro[id]
		if ia.has("persone"):
			for pe in Sim.persone:
				if not pe.get("visibile", false) or not bool(_valore(ia["persone"], [pe])):
					continue
				# chi è nascosto dal velo delle stanze in cui non si è non si può scegliere: la scritta lo tradirebbe
				if velo and not velo.si_vede(pe):
					continue
				_valuta(candidati, id, ia, int(pe["id"]), chi, origine, av)
		else:
			_valuta(candidati, id, ia, -1, chi, origine, av)
	candidati.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	for c in candidati:
		var ia: Dictionary = c[2]
		if ia.get("vista", true) and not _si_vede(occhi, c[4], _bersaglio_vista(ia, int(c[3])), String(ia.get("porta", ""))):
			continue
		return {"id": c[1] if int(c[3]) < 0 else "%s@%d" % [c[1], c[3]], "base": c[1], "persona": c[3],
			"nome": String(_valore(ia.get("nome", ""), [chi])), "azioni": c[5], "punto": c[4]}
	return {}


func _bersaglio_vista(ia: Dictionary, pid: int) -> Node:
	var n := _da_evidenziare(ia, pid)
	if ia.has("arredo") and Gioco.arredi():
		return Gioco.arredi().trova(String(ia["arredo"]))
	return n


func _valuta(candidati: Array, id: String, ia: Dictionary, pid: int, chi: String, origine: Vector3, av: Vector2) -> void:
	var ctx := {"id": id if pid < 0 else "%s@%d" % [id, pid], "persona": pid, "peer": Rete.mio_id(), "chi_tutti": [chi]}
	if not _visibile(ia, chi, ctx):
		return
	var t := _punto(ia, pid, origine)
	if t == Vector3.INF:
		return
	var d := origine.distance_to(t)
	if d > float(ia.get("raggio", Regole.DISTANZA_INTERAZIONE)) or absf(t.y - origine.y) > 2.0:
		return
	var h := Vector2(t.x - origine.x, t.z - origine.z)
	var coseno := 1.0 if h.length() < 0.35 else h.normalized().dot(av)
	if coseno < ANGOLO_MIN:
		return
	var azioni := _azioni_per(ia, chi, ctx)
	if azioni.is_empty():
		return
	var punteggio := d + (1.0 - coseno) * 1.2 - float(ia.get("priorita", 0)) * 0.6
	candidati.append([punteggio, id, ia, pid, t, azioni])


func _process(dt: float) -> void:
	if Gioco.sono_server():
		_attesa_server -= dt
		if _attesa_server <= 0.0:
			_attesa_server = 0.1
			_controlla_tenute()
	var chi := Gioco.mio()
	var g := Gioco.giocatore(chi)
	if g == null or not g.is_inside_tree():
		if not _a_tiro.is_empty():
			_imposta_a_tiro({})
		if not _sotto.is_empty():
			_sotto = {}
			_evidenzia_cursore.mostra(null, Vector3.INF)
		return
	_aggiorna_tenuta(g)
	_attesa -= dt
	if _puntatore.cambiata():
		_attesa = 0.0          # sotto il cursore c'è un'altra cosa: a tiro, etichetta e luce si rifanno subito, insieme
	if _attesa <= 0.0:
		_attesa = 0.08
		var nuovo := {}
		if (g.comandi_attivi and not _modale()) or not _tenuta.is_empty():
			# il cursore, se conta e indica una cosa a tiro, sceglie lui; se no il verso del corpo, come sempre
			nuovo = _dal_cursore(g, chi)
			if nuovo.is_empty():
				nuovo = _cerca(g, chi)
		if not _tenuta.is_empty() and not nuovo.is_empty() and nuovo["id"] != _tenuta["id"]:
			nuovo = _a_tiro      # mentre si tiene premuto non si cambia bersaglio
		_imposta_a_tiro(nuovo)
		_aggiorna_sotto(g, chi)
	if not g.comandi_attivi or _modale():
		return
	if Input.is_action_just_pressed("interagisci"):
		_premi("E", g)
	if Input.is_action_just_pressed("azione_alternativa"):
		_premi("F", g)


func _modale() -> bool:
	var ui: Node = Gioco.interfaccia
	if ui and ui.has_method("modale_aperto") and ui.modale_aperto():
		return true
	var p := Gioco.partita()
	var menu := p.get_node_or_null("MenuPartita") if p else null
	return menu != null and menu.has_method("aperto") and menu.aperto()


func _imposta_a_tiro(nuovo: Dictionary) -> void:
	var prima := String(_a_tiro.get("id", ""))
	var testi_prima := str(_a_tiro.get("azioni", []))
	_a_tiro = nuovo
	var n: Node3D = null
	var punto := Vector3.INF
	if not nuovo.is_empty():
		var ia: Dictionary = _registro.get(nuovo["base"], {})
		var spento := ia.get("evidenzia") is bool and not bool(ia["evidenzia"])
		if not spento:
			# scelto dal cursore: il nodo della voce (per i posti di un interagibile con «tutti», proprio quel posto)
			var dato: Variant = nuovo.get("nodo")
			n = dato if is_instance_valid(dato) and dato is Node3D else _da_evidenziare(ia, int(nuovo["persona"]))
			punto = nuovo["punto"] if n == null else Vector3.INF
	# le due sovrimpressioni non stanno mai sulle stesse mesh (ognuna rimette il materiale di prima quando si spegne):
	# se il bersaglio nuovo tocca quello del cursore, prima si spegne quella del cursore
	if _parenti(_evidenzia_cursore.bersaglio(), n):
		_evidenzia_cursore.mostra(null, Vector3.INF)
	_evidenzia.mostra(n, punto)
	if prima != String(nuovo.get("id", "")) or testi_prima != str(nuovo.get("azioni", [])):
		a_tiro_cambiato.emit()


static func _parenti(a: Node, b: Node) -> bool:
	if a == null or b == null or not is_instance_valid(a) or not is_instance_valid(b):
		return false
	return a == b or a.is_ancestor_of(b) or b.is_ancestor_of(a)


# =====================================================================================================================
# Il cursore (client): le voci, la cosa sotto il cursore, la scelta di E
# =====================================================================================================================

func sotto_cursore() -> Dictionary:
	if not _sotto.is_empty():
		_sotto["schermo"] = _puntatore.schermo()      # la punta di adesso: l'etichetta la segue a ogni fotogramma
	return _sotto


## Le cose del registro che il cursore può indicare e gli aloni illuminare, senza le persone della simulazione (il
## puntatore le cerca fra Sim.persone, voce_persona): [{ id, base, persona: -1, nodo: Node3D | null (che cosa si
## illumina; ne viene l'ingombro), punto: Vector3 (Vector3.INF per i giocatori, che si muovono), posto: bool (uno dei
## posti di un interagibile con «tutti»: il server sceglie il più vicino alle mani), giocatore: "" | "A".."D",
## porta: Porta | null, priorita, debole: bool (arredi d'uso e porte: alone più tenue) }]. Le condizioni (visibile,
## azioni) non si guardano qui, costano e cambiano con lo stato: azioni_voce. Si rifanno quando il registro cambia (al
## più ogni 0,5 s) e comunque ogni 3 s.
func voci() -> Array:
	var ora := Time.get_ticks_msec() / 1000.0
	if _voci_versione < 0 or (_voci_versione != _versione and ora - _voci_quando > 0.5) or ora - _voci_quando > 3.0:
		_voci = _fai_voci()
		_voci_versione = _versione
		_voci_quando = ora
	return _voci


func _fai_voci() -> Array:
	var out := []
	var e := Gioco.edificio()
	for id: String in _registro:
		var ia: Dictionary = _registro[id]
		if ia.has("persone"):
			continue
		var pr := float(ia.get("priorita", 0.0))
		var spento := ia.get("evidenzia") is bool and not bool(ia["evidenzia"])
		var v := {"id": id, "base": id, "persona": -1, "posto": false, "priorita": pr, "nodo": null,
			"giocatore": String(ia.get("giocatore", "")), "porta": null,
			"debole": pr <= Puntatore.PRIORITA_DEBOLE or id.begins_with("porta:")}
		if ia.has("tutti"):
			var tutti: Variant = _chiama(ia["tutti"], [])
			if tutti is Array:
				for i in (tutti as Array).size():
					var coppia: Array = tutti[i]
					var w := v.duplicate()
					w["nodo"] = null if spento or not is_instance_valid(coppia[0]) else coppia[0]
					w["punto"] = coppia[1]
					w["posto"] = true
					w["chiave"] = "%s#%d" % [id, i]     # lo stesso id per tutti i posti: la chiave li distingue
					out.append(w)
			continue
		if ia.has("porta"):
			var porta: Porta = e.porta(String(ia["porta"])) if e else null
			if porta == null:
				continue
			v["porta"] = porta
			v["punto"] = porta.global_position + Vector3.UP * (1.1 * Mondo.SCALA_ALTEZZE)
		elif ia.has("giocatore"):
			v["punto"] = Vector3.INF
		else:
			v["punto"] = _punto(ia, -1, Vector3.ZERO)
			if v["punto"] == Vector3.INF:
				continue
		if not spento:
			v["nodo"] = _da_evidenziare(ia, -1)
		out.append(v)
	return out


## Le azioni che la voce `v` ha adesso per `chi` ([] se adesso non c'è: non visibile, o senza azioni).
func azioni_voce(v: Dictionary, chi: String) -> Array:
	var ia: Dictionary = _registro.get(String(v.get("base", "")), {})
	if ia.is_empty():
		return []
	var ctx := {"id": v["id"], "persona": int(v["persona"]), "peer": Rete.mio_id(), "chi_tutti": [chi]}
	if not _visibile(ia, chi, ctx):
		return []
	return _azioni_per(ia, chi, ctx)


## Il nome da scrivere per la voce `v`.
func nome_voce(v: Dictionary, chi: String) -> String:
	var ia: Dictionary = _registro.get(String(v.get("base", "")), {})
	return String(_valore(ia.get("nome", ""), [chi])) if not ia.is_empty() else ""


## La voce della persona della simulazione `pe` (una voce di Sim.persone) per `chi`: l'interagibile con `persone` che
## vale per lei adesso (fra quelli che hanno azioni, il primo per priorità, come sceglierebbe _cerca), con il corpo
## come nodo; {} se nessuno. Chi è nascosto dal velo lo scarta il puntatore, prima.
func voce_persona(pe: Dictionary, chi: String) -> Dictionary:
	var pid := int(pe.get("id", -1))
	var migliore := {}
	var p_max := -INF
	for id: String in _con_persone:
		var ia: Dictionary = _registro.get(id, {})
		if ia.is_empty() or float(ia.get("priorita", 0.0)) <= p_max or not bool(_valore(ia["persone"], [pe])):
			continue
		var v := {"id": "%s@%d" % [id, pid], "base": id, "persona": pid, "posto": false, "giocatore": "", "porta": null,
			"priorita": float(ia.get("priorita", 0.0)), "debole": false, "punto": Vector3.INF, "nodo": _corpo_persona(pid)}
		if azioni_voce(v, chi).is_empty():
			continue
		p_max = float(v["priorita"])
		migliore = v
	return migliore


## Il cursore indica una cosa a tiro e conta (si è mosso dopo l'ultimo passo con i tasti): la scelta come quelle di
## _cerca (con «dal_cursore»), {} se no.
func _dal_cursore(g: Giocatore, chi: String) -> Dictionary:
	if not _puntatore.conta():
		return {}
	var v: Dictionary = _puntatore.voce()
	return {} if v.is_empty() else scelta_voce(v, g, chi)


## (client) La voce `v` è a tiro per il giocatore `g` secondo le regole di sempre (quelle che il server ricontrolla in
## _valida, senza la sua tolleranza): visibile, con azioni, entro il raggio, con la linea di vista; per un posto di un
## interagibile con «tutti», il posto che il server sceglierebbe (il più vicino alle mani, davanti). Non conta il
## verso del corpo, che serve solo a scegliere fra le cose vicine. La scelta come quelle di _cerca, {} se no.
func scelta_voce(v: Dictionary, g: Giocatore, chi: String) -> Dictionary:
	var ia: Dictionary = _registro.get(String(v.get("base", "")), {})
	if ia.is_empty() or g == null:
		return {}
	var pid := int(v["persona"])
	var ctx := {"id": v["id"], "persona": pid, "peer": Rete.mio_id(), "chi_tutti": [chi]}
	if not _visibile(ia, chi, ctx):
		return {}
	var origine := g.global_position + Vector3.UP * g.altezza_mani()
	var t := _punto(ia, pid, origine)
	if t == Vector3.INF or (v.get("posto", false) and t.distance_to(v["punto"]) > 0.05):
		return {}
	if origine.distance_to(t) > float(ia.get("raggio", Regole.DISTANZA_INTERAZIONE)) or absf(t.y - origine.y) > 2.0:
		return {}
	var azioni := _azioni_per(ia, chi, ctx)
	if azioni.is_empty():
		return {}
	var occhi := g.global_position + Vector3.UP * g.altezza_occhi()
	if ia.get("vista", true) and not _si_vede(occhi, t, _bersaglio_vista(ia, pid), String(ia.get("porta", ""))):
		return {}
	return {"id": v["id"], "base": v["base"], "persona": pid, "nome": String(_valore(ia.get("nome", ""), [chi])),
		"azioni": azioni, "punto": t, "nodo": v.get("nodo"), "dal_cursore": true}


## La voce `v` è proprio la cosa a tiro (per i posti di un interagibile con «tutti», lo stesso posto)?
func e_a_tiro(v: Dictionary) -> bool:
	if _a_tiro.is_empty() or String(v["id"]) != String(_a_tiro["id"]):
		return false
	if not v.get("posto", false):
		return true
	var p: Variant = _a_tiro.get("punto")
	return p is Vector3 and (p as Vector3).distance_to(v["punto"]) < 0.05


## Perché la voce `v` sotto il cursore non è a tiro (per il cartellino): «Avvicinati» se è lontana, «Non ci arrivi da
## qui» se c'è un muro in mezzo, «Girati da quella parte» per un posto di un interagibile con «tutti» vicino ma che il
## server non sceglierebbe (sceglie il più vicino davanti al corpo: lo sgabello alle spalle no).
func _motivo(v: Dictionary, g: Giocatore, chi: String) -> String:
	var ia: Dictionary = _registro.get(String(v.get("base", "")), {})
	if ia.is_empty() or g == null:
		return "Avvicinati"
	var pid := int(v["persona"])
	var origine := g.global_position + Vector3.UP * g.altezza_mani()
	var raggio := float(ia.get("raggio", Regole.DISTANZA_INTERAZIONE))
	var t: Vector3 = v["punto"] if v.get("posto", false) else _punto(ia, pid, origine)
	if t == Vector3.INF or origine.distance_to(t) > raggio or absf(t.y - origine.y) > 2.0:
		return "Avvicinati"
	var occhi := g.global_position + Vector3.UP * g.altezza_occhi()
	if ia.get("vista", true) and not _si_vede(occhi, t, _bersaglio_vista(ia, pid), String(ia.get("porta", ""))):
		return "Non ci arrivi da qui"
	if v.get("posto", false):
		return "Girati da quella parte"
	return "Avvicinati"


## Che cosa scrive il HUD accanto al cursore, e la sovrimpressione del cursore (se non è la cosa a tiro).
func _aggiorna_sotto(g: Giocatore, chi: String) -> void:
	var v: Dictionary = _puntatore.voce() if _puntatore.mostra() else {}
	if v.is_empty():
		_sotto = {}
		_evidenzia_cursore.mostra(null, Vector3.INF)
		return
	var a_portata := e_a_tiro(v)
	_sotto = {"id": v["id"], "nome": nome_voce(v, chi), "a_portata": a_portata,
		"azioni": _a_tiro.get("azioni", []) if a_portata else azioni_voce(v, chi),
		"motivo": "" if a_portata else _motivo(v, g, chi), "schermo": _puntatore.schermo()}
	# la cosa a tiro ha già la sua (arancio); le altre quella del cursore, più chiara, che si vede anche sotto il velo
	var n: Node3D = null
	var punto := Vector3.INF
	if not a_portata:
		var ia: Dictionary = _registro.get(String(v["base"]), {})
		var spento := ia.get("evidenzia") is bool and not bool(ia["evidenzia"])
		var dato: Variant = v.get("nodo")
		n = dato if is_instance_valid(dato) and dato is Node3D else null
		if n == null and v.get("giocatore", "") != "":
			var gg := Gioco.giocatore(String(v["giocatore"]))
			n = gg.figura() if gg and not spento else null
		if n == null and not spento:
			punto = _puntatore.punto_voce(v)
		if _parenti(n, _evidenzia.bersaglio()):
			n = null
			punto = Vector3.INF
	_evidenzia_cursore.mostra(n, punto)


# =====================================================================================================================
# Tasti (client)
# =====================================================================================================================

func _premi(tasto: String, g: Giocatore) -> void:
	if not _tenuta.is_empty() or _a_tiro.is_empty():
		return
	# le azioni di adesso (lo stato può essere cambiato dall'ultima ricerca)
	var ia: Dictionary = _registro.get(_a_tiro["base"], {})
	if ia.is_empty():
		return
	var chi := Gioco.mio()
	_a_tiro["azioni"] = _azioni_per(ia, chi, {"id": _a_tiro["id"], "persona": _a_tiro["persona"], "peer": Rete.mio_id(), "chi_tutti": [chi]})
	var az: Dictionary = {}
	for a in _a_tiro["azioni"]:
		if a["tasto"] == tasto:
			az = a
			break
	if az.is_empty():
		return
	if not az["attiva"]:
		negata.emit(String(_a_tiro["id"]), String(az["no"]))
		_avviso(String(az["no"]))
		return
	if az["durata"] > 0.0 or az["in_due"]:
		if g.bloccato:
			return
		_tenuta = {"id": _a_tiro["id"], "a": az["indice"], "t0": Time.get_ticks_msec() / 1000.0, "durata": az["durata"],
			"in_due": az["in_due"], "testo": az["testo"], "due_da": -1.0, "tasto": tasto, "confermata": false}
		g.imposta_bloccato(true, String(az["anim"]))
		_bloccato_da_me = true
		Rete.chiedi(&"int/tieni", {"id": _a_tiro["id"], "a": az["indice"], "si": true})
	else:
		Rete.chiedi(&"int/fai", {"id": _a_tiro["id"], "a": az["indice"]})
		if String(az["anim"]) != "" and not g.bloccato:
			g.suona_azione(String(az["anim"]))


func _aggiorna_tenuta(g: Giocatore) -> void:
	if _tenuta.is_empty():
		return
	var azione := "interagisci" if _tenuta["tasto"] == "E" else "azione_alternativa"
	var ora := Time.get_ticks_msec() / 1000.0
	var chiave := "%s|%d" % [_tenuta["id"], _tenuta["a"]]
	var chi_tiene: Array = (Rete.leggi_stato("int/tieni", {}) as Dictionary).get(chiave, [])
	if Gioco.mio() in chi_tiene:
		_tenuta["confermata"] = true
	var finita := false
	if not Input.is_action_pressed(azione) or not g.comandi_attivi:
		Rete.chiedi(&"int/tieni", {"id": _tenuta["id"], "a": _tenuta["a"], "si": false})
		finita = true
	elif _tenuta["confermata"] and not Gioco.mio() in chi_tiene:
		finita = true          # fatta (o rifiutata) dal server
	elif not _tenuta["confermata"] and ora - float(_tenuta["t0"]) > ATTESA_TENUTA:
		finita = true          # il server non l'ha accettata
	if _tenuta["in_due"] and chi_tiene.size() >= 2 and float(_tenuta["due_da"]) < 0.0:
		_tenuta["due_da"] = ora
	elif _tenuta["in_due"] and chi_tiene.size() < 2:
		_tenuta["due_da"] = -1.0
	if finita:
		_tenuta = {}
		if _bloccato_da_me:
			_bloccato_da_me = false
			g.imposta_bloccato(false)


func _avviso(testo: String) -> void:
	var ui: Node = Gioco.interfaccia
	if ui and ui.has_method("avviso_locale") and testo != "":
		ui.avviso_locale(testo)


# =====================================================================================================================
# Server
# =====================================================================================================================

## Ricontrolla una richiesta: { ia, az, ctx } se va bene, { motivo } se no.
func _valida(chi: String, id: String, a: int, peer: int) -> Dictionary:
	if chi.is_empty():
		return {"motivo": "Non controlli nessun personaggio."}
	var base := id
	var pid := -1
	if "@" in id:
		base = id.get_slice("@", 0)
		pid = int(id.get_slice("@", 1))
	var ia: Dictionary = _registro.get(base, {})
	if ia.is_empty():
		return {"motivo": "Non c'è niente."}
	if pid >= 0:
		var pe: Dictionary = Sim.persona_id(pid)
		if pe.is_empty() or not ia.has("persone") or not bool(_valore(ia["persone"], [pe])):
			return {"motivo": "Non c'è nessuno."}
	var ctx := {"id": id, "persona": pid, "peer": peer, "chi_tutti": [chi]}
	if not _visibile(ia, chi, ctx):
		return {"motivo": "Non c'è niente."}
	var azioni: Array = ia["azioni"]
	if a < 0 or a >= azioni.size():
		return {"motivo": "Non si può."}
	var az: Dictionary = azioni[a]
	if String(_valore(az.get("testo", ""), [chi, ctx])).is_empty():
		return {"motivo": "Non si può."}
	if az.has("se") and not bool(_valore(az["se"], [chi, ctx])):
		return {"motivo": String(_valore(az.get("no", "Non si può."), [chi, ctx]))}
	var g := Gioco.giocatore(chi)
	if g == null or not g.is_inside_tree():
		return {"motivo": "Non c'è il personaggio."}
	var origine := g.global_position + Vector3.UP * g.altezza_mani()
	var t := _punto(ia, pid, origine)
	if t == Vector3.INF or origine.distance_to(t) > float(ia.get("raggio", Regole.DISTANZA_INTERAZIONE)) + TOLLERANZA:
		return {"motivo": "Sei troppo lontano."}
	if ia.get("vista", true) and not _si_vede(g.global_position + Vector3.UP * g.altezza_occhi(), t, _bersaglio_vista(ia, pid), String(ia.get("porta", ""))):
		return {"motivo": "Non ci arrivi da qui."}
	return {"ia": ia, "az": az, "ctx": ctx}


func _su_richiesta(peer: int, azione: StringName, arg: Dictionary) -> void:
	match azione:
		&"int/fai":
			var chi := Rete.giocatore_di(peer)
			var v := _valida(chi, String(arg.get("id", "")), int(arg.get("a", -1)), peer)
			if v.has("motivo"):
				_rifiuta(chi, String(v["motivo"]))
				return
			if float(v["az"].get("durata", 0.0)) > 0.0 or v["az"].get("in_due", false):
				_rifiuta(chi, "Tieni premuto.")
				return
			_esegui(v, chi)
		&"int/tieni":
			_tieni(Rete.giocatore_di(peer), String(arg.get("id", "")), int(arg.get("a", -1)), bool(arg.get("si", false)), peer)
		&"int/risposta":
			var n := int(arg.get("n", -1))
			var s: Dictionary = _scelte.get(n, {})
			if s.is_empty() or Rete.giocatore_di(peer) != s["chi"]:
				return
			_scelte.erase(n)
			_chiama(s["risposta"], [int(arg.get("i", -1))])


func _rifiuta(chi: String, motivo: String) -> void:
	if chi != "" and motivo != "":
		Gioco.messaggio(motivo, chi, "avviso")


func _esegui(v: Dictionary, chi: String) -> void:
	if v["az"].has("fai"):
		_chiama(v["az"]["fai"], [chi, v["ctx"]])
	fatto.emit(chi, String(v["ctx"]["id"]), (v["ia"]["azioni"] as Array).find(v["az"]))


func _tieni(chi: String, id: String, a: int, si: bool, peer: int) -> void:
	var k := "%s|%d" % [id, a]
	if not si:
		if _tenute.has(k):
			(_tenute[k]["chi"] as Dictionary).erase(chi)
			# se restano solo personaggi liberi che facevano da secondo, la tenuta finisce
			var aiuti: Dictionary = _tenute[k].get("aiuti", {})
			if (_tenute[k]["chi"] as Dictionary).keys().all(func(q: String) -> bool: return aiuti.has(q)):
				_tenute.erase(k)
			_pubblica_tenute()
		return
	var v := _valida(chi, id, a, peer)
	if v.has("motivo"):
		_rifiuta(chi, String(v["motivo"]))
		return
	if float(v["az"].get("durata", 0.0)) <= 0.0 and not v["az"].get("in_due", false):
		_esegui(v, chi)
		return
	if not _tenute.has(k):
		_tenute[k] = {"chi": {}, "id": id, "a": a, "peer": {}, "aiuti": {}}
	_tenute[k]["chi"][chi] = Time.get_ticks_msec()
	_tenute[k]["peer"][chi] = peer
	_pubblica_tenute()


func _controlla_tenute() -> void:
	if _tenute.is_empty():
		return
	var ora := Time.get_ticks_msec()
	var cambiate := false
	for k in _tenute.keys():
		var t: Dictionary = _tenute[k]
		var chi_tiene: Dictionary = t["chi"]
		var buona: Dictionary = {}
		for chi in chi_tiene.keys():
			var v := _valida(chi, t["id"], t["a"], int(t["peer"].get(chi, 0)))
			if v.has("motivo"):
				chi_tiene.erase(chi)
				cambiate = true
			else:
				buona = v
		if chi_tiene.is_empty():
			_tenute.erase(k)
			continue
		var az: Dictionary = buona["az"]
		var durata := int(float(az.get("durata", 0.0)) * 1000.0)
		if az.get("in_due", false):
			var aiuti: Dictionary = t.get("aiuti", {})
			if chi_tiene.keys().all(func(q: String) -> bool: return aiuti.has(q)):
				_tenute.erase(k)          # sono rimasti solo gli aiuti: chi teneva premuto ha lasciato
				cambiate = true
				continue
			if chi_tiene.size() < 2:
				# un personaggio libero fermo lì accanto fa da secondo (si gioca anche in meno di quattro)
				var aiuto := _aiuto_libero(t, chi_tiene)
				if aiuto == "":
					continue
				chi_tiene[aiuto] = ora
				t["peer"][aiuto] = 0
				aiuti[aiuto] = true
				t["aiuti"] = aiuti
				cambiate = true
				continue
			var da := 0
			for chi in chi_tiene:
				da = maxi(da, int(chi_tiene[chi]))
			if ora - da >= durata:
				var tutti := chi_tiene.keys()
				tutti.sort()
				buona["ctx"]["chi_tutti"] = tutti
				_tenute.erase(k)
				cambiate = true
				_pubblica_tenute()
				var primo := String(tutti[0])
				for q in tutti:
					if not aiuti.has(q):
						primo = String(q)
						break
				_esegui(buona, primo)
		else:
			for chi in chi_tiene.keys():
				if ora - int(chi_tiene[chi]) >= durata:
					chi_tiene.erase(chi)
					cambiate = true
					_pubblica_tenute()
					var v := _valida(chi, t["id"], t["a"], int(t["peer"].get(chi, 0)))
					if not v.has("motivo"):
						_esegui(v, chi)
			if chi_tiene.is_empty():
				_tenute.erase(k)
	if cambiate:
		_pubblica_tenute()


## Un personaggio libero (nessuno lo controlla) fermo entro AIUTO_METRI da chi tiene premuta un'azione «in due», che
## potrebbe farla anche lui (distanza, condizioni): fa da secondo. "" se non c'è.
func _aiuto_libero(t: Dictionary, chi_tiene: Dictionary) -> String:
	if chi_tiene.is_empty():
		return ""
	var chi := String(chi_tiene.keys()[0])
	var g := Gioco.giocatore(chi)
	if g == null or Rete.peer_di(chi) == 0:
		return ""          # l'aiuto lo ha solo chi tiene premuto davvero (un giocatore)
	for q in Gioco.PERSONAGGI:
		if chi_tiene.has(q) or Rete.peer_di(q) != 0:
			continue
		if Gioco.movimenti and not Gioco.movimenti.movimento(q).is_empty():
			continue
		if Gioco.giornata and Gioco.giornata.e_fuori(q):
			continue
		var gq := Gioco.giocatore(q)
		if gq == null or gq.global_position.distance_to(g.global_position) > AIUTO_METRI:
			continue
		if _valida(q, String(t["id"]), int(t["a"]), 0).has("motivo"):
			continue
		return q
	return ""


func _pubblica_tenute() -> void:
	var d := {}
	for k in _tenute:
		var l: Array = (_tenute[k]["chi"] as Dictionary).keys()
		if not l.is_empty():
			l.sort()
			d[k] = l
	Rete.imposta_stato("int/tieni", d if not d.is_empty() else null)


func mostra_testo(personaggio: String, titolo: String, testo: String, id: String = "") -> void:
	if not Gioco.sono_server():
		return
	Rete.annuncia(&"testo", {"a": personaggio, "titolo": titolo, "testo": testo})
	letto.emit(personaggio, id, titolo, testo)


func dici(personaggio: String, chi_parla: String, frase: String, a_tutti: bool = false) -> void:
	if not Gioco.sono_server():
		return
	Gioco.messaggio(frase, "" if a_tutti else personaggio, "frase", chi_parla)
	detto.emit(personaggio, chi_parla, frase)


func _frase(chi: String, id: String, f: Dictionary) -> void:
	var frasi: Array = f.get("frasi", [])
	if frasi.is_empty():
		return
	var n := int(Rete.leggi_stato("int/frase/" + id, 0))
	Rete.imposta_stato("int/frase/" + id, n + 1)
	dici(chi, String(f.get("chi", "")), String(frasi[n % frasi.size()]), bool(f.get("a_tutti", false)))


func scegli(personaggio: String, titolo: String, opzioni: Array, risposta: Callable) -> int:
	if not Gioco.sono_server():
		return -1
	_n_scelta += 1
	_scelte[_n_scelta] = {"chi": personaggio, "risposta": risposta}
	var testi := []
	for o in opzioni:
		testi.append(String(o))
	Rete.annuncia(&"scelta", {"n": _n_scelta, "a": personaggio, "titolo": titolo, "opzioni": testi})
	return _n_scelta


## Una parte mobile di un arredo (leva, volantino, sportello) che segue una chiave di stato, su ogni computer e anche
## per chi entra dopo: con il valore vero va a riposo + `spostamento` (radianti per le rotazioni, metri per le
## posizioni), con falso o senza chiave torna a riposo. Va chiamata su TUTTI i computer (come aggiungi). Esempio:
##   Gioco.interazioni.parte_con_stato("via1/valvola", "generatore_cisterna", "G7_Volantino", "rotation:z", deg_to_rad(-720))
func parte_con_stato(chiave: String, arredo: String, parte: String, proprieta: String, spostamento: float, durata: float = 0.8) -> void:
	var a: Node3D = Gioco.arredi().trova(arredo) if Gioco.arredi() else null
	var p: Node3D = a.find_child(parte, true, false) as Node3D if a else null
	if p == null:
		push_warning("Interazioni.parte_con_stato: non trovo %s/%s" % [arredo, parte])
		return
	var riposo := float(p.get_indexed(proprieta))
	var metti := func(valore: Variant, subito: bool) -> void:
		var verso := riposo + (spostamento if (valore is bool and valore) or (valore is float and valore != 0.0) or (valore is int and valore != 0) else 0.0)
		if subito or not p.is_inside_tree():
			p.set_indexed(proprieta, verso)
		else:
			p.create_tween().tween_property(p, NodePath(proprieta), verso, durata).set_trans(Tween.TRANS_SINE)
	metti.call(Rete.leggi_stato(chiave, false), true)
	# la parte è tenuta con un riferimento debole e il collegamento si toglie quando la parte esce dalla scena: senza,
	# a partita chiusa il segnale chiamava una lambda che teneva un nodo ormai liberato
	var debole: WeakRef = weakref(p)
	var segui := func(k: String, v: Variant) -> void:
		if k == chiave and debole.get_ref() != null:
			metti.call(v, false)
	Rete.stato_cambiato.connect(segui)
	p.tree_exiting.connect(func() -> void:
		if Rete.stato_cambiato.is_connected(segui):
			Rete.stato_cambiato.disconnect(segui), CONNECT_ONE_SHOT)


func ripristina() -> void:
	if not Gioco.sono_server():
		return
	_tenute.clear()
	_scelte.clear()
	Rete.imposta_stato("int/tieni", null)
	for k in Rete.stato.keys():
		if String(k).begins_with("int/frase/"):
			Rete.imposta_stato(k, null)
