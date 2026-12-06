extends Node
## Sim — la simulazione di detenuti, agenti, civili e visitatori (contratto in ARCHITETTURA.md, sezione «sim»).
##
## È la traduzione in GDScript del motore delle routine (strumenti/routine/motore.js) sui dati di dati/routine.json.
## Gira SOLO SUL SERVER, in coordinate di pianta, con le sue griglie da 25 cm. I client ricevono le istantanee.
##
## FILE DEL MODULO (src/sim/)
##   sim.gd            questo autoload: tempo, pubblicazione, rete, regia
##   motore.gd         SimMotore, il «Mondo» del JS: popolazione, orario, percorsi, posti, rumori, visite, basket
##   comportamenti.gd  SimComportamenti: un comportamento per ogni generatore del JS (+ quelli nuovi della regia)
##   compito.gd, livello.gd   la macchina che sostituisce i generatori (vedi lì come si legge un comportamento)
##   griglie.gd        SimGriglie: griglie, A* identico al JS, linee di vista, campo sonoro, passaggi chiusi
##   variante.gd       SimVariante: i giocatori, i posti di lavoro lasciati liberi, tecnico, medico, capo d'arte
##   istantanea.gd     SimIstantanea: codifica per la rete;   matematica.gd, caso.gd: parità bit per bit con V8
##   popolazione.gd    i corpi (Personaggio) di tutte le persone visibili, su ogni computer
##
## TEMPO
##   Un passo della simulazione = 0,1 s di gioco (come la prova JS). Un minuto di gioco dura `secondi_per_minuto`
##   secondi (2 nei dati, si può cambiare a partita in corso). `velocita` accelera tutto (prove, salti di tempo).
##   Sul server il passo gira in un thread a parte (`usa_thread`): A* in GDScript costa 4 µs a cella e a certe ore
##   (fine dell'ora d'aria: 44 detenuti ripartono insieme) un passo può durare più di un secondo. Il thread non
##   ferma mai i fotogrammi; in quei momenti la simulazione resta indietro di qualche decimo e poi recupera.
##   Popolazione mostra le persone con 0,15 s di ritardo, interpolate, e assorbe questi ritardi.
##
## PERSONA (Sim.persone, una voce per persona, su server e client)
##   { id: int, codice: "D12"|"A4"|"V1"|"T1"…, tipo: "detenuto"|"agente"|"visitatore"|"civile", nome, ruolo, aspetto,
##     piano, x, y, dir (gradi di pianta), andatura: 0 fermo | 1 passo | 2 corsa, posa: un nome di
##     Personaggio.ANIMAZIONI (già comprensiva del camminare: "cammina", "corri", "spingi", "porta_in_braccio"…),
##     visibile: bool, attivita: che cosa sta facendo (testo), collegamento: "" o l'id della scala su cui sta
##     salendo/scendendo, progresso: 0–1, piano_da, piano_a, oggetto: "" o l'allestimento di quello che ha in mano o
##     davanti (una chiave di dati/oggetti_in_mano.json, vedi oggetti_in_mano.gd), oggetto_stato: 0–255 }
##   Sulle scale la persona è visibile e x, y sono quelli del punto di partenza della scala (Popolazione la fa salire).
##   Solo sul server ci sono anche `categoria` (lavoro, pasto, aria, cella, pattuglia, posto, pausa, indagine, visita,
##   visitatore, civile, libero), `pila` (le etichette dei comportamenti, dal fondo) e `trattenuto` (true mentre è
##   ferma per trattieni, vedi «TRATTENERE»).
##
## OSTACOLI IN PIÙ
##   piante.json non ha i mobili delle tavole di dettaglio (armadietti e tavolini delle celle, carrelli…). In modalità
##   gioco avvia() legge res://dati/arredi.json, se c'è, e mette nelle griglie le voci "fuori_pianta" con collisione
##   (vedi ostacoli_da_arredi: rettangoli, cerchi da 40 cm in su; sedie e sgabelli restano passabili come nelle
##   piante, perché ci si siede sopra). aggiungi_ostacoli(piano, [[x, y, w, h], …]) aggiunge altri rettangoli: prima
##   di avvia entrano nelle griglie, dopo chiudono subito quei rettangoli. La prova di parità li esclude.
##
## REGIA (solo server; tutte sicure rispetto al thread della simulazione)
##   rumore(piano, x, y, tipo = "lattina") -> Dictionary
##       tipo: "lattina" (9 m, 1 agente), "vassoio" (15 m, 1), "bidone" (22 m, 2). Il rumore si propaga a piedi;
##       i detenuti vicini si girano, la pattuglia più vicina va a vedere, i posti fissi chiamano via radio, la TVCC
##       manda qualcuno se cade in una telecamera. Restituisce { nome, sentito: [id che l'hanno sentito] }.
##   aggiungi_persona(def) -> int
##       def: { tipo: "agente"|"civile"|"detenuto"|"visitatore", nome, codice?, ruolo?, aspetto?, piano, x, y, dir?,
##       base?: compito, orario?: [...], pattuglia?: bool, vicino?: metri, profilo?: "agente"|"detenuto"|"visitatore",
##       per i detenuti cella e letto }. Il compito è uno di quelli degli agenti in routine.json:
##       { tipo: "posto", luogo | punto: [piano, x, y, dir], fai?, anim?, reagisce? }, { tipo: "ronda", percorso },
##       { tipo: "giro", id, passi: [{ luogo, fai, durata, anim }] }, { tipo: "fuori", piano, x, y } (sparisce lì),
##       { tipo: "resta", punto?, anim?, fai? }. Senza base: resta dove viene messo.
##   togli_persona(id)
##   ordina(id, passi: Array, priorita = 5, etichetta = "ordine") -> bool
##       Impila sopra la routine una sequenza di passi; finiti, la routine riprende da dove era (come dopo un rumore).
##       Le priorità della routine: 0 routine, 2 curiosità, 3 controllo di un rumore, 4 servizio visite, 9 steso.
##       Un ordine con priorità almeno pari a quella in cima parte subito; altrimenti aspetta sotto (parte quando
##       finisce quello che c'è sopra). Chi è sulle scale lo riceve appena arriva.
##       Passi (dizionari; "desc" in qualunque passo cambia il testo dell'attività):
##         { vai: dest, velocita?: "passo"|"corsa"|"ronda"|"scorta"|"carico"|m/s, anim?, posto?: k, dir? }
##             dest = id di un luogo ("ristoro.frigo", "centrale.caldaie"…), [x, y] sul piano della persona (o
##             "piano" nel passo), [piano, x, y, dir], { piano, x, y, dir } oppure { persona: id }
##         { aspetta: secondi }                   { fino: "HH:MM" }  (aspetta che l'orologio ci arrivi)
##         { posa: nome di Personaggio.ANIMAZIONI, secondi?: s }    (la posa resta finché non cammina)
##         { guarda: gradi | [x, y] | { persona: id } }
##         { segui: id, distanza?: 1.2, secondi?: s }   (senza secondi segue finché l'ordine non viene annullato)
##         { raggiungi: id, distanza?: 1.2 }          (va vicino a una persona, anche su un altro piano)
##         { porta: id }        l'altra persona viene portata a braccia (posa "portato") finché non la si lascia
##         { accompagna: id }   l'altra persona segue a un metro finché non la si lascia
##         { lascia: id | "tutti", posa_dopo?: "a_terra"|"sdraiato"|… }   (alla fine dell'ordine si lasciano tutti)
##         { sparisci: true }  { riappari: true }   fuori scena e di nuovo in scena, dove si trova
##         { colloca: { piano, x, y, dir } }      sposta di colpo
##         { tieni: "borsa" }   che cosa ha in mano ("" niente)
##         { segnale: "nome" }  emette ordine_segnale(id, etichetta, nome) (per agganciare gli eventi del gioco)
##         { registro: "testo", tipo?: "regia" }  una riga nel registro
##   annulla_ordine(id, etichetta = "") -> bool     (etichetta "" = tutti gli ordini di quella persona)
##   segnale ordine_finito(id, etichetta)           a ordine finito, e anche quando viene annullato
##   linea_libera(piano, x1, y1, x2, y2) -> bool    nessun muro in mezzo (vetri, finestre e sbarre non fermano)
##   vede(id, piano, x, y) -> bool                  la persona vede il punto: stesso piano, entro VISTA_METRI, nel
##                                                   cono di VISTA_GRADI davanti a sé (o a meno di 1,5 m), linea libera
##   percorso(piano, x1, y1, piano2, x2, y2, profilo = "agente") -> Array   [{ piano, x, y }, …] o [] se non c'è
##                                                   (costa un A*: decine di millisecondi; non chiamarlo a ogni fotogramma)
##   chiudi_passaggio(piano, x, y, w, h, chiuso, profili = ["agente", "detenuto", "visitatore"])
##       chiude o riapre un rettangolo della griglia (si allarga di 14 cm come i muri); chi ci stava passando
##       ricalcola la strada. Aggiungendo "vista" ai profili il passaggio ferma anche lo sguardo (con la sola
##       "vista" nessuno ricalcola la strada).
##   chiudi_porta(id_porta, chiusa, profili = [...])  lo stesso, con l'id delle porte di Edificio ("pt:91")
##   stendi(id, secondi = 0)   a terra, fuori gioco (0 = finché non si chiama rialza); non sente e non reagisce
##   rialza(id)
##   imposta_orario(id, orario) / aggiungi_orario(id, voce) / ripristina_orario(id)
##       cambia l'orario di un agente o civile a partita in corso (voce: { da, a, fasce?, se?, compito }).
##       Es.: il portiere in bagno per mezz'ora (via 1):
##       aggiungi_orario(portiere, { da: "14:30", a: "15:00", compito: { tipo: "posto", luogo: "atrio.bagno",
##           anim: "fermo", fai: "è chiuso in bagno", reagisce: false } })
##   scorta(nome) -> float, imposta_scorta(nome, valore)   (piattiPuliti, furgone, montacarichi, addetti_lavanderia…)
##   avanza_subito(secondi)    fa correre la simulazione subito, senza aspettare (prove, salti di tempo)
##   persona_da_codice(codice) -> int, descrivi(id) -> Dictionary (pila, attività, luogo: per il debug)
##   ronde() -> Array    (aggiunta, per Gioco.lavagna e Gioco.distrazioni) le pattuglie e il punto del loro giro (tappa,
##       fase, affaccio, i secondi che mancano alla fine della strada che stanno facendo), e in fondo i giri della
##       variante e le fasce dell'orario: vedi sopra la funzione. Solo lettura.
##
## TRATTENERE (solo server: chi parla con una persona, src/gioco/chiacchiere.gd, e qualunque altro sistema)
##   Chi la cerca: Sim.has_method("trattieni"). id_persona è l'id intero di Sim.persone scritto come testo ("12") oppure
##   il codice ("A8").
##   trattieni(id_persona: String, verso: Vector2, secondi: float) -> bool
##       La persona si ferma dov'è, si gira (svelta, ~400°/s, non di scatto) verso il punto di pianta `verso` (dello
##       stesso piano) e resta ferma per `secondi` (secondi di simulazione: a velocità normale sono secondi reali), con
##       la posa "parla"; chi è seduto o sdraiato resta com'è e non si gira. La sua giornata resta congelata: la pila
##       dei comportamenti non va avanti (le attese non scorrono, il percorso a metà resta quello, nessun numero casuale
##       in più), quindi alla fine si rigira com'era e riprende da dove era, senza salti; se intanto è cambiato
##       l'orario comincia il compito nuovo. Una nuova chiamata rinnova la sosta (`secondi` da adesso) e il punto verso
##       cui guarda. Mentre è ferma continua a vedere (lo sguardo legge posizione e direzione come sempre).
##       false se adesso non si può (impegno non vuoto). La sosta finisce da sé, subito, se in cima alla sua pila arriva
##       qualcosa di più importante: un rumore, un ordine della regia (richiamo, perquisizione…), uno «steso», la conta.
##       Nessun limite anti-trucco: lo mette chi la chiama (le chiacchiere hanno il loro, in Regole).
##   rilascia(id_persona: String) -> void       la sosta finisce subito (si rigira e riparte); niente se non c'è
##   impegno(id_persona: String) -> String      "" se adesso si può trattenere, se no il motivo: "assente" (fuori
##       scena), "scale", "steso", "inseguimento" (ordine «richiamo»), "perquisizione", "conta", "scorta" (porta o
##       accompagna qualcuno), "visita", "rumore", "servizio" (un altro ordine o comportamento sopra la routine)
##   Quando nessuno è trattenuto il motore fa esattamente quello che faceva prima (parità con il JS).
##
## RETE
##   anagrafe() / applica_anagrafe(a): la parte fissa (id, codice, tipo, nome, ruolo, aspetto). Il server la mette anche
##   in Rete.stato["sim/anagrafe"] ogni volta che cambia (arriva un visitatore): i client la prendono da lì.
##   istantanea() / applica_istantanea(b): 30 byte + 9 a persona, 2 in più per chi ha qualcosa in mano (vedi
##   istantanea.gd), ~600 byte per 60 persone.
##   scorte_viste() -> { banco, piattiPuliti, carrello, sporchi, pasto: 0–3 } (server e client): le scorte che si
##   vedono nel mondo (i vassoi sul banco, le pile di piatti, il carrello dei vassoi), dall'ultima pubblicazione.

