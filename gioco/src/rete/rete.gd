extends Node
## Rete — la sessione multigiocatore: chi ospita, chi entra, sala d'attesa, personaggi, stato del mondo condiviso,
## richieste ed eventi, e la spedizione di giocatori e simulazione. Il contratto è in ARCHITETTURA.md («Chi comanda»).
##
## In breve:
## - ENet (UDP) con il multigiocatore di alto livello di Godot. Il server ha id 1: è chi ospita (server e giocatore
##   insieme) oppure un server dedicato senza schermo, che non controlla personaggi:
##       godot --headless --path gioco -- --server [--porta 24565] [--senza-upnp] [--attesa-vuoto 60]
## - All'ingresso il client presenta nome e versione (autenticazione di SceneMultiplayer, prima di diventare un peer):
##   il server rifiuta con un motivo leggibile chi ha un'altra versione o arriva quando ci sono già 4 giocatori.
## - Canali ENet: 0 affidabile e ordinato (sala, stato, richieste, eventi, anagrafe, battiti); 1 non affidabile
##   ordinato per i giocatori (20 al secondo); 2 non affidabile ordinato per le istantanee della simulazione (10 al
##   secondo). La strozzatura di ENet è tenuta piena (vedi _imposta_tempi).
## - Disconnessioni: un client che esce lo dice al server (affidabile); chi ospita e chiude lo dice ai client; chi
##   cade si scopre dal silenzio dei battiti (15 s) o dai tempi limite di ENet (8–20 s), quello che arriva prima.
## - I client non si parlano fra loro (server_relay spento): tutto passa dal server, che controlla ciò che arriva.
## - Via internet si passa dal tramite (tramite.gd): chi ospita apre lì una stanza e ne riceve il codice da dettare, che
##   vale da qualunque rete. Il suo indirizzo è nelle impostazioni del progetto, IMPOSTAZIONE_TRAMITE (o --tramite URL).
##   ENet resta com'è: parla con il tramite su 127.0.0.1. Nella rete di casa e con una VPN si entra anche senza.
## - Se il tramite non c'è o non risponde, chi ospita prova ad aprire la porta sul router con UPnP (in un thread).
## - Senza una sessione aperta Rete fa da server locale con un solo giocatore (id 1), come il vecchio segnaposto:
##   le prove degli altri moduli funzionano senza rete.

signal giocatore_entrato(id: int)
signal giocatore_uscito(id: int)
signal personaggi_cambiati()                       # è cambiato chi controlla A, B, C, D
signal partita_iniziata()                          # la scena di gioco è pronta e la partita è in corso su questo computer
signal connessione_fallita(motivo: String)         # entra/ospita non è riuscito (motivo da mostrare così com'è)
signal stato_cambiato(chiave: String, valore: Variant)
signal richiesta(peer: int, azione: StringName, argomenti: Dictionary)   # solo sul server
signal evento(nome: StringName, argomenti: Dictionary)                  # su tutti
# in più rispetto al contratto
signal entrato()                                   # client: il server mi ha accettato e ho ricevuto tutto lo stato
signal sessione_finita(motivo: String)             # la sessione si è chiusa da sola (server caduto o chiuso)
signal sala_cambiata()                             # giocatori, personaggi, capo o partita in corso: da ridisegnare
signal upnp_cambiato()                             # nuovo esito del tramite o dell'apertura della porta (`tramite`, `upnp`)

const CodicePartita := preload("res://src/rete/codice_partita.gd")
const ValoriRete := preload("res://src/rete/valori_rete.gd")
const PortaUpnp := preload("res://src/rete/porta_upnp.gd")
const Tramite := preload("res://src/rete/tramite.gd")

const IMPOSTAZIONE_TRAMITE := "evasione/rete/tramite"

const PORTA := 24565
const PERSONAGGI: Array[String] = ["A", "B", "C", "D"]
const LAVORI := {"A": "Lavanderia", "B": "Lavanderia", "C": "Officina", "D": "Pulizie"}
const MAX_GIOCATORI := 4
const PROTOCOLLO := 1                   # si alza quando cambia il modo di parlarsi in rete
const SCENA_PARTITA := "res://scene/partita.tscn"
const SCENA_MENU := "res://scene/principale.tscn"
const FREQUENZA_GIOCATORI := 20         # stati dei giocatori al secondo
const FREQUENZA_SIM := 10               # istantanee della simulazione al secondo
const CANALI := 3                       # canali ENet in uso (0 affidabile, 1 giocatori, 2 simulazione)
const POSTI_ENET := MAX_GIOCATORI + 4   # connessioni accettate da ENet: le eccedenti ricevono il motivo del rifiuto
const ATTESA_INGRESSO := 12.0           # secondi per risolvere il nome, collegarsi ed essere accettati
const ATTESA_INGRESSO_TRAMITE := 25.0  # lo stesso passando dal tramite, che va raggiunto prima
const ATTESA_AUTENTICAZIONE := 8.0
const ENET_TIMEOUT_MIN := 8000          # ms: sotto questo tempo un peer che non risponde non si dà per perso (un
                                        # computer lento può fermarsi qualche secondo mentre carica la partita)
const ENET_TIMEOUT_MAX := 20000         # ms: oltre questo tempo un peer che non risponde si dà per perso
const BATTITO := 0.5                    # secondi fra un «ci sono» e l'altro, nei due sensi (anche in sala d'attesa)
const SILENZIO_MAX := 15.0              # secondi senza battiti dopo i quali l'altro si dà per perso: con molta perdita
                                        # di pacchetti ENet da solo può metterci di più, per come ritenta
const SILENZIO_CARICAMENTO := 90.0      # lo stesso, sul server, per chi sta ancora caricando la partita (non ha detto
                                        # «sono pronto»): un computer lento ci mette anche mezzo minuto e intanto non
                                        # manda battiti; se è caduto davvero se ne accorge ENet (ENET_TIMEOUT_MAX)

enum Modo { NESSUNO, OSPITE, DEDICATO, CLIENT }

var giocatori: Dictionary = {}          # peer id → { "nome": String }
var controllori: Dictionary = {"A": 0, "B": 0, "C": 0, "D": 0}   # personaggio → peer id (0 = libero)
var stato: Dictionary = {}              # stato del mondo replicato: chiave → valore. Non modificarlo a mano: imposta_stato

var modo: Modo = Modo.NESSUNO
var partita_in_corso := false
var capo := 0                           # chi può premere «Inizia»: chi ospita, o il primo entrato in un server dedicato
var seme := 0                           # seme della simulazione di questa partita
var usa_upnp := true                    # via internet senza che glielo si dica: tramite e UPnP. Le prove lo spengono;
                                        # il server dedicato con --senza-upnp
var attesa_dedicato_vuoto := 60.0       # server dedicato senza giocatori a partita iniziata: dopo tanti secondi torna
                                        # in sala d'attesa (--attesa-vuoto N)
## Esito dell'apertura della porta, per chi ospita: { fase: "spento"|"in_corso"|"aperta"|"nat_doppio"|"fallita",
## messaggio: String, indirizzo_pubblico: String, indirizzo_locale: String }
var upnp: Dictionary = {}
## Il tramite: { fase: "spento"|"in_corso"|"aperto"|"interrotto"|"fallito", codice: String, messaggio: String }
var tramite: Dictionary = {}
var messaggio_menu := ""                # perché si è tornati al menu: lo mostra il menu e poi lo azzera
var porta_attiva := 0
var indirizzo_server := ""              # client: a chi mi sono collegato (come l'ho scritto o come l'ha dato il codice)

