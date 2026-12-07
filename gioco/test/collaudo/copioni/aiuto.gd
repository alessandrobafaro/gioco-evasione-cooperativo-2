extends RefCounted
## Attrezzi comuni ai copioni della prova di rete della via intera (prova_rete_intera.sh): quello che fa chi gioca
## sul suo computer, con i tasti veri (E/F tenuti quanto serve, W sulle scale a pioli e per camminare, le risposte alle
## scelte come il HUD). `a` è l'attore (test/gioco_base/attore_gioco.gd).

const TastiVista := preload("res://test/isometrica/tasti_vista.gd")

var a: Object


func _init(attore: Object) -> void:
	a = attore


## Aspetta che `id` sia a tiro (o un id che comincia così, se finisce con «@») e preme il tasto dell'azione che
## contiene `testo`, tenendolo quanto dice l'azione (le azioni tenute e quelle in due). true se l'ha fatto.
func usa(id: String, testo: String = "", entro: float = 6.0) -> bool:
	var ok: bool = await a.aspetta(func() -> bool:
		var t: String = a.a_tiro()
		return t == id or (id.ends_with("@") and t.begins_with(id)), entro, "«%s» è a tiro" % id)
	if not ok:
		a.nota("  a tiro c'è «%s» %s" % [a.a_tiro(), Gioco.interazioni.a_tiro().get("azioni", [])])
		return false
	# il server controlla la distanza con la sua copia della mia posizione, che dopo un salto arriva in ritardo
	await a.pausa(0.8)
	var az := {}
	for x in Gioco.interazioni.a_tiro().get("azioni", []):
		if testo == "" or testo in String(x["testo"]):
			az = x
			break
	if az.is_empty() and testo == "Apri" and id.begins_with("porta:") and Gioco.porte.aperta(id.trim_prefix("porta:")):
		a.nota("  %s l'ha già aperta un altro" % id)
		return true
	if az.is_empty() or not az.get("attiva", false):
		return a.controlla(false, "su «%s» l'azione «%s» non c'è o non si può (%s)" % [id, testo, Gioco.interazioni.a_tiro().get("azioni", [])])
	var tasto := "interagisci" if az["tasto"] == "E" else "azione_alternativa"
	var durata := float(az.get("durata", 0.0))
	if durata > 0.0 or az.get("in_due", false):
		await a.premi(tasto, durata + 1.0)
	else:
		await a.premi(tasto)
	await a.pausa(0.4)
	if testo == "Apri" and id.begins_with("porta:"):
		await _riapri_se_richiusa(id)
	return true


## Due compagni davanti alla stessa porta chiusa premono E quasi insieme (B e D in cima alla scala a pioli della
## portineria): la prima pressione che arriva al server apre la porta, la seconda la richiude, e restano chiusi fuori
## tutti e due. Se la porta non si è aperta, la riapre; prima aspetta un tempo diverso per ogni personaggio (con la
## stessa attesa ripremerebbero di nuovo insieme), e se intanto l'ha aperta l'altro non fa niente.
func _riapri_se_richiusa(id: String) -> void:
	var porta := id.trim_prefix("porta:")
	for volta in 3:
		await a.pausa(0.6)
		if Gioco.porte.aperta(porta):
			return
		await a.pausa(0.7 * float("ABCD".find(a.mio()) + 1))
		if Gioco.porte.aperta(porta) or a.a_tiro() != id:
			return
		var azioni: Array = Gioco.interazioni.a_tiro().get("azioni", [])
		if not azioni.any(func(x: Dictionary) -> bool: return "Apri" in String(x["testo"]) and x.get("attiva", false)):
			return
		a.nota("  %s non si è aperta (l'ha premuta anche un altro, insieme): la riapro" % id)
		await a.premi("interagisci")
		await a.pausa(0.4)


