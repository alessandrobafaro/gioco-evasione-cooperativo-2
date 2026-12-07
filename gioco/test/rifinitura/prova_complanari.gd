extends Node
## Prova delle superfici che si contendono i pixel (z-fighting), senza schermo. Vedi ARCHITETTURA.md, «Superfici che si
## contendono i pixel». Lo strumento è test/rifinitura/complanari.gd.
##
## Uso:  strumenti/prova.sh res://test/rifinitura/prova_complanari.tscn [-- opzioni]
##   --modelli [A3,B2,…]   ogni modello di modelli/ da solo, chiuso, con lo stile e le superfici unite come nel gioco
##                         (i pezzi dello stesso modello fra loro, posati su un pavimento); senza nomi, tutti
##   --soglia 5            mm: fin dove cercare (predefinita SOGLIA_GRANDI + 1 mm, per vedere con --tutti i quasi)
##   --tutti               elenca anche i casi con due colori uguali (non si vedono) e quelli già ammessi
##   --dove x,y,piano      solo i casi entro 3 m da quel punto di pianta (per guardarli da vicino)
##   --vicino x,y,z[,r]    solo i triangoli entro r m (0,5) da un punto del mondo, in pochi secondi: ogni caso con la
##                         normale e il perché si vede o no (anche quelli ammessi); con --porte meta|aperte le porte
##                         a metà o aperte. Non è una prova: serve a guardare un caso da vicino mentre lo si corregge
##
## Senza --modelli costruisce edificio e arredi e cerca:
##  1. tutto fermo, con le porte chiuse: muri, finiture di pavimenti e solai, soffitti e quello che ci pende,
##     finestre e inferriate, cartelli e targhe, scale e ballatoi, cortile ed esterno, arredi fra loro e contro muri e
##     pavimenti, porte e cancelli chiusi contro i loro telai e i muri;
##  2. le porte e i cancelli a metà e aperti (le parti che si muovono, contro tutto quello che hanno vicino: muri,
##     telai, inferriate fisse, armadietti, arredi, le altre porte);
##  3. le ante, gli sportelli e i cassetti degli arredi aperti (le parti mobili che il gioco apre: armadietti…), contro
##     il loro mobile e quello che hanno intorno.
## Un caso è una coppia di superfici di colore diverso (differenza di almeno DIFFERENZA su un canale sRGB) quasi sullo
## stesso piano, con almeno AREA_CASO di zona in comune, che non sta tutta dentro un solido (Complanari.segna_sepolti) e
## che è troppo vicina per il depth buffer: sullo schermo fa un retino che sfarfalla. La soglia viene dal passo del
## depth buffer (24 bit, near 0,05 m): a distanza d è d² / (0,05 · 2²⁴) ≈ 1,2 µm · d², e due superfici a s l'una
## dall'altra, guardate di fronte, restano pulite fin dove il passo, preso quattro volte, arriva a s:
## d = √(s · 0,05 · 2²⁴ / 4), cioè 14,5 m per 1 mm, 20,5 m per 2 mm, 32 m per 5 mm. Si vede quindi:
##  - una coppia a meno di SOGLIA_SEMPRE (1 mm), dovunque guardi: non regge nemmeno dentro una stanza;
##  - una coppia a meno di SOGLIA_GRANDI (2 mm) se la zona in comune supera AREA_GRANDE e la faccia non è orizzontale:
##    una parete, un'anta, un cartello si guardano di fronte anche da 20-30 m (un corridoio, la sala comune).
## Pavimenti, soffitti e piani orizzontali da 1 mm in su no: da altezza d'occhi si vedono di sbieco, e di sbieco lo
## scarto lungo il raggio cresce come d / (altezza dell'occhio sopra il piano), più in fretta del passo.
## Le coppie dello stesso colore non si vedono: le conta e basta. La prova fallisce se c'è un caso di un tipo che non
## sta fra gli ammessi (FILE_AMMESSI).
##
## La vista isometrica aggiunge due cose (vedi ARCHITETTURA.md, «Nella vista isometrica»).
## 1. La TESTA dei pezzi tagliati (la variante SEZIONE di Stile: le facce di dietro, che si vedono dentro un pezzo
##    aperto dal taglio, dipinte di grigio scuro). Dove il pezzo ne tocca un altro (un muro che continua nel muro
##    accanto, un manifesto appeso, i vestiti dentro l'armadietto) la sua faccia di dietro sta sullo stesso piano della
##    faccia davanti dell'altro, girata verso di lei: dentro il muro tagliato le due si contendevano i pixel (le strisce
##    che cambiano muovendo la vista). Ora la testa si sposta di TESTA_AVANTI verso la telecamera (cartone.gdshaderinc,
##    la prova lo legge da lì) e vince. Le coppie testa/faccia (Complanari: `testa`) si guardano come le guarda la vista
##    isometrica: proiezione ortografica, i quattro quarti di TelecameraGiocatore, profondità a 24 bit su 120 m (passo
##    uniforme di 7 µm). Lungo il raggio di un quarto da cui la testa si vede la faccia sta scarto / coseno davanti
##    alla testa (scarto lungo la normale); dopo lo spostamento la differenza è quella meno TESTA_AVANTI, e se per una
##    fascia della zona in comune larga almeno 3 mm resta entro 0,02 mm da zero la testa è CONTESA (Complanari._contesa):
##    torna il retino. Non contano le coppie tutte sopra la quota del taglio del loro piano (il taglio le toglie; nelle
##    trombe delle scale il taglio segue i piedi e si guardano sempre) e quelle del colore della testa. Il riassunto
##    conta le teste per fascia di scarto: con lo spostamento di 0,1 mm la testa vince fino a 0,045 mm (una faccia
##    verticale; 0,077 una orizzontale), e quelle che toccano davvero stanno entro 0,03.
## 2. Quello che il taglio SCOPRE: un caso sepolto (dentro un solido) ma più vicino di quanto la profondità della
##    vista isometrica separa (Complanari.soglia_iso), da cui un raggio verso una delle telecamere isometriche arriva
##    alla quota del taglio senza trovare una faccia che si disegna (Complanari.segna_sepolti, `scoperto`), si vede.
## E le facce orizzontali a filo della soglia di un taglio (entro FILO_TAGLIO; la soglia sta TAGLIO_FILO sotto la
## quota, e le facce proprio alla quota si tolgono sempre): il discard le taglierebbe a macchie.

