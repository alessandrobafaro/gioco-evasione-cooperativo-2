extends RefCounted
## Misure delle proporzioni così come stanno in gioco (con le scale messe a tempo di esecuzione): persone, porte,
## finestre e pezzi dell'edificio, arredi, oggetti. Le usano test/proporzioni/misura_proporzioni.gd (la tabella
## completa) e test/proporzioni/prova_proporzioni.gd (la prova). Ogni misura è confrontata con la sua misura vera
## attraverso la statura: rapporto in gioco = misura / statura media in gioco, rapporto vero = misura vera / 1,75 m
## (una persona vera), scostamento = rapporto in gioco / rapporto vero − 1.
## Le persone sono figurine-giocattolo (testa grande, gambe corte): la figurina di riferimento delle animazioni, alta
## FIGURINA alla cima del cranio, sta per una persona vera di 1,75 m (si siede, passa sotto le porte, lavora ai banconi
## come lei). La «statura in gioco» di una figurina è quindi la sua altezza nel mondo × STATURA_VERA / FIGURINA.

const Aspetti := preload("res://src/personaggi/aspetti.gd")
const STATURA_VERA := 1.75
const FIGURINA := 1.60
const TOLLERANZA := 0.12

## I corpi diversi (gli aspetti dei quattro giocatori sono lo stesso corpo con cinque vestiti: uno per colore).
const CORPI := ["M1_Rosso_Propri", "M1_Giallo_Propri", "M1_Azzurro_Propri", "M1_Verde_Propri", "M2_Agente",
	"M2_AgenteGiovane", "M2_AgenteDonna", "M3_Medico",
	"M3_CapoDArte", "M3_Impiegato", "M3_Direttore", "M3_Tecnico", "M3_Visitatrice", "M4_Detenuto_01", "M4_Detenuto_02",
	"M4_Detenuto_03", "M4_Detenuto_04", "M4_Detenuto_05", "M4_Detenuto_06", "M4_Detenuto_07", "M4_Detenuto_08",
	"M4_Detenuto_09", "M4_Detenuto_10", "M4_Detenuto_11", "M4_Detenuto_12", "M5_Agente_01", "M5_Agente_02",
	"M5_Agente_03", "M5_Agente_04", "M5_Agente_05", "M5_Portiere"]

