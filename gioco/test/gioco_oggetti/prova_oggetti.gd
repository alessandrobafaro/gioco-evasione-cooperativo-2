extends Node
## Gli oggetti che servono a giocare (REGOLE.md, «Gli oggetti che servono a giocare») nella partita vera, in un
## processo solo, con i tasti (gli attrezzi delle prove della via 1: test/via1/attrezzi.gd):
##   1. la lavagna dei turni (Gioco.lavagna): da fuori, attraverso il vetro del box, «Leggi la lavagna» è a tiro; letta,
##      il riquadro del HUD mostra le ronde; i primi passaggi previsti avvengono davvero (la prova completa contro la
##      giornata simulata è prova_lavagna.gd); subito dopo averla letta, lì davanti, si sta «sbirciando» (infrazione),
##      allontanandosi no;
##   2. gli oggetti rumorosi (Gioco.rumorosi): accovacciati contro la pila dei vassoi non cade; a passo la si urta e
##      cade (stato, disegno, collisione, suono); il rumore manda a controllare un agente solo, quello giusto (la
##      pattuglia libera più vicina a piedi fra chi l'ha sentito); arrivato lì la rimette a posto e torna al giro; per
##      Regole.RUMOROSO_ATTESA_SECONDI non cade più; un oggetto per terra che nessuno viene a vedere torna su da sé;
##   3. la radio e i televisori (Gioco.distrazioni): di giorno la radio accesa non muove nessuno; all'ora d'aria la
##      pattuglia più vicina lascia il giro, va a spegnerla (fumetto) e riprende il suo giro; spenta, per
##      Regole.DISTRAZIONE_ATTESA_SECONDI riaccenderla non richiama nessuno; a pranzo il televisore di una cella acceso
##      da un giocatore fa lo stesso; chi resta davanti alla radio accesa quando arriva l'agente è rimproverato (e la
##      radio si spegne; dalla cella dietro il muro no); un agente che ha già lasciato il giro
##      Regole.DISTRAZIONE_MASSIMO_AGENTE volte non ci va più.
## Uso:  strumenti/prova.sh res://test/gioco_oggetti/prova_oggetti.tscn
##       strumenti/foto.sh  res://test/gioco_oggetti/prova_oggetti.tscn     (in più: foto/giocare_*.png)

const Attrezzi := preload("res://test/via1/attrezzi.gd")
const LAVAGNA := Vector2(43.25, 1.95)
## Dove si sta per leggere la lavagna: nel nodo est, davanti al vetro del box (il primo da cui è a tiro).
const POSTI_LETTURA := [Vector2(41.6, 4.4), Vector2(41.8, 4.3), Vector2(41.5, 4.6), Vector2(42.0, 4.4)]
const PILA := "mensa_pila_vassoi"
const SECCHIO := "cucina_secchio_lamiera"
const RADIO := "sala_comune_radio"
const TV := "cella_C4_tv"
const TOLLERANZA_S := 6.0

var att: Attrezzi
var conti := {"richiami": 0, "allarmi": 0, "rimproveri": [], "fumetti": [], "cadute": [], "rimessi": [], "mandati": [], "spenti": []}


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	att.prefisso_foto = "giocare"
	add_child(att)
	await att.apri()
	Gioco.richiamo.connect(func(_p: String, _a: int, _m: String) -> void: conti["richiami"] += 1)
	Gioco.allarme_scattato.connect(func(_m: String, _p: String) -> void: conti["allarmi"] += 1)
	await _sistemi()
	await att.fino_alle("08:36", 10.0)
	await _lavagna()
	await _rumorosi()
	await att.fino_alle("09:40", 10.0)
	await _radio_di_giorno()
	await att.fino_alle("10:34", 10.0)
	await _radio_all_aria()
	await att.fino_alle("12:04", 10.0)
	await _tv_a_pranzo()
	await _rimprovero_e_limite()
	att.nota("richiami %d, allarmi %d, rimproveri %s" % [conti["richiami"], conti["allarmi"], conti["rimproveri"]])
	att.ok(conti["allarmi"] == 0, "nessun allarme in tutta la prova")
	get_tree().quit(att.chiudi())


# =====================================================================================================================
# Attrezzi
# =====================================================================================================================

func pe(id: int) -> Dictionary:
	return Sim.persona_id(id)


func pos(id: int) -> Vector2:
	return Vector2(float(pe(id).get("x", 0.0)), float(pe(id).get("y", 0.0)))


func ronda(id: int) -> Dictionary:
	for r in Sim.ronde():
		if int(r.get("id", -1)) == id:
			return r
	return {}


## Aspetta che `cond` diventi vera, al massimo `secondi` della simulazione (Sim.tempo()).
func finche_sim(cond: Callable, secondi: float) -> bool:
	var t0 := Sim.tempo()
	var limite := Time.get_ticks_msec() + 240000
	while not cond.call():
		if Sim.tempo() - t0 > secondi or Time.get_ticks_msec() > limite:
			return false
		await get_tree().process_frame
	return true


