extends Node
## Prova delle inferriate sui corridoi (strumenti/inferriate.js; ARCHITETTURA.md, «Le inferriate sui corridoi»), senza
## schermo: dati, edificio con gli arredi, griglie della simulazione.
## Uso: strumenti/prova.sh res://test/edificio/prova_inferriate.tscn
##
##  1. dati: le inferriate stanno in fondo alle aperture di ogni piano (gli id delle porte non cambiano: ogni Porta
##     dell'edificio è ancora su un'apertura da porta); ognuna è in un muro fra una stanza e un passaggio, larga
##     1,20–2,40 m; ogni stanza di PREVISTE ne ha almeno una (quelle di ESCLUSE no, con il motivo);
##  2. griglie: quelle del cammino (agente, detenuto, visitatore) sono identiche a quelle della pianta «di prima» (le
##     inferriate rimesse muro pieno); quella della vista cambia solo nei vani delle inferriate; per ogni inferriata
##     normale un punto del passaggio e uno della stanza, uno di fronte all'altro, prima non si vedevano e ora sì
##     (SimGriglie e Sim.linea_libera, quella di Sim.vede e dello Sguardo); per quelle alte né prima né dopo;
##  3. davanti a ogni inferriata, entro PROFONDO dalle facce del muro e fra il davanzale e la cima, non c'è niente:
##     arredi (alti o appesi), porte (telaio e anta in tutte le posizioni fra chiusa e aperta), telecamere; e niente
##     tocca il telaio, le sbarre e i davanzali;
##  4. fisica: non ci si passa (raggi sullo strato del mondo a ogni altezza fino a 2,2 m, in tre punti del vano: li
##     ferma qualcosa, così anche chi è accovacciato, gli oggetti e la telecamera del giocatore), ma lo sguardo sì
##     (sullo strato della vista, ad altezza d'occhi, niente; per le inferriate alte sì); il davanzale è a
##     DAVANZALE_INFERRIATA, la cima a ALTO_PORTA delle porte e sopra c'è il muro;
##  5. occlusori: nessuno copre il vano (da lì si vede dentro), il muro sotto e sopra sì;
##  6. prestazioni: le inferriate non aggiungono MeshInstance3D all'edificio (sono fuse nelle mesh dei piani) e poche
##     superfici; stampa i triangoli in più. E i soffitti (bocchette dell'aria, luci, condotti) sono quelli di prima.
## Esce con 0 se va tutto bene.

const Muri = preload("res://src/edificio/muri.gd")

const PROFONDO := 0.35                  # m dalle facce del muro: qui davanti non ci deve essere niente
const RAGGI := 0.45                     # m dall'asse del muro: da dove partono i raggi della prova di fisica
const PASSAGGI := {
	"s": ["corr_serv", "disimpegno_s", "pian_s4"],
	"pt": ["corr_b", "corr_c", "corr_d", "corr_d_est", "nodo_ovest", "nodo_est", "sala_comune", "disimpegno_o",
		"disimpegno_e", "pian_s4", "atrio"],
	"p1": ["corr_c1", "corr_d1", "ballatoi", "nodo_ovest_p1", "disimpegno_p1o", "disimpegno_p1", "bussola"],
}
## Le stanze che danno su un passaggio e hanno (almeno) un'inferriata.
const PREVISTE := {
	"s": ["centrale", "scivolo", "lavanderia", "deposito"],
	"pt": ["docce", "biancheria", "mensa", "cucina", "dispensa", "officina", "visite", "controllo", "matricola",
		"biblioteca", "infermeria", "spaccio", "posta"],
	"p1": ["sala_comune_p1", "biancheria_p1", "sala_controllo", "tvcc", "armeria", "spogliatoio", "ristoro",
		"archivio", "direttore", "segreteria", "uffici"],
}
## Quelle che danno su un passaggio e non ne hanno, e perché (le scale, il montacarichi, le celle non contano).
const ESCLUSE := {
	"s:contatori": "locale tecnico; sul corridoio 2,40 m di muro con la porta in mezzo (via 1, passo 5)",
	"s:generatore": "locale tecnico; sul pianerottolo della S4 solo la porta e un pezzo di muro (via 1, passi 15–16)",
	"s:isolamento": "ha già la grata del posto agente (A29) e il cancello sul corridoio",
	"pt:pulizie": "ripostiglio: sul nodo ovest solo la porta",
	"pt:box": "ha già il vetro e la porta sul nodo est",
	"pt:baia": "ha già il cancello sul pianerottolo della S4",
	"pt:perquisizione": "ha già la porta a sbarre; accanto non c'è 1,20 m di muro libero",
	"pt:portineria": "ha già l'inferriata dello sportello (A30) e il vetro sull'atrio",
	"p1:deposito_p1": "ripostiglio: sul nodo ovest solo la porta",
	"p1:sala_controllo_b": "ha già il vetro sulla bussola",
	"p1:bagni_p1": "gabinetti",
}

