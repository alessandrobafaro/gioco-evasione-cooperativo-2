extends Node
## Collaudo: la via 1 «Il cunicolo» fatta A PIEDI, dall'inizio alla vittoria, in un processo solo (server locale), come
## la giocherebbe una persona sola che passa da un personaggio all'altro (Tab: Rete.chiedi_personaggio).
## Differenze da test/via1/prova_via1.gd: NESSUNO spostamento di colpo. I personaggi partono da dove il gioco li mette
## la mattina (sala comune, davanti alla cella) e si muovono solo con i tasti (W, Maiusc, la telecamera; E sulle porte
## chiuse che trovano sul cammino), lungo un percorso calcolato con la griglia della simulazione (piedi.gd). Le scale
## a rampa si salgono camminando, quelle a pioli con W/S. Il tempo si accelera SOLO mentre si aspetta (un'ora, una
## persona della simulazione, che nessuno guardi): mentre si cammina e si fanno le azioni va a velocità 1.
## Alla fine stampa la tabella dei passi: chi, da dove, a che ora, quanti secondi veri a piedi, chi l'ha visto.
##
## Uso:  strumenti/prova.sh res://test/collaudo/prova_a_piedi.tscn        (esce con 0 se arriva alla vittoria)
##       strumenti/foto.sh  res://test/collaudo/prova_a_piedi.tscn        (in più qualche fotografia, foto/piedi_*.png)
## Per mettere a punto: -- --fino <fase> (si ferma dopo quella fase), -- --da <fase> (prepara lo stato con spostamenti
## di colpo: NON è la prova a piedi, serve solo a provare un pezzo). Fasi: leva, essiccatoio, tecnico, infermeria,
## indizi, dose, botola, fuga.

const Attrezzi := preload("res://test/via1/attrezzi.gd")
const Piedi := preload("res://test/collaudo/piedi.gd")
const FASI := ["leva", "essiccatoio", "tecnico", "infermeria", "indizi", "dose", "botola", "fuga"]

var att: Node
var piedi: Node
var via: Node
## Per ogni passo: { chi, da, ora_da, ora_a, a_piedi (s veri), metri, visto (massimo dell'indicatore), note }
var registro: Dictionary = {}
var _passo_aperto := 0
var _visto: Dictionary = {}           # personaggio → { l: massimo, chi, motivo }
var _segnalati: Array = []
var _ora_passo: Dictionary = {}       # passo → ora in cui è stato fatto


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	att.prefisso_foto = "piedi"
	add_child(att)
	piedi = Piedi.new(att)
	piedi.name = "Piedi"
	add_child(piedi)
	await att.apri()
	via = Gioco.via1
	Gioco.sguardo.indicatore_cambiato.connect(_su_indicatore)
	via.passo_fatto.connect(func(n: int) -> void:
		if not n in _segnalati:
			_segnalati.append(n)
			_ora_passo[n] = Sim.ora()
			att.nota("*** passo %d fatto" % n))
	var args := OS.get_cmdline_user_args()
	var fino := FASI.size() - 1
	if "--fino" in args:
		fino = FASI.find(args[args.find("--fino") + 1])
	var da := 0
	if "--da" in args:
		da = FASI.find(args[args.find("--da") + 1])
		await _prepara(FASI[da])
	_partenza()
	for i in range(da, fino + 1):
		if not Gioco.giornata.in_corso():
			att.ok(false, "la giornata è finita prima della fase «%s»: %s" % [FASI[i], Gioco.giornata.esito()])
			break
		print("\n========== fase «%s» (%s) ==========" % [FASI[i], Sim.ora()])
		await call("_fase_" + FASI[i])
	_chiudi_passo()
	_stampa_registro()
	print("\npassi riusciti: ", via.passi())
	get_tree().quit(att.chiudi())


# =====================================================================================================================
# Registro
# =====================================================================================================================

func _su_indicatore(p: String, info: Dictionary) -> void:
	var l := float(info.get("livello", 0.0))
	if not _visto.has(p):
		_visto[p] = {"l": 0.0, "chi": "", "motivo": "", "ultimo": 0.0}
	var v: Dictionary = _visto[p]
	if l > float(v["l"]):
		v["l"] = l
		v["chi"] = _chi_vede(p)
		v["motivo"] = info.get("motivo", "")
	if l >= 0.5 and l - float(v["ultimo"]) >= 0.25:
		var q: Vector2 = att.g(p).pianta()
		att.nota("  sguardo su %s (%s %.1f,%.1f): %.0f%% (%s: %s)" % [p, att.g(p).piano(), q.x, q.y, l * 100.0, _chi_vede(p), info.get("motivo", "")])
		v["ultimo"] = l
	elif l < 0.5:
		v["ultimo"] = 0.0


## Chi vede il personaggio adesso: «A10 (11.8,25.4)», «telecamera …».
func _chi_vede(p: String) -> String:
	var out := []
	for o in Gioco.sguardo.chi_vede(p):
		var pe: Dictionary = Sim.persona_id(int(o.get("id", -1))) if int(o.get("id", -1)) >= 0 else {}
		if pe.is_empty():
			out.append(String(o.get("nome", o.get("tipo", "?"))))
		else:
			out.append("%s %s (%.1f,%.1f)" % [pe.get("codice", ""), pe.get("piano", ""), float(pe["x"]), float(pe["y"])])
	return ", ".join(out) if not out.is_empty() else String(Gioco.sguardo.indicatore(p).get("chi", ""))


## Comincia a contare un passo (chiude il precedente).
func _passo(n: int, chi: String, nota: String = "") -> void:
	_chiudi_passo()
	_passo_aperto = n
	_visto.clear()
	var da := []
	for p in chi:
		da.append("%s %s:%s" % [p, att.g(p).piano(), att.stanza(p)])
	registro[n] = {"chi": chi, "da": ", ".join(da), "ora_da": Sim.ora(), "ora_a": "", "a_piedi": 0.0, "metri": 0.0,
		"visto": "", "note": nota, "esito": ""}
	for p in chi:
		piedi.totali.erase(p)


func _chiudi_passo() -> void:
	if _passo_aperto == 0:
		return
	var r: Dictionary = registro[_passo_aperto]
	r["ora_a"] = Sim.ora()
	var s := 0.0
	var m := 0.0
	for p in piedi.totali:
		s += float(piedi.totali[p]["secondi"])
		m += float(piedi.totali[p]["metri"])
	r["a_piedi"] = s
	r["metri"] = m
	var v := []
	for p in _visto:
		if float(_visto[p]["l"]) > 0.05:
			v.append("%s %.0f%% (%s)" % [p, float(_visto[p]["l"]) * 100.0, _visto[p]["chi"]])
	r["visto"] = ", ".join(v)
	piedi.totali.clear()
	_passo_aperto = 0


func _nota_passo(t: String) -> void:
	if _passo_aperto != 0:
		var r: Dictionary = registro[_passo_aperto]
		r["note"] = (String(r["note"]) + "; " if String(r["note"]) != "" else "") + t
	att.nota(t)


func _stampa_registro() -> void:
	print("\n===== REGISTRO DEI PASSI (a piedi) =====")
	print("passo | chi | da dove | ora | s veri a piedi (min di gioco) | metri | visto | esito | note")
	for n in range(1, 19):
		if not registro.has(n):
			print("%2d | - | - | - | - | - | - | non provato |" % n)
			continue
		var r: Dictionary = registro[n]
		var esito := ("fatto alle %s" % _ora_passo.get(n, "?")) if via.fatto(n) else "NON fatto"
		print("%2d | %s | %s | %s–%s | %.0f s (%.1f min) | %.0f | %s | %s | %s" % [n, r["chi"], r["da"], r["ora_da"], r["ora_a"],
			float(r["a_piedi"]), float(r["a_piedi"]) / Regole.SECONDI_PER_MINUTO, float(r["metri"]), r["visto"], esito, r["note"]])


