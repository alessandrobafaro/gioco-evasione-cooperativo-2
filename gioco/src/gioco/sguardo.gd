extends Node
## Sguardo (Gioco.sguardo) — farsi vedere (REGOLE.md, «Farsi vedere», «Il buio»): chi vede chi, l'indicatore che si
## riempie, richiami, perquisizioni, allarmi. Decide SOLO il server; ai client arriva lo stato dell'indicatore.
##
## CHI VEDE
##   Gli agenti e il personale (tecnico, medico, capo d'arte: i «civili») della simulazione, in un cono di
##   Regole.VISTA_AGENTE_GRADI fino a Regole.VISTA_AGENTE_METRI (al buio Regole.VISTA_AL_BUIO_METRI), più chi è a meno di
##   VICINO_METRI anche fuori dal cono, se fra i due non ci sono muri (Sim.linea_libera). Una persona stesa, portata o
##   addormentata, o sulle scale, non vede. Le telecamere accese di Edificio (cono di pianta, muri in mezzo); al buio
##   sono spente. Gli altri detenuti non contano. Le porte chiuse fermano lo sguardo, quelle a sbarre e i vetri no:
##   lo sguardo tiene allineata la griglia della vista della simulazione (Sim.chiudi_porta(id, chiusa, ["vista"]))
##   con le porte di Edificio, anche dopo ogni Sim.avvia (giorno nuovo).
##   Non si vede: chi è già fuori sulla strada (Gioco.giornata.e_fuori), chi è nascosto (nascondi), chi sta più di
##   90 cm sotto il pavimento del suo piano (cunicolo, pozzi).
##
## L'INDICATORE (uno per personaggio, controllato o no)
##   Si riempie in Regole.SECONDI_PER_ESSERE_NOTATI di sguardo continuo mentre il personaggio fa qualcosa che non va,
##   e si svuota in SVUOTA_SECONDI quando lo sguardo cessa. «Qualcosa che non va» (infrazione()):
##     - un luogo vietato (Gioco.zone) → allarme;  fuori posto → richiamo;
##     - un segno messo da un altro sistema (segna) → la sua gravità (la via 1: chi stacca il piede di porco dal
##       pannello è segnato per un attimo, richiamo);
##     - un oggetto in mano fuori dal suo posto (il piede di porco fuori dall'officina, il vassoio fuori dalla mensa:
##       Gioco.scena.infrazione) → rimprovero, vedi sotto. «Scoperto» = visto IN MANO: le tasche non si vedono, ma chi
##       lo mette in tasca o lo posa lì accanto mentre l'indicatore è acceso è in infrazione lo stesso
##       (_ricorda_oggetto, «nascosto sotto gli occhi»: finché l'indicatore non si è svuotato);
##     - vicino a un luogo sospetto (aggiungi_luogo: una persona stesa, una botola forzata) → la sua gravità.
##   Pieno: gravità ALLARME → Gioco.giornata.allarme(motivo, personaggio); gravità RICHIAMO → l'agente che l'ha visto
##   (o il più vicino, se l'ha visto una telecamera o il personale, che non insegue) riceve un ordine della regia:
##   corre dal giocatore (a Regole.VELOCITA_INSEGUIMENTO, più svelto di un giocatore che corre), lo perquisisce
##   (Regole.PERQUISIZIONE_SECONDI, giocatore fermo, animazioni perquisisce e perquisito), gli oggetti rubati spariscono
##   (Gioco.oggetti.sequestra), poi il giocatore è riportato in sala comune (al suo punto di partenza) e l'agente torna
##   alla sua routine. Gioco.richiamo e Gioco.perquisito sul server.
##   L'agente va dove il giocatore è stato visto l'ultima volta (da lui, da una telecamera o dal personale, che glielo
##   dicono). Se ci arriva e per PERSO_SECONDI non lo vede più, il giocatore è scappato → allarme. Se in
##   RICHIAMO_MASSIMO_SECONDI l'agente non riesce nemmeno ad arrivare (strada sbarrata) lascia perdere. Chi è già fuori
##   sulla strada non si insegue. Durante un richiamo l'indicatore continua a contare solo le infrazioni da allarme.
##   Gravità RIMPROVERO (Gioco.scena.infrazione: l'estintore in mano, un oggetto in mano fuori dal suo posto, anche il
##   piede di porco, la cartaccia per terra, l'armadietto di un altro…): conta SOLO se a vedere è un agente (il personale e le
##   telecamere non fanno niente), ed è la più leggera: ALLARME > RICHIAMO > RIMPROVERO, vince la più grave. Pieno:
##   fase "rimprovero" e Gioco.scena.rimprovera(personaggio, agente, infrazione), che lo ferma, lo fa rimproverare e
##   lo rimette nella sua cella con le cose che ha spostato al loro posto (durante il rimprovero lo stato dell'indicatore
##   tiene il perché, «m», anche mentre la barra si svuota); alla fine fine_rimprovero(personaggio) e
##   una tregua di Regole.TREGUA_RIMPROVERO_SECONDI (contano solo gli allarmi). Durante un richiamo, una
##   perquisizione o un altro rimprovero non si viene rimproverati.
##   Gravità LAVORO (Gioco.lavoro.infrazione: negli orari di lavoro, fuori dal luogo designato, dopo la tolleranza), la
##   più leggera di tutte: ALLARME > RICHIAMO > RIMPROVERO > LAVORO. Conta solo se a vedere è un agente; pieno, è lo
##   stesso rimprovero (fase "rimprovero"), ma Gioco.scena lo rimanda al posto di lavoro invece che in cella. Durante
##   il rimprovero lo stato tiene la gravità con cui è cominciato («g»: "rimprovero" o "lavoro").
##   Perquisizioni (perquisizioni_attive, la via le accende alle 12:00 se manca la leva): gli agenti di ronda che vedono
##   un giocatore entro Regole.PERQUISIZIONE_METRI lo fermano e lo perquisiscono subito, anche se è al suo posto (non lo
##   riaccompagnano); lo stesso giocatore non viene riperquisito prima di CONTROLLO_RIPETUTO_SECONDI.
##
## INTERFACCIA (le funzioni che cambiano qualcosa: SOLO server)
##   const ALLARME := "allarme", RICHIAMO := "richiamo", RIMPROVERO := "rimprovero", LAVORO := "lavoro"
##   signal indicatore_cambiato(personaggio: String, info: Dictionary)   su tutti (vedi indicatore)
##   indicatore(personaggio) -> Dictionary   { livello: 0–1, motivo: "Sei in un luogo vietato: …", gravita: "" |
##       ALLARME | RICHIAMO | RIMPROVERO | LAVORO, fase: "" | "richiamo" | "perquisizione" | "rimprovero",
##       chi: "agente" | "personale" | "telecamera" | "" }
##   fine_rimprovero(personaggio)            (Gioco.scena, a rimprovero finito: fase "" e tregua)
##   infrazione(personaggio) -> Dictionary   { gravita, motivo, racconto } o {} (che cosa non va, ora, visto o no)
##   segna(personaggio, motivo, gravita, secondi = 0.0)   «segnato» per `secondi` (0 = finché non si toglie)
##   togli_segno(personaggio, motivo = "")                 ("" = tutti i segni del personaggio)
##   aggiungi_luogo(id, piano, x, y, raggio, gravita, motivo) / togli_luogo(id)    luoghi sospetti
##   nascondi(personaggio, si)               nessuno lo vede (dentro un carrello, sotto le lenzuola…)
##   perquisizioni_attive: bool              (stato "sguardo/perquisizioni", su tutti)
##   chi_vede(personaggio) -> Array          [{ tipo, id, nome }] chi lo vedeva all'ultimo controllo (anche senza infrazione)
##   vede(osservatore: Dictionary, piano, x, y) -> bool, osservatori() -> Array   (per la via e per le prove)
##   richiamo_in_corso(personaggio) -> bool;  annulla_richiamo(personaggio)
##   mostra_coni(si), coni_visibili()        il disegno di debug a terra (anche con F3 o -- --coni): coni e chi vede chi
##   filtro_osservatori: Callable            per le prove e la messa a punto: tiene solo gli osservatori voluti
##   costo_ms() -> float                     quanto costa in media un controllo (ms)
## Tutto si azzera (segni, luoghi, richiami, perquisizioni, indicatori) a ogni Gioco.giorno_iniziato.
##
## STATO: "sguardo/<A-D>" { l, m, g, f, chi } (manca: indicatore vuoto) · "sguardo/perquisizioni" true (manca: spente)
## EVENTI: &"sguardo_blocca" { p, si, anim }   ferma (o libera) un giocatore su tutti i computer

