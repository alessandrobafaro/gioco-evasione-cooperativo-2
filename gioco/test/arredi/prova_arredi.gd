extends SceneTree
## Prova del modulo arredi, senza schermo:  strumenti/prova.sh res://test/arredi/prova_arredi.gd
##
## Controlla (ed esce con 1 se qualcosa non va):
##   - ogni voce di arredi.json ha un modello e un nodo che esistono, e i nodi da togliere ci sono;
##   - nessun id è doppio (arredi e punti insieme);
##   - gli id della via di fuga 1 esistono e hanno l'etichetta via1;
##   - la scena si costruisce con tutti gli arredi.
## Racconta (avvisi, non fanno fallire la prova):
##   - per ogni piano, quanti ingombri f della pianta sono coperti da un arredo, in parte, o per niente (con l'elenco);
##   - gli arredi che sporgono dal proprio ingombro, e quelli che entrano in un muro (tolleranza TOLL);
##   - i luoghi della simulazione che cadono dentro un arredo che ingombra (se non è una seduta), e le sedute dei
##     luoghi che non hanno sotto una sedia;
##   - tempo di costruzione, mesh, superfici e triangoli.

const TOLL := 0.08          # di quanto si può sporgere senza che lo si segnali
const TOLL_MURO := 0.03     # di quanto si può entrare in un muro

const VIA1 := [
	"officina_pannello_attrezzi", "officina_porta_corridoio", "biancheria_bocca_scivolo", "biancheria_carrello_1",
	"scivolo_carrello_arrivo", "lavanderia_essiccatoio_1", "lavanderia_essiccatoio_2", "lavanderia_essiccatoio_3",
	"lavanderia_carrello_1", "lavanderia_carrello_2", "lavanderia_bacheca", "contatori_saracinesca",
	"centrale_caldaia_1", "centrale_caldaia_2", "centrale_posto_borsa", "generatore_gruppo", "generatore_cisterna",
	"generatore_quadro_scambio", "generatore_porta", "infermeria_carrello_farmaci", "infermeria_lettino",
	"portineria_bancone", "portineria_inferriata", "portineria_cartello_pausa", "portineria_sedia", "ristoro_frigo",
	"ristoro_microonde_1", "ristoro_microonde_2", "atrio_bagno_wc", "atrio_porta_bagno", "cortile_porta_ala_b",
	"cortile_fermaporta", "cunicolo_botola_sotterraneo", "cunicolo_botola_portineria", "sala_comune_bacheca_regolamento",
]
## luoghi della simulazione in cui ci si siede o ci si sdraia: ci deve essere una seduta sotto
const SEDUTE := ["mensa.posti", "biblioteca.sedie", "visite.detenuto", "visite.visitatore", "ristoro.sedie",
	"ristoro.divano", "box.sedia", "controllo.console", "tvcc.sedia", "portineria.sedia", "isolamento.posto",
	"officina.banchi"]
## luoghi che sono il posto di una cosa, non di una persona (i piatti sul banco)
const LUOGHI_DI_COSE := ["mensa.banco"]
const ETICHETTE_SEDUTA := ["sedia", "letto", "divano", "panca"]
## ingombri della pianta che non sono arredi di questo modulo
const ALTRI_MODULI := {"cortile": "edificio (cortile)", "s1": "edificio (scala)", "s2": "edificio (scala)", "s3": "edificio (scala)",
	"s4": "edificio (scala)", "mc": "edificio (montacarichi)", "tetto_basso": "edificio (tetto)"}

var errori: Array[String] = []
var mondo: Node             # l'autoload Mondo (in uno script lanciato con -s il nome globale non c'è ancora)
var avvisi: Array[String] = []


