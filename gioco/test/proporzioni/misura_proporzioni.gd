extends Node
## Censimento delle proporzioni: misura TUTTO così come compare in gioco (persone, porte e pezzi dell'edificio, arredi,
## oggetti in mano) e confronta ogni misura con la sua misura vera attraverso la statura media (test/proporzioni/
## misure.gd). Scrive la tabella completa in Markdown e stampa i casi fuori tolleranza (±12% sul rapporto con la
## persona).
## Uso (dalla cartella gioco/):
##   strumenti/prova.sh res://test/proporzioni/misura_proporzioni.tscn [-- --uscita /percorso/tabella.md]
## Senza --uscita la tabella va in foto/proporzioni_tabella.md (la cartella foto/ non va nel repository).

const M := preload("res://test/proporzioni/misure.gd")
const C := preload("res://src/edificio/costruttore.gd")
const Muri := preload("res://src/edificio/muri.gd")
const SCENA_PERSONAGGIO := preload("res://scene/personaggio.tscn")

var righe: Array = []
var s := 1.0


func _ready() -> void:
	_esegui.call_deferred()


func _esegui() -> void:
	var a := OS.get_cmdline_user_args()
	var uscita := ProjectSettings.globalize_path("res://foto/proporzioni_tabella.md")
	if a.has("--uscita") and a.find("--uscita") + 1 < a.size():
		uscita = a[a.find("--uscita") + 1]
	s = M.statura_media()
	print("statura media in gioco %.3f m (SCALA_PERSONE %.2f, SCALA_ALTEZZE %.3f)" % [s, Mondo.SCALA_PERSONE, M.scala_altezze()])
	await _persone()
	var edificio: Node3D = load("res://scene/edificio.tscn").instantiate()
	add_child(edificio)
	var arredi: Node3D = load("res://scene/arredi.tscn").instantiate()
	add_child(arredi)
	for i in 3:
		await get_tree().process_frame
	_edificio(edificio)
	_arredi(arredi)
	await _oggetti()
	_scrivi(uscita)
	get_tree().quit()


func _aggiungi(r: Dictionary) -> void:
	righe.append(r)


# ------------------------------------------------------------------------------------------------ persone

func _persone() -> void:
	var tot := {"spalle": 0.0, "testa": 0.0, "mano": 0.0, "largo": 0.0}
	var n := 0
	for nome in M.CORPI:
		var p: Personaggio = SCENA_PERSONAGGIO.instantiate()
		p.imposta_aspetto(nome)
		add_child(p)
		p.imposta_animazione("fermo")
		for i in 3:
			await get_tree().process_frame
		var pts := _vertici(p)
		var h := 0.0
		for q in pts["tutti"]:
			h = maxf(h, q.y)
		var spalle := _larghezza(pts["tutti"], h * 0.80, 0.04)
		var largo := _larghezza(pts["tutti"], h * 0.62, 0.04)
		var testa: AABB = pts["testa"]
		var mano: AABB = pts["mano"]
		tot["spalle"] += spalle
		tot["testa"] += testa.size.x
		tot["mano"] += maxf(mano.size.y, maxf(mano.size.x, mano.size.z))
		tot["largo"] += largo
		n += 1
		_aggiungi(M.riga("persone", "%s: statura (cranio)" % nome, float(M.Aspetti.MISURE[nome][0]) * Mondo.SCALA_PERSONE, float(M.Aspetti.MISURE[nome][0]), s, nome,
			"cima con capelli e cappello %.3f" % h))
		p.free()
	_aggiungi(M.riga("persone", "statura media dei corpi", s, M.STATURA_VERA, s))
	var cm := M.cima_massima()
	_aggiungi(M.riga("persone", "la cima più alta (%s, col cappello)" % cm["aspetto"], cm["cima"], 2.10, s, "", "il cuoco: un toque di 21 cm su 1,88 m"))
	_aggiungi(M.riga("persone", "larghezza alle spalle, braccia comprese (media)", tot["largo"] / n, 0.50, s))
	_aggiungi(M.riga("persone", "larghezza della testa (media)", tot["testa"] / n, 0.16, s))
	_aggiungi(M.riga("persone", "lunghezza della mano (media)", tot["mano"] / n, 0.19, s))
	_aggiungi(M.riga("persone", "capsula del giocatore", Giocatore.ALTEZZA, 1.75, s))
	# le piante restano 1:1: si confrontano con la statura, ma contano le larghezze (persone larghe come quelle vere)
	var larghe: float = tot["largo"] / n
	for pz in [["pianta: lunghezza del letto a castello", 1.95, 2.00], ["pianta: luce di una porta", 0.90, 0.90],
			["pianta: larghezza di un corridoio", 2.40, 2.40], ["pianta: profondità di una cella", 3.80, 3.80]]:
		_aggiungi(M.riga("pianta (1:1)", pz[0], pz[1], pz[2], s, "", "%.2f larghezze di persona (vere: %.2f)" % [pz[1] / larghe, pz[2] / 0.50]))
	_aggiungi(M.riga("persone", "capsula del giocatore accovacciato", Giocatore.ALTEZZA_ACCOVACCIATO, 1.0, s))


