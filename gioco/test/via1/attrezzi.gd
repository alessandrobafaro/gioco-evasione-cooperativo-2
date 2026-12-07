extends Node
## Attrezzi per le prove della via 1 in un processo solo (prova_via1, prova_fallimenti, …): la partita vera, le
## richieste che manda l'interfaccia (tasti simulati con Input.action_press, Gioco.interfaccia.rispondi per le scelte),
## un pilota automatico che cammina da un punto all'altro con i tasti di movimento (rispetto allo schermo, per come è
## girata la vista isometrica: test/isometrica/tasti_vista.gd) o spinge un carrello (A/D girano, W avanza), il tempo
## accelerato e le fotografie.
##
## IL TEMPO. Un minuto di gioco dura 3 s veri (Regole). Per non aspettare 25 minuti la prova accelera tutto il motore:
## veloce(k) mette Engine.time_scale = k e porta i passi di fisica a 60·k al secondo, così ogni passo resta di 1/60 s
## (i giocatori camminano e urtano come sempre) e la simulazione, che conta i passi di fisica, va k volte più svelta.
## Restano in secondi veri solo le cose misurate con l'orologio di sistema (le azioni tenute premute, la richiusura
## delle porte): per questo le azioni si fanno a velocità 1 e si accelera solo mentre si aspetta.

const TastiVista := preload("res://test/isometrica/tasti_vista.gd")

var errori: PackedStringArray = []
var registro := Registro.new()
var partita: Node
var foto_attive := false
## Se vera, le attese finiscono subito quando la giornata finisce (un allarme inatteso non fa aspettare per niente).
var interrompi_con_allarme := true
var prefisso_foto := "via1"
var _veloce := 1.0
var _foto_fatte: Array = []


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


## Apre la partita (server locale, si controlla A).
func apri() -> void:
	OS.add_logger(registro)
	foto_attive = DisplayServer.get_name() != "headless"
	partita = load("res://scene/partita.tscn").instantiate()
	get_parent().add_child.call_deferred(partita)
	await get_tree().process_frame
	await get_tree().process_frame
	await reale(1.5)
	Gioco.giornata.durata_esito = 1.5
	Gioco.giornata.durata_notte = 1.5
	Gioco.allarme_scattato.connect(func(m: String, p: String) -> void: nota("ALLARME (%s): %s" % [p, m]))
	Gioco.richiamo.connect(func(p: String, _a: int, m: String) -> void: nota("richiamo di %s: %s" % [p, m]))
	Gioco.perquisito.connect(func(p: String, _a: int, s: Array) -> void: nota("%s perquisito, sequestrati %s" % [p, s]))
	Gioco.giorno_iniziato.connect(func(n: int) -> void: nota("comincia il giorno %d" % n))


func chiudi() -> int:
	veloce(1.0)
	for e in registro.errori:
		errori.append("errore durante la prova: " + e)
	OS.remove_logger(registro)
	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	if not _foto_fatte.is_empty():
		print("fotografie: ", ", ".join(_foto_fatte))
	Sim.ferma()
	return 0 if errori.is_empty() else 1


func ok(cond: bool, cosa: String) -> bool:
	print("%s  %s    %s" % [_ora(), "ok" if cond else "NO", cosa])
	if not cond:
		errori.append("[%s] %s" % [_ora(), cosa])
	return cond


func nota(t: String) -> void:
	print("%s        %s" % [_ora(), t])


func _ora() -> String:
	return Sim.ora() if Sim.has_method("ora") else "--:--"


# ------------------------------------------------------------------------------------------------ tempo

func veloce(k: float) -> void:
	_veloce = k
	Engine.time_scale = k
	Engine.physics_ticks_per_second = int(60.0 * k)
	Engine.max_physics_steps_per_frame = int(8.0 * k)


## Secondi veri.
func reale(secondi: float) -> void:
	await get_tree().create_timer(secondi, true, false, true).timeout


## Secondi di gioco (con il tempo accelerato passano prima).
func aspetta(secondi: float) -> void:
	await get_tree().create_timer(secondi, true, false, false).timeout


## Aspetta che `cond` diventi vera, al massimo `secondi` di gioco. true se lo è diventata.
func finche(cond: Callable, secondi: float) -> bool:
	var passati := 0.0
	while not cond.call():
		if passati > secondi:
			return false
		if interrompi_con_allarme and Gioco.giornata and not Gioco.giornata.in_corso():
			return false
		await get_tree().process_frame
		passati += get_process_delta_time()
	return true


