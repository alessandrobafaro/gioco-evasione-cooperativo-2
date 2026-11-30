extends RefCounted
## Apre e chiude la porta UDP sul router di casa con UPnP, in un thread a parte: la ricerca del router può durare
## qualche secondo e il gioco non deve fermarsi. Le operazioni si fanno una dopo l'altra, nell'ordine in cui arrivano
## (apri, chiudi, apri di nuovo…), così una chiusura vecchia non toglie mai una mappatura nuova.
##
## L'esito di ogni operazione arriva sul thread principale chiamando `risposta` (con call_deferred) con un Dictionary:
##   { op: "apri"|"chiudi", gen, porta, ok: bool, errore: "" | "nessun_router" | "mappatura" | "rimozione",
##     codice: int (UPNP.UPNPResult), indirizzo_pubblico: String, indirizzo_locale: String, durata: int (secondi, 0 = senza scadenza) }
##
## NON PROVATO con un router vero (la macchina di sviluppo non ne ha): il codice segue la documentazione di UPNP e
## UPNPDevice di Godot 4.7 e ogni passo che fallisce produce un esito leggibile invece di bloccare.

const DESCRIZIONE := "Evasione (gioco)"
const ATTESA_RICERCA := 2500          # millisecondi per la ricerca del router (SSDP)
const DURATA_DI_RISERVA := 7200       # se il router non accetta mappature senza scadenza

var _risposta: Callable
var _thread: Thread
var _mutex := Mutex.new()
var _semaforo := Semaphore.new()
var _coda: Array = []
var _fine := false

# usati solo dentro il thread
var _upnp: UPNP = null
var _porta_aperta := 0


func _init(risposta: Callable) -> void:
	_risposta = risposta


## Chiede al router di inoltrare a questo computer la porta UDP `porta` (la stessa fuori e dentro).
func apri(porta: int, generazione: int) -> void:
	_accoda({"op": "apri", "porta": porta, "gen": generazione})


## Toglie la mappatura, se l'aveva messa questo programma.
func chiudi(porta: int, generazione: int) -> void:
	_accoda({"op": "chiudi", "porta": porta, "gen": generazione})


## Finisce le operazioni in coda (compresa la chiusura) e ferma il thread. Si chiama all'uscita dal gioco.
func termina() -> void:
	if _thread == null:
		return
	_mutex.lock()
	_fine = true
	_mutex.unlock()
	_semaforo.post()
	_thread.wait_to_finish()
	_thread = null


func _accoda(op: Dictionary) -> void:
	_mutex.lock()
	_coda.append(op)
	var da_avviare := _thread == null and not _fine
	_mutex.unlock()
	if da_avviare:
		_thread = Thread.new()
		_thread.start(_ciclo)
	_semaforo.post()


func _ciclo() -> void:
	while true:
		_semaforo.wait()
		_mutex.lock()
		var op: Variant = null if _coda.is_empty() else _coda.pop_front()
		var fine := _fine
		_mutex.unlock()
		if op == null:
			if fine:
				break
			continue
		var esito: Dictionary = _apri(op) if op.op == "apri" else _chiudi(op)
		_risposta.call_deferred(esito)
		if fine:
			_semaforo.post()     # vuota il resto della coda prima di uscire


func _gateway() -> UPNPDevice:
	if _upnp == null:
		_upnp = UPNP.new()
		var r := _upnp.discover(ATTESA_RICERCA, 2, "InternetGatewayDevice")
		if r != UPNP.UPNP_RESULT_SUCCESS:
			_upnp = null
			return null
	var gw := _upnp.get_gateway()
	if gw == null or not gw.is_valid_gateway():
		_upnp = null
		return null
	return gw


func _apri(op: Dictionary) -> Dictionary:
	var esito := {"op": "apri", "gen": op.gen, "porta": op.porta, "ok": false, "errore": "", "codice": 0,
		"indirizzo_pubblico": "", "indirizzo_locale": "", "durata": 0}
	var gw := _gateway()
	if gw == null:
		esito.errore = "nessun_router"
		return esito
	esito.indirizzo_locale = gw.igd_our_addr
	esito.indirizzo_pubblico = gw.query_external_address()
	var r := gw.add_port_mapping(op.porta, op.porta, DESCRIZIONE, "UDP", 0)
	if r != UPNP.UPNP_RESULT_SUCCESS:
		# alcuni router accettano solo mappature con una scadenza: si rinnova da Rete prima che scada
		var r2 := gw.add_port_mapping(op.porta, op.porta, DESCRIZIONE, "UDP", DURATA_DI_RISERVA)
		if r2 == UPNP.UPNP_RESULT_SUCCESS:
			esito.durata = DURATA_DI_RISERVA
			r = r2
	esito.codice = r
	if r != UPNP.UPNP_RESULT_SUCCESS:
		esito.errore = "mappatura"
		return esito
	_porta_aperta = op.porta
	esito.ok = true
	return esito


func _chiudi(op: Dictionary) -> Dictionary:
	var esito := {"op": "chiudi", "gen": op.gen, "porta": op.porta, "ok": true, "errore": "", "codice": 0,
		"indirizzo_pubblico": "", "indirizzo_locale": "", "durata": 0}
	if _porta_aperta != op.porta or _upnp == null:
		return esito          # non l'avevamo aperta noi: niente da togliere
	var gw := _upnp.get_gateway()
	if gw == null:
		esito.ok = false
		esito.errore = "rimozione"
		return esito
	var r := gw.delete_port_mapping(op.porta, "UDP")
	esito.codice = r
	esito.ok = r == UPNP.UPNP_RESULT_SUCCESS
	if not esito.ok:
		esito.errore = "rimozione"
	_porta_aperta = 0
	return esito
