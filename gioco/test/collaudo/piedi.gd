extends Node
## Piedi — il personaggio che controllo va da dov'è a un punto di pianta, anche su un altro piano, SOLO con i tasti:
## quelli di movimento (rispetto allo schermo: i due giusti per la vista isometrica, test/isometrica/tasti_vista.gd;
## e Maiusc per correre), E per aprire le porte che trova chiuse
## sul cammino, le scale a rampa salite camminando. Niente spostamenti di colpo. Il percorso lo calcola la griglia
## della simulazione (Sim.percorso: prima il profilo «detenuto», che non passa da stanze vietate e porte chiuse ai
## detenuti, poi «agente»); le scale le segue lungo Edificio.percorso_collegamento, come le persone della simulazione.
## Usa gli attrezzi di test/via1/attrezzi.gd (att): tasti, interazioni, tempo.
##
## Tiene i conti: secondi veri camminati, metri, porte aperte, chi l'ha visto (il massimo dell'indicatore) per ogni
## tratto, per il rapporto della prova.

const AVANTI := 0.6            # metri: il punto del percorso verso cui si guarda, davanti a dove si è
const ARRIVO := 0.2            # metri dalla meta per dire arrivato
const PORTA_A := 1.25          # metri dalla porta (lungo il percorso) a cui ci si ferma ad aprirla
const SUL_CAMMINO := 0.6       # una porta il cui centro è così vicino al percorso è sul cammino
const FERMO := 1.6             # secondi senza avanzare: incastrato
const TastiVista := preload("res://test/isometrica/tasti_vista.gd")

var att: Node
## Il registro dell'ultimo vai(): { metri, secondi, porte: [id], problemi: [testo], profilo }
var ultimo: Dictionary = {}
## Totali per personaggio: secondi veri camminati, metri.
var totali: Dictionary = {}
## Se vera, ogni vai() scrive i tratti del percorso (per mettere a punto: -- --traccia).
var traccia := "--traccia" in OS.get_cmdline_user_args()


func _init(attrezzi: Node) -> void:
	att = attrezzi


# ================================================================================================ percorso