## SOLO PER METTERE A PUNTO (-- --da <fase>): prepara lo stato e mette i personaggi (di colpo) dove sarebbero dopo le
## fasi prima, all'ora a cui la prova intera ci arriva. La prova vera parte dall'inizio, senza --da.
func _prepara(fase: String) -> void:
	var o: Node = Gioco.oggetti
	var i := FASI.find(fase)
	att.nota("MESSA A PUNTO: preparo lo stato per cominciare da «%s» (spostamenti di colpo)" % fase)
	var ora: String = ["06:50", "07:35", "08:00", "08:50", "09:40", "10:20", "12:40", "13:10"][i]
	if i > FASI.find("leva"):
		o.sposta("piede_di_porco", {"a": "dentro", "in": "scivolo_carrello_arrivo"})
		o.sposta("fermaporta", {"a": "dentro", "in": "scivolo_carrello_arrivo"})
		await att.metti("C", "pt", 14.6, 37.05, 270.0)
		await att.metti("D", "pt", 8.35, 11.3, 0.0)
	if i > FASI.find("essiccatoio"):
		o.sposta("piede_di_porco", {"a": "dentro", "in": "lavanderia_essiccatoio_3"})
		o.sposta("fermaporta", {"a": "tasca", "chi": "B"})
		await att.metti("A", "s", 6.0, 21.85, 90.0)
		await att.metti("B", "s", 8.85, 9.55, 90.0)
	if i > FASI.find("tecnico"):
		o.sposta("fermaporta", {"a": "porta", "porta": "s:7"})
		await att.metti("A", "s", 11.8, 12.0, 90.0)
		await att.metti("B", "s", 11.9, 12.5, 90.0)
	if i > FASI.find("infermeria"):
		o.sposta("lassativo", {"a": "tasca", "chi": "D"})
		await att.metti("D", "pt", 42.2, 17.2, 90.0)
		await att.metti("C", "pt", 20.0, 6.0, 0.0)
	if i > FASI.find("indizi"):
		Gioco.taccuino.scopri("portiere_vegano", "D")
		Gioco.taccuino.scopri("frigo_ristoro", "D")
		await att.metti("D", "pt", 45.3, 35.7, 0.0)
	if i > FASI.find("dose"):
		o.sposta("lassativo", {"a": "nessuno"})
		Rete.imposta_stato("via1/dose", "pranzo_tofu")
		await att.metti("D", "pt", 30.0, 6.0, 180.0)
	if i > FASI.find("botola"):
		Rete.imposta_stato("via1/botola", "forzata")
		Gioco.porte.sblocca("s:botola")
		o.sposta("piede_di_porco", {"a": "terra", "pos": Mondo.a_mondo("s", 7.0, 35.0, 0.0), "rot": 0.0})
		await att.metti("A", "s", 7.6, 35.2, 0.0)
	if ora != "06:50":
		Sim.avvia(Rete.seme if Rete.seme != 0 else 1, {"ora": ora})
		Sim.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
		via.call("_sposta_pattuglia_sotterraneo")
	await att.reale(1.0)


func _partenza() -> void:
	for p in ["A", "B", "C", "D"]:
		var q: Vector2 = att.g(p).pianta()
		att.nota("%s parte da %s %.2f, %.2f (%s)" % [p, att.g(p).piano(), q.x, q.y, att.stanza(p)])


# =====================================================================================================================
# Attrezzi della prova
# =====================================================================================================================

## Il personaggio cammina fino al punto e si gira verso (gx, gy); se non ci arriva la prova lo annota.
func _vai(p: String, piano: String, x: float, y: float, gx: float = NAN, gy: float = NAN, corsa: bool = true) -> bool:
	if Gioco.mio() != p:
		await att.controlla(p)
	var ok: bool = await piedi.vai(p, piano, x, y, corsa)
	att.nota("%s → %s %.1f,%.1f: %s, %.1f m in %.1f s veri (%s)%s" % [p, piano, x, y, "arrivato" if ok else "NON arrivato",
		float(piedi.ultimo.get("metri", 0.0)), float(piedi.ultimo.get("secondi", 0.0)), piedi.ultimo.get("profilo", ""),
		(", porte " + ", ".join(piedi.ultimo["porte"])) if not (piedi.ultimo.get("porte", []) as Array).is_empty() else ""])
	if ok and not is_nan(gx):
		await att.guarda(p, gx, gy)
	return ok


## Cammina in linea retta per i punti (att.cammina: W e la telecamera; nei tratti stretti, nel cunicolo, in portineria),
## e conta il tempo e i metri come piedi.vai.
func _cammina(p: String, punti: Array, corsa: bool = false, tolleranza: float = 0.3, arrivato: Callable = Callable()) -> bool:
	if Gioco.mio() != p:
		await att.controlla(p)
	var t0 := Time.get_ticks_msec()
	var q0: Vector2 = att.g(p).pianta()
	var ok: bool = await att.cammina(p, punti, corsa, tolleranza, arrivato)
	var tot: Dictionary = piedi.totali.get(p, {"secondi": 0.0, "metri": 0.0})
	tot["secondi"] = float(tot["secondi"]) + (Time.get_ticks_msec() - t0) / 1000.0
	tot["metri"] = float(tot["metri"]) + q0.distance_to(att.g(p).pianta())
	piedi.totali[p] = tot
	return ok


## Aspetta (con il tempo accelerato di k) che `cond` diventi vera, al massimo fino alle `ora`.
func _aspetta(cond: Callable, ora: String, k: float = 6.0) -> bool:
	return await att.fino_alle(ora, k, cond)


## Un agente (non fra gli esclusi) sul piano, dentro uno dei rettangoli.
func _agenti_in(piano: String, rettangoli: Array, escludi: Array = []) -> Array:
	var out := []
	for pe in Sim.persone:
		if not pe.get("visibile", false) or pe.get("piano") != piano or pe.get("codice") in escludi:
			continue
		if not pe.get("tipo") in ["agente"] and not String(pe.get("codice", "")) in ["T1", "M1", "K1"]:
			continue
		var q := Vector2(float(pe["x"]), float(pe["y"]))
		for r: Rect2 in rettangoli:
			if r.has_point(q):
				out.append(pe.get("codice", ""))
				break
	return out


## Chi (codici) vedrebbe adesso uno dei punti di pianta, con il cono di agenti e personale allargato di `allarga`
## gradi e la portata di 3 m (le ronde si girano mentre camminano). Come fa chi gioca: guarda dove sono gli agenti e
## da che parte guardano prima di muoversi con qualcosa che non deve avere.
func _chi_vedrebbe(piano: String, punti: Array, allarga: float = 40.0) -> Array:
	var out := []
	for o in Gioco.sguardo.osservatori():
		var oo: Dictionary = o.duplicate()
		if oo["tipo"] != "telecamera":
			oo["apertura"] = minf(360.0, float(oo["apertura"]) + allarga)
			oo["portata"] = float(oo["portata"]) + 3.0
		for q in punti:
			if Gioco.sguardo.vede(oo, piano, float(q[0]), float(q[1])):
				var pe: Dictionary = Sim.persona_id(int(oo["id"])) if int(oo["id"]) >= 0 else {}
				out.append(String(pe.get("codice", oo.get("nome", "?"))))
				break
	return out