var edificio: Node
var arredi: Node
var fallite: PackedStringArray = []
var _scatole: Array = []                # [piano, AABB, nome] di arredi, porte (aperte e chiuse), telecamere


func ok(cond: bool, testo: String) -> bool:
	print(("  ok    " if cond else "  NO    ") + testo)
	if not cond:
		fallite.append(testo)
	return cond


func _ready() -> void:
	get_tree().create_timer(900.0, true, false, true).timeout.connect(func() -> void:
		print("TEMPO SCADUTO")
		get_tree().quit(1))
	var dopo: Dictionary = Mondo.piante
	var prima := _pianta_di_prima(dopo)

	print("\n--- 1. dati")
	var inferriate := _dati(dopo)

	print("\n--- 2. griglie della simulazione")
	_griglie(prima, dopo, inferriate)

	print("\n--- 6. prestazioni: l'edificio con le inferriate rimesse muro pieno, per contare")
	Mondo.piante = prima
	var e0: Node = load("res://scene/edificio.tscn").instantiate()
	add_child(e0)
	var conto_prima := _conta(e0)
	var soffitti_prima: Dictionary = e0.statistiche.get("soffitti", {})
	await get_tree().process_frame
	e0.free()
	Mondo.piante = dopo
	edificio = load("res://scene/edificio.tscn").instantiate()
	add_child(edificio)
	var conto_dopo := _conta(edificio)
	_porte_al_loro_posto(dopo)
	var soffitti_dopo: Dictionary = edificio.statistiche.get("soffitti", {})
	for cosa in soffitti_prima:
		ok(soffitti_prima[cosa] == soffitti_dopo.get(cosa, {}), "%s dei soffitti: nelle stesse stanze di prima (le bocchette dell'aria non spariscono)" % cosa)
	print("  prima: %s\n  dopo:  %s" % [conto_prima, conto_dopo])
	ok(conto_dopo["mesh"] <= conto_prima["mesh"], "nessuna MeshInstance3D in più nell'edificio (%d → %d)" % [conto_prima["mesh"], conto_dopo["mesh"]])
	ok(conto_dopo["superfici"] - conto_prima["superfici"] <= 4, "al più 4 superfici in più (%d → %d)" % [conto_prima["superfici"], conto_dopo["superfici"]])
	print("  triangoli in più: %d (%d inferriate)" % [conto_dopo["triangoli"] - conto_prima["triangoli"], inferriate.size()])
	arredi = load("res://scene/arredi.tscn").instantiate()
	add_child(arredi)
	for k in 3:
		await get_tree().physics_frame

	print("\n--- 3. davanti alle inferriate")
	_prepara_scatole()
	for i in inferriate:
		_ingombri(i)

	print("\n--- 4. fisica e sguardo")
	for i in inferriate:
		_fisica(i)

	print("\n--- 5. occlusori")
	for i in inferriate:
		_occlusori(i)

	print("")
	if fallite.is_empty():
		print("prova_inferriate: tutto a posto")
	else:
		print("prova_inferriate: %d controlli falliti" % fallite.size())
	get_tree().quit(0 if fallite.is_empty() else 1)