## Le misure vere di riferimento degli arredi (norme e cataloghi; per una persona di 1,75 m):
## "modello|nodo" → [che cosa, metodo, misura vera]. Metodi: "cima" (la cima sopra il pavimento), "piano" (la superficie
## più alta sotto il centro, cercata dall'alto), "piano@dx,dz" (lo stesso, spostato nel riferimento del modello:
## +Z è il davanti), "da:<h>" (la superficie più alta sotto h al centro: il letto di sotto), "fronte" (la superficie sul
## bordo davanti), "parte:<nodo>" (il centro di una parte del modello), "parte_cima:<nodo>", "largo" (la larghezza).
## Gli arredi che qui non ci sono si misurano con la loro cima, e la misura vera è quella del modello (fatto a misura vera).
const VERI := {
	"B1-letto-a-castello|B1_LettoACastello": [["letto a castello, cima", "cima", 1.70], ["letto di sopra (materasso)", "piano", 1.45], ["letto di sotto (materasso)", "da:1.0", 0.48]],
	"B2-armadietto-cella|B2_Armadietto": [["armadietto della cella", "cima", 1.80]],
	"B2-armadietto-cella|B2_Mensola": [["mensola a muro", "parte_cima:B2_Mensola", 1.55]],
	"B3-tavolo-cella|B3_Tavolo": [["scrittoio della cella", "piano", 0.75]],
	"B3-tavolo-cella|B3_Sgabello": [["sgabello della cella", "piano", 0.45]],
	"B4-bagno-cella|B4_Lavabo": [["lavabo della cella (bordo)", "fronte", 0.85]],
	"B4-bagno-cella|B4_WC": [["wc (seduta)", "piano@0,0.2", 0.42]],
	"B5-arredo-isolamento|B5_Branda": [["branda dell'isolamento", "piano", 0.45]],
	"B5-arredo-isolamento|B5_Tavolo": [["tavolino dell'isolamento", "piano", 0.75]],
	"B6-tavolo-sala-comune|B6_TavoloSgabelli": [["tavolo della sala comune", "piano", 0.75], ["sgabello della sala comune", "piano@0.55,0.75", 0.45]],
	"B7-box-agenti|B7_Bancone": [["bancone del box agenti (piano di lavoro)", "piano", 0.75]],
	"B7-box-agenti|B7_Sedia": [["sedia del box agenti (seduta)", "piano", 0.47]],
	"B8-docce|B8_Doccia": [["soffione della doccia", "cima", 2.10]],
	"B8-docce|B8_Panca": [["panca delle docce", "piano", 0.45]],
	"B9-carrello-biancheria|B9_Carrello": [["carrello della biancheria (bordo)", "cima", 0.95]],
	"B11-lavabi-docce|B11_Lavabo": [["lavabo delle docce (bordo)", "fronte", 0.85]],
	"B11-lavabi-docce|B11_Specchio": [["specchio (centro)", "parte:B11_Specchio", 1.55]],
	"C1-tavolo-mensa|C1_Tavolo": [["tavolo della mensa", "piano", 0.75], ["sgabello della mensa", "piano@0.55,0.72", 0.45]],
	"C2-banco-distribuzione|C2_Banco": [["banco di distribuzione", "piano@0,-0.3", 0.90]],
	"C3-cucina|C3_IsolaCottura": [["isola di cottura (piano)", "piano@-1.8,0", 0.90]],
	"C3-cucina|C3_Tavolo": [["tavolo da lavoro della cucina", "piano", 0.90]],
	"C3-cucina|C3_Lavello": [["lavello della cucina (bordo)", "fronte", 0.90]],
	"C3-cucina|C3_Forno": [["forno a colonna", "cima", 1.85]],
	"C6-dispensa|C6_Scaffale": [["scaffale della dispensa", "cima", 2.00]],
	"C5-cella-frigorifera|C5_Cella": [["cella frigorifera", "cima", 2.50]],
	"D1-banco-falegname|D1_Banco": [["banco da falegname", "piano", 0.90]],
	"D10-officina-arredi|D10_Sgabello": [["sgabello alto dell'officina", "piano", 0.70]],
	"D10-officina-arredi|D10_Sedia": [["sedia dell'officina (seduta)", "piano", 0.46]],
	"D10-officina-arredi|D10_Scrivania": [["scrivania dell'officina", "piano@0,0.15", 0.75]],
	"D10-officina-arredi|D10_Carrello": [["carrello degli attrezzi (maniglia)", "cima", 0.95]],
	"D4-tavolo-visite|D4_TavoloVisite": [["tavolo delle visite", "fronte", 0.75]],
	"D4-tavolo-visite|D4_SediaFamiliari": [["sedia dei familiari (seduta)", "piano", 0.45]],
	"D4-tavolo-visite|D4_SgabelloDetenuto": [["sgabello del detenuto", "piano", 0.45]],
	"D7-bancone-portineria|D7_Bancone": [["bancone della portineria (cima, col vetro)", "cima", 1.25]],
	"D8-sedie-attesa|D8_SedieAttesa": [["sedie d'attesa (seduta)", "piano@0.37,0.05", 0.45]],
	"E1-infermeria-letti|E1_Lettino": [["lettino dell'infermeria", "piano", 0.75]],
	"E1-infermeria-letti|E1_LettoDegenza": [["letto di degenza", "piano", 0.60]],
	"E3-biblioteca|E3_Scaffale": [["scaffale della biblioteca", "cima", 2.00]],
	"E3-biblioteca|E3_Tavolo": [["tavolo della biblioteca", "piano", 0.75]],
	"E3-biblioteca|E3_BancoPrestito": [["banco del prestito", "piano@0,0.2", 0.90]],
	"E8-spaccio-distributori|E8_DistributoreCaffe": [["distributore del caffè", "cima", 1.83]],
	"E10-scaffali-spaccio|E10_Scaffale": [["scaffale dello spaccio", "cima", 2.00]],
	"F10-postazione-ufficio|F10_Scrivania": [["scrivania d'ufficio", "piano@0,0.2", 0.75]],
	"F10-postazione-ufficio|F10_Sedia": [["sedia d'ufficio (seduta)", "piano", 0.47]],
	"F12-bagno-agenti|F12_Lavabo": [["lavabo dei bagni agenti (bordo)", "fronte", 0.85]],
	"F12-bagno-agenti|F12_WC": [["wc dei bagni agenti (seduta)", "piano@0,0.15", 0.42]],
	"F12-bagno-agenti|F12_Cabina": [["pareti della cabina wc", "cima", 2.00]],
	"F13-docce-agenti|F13_Box": [["box doccia", "cima", 2.00]],
	"F17-frigo-ristoro|F17_Frigo": [["frigorifero", "cima", 1.85]],
	"F5-spogliatoio|F5_Armadietti": [["armadietti dello spogliatoio", "cima", 1.80]],
	"F6-ristoro-agenti|F6_Tavolo": [["tavolo della sala ristoro", "piano", 0.75]],
	"F6-ristoro-agenti|F6_Divano": [["divano (seduta)", "piano@0,0.2", 0.43]],
	"F8-archivio|F8_Scaffale": [["scaffale d'archivio", "cima", 2.30]],
	"F9-ufficio-direttore|F9_Sedia": [["sedia del direttore (seduta)", "piano", 0.46]],
	"F9-ufficio-direttore|F9_TavoloRiunioni": [["tavolo riunioni", "fronte", 0.75]],
	"G3-lavanderia|G3_Lavatrice": [["lavatrice industriale (centro dell'oblò)", "parte:G3_Sportello", 0.80], ["lavatrice industriale, cima", "cima", 1.45]],
	"G3-lavanderia|G3_Essiccatoio": [["essiccatoio (centro dello sportello)", "parte:G3_SportelloEssiccatoio", 1.00]],
	"G3-lavanderia|G3_Tavolo": [["tavolo per piegare", "piano@0,0", 0.90]],
	"G4-scaffale-pulito|G4_Scaffale": [["scaffale della biancheria pulita", "cima", 2.00]],
	"G5-deposito|G5_Scaffalatura": [["scaffalatura del deposito", "cima", 2.20]],
	"G9-quadro-scambio|G9_Quadro": [["quadro di scambio (cima dell'armadio)", "cima", 2.20]],
	"I2-lettore-badge|I2_LettoreBadge": [["lettore di badge (centro)", "parte:I2_LettoreBadge", 1.20]],
	"I4-estintore-cartelli|I4_Estintore": [["estintore da 6 kg (cima, a terra)", "cima", 0.60]],
	"I4-estintore-cartelli|I4_CartelloEstintore": [["cartello dell'estintore (centro)", "parte:I4_CartelloEstintore", 1.60]],
	"I4-estintore-cartelli|I4_CartelloUscita": [["cartello d'uscita (centro)", "parte:I4_CartelloUscita", 2.30]],
	"I4-estintore-cartelli|I4_Bacheca": [["bacheca (centro)", "parte:I4_Bacheca", 1.50]],
	"I4-estintore-cartelli|I4_Cestino": [["cestino", "cima", 0.50]],
	"F3-bacheca-chiavi|F3_Bacheca": [["bacheca delle chiavi (centro)", "parte:F3_Bacheca", 1.50]],
	"I5-cartelli-via1|I5_Regolamento": [["regolamento in bacheca (centro)", "parte:I5_Regolamento", 1.50]],
	"F10-postazione-ufficio|F10_PC": [["monitor del PC (cima)", "cima", 1.20]],
	"B15-oggetti-cella|B15_TV": [["televisore a muro (centro)", "parte:B15_TV", 1.85]],
	"D3-gabbia-attrezzi|D3_Gabbia": [["porta della gabbia degli attrezzi (cima)", "parte_cima:D3_Porta", 2.10]],
	"D11-sagoma-piede-di-porco|D11_Sagoma": [["piede di porco sul pannello (centro)", "parte:D11_Sagoma", 1.50]],
}

