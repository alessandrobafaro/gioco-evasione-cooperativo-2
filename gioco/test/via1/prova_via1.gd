extends Node
## La via 1 «Il cunicolo» giocata dall'inizio alla fine, in un processo solo (server locale), con i quattro personaggi
## A–D comandati uno alla volta (Tab: Rete.chiedi_personaggio), le richieste vere (tasti E/F/G/Q/W/A/S/D simulati,
## risposte alle scelte come il HUD), gli oggetti, le porte e le persone della simulazione vere. Per non camminare
## ovunque i personaggi si mettono vicino al punto dell'azione (teletrasporto); i tratti critici si fanno camminando con
## i tasti: dallo scivolo ai carrelli, i carrelli spinti lungo il corridoio fino alla botola, il cunicolo, la scaletta,
## la portineria, l'atrio e il portone. Il tempo si accelera mentre si aspetta (vedi attrezzi.gd).
## Uso:  strumenti/prova.sh res://test/via1/prova_via1.tscn            (senza schermo, esce con 0 se va bene)
##       strumenti/foto.sh  res://test/via1/prova_via1.tscn            (in più salva le fotografie in foto/via1_*.png)
## Per mettere a punto un pezzo: -- --da <fase> (prepara lo stato senza giocare le fasi prima) --fino <fase>.
## Fasi: leva, tecnico, infermeria, indizi, dose, botola, fuga.

const Attrezzi := preload("res://test/via1/attrezzi.gd")
const FASI := ["leva", "tecnico", "infermeria", "indizi", "dose", "botola", "fuga"]

var att: Node
var via: Node


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	add_child(att)
	await att.apri()
	via = Gioco.via1
	att.ok(via != null, "il sistema Gioco.via1 c'è")
	var args := OS.get_cmdline_user_args()
	var da := 0
	var fino := FASI.size() - 1
	if "--da" in args:
		da = FASI.find(args[args.find("--da") + 1])
	if "--fino" in args:
		fino = FASI.find(args[args.find("--fino") + 1])
	if da > 0:
		await _prepara(FASI[da])
	for i in range(da, fino + 1):
		if not Gioco.giornata.in_corso():
			att.ok(false, "la giornata è finita prima della fase «%s»: %s" % [FASI[i], Gioco.giornata.esito()])
			break
		print("\n========== fase «%s» (%s) ==========" % [FASI[i], Sim.ora()])
		await call("_fase_" + FASI[i])
	print("\npassi riusciti: ", via.passi())
	get_tree().quit(att.chiudi())


# =====================================================================================================================
# Preparazione per cominciare da una fase (solo per mettere a punto: la prova vera parte dall'inizio)
# =====================================================================================================================

func _prepara(fase: String) -> void:
	var o: Node = Gioco.oggetti
	var i := FASI.find(fase)
	print("preparo lo stato per cominciare da «%s»" % fase)
	if i > FASI.find("leva"):
		o.sposta("piede_di_porco", {"a": "dentro", "in": "lavanderia_essiccatoio_3"})
		o.sposta("fermaporta", {"a": "tasca", "chi": "B"})
	if i > FASI.find("tecnico"):
		o.sposta("fermaporta", {"a": "porta", "porta": "s:7"})
	if i > FASI.find("infermeria"):
		o.sposta("lassativo", {"a": "tasca", "chi": "D"})
	if i > FASI.find("dose"):
		o.sposta("lassativo", {"a": "nessuno"})
		Rete.imposta_stato("via1/dose", "pranzo_tofu")
	if i > FASI.find("botola"):
		Rete.imposta_stato("via1/botola", "forzata")
		Gioco.porte.sblocca("s:botola")
		o.sposta("piede_di_porco", {"a": "terra", "pos": Mondo.a_mondo("s", 7.3, 34.6, 0.0), "rot": 0.0})
	# L'ora a cui la prova intera arriva a quella fase (alle 06:50 gli agenti sono in giro per la conta e non se ne
	# trova uno fermo con cui parlare).
	var ora := "12:55" if i > FASI.find("botola") else ("07:35" if i >= FASI.find("infermeria") else "")
	if ora != "":
		Sim.avvia(Rete.seme if Rete.seme != 0 else 1, {"ora": ora})
		Sim.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
		via.call("_sposta_pattuglia_sotterraneo")
	await att.reale(1.0)


# =====================================================================================================================
# Passi 1–4: la leva, il fermaporta, lo scivolo, l'essiccatoio
# =====================================================================================================================

