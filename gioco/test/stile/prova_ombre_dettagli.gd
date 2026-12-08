extends Node
## Prova senza schermo delle ombre dei dettagli (l'occlusione ambientale ferma delle cose posate sui mobili: le macchie
## di Arredi dalle righe di dati/macchie-modelli.json, quelle degli oggetti delle regole e dei pezzi posati dagli NPC,
## src/stile/ombre.gd, aggiungi_cosa) nella partita intera, all'ora di pranzo:
##   - un MultiMesh di dettagli per piano (strato del contenuto del piano, gruppo delle ombre), con un tetto; le cose
##     (oggetti, pezzi posati, carichi dei carrelli) nelle chiamate di disegno delle persone: nessun nodo in più;
##   - i casi: i libri sugli scaffali della biblioteca su più ripiani, le cassette della dispensa, la pentola sui
##     fuochi della cucina, il PC sulla scrivania dell'ufficio, il fornelletto sul tavolo della cella, le pile di
##     biancheria sul tavolo della lavanderia, gli attrezzi sul
##     banco dell'officina, i vassoi posati sui tavoli della mensa da chi mangia: macchie alla quota del piano su cui
##     poggiano (2 mm sopra), non per terra né per aria;
##   - nessuna macchia di dettaglio resta per aria: sotto il centro c'è un arredo o il pavimento, a pochi millimetri;
##   - nessuna sta proprio sulla quota del taglio della vista isometrica (sfarfallerebbe: sopra non si disegna);
##   - un oggetto preso in mano perde la macchia e la ritrova quando è rimesso giù;
##   - un arredo nascosto spegne le macchie dei suoi dettagli e le riaccende; una parte figlia nascosta (una pila
##     della lavanderia) solo la sua;
##   - l'opzione «occlusione_ambientale» le spegne e le riaccende tutte.
## Uso: strumenti/prova.sh res://test/stile/prova_ombre_dettagli.tscn

const V := preload("res://src/edificio/visibilita.gd")
const O := preload("res://src/stile/ombre.gd")
const ArrediScript := preload("res://src/arredi/arredi.gd")
const K: float = preload("res://src/nucleo/mondo.gd").SCALA_ALTEZZE

## Il tetto delle macchie di dettaglio per piano e delle chiamate di disegno in più (i MultiMesh dei dettagli).
const TETTO_PIANO := 4000
const TETTO_MULTIMESH := 4
## Di quanto può stare la macchia sopra il piano che i raggi trovano sotto il suo centro.
const TOLLERANZA := 0.012

var errori: PackedStringArray = []


func ok(cond: bool, cosa: String) -> void:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)


func aspetta(secondi: float) -> void:
	await get_tree().create_timer(secondi).timeout