## Risponde alla scelta aperta con l'opzione che contiene `cerca` (o la i-esima, se `cerca` è un numero).
func rispondi(cerca: Variant) -> bool:
	var ok: bool = await a.aspetta(func() -> bool: return not Gioco.interfaccia.contenuto()["scelta"].is_empty(), 6.0, "si apre la scelta")
	if not ok:
		return false
	var opzioni: Array = Gioco.interfaccia.contenuto()["scelta"].get("opzioni", [])
	var i := int(cerca) if cerca is int else maxi(0, opzioni.find_custom(func(o: Variant) -> bool: return String(cerca) in String(o)))
	a.nota("scelta «%s» → %s" % [Gioco.interfaccia.contenuto()["scelta"].get("titolo", ""), opzioni[i] if i < opzioni.size() else "?"])
	Gioco.interfaccia.rispondi(i)
	await a.pausa(0.4)
	return true


## Gira il mio personaggio verso un punto di pianta (a tiro c'è quello che ha davanti il corpo).
func guarda(p: String, x: float, y: float) -> void:
	var g: Giocatore = Gioco.giocatore(p)
	var q := g.pianta()
	g.rotation.y = Mondo.rot_y(rad_to_deg(atan2(y - q.y, x - q.x)))
	await a.pausa(0.3)


## Sale (o scende) la scala a pioli a cui sono agganciato, con W (o S), finché non ne esco o `fermati` diventa vera.
func pioli(p: String, su: bool, secondi: float = 25.0, fermati: Callable = Callable()) -> bool:
	var azione := "muovi_avanti" if su else "muovi_indietro"
	Input.action_press(azione)
	var ok: bool = await a.aspetta(func() -> bool:
		return Gioco.movimenti.movimento(p).is_empty() or (fermati.is_valid() and fermati.call()), secondi,
		"%s %s la scala a pioli" % [p, "sale" if su else "scende"])
	Input.action_release(azione)
	await a.pausa(0.3)
	return ok


## Cammina (correndo) per i punti di pianta dati con i tasti di movimento verso il punto (rispetto allo schermo, per
## come è girata la vista isometrica); smette se `arrivato`.
func cammina(p: String, punti: Array, arrivato: Callable = Callable()) -> bool:
	var g: Giocatore = Gioco.giocatore(p)
	Input.action_press("corri")
	var ok := true
	for q in punti:
		var meta := Vector2(float(q[0]), float(q[1]))
		var fermo := 0.0
		var meglio := INF
		while true:
			var d := meta - g.pianta()
			if d.length() < 0.3 or (arrivato.is_valid() and arrivato.call()):
				break
			TastiVista.premi_verso(g, Mondo.rot_y(rad_to_deg(atan2(d.y, d.x))))
			await a.physics_frame
			if d.length() < meglio - 0.05:
				meglio = d.length()
				fermo = 0.0
			else:
				fermo += 1.0 / Engine.physics_ticks_per_second
				if fermo > 3.0:
					ok = a.controlla(false, "%s resta bloccato a %s andando a %s" % [p, g.pianta(), meta])
					break
		if not ok:
			break
	TastiVista.lascia()
	Input.action_release("corri")
	await a.pausa(0.2)
	return ok