signal indicatore_cambiato(personaggio: String, info: Dictionary)

const ALLARME := "allarme"
const RICHIAMO := "richiamo"
const RIMPROVERO := "rimprovero"
const LAVORO := "lavoro"              # fuori dal posto di lavoro dopo la tolleranza (Gioco.lavoro): la più leggera
const GRAVITA := {ALLARME: 4, RICHIAMO: 3, RIMPROVERO: 2, LAVORO: 1}
const INTERVALLO := 0.1               # secondi fra un controllo e l'altro (dieci volte al secondo, non a ogni fotogramma)
const SVUOTA_SECONDI := 2.4           # da pieno a vuoto senza nessuno che guarda
const MEMORIA_SOTTO := 0.05           # sotto, l'indicatore si vede vuoto (lo stato è a passi di 0,05): l'agente non
                                      # si ricorda più con che cosa l'aveva visto (_ricorda_oggetto)
const VICINO_METRI := 1.0             # così vicino ci si accorge di qualcuno anche fuori dal cono (ma non attraverso i muri)
const SOTTO_IL_PAVIMENTO := 0.9       # metri sotto il pavimento del piano: cunicolo, pozzi
const PERSO_SECONDI := 8.0            # l'agente arrivato dove l'ha visto non lo vede da tanto: è scappato (allarme)
const AL_PUNTO_METRI := 2.0           # così vicino al punto dove l'ha visto, l'agente ci è arrivato
const RICHIAMO_MASSIMO_SECONDI := 60.0  # l'agente che in tanto tempo non riesce ad arrivare lascia perdere
const RAGGIUNTO_METRI := 1.5          # da qui l'agente comincia la perquisizione
const TREGUA_SECONDI := 5.0           # dopo un richiamo o una perquisizione l'indicatore resta fermo per tanto
const CONTROLLO_RIPETUTO_SECONDI := 90.0
const RIORDINA_SECONDI := 0.3         # ogni quanto l'agente che insegue ricalcola dove andare
const PRIORITA_ORDINE := 7            # sopra routine, curiosità, rumori e visite; sotto «steso» (9)
const POSE_CIECHE := ["a_terra", "portato", "sdraiato", "dorme", "cade"]
## Porte di tipo «d» con il vetro: chiuse non fermano lo sguardo (la porta a vetri della sala ristoro agenti).
const PORTE_TRASPARENTI := ["p1:72"]
const NOMI_OGGETTI := {"piede_di_porco": "il piede di porco", "chiavi_tecnico": "le chiavi del tecnico",
	"lassativo": "il lassativo", "fermaporta": "il fermaporta", "lenzuola_sporche": "le lenzuola sporche"}