func _ready() -> void:
	var ombre: Node = Stile.ombre_contatto()
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	Sim.avvia(3, {"ora": "12:40"})
	await aspetta(2.0)
	var arredi: Node = partita.get_node("Arredi")
	var stat: Dictionary = arredi.statistiche.get("dettagli", {})
	print("      dettagli %s" % str(stat))

	# ---- un MultiMesh per piano, con un tetto
	var istanze := {}       # piano → [[centro, Color, Transform3D]]
	var multimesh := 0
	for piano in ["s", "pt", "p1"]:
		var n := arredi.get_node_or_null("Ombre/Ombre_%s/Dettagli" % piano) as MultiMeshInstance3D
		var quante := n.multimesh.instance_count if n else -1
		ok(n != null and n.is_in_group(O.GRUPPO) and n.layers == V.CONTENUTO[piano] and n.material_override == ombre.materiale()
			and quante == int(stat.get(piano, -2)) and quante > 0 and quante <= TETTO_PIANO,
			"Arredi/Ombre/Ombre_%s/Dettagli: %d macchie (tetto %d), strato del contenuto del piano" % [piano, quante, TETTO_PIANO])
		if n == null:
			continue
		multimesh += 1
		istanze[piano] = []
		var b := n.multimesh.buffer
		var modi_giusti := true
		for k in range(0, b.size(), 16):
			var xf := Transform3D(Basis(Vector3(b[k], b[k + 4], b[k + 8]), Vector3(b[k + 1], b[k + 5], b[k + 9]), Vector3(b[k + 2], b[k + 6], b[k + 10])),
				Vector3(b[k + 3], b[k + 7], b[k + 11]))
			var c := Color(b[k + 12], b[k + 13], b[k + 14], b[k + 15])
			if c.a < 1.5 or c.r <= 0.0 or c.r > O.DETTAGLIO_FORZA + 0.001:
				modi_giusti = false
			istanze[piano].append([xf.origin + xf.basis.x * 0.5 + xf.basis.z * 0.5, c, xf])
		ok(modi_giusti, "  sono tutte macchie di dettaglio (modo 2 o 3), accese, non più forti di %.2f" % O.DETTAGLIO_FORZA)
	var tutti_mm := 0
	for nd in arredi.get_node("Ombre").find_children("*", "MultiMeshInstance3D", true, false):
		if String(nd.name) == "Dettagli":
			tutti_mm += 1
	ok(multimesh <= TETTO_MULTIMESH and tutti_mm == multimesh, "%d MultiMesh di dettagli in tutto (tetto %d)" % [tutti_mm, TETTO_MULTIMESH])
	ombre._process(0.0)
	ok(ombre.macchie_cose() > 0 and ombre._gruppi_rid.size() <= 8,
		"%d macchie di cose (oggetti, pezzi posati, carrelli) in %d MultiMesh del RenderingServer, gli stessi delle persone"
		% [ombre.macchie_cose(), ombre._gruppi_rid.size()])

	# ---- nessuna per aria: sotto il centro un arredo o il pavimento, a pochi millimetri
	for piano in istanze:
		var q0 := float(Mondo.QUOTA[piano])
		var aria := 0
		var esempio := ""
		for e in istanze[piano]:
			var c: Vector3 = e[0]
			if not _sul_piano(arredi, partita.get_node("Edificio"), piano, c):
				aria += 1
				if esempio == "":
					esempio = " (per esempio a %s)" % str(c)
		ok(aria == 0, "%s: nessuna macchia di dettaglio per aria (%d su %d)%s" % [piano, aria, (istanze[piano] as Array).size(), esempio])
		# nessuna sulla quota del taglio
		var sul_taglio := 0
		var sopra := 0
		for e in istanze[piano]:
			var dy: float = (e[0] as Vector3).y - q0
			if absf(dy - Mondo.TAGLIO_ISOMETRICA) < 0.003:
				sul_taglio += 1
			if dy > Mondo.TAGLIO_ISOMETRICA:
				sopra += 1
		ok(sul_taglio == 0, "%s: nessuna macchia a meno di 3 mm dal taglio della vista isometrica (%d sopra: non si disegnano)" % [piano, sopra])

	# ---- i casi
	_caso(arredi, istanze, "E3_Scaffale", 20, 3, "i libri sugli scaffali della biblioteca")
	_caso(arredi, istanze, "C6_Scaffale", 10, 2, "le cassette sugli scaffali della dispensa")
	_caso(arredi, istanze, "N1_Pentolone", 1, 1, "la pentola sui fuochi della cucina", 0.6)
	_caso(arredi, istanze, "F10_PC", 3, 1, "il PC sulla scrivania dell'ufficio", 0.5)
	_caso(arredi, istanze, "B15_Fornelletto", 1, 1, "il fornelletto sul tavolo della cella", 0.5)
	_caso(arredi, istanze, "F10_Scrivania", 2, 1, "le cose sulla scrivania dell'ufficio", 0.5)
	_caso(arredi, istanze, "G3_Tavolo", 5, 1, "le pile di biancheria sul tavolo della lavanderia (parti figlie del modello)", 0.1)
	# gli oggetti delle regole posati sul banco dell'officina, e i pezzi posati sul tavolo da chi mangia in mensa
	var cose: Dictionary = ombre.cose()
	var sul_banco := 0
	for nd: Node3D in cose:
		var voce: Array = cose[nd][0]
		var y := (nd.global_transform * (voce[0] as Transform3D)).origin.y
		if not nd.is_inside_tree():
			continue
		var p := nd.global_position
		if String(nd.name).begins_with("Ogg_") and p.x > 13.0 and p.x < 26.0 and p.z > 36.4 and p.z < 44.0 and p.y > 0.5:
			if absf(y - p.y - O.DETTAGLIO_SOPRA) < 0.003:
				sul_banco += 1
	ok(sul_banco >= 1, "gli attrezzi posati sui banchi dell'officina hanno la macchia sul banco (%d)" % sul_banco)
	# i vassoi: si fa correre la simulazione finché qualcuno si siede a mangiare
	Sim.velocita = 8.0
	var in_mensa := 0
	var posati := 0
	var per_aria := 0
	var esempio := ""
	for giro in 20:
		await aspetta(1.0)
		in_mensa = 0
		posati = 0
		per_aria = 0
		for nd: Node3D in ombre.cose():
			if not is_instance_valid(nd) or not nd.is_inside_tree() or not nd.top_level:
				continue
			posati += 1
			var c := (nd.global_transform * (ombre.cose()[nd][0][0] as Transform3D)).origin
			var p := nd.global_position
			if p.x > 0.0 and p.x < 10.6 and p.z > 12.0 and p.z < 22.0 and p.y > 0.4 and p.y < 1.0:
				in_mensa += 1
			var piano := "s"
			for pi in ["s", "pt", "p1"]:
				if float(Mondo.QUOTA[pi]) <= p.y + 0.1:
					piano = pi
			if not _sul_piano(arredi, partita.get_node("Edificio"), piano, c):
				per_aria += 1
				if esempio == "":
					esempio = " (per esempio %s a %s)" % [nd.name, str(c)]
		if in_mensa >= 3:
			break
	Sim.velocita = 1.0
	ok(in_mensa >= 3, "i vassoi posati sui tavoli della mensa da chi mangia hanno la macchia (%d)" % in_mensa)
	ok(per_aria == 0, "i pezzi posati dagli NPC hanno la macchia sul piano su cui stanno (%d su %d per aria%s)" % [per_aria, posati, esempio])
	ok(int(stat.get("carrelli", 0)) > 0, "i carichi dei carrelli vanno con i carrelli (%d macchie)" % int(stat.get("carrelli", 0)))

	# ---- un oggetto preso in mano perde la macchia, rimesso giù la ritrova
	var sistema: Node = Gioco.oggetti
	var scelto := ""
	for id in sistema.ids():
		var n: Node3D = sistema.nodo(id) if sistema.has_method("nodo") else null
		if n and cose.has(n) and String(sistema.posto(id).get("a", "")) in ["terra", "arredo"] and sistema.prendibile(id):
			scelto = id
			break
	if scelto != "":
		var prima: Dictionary = sistema.posto(scelto).duplicate(true)
		var n0: Node3D = sistema.nodo(scelto)
		var y0 := (n0.global_transform * (cose[n0][0][0] as Transform3D)).origin.y
		var conte: int = ombre.cose().size()
		sistema.sposta(scelto, {"a": "mano", "chi": "A"})
		await get_tree().process_frame
		var in_mano: Node3D = sistema.nodo(scelto)
		ok(not ombre.cose().has(in_mano) and ombre.cose().size() == conte - 1, "%s preso in mano: niente macchia" % scelto)
		sistema.sposta(scelto, prima)
		await get_tree().process_frame
		var giu: Node3D = sistema.nodo(scelto)
		var dopo: Dictionary = ombre.cose()
		ok(giu != null and dopo.has(giu) and absf((giu.global_transform * (dopo[giu][0][0] as Transform3D)).origin.y - y0) < 0.002,
			"%s rimesso giù: la macchia torna, alla stessa quota (%.3f m)" % [scelto, y0])
	else:
		ok(false, "un oggetto posato da prendere in mano per la prova")

	# ---- un arredo nascosto spegne le macchie dei suoi dettagli e le riaccende
	var voce_d: Array = []
	for v in arredi._dettagli_fermi:
		if String((v[7] as Node).name) == "E3_Scaffale" and not v[6]:
			voce_d = v
			break
	if not voce_d.is_empty():
		var m: Node3D = voce_d[7]
		m.visible = false
		await aspetta(ArrediScript.CONTROLLO_OMBRE * 2.5)
		ok(_forze(voce_d) == 0.0, "lo scaffale nascosto: le macchie dei suoi libri si spengono")
		m.visible = true
		await aspetta(ArrediScript.CONTROLLO_OMBRE * 2.5)
		ok(_forze(voce_d) > 0.0, "di nuovo visibile: si riaccendono")
	else:
		ok(false, "uno scaffale della biblioteca con le macchie dei dettagli")

	# ---- una parte figlia (una pila della lavanderia) nascosta spegne la sua macchia sola, e la riaccende
	var voce_p: Array = []
	for v in arredi._dettagli_fermi:
		if not (v[10] as Array).is_empty() and not v[6] and v[5]:
			voce_p = v
			break
	if not voce_p.is_empty():
		var parte: Array = voce_p[10][0]
		var j: int = parte[0]
		var pn: Node3D = parte[1]
		var prima_forze := _forze(voce_p)
		var sua := _forza(voce_p, j)
		pn.visible = false
		await aspetta(ArrediScript.CONTROLLO_OMBRE * 2.5)
		ok(_forza(voce_p, j) == 0.0 and sua > 0.0 and absf(_forze(voce_p) - (prima_forze - sua)) < 0.001,
			"%s nascosta: si spegne la sua macchia, le altre di %s restano" % [pn.name, (voce_p[0] as Node).name])
		pn.visible = true
		await aspetta(ArrediScript.CONTROLLO_OMBRE * 2.5)
		ok(_forza(voce_p, j) > 0.0, "%s di nuovo visibile: la macchia torna" % pn.name)
	else:
		ok(false, "un arredo con le macchie delle parti figlie")

	# ---- l'opzione le spegne e le riaccende
	Stile.opzioni().imposta("occlusione_ambientale", false, false)
	var spente := true
	for piano in ["s", "pt", "p1"]:
		var n := arredi.get_node_or_null("Ombre/Ombre_%s/Dettagli" % piano) as MultiMeshInstance3D
		if n and n.visible:
			spente = false
	ombre._process(0.0)
	ok(spente and ombre.macchie_cose() == 0, "opzione spenta: niente macchie di dettagli né di cose")
	Stile.opzioni().imposta("occlusione_ambientale", true, false)
	var accese := true
	for piano in ["s", "pt", "p1"]:
		var n := arredi.get_node_or_null("Ombre/Ombre_%s/Dettagli" % piano) as MultiMeshInstance3D
		if n and not n.visible:
			accese = false
	ombre._process(0.0)
	ok(accese and ombre.macchie_cose() > 0, "riaccesa: tornano tutte (%d macchie di cose)" % ombre.macchie_cose())

	Sim.ferma()
	partita.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	ok(ombre.cose().is_empty() and ombre._gruppi_rid.is_empty(), "tolta la partita: nessuna cosa iscritta, nessun MultiMesh del RenderingServer")
	_fine()


