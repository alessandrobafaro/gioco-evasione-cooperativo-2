extends Node
## Stile — l'aspetto da cartone di tutto il gioco: colori pieni, ombra a bande, contorno nero sottile.
##
## Contratto (ARCHITETTURA.md): chiunque aggiunga al mondo un modello 3D chiama Stile.applica(radice) una volta, dopo
## averlo istanziato (oppure usa Stile.modello(nome), che lo fa da sé). Chi genera geometria (i muri dell'Edificio)
## prende i materiali da Stile.materiale(...). La scena di gioco mette Stile.ambiente() (cielo, luce ambiente, tono e
## contorni) e, all'aperto, Stile.sole().
##
## Come è fatto l'effetto:
## - ombra a bande: uno shader con la sua funzione di luce (cartone.gdshaderinc). Luce ambiente piatta dall'Environment
##   (il lato in ombra è il colore della palette scurito) più la luce diretta a bande nette; le luci non si sommano,
##   vince la più forte, così i colori non si bruciano dove le lampade si incrociano;
## - contorno: un passaggio a schermo intero (contorni.gdshader) che cerca i salti di profondità e gli spigoli vivi.
##   Costa uguale con 10 o 10.000 oggetti, ha lo stesso spessore in pixel a ogni distanza e funziona da sé sui
##   personaggi con lo scheletro. In compatibility le normali della scena non ci sono: gli spigoli si ricavano dalla
##   profondità.
## - materiali condivisi: uno solo per ogni combinazione (colore, luce propria, opacità), tenuto in una cache.

## Colore del contorno (LINEA di asset/blender/comune.py).
const COLORE_CONTORNO := Color("#1E2126")
## Luce ambiente: il lato in ombra è il colore della palette per questo fattore (lineare), come nell'anteprima.
const AMBIENTE_GIORNO := 0.56
## Quanta luce diretta serve, sopra l'ambiente, per arrivare al colore pieno della palette.
const LUCE_PIENA := 1.0 - AMBIENTE_GIORNO

