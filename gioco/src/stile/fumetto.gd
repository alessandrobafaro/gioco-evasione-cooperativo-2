extends RefCounted
## Fumetto — i numeri e le tabelle dello stile «fumetto all'italiana» (ARCHITETTURA.md, «Lo stile fumetto»), che
## servono a Stile, alla passata delle linee (src/stile/linee.gd) e alle prove. Lo shader dei materiali è
## src/stile/fumetto.gdshaderinc (incluso da cartone.gdshaderinc); i parametri globali sono in project.godot
## ([shader_globals], fumetto_*). Viene dalla prova di stile del ramo dello stile (stile/fumetto.gd, REGOLE e
## REGOLE_MATERIALI), adattata a come è fatto il gioco: vedi REGOLE.

## La carta (sRGB, come fumetto_carta in project.godot): lo sfondo, e il colore verso cui sbiadiscono le stanze velate.
const CARTA := Color(0.94902, 0.909804, 0.815686)
## L'inchiostro (sRGB, come fumetto_inchiostro).
const INCHIOSTRO := Color(0.168627, 0.129412, 0.105882)
## Al buio: la carta della notte (lo sfondo), il tono delle ombre (lineare: il colore in ombra = colore × questo) e il
## velo delle stanze. Di giorno il tono delle ombre è OMBRA.
const CARTA_BUIO := Color(0.16, 0.17, 0.22)
const OMBRA := Vector4(0.66, 0.64, 0.6, 1.0)
const OMBRA_BUIO := Vector4(0.17, 0.2, 0.32, 1.0)
const VELO_BUIO := Color(0.12, 0.12, 0.16)

## Il sole del fumetto nella prima vista (imbardata 0 della telecamera, che guarda verso −Z): la direzione del sole
## del cartone (Stile.SOLE) girata di 45°, così nella vista di partenza (IMBARDATA_INIZIALE, −45°) è proprio quella.
## Viene dall'alto, alle spalle di chi guarda e un po' da sinistra: accende i pavimenti e tutte e due le famiglie di
## pareti che si vedono (N·L 0,41 e 0,53, sopra la soglia di 0,2); il lato in ombra è quello di sotto e di dietro.
## Stile.orienta_sole lo gira con la vista.
const SOLE_VISTA := Vector3(-0.0812, -0.743, -0.6640)