const Complanari = preload("res://test/rifinitura/complanari.gd")
const Scale = preload("res://src/edificio/scale.gd")

const DIFFERENZA := 12             # su 255, sul canale più diverso: sotto, i due colori si confondono
const AREA_CASO := 4e-5            # m²: un caso più piccolo di 6 × 6 mm non conta
const SOGLIA_SEMPRE := 0.001       # m: più vicine di così, due superfici si contendono i pixel già a 15 m
const SOGLIA_GRANDI := 0.002       # m: e così, se la zona in comune è grande e non orizzontale (fino a ~20 m)
const AREA_GRANDE := 0.01          # m²: 10 × 10 cm
const ORIZZONTALE := 0.9           # |normale.y| da cui una faccia conta come orizzontale
const TOLLERANZA := 0.00002        # m: il rumore dei float nelle coordinate del mondo (un dettaglio a 1 mm resta a 1 mm)
## Casi lasciati apposta: «tipi» (le due superfici con i loro colori, come le stampa la prova: «arredo F2-monitor-tvcc/
## F2_PareteMonitor [#3b8da6] / arredo …») → gruppo (il modello, o la struttura di un piano), «motivi» gruppo → perché
## resta, «regole» le ragioni comuni. Un tipo nuovo, anche di un modello già nell'elenco, fa fallire la prova; alla fine
## la prova elenca i tipi ammessi che non ha più trovato (corretti: da togliere dal file).
const FILE_AMMESSI := "res://test/rifinitura/complanari_ammessi.json"
## La testa dei pezzi tagliati nella vista isometrica (vedi in cima; margine e fascia sono in Complanari).
const TOCCO_TESTA := 0.00003       # m lungo la normale: fin qui la faccia «tocca» la testa (compressione dei vertici)
const COLORE_TESTA := 0x454A54     # TAGLIO_TESTA di cartone.gdshaderinc in sRGB (0,27 0,29 0,33)
const SHADER_TESTA := "res://src/stile/cartone.gdshaderinc"
const SHADER_TAGLIO := "res://src/stile/taglio.gdshaderinc"
## m: una faccia orizzontale così vicina alla soglia del taglio (TAGLIO_FILO sotto la quota) si taglia a caso (la
## quota ricostruita nel fragment ha qualche µm di rumore); fino a VICINO_TAGLIO la prova la elenca e basta
const FILO_TAGLIO := 0.00001
const VICINO_TAGLIO := 0.00005
var _testa_avanti := -1.0          # TESTA_AVANTI letto dallo shader
var _teste := {}                   # fascia della differenza lungo il raggio → casi (il riassunto)

var fallite: PackedStringArray = []
var _args: PackedStringArray
var _tutti := false
var _dove: Variant = null
var _soglia := SOGLIA_GRANDI + 0.001
var _ammessi := {}                 # tipo → motivo
var _ammessi_nodi := {}            # lo stesso tipo con solo l'ultimo nodo delle due sorgenti (per --modelli) → motivo
var _ammessi_visti := {}           # tipi ammessi trovati