## Il personaggio cammina (W, telecamera girata verso `meta`) per `secondi` veri al più, o finché `fermati`.
func spingi_verso(p: String, meta: Vector2, secondi: float, fermati: Callable = Callable()) -> void:
	var gg := att.g(p)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secondi * 1000.0:
		if fermati.is_valid() and fermati.call():
			break
		var d := meta - gg.pianta()
		att._gira_telecamera(gg, Mondo.rot_y(rad_to_deg(d.angle())))
		Input.action_press("muovi_avanti")
		await get_tree().physics_frame
	Input.action_release("muovi_avanti")
	await att.reale(0.2)


## La lunghezza a piedi (A* della simulazione) da un punto a un altro dello stesso piano.
func metri_a_piedi(piano: String, da: Vector2, a: Vector2) -> float:
	var cam := Sim.percorso(piano, da.x, da.y, piano, a.x, a.y, "agente")
	if cam.is_empty():
		return INF
	var l := 0.0
	var prima := da
	for w in cam:
		var q := Vector2(float(w["x"]), float(w["y"]))
		l += prima.distance_to(q)
		prima = q
	return l


## Le pattuglie libere sul piano: in giro, niente sopra la routine, non trattenute, che reagiscono.
func pattuglie_libere(piano: String) -> Array:
	var out := []
	for r in Sim.ronde():
		if String(r.get("codice", "")) == "" or String(r["piano"]) != piano or not r.get("visibile", false) or r.get("trattenuto", false):
			continue
		if String(r.get("cima", "")) != "" or not r.get("reagisce", false) or not String(r.get("chiave", "")).begins_with("ronda:"):
			continue
		out.append(r)
	return out


func agenti_con_cima(nome: String) -> Array:
	var out := []
	for p in Sim.persone:
		if p.get("tipo") == "agente" and String(p.get("categoria", "")) == nome:
			out.append(int(p["id"]))
	return out


# =====================================================================================================================
# 0. I sistemi
# =====================================================================================================================

func _sistemi() -> void:
	print("\n========== 0. i sistemi (%s) ==========" % Sim.ora())
	att.ok(Gioco.lavagna != null and Gioco.rumorosi != null and Gioco.distrazioni != null, "Gioco.lavagna, Gioco.rumorosi e Gioco.distrazioni ci sono")
	var ogg: Array = Gioco.rumorosi.oggetti()
	ogg.sort()
	att.ok(ogg == ["cucina_secchio_lamiera", "deposito_secchio_lamiera", "mensa_pila_vassoi"], "tre oggetti rumorosi: %s" % ", ".join(ogg))
	var app: Array = Gioco.distrazioni.apparecchi()
	var radio := app.filter(func(id: String) -> bool: return not id.ends_with("_tv"))
	var tv := app.filter(func(id: String) -> bool: return id.ends_with("_tv"))
	att.ok(radio == [RADIO], "una radio sola, la radiolina della sala comune (%s): non le radio di servizio" % ", ".join(radio))
	att.ok(tv.size() == 33 and TV in tv and "sala_comune_tv" in tv and not "ristoro_tv" in tv,
		"i televisori: le 32 celle e la sala comune, non quello degli agenti (%d)" % tv.size())
	att.ok(Gioco.interazioni.esiste("lavagna:turni") and Gioco.interazioni.esiste("distrazioni:" + RADIO)
		and not Gioco.interazioni.esiste("distrazioni:comandante_scrivania"), "gli interagibili: la lavagna e la radio")
	att.ok(Gioco.rumorosi.caduto(PILA) == false and Gioco.distrazioni.acceso(RADIO) == false, "la mattina la pila è in piedi e la radio spenta")
	att.ok(Gioco.distrazioni.acceso("sala_comune_tv") and not Gioco.distrazioni.acceso(TV), "la tv della sala comune accesa, quella della cella spenta")


# =====================================================================================================================
# 1. La lavagna dei turni
# =====================================================================================================================