# ===================================================================================================== dati

## La pianta come sarebbe senza le inferriate: le loro aperture tolte, i vani di nuovo muro pieno.
static func _pianta_di_prima(dopo: Dictionary) -> Dictionary:
	var prima: Dictionary = dopo.duplicate(true)
	for piano in prima["piani"]:
		var g: Dictionary = prima["piani"][piano]
		var tenute: Array = []
		for o in g.get("aperture", []):
			if o.get("f", "") == "inferriata":
				g["muri"].append(SimGriglie.rett_apertura(o))
			else:
				tenute.append(o)
		g["aperture"] = tenute
	return prima


## Le inferriate: [{ piano, indice, o (l'apertura), stanza, passaggio, tf (Muri.telaio), dentro (verso la stanza) }].
func _dati(dopo: Dictionary) -> Array:
	var out: Array = []
	var per_stanza := {}
	for piano in dopo["piani"]:
		var ap: Array = dopo["piani"][piano].get("aperture", [])
		var prima_inferriata := -1
		var ordine_ok := true
		for i in ap.size():
			var o: Dictionary = ap[i]
			if o.get("f", "") != "inferriata":
				if prima_inferriata >= 0:
					ordine_ok = false
				continue
			if prima_inferriata < 0:
				prima_inferriata = i
			ok(o["k"] == "w", "%s:%d: un'inferriata è un'apertura «w» (%s)" % [piano, i, o["k"]])
			var w := float(o["b"]) - float(o["a"])
			ok(w > 1.199 and w < 2.401, "%s:%d: larga %.2f m (1,20–2,40)" % [piano, i, w])
			var tf := Muri.telaio(o)
			var c: Vector2 = tf["centro"]
			var n: Vector3 = tf["n"]
			var s_piu := String(Mondo.stanza(piano, c.x + n.x * 0.5, c.y + n.z * 0.5).get("id", ""))
			var s_meno := String(Mondo.stanza(piano, c.x - n.x * 0.5, c.y - n.z * 0.5).get("id", ""))
			var pas: Array = PASSAGGI.get(piano, [])
			var stanza := s_meno if s_piu in pas else s_piu
			var passaggio := s_piu if s_piu in pas else s_meno
			var dentro := -n if s_piu in pas else n
			ok(passaggio in pas and not (stanza in pas) and stanza != "", "%s:%d: fra la stanza «%s» e il passaggio «%s»" % [piano, i, stanza, passaggio])
			per_stanza[piano + ":" + stanza] = int(per_stanza.get(piano + ":" + stanza, 0)) + 1
			out.append({"piano": piano, "indice": i, "o": o, "stanza": stanza, "passaggio": passaggio, "tf": tf, "dentro": dentro,
				"nome": "%s:%d (%s)" % [piano, i, stanza]})
		ok(ordine_ok, "%s: le inferriate stanno in fondo alle aperture (dalla %d)" % [piano, prima_inferriata])
	for piano in PREVISTE:
		for s in PREVISTE[piano]:
			ok(int(per_stanza.get(piano + ":" + s, 0)) >= 1, "%s:%s ha %d inferriate sul passaggio" % [piano, s, int(per_stanza.get(piano + ":" + s, 0))])
	for k in ESCLUSE:
		ok(not per_stanza.has(k), "%s senza inferriate: %s" % [k, ESCLUSE[k]])
	print("  %d inferriate in %d stanze" % [out.size(), per_stanza.size()])
	return out


