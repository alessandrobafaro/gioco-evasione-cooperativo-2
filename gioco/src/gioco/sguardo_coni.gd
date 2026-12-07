extends Node3D
## Il disegno di debug dello sguardo (Gioco.sguardo.mostra_coni(true), oppure F3): a terra, i coni di vista di agenti
## (blu), personale (viola) e telecamere (rosso) vicini al personaggio che controllo, tagliati dai muri; e una
## riga da chi vede a chi è visto (rossa se il visto sta facendo qualcosa che non va, verde se no). Il taglio dei coni
## è fatto con i raggi della fisica sullo strato della vista (un'approssimazione: chi vede chi lo decide lo sguardo con
## le griglie della simulazione, e le righe mostrano proprio quello). Sui client le righe non ci sono.

const RAGGIO_INTORNO := 32.0      # metri attorno al mio personaggio (o alla telecamera)
const PASSO_GRADI := 5.0
const OGNI := 0.2                 # secondi fra un ridisegno e l'altro
const ALTEZZA := 0.05
## Gli occhi di agenti e personale e il petto di chi è visto, per la statura di gioco (Mondo.STATURA_GIOCO, quella
## della capsula del giocatore). Le telecamere stanno dove stanno: per loro si tiene la quota di sempre.
const OCCHI_PERSONA := 1.5 * Giocatore.STATURA
const PETTO_VISTO := 1.2 * Giocatore.STATURA
const OCCHI_CONO := 1.4 * Giocatore.STATURA
const CONO_TELECAMERA := 1.4
const NASTRO_TELECAMERA := 1.5
const COLORI := {"agente": Color(0.15, 0.45, 1.0, 0.25), "personale": Color(0.75, 0.3, 1.0, 0.25),
	"telecamera": Color(1.0, 0.15, 0.3, 0.25)}

var _mesh := ImmediateMesh.new()
var _attesa := 0.0


func _ready() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	mi.material_override = m
	add_child(mi)


func _process(dt: float) -> void:
	_attesa -= dt
	if _attesa > 0.0:
		return
	_attesa = OGNI
	_ridisegna()


func _centro() -> Vector3:
	var g := Gioco.giocatore(Gioco.mio())
	if g:
		return g.global_position
	var cam := get_viewport().get_camera_3d()
	return cam.global_position if cam else Vector3(27, 0, 22)


func _ridisegna() -> void:
	var sg: Node = get_parent()
	_mesh.clear_surfaces()
	var c := _centro()
	var piano := Mondo.piano_di(c.y + 0.1)
	var spazio := get_world_3d().direct_space_state
	var oss: Array = sg.get("_osservatori") if Gioco.sono_server() else sg.osservatori()
	var visti: Dictionary = sg.get("_visti") if Gioco.sono_server() else {}
	var vuoto := true
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for o in oss:
		if o["piano"] != piano or Vector2(o["x"], o["y"]).distance_to(Vector2(c.x, c.z)) > RAGGIO_INTORNO:
			continue
		if not _si_vede(o):
			continue
		_cono(o, spazio)
		vuoto = false
	# chi vede chi: un nastro da chi guarda a chi è visto
	for p in visti:
		var g := Gioco.giocatore(p)
		if g == null:
			continue
		var male: bool = not sg.infrazione(p).is_empty()
		for o in visti[p]:
			if not _si_vede(o):
				continue
			var q := float(Mondo.QUOTA.get(o["piano"], 0.0))
			var occhi: float = NASTRO_TELECAMERA if o["tipo"] == "telecamera" else OCCHI_PERSONA
			_nastro(Vector3(o["x"], q + occhi, o["y"]), g.global_position + Vector3.UP * PETTO_VISTO,
				Color(1, 0.1, 0.1, 0.9) if male else Color(0.15, 0.85, 0.3, 0.9))
			vuoto = false
	if vuoto:
		_mesh.surface_set_color(Color(0, 0, 0, 0))
		for k in 3:
			_mesh.surface_add_vertex(Vector3.ZERO)
	_mesh.surface_end()


## [velo] Il cono (e il nastro) di un agente o del personale che il velo delle stanze nasconde non si disegna; quelli
## delle telecamere sì (src/edificio/velo_stanze.gd).
func _si_vede(o: Dictionary) -> bool:
	var velo: Node = Gioco.get("velo")
	return velo == null or o.get("tipo", "") == "telecamera" or int(o.get("id", -1)) < 0 or bool(velo.call("si_vede", int(o["id"])))


func _nastro(a: Vector3, b: Vector3, colore: Color) -> void:
	var lato := (b - a).cross(Vector3.UP).normalized() * 0.04
	var su := Vector3.UP * 0.04
	for d in [lato, su]:
		_mesh.surface_set_color(colore)
		for v in [a - d, a + d, b + d, a - d, b + d, b - d]:
			_mesh.surface_add_vertex(v)


func _cono(o: Dictionary, spazio: PhysicsDirectSpaceState3D) -> void:
	var q := float(Mondo.QUOTA.get(o["piano"], 0.0))
	var colore: Color = COLORI.get(o["tipo"], Color(1, 1, 1, 0.2))
	var centro := Vector3(o["x"], q + ALTEZZA, o["y"])
	var occhio := Vector3(o["x"], q + (CONO_TELECAMERA if o["tipo"] == "telecamera" else OCCHI_CONO), o["y"])
	var dir := deg_to_rad(float(o["dir"]))
	if o["tipo"] == "telecamera":
		occhio += Vector3(cos(dir), 0, sin(dir)) * 0.35
	var meta := deg_to_rad(float(o["apertura"]) * 0.5)
	var n := maxi(2, int(ceil(float(o["apertura"]) / PASSO_GRADI)))
	var prima := Vector3.INF
	for i in n + 1:
		var a := dir - meta + 2.0 * meta * i / n
		var u := Vector3(cos(a), 0, sin(a))
		var arrivo := occhio + u * float(o["portata"])
		var r := PhysicsRayQueryParameters3D.create(occhio, arrivo, Mondo.STRATO_VISTA)
		var hit := spazio.intersect_ray(r)
		var punto: Vector3 = hit["position"] if not hit.is_empty() else arrivo
		punto.y = q + ALTEZZA
		if prima != Vector3.INF:
			_mesh.surface_set_color(colore)
			_mesh.surface_add_vertex(centro)
			_mesh.surface_add_vertex(prima)
			_mesh.surface_add_vertex(punto)
			_nastro(prima + Vector3.UP * 0.01, punto + Vector3.UP * 0.01, Color(colore, 0.8))
		prima = punto
