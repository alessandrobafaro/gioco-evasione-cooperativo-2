extends Node
## Scena (Gioco.scena) — le cose di tutti i giorni e il rimprovero (REGOLE.md, «Le cose di tutti i giorni» e «Il
## rimprovero»). Vive in Partita/Regole su ogni computer. Decide solo il server; tutti disegnano dallo stato condiviso,
## quindi chi entra a partita iniziata trova la tv accesa, l'armadietto aperto, il compagno seduto.
##
## GLI OGGETTI DI SCENA sono quelli di oggetti.json con il blocco «scena» { lecito, dove, frase, usa, rifiuto }:
##   lecito: false        tenerlo in mano è sempre un'infrazione (l'estintore)
##   dove: gruppo         dove può stare in mano (dati/scena.json → zone: «mensa», «lavanderia», «ovunque», «nessuna»…)
##   frase: chiave        la frase dell'agente (dati/scena.json → frasi), se non è quella della zona
##   usa: { testo, durata, anim, diventa, leggi: [titolo, testo], libro, pulisci: metri, seduto, messaggio }
##                        che cosa si fa con l'oggetto in mano (E): bere, mangiare, leggere, passare il mocio
##   rifiuto: true        va nel cestino: buttarlo per terra è un'infrazione
## Prenderli, posarli, metterli nei contenitori (staffe, armadietti, cestini, carrelli) è di Gioco.oggetti; qui ci sono
## le cose che non sono contenitori (dati/scena.json):
##   distributori (arredi con l'etichetta «distributore»)      «Usa il distributore»: si sceglie, e lo si ha in mano
##   fonti (scaffali degli asciugamani e dei libri, banco dei vassoi)   «Prendi…» e «Rimetti…»
##   sedili (gli arredi con l'etichetta «sedia»: uno per sgabello dei tavoli della mensa e della sala comune)
##   letti (il letto di sotto di ogni cella), lavandini, gabinetti, docce, televisori
##   l'oggetto in mano («scena:se:<P>»: bevi, mangia, leggi…; seduti o sdraiati anche «Alzati»)
## Un interagibile per tipo di arredo (posizione: Callable(da) → il più vicino).
##
## OGNI COSA AL SUO POSTO (REGOLE.md, «Ogni cosa al suo posto»). La regola della mano vale per OGNI tipo che ha un
##   posto (Gioco.oggetti.ha_posto): gli oggetti di scena, con il «dove» del blocco «scena», e gli oggetti della via
##   con «dove» (e «frase») nel tipo: il piede di porco («officina»), il lassativo («infermeria»), le lenzuola sporche,
##   il fermaporta («cortile»), le chiavi del tecnico («nessuna»). Un tipo nuovo con «scena»: {lecito, dove: "officina"}
##   (gli attrezzi dell'officina) è già dentro, senza codice. La frase: «frase» del tipo, se no frasi.fuori_posto_<dove>,
##   se no frasi.fuori_posto; il perché: «%s si tiene in mano solo <dove_si_tiene[dove]>».
## LE INFRAZIONI (infrazione(personaggio), le conta Gioco.sguardo con la gravità «rimprovero»: solo gli agenti)
##   in mano (infrazione_in_mano) un oggetto non lecito (l'estintore), o della roba privata di un altro, o fuori dal
##   suo posto (il vassoio fuori dalla mensa, la cesta fuori dalla lavanderia, il piede di porco fuori dall'officina);
##   un rifiuto appena buttato per terra (Regole.RIFIUTO_SECONDI, finché gli si resta entro Regole.RIFIUTO_METRI);
##   frugare nell'armadietto aperto di un altro (entro Regole.FRUGARE_METRI); stare sdraiati sul letto di un'altra
##   cella. Le tasche non si vedono (ma vedi Gioco.sguardo, «nascosto sotto gli occhi»).
## IL RIMPROVERO (rimprovera, lo chiama Gioco.sguardo quando l'indicatore è pieno): l'agente si ferma e si gira
##   (Sim.trattieni, se c'è; se no un ordine della regia), sopra di lui un fumetto con la frase (per gli altri: chi è
##   rimproverato la legge nel riquadro del HUD), il giocatore fermo
##   Regole.RIMPROVERO_SECONDI, poi lo schermo si oscura (Regole.DISSOLVENZA_SECONDI) e a metà il giocatore è nella sua
##   cella (dati/scena.json → cella) e gli oggetti di scena che ha spostato tornano al loro posto (rimetti_a_posto),
##   con l'oggetto della via per cui è stato ripreso (il piede di porco sul pannello: dove_torna dice dove, nel
##   messaggio). Alla fine Gioco.sguardo.fine_rimprovero (tregua). Gli oggetti fuori posto lasciati in giro (anche
##   quelli della via con un posto; il fermaporta sotto una porta no) tornano al loro posto quando un agente li vede
##   per Regole.ABBANDONATO_SECONDI.
##   Fuori dal posto di lavoro dopo la tolleranza (Gioco.lavoro, infrazione con «lavoro»: true) il rimprovero è lo
##   stesso, ma a metà della dissolvenza il giocatore è AL SUO POSTO DI LAVORO (Gioco.lavoro.punto_arrivo: dentro il
##   locale, lontano da arredi e persone) invece che in cella, e con le cose di tutti i giorni torna al suo posto anche
##   l'oggetto in mano che là sarebbe fuori posto (Gioco.lavoro.oggetto_fuori_posto_all_arrivo).
##
## INTERFACCIA
##   signal rimproverato(personaggio, agente: int, motivo)     solo server
##   infrazione(personaggio) -> Dictionary    { gravita: "rimprovero", motivo, racconto, frase, oggetto, in_mano? } o {}
##   infrazione_in_mano(personaggio, id, piano, q: Vector2) -> Dictionary   la sola regola della mano, in quel punto
##   motivo_fuori_posto(id) -> String         messaggio_rimprovero(infrazione) -> String
##   rimprovera(personaggio, agente, infrazione)               solo server
##   rimetti_a_posto(personaggio, oggetto = "")   solo server: gli oggetti di scena che ha spostato tornano al loro
##                                            posto, e `oggetto` (della via) se ce l'ha addosso o è lì accanto
##   vicino_a(personaggio, id) -> bool        non è addosso a nessuno ed è entro Regole.NASCOSTO_METRI
##   a_posto(id) -> bool                     è dove deve stare (la sua origine, o un contenitore che lo accetta)
##   fuori_posto(id) -> String               lasciato in giro, è un'infrazione? il perché, o ""
##   zona_ok(gruppo, piano, x, y) -> bool    posa(personaggio) -> Dictionary    tv_accesa(arredo) -> bool
##   punto_cella(personaggio) -> Dictionary  { pos: Vector3, rot }
##   imposta_tv(arredo, accesa)              (aggiunta) solo server: accende o spegne una tv (l'agente che la spegne,
##                                            Gioco.distrazioni); infrazione() chiede anche Gioco.lavagna e Gioco.distrazioni
## STATO: "scena/tv" { arredo: true } (le tv accese) · "scena/posa/<A-D>" { tipo: "seduto"|"sdraiato", posto, da, pos,
##   rot, cella } (seduto o sdraiato: lo fa Gioco.movimenti.blocca, qui si ricorda dove e da dove)
## EVENTI: &"scena_fumetto" { persona, testo, secondi, per (chi è rimproverato: lui non ha il fumetto) } ·&"scena_dissolvenza" { p, secondi }

signal rimproverato(personaggio: String, agente: int, motivo: String)

## Le tv accese fin dall'inizio della giornata (le altre partono spente): vedi tv_accesa().
const TV_ACCESE := ["sala_comune_tv"]

