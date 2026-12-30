extends Node
## Stile — l'aspetto di tutto il gioco, in tre stili che si scelgono dalle opzioni (imposta_stile): la «plastica lucida»
## (il predefinito: un diorama giocattolo, src/stile/plastica.gd), il «fumetto» (src/stile/fumetto.gd) e il «cartone».
##
## Contratto (ARCHITETTURA.md): chiunque aggiunga al mondo un modello 3D chiama Stile.applica(radice) una volta, dopo
## averlo istanziato (oppure usa Stile.modello(nome), che lo fa da sé). Chi genera geometria (i muri dell'Edificio)
## prende i materiali da Stile.materiale(...). La scena di gioco mette Stile.ambiente() (cielo, luce ambiente e tono)
## e, all'aperto, Stile.sole().
##
## Come è fatto l'effetto:
## - i tre stili sono tre rami degli stessi shader (cartone*.gdshader): si cambia un parametro globale, non i materiali;
## - ombra a bande (il cartone): uno shader con la sua funzione di luce (cartone.gdshaderinc). Luce ambiente piatta dall'Environment
##   (il lato in ombra è il colore della palette scurito) più la luce diretta a bande nette; le luci non si sommano,
##   vince la più forte, così i colori non si bruciano dove le lampade si incrociano;
## - occlusione ambientale ferma, fatta di geometria (Stile.ombre_contatto(), src/stile/ombre.gd): fasce morbide lungo gli
##   spigoli concavi delle stanze, macchie sotto i mobili e sotto le persone, che scuriscono per moltiplicazione.
##   Niente letture della profondità o dello schermo: non cambia muovendo la telecamera e non sfarfalla. Si accende e
##   si spegne dalle opzioni (imposta_occlusione_ambientale);
## - materiali condivisi: uno solo per ogni combinazione (colore, luce propria, opacità), tenuto in una cache.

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

## Le varianti dei materiali da cartone per il taglio della vista isometrica (src/stile/taglio.gdshaderinc):
## BASE taglia sopra la quota e non disegna le facce dietro; SEZIONE taglia e dipinge le facce dietro di un grigio scuro
## pieno, così un muro tagliato ha la testa chiusa (per tutto ciò che attraversa un piano di taglio: prepara_sezioni);
## INTERO non si taglia e scrive nello stencil per la sagoma dei giocatori (le persone e quello che hanno in mano:
## intero).
enum { BASE, SEZIONE, INTERO }

## I tre stili (imposta_stile), il primo è il predefinito.
const STILI := ["plastica", "fumetto", "cartone"]

const _SHADER_OPACO := preload("res://src/stile/cartone.gdshader")
const _SHADER_TRASPARENTE := preload("res://src/stile/cartone_trasparente.gdshader")
const _SHADER_COLORI := preload("res://src/stile/cartone_colori.gdshader")
const _SHADER_CIELO := preload("res://src/stile/cielo.gdshader")
const _SHADER_SAGOMA := preload("res://src/stile/sagoma.gdshader")
## shader di base → [quello per SEZIONE, quello per INTERO, quello per INTERO posato (senza stencil: intero_posato)]
const _VARIANTI := {
	_SHADER_OPACO: [preload("res://src/stile/cartone_sezione.gdshader"), preload("res://src/stile/cartone_intero.gdshader"),
			preload("res://src/stile/cartone_posato.gdshader")],
	_SHADER_COLORI: [preload("res://src/stile/cartone_colori_sezione.gdshader"),
			preload("res://src/stile/cartone_colori_intero.gdshader"), preload("res://src/stile/cartone_colori_posato.gdshader")],
	_SHADER_TRASPARENTE: [_SHADER_TRASPARENTE, preload("res://src/stile/cartone_trasparente_intero.gdshader"),
			preload("res://src/stile/cartone_trasparente_intero.gdshader")],
}
## render_priority della sagoma dei giocatori: sopra il velo delle stanze in cui non si è (VeloStanze.PRIORITA, 100),
## così un compagno dietro un muro si vede nitido anche in una stanza velata.
const PRIORITA_SAGOMA := 110
## Le quote dei pavimenti che la vista isometrica può guardare (i quattro piani e il fondo del cunicolo): a
## TAGLIO_ISOMETRICA sopra ciascuna c'è un piano di taglio (vedi prepara_sezioni e TelecameraGiocatore).
const PAVIMENTI_TAGLIO: Array[float] = [-5.8, -3.5, 0.0, 3.5, 7.0]
## Metri: lo shader taglia da tanto sotto la quota (TAGLIO_FILO di taglio.gdshaderinc, il perché è lì; la prova
## complanari controlla che siano uguali), così le facce orizzontali proprio alla quota si tolgono sempre.
const TAGLIO_FILO := 0.00002
## La direzione del sole nel cartone (quella dell'anteprima di Blender): ferma nel mondo.
const SOLE := Vector3(0.412, -0.743, -0.527)
const _Fumetto := preload("res://src/stile/fumetto.gd")
const _Plastica := preload("res://src/stile/plastica.gd")
const _Unione := preload("res://src/stile/unione.gd")
const _Opzioni := preload("res://src/stile/opzioni.gd")
const _Ombre := preload("res://src/stile/ombre.gd")
const _Mondo := preload("res://src/nucleo/mondo.gd")

