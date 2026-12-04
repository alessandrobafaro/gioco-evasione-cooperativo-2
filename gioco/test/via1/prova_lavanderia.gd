extends Node
## I due colleghi di A e B in lavanderia (src/sim/variante.gd, punto 7) nella partita vera, in un processo solo:
##   1. nelle ore di lavoro ci sono tutti e due, con il ruolo di addetti, e fanno il bucato dai posti del ciclo
##      (scivolo, lavatrici, essiccatoi, tavolo, carrello della biancheria pulita) con in mano quello che serve: il
##      sacco in spalla, la cesta con le lenzuola, il ferro da stiro, la pila di lenzuola; da fermi non stanno mai
##      uno addosso all'altro (ai tavoli hanno due posti separati);
##   2. dove stanno per la mattina e il pomeriggio, e quanto si fermano vicino ai posti di A e B nella via (i carrelli 2
##      e 3 e la loro strada fino alla porta, il carrello d'arrivo dello scivolo, l'essiccatoio della leva, la bacheca
##      con il foglio dei guasti, la scala S4): i numeri, e nessuno che si fermi sulla strada dei carrelli, davanti alla
##      bacheca o sulla scala;
##   3. con loro al lavoro le azioni di A restano quelle: a tiro c'è il carrello, l'essiccatoio, il foglio dei guasti
##      anche con un collega accanto (i detenuti non hanno interazioni lì e i loro corpi non hanno collisioni), e A spinge
##      il carrello 3 dalla lavanderia al corridoio di servizio come nel passo 14;
##   4. non cambiano chi vede che cosa: per lo sguardo i detenuti non sono osservatori;
##   5. le fotografie della lavanderia durante il turno (con lo schermo).
## Uso:  strumenti/prova.sh res://test/via1/prova_lavanderia.tscn
##       strumenti/foto.sh  res://test/via1/prova_lavanderia.tscn -- --solo-foto   (solo le foto/lavanderia_*.png:
##       la simulazione riparte a metà turno, mattina e pomeriggio; la giornata intera con il disegno via software
##       durerebbe più di un'ora)

const Attrezzi := preload("res://test/via1/attrezzi.gd")

## Che cosa hanno in mano, passo per passo, mentre lo fanno (dati/oggetti_in_mano.json, «passi» → «lavanderia»).
const IN_MANO := {
	"prende un sacco di biancheria sporca": "sacco_spalla",
	"carica la lavatrice": "carica_lavatrice",
	"sposta il bucato nell’essiccatoio": "carica_lavatrice",
	"piega e stira": "stira",
	"stira le divise": "stira",
	"mette la biancheria pulita sul carrello": "pila_lenzuola_avanti",
}
## Passi che fanno solo quando lo scivolo è vuoto: nella giornata può non capitare (se capita, l'oggetto si controlla).
const SE_CAPITA := ["stira le divise"]

## I posti di A e B nella via (pianta del sotterraneo): punti e spezzate. Un collega fermo a meno di `d` metri conta.
const POSTI := {
	"strada dei carrelli 2 e 3 (passo 14)": {"d": 0.7, "linee": [
		[[7.8, 22.75], [7.8, 18.6], [7.9, 17.7], [9.2, 17.7], [11.6, 17.7], [11.8, 20.0], [11.6, 31.0], [11.4, 33.2]],
		[[9.1, 23.35], [8.0, 22.6], [7.9, 19.0], [7.9, 17.7], [11.6, 17.7], [11.6, 20.0], [11.35, 22.0], [11.3, 28.5]]]},
	"prese e accosti dei carrelli 2 e 3": {"d": 0.6, "punti": [[7.8, 22.75], [9.1, 22.75], [7.0, 21.75], [9.9, 21.75], [10.05, 19.0], [10.05, 22.95]]},
	"carrello d'arrivo dello scivolo": {"d": 0.8, "punti": [[8.85, 10.1], [8.0, 11.1], [9.7, 11.1]]},
	"essiccatoio 3 (la leva, passo 4)": {"d": 0.6, "punti": [[6.0, 21.85]]},
	"bacheca, foglio dei guasti": {"d": 1.0, "punti": [[9.7, 16.0]]},
	"scala S4 e pianerottolo": {"stanze": ["s4", "pian_s4"]},
}
## Dove non si devono mai fermare (gli altri posti sono del loro lavoro: lo scivolo e gli essiccatoi).
const MAI_FERMI := ["strada dei carrelli 2 e 3 (passo 14)", "prese e accosti dei carrelli 2 e 3", "bacheca, foglio dei guasti", "scala S4 e pianerottolo"]