const FILE := "res://dati/scena.json"
const Visibilita := preload("res://src/edificio/visibilita.gd")
const K: float = preload("res://src/nucleo/mondo.gd").SCALA_ALTEZZE
const RIMPROVERO := "rimprovero"
## Dove si cerca il sedile e il materasso (come Popolazione: misure vere per la scala delle altezze K).
const SEDILE_DA := 0.9 * K
const SEDILE_A := 0.2 * K
const SEDILE_MASSIMO := 0.8 * K
const SEDILE_SENZA := 0.45 * K
const LETTO_DA := 1.2 * K
const LETTO_A := 0.05
const POSE := ["seduto", "mangia_seduto", "sdraiato"]
const PRIORITA_ARREDI := -3.0       # sedili, lavandini, letti…: perdono con quasi tutto il resto a tiro
const PRIORITA_FONTI := -2.5
const PRIORITA_MANO := -4.0         # l'oggetto in mano, in piedi: vince solo se non c'è niente a portata di mano
const ATTESA_CONTROLLI := 0.5
const TAVOLO_METRI := 1.1           # un sedile con un tavolo così vicino si usa girati verso il tavolo
const SCHERMO := Vector3(0.53, 0.31, 0.002)

var dati: Dictionary = {}
var _voci: Dictionary = {}          # tipo → [{ nodo, punto, chiave, … }]
var _ultima: Dictionary = {}        # tipo → l'ultima voce trovata (per illuminarla)
var _schermi: Dictionary = {}       # arredo → MeshInstance3D (lo schermo scuro delle tv spente)
var _materiale_schermo: Material
var _t := 0.0
var _attesa := 0.0
# (server)
var _gen := 0                       # generazione dei rimproveri: un giorno nuovo li annulla
var _mosso_da: Dictionary = {}      # oggetto → l'ultimo personaggio che l'ha spostato
var _rifiuti: Dictionary = {}       # oggetto → { chi, t, piano, q }: buttato per terra
var _visti: Dictionary = {}         # oggetto → secondi in cui un agente l'ha visto fuori posto
var _aperti: Dictionary = {}        # armadietto privato aperto → true
var _uso: Dictionary = {}           # personaggio → generazione di un uso da seduto (mangiare)


