extends Node3D
## L'evidenziatura di ciò che è a tiro (solo sul computer di chi gioca): un materiale in sovrimpressione
## (material_overlay) su tutte le mesh del bersaglio, con velatura e contorno arancio; per un interagibile senza
## modello (un punto) un piccolo rombo che gira sopra il punto.

const VELATURA := preload("res://src/gioco/interazioni/evidenzia.gdshader")
const BORDO := preload("res://src/gioco/interazioni/evidenzia_bordo.gdshader")
const COLORE := Color("f0a33a")

var _materiale: ShaderMaterial
var _nodo: Node3D
var _mesh: Array = []          # [GeometryInstance3D, overlay di prima]
var _rombo: MeshInstance3D


func _ready() -> void:
	_materiale = ShaderMaterial.new()
	_materiale.shader = VELATURA
	_materiale.set_shader_parameter("colore", COLORE)
	var bordo := ShaderMaterial.new()
	bordo.shader = BORDO
	bordo.set_shader_parameter("colore", COLORE)
	_materiale.next_pass = bordo
	_rombo = MeshInstance3D.new()
	_rombo.name = "Rombo"
	var m := PrismMesh.new()
	m.size = Vector3(0.14, 0.14, 0.04)
	_rombo.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = COLORE
	mat.no_depth_test = true
	mat.render_priority = 10
	_rombo.material_override = mat
	_rombo.visible = false
	_rombo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rombo)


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
					_mesh.append([g, g.material_overlay])
					g.material_overlay = _materiale
	_rombo.visible = nodo == null and punto != Vector3.INF
	if _rombo.visible:
		_rombo.global_position = punto + Vector3.UP * 0.25


## Il bersaglio illuminato adesso (null se nessuno).
func bersaglio() -> Node3D:
	return _nodo if is_instance_valid(_nodo) else null


func _spegni() -> void:
	for coppia in _mesh:
		if is_instance_valid(coppia[0]):
			(coppia[0] as GeometryInstance3D).material_overlay = coppia[1]
	_mesh.clear()
	_nodo = null


func _process(dt: float) -> void:
	if _rombo.visible:
		_rombo.rotate_y(dt * 2.5)
	if _nodo != null and not is_instance_valid(_nodo):
		_mesh.clear()
		_nodo = null