## Le misure vere dei pezzi dell'edificio: nome → misura vera (m).
const VERI_EDIFICIO := {
	"porta: luce netta": 2.10,
	"porta: maniglia": 1.05,
	"portone: luce netta": 2.60,
	"cancello: cima del vano": 2.40,
	"inferriata della cella: luce netta": 2.10,
	"finestra della cella: davanzale": 1.20,
	"finestra della cella: cima": 2.30,
	"finestra d'ufficio: davanzale": 0.90,
	"finestra d'ufficio: cima": 2.30,
	"finestra della mensa: davanzale": 2.10,
	"grata del posto agente: davanzale": 1.00,
	"vetro blindato: davanzale": 1.00,
	"fascia colorata delle pareti": 1.20,
	"piastrelle dei bagni": 2.00,
	"altezza netta dei locali": 3.00,
	"alzata dei gradini": 0.175,
	"ringhiera del ballatoio": 1.10,
	"ringhiera delle scale": 1.00,
	"parapetto dei tetti": 1.00,
	"bocca dello scivolo (davanzale)": 0.80,
	"targhetta della cella (cima)": 2.40,
	"porta del montacarichi: luce": 2.10,
	"serranda della baia: luce": 3.00,
	"plafoniera (fondo)": 3.00,
	"ventola a pale (fondo)": 2.40,
}