func _ready() -> void:
	Gioco.iscrivi("scena", self)
	var f := FileAccess.open(FILE, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	dati = d if d is Dictionary else {}
	if dati.is_empty():
		push_error("Scena: non riesco a leggere %s" % FILE)
	Rete.stato_cambiato.connect(_su_stato)
	Rete.evento.connect(_su_evento)
	Gioco.giorno_iniziato.connect(_su_giorno)
	_collega.call_deferred()


func _collega() -> void:
	if Gioco.oggetti:
		Gioco.oggetti.contenitore_aperto.connect(_su_contenitore)
		if Gioco.sono_server():
			Gioco.oggetti.preso.connect(func(o: String, p: String) -> void: _segna_mosso(o, p))
			Gioco.oggetti.posato.connect(_su_posato)
			Gioco.oggetti.entrato.connect(func(o: String, _c: String, p: String) -> void: _segna_mosso(o, p))
			Gioco.oggetti.uscito.connect(func(o: String, _c: String, p: String) -> void: _segna_mosso(o, p))
			Gioco.oggetti.dato.connect(func(o: String, _da: String, a: String) -> void: _segna_mosso(o, a))
	Gioco.perquisito.connect(_su_perquisito)
	if Gioco.interazioni and Gioco.arredi():
		_prepara_voci()
		_registra()
		for p in Gioco.PERSONAGGI:
			_aggiorna_se(p)
	_aggiorna_tv()


# =====================================================================================================================
# Lettura (tutti)
# =====================================================================================================================

func posa(personaggio: String) -> Dictionary:
	var v: Variant = Rete.leggi_stato("scena/posa/" + personaggio, null)
	return v if v is Dictionary else {}


## Lo stato «scena/tv» elenca le tv a cui un giocatore ha cambiato lo stato da inizio giornata: accese quelle delle
## celle (che partono spente), spenta quella della sala comune (TV_ACCESE: parte accesa, i detenuti la guardano).
func tv_accesa(arredo: String) -> bool:
	var v: Variant = Rete.leggi_stato("scena/tv", {})
	return (v is Dictionary and (v as Dictionary).has(arredo)) != (arredo in TV_ACCESE)


## (aggiunta, per Gioco.distrazioni: l'agente che spegne la tv) Solo server: accende o spegne un televisore.
func imposta_tv(arredo: String, accesa: bool) -> void:
	if not Gioco.sono_server() or tv_accesa(arredo) == accesa:
		return
	var d: Dictionary = (Rete.leggi_stato("scena/tv", {}) as Dictionary).duplicate()
	if d.has(arredo):
		d.erase(arredo)
	else:
		d[arredo] = true
	Rete.imposta_stato("scena/tv", d if not d.is_empty() else null)


## Il gruppo di stanze `gruppo` (dati/scena.json → zone) contiene il punto?
func zona_ok(gruppo: String, piano: String, x: float, y: float) -> bool:
	match gruppo:
		"", "ovunque":
			return true
		"nessuna":
			return false
	var lista: Array = (dati.get("zone", {}).get(gruppo, {}) as Dictionary).get(piano, [])
	if lista.is_empty():
		return false
	if "*" in lista:
		return true
	var s: Dictionary = Gioco.zone.stanza_di(piano, x, y) if Gioco.zone else Mondo.stanza(piano, x, y)
	var id := String(s.get("id", ""))
	if id == "":
		return false
	return id in lista or ("celle" in lista and _e_cella(id))


static func _e_cella(id: String) -> bool:
	return id.length() >= 2 and id.begins_with("C") and id.substr(1).is_valid_int()


## Dove torna chi è rimproverato: { pos: Vector3, rot: float } (il suo posto nella cella dei quattro).
func punto_cella(personaggio: String) -> Dictionary:
	var c: Dictionary = dati.get("cella", {})
	var posti: Dictionary = c.get("posti", {})
	var q: Array = posti.get(personaggio, [25.4, 2.4])
	var piano := String(c.get("piano", "pt"))
	return {"pos": Mondo.a_mondo(piano, float(q[0]), float(q[1]), 0.05), "rot": Mondo.rot_y(float(c.get("dir", 90.0)))}


## L'oggetto è dove deve stare: nella sua origine, o dentro un contenitore che lo accetta e non è la roba privata di
## un altro (gli oggetti senza origine, presi ai distributori, stanno bene in un armadietto qualsiasi).
func a_posto(id: String) -> bool:
	var og: Node = Gioco.oggetti
	if og == null or not og.esiste(id):
		return true
	var p: Dictionary = og.posto(id)
	var o: Dictionary = og.origine(id)
	match String(p.get("a", "")):
		"nessuno":
			return true
		"dentro":
			var c := String(p.get("in", ""))
			if o.get("a") == "dentro" and String(o.get("in", "")) == c:
				return true
			if not og.privato(c):
				return true
			return o.is_empty()
		"terra":
			if o.get("a") == "terra":
				return _vettore(o.get("pos")).distance_to(_vettore(p.get("pos"))) < 0.3
		"porta":
			return o.get("a") == "porta" and String(o.get("porta", "")) == String(p.get("porta", ""))
	return false


## Lasciato dov'è (a terra, posato), l'oggetto è fuori posto? Il perché ("" = no): un rifiuto per terra, una cosa che
## non si tocca, fuori dalla sua zona, la roba di un armadietto lasciata fuori. Vale per gli oggetti di scena e per gli
## oggetti della via che hanno un posto (il piede di porco posato fuori dall'officina); non per quelli nascosti in un
## contenitore, né per il fermaporta sotto una porta (lì fa il suo lavoro).
func fuori_posto(id: String) -> String:
	var og: Node = Gioco.oggetti
	if og == null or not og.esiste(id) or not og.ha_posto(id):
		return ""
	var sc: Dictionary = og.scena(id)
	var p: Dictionary = og.posto(id)
	if not String(p.get("a", "")) in ["terra", "arredo", "porta"] or a_posto(id):
		return ""
	if p.get("a") == "porta" and og.ha_etichetta(id, "fermaporta"):
		return ""
	if sc.get("rifiuto", false):
		return "rifiuto"
	if not og.lecito(id):
		return "vietato"
	var n: Node3D = og.nodo(id)
	if n and not zona_ok(og.zona(id), Mondo.piano_di(n.global_position.y), Mondo.a_pianta(n.global_position).x, Mondo.a_pianta(n.global_position).y):
		return "fuori_posto"
	var o: Dictionary = og.origine(id)
	if o.get("a") == "dentro" and og.privato(String(o.get("in", ""))):
		return "altrui"
	return ""


static func _vettore(v: Variant) -> Vector3:
	if v is Vector3:
		return v
	if v is Array and (v as Array).size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return Vector3.INF


# =====================================================================================================================
# Le infrazioni (server, le chiede Gioco.sguardo dieci volte al secondo)
# =====================================================================================================================

func infrazione(personaggio: String) -> Dictionary:
	var g := Gioco.giocatore(personaggio)
	var og: Node = Gioco.oggetti
	if g == null or og == null:
		return {}
	var piano := g.piano()
	var q := g.pianta()
	var id: String = og.in_mano(personaggio)
	var inf := infrazione_in_mano(personaggio, id, piano, q)
	if not inf.is_empty():
		return inf
	for r in _rifiuti:
		var v: Dictionary = _rifiuti[r]
		if v["chi"] == personaggio and _t - float(v["t"]) <= Regole.RIFIUTO_SECONDI and v["piano"] == piano \
				and q.distance_to(v["q"]) <= Regole.RIFIUTO_METRI and og.esiste(r) and og.posto(r).get("a") == "terra":
			return _inf(personaggio, "rifiuto", "Hai buttato %s per terra" % og.con_articolo(r), r)
	for c in _aperti:
		if og.aperto_da(c) != personaggio or og.proprio(personaggio, c):
			continue
		var n: Node3D = og.nodo_contenitore(c)
		if n and n.global_position.distance_to(g.global_position) <= Regole.FRUGARE_METRI:
			return _inf(personaggio, "frugare", "Stai frugando nell'armadietto di un altro", "")
	var ps := posa(personaggio)
	if ps.get("tipo") == "sdraiato" and String(ps.get("cella", "")) != "" and ps["cella"] != String(dati.get("cella", {}).get("id", "")):
		return _inf(personaggio, "letto", "Sei sul letto di un'altra cella", "")
	# (aggiunta) gli oggetti che servono a giocare: sbirciare la lavagna dei turni, restare davanti alla radio accesa
	for s: Node in [Gioco.lavagna, Gioco.distrazioni]:
		if s and s.has_method("infrazione"):
			var r: Dictionary = s.infrazione(personaggio)
			if not r.is_empty():
				return r
	return {}


## L'infrazione dell'oggetto `id` tenuto in mano dal personaggio in quel punto ({} se va bene): la roba di un altro,
## un oggetto che non si tocca (l'estintore), o un oggetto fuori dal suo posto. Vale per ogni tipo che ha un posto
## (Gioco.oggetti.ha_posto: gli oggetti di scena, con il «dove» del blocco «scena», e gli oggetti della via con il
## «dove» del tipo: il piede di porco fuori dall'officina, le chiavi del tecnico, il lassativo…). Il dizionario ha in
## più `in_mano: true` (Gioco.sguardo se lo ricorda: vedi «nascosto sotto gli occhi»).
func infrazione_in_mano(personaggio: String, id: String, piano: String, q: Vector2) -> Dictionary:
	var og: Node = Gioco.oggetti
	if id == "" or og == null or not og.ha_posto(id):
		return {}
	var cosa: String = og.con_articolo(id)
	var inf := {}
	if not og.scena(id).is_empty() and og.altrui(personaggio, id):
		inf = _inf(personaggio, "altrui", "Hai in mano %s di un altro detenuto" % cosa, id)
	elif not og.lecito(id):
		inf = _inf(personaggio, og.frase_posto(id) if og.frase_posto(id) != "" else "vietato", "Hai in mano %s: non si tocca" % cosa, id)
	else:
		var zona: String = og.zona(id)
		if zona_ok(zona, piano, q.x, q.y):
			return {}
		var frase: String = og.frase_posto(id)
		if frase == "":
			frase = "fuori_posto_" + zona if (dati.get("frasi", {}) as Dictionary).has("fuori_posto_" + zona) else "fuori_posto"
		inf = _inf(personaggio, frase, motivo_fuori_posto(id), id)
	inf["in_mano"] = true
	return inf


## Il perché, per l'indicatore: «Il vassoio si tiene in mano solo in mensa», «Il piede di porco non esce dall'officina».
func motivo_fuori_posto(id: String) -> String:
	var og: Node = Gioco.oggetti
	var cosa: String = og.con_articolo(id)
	cosa = cosa.left(1).to_upper() + cosa.substr(1)
	var dove := String((dati.get("dove_si_tiene", {}) as Dictionary).get(og.zona(id), ""))
	if og.zona(id) == "nessuna":
		return "%s non è roba tua" % cosa
	return "%s si tiene in mano solo %s" % [cosa, dove] if dove != "" else "%s non deve stare qui" % cosa


func _inf(p: String, frase: String, motivo: String, id: String) -> Dictionary:
	var testo := String(dati.get("frasi", {}).get(frase, dati.get("frasi", {}).get("vietato", "Ehi! In cella, subito!")))
	if "%s" in testo:
		testo = testo % (Gioco.oggetti.con_articolo(id) if id != "" and Gioco.oggetti else "quella roba")
	return {"gravita": RIMPROVERO, "motivo": motivo, "racconto": "%s: %s" % [p, motivo.to_lower()], "frase": testo, "oggetto": id}


# =====================================================================================================================
# Il rimprovero (server)
# =====================================================================================================================

func rimprovera(personaggio: String, agente: int, inf: Dictionary) -> void:
	if not Gioco.sono_server():
		return
	var g := Gioco.giocatore(personaggio)
	var pe: Dictionary = Sim.persona_id(agente)
	if g == null:
		_finisci(personaggio, agente, "", false, _gen)
		return
	var gen := _gen
	var secondi := Regole.RIMPROVERO_SECONDI + Regole.DISSOLVENZA_SECONDI
	var nome := String(pe.get("nome", "L'agente"))
	var codice := String(pe.get("codice", ""))
	var q := g.pianta()
	# l'agente si ferma e si gira verso di lui
	var trattenuto := false
	if Sim.has_method("trattieni") and codice != "":
		trattenuto = bool(Sim.call("trattieni", codice, q, secondi + 0.5))
	if not trattenuto and not pe.is_empty():
		Sim.ordina(agente, [{"guarda": [q.x, q.y], "desc": "rimprovera un detenuto"},
			{"posa": "parla", "secondi": secondi + 0.5}], 7, "rimprovero")
	# il giocatore si ferma, girato verso l'agente
	var mv: Node = Gioco.movimenti
	if mv:
		if mv.movimento(personaggio).get("tipo") == "spinge":
			mv.lascia_arredo(personaggio)
		var rot := NAN
		if not pe.is_empty():
			var a := Mondo.a_mondo(String(pe["piano"]), float(pe["x"]), float(pe["y"]), 0.0) - g.global_position
			if Vector2(a.x, a.z).length() > 0.05:
				rot = atan2(-a.x, -a.z)
		mv.blocca(personaggio, "fermo", null, rot)
	Rete.imposta_stato("scena/posa/" + personaggio, null)
	var frase := String(inf.get("frase", "In cella, subito!"))
	# fuori dal posto di lavoro dopo la tolleranza (Gioco.lavoro): lo stesso rimprovero, ma si torna al lavoro
	var al_lavoro := bool(inf.get("lavoro", false)) and Gioco.lavoro != null
	Rete.annuncia(&"scena_fumetto", {"persona": agente, "testo": frase, "secondi": secondi, "per": personaggio})
	Gioco.messaggio(frase, personaggio, "frase", nome)
	Gioco.messaggio(messaggio_rimprovero(inf), personaggio, "avviso")
	for altro in Gioco.PERSONAGGI:
		if altro != personaggio and Rete.peer_di(altro) != 0:
			Gioco.messaggio("%s è stato rimproverato da %s ed è tornato %s." % [personaggio, nome, "al lavoro" if al_lavoro else "in cella"], altro, "info")
	rimproverato.emit(personaggio, agente, String(inf.get("motivo", "")))
	await get_tree().create_timer(Regole.RIMPROVERO_SECONDI, false).timeout
	if gen != _gen:
		return
	Rete.annuncia(&"scena_dissolvenza", {"p": personaggio, "secondi": Regole.DISSOLVENZA_SECONDI})
	await get_tree().create_timer(Regole.DISSOLVENZA_SECONDI * 0.5, false).timeout
	if gen != _gen:
		return
	var c := punto_cella(personaggio)
	var oggetto := String(inf.get("oggetto", ""))
	if al_lavoro:
		# al suo posto di lavoro (il primo punto d'arrivo libero, dentro il locale); l'oggetto in mano che là sarebbe
		# fuori posto torna al suo posto con le cose di tutti i giorni
		var arrivo: Dictionary = Gioco.lavoro.punto_arrivo(personaggio)
		if not arrivo.is_empty():
			c = arrivo
			oggetto = Gioco.lavoro.oggetto_fuori_posto_all_arrivo(personaggio, arrivo)
	rimetti_a_posto(personaggio, oggetto)
	if Gioco.movimenti:
		Gioco.movimenti.libera(personaggio, c["pos"], float(c["rot"]))
	else:
		g.teletrasporta(c["pos"], float(c["rot"]))
	await get_tree().create_timer(Regole.DISSOLVENZA_SECONDI * 0.5, false).timeout
	_finisci(personaggio, agente, codice, trattenuto, gen)


## Il messaggio a chi è rimproverato: il perché e la conseguenza («Rimprovero (il piede di porco si tiene in mano solo
## in officina): torni in cella, e il piede di porco torna in officina.»).
func messaggio_rimprovero(inf: Dictionary) -> String:
	var perche := String(inf.get("motivo", ""))
	perche = perche.left(1).to_lower() + perche.substr(1)
	if bool(inf.get("lavoro", false)):
		return "Rimprovero (%s): torni al tuo posto di lavoro, e le cose che hai spostato tornano al loro posto." % perche
	var id := String(inf.get("oggetto", ""))
	var og: Node = Gioco.oggetti
	if id != "" and og and og.esiste(id) and og.scena(id).is_empty():
		var torna := String((dati.get("dove_torna", {}) as Dictionary).get(og.tipo_di(id), "al suo posto"))
		var cosa: String = og.con_articolo(id)
		var verbo := "tornano" if cosa.begins_with("le ") or cosa.begins_with("i ") or cosa.begins_with("gli ") else "torna"
		return "Rimprovero (%s): torni in cella, e %s %s %s." % [perche, cosa, verbo, torna]
	return "Rimprovero (%s): torni in cella, e le cose che hai spostato tornano al loro posto." % perche


func _finisci(personaggio: String, agente: int, codice: String, trattenuto: bool, gen: int) -> void:
	if gen != _gen:
		return
	if trattenuto and Sim.has_method("rilascia"):
		Sim.call("rilascia", codice)
	elif agente >= 0:
		Sim.annulla_ordine(agente, "rimprovero")
	if Gioco.sguardo and Gioco.sguardo.has_method("fine_rimprovero"):
		Gioco.sguardo.fine_rimprovero(personaggio)


## Gli oggetti di scena che il personaggio ha addosso o che ha spostato (e che nessun altro ha in mano) tornano al loro
## posto; gli armadietti che ha aperto si chiudono. Degli oggetti della via torna al suo posto solo `oggetto`, quello
## per cui è stato rimproverato (il piede di porco sul pannello dell'officina, le chiavi nella borsa del tecnico), se lo
## ha ancora addosso o se l'ha posato lì accanto (entro Regole.NASCOSTO_METRI); gli altri restano dove sono: il
## rimprovero non è una perquisizione.
func rimetti_a_posto(personaggio: String, oggetto: String = "") -> void:
	var og: Node = Gioco.oggetti
	if not Gioco.sono_server() or og == null:
		return
	var d: Dictionary = og.di(personaggio)
	var quali := []
	for id in [d["mano"]] + d["tasche"]:
		if id != "" and not og.scena(id).is_empty():
			quali.append(id)
	if oggetto != "" and og.esiste(oggetto) and og.scena(oggetto).is_empty() and og.ha_posto(oggetto) \
			and (og.chi_ha(oggetto) == personaggio or vicino_a(personaggio, oggetto) and not a_posto(oggetto)):
		quali.append(oggetto)
	for id in _mosso_da.keys():
		if _mosso_da[id] != personaggio or id in quali or not og.esiste(id) or og.scena(id).is_empty():
			continue
		var chi: String = og.chi_ha(id)
		if chi != "" and chi != personaggio:
			continue
		if not a_posto(id):
			quali.append(id)
	for id in quali:
		og.rimetti(id)
		_mosso_da.erase(id)
		_rifiuti.erase(id)
	for c in _aperti.keys():
		if og.aperto_da(c) == personaggio:
			og.apri_contenitore(c, false)


## L'oggetto non è addosso a nessuno ed è entro Regole.NASCOSTO_METRI dal personaggio (posato, o dentro un contenitore
## lì accanto)?
func vicino_a(personaggio: String, id: String) -> bool:
	var og: Node = Gioco.oggetti
	var g := Gioco.giocatore(personaggio)
	if og == null or g == null or not og.esiste(id) or og.chi_ha(id) != "":
		return false
	var p: Dictionary = og.posto(id)
	var dove := Vector3.INF
	match String(p.get("a", "")):
		"terra", "arredo", "porta":
			var n: Node3D = og.nodo(id)
			if n:
				dove = n.global_position
		"dentro":
			dove = og.punto_contenitore(String(p.get("in", "")))
	return dove != Vector3.INF and absf(dove.y - g.global_position.y) < 2.0 \
		and Vector2(dove.x - g.global_position.x, dove.z - g.global_position.z).length() <= Regole.NASCOSTO_METRI


func _segna_mosso(id: String, personaggio: String) -> void:
	if personaggio != "" and Gioco.oggetti and not Gioco.oggetti.scena(id).is_empty():
		_mosso_da[id] = personaggio


func _su_posato(id: String, personaggio: String) -> void:
	_segna_mosso(id, personaggio)
	var og: Node = Gioco.oggetti
	if og.scena(id).get("rifiuto", false) and og.posto(id).get("a") == "terra":
		var p: Vector3 = og.posto(id)["pos"]
		_rifiuti[id] = {"chi": personaggio, "t": _t, "piano": Mondo.piano_di(p.y), "q": Mondo.a_pianta(p)}


## La perquisizione restituisce gli oggetti di scena che non si possono tenere (l'estintore, la roba di un altro).
func _su_perquisito(personaggio: String, _agente: int, _sequestrati: Array) -> void:
	var og: Node = Gioco.oggetti
	if not Gioco.sono_server() or og == null:
		return
	var d: Dictionary = og.di(personaggio)
	for id in [d["mano"]] + d["tasche"]:
		if id != "" and not og.scena(id).is_empty() and (not og.scena(id).get("lecito", true) or og.altrui(personaggio, id)):
			og.rimetti(id)


func _su_contenitore(c: String, si: bool) -> void:
	if Gioco.oggetti and Gioco.oggetti.privato(c) and si:
		_aperti[c] = true
	else:
		_aperti.erase(c)


# =====================================================================================================================
# Ogni mezzo secondo (server): pose finite, oggetti lasciati in giro
# =====================================================================================================================

func _process(dt: float) -> void:
	_t += dt
	if not Gioco.sono_server():
		return
	_attesa -= dt
	if _attesa > 0.0:
		return
	_attesa = ATTESA_CONTROLLI
	for p in Gioco.PERSONAGGI:
		var ps := posa(p)
		if ps.is_empty() or Gioco.movimenti == null:
			continue
		var m: Dictionary = Gioco.movimenti.movimento(p)
		if m.get("tipo") != "fermo" or not String(m.get("anim", "")) in POSE:
			Rete.imposta_stato("scena/posa/" + p, null)       # l'ha alzato qualcun altro (un giorno nuovo, la via…)
	for r in _rifiuti.keys():
		if _t - float(_rifiuti[r]["t"]) > Regole.RIFIUTO_SECONDI * 3.0 or Gioco.oggetti == null or not Gioco.oggetti.esiste(r):
			_rifiuti.erase(r)
	if Gioco.giornata and not Gioco.giornata.in_corso():
		return
	_controlla_abbandonati()


## Un oggetto fuori posto (di scena, o della via con un posto: il piede di porco lasciato in corridoio), visto da un
## agente per Regole.ABBANDONATO_SECONDI, torna al suo posto.
func _controlla_abbandonati() -> void:
	var og: Node = Gioco.oggetti
	var sg: Node = Gioco.sguardo
	if og == null or sg == null:
		return
	var agenti: Array = sg.osservatori().filter(func(o: Dictionary) -> bool: return o["tipo"] == "agente")
	var ancora := {}
	for id in og.ids():
		if not og.ha_posto(id) or not String(og.posto(id).get("a", "")) in ["terra", "arredo", "porta"]:
			continue
		if _rifiuti.has(id) and _t - float(_rifiuti[id]["t"]) <= Regole.RIFIUTO_SECONDI:
			continue          # appena buttato: conta per chi l'ha buttato (infrazione), non come abbandonato
		if fuori_posto(id) == "":
			continue
		var n: Node3D = og.nodo(id)
		if n == null:
			continue
		var piano := Mondo.piano_di(n.global_position.y)
		var q := Mondo.a_pianta(n.global_position)
		var chi_vede := {}
		for o in agenti:
			if sg.vede(o, piano, q.x, q.y):
				chi_vede = o
				break
		if chi_vede.is_empty():
			continue
		ancora[id] = true
		_visti[id] = float(_visti.get(id, 0.0)) + ATTESA_CONTROLLI
		if _visti[id] >= Regole.ABBANDONATO_SECONDI:
			Rete.annuncia(&"scena_fumetto", {"persona": int(chi_vede["id"]), "testo": "E questo cosa ci fa qui? Al suo posto.", "secondi": 2.0})
			og.rimetti(id)
			_mosso_da.erase(id)
			_rifiuti.erase(id)
			ancora.erase(id)
	for id in _visti.keys():
		if not ancora.has(id):
			_visti.erase(id)


# =====================================================================================================================
# Gli interagibili
# =====================================================================================================================

## Le voci di ogni tipo di arredo che si usa: dove sta (punto), che cosa si illumina (nodo), e il resto.
func _prepara_voci() -> void:
	var ar := Gioco.arredi()
	var per_nodo := {}
	for a in get_tree().get_nodes_in_group("arredi"):
		var n := String(a.get_meta("nodo", ""))
		if not per_nodo.has(n):
			per_nodo[n] = []
		per_nodo[n].append(a)
	# i sedili
	var tavoli: Array[Node3D] = []
	tavoli.append_array(ar.con_etichetta("tavolo"))
	tavoli.append_array(ar.con_etichetta("scrivania"))
	var sedili := []
	for a: Node3D in ar.con_etichetta("sedia"):
		var piccoli := []
		var piani := []
		var corpo: Node = a.get_node_or_null("Collisione")
		if corpo and corpo.get_child_count() > 1:
			for cs in corpo.get_children():
				if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D:
					var s: Vector3 = ((cs as CollisionShape3D).shape as BoxShape3D).size
					if s.x < 0.5 and s.z < 0.5:
						piccoli.append(cs)
					else:
						piani.append(cs)
		if piccoli.is_empty():
			var rot: float = a.global_rotation.y
			var t := _tavolo_vicino(a.global_position, tavoli, a)
			if t:
				rot = _verso(a.global_position, t.global_position)
			sedili.append(_sedile(a, a.global_position, rot, String(a.name)))
		else:
			for i in piccoli.size():
				var p: Vector3 = (piccoli[i] as Node3D).global_position
				sedili.append(_sedile(a, Vector3(p.x, a.global_position.y, p.z), _verso_piano(p, piani, a.global_position), "%s:%d" % [a.name, i]))
	_voci["sedili"] = sedili
	# il letto di sotto di ogni cella
	var letti := []
	for c in Mondo.routine.get("celle", []):
		var l: Array = c.get("letti", [])
		if l.is_empty():
			continue
		var piano := String(c.get("piano", "pt"))
		var dir := float(l[0][2]) if l[0].size() > 2 else 0.0
		var avanti := Vector2.from_angle(deg_to_rad(dir))
		var sotto := Vector2(float(l[0][0]), float(l[0][1]))
		if l.size() > 1 and Vector2(float(l[1][0]), float(l[1][1])).dot(avanti) < sotto.dot(avanti):
			sotto = Vector2(float(l[1][0]), float(l[1][1]))
		var nodo: Node3D = null
		for a in ar.con_etichetta(String(c.get("id", ""))):
			if "letto" in a.get_meta("etichette", PackedStringArray()):
				nodo = a
		letti.append({"nodo": nodo, "punto": Mondo.a_mondo(piano, sotto.x, sotto.y, 0.5 * K), "piano": piano, "x": sotto.x,
			"y": sotto.y, "rot": Mondo.rot_y(dir), "cella": String(c.get("id", "")), "chiave": "letto:" + String(c.get("id", ""))})
	_voci["letti"] = letti
	# lavandini, gabinetti, docce, televisori
	for tipo in dati.get("arredi", {}):
		var t: Variant = dati["arredi"][tipo]
		if not t is Dictionary:
			continue
		var voci := []
		for nodo in t.get("nodi", []):
			for a: Node3D in per_nodo.get(String(nodo), []):
				voci.append({"nodo": a, "punto": _davanti(a, float(t.get("alza", 0.0)), float(t.get("davanti", 0.3))), "chiave": String(a.name)})
		_voci[tipo] = voci
	# i distributori
	var distr := []
	for a in ar.con_etichetta("distributore"):
		if (dati.get("distributori", {}) as Dictionary).has(String(a.get_meta("nodo", ""))):
			distr.append({"nodo": a, "punto": _davanti(a, 1.0, 0.35), "chiave": String(a.name)})
	_voci["distributori"] = distr
	# le fonti
	for f in dati.get("fonti", []):
		var voci := []
		for id in f.get("arredi", []):
			var a: Node3D = ar.trova(String(id))
			if a:
				voci.append({"nodo": a, "punto": _davanti(a, float(f.get("alza", 1.0)), float(f.get("davanti", 0.3))), "chiave": String(id)})
		_voci["fonte:" + String(f["id"])] = voci


func _sedile(a: Node3D, pos: Vector3, rot: float, chiave: String) -> Dictionary:
	return {"nodo": a, "punto": pos + Vector3.UP * 0.42 * K, "pos": pos, "rot": rot, "chiave": "sedile:" + chiave,
		"piano": String(a.get_meta("piano", "pt"))}


func _tavolo_vicino(p: Vector3, tavoli: Array[Node3D], escludi: Node3D) -> Node3D:
	var migliore: Node3D = null
	var d_min := TAVOLO_METRI
	for t in tavoli:
		if t == escludi or absf(t.global_position.y - p.y) > 0.5:
			continue
		var d := Vector2(t.global_position.x - p.x, t.global_position.z - p.z).length()
		if d < d_min:
			d_min = d
			migliore = t
	return migliore


## La rotation.y di un nodo (davanti −Z) in `da` girato verso `a`.
static func _verso(da: Vector3, a: Vector3) -> float:
	var v := a - da
	return atan2(-v.x, -v.z)


## La rotation.y di chi siede sullo sgabello in `p` di un tavolo con gli sgabelli attaccati: dritto verso il bordo più
## vicino del piano (`piani`: le scatole di collisione del tavolo), non verso il suo centro (dagli sgabelli in fondo a
## un tavolo lungo si guarderebbe di sbieco, e il vassoio finirebbe sull'angolo). Senza piani, verso `centro`.
static func _verso_piano(p: Vector3, piani: Array, centro: Vector3) -> float:
	var meglio := centro
	var d_min := INF
	for cs: CollisionShape3D in piani:
		var mezzo: Vector3 = (cs.shape as BoxShape3D).size / 2.0
		var loc := cs.global_transform.affine_inverse() * p
		var vicino := cs.global_transform * Vector3(clampf(loc.x, -mezzo.x, mezzo.x), loc.y, clampf(loc.z, -mezzo.z, mezzo.z))
		var d := Vector2(vicino.x - p.x, vicino.z - p.z).length()
		if d > 0.01 and d < d_min:
			d_min = d
			meglio = vicino
	return _verso(p, meglio)


## Il punto davanti a un arredo (il suo davanti è −Z), a `alza` metri veri (× K) da terra.
static func _davanti(a: Node3D, alza: float, davanti: float) -> Vector3:
	var f := -a.global_basis.z.slide(Vector3.UP).normalized()
	return a.global_position + Vector3.UP * alza * K + f * davanti


## La voce di quel tipo «a tiro» da `da` (le mani di chi cerca): la più vicina, contando come Gioco.interazioni anche
## quanto sta di lato rispetto a dove guarda il giocatore che ha le mani lì (lo sgabello alle spalle non vale quello
## davanti); {} se non ce n'è.
func _vicina(tipo: String, da: Vector3) -> Dictionary:
	var av := Vector2.ZERO
	for g in Gioco.giocatori():
		if (g.global_position + Vector3.UP * g.altezza_mani()).distance_to(da) < 0.05:
			var f := g.punto_davanti(0.8) - da
			av = Vector2(f.x, f.z).normalized()
			break
	var migliore := {}
	var p_min := INF
	for v in _voci.get(tipo, []):
		var p: Vector3 = v["punto"]
		if absf(p.y - da.y) > 2.0:
			continue
		var d := p.distance_to(da)
		if d > 4.0:
			continue
		var punteggio := d
		if av != Vector2.ZERO:
			var h := Vector2(p.x - da.x, p.z - da.z)
			var coseno := 1.0 if h.length() < 0.35 else h.normalized().dot(av)
			punteggio += (1.0 - coseno) * 1.2 + (10.0 if coseno < 0.15 else 0.0)
		if punteggio < p_min:
			p_min = punteggio
			migliore = v
	_ultima[tipo] = migliore
	return migliore


func _mani(p: String) -> Vector3:
	var g := Gioco.giocatore(p)
	return g.global_position + Vector3.UP * g.altezza_mani() if g else Vector3.INF


func _aggiungi_tipo(tipo: String, def: Dictionary) -> void:
	if (_voci.get(tipo, []) as Array).is_empty():
		return
	var d := def.duplicate()
	d["posizione"] = func(da: Vector3) -> Vector3: return _vicina(tipo, da).get("punto", Vector3.INF)
	# tutti i posti, per il cursore e gli aloni (Gioco.interazioni.voci): il nodo che si illumina e il punto
	d["tutti"] = func() -> Array:
		var out := []
		for v: Dictionary in _voci.get(tipo, []):
			out.append([v.get("nodo"), v["punto"]])
		return out
	if not d.has("evidenzia"):
		d["evidenzia"] = func() -> Node3D:
			var n: Variant = _ultima.get(tipo, {}).get("nodo")
			return n if n is Node3D and is_instance_valid(n) else null
	if not d.has("priorita"):
		d["priorita"] = PRIORITA_ARREDI
	Gioco.interazioni.aggiungi("scena:" + tipo, d)


func _registra() -> void:
	_aggiungi_tipo("sedili", {"nome": "Sedile", "raggio": 1.4, "azioni": [{
		"testo": func(chi: String) -> String: return "" if not posa(chi).is_empty() else "Siediti",
		"se": func(chi: String) -> bool: return _libero(chi),
		"no": "Non adesso.",
		"fai": func(chi: String) -> void: _siedi(chi, _vicina("sedili", _mani(chi))),
		"anim": ""}]})
	_aggiungi_tipo("letti", {"nome": "Letto", "raggio": 1.6, "azioni": [{
		"testo": func(chi: String) -> String: return "" if not posa(chi).is_empty() else "Stenditi sul letto",
		"se": func(chi: String) -> bool: return _libero(chi) and Gioco.inventario(chi).get("mano", "") == "",
		"no": func(chi: String) -> String: return "Hai le mani occupate." if Gioco.inventario(chi).get("mano", "") != "" else "Non adesso.",
		"fai": func(chi: String) -> void: _stendi(chi, _vicina("letti", _mani(chi))),
		"anim": ""}]})
	for tipo in dati.get("arredi", {}):
		var t: Variant = dati["arredi"][tipo]
		if not t is Dictionary or tipo == "tv":
			continue
		var azioni := []
		for a in t.get("azioni", []):
			var testo := String(a.get("testo", ""))
			var messaggio := String(a.get("messaggio", ""))
			azioni.append({"testo": testo, "durata": float(a.get("durata", 0.0)), "anim": String(a.get("anim", "lavora_in_piedi")),
				"se": func(chi: String) -> bool: return _libero(chi),
				"no": "Non adesso.",
				"fai": func(chi: String) -> void:
					if messaggio != "":
						Gioco.messaggio(messaggio, chi, "info")})
		_aggiungi_tipo(String(tipo), {"nome": String(t.get("nome", tipo)), "raggio": float(t.get("raggio", 1.5)), "azioni": azioni})
	var tv: Dictionary = dati.get("arredi", {}).get("tv", {})
	_aggiungi_tipo("tv", {"nome": String(tv.get("nome", "Televisore")), "raggio": float(tv.get("raggio", 2.6)), "priorita": -1.0, "azioni": [{
		"testo": func(chi: String) -> String:
			var v := _vicina("tv", _mani(chi))
			return "Spegni la tv" if tv_accesa(String(v.get("chiave", ""))) else "Accendi la tv",
		"fai": func(chi: String) -> void: _tv(chi)}]})
	_aggiungi_tipo("distributori", {"nome": "Distributore automatico", "raggio": 1.5, "priorita": -1.0, "azioni": [{
		"testo": "Usa il distributore",
		"fai": func(chi: String) -> void: _distributore(chi)}]})
	for f in dati.get("fonti", []):
		var fonte: Dictionary = f
		var tipo := "fonte:" + String(fonte["id"])
		_aggiungi_tipo(tipo, {"nome": String(fonte.get("nome", "")), "raggio": 1.5, "priorita": PRIORITA_FONTI, "azioni": [{
			"testo": func() -> String:
				return "" if fonte.get("quando") == "pasto" and _tipo_fonte(fonte) == "" else String(fonte.get("prendi", "Prendi")),
			"se": func(chi: String) -> bool:
				return Gioco.oggetti != null and Gioco.oggetti._spazio_per(chi, _tipo_fonte(fonte)) == "",
			"no": func(chi: String) -> String: return Gioco.oggetti._spazio_per(chi, _tipo_fonte(fonte)) if Gioco.oggetti else "",
			"fai": func(chi: String) -> void: _prendi_da_fonte(chi, fonte),
			"anim": "raccogli"}, {
			"testo": func(chi: String) -> String:
				var m: String = Gioco.inventario(chi).get("mano", "")
				return String(fonte.get("rimetti", "Rimetti %s")) % Gioco.oggetti.con_articolo(m) if m != "" and m in fonte.get("accetta", []) else "",
			"fai": func(chi: String) -> void: _rimetti_in_fonte(chi, fonte),
			"anim": "interagisci"}]})


## In piedi e libero: niente movimenti guidati (scale, carrelli, stesi…).
func _libero(chi: String) -> bool:
	return Gioco.movimenti == null or Gioco.movimenti.movimento(chi).is_empty()


## L'interagibile «di sé» del personaggio: l'oggetto in mano (bevi, mangia, leggi…) e, seduti o sdraiati, «Alzati».
## Si rifà a ogni cambio di inventario o di posa, su tutti i computer allo stesso modo.
func _aggiorna_se(p: String) -> void:
	var ia: Node = Gioco.interazioni
	if ia == null:
		return
	var ps := posa(p)
	var fermo := not ps.is_empty()
	var tipo := String(Gioco.inventario(p).get("mano", ""))
	var u: Dictionary = Gioco.oggetti.scena(tipo).get("usa", {}) if Gioco.oggetti and tipo != "" else {}
	if not u.is_empty() and ((u.get("seduto", false) and not fermo) or (fermo and u.has("pulisci"))):
		u = {}
	var azioni := []
	if not u.is_empty():
		azioni.append({"testo": String(u.get("testo", "Usa")), "durata": 0.0 if fermo else float(u.get("durata", 0.0)),
			"anim": "" if fermo else String(u.get("anim", "interagisci")),
			"se": func(chi: String) -> bool: return String(Gioco.inventario(chi).get("mano", "")) == tipo,
			"fai": func(chi: String) -> void: _usa(chi)})
	if fermo:
		azioni.append({"testo": "Alzati", "anim": "", "fai": func(chi: String) -> void: _alzati(chi)})
	if azioni.is_empty():
		ia.togli("scena:se:" + p)
		return
	var nome: String = "Seduto" if ps.get("tipo") == "seduto" else ("Sul letto" if fermo else String(Gioco.oggetti.nome(tipo)))
	ia.aggiungi("scena:se:" + p, {"giocatore": p, "solo": [p], "vista": false, "raggio": 3.0, "evidenzia": false,
		"priorita": 5.0 if fermo else PRIORITA_MANO, "nome": nome, "azioni": azioni})


# =====================================================================================================================
# Le azioni (server)
# =====================================================================================================================

func _siedi(chi: String, v: Dictionary) -> void:
	var g := Gioco.giocatore(chi)
	if v.is_empty() or g == null or Gioco.movimenti == null:
		return
	if not _libero(chi) or not posa(chi).is_empty():
		Gioco.messaggio("Non adesso.", chi, "avviso")
		return
	if _occupato(String(v["chiave"]), v["pos"], chi):
		Gioco.messaggio("C'è già seduto qualcuno.", chi, "avviso")
		return
	var pos: Vector3 = v["pos"]
	var q0 := float(Mondo.QUOTA.get(String(v["piano"]), 0.0))
	var pianta := Mondo.a_pianta(pos)
	var q := NAN
	if Gioco.arredi():
		q = Gioco.arredi().quota_appoggio(String(v["piano"]), pianta.x, pianta.y, SEDILE_DA, SEDILE_A)
	if is_nan(q) or q > SEDILE_MASSIMO:
		q = SEDILE_SENZA
	var alzata := g.figura().alzata_per("seduto", q) if g.figura() else q - 0.45 * Mondo.SCALA_PERSONE
	var dove := Vector3(pos.x, q0 + alzata, pos.z)
	Rete.imposta_stato("scena/posa/" + chi, {"tipo": "seduto", "posto": v["chiave"], "da": g.global_position, "pos": dove,
		"rot": float(v["rot"]), "cella": ""})
	Gioco.movimenti.blocca(chi, "seduto", dove, float(v["rot"]))


func _stendi(chi: String, v: Dictionary) -> void:
	var g := Gioco.giocatore(chi)
	if v.is_empty() or g == null or Gioco.movimenti == null:
		return
	if not _libero(chi) or not posa(chi).is_empty():
		Gioco.messaggio("Non adesso.", chi, "avviso")
		return
	if _occupato(String(v["chiave"]), Mondo.a_mondo(String(v["piano"]), float(v["x"]), float(v["y"]), 0.0), chi):
		Gioco.messaggio("Il letto è occupato.", chi, "avviso")
		return
	var q := NAN
	if Gioco.arredi():
		q = Gioco.arredi().quota_appoggio(String(v["piano"]), float(v["x"]), float(v["y"]), LETTO_DA, LETTO_A)
	if is_nan(q):
		q = 0.45 * K
	var dove := Mondo.a_mondo(String(v["piano"]), float(v["x"]), float(v["y"]), q)
	Rete.imposta_stato("scena/posa/" + chi, {"tipo": "sdraiato", "posto": v["chiave"], "da": g.global_position, "pos": dove,
		"rot": float(v["rot"]), "cella": String(v["cella"])})
	Gioco.movimenti.blocca(chi, "sdraiato", dove, float(v["rot"]))
	if String(v["cella"]) != String(dati.get("cella", {}).get("id", "")):
		Gioco.messaggio("Non è il tuo letto: se ti vede un agente…", chi, "avviso")


## Il posto è già preso da un altro giocatore, o da una persona della simulazione seduta o sdraiata lì?
func _occupato(chiave: String, pos: Vector3, chi: String) -> bool:
	for p in Gioco.PERSONAGGI:
		if p != chi and String(posa(p).get("posto", "")) == chiave:
			return true
	var piano := Mondo.piano_di(pos.y + 0.3)
	var q := Mondo.a_pianta(pos)
	for pe in Sim.persone:
		if pe.get("visibile", false) and pe.get("piano") == piano and String(pe.get("posa", "")) in ["seduto", "mangia_seduto", "scrivi_seduto", "sdraiato", "dorme"] \
				and q.distance_to(Vector2(float(pe["x"]), float(pe["y"]))) < 0.4:
			return true
	return false


func _alzati(chi: String) -> void:
	var ps := posa(chi)
	Rete.imposta_stato("scena/posa/" + chi, null)
	_uso.erase(chi)
	if Gioco.movimenti == null:
		return
	if ps.is_empty():
		Gioco.movimenti.libera(chi)
		return
	Gioco.movimenti.libera(chi, ps.get("da"), float(ps.get("rot", NAN)))


func _usa(chi: String) -> void:
	var og: Node = Gioco.oggetti
	var id: String = og.in_mano(chi) if og else ""
	var u: Dictionary = og.scena(id).get("usa", {}) if id != "" else {}
	if u.is_empty():
		return
	var ps := posa(chi)
	if not ps.is_empty() and float(u.get("durata", 0.0)) > 0.0 and ps.get("tipo") == "seduto" and Gioco.movimenti:
		# seduti: mangia (l'animazione da seduto), poi l'effetto
		var n := int(_uso.get(chi, 0)) + 1
		_uso[chi] = n
		Gioco.movimenti.blocca(chi, "mangia_seduto", ps["pos"], float(ps["rot"]))
		await get_tree().create_timer(float(u["durata"]), false).timeout
		if int(_uso.get(chi, -1)) != n or posa(chi).is_empty() or og.in_mano(chi) != id:
			return
		Gioco.movimenti.blocca(chi, "seduto", ps["pos"], float(ps["rot"]))
	_effetto(chi, id, u)


func _effetto(chi: String, id: String, u: Dictionary) -> void:
	var og: Node = Gioco.oggetti
	if u.has("leggi"):
		var l: Array = u["leggi"]
		Gioco.interazioni.mostra_testo(chi, String(l[0]), String(l[1]), "scena:" + id)
	if u.get("libro", false):
		var libri: Array = dati.get("libri", [])
		if not libri.is_empty():
			var b: Array = libri[absi(hash(id)) % libri.size()]
			var testo := String(b[1]) if b.size() < 3 else "%s\n\n%s" % [b[1], b[2]]
			Gioco.interazioni.mostra_testo(chi, String(b[0]), testo, "scena:" + id)
	if u.has("diventa"):
		og.cambia_tipo(id, String(u["diventa"]))
	if u.has("pulisci"):
		var g := Gioco.giocatore(chi)
		# il cartello giallo del pavimento bagnato dove si è passato il mocio (src/arredi/tempo.gd)
		var tempo := get_tree().get_first_node_in_group("tempo_arredi")
		if tempo and g:
			tempo.call("bagnato_qui", g.global_position)
		var tolti := 0
		for x in og.ids():
			if og.scena(x).get("rifiuto", false) and og.posto(x).get("a") == "terra" \
					and _vettore(og.posto(x)["pos"]).distance_to(g.global_position) <= float(u["pulisci"]):
				og.togli(x)
				_rifiuti.erase(x)
				tolti += 1
		if tolti > 0:
			Gioco.messaggio("Hai raccolto %d rifiut%s da terra." % [tolti, "o" if tolti == 1 else "i"], chi, "info")
	if u.has("messaggio"):
		Gioco.messaggio(String(u["messaggio"]), chi, "info")


func _tv(chi: String) -> void:
	var v := _vicina("tv", _mani(chi))
	if v.is_empty():
		return
	var id := String(v["chiave"])
	var d: Dictionary = (Rete.leggi_stato("scena/tv", {}) as Dictionary).duplicate()
	if d.has(id):
		d.erase(id)
	else:
		d[id] = true
	Rete.imposta_stato("scena/tv", d if not d.is_empty() else null)


func _distributore(chi: String) -> void:
	var v := _vicina("distributori", _mani(chi))
	if v.is_empty():
		return
	var tipi: Array = dati.get("distributori", {}).get(String((v["nodo"] as Node).get_meta("nodo", "")), [])
	var nomi := []
	for t in tipi:
		nomi.append(Gioco.oggetti.nome(String(t)))
	Gioco.interazioni.scegli(chi, "Che cosa prendi?", nomi, func(i: int) -> void:
		if i < 0 or i >= tipi.size():
			return
		var motivo: String = Gioco.oggetti.crea_addosso(chi, String(tipi[i]))
		if motivo != "":
			Gioco.messaggio(motivo, chi, "avviso")
		else:
			Gioco.messaggio("Clac: %s cade nello sportello." % Gioco.oggetti.con_articolo(String(tipi[i])), chi, "info"))


## Il tipo che dà la fonte adesso ("" se adesso non dà niente: il banco dei vassoi fuori dai pasti).
func _tipo_fonte(f: Dictionary) -> String:
	var t: Variant = f.get("tipo", "")
	if t is Dictionary:
		var fa: Dictionary = Sim.fascia()
		if f.get("quando") == "pasto" and fa.get("tipo") != "pasto":
			return ""
		return String((t as Dictionary).get(String(fa.get("pasto", "")), ""))
	return String(t)


func _prendi_da_fonte(chi: String, f: Dictionary) -> void:
	var tipo := _tipo_fonte(f)
	if tipo == "":
		Gioco.messaggio(String(f.get("chiuso", "Adesso no.")), chi, "avviso")
		return
	var motivo: String = Gioco.oggetti.crea_addosso(chi, tipo)
	if motivo != "":
		Gioco.messaggio(motivo, chi, "avviso")


func _rimetti_in_fonte(chi: String, f: Dictionary) -> void:
	var og: Node = Gioco.oggetti
	var id: String = og.in_mano(chi)
	if id == "" or not og.tipo_di(id) in f.get("accetta", []):
		return
	og.togli(id)
	_mosso_da.erase(id)


# =====================================================================================================================
# Stato, eventi, giorno (tutti)
# =====================================================================================================================

func _su_stato(chiave: String, _valore: Variant) -> void:
	if chiave == "scena/tv":
		_aggiorna_tv()
	elif chiave.begins_with("inv/") and chiave.length() == 5:
		_aggiorna_se(chiave.substr(4))
	elif chiave.begins_with("scena/posa/"):
		_aggiorna_se(chiave.substr(11))


func _su_evento(nome: StringName, a: Dictionary) -> void:
	match nome:
		&"scena_fumetto":
			_fumetto(int(a.get("persona", -1)), String(a.get("testo", "")), float(a.get("secondi", 2.0)), String(a.get("per", "")))
		&"scena_dissolvenza":
			if String(a.get("p", "")) == Gioco.mio():
				_dissolvenza(float(a.get("secondi", 0.8)))


func _su_giorno(_g: int) -> void:
	for n in get_tree().get_nodes_in_group("scena_fumetti"):
		n.queue_free()
	if not Gioco.sono_server():
		return
	_gen += 1
	_mosso_da.clear()
	_rifiuti.clear()
	_visti.clear()
	_uso.clear()
	Rete.imposta_stato("scena/tv", null)
	for p in Gioco.PERSONAGGI:
		Rete.imposta_stato("scena/posa/" + p, null)


## Le tv: il modello ha sullo schermo il paesaggio (la tv accesa); a quelle spente si mette davanti uno schermo scuro
## (una lastra con un materiale non illuminato, uno solo per tutte).
func _aggiorna_tv() -> void:
	for v in _voci.get("tv", []):
		var id := String(v["chiave"])
		if _schermi.has(id) and not is_instance_valid(_schermi[id]):
			_schermi.erase(id)
		var accesa := tv_accesa(id)
		if accesa and _schermi.has(id):
			(_schermi[id] as Node).queue_free()
			_schermi.erase(id)
		elif not accesa and not _schermi.has(id):
			var s := _schermo_spento(v["nodo"] as Node3D)
			if s:
				_schermi[id] = s


func _schermo_spento(a: Node3D) -> MeshInstance3D:
	var m: Node3D = a.get_node_or_null(NodePath(String(a.get_meta("nodo", "")))) as Node3D if a else null
	if m == null:
		return null
	if _materiale_schermo == null:
		# un materiale di Stile, quasi nero: si taglia nella vista isometrica come il televisore su cui sta
		_materiale_schermo = Stile.materiale(Color(0.07, 0.08, 0.1))
	var s := MeshInstance3D.new()
	s.name = "SchermoSpento"
	var b := BoxMesh.new()
	b.size = SCHERMO
	s.mesh = b
	s.material_override = _materiale_schermo
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# lo schermo del modello è inclinato di 8° attorno a una cerniera 15 cm dietro; il paesaggio sta sulla faccia davanti
	# (+Z del glb) fino a 0,242 m: la lastra scura appena davanti
	s.transform = Transform3D(Basis(), Vector3(0, 0, 0.15)) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8.0)), Vector3.ZERO) \
		* Transform3D(Basis(), Vector3(0, 0, -0.15)) * Transform3D(Basis(), Vector3(0, 0.0035, 0.2445))
	m.add_child(s)
	var piano := String(a.get_meta("piano", "pt"))
	if Visibilita.CONTENUTO.has(piano):
		Visibilita.etichetta(s, Visibilita.CONTENUTO[piano])
	return s