var _mio_nome := ""
var _entrato := false                   # client: accettato e con lo stato in mano
var _scadenza_ingresso := 0             # ms (Time.get_ticks_msec) oltre i quali il tentativo di ingresso è fallito
var _risoluzione := -1                  # richiesta in corso a IP per tradurre un nome in indirizzo
var _motivo_chiusura := ""              # client: il motivo che il server ha mandato prima di chiudere
var _in_ingresso: Dictionary = {}       # server: peer accettati ma non ancora connessi → nome
var _ordine: Array[int] = []            # server: ordine di arrivo dei giocatori (per il capo)
var _pronti: Dictionary = {}            # server: peer che hanno la scena di gioco pronta → ricevono giocatori e istantanee
var _ultimi_stati: Dictionary = {}      # server: ultimo stato_rete() di ogni personaggio
var _nodo_giocatori: Node = null        # il nodo Giocatori della partita (giocatori_rete.gd), se c'è
var _in_partita := false                # questo computer ha la scena di gioco caricata per la partita in corso
var _sincronizzato := false             # client: ha ricevuto dal server dove sono i personaggi (dopo _sono_pronto)
var _porta_upnp: RefCounted = null      # PortaUpnp, creato alla prima partita ospitata
var _tramite: RefCounted = null         # Tramite della sessione in corso
var _tramiti_in_chiusura: Array = []    # Tramiti che stanno finendo: si buttano quando il loro thread è fermo
var _tramite_saluta: RefCounted = null  # Tramite che resta acceso finché _peer_in_chiusura non ha salutato
var _generazione := 0                   # cresce a ogni sessione: scarta le risposte che arrivano tardi
var _vuoto_da := -1.0                   # dedicato: da quando (secondi) è senza giocatori a partita iniziata
var _ultimo_respiro := 0                # ms: l'ultima volta che respira() ha servito la connessione
var _peer_in_chiusura: ENetMultiplayerPeer = null   # peer appena chiuso che finisce di salutare
var _esci_dal_gioco := false                         # finestra chiusa: si esce appena finito di salutare
var _chiusura_scade := 0
var _ultimo_dal_server := 0             # client: ms dell'ultimo battito del server
var _ultimo_da: Dictionary = {}         # server: peer → ms del suo ultimo battito
var _prossimo_battito := 0
var _ultimo_process := 0
var _server_dedicato := false           # client: il server a cui sono collegato è dedicato


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_auto_accept_quit(false)        # la chiusura della finestra passa da _notification
	multiplayer.peer_connected.connect(_su_peer_connesso)
	multiplayer.peer_disconnected.connect(_su_peer_disconnesso)
	multiplayer.connected_to_server.connect(_su_connesso_al_server)
	multiplayer.connection_failed.connect(_su_connessione_fallita)
	multiplayer.server_disconnected.connect(_su_server_disconnesso)
	var m := multiplayer as SceneMultiplayer
	m.peer_authenticating.connect(_su_autenticazione)
	m.peer_authentication_failed.connect(_su_autenticazione_fallita)
	get_tree().scene_changed.connect(_su_scena_cambiata)
	var argomenti := _argomenti()
	if argomenti.has("--server"):
		_avvia_da_riga_di_comando.call_deferred(argomenti)


func _exit_tree() -> void:
	esci()
	_finisci_chiusura()
	for t in _tramiti_in_chiusura:
		t.termina()
	_tramiti_in_chiusura.clear()
	if _porta_upnp != null:
		_porta_upnp.termina()
		_porta_upnp = null


## Chiudendo la finestra (o Alt+F4) chi ospita saluta i client prima di uscire: senza, il processo finiva prima che i
## pacchetti partissero e i client se ne accorgevano solo dopo SILENZIO_MAX. Si esce appena i client si sono
## staccati, al più dopo un paio di secondi (vedi _process); se non c'è nessuno da salutare, subito.
func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_WM_CLOSE_REQUEST:
		esci()
		if _peer_in_chiusura != null and is_inside_tree():
			_esci_dal_gioco = true
			if _peer_in_chiusura.host != null:
				_peer_in_chiusura.host.flush()
			get_tree().create_timer(2.5, true, false, true).timeout.connect(get_tree().quit)
		elif is_inside_tree():
			get_tree().quit()


# =====================================================================================================================
# Contratto
# =====================================================================================================================

## Crea la partita su questo computer: server e giocatore insieme. Prova ad aprire la porta con UPnP senza aspettare.
func ospita(nome: String, porta: int = PORTA) -> Error:
	return _apri_server(nome, porta, false)


## Si collega a chi ospita. `indirizzo` può essere un codice partita, un IP (v4 o v6) o un nome, con o senza porta
## (":porta", "[ipv6]:porta"). L'esito arriva con `entrato` oppure `connessione_fallita(motivo)`.
func entra(indirizzo: String, nome: String, porta: int = PORTA) -> Error:
	esci()
	var r := CodicePartita.interpreta(indirizzo, porta)
	if not r.ok:
		messaggio_menu = r.errore
		connessione_fallita.emit.call_deferred(r.errore)
		return ERR_INVALID_PARAMETER
	_mio_nome = _nome_o_predefinito(nome)
	modo = Modo.CLIENT
	_generazione += 1
	if r.has("stanza"):
		return _entra_dal_tramite(r.stanza)
	indirizzo_server = r.host
	porta_attiva = r.porta
	_scadenza_ingresso = Time.get_ticks_msec() + int(ATTESA_INGRESSO * 1000.0)
	_log("Mi collego a %s%s" % [CodicePartita.con_porta(r.host, r.porta), " (dal codice partita)" if r.da_codice else ""])
	if r.host.is_valid_ip_address():
		return _collegati(r.host, r.porta)
	_risoluzione = IP.resolve_hostname_queue_item(r.host, IP.TYPE_ANY)
	if _risoluzione == IP.RESOLVER_INVALID_ID:
		_risoluzione = -1
		_fallisci.call_deferred(_generazione, "Non riesco a cercare l'indirizzo di «%s»." % r.host)
		return ERR_CANT_RESOLVE
	return OK


## Chiude la sessione (se si ospita, la chiude per tutti), toglie la porta dal router e azzera tutto: dopo si può
## ospitare o entrare di nuovo. Non cambia scena (per tornare al menu c'è torna_al_menu).
func esci() -> void:
	if _risoluzione >= 0:
		IP.erase_resolve_item(_risoluzione)
		_risoluzione = -1
	var m := multiplayer as SceneMultiplayer
	var peer := m.multiplayer_peer
	_finisci_chiusura()
	if peer is ENetMultiplayerPeer:
		var remoti := _peer_remoti()
		if _sono_server_di_rete() and not remoti.is_empty():
			# avvisa tutti e stacca ognuno solo dopo che ha ricevuto l'avviso: il vecchio peer resta acceso ancora un
			# poco, fuori dal multigiocatore, finché i client non hanno chiuso (vedi _process)
			var enet := peer as ENetMultiplayerPeer
			for id in remoti:
				_chiusura.rpc_id(id, "Chi ospita ha chiuso la partita.")
				var pp := enet.get_peer(id)
				if pp != null:
					pp.peer_disconnect_later()
			_peer_in_chiusura = enet
			_chiusura_scade = Time.get_ticks_msec() + 1500
		elif modo == Modo.CLIENT and _entrato and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			# dice al server che se ne va (affidabile) e si stacca dopo che il server l'ha ricevuto: se l'ultimo
			# pacchetto si perde il server non deve aspettare il tempo limite per liberare il personaggio
			_me_ne_vado.rpc_id(1)
			var pp := (peer as ENetMultiplayerPeer).get_peer(1)
			if pp != null:
				pp.peer_disconnect_later()
			_peer_in_chiusura = peer as ENetMultiplayerPeer
			_chiusura_scade = Time.get_ticks_msec() + 1500
		else:
			peer.close()
	if (modo == Modo.OSPITE or modo == Modo.DEDICATO) and _porta_upnp != null and upnp.get("fase", "spento") != "spento":
		_porta_upnp.chiudi(porta_attiva, _generazione)
	m.auth_callback = Callable()
	m.multiplayer_peer = OfflineMultiplayerPeer.new()
	if _tramite != null:
		if _peer_in_chiusura != null:
			_tramite_saluta = _tramite
		else:
			_chiudi_tramite(_tramite)
		_tramite = null
	var cera_sessione := modo != Modo.NESSUNO or partita_in_corso
	if cera_sessione:
		_log("Sessione chiusa")
	_azzera()
	if cera_sessione:
		var sim := _sim()
		if sim != null and sim.has_method("ferma"):
			sim.call("ferma")
		sala_cambiata.emit()


func sono_server() -> bool:
	return modo != Modo.CLIENT


func mio_id() -> int:
	if modo == Modo.NESSUNO:
		return 1
	return multiplayer.get_unique_id()


## Il personaggio che controllo, "" se nessuno.
func mio_personaggio() -> String:
	return giocatore_di(mio_id())


## Chiede di controllare `personaggio` ("" per lasciare quello che si ha). Il server lo concede se è libero e libera
## quello che il giocatore aveva prima. Il risultato arriva come `personaggi_cambiati`.
func chiedi_personaggio(personaggio: String) -> void:
	match modo:
		Modo.CLIENT:
			if _entrato:
				_chiedo_personaggio.rpc_id(1, personaggio)
		Modo.DEDICATO:
			push_warning("Rete: il server dedicato non controlla personaggi")
		_:
			_assegna(mio_id(), personaggio)


## Fa partire la partita per tutti: chi ospita (o il capo, su un server dedicato). Chi non ha scelto un personaggio
## ne riceve uno libero.
func inizia_partita() -> void:
	if modo == Modo.CLIENT:
		if _entrato and posso_iniziare():
			_chiedo_inizio.rpc_id(1)
		return
	_avvia_partita()


## SOLO server: cambia un valore dello stato del mondo e lo replica a tutti (affidabile e in ordine), anche a chi entra
## dopo. `null` toglie la chiave. Emette `stato_cambiato` ovunque, ma solo se il valore cambia davvero.
func imposta_stato(chiave: String, valore: Variant) -> void:
	if modo == Modo.CLIENT:
		push_error("Rete.imposta_stato(%s): solo il server cambia lo stato; dal client si usa Rete.chiedi" % chiave)
		return
	if not ValoriRete.chiave_valida(chiave):
		push_error("Rete.imposta_stato: chiave non valida %s" % [chiave])
		return
	if not ValoriRete.semplice(valore, ValoriRete.LIMITE_STATO):
		push_error("Rete.imposta_stato(%s): il valore dev'essere fatto di tipi semplici e non troppo grande" % chiave)
		return
	if not _cambia_stato(chiave, valore):
		return
	for id in _peer_remoti():
		_stato.rpc_id(id, chiave, valore)


