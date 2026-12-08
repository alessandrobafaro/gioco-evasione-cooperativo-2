extends Node
## Parlare con le guardie (src/gioco/chiacchiere.gd, REGOLE.md «Parlare con le guardie») nella partita vera, in un
## processo solo, con i tasti:
##   1. finché la lamentela sul frigorifero non è nel taccuino, «Parla» è quella della via (via1:agenti), e anche lì
##      l'agente si ferma;
##   2. un agente di ronda si ferma, si gira verso chi gli parla, dice una battuta (il pannello delle frasi), resta fermo
##      e poi riparte sul suo giro;
##   3. il limite: continuando a parlargli resta fermo al più CHIACCHIERA_MASSIMO_SECONDI, poi «Non ho tempo, circola»
##      senza fermarsi per CHIACCHIERA_PAUSA_SECONDI;
##   4. due giocatori sullo stesso agente: si gira verso l'ultimo; finché uno dei due resta vicino non riparte, quando se
##      ne vanno tutti riparte subito;
##   5. un agente occupato (un ordine della regia, un richiamo) non si ferma e risponde secco;
##   6. il personale (il tecnico) risponde senza fermarsi.
## Uso:  strumenti/prova.sh res://test/via1/prova_chiacchiere.tscn
##       strumenti/foto.sh  res://test/via1/prova_chiacchiere.tscn     (in più: foto/chiacchiere_*.png, con il fumetto)

const Attrezzi := preload("res://test/via1/attrezzi.gd")
const PATTUGLIE := ["A8", "A10", "A11", "A13"]
## La sala comune del dialogo del detenuto anziano (via1_azioni.gd, «via1:anziano»: lì ogni detenuto a 1,8 m è
## «l'anziano», e il suo dialogo vince sulle chiacchiere). La parte 1 cerca la pattuglia lontano almeno MARGINE_SALA da
## qui: dopo la lamentela «a tiro» deve restare l'agente, non un detenuto che passa. (Con gli affacci delle ronde,
## SimVariante punto 9, il giro della ronda delle celle è più lungo e alle 08:36 spesso passa in mezzo alla sala: la
## parte 1 falliva due volte su tre.)
const SALA_COMUNE := Rect2(13.0, 3.8, 28.0, 4.4)
const MARGINE_SALA := 3.5

var att: Node


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	att.prefisso_foto = "chiacchiere"
	add_child(att)
	await att.apri()
	att.ok(Gioco.chiacchiere != null, "il sistema Gioco.chiacchiere c'è")
	att.ok(Sim.has_method("trattieni") and Sim.has_method("rilascia"), "Sim.trattieni e Sim.rilascia ci sono")
	await att.fino_alle("08:36", 10.0)
	await _via()
	await _ronda()
	await _limite()
	await _in_due()
	await _occupato()
	await _personale()
	get_tree().quit(att.chiudi())


# =====================================================================================================================
# Attrezzi
# =====================================================================================================================

func pe(id: int) -> Dictionary:
	return Sim.persona_id(id)


func pos(id: int) -> Vector2:
	return Vector2(float(pe(id)["x"]), float(pe(id)["y"]))


## Una pattuglia al piano terra che cammina e si può fermare (né in chiacchierata né in pausa); con `fuori_sala`,
## lontano dalla sala comune (SALA_COMUNE, MARGINE_SALA).
func pattuglia(esclusi: Array = [], fuori_sala := false) -> int:
	var trovato := {"id": -1}
	await att.finche(func() -> bool:
		for c in PATTUGLIE:
			var id := Sim.persona_da_codice(c)
			var q := pe(id)
			if id in esclusi or q.get("piano") != "pt" or not q.get("visibile", false) or int(q.get("andatura", 0)) == 0:
				continue
			if fuori_sala and SALA_COMUNE.grow(MARGINE_SALA).has_point(pos(id)):
				continue
			if String(q.get("collegamento", "")) != "" or Sim.impegno(str(id)) != "" or Gioco.chiacchiere.motivo("A", id) != "":
				continue
			trovato["id"] = id
			return true
		return false, 120.0)
	return int(trovato["id"])