func _ready() -> void:
	get_tree().create_timer(1800.0, true, false, true).timeout.connect(func() -> void:
		print("TEMPO SCADUTO")
		get_tree().quit(1))
	_args = OS.get_cmdline_user_args()
	_tutti = _args.has("--tutti")
	_testa_avanti = _leggi_testa_avanti()
	_carica_ammessi()
	var i := _args.find("--soglia")
	if i >= 0 and i + 1 < _args.size():
		_soglia = float(_args[i + 1]) / 1000.0
	i = _args.find("--dove")
	if i >= 0 and i + 1 < _args.size():
		var p := _args[i + 1].split(",")
		_dove = [float(p[0]), float(p[1]), p[2] if p.size() > 2 else ""]
	if _args.has("--modelli"):
		await _modelli()
	elif _args.has("--vicino"):
		await _vicino()
	else:
		await _mondo()
	print("")
	if fallite.is_empty():
		print("prova_complanari: tutto a posto")
	else:
		print("prova_complanari: %d controlli falliti" % fallite.size())
	get_tree().quit(0 if fallite.is_empty() else 1)


func _nuovo() -> Complanari:
	var c := Complanari.new()
	c.soglia = _soglia
	c.testa_avanti = _testa_avanti
	return c


# ============================================================================================================ modelli

func _modelli() -> void:
	var i := _args.find("--modelli")
	var scelti: PackedStringArray = []
	if i + 1 < _args.size() and not _args[i + 1].begins_with("--"):
		scelti = _args[i + 1].split(",")
	var nomi: Array = []
	for f in DirAccess.get_files_at("res://modelli"):
		if not f.ends_with(".glb"):
			continue
		var nome := f.get_basename()
		if scelti.is_empty():
			nomi.append(nome)
		else:
			for s in scelti:
				if nome.begins_with(s + "-") or nome == s:
					nomi.append(nome)
	nomi.sort()
	var tot_casi := 0
	var tot_uguali := 0
	var tot_ammessi := 0
	var per_modello := {}
	for nome: String in nomi:
		var radice: Node3D = Stile.modello(nome)
		if radice == null:
			continue
		add_child(radice)
		Stile.unisci_superfici(radice)
		# un kit (A7: porta di legno e porta a vetri, una sopra l'altra) ha più pezzi radice che non si usano mai
		# insieme: ognuno si prova da solo, con i suoi figli
		var pezzi: Array = radice.get_children() if not (radice is MeshInstance3D) else [radice]
		var visibili := 0
		for pezzo in pezzi:
			if not (pezzo is Node3D):
				continue
			var c := _nuovo()
			var scatola := AABB()
			var prima := true
			for mi in pezzo.find_children("*", "MeshInstance3D", true, false) + ([pezzo] if pezzo is MeshInstance3D else []):
				if (mi as MeshInstance3D).is_visible_in_tree():
					c.aggiungi(mi, _percorso_in(mi, radice))
					var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
					scatola = b if prima else scatola.merge(b)
					prima = false
			# il pavimento sotto il modello, come nel gioco (se non scende sotto terra): il fondo dei piedini posati a
			# terra ci resta sepolto, come nel mondo
			if not prima and scatola.position.y > -0.001:
				var pav := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(scatola.size.x + 2.0, 0.1, scatola.size.z + 2.0)
				box.material = Stile.materiale_palette("cemento")
				pav.mesh = box
				var centro := scatola.get_center()
				c.aggiungi(pav, "pavimento", 0, [], Transform3D(Basis.IDENTITY, Vector3(centro.x, -0.05, centro.z)))
				pav.free()
			var coppie := c.cerca()
			var casi := c.casi(coppie)
			await c.segna_sepolti(casi, coppie, self)
			for caso: Dictionary in casi:
				var testo := "%s: %s" % [nome, _descrivi(c, caso)]
				var ammesso: String = _ammessi_nodi.get(_tipo_nodi(_tipo(c, caso)), "")
				if _visibile(caso) and ammesso == "":
					visibili += 1
					print("  " + testo)
				elif _visibile(caso):
					tot_ammessi += 1
					if _tutti:
						print("  (ammesso: %s) %s" % [ammesso, testo])
				else:
					tot_uguali += 1
					if _tutti:
						print("  (%s) %s" % [_perche_no(caso), testo])
		if visibili > 0:
			per_modello[nome] = visibili
		tot_casi += visibili
		radice.queue_free()
		await get_tree().process_frame
	print("\nmodelli provati: %d; casi visibili: %d in %d modelli; ammessi: %d; altri (stesso colore, abbastanza lontane, sepolti): %d" % [nomi.size(), tot_casi, per_modello.size(), tot_ammessi, tot_uguali])
	for nome in per_modello:
		print("  %-40s %d" % [nome, per_modello[nome]])
	_controlla(tot_casi == 0, "nessun modello ha pezzi di colore diverso sullo stesso piano (%d casi)" % tot_casi)


static func _percorso_in(n: Node, radice: Node) -> String:
	var parti: PackedStringArray = []
	var x := n
	while x and x != radice.get_parent():
		parti.insert(0, String(x.name))
		x = x.get_parent()
	return "/".join(parti)


# ============================================================================================================ mondo

var edificio: Node3D
var arredi: Node3D
var _visti := {}                   # descrizione breve di un caso → true (le passate delle porte ritrovano quelli fermi)
var _per_tipo := {}                # «tipo a [colore] / tipo b [colore]» → [casi, area]
var _n_visibili := 0
var _n_uguali := 0
var _n_ammessi := 0