## Fa correre il tempo (accelerato di k) finché l'orologio di gioco non arriva a `ora` ("HH:MM"), o finché `smetti`
## diventa vera. Poi torna a velocità 1. Con `smetti` restituisce se è diventata vera (non basta arrivare all'ora).
func fino_alle(ora: String, k: float = 10.0, smetti: Callable = Callable()) -> bool:
	var p := ora.split(":")
	var m := float(int(p[0]) * 60 + int(p[1]))
	veloce(k)
	var limite := Time.get_ticks_msec() + 600000
	while fmod(Sim.minuto(), 1440.0) < m:
		if smetti.is_valid() and smetti.call():
			break
		if Time.get_ticks_msec() > limite or not Gioco.giornata.in_corso():
			veloce(1.0)
			return false
		await get_tree().process_frame
	veloce(1.0)
	return bool(smetti.call()) if smetti.is_valid() else true


# ------------------------------------------------------------------------------------------------ personaggi

func controlla(p: String) -> void:
	if Gioco.interfaccia and Gioco.interfaccia.modale_aperto():
		Gioco.interfaccia.chiudi_riquadri()
	Rete.chiedi_personaggio(p)
	await finche(func() -> bool: return Gioco.mio() == p, 2.0)
	await reale(0.1)


func g(p: String) -> Giocatore:
	return Gioco.giocatore(p)


## Mette il personaggio in un punto di pianta, girato verso `dir` (gradi di pianta). (La vista isometrica non gira:
## lo segue e basta.)
func metti(p: String, piano: String, x: float, y: float, dir: float, quota: float = NAN) -> void:
	if Gioco.interfaccia.modale_aperto():
		Gioco.interfaccia.chiudi_riquadri()
	var gg := g(p)
	var pos := Mondo.a_mondo(piano, x, y, 0.02)
	if not is_nan(quota):
		pos.y = quota
	gg.teletrasporta(pos, Mondo.rot_y(dir))
	await reale(0.4)


## Gira il personaggio che controllo verso un punto di pianta (quello che è a tiro dipende da dove è girato il corpo).
func guarda(p: String, x: float, y: float) -> void:
	var gg := g(p)
	var q := gg.pianta()
	gg.rotation.y = Mondo.rot_y(rad_to_deg(atan2(y - q.y, x - q.x)))
	await reale(0.25)


## Un passo verso dove è girato il personaggio che controllo (i tasti di movimento tenuti `secondi` veri).
func passo_avanti(p: String, secondi: float) -> void:
	var gg := g(p)
	TastiVista.premi_verso(gg, gg.rotation.y)
	await reale(secondi)
	TastiVista.lascia()


func inv(p: String) -> Dictionary:
	return Gioco.inventario(p)


func stanza(p: String) -> String:
	var gg := g(p)
	var q := gg.pianta()
	return String(Mondo.stanza(gg.piano(), q.x, q.y).get("id", ""))


# ------------------------------------------------------------------------------------------------ tasti e interazioni

func premi(azione: String, secondi: float = 0.0) -> void:
	await get_tree().process_frame
	Input.action_press(azione)
	if secondi > 0.0:
		await reale(secondi)
	else:
		await get_tree().process_frame
		await get_tree().process_frame
	Input.action_release(azione)
	await get_tree().process_frame


func a_tiro() -> String:
	return String(Gioco.interazioni.a_tiro().get("id", ""))


func azioni_a_tiro() -> Array:
	var out := []
	for a in Gioco.interazioni.a_tiro().get("azioni", []):
		out.append("%s:%s%s" % [a["tasto"], a["testo"], "" if a["attiva"] else " (no: %s)" % a["no"]])
	return out


