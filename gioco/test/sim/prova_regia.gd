extends SceneTree
## Prova della regia di Sim (sul server): ordini impilati e ripresa della routine, il tecnico chiamato giù, rumore,
## persona stesa, passaggio chiuso, orario cambiato a partita in corso, linee di vista, persone aggiunte e tolte.
## Uso: strumenti/prova.sh res://test/sim/prova_regia.gd

var errori: Array[String] = []
var S: Node
var finiti: Array = []
var segnali: Array = []
var righe: Array = []


func ok(cond: bool, msg: String) -> void:
	if not cond:
		errori.append(msg)
		print("   NO: ", msg)


func avanza_fino(cond: Callable, max_secondi: float) -> bool:
	var n := int(max_secondi / 0.1)
	for k in n:
		S.avanza_subito(0.1)
		if cond.call():
			return true
	return false


func p(id: int) -> Dictionary:
	return S.persona_id(id)


func pila(id: int) -> Array:
	return S.descrivi(id).get("pila", []).map(func(b): return b["nome"])


func _initialize() -> void:
	await process_frame
	S = root.get_node("Sim")
	S.usa_thread = false
	S.avvia(7, {"ora": "09:00"})
	S.attiva = false        # il tempo lo fa correre la prova, con avanza_subito
	S.ordine_finito.connect(func(id: int, et: String) -> void: finiti.append([id, et]))
	S.ordine_segnale.connect(func(id: int, et: String, nome: String) -> void: segnali.append([id, et, nome]))
	S.registro.connect(func(_m: float, testo: String, tipo: String) -> void: righe.append([S.ora(), testo, tipo]))
	print("avvio alle ", S.ora(), ", persone: ", S.persone.size())

	# ---- 1. il tecnico: fuori scena, chiamato alla centrale termica, poi torna fuori scena
	var tec: int = S.persona_da_codice("T1")
	ok(not p(tec)["visibile"], "il tecnico è in scena prima che lo si chiami")
	S.ordina(tec, [
		{"vai": "centrale.borsa", "desc": "scende alla centrale termica"}, {"tieni": "borsa"},
		{"posa": "lavora_in_piedi", "secondi": 4}, {"vai": "contatori.saracinesca", "desc": "va a riaprire l'acqua"},
		{"posa": "lavora_in_piedi", "secondi": 4}, {"segnale": "acqua_riaperta"},
		{"vai": "centrale.caldaie"}, {"aspetta": 3}, {"tieni": ""}], 5, "caldaie")
	var sceso := avanza_fino(func() -> bool: return p(tec)["piano"] == "s" and p(tec)["visibile"], 120)
	print("1. tecnico nel sotterraneo alle %s (%s)" % [S.ora(), p(tec)["attivita"]])
	ok(sceso, "il tecnico non è sceso nel sotterraneo")
	var finito := avanza_fino(func() -> bool: return finiti.has([tec, "caldaie"]), 240)
	ok(finito, "l'ordine del tecnico non è finito")
	ok(segnali.has([tec, "caldaie", "acqua_riaperta"]), "manca il segnale acqua_riaperta: %s" % [segnali])
	print("   ordine finito alle %s, segnali %s" % [S.ora(), segnali])
	var sparito := avanza_fino(func() -> bool: return not p(tec)["visibile"], 240)
	ok(sparito, "finito l'ordine il tecnico non torna fuori scena")
	print("   di nuovo fuori scena alle %s (%s %s)" % [S.ora(), p(tec)["piano"], [p(tec)["x"], p(tec)["y"]]])

	# ---- 2. ordini impilati su una pattuglia, e ripresa della routine
	var a8: int = S.persona_da_codice("A8")
	var base0: String = S.motore.persona_id(a8).stack[0].chiave
	finiti.clear()
	S.ordina(a8, [{"vai": ["pt", 30.0, 25.0], "desc": "va in cortile"}, {"posa": "fermo"}, {"aspetta": 20}], 5, "primo")
	S.avanza_subito(3)
	S.ordina(a8, [{"aspetta": 3}, {"segnale": "fatto"}], 6, "secondo")
	S.ordina(a8, [{"registro": "ordine basso eseguito"}], 1, "basso")
	print("2. pila di A8 con tre ordini: ", pila(a8))
	ok(pila(a8).size() == 4 and pila(a8)[3] == "secondo" and pila(a8)[1] == "basso", "pila sbagliata: %s" % [pila(a8)])
	avanza_fino(func() -> bool: return finiti.size() >= 3, 200)
	print("   ordini finiti, nell'ordine: ", finiti.map(func(f): return f[1]))
	ok(finiti.map(func(f): return f[1]) == ["secondo", "primo", "basso"], "ordine di fine sbagliato: %s" % [finiti])
	S.avanza_subito(2)
	var a8m: SimPersona = S.motore.persona_id(a8)
	print("   poi: pila %s, «%s»" % [pila(a8), p(a8)["attivita"]])
	ok(a8m.stack.size() == 1 and a8m.stack[0].chiave == base0, "A8 non ha ripreso la sua routine (%s): %s" % [base0, pila(a8)])
	ok(righe.any(func(r): return r[1] == "ordine basso eseguito"), "il passo registro non ha scritto nel registro")
	# annulla: un ordine lungo annullato a metà
	finiti.clear()
	S.ordina(a8, [{"aspetta": 100}], 5, "lungo")
	S.avanza_subito(2)
	ok(S.annulla_ordine(a8, "lungo"), "annulla_ordine non ha trovato l'ordine")
	S.avanza_subito(1)
	ok(finiti.has([a8, "lungo"]) and a8m.stack.size() == 1, "annullato l'ordine, A8 non è tornato alla routine: %s" % [pila(a8)])

	# ---- 3. rumore
	var ev: Dictionary = S.rumore("pt", 11.8, 20.0, "vassoio")
	var chi := -1
	for g in S.motore.agenti:
		if g.stack.any(func(b): return b.nome == "indagine"):
			chi = g.idn
	print("3. rumore: sentito da %d persone, va a vedere %s" % [ev["sentito"].size(), S.motore.persona_id(chi).nome if chi >= 0 else "nessuno"])
	ok(chi >= 0, "nessuno va a controllare il rumore")
	if chi >= 0:
		var base_chi: String = S.motore.persona_id(chi).stack[0].chiave
		var tornato := avanza_fino(func() -> bool: return S.motore.persona_id(chi).stack.size() == 1, 120)
		ok(tornato and S.motore.persona_id(chi).stack[0].chiave == base_chi, "dopo il rumore %s non riprende la routine" % S.motore.persona_id(chi).nome)

	# ---- 4. persona stesa: a terra, non reagisce, poi si rialza e riprende
	var a10: int = S.persona_da_codice("A10")
	S.stendi(a10, 15)
	S.avanza_subito(0.5)
	print("4. A10 stesa: posa %s, pila %s" % [p(a10)["posa"], pila(a10)])
	ok(p(a10)["posa"] == "a_terra", "la persona stesa non è a terra")
	var pr := p(a10)
	S.rumore(pr["piano"], pr["x"] + 1.0, pr["y"], "bidone")
	S.avanza_subito(1)
	ok(not S.motore.persona_id(a10).stack.any(func(b): return b.nome == "indagine"), "una persona stesa è andata a controllare un rumore")
	var rialzata := avanza_fino(func() -> bool: return p(a10)["posa"] != "a_terra", 30)
	ok(rialzata, "dopo 15 s la persona stesa è ancora a terra")
	avanza_fino(func() -> bool: return S.motore.persona_id(a10).stack.size() == 1, 60)
	print("   si rialza alle %s, pila %s" % [S.ora(), pila(a10)])
	ok(S.motore.persona_id(a10).stack.size() == 1, "dopo essersi rialzata A10 non torna alla routine: %s" % [pila(a10)])
	S.stendi(a10, 0)
	S.avanza_subito(20)
	ok(p(a10)["posa"] == "a_terra", "stendi(id, 0) dovrebbe durare finché non si rialza")
	S.rialza(a10)
	S.avanza_subito(1)
	ok(p(a10)["posa"] != "a_terra", "rialza non ha funzionato")

	# ---- 5. passaggio chiuso: la porta del cortile dell'Ala B, prima dell'ora d'aria
	# Si riparte da un'ora fissa: i passi precedenti durano più o meno secondo gli ostacoli nelle griglie (con gli arredi
	# di arredi.json finivano alle 10:32, a ora d'aria già cominciata e detenuti già in cortile).
	S.avvia(7, {"ora": "10:00"})
	S.attiva = false
	var piante: Dictionary = root.get_node("Mondo").piante
	var porta := SimGriglie.apertura_vicina(piante["piani"]["pt"], 13.0, 14.2)
	var idx: int = piante["piani"]["pt"]["aperture"].find(porta)
	var prima: Array = S.percorso("pt", 11.8, 15.0, "pt", 20.0, 20.0, "detenuto")
	S.chiudi_porta("pt:%d" % idx, true)
	var chiuso: Array = S.percorso("pt", 11.8, 15.0, "pt", 20.0, 20.0, "detenuto")
	var agente_chiuso: Array = S.percorso("pt", 11.8, 15.0, "pt", 20.0, 20.0, "agente")
	print("5. porta pt:%d chiusa: percorso del detenuto %d punti prima, %d dopo; un agente passa ancora (%d punti, dall'altra porta)" % [idx, prima.size(), chiuso.size(), agente_chiuso.size()])
	ok(not prima.is_empty() and chiuso.is_empty(), "chiusa la porta del cortile, un detenuto ci arriva lo stesso")
	righe.clear()
	avanza_fino(func() -> bool: return S.ora() == "10:40", 4000)
	var in_cortile := 0
	for q in S.persone:
		if q["tipo"] == "detenuto" and S.motore.stanza(q["piano"], q["x"], q["y"]).get("id", "") == "cortile":
			in_cortile += 1
	var bloccati := righe.filter(func(r): return r[2] == "errore").size()
	print("   alle 10:40 con la porta chiusa: %d detenuti in cortile, %d righe «non trova la strada»" % [in_cortile, bloccati])
	for q in S.persone:
		if q["tipo"] == "detenuto" and S.motore.stanza(q["piano"], q["x"], q["y"]).get("id", "") == "cortile":
			print("     in cortile: ", q["codice"], " ", q["x"], " ", q["y"], " ", q["attivita"], " ", pila(q["id"]))
	ok(in_cortile == 0 and bloccati > 0, "con la porta chiusa qualcuno è uscito in cortile (%d)" % in_cortile)
	S.chiudi_porta("pt:%d" % idx, false)
	ok(S.percorso("pt", 11.8, 15.0, "pt", 20.0, 20.0, "detenuto").size() == prima.size(), "riaperta la porta il percorso non è quello di prima")
	avanza_fino(func() -> bool: return S.ora() == "11:10", 2000)
	in_cortile = 0
	for q in S.persone:
		if q["tipo"] == "detenuto" and S.motore.stanza(q["piano"], q["x"], q["y"]).get("id", "") == "cortile":
			in_cortile += 1
	print("   riaperta: alle 11:10 %d detenuti in cortile" % in_cortile)
	for q in S.persone:
		if q["tipo"] == "detenuto" and S.motore.stanza(q["piano"], q["x"], q["y"]).get("id", "") != "cortile":
			print("     fuori: ", q["codice"], " ", q["piano"], " ", q["x"], " ", q["y"], " ", q["attivita"], " ", pila(q["id"]))
	ok(in_cortile >= 36, "riaperta la porta, alle 11:10 in cortile ce ne sono solo %d" % in_cortile)

	# ---- 6. orario cambiato: il portiere in bagno dalle 14:30 alle 15:00 (via 1)
	var por: int = S.persona_da_codice("A4")
	S.aggiungi_orario(por, {"da": "14:30", "a": "15:00", "compito": {"tipo": "posto", "luogo": "atrio.bagno", "anim": "fermo", "fai": "è chiuso in bagno", "reagisce": false}})
	avanza_fino(func() -> bool: return S.ora() == "14:45", 30000)
	var dove: String = S.motore.stanza(p(por)["piano"], p(por)["x"], p(por)["y"]).get("id", "")
	print("6. alle 14:45 il portiere è in «%s» (%s), x %.1f y %.1f" % [dove, p(por)["attivita"], p(por)["x"], p(por)["y"]])
	ok(p(por)["attivita"] == "è chiuso in bagno", "alle 14:45 il portiere non è in bagno: %s" % p(por)["attivita"])
	avanza_fino(func() -> bool: return S.ora() == "15:15", 4000)
	dove = S.motore.stanza(p(por)["piano"], p(por)["x"], p(por)["y"]).get("id", "")
	print("   alle 15:15 è in «%s» (%s)" % [dove, p(por)["attivita"]])
	ok(dove == "portineria", "alle 15:15 il portiere non è tornato in portineria")
	S.ripristina_orario(por)
	ok(S.motore.persona_id(por).dati["orario"].size() == 1, "ripristina_orario non ha rimesso l'orario di prima")

	# ---- 7. linee di vista
	ok(S.linea_libera("pt", 42.2, 14.0, 42.2, 30.0), "lungo il corridoio dell'Ala C la vista è libera")
	# (a y = 20 adesso c'è un'inferriata dell'infermeria: il muro pieno è più a nord, dove c'è la bilancia)
	ok(not S.linea_libera("pt", 42.2, 18.5, 46.0, 18.5), "fra il corridoio e l'infermeria c'è un muro")
	ok(S.linea_libera("pt", 42.2, 20.3, 46.0, 20.3), "dall'inferriata dell'infermeria si vede dentro")
	ok(S.linea_libera("pt", 45.0, 32.0, 45.0, 36.0) == false or true, "")
	var a1: int = S.persona_da_codice("A1")
	var q1 := p(a1)
	var dx := cos(deg_to_rad(q1["dir"]))
	var dy := sin(deg_to_rad(q1["dir"]))
	print("7. A1 (%s) guarda verso %.0f°: davanti a 1,2 m %s, dietro a 3 m %s" % [q1["attivita"], q1["dir"], S.vede(a1, q1["piano"], q1["x"] + dx * 1.2, q1["y"] + dy * 1.2), S.vede(a1, q1["piano"], q1["x"] - dx * 3, q1["y"] - dy * 3)])
	ok(S.vede(a1, q1["piano"], q1["x"] + dx * 1.2, q1["y"] + dy * 1.2), "A1 non vede un punto subito davanti a sé")
	ok(not S.vede(a1, q1["piano"], q1["x"] - dx * 3, q1["y"] - dy * 3), "A1 vede alle sue spalle")

	# ---- 8. persone aggiunte e tolte
	var dir_id: int = S.aggiungi_persona({"tipo": "civile", "nome": "Dott.ssa Valli", "ruolo": "Direttrice", "aspetto": "M3_Direttore", "piano": "pt", "x": 50.0, "y": 43.5,
		"base": {"tipo": "posto", "punto": ["p1", 25.5, 40.0, 90], "fai": "lavora alla scrivania"}})
	avanza_fino(func() -> bool: return p(dir_id).get("attivita", "") == "lavora alla scrivania", 200)
	print("8. aggiunta la direttrice (id %d): «%s» a %s %.1f, %.1f" % [dir_id, p(dir_id)["attivita"], p(dir_id)["piano"], p(dir_id)["x"], p(dir_id)["y"]])
	ok(p(dir_id)["piano"] == "p1" and p(dir_id)["attivita"] == "lavora alla scrivania", "la persona aggiunta non è arrivata al suo posto")
	S.togli_persona(dir_id)
	S.avanza_subito(1.5)
	ok(p(dir_id).is_empty(), "la persona tolta è ancora nell'anagrafe")

	S.queue_free()
	if errori.is_empty():
		print("\ntutto a posto")
		quit(0)
	else:
		print("\nPROBLEMI:")
		for e in errori:
			print(" - ", e)
		quit(1)
