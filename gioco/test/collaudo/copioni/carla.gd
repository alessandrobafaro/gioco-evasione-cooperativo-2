extends RefCounted
## Copione di Carla nella prova di rete della via intera: client, personaggio D. Riceve la leva da C (Bruno) fra le
## sbarre, prende il fermaporta, butta lenzuola, leva e fermaporta nello scivolo; si fa stendere alle docce e portare
## in infermeria, prende il lassativo mentre il medico è via; legge il cartello della pausa e parla col portiere; mette
## la dose nel tofu; si butta nello scivolo, si nasconde in un carrello; solleva il chiusino in due con Bruno; esce.

const Aiuto := preload("res://test/collaudo/copioni/aiuto.gd")

var a: Object
var h: RefCounted


func esegui(attore: Object) -> void:
	a = attore
	h = Aiuto.new(a)
	var rete: Node = a.rete
	await h.segnale("aperto", 60.0)
	await a.pausa(1.0)
	rete.entra(FileAccess.get_file_as_string(a.dir.path_join("aperto")), "Carla")
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "Carla è entrata")
	rete.chiedi_personaggio("D")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == "D", 10.0, "Carla ha D")
	await a.barriera("scelti", 3)
	await a.aspetta(func() -> bool: return a.in_partita(), 40.0, "la partita si carica anche qui")
	await a.barriera("in_partita", 3)
	var via: Node = Gioco.via1
	var o: Node = Gioco.oggetti
	var mv: Node = Gioco.movimenti

	# --- 1–3: la leva fra le sbarre, il fermaporta, lo scivolo -----------------------------------------------------------
	await h.segnale("via_leva")
	await h.metti("D", "pt", 14.6, 35.75, 14.6, 37.0)
	a.scrivi("D_alle_sbarre", "")
	await a.aspetta(func() -> bool: return Gioco.inventario("D").get("mano", "") == "piede_di_porco", 60.0, "D riceve la leva da C (Bruno)")
	a.controlla(Gioco.giocatore("D").oggetto_in_mano() != null, "e la vedo in mano a D")
	await h.metti("D", "pt", 12.25, 14.2, 13.0, 14.2)
	await h.usa("porta:pt:33", "Prendi il fermaporta")
	await a.aspetta(func() -> bool: return "fermaporta" in Gioco.inventario("D").get("tasche", []) and via.fatto(2), 5.0, "passo 2: il fermaporta in tasca")
	await h.metti("D", "pt", 8.35, 11.3, 9.35, 11.3)
	await a.premi("lascia")
	await a.aspetta(func() -> bool: return o.posto("piede_di_porco").get("a") == "terra", 5.0, "D posa la leva")
	await h.metti("D", "pt", 5.87, 9.75, 5.87, 11.0)
	await h.usa("carrello:biancheria_carrello_1", "Prendi")
	if not Gioco.interfaccia.contenuto()["scelta"].is_empty():
		await h.rispondi(0)
	await a.aspetta(func() -> bool: return Gioco.inventario("D").get("mano", "") == "lenzuola_sporche", 5.0, "D ha le lenzuola sporche")
	await h.metti("D", "pt", 8.35, 11.3, 9.35, 11.3)
	await h.usa("cont:scivolo_pt", "Butta")
	await a.aspetta(func() -> bool: return o.contenuto("scivolo_carrello_arrivo").size() >= 1, 5.0, "le lenzuola nel carrello di sotto")
	var leva := o.nodo("piede_di_porco") as Node3D
	if leva:
		await h.guarda("D", leva.global_position.x, leva.global_position.z)
	await h.usa("ogg:piede_di_porco", "Prendi")
	await h.guarda("D", 9.35, 11.3)
	await h.usa("cont:scivolo_pt", "Butta")
	await a.premi("oggetto_successivo")
	await a.pausa(0.4)
	await h.usa("cont:scivolo_pt", "Butta")
	await a.aspetta(func() -> bool: return via.fatto(3), 5.0, "passo 3: leva e fermaporta sul morbido")

	# --- 9–10: alle docce; l'infermeria; il lassativo -----------------------------------------------------------------
	await h.segnale("via_docce", 300.0)
	await h.metti("D", "pt", 4.4, 4.1, 3.0, 4.1)
	a.scrivi("D_docce", "")
	await a.aspetta(func() -> bool: return via.ferito() == "D" and via.steso("D"), 60.0, "C (Bruno) stende D")
	await a.aspetta(func() -> bool: return via.ferito_fase() == "portato", 300.0, "un agente porta D in braccio")
	a.controlla(String(mv.movimento("D").get("tipo", "")) == "aggancio", "qui D è agganciato all'agente che lo porta")
	await a.aspetta(func() -> bool: return via.ferito_fase() == "lettino" and via.steso("D"), 300.0, "D è sul lettino")
	a.controlla(String(Mondo.stanza("pt", Gioco.giocatore("D").pianta().x, Gioco.giocatore("D").pianta().y).get("id", "")) == "infermeria", "e qui D è in infermeria")
	await h.segnale("ghiaccio", 200.0)
	await h.usa("via1:se:D", "Alzati")
	await h.metti("D", "pt", 47.35, 21.08, 48.15, 21.08)
	await h.usa("cont:infermeria_carrello_farmaci", "Prendi")
	await a.aspetta(func() -> bool: return Gioco.inventario("D").get("mano", "") == "lassativo", 5.0, "D ha il lassativo")
	await h.metti("D", "pt", 45.35, 13.6, 44.55, 13.45)
	await h.usa("via1:lettino", "Stenditi")
	await a.aspetta(func() -> bool: return via.steso("D"), 5.0, "D è di nuovo sul lettino")
	await a.aspetta(func() -> bool: return via.ferito_fase() == "dimesso", 200.0, "il medico rimanda D in sezione")
	await a.pausa(1.0)
	a.controlla(String(Mondo.stanza("pt", Gioco.giocatore("D").pianta().x, Gioco.giocatore("D").pianta().y).get("id", "")) != "infermeria", "D è fuori dall'infermeria (%s)" % Gioco.giocatore("D").pianta())
	await a.premi("oggetto_successivo")

	# --- 11: il cartello e il portiere ----------------------------------------------------------------------------------
	await h.segnale("via_indizi", 300.0)
	await h.metti("D", "pt", 45.3, 35.2, 46.2, 35.7)
	await h.usa("via1:cartello_pausa", "Leggi")
	await a.aspetta(func() -> bool: return not Gioco.interfaccia.contenuto()["lettura"].is_empty(), 3.0, "il cartello si legge a schermo")
	await a.premi("interagisci")
	await h.guarda("D", 46.5, 35.2)
	if a.a_tiro() == "via1:portineria" or await a.aspetta(func() -> bool: return a.a_tiro() == "via1:portineria", 3.0, "il portiere è all'inferriata"):
		await h.usa("via1:portineria", "Parla")
	await a.aspetta(func() -> bool: return Gioco.taccuino.e_scoperto("portiere_vegano"), 5.0, "nel taccuino: il portiere è vegano")

	# --- 12: la dose nel tofu -------------------------------------------------------------------------------------------
	await h.segnale("via_dose", 400.0)
	await h.metti("D", "p1", 42.5, 25.95, 43.4, 25.95)
	await h.usa("porta:p1:72", "Apri")
	await h.metti("D", "p1", 53.1, 25.05, 53.1, 23.9)
	await h.usa("via1:frigo", "Apri")
	await h.usa("via1:frigo", "Metti la dose")
	await h.rispondi(o.nome("pranzo_tofu"))
	await a.aspetta(func() -> bool: return String(via.stato("dose", "")) == "pranzo_tofu" and via.fatto(12), 5.0, "passo 12: la dose nel tofu")
	await h.usa("via1:frigo", "Chiudi")
	await h.metti("D", "pt", 30.0, 6.0, 25.0, 6.0)

	# --- 14: lenzuola, scivolo, carrello --------------------------------------------------------------------------------
	await h.segnale("via_scivolo", 600.0)
	await h.segnale("C_giu", 120.0)
	await h.metti("D", "pt", 7.65, 9.75, 7.65, 10.8)
	await h.usa("carrello:biancheria_carrello_2", "Prendi")
	if not Gioco.interfaccia.contenuto()["scelta"].is_empty():
		await h.rispondi(0)
	await h.metti("D", "pt", 8.35, 11.3, 9.35, 11.3)
	await h.usa("cont:scivolo_pt", "Butta")
	await a.pausa(0.5)
	await h.usa("via1:scivolo", "Buttati")
	await a.aspetta(func() -> bool: return mv.nascosto("D"), 8.0, "D cade nel carrello sotto lo scivolo, nascosto")
	await h.segnale("C_nascosto", 120.0)
	await h.usa("carrello:scivolo_carrello_arrivo", "Esci")
	await h.metti("D", "s", 9.9, 21.75, 9.9, 22.75)
	var ar: Node3D = Gioco.arredi().trova("lavanderia_carrello_2")
	await h.guarda("D", ar.global_position.x, ar.global_position.z)
	await h.usa("carrello:lavanderia_carrello_2", "Nasconditi")
	await a.aspetta(func() -> bool: return mv.nascosto("D"), 5.0, "D è nascosto nel carrello")
	a.scrivi("D_nascosto", "")
	await h.segnale("spinti", 300.0)
	a.controlla(Gioco.giocatore("D").global_position.distance_to(ar.global_position) < 0.9 and Mondo.a_pianta(ar.global_position).y > 26.0,
		"il carrello di D è arrivato in fondo al corridoio, e D con lui (%s)" % Mondo.a_pianta(ar.global_position))
	await h.usa("carrello:lavanderia_carrello_2", "Esci")
	await h.metti("D", "s", 6.0, 38.6, 6.0, 37.0)
	a.scrivi("D_generatore", "")

	# --- 15–17: buio; il chiusino in due con Bruno; giù nel cunicolo ---------------------------------------------------
	await h.segnale("buio", 300.0)
	await a.aspetta(func() -> bool: return Stile.buio() and Gioco.edificio().buio, 5.0, "qui è buio")
	await h.segnale("via_solleva", 120.0)
	await h.metti("D", "s", 11.2, 34.35, 11.75, 35.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "via1:botola_forzata", 5.0, "il chiusino forzato è a tiro")
	a.scrivi("D_al_chiusino", "")
	await h.segnale("C_al_chiusino", 60.0)
	await a.premi("interagisci", 4.0)
	await a.aspetta(func() -> bool: return Gioco.porte.aperta("s:botola"), 5.0, "il chiusino si solleva (in due)")
	await h.segnale("C_cunicolo", 60.0)
	await h.metti("D", "s", 11.75, 34.05, 11.75, 35.0)
	await h.usa("scala:botola_cunicolo:alto", "Scendi")
	await h.pioli("D", false)
	await h.cammina("D", [[12.3, 35.0], [46.8, 35.0]])
	a.scrivi("D_cunicolo", "")

	# --- 17–18 ----------------------------------------------------------------------------------------------------------
	await h.segnale("botola_aperta", 900.0)
	await h.cammina("D", [[48.1, 35.0]])
	await h.guarda("D", 48.7, 35.0)
	await h.usa("scala:botola_portineria:basso", "Sali")
	await h.pioli("D", true)
	await h.cammina("D", [[48.6, 37.6]])
	await h.guarda("D", 48.65, 38.6)
	if not Gioco.porte.aperta("pt:95"):
		await h.usa("porta:pt:95", "Apri")
	await h.cammina("D", [[48.65, 39.4], [50.0, 43.0]])
	await h.guarda("D", 50.0, 44.0)
	if not Gioco.porte.aperta("pt:17"):
		await h.usa("porta:pt:17", "Apri")
	await h.cammina("D", [[50.0, 45.6]], func() -> bool: return Gioco.giornata.e_fuori("D"))
	await a.aspetta(func() -> bool: return Gioco.giornata.e_fuori("D"), 5.0, "D è sulla strada")
	a.scrivi("D_fuori", "")
	await a.aspetta(func() -> bool: return Gioco.giornata.fase() == Gioco.giornata.FASE_VITTORIA, 300.0, "VITTORIA (vista da Carla)")
	await a.barriera("fine", 3, 120.0)