signal registro(minuto: float, testo: String, tipo: String)
signal ordine_finito(id: int, etichetta: String)
signal ordine_segnale(id: int, etichetta: String, nome: String)
signal aggiornato()
signal anagrafe_cambiata()

const DT := 0.1
const VISTA_METRI := 14.0
const VISTA_GRADI := 120.0
const PROFILI_CAMMINO: Array[String] = ["agente", "detenuto", "visitatore"]
const MAX_ARRETRATI := 40
const ARREDI := "res://dati/arredi.json"
const _Aspetti := preload("res://src/personaggi/aspetti.gd")

var attiva := false
var persone: Array[Dictionary] = []
var usa_thread := true
var velocita := 1.0
var secondi_per_minuto: float:
	get:
		return _spm
	set(v):
		_imposta_spm(v)
var motore: SimMotore = null

var _spm := 2.0
var _per_id := {}               # id → la voce in persone
var _anagrafe := {}             # id → { id, codice, tipo, nome, ruolo, aspetto }
var _collegamenti: Array = []   # id dei collegamenti, per l'istantanea
var _t := 0.0                   # secondi di simulazione dell'ultimo stato pubblicato
var _minuto := 6.0 * 60.0 + 50.0
var _minuto_ricevuto_a := 0.0   # (client) quando è arrivata l'ultima istantanea, in secondi reali
var _acc := 0.0

