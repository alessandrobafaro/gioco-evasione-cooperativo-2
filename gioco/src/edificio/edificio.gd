class_name Edificio
extends Node3D
## Edificio — il carcere in 3D, costruito in _ready() dai dati di Mondo.piante (uguale su tutti i computer).
## Contratto in ARCHITETTURA.md, sezione «edificio». Coordinate: X = x di pianta, Z = y di pianta, Y = quota.
##
## Figli: Piano_s, Piano_pt, Piano_p1, Piano_t (muri, solai, porte, scale, luci, telecamere di quel livello) ed
## Esterno (terreno, strada). Ogni piano ha: Struttura (mesh fuse), Collisioni (corpi statici per categoria),
## Porte, Telecamere, Luci, Scale, Occlusori (muri e solai come occlusori di Godot), Ombre (le fasce scure lungo gli
## spigoli delle stanze, src/edificio/ombre_ambiente.gd: l'occlusione ambientale ferma, un MultiMesh per piano).
##
## Prestazioni: le superfici di colore pieno di ogni mesh sono unite in una (Stile.unisci_superfici); ogni piano ha i
## suoi strati di resa e il figlio Visibilita (src/edificio/visibilita.gd) fa disegnare alla telecamera di questo
## computer solo i piani che da lì si possono vedere. Muri e solai sono anche occlusori. Niente di questo tocca nodi,
## nomi, collisioni o visibilità.

signal costruito
signal giocatore_in_strada(corpo: Node3D)     # un corpo del gruppo "giocatori" è uscito dal portone sulla strada

const C = preload("res://src/edificio/costruttore.gd")
const Muri = preload("res://src/edificio/muri.gd")
const Solai = preload("res://src/edificio/solai.gd")
const Scale = preload("res://src/edificio/scale.gd")
const Via1 = preload("res://src/edificio/via1.gd")
const Esterno = preload("res://src/edificio/esterno.gd")
const Soffitti = preload("res://src/edificio/soffitti.gd")
const Telecamere = preload("res://src/edificio/telecamere.gd")
const Visibilita = preload("res://src/edificio/visibilita.gd")
const OmbreAmbiente = preload("res://src/edificio/ombre_ambiente.gd")

const LUCI_ACCESE := 24

var buio := false
var tempo_costruzione_ms := 0.0
var _attesa_luci := 0.0
var _ultima_camera := Vector3.INF
var statistiche: Dictionary = {}

var _porte: Dictionary = {}
var _punti: Dictionary = {}
var _pioli: Array = []
var _collegamenti: Dictionary = {}
var _luci: Array = []
var _emergenza: Array = []
var _materiali_luce: Array = []
var _montacarichi: Node3D
var _ventole: Node
## La regia della visibilità per piani (src/edificio/visibilita.gd), figlio "Visibilita".
var visibilita: Visibilita
var _finiture: Dictionary = {}       # piano → Solai.indice_finiture (per quota_calpestio)