## Mette il personaggio davanti alla persona (se no di fianco o dietro), girato verso di lei, finché a tiro non c'è
## `base`@id. true se c'è.
func davanti(p: String, id: int, base: String = "chiacchiere:agenti", distanza: float = 1.2) -> bool:
	for giro in [0.0, 90.0, -90.0, 180.0, 45.0, -45.0, 135.0, -135.0]:
		var c := pos(id)
		var piano := String(pe(id)["piano"])
		var d := deg_to_rad(float(pe(id)["dir"]) + giro)
		var q := c + Vector2(cos(d), sin(d)) * distanza
		# solo dove il personaggio può stare (se no l'agente lo richiama) e senza muri o sbarre in mezzo
		var strada := Sim.percorso(piano, c.x, c.y, piano, q.x, q.y, "detenuto")
		if Gioco.zone.classe(p, piano, q.x, q.y) != Gioco.zone.PERMESSO or not Sim.linea_libera(piano, c.x, c.y, q.x, q.y) \
				or strada.is_empty() or strada.size() > 4:
			continue
		await att.metti(p, piano, q.x, q.y, rad_to_deg(d) + 180.0)
		await att.guarda(p, pos(id).x, pos(id).y)
		if await att.finche(func() -> bool: return att.a_tiro() == "%s@%d" % [base, id], 0.6):
			return true
	return false


## Una pattuglia con il personaggio davanti e «Parla» a tiro: le prova una per una (davanti a una, nel corridoio, può
## essere più vicino un detenuto con il suo dialogo). -1 se nessuna.
func pattuglia_davanti(p: String, esclusi: Array = [], fuori_sala := false) -> int:
	var provati := esclusi.duplicate()
	for i in PATTUGLIE.size():
		var id := await pattuglia(provati, fuori_sala)
		if id < 0:
			return -1
		if await davanti(p, id):
			return id
		att.nota("davanti a %s a tiro c'è «%s»: provo un'altra pattuglia" % [pe(id)["codice"], att.a_tiro()])
		provati.append(id)
	return -1


func frase() -> Dictionary:
	return Gioco.interfaccia.contenuto()["frase"] if Gioco.interfaccia else {}


## La direzione dalla persona al personaggio, in gradi di pianta, e quanto ne è lontana la persona.
func scarto_verso(id: int, p: String) -> float:
	var q := Gioco.giocatore(p).pianta() - pos(id)
	return absf(wrapf(rad_to_deg(q.angle()) - float(pe(id)["dir"]), -180.0, 180.0))


## I tempi si misurano sull'orologio della simulazione (Sim.tempo(), secondi del motore): con il disegno via software
## (strumenti/foto.sh) i fotogrammi sono lenti e i secondi veri non dicono niente sulla sosta.
## Aspetta che `cond` diventi vera, al massimo `secondi` della simulazione da `t0` (predefinito: adesso).
func finche_sim(cond: Callable, secondi: float, t0: float = -1.0) -> bool:
	if t0 < 0.0:
		t0 = Sim.tempo()
	var limite := Time.get_ticks_msec() + 120000
	while not cond.call():
		if Sim.tempo() - t0 > secondi or Time.get_ticks_msec() > limite:
			return false
		await get_tree().process_frame
	return true


## Aspetta che la persona riparta (la sosta è finita: torna alla sua giornata, che può anche tenerla ferma a una tappa
## del giro); restituisce dopo quanti secondi (della simulazione) da `t0` (predefinito: adesso), o -1.
func riparte(id: int, secondi: float, t0: float = -1.0) -> float:
	if t0 < 0.0:
		t0 = Sim.tempo()
	var ripartito: bool = await finche_sim(func() -> bool: return not pe(id).get("trattenuto", false), secondi, t0)
	if not ripartito:
		att.nota("%s ancora fermo: «%s», A a %.1f m, B a %.1f m" % [pe(id).get("codice", ""), pe(id).get("attivita", ""),
			Gioco.giocatore("A").pianta().distance_to(pos(id)), Gioco.giocatore("B").pianta().distance_to(pos(id))])
	return Sim.tempo() - t0 if ripartito else -1.0