# Due lucchetti. _mx protegge il motore: lo tiene il thread della simulazione mentre fa il passo di una persona, e
# lo prende la regia (rara). _mx_pub protegge solo le code fra i due thread (passi dovuti, eventi, ultima
# fotografia): è l'unico che il thread principale prende a ogni fotogramma, e non lo si tiene mai a lungo.
# Quando la regia aspetta _mx, _richiesta fa cedere il passo al thread fra una persona e l'altra.
var _mx := Mutex.new()
var _mx_pub := Mutex.new()
var _sem := Semaphore.new()
var _thread: Thread = null
var _chiudi := false
var _richiesta := 0
var _in_passo := false
var _dovuti := 0
var _pub: Array = []
var _pub_n := 0
var _pub_letto := 0
var _eventi: Array = []
var _anag_sporca := true
var _tempi_passo := PackedFloat64Array()   # durata degli ultimi passi (ms), per le misure
var finto_client := false       # solo per le prove: si comporta da client anche se Rete dice server
var _scorte_viste := {}         # SimOggetti.SCORTE → valore, dall'ultima pubblicazione o istantanea
var _ostacoli_extra := {}       # piano → [[x, y, w, h], …], da aggiungi_ostacoli
var ostacoli_presunti: Array = []   # arredi con collisione ma senza misure: messi come quadrati da 50 cm (vedi avvia)


func _ready() -> void:
	var p: Dictionary = _mondo().piante if _mondo() else {}
	for l in p.get("collegamenti", []):
		_collegamenti.append(l["id"])
	var rete := _rete()
	if rete and rete.has_signal("stato_cambiato"):
		rete.stato_cambiato.connect(_su_stato_cambiato)


func _exit_tree() -> void:
	_ferma_thread()


func _mondo() -> Node:
	return get_node_or_null("/root/Mondo")


func _rete() -> Node:
	return get_node_or_null("/root/Rete")


func _sono_server() -> bool:
	if finto_client:
		return false
	var r := _rete()
	return r == null or r.sono_server()


# ================================================================================================ avvio e tempo

## Crea la simulazione (server). seme: il generatore casuale; opz: { fedele: true } usa le routine così come sono
## (senza la variante del gioco), { ora: "08:00" } parte a quell'ora invece che alle 06:50 dei dati.
func avvia(seme: int = 1, opz: Dictionary = {}) -> void:
	_ferma_thread()
	if motore:
		# il motore di prima si butta: si sciolgono i suoi riferimenti circolari, se no resta tutto in memoria
		# (circa 1,3 MB per ogni ora di gioco simulata, a ogni giornata ricominciata)
		motore.smonta()
		motore = null
	var Mo := _mondo()
	var R: Dictionary = Mo.routine
	SimOggetti.dati()            # qui, sul thread principale: poi il thread della simulazione li legge soltanto
	var fedele: bool = opz.get("fedele", false)
	if not fedele:
		R = SimVariante.applica(R, Mo.piante)
	else:
		R = R.duplicate(true)
	if opz.has("ora"):
		R["tempo"]["inizio"] = opz["ora"]
	var ostacoli := {}
	for piano in _ostacoli_extra:
		ostacoli[piano] = _ostacoli_extra[piano].duplicate()
	ostacoli_presunti = []
	if opz.get("arredi", not fedele) and FileAccess.file_exists(ARREDI):
		var l: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARREDI))
		if l is Array:
			var da_arredi := ostacoli_da_arredi(l)
			ostacoli_presunti = da_arredi["presunti"]
			for piano in da_arredi["ostacoli"]:
				if not ostacoli.has(piano):
					ostacoli[piano] = []
				ostacoli[piano].append_array(da_arredi["ostacoli"][piano])
	motore = SimMotore.new(R, Mo.piante, {"seme": seme, "correzioni": not fedele, "ostacoli": ostacoli})
	for id in motore.G.griglie.size():
		motore.G._componenti(id)
	_spm = motore.spm
	motore.registro.connect(func(m: float, testo: String, tipo: String) -> void: _accoda(["registro", m, testo, tipo]))
	motore.ordine_finito.connect(func(a: SimPersona, et: String) -> void: _accoda(["finito", a.idn, et]))
	motore.ordine_segnale.connect(func(a: SimPersona, et: String, nome: String) -> void: _accoda(["segnale", a.idn, et, nome]))
	motore.anagrafe_cambiata.connect(func() -> void: _accoda(["anagrafe"]))
	for a in motore.agenti:
		a.aspetto = scegli_aspetto(a)
	_eventi.clear()
	_anag_sporca = true
	_pub_letto = _pub_n
	_consegna(_fotografa())
	_raccogli()
	attiva = true
	if usa_thread:
		_chiudi = false
		_thread = Thread.new()
		_thread.start(_lavora)


## Ostacoli in più per le griglie, che piante.json non ha: rettangoli [x, y, w, h] in metri di pianta. Vanno dati
## prima di avvia (si allargano di 8 cm come gli arredi delle piante). Dopo avvia chiudono subito quei rettangoli,
## come chiudi_passaggio (allargati di 14 cm). Gli arredi di res://dati/arredi.json avvia li legge da sé.
func aggiungi_ostacoli(piano: String, rettangoli: Array) -> void:
	if not _ostacoli_extra.has(piano):
		_ostacoli_extra[piano] = []
	for r in rettangoli:
		_ostacoli_extra[piano].append([float(r[0]), float(r[1]), float(r[2]), float(r[3])])
		if motore:
			chiudi_passaggio(piano, r[0], r[1], r[2], r[3], true)


func togli_ostacoli() -> void:
	_ostacoli_extra.clear()