## Le misure vere degli oggetti che si tengono in mano (lato più lungo).
const VERI_OGGETTI := {
	"piede_di_porco": 0.75, "lenzuola_sporche": 0.60, "fermaporta": 0.15, "chiavi_tecnico": 0.12, "lassativo": 0.10,
	"borsa_tecnico": 0.45,
}

## Le misure fuori tolleranza che si lasciano come sono, e perché (un pezzo del nome della riga → la ragione).
const ACCETTATI := {
	"larghezza della testa": "stile: teste da cartone",
	"larghezza alle spalle": "stile: corpi da cartone; in pianta larghi come una persona vera di 1,75 m",
	"altezza netta dei locali": "soffitti e solai non si toccano: un locale di 3,85 m per una persona vera (carcere vecchio)",
	"plafoniera (fondo)": "appesa al soffitto, che resta a 3,20 m",
	"ventola a pale (fondo)": "appesa al soffitto, che resta a 3,20 m",
	"fondo delle dorsali": "appese al soffitto; più basse schiaccerebbero la telecamera nei corridoi",
	"alzata dei gradini": "le scale vanno da un solaio all'altro: gradini più bassi vorrebbero scale più lunghe in pianta",
	"fermaporta (lato": "modello ingrandito apposta per vederlo in mano (34 cm)",
	"chiavi_tecnico (lato": "modello ingrandito apposta per vederlo in mano (un mazzo di 28 cm)",
	"lassativo (lato": "modello ingrandito apposta per vederlo in mano (20 cm)",
	"porta (A6-porta-blindata): maniglia": "nel modello A6 la maniglia sta a 1,17 m veri",
	"pianta:": "le piante restano 1:1: rispetto alla larghezza delle persone (vera) sono giuste",
}


## La ragione per cui una riga fuori tolleranza si accetta, o "".
static func accettato(cosa: String) -> String:
	for k in ACCETTATI:
		if cosa.contains(k):
			return ACCETTATI[k]
	return ""


## La statura media in gioco dei corpi diversi: la misura nominale del modello (senza capelli e cappelli) × fattore,
## come persona vera (× STATURA_VERA / FIGURINA, vedi sopra).
static func statura_media() -> float:
	return altezza_media() * STATURA_VERA / FIGURINA