func _ready() -> void:
	var t0 := Time.get_ticks_usec()
	Rete.respira()
	var piante: Dictionary = Mondo.piante
	if piante.is_empty():
		# Mondo non è ancora entrato nell'albero (succede nelle prove lanciate con -s): si leggono da sé
		var f := FileAccess.open("res://dati/piante.json", FileAccess.READ)
		if f:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				piante = d
	if piante.is_empty():
		push_error("Edificio: Mondo.piante è vuoto")
		return
	var ctx := C.new(self, piante)
	Scale.prepara(ctx)
	Rete.respira()
	Via1.prepara(ctx)
	Rete.respira()
	Esterno.prepara(ctx)
	Rete.respira()
	Muri.costruisci(ctx)
	Rete.respira()
	Solai.costruisci(ctx)
	Rete.respira()
	Scale.costruisci(ctx)
	Rete.respira()
	Via1.costruisci(ctx)
	Rete.respira()
	Esterno.costruisci(ctx)
	Rete.respira()
	Telecamere.costruisci(ctx)
	Rete.respira()
	Soffitti.costruisci(ctx)
	Rete.respira()
	var mesh := ctx.finisci()
	Rete.respira()
	# i colori pieni di ogni mesh in una superficie sola (Stile.unisci_superfici): muri, porte, telecamere, ventole
	var t_unione := Time.get_ticks_usec()
	Stile.unisci_superfici(self)
	Rete.respira()
	statistiche["unione_ms"] = (Time.get_ticks_usec() - t_unione) / 1000.0
	# la vista isometrica taglia i muri: quello che il taglio attraversa ha la testa chiusa (Stile.prepara_sezioni);
	# nelle trombe delle scale e nel montacarichi il taglio segue i piedi (la mappa: Scale.maschera_taglio)
	Stile.prepara_sezioni(self)
	RenderingServer.global_shader_parameter_set("taglio_mappa", Scale.maschera_taglio())
	Rete.respira()
	_porte = ctx.porte
	_punti = ctx.punti
	_pioli = ctx.scale_pioli
	_collegamenti = ctx.collegamenti
	_luci = ctx.luci_stanze
	_emergenza = ctx.luci_emergenza
	_materiali_luce = ctx.materiali_luce
	_montacarichi = get_node_or_null("Piano_s/Scale/Montacarichi")
	_etichetta_piani()
	# quello che sta tutto sopra il taglio della vista isometrica (lampade, condotti, ventole, telecamere)
	statistiche["alti"] = Visibilita.segna_alti(self)
	# le ombre degli spigoli delle stanze, con lo strato della struttura del loro piano; e il calpestio che si vede
	# (gradini veri delle scale, finiture dei pavimenti), dove vanno le ombre delle persone
	var t_ombre := Time.get_ticks_usec()
	statistiche["ombre"] = OmbreAmbiente.costruisci(ctx)
	Rete.respira()
	for piano in C.PIANI:
		_finiture[piano] = Solai.indice_finiture(ctx.pianta(piano), piano)
	statistiche["ombre_ms"] = (Time.get_ticks_usec() - t_ombre) / 1000.0
	Stile.ombre_contatto().imposta_calpestio(quota_calpestio)
	visibilita = Visibilita.new()
	visibilita.name = "Visibilita"
	add_child(visibilita)
	visibilita.prepara(self, ctx.fori["pt"], [Via1.POZZO_TOMBINO])
	Rete.respira()
	statistiche.merge({"mesh_fuse": mesh, "forme": ctx.forme, "porte": _porte.size(), "luci": _luci.size(), "emergenza": _emergenza.size(), "soffitti": ctx.get_meta("soffitti", {})})
	_ventole = get_node_or_null("Ventole")
	ctx = null
	if Rete.has_signal("stato_cambiato"):
		Rete.stato_cambiato.connect(_stato_cambiato)
		for k in Rete.stato:
			_stato_cambiato(k, Rete.stato[k], true)
	_aggiorna_luci(true)
	Rete.respira()
	tempo_costruzione_ms = (Time.get_ticks_usec() - t0) / 1000.0
	statistiche["tempo_ms"] = tempo_costruzione_ms
	# le porte che disegna un arredo (la gabbia degli attrezzi): quando gli arredi, che vengono dopo, sono pronti
	_collega_arredi.call_deferred()
	costruito.emit()


## La quota del calpestio che si vede sotto il punto (per le ombre di contatto delle persone): sulle scale il gradino
## disegnato (il corpo scivola su una rampa liscia, sopra o sotto i gradini); a terra su un piano la finitura del
## pavimento (il corpo poggia sulla lastra, la finitura sta qualche millimetro sopra); altrimenti NAN (sopra un mobile,
## per aria).
func quota_calpestio(p: Vector3) -> float:
	var g := Scale.quota_gradino(p)
	if not is_nan(g):
		return g
	for piano in _finiture:
		var q := float(C.QUOTA[piano])
		if absf(p.y - q) < 0.1:
			return q + Solai.alza_pavimento(_finiture[piano], p.x, p.z)
	return NAN


## La porta (o botola, o sportello) con quell'id, o null.
func porta(id: String) -> Porta:
	return _porte.get(id, null)


## Tutte le porte, per id.
func porte() -> Dictionary:
	return _porte