## Gli id delle porte: ogni Porta dell'edificio (quelle con l'indice) è ancora su un'apertura da porta.
func _porte_al_loro_posto(dopo: Dictionary) -> void:
	var sbagliate := []
	for p: Porta in edificio.porte().values():
		var parti := p.id.split(":")
		if parti.size() == 2 and parti[1].is_valid_int():
			var o: Dictionary = dopo["piani"][parti[0]]["aperture"][int(parti[1])]
			if not o["k"] in ["d", "bd", "g", "r"] or o.get("f", "") != "":
				sbagliate.append(p.id)
	ok(sbagliate.is_empty(), "le %d porte stanno ancora sulle loro aperture %s" % [edificio.porte().size(), sbagliate])


# ===================================================================================================== griglie

func _griglie(prima: Dictionary, dopo: Dictionary, inferriate: Array) -> void:
	var g0 := SimGriglie.new()
	g0.costruisci(prima, Mondo.routine)
	var g1 := SimGriglie.new()
	g1.costruisci(dopo, Mondo.routine)
	for piano in g1.piani:
		for prof in ["agente", "detenuto", "visitatore"]:
			ok(g0.griglia(piano, prof) == g1.griglia(piano, prof), "%s, «%s»: la griglia del cammino è identica a prima" % [piano, prof])
		# la vista: diversa solo dentro i vani delle inferriate (allargati come i muri della vista)
		var v0 := g0.griglia(piano, "vista")
		var v1 := g1.griglia(piano, "vista")
		var fuori := 0
		var cambiate := 0
		for k in SimGriglie.N:
			if v0[k] == v1[k]:
				continue
			cambiate += 1
			var x := (k % SimGriglie.GW + 0.5) * SimGriglie.CELLA
			var y := (k / SimGriglie.GW + 0.5) * SimGriglie.CELLA
			var dentro := false
			for i in inferriate:
				if i["piano"] == piano:
					var r := SimGriglie.rett_apertura(i["o"])
					if Rect2(r[0], r[1], r[2], r[3]).grow(0.09).has_point(Vector2(x, y)):
						dentro = true
			if not dentro:
				fuori += 1
		ok(fuori == 0, "%s: la griglia della vista cambia solo nei vani delle inferriate (%d celle, %d fuori)" % [piano, cambiate, fuori])
	# Sim.linea_libera (Sim.vede, lo Sguardo) sulla griglia della partita
	Sim.avvia(3, {"ora": "09:00"})
	Sim.attiva = false
	for i in inferriate:
		var tf: Dictionary = i["tf"]
		var c: Vector2 = tf["centro"]
		var dd: Vector3 = i["dentro"]
		var uu: Vector3 = tf["u"]
		var d := Vector2(dd.x, dd.z)
		var u := Vector2(uu.x, uu.z)
		var alta := bool(i["o"].get("alta", false))
		for s: float in [-0.3, 0.0, 0.3]:
			var a := c + u * s * float(tf["w"]) * 0.5 - d * 1.0       # nel passaggio
			var b := c + u * s * float(tf["w"]) * 0.5 + d * 1.0       # nella stanza
			var id0 := g0.gid(i["piano"], "vista")
			var id1 := g1.gid(i["piano"], "vista")
			var prima_si := g0.visibile(id0, a.x, a.y, b.x, b.y)
			var dopo_si := g1.visibile(id1, a.x, a.y, b.x, b.y)
			var sim_si: bool = Sim.linea_libera(i["piano"], a.x, a.y, b.x, b.y)
			if alta:
				ok(not prima_si and not dopo_si and not sim_si, "%s alta: da %s a %s non si vede, né prima né ora (griglia, Sim)" % [i["nome"], a, b])
			else:
				ok(not prima_si and dopo_si and sim_si, "%s: da %s a %s prima non si vedeva, ora sì (griglia %s, Sim %s)" % [i["nome"], a, b, dopo_si, sim_si])
	Sim.ferma()


# ===================================================================================================== ingombri