## I vertici della pelle nella posa di adesso (nel mondo): tutti, quelli della testa e quelli della mano destra.
func _vertici(p: Personaggio) -> Dictionary:
	var sk := p.scheletro()
	var tutti := PackedVector3Array()
	var lo_t := Vector3.INF
	var hi_t := -Vector3.INF
	var lo_m := Vector3.INF
	var hi_m := -Vector3.INF
	var ih := sk.find_bone("Head")
	var im := sk.find_bone("RightHand")
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.skin == null:
			continue
		var mats := []
		for bi in mi.skin.get_bind_count():
			var bone := mi.skin.get_bind_bone(bi)
			if bone < 0:
				bone = sk.find_bone(mi.skin.get_bind_name(bi))
			mats.append([bone, sk.global_transform * sk.get_bone_global_pose(bone) * mi.skin.get_bind_pose(bi)])
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if arr[Mesh.ARRAY_BONES] == null:
				continue
			var ossa = arr[Mesh.ARRAY_BONES]
			var pesi = arr[Mesh.ARRAY_WEIGHTS]
			var k: int = ossa.size() / v.size()
			for i in v.size():
				var q := Vector3.ZERO
				var dom := -1
				var wmax := 0.0
				for j in k:
					var w: float = pesi[i * k + j]
					if w <= 0.0:
						continue
					var m: Array = mats[ossa[i * k + j]]
					q += ((m[1] as Transform3D) * v[i]) * w
					if w > wmax:
						wmax = w
						dom = m[0]
				tutti.append(q)
				if dom == ih:
					lo_t = lo_t.min(q)
					hi_t = hi_t.max(q)
				elif dom == im:
					lo_m = lo_m.min(q)
					hi_m = hi_m.max(q)
	return {"tutti": tutti, "testa": AABB(lo_t, hi_t - lo_t), "mano": AABB(lo_m, hi_m - lo_m)}


func _larghezza(pts: PackedVector3Array, y: float, fascia: float) -> float:
	var lo := INF
	var hi := -INF
	for q in pts:
		if absf(q.y - y) < fascia:
			lo = minf(lo, q.x)
			hi = maxf(hi, q.x)
	return hi - lo if hi > lo else 0.0


# ------------------------------------------------------------------------------------------------ edificio