var att: Node
var colleghi: Array = []          # id della simulazione
var _osserva := false
var _ultimo_t := -1.0
var _campioni: Dictionary = {}    # id → [{t, piano, q, andatura, attivita, oggetto, posa, stanza}]


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	att.prefisso_foto = "lavanderia"
	add_child(att)
	await att.apri()
	for c in SimVariante.COLLEGHI_LAVANDERIA:
		colleghi.append(Sim.persona_da_codice(c))
		_campioni[colleghi[-1]] = []
	att.ok(colleghi.size() == 2 and not (-1 in colleghi), "i due colleghi di A e B ci sono (%s)" % [SimVariante.COLLEGHI_LAVANDERIA])
	for id in colleghi:
		var pe := Sim.persona_id(id)
		# (l'aspetto è quello di ogni detenuto, M4_Detenuto_NN: le comparse non hanno un abito da lavoro)
		att.ok(String(pe.get("ruolo", "")) == "Addetto alla lavanderia",
			"%s (%s): ruolo «%s» (aspetto %s)" % [pe["codice"], pe["nome"], pe.get("ruolo", ""), pe.get("aspetto", "")])
	att.ok(Gioco.sguardo.osservatori().all(func(o: Dictionary) -> bool: return not (int(o["id"]) in colleghi)),
		"per lo sguardo i colleghi non sono osservatori")
	if "--solo-foto" in OS.get_cmdline_user_args():
		# solo le fotografie: con il disegno via software la giornata intera dura troppo; la simulazione riparte
		# direttamente a metà turno (come prova_a_piedi -- --da), poi si aspetta che siano tutti e due al lavoro
		for turno in [["09:15", "mattina"], ["14:50", "pomeriggio"]]:
			Sim.avvia(Rete.seme if Rete.seme != 0 else 1, {"ora": turno[0]})
			Sim.secondi_per_minuto = Regole.SECONDI_PER_MINUTO
			await att.reale(1.0)
			await _foto_al_lavoro(turno[1])
		get_tree().quit(att.chiudi())
		return
	# --- la mattina: da poco dopo l'inizio del turno alla fine
	await att.fino_alle("08:50", 10.0)
	await _guarda_il_turno("10:25", "mattina")
	await _foto_al_lavoro("mattina")
	# --- il pomeriggio, dopo la conta
	await att.fino_alle("14:25", 10.0)
	await _guarda_il_turno("16:00", "pomeriggio")
	_controlla_campioni()
	await _azioni_di_a()
	await _foto_al_lavoro("pomeriggio")
	get_tree().quit(att.chiudi())


func _process(_dt: float) -> void:
	if not _osserva or Sim.tempo() == _ultimo_t:
		return
	_ultimo_t = Sim.tempo()
	for id in colleghi:
		var pe := Sim.persona_id(id)
		if pe.is_empty():
			continue
		var q := Vector2(float(pe["x"]), float(pe["y"]))
		_campioni[id].append({"t": _ultimo_t, "piano": pe["piano"], "q": q, "andatura": int(pe.get("andatura", 0)),
			"attivita": String(pe.get("attivita", "")), "oggetto": String(pe.get("oggetto", "")), "posa": String(pe.get("posa", "")),
			"stanza": String(Mondo.stanza(String(pe["piano"]), q.x, q.y).get("id", "")) if String(pe.get("collegamento", "")) == "" else "scala"})