## Le regole sui nomi della prova di stile (stile/fumetto.gd, REGOLE), portate al gioco. Lì ogni oggetto aveva i suoi
## parametri per istanza (peso della linea, tratteggio, incrociato, spazio del tratteggio), messi secondo il nome del
## nodo all'import. Qui l'Edificio è fuso per piastrella e per materiale (i nomi non ci sono più), gli arredi
## condividono le mesh unite, le persone e gli oggetti hanno le loro varianti dei materiali: ogni regola è fatta da un
## meccanismo che non ha bisogno del nome, e il campo «come» dice quale. Una regola nuova: aggiungerla qui e farla
## fare al meccanismo che dice (ARCHITETTURA.md, «Aggiungere una regola»); la prova dello stile controlla che ogni
## nome d'esempio prenda la regola giusta.
## Campi: nome (espressione regolare sul nome del nodo, come nella prova di stile), linea (0 nessuna, 1 sottile,
## 2 normale, 3 grossa), tratteggio e incrociato (0..1), mondo (true: tratteggio attaccato al mondo), come, esempi.
const REGOLE := [
	{"nome": "^A(1|2|13|14|15|16|20|24|25)_|^(muro|pavimento)", "linea": 2, "tratteggio": 1.0, "incrociato": 1.0,
		"mondo": true, "esempi": ["A1_Muro", "A2_Pavimento", "A13_Rampa"],
		"come": "edificio: materiali BASE e SEZIONE, tratteggio nello spazio del mondo (le righe continuano da un pezzo all'altro)"},
	{"nome": "^A(4|5|16|26)_|Cancell|Inferriata|Sbarr|Grat|Grigli|Rete|Gabbia|Rastrelliera|Scaffal|LettoACastello|Branda|Sgabell|Scala|Appendiabiti|Asta|Treppiede|Carrello|Ganci|Antenna|PaloRete|Parapetto|SedieAttesa|Sedia",
		"linea": 1, "tratteggio": 1.0, "incrociato": 1.0, "mondo": true,
		"esempi": ["A4_CancelloScorrevole", "A26_Inferriata", "B1_LettoACastello", "C2_Sgabello"],
		"come": "linea sottile dalla forma: la passata delle linee assottiglia da sé la linea dei pezzi sottili (sbarre, tubi, gambe), anche delle inferriate fuse nel pavimento, che il nome non ce l'hanno più"},
	{"nome": "^L\\d+_", "linea": 3, "tratteggio": 0.35, "incrociato": 0.0, "mondo": false,
		"esempi": ["L1_Chiave", "L11_Coltello"],
		"come": "oggetti delle regole: variante POSATO (cartone_posato, cartone_colori_posato) per il tratteggio; la linea è quella normale (la passata non distingue gli oggetti)"},
	{"nome": "^M\\d+_", "linea": 2, "tratteggio": 0.8, "incrociato": 0.0, "mondo": false,
		"esempi": ["M1_Azzurro_Agente"],
		"come": "persone e quello che hanno in mano: variante INTERO (cartone_intero, cartone_colori_intero), tratteggio nello spazio dell'oggetto"},
	{"nome": "scritta|tacche|Righe$", "linea": 0, "tratteggio": 1.0, "incrociato": 1.0, "mondo": true,
		"esempi": ["scritta_porta", "tacche_muro", "B1_Righe"],
		"come": "niente linea: scritte e decalcomanie stanno a pochi millimetri dalla superficie, sotto la soglia di profondità delle linee; il tratteggio è quello della superficie (nel mondo: continua sopra la scritta), dove la prova di stile non ne metteva"},
]
## Le regole sui materiali della prova di stile (REGOLE_MATERIALI): qui sui colori della palette di Stile (le superfici
## unite non hanno più il nome del materiale). Le applica fumetto_tratteggio_colore() in fumetto.gdshaderinc, con gli
## stessi colori: la prova dello stile controlla che le due liste siano uguali.
const REGOLE_COLORI := [
	{"colori": ["pelle_1", "pelle_2", "pelle_3", "pelle_4"], "tratteggio": 0.7},
	{"colori": ["bianco_occhi", "lente", "vetro_lente"], "tratteggio": 0.0},
	{"luminanza_sotto": 0.2, "tratteggio": 0.5},     # i quasi neri: inchiostro, capelli neri, gomma e plastica nera
]


## La regola (un elemento di REGOLE) del primo nome, fra quello del nodo e quelli dei suoi antenati fino a `radice`
## compresa, che ne prende una; {} se nessuno.
static func regola(nodo: Node, radice: Node = null) -> Dictionary:
	var n := nodo
	while n != null:
		var r := regola_nome(String(n.name))
		if not r.is_empty():
			return r
		if n == radice:
			break
		n = n.get_parent()
	return {}


## La regola che prende un nome, {} se nessuna. La prima che va bene, nell'ordine di REGOLE.
static func regola_nome(nome: String) -> Dictionary:
	for r: Dictionary in REGOLE:
		var e := RegEx.create_from_string(r["nome"])
		if e.search(nome) != null:
			return r
	return {}


## La carta dello sfondo, di giorno o al buio.
static func carta(buio: bool) -> Color:
	return CARTA_BUIO if buio else CARTA


## Il tono delle ombre (fumetto_ombra).
static func ombra(buio: bool) -> Vector4:
	return OMBRA_BUIO if buio else OMBRA


## Il colore del velo delle stanze in cui non si è (fumetto_velo, sRGB): la carta, al buio la notte.
static func velo(buio: bool) -> Vector4:
	var c := VELO_BUIO if buio else CARTA
	return Vector4(c.r, c.g, c.b, 1.0)
