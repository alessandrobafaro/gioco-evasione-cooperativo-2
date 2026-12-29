extends RefCounted
## Copione di Anna nella prova di rete della via intera (prova_rete_intera.sh): ospita (server) e gioca A, e B con Tab
## quando serve. Bruno (client) gioca C, Carla (client) gioca D. Anna tiene l'orologio: accelera il tempo (solo qui,
## dove gira la simulazione) mentre si aspetta. Lo sguardo è spento (filtro_osservatori): qui si prova che la via passa
## per la rete, non chi vede chi (lo provano le prove in un processo solo e il collaudo a piedi).
## I passi 5–8 (acqua, tecnico, chiavi, porta del generatore) li prova già test/via1/prova_rete.sh: qui il fermaporta
## si mette sulla porta del generatore dal server.

const Aiuto := preload("res://test/collaudo/copioni/aiuto.gd")
const Attrezzi := preload("res://test/via1/attrezzi.gd")

var a: Object
var h: RefCounted


func esegui(attore: Object) -> void:
	a = attore
	h = Aiuto.new(a)
	var rete: Node = a.rete
	a.controlla(rete.ospita("Anna", a.porta) == OK, "ospita sulla porta %d" % a.porta)
	if a.arg.get("tramite", "no") != "no":
		await a.aspetta(func() -> bool: return rete.tramite.get("fase", "") == "aperto", 20.0, "il tramite dà il codice")
	a.scrivi("aperto", rete.tramite.codice if a.arg.get("tramite", "no") != "no" else "127.0.0.1:%d" % a.porta)
	await a.aspetta(func() -> bool: return rete.giocatori.size() == 3, 60.0, "entrano Bruno e Carla")
	rete.chiedi_personaggio("A")
	await a.barriera("scelti", 3)
	rete.inizia_partita()
	await a.aspetta(func() -> bool: return a.in_partita(), 30.0, "Anna è in partita")
	await a.barriera("in_partita", 3)
	var via: Node = Gioco.via1
	var o: Node = Gioco.oggetti
	var mv: Node = Gioco.movimenti
	Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	a.controlla(Gioco.mio() == "A", "Anna ha A")

	# --- 1–3: Bruno (C) e Carla (D) ---------------------------------------------------------------------------------
	a.scrivi("via_leva", "")
	await a.aspetta(func() -> bool: return via.fatto(1) and via.fatto(2) and via.fatto(3), 180.0, "Bruno e Carla: passi 1, 2, 3")

	# --- 4: A raccoglie dal carrello sotto lo scivolo e nasconde la leva ---------------------------------------------
	await h.metti("A", "s", 8.85, 9.55, 8.85, 11.15)
	await h.usa("carrello:scivolo_carrello_arrivo", "Prendi")
	await h.rispondi(o.nome("piede_di_porco"))
	await h.metti("A", "s", 6.0, 21.85, 6.0, 23.0)
	await h.usa("cont:lavanderia_essiccatoio_3", "Apri")
	await h.usa("cont:lavanderia_essiccatoio_3", "Nascondi")
	await h.usa("cont:lavanderia_essiccatoio_3", "Chiudi")
	await a.aspetta(func() -> bool: return via.fatto(4), 5.0, "passo 4: la leva nell'essiccatoio")
	await h.metti("A", "s", 8.85, 9.55, 8.85, 11.15)
	await h.usa("carrello:scivolo_carrello_arrivo", "Prendi")
	if not Gioco.interfaccia.contenuto()["scelta"].is_empty():
		await h.rispondi(o.nome("fermaporta"))
	await a.aspetta(func() -> bool: return Gioco.inventario("A").get("mano", "") == "fermaporta", 5.0, "A ha il fermaporta")
	# (5–8 li prova test/via1/prova_rete.sh) il fermaporta sulla porta del generatore
	o.sposta("fermaporta", {"a": "porta", "porta": "s:7"})
	await a.aspetta(func() -> bool: return Gioco.porte.aperta("s:7"), 5.0, "la porta del generatore è tenuta aperta dal fermaporta")
	await h.metti("A", "s", 9.0, 15.0, 9.0, 16.0)

	# --- 9–10: il pugno alle docce, l'infermeria, il lassativo (Bruno e Carla) ---------------------------------------
	a.scrivi("via_docce", "")
	await a.aspetta(func() -> bool: return via.ferito() == "D", 120.0, "Bruno stende D (Carla)")
	_veloce(2.0)
	await a.aspetta(func() -> bool: return via.ferito_fase() in ["detto", "portato", "lettino"], 300.0, "Bruno lo dice a un agente")
	_veloce(4.0)
	await a.aspetta(func() -> bool: return via.ferito_fase() == "lettino", 300.0, "l'agente porta D sul lettino (passo 9)")
	a.controlla(via.fatto(9), "passo 9")
	_veloce(2.0)
	# il medico in degenza, e nessuno che dal corridoio dell'Ala C possa vedere D in piedi (dalle inferriate
	# dell'infermeria chi passa vede dentro): chi gioca guarda fra le sbarre prima di alzarsi
	await a.aspetta(func() -> bool: return float(Sim.persona_id(Sim.persona_da_codice("M1")).get("x", 0.0)) > 50.2 and Attrezzi.infermeria_al_sicuro(),
		200.0, "il medico va in degenza, e dal corridoio dell'Ala C non guarda nessuno")
	_veloce(1.0)
	a.scrivi("ghiaccio", "")
	await a.aspetta(func() -> bool: return via.ferito_fase() != "lettino" or not Gioco.giornata.in_corso(), 200.0, "il medico rimanda D in sezione")
	a.controlla(via.ferito_fase() == "dimesso" and via.fatto(10), "passo 10: D dimesso con il lassativo (%s)" % via.ferito_fase())

	# --- 11–12: gli indizi (Carla e Bruno), la dose nel tofu (Carla) ------------------------------------------------
	a.scrivi("via_indizi", "")
	_veloce(2.0)
	await a.aspetta(func() -> bool: return via.fatto(11), 400.0, "passo 11: il portiere è vegano, il pranzo è nel frigo")
	_veloce(1.0)
	a.scrivi("via_dose", "")
	await a.aspetta(func() -> bool: return via.fatto(12), 120.0, "passo 12: la dose nel tofu (alle %s)" % Sim.ora())

	# --- 13: A forza la botola -----------------------------------------------------------------------------------------
	await h.metti("A", "s", 6.0, 21.85, 6.0, 23.0)
	await h.usa("cont:lavanderia_essiccatoio_3", "Apri")
	await h.usa("cont:lavanderia_essiccatoio_3", "Prendi")
	await h.usa("cont:lavanderia_essiccatoio_3", "Chiudi")
	await h.metti("A", "s", 11.75, 34.05, 11.75, 35.0)
	await h.usa("via1:botola", "Fai leva")
	a.controlla(String(via.stato("botola", "")) == "smossa", "il chiusino stride")
	await h.metti("A", "s", 9.2, 34.8, 8.0, 34.8)
	var a5 := Sim.persona_da_codice("A5")
	await a.aspetta(func() -> bool: return via.call("_in_ordine", a5, via.ET_ISOLAMENTO), 5.0, "l'agente dell'isolamento esce")
	_veloce(3.0)
	await a.aspetta(func() -> bool: return not via.call("_in_ordine", a5, via.ET_ISOLAMENTO), 200.0, "e torna al suo posto")
	_veloce(1.0)
	await h.metti("A", "s", 11.75, 34.05, 11.75, 35.0)
	await h.usa("via1:botola", "Fai leva")
	a.controlla(via.fatto(13), "passo 13: il chiusino cede")
	await h.metti("A", "s", 7.0, 35.0, 6.0, 35.0)
	await a.premi("lascia")

	# --- 14: C e D nello scivolo e nei carrelli; A e B (Tab) li spingono -----------------------------------------
	a.scrivi("via_scivolo", "")
	await a.aspetta(func() -> bool: return a.esiste("D_nascosto"), 300.0, "C e D sono nascosti nei carrelli della lavanderia")
	await _spingi("A", "lavanderia_carrello_3", [7.8, 22.75], [[7.8, 18.6], [7.9, 17.7], [9.2, 17.7], [11.6, 17.7], [11.8, 20.0], [11.6, 31.0], [11.4, 33.2]])
	await h.prendi("B")
	await _spingi("B", "lavanderia_carrello_2", [9.1, 22.75], [{"indietro": [9.1, 23.35]}, [8.0, 22.6], [7.9, 19.0], [7.9, 18.6],
		[7.9, 17.7], [9.2, 17.7], [11.6, 17.7], [11.8, 20.0], [11.8, 28.5]])
	a.scrivi("spinti", "")
	await a.aspetta(func() -> bool: return via.fatto(14), 120.0, "passo 14: C e D in fondo al corridoio")

	# --- 15: B la valvola, A il quadro: buio --------------------------------------------------------------------------
	await h.metti("B", "s", 4.15, 41.6, 3.0, 41.6)
	await h.usa("via1:valvola", "Chiudi")
	await h.metti("B", "s", 2.0, 40.0, 0.0, 40.0)
	await h.prendi("A")
	await h.metti("A", "s", 1.35, 35.9, 0.3, 35.9)
	await h.usa("via1:quadro", "Sposta")
	await a.aspetta(func() -> bool: return bool(Rete.leggi_stato("buio", false)) and via.fatto(15), 5.0, "passo 15: buio")
	a.scrivi("buio", "")
	# --- 16: A con la leva sulla porta; intanto Bruno e Carla sollevano la botola (17, prima parte) ---------------------
	var pl := Mondo.a_pianta(o.posto("piede_di_porco").get("pos", Vector3.ZERO))
	await h.metti("A", "s", pl.x - 0.7, pl.y, pl.x, pl.y)
	await h.usa("ogg:piede_di_porco", "Prendi")
	await h.metti("A", "s", 7.2, 34.6, 9.0, 35.2)
	a.scrivi("via_solleva", "")
	await a.aspetta(func() -> bool: return Gioco.porte.aperta("s:botola"), 120.0, "Bruno e Carla sollevano il chiusino, in due")
	_veloce(3.0)
	await a.aspetta(func() -> bool: return String(via.stato("tecnico", "")) == "generatore", 120.0, "il tecnico scende")
	# dall'officina, per la scala di servizio S4: sbuca sul pianerottolo accanto alla porta del generatore
	await a.aspetta(func() -> bool:
		var t: Dictionary = Sim.persona_id(Sim.persona_da_codice("T1"))
		return String(t.get("collegamento", "")) == "S4" or (t.get("piano") == "s"
			and Vector2(float(t.get("x", 0.0)), float(t.get("y", 0.0))).distance_to(Vector2(10.7, 38.0)) < 3.0), 200.0, "il tecnico scende dalla scala S4")
	_veloce(1.0)
	await a.aspetta(func() -> bool:
		var t: Dictionary = Sim.persona_id(Sim.persona_da_codice("T1"))
		return t.get("piano") == "s" and Vector2(float(t["x"]), float(t["y"])).distance_to(Gioco.giocatore("A").pianta()) < 1.85, 60.0, "il tecnico entra dalla porta")
	var t1: Dictionary = Sim.persona_id(Sim.persona_da_codice("T1"))
	await h.guarda("A", float(t1["x"]), float(t1["y"]))
	await h.usa("via1:colpisci@", "Colpisci", 2.0)
	a.controlla(via.fatto(16) and Gioco.giornata.in_corso(), "passo 16: il tecnico è steso, nessun allarme")
	# A e B giù nel cunicolo, quando C e D si sono tolti dal chiusino
	await a.aspetta(func() -> bool: return a.esiste("C_cunicolo") and a.esiste("D_cunicolo"), 120.0, "C e D sono nel cunicolo")
	for p in ["A", "B"]:
		await h.prendi(p)
		await h.metti(p, "s", 11.75, 34.05, 11.75, 35.0)
		await h.usa("scala:botola_cunicolo:alto", "Scendi")
		await h.pioli(p, false)
		a.controlla(Gioco.giocatore(p).global_position.y < -5.0, "%s è nel cunicolo" % p)
		await h.cammina(p, [[12.3, 35.0], [45.6 + (0.0 if p == "A" else 0.8), 35.0]])

	# --- 17–18: dalle 14:30 la portineria è vuota: su, atrio, portone -------------------------------------------------
	_veloce(6.0)
	await a.aspetta(func() -> bool: return Sim.minuto() >= 14 * 60 + 31, 600.0, "si aspettano le 14:30")
	_veloce(1.0)
	a.controlla(String(via.stato("portiere", "")) == "bagno", "il lassativo fa effetto: il portiere è in bagno")
	await a.aspetta(func() -> bool: return via.in_portineria().is_empty(), 60.0, "la portineria è vuota (alle %s)" % Sim.ora())
	a.scrivi("via_su", "")
	await h.segnale("botola_aperta", 300.0)
	for p in ["B", "A"]:
		await h.prendi(p)
		await _fuori(p)
	await a.aspetta(func() -> bool: return Gioco.giornata.fase() == Gioco.giornata.FASE_VITTORIA, 10.0, "VITTORIA (qui, sul server)")
	var passi: Array = via.passi()
	a.controlla([1, 2, 3, 4, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18].all(func(n: int) -> bool: return n in passi), "passi fatti: %s" % [passi])
	a.scrivi("vittoria", "")
	await a.barriera("fine", 3, 120.0)
	await a.pausa(1.0)