var _per_chiave: Dictionary = {}       # "colore|luce|alfa" → ShaderMaterial
var _per_sorgente: Dictionary = {}     # Material importato → ShaderMaterial (scorciatoia: i .glb condividono i materiali)
var _miei: Dictionary = {}             # ShaderMaterial di Stile → true
var _varianti: Dictionary = {}         # "id base|variante|id sagoma" → ShaderMaterial (vedi variante())
var _di_base: Dictionary = {}          # variante → il materiale di base da cui viene
var _tipo_di: Dictionary = {}          # variante → SEZIONE o INTERO
var _sagome: Dictionary = {}           # colore html → ShaderMaterial di sagoma.gdshader (uno per giocatore)
var _ambienti: Array[WorldEnvironment] = []
var _soli: Array[DirectionalLight3D] = []
var _materiale_colori: ShaderMaterial
var _unite: Dictionary = {}            # "mesh|materiali" → [mesh di partenza, mesh unita o null]
var _buio := false
var _livello_occlusione := 1
var _ombre: Node
var _livello_ombre := 2
var _opzioni: Node
var _maschera_ombre := 0xFFFFFFFF      # chi fa ombra al sole (Visibilita toglie i piani nascosti)
var _senza_unione := OS.get_cmdline_user_args().has("--senza-unione")
var _stile := "plastica"               # lo stile (imposta_stile)
var _classi: ImageTexture              # la tabella delle classi della plastica (plastica_classi); va tenuta viva
var _imbardata_sole := NAN             # la vista per il sole del fumetto (orienta_sole); NAN: nessuna

## Lo stile è cambiato (imposta_stile): chi ha qualcosa che dipende dallo stile (le linee, la grana) lo rifà.
signal stile_cambiato


func _ready() -> void:
	_classi = _Plastica.tabella(PALETTA)
	RenderingServer.global_shader_parameter_set("plastica_classi", _classi)
	ombre_contatto()
	_opzioni = _Opzioni.new()
	_opzioni.name = "Opzioni"
	add_child(_opzioni)


## Le ombre di contatto (spigoli delle stanze, mobili, persone): vedi src/stile/ombre.gd. Il nodo figlio "OmbreContatto".
func ombre_contatto() -> Node:
	if _ombre == null:
		_ombre = _Ombre.new()
		_ombre.name = "OmbreContatto"
		add_child(_ombre)
		_ombre.imposta_attive(_livello_occlusione > 0)
		_ombre.imposta_buio(_buio)
	return _ombre


## Le opzioni grafiche (qualità, schermo intero, sincronia verticale, zoom iniziale della vista, contatore dei
## fotogrammi): vedi src/stile/opzioni.gd.
func opzioni() -> Node:
	return _opzioni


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