## I tratti per andare dal personaggio alla meta: [{ tipo: "c", piano, punti: [Vector2] } | { tipo: "s", id, da, a,
## punti: [Vector3] }]. Vuoto se non c'è strada.
func tratti(p: String, piano: String, x: float, y: float, profili: Array = ["detenuto", "agente"]) -> Array:
	var g: Giocatore = att.g(p)
	var q := g.pianta()
	var pi := g.piano()
	var primo := []
	for prof in profili:
		var r: Array = Sim.percorso(pi, q.x, q.y, piano, x, y, prof)
		if r.is_empty():
			# la partenza è forse in una cella piena (accanto a un arredo): si prova un po' più in là
			for d in [Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
				r = Sim.percorso(pi, q.x + d.x, q.y + d.y, piano, x, y, prof)
				if not r.is_empty():
					break
		if r.is_empty():
			continue
		var t := _tratti(r, pi, q)
		for tr in t:
			if tr["tipo"] == "c":
				tr["punti"] = _senza_ghirigori(String(tr["piano"]), tr["punti"])
		ultimo["profilo"] = prof
		# il profilo «agente» passa da porte che il personaggio non apre (chiuse a chiave, grate fisse): si scarta
		var chiuse := _porte_che_non_apre(p, t)
		if chiuse.is_empty():
			return t
		ultimo["profilo"] = "%s (scartato: %s)" % [prof, ", ".join(chiuse)]
		if primo.is_empty():
			primo = t
	return primo


## Il percorso della simulazione, accanto a una porta, passa a volte da un nodo della griglia contro il muro e poi
## torna indietro al punto davanti alla porta (uno zig-zag di meno di un metro: le persone della simulazione non
## hanno collisioni, un giocatore lì si incastra nello stipite). Chi cammina davvero taglia: si toglie il punto
## quando subito dopo si torna indietro di poco e fra il punto prima e quello dopo c'è strada libera, anche ai lati.
func _senza_ghirigori(piano: String, punti: Array) -> Array:
	var out: Array = punti.duplicate()
	var i := 1
	while i < out.size() - 1:
		var a: Vector2 = out[i - 1]
		var b: Vector2 = out[i]
		var c: Vector2 = out[i + 1]
		var torna := (b - a).dot(c - b) < 0.0 and b.distance_to(c) < 1.0 and a.distance_to(c) > 0.3
		if torna and _strada_larga(piano, a, c):
			out.remove_at(i)
		else:
			i += 1
	return out


func _strada_larga(piano: String, a: Vector2, c: Vector2) -> bool:
	var lato := (c - a).normalized().orthogonal() * 0.3
	for d in [Vector2.ZERO, lato, -lato]:
		if not Sim.linea_libera(piano, a.x + d.x, a.y + d.y, c.x + d.x, c.y + d.y):
			return false
	return true


## Le porte sul cammino dei tratti che il personaggio non può aprire (e non sono già aperte).
func _porte_che_non_apre(p: String, t: Array) -> Array:
	var out := []
	for tr in t:
		var piani: Array = [tr["piano"]] if tr["tipo"] == "c" else [tr["da"], tr["a"]]
		var punti: Array = tr["punti"] if tr["tipo"] == "c" else (tr["punti"] as Array).map(func(v: Vector3) -> Vector2: return Vector2(v.x, v.z))
		for pr in porte_sul_cammino(piani, punti):
			var id := String(pr["id"])
			if not Gioco.porte.aperta(id) and Gioco.porte.motivo(p, id) != "":
				out.append(id)
	return out


func _tratti(r: Array, piano0: String, q0: Vector2) -> Array:
	var out := []
	var cur := {"tipo": "c", "piano": piano0, "punti": [q0]}
	for pt in r:
		if pt.has("collegamento"):
			var id := String(pt["collegamento"])
			var linea: PackedVector3Array = Gioco.edificio().percorso_collegamento(id, String(cur["piano"]), String(pt["piano"]))
			var s := {"tipo": "s", "id": id, "da": cur["piano"], "a": pt["piano"], "punti": Array(linea)}
			# Il tratto a piedi finisce dove comincia la scala: i punti della griglia dentro la tromba (l'ingombro del
			# collegamento: i punti d'ingresso delle piante ci cadono dentro) si tolgono. Nelle scale a due rampe il
			# primo e l'ultimo punto della linea stanno sullo stesso pianerottolo di piano, uno per rampa: ci si arriva
			# passando prima dal punto della rampa che si ha di fianco, che sul pianerottolo c'è a ogni piano.
			var ingombro := _ingombro(id)
			cur["punti"] = (cur["punti"] as Array).filter(func(v: Vector2) -> bool: return not ingombro.has_point(v))
			if cur["punti"].is_empty():
				cur["punti"] = [q0]
			if not linea.is_empty():
				var a0 := Vector2(linea[0].x, linea[0].z)
				var a1 := Vector2(linea[linea.size() - 1].x, linea[linea.size() - 1].z)
				if a0.distance_to(a1) < 2.5:
					cur["punti"].append(a1)
				cur["punti"].append(a0)
			out.append(cur)
			out.append(s)
			var p1 := Vector2(linea[linea.size() - 1].x, linea[linea.size() - 1].z) if not linea.is_empty() else Vector2(float(pt["x"]), float(pt["y"]))
			cur = {"tipo": "c", "piano": pt["piano"], "punti": [p1], "ingombro": ingombro}
		else:
			var v := Vector2(float(pt["x"]), float(pt["y"]))
			if cur.has("ingombro") and (cur["ingombro"] as Rect2).has_point(v):
				continue          # dopo la scala: i punti della griglia ancora dentro la tromba
			cur.erase("ingombro")
			if (cur["punti"] as Array).is_empty() or (cur["punti"].back() as Vector2).distance_to(v) > 0.05:
				cur["punti"].append(v)
	out.append(cur)
	for tr in out:
		if tr["tipo"] == "c":
			tr["punti"] = _dritto_per_le_porte(String(tr["piano"]), tr["punti"])
	return out


## Dove la spezzata passa per una porta, la si fa passare dritta per il centro del vano: un punto 0,6 m prima e uno
## 0,6 m dopo, sulla perpendicolare al muro (la griglia taglia gli angoli dei vani, e il corpo si incastra negli
## stipiti).
func _dritto_per_le_porte(piano: String, punti: Array) -> Array:
	var out := [punti[0]]
	for i in range(punti.size() - 1):
		var a: Vector2 = punti[i]
		var b: Vector2 = punti[i + 1]
		var attraversate := []
		for pr in porte_sul_cammino([piano], [a, b], 0.8):
			var porta: Porta = Gioco.edificio().porta(String(pr["id"]))
			var ap: Dictionary = _apertura(String(pr["id"]))
			var n := Vector2(0, 1) if ap["ax"] == "h" else Vector2(1, 0)
			if (b - a).dot(n) < 0.0:
				n = -n
			attraversate.append([float(pr["s"]), porta.centro - n * 0.6, porta.centro + n * 0.6])
		attraversate.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
		for t in attraversate:
			out.append(t[1])
			out.append(t[2])
		out.append(b)
	return out


func _apertura(id: String) -> Dictionary:
	var parti := id.split(":")
	return Mondo.piante["piani"][parti[0]]["aperture"][int(parti[1])]


## L'ingombro di un collegamento (scale, montacarichi) in pianta, un po' allargato.
func _ingombro(id: String) -> Rect2:
	for c in Mondo.piante.get("collegamenti", []):
		if c.get("id") == id:
			var r: Array = c["ingombro"]
			return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])).grow(0.15)
	return Rect2()