## Aspetta che `id` sia a tiro (l'id esatto, o che cominci con `id` se finisce con «@»), poi preme il tasto dell'azione
## che si chiama `testo` (o che lo contiene), tenendolo quanto serve. false se non c'è (segna = false: senza contarlo
## come errore, per chi poi riprova).
func usa(id: String, testo: String = "", secondi: float = 2.0, segna: bool = true) -> bool:
	var trovato := await finche(func() -> bool:
		var t := a_tiro()
		return t == id or (id.ends_with("@") and t.begins_with(id)), secondi)
	if not trovato:
		return ok(false, "a tiro c'è «%s» e non «%s» (azioni: %s)" % [a_tiro(), id, azioni_a_tiro()]) if segna else false
	await reale(0.15)
	var az := {}
	for a in Gioco.interazioni.a_tiro().get("azioni", []):
		if testo == "" or testo in String(a["testo"]):
			az = a
			break
	if az.is_empty():
		return ok(false, "su «%s» non c'è l'azione «%s» (%s)" % [a_tiro(), testo, azioni_a_tiro()]) if segna else false
	if not az["attiva"]:
		return ok(false, "l'azione «%s» non si può fare: %s" % [az["testo"], az["no"]])
	var tasto := "interagisci" if az["tasto"] == "E" else "azione_alternativa"
	var durata := float(az.get("durata", 0.0))
	if durata > 0.0 or az.get("in_due", false):
		await premi(tasto, durata + 0.6)
	else:
		await premi(tasto)
	await reale(0.25)
	return true


## Parla con un agente finché non si apre la scelta (il tasto premuto proprio mentre l'agente riparte non fa niente:
## un giocatore lo ripreme). Dice lo stato del ferito se la scelta non si apre: serve a capire perché.
func parla_finche_scelta(p: String, zona: Rect2) -> bool:
	for tentativo in 3:
		if not await parla_con_un_agente(p, zona):
			return false
		if await finche(func() -> bool: return not Gioco.interfaccia.contenuto()["scelta"].is_empty(), 2.0):
			return true
		nota("la scelta non si è aperta (ferito «%s», fase «%s»): riprovo" % [Gioco.via1.ferito(), Gioco.via1.ferito_fase()])
	return false


## Risponde alla scelta aperta come fa il HUD (la i-esima risposta).
func rispondi(i: int) -> bool:
	var c := await finche(func() -> bool: return not Gioco.interfaccia.contenuto()["scelta"].is_empty(), 2.0)
	if not c:
		return ok(false, "non si è aperta la scelta")
	nota("scelta: %s → %s" % [Gioco.interfaccia.contenuto()["scelta"].get("titolo", ""), Gioco.interfaccia.contenuto()["scelta"]["opzioni"][i]])
	Gioco.interfaccia.rispondi(i)
	await reale(0.2)
	return true


## Chiude il riquadro di lettura (E) se c'è.
func chiudi_lettura() -> void:
	if not Gioco.interfaccia.contenuto()["lettura"].is_empty():
		await premi("interagisci")


func messaggi() -> Array:
	return Gioco.interfaccia.contenuto().get("messaggi", [])


# ------------------------------------------------------------------------------------------------ camminare

## Il personaggio che controllo cammina per i punti di pianta dati ([x, y] o Vector2, sul suo piano), con i tasti veri
## (W e la telecamera girata verso il punto). false se resta bloccato o non arriva. Se `arrivato` diventa vera si
## smette prima (per esempio: è fuori sulla strada).
func cammina(p: String, punti: Array, corsa: bool = false, tolleranza: float = 0.3, arrivato: Callable = Callable()) -> bool:
	var gg := g(p)
	if Gioco.mio() != p:
		return ok(false, "cammina: non controllo %s" % p)
	if corsa:
		Input.action_press("corri")
	var riuscito := true
	for q in punti:
		var meta := Vector2(float(q[0]), float(q[1])) if q is Array else q as Vector2
		var fermo_da := 0.0
		var vicino_prima := INF
		var porte_aperte := 0
		while true:
			var qui := gg.pianta()
			var d := meta - qui
			if d.length() < tolleranza or (arrivato.is_valid() and arrivato.call()):
				break
			TastiVista.premi_verso(gg, Mondo.rot_y(rad_to_deg(atan2(d.y, d.x))))
			await get_tree().physics_frame
			fermo_da += get_physics_process_delta_time()
			if d.length() < vicino_prima - 0.05:
				vicino_prima = d.length()
				fermo_da = 0.0
			elif fermo_da > 2.5:
				# Una porta che si è richiusa davanti (si chiudono da sé dopo qualche secondo vero, e con lo schermo
				# finto i fotogrammi sono lenti): la si riapre, come farebbe un giocatore.
				var t := a_tiro()
				if porte_aperte < 2 and t.begins_with("porta:") and not Gioco.porte.aperta(t.trim_prefix("porta:")):
					porte_aperte += 1
					TastiVista.lascia()
					nota("%s riapre la porta %s che si è richiusa" % [p, t.trim_prefix("porta:")])
					await usa(t, "Apri")
					fermo_da = 0.0
					vicino_prima = INF
					continue
				riuscito = ok(false, "%s resta bloccato in %s a %.1f, %.1f andando a %.1f, %.1f" % [p, gg.piano(), qui.x, qui.y, meta.x, meta.y])
				break
		if not riuscito:
			break
	TastiVista.lascia()
	Input.action_release("corri")
	await reale(0.2)
	return riuscito


