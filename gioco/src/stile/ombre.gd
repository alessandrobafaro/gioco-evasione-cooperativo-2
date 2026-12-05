extends Node
## Ombre — l'occlusione ambientale del gioco, fatta di geometria ferma (figlio "OmbreContatto" di Stile; Stile.ombre_contatto()).
##
## Al posto del passaggio a schermo intero (che leggeva la profondità e sfarfallava su alcune schede) tre famiglie di
## quadrati sottili che scuriscono per moltiplicazione quello che c'è sotto (ombra_contatto.gdshader):
##   - le fasce lungo gli spigoli concavi delle stanze (pavimento contro muro, muro contro pavimento e soffitto, soffitto
##     contro muro, angoli verticali): le costruisce l'Edificio (src/edificio/ombre_ambiente.gd), un MultiMesh per piano;
##   - le macchie sotto i mobili appoggiati a terra: le mette Arredi, un MultiMesh per piano, più una macchia figlia
##     per ogni carrello (lo segue quando è spinto);
##   - la macchia tonda sotto ogni persona (Personaggio si iscrive da sé): le disegna questo nodo, direttamente con il
##     RenderingServer, un MultiMesh per strato di resa, rifatto a ogni fotogramma. Niente nodi da lasciare orfani.
## Tutto usa lo stesso quadrato e lo stesso materiale: poche chiamate di disegno (una per MultiMesh), niente luci, niente
## ombre in tempo reale. L'opzione «occlusione_ambientale» le accende e le spegne tutte (imposta_attive); al buio
## si attenuano (imposta_buio).
##
## Chi crea un MultiMeshInstance3D di ombre lo fa con nodo(): finisce nel gruppo GRUPPO, e imposta_attive lo mostra o
## lo nasconde. Per chi costruisce le istanze: bordo() (una fascia) e macchia() danno [Transform3D, Color].

const GRUPPO := "ombre_contatto"
const _SHADER := preload("res://src/stile/ombra_contatto.gdshader")
## Quanto restano le ombre al buio (si moltiplica la forza).
const INTENSITA_BUIO := 0.65
## Di quanto sta una macchia sopra la superficie che si vede sotto (il calpestio: finitura del pavimento, gradino), e
## sopra la lastra quando non la si conosce (le finiture arrivano a 3 cm: più in basso sparirebbe sotto).
const SOPRA := 0.004
const SOPRA_INCERTO := 0.03

## Macchia sotto una persona in piedi: diametro rispetto all'altezza, forza al centro.
const PERSONA_DIAMETRO := 0.36
const PERSONA_FORZA := 0.42
## Pose senza macchia: sul materasso o sul sedile c'è già quella del mobile; in braccio, sui pioli, cadendo non tocca.
const POSE_SENZA := ["sdraiato", "dorme", "portato", "sali_scala_a_pioli", "cade"]
const POSE_SEDUTE := ["seduto", "mangia_seduto", "scrivi_seduto"]

var _materiale: ShaderMaterial
var _quadrato: ArrayMesh
var _attive := true
var _buio := false
var _persone: Dictionary = {}          # Node3D → GeometryInstance3D del corpo (per lo strato), o null
var _gruppi_rid: Dictionary = {}       # "scenario|strato" → { mm, ist, posti, dati: PackedFloat32Array }
var _calpestio: Callable               # (Vector3) → quota del calpestio che si vede sotto il punto, o NAN (Edificio)


func _ready() -> void:
	process_priority = 1000            # dopo chi muove le persone (giocatori, popolazione, movimenti, telecamera)


func _exit_tree() -> void:
	_libera_rid()


# ---------------------------------------------------------------- materiale, quadrato, nodi

## Il materiale comune (si disegna per primo fra i trasparenti: sta sulle superfici opache, sotto vetri e scritte).
func materiale() -> ShaderMaterial:
	if _materiale == null:
		_materiale = ShaderMaterial.new()
		_materiale.shader = _SHADER
		_materiale.render_priority = Material.RENDER_PRIORITY_MIN
		_materiale.resource_name = "Ombra_contatto"
		_materiale.set_shader_parameter("intensita", INTENSITA_BUIO if _buio else 1.0)
	return _materiale


## Il quadrato unitario sul piano XZ, da (0, 0, 0) a (1, 0, 1), UV = (x, z).
func quadrato() -> ArrayMesh:
	if _quadrato == null:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)])
		arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
		arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		_quadrato = ArrayMesh.new()
		_quadrato.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_quadrato.resource_name = "Ombra_quadrato"
	return _quadrato


## Un MultiMeshInstance3D con queste istanze ([Transform3D, Color] da bordo() e macchia()), nel gruppo GRUPPO,
## visibile se le ombre sono accese. Le trasformazioni sono nel riferimento del nodo.
func nodo(nome: String, voci: Array) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nome
	mmi.multimesh = multimesh(voci)
	mmi.material_override = materiale()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mmi.visible = _attive
	mmi.add_to_group(GRUPPO)
	return mmi


