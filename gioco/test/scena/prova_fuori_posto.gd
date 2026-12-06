extends Node
## Prova degli oggetti fuori posto (REGOLE.md, «Oggetti», «Le cose di tutti i giorni», «Il rimprovero»), nella partita
## intera aperta da sola (server locale, A). Un agente messo apposta guarda A (Gioco.sguardo.filtro_osservatori: le
## ronde vere non contano); la via 1 si toglie (qui conta solo la regola degli oggetti).
##  1. per OGNI tipo del catalogo che ha un posto (Gioco.oggetti.ha_posto: gli oggetti di scena e gli oggetti della via
##     con «dove»): in mano dentro la sua zona → niente; in mano fuori, davanti a un agente → rimprovero entro
##     SECONDI_MASSIMI, con il perché sull'indicatore, A in cella, l'oggetto di nuovo al suo posto (o sparito, se non ne
##     ha uno); in tasca (i piccoli) → niente (i grandi in tasca non entrano); fuori ma alle spalle dell'agente → niente.
##     I tipi «ovunque» non sono mai un'infrazione.
##  2. un tipo aggiunto al volo con «scena»: { lecito: true, dove: "officina" } (come gli attrezzi nuovi dell'officina):
##     la stessa regola, con la frase degli attrezzi
##  3. nascosto sotto gli occhi: visto con il fermaporta in mano, metterlo in tasca non basta; visto con il piede di
##     porco, posarlo lì non basta; quando l'indicatore si è svuotato, in tasca va bene
##  4. il piede di porco lasciato per terra in corridoio: un agente lo vede e torna sul pannello dell'officina
## Uso: strumenti/prova.sh res://test/scena/prova_fuori_posto.tscn [-- --solo 1,3]

const SECONDI_MASSIMI := 3.0        # l'indicatore si riempie in 1,2 s: con il margine per una macchina carica
const SECONDI_NIENTE := 2.5         # per dire «niente»: più del doppio di quanto basta per riempire l'indicatore

var errori: PackedStringArray = []
var registro := Registro.new()
var partita: Node
var S: Node
var O: Node
var SC: Node
var rimproveri: Array = []      # [personaggio, agente, motivo]
var richiami: Array = []
var _agenti: Array = []
var _motivi_visti: Array = []   # i perché letti sull'indicatore durante il rimprovero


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


func ok(cond: bool, cosa: String) -> bool:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)
	return cond


func aspetta(secondi: float) -> void:
	await get_tree().create_timer(secondi).timeout