## Spinge il carrello che il personaggio ha già preso (E «Spingi il carrello») per i punti dati: gira con A/D e
## avanza con W, come un giocatore. Un punto { "indietro": [x, y] } ci arriva tirando il carrello all'indietro (S).
func spingi(p: String, punti: Array, tolleranza: float = 0.45) -> bool:
	var gg := g(p)
	var riuscito := true
	for q in punti:
		var indietro: bool = q is Dictionary and (q as Dictionary).has("indietro")
		var qq: Variant = (q as Dictionary)["indietro"] if indietro else q
		var meta := Vector2(float(qq[0]), float(qq[1])) if qq is Array else qq as Vector2
		var fermo_da := 0.0
		var vicino_prima := INF
		while true:
			var qui := gg.pianta()
			var d := meta - qui
			if d.length() < tolleranza:
				break
			# l'errore di direzione: rotation.y è il davanti del giocatore (−Z); all'indietro il davanti guarda via dalla meta
			var verso := -d if indietro else d
			var voluta := Mondo.rot_y(rad_to_deg(atan2(verso.y, verso.x)))
			var errore := wrapf(voluta - gg.rotation.y, -PI, PI)
			for a in ["muovi_sinistra", "muovi_destra", "muovi_avanti", "muovi_indietro"]:
				Input.action_release(a)
			if absf(errore) > 0.04:
				Input.action_press("muovi_sinistra" if errore > 0.0 else "muovi_destra", clampf(absf(errore) * 2.5, 0.25, 1.0))
			if absf(errore) < 0.6:
				Input.action_press("muovi_indietro" if indietro else "muovi_avanti", clampf(1.0 - absf(errore), 0.3, 1.0))
			await get_tree().physics_frame
			fermo_da += get_physics_process_delta_time()
			if d.length() < vicino_prima - 0.05:
				vicino_prima = d.length()
				fermo_da = 0.0
			elif fermo_da > 4.0:
				riuscito = ok(false, "%s con il carrello resta bloccato a %.1f, %.1f andando a %.1f, %.1f" % [p, qui.x, qui.y, meta.x, meta.y])
				break
		if not riuscito:
			break
	for a in ["muovi_avanti", "muovi_indietro", "muovi_sinistra", "muovi_destra"]:
		Input.action_release(a)
	await reale(0.2)
	return riuscito


## Sale o scende la scala a pioli a cui il personaggio è agganciato (W o S) finché non ne esce, o finché `fermati`.
func pioli(p: String, su: bool, secondi: float = 20.0, fermati: Callable = Callable()) -> bool:
	var azione := "muovi_avanti" if su else "muovi_indietro"
	Input.action_press(azione)
	var fatto := await finche(func() -> bool:
		return Gioco.movimenti.movimento(p).is_empty() or (fermati.is_valid() and fermati.call()), secondi)
	Input.action_release(azione)
	await reale(0.2)
	return fatto


# ------------------------------------------------------------------------------------------------ simulazione

func persona(codice: String) -> Dictionary:
	return Sim.persona_id(Sim.persona_da_codice(codice))


func dove(codice: String) -> Vector2:
	var pe := persona(codice)
	return Vector2(float(pe.get("x", 0.0)), float(pe.get("y", 0.0)))


func vista_da(p: String) -> Array:
	return Gioco.sguardo.chi_vede(p) if Gioco.sguardo else []


## Nessuno (agenti, personale, telecamere) vede il personaggio adesso.
func nessuno_vede(p: String) -> bool:
	return vista_da(p).is_empty()


## I punti del giro di D in infermeria nel passo 10 (dal lettino al carrello dei farmaci e ritorno).
const GIRO_INFERMERIA := [Vector2(44.55, 13.5), Vector2(45.35, 13.6), Vector2(45.6, 15.5), Vector2(46.1, 17.5),
	Vector2(46.7, 19.5), Vector2(47.35, 21.08)]

