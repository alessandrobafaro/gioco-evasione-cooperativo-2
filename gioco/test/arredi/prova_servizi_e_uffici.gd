extends SceneTree
## Prova degli attrezzi del mestiere (strumenti/arredi/aggiunte/sanita_cultura.js, ingresso.js, agenti.js, esterni.js),
## senza schermo:  strumenti/prova.sh res://test/arredi/prova_servizi_e_uffici.gd
##
## Per ogni arredo con l'etichetta «mestiere» controlla (ed esce con 1 se qualcosa non va):
##   - c'è (in arredi.json e nella scena), sta nella stanza giusta (ATTESI) e non ce n'è nessuno fuori elenco;
##   - è appoggiato: a terra, sopra un altro arredo (i triangoli, come Arredi.quota_appoggio) o sul muro (il retro sulla
##     faccia di un muro di piante.json);
##   - non entra in niente: nei triangoli degli altri arredi più di TOLL (mobili, cartelli, estintori, lettori di badge,
##     ante e cassetti chiusi, gli altri attrezzi), davanti alle ante e ai cassetti degli arredi che si aprono, nei muri
##     e nei vani di finestre e porte (piante.json), nelle forme di collisione dell'edificio (muri, porte chiuse,
##     inferriate, porte da calcetto, impianti dei tetti), nel quarto di cerchio dove gira l'anta di una porta, vicino
##     alle telecamere, nelle porte e nei cancelli chiusi, a metà e aperti (anche quelli che scorrono); non sale sopra i
##     2,1 m (la fascia dell'agente delle pareti) e non sta sui fianchi delle porte;
##   - non sta nei passaggi: niente a terra sopra un luogo o una tappa della simulazione (routine.json; tranne le cose
##     della simulazione stessa: panche, panche piane, sbarre), niente davanti a una porta; quello che ha collisione e la
##     simulazione non conosce (fonte «aggiunto») sta contro un muro; quello che è grande e ingombra il pavimento la
##     simulazione lo conosce (fonte «pianta»: un ingombro di piante.json, gen2.js e arredi-cortile.js);
##   - nel cortile ci si siede davvero sulle panche e ci si sdraia sulle panche piane (i luoghi della simulazione).

const TOLL := 0.003             # di quanto un triangolo può entrare in un altro (m)
const TOLL_PIANTA := 0.005      # di quanto un ingombro può toccare un muro in pianta
const APPOGGIO := 0.02          # sospeso o affondato al massimo di tanto (m)
const DAVANTI_PORTA := 0.5      # profondità libera davanti a ogni porta, dalle due parti
const FIANCO_PORTA := 0.3       # i fianchi delle porte sui muri sono dell'agente delle pareti
const RAGGIO_PERSONA := 0.35    # niente a terra più vicino di così a un luogo o a una tappa
const CONTRO_MURO := 0.35       # quello che ha collisione e la simulazione non conosce sta così vicino a un muro
const GRANDE := 0.5             # m² di pavimento: da qui in su la simulazione deve conoscerlo
const FASCIA_ALTA := 2.1        # m veri: sopra, i muri sono dell'agente delle pareti
const VICINO_TELECAMERA := 0.6
const PARTI_MOBILI := ["Anta", "Cassett", "Sportello", "Coperchio", "Porta"]
## le cose della simulazione stessa: questi arredi stanno sui loro luoghi
const LUOGHI_PROPRI := {"cortile.panche": "cortile_panca_", "cortile.pancaPiana": "cortile_panca_piana_",
	"cortile.attesaPesi": "cortile_panca_piana_", "cortile.sbarre": "cortile_telaio_trazioni"}
## i piani dove la simulazione non va (i tetti): lì basta la collisione
const SENZA_SIMULAZIONE := ["t"]
const STANZE_SENZA_SIMULAZIONE := ["tetto_basso"]