## Fa correre il tempo fino alle `ora` campionando i colleghi.
func _guarda_il_turno(ora: String, nome: String) -> void:
	var n0 := {}
	for id in colleghi:
		n0[id] = (_campioni[id] as Array).size()
	_osserva = true
	await att.fino_alle(ora, 6.0)
	_osserva = false
	for id in colleghi:
		var c: Array = (_campioni[id] as Array).slice(int(n0[id]))
		var stanze := {}
		for s in c:
			stanze[s["stanza"]] = int(stanze.get(s["stanza"], 0)) + 1
		var dentro: int = int(stanze.get("lavanderia", 0)) + int(stanze.get("scivolo", 0))
		att.nota("%s, %s: %s" % [Sim.persona_id(id)["codice"], nome, _percento(stanze, c.size())])
		att.ok(c.size() > 0 and dentro >= c.size() * 0.85, "%s: nel turno della %s sta in lavanderia o all'arrivo dello scivolo (%d%%)"
			% [Sim.persona_id(id)["codice"], nome, 100 * dentro / maxi(1, c.size())])


func _percento(conti: Dictionary, tot: int) -> String:
	var parti := []
	for k in conti:
		parti.append("%s %d%%" % [k, roundi(100.0 * conti[k] / maxi(1, tot))])
	return ", ".join(parti)


func _dist_spezzata(q: Vector2, linea: Array) -> float:
	var m := INF
	for i in linea.size() - 1:
		var a := Vector2(linea[i][0], linea[i][1])
		var b := Vector2(linea[i + 1][0], linea[i + 1][1])
		m = minf(m, q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)))
	return m


func _vicino_a(s: Dictionary, posto: Dictionary) -> bool:
	if s["piano"] != "s":
		return false
	if posto.has("stanze"):
		return s["stanza"] in posto["stanze"]
	var q: Vector2 = s["q"]
	for l in posto.get("linee", []):
		if _dist_spezzata(q, l) < float(posto["d"]):
			return true
	for p in posto.get("punti", []):
		if q.distance_to(Vector2(p[0], p[1])) < float(posto["d"]):
			return true
	return false


# =====================================================================================================================
# 1 e 2. Che cosa fanno, che cosa hanno in mano, dove si fermano
# =====================================================================================================================

