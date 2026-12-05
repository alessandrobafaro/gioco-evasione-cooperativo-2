extends Node
## Prova senza schermo dei suoni (src/suoni/, dati/suoni.json; ARCHITETTURA.md, «I suoni») nella partita intera aperta
## da sola (server locale, A). Senza schermo Suoni non suona (attivo() è false) ma registra ogni richiesta: la prova
## conta le richieste (Suoni.registro, Suoni.conta). Per il tetto delle voci accende Suoni.forza_attivo (il driver
## audio è Dummy: i nodi ci sono, il suono no).
##  1. i dati: ogni file esiste e si carica, ogni evento che le sezioni nominano esiste, i bus ci sono
##  2. senza schermo: nessun nodo audio, nessun ascoltatore
##  3. la superficie sotto i piedi in punti noti (cella, ballatoio, cortile, campo, docce, mensa, cunicolo, scala…)
##  4. le porte: ogni porta ha una classe con i suoi eventi; apri, chiudi accanto, si richiude da sola (sbatte),
##     serratura e mazzo per tipo, la porta chiusa a chiave (Interazioni.negata)
##  5. gli oggetti: nuovo in mano, bere, lascia, prendi, Q (tasca), dal distributore, armadietto, cestino; ogni
##     contenitore ha una classe
##  6. le voci: stessa voce e intonazione per la stessa persona, guardia per gli agenti, i versi dalle frasi, la frase
##     ripetuta suona una volta, il messaggio di un agente borbotta dove sta lui
##  7. i passi: camminando, a tempo, sul pavimento giusto
##  8. l'ambiente: le lavatrici vicine a ciclo, il buio le ferma (e lo stacco), l'allarme, la campanella
##  9. il tetto delle voci e le priorità (forza_attivo)
## 10. le opzioni sui bus, il silenzio senza fuoco
## 11. il giorno nuovo: notte muta, niente scoppio di suoni la mattina
## 12. il costo per fotogramma (persone della giornata, quattro giocatori) e i nodi orfani
## Uso: strumenti/prova.sh res://test/suoni/prova_suoni.tscn [-- --solo 3,4]

const Voci := preload("res://src/suoni/voci.gd")
const OPZIONI_PROVA := "user://prova_suoni_opzioni.cfg"
## Le parti che toccano solo i suoni (per il controllo dei nodi orfani): senza schermo, superfici, passi, ambiente,
## tetto delle voci, opzioni, costo.
const SOLO_SUONI := [2, 3, 7, 8, 9, 10, 12]

var errori: PackedStringArray = []
var registro := Registro.new()
var partita: Node
var SP: Node          # Gioco.suoni
var O: Node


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


func ok(cond: bool, cosa: String) -> bool:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)
	return cond


func aspetta(secondi: float) -> void:
	await get_tree().create_timer(secondi).timeout