## id → stanza (Mondo.stanza)
const ATTESI := {
	"infermeria_paravento": "infermeria", "infermeria_tabella_oculistica": "infermeria",
	"infermeria_defibrillatore": "infermeria", "infermeria_sfigmomanometro": "infermeria",
	"infermeria_porta_cartelle": "infermeria", "infermeria_rifiuti_sanitari": "infermeria",
	"degenza_sedia_rotelle": "degenza", "degenza_stampelle": "degenza", "degenza_cartelle": "degenza",
	"biblioteca_lampada_1": "biblioteca", "biblioteca_lampada_2": "biblioteca", "biblioteca_giornale": "biblioteca",
	"biblioteca_portagiornali": "biblioteca", "biblioteca_mappamondo": "biblioteca", "biblioteca_timbro_prestiti": "biblioteca",
	"posta_sacchi": "posta", "posta_pacchi": "posta", "posta_pesalettere": "posta",
	"spaccio_cassa": "spaccio", "spaccio_cassette_bibite": "spaccio",
	"matricola_tampone": "matricola", "matricola_lavagnetta": "matricola", "matricola_scatole_effetti": "matricola",
	"visite_bambini_orsetto": "visite", "visite_bambini_cubi": "visite", "visite_bambini_camion": "visite",
	"visite_bambini_palla": "visite", "visite_registro": "visite", "visite_regolamento": "visite", "visite_pianta": "visite",
	"controllo_vaschette": "controllo",
	"atrio_portaombrelli": "atrio", "atrio_pianta": "atrio",
	"box_attaccapanni": "box", "box_caricatore_radio": "box", "box_tazza": "box", "box_pronto_soccorso": "box",
	"box_lavagna_turni": "box",
	"isolamento_posto_attaccapanni": "isolamento", "isolamento_posto_tazza": "isolamento",
	"comandante_attaccapanni": "comandante", "comandante_faldoni": "comandante",
	"sala_controllo_attaccapanni": "sala_controllo", "sala_controllo_ventilatore": "sala_controllo",
	"sala_controllo_pianta": "sala_controllo", "sala_controllo_tazza": "sala_controllo",
	"sala_controllo_b_tazza": "sala_controllo_b",
	"tvcc_faldoni": "tvcc", "tvcc_ventilatore": "tvcc",
	"armeria_scudi_caschi": "armeria",
	"spogliatoio_anfibi_1": "spogliatoio", "spogliatoio_anfibi_2": "spogliatoio",
	"ristoro_pianta": "ristoro", "ristoro_attaccapanni": "ristoro", "ristoro_tazza_1": "ristoro", "ristoro_tazza_2": "ristoro",
	"archivio_faldoni": "archivio",
	"direttore_ritratto": "direttore", "direttore_bandiera": "direttore", "direttore_pianta": "direttore",
	"direttore_attaccapanni": "direttore",
	"segreteria_pianta": "segreteria",
	"uffici_ventilatore_3": "uffici", "uffici_pianta_1": "uffici", "uffici_pianta_2": "uffici",
	"uffici_attaccapanni": "uffici",
	"cortile_panca_1": "cortile", "cortile_panca_2": "cortile", "cortile_panca_3": "cortile", "cortile_panca_4": "cortile",
	"cortile_panca_5": "cortile", "cortile_panca_6": "cortile", "cortile_panca_piana_1": "cortile",
	"cortile_panca_piana_2": "cortile", "cortile_telaio_trazioni": "cortile", "cortile_canestro_ovest": "cortile",
	"cortile_canestro_est": "cortile", "cortile_pallone": "cortile",
	"tetto_c_condizionatore_1": "tetto_c", "tetto_c_condizionatore_2": "tetto_c", "tetto_c_condizionatore_3": "tetto_c",
	"tetto_c_antenna": "tetto_c", "tetto_c_parabola": "tetto_c",
	"tetto_d_condizionatore_1": "tetto_d", "tetto_d_condizionatore_2": "tetto_d",
	"tetto_basso_condizionatore": "tetto_basso",
}

var errori: Array[String] = []
var avvisi: Array[String] = []
var mondo: Node
var K := 1.0
var arredi: Node3D
var _facce := {}            # Mesh → [triangoli nello spazio della mesh, bordi veri]
var _scatole := {}          # arredo → AABB nel mondo
var _muri := {}             # piano → [Rect2] (muri pieni e vani di finestre e vetri)
var _muri_porte := {}       # piano → [Rect2] (anche i vani delle porte: sopra c'è l'architrave)