func _fase_leva() -> void:
	var o: Node = Gioco.oggetti
	att.ok(o.posto("piede_di_porco").get("in", "") == "officina_pannello", "la mattina il piede di porco è sul pannello")
	await att.foto_da("pannello", "pt", 24.6, 41.2, 1.75, 25.4, 44.0, 1.3)
	# 1 · C stacca il piede di porco e lo passa a D fra le sbarre
	await att.controlla("C")
	await att.metti("C", "pt", 25.4, 42.95, 90.0)
	await att.finche(func() -> bool: return att.nessuno_vede("C"), 60.0)
	att.ok(await att.usa("cont:officina_pannello", "Prendi"), "C: E «Prendi il piede di porco» dal pannello")
	att.ok(att.inv("C")["mano"] == "piede_di_porco", "C ha in mano il piede di porco")
	await att.foto("pannello_vuoto")
	await att.aspetta(2.5)          # chi stacca la leva resta «segnato» per due secondi, lì al pannello
	await att.metti("D", "pt", 14.6, 35.75, 90.0)
	await att.metti("C", "pt", 14.6, 37.05, 270.0)
	# (oggetti fuori posto: da qui la leva è fuori dall'officina, e in mano, vista da un agente, è un rimprovero che la
	# rimanda sul pannello. Questa prova la sposta a salti; come la si porta a piedi senza farsi vedere, aspettando che
	# la strada sia libera: test/collaudo/prova_a_piedi.gd)
	att.ok(await att.usa("gioc:D", "Dai"), "C: E «Dai il piede di porco a D» fra le sbarre")
	att.ok(att.inv("D")["mano"] == "piede_di_porco", "D ha il piede di porco")
	att.ok(await att.finche(func() -> bool: return via.fatto(1), 3.0), "passo 1")
	# 2 · D prende il fermaporta della porta del cortile
	await att.controlla("D")
	await att.metti("D", "pt", 12.25, 14.2, 0.0)
	att.ok(Gioco.porte.aperta("pt:33") and o.su_porta("pt:33") == "fermaporta", "la porta del cortile è tenuta aperta dal fermaporta")
	att.ok(await att.usa("porta:pt:33", "Prendi il fermaporta"), "D: F «Prendi il fermaporta»")
	att.ok("fermaporta" in att.inv("D")["tasche"], "il fermaporta è in tasca a D (in mano ha la leva)")
	att.ok(await att.finche(func() -> bool: return not Gioco.porte.aperta("pt:33"), 4.0), "la porta del cortile si richiude")
	att.ok(via.fatto(2), "passo 2")
	att.ok(Gioco.taccuino.e_scoperto("fermaporta_cortile") and Gioco.taccuino.e_scoperto("fermaporta"), "nel taccuino: il fermaporta e la sua descrizione")
	# A e B aspettano sotto lo scivolo
	await att.metti("A", "s", 8.85, 9.55, 90.0)
	await att.metti("B", "s", 7.5, 10.6, 0.0)
	# 3 · nello scivolo: prima le lenzuola, poi leva e fermaporta
	await att.metti("D", "pt", 8.35, 11.3, 0.0)
	await att.premi("lascia")
	att.ok(o.posto("piede_di_porco").get("a") == "terra", "G: D posa la leva vicino allo scivolo")
	await att.metti("D", "pt", 5.87, 9.75, 90.0)
	att.ok(await att.usa("carrello:biancheria_carrello_1", "Prendi"), "D: E sul carrello della biancheria sporca")
	if not Gioco.interfaccia.contenuto()["scelta"].is_empty():
		await att.rispondi(0)
	att.ok(att.inv("D")["mano"] == "lenzuola_sporche", "D ha in mano le lenzuola sporche")
	await att.metti("D", "pt", 8.35, 11.3, 0.0)
	await att.foto("scivolo")
	att.ok(await att.usa("cont:scivolo_pt", "Butta"), "D: E «Butta le lenzuola sporche nello scivolo»")
	att.ok(await att.finche(func() -> bool: return o.contenuto("scivolo_carrello_arrivo").size() >= 1, 3.0), "le lenzuola arrivano nel carrello di sotto")
	await att.guarda("D", 8.75, 11.3)
	att.ok(await att.usa("ogg:piede_di_porco", "Prendi"), "D riprende la leva")
	await att.metti("D", "pt", 8.35, 11.3, 0.0)
	att.ok(await att.usa("cont:scivolo_pt", "Butta"), "D: E «Butta il piede di porco nello scivolo»")
	await att.premi("oggetto_successivo")
	att.ok(att.inv("D")["mano"] == "fermaporta", "Q: il fermaporta dalla tasca alla mano")
	att.ok(await att.usa("cont:scivolo_pt", "Butta"), "D: E «Butta il fermaporta nello scivolo»")
	att.ok(await att.finche(func() -> bool: return o.contenuto("scivolo_carrello_arrivo").size() >= 3, 3.0), "leva e fermaporta arrivano nel carrello")
	att.ok(via.fatto(3), "passo 3: sul morbido, senza rumore")
	att.ok(not via.call("_in_ordine", Sim.persona_da_codice("A5"), via.ET_ISOLAMENTO), "l'agente dell'isolamento non si è mosso")
	await att.foto_da("carrello", "s", 7.4, 9.0, 1.9, 8.85, 11.15, 0.6)
	# 4 · A prende la leva e la nasconde nell'essiccatoio; B tiene il fermaporta
	await att.controlla("A")
	att.ok(await att.usa("carrello:scivolo_carrello_arrivo", "Prendi"), "A: E sul carrello sotto lo scivolo")
	await att.rispondi(_indice_opzione("Piede di porco"))
	att.ok(att.inv("A")["mano"] == "piede_di_porco", "A ha la leva")
	await att.controlla("B")
	await att.metti("B", "s", 8.85, 9.55, 90.0)
	att.ok(await att.usa("carrello:scivolo_carrello_arrivo", "Prendi"), "B: E sul carrello sotto lo scivolo")
	if not Gioco.interfaccia.contenuto()["scelta"].is_empty():
		await att.rispondi(_indice_opzione("Fermaporta"))
	att.ok(att.inv("B")["mano"] == "fermaporta", "B ha il fermaporta")
	await att.premi("oggetto_successivo")
	await att.controlla("A")
	await att.metti("A", "s", 6.0, 21.85, 90.0)
	att.ok(await att.usa("cont:lavanderia_essiccatoio_3", "Apri"), "A apre l'essiccatoio")
	att.ok(await att.usa("cont:lavanderia_essiccatoio_3", "Nascondi"), "A: E «Nascondi il piede di porco nell'essiccatoio»")
	att.ok(await att.usa("cont:lavanderia_essiccatoio_3", "Chiudi"), "e lo richiude")
	att.ok(via.fatto(4), "passo 4")
	await att.metti("A", "s", 9.5, 15.0, 90.0)


func _indice_opzione(nome: String) -> int:
	var opzioni: Array = Gioco.interfaccia.contenuto()["scelta"].get("opzioni", [])
	return maxi(opzioni.find(nome), 0)


# =====================================================================================================================
# Passi 5–8: l'acqua, il tecnico, le chiavi, la porta del generatore
# =====================================================================================================================

func _tecnico_in(stanza: String) -> bool:
	var pe: Dictionary = att.persona("T1")
	return pe.get("visibile", false) and pe.get("piano") == "s" and String(Mondo.stanza("s", float(pe["x"]), float(pe["y"])).get("id", "")) == stanza