func finche(cond: Callable, secondi: float) -> bool:
	var fine := Time.get_ticks_msec() + int(secondi * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > fine:
			return false
		await get_tree().process_frame
	return true


func metti(p: String, piano: String, x: float, y: float, dir: float) -> void:
	var ui: Node = Gioco.interfaccia
	if ui and ui.modale_aperto():
		ui.chiudi_riquadri()          # (la frase di un agente apre il riquadro: fermi finché non si chiude)
	var g := Gioco.giocatore(p)
	g.teletrasporta(Mondo.a_mondo(piano, x, y, 0.02), Mondo.rot_y(dir))
	var rig := TelecameraGiocatore.di(g)
	if rig and rig.bersaglio == g:
		rig.imbardata = g.rotation.y
	await aspetta(0.35)


## Le richieste registrate da `da` (ms) in poi; `evento` può finire con «*» (prefisso); `dove` e `raggio` filtrano per
## posizione (solo i suoni del mondo).
func richieste(evento: String, da: int, dove: Variant = null, raggio: float = 2.0) -> Array:
	var out := []
	var pre := evento.ends_with("*")
	var e := evento.trim_suffix("*")
	for r in Suoni.registro:
		if int(r["t"]) < da:
			continue
		var ev := String(r["evento"])
		if (pre and not ev.begins_with(e)) or (not pre and ev != e):
			continue
		if dove is Vector3:
			if not r["dove"] is Vector3 or (r["dove"] as Vector3).distance_to(dove) > raggio:
				continue
		out.append(r)
	return out


func quante(evento: String, da: int, dove: Variant = null, raggio: float = 2.0) -> int:
	return richieste(evento, da, dove, raggio).size()


func nodi_audio() -> int:
	var r := get_tree().root
	return r.find_children("*", "AudioStreamPlayer", true, false).size() \
		+ r.find_children("*", "AudioStreamPlayer3D", true, false).size() \
		+ r.find_children("*", "AudioListener3D", true, false).size()


func _ready() -> void:
	OS.add_logger(registro)
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await aspetta(1.0)
	SP = Gioco.suoni
	O = Gioco.oggetti
	ok(SP != null and SP.get_parent() != null, "Gioco.suoni c'è (in Partita/Regole)")
	if SP == null:
		get_tree().quit(1)
		return
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	Gioco.giornata.durata_esito = 1.0
	Gioco.giornata.durata_notte = 1.0
	Rete.chiedi_personaggio("A")
	# il silenzio dell'inizio (SILENZIO_INIZIO, contato a fotogrammi)
	ok(await finche(func() -> bool: return not SP.zitto(), 20.0), "il silenzio dell'inizio finisce")
	await aspetta(0.3)
	var a := OS.get_cmdline_user_args()
	var scelte := a[a.find("--solo") + 1].split(",") if a.has("--solo") and a.find("--solo") + 1 < a.size() else PackedStringArray()
	var prove := [_dati, _senza_schermo, _superfici, _porte, _oggetti, _voci, _passi, _ambiente, _tetto, _opzioni,
		_giorno_nuovo, _costo]
	for i in prove.size():
		if scelte.is_empty() or str(i + 1) in scelte:
			var orfani := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			await prove[i].call()
			await aspetta(0.1)
			var dopo := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			# le parti che toccano solo i suoni non devono lasciare nodi orfani (gli oggetti e il giorno nuovo ne
			# lasciano di loro: i modelli degli oggetti che la vista tiene da parte)
			if i + 1 in SOLO_SUONI:
				ok(dopo <= orfani, "   nessun nodo orfano in più dopo questa parte (%d → %d)" % [orfani, dopo])
			else:
				print("   (nodi orfani: %d → %d, non dei suoni)" % [orfani, dopo])
	for e in registro.errori:
		errori.append("errore durante la prova: " + e)
	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	Sim.ferma()
	get_tree().quit(0 if errori.is_empty() else 1)


# =====================================================================================================================

func _dati() -> void:
	print("\n1. i dati")
	ok(Suoni.eventi.size() > 100, "eventi caricati: %d" % Suoni.eventi.size())
	var file := Suoni.tutti_i_file()
	var mancano := []
	var vuoti := []
	var secondi := 0.0
	for f in file:
		if not ResourceLoader.exists(f):
			mancano.append(f)
			continue
		var s := load(f) as AudioStream
		if s == null or s.get_length() <= 0.0:
			vuoti.append(f)
		else:
			secondi += s.get_length()
	ok(mancano.is_empty(), "ogni file dei dati c'è (%d file)%s" % [file.size(), "" if mancano.is_empty() else ": mancano %s" % [mancano.slice(0, 5)]])
	ok(vuoti.is_empty(), "ogni file si carica ed è lungo più di zero (%.0f s in tutto)%s" % [secondi, "" if vuoti.is_empty() else ": %s" % [vuoti.slice(0, 5)]])
	ok(Array(Suoni.espandi("a{0-2}.ogg")) == ["a0.ogg", "a1.ogg", "a2.ogg"] and Array(Suoni.espandi("b{08-10}")) == ["b08", "b09", "b10"] \
		and Array(Suoni.espandi("c{,2}")) == ["c", "c2"], "gli intervalli dei nomi dei file ({0-2}, {08-10}, {,2})")
	# ogni bus c'è e va nel Master; ogni evento ha un bus che c'è e valori sensati
	var bus_ok := true
	for b in Suoni.BUS:
		var i := AudioServer.get_bus_index(b)
		bus_ok = bus_ok and i > 0 and AudioServer.get_bus_send(i) == &"Master"
	ok(bus_ok, "i bus %s ci sono e vanno nel Master" % [Suoni.BUS])
	var strani := []
	for n in Suoni.eventi:
		var e: Dictionary = Suoni.eventi[n]
		if AudioServer.get_bus_index(e["bus"]) < 0 or float(e["volume"]) < -40.0 or float(e["volume"]) > 24.0 \
				or (e["file"] as PackedStringArray).is_empty() or float(e["distanza"]) < 0.0:
			strani.append(n)
	ok(strani.is_empty(), "ogni evento ha file, un bus che c'è, volume fra -40 e +24 dB%s" % ("" if strani.is_empty() else ": %s" % [strani]))
	# ogni evento che le sezioni nominano
	var nominati := {}
	for v in Suoni.sezione("superfici").get("eventi", {}).values():
		nominati[v] = "superfici"
	for a in Suoni.sezione("passi").get("andature", {}).values():
		if a.has("evento"):
			nominati[a["evento"]] = "passi.andature"
	nominati[Suoni.sezione("passi").get("agenti", {}).get("evento", "")] = "passi.agenti"
	for x in Suoni.sezione("oggetti").get("consumi", {}).values():
		nominati[x] = "oggetti.consumi"
	for r in Suoni.sezione("scena").get("tenute", {}).values():
		for k in ["inizio", "ciclo", "fine"]:
			if r.has(k):
				nominati[r[k]] = "scena.tenute"
	for x in Suoni.sezione("scena").get("pose", {}).values():
		nominati[x] = "scena.pose"
	for m in Suoni.sezione("ambiente").get("macchine", []):
		nominati[m["evento"]] = "ambiente.macchine"
	for r in Suoni.sezione("ambiente").get("casuali", []):
		if r.has("evento"):
			nominati[r["evento"]] = "ambiente.casuali"
	for k in ["ventole", "generatore"]:
		nominati[Suoni.sezione("ambiente").get(k, {}).get("evento", "ventola")] = "ambiente." + k
	for x in Suoni.sezione("ambiente").get("montacarichi", {}).values():
		nominati[x] = "ambiente.montacarichi"
	for r in Suoni.sezione("via1").get("chiavi", {}).values():
		for x in r.get("valori", {}).values():
			nominati[x] = "via1"
	for cl in Suoni.sezione("contenitori").get("classi", {}).values() + Suoni.sezione("contenitori").get("serie", {}).values():
		if not Suoni.esiste("apri_" + cl) or not Suoni.esiste("chiudi_" + cl):
			if not Suoni.esiste("metti_" + cl):
				nominati["apri_" + cl + " (o metti_)"] = "contenitori"
	for x in ["apri_generico", "chiudi_generico", "prendi_generico", "posa_generico", "porta_serratura", "porta_elettrica",
			"porta_mazzo_chiavi", "porta_chiusa", "porta_chiusa_metallo", "porta_fermaporta", "allarme", "allarme_inizio",
			"campanella", "fischietto", "perquisizione", "vittoria", "sconfitta", "notte", "sguardo_inizio", "sguardo_scoperto",
			"sguardo_richiamo", "stacco_corrente", "riattacco_corrente", "distributore_moneta", "distributore_caduta",
			"tasca", "dai", "cade_duro", "cade_morbido", "tonfo", "metti_scivolo", "tv_accendi", "tv_brusio", "carrello_ruote",
			"ui_sopra", "ui_clic", "ui_apri", "ui_chiudi", "ui_avviso", "ui_indizio", "ui_scorri", "ui_minimappa",
			"ui_taccuino_apri", "ui_taccuino_chiudi", "ui_mappa_apri", "ui_entra", "ui_esce"]:
		nominati[x] = "codice"
	for m in Suoni.sezione("oggetti").get("materiali", {}).values():
		for cosa in ["prendi_", "posa_"]:
			nominati[cosa + m] = "oggetti.materiali"
	var assenti := []
	for n in nominati:
		if String(n) != "" and not Suoni.esiste(String(n)):
			assenti.append("%s (%s)" % [n, nominati[n]])
	ok(assenti.is_empty(), "ogni evento nominato dalle sezioni e dal codice c'è (%d)%s" % [nominati.size(), "" if assenti.is_empty() else ": %s" % [assenti]])
	# le voci: un file per ogni voce e verso
	var v: Dictionary = Suoni.sezione("voci")
	var toni_mancanti := []
	for voce_ in [String(v["guardia"])] + Array(v["voci"]):
		for t in v["toni"]:
			if not Suoni.esiste("voce_%s_%s" % [voce_, t]):
				toni_mancanti.append("%s/%s" % [voce_, t])
	ok(toni_mancanti.is_empty(), "%d voci × %d versi, ognuno con il suo evento" % [Array(v["voci"]).size() + 1, Array(v["toni"]).size()])
	ok(Suoni.eventi["voce_media_hmm"]["bus"] == "Voci" and Suoni.eventi["ui_clic"]["bus"] == "Interfaccia" \
		and Suoni.eventi["lavatrice"]["bus"] == "Ambiente" and Suoni.eventi["passo_cemento"]["bus"] == "Effetti",
		"i bus: voci → Voci, interfaccia → Interfaccia, macchine → Ambiente, passi → Effetti")


func _senza_schermo() -> void:
	print("\n2. senza schermo")
	ok(not Suoni.attivo(), "Suoni.attivo() è false senza schermo (driver audio %s)" % AudioServer.get_driver_name())
	var t0 := Time.get_ticks_msec()
	var g := Gioco.giocatore("A")
	for i in 5:
		Suoni.suona("posa_generico", g.global_position + Vector3(1, 0, 0))
		Suoni.suona("ui_clic")
	Suoni.avvia_ciclo("prova", "lavatrice", g.global_position)
	await get_tree().process_frame
	ok(quante("posa_generico", t0) == 5 and quante("ui_clic", t0) == 5, "le richieste si contano lo stesso (5 + 5)")
	ok(Suoni.ciclo_attivo("prova") and nodi_audio() == 0, "il ciclo è segnato ma non c'è nessun nodo audio (%d) né ascoltatore" % nodi_audio())
	Suoni.ferma_ciclo("prova", 0.0)
	ok(Suoni.suonate == 0, "nessun suono suonato davvero (%d)" % Suoni.suonate)


func _superfici() -> void:
	print("\n3. le superfici")
	var P: Node = SP.passi
	var punti := [
		["cella C1", Mondo.a_mondo("pt", 15.0, 1.8), "pavimento"],
		["sala comune", Mondo.a_mondo("pt", 20.0, 6.0), "pavimento"],
		["ballatoio", Mondo.a_mondo("p1", 20.0, 4.3), "metallo"],
		["scala A14 (a metà)", Vector3(37.0, 1.8, 6.0), "metallo"],
		["cortile", Mondo.a_mondo("pt", 15.0, 14.0), "cemento"],
		["campo", Mondo.a_mondo("pt", 27.0, 21.0), "erba"],
		["docce", Mondo.a_mondo("pt", 5.0, 2.5), "piastrelle"],
		["mensa", Mondo.a_mondo("pt", 5.0, 16.0), "piastrelle"],
		["officina", Mondo.a_mondo("pt", 18.0, 40.0), "cemento"],
		["sala controllo", Mondo.a_mondo("p1", 48.0, 2.5), "linoleum"],
		["tetto", Mondo.a_mondo("t", 20.0, 6.0), "ghiaia"],
		["lavanderia (seminterrato)", Mondo.a_mondo("s", 5.0, 18.0), "cemento"],
		["cunicolo", Vector3(20.0, -4.6, 30.0), "terra"],
	]
	for p in punti:
		var s := String(P.superficie(p[1]))
		ok(s == p[2], "%s: %s → %s" % [p[0], s, Suoni.sezione("superfici")["eventi"].get(s, "?")])


# ---------------------------------------------------------------------------------------------------- porte

func _porta(cond: Callable) -> Porta:
	for id in Gioco.edificio().porte():
		var p: Porta = Gioco.edificio().porte()[id]
		if cond.call(p):
			return p
	return null


func _porte() -> void:
	print("\n4. le porte")
	var PS: Node = SP.porte
	var classi := {}
	var senza := []
	for id in Gioco.edificio().porte():
		var p: Porta = Gioco.edificio().porte()[id]
		var cl := String(PS.classe(p))
		classi[cl] = int(classi.get(cl, 0)) + 1
		if PS._evento(cl, "apri") == "" or PS._evento(cl, "chiudi") == "":
			senza.append(id)
	ok(senza.is_empty(), "ogni porta ha i suoi eventi; classi: %s" % [classi])
	ok(classi.size() >= 6, "almeno 6 classi di porte diverse (%d)" % classi.size())
	var g := Gioco.giocatore("A")
	await metti("A", "pt", 27.0, 30.0, 0.0)   # in mezzo al cortile, lontano dalle porte
	# una porta per tipo: libera, chiave, chiusa, elettrica
	for tipo in ["libera", "chiusa", "chiave", "elettrica"]:
		var p := _porta(func(q: Porta) -> bool: return PS._tipo(q.id) == tipo and q.tipo != "botola" and not q.aperta \
			and q.global_position.distance_to(g.global_position) > 6.0 and Gioco.porte.fermaporta(q.id) == "")
		if p == null:
			ok(tipo == "elettrica", "c'è una porta «%s» per la prova" % tipo)
			continue
		var cl := String(PS.classe(p))
		var t0 := Time.get_ticks_msec()
		Gioco.porte.apri(p.id, 0.0)
		await aspetta(0.4)
		var corrente: bool = Gioco.porte.corrente()
		ok(quante(PS._evento(cl, "apri"), t0, p.global_position) >= 1, "%s («%s», %s): apri suona %s" % [p.id, tipo, cl, PS._evento(cl, "apri")])
		var serr := quante("porta_serratura", t0, p.global_position)
		var mazzo := quante("porta_mazzo_chiavi", t0, p.global_position)
		var elet := quante("porta_elettrica", t0, p.global_position)
		ok((serr >= 1) == (tipo in ["chiave", "chiusa"]) and (mazzo >= 1) == (tipo == "chiusa") and (elet >= 1) == (tipo == "elettrica" and corrente),
			"   serratura %d, mazzo %d, ronzio elettrico %d (come vuole il tipo)" % [serr, mazzo, elet])
		# richiusa da chi le sta accanto: «chiudi»
		await metti("A", p.piano, Mondo.a_pianta(p.global_position).x + 0.9, Mondo.a_pianta(p.global_position).y + 0.9, 0.0)
		var t1 := Time.get_ticks_msec()
		Gioco.porte.chiudi(p.id)
		await aspetta(0.4)
		var chiudi := quante(PS._evento(cl, "chiudi"), t1, p.global_position)
		var sbatte := quante(PS._evento(cl, "sbatte"), t1, p.global_position) if PS._evento(cl, "sbatte") != PS._evento(cl, "chiudi") else 0
		ok(chiudi >= 1 and sbatte == 0, "   richiusa da chi è accanto: %s (%d), non sbatte (%d)" % [PS._evento(cl, "chiudi"), chiudi, sbatte])
		await metti("A", "pt", 27.0, 30.0, 0.0)
	# si richiude da sola, senza nessuno accanto: sbatte
	var ps := _porta(func(q: Porta) -> bool: return PS._evento(PS.classe(q), "sbatte") != PS._evento(PS.classe(q), "chiudi") \
		and PS._tipo(q.id) == "libera" and not q.aperta and q.global_position.distance_to(g.global_position) > 6.0 and q.tipo != "botola")
	if ok(ps != null, "c'è una porta che sbatte"):
		var cl := String(PS.classe(ps))
		Gioco.porte.apri(ps.id, 0.6)
		await aspetta(0.3)
		var t2 := Time.get_ticks_msec()
		ok(await finche(func() -> bool: return not Gioco.porte.aperta(ps.id), 4.0), "%s si richiude da sola" % ps.id)
		await aspetta(0.3)
		ok(quante(PS._evento(cl, "sbatte"), t2, ps.global_position) >= 1, "   e sbatte (%s)" % PS._evento(cl, "sbatte"))
	# la porta chiusa a chiave: E su una porta che non si apre
	var pc := _porta(func(q: Porta) -> bool: return PS._tipo(q.id) == "chiusa")
	if pc:
		var t3 := Time.get_ticks_msec()
		Gioco.interazioni.negata.emit("porta:" + pc.id, "Chiusa a chiave.")
		var ev := "porta_chiusa_metallo" if PS.classe(pc) in Suoni.sezione("porte").get("chiusa_metallo", []) else "porta_chiusa"
		ok(quante(ev, t3, pc.global_position) == 1 and quante("ui_avviso", t3) == 0, "E su %s chiusa a chiave: %s, una volta, senza l'avviso" % [pc.id, ev])
		Gioco.interazioni.negata.emit("cont:prova", "Adesso no.")
		ok(quante("ui_avviso", t3) == 1, "E su un'altra cosa che non si può: l'avviso dell'interfaccia")
	# lo stato iniziale non suona: una porta messa subito (imposta_subito) non fa niente
	var pi := _porta(func(q: Porta) -> bool: return not q.aperta and q.tipo != "botola")
	await aspetta(0.1)
	var t4 := Time.get_ticks_msec()
	pi.imposta_subito(true)
	pi.imposta_subito(false)
	ok(quante("porta_*", t4, pi.global_position) == 0, "una porta messa subito com'era (chi entra, il giorno nuovo) non suona")


# ---------------------------------------------------------------------------------------------------- oggetti

func _oggetti() -> void:
	print("\n5. gli oggetti")
	var g := Gioco.giocatore("A")
	await metti("A", "pt", 24.5, 6.0, 0.0)
	var t0 := Time.get_ticks_msec()
	ok(O.crea_addosso("A", "bottiglia_acqua") == "", "una bottiglia nuova in mano")
	await aspetta(0.1)
	var id: String = O.in_mano("A")
	ok(quante("prendi_bottiglia", t0, g.global_position, 2.0) == 1 and quante("distributore_*", t0) == 0, "   prendi_bottiglia, una volta (lontano dai distributori)")
	var t1 := Time.get_ticks_msec()
	O.cambia_tipo(id, "bottiglia_vuota")
	await aspetta(0.1)
	ok(quante("bevi", t1, g.global_position) == 1, "bevuta (il tipo cambia in mano): bevi")
	var t2 := Time.get_ticks_msec()
	ok(O.lascia("A") == "", "lasciata a terra")
	await aspetta(0.1)
	ok(quante("posa_bottiglia", t2, g.global_position, 2.5) == 1, "   posa_bottiglia")
	var t3 := Time.get_ticks_msec()
	ok(O.prendi("A", id) == "", "ripresa")
	await aspetta(0.1)
	ok(quante("prendi_bottiglia", t3, g.global_position) == 1, "   prendi_bottiglia")
	O.crea_addosso("A", "libro")
	await aspetta(0.4)          # (il libro nuovo in mano ha mandato in tasca la bottiglia: un «tasca» anche lui)
	var t4 := Time.get_ticks_msec()
	ok(O.scorri("A") == "", "Q: la mano in tasca e la tasca in mano")
	await aspetta(0.1)
	ok(quante("tasca", t4) == 1 and quante("ui_scorri", t4) == 1, "   tasca una volta sola per due oggetti (%d), e il clic dell'interfaccia (mio)" % quante("tasca", t4))
	for x in [O.in_mano("A")] + O.di("A")["tasche"]:
		if x != "":
			O.togli(x)
	await aspetta(0.1)
	# dal distributore della sala comune (davanti, verso nord)
	await metti("A", "pt", 29.2, 6.6, 270.0)
	var t5 := Time.get_ticks_msec()
	O.crea_addosso("A", "merendina")
	await aspetta(1.0)
	ok(quante("distributore_moneta", t5) == 1 and quante("distributore_caduta", t5) == 1 and quante("prendi_*", t5) == 0,
		"una merendina nuova accanto al distributore: moneta e caduta, non «prendi»")
	var t6 := Time.get_ticks_msec()
	O.cambia_tipo(O.in_mano("A"), "cartaccia")
	await aspetta(0.1)
	ok(quante("scarta", t6) == 1, "mangiata: scarta")
	var t7 := Time.get_ticks_msec()
	ok(O.metti_dentro("A", "cestino_sala_comune") == "", "la cartaccia nel cestino della sala comune")
	await aspetta(0.1)
	ok(quante("metti_cestino", t7, O.punto_contenitore("cestino_sala_comune"), 1.5) == 1, "   metti_cestino, al cestino")
	# un armadietto (serie «armadietti»)
	var arm := "cella_C4_armadietto_2"
	var t8 := Time.get_ticks_msec()
	O.apri_contenitore(arm, true, "A")
	await aspetta(0.2)
	O.apri_contenitore(arm, false, "A")
	await aspetta(0.2)
	ok(SP.classe_contenitore(arm) == "armadietto" and quante("apri_armadietto", t8, O.punto_contenitore(arm), 1.5) == 1 \
		and quante("chiudi_armadietto", t8, O.punto_contenitore(arm), 1.5) == 1, "l'armadietto: apri_armadietto e chiudi_armadietto, lì")
	# ogni contenitore ha una classe (o il generico)
	var classi := {}
	for c in O.contenitori:
		var cl := String(SP.classe_contenitore(c))
		classi[cl] = int(classi.get(cl, 0)) + 1
	ok(classi.size() >= 6, "contenitori per classe: %s" % [classi])
	# un oggetto nato a terra (la mattina, la via) non suona
	var t9 := Time.get_ticks_msec()
	var c1: String = O.crea("cartaccia", {"a": "terra", "pos": Mondo.a_mondo("pt", 20.0, 6.0, 0.0), "rot": 0.0})
	await aspetta(0.1)
	ok(quante("*", t9, Mondo.a_mondo("pt", 20.0, 6.0, 0.0), 1.0) == 0, "un oggetto che nasce a terra non suona")
	O.togli(c1)


# ---------------------------------------------------------------------------------------------------- voci

func _voci() -> void:
	print("\n6. le voci")
	var v: Dictionary = Suoni.sezione("voci")
	var voci := {}
	var stabile := true
	for pe in Sim.persone:
		var c := String(pe["codice"])
		var vv := Voci.voce_di(v, c, String(pe["tipo"]))
		stabile = stabile and vv == Voci.voce_di(v, c, String(pe["tipo"])) and Voci.intonazione_di(v, c) == Voci.intonazione_di(v, c)
		if String(pe["tipo"]) == "agente":
			stabile = stabile and vv == "guardia"
		voci[vv] = int(voci.get(vv, 0)) + 1
	ok(stabile, "ogni persona ha sempre la stessa voce e intonazione; gli agenti la «guardia»")
	ok(voci.size() >= 4, "le voci fra le %d persone: %s" % [Sim.persone.size(), voci])
	ok(Voci.voce_di(v, "D7", "detenuto") == Voci.voce_di(v, "D7", "detenuto") and absf(Voci.intonazione_di(v, "D7") - 1.0) <= 0.0401,
		"l'intonazione si sposta al più del 4 %% (D7: %.3f)" % Voci.intonazione_di(v, "D7"))
	var frasi := [["Sì, va bene.", false, "hm-hm-si"], ["No.", false, "mm-mm-no"], ["Non ci penso nemmeno", false, "mm-mm-no"],
		["Nonna Pina mi ha scritto una lettera lunga", false, "frase-"], ["Dove vai?", false, "hm-domanda"],
		["Mah, chissà…", false, "hmmm-pensa"], ["Fermo!", true, "hrrm"], ["Fermo!", false, "ah"], ["Ciao", false, "hmm"],
		["Ah ah, bella questa", false, "heh-heh"]]
	for f in frasi:
		var t := Voci.tono_di(v, f[0], f[1])
		ok(t.begins_with(String(f[2])), "«%s»%s → %s" % [f[0], " (agente)" if f[1] else "", t])
	# la stessa frase due volte (fumetto e messaggio, a più giocatori): un borbottio solo
	var pe: Dictionary = Sim.persone[0]
	var dove := Gioco.giocatore("A").global_position + Vector3(2, 1.5, 0)
	var t0 := Time.get_ticks_msec()
	SP.parla(pe, "Una frase di prova, unica.", dove)
	SP.parla(pe, "Una frase di prova, unica.", dove)
	var atteso := "voce_%s_%s" % [Voci.voce_di(v, String(pe["codice"]), String(pe["tipo"])), Voci.tono_di(v, "Una frase di prova, unica.", String(pe["tipo"]) == "agente")]
	ok(quante("voce_*", t0) == 1 and quante(atteso, t0, dove, 0.1) == 1, "la stessa frase due volte: un borbottio solo (%s)" % atteso)
	# il messaggio di un agente (Gioco.messaggio «frase» con il suo nome): borbotta la guardia, dove sta lui
	var ag := {}
	for p in Sim.persone:
		if String(p["tipo"]) == "agente" and p.get("visibile", false):
			ag = p
			break
	if ok(not ag.is_empty(), "c'è un agente visibile"):
		var t1 := Time.get_ticks_msec()
		Gioco.messaggio("Tu, fermati subito!", "A", "frase", String(ag["nome"]))
		await aspetta(0.2)
		var pos := Mondo.a_mondo(String(ag["piano"]), float(ag["x"]), float(ag["y"]))
		ok(quante("voce_guardia_*", t1, pos, 3.0) == 1, "«Tu, fermati subito!» di %s: voce_guardia_%s, dove sta lui" % [ag["nome"], Voci.tono_di(v, "Tu, fermati subito!", true)])


# ---------------------------------------------------------------------------------------------------- passi

func _passi() -> void:
	print("\n7. i passi")
	await metti("A", "pt", 23.0, 4.6, 0.0)      # verso est, fra i tavoli e le celle
	var g := Gioco.giocatore("A")
	var da := g.global_position
	var t0 := Time.get_ticks_msec()
	# dove sta A a ogni fotogramma: un passo è suo se sta ai suoi piedi in quel momento (le persone vicine ne fanno altri)
	var tracce := {}
	var an: AnimationPlayer = g.figura().call("animatore")
	var ciclo := 0.0              # quanto dura un ciclo del passo adesso (s): durata della clip / velocità
	Input.action_press("muovi_avanti")
	while Time.get_ticks_msec() - t0 < 2000:
		tracce[Time.get_ticks_msec()] = g.global_position
		if an.current_animation == "cammina" and an.speed_scale > 0.0:
			ciclo = an.current_animation_length / an.speed_scale
		await get_tree().process_frame
	Input.action_release("muovi_avanti")
	await aspetta(0.3)
	var a := g.global_position
	var miei := []
	var altro := 0
	for r in richieste("passo_*", t0):
		if not r["dove"] is Vector3:
			continue
		var vicino := -1
		for ts in tracce:
			if vicino < 0 or absi(int(ts) - int(r["t"])) < absi(vicino - int(r["t"])):
				vicino = int(ts)
		var p: Vector3 = r["dove"]
		if vicino >= 0 and absi(vicino - int(r["t"])) < 40 and p.distance_to(tracce[vicino]) < 0.2:
			if r["evento"] == "passo_cemento":
				miei.append(int(r["t"]) - t0)
			else:
				altro += 1
	var metri := da.distance_to(a)
	ok(metri > 2.0, "A ha camminato %.1f m" % metri)
	# a tempo con i piedi: due appoggi per ciclo («fasi» di cammina), quindi uno ogni mezzo ciclo
	var intervalli := []
	for i in range(1, miei.size()):
		intervalli.append(int(miei[i]) - int(miei[i - 1]))
	intervalli.sort()
	var mediano: float = float(intervalli[intervalli.size() / 2]) if not intervalli.is_empty() else 0.0
	var atteso := ciclo * 1000.0 / float((Suoni.sezione("passi")["fasi"]["cammina"] as Array).size())
	ok(miei.size() >= 4 and altro == 0, "passi di A in 2 s: %d, tutti passo_cemento (il pavimento della sala comune)" % miei.size())
	ok(atteso > 0.0 and absf(mediano - atteso) < atteso * 0.2,
		"a tempo con l'animazione: uno ogni %.0f ms (il ciclo «cammina» dura %.0f ms a questa velocità: due appoggi)" % [mediano, ciclo * 1000.0])
	# fermo: niente passi
	var t1 := Time.get_ticks_msec()
	await aspetta(0.8)
	var fermo := 0
	for r in richieste("passo_*", t1):
		if r["dove"] is Vector3 and (r["dove"] as Vector3).distance_to(g.global_position) < 0.8:
			fermo += 1
	ok(fermo == 0, "fermo: nessun passo (%d)" % fermo)
	ok(SP.passi.persone.size() <= int(Suoni.sezione("passi").get("persone_massimo", 10)), "persone ascoltate per i passi: %d (al più %d)" % [SP.passi.persone.size(), int(Suoni.sezione("passi").get("persone_massimo", 10))])


# ---------------------------------------------------------------------------------------------------- ambiente

func _ambiente() -> void:
	print("\n8. l'ambiente")
	await metti("A", "s", 3.0, 15.0, 180.0)
	await aspetta(0.8)
	var lav := Suoni.cicli().filter(func(k: String) -> bool: return k.begins_with("amb:lavanderia_lavatrice"))
	ok(lav.size() >= 2, "in lavanderia le lavatrici vicine sono a ciclo: %s" % [lav])
	ok(Suoni.cicli().size() <= Suoni.CICLI_MASSIMI and Suoni.cicli().filter(func(k: String) -> bool: return k.begins_with("amb:") or k.begins_with("vent:")).size() <= int(Suoni.sezione("ambiente")["massimo"]),
		"al più %d macchine insieme (%d cicli)" % [int(Suoni.sezione("ambiente")["massimo"]), Suoni.cicli().size()])
	var t0 := Time.get_ticks_msec()
	Rete.imposta_stato("buio", true)
	await aspetta(0.8)
	ok(Suoni.cicli().filter(func(k: String) -> bool: return k.begins_with("amb:lavanderia_lavatrice")).is_empty(), "al buio le lavatrici tacciono")
	ok(quante("stacco_corrente", t0) == 1, "e si sente lo stacco della corrente")
	var t1 := Time.get_ticks_msec()
	Rete.imposta_stato("buio", null)
	await aspetta(0.8)
	ok(quante("riattacco_corrente", t1) == 1 and not Suoni.cicli().filter(func(k: String) -> bool: return k.begins_with("amb:lavanderia_lavatrice")).is_empty(),
		"torna la luce: il riattacco e le lavatrici")
	await metti("A", "pt", 27.0, 30.0, 0.0)
	await aspetta(0.6)
	ok(Suoni.cicli().filter(func(k: String) -> bool: return k.begins_with("amb:lavanderia")).is_empty(), "lontano (in cortile) non ci sono più")
	# l'allarme
	var t2 := Time.get_ticks_msec()
	Rete.imposta_stato("allarme", "Prova")
	await aspetta(0.2)
	ok(quante("allarme_inizio", t2) == 1 and Suoni.ciclo_attivo("allarme"), "l'allarme: l'inizio e la sirena a ciclo")
	Rete.imposta_stato("allarme", "Prova, ancora")
	await aspetta(0.2)
	ok(quante("allarme_inizio", t2) == 1, "   cambiare il motivo non lo fa ripartire")
	Rete.imposta_stato("allarme", null)
	await aspetta(0.2)
	ok(not Suoni.ciclo_attivo("allarme"), "   finito l'allarme la sirena si ferma")
	# la via 1: le sue chiavi hanno valori di ogni tipo (true / null, testi)
	var cisterna: Node3D = Gioco.arredi().trova("generatore_cisterna")
	var tv := Time.get_ticks_msec()
	Rete.imposta_stato("via1/valvola", true)
	Rete.imposta_stato("via1/valvola", null)
	Rete.imposta_stato("via1/botola", "smossa")
	Rete.imposta_stato("via1/botola", null)
	await aspetta(0.1)
	ok(quante("valvola", tv, cisterna.global_position + Vector3.UP, 0.5) == 2 and quante("botola_stride", tv) == 1,
		"via 1: la valvola chiusa e riaperta (true, null) suona due volte alla cisterna, la botola smossa una (%d, %d)" % [quante("valvola", tv), quante("botola_stride", tv)])
	# la campanella: a ogni inizio di fascia, due volte per la conta
	var fasce: Array = SP.ambiente.get("_fasce")
	var conta := -1.0
	var altra := -1.0
	var adesso := fmod(Sim.minuto(), 1440.0)
	for f in fasce:
		var lontana := absf(float(f[0]) - adesso) > 60.0
		# (una fascia qualunque, ma non allo stesso minuto di una conta: suonerebbe due volte)
		var con_conta := fasce.any(func(x: Array) -> bool: return float(x[0]) == float(f[0]) and String(x[2]) == "conta")
		if String(f[2]) == "conta" and conta < 0.0 and lontana:
			conta = float(f[0])
		elif not con_conta and altra < 0.0 and lontana:
			altra = float(f[0])
	if ok(conta > 0.0 and altra > 0.0, "fasce per la prova: %s (conta) e %s" % [conta, altra]):
		# l'orologio fermo durante la prova: nessuna fascia vera comincia intanto
		Sim.set("attiva", false)
		var t3 := Time.get_ticks_msec()
		SP.ambiente.campanella_al_minuto(altra - 0.5)
		SP.ambiente.campanella_al_minuto(altra + 0.2)
		ok(quante("campanella", t3) == 1, "inizio di una fascia: la campanella")
		await aspetta(0.05)
		var t4 := Time.get_ticks_msec()
		SP.ambiente.campanella_al_minuto(conta - 0.5)
		SP.ambiente.campanella_al_minuto(conta + 0.2)
		await aspetta(3.2)
		ok(quante("campanella", t4) == 2, "la conta: due volte (%d)" % quante("campanella", t4))
		var t5 := Time.get_ticks_msec()
		SP.ambiente.campanella_al_minuto(conta + 300.0)
		SP.ambiente.campanella_al_minuto(conta - 100.0)
		ok(quante("campanella", t5) == 0, "un salto dell'orologio (avanti di ore, indietro) non suona")
		Sim.set("attiva", true)


# ---------------------------------------------------------------------------------------------------- tetto delle voci

func _tetto() -> void:
	print("\n9. il tetto delle voci (forza_attivo)")
	await metti("A", "pt", 27.0, 30.0, 0.0)
	Suoni.forza_attivo = true
	await get_tree().process_frame
	await get_tree().process_frame
	var lungo: Dictionary = Suoni.eventi["allarme"]
	var finti := {"prova_basso": 1, "prova_medio": 5, "prova_alto": 9}
	for n in finti:
		var e := lungo.duplicate(true)
		e["distanza"] = 40.0
		e["priorita"] = finti[n]
		e["limite"] = 99
		e["gruppo"] = n
		e["ciclo"] = false
		Suoni.eventi[n] = e
	var e2 := lungo.duplicate(true)
	e2["gruppo"] = "prova_2d"
	e2["limite"] = 99
	Suoni.eventi["prova_2d"] = e2
	var a := Suoni.ascolto
	ok(a != Vector3.INF and get_tree().root.find_children("*", "AudioListener3D", true, false).size() == 1,
		"un ascoltatore solo, alla testa del personaggio (%.2f m sopra i piedi)" % (a.y - Gioco.giocatore("A").global_position.y))
	var x := Vector3(2, 0, 0)
	var riusciti := 0
	for i in 30:
		if Suoni.suona("prova_basso", a + x):
			riusciti += 1
	ok(Suoni.voci_attive().x == Suoni.VOCI_3D and riusciti == Suoni.VOCI_3D, "30 suoni del mondo insieme: ne suonano %d (tetto %d)" % [riusciti, Suoni.VOCI_3D])
	ok(Suoni.find_children("*", "AudioStreamPlayer3D", true, false).size() <= Suoni.VOCI_3D + Suoni.cicli().size(), "nodi 3D: %d (le voci si riusano)" % Suoni.find_children("*", "AudioStreamPlayer3D", true, false).size())
	ok(Suoni.suona("prova_medio", a + x * 3.0), "pieno: uno più importante prende la voce di uno meno importante")
	for i in 30:
		Suoni.suona("prova_alto", a + x)
	var alte := 0
	for v in Suoni._voci3d:
		if v["evento"] == "prova_alto":
			alte += 1
	ok(alte == Suoni.VOCI_3D, "pieno di importanti: tutte e %d le voci sono loro" % alte)
	ok(not Suoni.suona("prova_basso", a + x) and not Suoni.suona("prova_alto", a + x * 2.0), "pieno di importanti: uno meno importante, o uguale ma più lontano, non suona")
	ok(Suoni.suona("prova_alto", a + x * 0.5), "uguale ma più vicino: suona (prende la voce del più lontano)")
	Suoni.zittisci()
	Suoni.eventi["prova_basso"]["limite"] = 3
	for i in 6:
		Suoni.suona("prova_basso", a + x)
	ok(Suoni.voci_attive().x == 3, "il limite dell'evento (3): oltre, il nuovo prende la voce del più vecchio del gruppo (%d)" % Suoni.voci_attive().x)
	for i in 12:
		Suoni.suona("prova_2d")
	ok(Suoni.voci_attive().y == Suoni.VOCI_2D, "interfaccia: al più %d insieme (%d)" % [Suoni.VOCI_2D, Suoni.voci_attive().y])
	# i passi veri: un gruppo, al più il loro limite
	Suoni.zittisci()
	for i in 20:
		Suoni.suona("passo_cemento", a + Vector3(randf_range(-3, 3), -1.5, randf_range(-3, 3)))
	ok(Suoni.voci_attive().x <= int(Suoni.eventi["passo_cemento"]["limite"]), "20 passi insieme: al più %d voci (%d)" % [int(Suoni.eventi["passo_cemento"]["limite"]), Suoni.voci_attive().x])
	# oltre la distanza dell'evento non prende nemmeno una voce
	Suoni.zittisci()
	ok(not Suoni.suona("passo_cemento", a + Vector3(60, 0, 0)), "un passo a 60 m non suona (distanza %.0f m)" % float(Suoni.eventi["passo_cemento"]["distanza"]))
	# l'occlusione (A è in cortile): un altro piano, un'altra stanza, la stessa stanza
	ok(Suoni._occlusione(Vector3(a.x + 2.0, Mondo.QUOTA["p1"] + 1.0, a.z), "p1") == Suoni.OCCLUSIONE_PIANO
		and Suoni._occlusione(Mondo.a_mondo("pt", 20.0, 6.0, 1.0), "") == Suoni.OCCLUSIONE_STANZA
		and Suoni._occlusione(a + x, "")[1] == Suoni.SENZA_TAGLIO,
		"occlusione: dal piano di sopra %s, dalla sala comune %s, dal cortile niente" % [Suoni.OCCLUSIONE_PIANO, Suoni.OCCLUSIONE_STANZA])
	Suoni.zittisci()
	Suoni.suona("posa_generico", Vector3(a.x + 2.0, Mondo.QUOTA["p1"] + 1.0, a.z), {"piano": "p1"})
	var p1: AudioStreamPlayer3D = _player_che_suona()
	ok(p1 != null and p1.attenuation_filter_cutoff_hz < 1000.0, "il suono al piano di sopra suona smorzato (taglio %.0f Hz)" % [p1.attenuation_filter_cutoff_hz if p1 else 0.0])
	ok(p1 == null or p1.max_db >= 20.0, "i suoni 3D possono superare i 3 dB del massimo predefinito (max_db %.0f)" % [p1.max_db if p1 else 0.0])
	Suoni.zittisci()
	for n in finti.keys() + ["prova_2d"]:
		Suoni.eventi.erase(n)
	Suoni.forza_attivo = false


## La sola voce 3D che sta suonando (dopo uno zittisci e un suona), o null.
func _player_che_suona() -> AudioStreamPlayer3D:
	var ora := Time.get_ticks_msec()
	for v in Suoni._voci3d:
		if int(v["fine"]) > ora:
			return v["p"] as AudioStreamPlayer3D
	return null


# ---------------------------------------------------------------------------------------------------- opzioni

func _opzioni() -> void:
	print("\n10. le opzioni")
	var o: Node = Stile.opzioni()
	var file_prima: String = o.file
	o.file = OPZIONI_PROVA
	var prima := {}
	for k in Suoni.VOLUMI.keys() + ["muto_senza_fuoco"]:
		prima[k] = o.valore(k)
	ok(is_equal_approx(Suoni.volume_bus("Master"), linear_to_db(float(o.valore("volume_generale")))), "all'avvio il Master ha il volume generale delle opzioni (%.1f dB)" % Suoni.volume_bus("Master"))
	o.imposta("volume_effetti", 0.5)
	o.imposta("volume_ambiente", 2.0)
	o.imposta("volume_voci", 0.0)
	o.imposta("volume_interfaccia", 0.25)
	o.imposta("volume_generale", 0.7)
	ok(absf(Suoni.volume_bus("Effetti") - linear_to_db(0.5)) < 0.01, "effetti al 50 %%: %.1f dB" % Suoni.volume_bus("Effetti"))
	ok(absf(Suoni.volume_bus("Ambiente")) < 0.01 and float(o.valore("volume_ambiente")) == 1.0, "ambiente oltre il massimo: tagliato a 1 (0 dB)")
	ok(AudioServer.is_bus_mute(AudioServer.get_bus_index("Voci")), "voci a zero: il bus Voci è muto")
	ok(absf(Suoni.volume_bus("Interfaccia") - linear_to_db(0.25)) < 0.01 and absf(Suoni.volume_bus("Master") - linear_to_db(0.7)) < 0.01,
		"interfaccia al 25 %% (%.1f dB), generale al 70 %% sul Master (%.1f dB)" % [Suoni.volume_bus("Interfaccia"), Suoni.volume_bus("Master")])
	var c := ConfigFile.new()
	ok(c.load(OPZIONI_PROVA) == OK and float(c.get_value("opzioni", "volume_effetti", -1.0)) == 0.5, "si salvano con le altre opzioni")
	Suoni.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	ok(AudioServer.is_bus_mute(0), "la finestra perde il fuoco: silenzio")
	Suoni.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	ok(not AudioServer.is_bus_mute(0), "lo riprende: si risente")
	o.imposta("muto_senza_fuoco", false)
	Suoni.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	ok(not AudioServer.is_bus_mute(0), "con «muto_senza_fuoco» spento si sente anche senza fuoco")
	Suoni.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	# il pannello delle opzioni: i cursori dei volumi e i crediti
	var pannello: Node = preload("res://src/ui/menu/pannello_opzioni.gd").new()
	add_child(pannello)
	await get_tree().process_frame
	var cursore: HSlider = pannello.find_child("Cursore_volume_effetti", true, false)
	ok(cursore != null and is_equal_approx(cursore.value, 0.5), "il pannello ha il cursore degli effetti, al 50 %")
	if cursore:
		cursore.value = 0.3
		ok(is_equal_approx(float(o.valore("volume_effetti")), 0.3) and absf(Suoni.volume_bus("Effetti") - linear_to_db(0.3)) < 0.01, "muoverlo cambia l'opzione e il bus")
	var crediti := ""
	for r in pannello.CREDITI:
		crediti += String(r)
	ok(crediti.contains("congusbongus") and crediti.contains("CC-BY 3.0") and crediti.contains("Kenney") and crediti.contains("sintetizzati"),
		"nei crediti del pannello: congusbongus (CC-BY 3.0), Kenney, i suoni sintetizzati")
	pannello.queue_free()
	# com'era
	for k in prima:
		o.imposta(k, prima[k], false)
	o.file = file_prima
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OPZIONI_PROVA))
	ok(is_equal_approx(Suoni.volume_bus("Effetti"), linear_to_db(float(prima["volume_effetti"]))), "rimesse com'erano")


