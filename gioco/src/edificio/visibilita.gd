extends Node3D
## Visibilita — la regia di che cosa si disegna, piano per piano, secondo dove sta la telecamera di QUESTO computer
## (get_viewport().get_camera_3d(): quella del giocatore, o quella di una prova). La crea Edificio in _ready come
## figlio "Visibilita". Non cambia niente nel mondo: niente nodi nascosti, niente collisioni tolte, la simulazione e
## le regole non se ne accorgono (visible e is_visible_in_tree() restano come sono, e le regole li usano).
##
## Come: ogni cosa disegnata ha uno strato di resa (GeometryInstance3D.layers) che dice il suo piano, e la telecamera
## disegna solo gli strati dei piani che si possono vedere (Camera3D.cull_mask); il sole fa ombra solo con quelli
## (Stile.imposta_maschera_ombre). Due strati per piano:
##   STRUTTURA  muri, pavimenti, soffitti, scale, finestre (le mesh fuse di Edificio);
##   CONTENUTO  porte, telecamere, ventole, arredi (Arredi), persone (Popolazione), giocatori, oggetti posati;
##              quello che ne sta tutto sopra il taglio della vista isometrica ha invece lo strato ALTI del piano, che
##              si disegna insieme al contenuto (vedi «LA VISTA ISOMETRICA»).
## Quello che non ha uno di questi strati (strada, montacarichi) si disegna sempre.
## Le lampade non c'entrano: Edificio accende le più vicine come prima, così la luce non cambia.
##
## Quali piani. Il taglio è fra il sotterraneo (con il cunicolo) e i piani di sopra, dove c'è tanto da guadagnare e
## pochi buchi: da sotto terra si disegna il sotterraneo, più la sola struttura del piano terra (la sua lastra è il
## soffitto del sotterraneo: spostarla nelle mesh di sotto cambierebbe, nel renderer compatibility, quali lampade
## illuminano le mesh fuse); da sopra solo il piano terra, il primo piano e i tetti
## (fra questi tre si vede quasi sempre qualcosa, dal cortile, dalle finestre, dal vuoto della sala comune: lì lavora
## l'occlusione di Godot, con i muri e i solai come occlusori). Si disegnano tutti e quattro quando dalla telecamera si
## vede un «portale» fra i due mondi: un buco nel solaio del piano terra (scale S1 e S4, montacarichi, scivolo, pozzo
## della botola della portineria) o il tombino del cortile. «Si vede» vuol dire che un raggio dalla telecamera a un
## punto del portale non incontra muri, solai o porte piene chiuse (le collisioni di Edificio sullo strato della
## vista; arredi, rampe delle scale, montacarichi, sbarre e vetri non contano; botole e tombino, che stanno nel
## portale e sono del piano di sopra,
## contano solo guardando da sopra). Dentro una tromba delle scale, accanto al buco o nella stessa stanza (piccola:
## scale, montacarichi, scivolo, portineria) si disegna tutto. Il tombino è una grata: da sopra si vede il pozzo, che
## per questo Edificio mette anche fra la struttura del piano terra (strati di tutti e due).
## Conta solo la posizione della telecamera, non dove guarda: girandosi non spunta niente in ritardo. Il conto si
## rifà quando la telecamera si sposta di 25 cm, e comunque due volte al secondo (porte che si aprono); costa da
## 140 a 240 raggi, 1–2 ms su questa macchina di prova (vedi test/rifinitura/prova_visibilita). Con più giocatori ognuno ha la sua telecamera e il suo conto: è tutto locale.
##
## LA VISTA ISOMETRICA. La telecamera del gioco (TelecameraGiocatore) dice nel suo meta "piano_vista" quale piano si
## guarda (quello dei piedi del personaggio), e allora la regola è un'altra, senza raggi: si disegna tutto il piano
## guardato (il taglio dei muri, src/stile/taglio.gdshaderinc, toglie quello che coprirebbe le stanze) e i piani sotto
## che si possono vedere, mai quelli sopra:
##   s (anche dal cunicolo)  il sotterraneo;
##   pt                      il piano terra, più il sotterraneo se un buco del solaio (scale S1 e S4, montacarichi,
##                           scivolo, pozzo della botola) è nell'inquadratura: dal buco si vede giù;
##   p1                      il primo piano e il piano terra (dal vuoto della sala comune, dai ballatoi, dal cortile;
##                           sotto i solai il piano terra non si vede: lo nasconde l'occlusione);
##   t                       i tetti, il primo piano e il piano terra (il cortile, le finestre).
## Gli occlusori (Edificio, Piano_<piano>/Occlusori e Occlusori_solai) seguono: accesi solo i muri dei piani sotto
## quello guardato e i solai fino al suo pavimento (un muro intero del piano guardato nasconderebbe quello che il
## taglio lascia vedere; i piani di sopra non si disegnano). Spegnerli (visible) non cambia niente per le regole.
## Il sole (Forward+) fa ancora ombra con la struttura dei piani di sopra: le stanze restano in ombra come prima.
## Quello che del contenuto di un piano sta tutto sopra il suo taglio (lampade, condotti, ventole, telecamere, quadri e
## orologi appesi in alto) ha uno strato suo, ALTI (segna_alti, lo chiamano Edificio e Arredi): guardando quel piano
## il taglio lo toglierebbe tutto, e allora non si disegna nemmeno (chiamate di disegno in meno); per il resto va con
## il contenuto del suo piano.
## Le telecamere senza quel meta (le prove, le foto, il menu) usano la regola dei portali qui sopra.
##
## Per le prove: attiva (false = si disegna tutto, come prima), aggiorna_subito(), piani_struttura, piani_contenuto,
## raggi e tempo_us dell'ultimo conto, segnale cambiata. Arredi e Popolazione mettono gli strati da sé (etichetta()).