# Le macchie di dettaglio sopra l'ingombro in pianta degli arredi con il nodo `nodo`: almeno `quante` per arredo (in
# media) e su almeno `livelli` quote diverse, tutte sopra il pavimento di almeno `sopra` m.
func _caso(arredi: Node, istanze: Dictionary, nodo: String, quante: int, livelli: int, cosa: String, sopra: float = 0.03) -> void:
	var trovati := 0
	var macchie := 0
	var quote := {}
	var basse := 0
	for a: Node3D in arredi.get_tree().get_nodes_in_group("arredi"):
		if String(a.get_meta("nodo", "")) != nodo:
			continue
		var piano := String(a.get_meta("piano", "pt"))
		if not istanze.has(piano):
			continue
		trovati += 1
		var box: AABB = arredi._ingombro_mondo(a).grow(0.02)
		var q0 := float(Mondo.QUOTA[piano])
		for e in istanze[piano]:
			var c: Vector3 = e[0]
			if c.x < box.position.x or c.x > box.end.x or c.z < box.position.z or c.z > box.end.z or c.y < box.position.y - APPOGGIO - 0.01 or c.y > box.end.y:
				continue
			macchie += 1
			quote[snappedf(c.y, 0.05)] = true
			if c.y - q0 < sopra:
				basse += 1
	var media := float(macchie) / maxf(trovati, 1)
	ok(trovati > 0 and media >= quante and quote.size() >= livelli and basse == 0,
		"%s: %d arredi %s, %.1f macchie ciascuno (almeno %d), su %d quote (almeno %d), nessuna per terra" % [cosa, trovati, nodo, media, quante,
		quote.size(), livelli])


