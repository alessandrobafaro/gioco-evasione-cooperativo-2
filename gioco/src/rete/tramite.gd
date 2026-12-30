extends RefCounted
## Tramite: porta la partita dove i router non la lasciano passare. Chi ospita e chi entra si collegano tutti e due, in
## uscita, a un piccolo programma sempre acceso (cartella `tramite/` del repository) con un WebSocket cifrato, che nessun
## router blocca; quello passa i pacchetti dall'uno agli altri.
##
## ENet non ne sa niente e fa tutto come in rete locale: su ogni computer il Tramite gli sta accanto, su 127.0.0.1.
##   chi entra:   ENet ⇄ UDP locale ⇄ Tramite ⇄ WebSocket ⇄ stanza
##   chi ospita:  stanza ⇄ WebSocket ⇄ Tramite ⇄ una porta UDP locale per ogni amico ⇄ ENet in ascolto sulla sua porta
## Così la stessa partita accetta insieme chi arriva dal tramite, chi è nella rete di casa e chi usa una VPN.
##
## Lavora in un thread suo: mentre il gioco carica una scena la connessione resta viva. I pacchetti si raccolgono per
## RACCOLTA_MS e partono insieme (il piano gratuito conta i messaggi, non i byte). Se la linea non sta dietro, quelli in
## più si buttano come farebbe internet: ENet rispedisce i pacchetti affidabili.
##
## Le novità arrivano sul thread principale chiamando `risposta` (con call_deferred) con un Dictionary { gen, fase, ... }:
##   "aperto"      chi ospita: { codice }; chi entra: { porta } a cui ENet si deve collegare, su 127.0.0.1
##   "interrotto"  la linea è caduta e ci si riprova          "ripreso"  è tornata
##   "fallito"     non si è mai aperto: { motivo }            "chiuso"   era aperto e non lo è più: { motivo }
## Formato dei messaggi e codici di chiusura: in testa a tramite/src/tramite.js. Se cambia una cosa qui, cambia anche lì.

const CodicePartita := preload("res://src/rete/codice_partita.gd")

const RACCOLTA_MS := 40
const PAUSA_MS := 3                    # fra un giro e l'altro del thread
const ATTESA_COLLEGAMENTO := 8000      # ms per ogni tentativo
const TENTATIVI := 2                   # prima di dire «fallito»
const RIPROVA_PER := 30000             # ms: dopo tanto senza riuscire a riprendere la linea si lascia perdere
const CODA_MAX := 256 * 1024           # byte in attesa di partire oltre i quali i pacchetti nuovi si buttano
const CODA_LOCALE := 256 * 1024        # byte per i pacchetti di ENet che aspettano di essere raccolti
const MESSAGGIO_MAX := 60 * 1024

const SOSTITUITO := 4000
const OSPITE_USCITO := 4001
const PIENA := 4003
const NESSUNA_PARTITA := 4004
const CODICE_USATO := 4009

var _url := ""
var _ospite := false
var _codice := ""
var _porta := 0                        # chi ospita: dove ascolta ENet
var _chiave := ""
var _gen := 0
var _risposta: Callable
var _thread := Thread.new()
var _mutex := Mutex.new()
var _fine := false

# usati solo dentro il thread
var _ws: WebSocketPeer
var _amici: Dictionary = {}            # chi ospita: numero → PacketPeerUDP verso ENet
var _locale: PacketPeerUDP             # chi entra: dove parla ENet
var _enet_porta := 0                   # chi entra: da che porta parla ENet
var _fuori := PackedByteArray()        # pezzi che aspettano di partire
var _ultima_spedizione := 0


func _init(risposta: Callable) -> void:
	_risposta = risposta


## Apre una stanza per la partita in ascolto su `porta`. Il codice da dettare arriva con "aperto".
func ospita(url: String, porta: int, generazione: int) -> void:
	_ospite = true
	_porta = porta
	_parti(url, "", generazione)


## Entra nella stanza `codice` (sei simboli, senza trattini).
func entra(url: String, codice: String, generazione: int) -> void:
	_ospite = false
	_parti(url, codice, generazione)


## Chiede di chiudere e torna subito. Prima di buttare l'oggetto si aspetta `finito()` e si chiama `termina()`.
func chiudi() -> void:
	_mutex.lock()
	_fine = true
	_mutex.unlock()


func finito() -> bool:
	return not _thread.is_alive()


## Aspetta la fine del thread (al più qualche decimo di secondo dopo `chiudi`).
func termina() -> void:
	chiudi()
	if _thread.is_started():
		_thread.wait_to_finish()