## Per le prove e per mettere a punto: se valida, degli osservatori restano solo quelli per cui restituisce true.
var filtro_osservatori := Callable()
var perquisizioni_attive: bool:
	get:
		return bool(Rete.leggi_stato("sguardo/perquisizioni", false))
	set(v):
		if Gioco.sono_server():
			Rete.imposta_stato("sguardo/perquisizioni", true if v else null)

var _attesa := 0.0
var _stato := {}              # personaggio → { livello, motivo, gravita, racconto, chi, chi_id, tregua, fase, … }
var _inviati := {}            # personaggio → ultimo valore mandato nello stato
var _segni := {}              # personaggio → motivo → { gravita, fino (s, 0 = sempre) }
var _luoghi := {}             # id → { piano, x, y, raggio, gravita, motivo }
var _nascosti := {}           # personaggio → true
var _visti := {}              # personaggio → [osservatori che lo vedono]
var _osservatori: Array = []  # ultimo elenco (per il disegno)
var _porte_vista := {}        # id porta → true: chiusa da me nella griglia della vista
var _motore_porte: Object = null
var _tempi := PackedFloat64Array()
var _coni: Node = null
var _t := 0.0                 # secondi dall'inizio (orologio dei controlli)
var _ultimo_t := 0.0          # quando c'è stato l'ultimo controllo
var _passo := INTERVALLO      # secondi veri dall'ultimo controllo: quanto si riempie o si svuota l'indicatore


func _ready() -> void:
	Gioco.iscrivi("sguardo", self)
	Rete.stato_cambiato.connect(_su_stato)
	Rete.evento.connect(_su_evento)
	Gioco.giorno_iniziato.connect(_su_giorno)
	for p in Gioco.PERSONAGGI:
		_stato[p] = _vuoto()
		_inviati[p] = {"l": 0.0, "m": "", "g": "", "f": "", "chi": ""}     # vuoto: nello stato non c'è la chiave
	if "--coni" in OS.get_cmdline_user_args():
		mostra_coni.call_deferred(true)


func _vuoto() -> Dictionary:
	return {"livello": 0.0, "motivo": "", "gravita": "", "racconto": "", "chi": "", "chi_id": -1, "tregua": 0.0,
		"fase": "", "agente": -1, "visto_t": 0.0, "inizio": 0.0, "cerca_t": 0.0, "pos": Vector2.ZERO, "piano": "", "ordinato": Vector2.INF,
		"ordinato_t": -100.0, "fine_perq": 0.0, "controllo": false, "ultimo_controllo": -1000.0, "motivo_richiamo": "",
		"visto_con": {}}


# ================================================================================================ interfaccia

func indicatore(personaggio: String) -> Dictionary:
	var v: Variant = Rete.leggi_stato("sguardo/" + personaggio, {})
	var d: Dictionary = v if v is Dictionary else {}
	return {"livello": float(d.get("l", 0.0)), "motivo": String(d.get("m", "")), "gravita": String(d.get("g", "")),
		"fase": String(d.get("f", "")), "chi": String(d.get("chi", ""))}


func segna(personaggio: String, motivo: String, gravita: String, secondi: float = 0.0) -> void:
	if not _segni.has(personaggio):
		_segni[personaggio] = {}
	_segni[personaggio][motivo] = {"gravita": gravita, "fino": (_t + secondi) if secondi > 0.0 else 0.0}


func togli_segno(personaggio: String, motivo: String = "") -> void:
	if motivo == "":
		_segni.erase(personaggio)
	elif _segni.has(personaggio):
		_segni[personaggio].erase(motivo)


func aggiungi_luogo(id: String, piano: String, x: float, y: float, raggio: float, gravita: String, motivo: String) -> void:
	_luoghi[id] = {"piano": piano, "x": x, "y": y, "raggio": raggio, "gravita": gravita, "motivo": motivo}


func togli_luogo(id: String) -> void:
	_luoghi.erase(id)


func nascondi(personaggio: String, si: bool) -> void:
	if si:
		_nascosti[personaggio] = true
	else:
		_nascosti.erase(personaggio)


func chi_vede(personaggio: String) -> Array:
	return _visti.get(personaggio, []).map(func(o: Dictionary) -> Dictionary:
		return {"tipo": o["tipo"], "id": o["id"], "nome": o["nome"]})


func richiamo_in_corso(personaggio: String) -> bool:
	return _stato.get(personaggio, {}).get("fase", "") != ""


func costo_ms() -> float:
	if _tempi.is_empty():
		return 0.0
	var s := 0.0
	for t in _tempi:
		s += t
	return s / _tempi.size()


func mostra_coni(si: bool) -> void:
	if si and _coni == null:
		_coni = Node3D.new()
		_coni.set_script(load("res://src/gioco/sguardo_coni.gd"))
		_coni.name = "ConiSguardo"
		add_child(_coni)
	elif not si and _coni != null:
		_coni.queue_free()
		_coni = null