func _lavagna() -> void:
	print("\n========== 1. la lavagna dei turni (%s) ==========" % Sim.ora())
	await att.controlla("A")
	var a_tiro := false
	for q: Vector2 in POSTI_LETTURA:
		await att.metti("A", "pt", q.x, q.y, rad_to_deg((LAVAGNA - q).angle()))
		await att.guarda("A", LAVAGNA.x, LAVAGNA.y)
		if await att.finche(func() -> bool: return att.a_tiro() == "lavagna:turni", 0.8):
			a_tiro = true
			att.nota("da %.1f, %.1f (a %.1f m dalla lavagna) è a tiro: %s" % [q.x, q.y, q.distance_to(LAVAGNA), att.azioni_a_tiro()])
			break
	if not att.ok(a_tiro, "dal nodo est, attraverso il vetro del box, «Leggi la lavagna» è a tiro (a tiro: «%s»)" % att.a_tiro()):
		return
	att.ok(Mondo.stanza("pt", att.g("A").pianta().x, att.g("A").pianta().y).get("id", "") == "nodo_est", "chi legge sta fuori dal box (nel nodo est)")
	await att.foto("lavagna_vetro")
	# legge quando nessuno lo vede (se no lo rimproverano: è un'altra parte della prova)
	att.veloce(3.0)
	var libero := await att.finche(func() -> bool: return att.nessuno_vede("A"), 90.0)
	att.veloce(1.0)
	att.nota("nessuno vede A: %s (%s)" % [libero, att.vista_da("A")])
	var letta := {"dati": {}}
	var su_letta := func(p: String, d: Dictionary) -> void:
		if p == "A":
			letta["dati"] = d
	Gioco.lavagna.letta.connect(su_letta)
	var t_lettura := Sim.tempo()
	await att.usa("lavagna:turni", "Leggi la lavagna")
	Gioco.lavagna.letta.disconnect(su_letta)
	var d: Dictionary = letta["dati"]
	if not att.ok(not d.is_empty(), "tenendo premuto E per %.1f s A legge la lavagna" % Regole.LAVAGNA_SECONDI):
		return
	var c: Dictionary = Gioco.interfaccia.contenuto().get("lavagna", {})
	var testo := String(c.get("testo", ""))
	print("---- la lavagna (%s)\n%s\n----" % [c.get("ora", ""), testo])
	att.ok(not c.is_empty() and Gioco.interfaccia.modale_aperto(), "il riquadro della lavagna è aperto (ore %s)" % c.get("ora", ""))
	for nome in ["Ag. Moretti", "Ag. Fontana", "Ag. Rinaldi", "Ag. Gatti", "Ag. Mariani"]:
		att.ok(nome in testo, "sulla lavagna c'è %s" % nome)
	att.ok(not "Benedetti" in testo and not "pausa" in testo.to_lower() and not "portiere" in testo.to_lower(),
		"la lavagna non dice la pattuglia del sotterraneo, le pause, il portiere")
	att.ok("Prossimi passaggi:" in testo and "Un giro dura circa" in testo, "dice i prossimi passaggi e quanto dura un giro")
	var inf: Dictionary = Gioco.lavagna.infrazione("A")
	att.ok(String(inf.get("motivo", "")) == Gioco.lavagna.MOTIVO, "subito dopo averla letta, lì davanti, A sta sbirciando nel box (%s)" % inf.get("motivo", ""))
	await att.foto("lavagna_letta")
	await att.premi("interagisci")
	att.ok(Gioco.interfaccia.contenuto().get("lavagna", {}).is_empty(), "E chiude la lavagna")
	# i primi passaggi previsti di ogni ronda avvengono davvero
	var attesi := []
	for v: Dictionary in d.get("ronde", []):
		if not (v["prossimi"] as Array).is_empty():
			var p: Dictionary = v["prossimi"][0]
			attesi.append({"id": int(v["id"]), "codice": v["codice"], "t": float(p["t"]), "tipo": p["tipo"], "i": int(p["i"]), "j": int(p["j"]),
				"luogo": p["luogo"], "ora": p["ora"], "visto": -1.0, "disturbato": false})
	att.ok(attesi.size() >= 3, "almeno tre ronde con un prossimo passaggio (%d)" % attesi.size())
	# A si allontana: dopo un po' non sbircia più
	await att.metti("A", "pt", 42.2, 10.0, 90.0)
	att.ok(Gioco.lavagna.infrazione("A").is_empty(), "a %.1f m dalla lavagna non sbircia più" % att.g("A").pianta().distance_to(LAVAGNA))
	var fine := 0.0
	for x in attesi:
		fine = maxf(fine, float(x["t"]))
	att.veloce(3.0)
	var limite := Time.get_ticks_msec() + 120000
	while Sim.tempo() < fine + TOLLERANZA_S + 2.0 and Time.get_ticks_msec() < limite:
		for r in Sim.ronde():
			for x in attesi:
				if int(r.get("id", -1)) != int(x["id"]) or float(x["visto"]) >= 0.0:
					continue
				if String(r.get("cima", "")) != "" or r.get("trattenuto", false):
					x["disturbato"] = true
				var fase := int(r.get("fase", 0))
				if int(r.get("tappa", -1)) == int(x["i"]) and ((x["tipo"] == "sosta" and fase == 3) or (x["tipo"] == "affaccio" and fase == 6 and int(r.get("affaccio_n", -1)) == int(x["j"]))):
					x["visto"] = Sim.tempo()
		await get_tree().process_frame
	att.veloce(1.0)
	for x in attesi:
		if x["disturbato"]:
			att.nota("%s disturbato prima del passaggio: non conta" % x["codice"])
			continue
		var err := float(x["visto"]) - float(x["t"]) if float(x["visto"]) >= 0.0 else INF
		att.ok(absf(err) <= TOLLERANZA_S, "%s: «%s %s (%s)» — previsto alle %.1f s, visto alle %.1f s (%+.1f s)" % [x["codice"], x["ora"],
			"guarda in" if x["tipo"] == "affaccio" else "sosta", x["luogo"], x["t"], x["visto"], err])
	att.nota("letta alle %.1f s della simulazione" % t_lettura)


# =====================================================================================================================
# 2. Gli oggetti rumorosi
# =====================================================================================================================