## Dopo applica(): in ogni MeshInstance3D sotto `radice` (compresa) le superfici opache senza luce propria diventano
## una sola, con il colore nei vertici e il materiale unico cartone_colori.gdshader (stesso aspetto, una chiamata di
## disegno invece di una per colore). Vetri, schermi e luci restano superfici a sé. I nodi non cambiano (nomi, parti
## mobili, visibilità): cambia solo la mesh dentro. Le mesh unite sono in una cache, condivise come quelle di partenza.
## Non tocca chi ha un material_override (lo decide lui) né le mesh con le forme di fusione.
## Con `-- --senza-unione` sulla riga di comando non fa niente: serve a confrontare l'aspetto su un computer nuovo.
func unisci_superfici(radice: Node) -> void:
	if radice == null or _senza_unione:
		return
	if radice is MeshInstance3D:
		_unisci_mesh(radice)
	for n in radice.find_children("*", "MeshInstance3D", true, false):
		_unisci_mesh(n)
		Rete.respira()


## Il materiale unico delle superfici unite (colore nei vertici).
func materiale_colori() -> ShaderMaterial:
	if _materiale_colori == null:
		_materiale_colori = ShaderMaterial.new()
		_materiale_colori.shader = _SHADER_COLORI
		_materiale_colori.resource_name = "Cartone_colori"
		_miei[_materiale_colori] = true
	return _materiale_colori


func _unisci_mesh(mi: MeshInstance3D) -> void:
	var me := mi.mesh
	if me == null or not (me is ArrayMesh) or me.get_surface_count() < 2 or mi.material_override != null:
		return
	var materiali := []
	var colori := []
	var chiave := str(me.get_instance_id())
	for i in me.get_surface_count():
		var m := mi.get_surface_override_material(i)
		if m == null:
			m = me.surface_get_material(i)
		m = _da_importato(m)
		materiali.append(m)
		colori.append(_colore_unibile(m))
		chiave += "|%d" % (m.get_instance_id() if m else 0)
	if not _unite.has(chiave):
		_unite[chiave] = [me, _Unione.unisci(me, materiali, colori, materiale_colori())]
	var nuova: ArrayMesh = _unite[chiave][1]
	if nuova == null:
		return
	mi.mesh = nuova
	for i in nuova.get_surface_count():
		mi.set_surface_override_material(i, null)


# Il colore sRGB di un materiale da cartone opaco senza luce propria (che si può mettere nei vertici), o null.
func _colore_unibile(m: Material) -> Variant:
	if not (m is ShaderMaterial) or not _miei.has(m) or (m as ShaderMaterial).shader != _SHADER_OPACO:
		return null
	var luce: Variant = (m as ShaderMaterial).get_shader_parameter("luce_propria")
	if luce is Vector3 and (luce as Vector3).length_squared() > 0.0:
		return null
	var c: Variant = (m as ShaderMaterial).get_shader_parameter("colore")
	return c if c is Color else null


# ---------------------------------------------------------------- il taglio della vista isometrica

## La variante `tipo` (BASE, SEZIONE, INTERO) di un materiale di Stile, con `sagoma` come passo dopo (solo per
## INTERO: la sagoma di un giocatore, vedi sagoma()). Una per combinazione, condivisa; i parametri sono quelli del
## materiale di base (copiati una volta: i materiali di Stile non cambiano dopo). Un materiale che non è di Stile, o
## che non ha varianti, torna com'è. `posato` (solo per INTERO): la variante che non scrive nello stencil (intero_posato).
func variante(m: Material, tipo: int, sagoma: ShaderMaterial = null, posato := false) -> Material:
	if m == null or not _miei.has(m):
		return m
	var base: ShaderMaterial = _di_base.get(m, m)
	var shader: Shader = base.shader
	if tipo != BASE and _VARIANTI.has(base.shader):
		shader = (_VARIANTI[base.shader] as Array)[0 if tipo == SEZIONE else (2 if posato else 1)]
	if tipo != INTERO:
		sagoma = null
		posato = false
	if shader == base.shader and sagoma == null:
		return base
	var chiave := "%d|%d|%d|%d" % [base.get_instance_id(), tipo, sagoma.get_instance_id() if sagoma else 0, int(posato)]
	var v: ShaderMaterial = _varianti.get(chiave)
	if v:
		return v
	v = ShaderMaterial.new()
	v.shader = shader
	for p in ["colore", "luce_propria"]:
		var x: Variant = base.get_shader_parameter(p)
		if x != null:
			v.set_shader_parameter(p, x)
	v.next_pass = sagoma
	v.resource_name = base.resource_name + ("_posato" if posato else ["", "_sezione", "_intero"][tipo])
	_varianti[chiave] = v
	_miei[v] = true
	_di_base[v] = base
	_tipo_di[v] = tipo
	return v