## Dove mandare un personaggio perché se ne vada dall'agente: dei due punti della sala comune (a 10 m l'uno
## dall'altro) il più lontano dall'agente, così è sempre ben oltre CHIACCHIERA_DISTANZA (un punto fisso poteva
## capitare proprio accanto alla ronda).
func lontano(id: int, dx: float = 0.0) -> Vector2:
	var q := pos(id)
	var a := Vector2(20.0 + dx, 6.0)
	var b := Vector2(30.0 + dx, 6.0)
	return a if q.distance_to(a) >= q.distance_to(b) else b


# =====================================================================================================================
# 1. Il dialogo della via: la lamentela sul frigorifero
# =====================================================================================================================

func _via() -> void:
	print("\n========== 1. il dialogo della via (%s) ==========" % Sim.ora())
	await att.controlla("A")
	att.ok(not Gioco.taccuino.e_scoperto("frigo_ristoro"), "all'inizio la lamentela sul frigorifero non è nel taccuino")
	var id := await pattuglia([], true)
	att.ok(id >= 0 and await davanti("A", id, "via1:agenti"), "A davanti a %s: a tiro c'è «via1:agenti» (%s)" % [pe(id).get("codice", ""), att.a_tiro()])
	await att.premi("interagisci")
	await att.finche(func() -> bool: return Gioco.taccuino.e_scoperto("frigo_ristoro"), 2.0)
	att.ok(Gioco.taccuino.e_scoperto("frigo_ristoro"), "A: «Parla» → la lamentela sul frigorifero (%s)" % frase().get("testo", ""))
	att.ok(await finche_sim(func() -> bool: return pe(id).get("trattenuto", false), 1.0), "anche nel dialogo della via l'agente si ferma")
	await att.reale(0.6)
	att.ok(att.a_tiro() == "chiacchiere:agenti@%d" % id, "scoperta la lamentela, a tiro c'è «chiacchiere:agenti» (%s)" % att.a_tiro())
	# lascia andare l'agente: A si allontana
	var t_via := Sim.tempo()
	var via := lontano(id)
	await att.metti("A", "pt", via.x, via.y, 0.0)
	var dopo := await riparte(id, 3.0, t_via)
	att.ok(dopo >= 0.0 and dopo < 1.5, "A se ne va: l'agente riparte subito (%.1f s)" % dopo)


# =====================================================================================================================
# 2. Un agente di ronda si ferma, si gira, riparte sul suo giro
# =====================================================================================================================