func _initialize() -> void:
	await process_frame
	mondo = root.get_node("Mondo")
	K = float(mondo.SCALA_ALTEZZE)
	var voci: Array = JSON.parse_string(FileAccess.get_file_as_string("res://dati/arredi.json"))
	var per_id := {}
	for v in voci:
		per_id[String(v["id"])] = v
	var edificio: Node3D = (load("res://scene/edificio.tscn") as PackedScene).instantiate()
	root.add_child(edificio)
	arredi = (load("res://scene/arredi.tscn") as PackedScene).instantiate()
	root.add_child(arredi)
	for i in 4:
		await physics_frame
	_prepara_muri()
	for a in get_nodes_in_group("arredi"):
		_scatole[a] = _aabb_globale(a)

	# ---------------------------------------------------------------- elenco
	var miei: Array[Node3D] = []
	for id in ATTESI:
		if not per_id.has(id):
			errori.append("%s: manca in arredi.json" % id)
			continue
		var a: Node3D = arredi.trova(id)
		if a == null:
			errori.append("%s: la scena non l'ha costruito" % id)
			continue
		if not "mestiere" in Array(per_id[id].get("etichette", [])):
			errori.append("%s: non ha l'etichetta mestiere" % id)
		miei.append(a)
	for v in voci:
		if "mestiere" in Array(v.get("etichette", [])) and not ATTESI.has(String(v["id"])):
			errori.append("%s: ha l'etichetta mestiere ma non è nell'elenco della prova" % v["id"])
	print("attrezzi del mestiere: %d su %d attesi" % [miei.size(), ATTESI.size()])

	var t0 := Time.get_ticks_msec()
	for a in miei:
		var v: Dictionary = per_id[String(a.name)]
		_stanza(a, v)
		_appoggio(a, v)
		_dentro_arredi(a)
		_davanti_parti_mobili(a)
		_pianta(a, v)
		_edificio(a)
		_passaggi(a, v)
	_cortile()
	await _porte_che_si_aprono(miei, edificio)
	print("controlli in %d ms" % (Time.get_ticks_msec() - t0))

	for s in avvisi:
		print("  avviso: " + s)
	if errori.is_empty():
		print("ok: %d attrezzi del mestiere appoggiati, al loro posto, fuori dai passaggi, senza compenetrazioni" % miei.size())
		quit(0)
	else:
		for s in errori:
			print("  ERRORE: " + s)
		print("%d errori" % errori.size())
		quit(1)


# ------------------------------------------------------------------------------------------------ stanza e appoggio

func _stanza(a: Node3D, v: Dictionary) -> void:
	var st := String(mondo.stanza(String(v["piano"]), float(v["x"]), float(v["y"])).get("id", "?"))
	if st != String(ATTESI[String(a.name)]):
		errori.append("%s: sta in %s, non in %s" % [a.name, st, ATTESI[String(a.name)]])


func _quota(a: Node3D) -> float:
	return float(mondo.QUOTA[String(a.get_meta("piano"))])


func _appoggio(a: Node3D, v: Dictionary) -> void:
	var b: AABB = _scatole[a]
	var piano := String(a.get_meta("piano"))
	var giu := b.position.y - _quota(a)
	if absf(giu) <= APPOGGIO:
		return      # a terra
	if _a_muro(a, piano):
		return
	a.visible = false
	var trovato := NAN
	var c := b.get_center()
	# si cerca dall'alto dell'oggetto (al più 8 cm sopra la base): un oggetto affondato nel piano trova il piano sopra la
	# sua base, non la faccia di sotto del piano
	var da := giu + minf(0.08, b.size.y)
	for d in [Vector2.ZERO, Vector2(0.25, 0.25), Vector2(-0.25, 0.25), Vector2(0.25, -0.25), Vector2(-0.25, -0.25)]:
		var x: float = c.x + d.x * b.size.x
		var z: float = c.z + d.y * b.size.z
		var q: float = arredi.quota_appoggio(piano, x, z, da, giu - 0.1)
		if not is_nan(q) and (is_nan(trovato) or absf(q - giu) < absf(trovato - giu)):
			trovato = q
	a.visible = true
	if is_nan(trovato):
		errori.append("%s: sospeso a %.3f m, sotto non c'è niente (né pavimento, né arredo, né muro)" % [a.name, giu])
	elif absf(trovato - giu) > APPOGGIO:
		errori.append("%s: la base è a %.3f m, il piano sotto a %.3f m" % [a.name, giu, trovato])


## appeso: l'origine sulla faccia di un muro e il retro dentro il muro
func _a_muro(a: Node3D, piano: String) -> bool:
	var dietro := a.global_transform.basis.z.normalized()        # il davanti è -Z
	var p := a.global_position + dietro * 0.02
	var alto := p.y - _quota(a) >= FASCIA_ALTA * K - 0.3
	for r: Rect2 in (_muri_porte if alto else _muri)[piano]:
		if r.has_point(Vector2(p.x, p.z)):
			return true
	return false


# ------------------------------------------------------------------------------------------------ compenetrazioni