## Usa un interagibile come att.usa, ma se non è ancora a tiro fa prima un piccolo passo avanti (fino a tre), come
## chi gioca e si ferma un po' troppo lontano.
func _usa(id: String, testo: String = "", secondi: float = 2.0) -> bool:
	for passo in 3:
		if await att.finche(func() -> bool:
				var t: String = att.a_tiro()
				return t == id or (id.ends_with("@") and t.begins_with(id)), 0.8):
			break
		Input.action_press("muovi_avanti")
		await att.reale(0.12)
		Input.action_release("muovi_avanti")
		await att.reale(0.2)
	return await att.usa(id, testo, secondi)


## Aspetta (con il tempo accelerato) un agente a piedi al piano terra dentro `zona` e fuori da `tranne` (le ronde,
## non quelli di posto). L'id della Sim, o -1.
func _trova_agente(zona: Rect2, tranne: Rect2, secondi: float) -> int:
	var trovato := {"id": -1}          # (le lambda hanno una copia delle variabili: si cambia il dizionario)
	att.veloce(3.0)
	await att.finche(func() -> bool:
		for pe in Sim.persone:
			var q := Vector2(float(pe.get("x", 0.0)), float(pe.get("y", 0.0)))
			if pe.get("tipo") != "agente" or not pe.get("visibile", false) or pe.get("piano") != "pt":
				continue
			if pe.get("codice") in ["A1", "A2", "A3", "A4", "A6", "A7"] or pe.get("collegamento", "") != "":
				continue
			if zona.has_point(q) and not tranne.has_point(q):
				trovato["id"] = int(pe["id"])
				return true
		return false, secondi)
	att.veloce(1.0)
	return int(trovato["id"])


func _indice_opzione(nome: String) -> int:
	var opzioni: Array = Gioco.interfaccia.contenuto()["scelta"].get("opzioni", [])
	return maxi(opzioni.find(nome), 0)


# =====================================================================================================================
# Passi 1–3: la leva, il fermaporta, lo scivolo (C e D)
# =====================================================================================================================

## Le strade con la leva in mano: C dalla gabbia alle sbarre, D dalle sbarre al locale biancheria (corridoio dell'Ala
## B, la porta del cortile, il nodo ovest, il disimpegno delle docce).
const STRADA_C := [[24.95, 40.3], [22.0, 38.5], [18.0, 37.6], [14.6, 37.05]]
const STRADA_D := [[14.6, 35.75], [12.4, 34.6], [12.0, 31.0], [12.0, 27.0], [12.0, 23.0], [12.0, 19.0], [12.0, 15.0],
	[12.2, 14.2], [12.0, 11.0], [11.5, 8.5], [10.0, 7.5], [7.5, 7.4], [6.5, 7.9]]


func _fase_leva() -> void:
	var o: Node = Gioco.oggetti
	# D va davanti alla porta a sbarre dell'officina (dal corridoio dell'Ala D)
	_passo(1, "CD")
	att.ok(await _vai("D", "pt", 14.6, 35.75, 14.6, 37.0), "D va davanti alla porta a sbarre dell'officina")
	# C entra in officina, apre la gabbia degli attrezzi e stacca il piede di porco
	att.ok(await _vai("C", "pt", 24.95, 40.1, 24.95, 40.8), "C va alla gabbia degli attrezzi")
	if not Gioco.porte.aperta_qui("pt:91"):
		att.ok(await piedi.apri_porta("C", "pt:91"), "C apre la porta della gabbia")
	att.ok(await _vai("C", "pt", 25.4, 42.95, 25.4, 44.0), "C entra nella gabbia, davanti al pannello")
	att.nota("in officina adesso: %s" % [_agenti_in("pt", [Rect2(13, 34, 13, 10)])])
	await att.finche(func() -> bool: return att.nessuno_vede("C"), 60.0)
	att.ok(await _usa("cont:officina_pannello", "Prendi"), "C: E «Prendi il piede di porco» dal pannello")
	att.ok(att.inv("C")["mano"] == "piede_di_porco", "C ha in mano il piede di porco")
	await att.foto("pannello_vuoto")
	# C aspetta nella gabbia (dal corridoio, dove le ronde si fermano a guardare dentro l'officina, non si vede) finché
	# la strada di C fino alle sbarre e quella di D fino al locale biancheria non sono libere: nessuno le vede adesso,
	# nemmeno girandosi un poco. Il capo d'arte arriva alle 08:15: si aspetta al più fino alle 08:10.
	var t_attesa := Sim.ora()
	var libero := await _aspetta(func() -> bool:
		return _chi_vedrebbe("pt", STRADA_C).is_empty() and _chi_vedrebbe("pt", STRADA_D).is_empty(), "08:10", 3.0)
	_nota_passo("C aspetta nella gabbia con la leva dalle %s alle %s (%s)" % [t_attesa, Sim.ora(),
		"strada libera" if libero else "strada NON libera: %s, %s" % [_chi_vedrebbe("pt", STRADA_C), _chi_vedrebbe("pt", STRADA_D)]])
	# fuori dalla gabbia (dritto per la sua porta, che intanto si è richiusa), poi alla porta a sbarre
	att.ok(await _vai("C", "pt", 24.95, 41.5, 24.95, 40.8), "C torna alla porta della gabbia")
	if not Gioco.porte.aperta_qui("pt:91"):
		att.ok(await piedi.apri_porta("C", "pt:91"), "C riapre la porta della gabbia")
	att.ok(await _vai("C", "pt", 24.95, 40.0), "C esce dalla gabbia")
	att.ok(await _vai("C", "pt", 14.6, 37.05, 14.6, 36.0), "C porta la leva alla porta a sbarre")
	att.ok(await _usa("gioc:D", "Dai"), "C: E «Dai il piede di porco a D» fra le sbarre")
	att.ok(att.inv("D")["mano"] == "piede_di_porco", "D ha il piede di porco")
	att.ok(await att.finche(func() -> bool: return via.fatto(1), 3.0), "passo 1")
	# 2 · D porta la leva su per il corridoio dell'Ala B e prende il fermaporta della porta del cortile
	_passo(2, "D")
	await att.controlla("D")
	att.ok(await _vai("D", "pt", 12.25, 14.2, 13.0, 14.2), "D va alla porta del cortile con la leva in mano")
	att.ok(Gioco.porte.aperta("pt:33") and o.su_porta("pt:33") == "fermaporta", "la porta del cortile è tenuta aperta dal fermaporta")
	att.ok(await _usa("porta:pt:33", "Prendi il fermaporta"), "D: F «Prendi il fermaporta»")
	att.ok("fermaporta" in att.inv("D")["tasche"], "il fermaporta è in tasca a D (in mano ha la leva)")
	att.ok(via.fatto(2), "passo 2")
	# 3 · nello scivolo: prima le lenzuola, poi leva e fermaporta
	_passo(3, "D")
	att.ok(await _vai("D", "pt", 8.35, 11.3, 9.35, 11.3), "D va allo scivolo nel locale biancheria")
	await att.premi("lascia")
	att.ok(o.posto("piede_di_porco").get("a") == "terra", "G: D posa la leva vicino allo scivolo")
	att.ok(await _vai("D", "pt", 5.87, 9.75, 5.87, 11.0), "D va al carrello della biancheria sporca")
	att.ok(await _usa("carrello:biancheria_carrello_1", "Prendi"), "D: E sul carrello della biancheria sporca")
	if not Gioco.interfaccia.contenuto()["scelta"].is_empty():
		await att.rispondi(0)
	att.ok(att.inv("D")["mano"] == "lenzuola_sporche", "D ha in mano le lenzuola sporche")
	att.ok(await _vai("D", "pt", 8.35, 11.3, 9.35, 11.3), "D torna allo scivolo")
	await att.foto("scivolo")
	att.ok(await _usa("cont:scivolo_pt", "Butta"), "D: E «Butta le lenzuola sporche nello scivolo»")
	att.ok(await att.finche(func() -> bool: return o.contenuto("scivolo_carrello_arrivo").size() >= 1, 3.0), "le lenzuola arrivano nel carrello di sotto")
	var leva: Vector3 = (o.nodo("piede_di_porco") as Node3D).global_position if o.has_method("nodo") and o.nodo("piede_di_porco") else Vector3.INF
	if leva != Vector3.INF:
		await att.guarda("D", leva.x, leva.z)
	else:
		await att.guarda("D", 8.75, 11.3)
	att.ok(await _usa("ogg:piede_di_porco", "Prendi"), "D riprende la leva")
	await att.guarda("D", 9.35, 11.3)
	att.ok(await _usa("cont:scivolo_pt", "Butta"), "D: E «Butta il piede di porco nello scivolo»")
	await att.premi("oggetto_successivo")
	att.ok(att.inv("D")["mano"] == "fermaporta", "Q: il fermaporta dalla tasca alla mano")
	att.ok(await _usa("cont:scivolo_pt", "Butta"), "D: E «Butta il fermaporta nello scivolo»")
	att.ok(await att.finche(func() -> bool: return o.contenuto("scivolo_carrello_arrivo").size() >= 3, 3.0), "leva e fermaporta arrivano nel carrello")
	att.ok(via.fatto(3), "passo 3: sul morbido, senza rumore")