func coni_visibili() -> bool:
	return _coni != null


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and (ev as InputEventKey).physical_keycode == KEY_F3:
		mostra_coni(_coni == null)


## Che cosa non va, adesso, per un personaggio (visto o no): { gravita, motivo (per lo schermo, «Sei…»),
## racconto (per l'allarme, «C è…») }, o {} se è tutto a posto. Vince l'allarme sul richiamo.
func infrazione(personaggio: String) -> Dictionary:
	var g := Gioco.giocatore(personaggio)
	if g == null:
		return {}
	var piano := g.piano()
	var q := g.pianta()
	var migliore := {}
	if Gioco.zone:
		var d: Dictionary = Gioco.zone.descrivi(personaggio, piano, q.x, q.y)
		var dove: String = (" (" + d["nome"] + ")") if d["nome"] != "" else ""
		if d["classe"] == Gioco.zone.VIETATO:
			migliore = {"gravita": ALLARME, "motivo": d["perche"], "racconto": "%s è in un luogo vietato%s" % [personaggio, dove]}
		elif d["classe"] == Gioco.zone.FUORI_POSTO:
			migliore = {"gravita": RICHIAMO, "motivo": d["perche"], "racconto": "%s è fuori posto%s" % [personaggio, dove]}
	for motivo in _segni.get(personaggio, {}):
		var s: Dictionary = _segni[personaggio][motivo]
		migliore = _peggiore(migliore, {"gravita": s["gravita"], "motivo": motivo, "racconto": "%s: %s" % [personaggio, motivo]})
	for id in _luoghi:
		var l: Dictionary = _luoghi[id]
		if l["piano"] == piano and q.distance_to(Vector2(l["x"], l["y"])) <= float(l["raggio"]):
			migliore = _peggiore(migliore, {"gravita": l["gravita"], "motivo": l["motivo"], "racconto": "%s: %s" % [personaggio, l["motivo"]]})
	# le cose di tutti i giorni (leggera: solo gli agenti, solo se non c'è niente di peggio)
	if Gioco.scena and Gioco.scena.has_method("infrazione"):
		var sc: Dictionary = Gioco.scena.infrazione(personaggio)
		if not sc.is_empty():
			migliore = _peggiore(migliore, sc)
	# fuori dal posto di lavoro dopo la tolleranza (la più leggera di tutte: solo gli agenti; rimanda al lavoro)
	if Gioco.lavoro and Gioco.lavoro.has_method("infrazione"):
		var lv: Dictionary = Gioco.lavoro.infrazione(personaggio)
		if not lv.is_empty():
			migliore = _peggiore(migliore, lv)
	return migliore


## La più grave delle due (ALLARME > RICHIAMO > RIMPROVERO > LAVORO); a parità la prima.
static func _peggiore(a: Dictionary, b: Dictionary) -> Dictionary:
	if a.is_empty():
		return b
	if int(GRAVITA.get(b.get("gravita", ""), 0)) > int(GRAVITA.get(a.get("gravita", ""), 0)):
		return b
	return a


## Chi può vedere adesso: [{ tipo: "agente"|"personale"|"telecamera", id (della Sim, -1 per le telecamere), nodo,
## nome, piano, x, y, dir (gradi), portata, apertura, ronda }].
func osservatori() -> Array:
	var buio := bool(Rete.leggi_stato("buio", false))
	var out := []
	for p in Sim.persone:
		var tipo: String = p.get("tipo", "")
		if tipo != "agente" and tipo != "civile":
			continue
		if not p.get("visibile", false) or p.get("collegamento", "") != "" or p.get("posa", "") in POSE_CIECHE:
			continue
		out.append({"tipo": "agente" if tipo == "agente" else "personale", "id": int(p["id"]), "nodo": null,
			"nome": p.get("nome", ""), "piano": p["piano"], "x": float(p["x"]), "y": float(p["y"]), "dir": float(p["dir"]),
			"portata": Regole.VISTA_AL_BUIO_METRI if buio else Regole.VISTA_AGENTE_METRI,
			"apertura": Regole.VISTA_AGENTE_GRADI, "ronda": p.get("categoria", "") == "pattuglia"})
	if not buio:
		for t in get_tree().get_nodes_in_group("telecamere"):
			if not t.get("accesa"):
				continue
			out.append({"tipo": "telecamera", "id": -1, "nodo": t, "nome": "telecamera %s" % t.name, "piano": t.piano,
				"x": t.x, "y": t.y, "dir": t.direzione, "portata": t.portata, "apertura": t.apertura, "ronda": false})
	if filtro_osservatori.is_valid():
		out = out.filter(filtro_osservatori)
	return out


func vede(o: Dictionary, piano: String, x: float, y: float) -> bool:
	if o["piano"] != piano:
		return false
	var dx: float = x - o["x"]
	var dy: float = y - o["y"]
	var d := sqrt(dx * dx + dy * dy)
	if d > float(o["portata"]):
		return false
	var cono: bool = o["tipo"] == "telecamera" or d > VICINO_METRI
	var ux := cos(deg_to_rad(o["dir"]))
	var uy := sin(deg_to_rad(o["dir"]))
	if cono and d > 0.01:
		var diff := absf(wrapf(rad_to_deg(atan2(dy, dx)) - float(o["dir"]), -180.0, 180.0))
		if diff > float(o["apertura"]) * 0.5:
			return false
	if not Sim.has_method("linea_libera"):
		return true
	var x0: float = o["x"]
	var y0: float = o["y"]
	if o["tipo"] == "telecamera":
		x0 += ux * 0.35        # l'obiettivo sta sul muro: la linea parte un poco davanti
		y0 += uy * 0.35
	return Sim.linea_libera(piano, x0, y0, x, y)