func _dentro_arredi(a: Node3D) -> void:
	var b: AABB = _scatole[a]
	var piano := String(a.get_meta("piano"))
	var mie := _triangoli(a)
	for o in get_nodes_in_group("arredi"):
		if o == a or String(o.get_meta("piano")) != piano:
			continue
		var bo: AABB = _scatole[o]
		if not _stringi(b, TOLL).intersects(_stringi(bo, TOLL)):
			continue
		var loro := _filtra(_triangoli(o), _stringi(b, TOLL))
		if (loro[0] as PackedVector3Array).is_empty():
			continue
		var mie_qui := _filtra(mie, _stringi(bo, TOLL))
		var prof := _compenetrazione(mie_qui, loro)
		if prof > TOLL:
			errori.append("%s entra in %s di %.1f cm" % [a.name, o.name, prof * 100.0])


## porte e cancelli chiusi, a metà e aperti (le ante che girano, quelle che scorrono, i telai) contro i triangoli degli
## attrezzi: il quarto di cerchio della pianta non dice dove passa l'anta di un cancello scorrevole
func _porte_che_si_aprono(miei: Array[Node3D], edificio: Node3D) -> void:
	var porte: Array = edificio.porte().values()
	var trovati := {}
	for f: float in [0.0, 0.5, 1.0]:
		for p: Node3D in porte:
			p._applica(f)
		await process_frame
		for p: Node3D in porte:
			var bp := _aabb_globale(p)
			if bp.size == Vector3.ZERO:
				continue
			var tp := []
			for a in miei:
				var b: AABB = _scatole[a]
				if trovati.has([a, p]) or not _stringi(b, TOLL).intersects(bp):
					continue
				if tp.is_empty():
					tp = _triangoli(p)
				var prof := _compenetrazione(_filtra(_triangoli(a), bp), _filtra(tp, _stringi(b, TOLL)))
				if prof > TOLL:
					trovati[[a, p]] = true
					errori.append("%s entra di %.1f cm nella porta %s %s" % [a.name, prof * 100.0, p.name, ["chiusa", "a metà", "aperta"][int(f * 2.0)]])
	for p: Node3D in porte:
		p._applica(0.0)


## le ante e i cassetti degli altri arredi: davanti a loro, per quanto sono larghi o profondi, non c'è niente
func _davanti_parti_mobili(a: Node3D) -> void:
	var b: AABB = _scatole[a]
	var piano := String(a.get_meta("piano"))
	for o in get_nodes_in_group("arredi"):
		if o == a or String(o.get_meta("piano")) != piano or not b.intersects((_scatole[o] as AABB).grow(0.9)):
			continue
		var davanti := -(o as Node3D).global_transform.basis.z.normalized()
		for n in (o as Node3D).find_children("*", "Node3D", true, false):
			var nome := String(n.name)
			# le parti mobili sono figli del nodo del modello (il nodo del modello stesso non si apre)
			if n.get_parent() == o or not PARTI_MOBILI.any(func(s: String) -> bool: return nome.contains(s)):
				continue
			var bp := _aabb_globale(n)
			if bp.size == Vector3.ZERO:
				continue
			var corsa := minf(maxf(bp.size.x, bp.size.z), 0.8)
			var zona := bp.merge(AABB(bp.position + davanti * corsa, bp.size))
			if _stringi(b, TOLL).intersects(zona) and not _sopra(b, bp):
				errori.append("%s sta davanti a %s di %s (che si apre)" % [a.name, nome, o.name])


func _sopra(b: AABB, parte: AABB) -> bool:
	return b.position.y >= parte.end.y - APPOGGIO