signal cambiata

const _Scale := preload("res://src/edificio/scale.gd")
const _Mondo := preload("res://src/nucleo/mondo.gd")

const PIANI := ["s", "pt", "p1", "t"]
const SOPRA := ["pt", "p1", "t"]
const QUOTA := {"s": -3.5, "pt": 0.0, "p1": 3.5, "t": 7.0}
## strati di resa (1 << n vuol dire lo strato n + 1 dell'editor): 11–14 struttura, 15–18 contenuto
const STRUTTURA := {"s": 1 << 10, "pt": 1 << 11, "p1": 1 << 12, "t": 1 << 13}
const CONTENUTO := {"s": 1 << 14, "pt": 1 << 15, "p1": 1 << 16, "t": 1 << 17}
const TUTTI := 0xFF << 10
## Il contenuto di un piano tutto sopra il taglio della vista isometrica (segna_alti): strati 2–5 dell'editor.
const ALTI := {"s": 1 << 1, "pt": 1 << 2, "p1": 1 << 3, "t": 1 << 4}
## Tutti gli strati di cui decide questa regia (TUTTI e ALTI).
const PIANI_TUTTI := TUTTI | (0xF << 1)
## m: una cosa è «alta» se comincia almeno tanto sopra il taglio. Niente di quello che può diventare alto si muove in
## giù (ante e cassetti girano e scorrono di lato; botole e serrande stanno sul pavimento o restano in alto).
const MARGINE_ALTI := 0.01
const STRATO_VISTA := 32                  # Mondo.STRATO_VISTA (qui si usa anche quando Mondo non c'è)
const SPOSTAMENTO := 0.25                 # m di telecamera che fanno rifare il conto
const ATTESA := 0.5                       # s: il conto si rifà comunque (porte che si aprono)
const PASSO := 0.6                        # m fra i punti di un portale
const SOLAIO := 0.3                       # spessore dei solai
const STANZA_PICCOLA := 60.0              # m²: da una stanza così, con un buco dentro, il buco si vede sempre
const ATTRAVERSABILI := ["scala", "montacarichi"]   # collisioni di Edificio che non fermano lo sguardo
const VICINO := 0.9                       # m: accanto a un portale (entro 1 m di quota) lo si vede sempre,
const VICINO_QUOTA := 1.8                 # e anche sopra o sotto il buco entro questa quota (le scale)

## false: si disegna tutto (la maschera della telecamera e delle ombre torna piena).
var attiva := true:
	set(v):
		attiva = v
		aggiorna_subito()