# =====================================================================================================================
# Passo 4: A e B scendono nel sotterraneo, raccolgono dal carrello, la leva nell'essiccatoio
# =====================================================================================================================

func _fase_essiccatoio() -> void:
	var o: Node = Gioco.oggetti
	_passo(4, "AB")
	att.ok(await _vai("A", "s", 8.85, 9.55, 8.85, 11.15), "A scende nel sotterraneo, al carrello sotto lo scivolo")
	att.ok(await _usa("carrello:scivolo_carrello_arrivo", "Prendi"), "A: E sul carrello sotto lo scivolo")
	await att.rispondi(_indice_opzione(o.nome("piede_di_porco")))
	att.ok(att.inv("A")["mano"] == "piede_di_porco", "A ha la leva")
	att.ok(await _vai("A", "s", 6.0, 21.85, 6.0, 23.0), "A porta la leva all'essiccatoio, in lavanderia")
	att.ok(await _usa("cont:lavanderia_essiccatoio_3", "Apri"), "A apre l'essiccatoio")
	att.ok(await _usa("cont:lavanderia_essiccatoio_3", "Nascondi"), "A: E «Nascondi il piede di porco nell'essiccatoio»")
	att.ok(await _usa("cont:lavanderia_essiccatoio_3", "Chiudi"), "e lo richiude")
	att.ok(via.fatto(4), "passo 4")
	att.ok(await _vai("B", "s", 8.85, 9.55, 8.85, 11.15), "B scende nel sotterraneo, al carrello sotto lo scivolo")
	att.ok(await _usa("carrello:scivolo_carrello_arrivo", "Prendi"), "B: E sul carrello sotto lo scivolo")
	if not Gioco.interfaccia.contenuto()["scelta"].is_empty():
		await att.rispondi(_indice_opzione(o.nome("fermaporta")))
	att.ok(att.inv("B")["mano"] == "fermaporta", "B ha il fermaporta")
	await att.premi("oggetto_successivo")


# =====================================================================================================================
# Passi 5–8: l'acqua, il tecnico, le chiavi, la porta del generatore (A e B)
# =====================================================================================================================

func _tecnico_in(stanza: String) -> bool:
	var pe: Dictionary = att.persona("T1")
	return pe.get("visibile", false) and pe.get("piano") == "s" and String(Mondo.stanza("s", float(pe["x"]), float(pe["y"])).get("id", "")) == stanza


func _fase_tecnico() -> void:
	var o: Node = Gioco.oggetti
	# 5 · A chiude la saracinesca ed esce subito dal locale contatori (vietato: il tecnico che arriva non deve vederlo)
	_passo(5, "A")
	att.ok(await _vai("A", "s", 11.8, 1.35, 11.8, 0.3), "A va alla saracinesca, nel locale contatori")
	att.ok(await _usa("via1:saracinesca", "Chiudi"), "A: E (tenuto) «Chiudi la saracinesca»")
	att.ok(via.acqua_chiusa(), "l'acqua è chiusa")
	att.ok(await _vai("A", "s", 11.8, 9.0), "A esce nel corridoio di servizio")
	# B aspetta nel corridoio, accanto alla porta della centrale termica
	att.ok(await _vai("B", "s", 11.9, 7.0), "B va nel corridoio, vicino alla centrale termica")
	att.ok(await _aspetta(func() -> bool: return via.fatto(5), "10:30"), "passa un minuto: le caldaie in blocco, chiamano il tecnico")
	# 6 · il tecnico posa la borsa e va ai contatori: B entra in centrale e prende le chiavi
	_passo(6, "B")
	var ai_contatori := func() -> bool: return String(via.stato("tecnico", "")) == "contatori" and _tecnico_in("contatori")
	att.ok(await _aspetta(ai_contatori, "11:00"), "il tecnico è ai contatori (%s, alle %s)" % [via.stato("tecnico", ""), Sim.ora()])
	att.ok(o.posto("borsa_tecnico").get("a") == "terra" and Gioco.porte.aperta("s:0"), "la borsa è posata in centrale, che è aperta")
	await att.controlla("B")
	var t_b := Time.get_ticks_msec()
	att.ok(await _vai("B", "s", 9.3, 3.0, 9.3, 2.05), "B entra in centrale, alla borsa")
	att.ok(await _usa("cont:borsa_tecnico", "Prendi"), "B: E «Prendi le chiavi del tecnico» dalla borsa")
	att.ok(att.inv("B")["mano"] == "chiavi_tecnico", "B ha le chiavi")
	att.ok(await _vai("B", "s", 11.9, 7.5), "B esce dalla centrale")
	_nota_passo("B dentro la centrale per %.1f s veri; il tecnico intanto: %s" % [(Time.get_ticks_msec() - t_b) / 1000.0, via.stato("tecnico", "")])
	att.ok(via.fatto(6) and Gioco.giornata.in_corso(), "passo 6, nessun allarme")
	# 7/8 · A richiude l'acqua appena il tecnico è tornato in centrale: lui torna ai contatori, e intanto B va alla porta
	# del generatore
	_passo(7, "AB")
	await att.controlla("A")
	var in_centrale := func() -> bool: return String(via.stato("tecnico", "")) in ["caldaie", "borsa"] and _tecnico_in("centrale")
	att.ok(await _aspetta(in_centrale, "11:30", 2.0), "il tecnico ha riaperto l'acqua ed è tornato in centrale (%s)" % via.stato("tecnico", ""))
	att.ok(await _vai("A", "s", 11.8, 1.35, 11.8, 0.3), "A torna alla saracinesca")
	att.ok(await _usa("via1:saracinesca", "Chiudi"), "A richiude la saracinesca: il tecnico deve tornare ai contatori")
	att.ok(await _vai("A", "s", 11.8, 12.0), "A esce di nuovo nel corridoio")
	att.ok(await _vai("B", "s", 9.45, 35.2, 8.4, 35.2), "B va alla porta del gruppo elettrogeno, in fondo al corridoio")
	att.ok(await _usa("porta:s:7", "Apri"), "B: E apre la porta del gruppo elettrogeno con le chiavi")
	att.ok(await _usa("porta:s:7", "Blocca"), "B: F «Blocca con il fermaporta»")
	att.ok(Gioco.porte.fermaporta("s:7") == "fermaporta" and via.fatto(7), "passo 7: il fermaporta tiene aperta la porta")
	# 8 · B torna e rimette le chiavi quando il tecnico è ai contatori (se è di nuovo in centrale, A richiude l'acqua)
	_passo(8, "AB")
	att.ok(await _vai("B", "s", 11.9, 7.5), "B torna davanti alla centrale")
	att.nota("il tecnico adesso: %s (%s)" % [via.stato("tecnico", ""), "in centrale" if _tecnico_in("centrale") else ("ai contatori" if _tecnico_in("contatori") else "in giro")])
	if not ai_contatori.call():
		if String(via.stato("tecnico", "")) in ["caldaie", "borsa"]:
			await att.controlla("A")
			att.ok(await _vai("A", "s", 11.8, 1.35, 11.8, 0.3), "A torna ancora alla saracinesca")
			att.ok(await _usa("via1:saracinesca", "Chiudi"), "A richiude la saracinesca un'altra volta")
			att.ok(await _vai("A", "s", 11.8, 12.0), "A esce nel corridoio")
		await att.controlla("B")
		att.ok(await _aspetta(ai_contatori, "12:00", 2.0), "il tecnico è di nuovo ai contatori")
	await att.controlla("B")
	att.ok(await _vai("B", "s", 9.3, 3.0, 9.3, 2.05), "B rientra in centrale")
	att.ok(await _usa("cont:borsa_tecnico", "Rimetti"), "B: E «Rimetti le chiavi del tecnico nella borsa»")
	att.ok(await _vai("B", "s", 11.9, 12.0), "B esce dalla centrale")
	att.ok(await _aspetta(func() -> bool: return via.fatto(8), "12:30"), "passo 8: il tecnico riprende la borsa e se ne va")
	att.ok(Gioco.giornata.in_corso(), "nessun allarme")