## in pianta: muri, vani di finestre e porte, quarti di cerchio delle ante, fianchi delle porte, fascia alta, telecamere
func _pianta(a: Node3D, v: Dictionary) -> void:
	var b: AABB = _scatole[a]
	var piano := String(a.get_meta("piano"))
	var q := _quota(a)
	var sb := _stringi(b, TOLL_PIANTA)
	var r := Rect2(sb.position.x, sb.position.z, sb.size.x, sb.size.z)
	for m: Rect2 in _muri[piano]:
		if r.intersects(m):
			errori.append("%s entra in un muro o nel vano di una finestra [%.2f, %.2f, %.2f × %.2f]" % [a.name, m.position.x, m.position.y, m.size.x, m.size.y])
			break
	var basso := b.position.y - q < 2.1 * K       # le ante delle porte sono alte così
	var appeso := _a_muro(a, piano) and b.position.y - q > APPOGGIO
	var aperture: Array = mondo.piante["piani"][piano]["aperture"]
	for i in aperture.size():
		var o: Dictionary = aperture[i]
		var k := String(o["k"])
		if k in ["w", "gl"]:
			continue
		var vano := _rett_apertura(o)
		if r.intersects(vano):
			errori.append("%s entra nel vano della porta %s:%d" % [a.name, piano, i])
		if not basso:
			continue
		# l'anta: un quarto di cerchio di raggio la sua larghezza, attorno alla cerniera, dalla parte dove si apre
		if o.has("h") and String(o.get("h", "")) != "" and k in ["d", "bd"]:
			if _nel_quarto(r, o):
				errori.append("%s sta dove gira l'anta della porta %s:%d" % [a.name, piano, i])
		# davanti alla porta, dalle due parti
		var dav := vano.grow_individual(0, DAVANTI_PORTA, 0, DAVANTI_PORTA) if String(o["ax"]) == "h" else vano.grow_individual(DAVANTI_PORTA, 0, DAVANTI_PORTA, 0)
		if not appeso and r.intersects(dav):
			errori.append("%s sta davanti alla porta %s:%d" % [a.name, piano, i])
		# i fianchi: sul muro della porta, a meno di FIANCO_PORTA dal vano
		if appeso:
			var fianchi := vano.grow_individual(FIANCO_PORTA, 0.12, FIANCO_PORTA, 0.12) if String(o["ax"]) == "h" else vano.grow_individual(0.12, FIANCO_PORTA, 0.12, FIANCO_PORTA)
			if r.intersects(fianchi):
				errori.append("%s è appeso sul fianco della porta %s:%d (è dell'agente delle pareti)" % [a.name, piano, i])
	if piano != "t" and not String(ATTESI[String(a.name)]) in ["cortile", "tetto_basso"] and b.end.y - q > FASCIA_ALTA * K + 0.01:
		errori.append("%s arriva a %.2f m (veri %.2f): sopra i 2,1 m il muro è dell'agente delle pareti" % [a.name, b.end.y - q, (b.end.y - q) / K])
	for c in mondo.piante["piani"][piano]["telecamere"]:
		var p := Vector2(float(c[0]), float(c[1]))
		if _distanza(r, p) < VICINO_TELECAMERA and b.end.y - q > 1.6 * K:
			errori.append("%s arriva sotto la telecamera in (%.1f, %.1f)" % [a.name, p.x, p.y])


## nelle forme di collisione dell'edificio (muri, porte chiuse, inferriate, pezzi del cortile e dei tetti)
func _edificio(a: Node3D) -> void:
	var corpo := a.get_node_or_null("Collisione") as StaticBody3D
	if corpo == null:
		return
	var spazio := root.get_world_3d().direct_space_state
	for cs in corpo.get_children():
		var forma := (cs as CollisionShape3D).shape as BoxShape3D
		if forma == null:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var piccola := BoxShape3D.new()
		piccola.size = (forma.size - Vector3.ONE * 0.02).max(Vector3.ONE * 0.005)
		q.shape = piccola
		q.transform = (cs as CollisionShape3D).global_transform
		q.collision_mask = int(mondo.STRATO_MONDO)
		q.exclude = [corpo.get_rid()]
		for h in spazio.intersect_shape(q, 16):
			var c: Object = h["collider"]
			if c is Node and (c as Node).name == "Collisione" and (c as Node).get_parent().is_in_group("arredi"):
				continue        # fra arredi contano i triangoli (_dentro_arredi), le scatole sono grossolane
			errori.append("%s entra in %s" % [a.name, (c as Node).get_path() if c is Node else str(c)])


# ------------------------------------------------------------------------------------------------ passaggi