## L'indirizzo scritto da una persona ("https://nome.workers.dev/") come lo vuole il WebSocket; "" se non va.
static func pulisci_url(testo: String) -> String:
	var t := testo.strip_edges().trim_suffix("/")
	if t.is_empty():
		return ""
	if t.begins_with("https://"):
		return "wss://" + t.substr(8)
	if t.begins_with("http://"):
		return "ws://" + t.substr(7)
	if t.begins_with("wss://") or t.begins_with("ws://"):
		return t
	return "wss://" + t


func _parti(url: String, codice: String, generazione: int) -> void:
	_url = pulisci_url(url)
	_codice = codice
	_gen = generazione
	_chiave = Crypto.new().generate_random_bytes(16).hex_encode()
	_thread.start(_lavora)


# --- dentro il thread -----------------------------------------------------------------------------------------------

func _lavora() -> void:
	var aperto := false
	var falliti := 0
	var caduta_da := 0
	while not _da_chiudere():
		if _ospite and not aperto:
			_codice = CodicePartita.nuova_stanza()
		var esito := _collega()
		if esito == 0:
			falliti = 0
			if not aperto:
				if not _ospite and not _apri_locale():
					_di("fallito", {"motivo": "Non riesco ad aprire una porta su questo computer."})
					break
				aperto = true
				_di("aperto", {"codice": CodicePartita.stanza_a_gruppi(_codice), "porta": 0 if _ospite else _locale.get_local_port()})
			else:
				_di("ripreso", {})
			esito = _scambia()
			if _da_chiudere():
				break
			caduta_da = Time.get_ticks_msec()
			if not _definitivo(esito):
				_di("interrotto", {})
		if esito == CODICE_USATO and not aperto:
			continue                        # sfortuna: si prende un altro codice
		falliti += 1
		if _definitivo(esito) or (falliti >= TENTATIVI if not aperto else Time.get_ticks_msec() - caduta_da > RIPROVA_PER):
			_di("chiuso" if aperto else "fallito", {"motivo": _motivo(esito)})
			break
		_dormi(1000)
	_saluta()
	for u in _amici.values():
		(u as PacketPeerUDP).close()
	_amici.clear()
	if _locale != null:
		_locale.close()


## Con quali autorità si controlla il certificato del tramite: l'elenco di Mozilla che sta nel gioco (radici.crt), non
## quello del sistema. Windows scarica le radici solo quando gli servono, e su un PC che non le ha ancora il gioco non
## si collegherebbe.
static func _cifratura() -> TLSOptions:
	var radici := load("res://src/rete/radici.crt") as X509Certificate
	return TLSOptions.client(radici)


## Apre il WebSocket e aspetta che la stanza dica «pronto». 0 se è andata, altrimenti il codice di chiusura (-1: niente rete).
func _collega() -> int:
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 20
	_ws.outbound_buffer_size = 1 << 20
	_ws.max_queued_packets = 4096
	_fuori.clear()
	var indirizzo := "%s/stanza/%s?ruolo=%s&chiave=%s" % [_url, _codice, "ospite" if _ospite else "amico", _chiave]
	if _ws.connect_to_url(indirizzo, _cifratura() if indirizzo.begins_with("wss://") else null) != OK:
		return -1
	var scade := Time.get_ticks_msec() + ATTESA_COLLEGAMENTO
	while Time.get_ticks_msec() < scade and not _da_chiudere():
		_ws.poll()
		var codice := _chiusura()
		if codice != 0:
			return codice
		while _ws.get_ready_state() == WebSocketPeer.STATE_OPEN and _ws.get_available_packet_count() > 0:
			var p := _ws.get_packet()
			if _ws.was_string_packet() and p.get_string_from_utf8().contains("\"pronto\""):
				return 0
		OS.delay_msec(PAUSA_MS)
	_ws.close()
	return -1


## Passa i pacchetti nei due sensi finché la connessione regge. Restituisce il codice con cui si è chiusa.
func _scambia() -> int:
	while not _da_chiudere():
		_ws.poll()
		while _ws.get_available_packet_count() > 0:
			var p := _ws.get_packet()
			if _ws.was_string_packet():
				_notizia(p.get_string_from_utf8())
			else:
				_consegna(p)
		var codice := _chiusura()
		if codice != 0:
			return codice
		_raccogli()
		if not _fuori.is_empty() and Time.get_ticks_msec() - _ultima_spedizione >= RACCOLTA_MS:
			_spedisci()
		OS.delay_msec(PAUSA_MS)
	return 0


## 0 se la connessione è aperta o si sta aprendo, altrimenti il codice di chiusura (-1 se è caduta senza dirlo).
func _chiusura() -> int:
	match _ws.get_ready_state():
		WebSocketPeer.STATE_CLOSED:
			return _ws.get_close_code() if _ws.get_close_code() > 0 else -1
		WebSocketPeer.STATE_CLOSING:
			return _ws.get_close_code() if _ws.get_close_code() > 0 else 0
	return 0


