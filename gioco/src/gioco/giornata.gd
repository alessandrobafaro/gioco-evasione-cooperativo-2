extends Node
## Giornata (Gioco.giornata) — l'orologio, i giorni, l'allarme, la fine della giornata e la vittoria (REGOLE.md,
## «La giornata»). Decide il server; ogni computer mostra le schermate (src/ui/schermate.tscn) leggendo lo stato.
##
## COME VA UNA GIORNATA
##   Si comincia alle Regole.ORA_INIZIO del giorno 1, con i quattro personaggi davanti alla loro cella
##   (GiornataPartenza) e un minuto di gioco ogni Regole.SECONDI_PER_MINUTO secondi. La giornata finisce alle
##   Regole.ORA_FINE_GIORNATA, quando scatta l'allarme (Gioco.allarme_scattato, oppure allarme()) o quando chi ospita
##   la chiude (chiudi_giornata, dal menu di pausa). Allora, su tutti i computer: i giocatori si fermano, schermata
##   dell'esito («Allarme!» con il motivo, oppure «La giornata è finita») per `durata_esito` secondi, poi «Giorno N»
##   per `durata_notte` secondi. Intanto il server rimette tutto com'era la mattina: simulazione riavviata all'ora
##   d'inizio, personaggi al punto di partenza, luci accese, poi l'evento che fa emettere Gioco.giorno_iniziato(n) su
##   tutti i computer (gli altri sistemi rimettono a posto oggetti e porte). Il taccuino resta.
##   Gioco.giorno_iniziato si emette anche quando la partita si apre su un computer (il giorno 1 su tutti; il giorno
##   in corso per chi entra a partita iniziata): sui client i sistemi rimettono a posto solo ciò che non è nello stato.
##   Vittoria: tutti e quattro sulla strada fuori dal portone. Un personaggio già fuori resta fuori (fuori()) e non
##   conta più per gli sguardi. La prima mattina (giorno 1) un messaggio lo dice (Taccuino.OBIETTIVO).
##
## INTERFACCIA
##   signal fase_cambiata(fase: String)    su tutti: FASE_GIOCO, FASE_FINE (schermata dell'esito), FASE_NOTTE
##                                          («Giorno N»: si rimette a posto il mondo), FASE_VITTORIA
##   signal ora_passata(ora: String)        SOLO server: l'orologio ha passato un'ora chiesta con a_che_ora
##   signal fuori_cambiati(fuori: Array)    su tutti: chi è uscito sulla strada
##   ora() -> String "HH:MM";  minuto() -> float (minuti dalla mezzanotte);  giorno() -> int (da 1)
##   in_corso() -> bool          si sta giocando (non c'è una schermata di fine giornata o di vittoria)
##   fase() -> String;  esito() -> Dictionary  { tipo: "allarme"|"fine"|"chiesta"|"vittoria", motivo, personaggio,
##                                               giorno, ora } dell'ultima giornata finita (o della vittoria)
##   a_che_ora(ora: "HH:MM", azione: Callable = Callable())   SOLO server: quando l'orologio passa quell'ora chiama
##       azione() ed emette ora_passata(ora); ogni giorno, anche a giornata ricominciata. Un'ora già passata quando la
##       si chiede vale dal giorno dopo. Più azioni per la stessa ora vanno bene.
##   togli_ora(ora, azione = Callable())     (senza azione toglie tutte quelle di quell'ora)
##   allarme(motivo: String, personaggio := "")   SOLO server: emette Gioco.allarme_scattato e chiude la giornata
##   chiudi_giornata(motivo := "")          chi ospita (o il capo su un server dedicato): da un client lo chiede al server
##   e_fuori(personaggio) -> bool;  fuori() -> Array      chi è già sulla strada (giornata in corso)
##   punto_di_partenza(personaggio) -> Dictionary         vedi GiornataPartenza.punto
##   riporta_al_punto_di_partenza(personaggio)            SOLO server: teletrasporto (sala comune, davanti alla cella)
##   durata_esito, durata_notte: secondi delle due schermate (le prove li accorciano)
##
## STATO (Rete.stato) — una chiave che manca vale il suo valore della mattina del giorno 1, e chi la legge lo dà come
## predefinito (Rete.leggi_stato("giorno", 1)): a partita appena cominciata giornata non scrive niente.
##   "giorno" int (manca: 1) · "allarme" il motivo (manca: "") · "giornata/fase" (manca: FASE_GIOCO) ·
##   "giornata/esito" (l'ultima giornata finita) · "giornata/fuori" [personaggi] (manca: [])
## EVENTI (Rete.annuncia)
##   &"giornata_giorno" { giorno }   fa emettere Gioco.giorno_iniziato(giorno) su ogni computer
## RICHIESTE (Rete.chiedi)
##   &"giornata_chiudi" { motivo }   da chi ospita o dal capo