func _passaggi(a: Node3D, v: Dictionary) -> void:
	var b: AABB = _scatole[a]
	var piano := String(a.get_meta("piano"))
	var q := _quota(a)
	var a_terra := absf(b.position.y - q) <= APPOGGIO
	var r := Rect2(b.position.x, b.position.z, b.size.x, b.size.z)
	var stanza := String(ATTESI[String(a.name)])
	var simulata := not (piano in SENZA_SIMULAZIONE or stanza in STANZE_SENZA_SIMULAZIONE)
	var fonte := String(v.get("fonte", ""))
	var collisione := not (v.get("collisione") is String and String(v["collisione"]) == "nessuna")
	if a_terra and simulata:
		var routine: Dictionary = mondo.routine
		for nome in routine["luoghi"]:
			var l: Dictionary = routine["luoghi"][nome]
			if String(l.get("piano", "")) != piano:
				continue
			if LUOGHI_PROPRI.has(nome) and String(a.name).begins_with(String(LUOGHI_PROPRI[nome])):
				continue
			for p in l["punti"]:
				if _distanza(r, Vector2(float(p[0]), float(p[1]))) < RAGGIO_PERSONA:
					errori.append("%s copre il luogo %s (%.2f, %.2f)" % [a.name, nome, p[0], p[1]])
		for nome in routine["percorsi"]:
			for t in routine["percorsi"][nome].get("tappe", []):
				if String(t[0]) == piano and _distanza(r, Vector2(float(t[1]), float(t[2]))) < RAGGIO_PERSONA:
					errori.append("%s copre la tappa (%.2f, %.2f) del percorso %s" % [a.name, t[1], t[2], nome])
	if not simulata or not a_terra or not collisione:
		return
	if fonte == "pianta":
		if v.has("ingombro"):
			var ing: Array = v["ingombro"]
			var c := false
			for f in mondo.piante["piani"][piano]["arredi"]:
				if absf(float(f[0]) - float(ing[0])) < 0.011 and absf(float(f[1]) - float(ing[1])) < 0.011:
					c = true
			if not c:
				errori.append("%s: fonte pianta, ma il suo ingombro non è in piante.json" % a.name)
		return
	if r.get_area() > GRANDE:
		errori.append("%s ingombra %.2f m² di pavimento e la simulazione non lo conosce (va in gen2.js)" % [a.name, r.get_area()])
	var vicino := INF
	for m: Rect2 in _muri[piano]:
		vicino = minf(vicino, _distanza_rett(r, m))
	if vicino > CONTRO_MURO:
		errori.append("%s ha la collisione, la simulazione non lo conosce e sta a %.2f m dal muro più vicino (in un passaggio?)" % [a.name, vicino])


## nel cortile ci si siede sulle panche e ci si sdraia sulle panche piane
func _cortile() -> void:
	var l: Dictionary = mondo.routine["luoghi"]
	var seduti := 0
	var sdraiati := 0
	for p in l["cortile.panche"]["punti"]:
		if float(p[0]) < 19.0 and float(p[1]) > 30.0:
			continue        # la panca della tettoia è di esterno.gd
		var h: float = arredi.quota_appoggio("pt", float(p[0]), float(p[1]), 0.9 * K, 0.2 * K)
		if is_nan(h) or absf(h - 0.45 * K) > 0.04:
			errori.append("cortile: al posto (%.2f, %.2f) delle panche non c'è un sedile a %.2f m (trovato %s)" % [p[0], p[1], 0.45 * K, h])
		else:
			seduti += 1
	for p in l["cortile.pancaPiana"]["punti"]:
		var h: float = arredi.quota_appoggio("pt", float(p[0]), float(p[1]), 1.2 * K, 0.05)
		if is_nan(h) or h < 0.35 * K or h > 0.55 * K:
			errori.append("cortile: al posto (%.2f, %.2f) delle panche piane non c'è la panca (trovato %s)" % [p[0], p[1], h])
		else:
			sdraiati += 1
	print("cortile: %d posti a sedere sulle panche, %d panche piane" % [seduti, sdraiati])


# ------------------------------------------------------------------------------------------------ geometria

func _prepara_muri() -> void:
	for piano in mondo.PIANI:
		var q: Dictionary = mondo.piante["piani"][piano]
		var pieni: Array[Rect2] = []
		var tutti: Array[Rect2] = []
		for m in q["muri"]:
			pieni.append(Rect2(float(m[0]), float(m[1]), float(m[2]), float(m[3])))
		tutti.append_array(pieni)
		for o in q["aperture"]:
			var r := _rett_apertura(o)
			tutti.append(r)
			if String(o["k"]) in ["w", "gl"]:
				pieni.append(r)
		_muri[piano] = pieni
		_muri_porte[piano] = tutti


func _rett_apertura(o: Dictionary) -> Rect2:
	var c := float(o["c"])
	var t := float(o["t"])
	var a0 := float(o["a"])
	var a1 := float(o["b"])
	return Rect2(a0, c - t / 2.0, a1 - a0, t) if String(o["ax"]) == "h" else Rect2(c - t / 2.0, a0, t, a1 - a0)