## Gli ostacoli dei mobili di arredi.json che piante.json non ha: le voci con l'etichetta "fuori_pianta" e una
## collisione. Restituisce { ostacoli: piano → [[x, y, w, h], …], ids: piano → [id, …] (in parallelo),
## seduti: [id], presunti: [id] }. L'impronta è `ingombro` se c'è: un rettangolo [x, y, w, h], oppure un cerchio
## [x, y, r] che, come i cerchi di piante.json nel motore JS, ferma solo se r >= 40 cm (un quadrato di 1,7 r);
## i cerchi più piccoli (sedie, sgabelli, secchi) restano passabili, perché ci si siede sopra (`seduti`). Senza
## `ingombro` valgono le scatole di `collisione` girate secondo `dir`; se non ci sono neanche quelle, un quadrato di
## 50 cm attorno al punto (`presunti`).
static func ostacoli_da_arredi(lista: Array) -> Dictionary:
	var out := {"ostacoli": {}, "ids": {}, "seduti": [], "presunti": []}
	for a in lista:
		if not (a is Dictionary) or not ("fuori_pianta" in a.get("etichette", [])):
			continue
		var col: Variant = a.get("collisione", "nessuna")
		if col is String and col == "nessuna":
			continue
		var r: Array = []
		var g: Variant = a.get("ingombro")
		if g is Array and g.size() == 3:
			var rr := float(g[2])
			if rr < 0.4:
				out["seduti"].append(a.get("id", "?"))
				continue
			r = [float(g[0]) - rr * 0.85, float(g[1]) - rr * 0.85, rr * 1.7, rr * 1.7]
		else:
			r = rettangolo_arredo(a)
		if r.is_empty():
			r = [float(a["x"]) - 0.25, float(a["y"]) - 0.25, 0.5, 0.5]
			out["presunti"].append(a.get("id", "?"))
		var piano: String = a.get("piano", "pt")
		if not out["ostacoli"].has(piano):
			out["ostacoli"][piano] = []
			out["ids"][piano] = []
		out["ostacoli"][piano].append(r)
		out["ids"][piano].append(a.get("id", "?"))
	return out


## L'impronta rettangolare in pianta [x, y, w, h] di un arredo: `ingombro` se è un rettangolo, o le scatole di
## `collisione` (["scatola", cx, cy, cz, sx, sy, sz] nel riferimento del modello: davanti +Z, girato verso `dir`).
## [] se non si sa.
static func rettangolo_arredo(a: Dictionary) -> Array:
	if a.has("ingombro") and a["ingombro"] is Array and a["ingombro"].size() >= 4:
		var g: Array = a["ingombro"]
		return [float(g[0]), float(g[1]), float(g[2]), float(g[3])]
	var col: Variant = a.get("collisione")
	if not (col is Array):
		return []
	var d := deg_to_rad(float(a.get("dir", 0.0)))
	var ux := Vector2(sin(d), -cos(d))    # asse X del modello in pianta
	var uz := Vector2(cos(d), sin(d))     # asse Z (il davanti) in pianta
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for b in col:
		if not (b is Array) or b.size() < 7:
			continue
		for sx in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				var lx: float = b[1] + sx * b[4]
				var lz: float = b[3] + sz * b[6]
				var q := Vector2(float(a["x"]), float(a["y"])) + ux * lx + uz * lz
				lo = lo.min(q)
				hi = hi.max(q)
	if lo.x == INF:
		return []
	return [lo.x, lo.y, hi.x - lo.x, hi.y - lo.y]


func _ferma_thread() -> void:
	if _thread:
		_mx_pub.lock()
		_chiudi = true
		_mx_pub.unlock()
		_sem.post()
		_thread.wait_to_finish()
		_thread = null


## Ferma la simulazione (fine della partita, ritorno al menu): chiude il thread e lascia `persone` com'è.
## Per ripartire: avvia().
func ferma() -> void:
	_ferma_thread()
	attiva = false


func _physics_process(delta: float) -> void:
	if not _sono_server():
		return
	if motore == null:
		return
	if attiva:
		_acc += delta * velocita
		var n := int(_acc / DT)
		_acc -= n * DT
		if n > 0:
			if usa_thread and _thread:
				_mx_pub.lock()
				_dovuti = mini(_dovuti + n, MAX_ARRETRATI)
				_mx_pub.unlock()
				_sem.post()
			else:
				for k in mini(n, MAX_ARRETRATI):
					_passo_intero()
	_raccogli()


## La regia prende il motore: chiede al thread di cedere il passo fra una persona e l'altra.
func _blocca() -> void:
	_richiesta += 1
	_mx.lock()
	_richiesta -= 1


func _sblocca() -> void:
	_mx.unlock()


func _cedi() -> void:
	while _richiesta > 0:
		OS.delay_usec(50)


## Il lavoro del thread: i passi dovuti, uno dopo l'altro. Il lucchetto del motore si prende per ogni persona.
func _lavora() -> void:
	while true:
		_sem.wait()
		while true:
			_mx_pub.lock()
			if _chiudi:
				_mx_pub.unlock()
				return
			if _dovuti <= 0:
				_mx_pub.unlock()
				break
			_dovuti -= 1
			_in_passo = true
			_mx_pub.unlock()
			var u0 := Time.get_ticks_usec()
			_cedi()
			_mx.lock()
			motore.inizio_passo(DT)
			_mx.unlock()
			var i := 0
			while true:
				_cedi()
				_mx.lock()
				if i >= motore.agenti.size():
					_mx.unlock()
					break
				motore.passo_persona(motore.agenti[i])
				_mx.unlock()
				i += 1
			_cedi()
			_mx.lock()
			motore.fine_passo()
			var foto := _fotografa()
			_mx.unlock()
			_consegna(foto, (Time.get_ticks_usec() - u0) / 1000.0)


func _passo_intero() -> void:
	_blocca()
	var u0 := Time.get_ticks_usec()
	motore.passo(DT)
	var foto := _fotografa()
	_sblocca()
	_consegna(foto, (Time.get_ticks_usec() - u0) / 1000.0)


## (con _mx_pub) Lascia la fotografia di un passo al thread principale.
func _consegna(foto: Array, ms: float = -1.0) -> void:
	_mx_pub.lock()
	# un'anagrafe nuova non si perde se il thread principale salta qualche fotografia
	if foto[4] == null and _pub_n != _pub_letto and not _pub.is_empty() and _pub[4] != null:
		foto[4] = _pub[4]
	_pub = foto
	_pub_n += 1
	_in_passo = false
	if ms >= 0.0:
		_tempi_passo.append(ms)
		if _tempi_passo.size() > 20000:
			_tempi_passo = _tempi_passo.slice(10000)
	_mx_pub.unlock()


## Le durate dei passi misurate finora (ms), per le prove di costo; le azzera se `azzera`.
func tempi_passo(azzera: bool = false) -> PackedFloat64Array:
	_mx_pub.lock()
	var t := _tempi_passo.duplicate()
	if azzera:
		_tempi_passo.clear()
	_mx_pub.unlock()
	return t


## Fa correre la simulazione di `secondi` subito. Col thread acceso glieli passa e aspetta che abbia finito.
func avanza_subito(secondi: float) -> void:
	if motore == null:
		return
	var n := int(SimMat.arrotonda(secondi / DT))
	if usa_thread and _thread:
		_mx_pub.lock()
		_dovuti += n
		_mx_pub.unlock()
		_sem.post()
		while true:
			_mx_pub.lock()
			var finito := _dovuti <= 0 and not _in_passo
			_mx_pub.unlock()
			if finito:
				break
			OS.delay_usec(200)
	else:
		for k in n:
			_passo_intero()
	_raccogli()


func minuto() -> float:
	if _sono_server() or _minuto_ricevuto_a <= 0.0:
		return _minuto
	var trascorso := minf(Time.get_ticks_msec() / 1000.0 - _minuto_ricevuto_a, 1.0)
	return _minuto + trascorso / _spm


func ora() -> String:
	var m := int(minuto()) % 1440
	return "%02d:%02d" % [m / 60, m % 60]