signal fase_cambiata(fase: String)
signal ora_passata(ora: String)
signal fuori_cambiati(fuori: Array)

const Taccuino := preload("res://src/gioco/taccuino.gd")

const FASE_GIOCO := "gioco"
const FASE_FINE := "fine"
const FASE_NOTTE := "notte"
const FASE_VITTORIA := "vittoria"
const INTERVALLO := 0.1                 # secondi fra un controllo e l'altro (orologio, strada)
const STRADA_Y := 44.6                  # oltre questa y di pianta, al piano terra, si è sulla strada (Edificio: 44,7)

var durata_esito := 4.0
var durata_notte := 3.0

var _fase := FASE_GIOCO
var _orari: Array = []                  # [{ ora, m, azione: Callable, fatto }] in ordine di minuto
var _attesa := 0.0
var _turno := 0                         # cresce a ogni passaggio di fase: un timer vecchio non fa niente
var _emesso_vittoria := false


func _ready() -> void:
	Gioco.iscrivi("giornata", self)
	Rete.stato_cambiato.connect(_su_stato)
	Rete.evento.connect(_su_evento)
	_fase = String(Rete.leggi_stato("giornata/fase", FASE_GIOCO))
	if Gioco.sono_server():
		Rete.richiesta.connect(_su_richiesta)
		Gioco.allarme_scattato.connect(_su_allarme)
		var e := Gioco.edificio()
		if e and e.has_signal("giocatore_in_strada"):
			e.giocatore_in_strada.connect(_su_strada)
	_comincia.call_deferred()


## All'apertura della partita su questo computer, quando tutti i sistemi si sono iscritti.
func _comincia() -> void:
	if Gioco.sono_server():
		# la simulazione del giorno 1 l'ha già avviata Rete con il seme della partita, all'ora delle routine
		# (06:50, come Regole.ORA_INIZIO): qui non la si riavvia, si cambia solo la durata del minuto
		if "secondi_per_minuto" in Sim:
			Sim.set("secondi_per_minuto", Regole.SECONDI_PER_MINUTO)
		# lo stato del giorno 1 è quello che c'è senza chiavi (giorno 1, niente allarme, si gioca): non si scrive niente
		_rifai_orari()
		# la prima mattina, lo scopo della partita (resta scritto in cima al taccuino)
		if giorno() == 1 and in_corso():
			_dopo(2.0, func() -> void:
				Gioco.messaggio("Obiettivo: %s Quello che scoprite finisce nel taccuino (J)." % Taccuino.OBIETTIVO, "", "avviso"))
	_applica_fase(true)
	Gioco.giorno_iniziato.emit(giorno())


# ================================================================================================ interfaccia

func ora() -> String:
	return Sim.ora() if Sim.has_method("ora") else "06:50"


func minuto() -> float:
	return float(Sim.minuto()) if Sim.has_method("minuto") else 0.0


func giorno() -> int:
	return int(Rete.leggi_stato("giorno", 1))


func fase() -> String:
	return _fase


func in_corso() -> bool:
	return _fase == FASE_GIOCO


func esito() -> Dictionary:
	var e: Variant = Rete.leggi_stato("giornata/esito", {})
	return e if e is Dictionary else {}


func fuori() -> Array:
	var f: Variant = Rete.leggi_stato("giornata/fuori", [])
	return f if f is Array else []