func _rumorosi() -> void:
	print("\n========== 2. gli oggetti rumorosi (%s) ==========" % Sim.ora())
	var ru: Node = Gioco.rumorosi
	var o: Dictionary = ru._oggetti[PILA]
	var centro := Mondo.a_pianta((o["nodo"] as Node3D).global_position)
	var punto: Vector2 = ru.punto_rumore(PILA)
	var davanti := (punto - centro).normalized()
	att.nota("la pila dei vassoi in %.2f, %.2f; il rumore si sente in %.2f, %.2f" % [centro.x, centro.y, punto.x, punto.y])
	ru.caduto_ora.connect(func(id: String, chi: String, sentito: Array) -> void: conti["cadute"].append([id, chi, sentito, Sim.tempo()]))
	ru.rimesso.connect(func(id: String, ag: int) -> void: conti["rimessi"].append([id, ag, Sim.tempo()]))
	await att.controlla("A")
	var partenza := centro + davanti * 1.3
	await att.metti("A", "pt", partenza.x, partenza.y, rad_to_deg((-davanti).angle()))
	att.ok(att.stanza("A") == "mensa", "A in mensa davanti alla pila (%s)" % att.stanza("A"))
	await att.foto("pila_prima")
	# accovacciati: contro la pila non cade
	await att.premi("accovacciati")
	att.ok(att.g("A").accovacciato, "A si accovaccia")
	await spingi_verso("A", centro, 2.0)
	var d_acc: float = ru._distanza(o, att.g("A").global_position) - Giocatore.RAGGIO
	att.ok(not ru.caduto(PILA) and d_acc <= Regole.RUMOROSO_CONTATTO,
		"accovacciato A va contro la pila (a %.2f m) e non cade" % d_acc)
	await att.premi("accovacciati")
	att.ok(not att.g("A").accovacciato, "A si rialza")
	await att.metti("A", "pt", partenza.x, partenza.y, rad_to_deg((-davanti).angle()))
	# aspetta che ci sia una pattuglia libera a meno di 12 m a piedi (se no il rumore non lo sente nessuno)
	att.veloce(3.0)
	var vicine := {"lista": []}
	var trovata := await att.finche(func() -> bool:
		vicine["lista"] = []
		for r in pattuglie_libere("pt"):
			var m := metri_a_piedi("pt", Vector2(float(r["x"]), float(r["y"])), punto)
			if m <= 12.0:
				vicine["lista"].append([int(r["id"]), String(r["codice"]), m])
		return not (vicine["lista"] as Array).is_empty(), 200.0)
	att.veloce(1.0)
	att.nota("pattuglie libere vicine: %s" % [vicine["lista"]])
	if not att.ok(trovata, "una pattuglia libera passa a meno di 12 m a piedi"):
		return
	# a passo contro la pila: cade
	var indagini_prima := agenti_con_cima("indagine")
	var candidati := {}
	for r in pattuglie_libere("pt"):
		candidati[int(r["id"])] = [String(r["codice"]), metri_a_piedi("pt", Vector2(float(r["x"]), float(r["y"])), punto)]
	var suoni_prima := int(Suoni.conteggi.get("vassoi_cadono", 0))
	var richiami_prima := int(conti["richiami"])
	await spingi_verso("A", centro, 2.0, func() -> bool: return ru.caduto(PILA))
	if not att.ok(ru.caduto(PILA), "a passo A urta la pila e cade"):
		return
	var caduta: Array = conti["cadute"].back()
	att.ok(caduta[0] == PILA and caduta[1] == "A", "lo stato dice chi l'ha fatta cadere (%s)" % [Rete.leggi_stato("rumorosi/" + PILA, {})])
	await att.reale(0.3)
	att.ok(int(Suoni.conteggi.get("vassoi_cadono", 0)) == suoni_prima + 1, "suona una volta «vassoi_cadono»")
	var mod: Node3D = o["modello"]
	var giu: Node3D = o["caduto"]
	att.ok(mod != null and not mod.visible and giu != null and giu.visible, "si vedono i vassoi per terra, non più la pila")
	att.ok((o["forme"] as Array).all(func(cs: CollisionShape3D) -> bool: return cs.disabled), "per terra non si urta più (collisione spenta)")
	var msg := att.messaggi().filter(func(m: Variant) -> bool: return "pila dei vassoi" in str(m))
	att.ok(not msg.is_empty(), "A legge che ha urtato la pila dei vassoi")
	await att.foto("pila_caduta")
	# un agente solo, quello giusto
	await finche_sim(func() -> bool: return agenti_con_cima("indagine").size() > indagini_prima.size(), 1.5)
	await finche_sim(func() -> bool: return false, 1.0)
	var nuovi := agenti_con_cima("indagine").filter(func(id: int) -> bool: return not id in indagini_prima)
	var sentito: Array = caduta[2]
	att.nota("hanno sentito: %s; candidati (pattuglie libere, metri a piedi): %s; vanno a controllare: %s" % [
		sentito.map(func(id: int) -> String: return String(pe(id).get("codice", id))), candidati, nuovi.map(func(id: int) -> String: return String(pe(id).get("codice", id)))])
	if not att.ok(nuovi.size() == 1, "il rumore manda a controllare un agente solo (%d)" % nuovi.size()):
		return
	var chi: int = nuovi[0]
	var codice := String(pe(chi).get("codice", ""))
	att.ok(chi in sentito, "%s ha sentito il rumore" % codice)
	var migliore := -1
	var d_min := INF
	for id in candidati:
		if id in sentito and float(candidati[id][1]) < d_min:
			d_min = float(candidati[id][1])
			migliore = id
	if candidati.has(chi):
		att.ok(float(candidati[chi][1]) <= d_min + 1.0, "%s è la pattuglia libera più vicina a piedi fra chi l'ha sentito (%.1f m; la più vicina %s a %.1f m)" % [
			codice, float(candidati[chi][1]), candidati.get(migliore, ["?"])[0], d_min])
	else:
		att.nota("%s non era fra le pattuglie in giro (un posto che reagisce ai rumori)" % codice)
	att.ok(int(conti["richiami"]) == richiami_prima, "nessun richiamo per A")
	var chiave_prima := String(ronda(chi).get("chiave", ""))
	# A si sposta di lato: l'agente arriva e la rimette a posto
	var lato := centro + davanti * 2.5 + davanti.orthogonal() * 2.0
	await att.metti("A", "pt", lato.x, lato.y, rad_to_deg((centro - lato).angle()))
	att.veloce(3.0)
	var rimessa := await finche_sim(func() -> bool: return not ru.caduto(PILA), 90.0)
	att.veloce(1.0)
	var r_ultimo: Array = conti["rimessi"].back() if not conti["rimessi"].is_empty() else []
	att.ok(rimessa and not r_ultimo.is_empty() and int(r_ultimo[1]) == chi,
		"%s arriva e rimette a posto la pila (%.1f s dopo la caduta; dista %.1f m)" % [codice, float(r_ultimo[2]) - float(caduta[3]) if not r_ultimo.is_empty() else -1.0,
			pos(chi).distance_to(centro)])
	await att.reale(0.3)
	att.ok(mod.visible and not giu.visible and (o["forme"] as Array).all(func(cs: CollisionShape3D) -> bool: return not cs.disabled), "la pila è di nuovo in piedi e si urta")
	await att.foto("pila_rimessa")
	# l'attesa: per un po' non cade più
	att.ok(not ru.fai_cadere(PILA, "A"), "subito dopo non cade più (attesa di %.0f s)" % Regole.RUMOROSO_ATTESA_SECONDI)
	await att.metti("A", "pt", partenza.x, partenza.y, rad_to_deg((-davanti).angle()))
	await spingi_verso("A", centro, 1.5)
	att.ok(not ru.caduto(PILA) and conti["cadute"].size() == 1, "anche andandoci addosso a passo: niente secondo fracasso")
	# l'agente torna al suo giro
	var tornato := await finche_sim(func() -> bool: return String(ronda(chi).get("cima", "x")) == "" and String(ronda(chi).get("chiave", "")) == chiave_prima, 60.0)
	att.ok(tornato, "%s torna al suo giro (%s)" % [codice, ronda(chi).get("chiave", "")])
	att.veloce(3.0)
	var libera := await finche_sim(func() -> bool: return Rete.leggi_stato("rumorosi/" + PILA, null) == null, Regole.RUMOROSO_ATTESA_SECONDI + 5.0)
	att.veloce(1.0)
	att.ok(libera and Sim.tempo() - float(r_ultimo[2] if not r_ultimo.is_empty() else 0.0) >= Regole.RUMOROSO_ATTESA_SECONDI - 0.5,
		"dopo %.0f s l'attesa è finita (lo stato torna come la mattina)" % Regole.RUMOROSO_ATTESA_SECONDI)
	# il secchio della cucina per terra da quasi RUMOROSO_RIMESSO_SECONDI senza che nessuno venga: torna su da sé
	await att.metti("A", "pt", 20.0, 6.0, 0.0)
	Rete.imposta_stato("rumorosi/" + SECCHIO, {"caduto": true, "da": "", "t": Sim.tempo() - Regole.RUMOROSO_RIMESSO_SECONDI + 2.0})
	await att.reale(0.3)
	att.ok(ru.caduto(SECCHIO) and (ru._oggetti[SECCHIO]["caduto"] as Node3D).visible, "il secchio della cucina per terra (disegnato caduto)")
	var su := await finche_sim(func() -> bool: return not ru.caduto(SECCHIO), 6.0)
	r_ultimo = conti["rimessi"].back()
	att.ok(su and r_ultimo[0] == SECCHIO and int(r_ultimo[1]) == -1, "dopo %.0f s senza nessuno torna su da sé" % Regole.RUMOROSO_RIMESSO_SECONDI)