## il quarto di cerchio dell'anta: cerniera in a (h = "s") o in b, si apre verso c + s (y per i muri orizzontali, x per
## i verticali), raggio la larghezza del vano
func _nel_quarto(r: Rect2, o: Dictionary) -> bool:
	var c := float(o["c"])
	var a0 := float(o["a"])
	var a1 := float(o["b"])
	var w := a1 - a0
	var s := float(o.get("s", 1))
	var lungo := a0 if String(o["h"]) == "s" else a1
	var verso := 1.0 if String(o["h"]) == "s" else -1.0
	var cerniera: Vector2
	var scatola: Rect2
	if String(o["ax"]) == "h":
		cerniera = Vector2(lungo, c)
		scatola = Rect2(minf(lungo, lungo + verso * w), minf(c, c + s * w), w, w)
	else:
		cerniera = Vector2(c, lungo)
		scatola = Rect2(minf(c, c + s * w), minf(lungo, lungo + verso * w), w, w)
	var dentro := r.intersection(scatola)
	if dentro.size.x <= 0.0 or dentro.size.y <= 0.0:
		return false
	return _distanza(dentro, cerniera) < w + 0.05


## la scatola ristretta di d per parte (mai sotto zero: i cartelli sono sottili)
func _stringi(b: AABB, d: float) -> AABB:
	var dd := Vector3(minf(d, b.size.x / 2.0), minf(d, b.size.y / 2.0), minf(d, b.size.z / 2.0))
	return AABB(b.position + dd, b.size - dd * 2.0)


func _distanza(r: Rect2, p: Vector2) -> float:
	var dx := maxf(maxf(r.position.x - p.x, 0.0), p.x - r.end.x)
	var dy := maxf(maxf(r.position.y - p.y, 0.0), p.y - r.end.y)
	return Vector2(dx, dy).length()


func _distanza_rett(a: Rect2, b: Rect2) -> float:
	var dx := maxf(maxf(b.position.x - a.end.x, a.position.x - b.end.x), 0.0)
	var dy := maxf(maxf(b.position.y - a.end.y, a.position.y - b.end.y), 0.0)
	return Vector2(dx, dy).length()


func _aabb_globale(n: Node) -> AABB:
	var out := AABB()
	var vuoto := true
	for mi in (n as Node).find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var b := m.global_transform * m.mesh.get_aabb()
		out = b if vuoto else out.merge(b)
		vuoto = false
	return out


## i triangoli dell'arredo nel mondo: [vertici a, b, c, a, b, c, …; per ogni triangolo i suoi bordi veri]
func _triangoli(a: Node3D) -> Array:
	var out := PackedVector3Array()
	var bordi := PackedByteArray()
	for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		if not _facce.has(mi.mesh):
			var f0 := mi.mesh.get_faces()
			_facce[mi.mesh] = [f0, _bordi_veri(f0)]
		var f: PackedVector3Array = _facce[mi.mesh][0]
		var xf := mi.global_transform
		for p in f:
			out.append(xf * p)
		bordi.append_array(_facce[mi.mesh][1])
	return [out, bordi]


## per ogni triangolo, quali dei suoi tre spigoli (bit 0: a-b, 1: b-c, 2: c-a) sono un bordo vero della superficie: non
## quelli che dividono una faccia in triangoli o le facce di un cilindro (il vicino ha quasi la stessa normale). Un
## punto vicino a uno spigolo diviso è in mezzo alla superficie, non sul suo bordo
func _bordi_veri(f: PackedVector3Array) -> PackedByteArray:
	var n := f.size() / 3
	var normali: Array[Vector3] = []
	var spigoli := {}
	for t in n:
		normali.append((f[t * 3 + 1] - f[t * 3]).cross(f[t * 3 + 2] - f[t * 3]).normalized())
		for e in 3:
			var chiave := _chiave_spigolo(f[t * 3 + e], f[t * 3 + (e + 1) % 3])
			if not spigoli.has(chiave):
				spigoli[chiave] = []
			(spigoli[chiave] as Array).append(t)
	var out := PackedByteArray()
	out.resize(n)
	for t in n:
		var m := 0
		for e in 3:
			var liscio := false
			for u in spigoli[_chiave_spigolo(f[t * 3 + e], f[t * 3 + (e + 1) % 3])]:
				if u != t and normali[t].dot(normali[u]) > 0.8:
					liscio = true
					break
			if not liscio:
				m |= 1 << e
		out[t] = m
	return out