## Il materiale di base di una variante (o il materiale stesso).
func base_di(m: Material) -> Material:
	return _di_base.get(m, m)


## Di che variante è un materiale (BASE, SEZIONE, INTERO; BASE anche per quelli che non sono di Stile).
func variante_di(m: Material) -> int:
	return int(_tipo_di.get(m, BASE))


## Le persone e quello che hanno in mano: tutti i materiali di Stile sotto `radice` (compresa) diventano INTERO, che
## il taglio della vista isometrica non tocca. Con `sagoma` (di sagoma()) il corpo si vede anche dietro un muro, come
## sagoma colorata. Da chiamare dopo applica() e unisci_superfici(); di nuovo dopo ogni cambio di modello.
func intero(radice: Node, sagoma: ShaderMaterial = null) -> void:
	_varia(radice, INTERO, sagoma, false)


## Gli oggetti delle regole posati nel mondo: interi come le persone (il taglio non li tocca), ma senza scrivere nello
## stencil, così il velo delle stanze in cui non si è li sbiadisce con il resto della stanza (variante_di dà INTERO).
func intero_posato(radice: Node) -> void:
	_varia(radice, INTERO, null, false, true)


## Edificio e arredi, dopo averli costruiti e messi al loro posto nel mondo: le mesh che attraversano un piano di
## taglio (TAGLIO_ISOMETRICA sopra uno dei PAVIMENTI_TAGLIO) prendono la variante SEZIONE, quella con la testa chiusa;
## le altre restano BASE (si tagliano lo stesso se un giorno ci arrivano, ma senza testa: costano meno).
func prepara_sezioni(radice: Node) -> void:
	_varia(radice, SEZIONE, null, true)


## Rimette la variante BASE (per chi toglie un oggetto da una mano e lo posa nel mondo).
func ripristina(radice: Node) -> void:
	_varia(radice, BASE, null, false)


## La sagoma di un giocatore (il passo dopo dei materiali del suo corpo: sagoma.gdshader), una per colore.
func sagoma(colore: Color) -> ShaderMaterial:
	var k := colore.to_html(false)
	var s: ShaderMaterial = _sagome.get(k)
	if s == null:
		s = ShaderMaterial.new()
		s.shader = _SHADER_SAGOMA
		s.set_shader_parameter("colore", colore)
		s.render_priority = PRIORITA_SAGOMA
		s.resource_name = "Sagoma_" + k
		_sagome[k] = s
	return s


## true se il box (nel mondo) attraversa uno dei piani di taglio della vista isometrica (TAGLIO_FILO sotto la quota,
## come lo shader: un pezzo con la faccia di sopra proprio alla quota la perde, e ha la testa).
static func attraversa_taglio(box: AABB) -> bool:
	for q in PAVIMENTI_TAGLIO:
		var y: float = q + _Mondo.TAGLIO_ISOMETRICA - TAGLIO_FILO
		if box.position.y < y and box.end.y > y:
			return true
	return false


func _varia(radice: Node, tipo: int, sagoma: ShaderMaterial, solo_se_taglia: bool, posato := false) -> void:
	if radice == null:
		return
	var tutte: Array = [radice] if radice is GeometryInstance3D else []
	tutte.append_array(radice.find_children("*", "GeometryInstance3D", true, false))
	for g: GeometryInstance3D in tutte:
		if solo_se_taglia:
			if not g.is_inside_tree() or not attraversa_taglio(g.global_transform * g.get_aabb()):
				continue
		if g.material_override != null:
			g.material_override = _verso(g.material_override, tipo, sagoma, solo_se_taglia, posato)
		var mi := g as MeshInstance3D
		if mi == null or mi.mesh == null:
			var mm := g as MultiMeshInstance3D
			if mm and mm.material_override == null and mm.multimesh and mm.multimesh.mesh \
					and mm.multimesh.mesh.get_surface_count() == 1:
				var m0 := mm.multimesh.mesh.surface_get_material(0)
				var v0 := _verso(m0, tipo, sagoma, solo_se_taglia, posato)
				if v0 != m0:
					mm.material_override = v0
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i)
			var dal_mesh := m == null
			if dal_mesh:
				m = mi.mesh.surface_get_material(i)
			var v := _verso(m, tipo, sagoma, solo_se_taglia, posato)
			if v != m:
				mi.set_surface_override_material(i, null if (dal_mesh and v == mi.mesh.surface_get_material(i)) else v)