func _fase_tecnico() -> void:
	var o: Node = Gioco.oggetti
	# 5 · A chiude la saracinesca
	await att.controlla("A")
	await att.metti("A", "s", 11.8, 1.35, 270.0)
	await att.foto_da("saracinesca", "s", 12.6, 3.2, 1.7, 11.8, 0.3, 1.0)
	att.ok(await att.usa("via1:saracinesca", "Chiudi"), "A: E (tenuto) «Chiudi la saracinesca»")
	att.ok(via.acqua_chiusa(), "l'acqua è chiusa")
	await att.metti("A", "s", 11.8, 9.0, 90.0)
	await att.metti("B", "s", 7.6, 6.9, 0.0)
	att.ok(await att.fino_alle("10:00", 6.0, func() -> bool: return via.fatto(5)), "le caldaie vanno in blocco")
	att.ok(via.fatto(5), "passo 5: le caldaie in blocco, chiamano il tecnico")
	# il tecnico parte dal piano terra (dall'officina; prima delle 06:55, dall'ingresso), mai dal sotterraneo
	var t0: Dictionary = att.persona("T1")
	att.ok(t0.get("piano") == "pt", "il tecnico parte dal piano terra, non compare nel sotterraneo (%s %.1f,%.1f)" % [t0.get("piano"), float(t0.get("x", 0)), float(t0.get("y", 0))])
	# 6 · il tecnico posa la borsa e va ai contatori: B prende le chiavi
	await att.fino_alle("10:30", 6.0, func() -> bool: return String(via.stato("tecnico", "")) == "contatori" and _tecnico_in("contatori"))
	att.ok(_tecnico_in("contatori"), "il tecnico è ai contatori (%s)" % via.stato("tecnico", ""))
	att.ok(Gioco.porte.aperta("s:0"), "la centrale termica è aperta (la tiene il tecnico)")
	att.ok(o.posto("borsa_tecnico").get("a") == "terra", "la borsa è posata in centrale")
	await att.foto_da("borsa", "s", 7.6, 4.6, 1.8, 9.3, 2.05, 0.2)
	await att.controlla("B")
	await att.metti("B", "s", 9.3, 3.0, 270.0)
	att.ok(await att.usa("cont:borsa_tecnico", "Prendi"), "B: E «Prendi le chiavi del tecnico» dalla borsa")
	att.ok(att.inv("B")["mano"] == "chiavi_tecnico", "B ha le chiavi")
	att.ok(via.fatto(6), "passo 6")
	# le chiavi del tecnico in mano, viste da un agente, sono un rimprovero (tornano nella borsa): in tasca (Q)
	await att.premi("oggetto_successivo")
	att.ok("chiavi_tecnico" in att.inv("B")["tasche"] and att.inv("B")["mano"] == "", "Q: le chiavi in tasca")
	await att.metti("B", "s", 11.6, 8.0, 90.0)
	# 7 · la porta del generatore, con il fermaporta
	await att.metti("B", "s", 9.45, 35.2, 180.0)
	att.ok(await att.usa("porta:s:7", "Apri"), "B: E apre la porta del gruppo elettrogeno con le chiavi")
	att.ok(await att.usa("porta:s:7", "Blocca"), "B: F «Blocca con il fermaporta»")
	att.ok(Gioco.porte.fermaporta("s:7") == "fermaporta", "il fermaporta tiene aperta la porta")
	att.ok(via.fatto(7), "passo 7")
	await att.foto_da("porta_generatore", "s", 11.6, 34.3, 1.6, 8.4, 35.3, 0.4)
	await att.metti("B", "s", 7.6, 6.9, 0.0)
	# 8 · A richiude l'acqua mentre il tecnico è alle caldaie: lui torna ai contatori e B rimette le chiavi
	await att.fino_alle("11:00", 6.0, func() -> bool: return String(via.stato("tecnico", "")) == "caldaie" and _tecnico_in("centrale"))
	att.ok(String(via.stato("tecnico", "")) == "caldaie", "il tecnico ha riaperto l'acqua ed è tornato alle caldaie")
	await att.controlla("A")
	await att.metti("A", "s", 11.8, 1.35, 270.0)
	att.ok(await att.usa("via1:saracinesca", "Chiudi"), "A richiude la saracinesca")
	await att.metti("A", "s", 11.8, 9.0, 90.0)
	await att.fino_alle("11:30", 6.0, func() -> bool: return String(via.stato("tecnico", "")) == "contatori" and _tecnico_in("contatori"))
	att.ok(_tecnico_in("contatori"), "il tecnico torna ai contatori una seconda volta")
	await att.controlla("B")
	await att.metti("B", "s", 9.3, 3.0, 270.0)
	await att.premi("oggetto_successivo")          # le chiavi dalla tasca alla mano, davanti alla borsa
	att.ok(att.inv("B")["mano"] == "chiavi_tecnico", "Q: le chiavi in mano")
	att.ok(await att.usa("cont:borsa_tecnico", "Rimetti"), "B: E «Rimetti le chiavi del tecnico nella borsa»")
	await att.metti("B", "s", 11.6, 9.0, 90.0)
	await att.fino_alle("12:00", 6.0, func() -> bool: return via.fatto(8))
	att.ok(via.fatto(8), "passo 8: il tecnico riprende la borsa e torna in officina")
	att.ok(Gioco.giornata.in_corso(), "nessun allarme")
	await att.fino_alle("12:00", 6.0, func() -> bool: return not Gioco.porte.aperta("s:0"))
	att.ok(not Gioco.porte.aperta("s:0"), "la centrale termica è di nuovo chiusa")
	var in_officina := func() -> bool:
		var pe: Dictionary = att.persona("T1")
		return pe.get("visibile", false) and pe.get("piano") == "pt" and att.dove("T1").distance_to(Vector2(13.875, 42.875)) < 0.4
	att.ok(await att.fino_alle("12:00", 6.0, in_officina), "il tecnico è tornato al suo posto in officina (alle %s)" % Sim.ora())
	# a 0,4 m dal posto sta ancora facendo gli ultimi passi: il segnale «in_officina» arriva quando ci è sopra
	att.ok(await att.finche(func() -> bool: return String(via.stato("tecnico", "")) == "", 10.0),
		"e, arrivato, la via lo considera di nuovo disponibile (%s)" % via.stato("tecnico", ""))


# =====================================================================================================================
# Passi 9–10: il pugno, l'infermeria, il lassativo
# =====================================================================================================================