## Secondi di simulazione dell'ultimo stato (server) o dell'ultima istantanea (client): l'asse dei tempi di Popolazione.
func tempo() -> float:
	return _t


func _imposta_spm(v: float) -> void:
	v = maxf(0.05, v)
	if motore == null:
		_spm = v
		return
	_blocca()
	var m := motore.minuto()
	motore.spm = v
	motore.inizio = m - motore.t / v
	_spm = v
	_sblocca()


func fascia() -> Dictionary:
	return motore.fascia if motore else {}


# ================================================================================================ pubblicazione

## (con _mx) Fotografa lo stato di tutti in una lista nuova: [t, minuto, spm, persone, anagrafe o null].
func _fotografa() -> Array:
	var lista := []
	for a in motore.agenti:
		lista.append(_stato_persona(a))
	_mx_pub.lock()
	var sporca := _anag_sporca
	_anag_sporca = false
	_mx_pub.unlock()
	var anag: Variant = null
	if sporca:
		var l := []
		for a in motore.agenti:
			if a.aspetto == "":
				a.aspetto = scegli_aspetto(a)
			l.append({"id": a.idn, "codice": a.codice, "tipo": a.tipo, "nome": a.nome, "ruolo": a.ruolo, "aspetto": a.aspetto})
		anag = l
	return [motore.t, motore.minuto(), motore.spm, lista, anag, SimOggetti.scorte(motore)]


func _stato_persona(a: SimPersona) -> Array:
	var mosso := a.piano == a.piano_prima and SimMat.ipot(a.x - a.px_prima, a.y - a.py_prima) > 0.005
	var vel := SimMat.ipot(a.x - a.px_prima, a.y - a.py_prima) / DT if mosso else 0.0
	var andatura := 0
	if mosso:
		andatura = 2 if (a.anim == "corre" or vel > 1.8) else 1
	var coll := ""
	var prog := 0.0
	var da := ""
	var pa := ""
	if a.transito != null:
		coll = a.transito.link["id"]
		prog = clampf(1.0 - a.transito_t / maxf(0.001, a.transito.tempo), 0.0, 1.0)
		da = a.transito.da
		pa = a.transito.a
		andatura = 1
	var vis := not a.via and not a.fuori_scena and (a.visibile or a.transito != null)
	var ogg: Array = SimOggetti.di(motore, a) if vis else ["", 0]
	return [a.idn, a.piano, a.x, a.y, fposmod(rad_to_deg(a.dir), 360.0), andatura, posa_di(a, andatura), vis, a.desc,
		coll, prog, da, pa, motore.categoria(a), a.stack.map(func(b: SimLivello) -> String: return b.etichetta), ogg[0], ogg[1],
		a.trattenuto_fino > 0.0]


## La posa da mostrare (un nome di Personaggio.ANIMAZIONI) per l'animazione interna del motore e l'andatura.
static func posa_di(a: SimPersona, andatura: int) -> String:
	var an := a.anim
	if andatura > 0:
		if an == "portato":
			return "portato"
		if a.carry == "persona":
			return "porta_in_braccio"
		if andatura == 2 or an == "corre" or an == "basket":
			return "corri"
		if an == "straccio" or a.carry == "carrello" or a.carry == "secchio":
			return "spingi"
		if a.carry in ["cassa", "sacco", "pila", "piatti", "cassetta", "pacco", "pentola", "libri", "vassoio"]:
			return "porta_in_braccio"
		return "cammina"
	match an:
		"fermo", "guarda", "scala", "cammina", "corre":
			return "fermo"
		"straccio", "lavora":
			return "lavora_in_piedi"
		"basket", "trazioni":
			return "interagisci"
		"perquisisce", "perquisito":
			return an          # le animazioni ci sono (Personaggio.ANIMAZIONI): perquisizioni delle visite e dello sguardo
		"guarda_in_giro":
			return "guarda"    # i detenuti a spasso nel tempo libero (variante): la testa si gira a destra e a sinistra
		"pesi":
			return "sdraiato"
	return an if an in SimIstantanea.POSE else "fermo"


## (thread principale) Prende l'ultima fotografia e gli eventi, aggiorna persone ed emette i segnali.
func _raccogli() -> void:
	_mx_pub.lock()
	var ev := _eventi
	_eventi = []
	var pub: Array = _pub if _pub_n != _pub_letto else []
	_pub_letto = _pub_n
	_mx_pub.unlock()
	if not pub.is_empty():
		_applica_pubblicazione(pub)
	for e in ev:
		match e[0]:
			"registro":
				registro.emit(e[1], e[2], e[3])
			"finito":
				ordine_finito.emit(e[1], e[2])
			"segnale":
				ordine_segnale.emit(e[1], e[2], e[3])


## Dai segnali del motore (qualunque thread): in coda, li emette il thread principale.
func _accoda(e: Array) -> void:
	_mx_pub.lock()
	if e[0] == "anagrafe":
		_anag_sporca = true
	else:
		_eventi.append(e)
	_mx_pub.unlock()


func _applica_pubblicazione(pub: Array) -> void:
	if pub[4] != null:
		_imposta_anagrafe(pub[4])
		var rete := _rete()
		if rete and rete.has_method("imposta_stato"):
			rete.imposta_stato("sim/anagrafe", pub[4])
	_t = pub[0]
	_minuto = pub[1]
	_spm = pub[2]
	var visti := {}
	for s in pub[3]:
		var p: Dictionary = _per_id.get(s[0], {})
		if p.is_empty():
			continue
		visti[s[0]] = true
		p["piano"] = s[1]
		p["x"] = s[2]
		p["y"] = s[3]
		p["dir"] = s[4]
		p["andatura"] = s[5]
		p["posa"] = s[6]
		p["visibile"] = s[7]
		p["attivita"] = s[8]
		p["collegamento"] = s[9]
		p["progresso"] = s[10]
		p["piano_da"] = s[11]
		p["piano_a"] = s[12]
		p["categoria"] = s[13]
		p["pila"] = s[14]
		p["oggetto"] = s[15]
		p["oggetto_stato"] = s[16]
		p["trattenuto"] = s[17]
	_scorte_viste = _scorte_da(pub[5])
	for p in persone:
		if not visti.has(p["id"]):
			p["visibile"] = false
	aggiornato.emit()


## Costruisce persone da un'anagrafe (server e client): tiene le voci che ci sono già, aggiunge le nuove, toglie le altre.
func _imposta_anagrafe(anag: Array) -> void:
	var nuove: Array[Dictionary] = []
	var per_id := {}
	_anagrafe.clear()
	for e in anag:
		var id := int(e["id"])
		_anagrafe[id] = e
		var p: Dictionary = _per_id.get(id, {})
		if p.is_empty():
			p = {"id": id, "piano": "pt", "x": 0.0, "y": 0.0, "dir": 0.0, "andatura": 0, "posa": "fermo", "visibile": false,
				"attivita": "", "collegamento": "", "progresso": 0.0, "piano_da": "", "piano_a": "", "oggetto": "", "oggetto_stato": 0}
		p["codice"] = e["codice"]
		p["tipo"] = e["tipo"]
		p["nome"] = e["nome"]
		p["ruolo"] = e.get("ruolo", "")
		p["aspetto"] = e.get("aspetto", "")
		nuove.append(p)
		per_id[id] = p
	persone = nuove
	_per_id = per_id
	anagrafe_cambiata.emit()


