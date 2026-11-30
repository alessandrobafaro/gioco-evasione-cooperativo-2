extends RefCounted
## Tavolozza — i colori di asset/blender/comune.py come materiali di Godot, per la geometria generata dall'edificio.
## I materiali si chiamano come quelli dei .glb ("M_<colore>"), così Stile li riconosce e li tratta allo stesso modo.
## Uno per colore, condiviso: chi lo vuole cambiare (le luci al buio) se ne fa una copia.

const COLORI := {
	# nome: [colore sRGB, ruvidità, luce propria, opacità]
	"intonaco": ["#EEE7D6", 0.9, 0.0, 1.0],
	"zoccolo": ["#8FB0A2", 0.9, 0.0, 1.0],
	"cemento": ["#B5B0A6", 0.9, 0.0, 1.0],
	"cemento_scuro": ["#8F8A82", 0.9, 0.0, 1.0],
	"pavimento": ["#C9C2B2", 0.9, 0.0, 1.0],
	"piastrella": ["#DCE3E1", 0.4, 0.0, 1.0],
	"linoleum": ["#9DAE9A", 0.6, 0.0, 1.0],
	"asfalto": ["#55585C", 0.95, 0.0, 1.0],
	"campo_verde": ["#6FA35A", 0.9, 0.0, 1.0],
	"erba": ["#7E9F5E", 0.95, 0.0, 1.0],
	"ferro_scuro": ["#3C424B", 0.4, 0.0, 1.0],
	"ferro_medio": ["#8A939D", 0.4, 0.0, 1.0],
	"acciaio_zincato": ["#A9B3B8", 0.45, 0.0, 1.0],
	"inox": ["#C4CCD3", 0.3, 0.0, 1.0],
	"giallo_sicurezza": ["#F2C230", 0.5, 0.0, 1.0],
	"arancio": ["#E8833A", 0.5, 0.0, 1.0],
	"blu_letto": ["#4C72A8", 0.45, 0.0, 1.0],
	"grigio_armadio": ["#B7BEC3", 0.5, 0.0, 1.0],
	"gomma_nera": ["#25272B", 0.8, 0.0, 1.0],
	"vetro": ["#A8D4E6", 0.05, 0.0, 0.35],
	"plastica_bianca": ["#ECEBE6", 0.35, 0.0, 1.0],
	"buio": ["#101215", 1.0, 0.0, 1.0],
}

static var _cache: Dictionary = {}


## Il materiale di un colore della tavolozza (sempre lo stesso oggetto).
static func mat(nome: String) -> StandardMaterial3D:
	if _cache.has(nome):
		return _cache[nome]
	var d: Array = COLORI.get(nome, COLORI["cemento"])
	var m := StandardMaterial3D.new()
	m.resource_name = "M_" + nome
	m.albedo_color = Color.html(d[0])
	m.roughness = d[1]
	m.metallic = 0.0
	if float(d[2]) > 0.0:
		m.emission_enabled = true
		m.emission = Color.html(d[0])
		m.emission_energy_multiplier = d[2]
	if float(d[3]) < 1.0:
		m.albedo_color.a = d[3]
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cache[nome] = m
	return m