func _fase_infermeria() -> void:
	await att.controlla("C")
	await att.metti("D", "pt", 4.4, 4.1, 180.0)
	await att.metti("C", "pt", 3.3, 4.1, 0.0)
	await att.finche(func() -> bool: return att.nessuno_vede("C"), 60.0)
	att.ok(await att.usa("via1:pugno:D", "Stendi"), "C: F «Stendi D con un pugno», alle docce")
	att.ok(via.ferito() == "D" and via.steso("D"), "D è steso a terra")
	await att.foto_da("d_steso", "pt", 6.2, 2.0, 2.0, 4.4, 4.1, 0.2)
	# C se ne va subito (chi è visto accanto al ferito fa scattare l'allarme) e lo dice al primo agente a piedi
	await att.metti("C", "pt", 9.5, 7.0, 0.0)
	await att.reale(2.0)
	att.ok(await att.parla_finche_scelta("C", Rect2(10.6, 3.8, 32.0, 8.4)), "C: E «Parla» con un agente della sezione")
	att.ok(await att.rispondi(1), "C sceglie «Un detenuto è scivolato in doccia…»")
	att.ok(via.ferito_fase() == "detto", "l'agente va a vedere (%s)" % via.ferito_fase())
	att.ok(Gioco.taccuino.e_scoperto("agente_doccia"), "la frase nuova è nel taccuino")
	await att.metti("C", "pt", 20.0, 6.0, 0.0)
	await att.controlla("D")
	att.ok(await att.fino_alle("13:00", 4.0, func() -> bool: return via.ferito_fase() == "portato"), "l'agente arriva e solleva D")
	await att.reale(0.8)
	var qd: Vector2 = att.g("D").pianta()
	await att.foto_da("d_portato", "pt", qd.x + 1.8, qd.y - 2.1, 2.0, qd.x, qd.y, 0.9)
	att.ok(await att.fino_alle("13:00", 4.0, func() -> bool: return via.ferito_fase() == "lettino"), "D è portato in infermeria")
	att.ok(via.fatto(9) and att.stanza("D") == "infermeria", "passo 9: D è in infermeria, sul lettino")
	await att.foto("infermeria")
	await att.foto_da("infermeria_lettino", "pt", 46.6, 15.8, 1.9, 44.6, 13.4, 0.6)
	# 10 · il medico va a prendere il ghiaccio: D si alza, prende il lassativo, torna sul lettino
	# il medico in degenza, e (dalle inferriate dell'infermeria si vede il corridoio dell'Ala C, e dal corridoio si vede
	# dentro) nessuno che possa vedere D in piedi: chi gioca guarda fra le sbarre prima di alzarsi
	att.ok(await att.fino_alle("13:00", 3.0, func() -> bool: return att.dove("M1").x > 50.2 and Attrezzi.infermeria_al_sicuro()),
		"il medico va in degenza, e dal corridoio dell'Ala C non guarda nessuno")
	att.ok(await att.usa("via1:se:D", "Alzati"), "D: E «Alzati»")
	att.ok(await att.cammina("D", [[46.0, 17.5], [47.35, 21.08]], true), "D corre al carrello dei farmaci")
	await att.guarda("D", 48.15, 21.08)
	att.ok(await att.usa("cont:infermeria_carrello_farmaci", "Prendi"), "D: E «Prendi il lassativo»")
	att.ok(att.inv("D")["mano"] == "lassativo", "D ha il lassativo")
	att.ok(await att.cammina("D", [[46.0, 17.5], [45.35, 13.6]], true), "D torna al lettino")
	await att.guarda("D", 44.55, 13.45)
	att.ok(await att.usa("via1:lettino", "Stenditi"), "D: E «Stenditi sul lettino»")
	att.ok(via.steso("D"), "D è di nuovo steso")
	att.ok(await att.fino_alle("13:00", 3.0, func() -> bool: return via.ferito_fase() != "lettino"), "il medico torna e lo rimanda in sezione")
	att.ok(via.ferito_fase() == "dimesso", "D è dimesso (%s), non richiamato" % via.ferito_fase())
	att.ok(Gioco.oggetti.ha("D", "lassativo") != "", "D ha ancora il lassativo")
	att.ok(via.fatto(10), "passo 10")
	await att.premi("oggetto_successivo")


func _agente_vicino(piano: String, q: Vector2) -> int:
	var migliore := -1
	var d_min := INF
	for pe in Sim.persone:
		if pe.get("tipo") != "agente" or not pe.get("visibile", false) or pe.get("piano") != piano or pe.get("codice") in ["A4", "A2", "A3"]:
			continue
		if pe.get("collegamento", "") != "":
			continue
		var d := q.distance_to(Vector2(float(pe["x"]), float(pe["y"])))
		if d < d_min:
			d_min = d
			migliore = int(pe["id"])
	return migliore


# =====================================================================================================================
# Passo 11: gli indizi
# =====================================================================================================================

func _leggi(p: String, id: String, piano: String, x: float, y: float, dir: float) -> void:
	await att.controlla(p)
	await att.metti(p, piano, x, y, dir)
	att.ok(await att.usa(id, "Leggi"), "%s legge «%s»" % [p, id])
	att.ok(not Gioco.interfaccia.contenuto()["lettura"].is_empty(), "il testo si legge a schermo")
	await att.chiudi_lettura()