# =====================================================================================================================
# Passi 9–10: il pugno, l'infermeria, il lassativo (C, D)
# =====================================================================================================================

func _fase_infermeria() -> void:
	_passo(9, "CD")
	att.ok(await _vai("D", "pt", 4.4, 4.1, 3.0, 4.1), "D va alle docce")
	att.ok(await _vai("C", "pt", 3.3, 4.1, 4.4, 4.1), "C va alle docce, davanti a D")
	att.ok(await _aspetta(func() -> bool: return att.nessuno_vede("C") and att.nessuno_vede("D") and _agenti_in("pt", [Rect2(0, 0, 13, 12)]).is_empty(), "11:00", 3.0),
		"nessuno guarda nelle docce")
	att.ok(await _usa("via1:pugno:D", "Stendi"), "C: F «Stendi D con un pugno», alle docce")
	att.ok(via.ferito() == "D" and via.steso("D"), "D è steso a terra")
	# C si allontana dal ferito e va a dirlo al primo agente che trova in sezione
	att.ok(await _vai("C", "pt", 12.0, 6.0), "C esce dalle docce")
	var agente := await _trova_agente(Rect2(10.6, 3.8, 32.0, 8.4), Rect2(), 300.0)
	att.ok(agente >= 0, "in sezione c'è un agente (%s)" % Sim.persona_id(agente).get("codice", ""))
	var detto := false
	for tentativo in 4:
		if not await piedi.raggiungi_persona("C", agente, "via1:agenti", 30.0):
			continue
		await att.premi("interagisci")
		if await att.finche(func() -> bool: return not Gioco.interfaccia.contenuto()["scelta"].is_empty(), 2.0):
			detto = await att.rispondi(1)
			break
	att.ok(detto and via.ferito_fase() == "detto", "C: E «Parla» con %s e dice che un detenuto è scivolato in doccia (%s)" % [Sim.persona_id(agente).get("codice", ""), via.ferito_fase()])
	await att.controlla("D")
	att.ok(await _aspetta(func() -> bool: return via.ferito_fase() == "lettino", "13:00", 4.0), "l'agente porta D in infermeria, sul lettino")
	att.ok(via.fatto(9), "passo 9")
	# 10 · il medico va a prendere il ghiaccio: D si alza, prende il lassativo, torna sul lettino
	_passo(10, "D")
	att.ok(await _aspetta(func() -> bool: return att.dove("M1").x > 50.2, "13:00", 3.0), "il medico va in degenza")
	var t_d := Time.get_ticks_msec()
	att.ok(await _usa("via1:se:D", "Alzati"), "D: E «Alzati»")
	att.ok(await _vai("D", "pt", 47.35, 21.08, 48.15, 21.08), "D corre al carrello dei farmaci")
	att.ok(await _usa("cont:infermeria_carrello_farmaci", "Prendi"), "D: E «Prendi il lassativo»")
	att.ok(att.inv("D")["mano"] == "lassativo", "D ha il lassativo")
	att.ok(await _vai("D", "pt", 45.35, 13.6, 44.55, 13.45), "D torna al lettino")
	att.ok(await _usa("via1:lettino", "Stenditi"), "D: E «Stenditi sul lettino»")
	_nota_passo("D in piedi per %.1f s veri (il medico in degenza)" % [(Time.get_ticks_msec() - t_d) / 1000.0])
	att.ok(via.steso("D"), "D è di nuovo steso")
	att.ok(await _aspetta(func() -> bool: return via.ferito_fase() != "lettino", "13:30", 3.0), "il medico torna e lo rimanda in sezione")
	att.ok(via.ferito_fase() == "dimesso" and Gioco.oggetti.ha("D", "lassativo") != "", "D è dimesso (%s) con il lassativo" % via.ferito_fase())
	att.ok(via.fatto(10), "passo 10")
	await att.premi("oggetto_successivo")


# =====================================================================================================================
# Passo 11: gli indizi (D, che è già nel corridoio dell'Ala C)
# =====================================================================================================================

func _fase_indizi() -> void:
	var t: Node = Gioco.taccuino
	_passo(11, "D")
	await att.controlla("D")
	att.ok(await _vai("D", "pt", 42.2, 33.0), "D scende per il corridoio dell'Ala C")
	att.ok(await _vai("D", "pt", 45.3, 35.7, 46.3, 35.7), "D va all'inferriata della portineria, davanti al cartello")
	att.ok(await _usa("via1:cartello_pausa", "Leggi"), "D legge il cartello della pausa")
	await att.chiudi_lettura()
	await att.guarda("D", 46.5, 35.2)
	if not via.in_portineria().is_empty():
		att.ok(await _usa("via1:portineria", "Parla"), "D parla con %s all'inferriata" % via.in_portineria().get("nome", ""))
	att.ok(t.e_scoperto("portiere_vegano"), "taccuino: il portiere è vegano e pranza alle 13")
	# un agente si lamenta del frigorifero (la pattuglia delle Ali C e D passa di qui)
	var agente := await _trova_agente(Rect2(13.0, 12.0, 33.0, 24.4), Rect2(13.0, 12.0, 28.0, 22.0), 400.0)
	var parlato := false
	if agente >= 0:
		for tentativo in 3:
			if await piedi.raggiungi_persona("D", agente, "via1:agenti", 30.0):
				await att.premi("interagisci")
				if await att.finche(func() -> bool: return t.e_scoperto("frigo_ristoro"), 2.0):
					parlato = true
					break
	att.ok(parlato and t.e_scoperto("frigo_ristoro"), "D parla con un agente (%s): il pranzo nel frigo della sala ristoro" % Sim.persona_id(agente).get("codice", ""))
	att.ok(via.fatto(11), "passo 11")