func _prepara_scatole() -> void:
	for a in get_tree().get_nodes_in_group("arredi"):
		var piano := String(a.get_meta("piano", ""))
		for mi in (a as Node).find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh and m.is_visible_in_tree():
				_scatole.append([piano, m.global_transform * m.mesh.get_aabb(), "arredo " + a.name])
	for p: Porta in edificio.porte().values():
		for f in [0.0, 0.25, 0.5, 0.75, 1.0]:
			p._applica(f)
			for mi in p.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if m.mesh and m.is_visible_in_tree():
					_scatole.append([p.piano, m.global_transform * m.mesh.get_aabb(), "porta %s (%s)" % [p.id, m.name]])
		p._applica(0.0)
	for t in get_tree().get_nodes_in_group("telecamere"):
		for mi in (t as Node).find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh:
				_scatole.append([t.piano, m.global_transform * m.mesh.get_aabb(), "telecamera " + t.name])


func _ingombri(i: Dictionary) -> void:
	var tf: Dictionary = i["tf"]
	var q: float = Mondo.QUOTA[i["piano"]]
	var quote := Muri.quote_inferriata(bool(i["o"].get("alta", false)))
	var c3 := Vector3(tf["centro"].x, q, tf["centro"].y)
	var u: Vector3 = tf["u"]
	var n: Vector3 = tf["n"]
	var hw := float(tf["w"]) * 0.5
	var ht := float(tf["t"]) * 0.5
	# lo spazio davanti, dalle due parti, fra il davanzale e la cima
	var davanti := _aabb(c3 + u * -hw + n * -(ht + PROFONDO) + Vector3.UP * (quote.x - 0.02), c3 + u * hw + n * (ht + PROFONDO) + Vector3.UP * quote.y)
	# il telaio, le sbarre e i davanzali (che sporgono di 3 cm ai lati e di 9 cm dalle facce)
	var ferro := _aabb(c3 + u * -(hw + 0.04) + n * -(ht + 0.1) + Vector3.UP * (quote.x - 0.03), c3 + u * (hw + 0.04) + n * (ht + 0.1) + Vector3.UP * (quote.y + 0.01))
	var chi := []
	for s in _scatole:
		if s[0] == i["piano"] and ((s[1] as AABB).intersects(davanti) or (s[1] as AABB).intersects(ferro)):
			if not s[2] in chi:
				chi.append(s[2])
	ok(chi.is_empty(), "%s: davanti non c'è niente %s" % [i["nome"], "" if chi.is_empty() else ": " + ", ".join(chi)])


static func _aabb(a: Vector3, b: Vector3) -> AABB:
	var lo := a.min(b)
	return AABB(lo, a.max(b) - lo)


# ===================================================================================================== fisica