## piano → true per i piani di cui si disegna la struttura / il contenuto (dopo l'ultimo conto).
var piani_struttura: Dictionary = {"s": true, "pt": true, "p1": true, "t": true}
var piani_contenuto: Dictionary = {"s": true, "pt": true, "p1": true, "t": true}
## Quanti raggi ha tirato l'ultimo conto e quanto ci ha messo (per le misure).
var raggi := 0
var tempo_us := 0

var _portali: Array = []          # { q, r: Rect2, sopra, sotto: PackedVector3Array, ultimo, stanze, buco }
var _ultima := Vector3.INF
var _firma_vista := ""            # vista isometrica: piano, imbardata e zoom dell'ultimo conto
var _occlusori_per := "?"         # per quale piano guardato sono accesi gli occlusori ("" tutti)
var _attesa := 0.0
var _maschera := -1
var _ombre_in_piu := 0            # strati che fanno ombra al sole anche se non si disegnano (vista isometrica)
var _edificio: Node3D
var _arredi_mobili: Array = []    # [nodo, piano, y]
var _conta_arredi := 0.0
var _raggio := PhysicsRayQueryParameters3D.new()


## Mette lo strato di resa `strato` a tutto quello che si disegna sotto `radice` (luci escluse: sono Light3D, non
## GeometryInstance3D), e lo ricorda nel meta "strato" della radice.
static func etichetta(radice: Node, strato: int) -> void:
	if radice == null:
		return
	if radice is GeometryInstance3D:
		(radice as GeometryInstance3D).layers = strato
	for g in radice.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).layers = strato
	radice.set_meta("strato", strato)


## Le mesh che sotto `radice` hanno lo strato del contenuto di un piano e cominciano più di MARGINE_ALTI sopra il
## taglio della vista isometrica di quel piano (Mondo.TAGLIO_ISOMETRICA sopra il pavimento) passano allo strato ALTI
## del piano. Non quelle sopra le rampe delle scale e il vano del montacarichi (Scale.rettangoli_taglio): lì il taglio
## segue i piedi di chi sale. Da chiamare una volta, con il mondo costruito e al suo posto (Edificio, Arredi). Torna quanti.
static func segna_alti(radice: Node) -> int:
	if radice == null:
		return 0
	var scale_mc: Array[Rect2] = []
	for r in _Scale.rettangoli_taglio():
		scale_mc.append(r.grow(0.3))
	var n := 0
	for g in radice.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		# mesh e MultiMesh (decori, lancette); di un MultiMesh riempito da RenderingServer (le macchie delle ombre) la
		# scatola può essere vuota, nell'origine: quelli no
		if gi is MeshInstance3D:
			if (gi as MeshInstance3D).mesh == null:
				continue
		elif gi is MultiMeshInstance3D:
			var mm := (gi as MultiMeshInstance3D).multimesh
			if mm == null or mm.instance_count == 0 or mm.get_aabb().size == Vector3.ZERO:
				continue
		else:
			continue
		var piano := ""
		for p in PIANI:
			if gi.layers == CONTENUTO[p]:
				piano = p
		if piano == "" or not gi.is_inside_tree():
			continue
		var box := gi.global_transform * gi.get_aabb()
		if box.position.y < float(QUOTA[piano]) + _Mondo.TAGLIO_ISOMETRICA + MARGINE_ALTI:
			continue
		var pianta := Rect2(box.position.x, box.position.z, maxf(box.size.x, 0.01), maxf(box.size.z, 0.01))
		if scale_mc.any(func(r: Rect2) -> bool: return r.intersects(pianta)):
			continue
		gi.layers = ALTI[piano]
		n += 1
	return n


## Il piano dove sta un punto (la telecamera): il più alto la cui lastra comincia sotto di lui.
static func piano_di(y: float) -> String:
	var scelto := "s"
	for p in PIANI:
		if y >= float(QUOTA[p]) - 0.3:
			scelto = p
	return scelto


## I portali fra il sotterraneo e i piani di sopra: i buchi del solaio del piano terra (ctx.fori["pt"]) e gli
## altri (il tombino del cortile). Lo chiama Edificio dopo la costruzione.
func prepara(edificio: Node3D, buchi: Array, altri: Array) -> void:
	_edificio = edificio
	_portali.clear()
	for r: Rect2 in buchi:
		_aggiungi(float(QUOTA["pt"]), r, true)
	for r: Rect2 in altri:
		_aggiungi(float(QUOTA["pt"]), r, false)