# =====================================================================================================================
# Passo 12: la dose nel tofu (D, al primo piano dalla scala del blocco celle e dai corridoi degli agenti)
# =====================================================================================================================

func _ronda_lontana() -> bool:
	for c in ["A11", "A9"]:
		var pe: Dictionary = att.persona(c)
		if pe.get("piano") == "p1" and Vector2(float(pe["x"]), float(pe["y"])).distance_to(Vector2(42.2, 26.0)) < 16.0:
			return false
	return true


func _ristoro_vuoto() -> bool:
	return _agenti_in("p1", [Rect2(43.4, 23.5, 10.6, 10.5)]).is_empty()


func _fase_dose() -> void:
	var o: Node = Gioco.oggetti
	_passo(12, "D")
	await att.controlla("D")
	att.ok(o.ha("D", "lassativo") != "", "D ha il lassativo")
	if att.g("D").pianta().y > 33.5:
		att.ok(await _vai("D", "pt", 42.2, 32.0), "D torna nel corridoio dell'Ala C")
	# la scala del blocco celle sale verso est: ci si arriva da ovest (da est si va a sbattere sotto la rampa)
	att.ok(await _vai("D", "pt", 40.2, 7.7), "D entra in sala comune dal nodo est")
	att.ok(await _cammina("D", [[34.2, 7.7]], true), "D va ai piedi della scala del blocco celle, a sud della rampa")
	att.ok(await _vai("D", "p1", 40.5, 4.4), "D sale con la scala del blocco celle, sul ballatoio")
	var ok: bool = await piedi.vai("D", "p1", 42.2, 24.0, true, Callable(), ["agente"])
	att.ok(ok, "D va per la bussola e il corridoio degli agenti fino alla sala ristoro (porte %s)" % [piedi.ultimo.get("porte", [])])
	await att.guarda("D", 43.4, 25.95)
	att.ok(await _aspetta(func() -> bool: return att.nessuno_vede("D") and _ronda_lontana() and _ristoro_vuoto(), "12:50", 3.0),
		"nessuno nel corridoio né nella sala ristoro (%s)" % [_agenti_in("p1", [Rect2(43.4, 23.5, 10.6, 10.5)])])
	var t_d := Time.get_ticks_msec()
	att.ok(await piedi.vai("D", "p1", 52.4, 24.9, true, Callable(), ["agente"]), "D entra nella sala ristoro")
	att.ok(await _vai("D", "p1", 53.1, 25.05, 53.1, 23.9), "D va al frigorifero")
	att.ok(await _usa("via1:frigo", "Apri"), "D apre il frigorifero")
	att.ok(await _usa("via1:frigo", "Metti la dose"), "D: E «Metti la dose in un pranzo»")
	var opzioni: Array = Gioco.interfaccia.contenuto()["scelta"].get("opzioni", [])
	await att.rispondi(maxi(opzioni.find(o.nome("pranzo_tofu")), 0))
	att.ok(String(via.stato("dose", "")) == "pranzo_tofu" and via.fatto(12), "passo 12: la dose è nel tofu")
	att.ok(await _usa("via1:frigo", "Chiudi"), "D richiude il frigorifero")
	att.ok(await piedi.vai("D", "p1", 42.2, 26.0, true, Callable(), ["agente"]), "D esce dalla sala ristoro")
	_nota_passo("D nella sala ristoro per %.1f s veri" % [(Time.get_ticks_msec() - t_d) / 1000.0])
	att.ok(Gioco.giornata.in_corso(), "nessuno l'ha visto")
	att.ok(await piedi.vai("D", "p1", 40.5, 4.4, true, Callable(), ["agente"]), "D torna al ballatoio")
	att.ok(await _vai("D", "pt", 30.0, 6.0), "e scende in sala comune")


# =====================================================================================================================
# Passo 13: la botola (A)
# =====================================================================================================================

func _fase_botola() -> void:
	_passo(13, "A")
	await att.controlla("A")
	att.ok(await _vai("A", "s", 6.0, 21.85, 6.0, 23.0), "A va all'essiccatoio")
	att.ok(await _usa("cont:lavanderia_essiccatoio_3", "Apri"), "A riapre l'essiccatoio")
	att.ok(await _usa("cont:lavanderia_essiccatoio_3", "Prendi"), "A riprende la leva")
	await _usa("cont:lavanderia_essiccatoio_3", "Chiudi")
	# lungo il corridoio la telecamera in fondo guarda verso nord (cono di 8°): A esce dalla lavanderia e tiene il muro
	# ovest
	att.ok(await _vai("A", "s", 10.95, 17.3), "A esce dalla lavanderia")
	att.ok(await _vai("A", "s", 10.98, 17.6), "A si mette contro il muro ovest del corridoio")
	att.ok(await _vai("A", "s", 10.98, 33.0), "A scende lungo il muro ovest del corridoio (il cono della telecamera in fondo è largo 8°)")
	att.ok(await _vai("A", "s", 11.75, 34.05, 11.75, 35.0), "A va al chiusino")
	att.ok(await _usa("via1:botola", "Fai leva"), "A: E (tenuto) «Fai leva con il piede di porco»")
	att.ok(String(via.stato("botola", "")) == "smossa", "il chiusino stride")
	var a5 := Sim.persona_da_codice("A5")
	att.ok(await att.finche(func() -> bool: return via.call("_in_ordine", a5, via.ET_ISOLAMENTO), 3.0), "l'agente dell'isolamento esce a vedere")
	att.ok(await _vai("A", "s", 9.2, 34.8), "A si nasconde dietro l'angolo")
	att.ok(await _aspetta(func() -> bool: return not via.call("_in_ordine", a5, via.ET_ISOLAMENTO), "14:00", 3.0), "l'agente torna al suo posto")
	att.ok(Gioco.giornata.in_corso() and Gioco.oggetti.ha("A", "piede_di_porco") != "", "non ha visto A (che ha ancora la leva)")
	att.ok(await _vai("A", "s", 11.75, 34.05, 11.75, 35.0), "A torna al chiusino")
	att.ok(await _usa("via1:botola", "Fai leva"), "A fa leva di nuovo")
	att.ok(via.fatto(13), "passo 13: il chiusino cede")
	# la leva resta nel locale del generatore, per dopo
	att.ok(await _vai("A", "s", 7.0, 35.0), "A entra nel locale del generatore")
	await att.premi("lascia")
	att.ok(Gioco.oggetti.posto("piede_di_porco").get("a") == "terra", "e ci posa la leva")


# =====================================================================================================================
# Passi 14–18: lo scivolo, i carrelli, il buio, il tecnico, il cunicolo, il portone
# =====================================================================================================================

