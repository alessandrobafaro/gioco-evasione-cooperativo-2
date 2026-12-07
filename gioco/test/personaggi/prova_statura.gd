extends Node
## Prova della statura delle persone (Mondo.SCALA_PERSONE), senza schermo:
##   strumenti/prova.sh res://test/personaggi/prova_statura.tscn
## - ogni aspetto è alto nel mondo quanto la misura del suo modello per il fattore; il modello (non il nodo) ha la
##   scala; mano() ha nel mondo la scala delle altezze (Mondo.SCALA_ALTEZZE: un oggetto in mano è grande come quelli
##   posati), punto_portato() ha scala 1; il più alto, cappello compreso, passa sotto l'architrave più basso;
## - capsula, occhi e mani del giocatore sono quelli di una persona di 1,75 m per la statura di gioco
##   (Mondo.STATURA_GIOCO, come prima delle figurine); la capsula è alta come le figure dei quattro giocatori, la
##   telecamera guarda gli occhi della figura (fra il collo e la cima) e i nomi stanno poco sopra la sua cima;
## - in piedi il giocatore non sta sotto un passaggio alto 1,1 m (il condotto del livello di prova del giocatore),
##   accovacciato sì, e lì sotto non si può rialzare;
## - chi siede (Popolazione, con l'anagrafe finta) ha il sedere sul sedile vero: sgabello della mensa, sgabello della
##   cella, sedia della sala visite e della sala ristoro, sedia del box agenti, e le punte dei piedi (quasi) a terra;
##   chi è sdraiato nel letto a castello (sotto e sopra) sta sul materasso e dentro il letto; chi lavora in piedi
##   all'isola della cucina ha le mani sopra il piano; chi lavora a un banco dell'officina ci sta seduto sullo sgabello
##   alto.
## Esce con 0 se va tutto bene.

const Livello := preload("res://test/giocatore/livello_prova.gd")
const Aspetti := preload("res://src/personaggi/aspetti.gd")
const SCENA_PERSONAGGIO := preload("res://scene/personaggio.tscn")
const SCENA_GIOCATORE := preload("res://scene/giocatore.tscn")
const GIOCABILI := ["M1_Rosso_Lavorante", "M1_Giallo_Lavorante", "M1_Azzurro_Lavorante", "M1_Verde_Lavorante"]
const QUI_SOTTO := Vector3(0.0, -60.0, 0.0)     # il livello di prova del giocatore, lontano dagli arredi veri

## Le persone dell'anagrafe finta: [aspetto, piano, x, y, direzione, posa, che cosa, quota di progetto dell'appoggio]
## (le quote vengono dagli script dei modelli in asset/blender: C1 sgabello 0,45 + 5 mm, B3 0,46, D4 0,45, B7 seduta,
## B1 materassi a 0,49 e 1,49 con la biancheria, C3 piano dell'isola 0,90, D10 sgabello alto 0,70; in gioco sono
## Mondo.SCALA_ALTEZZE volte tanto, vedi dati/proporzioni.json).
const PERSONE := [
	["M4_Detenuto_01", "pt", 2.8, 14.25, 90, "seduto", "sgabello della mensa", 0.455],
	["M4_Detenuto_02", "pt", 28.6, 1.1, 270, "seduto", "sgabello della cella", 0.46],
	["M3_Visitatrice", "pt", 31.85, 39.35, 270, "seduto", "sedia della sala visite", 0.46],
	["M5_Agente_01", "p1", 47.0, 25.65, 90, "seduto", "sedia della sala ristoro", 0.46],
	["M5_Agente_02", "pt", 42.35, 2.1, 180, "seduto", "sedia del box agenti", 0.5],
	["M4_Detenuto_04", "pt", 27.55, 1.25, 90, "sdraiato", "letto di sotto", 0.49],
	["M4_Detenuto_11", "pt", 27.8, 1.6, 90, "sdraiato", "letto di sopra", 1.49],
	["M4_Detenuto_10", "pt", 4.5, 24.55, 90, "lavora_in_piedi", "isola della cucina", 0.90],
	["M4_Detenuto_08", "pt", 16.125, 42.625, 90, "lavora_in_piedi", "banco dell'officina (sgabello alto)", 0.70],
]
## Il letto a castello della cella C5 (B1, 1,95 × 0,85 m, centro 27,65 1,375): chi è sdraiato ci deve stare dentro.
const LETTO_C5 := Rect2(27.225, 0.4, 0.85, 1.95)

