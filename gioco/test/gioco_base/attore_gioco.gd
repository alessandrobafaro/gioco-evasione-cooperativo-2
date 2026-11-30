extends SceneTree
## Attore di una prova a più processi dei sistemi di base (vedi prova_rete.sh). Come test/rete/attore.gd, ma con il
## gioco vero: Giocatori, Sim, Edificio, Arredi e i sistemi delle regole veri. Uso:
##   godot --headless --path gioco -s res://test/gioco_base/attore_gioco.gd -- --copione res://test/gioco_base/copioni/server.gd \
##         --nome Anna --dir /tmp/prova --porta 26100
## Il copione ha `func esegui(a) -> void`. I processi si aspettano con barriere fatte di file in --dir; alla fine ognuno
## scrive `esito.<nome>` ("OK" o i controlli falliti) ed esce con 0 o 1. Gli errori di script fanno fallire la prova.

var nome := ""
var dir := ""
var porta := 0
var arg: Dictionary = {}
var rete: Node
var gioco: Node
var errori: PackedStringArray = []
var messaggi: Array = []               # [testo, a, tipo, chi] arrivati con Rete.evento &"messaggio"
var registro := Registro.new()

var _t0 := 0
var _finito := false


class Registro extends Logger:
	var errori: Array[String] = []
	var _m := Mutex.new()

	func _log_error(funzione: String, file: String, riga: int, codice: String, motivo: String, _n: bool, tipo: int, _b: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_WARNING:
			return
		_m.lock()
		errori.append("%s (%s:%d %s)" % [motivo if motivo != "" else codice, file.get_file(), riga, funzione])
		_m.unlock()

	func _log_message(_messaggio: String, _errore: bool) -> void:
		pass


func _initialize() -> void:
	_t0 = Time.get_ticks_msec()
	OS.add_logger(registro)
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
	gioco = root.get_node("Gioco")
	rete.usa_upnp = false
	rete.evento.connect(func(n: StringName, ar: Dictionary) -> void:
		if n == &"messaggio":
			nota("messaggio per «%s»: %s" % [ar.get("a", ""), ar.get("testo", "")])
			messaggi.append([String(ar.get("testo", "")), String(ar.get("a", "")), String(ar.get("tipo", "")), String(ar.get("chi", ""))]))
	_vai.call_deferred()


func _vai() -> void:
	var limite := float(arg.get("limite", "240"))
	create_timer(limite).timeout.connect(func() -> void:
		controlla(false, "tempo scaduto (%d s)" % int(limite))
		fine())
	var copione: Object = load(arg.get("copione", "")).new()
	nota("parte il copione %s" % arg.get("copione", ""))
	await copione.esegui(self)
	fine()


func fine() -> void:
	if _finito:
		return
	_finito = true
	for e in registro.errori:
		errori.append("errore di script: " + e)
	OS.remove_logger(registro)
	scrivi("esito." + nome, "OK" if errori.is_empty() else "\n".join(errori))
	nota("FINE: " + ("tutto a posto" if errori.is_empty() else "%d controlli falliti" % errori.size()))
	var sim := root.get_node_or_null("Sim")
	if sim and sim.has_method("ferma"):
		sim.call("ferma")
	rete.esci()
	quit(0 if errori.is_empty() else 1)


# --- attrezzi ----------------------------------------------------------------------------------------------------

func nota(t: String) -> void:
	print("[%s %7.2f] %s" % [nome, (Time.get_ticks_msec() - _t0) / 1000.0, t])


func controlla(cond: bool, cosa: String) -> bool:
	if cond:
		nota("ok: " + cosa)
	else:
		errori.append(cosa)
		nota("FALLITO: " + cosa)
	return cond


func aspetta(cond: Callable, secondi: float, cosa: String) -> bool:
	var scadenza := Time.get_ticks_msec() + int(secondi * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > scadenza:
			return controlla(false, "%s (entro %.0f s)" % [cosa, secondi])
		await process_frame
	return controlla(true, cosa)


func pausa(secondi: float) -> void:
	await create_timer(secondi).timeout


func barriera(nome_barriera: String, quanti: int, secondi: float = 90.0) -> bool:
	scrivi("b.%s.%s" % [nome_barriera, nome], "")
	nota("barriera %s…" % nome_barriera)
	var prefisso := "b.%s." % nome_barriera
	var ok: bool = await aspetta(func() -> bool: return conta_file(prefisso) >= quanti, secondi, "barriera " + nome_barriera)
	if not ok:
		nota("barriera mancata: smetto qui")
		fine()
	return ok


func scrivi(file: String, testo: String) -> void:
	var f := FileAccess.open(dir.path_join(file), FileAccess.WRITE)
	f.store_string(testo)
	f.close()


func esiste(file: String) -> bool:
	return FileAccess.file_exists(dir.path_join(file))


func conta_file(prefisso: String) -> int:
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if f.begins_with(prefisso):
			n += 1
	return n


# --- il gioco ------------------------------------------------------------------------------------------------------

func in_partita() -> bool:
	return current_scene != null and current_scene.scene_file_path == "res://scene/partita.tscn" \
		and gioco.get("oggetti") != null and gioco.get("interfaccia") != null


func giocatore(p: String) -> Node:
	return gioco.call("giocatore", p)


func mio() -> String:
	return rete.call("mio_personaggio")


## Mette il MIO personaggio (o uno libero, se sono il server) in un punto di pianta, girato verso `dir` (gradi).
func metti(p: String, piano: String, x: float, y: float, gradi: float, quota: float = NAN) -> void:
	var mondo: Node = root.get_node("Mondo")
	var g := giocatore(p)
	var pos: Vector3 = mondo.call("a_mondo", piano, x, y, 0.02)
	if not is_nan(quota):
		pos.y = quota
	g.call("teletrasporta", pos, float(mondo.call("rot_y", gradi)))
	var rig: Node = null
	for n in get_nodes_in_group("telecamera_giocatore"):
		rig = n
	if rig and rig.get("bersaglio") == g:
		rig.set("imbardata", g.rotation.y)
	await pausa(0.4)


func premi(azione: String, secondi: float = 0.0) -> void:
	await process_frame
	Input.action_press(azione)
	if secondi > 0.0:
		await pausa(secondi)
	else:
		await process_frame
		await process_frame
	Input.action_release(azione)
	await process_frame


## Un sistema delle regole: "oggetti", "interazioni", "porte", "movimenti", "interfaccia".
func sistema(nome_sistema: String) -> Node:
	return gioco.get(nome_sistema)


func a_tiro() -> String:
	var ia := sistema("interazioni")
	return String(ia.call("a_tiro").get("id", "")) if ia else ""


func inv(p: String) -> Dictionary:
	return gioco.call("inventario", p)


## Un messaggio per me (o per tutti) che contiene `testo` è arrivato?
func messaggio_arrivato(testo: String) -> bool:
	for m in messaggi:
		if testo in String(m[0]) and (m[1] == "" or m[1] == mio()):
			return true
	return false