func _fisica(i: Dictionary) -> void:
	var tf: Dictionary = i["tf"]
	var q: float = Mondo.QUOTA[i["piano"]]
	var alta := bool(i["o"].get("alta", false))
	var quote := Muri.quote_inferriata(alta)
	if not alta:
		ok(is_equal_approx(quote.x, Muri.DAVANZALE_INFERRIATA) and is_equal_approx(quote.y, Muri.ALTO_PORTA),
			"%s: davanzale a %.2f m, cima a %.2f m (quella delle porte)" % [i["nome"], quote.x, quote.y])
	var c3 := Vector3(tf["centro"].x, q, tf["centro"].y)
	var u: Vector3 = tf["u"]
	var d: Vector3 = i["dentro"]
	var w := float(tf["w"])
	var buchi := []
	for s: float in [-0.4, 0.0, 0.4]:
		var h := 0.05
		while h < 2.25:
			var base := c3 + u * (s * w) + Vector3.UP * h
			if _raggio(base - d * RAGGI, base + d * RAGGI, Mondo.STRATO_MONDO).is_empty():
				buchi.append("%.2f m a %.2f" % [h, s])
			h += 0.1
	ok(buchi.is_empty(), "%s: non ci si passa, a nessuna altezza (%s)" % [i["nome"], ", ".join(buchi)])
	# lo sguardo: ad altezza d'occhi (da 1,0 a 1,6 m) passa, tranne che per quelle alte; sopra la cima c'è il muro
	for h: float in [1.0, 1.3, 1.6]:
		var base := c3 + Vector3.UP * h
		var libero := _raggio(base - d * RAGGI, base + d * RAGGI, Mondo.STRATO_VISTA).is_empty()
		if alta:
			ok(not libero, "%s alta: a %.1f m lo sguardo non passa" % [i["nome"], h])
		else:
			ok(libero, "%s: a %.1f m lo sguardo passa" % [i["nome"], h])
	if alta:
		var base := c3 + Vector3.UP * (quote.x + quote.y) * 0.5
		ok(_raggio(base - d * RAGGI, base + d * RAGGI, Mondo.STRATO_VISTA).is_empty(), "%s alta: nella feritoia lo sguardo passa" % i["nome"])
	var sopra := c3 + Vector3.UP * (quote.y + 0.1)
	ok(not _raggio(sopra - d * RAGGI, sopra + d * RAGGI, Mondo.STRATO_VISTA).is_empty(), "%s: sopra la cima c'è il muro" % i["nome"])
	var sotto := c3 + Vector3.UP * (quote.x - 0.1)
	ok(not _raggio(sotto - d * RAGGI, sotto + d * RAGGI, Mondo.STRATO_VISTA).is_empty(), "%s: sotto il davanzale c'è il muro" % i["nome"])


func _raggio(da: Vector3, a: Vector3, strati: int) -> Dictionary:
	var spazio := get_viewport().world_3d.direct_space_state
	var r := PhysicsRayQueryParameters3D.create(da, a, strati)
	r.hit_from_inside = true
	return spazio.intersect_ray(r)


# ===================================================================================================== occlusori

func _occlusori(i: Dictionary) -> void:
	var tf: Dictionary = i["tf"]
	var q: float = Mondo.QUOTA[i["piano"]]
	var quote := Muri.quote_inferriata(bool(i["o"].get("alta", false)))
	var oi := edificio.get_node_or_null("Piano_%s/Occlusori" % i["piano"]) as OccluderInstance3D
	if not ok(oi != null and oi.occluder is ArrayOccluder3D, "%s: il piano ha gli occlusori" % i["nome"]):
		return
	var v: PackedVector3Array = (oi.occluder as ArrayOccluder3D).vertices
	var c := Vector3(tf["centro"].x, q, tf["centro"].y)
	var nel_vano := c + Vector3.UP * (quote.x + quote.y) * 0.5
	var sotto := c + Vector3.UP * quote.x * 0.5
	var sopra := c + Vector3.UP * (quote.y + 0.5)
	var coperti := {"vano": false, "sotto": false, "sopra": false}
	for k in range(0, v.size(), 8):
		var box := AABB(v[k], Vector3.ZERO)
		for j in range(1, 8):
			box = box.expand(v[k + j])
		box = box.grow(0.001)
		coperti["vano"] = coperti["vano"] or box.has_point(nel_vano)
		coperti["sotto"] = coperti["sotto"] or box.has_point(sotto)
		coperti["sopra"] = coperti["sopra"] or box.has_point(sopra)
	ok(not coperti["vano"] and coperti["sotto"] and coperti["sopra"], "%s: occlusori nel muro sotto e sopra, non nel vano %s" % [i["nome"], coperti])


# ===================================================================================================== conti

func _conta(e: Node) -> Dictionary:
	var mesh := 0
	var superfici := 0
	var triangoli := 0
	for mi in e.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		mesh += 1
		superfici += m.mesh.get_surface_count()
		for s in m.mesh.get_surface_count():
			var ni: int = m.mesh.surface_get_array_index_len(s)
			triangoli += (ni if ni > 0 else m.mesh.surface_get_array_len(s)) / 3
	return {"mesh": mesh, "superfici": superfici, "triangoli": triangoli}
