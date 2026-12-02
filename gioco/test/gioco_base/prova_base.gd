extends Node
## Prova senza schermo dei sistemi di base (oggetti, interazioni, porte, movimenti, HUD) nella partita intera, da soli
## (server locale). Input simulato (E, F, G, Q, W, S con Input.action_press) e chiamate dirette.
## Uso: strumenti/prova.sh res://test/gioco_base/prova_base.tscn
## Esce con 0 se va tutto bene; un errore di script durante la prova la fa fallire.

var errori: PackedStringArray = []
var registro := Registro.new()
var partita: Node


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


## Aspetta che `cond` diventi vera (al massimo `secondi`).
func finche(cond: Callable, secondi: float) -> bool:
	var fine := Time.get_ticks_msec() + int(secondi * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > fine:
			return false
		await get_tree().process_frame
	return true


## Un tasto premuto per un fotogramma (o per `secondi`).
func premi(azione: String, secondi: float = 0.0) -> void:
	await get_tree().process_frame
	Input.action_press(azione)
	if secondi > 0.0:
		await aspetta(secondi)
	else:
		await get_tree().process_frame
		await get_tree().process_frame
	Input.action_release(azione)
	await get_tree().process_frame


func controlla(p: String) -> void:
	Rete.chiedi_personaggio(p)
	await aspetta(0.2)


## Mette il personaggio in un punto di pianta, girato verso `dir` (gradi di pianta), con la telecamera dietro.
func metti(p: String, piano: String, x: float, y: float, dir: float, quota: float = NAN) -> void:
	if Gioco.interfaccia.modale_aperto():
		Gioco.interfaccia.chiudi_riquadri()
	var g := Gioco.giocatore(p)
	var pos := Mondo.a_mondo(piano, x, y, 0.02)
	if not is_nan(quota):
		pos.y = quota
	g.teletrasporta(pos, Mondo.rot_y(dir))
	var rig := TelecameraGiocatore.di(g)
	if rig and rig.bersaglio == g:
		rig.imbardata = g.rotation.y
	await aspetta(0.35)


func a_tiro() -> String:
	return String(Gioco.interazioni.a_tiro().get("id", ""))


func azioni_a_tiro() -> Array:
	var out := []
	for a in Gioco.interazioni.a_tiro().get("azioni", []):
		out.append("%s:%s%s" % [a["tasto"], a["testo"], "" if a["attiva"] else " (no: %s)" % a["no"]])
	return out


func inv(p: String) -> Dictionary:
	return Gioco.inventario(p)


func _ready() -> void:
	OS.add_logger(registro)
	var t0 := Time.get_ticks_msec()
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	print("partita costruita in %d ms" % (Time.get_ticks_msec() - t0))
	await aspetta(0.8)
	# questa prova guarda oggetti, porte e movimenti: lo sguardo degli agenti (richiami, allarmi) qui disturberebbe soltanto
	if Gioco.sguardo:
		Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	# e così la via 1, che mette i suoi interagibili sugli stessi cartelli e dà l'allarme quando si apre la botola della portineria
	if Gioco.via1:
		Gioco.via1.queue_free()
		await get_tree().process_frame
	await _avvio()
	await _oggetti_base()
	await _tasche_e_grandi()
	await _dare_fra_le_sbarre()
	await _contenitore()
	await _porte()
	await _porta_davanti_a_un_agente()
	await _scala_a_pioli()
	await _spostamenti_guidati()
	await _testi_e_scelte()
	await _in_due()
	await _ripristino()
	for e in registro.errori:
		errori.append("errore durante la prova: " + e)
	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	OS.remove_logger(registro)
	Sim.ferma()
	get_tree().quit(0 if errori.is_empty() else 1)


func _avvio() -> void:
	print("\n— avvio")
	ok(Gioco.oggetti != null and Gioco.interazioni != null and Gioco.porte != null and Gioco.movimenti != null, "i quattro sistemi si sono iscritti")
	ok(Gioco.interfaccia != null and Gioco.interfaccia.has_method("modale_aperto"), "c'è l'interfaccia (hud.tscn)")
	var o: Node = Gioco.oggetti
	ok(o.posto("piede_di_porco").get("in", "") == "officina_pannello", "la mattina il piede di porco è sul pannello")
	ok(o.posto("fermaporta").get("porta", "") == "pt:33", "il fermaporta è sotto la porta del cortile")
	ok(Gioco.porte.aperta("pt:33"), "e la tiene aperta")
	ok(o.contenuto("ristoro_frigo").size() == 4, "quattro pranzi nel frigorifero")
	for p in Gioco.PERSONAGGI:
		ok(Rete.leggi_stato("inv/" + p) is Dictionary and inv(p)["mano"] == "", "inv/%s c'è ed è vuoto" % p)
	var e := Gioco.edificio()
	var sagoma: Node3D = Gioco.arredi().trova("officina_sagoma_piede_di_porco")
	var parte := sagoma.find_child("D11_PiedeDiPorco", true, false) as Node3D if sagoma else null
	ok(parte != null and parte.visible, "sul pannello si vede il piede di porco (la parte dell'arredo)")
	ok(e.porta("pt:67") != null and not e.porta("pt:67").aperta, "le porte partono chiuse")


func _oggetti_base() -> void:
	print("\n— prendere e posare")
	var o: Node = Gioco.oggetti
	await metti("A", "pt", 6.45, 9.6, 90.0)        # nel locale biancheria, verso sud
	var g := Gioco.giocatore("A")
	var id: String = o.crea("lassativo", {"a": "terra", "pos": g.global_position + Vector3(0, 0, 0.55), "rot": 0.0}, "prova_lassativo")
	await aspetta(0.3)
	ok(o.nodo(id) != null and o.nodo(id).is_inside_tree(), "un oggetto creato a terra ha il suo modello")
	ok(await finche(func() -> bool: return a_tiro() == "ogg:" + id, 1.0), "l'oggetto davanti è a tiro (%s)" % a_tiro())
	ok("E:Prendi il lassativo" in azioni_a_tiro(), "azione: %s" % [azioni_a_tiro()])
	ok(Gioco.interfaccia.contenuto().get("azioni", {}).get("righe", []).has("Prendi il lassativo"), "il HUD mostra l'azione")
	await premi("interagisci")
	ok(inv("A")["mano"] == "lassativo", "E lo prende: in mano (%s)" % [inv("A")])
	ok(g.oggetto_in_mano() != null, "e si vede nella mano di A")
	await premi("lascia")
	ok(inv("A")["mano"] == "" and o.posto(id).get("a") == "terra", "G lo posa a terra")
	var dove: Vector3 = o.posto(id).get("pos", Vector3.INF)
	ok(dove.distance_to(g.global_position) < 0.8 and absf(dove.y - g.global_position.y) < 0.1, "davanti ai piedi (%.2f m)" % dove.distance_to(g.global_position))
	ok(g.oggetto_in_mano() == null, "e la mano è vuota")
	o.togli(id)
	await aspetta(0.1)
	ok(not o.esiste(id) and Rete.leggi_stato("ogg/" + id) == null, "togli lo leva dal mondo")
	# davanti all'inferriata del locale biancheria, dal nodo ovest: quello che si posa resta di qua dalle sbarre
	await metti("A", "pt", 10.98, 9.4, 180.0)
	var id2: String = o.crea("lassativo", {"a": "terra", "pos": g.global_position + Vector3(0.2, 0, 0), "rot": 0.0}, "prova_lassativo_sbarre")
	ok(o.prendi("A", id2) == "", "A prende un oggetto davanti all'inferriata")
	await premi("lascia")
	var qui: Vector3 = o.posto(id2).get("pos", Vector3.INF)
	ok(o.posto(id2).get("a") == "terra" and qui.x > 10.72 and qui.distance_to(g.global_position) < 0.8,
		"posato contro le sbarre resta nel corridoio, non passa nella stanza (x %.2f)" % qui.x)
	o.togli(id2)
	await aspetta(0.1)


func _tasche_e_grandi() -> void:
	print("\n— tasche piene, oggetti grandi")
	var o: Node = Gioco.oggetti
	var piccoli := []
	for i in 5:
		piccoli.append(o.crea("lassativo", {"a": "nessuno"}, "piccolo_%d" % i))
	for i in 4:
		o.sposta(piccoli[i], {"a": "terra", "pos": Vector3(6.45, 0, 9.9), "rot": 0.0})
		ok(o.prendi("A", piccoli[i]) == "", "prende il piccolo %d" % i)
	ok(inv("A")["mano"] == "lassativo" and inv("A")["tasche"].size() == 3, "uno in mano e tre in tasca (%s)" % [inv("A")])
	ok(inv("A")["id_mano"] == piccoli[3] and inv("A")["id_tasche"] == [piccoli[0], piccoli[1], piccoli[2]], "l'ultimo preso in mano, gli altri in tasca in ordine")
	o.sposta(piccoli[4], {"a": "terra", "pos": Vector3(6.45, 0, 9.9), "rot": 0.0})
	var no: String = o.prendi("A", piccoli[4])
	ok(no != "" and o.posto(piccoli[4]).get("a") == "terra", "il quinto no: «%s»" % no)
	await premi("oggetto_successivo")
	ok(inv("A")["id_mano"] == piccoli[0] and inv("A")["id_tasche"] == [piccoli[1], piccoli[2], piccoli[3]], "Q: il primo in tasca va in mano (%s)" % [inv("A")["id_tasche"]])
	for x in piccoli:
		o.togli(x)
	var leva: String = o.crea("piede_di_porco", {"a": "terra", "pos": Vector3(6.45, 0, 9.9), "rot": 0.0}, "leva_prova")
	var lenz: String = o.crea("lenzuola_sporche", {"a": "terra", "pos": Vector3(6.6, 0, 9.9), "rot": 0.0}, "lenzuola_prova")
	var chiave: String = o.crea("chiavi_tecnico", {"a": "terra", "pos": Vector3(6.3, 0, 9.9), "rot": 0.0}, "chiavi_prova")
	ok(o.prendi("A", leva) == "" and inv("A")["mano"] == "piede_di_porco", "il piede di porco va in mano")
	ok(o.prendi("A", chiave) == "" and inv("A")["mano"] == "piede_di_porco" and inv("A")["tasche"] == ["chiavi_tecnico"],
		"un piccolo, con le mani occupate da un grande, va in tasca")
	no = o.prendi("A", lenz)
	ok(no != "" and inv("A")["mano"] == "piede_di_porco", "un altro grande no: «%s»" % no)
	no = o.scorri("A")
	ok(no != "" and inv("A")["mano"] == "piede_di_porco", "Q con un grande in mano: «%s»" % no)
	o.lascia("A")
	ok(o.prendi("A", lenz) == "" and inv("A")["mano"] == "lenzuola_sporche", "posato il piede di porco, le lenzuola sì")
	ok(o.sequestra("A") == ["chiavi_tecnico"] and inv("A")["tasche"].is_empty() and inv("A")["mano"] == "lenzuola_sporche",
		"sequestra toglie solo i rubati (le chiavi) e li dice")
	o.togli(lenz)
	o.togli(chiave)
	await aspetta(0.1)


func _dare_fra_le_sbarre() -> void:
	print("\n— dare fra le sbarre, cambiare personaggio")
	var o: Node = Gioco.oggetti
	await controlla("C")
	ok(Gioco.mio() == "C", "controllo C")
	await metti("D", "pt", 14.6, 35.75, 90.0)
	await metti("C", "pt", 14.6, 37.05, 270.0)
	o.sposta("leva_prova", {"a": "mano", "chi": "C"})
	await aspetta(0.3)
	ok(not Gioco.edificio().porta("pt:84").aperta, "la porta a sbarre dell'officina è chiusa")
	ok(await finche(func() -> bool: return a_tiro() == "gioc:D", 1.0), "D è a tiro attraverso le sbarre (%s)" % a_tiro())
	ok("E:Dai il piede di porco a D" in azioni_a_tiro(), "azione: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(inv("D")["mano"] == "piede_di_porco" and inv("C")["mano"] == "", "C lo dà a D fra le sbarre (%s / %s)" % [inv("C"), inv("D")])
	ok(Gioco.giocatore("D").oggetto_in_mano() != null and Gioco.giocatore("C").oggetto_in_mano() == null, "e il modello passa di mano")
	await controlla("D")
	ok(Gioco.mio() == "D" and inv("D")["mano"] == "piede_di_porco", "passando a D, la leva resta a D")
	await controlla("A")
	ok(Gioco.mio() == "A" and inv("D")["mano"] == "piede_di_porco" and inv("A")["mano"] == "", "e passando ad A, resta a D: è del personaggio")
	# troppo lontano: il server rifiuta
	await metti("C", "pt", 20.0, 39.0, 0.0)
	await controlla("C")
	Rete.chiedi(&"int/fai", {"id": "gioc:D", "a": 0})
	o.sposta("leva_prova", {"a": "mano", "chi": "C"})
	Rete.chiedi(&"int/fai", {"id": "gioc:D", "a": 0})
	ok(inv("C")["mano"] == "piede_di_porco", "da lontano non si dà niente (richiesta rifiutata)")
	await controlla("A")


func _contenitore() -> void:
	print("\n— contenitore (essiccatoio)")
	var o: Node = Gioco.oggetti
	o.sposta("leva_prova", {"a": "mano", "chi": "A"})
	await metti("A", "s", 3.2, 21.85, 90.0)
	ok(await finche(func() -> bool: return a_tiro() == "cont:lavanderia_essiccatoio_1", 1.0), "l'essiccatoio è a tiro (%s)" % a_tiro())
	ok("E:Apri l'essiccatoio" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	var ap: Node3D = o.nodo_contenitore("lavanderia_essiccatoio_1").find_child("G3_SportelloEssiccatoio", true, false)
	var r0 := ap.rotation.y
	await premi("interagisci")
	ok(o.aperto("lavanderia_essiccatoio_1"), "E lo apre")
	await aspetta(0.7)
	ok(absf(ap.rotation.y - r0) > 1.5, "lo sportello gira (%.2f → %.2f)" % [r0, ap.rotation.y])
	await aspetta(0.2)
	ok("E:Nascondi il piede di porco nell'essiccatoio" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(o.contenuto("lavanderia_essiccatoio_1") == ["leva_prova"] and inv("A")["mano"] == "", "E ci mette la leva")
	ok(o.nodo("leva_prova") != null, "aperto, la leva si vede dentro")
	await aspetta(0.2)
	ok("F:Chiudi l'essiccatoio" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("azione_alternativa")
	ok(not o.aperto("lavanderia_essiccatoio_1"), "F lo chiude")
	await aspetta(0.2)
	ok(o.nodo("leva_prova") == null, "chiuso, dentro non si vede")
	await premi("interagisci")
	await aspetta(0.2)
	ok("E:Prendi il piede di porco" in azioni_a_tiro(), "riaperto: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(inv("A")["mano"] == "piede_di_porco" and o.contenuto("lavanderia_essiccatoio_1").is_empty(), "E la riprende")
	# lo scivolo: si butta dentro e arriva nel carrello di sotto
	o.sposta("leva_prova", {"a": "mano", "chi": "A"})
	var entrati := []
	var conta := func(ogg: String, cont: String, _chi: String) -> void: entrati.append([ogg, cont])
	o.entrato.connect(conta)
	ok(o.metti_dentro("A", "scivolo_pt") == "", "nello scivolo si butta")
	ok(await finche(func() -> bool: return o.contenuto("scivolo_carrello_arrivo").has("leva_prova"), 3.0), "e arriva nel carrello sotto lo scivolo")
	ok(entrati == [["leva_prova", "scivolo_pt"], ["leva_prova", "scivolo_carrello_arrivo"]], "segnali entrato: %s" % [entrati])
	o.entrato.disconnect(conta)
	# la borsa del tecnico: un oggetto che è anche un contenitore (le chiavi dentro sono la parte G10_Mazzo)
	o.sposta("borsa_tecnico", {"a": "terra", "pos": Mondo.a_mondo("s", 3.2, 21.0), "rot": 0.0})
	await aspetta(0.2)
	var mazzo: Node3D = o.nodo_contenitore("borsa_tecnico").find_child("G10_Mazzo", true, false)
	ok(mazzo != null and mazzo.visible, "posata la borsa, ci si vedono le chiavi (G10_Mazzo)")
	await metti("A", "s", 3.2, 20.35, 90.0)
	ok(await finche(func() -> bool: return a_tiro() == "cont:borsa_tecnico", 1.0), "la borsa è a tiro (%s)" % a_tiro())
	ok("E:Prendi le chiavi del tecnico" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(inv("A")["mano"] == "chiavi_tecnico" and not mazzo.visible, "E: le chiavi passano ad A e dalla borsa spariscono")
	await aspetta(0.2)
	ok("E:Rimetti le chiavi del tecnico nella borsa" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(o.posto("chiavi_tecnico").get("in", "") == "borsa_tecnico" and mazzo.visible, "E: rimesse nella borsa")
	o.sposta("borsa_tecnico", {"a": "nessuno"})
	# una leva che segue lo stato (su tutti i computer)
	var volantino: Node3D = Gioco.arredi().trova("generatore_cisterna").find_child("G7_Volantino", true, false)
	var rv := volantino.rotation.z
	Gioco.interazioni.parte_con_stato("prova/valvola", "generatore_cisterna", "G7_Volantino", "rotation:z", -PI)
	Rete.imposta_stato("prova/valvola", true)
	await aspetta(1.0)
	ok(absf(volantino.rotation.z - (rv - PI)) < 0.01, "parte_con_stato: il volantino gira con lo stato")
	Rete.imposta_stato("prova/valvola", false)
	await aspetta(1.0)
	ok(absf(volantino.rotation.z - rv) < 0.01, "e torna indietro")


func _porte() -> void:
	print("\n— porte")
	var e := Gioco.edificio()
	var pt: Node = Gioco.porte
	# libera: si apre e si richiude da sola
	await metti("A", "pt", 6.45, 9.0, 270.0)
	ok(await finche(func() -> bool: return a_tiro() == "porta:pt:67", 1.0), "la porta della biancheria è a tiro (%s)" % a_tiro())
	ok("E:Apri la porta" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(pt.aperta("pt:67") and e.porta("pt:67").aperta, "E la apre (su tutti: lo stato)")
	await aspetta(Regole.PORTA_SI_RICHIUDE_DOPO - 1.0)
	ok(pt.aperta("pt:67"), "dopo %.0f s è ancora aperta" % (Regole.PORTA_SI_RICHIUDE_DOPO - 1.0))
	ok(await finche(func() -> bool: return not pt.aperta("pt:67"), 2.5), "e poi si richiude da sola")
	# non addosso a qualcuno
	pt.apri("pt:67", 0.5)
	await metti("B", "pt", 6.45, 8.0, 270.0)
	await aspetta(1.2)
	ok(pt.aperta("pt:67"), "con B nel vano non si richiude")
	await metti("B", "pt", 8.0, 9.6, 0.0)
	ok(await finche(func() -> bool: return not pt.aperta("pt:67"), 1.5), "B si sposta: si richiude")
	# chiusa a chiave
	await metti("A", "pt", 5.9, 6.8, 180.0)
	ok(await finche(func() -> bool: return a_tiro() == "porta:pt:66", 1.0), "la porta della scala S1 è a tiro (%s)" % a_tiro())
	ok("E:Apri la porta (no: Chiusa a chiave.)" in azioni_a_tiro(), "si vede in grigio: %s" % [azioni_a_tiro()])
	Rete.chiedi(&"int/fai", {"id": "porta:pt:66", "a": 0})
	await aspetta(0.1)
	ok(not pt.aperta("pt:66"), "la richiesta di aprirla è rifiutata")
	ok("Chiusa a chiave." in Gioco.interfaccia.contenuto()["messaggi"], "e il motivo arriva come messaggio")
	# con la chiave (gruppo elettrogeno)
	await metti("A", "s", 9.3, 35.2, 180.0)
	ok(await finche(func() -> bool: return a_tiro() == "porta:s:7", 1.0), "la porta del generatore è a tiro (%s)" % a_tiro())
	ok(not pt.puo_aprire("A", "s:7"), "senza chiavi no: «%s»" % pt.motivo("A", "s:7"))
	Gioco.oggetti.sposta("chiavi_tecnico", {"a": "tasca", "chi": "A"})
	await aspetta(0.2)
	ok(pt.puo_aprire("A", "s:7"), "con le chiavi del tecnico in tasca sì")
	await premi("interagisci")
	ok(pt.aperta("s:7"), "E la apre")
	ok(await finche(func() -> bool: return not pt.aperta("s:7"), Regole.PORTA_SI_RICHIUDE_DOPO + 2.0), "e si richiude da sola")
	# il fermaporta: preso dalla porta del cortile, che si richiude; messo sotto la porta del generatore, che resta aperta
	await metti("A", "pt", 12.3, 14.2, 0.0)
	ok(await finche(func() -> bool: return a_tiro() == "porta:pt:33", 1.0), "la porta del cortile è a tiro (%s)" % a_tiro())
	ok("F:Prendi il fermaporta" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("azione_alternativa")
	ok(inv("A")["mano"] == "fermaporta", "F prende il fermaporta (%s)" % [inv("A")])
	ok(await finche(func() -> bool: return not pt.aperta("pt:33"), 2.0), "e la porta del cortile si richiude")
	await metti("A", "s", 9.3, 35.2, 180.0)
	await premi("interagisci")
	ok(pt.aperta("s:7"), "di nuovo aperta con le chiavi")
	await aspetta(0.2)
	ok("F:Blocca con il fermaporta" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	await premi("azione_alternativa")
	ok(pt.fermaporta("s:7") == "fermaporta", "F ci mette il fermaporta")
	await aspetta(Regole.PORTA_SI_RICHIUDE_DOPO + 1.5)
	ok(pt.aperta("s:7"), "dopo %.0f s è ancora aperta" % (Regole.PORTA_SI_RICHIUDE_DOPO + 1.5))
	ok(not pt.chiudi("s:7") and pt.aperta("s:7"), "e non la si chiude")
	await premi("azione_alternativa")
	ok(inv("A")["mano"] == "fermaporta" and pt.fermaporta("s:7") == "", "F riprende il fermaporta")
	ok(await finche(func() -> bool: return not pt.aperta("s:7"), 2.0), "e la porta si richiude")
	# elettrica: con la corrente no, al buio sì
	await metti("A", "pt", 48.65, 37.75, 90.0)
	ok(await finche(func() -> bool: return a_tiro() == "porta:pt:95", 1.0), "la porta dell'atrio è a tiro (%s)" % a_tiro())
	Rete.chiedi(&"int/fai", {"id": "porta:pt:95", "a": 0})
	await aspetta(0.1)
	ok(not pt.aperta("pt:95"), "con la corrente non si apre: «%s»" % pt.motivo("A", "pt:95"))
	pt.imposta_corrente(false)
	ok(pt.puo_aprire("A", "pt:95"), "senza corrente sì")
	await premi("interagisci")
	ok(pt.aperta("pt:95"), "E la apre a mano")
	pt.imposta_corrente(true)
	pt.chiudi("pt:95")
	Rete.imposta_stato("buio", true)
	ok(not pt.corrente() and pt.puo_aprire("A", "pt:95"), "anche con lo stato «buio» le elettriche si aprono")
	Rete.imposta_stato("buio", false)
	ok(pt.corrente() and not pt.puo_aprire("A", "pt:95"), "tornata la luce, no")
	# celle: chiuse prima delle 07:00 (si parte alle 06:50)
	ok(pt.voce("pt:48").get("orario", []) == ["07:00", "21:00"], "le celle hanno l'orario 07:00–21:00")


## Le persone della simulazione entro `r` metri da un punto (per capire chi tiene aperta una porta).
func _vicino_a(piano: String, x: float, y: float, r: float) -> Array:
	var out := []
	for pe in Sim.persone:
		if pe.get("visibile", false) and pe["piano"] == piano and Vector2(pe["x"], pe["y"]).distance_to(Vector2(x, y)) < r:
			out.append("%s %.1f,%.1f and=%d «%s»" % [pe.get("id"), pe["x"], pe["y"], pe["andatura"], pe.get("attivita", "")])
	return out


func _porta_davanti_a_un_agente() -> void:
	print("\n— porte e persone della simulazione")
	var e := Gioco.edificio()
	var pt: Node = Gioco.porte
	# (se in quel momento passa davvero qualcuno, si aspetta che sia passato)
	var chiusa: bool = await finche(func() -> bool: return not e.porta("pt:54").aperta, 12.0)
	ok(chiusa, "la porta del box agenti è chiusa (anche con l'agente seduto dentro): %s" % [_vicino_a("pt", 42.8, 3.8, 2.5)])
	var id: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Agente di prova", "piano": "pt", "x": 42.8, "y": 5.0, "dir": 270.0})
	ok(id >= 0, "un agente vicino alla porta")
	Sim.ordina(id, [{"vai": ["pt", 42.8, 3.8], "desc": "va alla porta del box"}, {"posa": "fermo"}, {"aspetta": 600}], 5, "prova")
	ok(await finche(func() -> bool: return e.porta("pt:54").aperta, 4.0), "la porta chiusa a chiave si apre davanti all'agente che cammina")
	ok(not pt.aperta("pt:54"), "ma solo qui: lo stato condiviso dice chiusa")
	Rete.imposta_stato("porta/pt:54", true)
	Rete.imposta_stato("porta/pt:54", false)
	await aspetta(0.05)
	ok(e.porta("pt:54").aperta, "e resta aperta finché l'agente c'è, anche se lo stato cambia")
	Sim.togli_persona(id)
	ok(await finche(func() -> bool: return not e.porta("pt:54").aperta, 12.0), "l'agente se ne va: si richiude: %s" % [_vicino_a("pt", 42.8, 3.8, 2.5)])
	# (un detenuto aggiunto con Sim.aggiungi_persona senza cella rompe la conta della simulazione: si prova la regola)
	ok(not pt._apre_per({"tipo": "detenuto"}, "pt:54") and pt._apre_per({"tipo": "detenuto"}, "pt:67") and pt._apre_per({"tipo": "civile"}, "pt:54"),
		"davanti a un detenuto si aprono solo le porte libere; davanti al personale anche le chiuse")


func _scala_a_pioli() -> void:
	print("\n— scala a pioli (botola della portineria)")
	var mv: Node = Gioco.movimenti
	var g := Gioco.giocatore("A")
	var scala: Dictionary = {}
	for s in mv.scale():
		if s["id"] == "botola_portineria":
			scala = s
	ok(not scala.is_empty() and scala["botola"] == "pt:botola", "la scala sotto la portineria ha in cima la botola pt:botola")
	ok(mv.scale().size() == 5, "le scale a pioli sono cinque (%d)" % mv.scale().size())
	var basso: Vector3 = scala["basso"]
	await metti("A", "s", basso.x - 0.5, basso.z, 0.0, basso.y + 0.02)
	ok(await finche(func() -> bool: return a_tiro() == "scala:botola_portineria:basso", 1.0), "in fondo al pozzo la scala è a tiro (%s)" % a_tiro())
	await premi("interagisci")
	ok(mv.movimento("A").get("tipo") == "scala" and g.bloccato, "E aggancia A ai pioli")
	await premi("muovi_avanti", 9.0)
	var h := g.global_position.y - basso.y
	# si ferma con la testa sotto la botola: Movimenti.SOTTO_BOTOLA sotto la cima, che va con la statura delle persone
	# (1,85 m × Mondo.SCALA_PERSONE; prima era 1,85 m e il limite di questa prova 4,1 m)
	var sotto := float((mv.get_script() as GDScript).get_script_constant_map()["SOTTO_BOTOLA"])
	var cima := (scala["alto"] as Vector3).y - basso.y - sotto
	ok(h > 3.0 and h < cima + 0.15 and mv.movimento("A").get("tipo") == "scala", "con la botola chiusa si ferma sotto (%.2f m, al più %.2f)" % [h, cima])
	ok(g.animazione == "sali_scala_a_pioli", "con l'animazione della scala (%s)" % g.animazione)
	ok(await finche(func() -> bool: return a_tiro() == "porta:pt:botola", 1.0), "dai pioli la botola è a tiro (%s)" % a_tiro())
	await premi("interagisci")
	ok(Gioco.porte.aperta("pt:botola"), "E la apre da sotto")
	Input.action_press("muovi_avanti")
	await finche(func() -> bool: return mv.movimento("A").is_empty(), 6.0)
	Input.action_release("muovi_avanti")
	ok(mv.movimento("A").is_empty() and not g.bloccato, "in cima esce dai pioli")
	ok(absf(g.global_position.y) < 0.2 and g.piano() == "pt", "ed è in portineria (y %.2f)" % g.global_position.y)
	await aspetta(0.5)
	ok(absf(g.global_position.y) < 0.2, "e ci resta in piedi (y %.2f)" % g.global_position.y)
	# giù di nuovo
	var alto: Vector3 = scala["alto"]
	await metti("A", "pt", alto.x - 0.75, alto.z, 0.0)
	ok(await finche(func() -> bool: return a_tiro() == "scala:botola_portineria:alto", 1.0), "dall'alto la scala è a tiro (%s)" % a_tiro())
	await premi("interagisci")
	ok(mv.movimento("A").get("tipo") == "scala", "E per scendere")
	await premi("muovi_indietro", 12.0)
	ok(mv.movimento("A").is_empty() and absf(g.global_position.y - basso.y) < 0.2, "S fino in fondo, ed esce (y %.2f)" % g.global_position.y)
	Gioco.porte.chiudi("pt:botola")


func _spostamenti_guidati() -> void:
	print("\n— spostamenti guidati")
	var mv: Node = Gioco.movimenti
	var e := Gioco.edificio()
	var g := Gioco.giocatore("A")
	var da := e.punto("scivolo_dentro_pt")
	var a := e.punto("scivolo_arrivo")
	mv.porta_lungo("A", [da, a], 1.2, "cade", "a_terra")
	await aspetta(0.5)
	ok(g.bloccato and g.animazione == "cade", "nello scivolo: bloccato, cade (%s)" % g.animazione)
	ok(g.global_position.y < da.y - 0.5 and g.global_position.y > a.y + 0.5, "a metà strada (y %.2f)" % g.global_position.y)
	ok(await finche(func() -> bool: return mv.movimento("A").get("tipo") == "fermo", 2.0), "arrivato, resta nella posa finale")
	ok(g.global_position.distance_to(a) < 0.1 and g.piano() == "s", "in fondo allo scivolo, nel sotterraneo")
	ok(g.bloccato and g.animazione == "a_terra", "steso (%s)" % g.animazione)
	mv.libera("A")
	await aspetta(0.2)
	ok(not g.bloccato and mv.movimento("A").is_empty(), "libera lo sblocca")
	# in braccio a un agente
	var ag: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Portatore", "piano": "pt", "x": 27.0, "y": 7.0, "dir": 0.0})
	await aspetta(1.0)
	mv.aggancia("B", {"persona": ag})
	await aspetta(0.5)
	var b := Gioco.giocatore("B")
	var corpo: Node3D = partita.get_node("Popolazione").corpo(ag)
	ok(b.bloccato and b.animazione == "portato", "B è portato (%s)" % b.animazione)
	ok(corpo != null and b.global_position.distance_to(corpo.global_position) < 1.2, "e sta addosso all'agente (%.2f m)" % (b.global_position.distance_to(corpo.global_position) if corpo else -1.0))
	mv.libera("B", Mondo.a_mondo("pt", 27.0, 8.0, 0.02))
	Sim.togli_persona(ag)
	await aspetta(0.3)
	ok(not b.bloccato and b.global_position.distance_to(Mondo.a_mondo("pt", 27.0, 8.0, 0.02)) < 0.1, "libera(B, punto): giù, lì")
	# blocca
	mv.blocca("B", "a_terra", Mondo.a_mondo("pt", 27.0, 8.5, 0.0), 0.0)
	await aspetta(0.2)
	ok(b.bloccato and b.animazione == "a_terra" and b.global_position.distance_to(Mondo.a_mondo("pt", 27.0, 8.5, 0.0)) < 0.05, "blocca: steso in un punto")
	mv.libera("B")
	# un carrello spinto
	var carrello: Node3D = Gioco.arredi().trova("lavanderia_carrello_1")
	var c0: Vector3 = carrello.global_position
	Gioco.oggetti.sposta("fermaporta", {"a": "tasca", "chi": "A"})
	await metti("A", "s", 9.118, 19.15, 90.0)
	ok(await finche(func() -> bool: return a_tiro() == "carrello:lavanderia_carrello_1", 1.0), "il carrello è a tiro (%s)" % a_tiro())
	ok(azioni_a_tiro() == ["E:Spingi il carrello", "F:Nasconditi nel carrello"], "azioni: %s" % [azioni_a_tiro()])
	await premi("interagisci")
	ok(mv.movimento("A").get("tipo") == "spinge" and mv.spinto_da("lavanderia_carrello_1") == "A", "E: A spinge il carrello")
	await premi("muovi_indietro", 1.5)
	await aspetta(0.2)
	var spostato: float = carrello.global_position.distance_to(c0)
	ok(spostato > 0.6, "S: il carrello viene indietro con A (%.2f m)" % spostato)
	ok(g.animazione == "spingi_fermo" or g.animazione == "spingi", "animazione spingi (%s)" % g.animazione)
	await premi("interagisci")
	await aspetta(0.2)
	ok(mv.movimento("A").is_empty() and Rete.leggi_stato("mov/arredo/lavanderia_carrello_1") is Dictionary, "E lo lascia: la posizione resta nello stato")
	ok(carrello.global_position.distance_to(c0) > 0.6, "e il carrello resta dov'è")
	# dentro un carrello, nascosti
	await metti("A", "s", 9.118, 19.15, 90.0)
	mv.aggancia("C", {"arredo": "lavanderia_carrello_2", "alza": [0.0, 0.35, 0.0]}, "accovacciato", true)
	await aspetta(0.3)
	var cc := Gioco.giocatore("C")
	ok(mv.nascosto("C") and not cc.figura().visible, "C nascosto nel carrello: non si vede")
	mv.libera("C", Mondo.a_mondo("s", 7.0, 19.0, 0.02))
	await aspetta(0.2)
	ok(cc.figura().visible and not cc.bloccato, "uscito, si vede di nuovo")


func _testi_e_scelte() -> void:
	print("\n— testi, frasi, scelte")
	var ia: Node = Gioco.interazioni
	var ui: Node = Gioco.interfaccia
	await metti("A", "pt", 29.6, 4.8, 270.0)
	ia.aggiungi("prova_cartello", {"arredo": "sala_comune_bacheca_regolamento", "nome": "Regolamento",
		"leggi": {"titolo": "Regolamento", "testo": "Chi si fa male viene portato in infermeria."}})
	ok(await finche(func() -> bool: return a_tiro() == "prova_cartello", 1.0), "il cartello è a tiro (%s)" % a_tiro())
	ok("E:Leggi" in azioni_a_tiro(), "azioni: %s" % [azioni_a_tiro()])
	var letti := []
	var su_letto := func(chi: String, id: String, _t: String, _x: String) -> void: letti.append([chi, id])
	ia.letto.connect(su_letto)
	await premi("interagisci")
	ok(ui.contenuto()["lettura"].get("testo", "") == "Chi si fa male viene portato in infermeria.", "E: il riquadro di lettura mostra il testo")
	ok(ui.modale_aperto() and not Gioco.giocatore("A").comandi_attivi, "e prende i tasti")
	ok(letti == [["A", "prova_cartello"]], "il server sa chi l'ha letto (%s)" % [letti])
	await premi("interagisci")
	ok(ui.contenuto()["lettura"].is_empty() and Gioco.giocatore("A").comandi_attivi, "E lo chiude")
	ia.letto.disconnect(su_letto)
	ia.togli("prova_cartello")
	# frasi a turno
	ia.aggiungi("prova_portiere", {"punto": Mondo.a_mondo("pt", 29.6, 4.0, 1.2), "nome": "Il portiere",
		"frasi": {"chi": "Il portiere", "frasi": ["Io sono vegano, lo sai?", "Il pranzo me lo porto da casa."]}})
	await aspetta(0.3)
	ok(a_tiro() == "prova_portiere" and "E:Parla" in azioni_a_tiro(), "a tiro: %s %s" % [a_tiro(), azioni_a_tiro()])
	await premi("interagisci")
	ok(ui.contenuto()["frase"] == {"chi": "Il portiere", "testo": "Io sono vegano, lo sai?"}, "la prima frase, con chi parla")
	await premi("interagisci")
	ok(ui.contenuto()["frase"].get("testo", "") == "Il pranzo me lo porto da casa.", "poi la seconda")
	await premi("interagisci")
	ok(ui.contenuto()["frase"].get("testo", "") == "Io sono vegano, lo sai?", "e si ricomincia")
	ia.togli("prova_portiere")
	# una scelta fra più risposte
	var risposta := [-2]
	ia.aggiungi("prova_agente", {"punto": Mondo.a_mondo("pt", 29.6, 4.0, 1.2), "nome": "Agente", "azioni": [{"testo": "Parla",
		"fai": func(chi: String) -> void: ia.scegli(chi, "Che cosa dici?", ["Niente", "Un detenuto è scivolato in doccia"],
			func(i: int) -> void: risposta[0] = i)}]})
	await aspetta(0.3)
	await premi("interagisci")
	ok(ui.contenuto()["scelta"].get("opzioni", []) == ["Niente", "Un detenuto è scivolato in doccia"], "la scelta si apre con le opzioni")
	await premi("muovi_indietro")
	await premi("interagisci")
	ok(risposta[0] == 1 and ui.contenuto()["scelta"].is_empty(), "S ed E: risposta 1 (%d)" % risposta[0])
	ia.togli("prova_agente")
	# un'azione da tenere premuta (barra), con il tasto vero
	var fatte := [0]
	ia.aggiungi("prova_tenere", {"punto": Mondo.a_mondo("pt", 29.6, 4.0, 1.2), "nome": "Leva", "azioni": [{"testo": "Tira la leva",
		"durata": 1.0, "fai": func() -> void: fatte[0] += 1}]})
	await aspetta(0.3)
	ok(a_tiro() == "prova_tenere", "a tiro: %s" % a_tiro())
	await premi("interagisci", 0.4)
	await aspetta(0.3)
	ok(fatte[0] == 0 and not Gioco.giocatore("A").bloccato, "premuta per poco non si fa (e A non resta bloccato)")
	await get_tree().process_frame
	Input.action_press("interagisci")
	await aspetta(0.5)
	var t: Dictionary = ia.tenuta()
	ok(not t.is_empty() and float(t["progresso"]) > 0.2 and float(t["progresso"]) < 0.9, "mentre la si tiene la barra avanza (%s)" % [t])
	ok(Gioco.giocatore("A").bloccato, "e A sta fermo")
	await aspetta(1.0)
	Input.action_release("interagisci")
	await aspetta(0.3)
	ok(fatte[0] == 1 and ia.tenuta().is_empty() and not Gioco.giocatore("A").bloccato, "tenuta per un secondo si fa, una volta")
	ia.togli("prova_tenere")


func _in_due() -> void:
	print("\n— la botola del cunicolo: bloccata, poi in due")
	var pt: Node = Gioco.porte
	var ia: Node = Gioco.interazioni
	await metti("C", "s", 11.75, 34.25, 90.0)
	await metti("D", "s", 11.75, 35.75, 270.0)
	ok(not pt.puo_aprire("C", "s:botola"), "la botola è bloccata: «%s»" % pt.motivo("C", "s:botola"))
	pt.sblocca("s:botola")
	ok(pt.puo_aprire("C", "s:botola"), "sbloccata (dalla via) si può aprire")
	var azioni: Array = ia.definizione("porta:s:botola")["azioni"]
	ok(azioni[0].get("in_due", false), "ma la si apre in due")
	ia._tieni("C", "porta:s:botola", 0, true, 1)
	await aspetta(2.0)
	ok(not pt.aperta("s:botola"), "uno solo non ce la fa")
	ok((Rete.leggi_stato("int/tieni", {}) as Dictionary).get("porta:s:botola|0", []) == ["C"], "lo stato dice chi tiene premuto")
	ia._tieni("D", "porta:s:botola", 0, true, 1)
	ok(await finche(func() -> bool: return pt.aperta("s:botola"), 3.0), "in due sì")
	ok(Rete.leggi_stato("int/tieni") == null, "e la tenuta è finita")


func _ripristino() -> void:
	print("\n— un giorno nuovo")
	var o: Node = Gioco.oggetti
	var pt: Node = Gioco.porte
	var carrello: Node3D = Gioco.arredi().trova("lavanderia_carrello_1")
	Gioco.movimenti.blocca("D", "a_terra")
	pt.apri("pt:67", 0.0)
	pt.imposta_corrente(false)
	o.apri_contenitore("ristoro_frigo", true)
	await aspetta(0.2)
	Gioco.giorno_iniziato.emit(2)
	await aspetta(0.5)
	ok(o.posto("piede_di_porco").get("in", "") == "officina_pannello" and o.posto("fermaporta").get("porta", "") == "pt:33", "gli oggetti della mattina sono al loro posto")
	ok(not o.esiste("leva_prova"), "quelli nati durante la giornata non ci sono più")
	ok(o.posto("chiavi_tecnico").get("in", "") == "borsa_tecnico", "le chiavi sono di nuovo nella borsa del tecnico")
	var vuoti := true
	for p in Gioco.PERSONAGGI:
		vuoti = vuoti and inv(p)["mano"] == "" and inv(p)["tasche"].is_empty()
	ok(vuoti, "nessuno ha niente addosso")
	ok(not o.aperto("ristoro_frigo"), "i contenitori sono chiusi")
	ok(not pt.aperta("pt:67") and not pt.aperta("s:botola") and pt.aperta("pt:33"), "le porte chiuse, tranne quella del fermaporta")
	ok(pt.corrente() and not pt.sbloccata("s:botola"), "c'è corrente e la botola è di nuovo bloccata")
	ok(Gioco.movimenti.movimento("D").is_empty() and not Gioco.giocatore("D").bloccato, "nessuno è bloccato")
	var iniziale: Transform3D = Gioco.movimenti._iniziali.get("lavanderia_carrello_1", Transform3D())
	ok(carrello.global_position.distance_to(iniziale.origin) < 0.01, "il carrello spinto è tornato al suo posto")