## Un personaggio che si può vedere: { g, piano, q } o {} (fuori, nascosto, sotto il pavimento, non c'è).
func _bersaglio(p: String) -> Dictionary:
	var g := Gioco.giocatore(p)
	if g == null or _nascosti.has(p):
		return {}
	if Gioco.giornata and Gioco.giornata.e_fuori(p):
		return {}
	var piano := g.piano()
	if g.global_position.y < float(Mondo.QUOTA.get(piano, 0.0)) - SOTTO_IL_PAVIMENTO:
		return {}
	return {"g": g, "piano": piano, "q": g.pianta()}


# ================================================================================================ server

func _process(dt: float) -> void:
	_t += dt
	if not Gioco.sono_server() or not Rete.partita_in_corso:
		return
	_attesa -= dt
	if _attesa > 0.0:
		return
	_attesa = INTERVALLO
	if Gioco.giornata and not Gioco.giornata.in_corso():
		_ultimo_t = 0.0
		return
	var u0 := Time.get_ticks_usec()
	# il tempo vero passato dall'ultimo controllo (con fotogrammi lenti è più di INTERVALLO)
	_passo = clampf(_t - _ultimo_t, 0.0, 0.5) if _ultimo_t > 0.0 else INTERVALLO
	_ultimo_t = _t
	_sincronizza_porte()
	_controlla()
	_tempi.append((Time.get_ticks_usec() - u0) / 1000.0)
	if _tempi.size() > 200:
		_tempi = _tempi.slice(100)


func _controlla() -> void:
	for p in _segni.keys():
		for m in _segni[p].keys():
			var f: float = _segni[p][m]["fino"]
			if f > 0.0 and _t > f:
				_segni[p].erase(m)
	_osservatori = osservatori()
	for p in Gioco.PERSONAGGI:
		var s: Dictionary = _stato[p]
		var b := _bersaglio(p)
		var visti := []
		if not b.is_empty():
			for o in _osservatori:
				if vede(o, b["piano"], b["q"].x, b["q"].y):
					visti.append(o)
		_visti[p] = visti
		if s["fase"] != "":
			_segui_richiamo(p, s, b, visti)
		var inf := infrazione(p) if not b.is_empty() else {}
		inf = _ricorda_oggetto(p, s, inf)
		# durante un richiamo, o subito dopo, contano solo gli allarmi
		if not inf.is_empty() and inf["gravita"] != ALLARME and (s["fase"] != "" or _t < s["tregua"]):
			inf = {}
		# il rimprovero lo fanno solo gli agenti: il personale e le telecamere, per le cose di tutti i giorni (e per il
		# posto di lavoro), niente
		var chi_conta := visti
		if not inf.is_empty() and (inf["gravita"] == RIMPROVERO or inf["gravita"] == LAVORO):
			chi_conta = visti.filter(func(o: Dictionary) -> bool: return o["tipo"] == "agente")
		if s["fase"] == "" and not b.is_empty() and perquisizioni_attive and _t >= s["tregua"]:
			for o in visti:
				if o["tipo"] == "agente" and o["ronda"] and _t - s["ultimo_controllo"] > CONTROLLO_RIPETUTO_SECONDI \
						and b["q"].distance_to(Vector2(o["x"], o["y"])) <= Regole.PERQUISIZIONE_METRI:
					_comincia_perquisizione(p, s, b, int(o["id"]), true, "Perquisizione di controllo")
					break
		if not inf.is_empty() and not chi_conta.is_empty():
			var o: Dictionary = _scegli(chi_conta)
			s["livello"] = minf(1.0, s["livello"] + _passo / Regole.SECONDI_PER_ESSERE_NOTATI)
			s["motivo"] = inf["motivo"]
			s["gravita"] = inf["gravita"]
			s["racconto"] = inf["racconto"]
			s["chi"] = o["tipo"]
			s["chi_id"] = o["id"]
			s["chi_nome"] = o["nome"]
			if inf.get("in_mano", false) or inf.get("nascosto", false):
				s["visto_con"] = inf.duplicate()
			if s["livello"] >= 1.0:
				_pieno(p, s, b, o, inf)
		else:
			s["livello"] = maxf(0.0, s["livello"] - _passo / SVUOTA_SECONDI)
			if s["livello"] < MEMORIA_SOTTO:
				s["visto_con"] = {}
			if s["livello"] <= 0.0:
				s["motivo"] = ""
				s["gravita"] = ""
				s["chi"] = ""
		_pubblica(p, s)