func e_fuori(personaggio: String) -> bool:
	return personaggio in fuori()


func punto_di_partenza(personaggio: String) -> Dictionary:
	return GiornataPartenza.punto(personaggio)


func a_che_ora(ora_: String, azione: Callable = Callable()) -> void:
	var m := _hhmm(ora_)
	var voce := {"ora": ora_, "m": m, "azione": azione, "fatto": m < fmod(minuto(), 1440.0)}
	var i := 0
	while i < _orari.size() and float(_orari[i]["m"]) <= m:
		i += 1
	_orari.insert(i, voce)


func togli_ora(ora_: String, azione: Callable = Callable()) -> void:
	_orari = _orari.filter(func(v: Dictionary) -> bool:
		return not (v["ora"] == ora_ and (not azione.is_valid() or v["azione"] == azione)))


func allarme(motivo: String, personaggio: String = "") -> void:
	if not Gioco.sono_server():
		push_error("Giornata.allarme: solo il server")
		return
	Gioco.allarme_scattato.emit(motivo, personaggio)


func chiudi_giornata(motivo: String = "") -> void:
	if Gioco.sono_server():
		_fine("chiesta", motivo if motivo != "" else "Chi ospita ha chiuso la giornata.", "")
	else:
		Rete.chiedi(&"giornata_chiudi", {"motivo": motivo})


func riporta_al_punto_di_partenza(personaggio: String) -> void:
	var g := Gioco.giocatore(personaggio)
	if g == null or not Gioco.sono_server():
		return
	var p := GiornataPartenza.punto(personaggio)
	g.teletrasporta(p["posizione"], p["rotazione"])


# ================================================================================================ server

func _process(dt: float) -> void:
	if not Gioco.sono_server() or _fase != FASE_GIOCO or not Rete.partita_in_corso:
		return
	_attesa -= dt
	if _attesa > 0.0:
		return
	_attesa = INTERVALLO
	var m := minuto()
	var mg := fmod(m, 1440.0)
	for v in _orari.duplicate():
		if not v["fatto"] and mg >= float(v["m"]):
			v["fatto"] = true
			if (v["azione"] as Callable).is_valid():
				(v["azione"] as Callable).call()
			ora_passata.emit(String(v["ora"]))
			if _fase != FASE_GIOCO:
				return
	if mg >= _hhmm(Regole.ORA_FINE_GIORNATA):
		_fine("fine", "La giornata è finita.", "")
		return
	for p in Gioco.PERSONAGGI:
		if not e_fuori(p):
			var g := Gioco.giocatore(p)
			if g and g.piano() == "pt" and g.pianta().y > STRADA_Y:
				_esce(p)


func _su_strada(corpo: Node3D) -> void:
	if corpo is Giocatore and _fase == FASE_GIOCO:
		_esce((corpo as Giocatore).personaggio)


func _esce(p: String) -> void:
	if e_fuori(p) or not (p in Gioco.PERSONAGGI):
		return
	var f := fuori()
	f.append(p)
	Rete.imposta_stato("giornata/fuori", f)
	var mancano := Gioco.PERSONAGGI.filter(func(q: String) -> bool: return not (q in f))
	if mancano.is_empty():
		_vittoria()
	else:
		Gioco.messaggio("%s è fuori, sulla strada. Mancano: %s." % [p, ", ".join(mancano)])


func _su_allarme(motivo: String, personaggio: String) -> void:
	_fine("allarme", motivo, personaggio)


func _su_richiesta(peer: int, azione: StringName, argomenti: Dictionary) -> void:
	if azione == &"giornata_chiudi" and (peer == 1 or peer == Rete.capo):
		chiudi_giornata(String(argomenti.get("motivo", "")))


func _fine(tipo: String, motivo: String, personaggio: String) -> void:
	if _fase != FASE_GIOCO:
		return
	if tipo == "allarme":
		Rete.imposta_stato("allarme", motivo)
	Rete.imposta_stato("giornata/esito", {"tipo": tipo, "motivo": motivo, "personaggio": personaggio, "giorno": giorno(), "ora": ora()})
	if "attiva" in Sim:
		Sim.set("attiva", false)
	_imposta_fase(FASE_FINE)
	_dopo(durata_esito, _notte)