## Da chiamare spesso mentre si fa un lavoro lungo che tiene fermo il gioco (la scena della partita si costruisce
## tutta in un fotogramma, per secondi): serve la connessione, cioè conferma i pacchetti arrivati e spedisce quelli in
## coda, senza consegnare niente al gioco (i messaggi arrivati aspettano il prossimo fotogramma).
## Senza, ENet misura come «tempo di andata e ritorno» tutta la durata del caricamento, e da lì calcola dopo quanto
## rispedire un pacchetto perso: una decina di secondi. Bastava un pacchetto perso appena finito di caricare perché un
## giocatore restasse per dieci secondi senza stato (fermo per gli altri, «Sei troppo lontano» a ogni azione).
## Fuori da una sessione non fa niente; non più di una volta ogni RESPIRO_MS.
const RESPIRO_MS := 25
func respira() -> void:
	if modo == Modo.NESSUNO:
		return
	var ora := Time.get_ticks_msec()
	if ora - _ultimo_respiro < RESPIRO_MS:
		return
	_ultimo_respiro = ora
	var p := multiplayer.multiplayer_peer
	# non dentro una chiamata arrivata dalla rete: il pacchetto in lettura è ancora del nodo di rete
	if p is ENetMultiplayerPeer and p.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED and multiplayer.get_remote_sender_id() == 0:
		p.poll()


## Una copia del valore (modificarla non cambia lo stato).
func leggi_stato(chiave: String, predefinito: Variant = null) -> Variant:
	return ValoriRete.copia(stato.get(chiave, predefinito))


## Da qualunque giocatore al server, che emette `richiesta(peer, azione, argomenti)` (anche se chi chiede è il server).
func chiedi(azione: StringName, argomenti: Dictionary = {}) -> void:
	if not ValoriRete.nome_valido(azione) or not ValoriRete.semplice(argomenti, ValoriRete.LIMITE_RICHIESTA):
		push_error("Rete.chiedi(%s): azione o argomenti non validi (solo tipi semplici, non troppo grandi)" % azione)
		return
	if modo == Modo.CLIENT:
		if _entrato:
			_chiedo.rpc_id(1, String(azione), argomenti)
		return
	richiesta.emit(mio_id(), azione, argomenti)


## SOLO server: emette `evento(nome, argomenti)` su tutti i computer, server compreso.
func annuncia(nome: StringName, argomenti: Dictionary = {}) -> void:
	if modo == Modo.CLIENT:
		push_error("Rete.annuncia(%s): solo il server annuncia" % nome)
		return
	if not ValoriRete.nome_valido(nome) or not ValoriRete.semplice(argomenti, ValoriRete.LIMITE_RICHIESTA):
		push_error("Rete.annuncia(%s): nome o argomenti non validi" % nome)
		return
	for id in _peer_remoti():
		_evento.rpc_id(id, String(nome), argomenti)
	evento.emit(nome, argomenti)


# =====================================================================================================================
# Comodità (non nel contratto)
# =====================================================================================================================

## Server dedicato senza schermo: non è un giocatore e non controlla personaggi.
func ospita_dedicato(porta: int = PORTA) -> Error:
	return _apri_server("", porta, true)


## C'è una sessione in rete aperta (server in ascolto, o client accettato dal server).
func in_sessione() -> bool:
	return modo == Modo.OSPITE or modo == Modo.DEDICATO or (modo == Modo.CLIENT and _entrato)


## Client che sta ancora cercando di entrare.
func in_collegamento() -> bool:
	return modo == Modo.CLIENT and not _entrato


func dedicato() -> bool:
	return modo == Modo.DEDICATO or (modo == Modo.CLIENT and _server_dedicato)


## Il personaggio controllato da un peer ("" se nessuno).
func giocatore_di(peer: int) -> String:
	if peer == 0:
		return ""
	for p in PERSONAGGI:
		if controllori.get(p, 0) == peer:
			return p
	return ""


## Il peer che controlla un personaggio (0 se è libero).
func peer_di(personaggio: String) -> int:
	return int(controllori.get(personaggio, 0))


## Il nome di un giocatore ("" se non c'è).
func nome_di(peer: int) -> String:
	return String(giocatori.get(peer, {}).get("nome", ""))


func mio_nome() -> String:
	return _mio_nome


## Il primo personaggio libero, "" se sono tutti presi.
func primo_libero() -> String:
	for p in PERSONAGGI:
		if controllori.get(p, 0) == 0:
			return p
	return ""


## Posso premere «Inizia»: chi ospita, oppure il capo su un server dedicato.
func posso_iniziare() -> bool:
	match modo:
		Modo.OSPITE, Modo.NESSUNO:
			return not partita_in_corso
		Modo.CLIENT:
			return _entrato and not partita_in_corso and capo == mio_id()
	return false


## Client entrato a partita già iniziata: carica la scena di gioco (dopo aver scelto un personaggio, se vuole).
func raggiungi_partita() -> void:
	if modo == Modo.CLIENT and _entrato and partita_in_corso and not _in_partita:
		_carica_partita()


## Chiude la sessione e torna al menu iniziale, dove si vedrà `messaggio`.
func torna_al_menu(messaggio: String = "") -> void:
	esci()
	messaggio_menu = messaggio
	get_tree().change_scene_to_file(SCENA_MENU)