func _ronda() -> void:
	print("\n========== 2. un agente di ronda (%s) ==========" % Sim.ora())
	var id := await pattuglia_davanti("A")
	if not att.ok(id >= 0, "A davanti a una pattuglia in cammino al piano terra, a tiro «chiacchiere:agenti»"):
		return
	var giro0 := String(pe(id)["attivita"]).get_slice(":", 0)
	var pila0: Array = pe(id).get("pila", [])
	att.nota("%s: «%s» (%s)" % [pe(id)["codice"], pe(id)["attivita"], att.azioni_a_tiro()])
	await att.premi("interagisci")
	var t0 := Sim.tempo()
	att.ok(await finche_sim(func() -> bool: return pe(id).get("trattenuto", false) and pe(id)["posa"] == "parla", 1.0),
		"E «Parla»: l'agente si ferma, in posa «parla»")
	var fermo_qui := pos(id)
	att.ok(await finche_sim(func() -> bool: return scarto_verso(id, "A") < 12.0, 1.5), "si gira verso A (scarto %.0f°)" % scarto_verso(id, "A"))
	var f := frase()
	att.ok(not f.is_empty() and String(f.get("chi", "")) == String(pe(id)["nome"]) and String(f.get("testo", "")).begins_with("«"),
		"la battuta è nel pannello delle frasi: %s %s" % [f.get("chi", ""), f.get("testo", "")])
	await att.foto("ronda")
	# da fuori, di sbieco dalla parte di A: l'agente girato verso di lui e A. I corridoi sono stretti (da un punto fisso
	# si finiva nel muro): il primo punto con la vista libera verso tutti e due e almeno 35 cm liberi intorno.
	var da_a: Vector2 = Gioco.giocatore("A").pianta()
	var occhio := Vector2.ZERO
	var trovato := false
	for giro in [35.0, -35.0, 55.0, -55.0, 20.0, -20.0, 75.0, -75.0]:
		for distanza in [2.2, 1.8]:
			var q: Vector2 = fermo_qui + (da_a - fermo_qui).normalized().rotated(deg_to_rad(giro)) * distanza
			trovato = Sim.linea_libera("pt", q.x, q.y, fermo_qui.x, fermo_qui.y) and Sim.linea_libera("pt", q.x, q.y, da_a.x, da_a.y) \
				and [Vector2(0.35, 0.0), Vector2(-0.35, 0.0), Vector2(0.0, 0.35), Vector2(0.0, -0.35)].all(
					func(e: Vector2) -> bool: return Sim.linea_libera("pt", q.x, q.y, q.x + e.x, q.y + e.y))
			if trovato:
				occhio = q
				break
		if trovato:
			break
	if trovato:
		var mezzo := (fermo_qui + da_a) * 0.5
		await att.foto_da("ronda_da_fuori", "pt", occhio.x, occhio.y, 1.8, mezzo.x, mezzo.y, 1.3)
	else:
		att.nota("per la foto da fuori non c'è un punto con la vista libera")
	# resta fermo finché A è lì (CHIACCHIERA_SECONDI), poi riparte da sé
	var mosso := 0.0
	while pe(id).get("trattenuto", false) and Sim.tempo() - t0 < 12.0:
		mosso = maxf(mosso, pos(id).distance_to(fermo_qui))
		await get_tree().process_frame
	var fermo_per := Sim.tempo() - t0
	att.ok(mosso < 0.01, "fermo mentre parla (si è spostato di %.3f m)" % mosso)
	att.ok(fermo_per >= Regole.CHIACCHIERA_SECONDI - 0.5 and fermo_per <= Regole.CHIACCHIERA_SECONDI + 1.0,
		"resta fermo circa %.0f s con A vicino (%.1f s)" % [Regole.CHIACCHIERA_SECONDI, fermo_per])
	var dopo := await riparte(id, 3.0)
	att.ok(dopo >= 0.0, "poi riparte (%.1f s dopo)" % dopo)
	att.ok(String(pe(id)["attivita"]).begins_with(giro0) and pe(id).get("pila", []) == pila0,
		"e torna sul suo giro: «%s» (prima «%s»)" % [pe(id)["attivita"], giro0])
	# (Gioco.chiacchiere se ne accorge al suo giro, ogni 0,2 s)
	await finche_sim(func() -> bool: return Gioco.chiacchiere.in_corso(id).is_empty(), 1.0)
	att.ok(Gioco.chiacchiere.in_corso(id).is_empty() and Gioco.chiacchiere.pausa_fino(id) > Sim.tempo(), "la chiacchierata è finita, l'agente è in pausa")


# =====================================================================================================================
# 3. Il limite anti-trucco
# =====================================================================================================================