func _fase_indizi() -> void:
	var t: Node = Gioco.taccuino
	await _leggi("A", "via1:regolamento", "pt", 29.4, 4.9, 270.0)
	att.ok(t.e_scoperto("lassativo_infermeria"), "taccuino: chi si fa male va in infermeria")
	await _leggi("A", "via1:foglio_guasti", "s", 9.6, 16.0, 0.0)
	att.ok(t.e_scoperto("foglio_guasti"), "taccuino: il foglio dei guasti")
	await _leggi("B", "via1:targa_generatore", "s", 9.5, 36.0, 180.0)
	att.ok(t.e_scoperto("targa_generatore"), "taccuino: la targa del generatore")
	await _leggi("B", "via1:cartello_lavoranti", "s", 11.8, 30.4, 90.0)
	att.ok(t.e_scoperto("cartello_lavoranti"), "taccuino: il cartello dei lavoranti")
	await att.controlla("B")
	await att.metti("B", "s", 11.75, 34.0, 90.0)
	att.ok(await att.usa("via1:botola", "Leggi la scritta"), "B legge la scritta sul chiusino")
	await att.chiudi_lettura()
	att.ok(t.e_scoperto("botola_cunicolo"), "taccuino: dove porta la botola")
	await att.metti("B", "s", 9.0, 15.0, 90.0)
	# il portiere all'inferriata (una frase per volta) e il cartello sul vetro
	await _leggi("D", "via1:cartello_pausa", "pt", 45.3, 35.7, 0.0)
	att.ok(t.e_scoperto("portiere_vegano"), "taccuino: la pausa del portiere")
	await att.metti("D", "pt", 45.2, 35.2, 0.0)
	for k in 5:
		att.ok(await att.usa("via1:portineria", "Parla"), "D parla con il portiere (%d)" % (k + 1))
		await att.reale(0.3)
	att.ok(t.e_scoperto("portiere_1") and t.e_scoperto("portiere_5"), "taccuino: le frasi del portiere")
	# un agente si lamenta del frigorifero
	await att.controlla("A")
	att.ok(await att.parla_con_un_agente("A", Rect2(10.6, 3.8, 32.0, 8.4)), "A: E «Parla» con un agente")
	att.ok(t.e_scoperto("frigo_ristoro"), "taccuino: il frigorifero della sala ristoro")
	# il detenuto anziano in sala comune
	var vecchio := _detenuto_in_sala()
	if vecchio.is_empty():
		att.nota("nessun detenuto in sala comune adesso: salto il detenuto anziano")
	else:
		var d2 := deg_to_rad(float(vecchio["dir"]))
		var dv := Vector2(float(vecchio["x"]), float(vecchio["y"])) + Vector2(cos(d2), sin(d2)) * 1.1
		await att.metti("A", "pt", dv.x, dv.y, rad_to_deg(d2) + 180.0)
		att.ok(await att.usa("via1:anziano@", "Parla", 4.0), "A parla con un detenuto in sala comune")
		att.ok(t.e_scoperto("anziano_buio"), "taccuino: il buio apre le porte elettriche")
	# il cuoco (uno dei due detenuti cuochi), quando è fermo da qualche parte
	var cuoco := {}
	att.veloce(3.0)
	await att.finche(func() -> bool:
		for pe in Sim.persone:
			if String(pe.get("codice", "")) in via.cuochi() and pe.get("visibile", false) and pe.get("piano") == "pt" and int(pe.get("andatura", 1)) == 0:
				cuoco.merge(pe)
				return true
		return false, 240.0)
	att.veloce(1.0)
	if cuoco.is_empty():
		att.nota("nessun cuoco fermo da trovare adesso: salto il cuoco")
	else:
		# davanti a lui, o di lato se davanti c'è uno scaffale (in dispensa spesso è girato verso i ripiani): solo dove si
		# può stare e senza niente in mezzo, finché il cuoco è a tiro
		var cc := Vector2(float(cuoco["x"]), float(cuoco["y"]))
		var qc := cc
		for giro in [0.0, 90.0, -90.0, 180.0, 45.0, -45.0, 135.0, -135.0]:
			var dc := deg_to_rad(float(cuoco["dir"]) + giro)
			var q := cc + Vector2(cos(dc), sin(dc)) * 1.1
			var strada: Array = Sim.percorso("pt", cc.x, cc.y, "pt", q.x, q.y, "detenuto")
			if not Sim.linea_libera("pt", cc.x, cc.y, q.x, q.y) or strada.is_empty() or strada.size() > 4:
				continue
			qc = q
			await att.metti("A", "pt", q.x, q.y, rad_to_deg(dc) + 180.0)
			await att.guarda("A", cc.x, cc.y)
			if att.a_tiro().begins_with("via1:cuoco@"):
				break
		att.ok(await att.usa("via1:cuoco@", "Parla", 3.0), "A parla con il cuoco (%s, %s)" % [cuoco.get("nome", ""), Mondo.stanza("pt", qc.x, qc.y).get("id", "")])
		att.ok(t.e_scoperto("cuoco"), "taccuino: la frase del cuoco")
	att.ok(via.fatto(11), "passo 11: il portiere è vegano, il pranzo è nel frigo")
	await att.metti("A", "s", 9.0, 15.5, 90.0)
	await att.metti("D", "pt", 30.0, 6.0, 0.0)


func _detenuto_in_sala() -> Dictionary:
	for pe in Sim.persone:
		if pe.get("tipo") == "detenuto" and pe.get("visibile", false) and pe.get("piano") == "pt" and int(pe.get("andatura", 0)) == 0:
			var x := float(pe["x"])
			var y := float(pe["y"])
			# A va messo 1,1 m davanti a lui: non chi guarda un muro (la bacheca, i distributori), dove A finirebbe
			# contro la bacheca e avrebbe a tiro quella
			var d := deg_to_rad(float(pe.get("dir", 0.0)))
			var dx := x + cos(d) * 1.1
			var dy := y + sin(d) * 1.1
			var davanti := dx > 14.0 and dx < 40.0 and dy > 4.9 and dy < 7.1 and Sim.linea_libera("pt", x, y, dx, dy)
			if x > 14.0 and x < 40.0 and y > 4.6 and y < 7.4 and davanti and not String(pe.get("codice", "")) in via.cuochi():
				return pe
	return {}


# =====================================================================================================================
# Passo 12: la dose nel tofu
# =====================================================================================================================

func _fase_dose() -> void:
	var o: Node = Gioco.oggetti
	await att.controlla("D")
	att.ok(o.ha("D", "lassativo") != "", "D ha il lassativo")
	await att.metti("D", "p1", 42.5, 25.95, 0.0)
	await att.finche(func() -> bool: return att.nessuno_vede("D") and _ronda_lontana(), 240.0)
	att.ok(await att.usa("porta:p1:72", "Apri"), "D apre la porta della sala ristoro")
	att.ok(await att.cammina("D", [[44.3, 25.95], [45.8, 24.9], [52.4, 24.9], [53.1, 25.05]]), "D entra e va al frigorifero")
	await att.guarda("D", 53.1, 23.9)
	att.ok(await att.usa("via1:frigo", "Apri"), "D apre il frigorifero")
	await att.foto("frigo")
	att.ok(await att.usa("via1:frigo", "Metti la dose"), "D: E «Metti la dose in un pranzo»")
	var opzioni: Array = Gioco.interfaccia.contenuto()["scelta"].get("opzioni", [])
	att.ok(opzioni.size() == 4, "si sceglie fra quattro pranzi: %s" % [opzioni])
	await att.rispondi(maxi(opzioni.find(o.nome("pranzo_tofu")), 0))
	att.ok(String(via.stato("dose", "")) == "pranzo_tofu", "la dose è nel tofu")
	att.ok(via.fatto(12), "passo 12")
	att.ok(await att.usa("via1:frigo", "Chiudi"), "D richiude il frigorifero")
	att.ok(await att.cammina("D", [[52.4, 24.9], [45.8, 24.9], [44.2, 25.95]]), "D torna alla porta")
	await att.guarda("D", 42.0, 25.95)
	if not Gioco.porte.aperta("p1:72"):
		await att.usa("porta:p1:72", "Apri")
	att.ok(await att.cammina("D", [[42.4, 25.95]]), "ed esce")
	att.ok(Gioco.giornata.in_corso(), "nessuno l'ha visto")
	await att.metti("D", "pt", 30.0, 6.0, 0.0)