## Il fumetto sopra la testa di una persona della simulazione, per `secondi`: un nodo «Fumetto» attaccato al corpo, nel
## gruppo «scena_fumetti», con la frase nella meta «testo»; lo disegnano le schermate (src/ui/schermate/fumetti.gd).
## Sul computer di `per` (chi è rimproverato) niente fumetto: la frase ce l'ha nel riquadro del HUD.
func _fumetto(persona: int, testo: String, secondi: float, per: String = "") -> void:
	var pop: Node = Gioco.partita().get_node_or_null("Popolazione") if Gioco.partita() else null
	var corpo: Node3D = pop.call("corpo", persona) as Node3D if pop and pop.has_method("corpo") else null
	if corpo == null or testo == "" or (per != "" and per == Gioco.mio()):
		return
	var vecchio := corpo.get_node_or_null("Fumetto")
	if vecchio:
		vecchio.name = "FumettoVecchio"
		vecchio.remove_from_group("scena_fumetti")
		vecchio.queue_free()
	var l := Node3D.new()
	l.name = "Fumetto"
	l.add_to_group("scena_fumetti")
	l.set_meta("testo", testo)
	l.set_meta("persona", persona)
	corpo.add_child(l)
	var debole: WeakRef = weakref(l)
	get_tree().create_timer(secondi, false).timeout.connect(func() -> void:
		var n: Variant = debole.get_ref()
		if n:
			(n as Node).queue_free())


## Lo schermo che si oscura e si riaccende (sul computer di chi è rimproverato).
func _dissolvenza(secondi: float) -> void:
	var cl := CanvasLayer.new()
	cl.layer = 90
	cl.name = "DissolvenzaRimprovero"
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, 1)
	r.modulate.a = 0.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cl.add_child(r)
	add_child(cl)
	var tw := r.create_tween()
	tw.tween_property(r, "modulate:a", 1.0, secondi * 0.5)
	tw.tween_property(r, "modulate:a", 0.0, secondi * 0.5)
	tw.tween_callback(cl.queue_free)