## La stanza dice a chi ospita chi c'è.
func _notizia(testo: String) -> void:
	var d: Variant = JSON.parse_string(testo)
	if not _ospite or not d is Dictionary or String(d.get("t", "")) != "entrato":
		return
	var n := int(d.get("n", 0))
	if n < 1 or n > 255 or (_amici.has(n) and not d.get("nuovo", false)):
		return
	# un amico nuovo ha una porta nuova, così ENet non lo confonde con chi aveva lo stesso numero prima
	if _amici.has(n):
		(_amici[n] as PacketPeerUDP).close()
	var u := PacketPeerUDP.new()
	if u.bind(0, "127.0.0.1", CODA_LOCALE) == OK and u.set_dest_address("127.0.0.1", _porta) == OK:
		_amici[n] = u


## Un messaggio della stanza: ogni pezzo va a ENet, dalla porta di chi l'ha mandato.
func _consegna(b: PackedByteArray) -> void:
	var i := 0
	while i + 3 <= b.size():
		var fine := i + 3 + ((b[i + 1] << 8) | b[i + 2])
		if fine > b.size():
			return
		var u: PacketPeerUDP = _amici.get(b[i]) if _ospite else _locale
		if u != null and (_ospite or _enet_porta != 0):
			u.put_packet(b.slice(i + 3, fine))
		i = fine


## Quello che ENet ha spedito da questo computer va in coda per la stanza.
func _raccogli() -> void:
	if _ospite:
		for n in _amici:
			_raccogli_da(_amici[n], n)
	else:
		_raccogli_da(_locale, 0)


func _raccogli_da(u: PacketPeerUDP, n: int) -> void:
	while u.get_available_packet_count() > 0:
		var p := u.get_packet()
		if p.is_empty() or u.get_packet_ip() != "127.0.0.1":
			continue
		if _ospite:
			if u.get_packet_port() != _porta:
				continue
		elif u.get_packet_port() != _enet_porta:
			_enet_porta = u.get_packet_port()
			u.set_dest_address("127.0.0.1", _enet_porta)
		if _fuori.size() + p.size() + 3 > MESSAGGIO_MAX:
			_spedisci()
		_fuori.append(n)
		_fuori.append(p.size() >> 8)
		_fuori.append(p.size() & 255)
		_fuori.append_array(p)


func _spedisci() -> void:
	_ultima_spedizione = Time.get_ticks_msec()
	if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN and _ws.get_current_outbound_buffered_amount() < CODA_MAX:
		_ws.put_packet(_fuori)
	_fuori.clear()


func _apri_locale() -> bool:
	_locale = PacketPeerUDP.new()
	return _locale.bind(0, "127.0.0.1", CODA_LOCALE) == OK


## Chiude con garbo: gli ultimi pacchetti (il saluto di ENet) e il codice 1000, che per la stanza vuol dire «ho finito».
func _saluta() -> void:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	if not _ospite or not _amici.is_empty():
		_raccogli()
	if not _fuori.is_empty():
		_spedisci()
	_ws.close(1000)
	var scade := Time.get_ticks_msec() + 400
	while _ws.get_ready_state() != WebSocketPeer.STATE_CLOSED and Time.get_ticks_msec() < scade:
		_ws.poll()
		OS.delay_msec(PAUSA_MS)


func _definitivo(codice: int) -> bool:
	return codice in [SOSTITUITO, OSPITE_USCITO, PIENA, NESSUNA_PARTITA]


func _motivo(codice: int) -> String:
	match codice:
		NESSUNA_PARTITA:
			return "Non c'è nessuna partita con il codice %s. Ricontrollalo, e chiedi a chi ospita se ha ancora la partita aperta: il codice cambia ogni volta che ospita." % CodicePartita.stanza_a_gruppi(_codice)
		PIENA:
			return "La partita è piena."
		OSPITE_USCITO:
			return "Chi ospita ha chiuso la partita."
	return "Non riesco a collegarmi al servizio che fa incontrare i giocatori. Controlla che questo computer sia su internet e riprova fra poco."


func _da_chiudere() -> bool:
	_mutex.lock()
	var f := _fine
	_mutex.unlock()
	return f


func _dormi(ms: int) -> void:
	var scade := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < scade and not _da_chiudere():
		OS.delay_msec(20)


func _di(fase: String, altro: Dictionary) -> void:
	if _da_chiudere():
		return
	altro.fase = fase
	altro.gen = _gen
	_risposta.call_deferred(altro)