## La porta più vicina al punto di pianta (x, y) sul piano dato, entro `raggio` metri dal centro del vano; o null.
func porta_vicina(piano: String, x: float, y: float, raggio: float = 1.5) -> Porta:
	var migliore: Porta = null
	var d_min := raggio
	for p: Porta in _porte.values():
		if p.piano != piano:
			continue
		var d := p.centro.distance_to(Vector2(x, y))
		if d <= d_min:
			d_min = d
			migliore = p
	return migliore


## La linea da seguire per salire o scendere con un collegamento (scala o montacarichi) da un piano all'altro.
## Comincia sul pianerottolo del piano di partenza e finisce su quello d'arrivo (vedi il rapporto: i punti
## d'ingresso di piante.json cadono dentro la tromba delle scale). Vuota se il collegamento non unisce i due piani.
func percorso_collegamento(id: String, piano_da: String, piano_a: String) -> PackedVector3Array:
	var c: Dictionary = _collegamenti.get(id, {})
	if c.is_empty() or piano_da == piano_a:
		return PackedVector3Array()
	var piani: Array = c["piani"]
	var i0 := piani.find(piano_da)
	var i1 := piani.find(piano_a)
	if i0 < 0 or i1 < 0:
		return PackedVector3Array()
	var tratti: Dictionary = c["tratti"]
	var out := PackedVector3Array()
	var passo := 1 if i1 > i0 else -1
	var i := i0
	while i != i1:
		var da: String = piani[i]
		var a: String = piani[i + passo]
		var t: PackedVector3Array = tratti.get(da + ">" + a, PackedVector3Array())
		for p in t:
			if out.is_empty() or out[out.size() - 1].distance_to(p) > 0.01:
				out.append(p)
		i += passo
	return out


## Il materiale luminoso che il buio accende o spegne (costruttore.luminoso) con quel colore e quella luce propria, se
## «inverso» (acceso solo al buio) come chiesto; se no null. Per gli arredi fatti degli stessi pezzi luminosi (le
## lampade d'emergenza dei decori, src/arredi/decori.gd), che così si accendono e si spengono con quelli dell'edificio.
func materiale_luce(colore: Color, luce: Vector3, inverso: bool) -> ShaderMaterial:
	for m in _materiali_luce:
		var mat: ShaderMaterial = m[0]
		var c: Variant = mat.get_shader_parameter("colore")
		if bool(m[2]) == inverso and (m[1] as Vector3).is_equal_approx(luce) and c is Color and (c as Color).is_equal_approx(colore):
			return mat
	return null


## Spegne (o riaccende) le luci dell'edificio: al buio restano le lampade d'emergenza, fioche, e le telecamere
## risultano spente (Telecamera.accesa). Non tocca il cielo né il sole.
func imposta_buio(si: bool) -> void:
	buio = si
	_aggiorna_luci(true)
	if _ventole:
		_ventole.set("ferme", si)
	# i materiali luminosi (costruttore.luminoso): accesi con la luce, spenti al buio; quelli «inversi» (le lampade
	# d'emergenza) al contrario
	for m in _materiali_luce:
		var mat: ShaderMaterial = m[0]
		var acceso: bool = (not si) if not m[2] else si
		mat.set_shader_parameter("luce_propria", m[1] if acceso else Vector3.ZERO)
	for t in get_tree().get_nodes_in_group("telecamere"):
		if is_ancestor_of(t):
			t.set("accesa", not si)


## Tiene accese solo le LUCI_ACCESE luci (della stanza o d'emergenza) più vicine alla telecamera: costa poco
## anche con duecento stanze, e il renderer Compatibility (al più 32 luci per fotogramma, 8 per mesh) le usa tutte.
func _process(dt: float) -> void:
	_attesa_luci -= dt
	if _attesa_luci > 0.0:
		return
	_attesa_luci = 0.25
	_aggiorna_luci(false)