## Il personaggio scende dalla botola del cunicolo (dove sta già, o accanto) e cammina (corre) fino in fondo, sotto
## la portineria.
func _giu_nel_cunicolo(p: String, fino_in_fondo: bool = true) -> void:
	await att.controlla(p)
	if att.g(p).pianta().distance_to(Vector2(11.75, 34.05)) > 0.6:
		await att.metti(p, "s", 11.75, 34.05, 90.0)
	await att.guarda(p, 11.75, 35.0)
	att.ok(await att.usa("scala:botola_cunicolo:alto", "Scendi", 2.0), "%s: E «Scendi la scala a pioli»" % p)
	att.ok(await att.pioli(p, false, 15.0), "%s scende nel cunicolo" % p)
	att.ok(att.g(p).global_position.y < -5.0, "%s è nel cunicolo (quota %.2f)" % [p, att.g(p).global_position.y])
	var meta := 47.6 - ["C", "D", "B", "A"].find(p) * 0.8
	if not fino_in_fondo:
		att.ok(await att.cammina(p, [[12.3, 35.0], [13.6 + ["C", "D"].find(p) * 0.9, 35.0]]), "%s si sposta dal fondo del pozzo" % p)
		return
	att.ok(await att.cammina(p, [[12.3, 35.0], [meta, 35.0]], true), "%s percorre il cunicolo" % p)


## In portineria c'è qualcuno, e non è il portiere (A4).
func _sostituto_in_portineria() -> bool:
	var pe: Dictionary = via.in_portineria()
	return not pe.is_empty() and String(pe.get("codice", "")) != "A4"


## La ronda del primo piano (A11) non è nel corridoio dell'Ala C vicino alla sala ristoro.
func _ronda_lontana() -> bool:
	for c in ["A11", "A9"]:
		var pe: Dictionary = att.persona(c)
		if pe.get("piano") == "p1" and Vector2(float(pe["x"]), float(pe["y"])).distance_to(Vector2(42.2, 26.0)) < 16.0:
			return false
	return true


# =====================================================================================================================
# Passo 13: la botola
# =====================================================================================================================

func _fase_botola() -> void:
	await att.controlla("A")
	await att.metti("A", "s", 6.0, 21.85, 90.0)
	att.ok(await att.usa("cont:lavanderia_essiccatoio_3", "Apri"), "A riapre l'essiccatoio")
	att.ok(await att.usa("cont:lavanderia_essiccatoio_3", "Prendi"), "A riprende la leva")
	await att.usa("cont:lavanderia_essiccatoio_3", "Chiudi")
	await att.metti("A", "s", 11.75, 34.05, 90.0)
	att.ok(await att.usa("via1:botola", "Fai leva"), "A: E (tenuto) «Fai leva con il piede di porco»")
	att.ok(String(via.stato("botola", "")) == "smossa", "il chiusino stride")
	var a5 := Sim.persona_da_codice("A5")
	att.ok(await att.finche(func() -> bool: return via.call("_in_ordine", a5, via.ET_ISOLAMENTO), 3.0), "l'agente dell'isolamento esce a vedere")
	att.ok(await att.cammina("A", [[10.2, 34.7], [9.2, 34.8]]), "A si nasconde dietro l'angolo")
	att.ok(await att.finche(func() -> bool: return att.persona("A5").get("piano") == "s" and att.dove("A5").x < 13.0, 60.0), "l'agente è nel corridoio")
	if att.foto_attive:
		await att.finche(func() -> bool: return att.dove("A5").distance_to(Vector2(11.9, 19.4)) < 1.2, 30.0)
	await att.foto_da("agente_corridoio", "s", 12.2, 26.0, 1.8, 11.9, 19.4, 1.0)
	att.ok(await att.fino_alle("14:00", 4.0, func() -> bool: return not via.call("_in_ordine", a5, via.ET_ISOLAMENTO)), "e poi torna al suo posto")
	att.ok(Gioco.giornata.in_corso() and Gioco.oggetti.ha("A", "piede_di_porco") != "", "non ha visto A (che ha ancora la leva)")
	att.ok(await att.cammina("A", [[10.4, 34.4], [11.75, 34.05]]), "A torna al chiusino")
	await att.guarda("A", 11.75, 35.0)
	att.ok(await att.usa("via1:botola", "Fai leva"), "A fa leva di nuovo")
	att.ok(String(via.stato("botola", "")) == "forzata" and Gioco.porte.sbloccata("s:botola"), "il chiusino cede")
	att.ok(via.fatto(13), "passo 13")
	await att.foto_da("botola_forzata", "s", 12.3, 32.2, 1.9, 11.75, 35.0, 0.0)
	# la leva resta nel locale del generatore, per dopo
	att.ok(await att.cammina("A", [[10.3, 35.2], [7.4, 35.0]]), "A entra nel locale del generatore")
	await att.premi("lascia")
	att.ok(Gioco.oggetti.posto("piede_di_porco").get("a") == "terra", "e ci posa la leva")
	att.ok(await att.cammina("A", [[9.6, 35.2]]), "ed esce")
	await att.metti("A", "s", 9.0, 15.5, 90.0)


# =====================================================================================================================
# Passi 14–18: lo scivolo, i carrelli, il buio, il tecnico, il cunicolo, il portone
# =====================================================================================================================