# =====================================================================================================================
# 3. La radio e i televisori
# =====================================================================================================================

## Mette il personaggio davanti alla radio finché non è a tiro (nella sala comune passano i detenuti: uno a un metro
## è «l'anziano» della via 1, e la sua «Parla» può vincere; come farebbe un giocatore, si riprova).
func _davanti_alla_radio(p: String) -> bool:
	var di: Node = Gioco.distrazioni
	var a: Dictionary = di._app[RADIO]
	var limite := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < limite:
		for metri in [1.0, 1.3, 0.8]:
			for lato in [0.0, 0.35, -0.35]:
				var q: Vector2 = a["pos"] + a["avanti"] * float(metri) + (a["avanti"] as Vector2).orthogonal() * float(lato)
				await att.metti(p, "pt", q.x, q.y, rad_to_deg((-(a["avanti"] as Vector2)).angle()))
				await att.guarda(p, a["pos"].x, a["pos"].y)
				if await att.finche(func() -> bool: return att.a_tiro() == "distrazioni:" + RADIO, 0.6):
					return true
		att.nota("davanti alla radio a tiro c'è «%s»: riprovo" % att.a_tiro())
	return false


## B, C e D (nessuno li muove) cominciano la giornata davanti alla cella C4, a tre metri dalla radio: li si sposta più
## in là, così l'unico davanti alla radio è A.
func _gli_altri_via_dalla_radio() -> void:
	var i := 0
	for p in ["B", "C", "D"]:
		await att.metti(p, "pt", 29.5 + 0.8 * i, 5.0, 180.0)
		i += 1


