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
##   CONTENUTO  porte, telecamere, ventole, arredi (Arredi), persone (Popolazione).
## Quello che non ha uno di questi strati (giocatori, oggetti delle regole, strada, montacarichi) si disegna sempre.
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
## Per le prove: attiva (false = si disegna tutto, come prima), aggiorna_subito(), piani_struttura, piani_contenuto,
## raggi e tempo_us dell'ultimo conto, segnale cambiata. Arredi e Popolazione mettono gli strati da sé (etichetta()).

signal cambiata

const PIANI := ["s", "pt", "p1", "t"]
const SOPRA := ["pt", "p1", "t"]
const QUOTA := {"s": -3.5, "pt": 0.0, "p1": 3.5, "t": 7.0}
## strati di resa (1 << n vuol dire lo strato n + 1 dell'editor): 11–14 struttura, 15–18 contenuto
const STRUTTURA := {"s": 1 << 10, "pt": 1 << 11, "p1": 1 << 12, "t": 1 << 13}
const CONTENUTO := {"s": 1 << 14, "pt": 1 << 15, "p1": 1 << 16, "t": 1 << 17}
const TUTTI := 0xFF << 10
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

var _portali: Array = []          # { q, r: Rect2, sopra, sotto: PackedVector3Array, ultimo, stanze }
var _ultima := Vector3.INF
var _attesa := 0.0
var _maschera := -1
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
	for r: Rect2 in buchi + altri:
		_aggiungi(float(QUOTA["pt"]), r)


func _aggiungi(q: float, r: Rect2) -> void:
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
	_portali.append({"q": q, "r": r, "sopra": sopra, "sotto": sotto, "ultimo": 0, "stanze": stanze})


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
	if _attesa <= 0.0 or p.distance_squared_to(_ultima) > SPOSTAMENTO * SPOSTAMENTO:
		_aggiorna(cam)
	elif _maschera >= 0 and cam.cull_mask & TUTTI != _maschera:
		cam.cull_mask = (cam.cull_mask & ~TUTTI) | _maschera      # un'altra telecamera è diventata quella corrente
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
		return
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


func _applica(cam: Camera3D, struttura: Array, contenuto: Array) -> void:
	var m := 0
	var ps := {}
	var pc := {}
	for q in PIANI:
		ps[q] = q in struttura
		pc[q] = q in contenuto
		if ps[q]:
			m |= STRUTTURA[q]
		if pc[q]:
			m |= CONTENUTO[q]
	if cam:
		cam.cull_mask = (cam.cull_mask & ~TUTTI) | m
	var cambiata_ora := m != _maschera
	_maschera = m
	piani_struttura = ps
	piani_contenuto = pc
	if cambiata_ora:
		var stile := get_node_or_null(^"/root/Stile")
		if stile:
			stile.imposta_maschera_ombre((~TUTTI | m) & 0xFFFFFFFF)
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