func persona(codice: String) -> Dictionary:
	for p in persone:
		if p["codice"] == codice:
			return p
	return {}


func persona_id(id: int) -> Dictionary:
	return _per_id.get(id, {})


func persona_da_codice(codice: String) -> int:
	return int(persona(codice).get("id", -1))


# ================================================================================================ rete

func anagrafe() -> Array:
	var out := []
	for p in persone:
		out.append(_anagrafe.get(p["id"], {}))
	return out


func applica_anagrafe(a: Array) -> void:
	_imposta_anagrafe(a)


func istantanea() -> PackedByteArray:
	var stato := []
	for p in persone:
		stato.append(p)
	var scorte := []
	for nome in SimOggetti.SCORTE:
		scorte.append(_scorte_viste.get(nome, 0))
	return SimIstantanea.codifica(_t, _minuto, _spm, stato, _collegamenti, scorte)


func applica_istantanea(b: PackedByteArray) -> void:
	var d := SimIstantanea.decodifica(b, _collegamenti)
	if d.is_empty():
		return
	_t = d["t"]
	_minuto = d["minuto"]
	_spm = d["spm"]
	_minuto_ricevuto_a = Time.get_ticks_msec() / 1000.0
	_scorte_viste = _scorte_da(d["scorte"])
	var visti := {}
	for s in d["persone"]:
		var p: Dictionary = _per_id.get(int(s["id"]), {})
		if p.is_empty():
			continue
		visti[p["id"]] = true
		for k in s:
			p[k] = s[k]
	for p in persone:
		if not visti.has(p["id"]):
			p["visibile"] = false
	aggiornato.emit()


## Le scorte che si vedono nel mondo, dall'ultima pubblicazione (server) o istantanea (client): SimOggetti.SCORTE.
func scorte_viste() -> Dictionary:
	return _scorte_viste


static func _scorte_da(valori: Array) -> Dictionary:
	var out := {}
	for i in mini(valori.size(), SimOggetti.SCORTE.size()):
		out[SimOggetti.SCORTE[i]] = int(valori[i])
	return out


func _su_stato_cambiato(chiave: String, valore: Variant) -> void:
	if chiave == "sim/anagrafe" and not _sono_server() and valore is Array:
		applica_anagrafe(valore)


# ================================================================================================ aspetto

static var _modelli: PackedStringArray = []


## I nomi dei modelli in res://modelli/personaggi/ (senza estensione).
static func modelli() -> PackedStringArray:
	if _modelli.is_empty():
		var nomi := {}
		var cartella := "res://modelli/personaggi/"
		var file := DirAccess.get_files_at(cartella) if DirAccess.dir_exists_absolute(cartella) else PackedStringArray()
		for f in file:
			var n := f.trim_suffix(".remap").trim_suffix(".import")
			if n.ends_with(".glb") or n.ends_with(".tscn") or n.ends_with(".scn"):
				nomi[n.get_basename()] = true
		var l := PackedStringArray(nomi.keys())
		l.sort()
		_modelli = l if not l.is_empty() else PackedStringArray(["-"])
	return _modelli


static func _con_prefisso(prefisso: String) -> PackedStringArray:
	var out := PackedStringArray()
	for n in modelli():
		if n.begins_with(prefisso):
			out.append(n)
	return out


## Gli abiti delle comparse dei detenuti (M4_Detenuto_NN) secondo il lavoro: il cuoco in bianco col cappello, il
## lavapiatti col grembiule, la divisa da lavoro per chi lavora in lavanderia, in officina, alle pulizie e allo scarico;
## gli altri (spesino, bibliotecario, chi non lavora) con i vestiti propri. Così chi si vede vestito da cuoco è un cuoco
## (prima il modello si sceglieva a caso fra tutti e dodici: un detenuto qualsiasi in biblioteca sembrava un cuoco che
## non lavorava).
const ABITI_DETENUTI := {
	"cuoco": ["M4_Detenuto_10"],
	"lavapiatti": ["M4_Detenuto_11"],
	"lavanderia": ["M4_Detenuto_08", "M4_Detenuto_09"],
	"officina": ["M4_Detenuto_08", "M4_Detenuto_09"],
	"pulizie": ["M4_Detenuto_08", "M4_Detenuto_09"],
	"scaricatore": ["M4_Detenuto_08", "M4_Detenuto_09"],
	"": ["M4_Detenuto_01", "M4_Detenuto_02", "M4_Detenuto_03", "M4_Detenuto_04", "M4_Detenuto_05", "M4_Detenuto_06",
		"M4_Detenuto_07", "M4_Detenuto_12"],
}


## Sceglie il modello di una persona, sempre lo stesso per lo stesso codice: le comparse M4_Detenuto_NN (con gli abiti
## del lavoro, ABITI_DETENUTI) e quelle degli agenti (aspetti.gd, AGENTI: M5_Agente_NN, M2_AgenteGiovane,
## M2_AgenteDonna) se ci sono in res://modelli/personaggi/, altrimenti i modelli che ci sono oggi (M1, M2, M3).
static func scegli_aspetto(a: SimPersona) -> String:
	if a.dati.get("aspetto", "") != "":
		return a.dati["aspetto"]
	var n := absi(hash(a.codice))
	match a.tipo:
		"detenuto":
			var lav := str(a.dati.get("lavoro", "")) if a.dati.get("lavoro") else ""
			var abiti := PackedStringArray(Array(ABITI_DETENUTI.get(lav, ABITI_DETENUTI[""])).filter(func(x: String) -> bool: return x in modelli()))
			if not abiti.is_empty():
				return abiti[n % abiti.size()]
			var c := _con_prefisso("M4_Detenuto_")
			if not c.is_empty():
				return c[n % c.size()]
			var colori := ["Rosso", "Giallo", "Azzurro", "Verde"]
			var abito := "Cuoco" if str(a.dati.get("lavoro", "")) in ["cuoco", "lavapiatti"] else ("Lavorante" if a.dati.get("lavoro") else "Propri")
			return "M1_%s_%s" % [colori[n % 4], abito]
		"agente":
			# le comparse di aspetti.gd (M5_Agente_NN e le varianti di M2), quelle che ci sono
			var c := PackedStringArray(Array(_Aspetti.AGENTI).filter(func(x: String) -> bool: return x in modelli()))
			if not c.is_empty():
				return c[n % c.size()]
			return "M2_Agente"
		"visitatore":
			return "M3_Visitatrice" if a.nome.begins_with("Sig.ra") else "M3_Impiegato"
	return "M3_Impiegato"


# ================================================================================================ regia

func _p(id: int) -> SimPersona:
	return motore.persona_id(id) if motore else null


func rumore(piano: String, x: float, y: float, tipo: String = "lattina") -> Dictionary:
	if motore == null:
		return {}
	_blocca()
	var ev := motore.rumore(piano, x, y, tipo)
	var ids := []
	for c in ev["sentito"]:
		var a := motore.persona_codice(c)
		if a:
			ids.append(a.idn)
	_sblocca()
	_raccogli()
	return {"nome": ev["nome"], "sentito": ids}