func _fase_fuga() -> void:
	var mv: Node = Gioco.movimenti
	_passo(14, "ABCD")
	# C e D allo scivolo, uno alla volta (chi aspetta fermo davanti alla bocca la coprirebbe all'altro): prima le
	# lenzuola, poi ci si butta
	for p in ["C", "D"]:
		att.ok(await _vai(p, "pt", 7.65, 9.75, 7.65, 10.8), "%s va al carrello della biancheria" % p)
		att.ok(await _usa("carrello:biancheria_carrello_2", "Prendi"), "%s prende le lenzuola sporche dal carrello" % p)
		if not Gioco.interfaccia.contenuto()["scelta"].is_empty():
			await att.rispondi(0)
		att.ok(await _vai(p, "pt", 8.35, 11.3, 9.35, 11.3), "%s va allo scivolo" % p)
		att.ok(await _usa("cont:scivolo_pt", "Butta"), "%s butta le lenzuola nello scivolo" % p)
		await att.reale(0.5)
		att.ok(await _usa("via1:scivolo", "Buttati"), "%s: E «Buttati nello scivolo»" % p)
		att.ok(await att.finche(func() -> bool: return mv.nascosto(p), 6.0), "%s cade nel carrello sotto lo scivolo, nascosto" % p)
	att.ok(not via.call("_in_ordine", Sim.persona_da_codice("A5"), via.ET_ISOLAMENTO), "sul morbido: nessun rumore")
	# dal carrello d'arrivo ai carrelli della lavanderia, a piedi
	var nascondigli := {"C": "lavanderia_carrello_3", "D": "lavanderia_carrello_2"}
	var accosti := {"C": [7.0, 21.75], "D": [9.9, 21.75]}
	for p in ["C", "D"]:
		await att.controlla(p)
		att.ok(await _usa("carrello:scivolo_carrello_arrivo", "Esci"), "%s esce dal carrello" % p)
		att.ok(await _vai(p, "s", float(accosti[p][0]), float(accosti[p][1])), "%s cammina fino al carrello della lavanderia" % p)
		var ar: Node3D = Gioco.arredi().trova(nascondigli[p])
		await att.guarda(p, ar.global_position.x, ar.global_position.z)
		att.ok(await _usa("carrello:" + nascondigli[p], "Nasconditi"), "%s: F «Nasconditi nel carrello»" % p)
		att.ok(mv.nascosto(p), "%s è nascosto" % p)
	# A e B spingono i carrelli fino in fondo al corridoio
	var spinte := {
		"A": {"carrello": "lavanderia_carrello_3", "presa": [7.8, 22.75], "via": [[7.8, 18.6], [7.9, 17.7], [9.2, 17.7], [11.6, 17.7], [11.8, 20.0], [11.6, 31.0], [11.4, 33.2]]},
		"B": {"carrello": "lavanderia_carrello_2", "presa": [9.1, 22.75], "via": [{"indietro": [9.1, 23.35]}, [8.0, 22.6], [7.9, 19.0], [7.9, 18.6],
			[7.9, 17.7], [9.2, 17.7], [11.6, 17.7], [11.6, 20.0], [11.35, 22.0], [11.3, 28.5]]},
	}
	for p in ["A", "B"]:
		var s: Dictionary = spinte[p]
		att.ok(await _vai(p, "s", float(s["presa"][0]), float(s["presa"][1])), "%s va al carrello" % p)
		var ar: Node3D = Gioco.arredi().trova(s["carrello"])
		await att.guarda(p, ar.global_position.x, ar.global_position.z)
		att.ok(await _usa("carrello:" + s["carrello"], "Spingi"), "%s: E «Spingi il carrello»" % p)
		var t_s := Time.get_ticks_msec()
		att.ok(await att.spingi(p, s["via"]), "%s spinge il carrello lungo il corridoio" % p)
		_nota_passo("%s spinge il carrello per %.0f s veri" % [p, (Time.get_ticks_msec() - t_s) / 1000.0])
		att.ok(await _usa("carrello:" + s["carrello"], "Lascia"), "%s lascia il carrello" % p)
	await att.foto("carrelli")
	for p in ["C", "D"]:
		await att.controlla(p)
		att.ok(await _usa("carrello:" + nascondigli[p], "Esci", 2.0), "%s esce dal carrello" % p)
		att.ok(await _al_generatore(p, 6.0, 39.5 - ["C", "D"].find(p) * 1.0), "%s entra nel locale del generatore" % p)
	att.ok(via.fatto(14), "passo 14: C e D in fondo al corridoio senza farsi vedere")
	# 15 · prima la valvola (B), poi il quadro (A)
	_passo(15, "AB")
	att.ok(await _al_generatore("B", 4.15, 41.6, 3.0, 41.6), "B va alla valvola del gasolio")
	att.ok(await _usa("via1:valvola", "Chiudi"), "B: E (tenuto) «Chiudi la valvola»")
	att.ok(await _al_generatore("A", 1.35, 35.9, 0.3, 35.9), "A va al quadro di scambio")
	att.ok(await _usa("via1:quadro", "Sposta"), "A: E (tenuto) «Sposta il quadro sul generatore»")
	att.ok(Rete.leggi_stato("buio", false) == true and via.fatto(15), "passo 15: buio")
	await att.foto("buio")
	# 16 (prima parte) · A riprende la leva e si mette accanto alla porta, dentro
	_passo(16, "A")
	var leva: Dictionary = Gioco.oggetti.posto("piede_di_porco")
	var pl := Mondo.a_pianta(leva.get("pos", Mondo.a_mondo("s", 7.0, 35.0, 0.0)))
	att.ok(await _vai("A", "s", pl.x - 0.7, pl.y, pl.x, pl.y), "A va a riprendere la leva")
	att.ok(await _usa("ogg:piede_di_porco", "Prendi"), "A riprende la leva")
	att.ok(await _vai("A", "s", 7.2, 34.6, 9.0, 35.2), "A si mette accanto alla porta, dentro")
	# 17 (prima parte) · C e D sollevano la botola (C tiene premuto, D accanto) e scendono nel pozzo
	_passo(17, "CD")
	att.ok(await _al_chiusino("D", 11.2, 34.3), "D va accanto al chiusino")
	att.ok(await _al_chiusino("C", 11.75, 34.1), "C va al chiusino")
	att.ok(await _usa("via1:botola_forzata", "Solleva"), "C tiene premuto «Solleva il chiusino (in due)», D (libero) accanto fa da secondo")
	att.ok(Gioco.porte.aperta("s:botola"), "la botola è aperta")
	for p in ["C", "D"]:
		await _giu(p)
	# 16 · il tecnico scende: A lo colpisce sulla porta
	await att.controlla("A")
	await att.guarda("A", 9.0, 35.2)
	att.ok(await _aspetta(func() -> bool: return String(via.stato("tecnico", "")) == "generatore", "14:45", 4.0), "il tecnico scende")
	att.ok(await att.fino_alle("14:45", 1.0, func() -> bool:
		return att.persona("T1").get("piano") == "s" and att.dove("T1").distance_to(att.g("A").pianta()) < 1.9), "il tecnico entra dalla porta")
	await att.guarda("A", att.dove("T1").x, att.dove("T1").y)
	att.ok(await _usa("via1:colpisci@", "Colpisci", 1.0), "A: E «Colpisci con il piede di porco»")
	att.ok(via.fatto(16) and Gioco.giornata.in_corso(), "passo 16: il tecnico è steso, nessun allarme")
	# 17 · tutti in fondo al cunicolo
	_passo(17, "ABCD")
	for p in ["C", "D"]:
		await att.controlla(p)
		att.ok(await _cammina(p, [[47.6 - ["C", "D", "B", "A"].find(p) * 0.8, 35.0]], true), "%s percorre il cunicolo" % p)
	for p in ["B", "A"]:
		att.ok(await _al_chiusino(p, 11.75, 34.05), "%s va al chiusino" % p)
		await _giu(p)
		att.ok(await _cammina(p, [[47.6 - ["C", "D", "B", "A"].find(p) * 0.8, 35.0]], true), "%s percorre il cunicolo" % p)
	att.nota("tutti in fondo al cunicolo alle %s" % Sim.ora())
	# Chi gioca da solo ha mezz'ora di gioco (90 s veri) per far uscire quattro personaggi: li porta tutti in cima alla
	# scala a pioli della portineria prima delle 14:30, sotto la botola chiusa (sulla scala ci stanno anche in quattro,
	# e chi nessuno controlla resta lì). Così dopo ognuno deve solo uscire.
	for p in ["C", "D", "B", "A"]:
		await att.controlla(p)
		att.ok(await _cammina(p, [[48.1, 35.0]], true), "%s va sotto la botola della portineria" % p)
		await att.guarda(p, 48.7, 35.0)
		att.ok(await _usa("scala:botola_portineria:basso", "Sali", 2.0), "%s: E «Sali la scala a pioli»" % p)
		await att.pioli(p, true, 15.0, func() -> bool: return att.g(p).global_position.y > -2.2)
		att.nota("%s aspetta in cima alla scala, sotto la botola (quota %.2f)" % [p, att.g(p).global_position.y])
	att.ok(await att.fino_alle("14:31", 4.0), "si aspettano le 14:30 sotto la botola")
	att.ok(String(via.stato("portiere", "")) == "bagno", "il lassativo fa effetto: il portiere corre in bagno")
	att.ok(await att.fino_alle("14:45", 2.0, func() -> bool: return via.in_portineria().is_empty()), "la portineria è vuota (alle %s)" % Sim.ora())
	# La portineria è anche un passaggio degli agenti (dalla scala S3 e dall'atrio alla matricola e all'Ala C): verso le
	# 14:30 ci passa la ronda A13 che torna dalla pausa (14:00–14:20). In una corsa C è uscito alle 14:32 a due metri da
	# lei: perquisizione, poi allarme. Da sotto la botola non si vede niente (e il gioco non ha suoni): chi gioca può
	# solo aspettare qualche minuto. Qui si aspetta che nessun agente sia a meno di 10 m dalla botola, dalle 14:36.
	att.ok(await att.fino_alle("14:50", 2.0, func() -> bool:
		return fmod(Sim.minuto(), 1440.0) >= 14 * 60 + 36 and via.in_portineria().is_empty() \
			and _agenti_in("pt", [Rect2(38.7, 25.0, 20.0, 20.0)], ["A4", "T1"]).is_empty()), "nessun agente vicino alla portineria (alle %s, %s)" % [Sim.ora(), _agenti_in("pt", [Rect2(38.7, 25.0, 20.0, 20.0)], ["A4", "T1"])])
	_passo(18, "ABCD")
	var t_fuori := Time.get_ticks_msec()
	var ora_fuori := Sim.ora()
	for p in ["C", "D", "B", "A"]:
		await att.controlla(p)
		if not Gioco.porte.aperta("pt:botola"):
			att.ok(await _usa("porta:pt:botola", "Apri", 3.0), "%s apre la botola della portineria da sotto" % p)
			att.ok(via.fatto(17) and Gioco.giornata.in_corso(), "passo 17: nessuno in portineria")
		att.ok(await att.pioli(p, true, 20.0), "%s sale in portineria" % p)
		att.ok(att.g(p).piano() == "pt", "%s è al piano terra" % p)
		att.ok(await _cammina(p, [[48.6, 37.6]], true), "%s va alla porta dell'atrio" % p)
		await att.guarda(p, 48.65, 38.6)
		if not Gioco.porte.aperta("pt:95"):
			att.ok(await _usa("porta:pt:95", "Apri"), "%s apre a mano la porta dell'atrio" % p)
		att.ok(await _cammina(p, [[48.65, 39.4], [50.0, 43.0]], true), "%s attraversa l'atrio" % p)
		await att.guarda(p, 50.0, 44.0)
		if not Gioco.porte.aperta("pt:17"):
			att.ok(await _usa("porta:pt:17", "Apri"), "%s apre a mano il portone" % p)
		att.ok(await _cammina(p, [[50.0, 45.6]], true, 0.3, func() -> bool: return Gioco.giornata.e_fuori(p) or Gioco.giornata.fase() == Gioco.giornata.FASE_VITTORIA),
			"%s esce sulla strada" % p)
		att.nota("%s è fuori alle %s" % [p, Sim.ora()])
	att.ok(await att.finche(func() -> bool: return Gioco.giornata.fase() == Gioco.giornata.FASE_VITTORIA, 3.0), "VITTORIA: tutti e quattro sulla strada")
	_nota_passo("dalla portineria vuota (%s) alla vittoria (%s): %.0f s veri" % [ora_fuori, Sim.ora(), (Time.get_ticks_msec() - t_fuori) / 1000.0])
	att.ok(via.fatto(18), "passo 18")
	await att.foto("vittoria")