# La variante per _varia: preparando le sezioni non si tocca quello che è già INTERO (le parti degli arredi che fanno
# le veci di un oggetto, vedi vista_oggetti.gd).
func _verso(m: Material, tipo: int, sagoma: ShaderMaterial, solo_se_taglia: bool, posato := false) -> Material:
	if solo_se_taglia and variante_di(m) == INTERO:
		return m
	return variante(m, tipo, sagoma, posato)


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


# ---------------------------------------------------------------- ambiente, sole, ombre di contatto

## Il WorldEnvironment del gioco: cielo da cartone, luce ambiente piatta, tono lineare (i colori della palette escono
## uguali), niente riflessi.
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
	s.shadow_blur = 0.6
	s.light_specular = 0.0
	_soli.append(s)
	_orienta(s)
	s.tree_exiting.connect(_sole_uscito.bind(s))
	s.tree_entered.connect(_aggiorna_globali)
	_imposta_ombre_sole(s)
	_aggiorna_sole(s)
	return s


func _sole_uscito(s: DirectionalLight3D) -> void:
	_soli.erase(s)
	_aggiorna_globali.call_deferred()


## Occlusione ambientale (dalle opzioni): 1 accesa (le ombre di contatto di Stile.ombre_contatto(): spigoli, mobili, persone),
## 0 spenta. Costa poco in tutte le qualità: una manciata di chiamate di disegno in più.
func imposta_occlusione_ambientale(livello: int) -> void:
	_livello_occlusione = clampi(livello, 0, 1)
	ombre_contatto().imposta_attive(_livello_occlusione > 0)


func livello_occlusione_ambientale() -> int:
	return _livello_occlusione


## Ombre del sole (dalle opzioni): 2 due fasce fino a 30 m, 1 una fascia fino a 20 m, 0 niente. Nel renderer
## compatibility il sole non ha mai ombre (vedi sole()).
func imposta_ombre(livello: int) -> void:
	_livello_ombre = clampi(livello, 0, 2)
	for s in _soli:
		_imposta_ombre_sole(s)
	_aggiorna_globali()


func livello_ombre() -> int:
	return _livello_ombre


## Quali strati di resa fanno ombra al sole (shadow_caster_mask): la regia della visibilità toglie i piani nascosti,
## così quello che non si vede non si disegna nemmeno nella mappa delle ombre.
func imposta_maschera_ombre(maschera: int) -> void:
	_maschera_ombre = maschera
	for s in _soli:
		s.shadow_caster_mask = maschera


func _imposta_ombre_sole(s: DirectionalLight3D) -> void:
	# In compatibility una luce con le ombre si disegna in un passaggio a parte, sommato in sRGB: la luce ambiente
	# raddoppia e le bande si sbiancano. Lì il sole resta senza ombre.
	s.shadow_enabled = not compatibility() and _livello_ombre > 0
	if _livello_ombre >= 2:
		s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		s.directional_shadow_max_distance = 30.0
		s.directional_shadow_split_1 = 0.25
	else:
		s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		s.directional_shadow_max_distance = 20.0
	s.shadow_caster_mask = _maschera_ombre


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


## Il buio (nella via di fuga salta la luce in tutto il carcere): scena scura e bluastra ma leggibile, le luci proprie (schermi, LED, uscite di sicurezza) restano accese. Le lampade le spegne l'Edificio.
func imposta_buio(si: bool) -> void:
	_buio = si
	ombre_contatto().imposta_buio(si)
	for we in _ambienti:
		_aggiorna_ambiente(we)
	for s in _soli:
		_aggiorna_sole(s)
	_aggiorna_globali()


func buio() -> bool:
	return _buio


## true se il gioco gira con il renderer «compatibility» (OpenGL): lì il sole non ha ombre.
func compatibility() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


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
	if _stile != "cartone":
		# nella plastica e nel fumetto la luce la fanno i materiali: niente luce ambiente; lo sfondo è il piano del
		# plastico o la carta
		env.ambient_light_energy = 0.0
		env.background_mode = Environment.BG_COLOR
		env.background_color = _Fumetto.carta(_buio) if _stile == "fumetto" else _Plastica.sfondo(_buio)
	else:
		env.background_mode = Environment.BG_SKY