## Le porte sul cammino di una spezzata (sui piani dati): [{ id, s: metri dall'inizio }], in ordine. Una porta è sul
## cammino se la spezzata attraversa il suo muro dentro il vano (le aperture di piante.json: asse, quota, da, a).
func porte_sul_cammino(piani: Array, punti: Array, margine: float = 0.05) -> Array:
	var out := []
	var e := Gioco.edificio()
	for id in e.porte():
		var porta: Porta = e.porte()[id]
		if not porta.piano in piani or not porta.tipo in ["d", "bd", "g", "r"] or Gioco.porte.tipo(id) == "fissa":
			continue
		var parti := String(id).split(":")
		if parti.size() != 2 or not parti[1].is_valid_int():
			continue
		var ap: Dictionary = Mondo.piante["piani"][porta.piano]["aperture"][int(parti[1])]
		var c := float(ap["c"])
		var lo := minf(float(ap["a"]), float(ap["b"])) - margine
		var hi := maxf(float(ap["a"]), float(ap["b"])) + margine
		var s := 0.0
		for i in range(punti.size() - 1):
			var a: Vector2 = punti[i]
			var b: Vector2 = punti[i + 1]
			# coordinata lungo la normale al muro (n) e lungo il muro (t)
			var na := a.y if ap["ax"] == "h" else a.x
			var nb := b.y if ap["ax"] == "h" else b.x
			if (na - c) * (nb - c) <= 0.0 and absf(na - nb) > 0.0001:
				var k := (c - na) / (nb - na)
				var x := a.lerp(b, k)
				var t := x.x if ap["ax"] == "h" else x.y
				var dentro := t >= lo + margine - 0.05 and t <= hi - margine + 0.05
				# fuori dal vano (la griglia taglia l'angolo) vale solo se i due capi stanno nelle due stanze della porta
				if t >= lo and t <= hi and (dentro or _fra_le_stanze(id, porta.piano, a, b)):
					out.append({"id": id, "s": s + a.distance_to(x)})
					break
			s += a.distance_to(b)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["s"]) < float(y["s"]))
	return out


func _fra_le_stanze(id: String, piano: String, a: Vector2, b: Vector2) -> bool:
	var stanze: Array = Gioco.porte.voce(id).get("stanze", [])
	var sa := String(Mondo.stanza(piano, a.x, a.y).get("id", ""))
	var sb := String(Mondo.stanza(piano, b.x, b.y).get("id", ""))
	return sa != sb and sa in stanze and sb in stanze


## Si può fare un passo in quella direzione (pianta) senza urtare? Si prova con un cilindro grande come il giocatore
## ma fra 35 cm e 1,55 m da terra: i gradini e le rampe non contano (li sale il giocatore), gli architravi delle porte
## nemmeno; muri, stipiti, arredi e ringhiere sì.
func _libero(g: Giocatore, d: Vector2, passo: float = 0.45) -> bool:
	if _forma_prova == null:
		_forma_prova = CylinderShape3D.new()
		_forma_prova.radius = Giocatore.RAGGIO - 0.03       # già a contatto con un muro non deve sembrare chiuso tutto
		_forma_prova.height = 1.2
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _forma_prova
	q.transform = Transform3D(Basis.IDENTITY, g.global_position + Vector3.UP * 0.95)
	q.motion = Vector3(d.x, 0.0, d.y) * passo
	q.collision_mask = Mondo.STRATO_MONDO
	q.exclude = [g.get_rid()]
	var r := g.get_world_3d().direct_space_state.cast_motion(q)
	return r.size() < 1 or r[0] >= 0.999