func _initialize() -> void:
	await process_frame
	mondo = root.get_node("Mondo")
	var piante: Dictionary = mondo.piante
	var routine: Dictionary = mondo.routine
	var voci: Array = _leggi("res://dati/arredi.json")
	var punti: Array = _leggi("res://dati/arredi-punti.json")
	print("arredi.json: %d voci, arredi-punti.json: %d punti" % [voci.size(), punti.size()])

	# ---------------------------------------------------------------- modelli, nodi, id
	var scene := {}
	var ids := {}
	for v in voci + punti:
		var id := String(v.get("id", ""))
		if id == "":
			errori.append("voce senza id: %s" % v)
		elif ids.has(id):
			errori.append("id doppio: %s" % id)
		ids[id] = v
	for v in voci:
		var m := String(v.get("modello", ""))
		if not scene.has(m):
			var p := "res://modelli/%s.glb" % m
			scene[m] = (load(p) as PackedScene).instantiate() if ResourceLoader.exists(p) else null
		if scene[m] == null:
			errori.append("%s: manca il modello %s" % [v["id"], m])
			continue
		var n: Node = (scene[m] as Node).get_node_or_null(NodePath(String(v.get("nodo", ""))))
		if n == null:
			errori.append("%s: il modello %s non ha il nodo %s" % [v["id"], m, v.get("nodo")])
			continue
		for t in v.get("togli", []):
			if n.find_child(String(t), true, false) == null:
				errori.append("%s: non c'è il nodo da togliere %s" % [v["id"], t])
		if int(v.get("dir", 0)) % 90 != 0:
			avvisi.append("%s: direzione %s non multipla di 90°" % [v["id"], v.get("dir")])
	for k in scene:
		if scene[k]:
			(scene[k] as Node).free()
	for id in VIA1:
		if not ids.has(id):
			errori.append("via 1: manca l'id %s" % id)
		elif not "via1" in Array(ids[id].get("etichette", [])):
			errori.append("via 1: %s non ha l'etichetta via1" % id)

	# ---------------------------------------------------------------- la scena
	var arredi: Node = (load("res://scene/arredi.tscn") as PackedScene).instantiate()
	root.add_child(arredi)
	var st: Dictionary = arredi.statistiche
	if int(st.get("arredi", 0)) != voci.size():
		errori.append("la scena ha costruito %d arredi su %d voci" % [st.get("arredi", 0), voci.size()])
	for id in VIA1:
		if arredi.trova(id) == null:
			errori.append("Arredi.trova(%s) non lo trova" % id)
	if arredi.con_etichetta("via1").size() < VIA1.size():
		errori.append("con_etichetta(via1) ne trova %d" % arredi.con_etichetta("via1").size())

	# impronte vere in pianta, dalla scena costruita: [x0, y0, x1, y1, h0, h1] rispetto al pavimento del piano
	var impronte := {}
	var origini := {}
	var collisioni := {}
	for a in root.get_tree().get_nodes_in_group("arredi"):
		var piano := String(a.get_meta("piano"))
		var q := float(mondo.QUOTA[piano])
		var bb := _aabb_globale(a.get_child(0))
		impronte[String(a.name)] = [bb.position.x, bb.position.z, bb.end.x, bb.end.z, bb.position.y - q, bb.end.y - q]
		origini[String(a.name)] = Vector2(a.global_position.x, a.global_position.z)
		var corpo := a.get_node_or_null("Collisione") as StaticBody3D
		if corpo:
			var rr := []
			for cs in corpo.get_children():
				var b := (cs as CollisionShape3D).global_transform * AABB(-(cs.shape as BoxShape3D).size / 2.0, (cs.shape as BoxShape3D).size)
				rr.append([b.position.x, b.position.z, b.end.x, b.end.z])
			collisioni[String(a.name)] = rr

	# ---------------------------------------------------------------- copertura degli ingombri della pianta
	print("\n== Ingombri f della pianta coperti da un arredo (coperto: almeno metà dell'area sotto un arredo)")
	for piano in mondo.PIANI:
		var q: Dictionary = piante["piani"][piano]
		var nostre := []
		var assegnati := []       # gli ingombri che una voce dichiara di rappresentare
		for v in voci:
			if String(v["piano"]) == piano and impronte.has(String(v["id"])):
				nostre.append(impronte[String(v["id"])])
				if v.has("ingombro"):
					assegnati.append(v["ingombro"])
		var tot := 0
		var coperti := 0
		var parziali := []
		var scoperti := []
		var altrui := []
		var a_muro := []
		var elenco := []
		for r in q["arredi"]:
			if String(r[4]).split(" ")[0] == "f":
				elenco.append([float(r[0]), float(r[1]), float(r[2]), float(r[3]), "R"])
		for c in q["cerchi"]:
			if String(c[3]).split(" ")[0] == "f":
				elenco.append([float(c[0]) - float(c[2]), float(c[1]) - float(c[2]), 2 * float(c[2]), 2 * float(c[2]), "C"])
		for r in elenco:
			var cx: float = r[0] + r[2] / 2.0
			var cy: float = r[1] + r[3] / 2.0
			var sid := String(mondo.stanza(piano, cx, cy).get("id", "?"))
			var nome := "%s %s [%.2f, %.2f, %.2f × %.2f] (%s)" % ["cerchio" if r[4] == "C" else "rett.", piano, r[0], r[1], r[2], r[3], sid]
			if absf(r[0] - 13.85) < 0.01 and absf(r[1] - 13.67) < 0.01 and piano == "pt":
				altrui.append(nome + " → regole (fermaporta della via 1: manca il modello)")
				continue
			if _scala(routine, r):
				altrui.append(nome + " → edificio (scala o montacarichi)")
				continue
			if ALTRI_MODULI.has(sid) or piano == "t":
				altrui.append(nome + " → " + String(ALTRI_MODULI.get(sid, "edificio (tetti)")))
				continue
			tot += 1
			var f := _copertura(r, nostre)
			var assegnato := false
			for g in assegnati:
				if g.size() == 4 and absf(g[0] - r[0]) < 0.011 and absf(g[1] - r[1]) < 0.011 and absf(g[2] - r[2]) < 0.011:
					assegnato = true
				elif g.size() == 3 and r[4] == "C" and absf(g[0] - (r[0] + r[2] / 2)) < 0.011 and absf(g[1] - (r[1] + r[3] / 2)) < 0.011:
					assegnato = true
			if f >= 0.5:
				coperti += 1
			elif assegnato:
				coperti += 1
				a_muro.append("%s %d%%" % [nome, roundi(f * 100)])
			elif f >= 0.15:
				parziali.append("%s %d%%" % [nome, roundi(f * 100)])
			else:
				scoperti.append(nome)
		print("  %s: %d ingombri del modulo, %d coperti, %d in parte, %d no; %d sono di altri moduli" % [piano, tot, coperti, parziali.size(), scoperti.size(), altrui.size()])
		for s2 in a_muro:
			print("      coperto da un arredo a muro o più piccolo che lo rappresenta: ", s2)
		for s in parziali:
			print("      in parte: ", s)
		for s in scoperti:
			print("      NON coperto: ", s)
		for s in altrui:
			print("      di altri: ", s)

	# ---------------------------------------------------------------- sporgenze e muri
	var muri := {}
	for piano in mondo.PIANI:
		var mm := []
		for w in piante["piani"][piano]["muri"]:
			mm.append([float(w[0]), float(w[1]), float(w[0]) + float(w[2]), float(w[1]) + float(w[3])])
		for o in piante["piani"][piano]["aperture"]:
			if String(o["k"]) in ["w", "gl"]:
				var t := float(o["t"])
				if String(o["ax"]) == "h":
					mm.append([float(o["a"]), float(o["c"]) - t / 2, float(o["b"]), float(o["c"]) + t / 2])
				else:
					mm.append([float(o["c"]) - t / 2, float(o["a"]), float(o["c"]) + t / 2, float(o["b"])])
		muri[piano] = mm
	var sporgono := []
	var nei_muri := []
	for v in voci:
		var id := String(v["id"])
		if not impronte.has(id):
			continue
		var fp: Array = impronte[id]
		var piano := String(v["piano"])
		if v.has("ingombro") and (v["ingombro"] as Array).size() == 3:
			# sedia su un cerchio della pianta: il centro della sedia deve stare sul cerchio
			var c: Array = v["ingombro"]
			var d := (origini[id] as Vector2).distance_to(Vector2(float(c[0]), float(c[1])))
			if d > 0.15:
				sporgono.append("%s (%s, %s): il centro è a %.2f m dal cerchio della pianta" % [id, v["nodo"], v.get("fonte", ""), d])
		elif v.has("ingombro"):
			var r: Array = v["ingombro"]
			var rx0 := float(r[0])
			var ry0 := float(r[1])
			var rx1 := rx0 + float(r[2])
			var ry1 := ry0 + float(r[3])
			var lati := []
			# un lato che sporge verso un muro vicino (fino a toccarlo) non conta: lì non passa nessuno
			if rx0 - fp[0] > TOLL and not _muro_fino(muri[piano], fp[0], fp[1], rx0, fp[3]):
				lati.append("ovest %.2f" % (rx0 - fp[0]))
			if fp[2] - rx1 > TOLL and not _muro_fino(muri[piano], rx1, fp[1], fp[2], fp[3]):
				lati.append("est %.2f" % (fp[2] - rx1))
			if ry0 - fp[1] > TOLL and not _muro_fino(muri[piano], fp[0], fp[1], fp[2], ry0):
				lati.append("nord %.2f" % (ry0 - fp[1]))
			if fp[3] - ry1 > TOLL and not _muro_fino(muri[piano], fp[0], ry1, fp[2], fp[3]):
				lati.append("sud %.2f" % (fp[3] - ry1))
			if lati.size() > 0:
				sporgono.append("%s (%s, %s): %s" % [id, v["nodo"], v.get("fonte", ""), ", ".join(lati)])
		var dentro := 0.0
		for w in muri[piano]:
			var ox := minf(fp[2], w[2]) - maxf(fp[0], w[0])
			var oy := minf(fp[3], w[3]) - maxf(fp[1], w[1])
			if ox > 0 and oy > 0:
				dentro = maxf(dentro, minf(ox, oy))
		if dentro > TOLL_MURO:
			nei_muri.append("%s (%s): %.2f m" % [id, v["nodo"], dentro])
	print("\n== Arredi che sporgono dal proprio ingombro di più di %.2f m: %d" % [TOLL, sporgono.size()])
	for s in sporgono:
		print("  ", s)
	print("\n== Arredi che entrano in un muro di più di %.2f m: %d" % [TOLL_MURO, nei_muri.size()])
	for s in nei_muri:
		print("  ", s)

	# ---------------------------------------------------------------- luoghi della simulazione
	var luoghi: Dictionary = routine.get("luoghi", {})
	var dentro_arredi := []
	var senza_seduta := []
	var per_piano := {}           # piano → [[id, è una seduta, collisioni, impronta]]
	for v in voci:
		var id := String(v["id"])
		var seduta := false
		for e in v.get("etichette", []):
			if e in ETICHETTE_SEDUTA:
				seduta = true
		if not per_piano.has(v["piano"]):
			per_piano[v["piano"]] = []
		per_piano[v["piano"]].append([id, seduta, collisioni.get(id, []), impronte.get(id, [])])
	for nome in luoghi:
		if nome in LUOGHI_DI_COSE:
			continue
		var l: Dictionary = luoghi[nome]
		var piano := String(l["piano"])
		for pt in l["punti"]:
			var x := float(pt[0])
			var y := float(pt[1])
			var seduto := false
			var sotto := ""
			for a in per_piano.get(piano, []):
				for r in a[2]:
					if x > r[0] + 0.05 and x < r[2] - 0.05 and y > r[1] + 0.05 and y < r[3] - 0.05:
						if a[1]:
							seduto = true
						elif sotto == "":
							sotto = a[0]
				var fp: Array = a[3]
				if a[1] and not seduto and fp.size() > 0:
					if x > fp[0] - 0.15 and x < fp[2] + 0.15 and y > fp[1] - 0.15 and y < fp[3] + 0.15:
						seduto = true
			if sotto != "":
				dentro_arredi.append("%s (%s %.2f, %.2f) dentro %s" % [nome, piano, x, y, sotto])
			if nome in SEDUTE and not seduto:
				senza_seduta.append("%s (%s %.2f, %.2f)" % [nome, piano, x, y])
	print("\n== Luoghi della simulazione dentro un arredo che ingombra: %d" % dentro_arredi.size())
	for s in dentro_arredi:
		print("  ", s)
	# i mobili che la pianta non ha: quanti luoghi hanno a meno di 30 cm (lì la simulazione può passarci attraverso)
	var vicini := []
	for v in voci:
		if String(v.get("fonte", "")) != "dettaglio" or not collisioni.has(String(v["id"])):
			continue
		for nome in luoghi:
			if nome in LUOGHI_DI_COSE or String(luoghi[nome]["piano"]) != String(v["piano"]):
				continue
			for pt in luoghi[nome]["punti"]:
				for r in collisioni[String(v["id"])]:
					if float(pt[0]) > r[0] - 0.3 and float(pt[0]) < r[2] + 0.3 and float(pt[1]) > r[1] - 0.3 and float(pt[1]) < r[3] + 0.3:
						var e := "%s ↔ %s (%.2f, %.2f)" % [v["id"], nome, pt[0], pt[1]]
						if not e in vicini:
							vicini.append(e)
	print("\n== Mobili fuori pianta a meno di 30 cm da un luogo della simulazione (se è una sedia è voluto): %d" % vicini.size())
	for s2 in vicini:
		print("  ", s2)
	print("\n== Sedute dei luoghi senza una sedia, un letto o un divano sotto: %d" % senza_seduta.size())
	for s in senza_seduta:
		print("  ", s)

	# ---------------------------------------------------------------- arredi fuori pianta
	var fuori := []
	for v in voci:
		if String(v.get("fonte", "")) == "dettaglio" and str(v.get("collisione", "")) != "nessuna":
			fuori.append(String(v["id"]))
	print("\n== Arredi con collisione che vengono dalle tavole di dettaglio e la pianta non ha (la simulazione non li vede): %d" % fuori.size())
	var celle := fuori.filter(func(i): return String(i).begins_with("cella_"))
	print("  nelle 32 celle: %d (armadietti, tavolino, sgabelli)" % celle.size())
	print("  altrove: ", ", ".join(fuori.filter(func(i): return not String(i).begins_with("cella_"))))

	# ---------------------------------------------------------------- costo
	print("\n== Costo della scena")
	print("  costruzione %.0f ms; %d arredi, %d punti; %d mesh (%d risorse condivise), %d superfici, %d triangoli; %d corpi con %d forme (%d condivise)" % [
		st["tempo_ms"], st["arredi"], st["punti"], st["mesh"], st["mesh_condivise"], st["superfici"], st["triangoli"], st["corpi"], st["forme"], st["forme_condivise"]])
	for p in st["per_piano"]:
		var c: Dictionary = st["per_piano"][p]
		print("  %s: %d arredi, %d mesh, %d superfici, %d triangoli" % [p, c["arredi"], c["mesh"], c["superfici"], c["triangoli"]])

	print("")
	for a in avvisi:
		print("AVVISO: ", a)
	for e in errori:
		print("ERRORE: ", e)
	print("prova_arredi: %s (%d errori, %d avvisi)" % ["tutto a posto" if errori.is_empty() else "NON VA", errori.size(), avvisi.size()])
	arredi.queue_free()
	quit(0 if errori.is_empty() else 1)