## Passo 10, prima di alzarsi dal lettino, come farebbe chi gioca guardando fra le sbarre: dalle inferriate
## dell'infermeria si vede il corridoio dell'Ala C, e dal corridoio si vede dentro. D è al sicuro se adesso nessuno
## (agenti, personale, telecamere, con le regole dello sguardo) vede un punto del suo giro, e nessun agente sale per
## il corridoio verso l'infermeria (chi scende verso sud guarda dall'altra parte).
static func infermeria_al_sicuro() -> bool:
	for o in Gioco.sguardo.osservatori():
		for q: Vector2 in GIRO_INFERMERIA:
			if Gioco.sguardo.vede(o, "pt", q.x, q.y):
				return false
	for pe in Sim.persone:
		if pe.get("tipo") != "agente" or not pe.get("visibile", false) or pe.get("piano") != "pt":
			continue
		if Rect2(41.0, 17.0, 2.4, 14.0).has_point(Vector2(float(pe["x"]), float(pe["y"]))) and sin(deg_to_rad(float(pe["dir"]))) < -0.3:
			return false
	return true


## Il personaggio va a parlare con un agente fermo (al piano terra, nella zona data) e preme E «Parla». Aspetta che
## un agente si fermi (le ronde si fermano alle tappe), gli si mette davanti e ci riprova qualche volta.
func parla_con_un_agente(p: String, zona: Rect2, escludi: Array = ["A1", "A2", "A3", "A4", "A6", "A7"]) -> bool:
	for tentativo in 6:
		var scelto := {}
		veloce(3.0)
		await finche(func() -> bool:
			for pe in Sim.persone:
				if pe.get("tipo") != "agente" or not pe.get("visibile", false) or pe.get("piano") != "pt" or pe.get("codice") in escludi:
					continue
				if int(pe.get("andatura", 1)) != 0 or pe.get("collegamento", "") != "" or String(pe.get("posa", "")) in ["a_terra", "seduto"]:
					continue
				if zona.has_point(Vector2(float(pe["x"]), float(pe["y"]))):
					scelto.clear()
					scelto.merge(pe)          # (la lambda ha una copia della variabile: si cambia il dizionario)
					return true
			return false, 120.0)
		veloce(1.0)
		if scelto.is_empty():
			continue
		# Davanti all'agente, se no di fianco o dietro (davanti può esserci un tavolo o un muro).
		var c := Vector2(float(scelto["x"]), float(scelto["y"]))
		for giro in [0.0, 90.0, -90.0, 180.0]:
			var d := deg_to_rad(float(scelto["dir"]) + giro)
			var q := c + Vector2(cos(d), sin(d)) * 1.15
			await metti(p, "pt", q.x, q.y, rad_to_deg(d) + 180.0)
			if await finche(func() -> bool: return a_tiro().begins_with("via1:agenti@"), 1.0):
				nota("%s parla con %s (%s)" % [p, scelto.get("nome", ""), scelto.get("codice", "")])
				if await usa("via1:agenti@", "Parla", 1.0, false):
					return true
				# l'agente è ripartito proprio mentre gli si parlava: come farebbe un giocatore, se ne cerca un altro
				nota("%s: %s è ripartito prima di sentirlo, riprovo" % [p, scelto.get("codice", "")])
				break
		await reale(1.0)
	return ok(false, "%s non trova un agente fermo con cui parlare" % p)


# ------------------------------------------------------------------------------------------------ fotografie

## Una fotografia dalla telecamera del giocatore (solo con lo schermo: strumenti/foto.sh).
func foto(nome: String) -> void:
	if not foto_attive:
		return
	await reale(0.3)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://foto/%s_%s.png" % [prefisso_foto, nome])
	_foto_fatte.append(nome)


## Una fotografia da un punto di vista (occhio e mira in coordinate di pianta, con l'altezza sul pavimento del piano).
func foto_da(nome: String, piano: String, ox: float, oy: float, oh: float, mx: float, my: float, mh: float) -> void:
	if not foto_attive:
		return
	var cam := Camera3D.new()
	cam.fov = 70
	add_child(cam)
	cam.position = Mondo.a_mondo(piano, ox, oy, oh)
	cam.look_at(Mondo.a_mondo(piano, mx, my, mh))
	# la telecamera del giocatore si ferma (se no si riprende lo schermo), poi riparte
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	cam.make_current()
	await reale(0.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://foto/%s_%s.png" % [prefisso_foto, nome])
	_foto_fatte.append(nome)
	if rig:
		rig.set_process(true)
		rig.set_physics_process(true)
		var c: Variant = rig.get("camera")
		if c is Camera3D:
			(c as Camera3D).make_current()
	cam.queue_free()
	await reale(0.1)