var _forma_prova: CylinderShape3D


## La direzione più vicina a `d` in cui si può andare (fino a 100° di lato), preferendo il lato già scelto.
func _schiva(g: Giocatore, d: Vector2) -> Vector2:
	if _libero(g, d):
		return d
	for a in [20.0, 40.0, 60.0, 80.0, 100.0]:
		for segno in [_lato, -_lato]:
			var d2 := d.rotated(deg_to_rad(a * segno))
			if _libero(g, d2):
				_lato = segno
				return d2
	return d


var _lato := 1.0
var _incastrato := ""


# ================================================================================================ camminare

## Va alla meta (piano, x, y) camminando (correndo, se `corsa`). true se ci arriva. Se `smetti` diventa vera si ferma
## prima (e restituisce true).
func vai(p: String, piano: String, x: float, y: float, corsa: bool = true, smetti: Callable = Callable(), profili: Array = ["detenuto", "agente"]) -> bool:
	ultimo = {"metri": 0.0, "secondi": 0.0, "porte": [], "problemi": [], "profilo": ""}
	if Gioco.mio() != p:
		return att.ok(false, "vai: non controllo %s" % p)
	var t0 := Time.get_ticks_msec()
	var ok := true
	# incastrato (un tavolo, uno stipite): un passo indietro e si rifà la strada da dove si è, fino a tre volte
	for rifai in 4:
		_incastrato = ""
		var t := tratti(p, piano, x, y, profili)
		if t.is_empty():
			var q: Vector2 = att.g(p).pianta()
			return att.ok(false, "%s: nessuna strada da %s %.1f,%.1f a %s %.1f,%.1f" % [p, att.g(p).piano(), q.x, q.y, piano, x, y])
		if traccia:
			for tr in t:
				att.nota("   tratto %s %s: %s" % [tr["tipo"], tr.get("piano", "%s %s>%s" % [tr.get("id"), tr.get("da"), tr.get("a")]),
					" ".join((tr["punti"] as Array).map(func(v: Variant) -> String:
						return "(%.2f,%.2f)" % [v.x, v.y] if v is Vector2 else "(%.2f,%.2f,%.2f)" % [v.x, v.z, v.y]))])
		ok = true
		for tr in t:
			if smetti.is_valid() and smetti.call():
				break
			if tr["tipo"] == "c":
				ok = await _segui(p, [String(tr["piano"])], tr["punti"], corsa, smetti)
			else:
				ok = await _scala(p, tr, corsa)
			if not ok:
				break
		if ok or _incastrato == "":
			break
		att.nota("%s: rifà la strada (%s)" % [p, _incastrato])
		await _di_lato(att.g(p), rifai + 2)
	if not ok and _incastrato != "":
		att.ok(false, _incastrato)
	TastiVista.lascia()
	Input.action_release("corri")
	var sec := (Time.get_ticks_msec() - t0) / 1000.0
	ultimo["secondi"] = sec
	var tot: Dictionary = totali.get(p, {"secondi": 0.0, "metri": 0.0})
	tot["secondi"] = float(tot["secondi"]) + sec
	tot["metri"] = float(tot["metri"]) + float(ultimo["metri"])
	totali[p] = tot
	await att.reale(0.15)
	return ok