func _edificio(e: Node3D) -> void:
	var k := M.scala_altezze()
	var V := M.VERI_EDIFICIO
	# porte: una per modello (luce, cima del vano, maniglia), e la porta più bassa di tutte
	var per_modello := {}
	var piu_bassa := INF
	var quale := ""
	for p: Porta in (e.call("porte") as Dictionary).values():
		if p.tipo in ["botola", "sportello"] or p.fissa:
			continue
		p.imposta_subito(true)
		var luce := M.luce_porta(p)
		var chiave := "%s|%s" % [p.modello, p.tipo]
		if not per_modello.has(chiave):
			per_modello[chiave] = [p, luce]
		if luce < piu_bassa and p.modello != "A22-montacarichi":
			piu_bassa = luce
			quale = p.id
	for chiave in per_modello:
		var p: Porta = per_modello[chiave][0]
		var luce: float = per_modello[chiave][1]
		var vero := 2.10
		var cosa := "porta"
		match p.modello:
			"A12-portone":
				vero = 2.60
				cosa = "portone"
			"A4-cancello-scorrevole":
				vero = 2.40
				cosa = "cancello"
			"A22-montacarichi":
				cosa = "porta del montacarichi"
			"A11-serranda":
				vero = 3.00
				cosa = "serranda della baia"
			"A30-inferriata-portineria":
				vero = 2.40
				cosa = "inferriata della portineria (cima)"
			"A3-porta-cella":
				cosa = "inferriata della cella"
		_aggiungi(M.riga("edificio: porte", "%s (%s, %s): luce netta" % [cosa, p.modello, p.id], luce, vero, s, chiave,
			"cima del vano %.3f" % float(p.get_meta("cima", 0.0))))
		var anta: Node3D = null
		for nome in ["A6_Anta", "A7_Legno_Anta", "A7_Vetri_Anta", "A8_Anta", "A5_Anta"]:
			anta = p.find_child(nome, true, false) as Node3D
			if anta:
				break
		if anta:
			p.imposta_subito(false)
			var h := M.maniglia(anta, float(Mondo.QUOTA[p.piano]))
			if not is_nan(h):
				_aggiungi(M.riga("edificio: porte", "%s (%s): maniglia" % [cosa, p.modello], h, V["porta: maniglia"], s, chiave))
		var targa := p.get_node_or_null("A3_Numero") as Node3D
		if targa:
			var bt := M.ingombro(targa)
			_aggiungi(M.riga("edificio: porte", "targhetta della cella (cima)", bt.end.y - float(Mondo.QUOTA[p.piano]), V["targhetta della cella (cima)"], s, chiave,
				"%.0f × %.0f cm" % [bt.size.x * 100.0 if bt.size.x > bt.size.z else bt.size.z * 100.0, bt.size.y * 100.0]))
	var cm := M.cima_massima()
	_aggiungi(M.riga("edificio: porte", "la porta più bassa (%s, luce)" % quale, piu_bassa, 2.10, s, "", "la cima più alta in gioco: %.3f (%s)" % [cm["cima"], cm["aspetto"]]))
	# finestre e vetri: le quote della costruzione (muri.gd) e la scala dei modelli
	for tipo in Muri.FINESTRE:
		var d: Array = Muri.FINESTRE[tipo]
		var nome: String = {"Cella": "finestra della cella", "Ufficio": "finestra d'ufficio", "Mensa": "finestra della mensa", "Grata": "grata del posto agente"}[tipo]
		var vd: float = V.get(nome + ": davanzale", float(d[0]))
		_aggiungi(M.riga("edificio: finestre", nome + ": davanzale", float(d[0]), vd, s, "muri.gd FINESTRE"))
		if V.has(nome + ": cima"):
			_aggiungi(M.riga("edificio: finestre", nome + ": cima", float(d[1]), V[nome + ": cima"], s, "muri.gd FINESTRE"))
	_aggiungi(M.riga("edificio: finestre", "vetro blindato: davanzale", float(Muri.VETRO[0]), V["vetro blindato: davanzale"], s, "muri.gd VETRO"))
	_aggiungi(M.riga("edificio: pareti", "fascia colorata delle pareti", C.ZOCCOLO, V["fascia colorata delle pareti"], s, "costruttore.gd ZOCCOLO"))
	_aggiungi(M.riga("edificio: pareti", "piastrelle dei bagni", C.ALTO_PIASTRELLE, V["piastrelle dei bagni"], s, "costruttore.gd ALTO_PIASTRELLE"))
	_aggiungi(M.riga("edificio: pareti", "altezza netta dei locali", C.H_MURO, V["altezza netta dei locali"], s, "costruttore.gd H_MURO",
		"di riferimento 3,00: carceri nuove 2,70, vecchie 3,50–4,00"))
	var soff: Dictionary = (load("res://src/edificio/soffitti.gd") as GDScript).get_script_constant_map()
	_aggiungi(M.riga("edificio: soffitti", "controsoffitto (infermeria, uffici…)", float(soff["H_CONTROSOFFITTO"]), 3.00, s, "soffitti.gd H_CONTROSOFFITTO", "uffici veri: 2,70–3,00"))
	_aggiungi(M.riga("edificio: soffitti", "fondo delle dorsali dei condotti", float(soff["H_DORSALE"]), 2.50, s, "soffitti.gd H_DORSALE"))
	_aggiungi(M.riga("edificio: scale", "alzata dei gradini", 3.5 / 20.0, V["alzata dei gradini"], s, "A13: 20 alzate per piano", "non si cambia: le scale sono fra i solai"))
	var sc: Dictionary = (load("res://src/edificio/scale.gd") as GDScript).get_script_constant_map()
	_aggiungi(M.riga("edificio: scale", "ringhiera delle scale (A13, modello)", float(sc["ALTO_RINGHIERA"]), V["ringhiera delle scale"], s, "scale.gd ALTO_RINGHIERA"))
	# la ringhiera del ballatoio: la sonda sui triangoli della struttura del primo piano, sopra il bordo verso il vuoto
	# (il corrimano: la cima più alta fra 3,6 e 5,0 m nella fascia del bordo, x = 20, z da 4,9 a 5,3)
	var p1: Node3D = e.get_node("Piano_p1/Struttura")
	var mp1 := M.mesh_di(p1)
	var h := NAN
	for i in 41:
		var z := 4.9 + i * 0.01
		var hz := M.sonda(mp1, Vector3(20.0, 3.5 + 1.5, z), Vector3(20.0, 3.5 + 0.1, z), true)
		if not is_nan(hz) and (is_nan(h) or hz > h):
			h = hz
	if not is_nan(h):
		_aggiungi(M.riga("edificio: scale", "ringhiera del ballatoio (A15, in gioco)", h - 3.5, V["ringhiera del ballatoio"], s, "A15_Ballatoio"))
	_aggiungi(M.riga("edificio: scale", "ringhiera del ballatoio (collisione)", _cima_ringhiera(e), V["ringhiera del ballatoio"], s, "scale.gd"))
	_aggiungi(M.riga("edificio: tetti", "parapetto dei tetti", Muri.H_PARAPETTO, V["parapetto dei tetti"], s, "muri.gd H_PARAPETTO"))
	var bocca: Porta = e.call("porta", "pt:scivolo")
	if bocca:
		var sp: Node = bocca.find_child("A21_Sportello", true, false)
		if sp:
			_aggiungi(M.riga("edificio: via", "bocca dello scivolo (davanzale)", M.ingombro(sp).position.y, V["bocca dello scivolo (davanzale)"], s, "A21_Sportello"))
	# soffitti: plafoniere e ventole (fondo)
	_aggiungi(M.riga("edificio: soffitti", "plafoniera (fondo)", C.H_MURO - 0.11, V["plafoniera (fondo)"], s, "I7_Plafoniera"))
	_aggiungi(M.riga("edificio: soffitti", "ventola a pale (fondo)", C.H_MURO - 0.6, V["ventola a pale (fondo)"], s, "I7_VentolaPale"))
	_esterno()