## Tempo di andata e ritorno verso il server, in millisecondi (-1 se non si sa).
func ping_ms() -> int:
	var peer := multiplayer.multiplayer_peer
	if modo == Modo.CLIENT and peer is ENetMultiplayerPeer:
		var p := (peer as ENetMultiplayerPeer).get_peer(1)
		if p != null:
			return int(p.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	return -1


## La versione mostrata e controllata all'ingresso: quella del progetto più quella del protocollo di rete.
func versione() -> String:
	var v := str(ProjectSettings.get_setting("application/config/version", ""))
	return "%s rete %d" % [v if not v.is_empty() else "0", PROTOCOLLO]


## Per chi ospita: come possono entrare gli amici. Una voce per modo, nell'ordine in cui conviene provarli:
## { tipo: "tramite"|"internet"|"lan"|"vpn"|"ipv6", titolo, indirizzo, porta, codice, testo (indirizzo con la porta) }.
func indirizzi_partita() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if modo != Modo.OSPITE and modo != Modo.DEDICATO:
		return out
	if ["aperto", "interrotto"].has(tramite.get("fase", "")):
		out.append({"tipo": "tramite", "titolo": "Da qualunque rete", "indirizzo": "", "porta": porta_attiva,
			"codice": tramite.codice, "testo": ""})
	var pubblico := String(upnp.get("indirizzo_pubblico", ""))
	if upnp.get("fase", "") == "aperta" and not pubblico.is_empty() and not CodicePartita.ipv4_non_pubblico(pubblico):
		out.append(_voce_indirizzo("internet", "Da internet", pubblico))
	# un computer con un indirizzo pubblico suo (per esempio un server in affitto) si raggiunge senza router di mezzo
	var diretto := _indirizzo_pubblico_locale()
	if not diretto.is_empty() and diretto != pubblico:
		out.append(_voce_indirizzo("internet", "Da internet (indirizzo di questo computer)", diretto))
	var lan := _indirizzo_lan()
	if not lan.is_empty():
		out.append(_voce_indirizzo("lan", "Nella stessa rete di casa", lan))
	for v in _indirizzi_vpn():
		out.append(_voce_indirizzo("vpn", "Rete privata virtuale (%s)" % v.nome, v.indirizzo))
	var v6 := _indirizzo_ipv6_globale()
	if not v6.is_empty():
		out.append(_voce_indirizzo("ipv6", "Da internet con IPv6", v6))
	return out


## L'indirizzo del tramite ("" se non è impostato): --tramite URL sulla riga di comando ("no" per farne a meno), o le
## impostazioni del progetto.
func indirizzo_tramite() -> String:
	var a := _argomenti()
	var i := a.find("--tramite")
	if i >= 0 and i + 1 < a.size():
		return "" if a[i + 1] == "no" else Tramite.pulisci_url(a[i + 1])
	return Tramite.pulisci_url(str(ProjectSettings.get_setting(IMPOSTAZIONE_TRAMITE, "")))


## Client: la partita in cui sto entrando, da mostrare: il codice della stanza o l'indirizzo con la porta.
func destinazione() -> String:
	if not String(tramite.get("codice", "")).is_empty():
		return tramite.codice
	return CodicePartita.con_porta(indirizzo_server, porta_attiva)


## Uso interno del modulo: il nodo Giocatori della partita si presenta (o si toglie con null).
func registra_giocatori(nodo: Node) -> void:
	if nodo == null:
		_nodo_giocatori = null
	else:
		_nodo_giocatori = nodo


## Uso interno del modulo: la partita.tscn caricata senza sessione (per esempio dall'editor). Si gioca da soli con A.
func prepara_partita_locale() -> void:
	if modo != Modo.NESSUNO:
		return
	if mio_personaggio().is_empty():
		_assegna(1, "A")
	if not partita_in_corso:
		partita_in_corso = true
		var sim := _sim()
		if sim != null and sim.has_method("avvia") and not bool(sim.get("attiva")):
			seme = 1
			sim.call("avvia", seme)
	_in_partita = true
	_sincronizzato = true
	partita_iniziata.emit.call_deferred()


## Uso interno del modulo (giocatori_rete.gd, sul client): lo stato del mio personaggio verso il server.
func spedisci_mio_stato(personaggio: String, s: Array) -> void:
	if modo == Modo.CLIENT and _entrato and _in_partita and _sincronizzato:
		_stato_giocatore.rpc_id(1, personaggio, s)


## Uso interno del modulo (giocatori_rete.gd, sul server): `propri` sono gli stati dei personaggi di cui il server ha
## l'autorità (il suo, se ospita, e quelli liberi). Manda a ogni client pronto gli stati di tutti tranne il suo.
func spedisci_stati_server(propri: Dictionary) -> void:
	if not _sono_server_di_rete():
		return
	for p in propri:
		_ultimi_stati[p] = propri[p]
	for id in _pronti:
		var pacchetto := {}
		for p in PERSONAGGI:
			if controllori[p] != id and _ultimi_stati.has(p):
				pacchetto[p] = _ultimi_stati[p]
		if not pacchetto.is_empty():
			_stati_giocatori.rpc_id(id, pacchetto)


# =====================================================================================================================
# Server
# =====================================================================================================================



func _apri_server(nome: String, porta: int, dedicato_: bool) -> Error:
	esci()
	_finisci_chiusura()      # libera subito la porta, se il server di prima stava ancora salutando
	if porta < 1 or porta > 65535:
		return _errore_apertura(ERR_INVALID_PARAMETER, "La porta dev'essere un numero fra 1 e 65535.")
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(porta, POSTI_ENET, CANALI)
	if err != OK:
		return _errore_apertura(err, "Non riesco ad aprire la partita sulla porta %d: forse la usa già un altro programma (o un'altra copia del gioco). Prova un'altra porta." % porta)
	_generazione += 1
	_prepara_multiplayer(peer)
	modo = Modo.DEDICATO if dedicato_ else Modo.OSPITE
	porta_attiva = porta
	if dedicato_:
		capo = 0
		_mio_nome = ""
	else:
		_mio_nome = _nome_o_predefinito(nome)
		giocatori[1] = {"nome": _mio_nome}
		_ordine.append(1)
		capo = 1
	_log("%s in ascolto sulla porta UDP %d (versione %s)" % ["Server dedicato" if dedicato_ else "Partita ospitata da " + _mio_nome, porta, versione()])
	upnp = {"fase": "spento", "messaggio": "Apertura automatica della porta spenta.", "indirizzo_pubblico": "", "indirizzo_locale": ""}
	var url := indirizzo_tramite()
	if not url.is_empty() and (usa_upnp or _argomenti().has("--tramite")):
		tramite = {"fase": "in_corso", "codice": "", "messaggio": "Preparo il codice per gli amici…"}
		_tramite = Tramite.new(_esito_tramite)
		_tramite.ospita(url, porta, _generazione)
	else:
		tramite = {"fase": "spento", "codice": "", "messaggio": ""}
		if usa_upnp:
			_apri_porta_upnp(porta)
	if not dedicato_:
		giocatore_entrato.emit(1)
	sala_cambiata.emit()
	upnp_cambiato.emit()
	return OK


func _errore_apertura(err: Error, motivo: String) -> Error:
	_log(motivo)
	messaggio_menu = motivo
	connessione_fallita.emit(motivo)
	return err


func _prepara_multiplayer(peer: MultiplayerPeer) -> void:
	var m := multiplayer as SceneMultiplayer
	m.server_relay = false
	m.allow_object_decoding = false
	m.auth_timeout = ATTESA_AUTENTICAZIONE
	m.auth_callback = _autentica
	m.multiplayer_peer = peer


func _sono_server_di_rete() -> bool:
	return modo == Modo.OSPITE or modo == Modo.DEDICATO


## I peer connessi e accettati (tutti i giocatori tranne il server).
func _peer_remoti() -> Array[int]:
	var out: Array[int] = []
	if not _sono_server_di_rete():
		return out
	for id in giocatori:
		if id != 1:
			out.append(id)
	return out


func _autentica(id: int, dati: PackedByteArray) -> void:
	if modo == Modo.CLIENT:
		_autentica_presso_server(id, dati)
	elif _sono_server_di_rete():
		_autentica_cliente(id, dati)


func _autentica_cliente(id: int, dati: PackedByteArray) -> void:
	var m := multiplayer as SceneMultiplayer
	var d: Variant = bytes_to_var(dati) if dati.size() <= 2048 else null
	var motivo := ""
	if not (d is Dictionary) or not ValoriRete.semplice(d, 50):
		motivo = "Richiesta di ingresso non valida: è davvero questo gioco?"
	elif not (d.get("protocollo") is int and d.get("versione") is String and d.get("nome") is String):
		motivo = "Richiesta di ingresso non valida: è davvero questo gioco?"
	elif int(d.protocollo) != PROTOCOLLO or String(d.versione) != versione():
		motivo = "Hai una versione del gioco diversa da quella di chi ospita (tu: %s, chi ospita: %s). Aggiornate tutti alla stessa versione." % [String(d.versione).substr(0, 40), versione()]
	elif giocatori.size() + _in_ingresso.size() >= MAX_GIOCATORI:
		motivo = "La partita è piena: ci sono già %d giocatori." % MAX_GIOCATORI
	if not motivo.is_empty():
		_log("Rifiuto il peer %d: %s" % [id, motivo])
		m.send_auth(id, var_to_bytes({"ok": false, "motivo": motivo}))
		var gen := _generazione
		get_tree().create_timer(1.5).timeout.connect(func() -> void:
			if gen == _generazione and m.get_authenticating_peers().has(id):
				m.disconnect_peer(id))
		return
	_in_ingresso[id] = _nome_libero(_nome_o_predefinito(String(d.nome)))
	m.send_auth(id, var_to_bytes({"ok": true}))
	m.complete_auth(id)


func _su_autenticazione(id: int) -> void:
	if modo == Modo.CLIENT and id == 1:
		_imposta_tempi(1)
		var m := multiplayer as SceneMultiplayer
		m.send_auth(1, var_to_bytes({"protocollo": PROTOCOLLO, "versione": versione(), "nome": _mio_nome}))
	elif _sono_server_di_rete():
		_imposta_tempi(id)


func _su_autenticazione_fallita(id: int) -> void:
	_in_ingresso.erase(id)
	if modo == Modo.CLIENT and id == 1 and not _entrato:
		_fallisci.call_deferred(_generazione, _motivo_chiusura if not _motivo_chiusura.is_empty() else
			"Chi ospita non ha completato l'ingresso: riprova fra poco.")


func _su_peer_connesso(id: int) -> void:
	if not _sono_server_di_rete():
		return
	var nome: String = _in_ingresso.get(id, _nome_libero("Giocatore"))
	_in_ingresso.erase(id)
	giocatori[id] = {"nome": nome}
	_ordine.append(id)
	_ultimo_da[id] = Time.get_ticks_msec()
	if capo == 0:
		capo = id
	_vuoto_da = -1.0
	_log("Entra %s (peer %d): %d giocatori" % [nome, id, giocatori.size()])
	# prima di ogni altra cosa, in un messaggio solo: tutto lo stato, la sala e, a partita iniziata, l'anagrafe della
	# simulazione (così arriva di sicuro prima delle istantanee, che viaggiano su un altro canale)
	var d := {"stato": stato, "sala": _dati_sala(), "seme": seme, "versione": versione()}
	if partita_in_corso:
		var a: Variant = _anagrafe_sim()
		if a is Array:
			d["anagrafe"] = a
	_benvenuto.rpc_id(id, d)
	_spedisci_sala(id)
	giocatore_entrato.emit(id)
	sala_cambiata.emit()


func _su_peer_disconnesso(id: int) -> void:
	if not _sono_server_di_rete():
		return
	_in_ingresso.erase(id)
	_pronti.erase(id)
	_ultimo_da.erase(id)
	if not giocatori.has(id):
		return
	var nome := nome_di(id)
	giocatori.erase(id)
	_ordine.erase(id)
	var liberati := false
	for p in PERSONAGGI:
		if controllori[p] == id:
			controllori[p] = 0       # resta dov'è: da ora l'autorità è del server
			liberati = true
	if capo == id:
		capo = _ordine[0] if not _ordine.is_empty() else 0
	_log("Esce %s (peer %d): %d giocatori" % [nome, id, giocatori.size()])
	_spedisci_sala()
	giocatore_uscito.emit(id)
	if liberati:
		personaggi_cambiati.emit()
	sala_cambiata.emit()
	if modo == Modo.DEDICATO and giocatori.is_empty() and partita_in_corso:
		_vuoto_da = Time.get_ticks_msec() / 1000.0


## Tempi limite e strozzatura di ENet per un peer (vale nei due sensi: ENet manda la configurazione all'altro capo).
## La strozzatura di ENet, quando il tempo di andata e ritorno balla (succede su internet), butta via i pacchetti non
## affidabili già sul computer che li manda. Provato con ritardo variabile: appena collegati scende da 32 a 1 (si butta
## quasi tutto) e con i valori normali ci mette una quindicina di secondi a risalire. Il nostro traffico è piccolo:
## la strozzatura non scende più (decelerazione 0) e torna piena al primo campione buono (accelerazione 32).
## Prima del collegamento non si può cambiare: ENet rifiuta la conferma se i parametri non sono quelli iniziali.
func _imposta_tempi(id: int) -> void:
	var peer := multiplayer.multiplayer_peer
	if peer is ENetMultiplayerPeer and peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
		var p := (peer as ENetMultiplayerPeer).get_peer(id)
		if p != null:
			p.set_timeout(32, ENET_TIMEOUT_MIN, ENET_TIMEOUT_MAX)
			p.throttle_configure(1000, 32, 0)


func _dati_sala() -> Dictionary:
	return {"giocatori": giocatori.duplicate(true), "controllori": controllori.duplicate(), "capo": capo,
		"in_corso": partita_in_corso, "dedicato": modo == Modo.DEDICATO}


func _spedisci_sala(eccetto: int = 0) -> void:
	var d := _dati_sala()
	for id in _peer_remoti():
		if id != eccetto:
			_sala.rpc_id(id, d)


func _assegna(peer: int, personaggio: String) -> bool:
	if not personaggio.is_empty() and not PERSONAGGI.has(personaggio):
		return false
	if not personaggio.is_empty() and controllori[personaggio] != 0 and controllori[personaggio] != peer:
		return false
	var cambiato := false
	for q in PERSONAGGI:
		if controllori[q] == peer and q != personaggio:
			controllori[q] = 0
			cambiato = true
	if not personaggio.is_empty() and controllori[personaggio] != peer:
		controllori[personaggio] = peer
		cambiato = true
	if cambiato:
		_spedisci_sala()
		personaggi_cambiati.emit()
		sala_cambiata.emit()
	return cambiato


func _avvia_partita() -> void:
	if partita_in_corso:
		return
	partita_in_corso = true
	_vuoto_da = -1.0
	var assegnati := false
	for id in _ordine:
		if giocatore_di(id).is_empty() and not primo_libero().is_empty():
			controllori[primo_libero()] = id
			assegnati = true
	if modo == Modo.NESSUNO and mio_personaggio().is_empty():
		controllori["A"] = 1
		assegnati = true
	seme = randi_range(1, 2_000_000_000)
	_ultimi_stati.clear()
	var sim := _sim()
	if sim != null and sim.has_method("avvia"):
		sim.call("avvia", seme)
	var a: Variant = _anagrafe_sim()
	_log("La partita comincia (seme %d) con %d giocatori" % [seme, giocatori.size()])
	var d := _dati_sala()
	for id in _peer_remoti():
		if a is Array:
			_anagrafe.rpc_id(id, a)
		_inizio.rpc_id(id, d, seme)
	if assegnati:
		personaggi_cambiati.emit()
	sala_cambiata.emit()
	_carica_partita()


func _anagrafe_sim() -> Variant:
	var sim := _sim()
	if sim != null and sim.has_method("anagrafe"):
		return sim.call("anagrafe")
	return null


func _spedisci_istantanea() -> void:
	var sim := _sim()
	if sim == null or not sim.has_method("istantanea"):
		return
	var b: Variant = sim.call("istantanea")
	if not (b is PackedByteArray) or b.is_empty():
		return
	for id in _pronti:
		_istantanea.rpc_id(id, b)


func _ricomincia_dedicato() -> void:
	_vuoto_da = -1.0
	_log("Nessun giocatore da %d secondi: la partita finisce, si torna alla sala d'attesa" % int(attesa_dedicato_vuoto))
	partita_in_corso = false
	_in_partita = false
	stato.clear()
	_ultimi_stati.clear()
	_pronti.clear()
	seme = 0
	for p in PERSONAGGI:
		controllori[p] = 0
	var sim := _sim()
	if sim != null and sim.has_method("ferma"):
		sim.call("ferma")
	sala_cambiata.emit()
	get_tree().change_scene_to_file(SCENA_MENU)


# --- RPC verso il server -----------------------------------------------------------------------------------------

@rpc("any_peer", "call_remote", "reliable", 0)
func _chiedo_personaggio(personaggio: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if _sono_server_di_rete() and giocatori.has(id) and personaggio.length() <= 2:
		_assegna(id, personaggio)


@rpc("any_peer", "call_remote", "reliable", 0)
func _chiedo_inizio() -> void:
	var id := multiplayer.get_remote_sender_id()
	if _sono_server_di_rete() and id == capo and giocatori.has(id):
		_avvia_partita()


@rpc("any_peer", "call_remote", "reliable", 0)
func _chiedo(azione: String, argomenti: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not _sono_server_di_rete() or not giocatori.has(id):
		return
	if not ValoriRete.nome_valido(azione) or not ValoriRete.semplice(argomenti, ValoriRete.LIMITE_RICHIESTA):
		_log("Scarto una richiesta non valida da %s (peer %d)" % [nome_di(id), id])
		return
	richiesta.emit(id, StringName(azione), argomenti)


@rpc("any_peer", "call_remote", "reliable", 0)
func _me_ne_vado() -> void:
	var id := multiplayer.get_remote_sender_id()
	if _sono_server_di_rete() and giocatori.has(id):
		_su_peer_disconnesso(id)


## «Ci sono», due volte al secondo nei due sensi. Affidabile: la strozzatura di ENet non lo butta mai via e, se la
## rete perde qualche pacchetto, arriva lo stesso; tace solo se l'altro non c'è più davvero.
@rpc("any_peer", "call_remote", "reliable", 0)
func _battito() -> void:
	var id := multiplayer.get_remote_sender_id()
	if modo == Modo.CLIENT and id == 1:
		_ultimo_dal_server = Time.get_ticks_msec()
	elif _sono_server_di_rete() and giocatori.has(id):
		_ultimo_da[id] = Time.get_ticks_msec()


@rpc("any_peer", "call_remote", "reliable", 0)
func _sono_pronto() -> void:
	var id := multiplayer.get_remote_sender_id()
	if not _sono_server_di_rete() or not giocatori.has(id) or not partita_in_corso:
		return
	_pronti[id] = true
	_ultimo_da[id] = Time.get_ticks_msec()      # ha finito di caricare: il silenzio si conta da adesso
	if giocatore_di(id).is_empty() and not primo_libero().is_empty():
		_assegna(id, primo_libero())
	# dove sono tutti adesso, compreso il personaggio che prende: chi entra a partita iniziata riparte da lì
	_stati_iniziali.rpc_id(id, _ultimi_stati.duplicate(true))


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _stato_giocatore(personaggio: String, s: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not _sono_server_di_rete() or controllori.get(personaggio, -1) != id:
		return      # solo chi controlla il personaggio può dire dov'è
	if s.size() > 32 or not ValoriRete.semplice(s, ValoriRete.LIMITE_GIOCATORE):
		return
	_ultimi_stati[personaggio] = s
	if is_instance_valid(_nodo_giocatori):
		_nodo_giocatori.applica_stato(personaggio, s)


# =====================================================================================================================
# Client
# =====================================================================================================================

func _collegati(ip: String, porta: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, porta, CANALI)
	if err != OK:
		_fallisci.call_deferred(_generazione, "Non riesco a preparare la connessione verso %s (%s)." % [CodicePartita.con_porta(ip, porta), error_string(err)])
		return err
	_prepara_multiplayer(peer)
	return OK


func _entra_dal_tramite(stanza: String) -> Error:
	var url := indirizzo_tramite()
	tramite = {"fase": "in_corso", "codice": CodicePartita.stanza_a_gruppi(stanza), "messaggio": ""}
	_scadenza_ingresso = Time.get_ticks_msec() + int(ATTESA_INGRESSO_TRAMITE * 1000.0)
	if url.is_empty():
		_fallisci.call_deferred(_generazione, "Questa versione del gioco non sa usare i codici di sei lettere: fatti dare da chi ospita la versione più nuova.")
		return ERR_UNCONFIGURED
	_log("Mi collego alla partita %s passando dal tramite" % tramite.codice)
	_tramite = Tramite.new(_esito_tramite)
	_tramite.entra(url, stanza, _generazione)
	return OK


## Le novità del tramite, per chi ospita e per chi entra (vedi tramite.gd).
func _esito_tramite(e: Dictionary) -> void:
	if e.gen != _generazione or _tramite == null:
		return
	_log("Tramite: %s %s" % [e.fase, e.get("codice", "") if e.fase == "aperto" else e.get("motivo", "")])
	if modo == Modo.CLIENT:
		match e.fase:
			"aperto":
				tramite.fase = "aperto"
				indirizzo_server = "127.0.0.1"
				porta_attiva = e.porta
				_collegati(indirizzo_server, porta_attiva)
			"fallito", "chiuso":
				if _entrato:
					# se chi ospita ha salutato, il suo messaggio è già arrivato o sta arrivando: gli si lascia un attimo
					var gen := _generazione
					get_tree().create_timer(0.5).timeout.connect(func() -> void:
						_termina_sessione(gen, _motivo_chiusura if not _motivo_chiusura.is_empty() else e.motivo))
				else:
					_fallisci(_generazione, e.motivo)
		return
	match e.fase:
		"aperto":
			tramite = {"fase": "aperto", "codice": e.codice, "messaggio": "Gli amici possono entrare con questo codice da qualunque rete, anche da un'altra casa."}
		"ripreso":
			tramite.fase = "aperto"
			tramite.messaggio = "Gli amici possono entrare con questo codice da qualunque rete, anche da un'altra casa."
		"interrotto":
			tramite.fase = "interrotto"
			tramite.messaggio = "La linea è caduta: ci riprovo…"
		"fallito", "chiuso":
			tramite = {"fase": "fallito", "codice": "", "messaggio": e.motivo}
			_chiudi_tramite(_tramite)
			_tramite = null
			if usa_upnp:
				_apri_porta_upnp(porta_attiva)
	sala_cambiata.emit()
	upnp_cambiato.emit()


func _chiudi_tramite(t: RefCounted) -> void:
	t.chiudi()
	_tramiti_in_chiusura.append(t)


func _autentica_presso_server(id: int, dati: PackedByteArray) -> void:
	if id != 1:
		return
	var d: Variant = bytes_to_var(dati) if dati.size() <= 4096 else null
	if d is Dictionary and d.get("ok", false) == true:
		(multiplayer as SceneMultiplayer).complete_auth(1)
		return
	var motivo := "Chi ospita ha rifiutato l'ingresso."
	if d is Dictionary and d.get("motivo") is String:
		motivo = String(d.motivo).substr(0, 400)
	_motivo_chiusura = motivo
	_fallisci.call_deferred(_generazione, motivo)


func _su_connesso_al_server() -> void:
	if modo == Modo.CLIENT:
		_imposta_tempi(1)


func _su_connessione_fallita() -> void:
	if modo == Modo.CLIENT:
		_fallisci.call_deferred(_generazione, _motivo_non_raggiungibile())


func _su_server_disconnesso() -> void:
	if modo != Modo.CLIENT:
		return
	if not _entrato:
		_fallisci.call_deferred(_generazione, _motivo_chiusura if not _motivo_chiusura.is_empty() else _motivo_non_raggiungibile())
		return
	var motivo := _motivo_chiusura
	if motivo.is_empty():
		motivo = "La connessione con chi ospita si è interrotta: la sua partita si è chiusa o la rete non risponde più."
	_termina_sessione.call_deferred(_generazione, motivo)


func _motivo_non_raggiungibile() -> String:
	if not tramite.is_empty():
		return "Non riesco a entrare nella partita %s. Riprova; se non va, chi ospita chiuda la partita, la riapra e ti dia il codice nuovo." % destinazione()
	return ("Non riesco a raggiungere la partita a %s. Controlla il codice o l'indirizzo e che chi ospita abbia la " +
		"partita aperta. Se siete su reti diverse, chi ospita deve avere la porta UDP %d aperta sul router (lo vede " +
		"nella sua sala d'attesa).") % [CodicePartita.con_porta(indirizzo_server, porta_attiva), porta_attiva]


func _fallisci(gen: int, motivo: String) -> void:
	if gen != _generazione or modo != Modo.CLIENT or _entrato:
		return
	_log("Ingresso fallito: " + motivo)
	esci()
	messaggio_menu = motivo
	connessione_fallita.emit(motivo)


func _termina_sessione(gen: int, motivo: String) -> void:
	if gen != _generazione:
		return
	_log("Sessione finita: " + motivo)
	esci()
	messaggio_menu = motivo
	sessione_finita.emit(motivo)
	var scena := get_tree().current_scene
	if scena != null and scena.scene_file_path == SCENA_PARTITA:
		get_tree().change_scene_to_file(SCENA_MENU)


func _applica_sala(d: Dictionary) -> void:
	if not ValoriRete.semplice(d, 500):
		return
	var nuovi_g: Dictionary = d.get("giocatori", {}) if d.get("giocatori") is Dictionary else {}
	var nuovi_c: Dictionary = d.get("controllori", {}) if d.get("controllori") is Dictionary else {}
	var vecchi: Array = giocatori.keys()
	giocatori.clear()
	for id in nuovi_g:
		if id is int and nuovi_g[id] is Dictionary:
			giocatori[id] = {"nome": String(nuovi_g[id].get("nome", "?"))}
	var cambiati := false
	for p in PERSONAGGI:
		var c: int = int(nuovi_c.get(p, 0)) if nuovi_c.get(p, 0) is int else 0
		if controllori[p] != c:
			controllori[p] = c
			cambiati = true
	capo = int(d.get("capo", 0)) if d.get("capo") is int else 0
	partita_in_corso = d.get("in_corso", false) == true
	_server_dedicato = d.get("dedicato", false) == true
	for id in giocatori:
		if not vecchi.has(id):
			giocatore_entrato.emit(id)
	for id in vecchi:
		if not giocatori.has(id):
			giocatore_uscito.emit(id)
	if cambiati:
		personaggi_cambiati.emit()
	sala_cambiata.emit()


# --- RPC verso i client ------------------------------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable", 0)
func _benvenuto(d: Dictionary) -> void:
	if modo != Modo.CLIENT or _entrato:
		return
	if not ValoriRete.semplice(d, ValoriRete.LIMITE_SERVER) or not (d.get("stato") is Dictionary) or not (d.get("sala") is Dictionary):
		_fallisci.call_deferred(_generazione, "Chi ospita ha mandato dati che non capisco.")
		return
	_entrato = true
	_ultimo_dal_server = Time.get_ticks_msec()
	seme = int(d.get("seme", 0)) if d.get("seme") is int else 0
	# lo stato prima di tutto il resto
	for k in d.stato:
		if k is String:
			_cambia_stato(k, d.stato[k])
	_applica_sala(d.sala)
	if d.get("anagrafe") is Array:
		_anagrafe(d.anagrafe)
	_log("Entrato come %s (peer %d)%s" % [_mio_nome, mio_id(), ": la partita è già cominciata" if partita_in_corso else ""])
	entrato.emit()


@rpc("authority", "call_remote", "reliable", 0)
func _sala(d: Dictionary) -> void:
	if modo == Modo.CLIENT and _entrato:
		_applica_sala(d)


@rpc("authority", "call_remote", "reliable", 0)
func _inizio(d: Dictionary, nuovo_seme: int) -> void:
	if modo != Modo.CLIENT or not _entrato:
		return
	seme = nuovo_seme
	_applica_sala(d)
	partita_in_corso = true
	_carica_partita()


@rpc("authority", "call_remote", "reliable", 0)
func _stato(chiave: String, valore: Variant) -> void:
	if modo != Modo.CLIENT or not ValoriRete.chiave_valida(chiave) or not ValoriRete.semplice(valore, ValoriRete.LIMITE_SERVER):
		return
	_cambia_stato(chiave, valore)


@rpc("authority", "call_remote", "reliable", 0)
func _evento(nome: String, argomenti: Dictionary) -> void:
	if modo != Modo.CLIENT or not ValoriRete.nome_valido(nome) or not ValoriRete.semplice(argomenti, ValoriRete.LIMITE_SERVER):
		return
	evento.emit(StringName(nome), argomenti)


@rpc("authority", "call_remote", "reliable", 0)
func _anagrafe(a: Array) -> void:
	if modo != Modo.CLIENT or not ValoriRete.semplice(a, ValoriRete.LIMITE_SERVER):
		return
	var sim := _sim()
	if sim != null and sim.has_method("applica_anagrafe"):
		sim.call("applica_anagrafe", a)


@rpc("authority", "call_remote", "reliable", 0)
func _chiusura(motivo: String) -> void:
	if modo == Modo.CLIENT:
		_motivo_chiusura = motivo.substr(0, 400)


## Risposta a _sono_pronto: lo stato di tutti i personaggi, anche di quello che controllo (affidabile). Solo dopo
## averlo applicato il client comincia a spedire il suo.
@rpc("authority", "call_remote", "reliable", 0)
func _stati_iniziali(pacchetto: Dictionary) -> void:
	if modo != Modo.CLIENT or not _in_partita:
		return
	if is_instance_valid(_nodo_giocatori) and ValoriRete.semplice(pacchetto, ValoriRete.LIMITE_GIOCATORE * 8):
		for p in pacchetto:
			if p is String and PERSONAGGI.has(p) and pacchetto[p] is Array:
				_nodo_giocatori.applica_stato_iniziale(p, pacchetto[p])
	_sincronizzato = true


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _stati_giocatori(pacchetto: Dictionary) -> void:
	if modo != Modo.CLIENT or not _in_partita or not is_instance_valid(_nodo_giocatori):
		return
	var io := mio_id()
	for p in pacchetto:
		if p is String and PERSONAGGI.has(p) and controllori[p] != io and pacchetto[p] is Array:
			var s: Array = pacchetto[p]
			if s.size() <= 32 and ValoriRete.semplice(s, ValoriRete.LIMITE_GIOCATORE):
				_nodo_giocatori.applica_stato(p, s)


@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _istantanea(b: PackedByteArray) -> void:
	if modo != Modo.CLIENT or not _in_partita:
		return
	var sim := _sim()
	if sim != null and sim.has_method("applica_istantanea"):
		sim.call("applica_istantanea", b)


# =====================================================================================================================
# Comuni
# =====================================================================================================================

func _process(_dt: float) -> void:
	_controlla_battiti()
	for t in _tramiti_in_chiusura.duplicate():
		if t.finito():
			t.termina()
			_tramiti_in_chiusura.erase(t)
	if _peer_in_chiusura != null:
		var tutti_staccati := true
		if _peer_in_chiusura.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
			_peer_in_chiusura.poll()
		if _peer_in_chiusura.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED and _peer_in_chiusura.host != null:
			for pp in _peer_in_chiusura.host.get_peers():
				if pp.get_state() != ENetPacketPeer.STATE_DISCONNECTED and pp.get_state() != ENetPacketPeer.STATE_ZOMBIE:
					tutti_staccati = false
		if tutti_staccati or Time.get_ticks_msec() > _chiusura_scade:
			_finisci_chiusura()
			if _esci_dal_gioco:
				get_tree().quit()
	if modo == Modo.CLIENT and not _entrato:
		if _risoluzione >= 0:
			_controlla_risoluzione()
		if modo == Modo.CLIENT and Time.get_ticks_msec() > _scadenza_ingresso:
			_fallisci(_generazione, _motivo_non_raggiungibile() if not tramite.is_empty() else "Nessuna risposta da %s dopo %d secondi. %s" % [
				CodicePartita.con_porta(indirizzo_server, porta_attiva), int(ATTESA_INGRESSO),
				"Controlla il codice o l'indirizzo, e che chi ospita abbia la partita aperta e la porta UDP %d raggiungibile." % porta_attiva])
	elif modo == Modo.DEDICATO and _vuoto_da >= 0.0 and Time.get_ticks_msec() / 1000.0 - _vuoto_da > attesa_dedicato_vuoto:
		_ricomincia_dedicato()


## Manda i battiti e controlla quelli degli altri. Dopo un blocco lungo di questo computer (per esempio mentre carica
## una scena) non conta il silenzio: gli altri non c'entrano.
func _controlla_battiti() -> void:
	var ora := Time.get_ticks_msec()
	var fermo := ora - _ultimo_process > 2000
	_ultimo_process = ora
	if modo == Modo.CLIENT and _entrato:
		if fermo:
			_ultimo_dal_server = ora
		if ora >= _prossimo_battito:
			_prossimo_battito = ora + int(BATTITO * 1000.0)
			_battito.rpc_id(1)
		if ora - _ultimo_dal_server > int(SILENZIO_MAX * 1000.0):
			_termina_sessione(_generazione, "Chi ospita non risponde da %d secondi: la sua partita si è chiusa o la rete si è interrotta." % int(SILENZIO_MAX))
	elif _sono_server_di_rete() and not _ultimo_da.is_empty():
		if ora >= _prossimo_battito:
			_prossimo_battito = ora + int(BATTITO * 1000.0)
			for id in _peer_remoti():
				_battito.rpc_id(id)
		for id in _ultimo_da.keys():
			if fermo:
				_ultimo_da[id] = ora
			elif ora - int(_ultimo_da[id]) > int(_silenzio_max(id) * 1000.0) and giocatori.has(id):
				_log("%s (peer %d) non risponde da %d secondi: lo considero uscito" % [nome_di(id), id, int(_silenzio_max(id))])
				(multiplayer as SceneMultiplayer).disconnect_peer(id)
				_su_peer_disconnesso(id)


## Server: dopo quanti secondi di silenzio il peer si dà per perso (di più mentre carica la partita).
func _silenzio_max(id: int) -> float:
	return SILENZIO_CARICAMENTO if partita_in_corso and not _pronti.has(id) else SILENZIO_MAX


func _physics_process(_dt: float) -> void:
	if _sono_server_di_rete() and partita_in_corso and not _pronti.is_empty():
		var passo := maxi(1, Engine.physics_ticks_per_second / FREQUENZA_SIM)
		if Engine.get_physics_frames() % passo == 0:
			_spedisci_istantanea()


func _controlla_risoluzione() -> void:
	var st := IP.get_resolve_item_status(_risoluzione)
	if st == IP.RESOLVER_STATUS_WAITING:
		return
	var indirizzi: Array = IP.get_resolve_item_addresses(_risoluzione) if st == IP.RESOLVER_STATUS_DONE else []
	IP.erase_resolve_item(_risoluzione)
	_risoluzione = -1
	var scelto := ""
	for a in indirizzi:          # meglio IPv4 se c'è: è quello che funziona più spesso
		if String(a).is_valid_ip_address() and not ":" in String(a):
			scelto = a
			break
	if scelto.is_empty() and not indirizzi.is_empty():
		scelto = indirizzi[0]
	if scelto.is_empty():
		_fallisci(_generazione, "Non trovo «%s»: controlla di averlo scritto bene. Se è un codice partita, ricontrollalo lettera per lettera." % indirizzo_server)
		return
	_log("«%s» è %s" % [indirizzo_server, scelto])
	_collegati(scelto, porta_attiva)


## Cambia (o toglie, con null) una chiave dello stato ed emette stato_cambiato. false se non è cambiato niente.
func _cambia_stato(chiave: String, valore: Variant) -> bool:
	if valore == null:
		if not stato.has(chiave):
			return false
		stato.erase(chiave)
	else:
		if stato.has(chiave) and ValoriRete.uguali(stato[chiave], valore):
			return false
		stato[chiave] = ValoriRete.copia(valore)
	stato_cambiato.emit(chiave, ValoriRete.copia(valore))
	return true


func _carica_partita() -> void:
	_in_partita = false
	_sincronizzato = false
	respira()
	var err := get_tree().change_scene_to_file(SCENA_PARTITA)
	respira()
	if err != OK:
		push_error("Rete: non riesco a caricare %s (%s)" % [SCENA_PARTITA, error_string(err)])


func _su_scena_cambiata() -> void:
	respira()
	var scena := get_tree().current_scene
	if scena == null or scena.scene_file_path != SCENA_PARTITA:
		_in_partita = false
		_sincronizzato = false
		return
	if not partita_in_corso or _in_partita:
		return
	_in_partita = true
	_sincronizzato = modo != Modo.CLIENT
	if modo == Modo.CLIENT:
		_sono_pronto.rpc_id(1)
	partita_iniziata.emit()


func _azzera() -> void:
	modo = Modo.NESSUNO
	giocatori.clear()
	for p in PERSONAGGI:
		controllori[p] = 0
	stato.clear()
	partita_in_corso = false
	capo = 0
	seme = 0
	upnp = {}
	tramite = {}
	porta_attiva = 0
	indirizzo_server = ""
	_entrato = false
	_motivo_chiusura = ""
	_server_dedicato = false
	_in_ingresso.clear()
	_ordine.clear()
	_pronti.clear()
	_ultimo_da.clear()
	_ultimi_stati.clear()
	_in_partita = false
	_sincronizzato = false
	_vuoto_da = -1.0
	_generazione += 1


## Chiude davvero il server di prima, se stava ancora salutando i client.
func _finisci_chiusura() -> void:
	if _peer_in_chiusura != null:
		if _peer_in_chiusura.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
			_peer_in_chiusura.close()
		_peer_in_chiusura = null
	if _tramite_saluta != null:
		_chiudi_tramite(_tramite_saluta)
		_tramite_saluta = null


func _sim() -> Node:
	return get_node_or_null("/root/Sim")


func _nome_o_predefinito(nome: String) -> String:
	var n := ValoriRete.pulisci_nome(nome)
	return n if not n.is_empty() else "Giocatore"


## Un nome che nessun altro giocatore ha già: "Anna", "Anna 2", "Anna 3"…
func _nome_libero(nome: String) -> String:
	var usati := {}
	for id in giocatori:
		usati[nome_di(id).to_lower()] = true
	for id in _in_ingresso:
		usati[String(_in_ingresso[id]).to_lower()] = true
	if not usati.has(nome.to_lower()):
		return nome
	var n := 2
	while usati.has(("%s %d" % [nome, n]).to_lower()):
		n += 1
	return "%s %d" % [nome.substr(0, ValoriRete.MAX_NOME - 3), n]


func _log(testo: String) -> void:
	print("[rete] ", testo)


func _argomenti() -> PackedStringArray:
	var a := OS.get_cmdline_user_args()
	a.append_array(OS.get_cmdline_args())
	return a


func _avvia_da_riga_di_comando(argomenti: PackedStringArray) -> void:
	var porta := PORTA
	for i in argomenti.size():
		if (argomenti[i] == "--porta" or argomenti[i] == "--port") and i + 1 < argomenti.size():
			porta = int(argomenti[i + 1])
	for i in argomenti.size():
		if argomenti[i] == "--attesa-vuoto" and i + 1 < argomenti.size():
			attesa_dedicato_vuoto = maxf(1.0, float(argomenti[i + 1]))
	if argomenti.has("--senza-upnp"):
		usa_upnp = false
	if ospita_dedicato(porta) != OK:
		printerr("[rete] Il server dedicato non parte: ", messaggio_menu)
		get_tree().quit(1)
		return
	print("[rete] Server dedicato pronto. Per chiuderlo: Ctrl+C.")


# --- UPnP e indirizzi -----------------------------------------------------------------------------------------------

func _apri_porta_upnp(porta: int) -> void:
	if _porta_upnp == null:
		_porta_upnp = PortaUpnp.new(_esito_upnp)
	upnp = {"fase": "in_corso", "messaggio": "Provo ad aprire la porta UDP %d sul router (UPnP)…" % porta,
		"indirizzo_pubblico": "", "indirizzo_locale": ""}
	_porta_upnp.apri(porta, _generazione)


func _esito_upnp(e: Dictionary) -> void:
	if e.op != "apri":
		if not e.ok:
			_log("UPnP: non sono riuscito a togliere la mappatura della porta %d (codice %d)" % [e.porta, e.codice])
		return
	if e.gen != _generazione or not _sono_server_di_rete():
		return        # sessione già chiusa: la chiusura è in coda dopo questa apertura
	var porta: int = e.porta
	var locale: String = e.indirizzo_locale if not String(e.indirizzo_locale).is_empty() else _indirizzo_lan()
	var a_mano := ("Per giocare via internet apri a mano la porta UDP %d verso questo computer (%s) nelle " +
		"impostazioni del router, poi dai agli amici il tuo indirizzo pubblico (cercalo nel browser: «qual è il mio IP») " +
		"seguito da :%d.") % [porta, locale if not locale.is_empty() else "il suo indirizzo di casa", porta]
	var pubblico: String = e.indirizzo_pubblico
	var u := {"fase": "", "messaggio": "", "indirizzo_pubblico": pubblico, "indirizzo_locale": locale}
	if e.ok and not pubblico.is_empty() and CodicePartita.ipv4_non_pubblico(pubblico):
		u.fase = "nat_doppio"
		u.messaggio = ("Il router ha aperto la porta, ma il suo indirizzo verso internet (%s) non è pubblico: c'è un altro " +
			"router davanti, oppure il fornitore usa un NAT condiviso (CGNAT). Da internet in IPv4 non si entra: provate " +
			"con l'indirizzo IPv6, se qui sotto c'è, oppure con una rete privata virtuale (Tailscale, ZeroTier, Radmin VPN).") % pubblico
	elif e.ok:
		u.fase = "aperta"
		if pubblico.is_empty():
			u.messaggio = ("Porta UDP %d aperta sul router, ma il router non dice il tuo indirizzo pubblico: cercalo nel " +
				"browser («qual è il mio IP») e dallo agli amici seguito da :%d.") % [porta, porta]
		else:
			u.messaggio = "Porta UDP %d aperta sul router: gli amici possono entrare da internet con il codice qui sopra." % porta
		if e.durata > 0:
			var gen := _generazione
			get_tree().create_timer(e.durata * 0.5).timeout.connect(func() -> void:
				if gen == _generazione and _porta_upnp != null:
					_porta_upnp.apri(porta, gen))
	elif e.errore == "nessun_router":
		u.fase = "fallita"
		u.messaggio = "Il router non risponde a UPnP (è spento o non c'è). In rete locale si entra lo stesso. " + a_mano
	else:
		u.fase = "fallita"
		u.messaggio = "Il router non ha voluto aprire la porta (errore UPnP %d). In rete locale si entra lo stesso. %s" % [e.codice, a_mano]
	upnp = u
	_log("UPnP: " + u.messaggio)
	for v in indirizzi_partita():
		_log("  %s: codice %s (%s)" % [v.titolo, v.codice, v.testo])
	upnp_cambiato.emit()


func _voce_indirizzo(tipo: String, titolo: String, ip: String) -> Dictionary:
	return {"tipo": tipo, "titolo": titolo, "indirizzo": ip, "porta": porta_attiva,
		"codice": CodicePartita.codifica(ip, porta_attiva), "testo": CodicePartita.con_porta(ip, porta_attiva)}


## L'indirizzo di questo computer nella rete di casa: quello che il router conosce, se UPnP l'ha detto, altrimenti il
## più probabile fra quelli privati (192.168 prima di 10 prima di 172.16–31), saltando le interfacce virtuali.
func _indirizzo_lan() -> String:
	var dal_router := String(upnp.get("indirizzo_locale", ""))
	if CodicePartita.ipv4_di_casa(dal_router):
		return dal_router
	var migliore := ""
	var punti_migliore := -1
	for interfaccia in IP.get_local_interfaces():
		var nome := String(interfaccia.get("name", "")).to_lower() + " " + String(interfaccia.get("friendly", "")).to_lower()
		if _interfaccia_virtuale(nome):
			continue
		for ip in interfaccia.get("addresses", []):
			if not CodicePartita.ipv4_di_casa(ip):
				continue
			var punti := 3 if ip.begins_with("192.168.") else (2 if ip.begins_with("10.") else 1)
			if punti > punti_migliore:
				migliore = ip
				punti_migliore = punti
	return migliore


func _interfaccia_virtuale(nome: String) -> bool:
	for parola in ["docker", "veth", "virbr", "vbox", "virtualbox", "vmnet", "vmware", "br-", "hyper-v", "vethernet",
			"tailscale", "zerotier", "radmin", "hamachi", "wsl", "loopback"]:
		if parola in nome:
			return true
	return nome.begins_with("zt") or nome.begins_with("lo ")


## Gli indirizzi delle reti private virtuali più usate per giocare (Tailscale, ZeroTier, Radmin VPN, Hamachi).
func _indirizzi_vpn() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for interfaccia in IP.get_local_interfaces():
		var nome := String(interfaccia.get("name", "")).to_lower() + " " + String(interfaccia.get("friendly", "")).to_lower()
		var quale := ""
		if "tailscale" in nome:
			quale = "Tailscale"
		elif "zerotier" in nome or nome.begins_with("zt"):
			quale = "ZeroTier"
		elif "radmin" in nome:
			quale = "Radmin VPN"
		elif "hamachi" in nome:
			quale = "Hamachi"
		if quale.is_empty():
			continue
		for ip in interfaccia.get("addresses", []):
			if not ":" in String(ip):
				out.append({"nome": quale, "indirizzo": String(ip)})
				break
	return out


## Un indirizzo IPv4 pubblico che questo computer ha su una sua interfaccia (succede ai server in affitto), "" se no.
func _indirizzo_pubblico_locale() -> String:
	for interfaccia in IP.get_local_interfaces():
		var nome := String(interfaccia.get("name", "")).to_lower() + " " + String(interfaccia.get("friendly", "")).to_lower()
		if _interfaccia_virtuale(nome):
			continue
		for ip in interfaccia.get("addresses", []):
			var t := String(ip)
			if not ":" in t and t.is_valid_ip_address() and not CodicePartita.ipv4_non_pubblico(t):
				return t
	return ""


## Un indirizzo IPv6 globale di questo computer, se c'è ("" altrimenti). Godot ascolta su IPv4 e IPv6 insieme.
func _indirizzo_ipv6_globale() -> String:
	for interfaccia in IP.get_local_interfaces():
		var nome := String(interfaccia.get("name", "")).to_lower() + " " + String(interfaccia.get("friendly", "")).to_lower()
		if _interfaccia_virtuale(nome):
			continue
		for ip in interfaccia.get("addresses", []):
			if CodicePartita.ipv6_globale(String(ip)):
				return String(ip)
	return ""