## Aspetta (al più `secondi` della simulazione) che nessun agente sia a meno di `metri` dall'apparecchio: chi lo accende
## sotto gli occhi di una guardia è rimproverato subito, e qui si prova il resto.
func _nessun_agente_vicino(metri: float, secondi: float, id: String = RADIO) -> bool:
	var a: Dictionary = Gioco.distrazioni._app[id]
	return await finche_sim(func() -> bool:
		for p in Sim.persone:
			if p.get("tipo") == "agente" and String(p.get("piano", "")) == "pt" \
					and Vector2(float(p.get("x", 0.0)), float(p.get("y", 0.0))).distance_to(a["pos"]) < metri:
				return false
		return true, secondi)


func _radio_di_giorno() -> void:
	print("\n========== 3a. la radio di giorno (%s) ==========" % Sim.ora())
	var di: Node = Gioco.distrazioni
	di.mandato_a_spegnere.connect(func(id: String, ag: int) -> void: conti["mandati"].append([id, ag, Sim.tempo()]))
	di.spento_da_agente.connect(func(id: String, ag: int) -> void: conti["spenti"].append([id, ag, Sim.tempo()]))
	Rete.evento.connect(func(nome: StringName, a: Dictionary) -> void:
		if nome == &"scena_fumetto" and String(a.get("testo", "")) == di.FUMETTO:
			conti["fumetti"].append([int(a.get("persona", -1)), Sim.tempo()]))
	Gioco.scena.rimproverato.connect(func(p: String, ag: int, m: String) -> void: conti["rimproveri"].append([p, ag, m, Sim.tempo()]))
	await _gli_altri_via_dalla_radio()
	await att.controlla("A")
	if not att.ok(await _davanti_alla_radio("A"), "A davanti alla radiolina della sala comune: a tiro «%s»" % att.a_tiro()):
		return
	att.ok("E:Accendi la radio" in att.azioni_a_tiro(), "l'azione è «Accendi la radio» (%s)" % [att.azioni_a_tiro()])
	await att.usa("distrazioni:" + RADIO, "Accendi la radio")
	att.ok(di.acceso(RADIO) and di._accesi.get(RADIO, {}).get("chi", "") == "A", "A accende la radio")
	var spia: Node3D = di._app[RADIO]["spia"]
	att.ok(spia != null and spia.visible, "la spia verde è accesa")
	att.ok(Suoni.ciclo_attivo("radio:" + RADIO), "suona la musica della radio (radio_musica, dal punto della radio)")
	await att.foto("radio_accesa")
	att.ok(di.raggio_adesso() == 0.0 and di.infrazione("A").is_empty(), "alle %s (lavoro e tempo libero) è normale: nessuna infrazione" % Sim.ora())
	await finche_sim(func() -> bool: return false, 15.0)
	att.ok(conti["mandati"].is_empty() and di.mandato(RADIO) == -1, "di giorno nessuno viene a spegnerla")
	await att.usa("distrazioni:" + RADIO, "Spegni la radio")
	att.ok(not di.acceso(RADIO) and not Suoni.ciclo_attivo("radio:" + RADIO) and not spia.visible, "A la spegne: niente musica, spia spenta")