## La palette di asset/blender/comune.py (copiata così com'è): nome → [colore sRGB, luce propria, opacità]. La ruvidità
## qui non serve (lo shader non ha riflessi). "pavimento", "intonaco" e "zoccolo" sono i colori delle stanze nelle
## anteprime. Per chi genera geometria: Stile.materiale_palette("intonaco").
const PALETTA := {
	"verde_blindo": ["#5E8F7B", 0, 1], "ferro_scuro": ["#3C424B", 0, 1], "ferro_medio": ["#8A939D", 0, 1],
	"blu_letto": ["#4C72A8", 0, 1], "gomma_nera": ["#25272B", 0, 1], "materasso": ["#E6E0CF", 0, 1],
	"righe_materasso": ["#9FB3C8", 0, 1], "lenzuolo": ["#F5F3EC", 0, 1], "coperta": ["#8B6A4F", 0, 1],
	"coperta_bordo": ["#6B4E38", 0, 1], "plastica_bianca": ["#ECEBE6", 0, 1], "plastica_grigia": ["#A7AEB5", 0, 1],
	"lente": ["#1A2230", 0, 1], "vetro_lente": ["#3A6E9E", 0, 1], "led_rosso": ["#FF3B2F", 6, 1],
	"ottone": ["#E3B341", 0, 1], "acciaio_anello": ["#C3C9CF", 0, 1], "rosso_etichetta": ["#D8432F", 0, 1],
	"targhetta": ["#F2EFE4", 0, 1], "inchiostro": ["#23262B", 0, 1], "legno_chiaro": ["#C99A62", 0, 1],
	"legno_scuro": ["#8A5A3B", 0, 1], "compensato": ["#D8B887", 0, 1], "inox": ["#C4CCD3", 0, 1],
	"alluminio": ["#CDD3D8", 0, 1], "acciaio_zincato": ["#A9B3B8", 0, 1], "rame": ["#C4743F", 0, 1],
	"ruggine": ["#9A5B3A", 0, 1], "grigio_armadio": ["#B7BEC3", 0, 1], "verde_istituto": ["#7FA38E", 0, 1],
	"blu_agenti": ["#2F4A6E", 0, 1], "azzurro": ["#7FB3D5", 0, 1], "giallo_sicurezza": ["#F2C230", 0, 1],
	"rosso_sicurezza": ["#D9382E", 0, 1], "arancio": ["#E8833A", 0, 1], "bianco_smalto": ["#F1F0EA", 0, 1],
	"ceramica": ["#F4F3EE", 0, 1], "cemento": ["#B5B0A6", 0, 1], "cemento_scuro": ["#8F8A82", 0, 1],
	"mattone": ["#B5654A", 0, 1], "piastrella": ["#DCE3E1", 0, 1], "linoleum": ["#9DAE9A", 0, 1],
	"asfalto": ["#55585C", 0, 1], "campo_verde": ["#6FA35A", 0, 1], "linee_campo": ["#F4F4F0", 0, 1],
	"pannello_solare": ["#2C4A78", 0, 1], "tela_grezza": ["#CDBE9C", 0, 1], "stoffa_blu": ["#4F6D9A", 0, 1],
	"stoffa_verde": ["#5F8A5A", 0, 1], "stoffa_grigia": ["#8E9399", 0, 1], "stoffa_arancio": ["#E07A3A", 0, 1],
	"stoffa_rossa": ["#B9483B", 0, 1], "similpelle": ["#6B4A3A", 0, 1], "carta": ["#F3EEDD", 0, 1],
	"cartone": ["#C49A6C", 0, 1], "cartella_gialla": ["#E8C35A", 0, 1], "cartella_azzurra": ["#8DB6D9", 0, 1],
	"cartella_rossa": ["#C9574A", 0, 1], "plastica_nera": ["#2E3137", 0, 1], "plastica_blu": ["#3F78C0", 0, 1],
	"plastica_rossa": ["#D64535", 0, 1], "plastica_verde": ["#4FA36A", 0, 1], "plastica_gialla": ["#F0C33C", 0, 1],
	"plastica_arancio": ["#EE8A3C", 0, 1], "vetro": ["#A8D4E6", 0, 0.35], "vetro_blindato": ["#8FC1D6", 0, 0.5],
	"acqua": ["#6FB7D6", 0, 0.6], "schermo": ["#2B3A4A", 0, 1], "schermo_acceso": ["#6FD0E8", 1.5, 1],
	"schermo_verde": ["#5FE08A", 1.5, 1], "led_verde": ["#46E06A", 6, 1], "luce_neon": ["#F4F8FF", 3, 1],
	"luce_gialla": ["#FFE7A0", 3, 1], "pane": ["#D9A25B", 0, 1], "cibo": ["#E2B45A", 0, 1], "sugo": ["#C2412E", 0, 1],
	"pelle_1": ["#F1C9A5", 0, 1], "pelle_2": ["#D9A27A", 0, 1], "pelle_3": ["#A8714A", 0, 1],
	"pelle_4": ["#6E4630", 0, 1], "capelli_neri": ["#2A2420", 0, 1], "capelli_castani": ["#6B4429", 0, 1],
	"capelli_biondi": ["#D8B25E", 0, 1], "capelli_grigi": ["#A9A9A6", 0, 1], "bianco_occhi": ["#FAFAF7", 0, 1],
	"pavimento": ["#C9C2B2", 0, 1], "intonaco": ["#EEE7D6", 0, 1], "zoccolo": ["#8FB0A2", 0, 1],
	"manichino": ["#B8BDC4", 0, 1]
}

const _SHADER_OPACO := preload("res://src/stile/cartone.gdshader")
const _SHADER_TRASPARENTE := preload("res://src/stile/cartone_trasparente.gdshader")
const _SHADER_CONTORNI := preload("res://src/stile/contorni.gdshader")
const _SHADER_CIELO := preload("res://src/stile/cielo.gdshader")

var _per_chiave: Dictionary = {}       # "colore|luce|alfa" → ShaderMaterial
var _per_sorgente: Dictionary = {}     # Material importato → ShaderMaterial (scorciatoia: i .glb condividono i materiali)
var _miei: Dictionary = {}             # ShaderMaterial di Stile → true
var _ambienti: Array[WorldEnvironment] = []
var _soli: Array[DirectionalLight3D] = []
var _materiale_contorni: ShaderMaterial
var _buio := false


# ---------------------------------------------------------------- materiali

## Sostituisce i materiali di tutti i MeshInstance3D sotto `radice` (compresa) con quelli da cartone dello stesso
## colore, conservando trasparenza e luce propria. Un materiale per combinazione, condiviso da tutti. Funziona anche
## sui personaggi con lo scheletro. Si può chiamare più volte: quello che è già da cartone resta com'è.
func applica(radice: Node) -> void:
	if radice == null:
		return
	if radice is MeshInstance3D:
		_applica_mesh(radice)
	for n in radice.find_children("*", "MeshInstance3D", true, false):
		_applica_mesh(n)