## Nascosto sotto gli occhi. Visto da un agente con in mano un oggetto che non va (il piede di porco fuori dall'officina,
## il vassoio fuori dalla mensa: Gioco.scena.infrazione_in_mano), metterlo in tasca o posarlo lì accanto (entro
## Regole.NASCOSTO_METRI, per terra o in un contenitore che non è il suo posto) mentre l'indicatore è ancora acceso non
## basta: l'agente l'ha visto, e l'indicatore continua a riempirsi con lo stesso oggetto. La memoria si perde quando
## l'indicatore si è svuotato, o se l'oggetto torna davvero al suo posto (o lo prende un altro).
func _ricorda_oggetto(p: String, s: Dictionary, inf: Dictionary) -> Dictionary:
	var v: Dictionary = s.get("visto_con", {})
	if v.is_empty() or (not inf.is_empty() and inf.get("in_mano", false)):
		return inf
	var id := String(v.get("oggetto", ""))
	var og: Node = Gioco.oggetti
	var sc: Node = Gioco.scena
	if s["livello"] < MEMORIA_SOTTO or s["fase"] != "" or id == "" or og == null or sc == null or not og.esiste(id):
		s["visto_con"] = {}
		return inf
	var come := ""
	if og.chi_ha(id) == p and og.in_mano(p) != id:
		come = "l'hai messo in tasca"
	elif sc.vicino_a(p, id) and not sc.a_posto(id):
		come = "l'hai posato lì"
	if come == "":
		s["visto_con"] = {}
		return inf
	var r := v.duplicate()
	r.erase("in_mano")
	r["nascosto"] = true
	var base := String(v.get("motivo_base", v.get("motivo", "")))
	r["motivo_base"] = base
	r["motivo"] = "%s (%s: l'agente ti ha visto)" % [base, come]
	r["racconto"] = "%s: %s" % [p, String(r["motivo"]).to_lower()]
	return _peggiore(inf, r)


## Fra chi vede, chi conta di più: un agente (può inseguire), poi il personale, poi le telecamere; a parità il primo.
func _scegli(visti: Array) -> Dictionary:
	var ordine := {"agente": 0, "personale": 1, "telecamera": 2}
	var migliore: Dictionary = visti[0]
	for o in visti:
		if ordine[o["tipo"]] < ordine[migliore["tipo"]]:
			migliore = o
	return migliore


func _pieno(p: String, s: Dictionary, b: Dictionary, o: Dictionary, inf: Dictionary) -> void:
	if inf["gravita"] == ALLARME:
		var da := {"agente": "da un agente", "personale": "dal personale", "telecamera": "da una telecamera"}
		var motivo := "%s, visto %s." % [inf["racconto"], da.get(o["tipo"], "")]
		if o["tipo"] != "telecamera" and o["nome"] != "":
			motivo = "%s, visto da %s." % [inf["racconto"], o["nome"]]
		if Gioco.giornata:
			Gioco.giornata.allarme(motivo, p)
		else:
			Gioco.allarme_scattato.emit(motivo, p)
		return
	if s["fase"] != "":
		return
	if inf["gravita"] == RIMPROVERO or inf["gravita"] == LAVORO:
		# (LAVORO: lo stesso rimprovero, ma Gioco.scena lo rimanda al posto di lavoro invece che in cella)
		if o["tipo"] != "agente" or _occupati().has(int(o["id"])) or Gioco.scena == null:
			return
		s["fase"] = "rimprovero"
		s["gravita_fase"] = inf["gravita"]
		s["agente"] = int(o["id"])
		s["inizio"] = _t
		s["motivo_richiamo"] = inf["motivo"]
		Gioco.scena.rimprovera(p, int(o["id"]), inf)
		return
	# chi l'ha visto, se è un agente libero; se no (telecamera, personale, agente già impegnato) il più vicino
	var agente := int(o["id"]) if o["tipo"] == "agente" and not _occupati().has(int(o["id"])) else _agente_vicino(b["piano"], b["q"])
	if agente < 0:
		return
	s["fase"] = "richiamo"
	s["agente"] = agente
	s["controllo"] = false
	s["motivo_richiamo"] = inf["motivo"]
	s["visto_t"] = _t
	s["inizio"] = _t
	s["cerca_t"] = _t
	s["pos"] = b["q"]
	s["piano"] = b["piano"]
	s["ordinato_t"] = -100.0
	var nome: String = Sim.persona_id(agente).get("nome", "Un agente")
	Gioco.richiamo.emit(p, agente, inf["motivo"])
	Gioco.messaggio("%s ti ha visto: «Fermo lì!» (%s)" % [nome, inf["motivo"]], p, "avviso", nome)
	_ordina_inseguimento(p, s)


## L'agente libero più vicino (stesso piano prima, poi qualunque): per le telecamere e il personale, che non inseguono.
func _agente_vicino(piano: String, q: Vector2) -> int:
	var occupati := _occupati()
	var migliore := -1
	var d_min := INF
	for o in Sim.persone:
		if o.get("tipo") != "agente" or not o.get("visibile", false) or o.get("posa", "") in POSE_CIECHE or occupati.has(int(o["id"])):
			continue
		if o["piano"] == "t":
			continue        # le sentinelle delle altane non scendono
		var d := q.distance_to(Vector2(o["x"], o["y"])) + (0.0 if o["piano"] == piano else 1000.0)
		if d < d_min:
			d_min = d
			migliore = int(o["id"])
	return migliore


## Gli agenti già impegnati in un richiamo o in una perquisizione: id → true.
func _occupati() -> Dictionary:
	var out := {}
	for p in _stato:
		if _stato[p]["fase"] != "":
			out[_stato[p]["agente"]] = true
	return out