func aggiungi_persona(def: Dictionary) -> int:
	if motore == null:
		return -1
	_blocca()
	var tipo: String = def.get("tipo", "civile")
	var codice: String = def.get("codice", "")
	if codice == "":
		codice = "X%d" % (motore._idn + 1)
	var dati := def.duplicate(true)
	if not dati.has("base"):
		dati["base"] = {"tipo": "resta"}
	var prof: String = def.get("profilo", "detenuto" if tipo == "detenuto" else ("visitatore" if tipo == "visitatore" else "agente"))
	var a := motore.nuova_persona({"tipo": tipo, "profilo": prof, "codice": codice, "nome": def.get("nome", codice), "dati": dati,
		"piano": def.get("piano", "pt"), "x": float(def.get("x", 0.0)), "y": float(def.get("y", 0.0))})
	a.ruolo = def.get("ruolo", "")
	a.dir = SimMotore.rad(float(def.get("dir", 0.0)))
	if tipo == "detenuto" and def.has("cella"):
		for c in motore.R["celle"]:
			if c["id"] == def["cella"]:
				a.cella = c
		a.turno = def.get("turno", "A")
		var lav = def.get("lavoro")
		a.mansione = motore.R["mansioni"][lav] if lav else {}
	a.aspetto = scegli_aspetto(a)
	if tipo == "visitatore" or (tipo == "detenuto" and a.cella.is_empty()):
		motore.installa(a, {"chiave": "resta", "nome": "Resta dov'è", "crea": func(): return SimComportamenti.Resta.new({})})
	else:
		motore.installa(a, motore.attesa(a))
	_sblocca()
	return a.idn


func togli_persona(id: int) -> void:
	_blocca()
	var a := _p(id)
	if a:
		for b in a.stack:
			b.termina(motore, a)
		a.stack.clear()
		motore.rimuovi(a)
	_sblocca()


func ordina(id: int, passi: Array, priorita: int = 5, etichetta: String = "ordine") -> bool:
	_blocca()
	var a := _p(id)
	if a == null or a.via:
		_sblocca()
		return false
	var b := SimLivello.new(SimComportamenti.Ordine.new(passi.duplicate(true)))
	b.nome = "ordine"
	b.etichetta = etichetta
	b.chiave = "ordine:" + etichetta
	b.prio = priorita
	b.reagisce = false
	b.ordine = true
	motore.ordina(a, b)
	_sblocca()
	return true


func annulla_ordine(id: int, etichetta: String = "") -> bool:
	_blocca()
	var a := _p(id)
	var ok := a != null and motore.annulla(a, etichetta)
	_sblocca()
	_raccogli()
	return ok


## La persona da un id scritto come testo: l'id intero di Sim.persone ("12") o il codice ("A8"). Con _mx tenuto.
func _p_testo(id_persona: String) -> SimPersona:
	if motore == null:
		return null
	if id_persona.is_valid_int():
		return motore.persona_id(int(id_persona))
	return motore.persona_codice(id_persona)


## Contratto in testa al file («TRATTENERE»): ferma la persona dov'è, girata verso `verso`, per `secondi`.
func trattieni(id_persona: String, verso: Vector2, secondi: float) -> bool:
	if motore == null or not _sono_server():
		return false
	_blocca()
	var ok := motore.trattieni(_p_testo(id_persona), verso.x, verso.y, secondi)
	_sblocca()
	return ok


## La sosta di trattieni finisce subito: la persona si rigira com'era e riprende da dove era.
func rilascia(id_persona: String) -> void:
	if motore == null:
		return
	_blocca()
	motore.rilascia(_p_testo(id_persona))
	_sblocca()


## "" se la persona si può trattenere adesso, se no il motivo (vedi «TRATTENERE»).
func impegno(id_persona: String) -> String:
	if motore == null:
		return "assente"
	_blocca()
	var a := _p_testo(id_persona)
	var m := motore.impegno(a) if a else "assente"
	_sblocca()
	return m


func linea_libera(piano: String, x1: float, y1: float, x2: float, y2: float) -> bool:
	if motore == null:
		return true
	var g := motore.G.gid(piano, "vista")
	if g < 0:
		return true
	return SimGriglie._visibile(motore.G.griglie[g], x1, y1, x2, y2)


func vede(id: int, piano: String, x: float, y: float) -> bool:
	var p := persona_id(id)
	if p.is_empty() or not p["visibile"] or p["piano"] != piano or p["posa"] in ["a_terra", "portato", "sdraiato"]:
		return false
	if p["collegamento"] != "":
		return false
	var dx: float = x - p["x"]
	var dy: float = y - p["y"]
	var d := sqrt(dx * dx + dy * dy)
	if d > VISTA_METRI:
		return false
	if d > 1.5:
		var ang := rad_to_deg(atan2(dy, dx))
		var diff := absf(wrapf(ang - float(p["dir"]), -180.0, 180.0))
		if diff > VISTA_GRADI / 2.0:
			return false
	return linea_libera(piano, p["x"], p["y"], x, y)


func percorso(piano: String, x1: float, y1: float, piano2: String, x2: float, y2: float, profilo: String = "agente") -> Array:
	if motore == null:
		return []
	_blocca()
	var a := SimPersona.new()
	a.profilo = profilo
	a.piano = piano
	a.x = x1
	a.y = y1
	var r := motore.pianifica(a, {"piano": piano2, "x": x2, "y": y2})
	_sblocca()
	var out := []
	if r == null:
		return out
	for l in r.legs:
		if l.tipo == "c":
			for k in range(0, l.pts.size(), 2):
				out.append({"piano": l.piano, "x": l.pts[k], "y": l.pts[k + 1]})
		else:
			var e: Array = l.link["piani"][l.a]
			out.append({"piano": l.a, "x": e[0], "y": e[1], "collegamento": l.link["id"]})
	return out


func chiudi_passaggio(piano: String, x: float, y: float, w: float, h: float, chiuso: bool, profili: Array = PROFILI_CAMMINO) -> void:
	if motore == null:
		return
	_blocca()
	motore.chiudi_passaggio(piano, x, y, w, h, chiuso, profili)
	_sblocca()


## Come chiudi_passaggio, per una porta di Edificio: id "<piano>:<indice in aperture>".
func chiudi_porta(id_porta: String, chiusa: bool, profili: Array = PROFILI_CAMMINO) -> void:
	var parti := id_porta.split(":")
	if parti.size() != 2 or motore == null:
		return
	var ap: Array = motore.piante["piani"].get(parti[0], {}).get("aperture", [])
	var i := int(parti[1])
	if i < 0 or i >= ap.size():
		return
	var r := SimGriglie.rett_apertura(ap[i])
	chiudi_passaggio(parti[0], r[0], r[1], r[2], r[3], chiusa, profili)