func _aggiungi(q: float, r: Rect2, buco: bool) -> void:
	# punti del buco: una griglia, stretta di 8 cm dai bordi, sulla faccia di sopra del solaio (per chi guarda da
	# sopra) e su quella di sotto (per chi guarda da sotto): così lo spessore del solaio non nasconde l'orlo vicino
	var dentro := r.grow(-0.08)
	if dentro.size.x <= 0.0 or dentro.size.y <= 0.0:
		dentro = Rect2(r.get_center(), Vector2.ZERO)
	var nx := maxi(1, ceili(dentro.size.x / PASSO)) + 1
	var nz := maxi(1, ceili(dentro.size.y / PASSO)) + 1
	var sopra := PackedVector3Array()
	var sotto := PackedVector3Array()
	for i in nx:
		for k in nz:
			var x := dentro.position.x + dentro.size.x * (float(i) / maxf(nx - 1, 1))
			var z := dentro.position.y + dentro.size.y * (float(k) / maxf(nz - 1, 1))
			sopra.append(Vector3(x, q - 0.02, z))
			sotto.append(Vector3(x, q - SOLAIO + 0.02, z))
	# le stanze dove sta il buco, piano per piano (quelle piccole: scale, montacarichi, scivolo, portineria)
	var stanze := {}
	var mondo := get_node_or_null(^"/root/Mondo")
	if mondo:
		var c := r.get_center()
		for piano in PIANI:
			var st: Dictionary = mondo.stanza(piano, c.x, c.y)
			if st.is_empty():
				continue
			var rr: Array = st["r"]
			if (float(rr[2]) - float(rr[0])) * (float(rr[3]) - float(rr[1])) <= STANZA_PICCOLA:
				stanze[piano] = String(st["id"])
	# buco: un foro nel solaio del piano terra (il tombino no: il suo pozzo è anche fra la struttura del piano terra)
	_portali.append({"q": q, "r": r, "sopra": sopra, "sotto": sotto, "ultimo": 0, "stanze": stanze, "buco": buco})


func portali() -> Array:
	return _portali


func _ready() -> void:
	process_priority = 110             # dopo la telecamera del giocatore (100): conta dove sta in questo fotogramma
	_raggio.collision_mask = STRATO_VISTA


func _process(dt: float) -> void:
	_attesa -= dt
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := cam.global_position
	if _attesa <= 0.0 or p.distance_squared_to(_ultima) > SPOSTAMENTO * SPOSTAMENTO \
			or (cam.has_meta("piano_vista") and _firma(cam) != _firma_vista):
		_aggiorna(cam)
	elif _maschera >= 0 and cam.cull_mask & PIANI_TUTTI != _maschera:
		cam.cull_mask = (cam.cull_mask & ~PIANI_TUTTI) | _maschera    # un'altra telecamera è diventata quella corrente
	_conta_arredi -= dt
	if _conta_arredi <= 0.0:
		_conta_arredi = 1.0
		_controlla_arredi()


## Rifà subito il conto con la telecamera corrente (per le prove, e dopo un cambio di personaggio).
func aggiorna_subito() -> void:
	if not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam:
		_aggiorna(cam)


func _aggiorna(cam: Camera3D) -> void:
	_attesa = ATTESA
	_ultima = cam.global_position
	if not attiva:
		_applica(cam, PIANI, PIANI)
		_occlusori("")
		return
	if cam.has_meta("piano_vista"):
		_aggiorna_isometrica(cam)
		return
	_occlusori("")
	var t0 := Time.get_ticks_usec()
	raggi = 0
	var p := cam.global_position
	var aperto := false
	for po in _portali:
		if _portale_visto(po, p):
			aperto = true
			break
	tempo_us = Time.get_ticks_usec() - t0
	if aperto:
		_applica(cam, PIANI, PIANI)
	elif piano_di(p.y) == "s":
		# la struttura del piano terra serve anche da sotto: la lastra del piano terra è il soffitto del sotterraneo
		_applica(cam, ["s", "pt"], ["s"])
	else:
		_applica(cam, SOPRA, SOPRA)