func _aggiorna_luci(sempre: bool) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var p := cam.global_position if cam else Vector3(27, 1.5, 22)
	if not sempre and p.distance_squared_to(_ultima_camera) < 0.25:
		return
	_ultima_camera = p
	var accese: Array = _emergenza if buio else _luci
	var spente: Array = _luci if buio else _emergenza
	for l: Light3D in spente:
		l.visible = false
	# le luci si scelgono fra tutte, anche dei piani che Visibilita non disegna: una lampada del piano di sotto può
	# ancora toccare quello che si vede, e scegliendo solo fra quelle dei piani disegnati l'aspetto cambierebbe
	var ordine := accese.duplicate()
	ordine.sort_custom(func(a: Light3D, b: Light3D) -> bool:
		return a.global_position.distance_squared_to(p) < b.global_position.distance_squared_to(p))
	for i in ordine.size():
		(ordine[i] as Light3D).visible = i < LUCI_ACCESE


## Gli strati di resa dei piani (vedi Visibilita): la struttura (mesh fuse, scale) e il contenuto (porte,
## telecamere, ventole). Il montacarichi va su e giù fra due piani: si disegna sempre.
func _etichetta_piani() -> void:
	for piano in Visibilita.PIANI:
		var n := get_node_or_null("Piano_" + piano)
		if n == null:
			continue
		for g in n.get_children():
			match String(g.name):
				"Struttura", "Struttura_cunicolo", "Scale":
					Visibilita.etichetta(g, Visibilita.STRUTTURA[piano])
				"Luci", "Collisioni", "Occlusori", "Occlusori_solai":
					pass
				_:
					Visibilita.etichetta(g, Visibilita.CONTENUTO[piano])
	if _montacarichi:
		Visibilita.etichetta(_montacarichi, 1)
	# il pozzo del tombino si vede dal cortile attraverso la grata: i pezzi del sotterraneo che ci stanno (il ramo del
	# cunicolo, i pioli) si disegnano anche quando si disegna il piano terra
	var pozzo := AABB(Vector3(Via1.POZZO_TOMBINO.position.x - 0.6, -7.0, Via1.POZZO_TOMBINO.position.y - 0.6),
		Vector3(Via1.POZZO_TOMBINO.size.x + 1.2, 7.0, Via1.POZZO_TOMBINO.size.y + 1.2))
	for g in get_node("Piano_s").find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.layers == Visibilita.STRUTTURA["s"] and (gi.global_transform * gi.get_aabb()).intersects(pozzo):
			gi.layers = Visibilita.STRUTTURA["s"] | Visibilita.STRUTTURA["pt"]


func _collega_arredi() -> void:
	if is_inside_tree():
		statistiche["porte_di_arredi"] = Muri.collega_porte_arredi(_porte, get_tree())


## Scale a pioli e alla marinara (pozzi della via 1, scale sui tetti): { id, basso: Vector3, alto: Vector3,
## normale: Vector3 (dalla scala verso chi sale) }. Chi sale va da `basso` ad `alto` stando sulla normale.
func scale_a_pioli() -> Array:
	return _pioli


## Un punto notevole (vedi punti()), o Vector3.ZERO.
func punto(nome: String) -> Vector3:
	return _punti.get(nome, Vector3.ZERO)


## Tutti i punti notevoli: nome → posizione nel mondo.
func punti() -> Dictionary:
	return _punti


## Il montacarichi: Edificio.montacarichi().vai("s") / .vai("pt"), .piano, segnale arrivato(piano).
func montacarichi() -> Node3D:
	return _montacarichi


func _stato_cambiato(chiave: String, valore: Variant, subito: bool = false) -> void:
	if not chiave.begins_with("porta/"):
		return
	var p := porta(chiave.substr(6))
	if p == null:
		return
	var aperta = valore
	if valore is Dictionary:
		if valore.has("sicura"):
			p.sicura = bool(valore["sicura"])
		aperta = valore.get("aperta", p.aperta)
	if aperta == null:
		aperta = false                 # chiave tolta dallo stato (Rete.imposta_stato(…, null)): chiusa
	if subito:
		p.imposta_subito(bool(aperta))
	else:
		p.aperta = bool(aperta)


func _segnala_strada(corpo: Node3D) -> void:
	if corpo.is_in_group("giocatori") or corpo is CharacterBody3D:
		giocatore_in_strada.emit(corpo)