## Il MultiMesh di queste istanze (trasformazione 3D e dati per istanza).
func multimesh(voci: Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quadrato()
	mm.instance_count = voci.size()
	if not voci.is_empty():
		mm.buffer = buffer(voci)
	return mm


## Le voci nel formato del buffer di un MultiMesh: per istanza 12 numeri di trasformazione (righe della base con
## l'origine) e 4 di dati.
static func buffer(voci: Array) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(voci.size() * 16)
	var k := 0
	for v in voci:
		_scrivi(b, k, v[0], v[1])
		k += 16
	return b


static func _scrivi(b: PackedFloat32Array, k: int, t: Transform3D, c: Color) -> void:
	var x := t.basis.x
	var y := t.basis.y
	var z := t.basis.z
	var o := t.origin
	b[k] = x.x; b[k + 1] = y.x; b[k + 2] = z.x; b[k + 3] = o.x
	b[k + 4] = x.y; b[k + 5] = y.y; b[k + 6] = z.y; b[k + 7] = o.y
	b[k + 8] = x.z; b[k + 9] = y.z; b[k + 10] = z.z; b[k + 11] = o.z
	b[k + 12] = c.r; b[k + 13] = c.g; b[k + 14] = c.b; b[k + 15] = c.a


## Una fascia lungo uno spigolo concavo: comincia in `origine` (sullo spigolo), corre per `lungo` (vettore: verso e
## lunghezza) e si allarga di `largo` (vettore, dallo spigolo verso dove l'ombra sparisce). `forza` 0–1; `sf0` e
## `sf1` le sfumature ai due capi, in metri (0 = taglio netto, dove la fascia continua o gira in un angolo).
static func bordo(origine: Vector3, lungo: Vector3, largo: Vector3, forza: float, sf0: float = 0.0, sf1: float = 0.0) -> Array:
	var n := lungo.cross(largo).normalized()
	return [Transform3D(Basis(lungo, n, largo), origine), Color(forza, sf0, sf1, 0.0)]


## Una macchia morbida a forma di rettangolo arrotondato, centrata in `centro`, con gli assi `asse_x` e `asse_z`
## (vettori orizzontali lunghi quanto la macchia intera) e la sfumatura `sfumo` in metri (pieno fino a 2·sfumo dal bordo).
static func macchia(centro: Vector3, asse_x: Vector3, asse_z: Vector3, forza: float, sfumo: float) -> Array:
	var n := asse_z.cross(asse_x).normalized()
	return [Transform3D(Basis(asse_x, n, asse_z), centro - asse_x * 0.5 - asse_z * 0.5), Color(forza, sfumo, 0.0, 1.0)]


# ---------------------------------------------------------------- accese, spente, buio

## Accende o spegne tutte le ombre (l'opzione «occlusione_ambientale»).
func imposta_attive(si: bool) -> void:
	_attive = si
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group(GRUPPO):
			(n as Node3D).visible = si
	if not si:
		_libera_rid()


func attive() -> bool:
	return _attive


## Al buio le ombre si attenuano (INTENSITA_BUIO): con la sola luce fioca restano un accenno, non macchie nere.
func imposta_buio(si: bool) -> void:
	_buio = si
	materiale().set_shader_parameter("intensita", INTENSITA_BUIO if si else 1.0)


# ---------------------------------------------------------------- persone

## Una persona (Personaggio) che vuole la sua ombra: l'origine del nodo è fra i piedi. Si toglie con togli_persona.
func aggiungi_persona(p: Node3D) -> void:
	_persone[p] = null


func togli_persona(p: Node3D) -> void:
	_persone.erase(p)
	if _persone.is_empty():
		_libera_rid()


## Quante persone hanno l'ombra (per le prove).
func persone() -> int:
	return _persone.size()


## Quante macchie di persone si sono disegnate nell'ultimo fotogramma, per strato di resa (per le prove).
func macchie_persone() -> Dictionary:
	var out := {}
	for g in _gruppi_rid.values():
		if int(g["n"]) > 0:
			out[int(g["strato"])] = int(out.get(int(g["strato"]), 0)) + int(g["n"])
	return out


## Chi sa dov'è il calpestio che si vede (Edificio.quota_calpestio): (Vector3) → la quota del gradino o della finitura
## del pavimento sotto i piedi, o NAN se la persona non è a terra (allora l'ombra va ai piedi). Sulle scale il corpo
## scivola su una rampa liscia, sopra o sotto i gradini disegnati; a terra poggia sulla lastra, sotto la finitura.
func imposta_calpestio(c: Callable) -> void:
	_calpestio = c


func _process(_dt: float) -> void:
	if not _attive or _persone.is_empty():
		return
	for g in _gruppi_rid.values():
		g["n"] = 0
	for k in _persone.keys():           # non tipizzato: una persona liberata senza togliersi non fa errore qui
		if not is_instance_valid(k):
			_persone.erase(k)
			continue
		var p: Node3D = k
		if not p.is_inside_tree() or not p.is_visible_in_tree():
			continue
		var c: Variant = _persone[p]
		var corpo: GeometryInstance3D = c if is_instance_valid(c) and (c as Node).is_inside_tree() else null
		if corpo == null:
			corpo = _corpo(p)
			_persone[p] = corpo
		if corpo == null:
			continue
		var voce := _macchia_persona(p)
		if voce.is_empty():
			continue
		var g := _gruppo_rid(p.get_world_3d().scenario, corpo.layers)
		var n: int = g["n"]
		if n >= int(g["posti"]):
			_allarga(g, n + 16)
		_scrivi(g["dati"], n * 16, voce[0], voce[1])
		g["n"] = n + 1
	for g in _gruppi_rid.values():
		RenderingServer.multimesh_set_buffer(g["mm"], g["dati"])
		RenderingServer.multimesh_set_visible_instances(g["mm"], int(g["n"]))


# La macchia sotto una persona, o [] se nella sua posa non ha senso.
func _macchia_persona(p: Node3D) -> Array:
	var posa := String(p.get("animazione")) if "animazione" in p else "fermo"
	if posa in POSE_SENZA:
		return []
	var xf := p.global_transform
	var piedi := xf.origin
	var alto: float = p.call("altezza") if p.has_method("altezza") else 1.5
	var d := PERSONA_DIAMETRO * alto
	var forza := PERSONA_FORZA
	var dx := xf.basis.x.normalized()
	var dz := xf.basis.z.normalized()
	var centro := piedi
	var ax := dx * d
	var az := dz * d
	if posa in POSE_SEDUTE:
		# seduto: il nodo sta (quasi) a terra sotto il sedile; la sedia ha già la sua macchia, qui solo un accenno
		ax *= 0.8
		az *= 0.8
		forza *= 0.5
	elif posa == "a_terra":
		# steso sul pavimento: testa dietro (+Z), bacino 15 cm dietro l'origine, piedi poco davanti
		centro = piedi + dz * (0.55 * alto / 1.6)
		ax = dx * (0.32 * alto)
		az = dz * (1.0 * alto)
		forza *= 0.8
	var y := piedi.y + SOPRA_INCERTO
	if _calpestio.is_valid():
		var g: float = _calpestio.call(piedi)
		y = (piedi.y if is_nan(g) else g) + SOPRA
	centro.y = y
	return macchia(centro, ax, az, forza, minf(ax.length(), az.length()) * 0.25)


# Il primo GeometryInstance3D del corpo: il suo strato di resa è quello dell'ombra (si disegnano insieme).
func _corpo(p: Node3D) -> GeometryInstance3D:
	for g in p.find_children("*", "GeometryInstance3D", true, false):
		return g
	return null


func _gruppo_rid(scenario: RID, strato: int) -> Dictionary:
	var k := "%d|%d" % [scenario.get_id(), strato]
	var g: Dictionary = _gruppi_rid.get(k, {})
	if not g.is_empty():
		return g
	var mm := RenderingServer.multimesh_create()
	RenderingServer.multimesh_set_mesh(mm, quadrato().get_rid())
	var ist := RenderingServer.instance_create2(mm, scenario)
	RenderingServer.instance_set_layer_mask(ist, strato)
	RenderingServer.instance_geometry_set_material_override(ist, materiale().get_rid())
	RenderingServer.instance_geometry_set_cast_shadows_setting(ist, RenderingServer.SHADOW_CASTING_SETTING_OFF)
	g = {"mm": mm, "ist": ist, "posti": 0, "n": 0, "strato": strato, "dati": PackedFloat32Array()}
	_allarga(g, 16)
	_gruppi_rid[k] = g
	return g


func _allarga(g: Dictionary, posti: int) -> void:
	var vecchi: PackedFloat32Array = g["dati"]
	RenderingServer.multimesh_allocate_data(g["mm"], posti, RenderingServer.MULTIMESH_TRANSFORM_3D, false, true)
	var dati := PackedFloat32Array()
	dati.resize(posti * 16)
	for i in vecchi.size():
		dati[i] = vecchi[i]
	g["dati"] = dati
	g["posti"] = posti


func _libera_rid() -> void:
	for g in _gruppi_rid.values():
		RenderingServer.free_rid(g["ist"])
		RenderingServer.free_rid(g["mm"])
	_gruppi_rid.clear()
