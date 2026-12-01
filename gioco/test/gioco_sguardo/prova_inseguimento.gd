extends Node
## Prova dell'inseguimento (REGOLE.md, «Farsi vedere»): un giocatore richiamato che scappa di corsa (W e Maiusc, i
## tasti veri) viene raggiunto MENTRE CORRE e perquisito, perché l'agente che insegue corre più svelto di lui
## (Regole.VELOCITA_INSEGUIMENTO contro Giocatore.VELOCITA_CORSA). Il richiamo si chiude come sempre: perquisizione,
## sequestro degli oggetti rubati, ritorno in sala comune, nessun allarme. (Chi invece sparisce alla vista dell'agente
## fa scattare l'allarme: lo prova prova_sguardo.tscn, punto 4.)
## La partita vera (attrezzi di test/via1/attrezzi.gd), un agente messo apposta nel corridoio dell'Ala D, gli altri
## osservatori spenti con Gioco.sguardo.filtro_osservatori; l'infrazione è un segno di richiamo (Gioco.sguardo.segna).
## Uso: strumenti/prova.sh res://test/gioco_sguardo/prova_inseguimento.tscn

const Attrezzi := preload("res://test/via1/attrezzi.gd")
## A scappa verso ovest per il corridoio dell'Ala D, poi a nord per quello dell'Ala B: 45 m, 14 s di corsa.
const FUGA := [[12.2, 35.2], [11.8, 33.5], [11.8, 14.5]]

var att: Node
var _vel_a := 0.0              # velocità di A (m/s, in pianta) all'ultimo passo di fisica prima della perquisizione
var _q_prima := Vector2.INF
var _segui := false


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	add_child(att)
	await att.apri()
	var S: Node = Gioco.sguardo
	var perquisiti: Array = []
	var allarmi: Array = []
	Gioco.perquisito.connect(func(p: String, _a: int, seq: Array) -> void: perquisiti.append([p, seq]))
	Gioco.allarme_scattato.connect(func(m: String, p: String) -> void: allarmi.append([p, m]))
	att.ok(Regole.VELOCITA_INSEGUIMENTO > Giocatore.VELOCITA_CORSA, "l'agente che insegue corre più svelto di un giocatore (%.1f contro %.1f m/s)" % [Regole.VELOCITA_INSEGUIMENTO, Giocatore.VELOCITA_CORSA])
	var ag: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Ag. Prova", "piano": "pt", "x": 40.0, "y": 35.2, "dir": 180.0})
	att.ok(await att.finche(func() -> bool: return Sim.persona_id(ag).get("visibile", false), 3.0), "c'è l'agente della prova, nel corridoio dell'Ala D")
	S.filtro_osservatori = func(o: Dictionary) -> bool: return o["tipo"] != "telecamera" and int(o["id"]) == ag
	await att.controlla("A")
	await att.metti("A", "pt", 36.0, 35.2, 180.0)
	Gioco.oggetti.crea("lassativo", {"a": "tasca", "chi": "A"})
	S.segna("A", "Prova: fuori posto", S.RICHIAMO, 3.0)
	att.ok(await att.finche(func() -> bool: return S.richiamo_in_corso("A"), 4.0), "l'agente vede A, a 4 m, e lo richiama")
	# A scappa di corsa; si annota la sua velocità a ogni passo di fisica, fino alla perquisizione
	var g: Giocatore = att.g("A")
	var da := g.pianta()
	var preso := func() -> bool: return S.indicatore("A")["fase"] == "perquisizione"
	_segui = true
	var t0 := Time.get_ticks_msec()
	await att.cammina("A", FUGA, true, 0.3, preso)
	_segui = false
	var secondi := (Time.get_ticks_msec() - t0) / 1000.0
	var q := g.pianta()
	var pe := Sim.persona_id(ag)
	att.nota("A è partito da %.1f, %.1f ed è a %.1f, %.1f dopo %.1f s; l'agente è a %.1f m (%s)" % [da.x, da.y, q.x, q.y,
		secondi, q.distance_to(Vector2(float(pe["x"]), float(pe["y"]))), pe.get("attivita", "")])
	att.ok(preso.call(), "l'agente raggiunge A prima della fine della fuga e lo perquisisce")
	att.ok(_vel_a > Giocatore.VELOCITA_CORSA - 0.4, "A stava correndo quando l'hanno preso (%.1f m/s)" % _vel_a)
	att.ok(await att.finche(func() -> bool: return not perquisiti.is_empty(), Regole.PERQUISIZIONE_SECONDI + 3.0), "la perquisizione finisce")
	att.ok(not perquisiti.is_empty() and perquisiti[0][0] == "A" and "lassativo" in perquisiti[0][1], "sequestrato il lassativo (%s)" % [perquisiti])
	await att.reale(0.5)
	att.ok(att.stanza("A") == "sala_comune" and not g.bloccato, "A è riaccompagnato in sala comune, ed è libero (%s)" % att.stanza("A"))
	att.ok(allarmi.is_empty() and Gioco.giornata.in_corso(), "nessun allarme (%s)" % [allarmi])
	get_tree().quit(att.chiudi())


func _physics_process(dt: float) -> void:
	if not _segui or att == null or dt <= 0.0:
		return
	var g: Giocatore = att.g("A")
	var q := g.pianta()
	if Gioco.sguardo.indicatore("A")["fase"] == "richiamo" and _q_prima != Vector2.INF:
		_vel_a = q.distance_to(_q_prima) / dt
	_q_prima = q
