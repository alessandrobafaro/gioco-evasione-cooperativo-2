extends Node
## Prova delle proporzioni (Mondo.SCALA_PERSONE, Mondo.SCALA_ALTEZZE, dati/proporzioni.json), senza schermo:
##   strumenti/prova.sh res://test/proporzioni/prova_proporzioni.tscn
## - i rapporti principali con la statura media in gioco (le figurine come persone vere: misure.gd) sono quelli veri
##   entro ±12% (porte, portone, inferriate delle celle, maniglie, sedili, tavoli, lavabo, banconi, ringhiere,
##   armadietto, letti, finestre, oggetti in mano);
## - la persona più alta col cappello (il cuoco), la capsula del giocatore e la telecamera passano sotto ogni porta;
## - le figurine stanno agli arredi: seduto sul sedile vero, il corpo di riferimento arriva a terra con le punte dei
##   piedi (entro 6 cm); in piedi al bancone le mani arrivano al piano;
## - quello che sta sopra un arredo (alza in arredi.json) ci sta appoggiato, né sospeso né affondato, e così gli
##   oggetti nei posti dei contenitori (oggetti.json);
## - nessun arredo è diventato scavalcabile, nessun passaggio sotto un arredo è cambiato (in piedi, accovacciati, mai);
## - le mesh distinte e le loro copie non sono cresciute (unione delle superfici, schede integrate).
## La tabella completa delle misure: test/proporzioni/misura_proporzioni.tscn. Esce con 0 se va tutto bene.

const M := preload("res://test/proporzioni/misure.gd")
## Le mesh prima delle proporzioni (commit 7cc6afd, test/proporzioni/misure.gd conta_mesh): non devono crescere più
## di MARGINE_MESH. Gli arredi delle aggiunte (strumenti/arredi/aggiunte/, etichetta "aggiunta") non entrano nel conto:
## vedi _conta_mesh_stanze.
const MESH_PRIMA := {"edificio": {"istanze": 522, "distinte": 225}, "arredi": {"istanze": 2415, "distinte": 625}}
const MARGINE_MESH := 0.02
## Le mesh dei decori dei muri fusi per riquadro (src/arredi/decori.gd, Arredi/Piano_<p>/Decori): una per riquadro
## di pianta, diverse per costruzione, al posto delle mesh dei quasi 400 decori (che non ne hanno più); si contano a
## parte, e non devono essere più dei riquadri.
const MAX_DECORI_FUSI := 40
## Gli arredi da misurare e la loro misura vera: [id in arredi.json, metodo di misure.gd, misura vera, che cosa].
const ARREDI := [
	["mensa_tavolo_1", "piano", 0.75, "tavolo della mensa"],
	["mensa_tavolo_1", "piano@0.55,0.72", 0.45, "sgabello della mensa (sedile)"],
	["cella_C1_tavolo", "piano", 0.75, "scrittoio della cella"],
	["cella_C1_sgabello_1", "piano", 0.45, "sgabello della cella"],
	["cella_C1_lavabo", "fronte", 0.85, "lavabo della cella (bordo)"],
	["cella_C1_wc", "piano@0,0.2", 0.42, "wc (seduta)"],
	["cella_C1_armadietto_1", "cima", 1.80, "armadietto della cella"],
	["cella_C1_letto", "da:1.0", 0.48, "letto di sotto (materasso)"],
	["cella_C1_letto", "piano", 1.45, "letto di sopra (materasso)"],
	["cucina_banco_distribuzione_1", "piano@0,-0.3", 0.90, "banco di distribuzione"],
	["cucina_isola", "piano@-1.8,0", 0.90, "isola di cottura (bancone)"],
	["lavanderia_lavatrice_1", "parte:G3_Sportello", 0.80, "oblò della lavatrice (centro)"],
	["biblioteca_scaffale_1_1", "cima", 2.00, "scaffale della biblioteca"],
]

var falliti := 0
var controlli := 0
var s := 1.0


func _ready() -> void:
	_esegui.call_deferred()


func _verifica(cond: bool, cosa: String) -> void:
	controlli += 1
	if not cond:
		falliti += 1
	print("%s  %s" % ["ok  " if cond else "NO  ", cosa])


func _rapporto(cosa: String, gioco: float, vero: float) -> void:
	var r := M.riga("", cosa, gioco, vero, s)
	_verifica(not r["fuori"] and not is_nan(gioco), "%s: %.3f m in gioco, %.3f della statura (vero %.3f): %+.1f%%" % [
		cosa, gioco, r["rapporto"], r["rapporto_vero"], r["scostamento"] * 100.0])