var falliti := 0
var controlli := 0
var _pop: Node3D


func _ready() -> void:
	_esegui.call_deferred()


func _verifica(cond: bool, cosa: String) -> void:
	controlli += 1
	if not cond:
		falliti += 1
	print("%s  %s" % ["ok  " if cond else "NO  ", cosa])


func _esegui() -> void:
	var f := Personaggio.SCALA_PERSONE
	print("statura delle persone: %.2f (Mondo.SCALA_PERSONE)" % Mondo.SCALA_PERSONE)
	_verifica(is_equal_approx(f, Mondo.SCALA_PERSONE), "Personaggio usa il fattore di Mondo")
	_verifica(f >= 0.75 and f <= 0.9, "il fattore sta fra 0,75 e 0,90")
	_verifica(is_equal_approx(Giocatore.STATURA, Mondo.STATURA_GIOCO), "il corpo di gioco ha la statura di gioco (%.2f)" % Mondo.STATURA_GIOCO)
	await _aspetti(f)
	await _giocatore(Giocatore.STATURA)
	await _appoggi(f)
	print("\n%d controlli, %d falliti" % [controlli, falliti])
	get_tree().quit(1 if falliti > 0 else 0)


# ------------------------------------------------------------------------------------------------ aspetti

func _aspetti(f: float) -> void:
	print("\n— altezza degli aspetti nel mondo")
	var peggiore := 0.0
	var quale := ""
	for nome in Personaggio.ASPETTI:
		var p: Personaggio = SCENA_PERSONAGGIO.instantiate()
		p.imposta_aspetto(nome)
		add_child(p)
		var atteso: float = float(Aspetti.MISURE[nome][1]) * f
		# l'ingombro della figura nel mondo (la mesh nella posa di riposo, in piedi)
		var box := AABB()
		var primo := true
		for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
			var b := mi.global_transform * mi.get_aabb()
			box = b if primo else box.merge(b)
			primo = false
		var scarto := absf(box.end.y - atteso)
		if scarto > peggiore:
			peggiore = scarto
			quale = nome
		if nome in GIOCABILI or absf(p.altezza() - atteso) > 0.001:
			_verifica(absf(p.altezza() - atteso) < 0.001, "%s: altezza() %.3f = misura %.3f × %.2f; la figura è alta %.3f" % [
				nome, p.altezza(), Aspetti.MISURE[nome][1], f, box.end.y])
		if scarto > 0.015:
			_verifica(false, "%s: la figura è alta %.3f m, attesi %.3f" % [nome, box.end.y, atteso])
		if nome == "M2_Agente":
			var modello := p.get_node("Modello") as Node3D
			_verifica(modello.scale.is_equal_approx(Vector3.ONE * f), "il modello ha la scala del fattore")
			_verifica(p.scale.is_equal_approx(Vector3.ONE), "il nodo resta a scala 1")
			_verifica(is_equal_approx(p.scheletro().motion_scale, p.scala()), "motion_scale = scala dell'aspetto")
			_verifica(is_equal_approx(p.scala_mondo(), p.scala() * f), "scala_mondo() = scala() × fattore")
			for n in 3:
				await get_tree().process_frame
			_verifica(p.mano().global_transform.basis.get_scale().is_equal_approx(Vector3.ONE * Mondo.SCALA_ALTEZZE),
				"mano() ha nel mondo la scala delle altezze (%s): l'oggetto in mano è grande come quelli posati" % p.mano().global_transform.basis.get_scale())
			_verifica(p.punto_portato().global_transform.basis.get_scale().is_equal_approx(Vector3.ONE),
				"punto_portato() ha scala 1 nel mondo")
		p.free()
	_verifica(peggiore <= 0.015, "tutti i %d aspetti alti misura × fattore (scarto massimo %.3f m, %s)" % [Personaggio.ASPETTI.size(), peggiore, quale])