## Esterno e cortile (pezzi fusi nelle mesh dei piani da esterno.gd): la misura del modello per la scala con cui
## esterno.gd lo mette (C.K, la scala delle altezze, o 1 dove non c'è).
func _esterno() -> void:
	var k: float = (C as GDScript).get_script_constant_map().get("K", 1.0)
	for e in [["H5-strada", "H5_Lampione", "lampione della strada", 6.50], ["H5-strada", "H5_Divieto", "cartello stradale", 2.60],
			["H1-cortile", "H1_Porta", "porta del calcetto (cima della traversa)", 2.00], ["H1-cortile", "H1_Fontanella", "fontanella", 1.00],
			["H6-cortile-campo", "H6_Sbarra", "sbarra per le trazioni", 2.30], ["H1-cortile", "H1_Tettoia", "tettoia del cortile", 2.90]]:
		var radice: Node3D = (load("res://modelli/%s.glb" % e[0]) as PackedScene).instantiate()
		var n := radice.find_child(String(e[1]), true, false) as Node3D
		n.transform = Transform3D.IDENTITY
		var h := C.ingombro_nodo(n).end.y * k
		radice.free()
		_aggiungi(M.riga("esterno", String(e[2]), h, float(e[3]), s, "%s|%s" % [e[0], e[1]], "esterno.gd: modello × %.3f" % k))