# ---------------------------------------------------------------------------------------------------- giorno nuovo

func _giorno_nuovo() -> void:
	print("\n11. il giorno nuovo")
	await metti("A", "pt", 25.0, 6.0, 0.0)
	# cose da rimettere a posto la mattina: una porta aperta, un oggetto in mano, un armadietto aperto, la tv
	var pa := _porta(func(q: Porta) -> bool: return not q.aperta and q.tipo != "botola" and Gioco.porte.fermaporta(q.id) == "")
	Gioco.porte.apri(pa.id, 0.0)
	O.crea_addosso("A", "libro")
	O.apri_contenitore("cella_C4_armadietto_2", true, "A")
	await aspetta(0.5)
	var tempi := {}
	var segna := func(k: String, v: Variant) -> void:
		if k == "giornata/fase":
			tempi[String(v) if v != null else "gioco"] = Time.get_ticks_msec()
	Rete.stato_cambiato.connect(segna)
	var g0: int = Gioco.giornata.giorno()
	var t0 := Time.get_ticks_msec()
	Gioco.giornata.allarme("Prova: giorno nuovo", "A")
	ok(await finche(func() -> bool: return Gioco.giornata.giorno() == g0 + 1 and Gioco.giornata.in_corso(), 8.0), "giorno %d" % Gioco.giornata.giorno())
	await aspetta(2.0)
	Rete.stato_cambiato.disconnect(segna)
	ok(quante("sconfitta", t0) == 1 and quante("notte", t0) == 1 and quante("allarme_inizio", t0) == 1, "l'allarme: sconfitta, la sirena; poi la notte (una volta ciascuno)")
	var notte := int(tempi.get("notte", -1))
	var mattina := int(tempi.get("gioco", -1))
	ok(notte > 0 and mattina > notte, "fasi: fine, notte, gioco")
	var di_notte := 0
	var la_mattina := []
	for r in Suoni.registro:
		var t := int(r["t"])
		if not r["dove"] is Vector3:
			continue
		if t >= notte and t < mattina:
			di_notte += 1
		elif t >= mattina and t < mattina + 1500 and not String(r["evento"]).begins_with("passo_") and not r["ciclo"]:
			la_mattina.append(String(r["evento"]))
	ok(di_notte == 0, "di notte nessun suono del mondo (%d)" % di_notte)
	ok(la_mattina.is_empty(), "la mattina, mentre il mondo si rimette a posto, nessuno scoppio di suoni: %s" % [la_mattina])
	ok(not Suoni.ciclo_attivo("allarme"), "la sirena è finita con la notte")