func _controlla_campioni() -> void:
	print("\n========== che cosa fanno e dove si fermano ==========")
	var fatti := {}         # attivita → {oggetto → campioni} (da fermi)
	var pose := {}
	var fermi_qui := {}     # posto → {campioni, piu_lungo (s), dove}
	for posto in POSTI:
		fermi_qui[posto] = {"n": 0, "piu_lungo": 0.0, "dove": ""}
	for id in colleghi:
		var corsa := {}       # posto → inizio della sosta in corso
		for s in _campioni[id]:
			if int(s["andatura"]) == 0:
				var f: Dictionary = fatti.get(s["attivita"], {})
				f[s["oggetto"]] = int(f.get(s["oggetto"], 0)) + 1
				fatti[s["attivita"]] = f
				pose[s["attivita"]] = s["posa"]
			for posto in POSTI:
				var qui: bool = int(s["andatura"]) == 0 and _vicino_a(s, POSTI[posto])
				if qui:
					fermi_qui[posto]["n"] += 1
					if not corsa.has(posto):
						corsa[posto] = float(s["t"])
					var lungo: float = float(s["t"]) - float(corsa[posto])
					if lungo >= float(fermi_qui[posto]["piu_lungo"]):
						fermi_qui[posto]["piu_lungo"] = lungo
						fermi_qui[posto]["dove"] = "%s %.2f,%.2f «%s»" % [Sim.persona_id(id)["codice"], s["q"].x, s["q"].y, s["attivita"]]
				else:
					corsa.erase(posto)
	for a in fatti:
		att.nota("da fermi, «%s» (posa %s): %s" % [a, pose[a], fatti[a]])
	for a in IN_MANO:
		var f: Dictionary = fatti.get(a, {})
		var tot := 0
		for o in f:
			tot += int(f[o])
		var giusti := int(f.get(IN_MANO[a], 0))
		if tot == 0 and a in SE_CAPITA:
			att.nota("«%s»: oggi non è capitato (succede solo con lo scivolo vuoto)" % a)
			continue
		att.ok(tot > 0 and giusti >= tot * 0.9, "«%s»: in mano %s (%d campioni su %d)" % [a, IN_MANO[a], giusti, tot])
	# l'uno addosso all'altro: tutti e due fermi a meno di 60 cm (i due posti al tavolo erano lo stesso punto)
	var dell_altro := {}
	for s in _campioni[colleghi[1]]:
		dell_altro[s["t"]] = s
	var addosso := 0
	var vicini := INF
	var dove_vicini := ""
	for s in _campioni[colleghi[0]]:
		var o: Dictionary = dell_altro.get(s["t"], {})
		if o.is_empty() or int(s["andatura"]) != 0 or int(o["andatura"]) != 0 or s["piano"] != o["piano"]:
			continue
		var d: float = (s["q"] as Vector2).distance_to(o["q"])
		if d < 0.6:
			addosso += 1
		if d < vicini:
			vicini = d
			dove_vicini = "%.2f,%.2f «%s» e %.2f,%.2f «%s»" % [s["q"].x, s["q"].y, s["attivita"], o["q"].x, o["q"].y, o["attivita"]]
	att.nota("i due colleghi fermi: al più vicini %.2f m (%s)" % [vicini, dove_vicini])
	att.ok(addosso <= 10, "i due colleghi non stanno fermi uno addosso all'altro (%.1f s a meno di 60 cm)" % (addosso * 0.1))
	print("")
	for posto in POSTI:
		var fq: Dictionary = fermi_qui[posto]
		att.nota("fermi vicino a «%s»: %.1f s in tutto, al più %.1f s di fila (%s)" % [posto, int(fq["n"]) * 0.1, float(fq["piu_lungo"]), fq["dove"]])
		if posto in MAI_FERMI:
			att.ok(int(fq["n"]) <= 10, "nessuno si ferma su «%s» (%.1f s)" % [posto, int(fq["n"]) * 0.1])


# =====================================================================================================================
# 3. Le azioni di A con i colleghi al lavoro
# =====================================================================================================================

## Aspetta che un collega sia fermo a fare `attivita` (che cominci così); restituisce il suo id, o -1.
func _al_lavoro(attivita: String, ora: String) -> int:
	var trovato := {"id": -1}
	await att.fino_alle(ora, 4.0, func() -> bool:
		for id in colleghi:
			var pe := Sim.persona_id(id)
			if int(pe.get("andatura", 1)) == 0 and String(pe.get("attivita", "")).begins_with(attivita):
				trovato["id"] = id
				return true
		return false)
	return int(trovato["id"])


