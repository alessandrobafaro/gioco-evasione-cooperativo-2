extends RefCounted
## Copione di Bruno nella prova di rete della via intera: client, personaggio C. Stacca il piede di porco e lo passa a
## D (Carla, un altro computer) fra le sbarre; stende D alle docce e lo dice a un agente; sente un agente lamentarsi
## del frigorifero; si butta nello scivolo, si nasconde in un carrello; con Carla solleva il chiusino (in due, ognuno
## sul suo computer); il cunicolo, la botola della portineria (la apre lui, da sotto), l'atrio, il portone.

const Aiuto := preload("res://test/collaudo/copioni/aiuto.gd")

var a: Object
var h: RefCounted


func esegui(attore: Object) -> void:
	a = attore
	h = Aiuto.new(a)
	var rete: Node = a.rete
	await h.segnale("aperto", 60.0)
	rete.entra(FileAccess.get_file_as_string(a.dir.path_join("aperto")), "Bruno")
	await a.aspetta(func() -> bool: return rete.in_sessione(), 20.0, "Bruno è entrato")
	rete.chiedi_personaggio("C")
	await a.aspetta(func() -> bool: return rete.mio_personaggio() == "C", 10.0, "Bruno ha C")
	await a.barriera("scelti", 3)
	await a.aspetta(func() -> bool: return a.in_partita(), 40.0, "la partita si carica anche qui")
	await a.barriera("in_partita", 3)
	var via: Node = Gioco.via1
	var mv: Node = Gioco.movimenti

	# --- 1: la leva dal pannello, fra le sbarre a D --------------------------------------------------------------------
	await h.segnale("via_leva")
	await h.metti("C", "pt", 24.95, 40.1, 24.95, 40.8)
	await h.usa("porta:pt:91", "Apri")
	await h.metti("C", "pt", 25.4, 42.95, 25.4, 44.0)
	await h.usa("cont:officina_pannello", "Prendi")
	await a.aspetta(func() -> bool: return Gioco.inventario("C").get("mano", "") == "piede_di_porco", 5.0, "C ha in mano il piede di porco")
	await h.metti("C", "pt", 14.6, 37.05, 14.6, 36.0)
	await h.segnale("D_alle_sbarre", 60.0)
	await h.usa("gioc:D", "Dai")
	await a.aspetta(func() -> bool: return Gioco.inventario("D").get("mano", "") == "piede_di_porco" and via.fatto(1), 5.0, "D (Carla) ha la leva: passo 1")
	a.scrivi("dato", "")

	# --- 9: il pugno, poi lo si dice a un agente ------------------------------------------------------------------------
	await h.segnale("via_docce", 300.0)
	await h.segnale("D_docce", 60.0)
	await h.metti("C", "pt", 3.3, 4.1, 4.4, 4.1)
	await h.usa("via1:pugno:D", "Stendi")
	await a.aspetta(func() -> bool: return via.ferito() == "D" and via.steso("D"), 5.0, "D è steso (anche qui)")
	await h.metti("C", "pt", 12.0, 6.0, 20.0, 6.0)
	var detto := false
	for tentativo in 4:
		if not await h.parla_con_agente("C", Rect2(10.6, 3.8, 32.0, 8.4)):
			break
		if await a.aspetta(func() -> bool: return not Gioco.interfaccia.contenuto()["scelta"].is_empty(), 3.0, "si apre la scelta con l'agente"):
			detto = await h.rispondi(1)
			break
	await a.aspetta(func() -> bool: return via.ferito_fase() in ["detto", "portato", "lettino"], 10.0, "C l'ha detto all'agente, che va a vedere")

	# --- 11: un agente si lamenta del frigorifero ------------------------------------------------------------------------
	await h.segnale("via_indizi", 400.0)
	await h.parla_con_agente("C", Rect2(10.6, 3.8, 32.0, 8.4))
	await a.aspetta(func() -> bool: return Gioco.taccuino.e_scoperto("frigo_ristoro"), 5.0, "nel taccuino (anche qui): il pranzo nel frigo della sala ristoro")

	# --- 14: lenzuola, scivolo, carrello --------------------------------------------------------------------------------
	await h.segnale("via_scivolo", 600.0)
	await _scivolo("C")
	a.scrivi("C_giu", "")
	await h.usa("carrello:scivolo_carrello_arrivo", "Esci")
	await h.metti("C", "s", 7.0, 21.75, 7.0, 22.75)
	var ar: Node3D = Gioco.arredi().trova("lavanderia_carrello_3")
	await h.guarda("C", ar.global_position.x, ar.global_position.z)
	await h.usa("carrello:lavanderia_carrello_3", "Nasconditi")
	await a.aspetta(func() -> bool: return mv.nascosto("C"), 5.0, "C è nascosto nel carrello")
	a.scrivi("C_nascosto", "")
	await h.segnale("spinti", 300.0)
	a.controlla(Gioco.giocatore("C").global_position.distance_to(ar.global_position) < 0.9 and Mondo.a_pianta(ar.global_position).y > 28.0,
		"il carrello di C è arrivato in fondo al corridoio, e C con lui (%s)" % Mondo.a_pianta(ar.global_position))
	await h.usa("carrello:lavanderia_carrello_3", "Esci")
	await h.metti("C", "s", 6.0, 39.5, 6.0, 38.0)
	a.scrivi("C_generatore", "")

	# --- 15–17: buio; il chiusino in due con Carla; giù nel cunicolo ---------------------------------------------------
	await h.segnale("buio", 300.0)
	await a.aspetta(func() -> bool: return Stile.buio() and Gioco.edificio().buio, 5.0, "qui è buio")
	await h.segnale("via_solleva", 120.0)
	await h.metti("C", "s", 11.75, 34.1, 11.75, 35.0)
	await a.aspetta(func() -> bool: return a.a_tiro() == "via1:botola_forzata", 5.0, "il chiusino forzato è a tiro")
	a.scrivi("C_al_chiusino", "")
	await h.segnale("D_al_chiusino", 60.0)
	await a.premi("interagisci", 4.0)
	await a.aspetta(func() -> bool: return Gioco.porte.aperta("s:botola"), 5.0, "il chiusino si solleva (in due: C qui, D da Carla)")
	await h.usa("scala:botola_cunicolo:alto", "Scendi")
	await h.pioli("C", false)
	a.controlla(Gioco.giocatore("C").global_position.y < -5.0, "C è nel cunicolo")
	await h.cammina("C", [[12.3, 35.0], [47.6, 35.0]])
	a.scrivi("C_cunicolo", "")

	# --- 17–18: su per la botola della portineria (la apre C da sotto), l'atrio, il portone --------------------------
	await h.segnale("via_su", 900.0)
	await h.cammina("C", [[48.1, 35.0]])
	await h.guarda("C", 48.7, 35.0)
	await h.usa("scala:botola_portineria:basso", "Sali")
	# fin dove le mani (Giocatore.MANI: dipende dalla statura delle persone) arrivano alla botola chiusa
	await h.pioli("C", true, 25.0, func() -> bool: return Gioco.giocatore("C").global_position.y + Giocatore.MANI > -1.2)
	await h.usa("porta:pt:botola", "Apri")
	await a.aspetta(func() -> bool: return via.fatto(17) and Gioco.giornata.in_corso(), 5.0, "passo 17: la botola della portineria aperta da sotto, nessun allarme")
	a.scrivi("botola_aperta", "")
	await h.pioli("C", true)
	await h.cammina("C", [[48.6, 37.6]])
	await h.guarda("C", 48.65, 38.6)
	await h.usa("porta:pt:95", "Apri")
	await h.cammina("C", [[48.65, 39.4], [50.0, 43.0]])
	await h.guarda("C", 50.0, 44.0)
	await h.usa("porta:pt:17", "Apri")
	await h.cammina("C", [[50.0, 45.6]], func() -> bool: return Gioco.giornata.e_fuori("C"))
	await a.aspetta(func() -> bool: return Gioco.giornata.e_fuori("C"), 5.0, "C è sulla strada")
	a.scrivi("C_fuori", "")
	await a.aspetta(func() -> bool: return Gioco.giornata.fase() == Gioco.giornata.FASE_VITTORIA, 300.0, "VITTORIA (vista da Bruno)")
	a.controlla(Gioco.taccuino.e_scoperto("portiere_vegano") and Gioco.taccuino.e_scoperto("lassativo_infermeria"), "il taccuino di Bruno ha gli indizi trovati da Carla")
	await a.barriera("fine", 3, 120.0)


func _scivolo(p: String) -> void:
	await h.metti(p, "pt", 7.65, 9.75, 7.65, 10.8)
	await h.usa("carrello:biancheria_carrello_2", "Prendi")
	if not Gioco.interfaccia.contenuto()["scelta"].is_empty():
		await h.rispondi(0)
	await h.metti(p, "pt", 8.35, 11.3, 9.35, 11.3)
	await h.usa("cont:scivolo_pt", "Butta")
	await a.pausa(0.5)
	await h.usa("via1:scivolo", "Buttati")
	await a.aspetta(func() -> bool: return Gioco.movimenti.nascosto(p), 8.0, "%s cade nel carrello sotto lo scivolo, nascosto" % p)