## L'agente corre (più svelto di un giocatore che corre) dritto a dove il giocatore è stato visto l'ultima volta, e lì
## si guarda attorno. La meta si aggiorna ogni RIORDINA_SECONDI: con una meta vecchia (o fermandosi un metro prima,
## com'era) l'agente ci arrivava, si fermava, e chi correva gli restava davanti di tre metri per sempre. La
## perquisizione comincia prima di arrivargli addosso (RAGGIUNTO_METRI).
func _ordina_inseguimento(_p: String, s: Dictionary) -> void:
	var a: int = s["agente"]
	var meta: Vector2 = s["pos"]
	Sim.annulla_ordine(a, "richiamo")
	Sim.ordina(a, [{"vai": [s["piano"], meta.x, meta.y], "velocita": Regole.VELOCITA_INSEGUIMENTO, "anim": "corre",
		"desc": "insegue un detenuto"}, {"guarda": [s["pos"].x, s["pos"].y]}, {"posa": "guarda", "secondi": PERSO_SECONDI + 2.0}],
		PRIORITA_ORDINE, "richiamo")
	s["ordinato"] = s["pos"]
	s["ordinato_t"] = _t


func _segui_richiamo(p: String, s: Dictionary, b: Dictionary, visti: Array) -> void:
	if s["fase"] == "rimprovero":
		# lo porta avanti Gioco.scena; se per qualche ragione non finisce, dopo un po' si chiude da sé
		if _t - s["inizio"] > Regole.RIMPROVERO_SECONDI + Regole.DISSOLVENZA_SECONDI + 6.0:
			fine_rimprovero(p)
		return
	var a: int = s["agente"]
	var ag := Sim.persona_id(a)
	if ag.is_empty():
		_finisci_richiamo(p, s, false)
		return
	if s["fase"] == "perquisizione":
		if _t >= s["fine_perq"]:
			_fine_perquisizione(p, s)
		return
	if Gioco.giornata and Gioco.giornata.e_fuori(p):
		_finisci_richiamo(p, s, false)          # è già sulla strada: fuori non lo si insegue
		return
	var mi_vede := false
	for o in visti:
		if int(o["id"]) == a:
			mi_vede = true
	# chi lo vede (l'agente, una telecamera, il personale) dice all'agente dov'è
	if not visti.is_empty():
		s["visto_t"] = _t
		s["pos"] = b["q"]
		s["piano"] = b["piano"]
	if mi_vede and ag["piano"] == b["piano"] and b["q"].distance_to(Vector2(ag["x"], ag["y"])) <= RAGGIUNTO_METRI:
		_comincia_perquisizione(p, s, b, a, false, s["motivo_richiamo"])
		return
	# finché qualcuno lo vede, o l'agente non è ancora arrivato dove l'hanno visto, non l'ha perso
	var al_punto: bool = ag["piano"] == s["piano"] and Vector2(float(ag["x"]), float(ag["y"])).distance_to(s["pos"]) <= AL_PUNTO_METRI
	if not visti.is_empty() or not al_punto:
		s["cerca_t"] = _t
	if _t - s["cerca_t"] > PERSO_SECONDI:
		_scappato(p, s)
		return
	if _t - s["inizio"] > RICHIAMO_MASSIMO_SECONDI:
		Gioco.messaggio("L'agente non riesce ad arrivare fin lì e lascia perdere.", p, "info")
		_finisci_richiamo(p, s, true)
		return
	if _t - s["ordinato_t"] > RIORDINA_SECONDI and (s["ordinato"] as Vector2).distance_to(s["pos"]) > 0.3:
		_ordina_inseguimento(p, s)


## Il giocatore richiamato è sparito alla vista dell'agente che lo cercava: è scappato, allarme.
func _scappato(p: String, s: Dictionary) -> void:
	var nome: String = Sim.persona_id(int(s["agente"])).get("nome", "")
	var motivo := "%s è scappato a %s, che l'aveva fermato." % [p, nome if nome != "" else "un agente"]
	_finisci_richiamo(p, s, false)
	if Gioco.giornata:
		Gioco.giornata.allarme(motivo, p)
	else:
		Gioco.allarme_scattato.emit(motivo, p)


func _comincia_perquisizione(p: String, s: Dictionary, b: Dictionary, agente: int, controllo: bool, motivo: String) -> void:
	s["fase"] = "perquisizione"
	s["agente"] = agente
	s["controllo"] = controllo
	s["motivo_richiamo"] = motivo
	s["fine_perq"] = _t + Regole.PERQUISIZIONE_SECONDI
	s["livello"] = 0.0
	var q: Vector2 = b["q"]
	Sim.annulla_ordine(agente, "richiamo")
	Sim.ordina(agente, [{"guarda": [q.x, q.y], "desc": "perquisisce un detenuto"},
		{"posa": "perquisisce", "secondi": Regole.PERQUISIZIONE_SECONDI + 2.0}], PRIORITA_ORDINE, "perquisizione")
	Rete.annuncia(&"sguardo_blocca", {"p": p, "si": true, "anim": "perquisito"})
	if controllo:
		Gioco.richiamo.emit(p, agente, motivo)
	var nome: String = Sim.persona_id(agente).get("nome", "Un agente")
	Gioco.messaggio("%s ti perquisisce." % nome, p, "avviso", nome)