func _radio_all_aria() -> void:
	print("\n========== 3b. la radio all'ora d'aria (%s) ==========" % Sim.ora())
	var di: Node = Gioco.distrazioni
	await _gli_altri_via_dalla_radio()
	await att.controlla("A")
	await _nessun_agente_vicino(9.0, 120.0)
	if not att.ok(await _davanti_alla_radio("A"), "A davanti alla radio"):
		return
	var n0: int = conti["mandati"].size()
	await att.usa("distrazioni:" + RADIO, "Accendi la radio")
	att.ok(di.acceso(RADIO) and di.raggio_adesso() == Regole.DISTRAZIONE_RAGGIO, "all'ora d'aria A accende la radio (si sente fino a %.0f m a piedi)" % di.raggio_adesso())
	att.ok(not di.infrazione("A").is_empty(), "davanti alla radio accesa fuori orario A è in infrazione (%s)" % di.infrazione("A").get("motivo", ""))
	# A se ne va lontano (oltre DISTRAZIONE_DAVANTI_METRI)
	await att.metti("A", "pt", 32.0, 6.5, 0.0)
	att.ok(di.infrazione("A").is_empty(), "lontano dalla radio no")
	# dalla cella accanto, dietro il muro, a meno di 3 m dalla radio: no
	var cella: Dictionary = Gioco.scena.punto_cella("C")
	await att.metti("A", "pt", Mondo.a_pianta(cella["pos"]).x, Mondo.a_pianta(cella["pos"]).y, 90.0)
	att.ok(Gioco.giocatore("A").pianta().distance_to(di._app[RADIO]["pos"]) < Regole.DISTRAZIONE_DAVANTI_METRI and di.infrazione("A").is_empty(),
		"nella cella C4, dietro il muro a %.1f m dalla radio, no" % Gioco.giocatore("A").pianta().distance_to(di._app[RADIO]["pos"]))
	await att.metti("A", "pt", 32.0, 6.5, 0.0)
	att.veloce(4.0)
	var mandato := await finche_sim(func() -> bool: return conti["mandati"].size() > n0, 170.0)
	att.veloce(1.0)
	if not att.ok(mandato, "una pattuglia sente la radio e lascia il giro"):
		return
	var m: Array = conti["mandati"].back()
	var chi := int(m[1])
	var r := ronda(chi)
	var codice := String(r.get("codice", ""))
	var base := String((r.get("base", {}) as Dictionary).get("percorso", ""))
	var a: Dictionary = di._app[RADIO]
	var metri := metri_a_piedi("pt", pos(chi), a["pos"] + a["avanti"])
	att.ok(String(r.get("piano", "")) == "pt" and metri <= Regole.DISTRAZIONE_RAGGIO + 1.5,
		"è %s (%s), a %.1f m a piedi dalla radio" % [codice, r.get("chiave", ""), metri])
	att.ok(String(r.get("etichetta", "")) == "distrazione" or String(r.get("cima", "")) == "ordine", "ha l'ordine «distrazione» sopra il giro (%s, %s)" % [r.get("cima", ""), r.get("etichetta", "")])
	att.ok(di.volte(chi) == 1, "è la prima volta oggi per %s" % codice)
	att.veloce(2.0)
	var spenta := await finche_sim(func() -> bool: return not di.acceso(RADIO), 60.0)
	att.veloce(1.0)
	att.ok(spenta and conti["spenti"].size() > 0 and int(conti["spenti"].back()[1]) == chi,
		"%s arriva e la spegne (a %.1f m dalla radio)" % [codice, pos(chi).distance_to(a["pos"])])
	att.ok(not conti["fumetti"].is_empty() and int(conti["fumetti"].back()[0]) == chi, "con il fumetto «%s»" % di.FUMETTO)
	await att.foto_da("radio_spenta_da_agente", "pt", a["pos"].x + 2.5, a["pos"].y + 3.5, 1.7, a["pos"].x, a["pos"].y, 1.3)
	var ripreso := await finche_sim(func() -> bool:
		var q := ronda(chi)
		return String(q.get("cima", "x")) == "" and String(q.get("chiave", "")) == "ronda:" + base, 20.0)
	att.ok(ripreso, "e riprende il suo giro (%s, tappa %d)" % [ronda(chi).get("chiave", ""), int(ronda(chi).get("tappa", -1))])
	# (Sim.ordine_finito arriva con la coda degli eventi della simulazione, un attimo dopo Sim.ronde())
	att.ok(await finche_sim(func() -> bool: return di.mandato(RADIO) == -1, 3.0), "l'ordine è finito")
	# l'attesa: riaccesa subito (appena l'agente si è allontanato), nessuno viene
	await _nessun_agente_vicino(9.0, 40.0)
	await _davanti_alla_radio("A")
	await att.usa("distrazioni:" + RADIO, "Accendi la radio")
	await att.metti("A", "pt", 32.0, 6.5, 0.0)
	var t_attesa := float(di._attesa.get(RADIO, 0.0))
	att.ok(di.acceso(RADIO) and t_attesa >= Sim.tempo() + Regole.DISTRAZIONE_ATTESA_SECONDI - 30.0,
		"A la riaccende subito: per %.0f s non richiama nessuno (fino a %.0f s, adesso %.0f s)" % [Regole.DISTRAZIONE_ATTESA_SECONDI, t_attesa, Sim.tempo()])
	var n1: int = conti["mandati"].size()
	att.veloce(3.0)
	await finche_sim(func() -> bool: return conti["mandati"].size() > n1, 45.0)
	att.veloce(1.0)
	att.ok(conti["mandati"].size() == n1 and di.acceso(RADIO), "45 s dopo è ancora accesa e nessuno è venuto")
	await _davanti_alla_radio("A")
	await att.usa("distrazioni:" + RADIO, "Spegni la radio")
	await att.metti("A", "pt", 20.0, 6.5, 0.0)