func _chiave_spigolo(p: Vector3, q: Vector3) -> String:
	var a := Vector3i(roundi(p.x * 1e5), roundi(p.y * 1e5), roundi(p.z * 1e5))
	var b := Vector3i(roundi(q.x * 1e5), roundi(q.y * 1e5), roundi(q.z * 1e5))
	return "%s%s" % [a, b] if a < b else "%s%s" % [b, a]


## i triangoli che toccano la scatola
func _filtra(t: Array, b: AABB) -> Array:
	var v: PackedVector3Array = t[0]
	var m: PackedByteArray = t[1]
	var out := PackedVector3Array()
	var bordi := PackedByteArray()
	for i in range(0, v.size(), 3):
		var tb := AABB(v[i], Vector3.ZERO).expand(v[i + 1]).expand(v[i + 2])
		if tb.intersects(b):
			out.append(v[i])
			out.append(v[i + 1])
			out.append(v[i + 2])
			bordi.append(m[i / 3])
	return [out, bordi]


## la compenetrazione più profonda fra due insiemi di triangoli (0 se nessuna coppia si incrocia)
func _compenetrazione(t1: Array, t2: Array) -> float:
	var v1: PackedVector3Array = t1[0]
	var m1: PackedByteArray = t1[1]
	var v2: PackedVector3Array = t2[0]
	var m2: PackedByteArray = t2[1]
	var peggio := 0.0
	var scatole2: Array[AABB] = []
	for j in range(0, v2.size(), 3):
		scatole2.append(AABB(v2[j], Vector3.ZERO).expand(v2[j + 1]).expand(v2[j + 2]))
	for i in range(0, v1.size(), 3):
		var a0 := v1[i]
		var a1 := v1[i + 1]
		var a2 := v1[i + 2]
		var ba := AABB(a0, Vector3.ZERO).expand(a1).expand(a2)
		for j in scatole2.size():
			if not ba.intersects(scatole2[j]):
				continue
			var b0 := v2[j * 3]
			var b1 := v2[j * 3 + 1]
			var b2 := v2[j * 3 + 2]
			var p := maxf(_trafitto(a0, a1, a2, b0, b1, b2, m2[j]), _trafitto(b0, b1, b2, a0, a1, a2, m1[i / 3]))
			if p > peggio:
				peggio = p
				if peggio > TOLL * 3.0:
					return peggio
	return peggio


## Quanto gli spigoli del triangolo a trafiggono il triangolo b: per ogni spigolo che passa il piano di b dentro b, il
## minore fra quanto sporge da una parte, quanto dall'altra e quanto il punto di passaggio sta lontano dai bordi veri di
## b (bordi_b, vedi _bordi_veri). Così due triangoli che si toccano soltanto (complanari, su uno spigolo o un vertice,
## uno spigolo sul bordo dell'altro: un oggetto che sporge dal bordo del tavolo) danno 0
func _trafitto(a0: Vector3, a1: Vector3, a2: Vector3, b0: Vector3, b1: Vector3, b2: Vector3, bordi_b: int) -> float:
	var n := (b1 - b0).cross(b2 - b0)
	if n.length() < 1e-12:
		return 0.0
	n = n.normalized()
	var v := [a0, a1, a2]
	var d := [n.dot(a0 - b0), n.dot(a1 - b0), n.dot(a2 - b0)]
	var vb := [b0, b1, b2]
	var peggio := 0.0
	for k in 3:
		var p: float = d[k]
		var q: float = d[(k + 1) % 3]
		var sporge := minf(maxf(p, q), -minf(p, q))
		if sporge <= peggio:
			continue                    # lo spigolo non passa il piano (o di meno di quanto già trovato)
		var t := p / (p - q)
		var punto: Vector3 = (v[k] as Vector3).lerp(v[(k + 1) % 3], t)
		var dentro := INF
		var fuori := false
		for e in 3:
			var u: Vector3 = vb[e]
			var w: Vector3 = vb[(e + 1) % 3]
			var verso := n.cross(w - u)
			var l := verso.length()
			if l < 1e-12:
				fuori = true
				break
			var dist := (verso / l).dot(punto - u)
			if dist < -1e-7:
				fuori = true            # passa fuori da questo triangolo (se è dentro il vicino, lo trova il vicino)
				break
			if bordi_b & (1 << e):
				dentro = minf(dentro, dist)
		if not fuori:
			peggio = maxf(peggio, minf(sporge, dentro))
	return peggio