func _limite() -> void:
	print("\n========== 3. il limite (%s) ==========" % Sim.ora())
	var id := await pattuglia_davanti("A")
	if not att.ok(id >= 0, "A davanti a una pattuglia"):
		return
	var t0 := Sim.tempo()
	var fermo_per := 0.0
	var battute := 0
	var circola := ""     # la prima risposta «circola» comparsa nel pannello (che poi si chiude da sé)
	# continua a parlargli ogni due secondi, per quindici secondi: si ferma al più CHIACCHIERA_MASSIMO_SECONDI
	while Sim.tempo() - t0 < 15.0:
		if att.a_tiro() == "chiacchiere:agenti@%d" % id:
			await att.premi("interagisci")
			battute += 1
		var t1 := Sim.tempo()
		while Sim.tempo() - t1 < 2.0:
			if pe(id).get("trattenuto", false):
				fermo_per = Sim.tempo() - t0
			if circola == "" and String(frase().get("testo", "")) in Gioco.chiacchiere.dati["pausa"]:
				circola = String(frase()["testo"])
			await get_tree().process_frame
		# l'agente, ripartito, si allontana: A gli torna davanti
		if not pe(id).get("trattenuto", false) and att.a_tiro() != "chiacchiere:agenti@%d" % id:
			await davanti("A", id)
	att.nota("%d battute in 15 s: fermo per %.1f s, poi «%s»" % [battute, fermo_per, circola])
	att.ok(fermo_per > Regole.CHIACCHIERA_SECONDI and fermo_per <= Regole.CHIACCHIERA_MASSIMO_SECONDI + 0.8,
		"continuando a parlargli resta fermo al più %.0f s (%.1f s)" % [Regole.CHIACCHIERA_MASSIMO_SECONDI, fermo_per])
	att.ok(circola != "", "poi risponde «Non ho tempo, circola» (%s)" % circola)
	att.ok(not pe(id).get("trattenuto", false) and Gioco.chiacchiere.pausa_fino(id) > Sim.tempo() + 30.0,
		"e per un po' non si ferma più (fino a %.0f s, adesso %.0f s)" % [Gioco.chiacchiere.pausa_fino(id), Sim.tempo()])
	att.ok(Gioco.chiacchiere.motivo("B", id) == "pausa", "anche per gli altri giocatori (motivo «%s»)" % Gioco.chiacchiere.motivo("B", id))
	await att.metti("A", "pt", 20.0, 6.0, 0.0)


# =====================================================================================================================
# 4. Due giocatori sullo stesso agente
# =====================================================================================================================

func _in_due() -> void:
	print("\n========== 4. in due (%s) ==========" % Sim.ora())
	# lontano dalla sala comune: lì adesso i detenuti giocano ai tavoli, e a B che si mette di fianco all'agente capita
	# a tiro uno di loro («l'anziano») invece dell'agente
	var id := await pattuglia_davanti("A", [], true)
	if not att.ok(id >= 0, "A davanti a una pattuglia"):
		return
	await att.premi("interagisci")
	att.ok(await finche_sim(func() -> bool: return pe(id).get("trattenuto", false), 1.0), "A gli parla: si ferma")
	await att.controlla("B")
	if not att.ok(await davanti("B", id, "chiacchiere:agenti", 1.4), "B gli va vicino dall'altra parte"):
		att.nota("%s è in (%.2f; %.2f) dir %.0f, A in %s, B in %s con a tiro «%s»" % [pe(id)["codice"], pos(id).x, pos(id).y,
			float(pe(id)["dir"]), Gioco.giocatore("A").pianta(), Gioco.giocatore("B").pianta(), att.a_tiro()])
	await att.premi("interagisci")
	await att.reale(0.8)
	var c: Dictionary = Gioco.chiacchiere.in_corso(id)
	att.ok(c.get("chi", "") == "B" and c.get("tutti", {}).has("A") and c.get("tutti", {}).has("B"), "la chiacchierata è con A e B, l'ultimo è B (%s)" % c)
	att.ok(await finche_sim(func() -> bool: return scarto_verso(id, "B") < 12.0, 1.5), "l'agente si gira verso B (scarto %.0f°)" % scarto_verso(id, "B"))
	await att.foto("in_due")
	# A se ne va: B è ancora lì, l'agente resta
	var via := lontano(id)
	await att.metti("A", "pt", via.x, via.y, 0.0)
	await att.reale(0.8)
	att.ok(pe(id).get("trattenuto", false), "A se ne va, B resta: l'agente resta fermo")
	# anche B se ne va: riparte subito
	var t_via := Sim.tempo()
	via = lontano(id, 1.0)
	await att.metti("B", "pt", via.x, via.y, 0.0)
	var dopo := await riparte(id, 3.0, t_via)
	att.ok(dopo >= 0.0 and dopo < 1.2, "se ne vanno tutti e due: l'agente riparte subito (%.1f s)" % dopo)
	await att.controlla("A")


