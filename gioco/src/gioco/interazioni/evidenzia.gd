extends Node3D
## L'evidenziatura (solo sul computer di chi gioca): un materiale in sovrimpressione (material_overlay) su tutte le mesh
## del bersaglio, con velatura e contorno; per un interagibile senza modello (un punto) un piccolo rombo che gira sopra
## il punto. Ce ne sono due (interazioni.gd): quella della cosa a tiro, arancio e che pulsa, e quella della cosa sotto
## il cursore del mouse quando non è a tiro, più chiara, ferma, disegnata dopo il velo delle stanze in cui non si è
## (`sopra_velo`: una cosa di una stanza velata sotto il cursore si illumina nitida). Le due non stanno mai sulle stesse
## mesh (lo cura interazioni.gd): ognuna, spegnendosi, rimette il materiale che c'era prima.
## Nella vista isometrica la sovrimpressione si taglia come il bersaglio (edificio e arredi sopra il taglio non si
## disegnano; persone e oggetti delle regole sì: Stile.intero, e per loro c'è il materiale «intero»). Un bersaglio
## che il taglio toglie tutto (una bacheca appesa in alto) ha anche il rombo, sopra il punto.

const VELATURA := preload("res://src/gioco/interazioni/evidenzia.gdshader")
const BORDO := preload("res://src/gioco/interazioni/evidenzia_bordo.gdshader")
const BORDO_SOPRA := preload("res://src/gioco/interazioni/evidenzia_bordo_sopra.gdshader")
const COLORE := Color("f0a33a")
## Il cursore: un giallo chiaro, che si distingue dall'arancio della cosa a tiro (E agisce su quella).
const COLORE_CURSORE := Color("ffe9a8")
## La render_priority del cursore: dopo il velo delle stanze (VeloStanze.PRIORITA, 100).
const SOPRA_VELO := 110

var colore := COLORE
var sopra_velo := false

var _materiale: ShaderMaterial          # per edificio e arredi (si taglia)
var _materiale_intero: ShaderMaterial   # per persone e oggetti delle regole
var _nodo: Node3D
var _mesh: Array = []          # [GeometryInstance3D, overlay di prima]
var _rombo: MeshInstance3D
var _sotto := INF              # la quota più bassa delle mesh del bersaglio che si tagliano (INF: nessuna)
var _tutto_intero := true


func _init(c: Color = COLORE, sopra: bool = false) -> void:
	colore = c
	sopra_velo = sopra


func _ready() -> void:
	_materiale = _crea(false)
	_materiale_intero = _crea(true)
	_rombo = MeshInstance3D.new()
	_rombo.name = "Rombo"
	var m := PrismMesh.new()
	m.size = Vector3(0.14, 0.14, 0.04)
	_rombo.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = colore
	mat.no_depth_test = true
	mat.render_priority = SOPRA_VELO + 1 if sopra_velo else 10
	if sopra_velo:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rombo.material_override = mat
	_rombo.visible = false
	_rombo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rombo)


func _crea(intero: bool) -> ShaderMaterial:
	var v := ShaderMaterial.new()
	v.shader = VELATURA
	v.set_shader_parameter("colore", colore)
	v.set_shader_parameter("intero", intero)
	var bordo := ShaderMaterial.new()
	bordo.shader = BORDO_SOPRA if sopra_velo else BORDO
	bordo.set_shader_parameter("colore", colore)
	bordo.set_shader_parameter("intero", intero)
	if sopra_velo:
		# il cursore: ferma (pulsa solo la cosa a tiro), un po' più piena e con un contorno più largo
		v.set_shader_parameter("pulsa", 0.0)
		v.set_shader_parameter("forza", 0.3)
		bordo.set_shader_parameter("pixel", 3.0)
		v.render_priority = SOPRA_VELO
		bordo.render_priority = SOPRA_VELO
	v.next_pass = bordo
	return v


## Illumina `nodo` (null: niente); se il nodo manca e `punto` non è INF mette il rombo lì.
func mostra(nodo: Node3D, punto: Vector3) -> void:
	if not is_instance_valid(nodo):
		nodo = null
	if nodo != _nodo or (nodo == null and _mesh.is_empty() == false):
		_spegni()
		_nodo = nodo
		if nodo:
			var tutte: Array = [nodo] if nodo is GeometryInstance3D else []
			tutte.append_array(nodo.find_children("*", "GeometryInstance3D", true, false))
			for g: GeometryInstance3D in tutte:
				if g is MeshInstance3D:
					var intero := _intero(g as MeshInstance3D)
					_mesh.append([g, g.material_overlay])
					g.material_overlay = _materiale_intero if intero else _materiale
					if not intero and g.is_visible_in_tree():
						_tutto_intero = false
						_sotto = minf(_sotto, (g.global_transform * g.get_aabb()).position.y)
	_rombo.visible = (nodo == null or _tagliato()) and punto != Vector3.INF
	if _rombo.visible:
		_rombo.global_position = punto + Vector3.UP * 0.25


## Il bersaglio illuminato adesso (null se nessuno).
func bersaglio() -> Node3D:
	return _nodo if is_instance_valid(_nodo) else null


## Il materiale in sovrimpressione di questa evidenziatura (per le prove: quale mesh ce l'ha).
func materiali() -> Array:
	return [_materiale, _materiale_intero]


# La mesh ha i materiali delle persone e degli oggetti delle regole (Stile.intero)?
func _intero(mi: MeshInstance3D) -> bool:
	var m: Material = mi.material_override
	if m == null and mi.mesh and mi.mesh.get_surface_count() > 0:
		m = mi.get_surface_override_material(0)
		if m == null:
			m = mi.mesh.surface_get_material(0)
	return m != null and Stile.variante_di(m) == Stile.INTERO


# Il bersaglio è tutto sopra il taglio della vista isometrica (e quindi non si vede)?
func _tagliato() -> bool:
	if _nodo == null or _tutto_intero:
		return false
	var t := TelecameraGiocatore.di()
	return t != null and t.bersaglio != null and _sotto > t.quota_taglio()


func _spegni() -> void:
	for coppia in _mesh:
		if is_instance_valid(coppia[0]):
			var g := coppia[0] as GeometryInstance3D
			# solo se c'è ancora la nostra (chi l'ha cambiata nel frattempo l'ha già rimessa a posto)
			if g.material_overlay == _materiale or g.material_overlay == _materiale_intero:
				g.material_overlay = coppia[1]
	_mesh.clear()
	_nodo = null
	_sotto = INF
	_tutto_intero = true


func _process(dt: float) -> void:
	if _rombo.visible:
		_rombo.rotate_y(dt * 2.5)
	if _nodo != null and not is_instance_valid(_nodo):
		_mesh.clear()
		_nodo = null