func stendi(id: int, secondi: float = 0.0) -> void:
	_blocca()
	var a := _p(id)
	if a:
		var b := SimLivello.new(SimComportamenti.Steso.new(secondi))
		b.nome = "steso"
		b.etichetta = "a terra"
		b.chiave = "steso"
		b.prio = 9
		b.reagisce = false
		motore.ordina(a, b)
	_sblocca()


func rialza(id: int) -> void:
	_blocca()
	var a := _p(id)
	if a:
		for b in a.stack:
			if b.nome == "steso":
				for c in b.chiamate:
					if c is SimComportamenti.Steso:
						c.finito = true
		for b in a.ordini_in_attesa.duplicate():
			if b.nome == "steso":
				a.ordini_in_attesa.erase(b)
	_sblocca()


func imposta_orario(id: int, orario: Array) -> void:
	_blocca()
	var a := _p(id)
	if a:
		if not a.dati.has("_orario_originale"):
			a.dati["_orario_originale"] = a.dati.get("orario", []).duplicate(true)
		a.dati["orario"] = orario.duplicate(true)
	_sblocca()


func aggiungi_orario(id: int, voce: Dictionary) -> void:
	_blocca()
	var a := _p(id)
	var o: Array = a.dati.get("orario", []).duplicate(true) if a else []
	_sblocca()
	if a:
		o.push_front(voce.duplicate(true))
		imposta_orario(id, o)


func ripristina_orario(id: int) -> void:
	_blocca()
	var a := _p(id)
	if a and a.dati.has("_orario_originale"):
		a.dati["orario"] = a.dati["_orario_originale"]
		a.dati.erase("_orario_originale")
	_sblocca()


func scorta(nome: String) -> float:
	if motore == null:
		return 0.0
	_blocca()
	var v := float(motore.scorte.get(nome, 0))
	_sblocca()
	return v


func imposta_scorta(nome: String, valore: float) -> void:
	if motore == null:
		return
	_blocca()
	motore.scorte[nome] = valore
	_sblocca()


func descrivi(id: int) -> Dictionary:
	_blocca()
	var a := _p(id)
	var d := motore.descrivi(a) if a else {}
	_sblocca()
	return d


# ------------------------------------------------------------------------- (aggiunta) le ronde per la lavagna dei turni
## Solo server, per la lavagna dei turni (src/gioco/lavagna.gd): le pattuglie (agenti con «pattuglia») come sono adesso,
## una copia dei dati, letta sotto il lucchetto. Per ognuna { id, codice, nome, piano, x, y, luogo (il nome del posto
## dove sta), base: il compito di base,
## orario: le voci dell'orario (copie), chiave: la routine di adesso ("ronda:celle_pt", "pausa:pausa", "posto:…"),
## percorso: quello della ronda di adesso ("" se non è una ronda), tappa: la tappa verso cui va (o che ha appena fatto,
## durante gli affacci), fase: il passo del giro (1–2 verso la tappa e sosta, 3–8 gli affacci dopo la tappa), affaccio:
## la porta in cui guarda ("" se no), affaccio_n: quale degli affacci dopo la tappa (nelle fasi 4–8), cima: il nome
## del comportamento in cima alla pila ("indagine", "ordine",
## "curiosita"…; "" se in cima c'è la routine), etichetta della cima, reagisce: la routine di adesso reagisce ai
## rumori (la conta e i posti fissi no), trattenuto: true se è fermo a parlare, visibile, resto_s: i secondi che gli
## mancano alla fine della strada che sta facendo (-1 se è fermo) }.
## In più, una volta: { percorsi: { id: { nome, tappe, affacci } } } dei giri della variante, e le fasce dell'orario,
## nella voce con codice "" in fondo alla lista.
func ronde() -> Array:
	var out := []
	if motore == null:
		return out
	_blocca()
	for a in motore.agenti:
		if a.tipo != "agente" or not a.dati.get("pattuglia", false):
			continue
		var b := a.base()
		var top := a.top()
		var v := {"id": a.idn, "codice": a.codice, "nome": a.nome, "piano": a.piano, "x": a.x, "y": a.y,
			"luogo": motore.nome_luogo(a.piano, a.x, a.y),
			"base": (a.dati.get("base", {}) as Dictionary).duplicate(true), "orario": (a.dati.get("orario", []) as Array).duplicate(true),
			"chiave": "", "percorso": "", "tappa": -1, "fase": 0, "affaccio": "", "cima": "", "etichetta": "", "reagisce": false,
			"trattenuto": a.trattenuto_fino > motore.t, "visibile": a.visibile and not a.fuori_scena}
		if b != null:
			v["chiave"] = b.chiave
			v["reagisce"] = bool(b.reagisce)
			if b.chiave.begins_with("ronda:"):
				v["percorso"] = b.chiave.substr(6)
				v["tappa"] = b.tappa
				v["affaccio"] = b.affaccio
				if not b.chiamate.is_empty() and b.chiamate[0] != null:
					v["fase"] = int(b.chiamate[0].pc)
					var j: Variant = b.chiamate[0].get("j")
					v["affaccio_n"] = int(j) if j != null else 0
		if top != null and top != b:
			v["cima"] = top.nome
			v["etichetta"] = top.etichetta
		v["resto_s"] = _resto_strada(a)
		out.append(v)
	var percorsi := {}
	for id in motore.R.get("percorsi", {}):
		var p: Dictionary = motore.R["percorsi"][id]
		percorsi[id] = {"nome": String(p.get("nome", id)), "tappe": (p.get("tappe", []) as Array).duplicate(true),
			"affacci": (p.get("affacci", []) as Array).duplicate(true)}
	var luoghi := {}
	for id in percorsi:
		for f in percorsi[id]["affacci"]:
			luoghi[String(f["porta"])] = motore.nome_luogo(f["piano"], float(f["soglia"][0]) + 0.8 * cos(deg_to_rad(float(f["dir"]))),
				float(f["soglia"][1]) + 0.8 * sin(deg_to_rad(float(f["dir"]))))
	out.append({"codice": "", "percorsi": percorsi, "fasce": (motore.R.get("fasce", []) as Array).duplicate(true),
		"velocita": float(motore.R.get("velocita", {}).get("ronda", 1.1)), "luoghi": luoghi})
	_sblocca()
	return out


## I secondi che mancano alla fine della strada che la persona sta facendo (alla sua velocità, scale comprese);
## -1 se non sta andando da nessuna parte. Con _mx tenuto.
func _resto_strada(a: SimPersona) -> float:
	var r := a.route
	if r == null or r.i >= r.legs.size() or a.vel <= 0.0:
		return -1.0
	var metri := 0.0
	var secondi := 0.0
	var px := a.x
	var py := a.y
	for li in range(r.i, r.legs.size()):
		var l := r.legs[li]
		if l.tipo == "l":
			secondi += a.transito_t if li == r.i and a.transito != null else l.tempo
			var e: Array = l.link["piani"][l.a]
			px = float(e[0])
			py = float(e[1])
			continue
		for kk in range(r.k if li == r.i else 1, l.pts.size() / 2):
			metri += SimMat.ipot(l.pts[kk * 2] - px, l.pts[kk * 2 + 1] - py)
			px = l.pts[kk * 2]
			py = l.pts[kk * 2 + 1]
	return secondi + metri / a.vel