# ---------------------------------------------------------------- la vista isometrica

## Che cosa cambia il conto della vista isometrica: il piano, e (per i buchi nell'inquadratura) dove si guarda.
func _firma(cam: Camera3D) -> String:
	var p := cam.global_position
	return "%s|%d|%d|%d|%d" % [cam.get_meta("piano_vista"), roundi(p.x), roundi(p.z), roundi(cam.global_rotation.y * 10.0), roundi(cam.size)]


func _aggiorna_isometrica(cam: Camera3D) -> void:
	_firma_vista = _firma(cam)
	var t0 := Time.get_ticks_usec()
	raggi = 0
	var piano := String(cam.get_meta("piano_vista"))
	var struttura: Array = []
	match piano:
		"s":
			struttura = ["s"]
		"pt", "p1":
			struttura = ["pt"] if piano == "pt" else ["pt", "p1"]
			if piano == "pt" and _buco_inquadrato(cam):
				struttura.append("s")
		_:
			struttura = ["pt", "p1", "t"]
	tempo_us = Time.get_ticks_usec() - t0
	# i piani di sopra non si disegnano, ma fanno ombra al sole (Forward+): le stanze restano all'ombra come prima
	var sopra := 0
	for q in PIANI:
		if float(QUOTA[q]) > float(QUOTA.get(piano, 0.0)):
			sopra |= STRUTTURA[q]
	# del piano guardato non si disegna quello che il taglio toglierebbe tutto (ALTI)
	_applica(cam, struttura, struttura, sopra, piano)
	_occlusori(piano)


## C'è un buco del solaio del piano terra nell'inquadratura?
func _buco_inquadrato(cam: Camera3D) -> bool:
	for po in _portali:
		if not po["buco"]:
			continue
		var r: Rect2 = po["r"]
		var q: float = po["q"]
		for v in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), r.get_center()]:
			if cam.is_position_in_frustum(Vector3(v.x, q, v.y)):
				return true
	return false


## Gli occlusori per la vista isometrica sul piano `piano` ("" tutti accesi, come per le altre telecamere): i muri dei
## piani sotto quello guardato e i solai fino al suo pavimento.
func _occlusori(piano: String) -> void:
	if piano == _occlusori_per or _edificio == null:
		return
	_occlusori_per = piano
	var guardato := PIANI.find(piano)
	for i in PIANI.size():
		var n := _edificio.get_node_or_null("Piano_" + PIANI[i])
		if n == null:
			continue
		var muri := n.get_node_or_null("Occlusori") as OccluderInstance3D
		var solai := n.get_node_or_null("Occlusori_solai") as OccluderInstance3D
		if muri:
			muri.visible = guardato < 0 or i < guardato
		if solai:
			solai.visible = guardato < 0 or i <= guardato


## Disegna la struttura dei piani `struttura` e il contenuto dei piani `contenuto` (con le sue cose alte, ALTI, tranne
## quelle del piano `senza_alti`); al sole fanno ombra quelli, tutte le cose alte del contenuto e `ombre_in_piu`.
func _applica(cam: Camera3D, struttura: Array, contenuto: Array, ombre_in_piu: int = 0, senza_alti := "") -> void:
	var m := 0
	var alti := 0
	var ps := {}
	var pc := {}
	for q in PIANI:
		ps[q] = q in struttura
		pc[q] = q in contenuto
		if ps[q]:
			m |= STRUTTURA[q]
		if pc[q]:
			m |= CONTENUTO[q]
			alti |= ALTI[q]
	var vista := m | (alti & ~int(ALTI.get(senza_alti, 0)))
	if cam:
		cam.cull_mask = (cam.cull_mask & ~PIANI_TUTTI) | vista
	var cambiata_ora := vista != _maschera or ombre_in_piu != _ombre_in_piu
	_maschera = vista
	_ombre_in_piu = ombre_in_piu
	piani_struttura = ps
	piani_contenuto = pc
	if cambiata_ora:
		var stile := get_node_or_null(^"/root/Stile")
		if stile:
			stile.imposta_maschera_ombre((~PIANI_TUTTI | m | alti | ombre_in_piu) & 0xFFFFFFFF)
		cambiata.emit()