## Segue una spezzata (su un piano, o su una scala fra due: le porte di tutti e due).
func _segui(p: String, piani: Array, punti: Array, corsa: bool, smetti: Callable) -> bool:
	if punti.size() < 2:
		return true
	var g: Giocatore = att.g(p)
	var piano: String = piani[0]
	var porte := porte_sul_cammino(piani, punti)
	var lungo := _lunghezze(punti)
	var tot: float = lungo[lungo.size() - 1]
	var i := 0                       # segmento corrente
	var s_meglio := -1.0
	var fermo_da := 0.0
	var tentativi := 0
	var prima := g.pianta()
	while true:
		if smetti.is_valid() and smetti.call():
			return true
		if not Gioco.giornata.in_corso():
			TastiVista.lascia()
			return att.ok(false, "%s: la giornata è finita mentre camminava (%s)" % [p, Gioco.giornata.esito().get("motivo", "")])
		var q := g.pianta()
		ultimo["metri"] = float(ultimo["metri"]) + q.distance_to(prima)
		prima = q
		# dove sono lungo la spezzata (solo avanti, al più tre segmenti più in là)
		var s_q := 0.0
		var d_min := INF
		for k in range(i, mini(i + 4, punti.size() - 1)):
			var c := Geometry2D.get_closest_point_to_segment(q, punti[k], punti[k + 1])
			var d := c.distance_to(q)
			if d < d_min - 0.01:
				d_min = d
				i = k
				s_q = float(lungo[k]) + (punti[k] as Vector2).distance_to(c)
		if q.distance_to(punti[punti.size() - 1]) < ARRIVO or s_q >= tot - 0.05 and q.distance_to(punti[punti.size() - 1]) < 0.8:
			break
		# una porta chiusa davanti: la si apre
		if not porte.is_empty():
			var pr: Dictionary = porte[0]
			var porta: Porta = Gioco.edificio().porta(String(pr["id"]))
			if s_q > float(pr["s"]) + 0.5 or q.distance_to(porta.centro) > 3.0 and s_q > float(pr["s"]):
				porte.pop_front()
				continue
			if float(pr["s"]) - s_q < PORTA_A and not porta.aperta and g.piano() == porta.piano:
				TastiVista.lascia()
				if not await apri_porta(p, String(pr["id"])):
					return false
				fermo_da = 0.0
				continue
		# avanti verso un punto un po' più in là sul percorso, girando attorno a quello che si urterebbe
		var meta := _punto_a(punti, lungo, minf(s_q + AVANTI, tot))
		var d2 := _schiva(g, (meta - q).normalized())
		if corsa:
			Input.action_press("corri")
		TastiVista.premi_verso(g, Mondo.rot_y(rad_to_deg(atan2(d2.y, d2.x))))
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		if s_q > s_meglio + 0.05:
			s_meglio = s_q
			fermo_da = 0.0
		else:
			fermo_da += dt
		if fermo_da > FERMO:
			TastiVista.lascia()
			tentativi += 1
			if tentativi > 3:
				# vai() rifà la strada da qui
				_incastrato = "%s resta incastrato in %s a %.2f, %.2f (stanza %s) andando a %.2f, %.2f" % [p, piano, q.x, q.y,
					Mondo.stanza(piano, q.x, q.y).get("id", "?"), meta.x, meta.y]
				return false
			ultimo["problemi"].append("incastrato a %.1f,%.1f" % [q.x, q.y])
			att.nota("%s si incastra a %.2f, %.2f (%s): si sposta di lato (tentativo %d)" % [p, q.x, q.y, Mondo.stanza(piano, q.x, q.y).get("id", "?"), tentativi])
			# una porta chiusa a tiro? la si apre
			var t := String(att.a_tiro())
			if t.begins_with("porta:") and not Gioco.porte.aperta_qui(t.trim_prefix("porta:")):
				await apri_porta(p, t.trim_prefix("porta:"))
			else:
				await _di_lato(g, tentativi)
			fermo_da = 0.0
			s_meglio = -1.0
	return true


## Un passo indietro e uno di lato (a sinistra o a destra del corpo, a seconda di `n`).
func _di_lato(g: Giocatore, n: int) -> void:
	var rot := g.rotation.y
	TastiVista.premi_verso(g, rot + PI)
	await att.reale(0.15)
	TastiVista.premi_verso(g, rot + (PI / 2.0 if n % 2 == 1 else -PI / 2.0))
	await att.reale(0.25 + 0.1 * n)
	TastiVista.lascia()
	g.rotation.y = rot


func _lunghezze(punti: Array) -> Array:
	var out := [0.0]
	for k in range(1, punti.size()):
		out.append(float(out[k - 1]) + (punti[k - 1] as Vector2).distance_to(punti[k]))
	return out


func _punto_a(punti: Array, lungo: Array, s: float) -> Vector2:
	for k in range(punti.size() - 1):
		if s <= float(lungo[k + 1]):
			var l: float = float(lungo[k + 1]) - float(lungo[k])
			return (punti[k] as Vector2).lerp(punti[k + 1], 0.0 if l < 0.001 else (s - float(lungo[k])) / l)
	return punti[punti.size() - 1]