## Istanzia res://modelli/<nome>.glb (senza estensione) già con lo stile. Restituisce null se manca.
func modello(nome: String) -> Node3D:
	var percorso := "res://modelli/%s.glb" % nome
	if not ResourceLoader.exists(percorso):
		push_warning("Stile: manca il modello %s" % nome)
		return null
	var n: Node3D = (load(percorso) as PackedScene).instantiate()
	applica(n)
	return n


## Il materiale da cartone per chi genera geometria. `colore` in sRGB (come la palette); `luce` è la luce propria
## (0 niente; 1,5 uno schermo acceso; 6 un LED); `opacita` < 1 per vetri e liquidi (l'alfa di `colore` non conta).
## Lo stesso materiale per gli stessi parametri.
func materiale(colore: Color, luce: float = 0.0, opacita: float = 1.0) -> ShaderMaterial:
	var lin := colore.srgb_to_linear()
	return _materiale(Color(colore, clampf(opacita, 0.0, 1.0)), Vector3(lin.r, lin.g, lin.b) * luce)


## Il materiale di un colore della palette (vedi PALETTA), per esempio "intonaco", "zoccolo", "cemento", "vetro".
func materiale_palette(nome: String) -> ShaderMaterial:
	var v: Array = PALETTA.get(nome, ["#FF00FF", 0, 1])
	if not PALETTA.has(nome):
		push_warning("Stile: colore %s non in palette" % nome)
	return materiale(Color(v[0]), float(v[1]), float(v[2]))


## true se il materiale è uno di quelli di Stile.
func e_mio(m: Material) -> bool:
	return _miei.has(m)


func _materiale(colore: Color, luce: Vector3) -> ShaderMaterial:
	var trasparente := colore.a < 0.999
	var chiave := "%s|%.3f,%.3f,%.3f" % [colore.to_html(true), luce.x, luce.y, luce.z]
	var m: ShaderMaterial = _per_chiave.get(chiave)
	if m:
		return m
	m = ShaderMaterial.new()
	m.shader = _SHADER_TRASPARENTE if trasparente else _SHADER_OPACO
	m.set_shader_parameter("colore", colore)
	m.set_shader_parameter("luce_propria", luce)
	m.resource_name = "Cartone_" + chiave
	_per_chiave[chiave] = m
	_miei[m] = true
	return m


func _da_importato(sorgente: Material) -> Material:
	if sorgente == null or _miei.has(sorgente):
		return sorgente
	var m: Material = _per_sorgente.get(sorgente)
	if m:
		return m
	if sorgente is BaseMaterial3D:
		var b: BaseMaterial3D = sorgente
		var colore := b.albedo_color
		if b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			colore.a = 1.0
		var luce := Vector3.ZERO
		if b.emission_enabled:
			var e := b.emission.srgb_to_linear() * b.emission_energy_multiplier
			luce = Vector3(e.r, e.g, e.b)
		m = _materiale(colore, luce)
	else:
		m = sorgente      # ShaderMaterial di qualcun altro: lo si lascia
	_per_sorgente[sorgente] = m
	return m


func _applica_mesh(mi: MeshInstance3D) -> void:
	if mi.material_override != null:
		mi.material_override = _da_importato(mi.material_override)
	var mesh := mi.mesh
	if mesh == null:
		return
	for i in mesh.get_surface_count():
		var sorgente := mi.get_surface_override_material(i)
		if sorgente == null:
			sorgente = mesh.surface_get_material(i)
		var m := _da_importato(sorgente)
		if m != null and m != mi.get_surface_override_material(i):
			mi.set_surface_override_material(i, m)


# ---------------------------------------------------------------- ambiente, sole, contorni