func finche(cond: Callable, secondi: float) -> bool:
	var fine := Time.get_ticks_msec() + int(secondi * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > fine:
			return false
		await get_tree().process_frame
	return true


func metti(p: String, piano: String, x: float, y: float, dir: float) -> void:
	var g := Gioco.giocatore(p)
	g.teletrasporta(Mondo.a_mondo(piano, x, y, 0.02), Mondo.rot_y(dir))
	await aspetta(0.3)


func fase(p: String) -> String:
	return String(S.indicatore(p)["fase"])


func in_cella(p: String) -> bool:
	var q: Array = SC.dati["cella"]["posti"][p]
	var g := Gioco.giocatore(p)
	return g.piano() == "pt" and g.pianta().distance_to(Vector2(float(q[0]), float(q[1]))) < 0.4


## Un agente fermo in un punto, girato verso `gradi`; lui solo vede.
func agente(piano: String, x: float, y: float, gradi: float) -> int:
	var id: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Ag. Prova", "piano": piano, "x": x, "y": y, "dir": gradi})
	await finche(func() -> bool: return not Sim.persona_id(id).is_empty() and Sim.persona_id(id).get("visibile", false), 3.0)
	_agenti.append(id)
	S.filtro_osservatori = func(o: Dictionary) -> bool: return o["tipo"] != "telecamera" and int(o["id"]) == id
	return id


func via_agenti() -> void:
	S.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	for id in _agenti:
		Sim.togli_persona(id)
	_agenti.clear()
	await aspetta(0.2)


## Niente tregua lasciata da un rimprovero di prima, indicatore vuoto.
func da_capo() -> void:
	await via_agenti()
	await finche(func() -> bool: return fase("A") == "", 8.0)
	if S._stato.has("A"):
		S._stato["A"]["tregua"] = 0.0
		S._stato["A"]["livello"] = 0.0
		S._stato["A"]["visto_con"] = {}


## Mani e tasche di A vuote: gli oggetti della mattina tornano al loro posto, gli altri spariscono.
func svuota() -> void:
	var d: Dictionary = O.di("A")
	for id in [d["mano"]] + d["tasche"]:
		if id == "":
			continue
		if O.origine(id).is_empty():
			O.togli(id)
		else:
			O.rimetti(id)
	await aspetta(0.15)


## Un oggetto di quel tipo in mano ad A: quello della mattina, se c'è (con la sua origine: deve tornarci), se no nuovo.
func dai(tipo: String) -> String:
	await svuota()
	var esistenti: Array = O.di_tipo(tipo).filter(func(x: String) -> bool: return not O.origine(x).is_empty() and O.chi_ha(x) == "")
	if not esistenti.is_empty():
		O.sposta(esistenti[0], {"a": "mano", "chi": "A"}, "")
	else:
		O.crea_addosso("A", tipo)
	await aspetta(0.1)
	return O.in_mano("A")


## Un punto dentro una stanza della zona (il centro della prima stanza che lo contiene davvero): [piano, x, y] o [].
func punto_in_zona(zona: String) -> Array:
	var gruppi: Dictionary = SC.dati.get("zone", {}).get(zona, {})
	for piano in ["pt", "p1", "s"]:
		for id in gruppi.get(piano, []):
			var cerca := "C4" if id == "celle" else String(id)
			for s in Mondo.pianta(piano).get("stanze", []):
				if s["id"] != cerca:
					continue
				var r: Array = s["r"]
				for f in [Vector2(0.5, 0.5), Vector2(0.3, 0.5), Vector2(0.7, 0.5), Vector2(0.5, 0.3), Vector2(0.5, 0.7)]:
					var x: float = lerpf(float(r[0]), float(r[2]), f.x)
					var y: float = lerpf(float(r[1]), float(r[3]), f.y)
					if String(Gioco.zone.stanza_di(piano, x, y).get("id", "")) == cerca and SC.zona_ok(zona, piano, x, y):
						return [piano, x, y]
	return []


## Dove provare «fuori dalla zona»: un luogo permesso ad A, fuori dalla zona del tipo. [piano, x, y, dir di A,
## agente x, agente y, dir agente] (l'agente a 3,5 m, girato verso A).
const FUORI := [
	["pt", 11.8, 22.0, 270.0, 11.8, 18.5, 90.0],      # corridoio dell'Ala B
	["s", 11.8, 22.0, 270.0, 11.8, 18.5, 90.0],       # corridoio di servizio
	["pt", 25.0, 6.5, 180.0, 21.5, 6.5, 0.0],         # sala comune
]


func punto_fuori(zona: String) -> Array:
	for f in FUORI:
		if not SC.zona_ok(zona, f[0], f[1], f[2]) and Gioco.zone.classe("A", f[0], f[1], f[2]) == Gioco.zone.PERMESSO:
			return f
	return []


func _ready() -> void:
	OS.add_logger(registro)
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await aspetta(1.0)
	S = Gioco.sguardo
	O = Gioco.oggetti
	SC = Gioco.scena
	if Gioco.via1:
		Gioco.via1.queue_free()
	S.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	SC.rimproverato.connect(func(p: String, ag: int, m: String) -> void: rimproveri.append([p, ag, m]))
	Gioco.richiamo.connect(func(p: String, ag: int, m: String) -> void: richiami.append([p, ag, m]))
	Rete.chiedi_personaggio("A")
	await aspetta(0.3)
	var a := OS.get_cmdline_user_args()
	var scelte := a[a.find("--solo") + 1].split(",") if a.has("--solo") and a.find("--solo") + 1 < a.size() else PackedStringArray()
	var prove := [_ogni_tipo, _tipo_al_volo, _nascosto_sotto_gli_occhi, _abbandonato]
	for i in prove.size():
		if scelte.is_empty() or str(i + 1) in scelte:
			await prove[i].call()
			await da_capo()
			await svuota()
	ok(richiami.is_empty(), "nessun richiamo in tutta la prova (%s)" % [richiami])
	for e in registro.errori:
		errori.append("errore durante la prova: " + e)
	print("\nTUTTO A POSTO" if errori.is_empty() else "\nPROBLEMI:\n - " + "\n - ".join(errori))
	Sim.ferma()
	get_tree().quit(0 if errori.is_empty() else 1)


# =====================================================================================================================

## Tutta la prova di un tipo (vedi la testata, punto 1). Restituisce i secondi al rimprovero (-1 se non c'è stato).
func prova_tipo(tipo: String) -> float:
	var zona: String = O.zona(tipo)
	var nome: String = O.con_articolo(tipo)
	print("\n  — %s (zona «%s»%s%s)" % [tipo, zona, "" if O.lecito(tipo) else ", non si tocca", ", grande" if O.grande(tipo) else ", piccolo"])
	# dentro la zona: niente
	if O.lecito(tipo) and zona != "nessuna":
		var dentro := punto_in_zona(zona) if zona != "ovunque" else ["pt", 11.8, 22.0]
		if ok(not dentro.is_empty(), "%s: c'è un punto nella zona «%s» (%s)" % [tipo, zona, dentro]):
			var id := await dai(tipo)
			await metti("A", dentro[0], dentro[1], dentro[2], 0.0)
			var inf: Dictionary = SC.infrazione_in_mano("A", id, dentro[0], Gioco.giocatore("A").pianta())
			ok(id != "" and inf.is_empty(), "%s in mano in %s:%s: niente (%s)" % [tipo, dentro[0], Gioco.zone.stanza_di(dentro[0], dentro[1], dentro[2]).get("id", "?"), inf])
	if zona == "ovunque" and O.lecito(tipo):
		for f in FUORI:
			var id := await dai(tipo)
			ok(SC.infrazione_in_mano("A", id, f[0], Vector2(f[1], f[2])).is_empty(), "%s in %s (%.1f, %.1f): mai un'infrazione" % [tipo, f[0], f[1], f[2]])
		return -1.0
	var f := punto_fuori(zona)
	if not ok(not f.is_empty(), "%s: c'è un luogo permesso ad A fuori dalla zona" % tipo):
		return -1.0
	# fuori, davanti a un agente: rimprovero
	var id := await dai(tipo)
	var origine: Dictionary = O.origine(id)
	await metti("A", f[0], f[1], f[2], f[3])
	var inf: Dictionary = SC.infrazione("A")
	ok(inf.get("in_mano", false) and inf.get("oggetto", "") == id and String(inf.get("frase", "")) != "" and String(inf.get("motivo", "")).to_lower().contains(nome.to_lower()),
		"%s in mano in %s: infrazione «%s» / «%s»" % [tipo, f[0], inf.get("motivo", ""), inf.get("frase", "")])
	var n := rimproveri.size()
	var t0 := Time.get_ticks_msec()
	await agente(f[0], f[4], f[5], f[6])
	var preso := await finche(func() -> bool: return fase("A") == "rimprovero", SECONDI_MASSIMI)
	var secondi := (Time.get_ticks_msec() - t0) / 1000.0
	ok(preso and rimproveri.size() == n + 1, "%s davanti all'agente: rimprovero dopo %.1f s" % [tipo, secondi])
	if preso:
		var m := String(S.indicatore("A")["motivo"])
		_motivi_visti.append(m)
		ok(m.to_lower().contains(nome.to_lower()), "durante il rimprovero l'indicatore dice perché: «%s»" % m)
		ok(await finche(func() -> bool: return fase("A") == "" and in_cella("A"), 8.0), "A è nella sua cella")
		ok(O.in_mano("A") == "" and (not O.esiste(id) or O.chi_ha(id) == ""), "%s non ce l'ha più (%s)" % [tipo, O.di("A")])
		if not origine.is_empty():
			ok(O.esiste(id) and SC.a_posto(id), "%s è tornato al suo posto (%s)" % [tipo, O.posto(id) if O.esiste(id) else "sparito"])
	await da_capo()
	# in tasca
	id = await dai(tipo)
	if O.grande(tipo):
		var r: String = O.scorri("A")
		ok(r != "" and O.in_mano("A") == id, "%s non entra in tasca («%s»)" % [tipo, r])
	else:
		O.scorri("A")
		await aspetta(0.1)
		ok(O.in_mano("A") == "" and id in O.di("A")["tasche"], "Q: %s va in tasca" % tipo)
		await metti("A", f[0], f[1], f[2], f[3])
		await agente(f[0], f[4], f[5], f[6])
		n = rimproveri.size()
		await aspetta(SECONDI_NIENTE)
		ok(rimproveri.size() == n and S.indicatore("A")["livello"] == 0.0, "%s in tasca davanti all'agente: niente" % tipo)
		await da_capo()
		id = await dai(tipo)
	# fuori, alle spalle dell'agente
	await metti("A", f[0], f[1], f[2], f[3])
	await agente(f[0], f[4], f[5], f[6] + 180.0)
	n = rimproveri.size()
	await aspetta(SECONDI_NIENTE)
	ok(rimproveri.size() == n and S.indicatore("A")["livello"] == 0.0, "%s alle spalle dell'agente: niente" % tipo)
	await da_capo()
	await svuota()
	return secondi if preso else -1.0


func _ogni_tipo() -> void:
	print("\n1. ogni tipo con un posto: dentro niente, fuori fermato, in tasca niente, non visto niente")
	var tipi: Array = O.tipi.keys().filter(func(t: String) -> bool: return O.ha_posto(t) and O.prendibile(t))
	tipi.sort()
	for t in ["piede_di_porco", "chiavi_tecnico", "lassativo", "fermaporta", "lenzuola_sporche", "asciugamano", "vassoio", "cesta", "mocio", "libro"]:
		ok(t in tipi, "%s ha un posto" % t)
	var tempi := {}
	for t in tipi:
		tempi[t] = await prova_tipo(t)
	print("  secondi al rimprovero: %s" % [tempi])


func _tipo_al_volo() -> void:
	print("\n2. un tipo nuovo aggiunto al volo, con «scena»: { lecito: true, dove: \"officina\" }")
	O.tipi["attrezzo_di_prova"] = {"nome": "Chiave inglese", "con_articolo": "la chiave inglese", "descrizione": "Prova.",
		"modello": "L19-piede-di-porco", "nodo": "L19_PiedeDiPorco", "grande": true, "rubato": false,
		"presa": {"pos": [0.0, -0.12, 0.0], "rot": [0, 0, 90]}, "a_terra": {"alza": 0.018, "rot": [0, 0, 0]},
		"scena": {"lecito": true, "dove": "officina"}}
	ok(O.ha_posto("attrezzo_di_prova") and O.zona("attrezzo_di_prova") == "officina", "ha un posto: l'officina")
	var id := await dai("attrezzo_di_prova")
	await metti("A", "pt", 20.0, 40.0, 0.0)
	ok(SC.infrazione_in_mano("A", id, "pt", Gioco.giocatore("A").pianta()).is_empty(), "in officina: niente")
	await metti("A", "pt", 11.8, 22.0, 270.0)
	ok(String(SC.infrazione("A").get("frase", "")).contains("dove credi di andare"), "in corridoio, la frase degli attrezzi: «%s»" % SC.infrazione("A").get("frase", ""))
	await svuota()
	ok(await prova_tipo("attrezzo_di_prova") > 0.0, "la stessa regola di tutti gli altri")
	O.tipi.erase("attrezzo_di_prova")


func _nascosto_sotto_gli_occhi() -> void:
	print("\n3. nascosto sotto gli occhi")
	# il fermaporta in mano nel corridoio di servizio, davanti a un agente: a metà indicatore in tasca
	var id := await dai("fermaporta")
	await metti("A", "s", 11.8, 22.0, 270.0)
	var n := rimproveri.size()
	await agente("s", 11.8, 18.5, 90.0)
	await finche(func() -> bool: return S.indicatore("A")["livello"] >= 0.4, 2.0)
	O.scorri("A")
	await aspetta(0.1)
	ok(O.in_mano("A") == "" and id in O.di("A")["tasche"], "a metà indicatore (%.2f) il fermaporta va in tasca" % S.indicatore("A")["livello"])
	ok(String(SC.infrazione("A").get("motivo", "")) == "", "per le regole della mano adesso non c'è niente")
	ok(await finche(func() -> bool: return fase("A") == "rimprovero", SECONDI_MASSIMI), "ma l'agente l'ha visto: rimprovero lo stesso")
	ok(rimproveri.size() == n + 1 and String(rimproveri[-1][2]).contains("tasca"), "il perché: «%s»" % [rimproveri[-1][2] if rimproveri.size() > n else ""])
	ok(await finche(func() -> bool: return fase("A") == "" and in_cella("A"), 8.0), "A in cella")
	ok(O.chi_ha(id) == "" and SC.a_posto(id), "il fermaporta è tornato alla porta del cortile (%s)" % [O.posto(id)])
	await da_capo()
	# il piede di porco: posato lì sotto gli occhi dell'agente
	id = await dai("piede_di_porco")
	await metti("A", "pt", 11.8, 22.0, 270.0)
	n = rimproveri.size()
	await agente("pt", 11.8, 18.5, 90.0)
	await finche(func() -> bool: return S.indicatore("A")["livello"] >= 0.4, 2.0)
	O.lascia("A")
	await aspetta(0.1)
	ok(O.posto(id).get("a", "") == "terra", "a metà indicatore A posa il piede di porco")
	ok(await finche(func() -> bool: return fase("A") == "rimprovero", SECONDI_MASSIMI), "rimprovero lo stesso")
	ok(rimproveri.size() == n + 1 and String(rimproveri[-1][2]).contains("posato"), "il perché: «%s»" % [rimproveri[-1][2] if rimproveri.size() > n else ""])
	ok(await finche(func() -> bool: return fase("A") == "" and in_cella("A"), 8.0), "A in cella")
	ok(O.posto(id).get("in", "") == "officina_pannello", "il piede di porco è sul pannello dell'officina (%s)" % [O.posto(id)])
	await da_capo()
	# visto un attimo, poi più niente: quando l'indicatore si è svuotato, in tasca va bene
	id = await dai("fermaporta")
	await metti("A", "s", 11.8, 22.0, 270.0)
	n = rimproveri.size()
	await agente("s", 11.8, 18.5, 90.0)
	await finche(func() -> bool: return S.indicatore("A")["livello"] >= 0.3, 2.0)
	var ag: int = _agenti[-1]
	S.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	ok(await finche(func() -> bool: return S.indicatore("A")["livello"] == 0.0, 4.0), "l'agente non guarda più: l'indicatore si svuota")
	O.scorri("A")
	S.filtro_osservatori = func(o: Dictionary) -> bool: return o["tipo"] != "telecamera" and int(o["id"]) == ag
	await aspetta(SECONDI_NIENTE)
	ok(rimproveri.size() == n and fase("A") == "", "il fermaporta in tasca, l'agente guarda di nuovo: niente")


func _abbandonato() -> void:
	print("\n4. il piede di porco lasciato per terra in corridoio")
	var id := await dai("piede_di_porco")
	await metti("A", "pt", 11.8, 24.0, 90.0)
	O.lascia("A")
	await aspetta(0.2)
	ok(O.posto(id).get("a", "") == "terra" and SC.fuori_posto(id) == "fuori_posto", "per terra in corridoio è fuori posto (%s)" % SC.fuori_posto(id))
	await metti("A", "pt", 25.0, 6.5, 0.0)
	await agente("pt", 11.8, 20.0, 90.0)
	ok(await finche(func() -> bool: return O.posto(id).get("in", "") == "officina_pannello", 4.0), "un agente lo vede: torna sul pannello dell'officina")
	ok(rimproveri.is_empty() or rimproveri[-1][0] != "A" or fase("A") == "", "A, lontano, non è rimproverato")