func _notte() -> void:
	var n := giorno() + 1
	Rete.imposta_stato("giorno", n)
	_imposta_fase(FASE_NOTTE)
	_ricomincia_mondo()
	if "attiva" in Sim:
		Sim.set("attiva", false)      # l'orologio riparte quando si torna a giocare: si comincia proprio alle 06:50
	Rete.annuncia(&"giornata_giorno", {"giorno": n})
	_dopo(durata_notte, _mattina)


func _mattina() -> void:
	if "attiva" in Sim:
		Sim.set("attiva", true)
	_imposta_fase(FASE_GIOCO)


## Chiama `cosa` dopo `secondi`, se nel frattempo la fase non è cambiata (e se questo nodo c'è ancora).
func _dopo(secondi: float, cosa: Callable) -> void:
	get_tree().create_timer(secondi).timeout.connect(_se_turno.bind(_turno, cosa))


func _se_turno(turno: int, cosa: Callable) -> void:
	if turno == _turno:
		cosa.call()


## La mattina: simulazione dall'ora d'inizio, luci accese, personaggi al punto di partenza.
func _ricomincia_mondo() -> void:
	var seme: int = Rete.seme if Rete.seme != 0 else 1
	if Sim.has_method("avvia"):
		if "motore" in Sim:
			Sim.avvia(seme, {"ora": Regole.ORA_INIZIO})
		else:
			Sim.avvia(seme)
	if "secondi_per_minuto" in Sim:
		Sim.set("secondi_per_minuto", Regole.SECONDI_PER_MINUTO)
	Rete.imposta_stato("buio", null)
	Rete.imposta_stato("allarme", null)
	Rete.imposta_stato("giornata/fuori", null)
	for p in Gioco.PERSONAGGI:
		riporta_al_punto_di_partenza(p)
	_rifai_orari()


func _rifai_orari() -> void:
	var mg := fmod(minuto(), 1440.0)
	for v in _orari:
		v["fatto"] = float(v["m"]) < mg


func _vittoria() -> void:
	if _fase != FASE_GIOCO:
		return
	Rete.imposta_stato("giornata/esito", {"tipo": "vittoria", "motivo": "Tutti e quattro fuori.", "personaggio": "", "giorno": giorno(), "ora": ora()})
	if "attiva" in Sim:
		Sim.set("attiva", false)
	_imposta_fase(FASE_VITTORIA)


func _imposta_fase(f: String) -> void:
	_turno += 1
	Rete.imposta_stato("giornata/fase", null if f == FASE_GIOCO else f)


# ================================================================================================ tutti

func _su_stato(chiave: String, valore: Variant) -> void:
	match chiave:
		"giornata/fase":
			var f := String(valore) if valore != null else FASE_GIOCO
			if f != _fase:
				_fase = f
				_applica_fase(false)
				fase_cambiata.emit(f)
		"giornata/fuori":
			fuori_cambiati.emit(valore if valore is Array else [])


func _su_evento(nome: StringName, argomenti: Dictionary) -> void:
	if nome == &"giornata_giorno":
		Gioco.giorno_iniziato.emit(int(argomenti.get("giorno", giorno())))


## Ferma o libera i giocatori di questo computer secondo la fase (conta su quello che ciascuno controlla).
func _applica_fase(prima_volta: bool) -> void:
	var fermi := _fase != FASE_GIOCO
	if prima_volta and not fermi:
		return
	for g in Gioco.giocatori():
		if fermi:
			g.imposta_bloccato(true, "fermo")
		else:
			g.imposta_bloccato(false)
			g.imposta_aspetto(Giocatore.ASPETTI_INIZIALI.get(g.personaggio, g.aspetto))
	if _fase == FASE_VITTORIA and not _emesso_vittoria:
		_emesso_vittoria = true
		Gioco.vittoria.emit()


static func _hhmm(s: String) -> float:
	var p := s.split(":")
	return float(int(p[0]) * 60 + int(p[1])) if p.size() == 2 else 0.0
