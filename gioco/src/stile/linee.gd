extends MeshInstance3D
## Le linee d'inchiostro dello stile fumetto (ARCHITETTURA.md, «Lo stile fumetto»): il quadrato a tutto schermo con
## src/stile/linee.gdshader, figlio della Camera3D della vista isometrica (lo mette TelecameraGiocatore). Si accende
## solo nel fumetto con l'opzione «linee», e mai sul server senza schermo (DisplayServer «headless»: lì nessuno guarda).
##
## imposta(qualita, tremano): quante letture per pixel (2 alta 17, 1 media 9, 0 bassa 5) e se le linee ribollono
## (opzione «linee_tremano»). zoom(z): le linee un poco più sottili da lontano (spessore_di).

const SHADER := preload("res://src/stile/linee.gdshader")
## La render_priority: dopo le ombre di contatto (Material.RENDER_PRIORITY_MIN, -128), prima di tutto il resto dei
## trasparenti (vetri e evidenziatura 0, aloni 5, velo delle stanze 100, sagome 110).
const PRIORITA := -100
## Il tremolio fermo (pixel, schermo alto 1000) e quanto cambia lo spessore lungo le linee: le linee sono «a mano»
## anche ferme. Con «linee_tremano» ribollono RIBOLLIO volte al secondo (la prova di stile: 0,8 px, 8 al secondo).
const TREMOLIO := 0.8
const VARIA_SPESSORE := 0.35
const RIBOLLIO := 8.0
## Lo zoom (m in altezza sullo schermo) in cui le linee hanno lo spessore della prova di stile, e i limiti.
const ZOOM_PIENO := 9.0
const SPESSORE_MIN := 0.4
const SPESSORE_MAX := 1.15

var materiale: ShaderMaterial


func _init() -> void:
	name = "Linee"
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	mesh = q
	materiale = ShaderMaterial.new()
	materiale.shader = SHADER
	materiale.render_priority = PRIORITA
	material_override = materiale
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# il quadrato si sposta nel vertex shader davanti a tutto: per il culling deve essere sempre «dentro»
	custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))
	extra_cull_margin = 16384.0
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED


## Qualità (0–2) e tremolio che ribolle.
func imposta(qualita: int, tremano: bool) -> void:
	materiale.set_shader_parameter("qualita", clampi(qualita, 0, 2))
	materiale.set_shader_parameter("tremolio", TREMOLIO)
	materiale.set_shader_parameter("varia_spessore", VARIA_SPESSORE)
	materiale.set_shader_parameter("ribollio", RIBOLLIO if tremano else 0.0)


## Lo spessore per lo zoom di adesso.
func zoom(z: float) -> void:
	materiale.set_shader_parameter("spessore", spessore_di(z))


## Le linee hanno lo spessore pieno a ZOOM_PIENO; più lontano calano come lo zoom alla 0,75 (a 12 m 0,81, a 30 m
## 0,41: le persone, alte una trentina di pixel, restano colorate e non diventano macchie d'inchiostro), più vicino
## crescono fino a SPESSORE_MAX.
static func spessore_di(z: float) -> float:
	return clampf(pow(ZOOM_PIENO / maxf(z, 0.1), 0.75), SPESSORE_MIN, SPESSORE_MAX)


## true se sul computer si possono disegnare (c'è uno schermo).
static func possibili() -> bool:
	return DisplayServer.get_name() != "headless"