# area del rettangolo r ([x, y, w, h]) coperta dalle impronte, a campioni di 5 cm
func _copertura(r: Array, tutte: Array) -> float:
	var passo := 0.05
	var impronte := []
	for f in tutte:
		if f[0] < r[0] + r[2] and f[2] > r[0] and f[1] < r[1] + r[3] and f[3] > r[1]:
			impronte.append(f)
	if impronte.is_empty():
		return 0.0
	var nx := maxi(1, int(r[2] / passo))
	var ny := maxi(1, int(r[3] / passo))
	var dentro := 0
	for i in nx:
		var x: float = r[0] + (i + 0.5) * r[2] / nx
		for j in ny:
			var y: float = r[1] + (j + 0.5) * r[3] / ny
			for f in impronte:
				if x >= f[0] and x <= f[2] and y >= f[1] and y <= f[3]:
					dentro += 1
					break
	return float(dentro) / (nx * ny)


# il rettangolo è l'ingombro di una scala o del montacarichi (sono dell'edificio)?
func _scala(routine: Dictionary, r: Array) -> bool:
	for c in routine.get("collegamenti", []):
		var g: Array = c["ingombro"]
		if absf(float(g[0]) - r[0]) < 0.011 and absf(float(g[1]) - r[1]) < 0.011 and absf(float(g[2]) - r[2]) < 0.011:
			return true
	return false


# la striscia [x0, y0, x1, y1] arriva a un muro (lo tocca o ci entra)?
func _muro_fino(muri: Array, x0: float, y0: float, x1: float, y1: float) -> bool:
	for w in muri:
		if x0 <= w[2] + 0.06 and x1 >= w[0] - 0.06 and y0 <= w[3] + 0.06 and y1 >= w[1] - 0.06:
			return true
	return false


func _aabb_globale(n: Node) -> AABB:
	var out := AABB()
	var vuoto := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).mesh.get_aabb()
		vuoto = false
	for c in n.get_children():
		var a := _aabb_globale(c)
		if a.size != Vector3.ZERO:
			out = a if vuoto else out.merge(a)
			vuoto = false
	return out


func _leggi(p: String) -> Array:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		errori.append("non trovo " + p)
		return []
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Array else []