## Il WorldEnvironment del gioco: cielo da cartone, luce ambiente piatta, tono lineare (i colori della palette escono
## uguali), niente riflessi. Ha come figlio il quadrato dei contorni: chi mette l'ambiente ha anche i contorni.
func ambiente() -> WorldEnvironment:
	var we := WorldEnvironment.new()
	we.name = "Ambiente"
	var env := Environment.new()
	var cielo := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = _SHADER_CIELO
	cielo.sky_material = mat
	cielo.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = cielo
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	we.add_child(contorni())
	# al buio una luce fioca e fredda dall'alto (come la luna dalle finestre): senza, tutto prende la stessa luce
	# ambiente e le forme spariscono. Niente ombre: attraversa i muri, ma al buio non si nota.
	var luna := DirectionalLight3D.new()
	luna.name = "LuceDelBuio"
	luna.basis = Basis.looking_at(Vector3(-0.35, -0.85, -0.4).normalized(), Vector3.UP)
	luna.light_color = Color(0.62, 0.72, 1.0)
	luna.light_energy = 0.14
	luna.light_specular = 0.0
	luna.shadow_enabled = false
	luna.visible = false
	we.add_child(luna)
	_ambienti.append(we)
	we.tree_exiting.connect(_ambienti.erase.bind(we))
	_aggiorna_ambiente(we)
	return we


## Il sole: luce diretta con ombre nette, dall'alto a sud-ovest. Serve all'aperto (cortile, tetti, strada).
func sole() -> DirectionalLight3D:
	var s := DirectionalLight3D.new()
	s.name = "Sole"
	var dir := Vector3(0.412, -0.743, -0.527).normalized()     # quella dell'anteprima di Blender
	s.basis = Basis.looking_at(dir, Vector3.UP)
	# In compatibility una luce con le ombre si disegna in un passaggio a parte, sommato in sRGB: la luce ambiente
	# raddoppia e le bande si sbiancano. Lì il sole resta senza ombre.
	s.shadow_enabled = not compatibility()
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	s.directional_shadow_max_distance = 30.0
	s.directional_shadow_split_1 = 0.25
	s.shadow_blur = 0.6
	s.light_specular = 0.0
	_soli.append(s)
	s.tree_exiting.connect(_soli.erase.bind(s))
	_aggiorna_sole(s)
	return s


## Il quadrato a schermo intero che disegna i contorni (è già dentro ambiente(); serve a chi non usa l'ambiente).
func contorni() -> MeshInstance3D:
	var q := MeshInstance3D.new()
	q.name = "Contorni"
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2, 2)
	q.mesh = mesh
	q.material_override = _contorni_materiale()
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	q.custom_aabb = AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))     # mai scartato
	return q


## Una lampada da interno che va d'accordo con lo shader: luce puntiforme senza ombre, che cala piano.
## `portata` in metri (una cella: 5; un corridoio: una ogni 4–5 m con portata 5,5).
func lampada(portata: float = 5.0, energia: float = 1.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.omni_range = portata
	l.omni_attenuation = 0.6
	l.light_energy = energia * LUCE_PIENA * 1.6
	l.light_color = Color(1.0, 0.98, 0.94)
	l.light_specular = 0.0
	l.shadow_enabled = false
	return l


## Il buio (nella via di fuga salta la luce in tutto il carcere): scena scura e bluastra ma leggibile, contorni ancora
## visibili, le luci proprie (schermi, LED, uscite di sicurezza) restano accese. Le lampade le spegne l'Edificio.
func imposta_buio(si: bool) -> void:
	_buio = si
	for we in _ambienti:
		_aggiorna_ambiente(we)
	for s in _soli:
		_aggiorna_sole(s)


func buio() -> bool:
	return _buio


## true se il gioco gira con il renderer «compatibility» (OpenGL): niente ombre, contorni ricavati dalla sola profondità.
func compatibility() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


func _contorni_materiale() -> ShaderMaterial:
	if _materiale_contorni == null:
		_materiale_contorni = ShaderMaterial.new()
		_materiale_contorni.shader = _SHADER_CONTORNI
		_materiale_contorni.render_priority = Material.RENDER_PRIORITY_MAX
		_materiale_contorni.set_shader_parameter("colore", COLORE_CONTORNO)
	return _materiale_contorni


func _aggiorna_ambiente(we: WorldEnvironment) -> void:
	var env := we.environment
	var cielo: ShaderMaterial = env.sky.sky_material
	var luna: DirectionalLight3D = we.get_node_or_null("LuceDelBuio")
	if luna:
		luna.visible = _buio
	if _buio:
		env.ambient_light_color = Color(0.42, 0.5, 0.75)
		env.ambient_light_energy = 0.24
		cielo.set_shader_parameter("energia", 0.12)
	else:
		env.ambient_light_color = Color(1, 1, 1)
		env.ambient_light_energy = AMBIENTE_GIORNO
		cielo.set_shader_parameter("energia", 1.0)


func _aggiorna_sole(s: DirectionalLight3D) -> void:
	s.light_energy = 0.0 if _buio else LUCE_PIENA
	s.visible = not _buio