func _azioni_di_a() -> void:
	print("\n========== le azioni di A con i colleghi al lavoro (%s) ==========" % Sim.ora())
	await att.controlla("A")
	# l'essiccatoio, con un collega davanti
	var id := await _al_lavoro("sposta il bucato nell", "17:00")
	if id < 0:
		id = await _al_lavoro("controlla gli essiccatoi", "17:00")
	if att.ok(id >= 0, "un collega è a un essiccatoio (%s)" % Sim.ora()):
		var q: Vector2 = att.dove(Sim.persona_id(id)["codice"])
		var n := 1 + roundi((q.x - 3.2) / 1.4)
		await att.metti("A", "s", q.x + 0.4, 21.8, 90.0)
		await att.guarda("A", q.x, 23.17)
		att.ok(await att.finche(func() -> bool: return att.a_tiro() == "cont:lavanderia_essiccatoio_%d" % n, 1.0),
			"A accanto al collega: a tiro l'essiccatoio %d (%s)" % [n, att.a_tiro()])
		await att.foto("essiccatoio")
	# il carrello d'arrivo dello scivolo, mentre un collega prende un sacco
	id = await _al_lavoro("prende un sacco", "17:00")
	if att.ok(id >= 0, "un collega prende un sacco al carrello dello scivolo (%s)" % Sim.ora()):
		await att.metti("A", "s", 8.0, 11.1, 0.0)
		await att.guarda("A", 8.868, 11.106)
		att.ok(await att.finche(func() -> bool: return att.a_tiro() == "carrello:scivolo_carrello_arrivo", 1.0),
			"A accanto al collega: a tiro il carrello d'arrivo dello scivolo (%s)" % att.a_tiro())
		await att.foto("scivolo")
	# la bacheca
	await att.metti("A", "s", 9.7, 16.0, 0.0)
	await att.guarda("A", 10.5, 16.0)
	att.ok(await att.finche(func() -> bool: return att.a_tiro() == "via1:foglio_guasti", 1.0), "A davanti alla bacheca: a tiro il foglio dei guasti (%s)" % att.a_tiro())
	# il carrello 3, spinto come nel passo 14 fino al corridoio di servizio
	await att.metti("A", "s", 7.8, 22.95, 270.0)
	await att.guarda("A", 7.818, 21.756)
	att.ok(await att.usa("carrello:lavanderia_carrello_3", "Spingi"), "A: E «Spingi il carrello» (il carrello 3)")
	var t0 := Time.get_ticks_msec()
	att.ok(await att.spingi("A", [[7.8, 18.6], [7.9, 17.7], [9.2, 17.7], [11.6, 17.7], [11.8, 20.0]]), "A spinge il carrello fino al corridoio di servizio")
	att.nota("spinto in %.1f s veri; i colleghi: %s" % [(Time.get_ticks_msec() - t0) / 1000.0, _dove_colleghi()])
	att.ok(await att.usa("carrello:lavanderia_carrello_3", "Lascia"), "A lascia il carrello")


func _dove_colleghi() -> String:
	var parti := []
	for id in colleghi:
		var pe := Sim.persona_id(id)
		parti.append("%s %s %.1f,%.1f «%s»" % [pe["codice"], pe["piano"], float(pe["x"]), float(pe["y"]), pe.get("attivita", "")])
	return "; ".join(parti)


# =====================================================================================================================
# 5. Fotografie
# =====================================================================================================================

func _foto_al_lavoro(nome: String) -> void:
	# quando tutti e due sono fermi in lavanderia (al più fino a fine turno)
	var fine := "10:29" if nome == "mattina" else "17:25"
	await att.fino_alle(fine, 3.0, func() -> bool:
		return colleghi.all(func(id: int) -> bool:
			var pe := Sim.persona_id(id)
			return int(pe.get("andatura", 1)) == 0 and pe.get("piano") == "s" \
				and String(Mondo.stanza("s", float(pe["x"]), float(pe["y"])).get("id", "")) == "lavanderia"))
	att.nota("foto della %s alle %s: %s" % [nome, Sim.ora(), _dove_colleghi()])
	# A da una parte, per non coprire
	await att.metti("A", "s", 10.1, 23.4, 225.0)
	await att.foto_da("%s_da_nord" % nome, "s", 9.7, 12.6, 1.9, 3.5, 18.5, 0.7)
	await att.foto_da("%s_da_sud" % nome, "s", 9.9, 23.5, 1.9, 3.5, 15.0, 0.7)
	for id in colleghi:
		var pe := Sim.persona_id(id)
		var q := Vector2(float(pe["x"]), float(pe["y"]))
		var c := Vector2(5.3, 18.0)
		var occhio := q + (c - q).normalized() * 2.2 if q.distance_to(c) > 0.5 else q + Vector2(2.0, 0.0)
		await att.foto_da("%s_%s" % [nome, pe["codice"]], "s", occhio.x, occhio.y, 1.7, q.x, q.y, 1.0)