## L'altezza media nel mondo dei corpi diversi (misura nominale del modello × fattore): quella che si vede.
static func altezza_media() -> float:
	var t := 0.0
	for n in CORPI:
		t += float(Aspetti.MISURE[n][0])
	return t / CORPI.size() * Mondo.SCALA_PERSONE


## La cima più alta nel mondo (capelli e cappelli compresi): il cuoco più alto.
static func cima_massima() -> Dictionary:
	var m := 0.0
	var chi := ""
	for n in Aspetti.MISURE:
		if float(Aspetti.MISURE[n][1]) > m:
			m = float(Aspetti.MISURE[n][1])
			chi = n
	return {"aspetto": chi, "cima": m * Mondo.SCALA_PERSONE}


## La scala delle altezze dell'ambiente, se c'è (prima delle proporzioni non c'era: 1).
static func scala_altezze() -> float:
	var c: Dictionary = (Mondo.get_script() as GDScript).get_script_constant_map()
	return float(c.get("SCALA_ALTEZZE", 1.0))


## Una riga della tabella.
static func riga(categoria: String, cosa: String, gioco: float, vero: float, s: float, chiave := "", nota := "") -> Dictionary:
	var rg := gioco / s
	var rv := vero / STATURA_VERA
	var sc := rg / rv - 1.0 if vero > 0.0 else 0.0
	return {"categoria": categoria, "cosa": cosa, "chiave": chiave, "gioco": gioco, "vero": vero, "rapporto": rg,
		"rapporto_vero": rv, "scostamento": sc, "fuori": absf(sc) > TOLLERANZA, "nota": nota}


# ------------------------------------------------------------------------------------------------ geometria

static var _triangoli := {}


## Le MeshInstance3D sotto `n` (lui compreso) che si vedono, tranne quelle il cui nome contiene una di `salta`.
static func mesh_di(n: Node, salta: Array = []) -> Array:
	var out: Array = []
	var pila: Array = [n]
	while not pila.is_empty():
		var x: Node = pila.pop_back()
		var via := false
		for s in salta:
			if String(x.name).contains(s):
				via = true
		if via:
			continue
		if x is MeshInstance3D and (x as MeshInstance3D).mesh and (x as MeshInstance3D).is_visible_in_tree():
			out.append(x)
		for c in x.get_children():
			pila.append(c)
	return out


## L'ingombro nel mondo di tutte le mesh sotto `n`.
static func ingombro(n: Node, salta: Array = []) -> AABB:
	var out := AABB()
	var primo := true
	for mi: MeshInstance3D in mesh_di(n, salta):
		var b := mi.global_transform * mi.mesh.get_aabb()
		out = b if primo else out.merge(b)
		primo = false
	return out


## Il primo triangolo (delle mesh `meshes`) che il segmento da `a` a `b` incontra: la quota del punto, o NAN.
## `piu_vicino` = true: il più vicino ad `a`; false: il più alto.
static func sonda(meshes: Array, a: Vector3, b: Vector3, piu_vicino := true) -> float:
	var migliore := NAN
	var dist := INF
	for mi: MeshInstance3D in meshes:
		if not _triangoli.has(mi.mesh):
			_triangoli[mi.mesh] = mi.mesh.generate_triangle_mesh()
		var tm: TriangleMesh = _triangoli[mi.mesh]
		if tm == null:
			continue
		var inv := mi.global_transform.affine_inverse()
		var r := tm.intersect_segment(inv * a, inv * b)
		if r.is_empty():
			continue
		var p: Vector3 = mi.global_transform * (r["position"] as Vector3)
		if piu_vicino:
			if p.distance_to(a) < dist:
				dist = p.distance_to(a)
				migliore = p.y
		elif is_nan(migliore) or p.y > migliore:
			migliore = p.y
	return migliore


