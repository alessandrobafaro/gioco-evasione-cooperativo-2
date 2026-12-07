## Lo stile "fumetto all'italiana": converte i materiali di un albero di nodi negli shader di stile/.
##
## Il plugin addons/stile_fumetto la chiama all'import di ogni .glb e .fbx (così anche l'editor mostra lo stile);
## si può chiamare a runtime su qualsiasi nodo: [code]Fumetto.applica(nodo)[/code]. Si può chiamare più volte:
## i materiali già convertiti restano, i parametri degli oggetti si rimettono secondo le regole.
##
## Ogni StandardMaterial3D diventa uno ShaderMaterial con fumetto.gdshader (o fumetto_retino.gdshader se è
## trasparente) con lo stesso colore, la luce propria (emissione) e l'opacità. I parametri per oggetto (peso della
## linea, tratteggio, storture...) sono "instance uniform" dello shader e vengono dalle REGOLE qui sotto, scelte
## sul nome del nodo o di uno dei suoi genitori: per cambiare l'aspetto di un tipo di oggetto si cambia la tabella.
@tool
class_name Fumetto
extends RefCounted

const SHADER := preload("res://stile/fumetto.gdshader")
const SHADER_RETINO := preload("res://stile/fumetto_retino.gdshader")

## Peso della linea d'inchiostro (il canale della ruvidità che legge fumetto_post.gdshader).
enum Linea { NESSUNA, SOTTILE, NORMALE, GROSSA }

## I parametri di ogni oggetto prima delle regole (i nomi sono gli instance uniform di fumetto.gdshader).
const BASE := {
	"peso_linea": Linea.NORMALE,   # linea d'inchiostro: NESSUNA, SOTTILE, NORMALE, GROSSA
	"tratteggio": 1.0,             # intensità del tratteggio semplice nelle ombre (0..1)
	"incrociato": 1.0,             # intensità del tratteggio incrociato nelle ombre fonde (0..1)
	"stortura": 1.0,               # quanto si piega con le storture del mondo (fumetto_stortura): 1 come i muri, 0 dritto
	"stortura_fine": 0.0,          # storture piccole e fitte (sbarre non parallele), in frazioni di fumetto_stortura
	"stortura_oggetto": 0.0,       # 1 = storture proprie che seguono l'oggetto (cose che si spostano)
	"tratteggio_mondo": 0.0,       # 1 = tratteggio nel mondo (moduli accostati: le righe continuano)
	"id_oggetto": -1.0,            # numero per le linee di contatto (-1 = dalla posizione; uguale = niente linea)
}

## Le regole sui nomi dei nodi, in ordine: ogni regola il cui modello (espressione regolare) trova il nome del nodo
## o di un suo genitore cambia i parametri che elenca; se due regole toccano lo stesso parametro vince l'ultima.
const REGOLE := [
	# pezzi dell'edificio (muri, pavimenti, scale, ballatoi, muro di cinta; muro_* e pavimento della cella di prova):
	# il tratteggio continua da un modulo all'altro e dove due moduli si toccano non c'è linea (stesso numero)
	["^A(1|2|13|14|15|16|20|24|25)_|^(muro|pavimento)", {"tratteggio_mondo": 1.0, "id_oggetto": 0.0}],
	# cose a sbarre, a tubi, a rete, a pioli: tratto sottile (col tratto grosso diventano una macchia nera) e
	# sbarre non proprio parallele
	["^A(4|5|16|26)_|Cancell|Inferriata|Sbarr|Grat|Grigli|Rete|Gabbia|Rastrelliera|Scaffal|LettoACastello|Branda|Sgabell|Scala|Appendiabiti|Asta|Treppiede|Carrello|Ganci|Antenna|PaloRete|Parapetto|SedieAttesa|Sedia",
		{"peso_linea": Linea.SOTTILE, "stortura_fine": 0.12}],
	# cose che si spostano di continuo: le storture le seguono
	["Carrello|Transpallet|Pallet|Pallone|Secchio|Cesta|Sedia|Sgabell|^B14_", {"stortura_oggetto": 1.0, "stortura": 0.3}],
	# oggetti da raccogliere: dritti, linea grossa, poco tratteggio (si devono vedere bene)
	["^L\\d+_", {"peso_linea": Linea.GROSSA, "tratteggio": 0.35, "incrociato": 0.0, "stortura": 0.0, "stortura_fine": 0.0}],
	# personaggi: dritti, niente incrociato, tratteggio leggero (facce leggibili)
	["^M\\d+_", {"stortura": 0.0, "stortura_fine": 0.0, "incrociato": 0.0, "tratteggio": 0.8}],
	# scritte e segni a penna o a matita: niente linea, niente tratteggio
	["scritta|tacche|Righe$", {"peso_linea": Linea.NESSUNA, "tratteggio": 0.0, "incrociato": 0.0}],
]