# ------------------------------------------------------------------------------------------------ giocatore

func _giocatore(f: float) -> void:
	print("\n— capsula, occhi, mani, telecamera e nomi del giocatore")
	_verifica(is_equal_approx(Giocatore.ALTEZZA, 1.75 * f) and is_equal_approx(Giocatore.RAGGIO, 0.28 * f)
		and is_equal_approx(Giocatore.ALTEZZA_ACCOVACCIATO, 1.0 * f), "capsula %.3f × %.3f m, accovacciato %.3f m" % [
		Giocatore.ALTEZZA, Giocatore.RAGGIO, Giocatore.ALTEZZA_ACCOVACCIATO])
	_verifica(is_equal_approx(Giocatore.OCCHI, 1.58 * f) and is_equal_approx(Giocatore.OCCHI_ACCOVACCIATO, 0.9 * f),
		"occhi a %.3f m (accovacciato %.3f)" % [Giocatore.OCCHI, Giocatore.OCCHI_ACCOVACCIATO])
	_verifica(is_equal_approx(Giocatore.MANI, 1.0 * f) and is_equal_approx(Giocatore.PETTO, 1.15 * f), "mani a %.3f m, petto a %.3f m" % [
		Giocatore.MANI, Giocatore.PETTO])
	_verifica(Giocatore.ALTEZZA_ACCOVACCIATO < 1.1 - 0.05 and Giocatore.ALTEZZA > 1.1 + 0.05,
		"accovacciato sotto 1,1 m, in piedi sopra (per regola)")
	# la vista isometrica non va con la statura (è ortografica): il centro dello schermo sta sul corpo
	_verifica(TelecameraGiocatore.ALZA_FUOCO > Giocatore.MANI * 0.5 and TelecameraGiocatore.ALZA_FUOCO < Giocatore.OCCHI,
		"il centro della vista a %.2f m dai piedi, sul corpo (fra il bacino e gli occhi)" % TelecameraGiocatore.ALZA_FUOCO)
	_verifica(is_equal_approx(_sotto_botola(), 1.85 * f), "in cima ai pioli sotto la botola chiusa: %.2f m" % _sotto_botola())
	var Nomi: GDScript = load("res://src/ui/schermate/nomi.gd")
	var nomi: Control = Nomi.new()
	var piu_alto := 0.0
	var piu_basso := INF
	for nome in GIOCABILI:
		var g: Giocatore = SCENA_GIOCATORE.instantiate()
		g.aspetto = nome
		g.position = QUI_SOTTO + Vector3(0.0, 0.0, -20.0)
		add_child(g)
		for n in 3:
			await get_tree().process_frame
		var p := g.figura()
		var sk := p.scheletro()
		var testa := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))).origin.y - g.global_position.y
		var collo := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Neck"))).origin.y - g.global_position.y
		piu_alto = maxf(piu_alto, p.altezza())
		piu_basso = minf(piu_basso, p.altezza())
		# la telecamera guarda gli occhi della figura: sopra il collo, sotto la cima, dentro la capsula
		var occhi := g.altezza_sguardo()
		_verifica(occhi > collo and occhi < p.altezza() and occhi <= Giocatore.OCCHI, "%s: la telecamera guarda a %.2f m, fra il collo (%.2f) e la cima (%.2f); testa a %.2f" % [
			nome, occhi, collo, p.altezza(), testa])
		# il nome poco sopra la cima della figura
		var h: float = nomi.call("sopra", g)
		_verifica(h > p.altezza() + 0.05 and h < p.altezza() + 0.3, "%s: il nome a %.2f m, poco sopra la cima (%.2f)" % [nome, h, p.altezza()])
		g.free()
	nomi.free()
	_verifica(Giocatore.ALTEZZA > piu_basso - 0.05 and Giocatore.ALTEZZA < piu_alto + 0.05,
		"la capsula (%.2f) è alta come i giocatori (%.2f–%.2f)" % [Giocatore.ALTEZZA, piu_basso, piu_alto])
	# il passaggio alto 1,1 m del livello di prova: in piedi no, accovacciato sì (e lì sotto non ci si rialza)
	var mondo := Node3D.new()
	mondo.name = "LivelloProva"
	mondo.position = QUI_SOTTO
	add_child(mondo)
	Livello.new().costruisci(mondo, false)
	var g: Giocatore = SCENA_GIOCATORE.instantiate()
	g.name = "D"
	g.personaggio = "D"
	mondo.add_child(g)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var sotto := QUI_SOTTO + Vector3((Livello.CONDOTTO_X.x + Livello.CONDOTTO_X.y) * 0.5, 0.0, 5.2)
	var spazio := get_viewport().get_world_3d().direct_space_state
	for basso in [false, true]:
		var c := CylinderShape3D.new()
		c.radius = Giocatore.RAGGIO
		c.height = Giocatore.ALTEZZA_ACCOVACCIATO if basso else Giocatore.ALTEZZA
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = c
		q.transform = Transform3D(Basis.IDENTITY, sotto + Vector3.UP * (c.height * 0.5 + 0.01))
		q.collision_mask = Mondo.STRATO_MONDO
		q.exclude = [g.get_rid()]
		var urta := not spazio.intersect_shape(q, 1).is_empty()
		_verifica(urta != basso, "sotto il condotto alto 1,1 m: %s %s" % ["accovacciato" if basso else "in piedi", "ci sta" if not urta else "non ci sta"])
	g.teletrasporta(sotto + Vector3.UP * 0.02)
	g.imposta_accovacciato(true)
	await get_tree().physics_frame
	g.imposta_accovacciato(false)
	await get_tree().physics_frame
	_verifica(g.accovacciato, "sotto il condotto il giocatore accovacciato non si rialza")
	g.teletrasporta(QUI_SOTTO + Vector3(-0.5, 0.02, 5.2))
	await get_tree().physics_frame
	g.imposta_accovacciato(false)
	await get_tree().physics_frame
	_verifica(not g.accovacciato and is_equal_approx(g.altezza_occhi(), Giocatore.OCCHI), "fuori dal condotto si rialza")
	mondo.queue_free()
	await get_tree().process_frame