func _mondo() -> void:
	var t0 := Time.get_ticks_msec()
	edificio = load("res://scene/edificio.tscn").instantiate()
	add_child(edificio)
	arredi = load("res://scene/arredi.tscn").instantiate()
	add_child(arredi)
	for k in 3:
		await get_tree().physics_frame
	print("edificio e arredi in %d ms" % (Time.get_ticks_msec() - t0))
	var tutte: Array = []
	for mi in edificio.find_children("*", "MeshInstance3D", true, false) + arredi.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).is_visible_in_tree() and (mi as MeshInstance3D).mesh != null:
			tutte.append(mi)

	# --- 1. tutto fermo, porte chiuse ------------------------------------------------------------------------------
	t0 = Time.get_ticks_msec()
	var c := _nuovo()
	for mi: MeshInstance3D in tutte:
		c.aggiungi(mi, _etichetta(mi))
	var t1 := Time.get_ticks_msec()
	var coppie := c.cerca()
	print("\n1. tutto fermo, porte chiuse: %d triangoli (raccolti in %d ms), %d coppie in %d ms" % [c.triangoli(), t1 - t0, coppie.size(), Time.get_ticks_msec() - t1])
	var casi := c.casi(coppie)
	await c.segna_sepolti(casi, coppie, self)
	_elenca(c, casi, "fermo")
	_orizzontali_al_taglio(c)
	c = null

	# --- 2. porte a metà e aperte ----------------------------------------------------------------------------------
	var porte: Array = edificio.porte().values()
	var mobili := {}                   # MeshInstance3D delle porte e delle loro parti → la porta
	for p: Porta in porte:
		for mi in p.find_children("*", "MeshInstance3D", true, false):
			mobili[mi] = p
		for q in p._parti:
			var n: Node3D = q["nodo"]
			for mi in [n] + n.find_children("*", "MeshInstance3D", true, false):
				if mi is MeshInstance3D:
					mobili[mi] = p
	for f: float in [0.5, 1.0]:
		for p: Porta in porte:
			p._applica(f)
		await get_tree().process_frame
		await _passata_mobili(tutte, mobili, "porte %s" % ("a metà" if f < 1.0 else "aperte"))
	for p: Porta in porte:
		p._applica(0.0)

	# --- 3. le parti degli arredi che il gioco apre (armadietti, essiccatoi, frigorifero) --------------------------
	var aperte := _apri_arredi()
	if not aperte.is_empty():
		await get_tree().process_frame
		await _passata_mobili(tutte, aperte, "ante degli arredi aperte")

	print("\nRiassunto per tipo (casi, area totale):")
	var tipi := _per_tipo.keys()
	tipi.sort_custom(func(a: String, b: String) -> bool: return int(_per_tipo[a][0]) > int(_per_tipo[b][0]))
	for t: String in tipi:
		print("  %4d  %8.1f cm²  %s" % [_per_tipo[t][0], float(_per_tipo[t][1]) * 1e4, t])
	print("\nTeste dei pezzi tagliati contro la faccia che toccano (sotto il taglio, di colore diverso), con la testa spostata di %.3f mm:" % (_testa_avanti * 1000.0))
	var fasce := _teste.keys()
	fasce.sort()
	for f: String in fasce:
		print("  %6d  %s" % [_teste[f], f])
	print("\ncasi visibili: %d; ammessi: %d (%d tipi su %d nell'elenco); altri (stesso colore, abbastanza lontane, sepolti; con --tutti l'elenco): %d" % [_n_visibili, _n_ammessi, _ammessi_visti.size(), _ammessi.size(), _n_uguali])
	if _dove == null:
		var spariti: Array = []
		for t: String in _ammessi:
			if not _ammessi_visti.has(t):
				spariti.append(t)
		if not spariti.is_empty():
			print("tipi ammessi che non ci sono più (da togliere da %s):" % FILE_AMMESSI)
			for t: String in spariti:
				print("  " + t)
	_controlla(_n_visibili == 0, "nessuna coppia di superfici di colore diverso sullo stesso piano (%d casi)" % _n_visibili)