# =====================================================================================================================
# 5. Occupato: non si ferma
# =====================================================================================================================

## La parte 5 cade a cavallo della fine della tolleranza del turno di lavoro (le 09:00): la regola del lavoro
## (Gioco.lavoro) qui non è in prova, e un agente che richiama A «fuori posto» coprirebbe la risposta da controllare.
## I giocatori ripartono con la tolleranza intera.
func _tolleranza_intera() -> void:
	if Gioco.lavoro:
		for p in Gioco.PERSONAGGI:
			Gioco.lavoro._ricomincia(p, Gioco.lavoro.minuto())


func _occupato() -> void:
	print("\n========== 5. occupato (%s) ==========" % Sim.ora())
	_tolleranza_intera()
	var id := await pattuglia_davanti("A")
	if not att.ok(id >= 0, "A davanti a una pattuglia"):
		return
	# la regia gli dà un ordine (resta dov'è): è impegnato
	var dest := pos(id)
	Sim.ordina(id, [{"vai": ["pt", dest.x, dest.y], "desc": "prova: aspetta un ordine"}, {"posa": "fermo", "secondi": 20.0}], 6, "prova")
	await att.reale(0.5)
	att.ok(Sim.impegno(str(id)) == "servizio", "con un ordine della regia l'agente è impegnato (%s)" % Sim.impegno(str(id)))
	if att.ok(await davanti("A", id), "A davanti all'agente impegnato"):
		await att.premi("interagisci")
		await att.reale(0.6)
		att.ok(not pe(id).get("trattenuto", false) and String(frase().get("testo", "")) in Gioco.chiacchiere.dati["occupato"]["servizio"],
			"non si ferma e risponde secco: %s" % frase().get("testo", ""))
	Sim.annulla_ordine(id, "prova")
	Sim.ordina(id, [{"posa": "fermo", "secondi": 20.0}], 7, "richiamo")
	await att.reale(0.5)
	if att.ok(await davanti("A", id), "A davanti all'agente che insegue qualcuno"):
		await att.premi("interagisci")
		await att.reale(0.6)
		att.ok(not pe(id).get("trattenuto", false) and Gioco.chiacchiere.motivo("A", id) == "inseguimento"
				and String(frase().get("testo", "")) in Gioco.chiacchiere.dati["occupato"]["inseguimento"],
			"durante un inseguimento non si ferma (%s: %s)" % [Gioco.chiacchiere.motivo("A", id), frase().get("testo", "")])
	Sim.annulla_ordine(id, "richiamo")
	await att.metti("A", "pt", 20.0, 6.0, 0.0)


# =====================================================================================================================
# 6. Il personale risponde senza fermarsi
# =====================================================================================================================

func _personale() -> void:
	print("\n========== 6. il personale (%s) ==========" % Sim.ora())
	var t1 := Sim.persona_da_codice("T1")
	await att.controlla("C")
	if not att.ok(t1 >= 0 and pe(t1).get("visibile", false) and await davanti("C", t1, "chiacchiere:personale:T1", 1.0),
			"C davanti al tecnico (a tiro: %s)" % att.a_tiro()):
		return
	await att.premi("interagisci")
	await att.reale(0.6)
	var f := frase()
	att.ok(String(f.get("testo", "")) in Gioco.chiacchiere.dati["personale"]["T1"] and String(f.get("chi", "")) == String(pe(t1)["nome"]),
		"il tecnico risponde: %s %s" % [f.get("chi", ""), f.get("testo", "")])
	att.ok(not pe(t1).get("trattenuto", false), "e non si ferma")
	await att.foto("tecnico")