## Spinge il carrello che ho preso per i punti dati (A/D girano, W avanti, S indietro con { "indietro": [x, y] }),
## come test/via1/attrezzi.gd.
func spingi(p: String, punti: Array) -> bool:
	var g: Giocatore = Gioco.giocatore(p)
	var ok := true
	for q in punti:
		var indietro: bool = q is Dictionary and (q as Dictionary).has("indietro")
		var qq: Variant = (q as Dictionary)["indietro"] if indietro else q
		var meta := Vector2(float(qq[0]), float(qq[1]))
		var fermo := 0.0
		var meglio := INF
		while true:
			var d := meta - g.pianta()
			if d.length() < 0.45:
				break
			var verso := -d if indietro else d
			var errore := wrapf(Mondo.rot_y(rad_to_deg(atan2(verso.y, verso.x))) - g.rotation.y, -PI, PI)
			for x in ["muovi_sinistra", "muovi_destra", "muovi_avanti", "muovi_indietro"]:
				Input.action_release(x)
			if absf(errore) > 0.04:
				Input.action_press("muovi_sinistra" if errore > 0.0 else "muovi_destra", clampf(absf(errore) * 2.5, 0.25, 1.0))
			if absf(errore) < 0.6:
				Input.action_press("muovi_indietro" if indietro else "muovi_avanti", clampf(1.0 - absf(errore), 0.3, 1.0))
			await a.physics_frame
			if d.length() < meglio - 0.05:
				meglio = d.length()
				fermo = 0.0
			else:
				fermo += 1.0 / Engine.physics_ticks_per_second
				if fermo > 4.0:
					ok = a.controlla(false, "%s con il carrello resta bloccato a %s andando a %s" % [p, g.pianta(), meta])
					break
		if not ok:
			break
	for x in ["muovi_avanti", "muovi_indietro", "muovi_sinistra", "muovi_destra"]:
		Input.action_release(x)
	await a.pausa(0.3)
	return ok


## Il mio personaggio (o uno libero, dal server) in un punto e girato verso un altro.
func metti(p: String, piano: String, x: float, y: float, gx: float, gy: float, quota: float = NAN) -> void:
	await a.metti(p, piano, x, y, rad_to_deg(atan2(gy - y, gx - x)), quota)
	await guarda(p, gx, gy)


## Passa al personaggio (come Tab) e aspetta di averlo.
func prendi(p: String) -> bool:
	if Gioco.interfaccia and Gioco.interfaccia.modale_aperto():
		Gioco.interfaccia.chiudi_riquadri()
	a.rete.chiedi_personaggio(p)
	return await a.aspetta(func() -> bool: return a.mio() == p, 10.0, "%s passa a %s" % [a.nome, p])


## Aspetta un file scritto da un altro attore (un segnale fra i processi).
func segnale(nome: String, secondi: float = 600.0) -> bool:
	return await a.aspetta(func() -> bool: return a.esiste(nome), secondi, "segnale «%s»" % nome)


## Parla con un agente fermo (o che si ferma) nella zona, al piano terra: gli si mette davanti e preme E «Parla».
func parla_con_agente(p: String, zona: Rect2, escludi: Array = ["A1", "A2", "A3", "A4", "A6", "A7"]) -> bool:
	# (fino a una quarantina di secondi: con certi semi per una decina di secondi in sala comune non c'è nessun agente
	# fermo)
	for tentativo in 40:
		var scelto := {}
		for pe in Sim.persone:
			if pe.get("tipo") != "agente" or not pe.get("visibile", false) or pe.get("piano") != "pt" or pe.get("codice") in escludi:
				continue
			if int(pe.get("andatura", 1)) != 0 or pe.get("collegamento", "") != "" or String(pe.get("posa", "")) in ["a_terra", "seduto"]:
				continue
			if zona.has_point(Vector2(float(pe["x"]), float(pe["y"]))):
				scelto = pe
				break
		if scelto.is_empty():
			await a.pausa(1.0)
			continue
		var c := Vector2(float(scelto["x"]), float(scelto["y"]))
		for giro in [0.0, 90.0, -90.0, 180.0]:
			var d := deg_to_rad(float(scelto["dir"]) + giro)
			var q := c + Vector2(cos(d), sin(d)) * 1.15
			await metti(p, "pt", q.x, q.y, c.x, c.y)
			await a.pausa(0.5)
			if a.a_tiro().begins_with("via1:agenti@"):
				a.nota("%s parla con %s (%s)" % [p, scelto.get("nome", ""), scelto.get("codice", "")])
				await a.pausa(0.6)
				await a.premi("interagisci")
				await a.pausa(0.6)
				return true
		await a.pausa(1.0)
	return a.controlla(false, "%s non trova un agente fermo con cui parlare" % p)
