extends SceneTree
## Attore di una prova a più processi (vedi prova_multi.sh). Un processo Godot senza schermo, guidato da un copione:
##   godot --headless --path gioco -s res://test/rete/attore.gd -- --copione res://test/rete/copioni/ospite.gd \
##         --nome Anna --dir /tmp/prova --porta 26100 [--altro valore …]
## Il copione è uno script con `func esegui(a) -> void` (può usare await) che usa gli attrezzi qui sotto.
## I processi si aspettano fra loro con delle barriere fatte di file nella cartella --dir; alla fine ognuno scrive lì
## `esito.<nome>` ("OK" o l'elenco dei controlli falliti) ed esce con 0 o 1.
## Mette la Sim finta al posto della Sim e, a partita iniziata, il Giocatore finto al posto dei quattro giocatori.

const SimFinta := preload("res://test/rete/sim_finta.gd")
const GiocatoreFinto := preload("res://test/rete/giocatore_finto.gd")
const CodicePartita := preload("res://src/rete/codice_partita.gd")

var nome := ""
var dir := ""
var porta := 0
var arg: Dictionary = {}
var rete: Node
var sim: Node
var errori: PackedStringArray = []

# registro di quello che succede
var stati_cambiati: Array = []         # [chiave, valore]
var richieste: Array = []              # [peer, azione, argomenti]
var eventi: Array = []                 # [nome, argomenti]
var entrati: Array = []
var usciti: Array = []
var fallimenti: Array = []
var sessioni_finite: Array = []
var partite_iniziate := 0
var stati_prima_di_entrato := -1       # quanti stato_cambiato erano arrivati quando è arrivato `entrato`

var _t0 := 0
var _finito := false


func _initialize() -> void:
	_t0 = Time.get_ticks_msec()
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		if a[i].begins_with("--") and i + 1 < a.size() and not a[i + 1].begins_with("--"):
			arg[a[i].substr(2)] = a[i + 1]
			i += 2
		else:
			arg[a[i].trim_prefix("--")] = ""
			i += 1
	nome = arg.get("nome", "attore")
	dir = arg.get("dir", "")
	porta = int(arg.get("porta", "0"))
	rete = root.get_node("Rete")
	sim = root.get_node("Sim")
	# con --sim-vera resta la Sim del gioco (serve contro il server dedicato, che è il gioco vero e manda istantanee vere)
	if not arg.has("sim-vera"):
		sim.set_script(SimFinta)
	# i quattro giocatori nascono già finti (scambiare lo script a un Giocatore vero già costruito lo lascia a metà)
	load("res://src/rete/giocatori_rete.gd").set("scena_giocatore", "res://test/rete/giocatore_finto.tscn")
	rete.usa_upnp = arg.has("upnp")
	rete.stato_cambiato.connect(func(k: String, v: Variant) -> void: stati_cambiati.append([k, v]))
	rete.richiesta.connect(func(p: int, az: StringName, ar: Dictionary) -> void: richieste.append([p, az, ar]))
	# solo gli eventi di queste prove («prova/…»): il gioco ne annuncia di suoi (il messaggio con l'obiettivo, la mattina)
	rete.evento.connect(func(n: StringName, ar: Dictionary) -> void:
		if String(n).begins_with("prova/"):
			eventi.append([n, ar]))
	rete.giocatore_entrato.connect(func(id: int) -> void: entrati.append(id))
	rete.giocatore_uscito.connect(func(id: int) -> void: usciti.append(id))
	rete.connessione_fallita.connect(func(m: String) -> void:
		fallimenti.append(m)
		nota("connessione_fallita: " + m))
	rete.sessione_finita.connect(func(m: String) -> void:
		sessioni_finite.append(m)
		nota("sessione_finita: " + m))
	rete.entrato.connect(func() -> void: stati_prima_di_entrato = stati_cambiati.size())
	rete.partita_iniziata.connect(_su_partita_iniziata)
	_vai.call_deferred()


func _vai() -> void:
	var limite := float(arg.get("limite", "300"))
	create_timer(limite).timeout.connect(func() -> void:
		controlla(false, "tempo scaduto (%d s)" % int(limite))
		fine())
	if arg.has("diagnosi"):
		_diagnosi()
	var copione: Object = load(arg.get("copione", "")).new()
	nota("parte il copione %s" % arg.get("copione", ""))
	await copione.esegui(self)
	fine()


## Con --diagnosi: ogni quarto di secondo scrive nel registro come ENet tratta la connessione verso il server.
func _diagnosi() -> void:
	while not _finito:
		await create_timer(0.25).timeout
		var peer: MultiplayerPeer = rete.multiplayer.multiplayer_peer
		if not (peer is ENetMultiplayerPeer) or peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
			continue
		for pp in (peer as ENetMultiplayerPeer).host.get_peers():
			nota("diagnosi: rtt %d var %d strozzatura %d dec %d" % [pp.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME),
				pp.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME_VARIANCE), pp.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE),
				pp.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE_DECELERATION)])


## Scrive l'esito ed esce.
func fine() -> void:
	if _finito:
		return
	_finito = true
	scrivi("esito." + nome, "OK" if errori.is_empty() else "\n".join(errori))
	nota("FINE: " + ("tutto a posto" if errori.is_empty() else "%d controlli falliti" % errori.size()))
	quit(0 if errori.is_empty() else 1)