func _aggiorna_sole(s: DirectionalLight3D) -> void:
	s.light_energy = 0.0 if _buio else LUCE_PIENA
	s.visible = not _buio
	_aggiorna_globali()


## Lo stile del gioco (dalle opzioni), uno di STILI: "plastica" (il predefinito; ARCHITETTURA.md, «Lo stile plastica
## lucida»), "fumetto" («Lo stile fumetto») o "cartone". Cambia due parametri globali degli shader (stile_plastica e
## stile_fumetto: tutti i materiali di Stile hanno i tre rami), l'ambiente (niente luce ambiente e uno sfondo pieno nella
## plastica e nel fumetto) e i parametri che dipendono dal buio. Le linee d'inchiostro e la grana della carta, che ci sono
## solo nel fumetto, le mette TelecameraGiocatore.
func imposta_stile(nome: String) -> void:
	if not nome in STILI:
		push_warning("Stile: lo stile %s non c'è" % nome)
		return
	_stile = nome
	for we in _ambienti:
		_aggiorna_ambiente(we)
	for s in _soli:
		_orienta(s)
	_aggiorna_globali()
	ombre_contatto()
	stile_cambiato.emit()


## Lo stile di adesso (uno di STILI).
func stile() -> String:
	return _stile


## true se il gioco è nello stile fumetto.
func fumetto() -> bool:
	return _stile == "fumetto"


## true se il gioco è nello stile plastica lucida.
func plastica() -> bool:
	return _stile == "plastica"


## La direzione della luce del sole nel fumetto, girata con la vista: `imbardata` (radianti) quella della telecamera
## isometrica. Nel fumetto la luce viene sempre dall'alto a sinistra, alle spalle di chi guarda, come in una vignetta:
## le facce che si vedono sono in luce e quelle di sotto e di dietro in ombra, in tutte e quattro le viste (con il
## sole fermo, in una vista su quattro le pareti che si vedono sarebbero tutte tratteggiate). La mette
## TelecameraGiocatore; nel cartone il sole resta fermo, e la plastica non lo usa (ha il suo studio, plastica.gdshaderinc).
func orienta_sole(imbardata: float) -> void:
	_imbardata_sole = imbardata
	for s in _soli:
		_orienta(s)
	_aggiorna_globali()


func _orienta(s: DirectionalLight3D) -> void:
	if _stile == "fumetto" and not is_nan(_imbardata_sole):
		s.basis = Basis(Vector3.UP, _imbardata_sole) * Basis.looking_at(_Fumetto.SOLE_VISTA.normalized(), Vector3.UP)
	else:
		s.basis = Basis.looking_at(SOLE.normalized(), Vector3.UP)


# I parametri globali degli stili che dipendono dallo stile scelto, dal buio e dal sole.
func _aggiorna_globali() -> void:
	RenderingServer.global_shader_parameter_set("stile_plastica", 1.0 if _stile == "plastica" else 0.0)
	RenderingServer.global_shader_parameter_set("plastica_luce", _Plastica.luce(_buio))
	RenderingServer.global_shader_parameter_set("plastica_velo", _Plastica.velo(_buio))
	RenderingServer.global_shader_parameter_set("stile_fumetto", 1.0 if _stile == "fumetto" else 0.0)
	RenderingServer.global_shader_parameter_set("fumetto_ombra", _Fumetto.ombra(_buio))
	RenderingServer.global_shader_parameter_set("fumetto_velo", _Fumetto.velo(_buio))
	# il sole che accende di sicuro le facce rivolte a lui (dove i materiali non calcolano il tratteggio); con le ombre
	# del sole (Forward+) una faccia rivolta al sole può stare all'ombra: lì niente scorciatoia (w = 0)
	var verso := Vector4(0, 1, 0, 0)
	for s in _soli:
		if s.is_inside_tree() and s.visible and s.light_energy > 0.0:
			var z := s.global_basis.z.normalized()
			verso = Vector4(z.x, z.y, z.z, 0.0 if s.shadow_enabled else 1.0)
			break
	RenderingServer.global_shader_parameter_set("fumetto_sole", verso)