## Sale o scende una scala a rampa camminando lungo la sua linea.
func _scala(p: String, tr: Dictionary, corsa: bool) -> bool:
	var linea: Array = tr["punti"]
	if linea.is_empty():
		return att.ok(false, "%s: la scala %s non ha una linea da %s a %s" % [p, tr["id"], tr["da"], tr["a"]])
	var punti := []
	for v: Vector3 in linea:
		punti.append(Vector2(v.x, v.z))
	var ok := await _segui(p, [String(tr["da"]), String(tr["a"])], punti, corsa, Callable())
	var g: Giocatore = att.g(p)
	if ok and g.piano() != String(tr["a"]):
		return att.ok(false, "%s: dopo la scala %s è al piano %s e non %s (quota %.2f)" % [p, tr["id"], g.piano(), tr["a"], g.global_position.y])
	return ok


## Apre la porta davanti (girandosi verso di lei, E «Apri»). false (con il motivo) se non si apre.
func apri_porta(p: String, id: String) -> bool:
	var porta: Porta = Gioco.edificio().porta(id)
	if porta.aperta:
		return true
	var m: String = Gioco.porte.motivo(p, id)
	if m != "":
		ultimo["problemi"].append("porta %s: %s" % [id, m])
		return att.ok(false, "%s non può aprire la porta %s (%s): %s" % [p, id, Gioco.porte.voce(id).get("stanze", []), m])
	await att.guarda(p, porta.centro.x, porta.centro.y)
	for tentativo in 3:
		if await att.finche(func() -> bool: return att.a_tiro() == "porta:" + id, 1.0):
			await att.premi("interagisci")
			if await att.finche(func() -> bool: return porta.aperta, 1.5):
				ultimo["porte"].append(id)
				await att.reale(0.15)
				return true
		# a tiro c'è altro (una persona, un arredo): un passo più vicino e di nuovo
		var g: Giocatore = att.g(p)
		TastiVista.premi_verso(g, g.rotation.y)
		await att.reale(0.12)
		TastiVista.lascia()
		await att.guarda(p, porta.centro.x, porta.centro.y)
	return att.ok(false, "%s non riesce ad aprire la porta %s: a tiro c'è «%s» (%s)" % [p, id, att.a_tiro(), att.azioni_a_tiro()])


## Va accanto a un punto e si gira verso `guarda_a` (per usare un interagibile).
func vai_e_guarda(p: String, piano: String, x: float, y: float, gx: float, gy: float, corsa: bool = true) -> bool:
	var ok := await vai(p, piano, x, y, corsa)
	if ok:
		await att.guarda(p, gx, gy)
	return ok


## Va da una persona della simulazione che si può muovere (la rincorre, ricalcolando la strada) finché non è a tiro
## l'interagibile `id_base@<persona>`; true se lo è. `max_s` secondi di gioco al massimo.
func raggiungi_persona(p: String, pid: int, id_base: String, max_s: float = 60.0) -> bool:
	var g: Giocatore = att.g(p)
	var limite := Time.get_ticks_msec() + int(max_s * 1000.0)
	var voluto := "%s@%d" % [id_base, pid]
	while Time.get_ticks_msec() < limite:
		if not Gioco.giornata.in_corso():
			return false
		var pe: Dictionary = Sim.persona_id(pid)
		if pe.is_empty() or not pe.get("visibile", false):
			return false
		var c := Vector2(float(pe["x"]), float(pe["y"]))
		if String(pe.get("piano", "")) == g.piano() and g.pianta().distance_to(c) < 1.4:
			TastiVista.lascia()
			await att.guarda(p, c.x, c.y)
			if att.a_tiro() == voluto:
				return true
		# verso dove è adesso; se intanto si sposta di due metri, si ricalcola la strada
		var ok := await vai(p, String(pe["piano"]), c.x, c.y, true, func() -> bool:
			var pe2: Dictionary = Sim.persona_id(pid)
			var c2 := Vector2(float(pe2.get("x", 0)), float(pe2.get("y", 0)))
			return g.pianta().distance_to(c2) < 1.3 or c2.distance_to(c) > 2.0)
		if not ok:
			return false
	return false