func _fase_fuga() -> void:
	var o: Node = Gioco.oggetti
	var mv: Node = Gioco.movimenti
	# (da soli, con un personaggio alla volta, conviene cominciare presto: alle 14:30 tutti e quattro devono essere in fondo
	# al cunicolo, e il portiere torna alle 15:00)
	att.ok(await att.fino_alle("13:40", 10.0, func() -> bool: return String(via.stato("pranzo", "")) == "preso"), "verso le 13:10 il portiere prende il suo pranzo")
	att.ok(String(via.stato("effetto", "")) == "portiere", "è il tofu con la dose (%s)" % via.stato("effetto", ""))
	att.ok(await att.fino_alle("13:40", 4.0, _sostituto_in_portineria), "mentre il portiere pranza, in portineria c'è chi lo sostituisce (%s)" % via.in_portineria().get("nome", "nessuno"))
	# 14 · C e D nello scivolo: prima qualche lenzuolo, poi si buttano
	for p in ["C", "D"]:
		await att.controlla(p)
		await att.metti(p, "pt", 7.65, 9.75, 90.0)
		att.ok(await att.usa("carrello:biancheria_carrello_2", "Prendi"), "%s prende le lenzuola sporche dal carrello" % p)
		if not Gioco.interfaccia.contenuto()["scelta"].is_empty():
			await att.rispondi(0)
		await att.metti(p, "pt", 8.35, 11.3, 0.0)
		att.ok(await att.usa("cont:scivolo_pt", "Butta"), "%s le butta nello scivolo" % p)
		await att.metti(p, "pt", 6.4, 8.9 + (0.0 if p == "C" else 0.7), 90.0)
		await att.reale(1.0)
	for p in ["C", "D"]:
		await att.controlla(p)
		await att.metti(p, "pt", 8.35, 11.3, 0.0)
		att.ok(await att.usa("via1:scivolo", "Buttati"), "%s: E «Buttati nello scivolo»" % p)
		att.ok(await att.finche(func() -> bool: return mv.nascosto(p), 6.0), "%s cade nel carrello sotto lo scivolo, nascosto" % p)
	att.ok(not via.call("_in_ordine", Sim.persona_da_codice("A5"), via.ET_ISOLAMENTO), "sul morbido: nessun rumore")
	# dal carrello d'arrivo ai carrelli della lavanderia, a piedi
	var nascondigli := {"C": "lavanderia_carrello_3", "D": "lavanderia_carrello_2"}
	var accosti := {"C": [[7.95, 12.7], [7.0, 19.5], [7.0, 21.75]], "D": [[7.95, 12.7], [9.9, 19.0], [9.9, 21.75]]}
	for p in ["C", "D"]:
		await att.controlla(p)
		att.ok(await att.usa("carrello:scivolo_carrello_arrivo", "Esci"), "%s esce dal carrello" % p)
		# (se è uscito dal lato del corridoio, gira attorno al carrello dal lato nord)
		var giro: Array = [[9.6, 10.15], [7.9, 10.15], [7.95, 11.4]] if att.g(p).pianta().x > 9.2 else [[7.95, 11.4]]
		att.ok(await att.cammina(p, giro), "%s va alla porta della lavanderia" % p)
		await att.guarda(p, 7.95, 12.5)
		if not Gioco.porte.aperta("s:4"):
			att.ok(await att.usa("porta:s:4", "Apri"), "%s apre la porta" % p)
		att.ok(await att.cammina(p, accosti[p]), "%s cammina fino al carrello della lavanderia" % p)
		var ar: Node3D = Gioco.arredi().trova(nascondigli[p])
		await att.guarda(p, ar.global_position.x, ar.global_position.z)
		att.ok(await att.usa("carrello:" + nascondigli[p], "Nasconditi"), "%s: F «Nasconditi nel carrello»" % p)
		att.ok(mv.nascosto(p), "%s è nascosto" % p)
	# A e B spingono i carrelli fino in fondo al corridoio
	var spinte := {
		"A": {"carrello": "lavanderia_carrello_3", "presa": [7.8, 22.75], "via": [[7.8, 18.6], [7.9, 17.7], [9.2, 17.7], [11.6, 17.7], [11.8, 20.0], [11.6, 31.0], [11.4, 33.2]]},
		"B": {"carrello": "lavanderia_carrello_2", "presa": [9.1, 22.75], "via": [{"indietro": [9.1, 23.35]}, [8.0, 22.6], [7.9, 19.0], [7.9, 18.6],
			[7.9, 17.7], [9.2, 17.7], [11.6, 17.7], [11.8, 20.0], [11.8, 28.5]]},
	}
	for p in ["A", "B"]:
		var s: Dictionary = spinte[p]
		await att.controlla(p)
		await att.metti(p, "s", float(s["presa"][0]), float(s["presa"][1]), 270.0)
		att.ok(await att.usa("carrello:" + s["carrello"], "Spingi"), "%s: E «Spingi il carrello»" % p)
		att.ok(mv.movimento(p).get("tipo") == "spinge", "%s spinge" % p)
		var dentro := "C" if p == "A" else "D"
		att.ok(mv.nascosto(dentro) and not att.g(dentro).figura().visible and Rete.peer_di(dentro) == 0,
			"%s, che adesso nessuno controlla, resta nascosto nel carrello" % dentro)
		att.ok(await att.spingi(p, s["via"]), "%s spinge il carrello lungo il corridoio" % p)
		var ar_spinto: Node3D = Gioco.arredi().trova(s["carrello"])
		att.ok(att.g(dentro).global_position.distance_to(ar_spinto.global_position) < 0.8 and mv.nascosto(dentro),
			"%s è arrivato con il carrello, sempre nascosto" % dentro)
		if p == "A":
			await att.foto("carrelli")
		att.ok(await att.usa("carrello:" + s["carrello"], "Lascia"), "%s lascia il carrello" % p)
	await att.foto_da("carrelli_corridoio", "s", 12.3, 25.5, 2.4, 11.6, 31.5, 0.3)
	for p in ["C", "D"]:
		await att.controlla(p)
		var ar: Node3D = Gioco.arredi().trova(nascondigli[p])
		att.ok(await att.usa("carrello:" + nascondigli[p], "Esci", 2.0), "%s esce dal carrello" % p)
		# esce da un lato o dall'altro: passa dietro il suo carrello, poi lungo il muro est del corridoio (A ha lasciato il
		# suo carrello contro il muro ovest) e nel pianerottolo, fino alla porta del generatore
		var qui: Vector2 = att.g(p).pianta()
		var dietro := Mondo.a_pianta(ar.global_position).y + 0.95
		var giro: Array = [[qui.x, dietro], [12.4, dietro], [12.4, 35.6], [10.85, 35.6], [9.6, 35.2], [7.6, 35.2], [6.0, 39.5]]
		att.ok(await att.cammina(p, giro), "%s entra nel locale del generatore" % p)
	att.ok(via.fatto(14), "passo 14: C e D in fondo al corridoio senza farsi vedere")
	# 17 (prima parte) · C e D sollevano la botola (C tiene premuto, D libero accanto fa da secondo) e scendono nel pozzo
	# PRIMA del buio: qui si comanda un personaggio alla volta, e al buio il tecnico parte subito e arriva alla porta in
	# circa 20 s, quando A deve essere lì comandato (il chiusino è alle spalle della telecamera in fondo al corridoio,
	# che guarda verso nord)
	await att.controlla("C")
	await att.metti("C", "s", 11.75, 34.1, 90.0)
	await att.metti("D", "s", 11.2, 34.35, 0.0)
	await att.controlla("D")
	await att.controlla("C")
	att.ok(await att.usa("via1:botola_forzata", "Solleva"), "C tiene premuto «Solleva il chiusino (in due)», D (libero) accanto fa da secondo")
	att.ok(Gioco.porte.aperta("s:botola"), "la botola è aperta")
	for p in ["C", "D"]:
		await _giu_nel_cunicolo(p, false)
	# 15 · prima la valvola (B), poi il quadro (A)
	await att.controlla("B")
	await att.metti("B", "s", 4.15, 41.6, 180.0)
	att.ok(await att.usa("via1:valvola", "Chiudi"), "B: E (tenuto) «Chiudi la valvola»")
	await att.controlla("A")
	await att.metti("A", "s", 1.35, 35.9, 180.0)
	att.ok(await att.usa("via1:quadro", "Sposta"), "A: E (tenuto) «Sposta il quadro sul generatore»")
	att.ok(Rete.leggi_stato("buio", false) == true, "buio")
	att.ok(via.fatto(15), "passo 15")
	await att.foto("buio")
	# 16 (prima parte) · A prende la leva e si mette accanto alla porta, dentro; B dietro il generatore
	await att.controlla("A")
	await att.guarda("A", 7.3, 34.6)
	att.ok(await att.cammina("A", [[6.4, 34.7]]), "A va a prendere la leva")
	await att.guarda("A", 7.3, 34.6)
	att.ok(await att.usa("ogg:piede_di_porco", "Prendi"), "A riprende la leva")
	await att.metti("A", "s", 7.2, 34.6, 0.0)
	await att.metti("B", "s", 2.0, 40.0, 0.0)
	# 16 · A aspetta il tecnico accanto alla porta, con la leva
	await att.controlla("A")
	await att.guarda("A", 9.0, 35.2)
	att.ok(await att.fino_alle("14:40", 4.0, func() -> bool: return String(via.stato("tecnico", "")) == "generatore"), "il tecnico scende")
	# dall'officina, per la scala di servizio S4: sbuca sul pianerottolo, accanto alla porta del generatore
	att.ok(await att.fino_alle("14:40", 2.0, func() -> bool:
		var pe: Dictionary = att.persona("T1")
		return String(pe.get("collegamento", "")) == "S4" or (pe.get("piano") == "s" and att.dove("T1").distance_to(Vector2(10.7, 38.0)) < 3.0)),
		"il tecnico scende dalla scala S4 (%s %s)" % [att.persona("T1").get("collegamento", ""), att.dove("T1")])
	var vicino: bool = await att.finche(func() -> bool:
		return att.persona("T1").get("piano") == "s" and att.dove("T1").distance_to(att.g("A").pianta()) < 1.9, 60.0)
	att.ok(vicino, "il tecnico entra dalla porta")
	await att.guarda("A", att.dove("T1").x, att.dove("T1").y)
	att.ok(await att.usa("via1:colpisci@", "Colpisci", 1.0), "A: E «Colpisci con il piede di porco»")
	att.ok(String(via.stato("tecnico", "")) == "steso", "il tecnico è steso")
	att.ok(via.fatto(16) and Gioco.giornata.in_corso(), "passo 16, nessun allarme")
	await att.reale(1.0)
	var qt: Vector2 = att.dove("T1")
	await att.foto_da("tecnico_steso", "s", 6.3, 36.2, 2.3, qt.x, qt.y, 0.2)
	# 17 · tutti in fondo al cunicolo: C e D (già giù), poi B e A
	for p in ["C", "D"]:
		await att.controlla(p)
		if p == "D":
			await att.guarda("D", 47.0, 35.0)
			await att.foto("cunicolo")
		var meta := 47.6 - ["C", "D", "B", "A"].find(p) * 0.8
		att.ok(await att.cammina(p, [[meta, 35.0]], true), "%s percorre il cunicolo" % p)
	for p in ["B", "A"]:
		await _giu_nel_cunicolo(p)
	if Sim.ora() < "14:28":
		att.ok(await att.fino_alle("14:29", 4.0, func() -> bool: return String(via.in_portineria().get("codice", "")) == "A4"), "dalle 14:00 il portiere è di nuovo in portineria")
	att.ok(await att.fino_alle("14:31", 4.0), "si aspettano le 14:30 in fondo al cunicolo")
	att.ok(String(via.stato("portiere", "")) == "bagno", "il lassativo fa effetto: il portiere corre in bagno")
	att.ok(await att.fino_alle("14:40", 3.0, func() -> bool: return via.in_portineria().is_empty()), "la portineria è vuota")
	for p in ["C", "D", "B", "A"]:
		await att.controlla(p)
		att.ok(await att.cammina(p, [[48.1, 35.0]], true), "%s va sotto la botola della portineria" % p)
		await att.guarda(p, 48.7, 35.0)
		att.ok(await att.usa("scala:botola_portineria:basso", "Sali", 2.0), "%s: E «Sali la scala a pioli»" % p)
		if p == "C":
			# fin dove le mani (Giocatore.MANI: dipende dalla statura delle persone) arrivano alla botola chiusa
			await att.pioli(p, true, 15.0, func() -> bool: return att.g(p).global_position.y + Giocatore.MANI > -1.2)
			att.ok(await att.usa("porta:pt:botola", "Apri", 3.0), "C apre la botola della portineria da sotto")
			att.ok(via.fatto(17) and Gioco.giornata.in_corso(), "passo 17: nessuno in portineria")
		att.ok(await att.pioli(p, true, 20.0), "%s sale in portineria" % p)
		att.ok(att.g(p).piano() == "pt", "%s è al piano terra" % p)
		if p == "C":
			await att.foto("portineria")
		# 18 · porta dell'atrio e portone, a mano al buio
		att.ok(await att.cammina(p, [[48.6, 37.6]], true), "%s va alla porta dell'atrio" % p)
		await att.guarda(p, 48.65, 38.6)
		if not Gioco.porte.aperta("pt:95"):
			att.ok(await att.usa("porta:pt:95", "Apri"), "%s apre a mano la porta dell'atrio" % p)
			if p == "C":
				await att.foto_da("tracce", "pt", 48.2, 39.3, 2.0, 51.2, 41.6, 0.0)
		att.ok(await att.cammina(p, [[48.65, 39.4], [50.0, 43.0]], true), "%s attraversa l'atrio" % p)
		await att.guarda(p, 50.0, 44.0)
		if not Gioco.porte.aperta("pt:17"):
			att.ok(await att.usa("porta:pt:17", "Apri"), "%s apre a mano il portone" % p)
			if p == "C":
				await att.foto("portone")
		att.ok(await att.cammina(p, [[50.0, 45.6]], true, 0.3, func() -> bool: return Gioco.giornata.e_fuori(p) or Gioco.giornata.fase() == Gioco.giornata.FASE_VITTORIA),
			"%s esce sulla strada" % p)
		att.ok(await att.finche(func() -> bool: return Gioco.giornata.e_fuori(p) or not Gioco.giornata.in_corso(), 3.0), "%s è fuori" % p)
	att.ok(await att.finche(func() -> bool: return Gioco.giornata.fase() == Gioco.giornata.FASE_VITTORIA, 3.0), "VITTORIA: tutti e quattro sulla strada")
	att.ok(via.fatto(18), "passo 18")
	await att.reale(1.0)
	await att.foto("vittoria")