func _sotto_botola() -> float:
	return float((load("res://src/gioco/movimenti.gd") as GDScript).get_script_constant_map()["SOTTO_BOTOLA"])


# ------------------------------------------------------------------------------------------------ appoggi

func _appoggi(f: float) -> void:
	print("\n— seduti, sdraiati e al lavoro (Popolazione con gli arredi veri)")
	var mondo := Node3D.new()
	mondo.name = "Mondo3D"
	add_child(mondo)
	var arredi: Node = (load("res://scene/arredi.tscn") as PackedScene).instantiate()
	mondo.add_child(arredi)
	Sim.persone.clear()
	var id := 1
	for d in PERSONE:
		Sim.persone.append({"id": id, "codice": "S%d" % id, "tipo": "detenuto", "nome": d[6], "aspetto": d[0], "piano": d[1],
			"x": float(d[2]), "y": float(d[3]), "dir": float(d[4]), "andatura": 0, "posa": d[5], "visibile": true,
			"collegamento": "", "progresso": 0.0, "piano_da": "", "piano_a": ""})
		id += 1
	_pop = (load("res://scene/popolazione.tscn") as PackedScene).instantiate()
	mondo.add_child(_pop)
	Sim.anagrafe_cambiata.emit()
	Sim.aggiornato.emit()
	_pop.call("salta")
	# le pose si sfumano (fino a 0,6 s), il modificatore delle mani si accende in 0,25 s
	for k in 90:
		await get_tree().process_frame
	await get_tree().create_timer(1.2).timeout
	for i in PERSONE.size():
		var d: Array = PERSONE[i]
		var p: Personaggio = _pop.call("corpo", i + 1)
		if p == null:
			_verifica(false, "%s: manca il corpo" % d[6])
			continue
		var q0 := float(Mondo.QUOTA[d[1]])
		var sk := p.scheletro()
		var bacino := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hips"))).origin.y - q0
		var nodo := p.global_position.y - q0
		var progetto: float = d[7] * Mondo.SCALA_ALTEZZE       # le altezze vere degli arredi, in gioco
		var vero: float = arredi.call("quota_appoggio", d[1], p.global_position.x, p.global_position.z,
			(2.0 if progetto > 1.0 else 1.2) * Mondo.SCALA_ALTEZZE, 0.05)
		match String(d[5]):
			"seduto":
				# il sedere: il sedile delle pose (Personaggio.SEDILE) nel mondo
				var sedere := nodo + Personaggio.SEDILE * p.scala_mondo()
				_verifica(absf(sedere - progetto) <= 0.04 and absf(sedere - vero) <= 0.02,
					"%s: sedere a %.3f m, sedile %.3f (di progetto %.2f)" % [d[6], sedere, vero, progetto])
				# (la posa seduta ha il bacino 10 cm sopra il sedile, nel modello del riferimento)
				var sopra := bacino - sedere
				_verifica(absf(sopra - 0.10 * p.scala_mondo()) <= 0.03,
					"%s: il bacino %.3f m sopra il sedile (%.3f atteso per la posa)" % [d[6], sopra, 0.10 * p.scala_mondo()])
			"sdraiato":
				_verifica(absf(nodo - progetto) <= 0.05 and absf(nodo - vero) <= 0.01,
					"%s: steso a %.3f m, materasso %.3f (di progetto %.2f)" % [d[6], nodo, vero, progetto])
				_verifica(bacino > nodo and bacino < nodo + 0.2, "%s: il bacino (%.3f) sta sopra il materasso" % [d[6], bacino])
				# tutto il corpo dentro il letto (piedi, testa, mani), e il letto più lungo della persona
				var dentro := true
				var lungo := 0.0
				var estremi: Array[Vector3] = []
				for o in ["Head", "LeftFoot", "RightFoot", "LeftToes", "RightToes", "LeftHand", "RightHand"]:
					var w := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(o)).origin
					estremi.append(w)
					if not LETTO_C5.grow(-0.03).has_point(Vector2(w.x, w.z)):
						dentro = false
				for a in estremi:
					for b in estremi:
						lungo = maxf(lungo, absf(a.z - b.z))
				_verifica(dentro, "%s: testa, mani e piedi dentro il letto" % d[6])
				_verifica(p.altezza() < LETTO_C5.size.y - 0.2, "%s: il letto (%.2f m) è più lungo della persona (%.2f m)" % [
					d[6], LETTO_C5.size.y, p.altezza()])
			"lavora_in_piedi":
				if progetto < 0.8 * Mondo.SCALA_ALTEZZE:
					# all'officina c'è lo sgabello alto proprio nel posto di lavoro: ci si lavora seduti
					var sedere := nodo + Personaggio.SEDILE * p.scala_mondo()
					_verifica(p.animazione == "scrivi_seduto" and absf(sedere - progetto) <= 0.03,
						"%s: seduto sullo sgabello (%s, sedere a %.3f m)" % [d[6], p.animazione, sedere])
				else:
					# le mani (il pugno, mano(): dopo il modificatore delle mani) sopra il piano, non dentro
					var mani := minf(p.mano().global_position.y, p.osso_mano().global_position.y) - q0
					_verifica(nodo == 0.0 and mani > progetto - 0.01 and mani < progetto + 0.2,
						"%s: in piedi a terra, mani a %.3f m sul piano a %.2f" % [d[6], mani, progetto])
	Sim.persone.clear()
	mondo.queue_free()
	await get_tree().process_frame