const APPOGGIO := ArrediScript.APPOGGIO_SOTTO


# C'è un arredo (o il pavimento) sotto il centro c della macchia, fra TOLLERANZA e 0 sotto la macchia?
func _sul_piano(arredi: Node, edificio: Node, piano: String, c: Vector3) -> bool:
	var q0 := float(Mondo.QUOTA[piano])
	var pav: float = edificio.quota_calpestio(Vector3(c.x, q0, c.z))
	if not is_nan(pav) and c.y - pav >= 0.0 and c.y - pav <= TOLLERANZA:
		return true
	var h: float = arredi.quota_appoggio(piano, c.x, c.z, c.y - q0 + 0.001, c.y - q0 - TOLLERANZA)
	return not is_nan(h)


func _forze(voce: Array) -> float:
	var b := (voce[1] as MultiMesh).buffer
	var t := 0.0
	for j in (voce[3] as PackedFloat32Array).size():
		t += b[(int(voce[2]) + j) * 16 + 12]
	return t


func _forza(voce: Array, j: int) -> float:
	return (voce[1] as MultiMesh).buffer[(int(voce[2]) + j) * 16 + 12]


func _fine() -> void:
	print("")
	print("prova_ombre_dettagli: " + ("tutto a posto" if errori.is_empty() else "%d errori" % errori.size()))
	get_tree().quit(0 if errori.is_empty() else 1)