func _esegui() -> void:
	s = M.statura_media()
	print("statura media in gioco %.3f m (figurine alte in media %.3f m); SCALA_PERSONE %.2f, SCALA_ALTEZZE %.3f" % [
		s, M.altezza_media(), Mondo.SCALA_PERSONE, Mondo.SCALA_ALTEZZE])
	_verifica(absf(s / M.STATURA_VERA - Mondo.SCALA_ALTEZZE) < 0.04,
		"la scala delle altezze (%.3f) è quella delle persone sulla persona di riferimento (%.3f), con un poco di margine" % [Mondo.SCALA_ALTEZZE, s / M.STATURA_VERA])
	var e: Node3D = load("res://scene/edificio.tscn").instantiate()
	add_child(e)
	var a: Node3D = load("res://scene/arredi.tscn").instantiate()
	add_child(a)
	for i in 3:
		await get_tree().process_frame
	_porte(e)
	_arredi(a)
	_posati(a)
	_passaggi(a)
	_oggetti()
	await _seduti()
	_mesh(e, a)
	print("\n%d controlli, %d falliti" % [controlli, falliti])
	get_tree().quit(1 if falliti > 0 else 0)


# ------------------------------------------------------------------------------------------------ porte

func _porte(e: Node3D) -> void:
	print("\n— porte")
	var cm := M.cima_massima()
	var porte: Dictionary = e.call("porte")
	var bassa := INF
	var quale := ""
	var tipi := {}
	for p: Porta in porte.values():
		if p.tipo in ["botola", "sportello"] or p.fissa:
			continue
		p.imposta_subito(true)
		var luce := M.luce_porta(p)
		if luce < bassa:
			bassa = luce
			quale = "%s (%s)" % [p.id, p.modello]
		var k := p.modello
		if not tipi.has(k) or luce < tipi[k][1]:
			tipi[k] = [p, luce]
	_verifica(bassa > float(cm["cima"]) + 0.03, "la porta più bassa, %s, ha la luce di %.3f m: il più alto col cappello (%s, %.3f) passa" % [
		quale, bassa, cm["aspetto"], cm["cima"]])
	_verifica(bassa > Giocatore.ALTEZZA + 0.1, "e passa la capsula del giocatore (%.3f m)" % Giocatore.ALTEZZA)
	_verifica(bassa > Giocatore.OCCHI + TelecameraGiocatore.SONDA + 0.05,
		"e la sonda della telecamera all'altezza degli occhi (%.3f + %.2f m)" % [Giocatore.OCCHI, TelecameraGiocatore.SONDA])
	for k in ["A6-porta-blindata", "A7-porte-ufficio", "A3-porta-cella", "A5-porta-sbarre"]:
		if tipi.has(k):
			_rapporto("luce della porta %s" % k, tipi[k][1], 2.10)
	if tipi.has("A12-portone"):
		_rapporto("luce del portone", tipi["A12-portone"][1], 2.60)
	# la maniglia di una porta d'ufficio e di una a sbarre
	for k in ["A7-porte-ufficio", "A5-porta-sbarre"]:
		if tipi.has(k):
			var p: Porta = tipi[k][0]
			p.imposta_subito(false)
			for nome in ["A7_Legno_Anta", "A7_Vetri_Anta", "A5_Anta"]:
				var anta := p.find_child(nome, true, false) as Node3D
				if anta:
					_rapporto("maniglia della porta %s" % k, M.maniglia(anta, float(Mondo.QUOTA[p.piano])), 1.05)
					break
	var muri: Dictionary = (load("res://src/edificio/muri.gd") as GDScript).get_script_constant_map()
	_rapporto("davanzale della finestra della cella", float(muri["FINESTRE"]["Cella"][0]), 1.20)
	_rapporto("cima della finestra della cella", float(muri["FINESTRE"]["Cella"][1]), 2.30)
	# il vano (la collisione sopra la porta) non è mai più basso della luce del modello
	var storte := []
	for p: Porta in porte.values():
		if p.tipo in ["botola", "sportello"] or p.fissa:
			continue
		if float(p.get_meta("cima", 0.0)) + 0.001 < M.luce_porta(p):
			storte.append(p.id)
	_verifica(storte.is_empty(), "il vano di ogni porta è alto almeno quanto la luce del suo modello %s" % [storte])


# ------------------------------------------------------------------------------------------------ arredi