## In fondo al corridoio di servizio stanno i carrelli lasciati da A e B (la griglia della simulazione non li conosce)
## e il chiusino (aperto è un buco): dal corridoio al locale del generatore si passa lungo il muro est, dietro i
## carrelli, e a sud del chiusino; poi dentro per la porta tenuta dal fermaporta, fino al punto.
func _al_generatore(p: String, x: float, y: float, gx: float = NAN, gy: float = NAN) -> bool:
	if Gioco.mio() != p:
		await att.controlla(p)
	var q: Vector2 = att.g(p).pianta()
	var punti := []
	if q.x > 10.6 and q.y < 34.0:
		punti += [[12.35, q.y], [12.35, 35.9]]
	if q.x > 8.4:
		punti += [[10.85, 35.9], [9.6, 35.3], [7.6, 35.2]]
	if not punti.is_empty() and not await _cammina(p, punti, true):
		return false
	return await _vai(p, "s", x, y, gx, gy)


## Dal locale del generatore (o dal pianerottolo) al chiusino, dal lato nord del buco, girati verso il chiusino.
func _al_chiusino(p: String, x: float, y: float) -> bool:
	if Gioco.mio() != p:
		await att.controlla(p)
	var punti := []
	if att.g(p).pianta().x < 8.4:
		punti += [[7.6, 35.2], [9.6, 35.2]]
	punti += [[10.6, 34.2], [x, y]]
	var ok: bool = await _cammina(p, punti, true)
	await att.guarda(p, 11.75, 35.0)
	return ok


## Il personaggio (accanto al chiusino aperto) scende la scala a pioli fino al cunicolo (se non c'è già caduto).
func _giu(p: String) -> void:
	await att.controlla(p)
	if att.g(p).global_position.y < -4.5:
		att.nota("%s è già in fondo al pozzo (camminando sul chiusino aperto ci si cade dentro)" % p)
	else:
		await att.guarda(p, 11.75, 35.0)
		att.ok(await _usa("scala:botola_cunicolo:alto", "Scendi", 2.0), "%s: E «Scendi la scala a pioli»" % p)
		att.ok(await att.pioli(p, false, 15.0), "%s scende nel cunicolo" % p)
	att.ok(att.g(p).global_position.y < -5.0, "%s è nel cunicolo (quota %.2f)" % [p, att.g(p).global_position.y])
	att.ok(await _cammina(p, [[12.3, 35.0], [13.6 + ["C", "D", "B", "A"].find(p) * 0.9, 35.0]]), "%s si sposta dal fondo del pozzo" % p)