func _su_partita_iniziata() -> void:
	partite_iniziate += 1
	var g := giocatori()
	if g == null:
		return
	for p in rete.PERSONAGGI:
		var n: Node = g.get_node_or_null(p)
		if n != null and n.get_script() != GiocatoreFinto:
			n.set_script(GiocatoreFinto)
			n.set("personaggio", p)


# --- attrezzi per i copioni --------------------------------------------------------------------------------------

func nota(t: String) -> void:
	print("[%s %7.2f] %s" % [nome, (Time.get_ticks_msec() - _t0) / 1000.0, t])


func controlla(cond: bool, cosa: String) -> bool:
	if cond:
		nota("ok: " + cosa)
	else:
		errori.append(cosa)
		nota("FALLITO: " + cosa)
	return cond


## Aspetta che `cond` diventi vera; se non succede entro `secondi` registra un controllo fallito.
func aspetta(cond: Callable, secondi: float, cosa: String) -> bool:
	var scadenza := Time.get_ticks_msec() + int(secondi * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > scadenza:
			return controlla(false, "%s (entro %.0f s)" % [cosa, secondi])
		await process_frame
	return controlla(true, cosa)


func pausa(secondi: float) -> void:
	await create_timer(secondi).timeout


## Barriera fra processi: aspetta che `quanti` attori ci siano arrivati.
func barriera(nome_barriera: String, quanti: int, secondi: float = 90.0) -> bool:
	scrivi("b.%s.%s" % [nome_barriera, nome], "")
	nota("barriera %s…" % nome_barriera)
	var prefisso := "b.%s." % nome_barriera
	var ok: bool = await aspetta(func() -> bool: return conta_file(prefisso) >= quanti, secondi, "barriera " + nome_barriera)
	if not ok:
		nota("barriera mancata: gli altri sono fermi o caduti, smetto qui")
		fine()
	return ok


func scrivi(file: String, testo: String) -> void:
	var f := FileAccess.open(dir.path_join(file), FileAccess.WRITE)
	f.store_string(testo)
	f.close()


func leggi(file: String) -> String:
	if not FileAccess.file_exists(dir.path_join(file)):
		return ""
	return FileAccess.get_file_as_string(dir.path_join(file))


func esiste(file: String) -> bool:
	return FileAccess.file_exists(dir.path_join(file))


func conta_file(prefisso: String) -> int:
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if f.begins_with(prefisso):
			n += 1
	return n


func giocatori() -> Node:
	if current_scene == null or current_scene.scene_file_path != "res://scene/partita.tscn":
		return null
	return current_scene.get_node_or_null("Giocatori")


func nodo(p: String) -> Node3D:
	var g := giocatori()
	return g.get_node_or_null(p) if g != null else null


func in_partita() -> bool:
	return giocatori() != null and partite_iniziate > 0


func partenza(p: String) -> Vector3:
	var punti: Array = load("res://src/rete/giocatori_rete.gd").punti_di_partenza()
	return punti[rete.PERSONAGGI.find(p)].posizione


## Dove ognuno porta il suo personaggio nella prova di movimento.
func bersaglio(p: String) -> Vector3:
	var i: int = rete.PERSONAGGI.find(p)
	return partenza(p) + Vector3(0.5 * i - 0.75, 0.0, 1.5 + 0.4 * i)


func id_di(nome_giocatore: String) -> int:
	for id in rete.giocatori:
		if rete.nome_di(id) == nome_giocatore:
			return id
	return 0


## Porta il proprio personaggio da dov'è a `verso` in `secondi`, a passi ogni frame di fisica.
func muovi(p: String, verso: Vector3, secondi: float) -> void:
	var n := nodo(p)
	if n == null:
		controlla(false, "non trovo il mio personaggio %s" % p)
		return
	var da := n.position
	var t0 := Time.get_ticks_msec()
	while true:
		var t := clampf((Time.get_ticks_msec() - t0) / (secondi * 1000.0), 0.0, 1.0)
		if not is_instance_valid(n):
			return
		n.position = da.lerp(verso, t)
		if t >= 1.0:
			break
		await physics_frame


## Aspetta di vedere il personaggio `p` (mosso da un altro computer) entro `tolleranza` metri da `dove`, e conta quante
## posizioni diverse ha attraversato (per dire che si è visto muoversi, non solo saltare).
func vedi_arrivare(p: String, dove: Vector3, secondi: float, tolleranza: float = 0.05) -> bool:
	var viste := {}
	var scadenza := Time.get_ticks_msec() + int(secondi * 1000.0)
	while true:
		var n := nodo(p)
		if n != null:
			viste[n.position.snapped(Vector3(0.01, 0.01, 0.01))] = true
			if n.position.distance_to(dove) <= tolleranza:
				return controlla(true, "vedo %s arrivare a %s (posizioni viste: %d)" % [p, dove, viste.size()])
		if Time.get_ticks_msec() > scadenza:
			var dov_e: Variant = n.position if n != null else "?"
			return controlla(false, "vedo %s arrivare a %s: è a %s (entro %.0f s)" % [p, dove, dov_e, secondi])
		await process_frame
	return false


## Quanti stato_cambiato ho visto per una chiave.
func cambi_di(chiave: String) -> int:
	var n := 0
	for c in stati_cambiati:
		if c[0] == chiave:
			n += 1
	return n