func _arredi(a: Node3D) -> void:
	print("\n— arredi")
	for d in ARREDI:
		var ar: Node3D = a.call("trova", d[0])
		if ar == null:
			_verifica(false, "manca l'arredo %s" % d[0])
			continue
		_rapporto(String(d[3]), M.misura_arredo(ar, String(d[1])), float(d[2]))
	# le ringhiere del ballatoio: la collisione e il modello A15 (sonda sulla struttura del primo piano)
	var sc: Dictionary = (load("res://src/edificio/scale.gd") as GDScript).get_script_constant_map()
	_rapporto("ringhiera del ballatoio", float(sc["ALTO_RINGHIERA_BALLATOIO"]), 1.10)
	_rapporto("ringhiera delle scale", float(sc["ALTO_RINGHIERA"]), 1.00)


## Ogni arredo con l'«alza» che poggia sulla sua origine (il modello comincia dall'origine in su: PC, microonde,
## fornelletti, coperte… non quelli appesi al muro, che scendono sotto l'origine) e ha un piano sotto di sé (entro 15 cm)
## ci sta appoggiato (±3 cm). Gli oggetti nei posti dei contenitori sono nel riferimento del modello: stanno sopra il
## piano che hanno sotto come nel modello, per la scala in altezza dell'arredo (±1 cm).
func _posati(a: Node3D) -> void:
	print("\n— cose appoggiate")
	var voci: Array = JSON.parse_string(FileAccess.get_file_as_string("res://dati/arredi.json"))
	var sospesi := []
	var appoggiati := 0
	for v in voci:
		if float(v.get("alza", 0.0)) <= 0.0:
			continue
		var ar: Node3D = a.call("trova", String(v["id"]))
		if ar == null:
			continue
		var box := M.ingombro(ar)
		var c := box.get_center()
		if box.position.y < ar.global_position.y - 0.01:
			continue                        # appeso: il modello scende sotto l'origine
		var sotto := NAN
		for altro: Node3D in ar.get_parent().get_children():
			if altro == ar or not M.ingombro(altro).intersects(AABB(Vector3(c.x - 0.01, box.position.y - 0.2, c.z - 0.01), Vector3(0.02, 0.25, 0.02))):
				continue
			var h := M.sonda(M.mesh_di(altro), Vector3(c.x, box.position.y + 0.05, c.z), Vector3(c.x, box.position.y - 0.15, c.z), true)
			if not is_nan(h) and (is_nan(sotto) or h > sotto):
				sotto = h
		if is_nan(sotto):
			continue                        # appeso al muro: niente sotto
		appoggiati += 1
		var scarto := box.position.y - sotto
		if absf(scarto) > 0.03:
			sospesi.append("%s %+.3f" % [v["id"], scarto])
	_verifica(appoggiati >= 20 and sospesi.is_empty(), "%d arredi appoggiati su un altro (PC, microonde, fornelletti, coperte…): nessuno sospeso o affondato %s" % [appoggiati, sospesi])
	var cat: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/oggetti.json"))
	var fuori := []
	var posti := 0
	for id in cat["contenitori"]:
		var d: Dictionary = cat["contenitori"][id]
		if not d.has("arredo") or not (d.has("posti") or d.has("posti_tipo")):
			continue
		var ar: Node3D = a.call("trova", String(d["arredo"]))
		if ar == null:
			continue
		var m := ar.get_node_or_null(NodePath(String(ar.get_meta("nodo", "")))) as Node3D
		var specchio := 1.0
		for v in voci:
			if String(v["id"]) == String(d["arredo"]) and v.has("scala") and float(v["scala"][0]) < 0.0:
				specchio = -1.0
		var tutti: Array = (d.get("posti", []) as Array).duplicate()
		for t in d.get("posti_tipo", {}):
			tutti.append_array(d["posti_tipo"][t])
		for q in tutti:
			# i posti a sei valori sono appesi (gli attrezzi sulle sagome del pannello), non posati: li prova
			# test/officina/prova_officina.gd contro il pannello
			if (q as Array).size() >= 6:
				continue
			var w := m.global_transform * Vector3(float(q[0]) * specchio, float(q[1]), float(q[2]))
			var h := M.sonda(M.mesh_di(ar), w + Vector3.UP * 0.02, w + Vector3.DOWN * 0.6, true)
			if is_nan(h):
				h = _su_due_appoggi(m, ar, q, specchio)
			posti += 1
			if is_nan(h):
				fuori.append("%s %s: niente sotto" % [id, q])
				continue
			# lo scarto nel mondo e quello nel modello (la sonda rifatta nel riferimento del modello, senza la sua scala)
			var inv := m.global_transform.affine_inverse()
			var h_modello := (inv * Vector3(w.x, h, w.z)).y
			if absf((w.y - h) - (float(q[1]) - h_modello) * m.scale.y) > 0.01:
				fuori.append("%s %s: %.3f sopra il piano" % [id, q, w.y - h])
	_verifica(posti > 10 and fuori.is_empty(), "%d posti degli oggetti nei contenitori seguono il piano del loro arredo scalato %s" % [posti, fuori])