func _tv_a_pranzo() -> void:
	print("\n========== 3c. il televisore della cella a pranzo (%s) ==========" % Sim.ora())
	var di: Node = Gioco.distrazioni
	await att.controlla("A")
	var tv: Dictionary = di._app[TV]
	var q: Vector2 = tv["pos"] + tv["avanti"] * 1.4
	await _nessun_agente_vicino(9.0, 120.0, TV)
	await att.metti("A", "pt", q.x, q.y, rad_to_deg((-(tv["avanti"] as Vector2)).angle()))
	await att.guarda("A", tv["pos"].x, tv["pos"].y)
	var n0: int = conti["mandati"].size()
	if not att.ok(await att.usa("scena:tv", "Accendi la tv"), "A accende il televisore della sua cella"):
		return
	await att.reale(0.3)
	att.ok(di.acceso(TV) and di._accesi.get(TV, {}).get("chi", "") == "A", "acceso da A (Gioco.distrazioni lo sa dallo stato «scena/tv»)")
	await att.metti("A", "pt", 20.0, 6.5, 0.0)
	att.veloce(4.0)
	var mandato := await finche_sim(func() -> bool: return conti["mandati"].size() > n0, 200.0)
	att.veloce(1.0)
	if not att.ok(mandato, "a pranzo una pattuglia sente il televisore e lascia il giro"):
		return
	var chi := int(conti["mandati"].back()[1])
	var codice := String(pe(chi).get("codice", ""))
	var base := String((ronda(chi).get("base", {}) as Dictionary).get("percorso", ""))
	att.veloce(2.0)
	var spenta := await finche_sim(func() -> bool: return not di.acceso(TV), 60.0)
	att.veloce(1.0)
	att.ok(spenta and not Gioco.scena.tv_accesa(TV), "%s entra nella cella e spegne il televisore (a %.1f m)" % [codice, pos(chi).distance_to(tv["pos"])])
	var ripreso := await finche_sim(func() -> bool:
		var r := ronda(chi)
		return String(r.get("cima", "x")) == "" and String(r.get("chiave", "")) == "ronda:" + base, 20.0)
	att.ok(ripreso, "e torna al suo giro (%s)" % ronda(chi).get("chiave", ""))


func _rimprovero_e_limite() -> void:
	print("\n========== 3d. davanti alla radio accesa; il limite (%s) ==========" % Sim.ora())
	var di: Node = Gioco.distrazioni
	att.veloce(3.0)
	await finche_sim(func() -> bool: return Sim.tempo() >= float(di._attesa.get(RADIO, 0.0)), 150.0)
	att.veloce(1.0)
	await _gli_altri_via_dalla_radio()
	await att.controlla("A")
	if not att.ok(await _davanti_alla_radio("A"), "A davanti alla radio (%s)" % Sim.ora()):
		return
	await att.usa("distrazioni:" + RADIO, "Accendi la radio")
	var n0: int = conti["rimproveri"].size()
	# A resta lì: chi viene a spegnerla lo vede
	att.veloce(3.0)
	var ripreso := await finche_sim(func() -> bool: return conti["rimproveri"].size() > n0, 220.0)
	att.veloce(1.0)
	var rim: Array = conti["rimproveri"].back() if ripreso else []
	att.ok(ripreso and String(rim[0]) == "A" and String(rim[2]).begins_with("Sei accanto alla radio"),
		"A è rimproverato: «%s» (da %s)" % [rim[2] if ripreso else "", pe(int(rim[1])).get("codice", "") if ripreso else ""])
	if ripreso:
		att.ok(await finche_sim(func() -> bool: return not di.acceso(RADIO), 5.0), "e la radio si spegne")
		await att.reale(Regole.RIMPROVERO_SECONDI + 2.5)
	att.nota("mandati: %s" % [conti["mandati"].map(func(x: Array) -> String: return "%s→%s" % [x[0], pe(int(x[1])).get("codice", "")])])
	# il limite: chi ha già lasciato il giro DISTRAZIONE_MASSIMO_AGENTE volte non viene più
	var stanco := -1
	for x in conti["mandati"]:
		if di.volte(int(x[1])) >= Regole.DISTRAZIONE_MASSIMO_AGENTE:
			stanco = int(x[1])
	if stanco < 0:
		stanco = int(conti["mandati"].back()[1])
		att.nota("nessuno è arrivato al limite da sé: %s lo raggiunge per la prova" % pe(stanco).get("codice", ""))
		di._volte[stanco] = Regole.DISTRAZIONE_MASSIMO_AGENTE
	di._attesa.erase(RADIO)
	await att.metti("A", "pt", 32.0, 6.5, 0.0)
	di.accendi(RADIO, true, "A")
	var m1: int = conti["mandati"].size()
	var vicino := {"min": INF}
	att.veloce(4.0)
	await finche_sim(func() -> bool:
		var a: Dictionary = di._app[RADIO]
		if String(pe(stanco).get("piano", "")) == "pt":
			vicino["min"] = minf(float(vicino["min"]), pos(stanco).distance_to(a["pos"]))
		return conti["mandati"].size() > m1 and int(conti["mandati"].back()[1]) == stanco, 120.0)
	att.veloce(1.0)
	var mandati_dopo: Array = conti["mandati"].slice(m1)
	att.ok(not mandati_dopo.any(func(x: Array) -> bool: return int(x[1]) == stanco),
		"%s ha lasciato il giro %d volte: non ci va più (gli è passato a %.1f m; mandati poi: %s)" % [pe(stanco).get("codice", ""),
			di.volte(stanco), vicino["min"], mandati_dopo.map(func(x: Array) -> String: return String(pe(int(x[1])).get("codice", "")))])
	di.accendi(RADIO, false)