func _veloce(k: float) -> void:
	Engine.time_scale = k
	Engine.physics_ticks_per_second = int(60 * k)
	Engine.max_physics_steps_per_frame = int(8 * k)


func _spingi(p: String, carrello: String, presa: Array, via_: Array) -> void:
	await h.metti(p, "s", float(presa[0]), float(presa[1]), float(presa[0]), float(presa[1]) - 1.0)
	var ar: Node3D = Gioco.arredi().trova(carrello)
	await h.guarda(p, ar.global_position.x, ar.global_position.z)
	await h.usa("carrello:" + carrello, "Spingi")
	a.controlla(Gioco.movimenti.movimento(p).get("tipo") == "spinge", "%s spinge %s" % [p, carrello])
	a.controlla(await h.spingi(p, via_), "%s spinge il carrello fino in fondo al corridoio" % p)
	await h.usa("carrello:" + carrello, "Lascia")


## Dal cunicolo sotto la botola della portineria fino alla strada.
func _fuori(p: String) -> void:
	await h.cammina(p, [[48.1, 35.0]])
	await h.guarda(p, 48.7, 35.0)
	await h.usa("scala:botola_portineria:basso", "Sali")
	await h.pioli(p, true)
	a.controlla(Gioco.giocatore(p).piano() == "pt", "%s è salito in portineria" % p)
	await h.cammina(p, [[48.6, 37.6]])
	await h.guarda(p, 48.65, 38.6)
	if not Gioco.porte.aperta("pt:95"):
		await h.usa("porta:pt:95", "Apri")
	await h.cammina(p, [[48.65, 39.4], [50.0, 43.0]])
	await h.guarda(p, 50.0, 44.0)
	if not Gioco.porte.aperta("pt:17"):
		await h.usa("porta:pt:17", "Apri")
	await h.cammina(p, [[50.0, 45.6]], func() -> bool: return Gioco.giornata.e_fuori(p) or Gioco.giornata.fase() == Gioco.giornata.FASE_VITTORIA)
	await a.aspetta(func() -> bool: return Gioco.giornata.e_fuori(p) or Gioco.giornata.fase() == Gioco.giornata.FASE_VITTORIA, 5.0, "%s è fuori" % p)