## Una misura di un arredo (nodo di Arredi) con un metodo di VERI; la quota è sopra il pavimento del suo piano.
static func misura_arredo(ar: Node3D, metodo: String) -> float:
	var q0 := float(Mondo.QUOTA.get(String(ar.get_meta("piano", "pt")), 0.0))
	var box := ingombro(ar)
	var modello := ar.get_node_or_null(NodePath(String(ar.get_meta("nodo", "")))) as Node3D
	if modello == null:
		modello = ar.get_child(0) as Node3D
	var meshes := mesh_di(ar)
	if metodo == "cima":
		return box.end.y - q0
	if metodo == "largo":
		return maxf(box.size.x, box.size.z)
	if metodo.begins_with("parte:") or metodo.begins_with("parte_cima:"):
		var parte := ar.find_child(metodo.get_slice(":", 1), true, false)
		if parte == null:
			return NAN
		var b := ingombro(parte)
		return (b.end.y if metodo.begins_with("parte_cima:") else b.get_center().y) - q0
	var punto := Vector3.ZERO           # nel riferimento del modello (+Z davanti)
	var da := box.end.y + 0.05
	if metodo.begins_with("piano@"):
		var xz := metodo.substr(6).split(",")
		punto = Vector3(float(xz[0]), 0.0, float(xz[1]))
	elif metodo.begins_with("da:"):
		da = q0 + float(metodo.substr(3))
	elif metodo == "fronte":
		# il bordo davanti: 4 cm dentro la faccia più avanti del modello, al centro
		var lb := ingombro_locale(modello)
		punto = Vector3(lb.get_center().x, 0.0, lb.end.z - 0.04)
	var w := modello.global_transform * punto
	w.y = 0.0
	return sonda(meshes, Vector3(w.x, da, w.z), Vector3(w.x, q0 - 0.05, w.z), true) - q0


## L'ingombro di un modello nel suo riferimento (senza la sua scala e la sua rotazione).
static func ingombro_locale(modello: Node3D) -> AABB:
	var inv := modello.global_transform.affine_inverse()
	var out := AABB()
	var primo := true
	for mi: MeshInstance3D in mesh_di(modello):
		var b := (inv * mi.global_transform) * mi.mesh.get_aabb()
		out = b if primo else out.merge(b)
		primo = false
	return out


## La luce di una porta (aperta): la prima cosa sopra il centro del vano (modello e muro sopra), dal pavimento.
static func luce_porta(p: Porta) -> float:
	var q0 := float(Mondo.QUOTA.get(p.piano, 0.0))
	var cima := float(p.get_meta("cima", 2.18))
	var meshes := mesh_di(p, ["A3_Numero"])
	var c := p.global_position
	var h := sonda(meshes, Vector3(c.x, q0 + 0.3, c.z), Vector3(c.x, q0 + cima + 0.5, c.z), true)
	if is_nan(h):
		return cima
	return minf(h - q0, cima)


## La quota della maniglia di una porta: i vertici dell'anta che sporgono di più dalle sue facce.
static func maniglia(anta: Node3D, q0: float) -> float:
	var ys: Array = []
	for mi: MeshInstance3D in mesh_di(anta):
		var lb: AABB = mi.mesh.get_aabb()
		var cz := lb.get_center().z
		var mezza := lb.size.z * 0.5
		for s in mi.mesh.get_surface_count():
			var v: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for p in v:
				if absf(p.z - cz) > mezza * 0.7 and absf(p.x - lb.position.x) > lb.size.x * 0.5:
					ys.append((mi.global_transform * p).y - q0)
	if ys.is_empty():
		return NAN
	ys.sort()
	return ys[ys.size() / 2]


## Quante MeshInstance3D e quante mesh distinte (risorse) ci sono sotto `radice`, e quante superfici in tutto.
static func conta_mesh(radice: Node) -> Dictionary:
	var istanze := 0
	var superfici := 0
	var distinte := {}
	for mi: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		istanze += 1
		superfici += mi.mesh.get_surface_count()
		distinte[mi.mesh] = true
	return {"istanze": istanze, "distinte": distinte.size(), "superfici": superfici}