## Un oggetto lungo che non ha niente sotto il centro poggia su due appoggi (i listelli e le tavole sui bracci della
## rastrelliera): la quota dell'appoggio più alto fra uno a destra e uno a sinistra lungo l'oggetto, entro mezzo metro
## dal posto; NAN se ne manca uno.
func _su_due_appoggi(m: Node3D, ar: Node3D, q: Array, specchio: float) -> float:
	var ry := deg_to_rad(float(q[3])) if q.size() >= 4 else 0.0
	var lungo := Vector3(cos(ry) * specchio, 0.0, -sin(ry))
	var quote := []
	for verso in [-1.0, 1.0]:
		var h := NAN
		for i in range(1, 11):
			var p: Vector3 = Vector3(float(q[0]) * specchio, float(q[1]), float(q[2])) + lungo * float(verso) * 0.05 * i
			var w: Vector3 = m.global_transform * p
			h = M.sonda(M.mesh_di(ar), w + Vector3.UP * 0.02, w + Vector3.DOWN * 0.6, true)
			if not is_nan(h):
				break
		if is_nan(h):
			return NAN
		quote.append(h)
	return maxf(quote[0], quote[1])


# ------------------------------------------------------------------------------------------------ passaggi

## Le scatole di collisione degli arredi: nessuna è diventata scavalcabile (sotto il gradino del giocatore) e nessuna
## che sta sollevata da terra ha cambiato che cosa ci passa sotto (in piedi, accovacciati, niente).
func _passaggi(a: Node3D) -> void:
	print("\n— passaggi")
	var scavalcabili := []
	var cambiati := []
	for piano in a.get_children():
		for ar in piano.get_children():
			var corpo := ar.get_node_or_null("Collisione") as StaticBody3D
			if corpo == null:
				continue
			var m := ar.get_node_or_null(NodePath(String(ar.get_meta("nodo", "")))) as Node3D
			var sy := m.scale.y if m else 1.0
			for cs in corpo.get_children():
				if not (cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D):
					continue
				var b: BoxShape3D = (cs as CollisionShape3D).shape
				if minf(b.size.x, b.size.z) < Giocatore.RAGGIO * 2.0 + 0.1:
					continue                    # appeso al muro o sottile: sotto non ci si passa comunque
				var y0 := (cs as CollisionShape3D).global_position.y - b.size.y * 0.5 - float(Mondo.QUOTA[String(ar.get_meta("piano", "pt"))])
				var y1 := y0 + b.size.y
				var prima1 := y1 / sy
				if y1 <= Giocatore.GRADINO and prima1 > Giocatore.GRADINO:
					scavalcabili.append("%s (%.2f m)" % [ar.name, y1])
				if y0 > 0.05:
					var ora := _sotto(y0)
					var prima := _sotto(y0 / sy)
					if ora != prima:
						cambiati.append("%s: %s → %s" % [ar.name, prima, ora])
	_verifica(scavalcabili.is_empty(), "nessun arredo è diventato più basso del gradino del giocatore (%.2f m) %s" % [Giocatore.GRADINO, scavalcabili])
	_verifica(cambiati.is_empty(), "sotto gli arredi sollevati passa quello che passava prima %s" % [cambiati])


func _sotto(y0: float) -> String:
	if y0 > Giocatore.ALTEZZA + 0.05:
		return "in piedi"
	if y0 > Giocatore.ALTEZZA_ACCOVACCIATO + 0.05:
		return "accovacciati"
	return "niente"


# ------------------------------------------------------------------------------------------------ oggetti