# ---------------------------------------------------------------------------------------------------- costo e orfani

func _costo() -> void:
	print("\n12. il costo e i nodi orfani")
	# un'ora piena di gente che cammina: la simulazione ricomincia all'inizio della colazione (tutti verso la mensa)
	Sim.avvia(Rete.seme if Rete.seme != 0 else 1, {"ora": "07:29"})
	await aspetta(4.0)
	# nel punto più affollato: accanto alla persona che ne ha più vicine (entro 10 m, sullo stesso piano)
	var migliore := {}
	var quante_vicine := -1
	for pe in Sim.persone:
		if not pe.get("visibile", false):
			continue
		var n := 0
		for q in Sim.persone:
			if q.get("visibile", false) and q["piano"] == pe["piano"] and Vector2(float(q["x"]) - float(pe["x"]), float(q["y"]) - float(pe["y"])).length() < 10.0:
				n += 1
		if n > quante_vicine:
			quante_vicine = n
			migliore = pe
	await metti("A", String(migliore["piano"]), float(migliore["x"]) + 0.8, float(migliore["y"]), 0.0)
	# gli altri tre giocatori camminano anche loro (i loro passi si guardano a ogni fotogramma come quelli di A)
	await aspetta(1.0)
	var vivi := 0
	for p in Gioco.PERSONAGGI:
		if Gioco.giocatore(p) and Gioco.giocatore(p).visible:
			vivi += 1
	var visibili := Sim.persone.filter(func(pe: Dictionary) -> bool: return pe.get("visibile", false)).size()
	Suoni.azzera_registro()
	await aspetta(4.0)
	var spento := Suoni.costo_medio_us()
	var richieste_spento := Suoni.richieste
	var passi_spento := 0
	for r in Suoni.registro:
		if String(r["evento"]).begins_with("passo_"):
			passi_spento += 1
	Suoni.forza_attivo = true
	Suoni.azzera_registro()
	await aspetta(4.0)
	var acceso := Suoni.costo_medio_us()
	var suonate := Suoni.suonate
	Suoni.zittisci()
	Suoni.forza_attivo = false
	print("   costo dei sistemi dei suoni per fotogramma (alle %s, %d persone visibili su %d, %d entro 10 m da A; %d giocatori): %.0f µs senza audio (%d richieste in 4 s, %d passi), %.0f µs con le voci (%d suoni suonati in 4 s)" % [
		Sim.ora(), visibili, Sim.persone.size(), quante_vicine, vivi, spento, richieste_spento, passi_spento, acceso, suonate])
	ok(vivi == 4, "i quattro giocatori ci sono")
	ok(spento < 500.0 and acceso < 800.0, "costo per fotogramma basso: %.0f µs e %.0f µs (soglie 500 e 800)" % [spento, acceso])
	await aspetta(1.0)
	# i nodi dei suoni sono tutti figli di Suoni: le voci (riusate) e i cicli accesi; quelli fermati se ne vanno
	var fermi := Suoni.get_children().filter(func(n: Node) -> bool: return String(n.name).begins_with("Fermo_"))
	var voci_nodi := Suoni.find_children("Voce*", "", false, false).size()
	ok(fermi.is_empty() and voci_nodi <= Suoni.VOCI_3D + Suoni.VOCI_2D, "i nodi dei suoni: %d voci (al più %d), nessun ciclo fermato rimasto" % [voci_nodi, Suoni.VOCI_3D + Suoni.VOCI_2D])