## Regole sui materiali (nome della voce della palette, senza "M_"): moltiplicano il tratteggio di quel colore.
const REGOLE_MATERIALI := [
	["^pelle_", {"tratteggio_materiale": 0.7}],
	["^(bianco_occhi|lente|vetro_lente)$", {"tratteggio_materiale": 0.0}],
	["^(inchiostro|ps_matita|capelli_neri|gomma_nera|plastica_nera)$", {"tratteggio_materiale": 0.5}],
]

static var _cache_regole := {}


## Converte tutti i materiali sotto [param radice] e mette i parametri agli oggetti. Restituisce quanti materiali
## ha convertito (quelli già nello stile non contano).
static func applica(radice: Node) -> int:
	var convertiti := {}
	_applica_nodo(radice, radice, convertiti)
	return convertiti.size()


static func _applica_nodo(nodo: Node, radice: Node, convertiti: Dictionary) -> void:
	if nodo is GeometryInstance3D:
		var gi := nodo as GeometryInstance3D
		var parametri := parametri_per(gi, radice)
		for k in parametri:
			gi.set_instance_shader_parameter(k, float(parametri[k]))
		if gi.material_override:
			gi.material_override = _converti(gi.material_override, convertiti)
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh:
			var mi := gi as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var sovra := mi.get_surface_override_material(i)
				if sovra:
					mi.set_surface_override_material(i, _converti(sovra, convertiti))
				var m := mi.mesh.surface_get_material(i)
				if m:
					mi.mesh.surface_set_material(i, _converti(m, convertiti))
	for figlio in nodo.get_children():
		_applica_nodo(figlio, radice, convertiti)


## I parametri di un oggetto: BASE più le REGOLE che trovano il suo nome o quello di un genitore (fino a radice).
static func parametri_per(nodo: Node, radice: Node = null) -> Dictionary:
	var nomi: Array[String] = []
	var n := nodo
	while n:
		nomi.append(String(n.name))
		if n == radice:
			break
		n = n.get_parent()
	var p := BASE.duplicate()
	for regola in REGOLE:
		var re := _regex(regola[0])
		for nome in nomi:
			if re.search(nome):
				p.merge(regola[1], true)
				break
	return p


## Lo ShaderMaterial dello stile per un materiale di partenza (lo stesso materiale dà sempre lo stesso risultato).
static func _converti(m: Material, convertiti: Dictionary) -> Material:
	if m is ShaderMaterial and ((m as ShaderMaterial).shader == SHADER or (m as ShaderMaterial).shader == SHADER_RETINO):
		return m
	if not (m is BaseMaterial3D):
		return m
	if convertiti.has(m):
		return convertiti[m]
	var s := materiale(m as BaseMaterial3D)
	convertiti[m] = s
	return s


## Il materiale dello stile con il colore, la luce propria e l'opacità di uno StandardMaterial3D.
static func materiale(sorgente: BaseMaterial3D) -> ShaderMaterial:
	var nome := sorgente.resource_name
	var voce := nome.trim_prefix("M_")
	var c := sorgente.albedo_color
	var trasparente := sorgente.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and c.a < 0.999
	var m := ShaderMaterial.new()
	m.resource_name = nome
	m.shader = SHADER_RETINO if trasparente else SHADER
	m.set_shader_parameter("colore", Color(c.r, c.g, c.b, 1.0))
	if trasparente:
		m.set_shader_parameter("alfa", c.a)
	elif sorgente.emission_enabled and sorgente.emission_energy_multiplier > 0.0 and sorgente.emission.get_luminance() > 0.0:
		m.set_shader_parameter("luce", sorgente.emission_energy_multiplier)
	if not trasparente:
		for regola in REGOLE_MATERIALI:
			if _regex(regola[0]).search(voce):
				for k in regola[1]:
					m.set_shader_parameter(k, regola[1][k])
	return m


static func _regex(modello: String) -> RegEx:
	if not _cache_regole.has(modello):
		_cache_regole[modello] = RegEx.create_from_string(modello)
	return _cache_regole[modello]
