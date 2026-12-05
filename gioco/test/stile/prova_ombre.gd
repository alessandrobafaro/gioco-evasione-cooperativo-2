extends Node
## Prova senza schermo delle ombre di contatto (l'occlusione ambientale ferma: src/stile/ombre.gd,
## src/edificio/ombre_ambiente.gd, le macchie di Arredi) nella partita intera:
##   - le fasce dell'Edificio ci sono per ogni piano, con lo strato della struttura del piano e alla sua quota, quelle
##     sul pavimento appena sopra la finitura che si vede, e non attraversano i vani di porte, cancelli e varchi;
##   - le macchie degli arredi stanno sui piani giusti (strato del contenuto, sopra la finitura del pavimento), niente
##     sotto quello che è appeso, i carrelli portano la loro; un arredo spostato, nascosto o tolto non lascia la macchia;
##   - le persone hanno la loro macchia, sulla finitura del pavimento, sul gradino giusto delle scale, ai piedi sopra
##     un mobile, allungata a terra, nessuna a letto;
##   - l'opzione «occlusione_ambientale» le spegne e le riaccende tutte;
##   - alla fine non restano nodi orfani né risorse del RenderingServer.
## Uso: strumenti/prova.sh res://test/stile/prova_ombre.tscn

const V := preload("res://src/edificio/visibilita.gd")
const C := preload("res://src/edificio/costruttore.gd")
const Muri := preload("res://src/edificio/muri.gd")
const ScaleEd := preload("res://src/edificio/scale.gd")
const O := preload("res://src/stile/ombre.gd")
const OmbreAmbiente := preload("res://src/edificio/ombre_ambiente.gd")
const Solai := preload("res://src/edificio/solai.gd")
const ArrediScript := preload("res://src/arredi/arredi.gd")

var errori: PackedStringArray = []


func ok(cond: bool, cosa: String) -> void:
	print(("  ok    " if cond else "  NO    ") + cosa)
	if not cond:
		errori.append(cosa)


func aspetta(secondi: float) -> void:
	await get_tree().create_timer(secondi).timeout


# Gli orfani che sono ombre (MultiMeshInstance3D con il materiale delle ombre).
func orfani_ombra(ombre: Node) -> int:
	var n := 0
	for id in Node.get_orphan_node_ids():
		var o := instance_from_id(id)
		if o is MultiMeshInstance3D and (o as MultiMeshInstance3D).material_override == ombre.materiale():
			n += 1
	return n