func _oggetti() -> void:
	print("\n— oggetti in mano")
	var p: Personaggio = (load("res://scene/personaggio.tscn") as PackedScene).instantiate()
	p.imposta_aspetto("M1_Rosso_Lavorante")
	add_child(p)
	var sm := p.mano().global_transform.basis.get_scale().x
	_verifica(absf(sm - Mondo.SCALA_ALTEZZE) < 0.001, "la presa della mano ha nel mondo la scala delle altezze (%.3f)" % sm)
	var radice: Node3D = (load("res://modelli/L19-piede-di-porco.glb") as PackedScene).instantiate()
	var n := radice.find_child("L19_PiedeDiPorco", true, false) as Node3D
	var b := preload("res://src/edificio/costruttore.gd").ingombro_nodo(n)
	_rapporto("piede di porco in mano (lunghezza)", maxf(b.size.x, maxf(b.size.y, b.size.z)) * sm, 0.75)
	radice.free()
	p.free()


# ------------------------------------------------------------------------------------------------ seduti

## Le figurine sedute su un sedile vero (45 cm, per la scala delle altezze): le punte dei piedi arrivano a terra o
## quasi. Le gambe di tutti sono quelle del riferimento in scala (Personaggio.scala()): si provano il riferimento, il
## più basso e il più alto.
func _seduti() -> void:
	print("\n— seduti")
	var sedile := 0.45 * Mondo.SCALA_ALTEZZE
	for nome in [Personaggio.ASPETTO_RIFERIMENTO, "M1_Azzurro_Lavorante", "M1_Giallo_Lavorante"]:
		var p: Personaggio = (load("res://scene/personaggio.tscn") as PackedScene).instantiate()
		p.imposta_aspetto(nome)
		p.animazione = "seduto"         # la prima animazione parte senza sfumatura
		add_child(p)
		p.position = Vector3(0.0, p.alzata_per("seduto", sedile), 0.0)
		for i in 4:
			await get_tree().process_frame
		var sk := p.scheletro()
		var punta := INF
		for osso in ["LeftToes", "RightToes"]:
			# la punta della scarpa, sotto e davanti all'osso delle dita (nel riferimento dell'osso, misure del modello)
			var w := sk.global_transform * (sk.get_bone_global_pose(sk.find_bone(osso)) * (Vector3(0.0, -0.05, 0.12) * p.scala()))
			punta = minf(punta, w.y)
		_verifica(punta < 0.06 and punta > -0.03, "%s seduto sul sedile di %.2f m: le punte dei piedi a %.3f m da terra" % [nome, sedile, punta])
		p.free()


# ------------------------------------------------------------------------------------------------ mesh

func _mesh(e: Node3D, a: Node3D) -> void:
	print("\n— mesh (unione delle superfici, chiamate di disegno)")
	for nome in MESH_PRIMA:
		var c := M.conta_mesh(e) if nome == "edificio" else _conta_mesh_stanze(a)
		if nome == "arredi":
			# i decori dei muri fusi per riquadro (src/arredi/decori.gd) si contano a parte: _conta_mesh_stanze li salta
			var fusi := 0
			for pn in a.get_children():
				if pn.has_node("Decori"):
					fusi += int(M.conta_mesh(pn.get_node("Decori"))["istanze"])
			_verifica(fusi <= MAX_DECORI_FUSI, "decori dei muri fusi: %d mesh (al più %d), contate a parte" % [fusi, MAX_DECORI_FUSI])
		var p: Dictionary = MESH_PRIMA[nome]
		_verifica(c["distinte"] <= p["distinte"] * (1.0 + MARGINE_MESH) and c["istanze"] <= p["istanze"] * (1.0 + MARGINE_MESH),
			"%s: %d mesh distinte (prima %d), %d copie (prima %d)" % [nome, c["distinte"], p["distinte"], c["istanze"], p["istanze"]])


## Come M.conta_mesh, senza gli arredi delle aggiunte (etichetta "aggiunta", strumenti/arredi/aggiunte/) e senza i
## decori fusi (nodi «Decori»): le misure di
## prima sono quelle degli arredi delle stanze; le mesh delle aggiunte le contano le loro prove (per esempio
## test/arredi/prova_locali_di_lavoro.tscn).
func _conta_mesh_stanze(a: Node3D) -> Dictionary:
	var istanze := 0
	var distinte := {}
	for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var n: Node = mi
		var aggiunta := false
		while n != null and n != a:
			if n.name == &"Decori" or (n.has_meta("etichette") and "aggiunta" in PackedStringArray(n.get_meta("etichette"))):
				aggiunta = true
				break
			n = n.get_parent()
		if aggiunta:
			continue
		istanze += 1
		distinte[mi.mesh] = true
	return {"istanze": istanze, "distinte": distinte.size()}