## --vicino: i casi fra i triangoli vicini a un punto, con la normale e il perché.
func _vicino() -> void:
	var v := _args[_args.find("--vicino") + 1].split(",")
	var p := Vector3(float(v[0]), float(v[1]), float(v[2]))
	var r := float(v[3]) if v.size() > 3 else 0.5
	edificio = load("res://scene/edificio.tscn").instantiate()
	add_child(edificio)
	arredi = load("res://scene/arredi.tscn").instantiate()
	add_child(arredi)
	var i := _args.find("--porte")
	var f := 0.0
	if i >= 0 and i + 1 < _args.size():
		f = {"meta": 0.5, "aperte": 1.0}.get(_args[i + 1], 0.0)
	for q: Porta in edificio.porte().values():
		q._applica(f)
	for k in 3:
		await get_tree().physics_frame
	var box := AABB(p - Vector3.ONE * r, Vector3.ONE * 2.0 * r)
	var c := _nuovo()
	for mi in edificio.find_children("*", "MeshInstance3D", true, false) + arredi.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.is_visible_in_tree() and m.mesh != null and (m.global_transform * m.mesh.get_aabb()).intersects(box):
			c.aggiungi(m, _etichetta(m), 0, [box])
	var coppie := c.cerca()
	var casi := c.casi(coppie)
	await c.segna_sepolti(casi, coppie, self)
	print("\n%d triangoli entro %.2f m da %s, %d casi:" % [c.triangoli(), r, p, casi.size()])
	for caso: Dictionary in casi:
		var perche := _perche_no(caso)
		if perche == "" and _ammesso(_tipo(c, caso)) != "":
			perche = "ammesso"
		print("  [%s] %s, normale %s" % [perche if perche != "" else "SI VEDE", _descrivi(c, caso), (caso["normale"] as Vector3).snapped(Vector3.ONE * 0.001)])
	_orizzontali_al_taglio(c)


## Una passata sulle parti che si muovono (gruppo 1) contro quello che hanno vicino (gruppo 0).
func _passata_mobili(tutte: Array, mobili: Dictionary, nome: String) -> void:
	var t0 := Time.get_ticks_msec()
	var c := _nuovo()
	var scatole: Array = []
	for mi: MeshInstance3D in mobili:
		if mi.is_visible_in_tree() and mi.mesh:
			c.aggiungi(mi, _etichetta(mi), 1)
			scatole.append((mi.global_transform * mi.mesh.get_aabb()).grow(0.03))
	for mi: MeshInstance3D in tutte:
		if not mobili.has(mi):
			var box := mi.global_transform * mi.mesh.get_aabb()
			var vicine: Array = []
			for s: AABB in scatole:
				if s.intersects(box):
					vicine.append(s)
			if not vicine.is_empty():
				c.aggiungi(mi, _etichetta(mi), 0, vicine)
	var t1 := Time.get_ticks_msec()
	var coppie := c.cerca(1)
	print("\n2. %s: %d triangoli (raccolti in %d ms), %d coppie in %d ms" % [nome, c.triangoli(), t1 - t0, coppie.size(), Time.get_ticks_msec() - t1])
	var casi := c.casi(coppie)
	await c.segna_sepolti(casi, coppie, self)
	_elenca(c, casi, nome)


