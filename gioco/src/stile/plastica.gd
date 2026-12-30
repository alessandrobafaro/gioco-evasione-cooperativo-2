extends RefCounted
## Plastica — i numeri e le tabelle dello stile «plastica lucida» (ARCHITETTURA.md, «Lo stile plastica lucida»), il
## predefinito: il diorama giocattolo, con le persone di vinile e i mobili verniciati. Servono a Stile e alle prove; lo
## shader è src/stile/plastica.gdshaderinc (incluso da cartone.gdshaderinc), i parametri globali sono in project.godot
## ([shader_globals], stile_plastica e plastica_*).
##
## Di che cosa è fatta una superficie lo dice il suo colore: la palette dei modelli ha un nome per materiale («inox»,
## «coperta», «carta»), e nelle superfici unite (Stile.unisci_superfici) del materiale resta solo il colore. CLASSI dice
## quali colori non sono plastica o vernice lucida, che è la classe di tutti gli altri; tabella() ne fa la piccola
## texture (plastica_classi) che lo shader legge una volta per vertice.

## Le classi, con gli stessi numeri di plastica.gdshaderinc (la prova dello stile controlla che siano uguali).
enum { LUCIDO, METALLO, STOFFA, CARTA, FONDO, PELLE, OCCHI, TERRENO, MURO }

## classe → i colori della palette (nomi di Stile.PALETTA) o di un modello solo (#RRGGBB, con il suo nome accanto).
const CLASSI := {
	METALLO: ["ferro_medio", "ottone", "acciaio_anello", "inox", "alluminio", "acciaio_zincato", "rame",
		"#E8ECEF", "#C9CED3", "#7F8D98", "#AEB8BE", "#B9C2C7", "#D7B46A", "#C8CCC6", "#B3BCC1", "#EEF3F6", "#B9C1C9",
		"#8E979E", "#5B6470"],       # a26_metallo_vivo, a31_argento, a6_lamiera, c5_profilo, c6_zincato, c9_piastra e quadro, d3_rete, l11_filo, l16_stagnola, g8_tubo, g3_cestello
	STOFFA: ["materasso", "righe_materasso", "lenzuolo", "coperta", "coperta_bordo", "tela_grezza", "stoffa_blu",
		"stoffa_verde", "stoffa_grigia", "stoffa_arancio", "stoffa_rossa", "gomma_nera",
		"#8EA2B4", "#9CC3E4", "#A8946B", "#ECEDE8", "#BFD9C4", "#9CC3D9", "#D9CCAA", "#B8A57E", "#3A3F47", "#EEDC9E",
		"#3B4048", "#8E2F3A"],       # a27_straccio, b9_camicia e orlo, h1_rete, e1_tela, g3_telo_asse, e6_sacco e sacco_scuro, d6_tenda, f13_tenda, g10_tela, f9_velluto
	CARTA: ["carta", "cartone", "cartella_gialla", "cartella_azzurra", "cartella_rossa", "mattone", "ruggine", "pane",
		"cibo", "sugo", "#C8A070", "#EFE9D2"],       # f6_sughero, l17_cartone
	FONDO: ["pavimento", "cemento", "cemento_scuro", "piastrella", "linoleum",
		"#B4BEBC", "#F1EEE6", "#7F907C", "#C4BDB0", "#101215"],       # a2_fuga, a2_quadrotto, a2_saldatura, h5_lastre, il «buio» dell'Edificio
	MURO: ["intonaco", "zoccolo", "#E2DACB"],       # a25_intonaco
	PELLE: ["pelle_1", "pelle_2", "pelle_3", "pelle_4"],
	OCCHI: ["bianco_occhi", "lente", "vetro_lente"],
	TERRENO: ["asfalto", "campo_verde", "#7E9F5E", "#3A3830"],       # l'erba dell'Edificio, g8_fango
}
## I posti della tabella: un numero primo per cui nessuno dei colori qui sopra cade nello stesso posto di un altro
## (posto = colore a 24 bit modulo POSTI). Un colore nuovo che cade su un posto occupato lo dice tabella().
const POSTI := 827

## La luce dello studio (plastica_luce): rgb quanta ce n'è (per canale), a quanto sono forti i riflessi. Di giorno 1; al
## buio poca e fredda, e in più i materiali prendono le lampade di emergenza.
const LUCE := Vector4(1.0, 1.0, 1.0, 1.0)
const LUCE_BUIO := Vector4(0.10, 0.135, 0.25, 0.3)
## Lo sfondo, dove non c'è niente: il piano del plastico.
const SFONDO := Color(0.80, 0.78, 0.74)
const SFONDO_BUIO := Color(0.07, 0.08, 0.11)
## Il velo delle stanze in cui non si è (plastica_velo, sRGB).
const VELO := Color(0.80, 0.81, 0.82)
const VELO_BUIO := Color(0.06, 0.07, 0.10)


## Il colore di una voce di CLASSI (un nome della palette, o #RRGGBB).
static func colore(voce: String, paletta: Dictionary) -> Color:
	return Color(voce if voce.begins_with("#") else String(paletta[voce][0]))


## La classe di un colore (sRGB), come la trova lo shader.
static func classe(c: Color, paletta: Dictionary) -> int:
	for k: int in CLASSI:
		for voce: String in CLASSI[k]:
			var d := colore(voce, paletta)
			if d.r8 == c.r8 and d.g8 == c.g8 and d.b8 == c.b8:
				return k
	return LUCIDO


## La tabella per lo shader (plastica_classi): POSTI texel, in ognuno il colore (rgb) e la sua classe (a). I posti vuoti
## hanno a = 0, che è LUCIDO.
static func tabella(paletta: Dictionary) -> ImageTexture:
	var dati := PackedByteArray()
	dati.resize(POSTI * 4)
	var occupati := {}
	for k: int in CLASSI:
		for voce: String in CLASSI[k]:
			var c := colore(voce, paletta)
			var chiave := c.r8 * 65536 + c.g8 * 256 + c.b8
			var i := chiave % POSTI
			if occupati.has(i) and occupati[i] != chiave:
				push_error("Plastica: %s cade nello stesso posto di #%06x nella tabella delle classi (cambia POSTI)" % [voce, occupati[i]])
				continue
			occupati[i] = chiave
			dati[i * 4] = c.r8
			dati[i * 4 + 1] = c.g8
			dati[i * 4 + 2] = c.b8
			dati[i * 4 + 3] = k
	return ImageTexture.create_from_image(Image.create_from_data(POSTI, 1, false, Image.FORMAT_RGBA8, dati))


static func luce(buio: bool) -> Vector4:
	return LUCE_BUIO if buio else LUCE


static func sfondo(buio: bool) -> Color:
	return SFONDO_BUIO if buio else SFONDO


static func velo(buio: bool) -> Vector4:
	var c := VELO_BUIO if buio else VELO
	return Vector4(c.r, c.g, c.b, 1.0)