func _ready() -> void:
	var ombre: Node = Stile.ombre_contatto()
	ok(ombre != null and ombre.attive(), "Stile.ombre_contatto() c'è e le ombre sono accese (opzione predefinita)")
	var orfani_prima := orfani_ombra(ombre)
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	Sim.avvia(3, {"ora": "12:20"})
	await aspetta(1.0)
	var edificio: Node = partita.get_node("Edificio")
	var arredi: Node = partita.get_node("Arredi")

	# ---- Edificio: un MultiMesh di fasce per piano
	var stat_e: Dictionary = edificio.statistiche.get("ombre", {})
	print("      fasce per piano %s in %.0f ms" % [str(stat_e), float(edificio.statistiche.get("ombre_ms", 0.0))])
	for piano in C.PIANI:
		var n := edificio.get_node_or_null("Piano_%s/Ombre" % piano) as MultiMeshInstance3D
		var giusto: bool = n != null and n.is_in_group(O.GRUPPO) and n.layers == V.STRUTTURA[piano] and n.material_override == ombre.materiale() \
			and n.multimesh.instance_count == int(stat_e.get(piano, -1)) and n.multimesh.instance_count > 0 \
			and n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ok(giusto, "Piano_%s/Ombre: %d fasce, strato della struttura del piano, materiale delle ombre" % [piano,
			n.multimesh.instance_count if n else -1])
		if n == null:
			continue
		var b := n.multimesh.buffer
		var q := float(C.QUOTA[piano])
		var alto := maxf(C.H_MURO, Muri.H_TORRINO) + 0.01
		var fin := Solai.indice_finiture(Mondo.piante.get("piani", {}).get(piano, {}), piano)
		var fuori := 0
		var a_terra := 0
		var staccate := 0
		var esempio_q := ""
		for k in range(0, b.size(), 16):
			var y := b[k + 7]
			if y < q - 0.001 or y > q + alto:
				fuori += 1
			if absf(b[k + 5]) > 0.9 and y < q + 0.1:
				a_terra += 1        # fascia orizzontale sul pavimento (la sua normale, la seconda colonna, è in su)
				# a metà, 15 cm davanti al muro: 3 mm sopra la finitura che si vede lì
				var p := Vector2(b[k + 3], b[k + 11]) + Vector2(b[k], b[k + 8]) * 0.5 + Vector2(b[k + 2], b[k + 10]).normalized() * 0.15
				var atteso := q + Solai.alza_pavimento(fin, p.x, p.y) + OmbreAmbiente.SOPRA_PAVIMENTO
				if absf(y - atteso) > 0.0005:
					staccate += 1
					esempio_q = "(a %s: %.4f invece di %.4f)" % [str(p), y, atteso]
		ok(b.size() == n.multimesh.instance_count * 16 and fuori == 0 and a_terra > 0,
			"  le fasce di %s stanno fra il pavimento e il soffitto del piano (%d fuori), %d sul pavimento" % [piano, fuori, a_terra])
		ok(staccate == 0, "  quelle sul pavimento di %s stanno 3 mm sopra la finitura che si vede (%d staccate) %s" % [piano, staccate, esempio_q])
		# niente fascia sul pavimento attraverso un vano: il bordo della fascia (lo spigolo), 2 cm dentro il muro, non
		# deve cadere in un vano di porta, cancello o varco
		var vani: Array = []
		for o: Dictionary in Mondo.piante.get("piani", {}).get(piano, {}).get("aperture", []):
			if String(o["k"]) in ["w", "gl"]:
				continue
			var tf := Muri.telaio(o)
			var t: float = tf["t"]
			var c := float(o["c"])
			var r := Rect2(tf["a"], c - t / 2, tf["w"], t) if o["ax"] == "h" else Rect2(c - t / 2, tf["a"], t, tf["w"])
			vani.append(r.grow(-0.01))
		var attraverso := 0
		var esempio := ""
		for k in range(0, b.size(), 16):
			if absf(b[k + 5]) < 0.9 or b[k + 7] > q + 0.1:
				continue            # solo le fasce sul pavimento
			var origine := Vector2(b[k + 3], b[k + 11])
			var lungo := Vector2(b[k], b[k + 8])
			var largo := Vector2(b[k + 2], b[k + 10])
			for s in [0.1, 0.3, 0.5, 0.7, 0.9]:
				var p: Vector2 = origine + lungo * s - largo.normalized() * 0.02
				for r: Rect2 in vani:
					if r.has_point(p):
						attraverso += 1
						esempio = "%s a %s" % [piano, str(p)]
		ok(attraverso == 0, "  nessuna fascia attraversa i %d vani di porte e varchi di %s %s" % [vani.size(), piano, esempio])

	# ---- Arredi: un MultiMesh di macchie per piano, i carrelli con la loro
	var stat_a: Dictionary = arredi.statistiche.get("ombre", {})
	print("      macchie degli arredi %s" % str(stat_a))
	for piano in ["s", "pt", "p1"]:
		var n := arredi.get_node_or_null("Ombre/Ombre_%s/Macchie" % piano) as MultiMeshInstance3D
		ok(n != null and n.is_in_group(O.GRUPPO) and n.layers == V.CONTENUTO[piano] and n.multimesh.instance_count == int(stat_a.get(piano, -1))
			and n.multimesh.instance_count > 0, "Arredi/Ombre/Ombre_%s/Macchie: %d macchie, strato del contenuto del piano" % [piano,
			n.multimesh.instance_count if n else -1])
		if n == null:
			continue
		var b := n.multimesh.buffer
		var q := float(C.QUOTA[piano])
		var fin := Solai.indice_finiture(Mondo.piante.get("piani", {}).get(piano, {}), piano)
		var fuori := 0
		for k in range(0, b.size(), 16):
			# sopra la finitura sotto il centro, ma non più su della finitura più alta
			var centro := Vector2(b[k + 3], b[k + 11]) + (Vector2(b[k], b[k + 8]) + Vector2(b[k + 2], b[k + 10])) * 0.5
			var dy := b[k + 7] - q
			if dy < Solai.alza_pavimento(fin, centro.x, centro.y) + O.SOPRA - 0.0005 or dy > 0.03 + O.SOPRA or b[k + 15] < 0.5:
				fuori += 1
		ok(fuori == 0, "  le macchie di %s sono macchie e stanno sopra la finitura del pavimento (%d fuori)" % [piano, fuori])
	# niente macchia sotto quello che è appeso o posato su un altro arredo (alza > 0)
	var appesi := {}
	for v: Dictionary in arredi._leggi(ArrediScript.FILE):
		if float(v.get("alza", 0.0)) > 0.0:
			appesi[String(v.get("id", ""))] = true
	var con_macchia := 0
	var appesi_con := 0
	for voce in arredi._ombre_ferme:
		con_macchia += 1
		if appesi.has(String((voce[0] as Node).name)):
			appesi_con += 1
	ok(appesi.size() > 0 and appesi_con == 0, "%d arredi con la macchia ferma, nessuno dei %d appesi o posati sopra un altro" % [con_macchia, appesi.size()])
	var carrelli := 0
	var carrelli_con := 0
	for a: Node in get_tree().get_nodes_in_group("arredi"):
		if String(a.name).contains("carrello") and a.get_parent() and String(a.get_parent().name).begins_with("Piano_"):
			carrelli += 1
			var f := a.get_node_or_null("Ombra") as MultiMeshInstance3D
			if f and f.is_in_group(O.GRUPPO) and f.multimesh.instance_count == 1:
				carrelli_con += 1
	ok(carrelli > 0 and carrelli_con == carrelli and carrelli == int(stat_a.get("figlie", -1)),
		"tutti i %d carrelli portano la macchia come figlia (%d)" % [carrelli, carrelli_con])
	var finite := 0
	for voce in arredi._ombre_ferme:
		if voce[6]:
			finite += 1
	ok(finite == 0, "con la scena ferma nessuna macchia ferma si è spenta (%d)" % finite)

	# un arredo spinto perde la macchia ferma e ne prende una figlia; uno sollevato la perde e basta; uno nascosto o
	# tolto dall'albero la spegne e la riaccende quando torna (gli sgabelli e le panche: nessuno ci posa oggetti)
	var scelti: Array = []
	for voce in arredi._ombre_ferme:
		var nome := String((voce[0] as Node).name)
		if not voce[6] and (voce[0] as Node3D).is_visible_in_tree() and float((voce[5][1] as Color).r) > 0.0 \
				and (nome.contains("sgabello") or nome.contains("panca")):
			scelti.append(voce)
		if scelti.size() == 4:
			break
	if scelti.size() == 4:
		var sposta: Node3D = scelti[0][0]
		var nascondi: Node3D = scelti[1][0]
		var togli: Node3D = scelti[2][0]
		var solleva: Node3D = scelti[3][0]
		var genitore := togli.get_parent()
		sposta.position += Vector3(0.6, 0.0, 0.0)
		nascondi.visible = false
		genitore.remove_child(togli)
		solleva.position += Vector3(0.0, 0.8, 0.0)
		await aspetta(ArrediScript.CONTROLLO_OMBRE * 2.5)
		ok(_forza(scelti[0]) == 0.0 and sposta.get_node_or_null("Ombra") is MultiMeshInstance3D,
			"%s spinto: la macchia ferma si spegne e ne ha una figlia che lo segue" % sposta.name)
		ok(_forza(scelti[3]) == 0.0 and solleva.get_node_or_null("Ombra") == null, "%s sollevato: niente macchia, né ferma né figlia" % solleva.name)
		ok(_forza(scelti[1]) == 0.0, "%s nascosto: la sua macchia si spegne" % nascondi.name)
		ok(_forza(scelti[2]) == 0.0, "%s tolto dall'albero: la sua macchia si spegne" % togli.name)
		nascondi.visible = true
		genitore.add_child(togli)
		await aspetta(ArrediScript.CONTROLLO_OMBRE * 2.5)
		ok(absf(_forza(scelti[1]) - float((scelti[1][5][1] as Color).r)) < 0.001, "%s di nuovo visibile: la macchia si riaccende" % nascondi.name)
		ok(absf(_forza(scelti[2]) - float((scelti[2][5][1] as Color).r)) < 0.001, "%s rimesso al suo posto: la macchia si riaccende" % togli.name)
	else:
		ok(false, "quattro sgabelli o panche con la macchia ferma per provarli (%d)" % scelti.size())

	# ---- persone: una macchia per persona visibile, nello strato del suo corpo
	var persone: Array = []
	for nd in partita.find_children("*", "Node3D", true, false):
		if nd is Personaggio:
			persone.append(nd)
	ok(persone.size() > 10 and ombre.persone() == persone.size(), "%d persone, tutte iscritte alle ombre (%d)" % [persone.size(), ombre.persone()])
	ombre._process(0.0)
	var attese := {}
	for p: Node3D in persone:
		if not p.is_visible_in_tree() or String(p.get("animazione")) in O.POSE_SENZA:
			continue
		var corpo: GeometryInstance3D = ombre._corpo(p)
		if corpo:
			attese[corpo.layers] = int(attese.get(corpo.layers, 0)) + 1
	var fatte: Dictionary = ombre.macchie_persone()
	ok(fatte == attese and not fatte.is_empty(), "le macchie delle persone per strato di resa %s (attese %s)" % [str(fatte), str(attese)])
	var su_piani := 0
	for s in fatte:
		if int(s) in V.CONTENUTO.values():
			su_piani += int(fatte[s])
	ok(su_piani > 0, "%d macchie negli strati del contenuto dei piani (le altre stanno con i corpi che non ne hanno uno)" % su_piani)

	# una persona finta per le pose e le scale
	var codice := GDScript.new()
	codice.source_code = "extends Node3D\nvar animazione := \"fermo\"\nfunc altezza() -> float:\n\treturn 1.6\n"
	codice.reload()
	var finto := Node3D.new()
	finto.set_script(codice)
	var corpo_finto := MeshInstance3D.new()
	corpo_finto.mesh = BoxMesh.new()
	finto.add_child(corpo_finto)
	add_child(finto)
	finto.global_position = Vector3(20.0, 0.0, 6.0)
	var m: Array = ombre._macchia_persona(finto)
	var centro := _centro(m)
	var sotto: float = edificio.quota_calpestio(finto.global_position)
	ok(not m.is_empty() and centro.is_equal_approx(Vector3(20.0, sotto + O.SOPRA, 6.0)) and absf((m[0] as Transform3D).basis.x.length() - O.PERSONA_DIAMETRO * 1.6) < 0.001,
		"in piedi: macchia tonda sotto i piedi, larga %.2f m, %.0f mm sopra il pavimento" % [O.PERSONA_DIAMETRO * 1.6, (sotto + O.SOPRA) * 1000.0])
	# in una stanza con la finitura (la più piccola del pianterreno, la più alta): sopra la finitura, non sotto
	var fin_pt := Solai.finiture(Mondo.piante.get("piani", {}).get("pt", {}), "pt")
	var stanza_fin: Rect2 = fin_pt[-1][0]
	finto.global_position = Vector3(stanza_fin.get_center().x, 0.0, stanza_fin.get_center().y)
	var mf: Array = ombre._macchia_persona(finto)
	ok(not mf.is_empty() and absf(_centro(mf).y - float(fin_pt[-1][1]) - O.SOPRA) < 0.0005,
		"in una stanza di %s: la macchia %.1f mm sopra la lastra, sopra la finitura (%.1f mm)" % [fin_pt[-1][2], _centro(mf).y * 1000.0,
		float(fin_pt[-1][1]) * 1000.0])
	# in piedi su un mobile (45 cm sopra il pavimento): la macchia ai piedi
	finto.global_position = Vector3(20.0, 0.45, 6.0)
	ok(is_nan(edificio.quota_calpestio(finto.global_position)) and absf(_centro(ombre._macchia_persona(finto)).y - 0.45 - O.SOPRA) < 0.0005,
		"in piedi su un mobile: la macchia ai piedi")
	finto.global_position = Vector3(20.0, 0.0, 6.0)
	finto.set("animazione", "seduto")
	var ms: Array = ombre._macchia_persona(finto)
	ok(not ms.is_empty() and (ms[0] as Transform3D).basis.x.length() < (m[0] as Transform3D).basis.x.length() and (ms[1] as Color).r < (m[1] as Color).r,
		"seduto: più piccola e più chiara (la sedia ha la sua)")
	finto.set("animazione", "a_terra")
	var mt: Array = ombre._macchia_persona(finto)
	ok(not mt.is_empty() and (mt[0] as Transform3D).basis.z.length() > 2.0 * (mt[0] as Transform3D).basis.x.length(), "steso a terra: allungata")
	for posa in ["sdraiato", "dorme", "portato"]:
		finto.set("animazione", posa)
		ok(ombre._macchia_persona(finto).is_empty(), "%s: nessuna macchia" % posa)
	finto.set("animazione", "fermo")
	# sulla scala delle celle (A14) il corpo scivola su una rampa liscia: la macchia va sul gradino sotto i piedi
	finto.global_position = Vector3(37.0, 1.25, 6.0)
	var gradino := ScaleEd.quota_gradino(finto.global_position)
	var msc: Array = ombre._macchia_persona(finto)
	ok(not is_nan(gradino) and absf(gradino - 3.5 / 18.0 * 7.0) < 0.01 and absf(_centro(msc).y - gradino - O.SOPRA) < 0.001,
		"sulla scala delle celle: la macchia sul gradino (%.3f m), non sulla rampa (1,25 m)" % gradino)
	ok(is_nan(ScaleEd.quota_gradino(Vector3(20.0, 0.0, 6.0))), "fuori dalle scale nessun gradino")
	ombre.aggiungi_persona(finto)
	ombre._process(0.0)
	ok(int(ombre.macchie_persone().get(corpo_finto.layers, 0)) == int(attese.get(corpo_finto.layers, 0)) + 1, "una persona in più, una macchia in più")
	finto.free()
	ombre._process(0.0)
	ok(ombre.persone() == persone.size(), "una persona tolta dall'albero non ha più la macchia")

	# ---- l'opzione le spegne e le riaccende tutte
	var tutte := get_tree().get_nodes_in_group(O.GRUPPO)
	Stile.opzioni().imposta("occlusione_ambientale", false, false)
	var accese := 0
	for nd in tutte:
		if (nd as Node3D).visible:
			accese += 1
	ombre._process(0.0)
	ok(accese == 0 and ombre.macchie_persone().is_empty() and not ombre.attive(),
		"opzione spenta: %d nodi di ombre nascosti, nessuna macchia di persona" % tutte.size())
	Stile.opzioni().imposta("occlusione_ambientale", true, false)
	accese = 0
	for nd in tutte:
		if (nd as Node3D).visible:
			accese += 1
	ombre._process(0.0)
	ok(accese == tutte.size() and not ombre.macchie_persone().is_empty(), "riaccesa: tutto di nuovo visibile (%d), le persone hanno la macchia" % accese)
	Stile.opzioni().imposta("qualita", "bassa", false)
	ok(ombre.attive(), "anche in qualità bassa")
	Stile.opzioni().imposta("qualita", "alta", false)

	# ---- niente orfani
	Sim.ferma()
	partita.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	ok(ombre.persone() == 0 and ombre.macchie_persone().is_empty() and ombre._gruppi_rid.is_empty(),
		"tolta la partita: nessuna persona iscritta, nessun MultiMesh del RenderingServer")
	ok(orfani_ombra(ombre) == orfani_prima, "nessun nodo di ombre orfano (%d prima, %d dopo)" % [orfani_prima, orfani_ombra(ombre)])
	ok(get_tree().get_nodes_in_group(O.GRUPPO).is_empty(), "nessun nodo di ombre rimasto nell'albero")
	_fine()


func _forza(voce: Array) -> float:
	var b := (voce[1] as MultiMesh).buffer
	return b[int(voce[2]) * 16 + 12]


func _centro(m: Array) -> Vector3:
	if m.is_empty():
		return Vector3.INF
	var t: Transform3D = m[0]
	return t.origin + t.basis.x * 0.5 + t.basis.z * 0.5


func _fine() -> void:
	print("")
	print("prova_ombre: " + ("tutto a posto" if errori.is_empty() else "%d errori" % errori.size()))
	get_tree().quit(0 if errori.is_empty() else 1)