## Apre le parti degli arredi che il gioco apre (i contenitori «apribile» di dati/oggetti.json, le serie comprese) e
## restituisce le loro MeshInstance3D → l'arredo.
func _apri_arredi() -> Dictionary:
	var f := FileAccess.open("res://dati/oggetti.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var regole: Array = []             # [arredo (id) o "", nodo del modello o "", apribile]
	for k in d.get("contenitori", {}):
		var v: Dictionary = d["contenitori"][k]
		if v.has("apribile") and v.has("arredo"):
			regole.append([String(v["arredo"]), "", v["apribile"]])
	for k in d.get("serie", {}):
		var v: Variant = d["serie"][k]
		if v is Dictionary and (v as Dictionary).has("contenitore") and (v["contenitore"] as Dictionary).has("apribile"):
			regole.append(["", String(v["nodo"]), v["contenitore"]["apribile"]])
	var out := {}
	for a in get_tree().get_nodes_in_group("arredi"):
		for r in regole:
			if (r[0] != "" and String(a.name) != r[0]) or (r[1] != "" and String(a.get_meta("nodo", "")) != r[1]):
				continue
			var ap: Dictionary = r[2]
			var parte := (a as Node).find_child(String(ap["parte"]), true, false) as Node3D
			if parte == null:
				continue
			var prop := String(ap.get("proprieta", "rotation:y"))
			var corsa := float(ap.get("corsa", 0.0))
			if prop.begins_with("rotation"):
				corsa = deg_to_rad(corsa)
				if (a as Node3D).global_transform.basis.determinant() < 0.0 and (prop.ends_with(":y") or prop.ends_with(":z")):
					corsa = -corsa
			parte.set_indexed(prop, float(parte.get_indexed(prop)) + corsa)
			for mi in [parte] + parte.find_children("*", "MeshInstance3D", true, false):
				if mi is MeshInstance3D:
					out[mi] = a
	return out


## La descrizione della sorgente di una mesh: «porta <modello>/<nodo>», «arredo <modello>/<nodo>», «struttura <piano>»
## (le mesh fuse dei piani: muri, solai, finestre, inferriate, scale, soffitti…) o il percorso sotto l'edificio.
func _etichetta(mi: Node) -> String:
	var x := mi
	while x and x != edificio and x != arredi:
		if x is Porta:
			return "porta %s/%s" % [(x as Porta).modello if (x as Porta).modello != "" else "grata", mi.name]
		if x.is_in_group("arredi"):
			return "arredo %s/%s" % [x.get_meta("modello", "?"), mi.name]
		x = x.get_parent()
	var percorso := String(edificio.get_path_to(mi)) if edificio.is_ancestor_of(mi) else String(mi.name)
	if "/Struttura" in percorso:
		return "struttura " + percorso.split("/")[0].trim_prefix("Piano_")
	var re := RegEx.create_from_string("[_ ]?\\d+")
	return re.sub(percorso, "", true)


## Stampa i casi di una passata (quelli nuovi) e li conta per tipo.
func _elenca(c: Complanari, casi: Array, passata: String) -> void:
	var nuovi := 0
	for caso: Dictionary in casi:
		var p: Vector3 = caso["centro"]
		# con il piano (normale e distanza), non solo il posto: due casi delle stesse due sorgenti su due facce dello
		# stesso pezzo (il fondo e il dietro della piastra dell'isola C3) sono due casi, e se il primo è sepolto l'altro si vede
		var n: Vector3 = caso.get("normale", Vector3.ZERO)
		var breve := "%s|%s|%d|%d|%s|%s|%d%s" % [c.sorgenti[caso["a"]], c.sorgenti[caso["b"]], caso["ca"], caso["cb"],
			Vector3i((p / 0.3).round()), Vector3i((n * 20.0).round()), roundi(n.dot(p) / 0.005), "|testa" if caso.get("testa", false) else ""]
		if _visti.has(breve):
			continue
		_visti[breve] = true
		var piano := Mondo.piano_di(p.y + 0.05)
		if _dove != null and (Vector2(p.x, p.z).distance_to(Vector2(_dove[0], _dove[1])) > 3.0 or (_dove[2] != "" and _dove[2] != piano)):
			continue
		var testo := "%s — %s, %s" % [_descrivi(c, caso), piano, _luogo(piano, p)]
		var visibile := _visibile(caso)
		if caso.get("testa", false):
			_conta_testa(caso)
		var tipo := _tipo(c, caso)
		var ammesso := ""
		if visibile:
			ammesso = _ammesso(tipo)
		if visibile and ammesso == "":
			_n_visibili += 1
			nuovi += 1
			print("  [%s] %s" % [passata, testo])
			if not _per_tipo.has(tipo):
				_per_tipo[tipo] = [0, 0.0]
			_per_tipo[tipo][0] += 1
			_per_tipo[tipo][1] += float(caso["area"])
		elif visibile:
			_n_ammessi += 1
			if _tutti:
				print("  [%s, ammesso: %s] %s" % [passata, ammesso, testo])
		else:
			_n_uguali += 1
			if _tutti:
				print("  [%s, %s] %s" % [passata, _perche_no(caso), testo])
	if nuovi == 0:
		print("  nessun caso nuovo")


## Dove sta un punto: la stanza e la porta più vicina (entro 1,5 m) o l'arredo più vicino (entro 1 m).
func _luogo(piano: String, p: Vector3) -> String:
	var st: Dictionary = Mondo.stanza(piano, p.x, p.z) if piano != "" else {}
	var testo := String(st.get("nome", "fuori"))
	var porta: Porta = null
	var dmin := 1.5
	for q: Porta in edificio.porte().values():
		var dd := q.global_position.distance_to(p)
		if dd < dmin:
			dmin = dd
			porta = q
	if porta:
		testo += ", porta " + porta.id
	var arredo: Node3D = null
	dmin = 1.0
	for a in get_tree().get_nodes_in_group("arredi"):
		var dd := (a as Node3D).global_position.distance_to(p)
		if dd < dmin:
			dmin = dd
			arredo = a
	if arredo:
		testo += ", arredo " + String(arredo.name)
	return testo


# ============================================================================================================ ammessi

func _carica_ammessi() -> void:
	var f := FileAccess.open(FILE_AMMESSI, FileAccess.READ)
	if f == null:
		return
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var motivi: Dictionary = d.get("motivi", {})
	var tipi: Dictionary = d.get("tipi", {})
	for t: String in tipi:
		var motivo := String(motivi.get(tipi[t], tipi[t]))
		_ammessi[t] = motivo
		_ammessi_nodi[_tipo_nodi(t)] = motivo


## «sorgente a [colore] / sorgente b [colore]», come nel riassunto per tipo.
static func _tipo(c: Complanari, caso: Dictionary) -> String:
	return "%s [%s] / %s [%s]" % [c.sorgenti[caso["a"]], "testa" if caso.get("testa", false) else Complanari.nome_colore(caso["ca"]),
		c.sorgenti[caso["b"]], Complanari.nome_colore(caso["cb"])]


## Il motivo per cui un tipo è ammesso (nei due versi), o "".
func _ammesso(tipo: String) -> String:
	var parti := tipo.split(" / ")
	for t: String in [tipo, parti[1] + " / " + parti[0] if parti.size() == 2 else tipo]:
		if _ammessi.has(t):
			_ammessi_visti[t] = true
			return _ammessi[t]
	return ""


## Un tipo con solo l'ultimo nodo di ogni sorgente e le due metà in ordine: nella prova dei modelli le sorgenti sono
## i percorsi dentro il modello, nel mondo «arredo <modello>/<nodo>».
static func _tipo_nodi(tipo: String) -> String:
	var parti: Array = []
	for m: String in tipo.split(" / "):
		var i := m.rfind(" [")
		var sorgente := m.substr(0, i) if i >= 0 else m
		parti.append(sorgente.get_slice("/", sorgente.get_slice_count("/") - 1) + (m.substr(i) if i >= 0 else ""))
	parti.sort()
	return " / ".join(parti)


# ============================================================================================================ uscita

func _visibile(caso: Dictionary) -> bool:
	return _perche_no(caso) == ""


## "" se il caso si vede, altrimenti perché no.
func _perche_no(caso: Dictionary) -> String:
	if caso.get("testa", false):
		return _perche_no_testa(caso)
	if Complanari.differenza(caso["ca"], caso["cb"]) < DIFFERENZA:
		return "stesso colore"
	if float(caso["area"]) < AREA_CASO:
		return "troppo piccolo"
	var minima := float(caso.get("minima", caso["distanza"])) + TOLLERANZA
	var orizzontale := absf((caso.get("normale", Vector3.ZERO) as Vector3).y) >= ORIZZONTALE
	if minima >= SOGLIA_SEMPRE and (minima >= SOGLIA_GRANDI or float(caso["area"]) < AREA_GRANDE or orizzontale):
		return "abbastanza lontane"
	if caso.get("sepolto", false) and not caso.get("scoperto", false):
		return "sepolto"
	return ""


## La testa di un pezzo tagliato contro la faccia che tocca (vedi in cima): "" se nella vista isometrica si contendono
## i pixel, altrimenti perché no.
func _perche_no_testa(caso: Dictionary) -> String:
	if Complanari.differenza(COLORE_TESTA, caso["cb"]) < DIFFERENZA:
		return "del colore della testa"
	if float(caso["area"]) < AREA_CASO:
		return "troppo piccolo"
	if not _sotto_taglio(caso):
		return "sopra il taglio"
	if not caso.get("contesa", false):
		return "la testa vince" if float(caso["scarto_max"]) < 0.0001 else "la faccia sta davanti"
	return ""


## Conta una coppia testa/faccia nel riassunto, per fascia: di quanto la faccia sta davanti alla testa (lo scarto più
## grande lungo la normale, se le due facce sono parallele: quelle che si incrociano nella zona in comune a parte).
func _conta_testa(caso: Dictionary) -> void:
	var perche := _perche_no_testa(caso)
	if perche in ["del colore della testa", "troppo piccolo", "sopra il taglio"]:
		return
	var smin := float(caso["scarto_min"])
	var smax := float(caso["scarto_max"])
	var fascia := "testa contesa" if perche == "" else (
		"facce che si incrociano (scarti da meno di -0,005 a più di 0,005 mm)" if smin < -0.000005 and smax > 0.000005 else
		"faccia a filo o dietro la testa (fino a 0,005 mm davanti)" if smax <= 0.000005 else
		"faccia da 0,005 a %.3f mm davanti" % (TOCCO_TESTA * 1000.0) if smax <= TOCCO_TESTA else
		"faccia da %.3f a 0,1 mm davanti" % (TOCCO_TESTA * 1000.0) if smax <= 0.0001 else
		"faccia da 0,1 a 1 mm davanti" if smax <= 0.001 else "faccia più di 1 mm davanti")
	_teste[fascia] = int(_teste.get(fascia, 0)) + 1


## La zona in comune scende sotto la quota del taglio del suo piano (o sta nelle trombe delle scale, dove il taglio
## segue i piedi di chi sale).
func _sotto_taglio(caso: Dictionary) -> bool:
	var p: Vector3 = caso["centro"]
	for r: Rect2 in Scale.rettangoli_taglio():
		if r.has_point(Vector2(p.x, p.z)):
			return true
	var y := float(caso["y_min"])
	var pav := -INF
	for q: float in Stile.PAVIMENTI_TAGLIO:
		if q <= y + 0.05:
			pav = maxf(pav, q)
	return y < pav + Mondo.TAGLIO_ISOMETRICA


## Le facce orizzontali a filo della soglia di un taglio della vista isometrica (un pavimento + 1,25 m, meno
## TAGLIO_FILO): lo shader scarta quello che sta sopra la soglia, e la quota di un punto, ricostruita nel fragment
## dalla posizione nella vista, ha il rumore dei float: una faccia lì sopra si taglierebbe a macchie, diverse a ogni
## spostamento della telecamera. Le facce proprio alla quota (ce ne sono) stanno TAGLIO_FILO sopra la soglia.
func _orizzontali_al_taglio(c: Complanari) -> void:
	var filo := _leggi_costante(SHADER_TAGLIO, "TAGLIO_FILO")
	_controlla(is_equal_approx(filo, Stile.TAGLIO_FILO), "TAGLIO_FILO uguale nello shader (%.1f µm) e in Stile (%.1f µm)" % [filo * 1e6, Stile.TAGLIO_FILO * 1e6])
	var quote: Array[float] = []
	for q: float in Stile.PAVIMENTI_TAGLIO:
		quote.append(q + Mondo.TAGLIO_ISOMETRICA - filo)
	# sorgente e verso (in su, o in giù vista da dietro come testa: quelle che dall'alto si vedono) →
	# [area, scatola, scarto più piccolo, più grande, area a filo]
	var per_sorgente := {}
	for t in c.triangoli():
		if absf(c.nrm[t].y) < 0.9999:
			continue
		var su := c.nrm[t].y > 0.0
		if not su and c.testa[t] == 0:
			continue                       # rivolta in giù e senza testa: dall'alto non si disegna
		var a := c.v[t * 3]
		var b := c.v[t * 3 + 1]
		var d := c.v[t * 3 + 2]
		for h in quote:
			var lo := minf(a.y, minf(b.y, d.y)) - h
			var hi := maxf(a.y, maxf(b.y, d.y)) - h
			if lo > -VICINO_TAGLIO and hi < VICINO_TAGLIO:
				var nome := "%s [%s] (%s)" % [c.sorgenti[c.src[t]], Complanari.nome_colore(c.col[t]), "in su" if su else "testa, in giù"]
				var area := (b - a).cross(d - a).length() * 0.5
				var prima: Array = per_sorgente.get(nome, [0.0, AABB(a, Vector3.ZERO), INF, -INF, 0.0])
				prima[0] = float(prima[0]) + area
				prima[1] = (prima[1] as AABB).expand(a).expand(b).expand(d)
				prima[2] = minf(prima[2], lo)
				prima[3] = maxf(prima[3], hi)
				if lo > -FILO_TAGLIO and hi < FILO_TAGLIO:
					prima[4] = float(prima[4]) + area
				per_sorgente[nome] = prima
	print("\nFacce orizzontali vicine alla soglia del taglio, %.0f µm sotto la quota (entro %.0f µm; a filo, entro %.0f µm, si tagliano a caso):" % [
		filo * 1e6, VICINO_TAGLIO * 1e6, FILO_TAGLIO * 1e6])
	var a_filo := 0
	for nome: String in per_sorgente:
		var r: Array = per_sorgente[nome]
		var s: AABB = r[1]
		print("  %s: %.1f cm², da %+.1f a %+.1f µm dalla soglia%s, x %.2f–%.2f, z %.2f–%.2f, a %.5f m" % [nome,
			float(r[0]) * 1e4, float(r[2]) * 1e6, float(r[3]) * 1e6,
			", a filo %.1f cm²" % (float(r[4]) * 1e4) if float(r[4]) > 0.0 else "",
			s.position.x, s.end.x, s.position.z, s.end.z, s.position.y])
		if float(r[4]) >= AREA_CASO:
			a_filo += 1
	if per_sorgente.is_empty():
		print("  nessuna")
	_controlla(a_filo == 0, "nessuna faccia orizzontale a filo della soglia del taglio della vista isometrica (%d sorgenti)" % a_filo)


## TESTA_AVANTI di cartone.gdshaderinc, in metri (0 se non c'è: la testa non si sposta).
static func _leggi_testa_avanti() -> float:
	return _leggi_costante(SHADER_TESTA, "TESTA_AVANTI")


## Una `const float` di uno shader, in metri (0 se non c'è).
static func _leggi_costante(file: String, nome: String) -> float:
	var re := RegEx.create_from_string("const\\s+float\\s+" + nome + "\\s*=\\s*([0-9.eE+-]+)")
	var m := re.search(FileAccess.get_file_as_string(file))
	return float(m.get_string(1)) if m else 0.0


func _descrivi(c: Complanari, caso: Dictionary) -> String:
	var p: Vector3 = caso["centro"]
	if caso.get("testa", false):
		return "%s [testa] / %s [%s]: %.1f cm², la faccia da %.4f a %.4f mm davanti alla testa, in (%.2f, %.2f, %.2f)" % [
			c.sorgenti[caso["a"]], c.sorgenti[caso["b"]], Complanari.nome_colore(caso["cb"]), float(caso["area"]) * 1e4,
			float(caso["scarto_min"]) * 1000.0, float(caso["scarto_max"]) * 1000.0, p.x, p.y, p.z]
	return "%s [%s] / %s [%s]: %.1f cm² a %.2f mm%s%s, in (%.2f, %.2f, %.2f)" % [c.sorgenti[caso["a"]], Complanari.nome_colore(caso["ca"]),
		c.sorgenti[caso["b"]], Complanari.nome_colore(caso["cb"]), float(caso["area"]) * 1e4, float(caso.get("minima", caso["distanza"])) * 1000.0,
		" (facce opposte)" if caso["opposte"] else "",
		" (dentro un solido, ma il taglio della vista isometrica lo scopre)" if caso.get("scoperto", false) else "", p.x, p.y, p.z]


func _controlla(cond: bool, testo: String) -> bool:
	print(("  ok    " if cond else "  NO    ") + testo)
	if not cond:
		fallite.append(testo)
	return cond