## Si vede almeno un punto del portale dalla posizione p?
func _portale_visto(po: Dictionary, p: Vector3) -> bool:
	var r: Rect2 = po["r"]
	var q: float = po["q"]
	var pp := Vector2(p.x, p.z)
	var dy := absf(p.y - q)
	if (dy < VICINO_QUOTA and r.has_point(pp)) or (dy < 1.0 and r.grow(VICINO).has_point(pp)):
		return true
	# nella stessa stanza (piccola) del buco, su un piano qualunque: le collisioni di tramogge, cappe e scale sono
	# scatole piene dove l'occhio invece passa
	var stanze: Dictionary = po["stanze"]
	if not stanze.is_empty():
		var piano := piano_di(p.y)
		var mondo := get_node_or_null(^"/root/Mondo")
		if stanze.has(piano) and mondo and String(mondo.stanza(piano, p.x, p.z).get("id", "")) == stanze[piano]:
			return true
	var da_sotto := p.y < q - SOLAIO * 0.5
	if absf(p.y - (q - SOLAIO * 0.5)) < 0.2:
		return false                   # di taglio: il portale non si vede
	var spazio := get_world_3d().direct_space_state
	# botole e tombino sono del piano di sopra e stanno nel portale: da sotto si vedono (e con loro il piano di sopra),
	# da sopra chiusi coprono il buco
	var punti: PackedVector3Array = po["sotto"] if da_sotto else po["sopra"]
	var primo: int = po["ultimo"]          # prima il punto che l'ultima volta si vedeva
	for k in punti.size():
		var i := (primo + k) % punti.size()
		if _libero(spazio, p, punti[i], da_sotto):
			po["ultimo"] = i
			return true
	return false


## Il raggio da a a b non incontra niente che fermi lo sguardo e che faccia parte dell'edificio (muri, solai, porte
## piene). Si attraversano gli arredi, le rampe delle scale e la piattaforma del montacarichi (le loro collisioni sono
## scatole piene dove l'occhio passa di lato o dalle fessure), le botole solo se `botole`.
func _libero(spazio: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, botole: bool) -> bool:
	_raggio.from = a
	_raggio.to = b
	_raggio.exclude = []
	var escludi: Array[RID] = []
	for i in 4:
		raggi += 1
		var hit := spazio.intersect_ray(_raggio)
		if hit.is_empty():
			return true
		var c: Object = hit.get("collider")
		if c is Node and (c as Node).has_meta("categoria"):
			var cat := String((c as Node).get_meta("categoria"))
			if not (cat in ATTRAVERSABILI or (botole and cat == "botola")):
				return false
		escludi.append(hit["rid"])
		_raggio.exclude = escludi
	return false


# ---------------------------------------------------------------- arredi che cambiano piano

## Gli arredi che si possono spostare (carrelli spinti, cose messe a posto dalle regole) possono finire su un altro
## piano (montacarichi, scivolo): una volta al secondo si guarda se qualcuno ha cambiato quota e gli si rimette lo
## strato giusto. Costa poco: 875 posizioni.
func _controlla_arredi() -> void:
	var arredi := _edificio.get_parent().get_node_or_null("Arredi") if _edificio and _edificio.get_parent() else null
	if arredi == null:
		return
	if _arredi_mobili.is_empty():
		for piano in PIANI:
			var n := arredi.get_node_or_null("Piano_" + piano)
			if n == null:
				continue
			for a in n.get_children():
				if a is Node3D:
					_arredi_mobili.append([a, piano, (a as Node3D).global_position.y])
	for voce in _arredi_mobili:
		var a: Node3D = voce[0]
		if not is_instance_valid(a) or not a.is_inside_tree():
			continue
		var dy := a.global_position.y - float(voce[2])
		if absf(dy) < 2.0:
			continue
		var nuovo := piano_di(float(QUOTA[voce[1]]) + dy + 0.1)
		voce[2] = a.global_position.y
		if nuovo != voce[1]:
			etichetta(a, CONTENUTO[nuovo])
			voce[1] = nuovo