func _cima_ringhiera(e: Node3D) -> float:
	var migliore := 0.0
	for b in e.get_node("Piano_p1/Collisioni").get_children():
		if String(b.get_meta("categoria", "")) != "ringhiera":
			continue
		for c in b.get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
				var cs := c as CollisionShape3D
				if absf(cs.global_position.z - 5.12) < 0.05:
					migliore = maxf(migliore, cs.global_position.y + (cs.shape as BoxShape3D).size.y * 0.5 - 3.5)
	return migliore


# ------------------------------------------------------------------------------------------------ arredi

var _proporzioni := {}

func _arredi(ar: Node3D) -> void:
	var visti := {}
	if FileAccess.file_exists("res://dati/proporzioni.json"):
		_proporzioni = JSON.parse_string(FileAccess.get_file_as_string("res://dati/proporzioni.json"))
	var voci: Array = JSON.parse_string(FileAccess.get_file_as_string("res://dati/arredi.json"))
	for v in voci:
		var chiave := "%s|%s" % [v["modello"], v["nodo"]]
		if visti.has(chiave):
			continue
		visti[chiave] = true
		var a: Node3D = ar.trova(String(v["id"]))
		if a == null:
			continue
		var misure: Array = M.VERI.get(chiave, [])
		var originale := _misura_originale(chiave) + float(v.get("alza", 0.0))
		var tutte: Dictionary = _proporzioni.get("modelli", {})
		var prop: Dictionary = tutte.get(chiave, tutte.get(String(v["modello"]) + "|*", {}))
		var modo := String(prop.get("modo", "solo_altezza"))
		if prop.has("soffitto"):
			# allungato fino al soffitto: la cima resta; si misura il corpo, fino a dove comincia l'allungamento
			var da := float(prop["soffitto"][0])
			var m3 := a.get_node_or_null(NodePath(String(v["nodo"]))) as Node3D
			var sy := m3.scale.y if m3 else 1.0
			_aggiungi(M.riga("arredi", "%s (corpo, fino a %.2f; sopra arriva al soffitto)" % [String(v["nodo"]), da], da * sy, da, s, chiave, modo))
			continue
		if misure.is_empty():
			var h := M.misura_arredo(a, "cima")
			_aggiungi(M.riga("arredi", "%s (cima)" % String(v["nodo"]), h, originale, s, chiave, "%s; misura vera = quella del modello" % modo))
			continue
		for m in misure:
			var h := M.misura_arredo(a, String(m[1]))
			_aggiungi(M.riga("arredi", String(m[0]), h, float(m[2]), s, chiave, "%s; id %s, %s" % [modo, v["id"], m[1]]))