func _fine_perquisizione(p: String, s: Dictionary) -> void:
	var sequestrati: Array = []
	if Gioco.oggetti and Gioco.oggetti.has_method("sequestra"):
		var r: Variant = Gioco.oggetti.sequestra(p)
		if r is Array:
			sequestrati = r
	Gioco.perquisito.emit(p, s["agente"], sequestrati)
	var testo := "Perquisizione finita: non ti hanno trovato niente." if sequestrati.is_empty() else \
		"Perquisizione finita: ti hanno sequestrato %s." % ", ".join(sequestrati.map(func(t: String) -> String:
			return NOMI_OGGETTI.get(t, t.replace("_", " "))))
	if not s["controllo"] and Gioco.giornata:
		Gioco.giornata.riporta_al_punto_di_partenza(p)
		testo += " Sei stato riaccompagnato in sala comune."
	Gioco.messaggio(testo, p, "info")
	_finisci_richiamo(p, s, true)


func _finisci_richiamo(p: String, s: Dictionary, tregua: bool) -> void:
	var a: int = s["agente"]
	if s["fase"] == "perquisizione":
		Rete.annuncia(&"sguardo_blocca", {"p": p, "si": false, "anim": ""})
		if s["controllo"]:
			s["ultimo_controllo"] = _t
	if a >= 0:
		Sim.annulla_ordine(a, "richiamo")
		Sim.annulla_ordine(a, "perquisizione")
	s["fase"] = ""
	s["agente"] = -1
	s["livello"] = 0.0
	if tregua:
		s["tregua"] = _t + TREGUA_SECONDI


## Il rimprovero è finito (lo chiama Gioco.scena): niente fase, indicatore vuoto, e una tregua.
func fine_rimprovero(personaggio: String) -> void:
	var s: Dictionary = _stato.get(personaggio, {})
	if s.is_empty() or s["fase"] != "rimprovero":
		return
	s["fase"] = ""
	s["agente"] = -1
	s["livello"] = 0.0
	s["motivo"] = ""
	s["gravita"] = ""
	s["chi"] = ""
	s["visto_con"] = {}
	s["tregua"] = _t + Regole.TREGUA_RIMPROVERO_SECONDI
	_pubblica(personaggio, s)


func annulla_richiamo(personaggio: String) -> void:
	if _stato.has(personaggio) and _stato[personaggio]["fase"] != "":
		_finisci_richiamo(personaggio, _stato[personaggio], false)


func _pubblica(p: String, s: Dictionary) -> void:
	var l := snappedf(s["livello"], 0.05)
	# durante il rimprovero l'indicatore dice ancora il perché (l'indicatore si svuota, il motivo resta) e la gravità
	# (RIMPROVERO: in cella; LAVORO: al posto di lavoro)
	var m: String = s["motivo_richiamo"] if s["fase"] == "rimprovero" else s["motivo"]
	var g: String = String(s.get("gravita_fase", s["gravita"])) if s["fase"] == "rimprovero" else s["gravita"]
	var v := {"l": l, "m": m, "g": g, "f": s["fase"], "chi": s["chi"]}
	var prima: Dictionary = _inviati.get(p, {})
	if prima == v:
		return
	_inviati[p] = v
	Rete.imposta_stato("sguardo/" + p, v if (l > 0.0 or v["f"] != "" or v["m"] != "") else null)


## Tiene la griglia della vista della simulazione uguale alle porte di Edificio: una porta piena chiusa ferma lo
## sguardo. Dopo un Sim.avvia (motore nuovo) si ricomincia da capo.
func _sincronizza_porte() -> void:
	if not Sim.has_method("chiudi_porta") or not ("motore" in Sim):
		return
	if Sim.motore != _motore_porte:
		_motore_porte = Sim.motore
		_porte_vista.clear()
	if _motore_porte == null:
		return
	var e := Gioco.edificio()
	if e == null:
		return
	for porta: Porta in e.porte().values():
		if not (porta.tipo in ["d", "r"]) or porta.id in PORTE_TRASPARENTI:
			continue
		var parti := porta.id.split(":")
		if parti.size() != 2 or not parti[1].is_valid_int():
			continue
		var chiusa := not porta.aperta
		if chiusa and not _porte_vista.has(porta.id):
			Sim.chiudi_porta(porta.id, true, ["vista"])
			_porte_vista[porta.id] = true
		elif not chiusa and _porte_vista.has(porta.id):
			Sim.chiudi_porta(porta.id, false, ["vista"])
			_porte_vista.erase(porta.id)


func _su_giorno(_g: int) -> void:
	if not Gioco.sono_server():
		return
	for p in _stato:
		var s: Dictionary = _stato[p]
		if s["fase"] != "":
			# la simulazione è appena ripartita: gli ordini di prima non ci sono più
			s["agente"] = -1
			if s["fase"] == "perquisizione":
				Rete.annuncia(&"sguardo_blocca", {"p": p, "si": false, "anim": ""})
		_stato[p] = _vuoto()
		_pubblica(p, _stato[p])
	_segni.clear()
	_luoghi.clear()
	_nascosti.clear()
	perquisizioni_attive = false
	_porte_vista.clear()
	_motore_porte = null


# ================================================================================================ tutti

func _su_stato(chiave: String, _valore: Variant) -> void:
	if chiave.begins_with("sguardo/") and chiave.length() == 9:
		var p := chiave.substr(8)
		indicatore_cambiato.emit(p, indicatore(p))


func _su_evento(nome: StringName, a: Dictionary) -> void:
	if nome != &"sguardo_blocca":
		return
	var g := Gioco.giocatore(String(a.get("p", "")))
	if g == null:
		return
	if bool(a.get("si", false)):
		g.imposta_bloccato(true, String(a.get("anim", "")))
	elif not Gioco.giornata or Gioco.giornata.in_corso():
		g.imposta_bloccato(false)