## La cima del modello a scala 1 (com'è nel .glb, a misura vera), con l'alza di arredi.json non contata.
var _originali := {}
func _misura_originale(chiave: String) -> float:
	if _originali.has(chiave):
		return _originali[chiave]
	var parti := chiave.split("|")
	var radice: Node3D = (load("res://modelli/%s.glb" % parti[0]) as PackedScene).instantiate()
	var n := radice.find_child(parti[1], true, false) as Node3D
	var h := 0.0
	if n:
		n.transform = Transform3D.IDENTITY
		h = C.ingombro_nodo(n).end.y
	radice.free()
	_originali[chiave] = h
	return h


# ------------------------------------------------------------------------------------------------ oggetti

func _oggetti() -> void:
	var p: Personaggio = SCENA_PERSONAGGIO.instantiate()
	p.imposta_aspetto("M1_Rosso_Lavorante")
	add_child(p)
	for i in 3:
		await get_tree().process_frame
	var scala_mano := p.mano().global_transform.basis.get_scale().x
	var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/oggetti.json"))
	for tipo in cat["tipi"]:
		var d: Dictionary = cat["tipi"][tipo]
		var radice: Node3D = (load("res://modelli/%s.glb" % d["modello"]) as PackedScene).instantiate()
		var n := radice.find_child(String(d["nodo"]), true, false) as Node3D
		if n:
			n.transform = Transform3D.IDENTITY
			var b := C.ingombro_nodo(n)
			var lato := maxf(b.size.x, maxf(b.size.y, b.size.z))
			_aggiungi(M.riga("oggetti in mano", "%s (lato più lungo, in mano)" % tipo, lato * scala_mano, float(M.VERI_OGGETTI.get(tipo, lato)), s, "%s|%s" % [d["modello"], d["nodo"]],
				"scala della presa nel mondo %.3f" % scala_mano))
		radice.free()
	p.free()


# ------------------------------------------------------------------------------------------------ tabella

func _scrivi(percorso: String) -> void:
	var t := PackedStringArray()
	t.append("# Proporzioni in gioco")
	t.append("")
	t.append("Statura media dei corpi in gioco: %.3f m (Mondo.SCALA_PERSONE %.2f); scala delle altezze %.3f. Rapporto = misura / statura; vero = misura vera / 1,75 m; tolleranza ±%d%%." % [
		s, Mondo.SCALA_PERSONE, M.scala_altezze(), int(M.TOLLERANZA * 100)])
	t.append("")
	t.append("| categoria | che cosa | in gioco (m) | vera (m) | rapporto | vero | scostamento | esito | chiave | nota |")
	t.append("|---|---|---|---|---|---|---|---|---|---|")
	var fuori := 0
	var spiegati := 0
	for r in righe:
		var esito := "ok"
		if r["fuori"]:
			var perche := M.accettato(r["cosa"])
			if perche != "":
				esito = "fuori, accettato"
				r["nota"] = (r["nota"] + "; " if r["nota"] != "" else "") + perche
				spiegati += 1
			else:
				esito = "FUORI"
				fuori += 1
		t.append("| %s | %s | %.3f | %.3f | %.3f | %.3f | %+.1f%% | %s | %s | %s |" % [r["categoria"], r["cosa"], r["gioco"], r["vero"], r["rapporto"], r["rapporto_vero"],
			r["scostamento"] * 100.0, esito, r["chiave"], r["nota"]])
	t.append("")
	t.append("%d misure: %d fuori tolleranza da correggere, %d fuori tolleranza accettati (vedi la nota)." % [righe.size(), fuori, spiegati])
	var f := FileAccess.open(percorso, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(t) + "\n")
		f.close()
	print("tabella: %s (%d misure, %d fuori tolleranza da correggere, %d accettati)" % [percorso, righe.size(), fuori, spiegati])
	print("\n— fuori tolleranza")
	for r in righe:
		if r["fuori"]:
			print("  %-16s %-62s gioco %.3f  vero %.3f  %+.1f%%" % [r["categoria"], r["cosa"].substr(0, 62), r["gioco"], r["vero"], r["scostamento"] * 100.0])
