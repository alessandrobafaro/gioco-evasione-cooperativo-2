extends Node
## Mondo — coordinate, piani e piante. È il vocabolario comune di tutti i moduli (vedi ARCHITETTURA.md).
##
## Le piante e le routine usano coordinate di pianta: x verso est (0–54 m), y verso sud (0–44 m), più il piano
## ("s", "pt", "p1", "t"). In Godot: X = x, Z = y, Y = quota del piano. Le direzioni di pianta sono in gradi,
## 0 est, 90 sud, 180 ovest, 270 nord.

const PIANI: Array[String] = ["s", "pt", "p1", "t"]
const QUOTA := {"s": -3.5, "pt": 0.0, "p1": 3.5, "t": 7.0}   # quota del pavimento finito, in metri
const ALTEZZA_PIANO := 3.5      # da pavimento a pavimento
const ALTEZZA_MURO := 3.2       # altezza netta delle stanze; i 30 cm che restano sono il solaio
const SPESSORE_SOLAIO := 0.3
const LARGHEZZA := 54.0
const PROFONDITA := 44.0
## La statura delle persone rispetto ai modelli: TUTTI i corpi visibili (detenuti, agenti, personale e i quattro
## giocatori) sono disegnati per SCALA_PERSONE volte la misura dei loro modelli. I modelli sono figurine-giocattolo
## (testa grande, gambe corte, fra 1,45 e 1,72 m alla cima del cranio): con 0,86 il più alto col cappello (il cuoco
## Giallo, 1,99 m) passa sotto l'architrave più basso (1,77 m) come prima, e chi si siede arriva a terra con le punte.
## Ne derivano l'aspetto (Personaggio), gli oggetti in mano, i nomi sopra la testa e le misure delle prove (vedi
## ARCHITETTURA.md, «La statura delle persone»). Le velocità e le regole non cambiano.
const SCALA_PERSONE := 0.86
## La statura del corpo «di gioco», quella che conta per le regole: capsula, occhi, mani e petto del giocatore, occhi
## dei coni di vista, telecamera, botole (Giocatore.STATURA, sguardo_coni.gd, movimenti.gd): un corpo di 1,75 m per
## STATURA_GIOCO. È rimasta quella di prima delle figurine (0,82), così il gioco si gioca come prima.
const STATURA_GIOCO := 0.82
## Le altezze dell'ambiente rispetto alla misura vera: arredi, porte, cancelli, finestre, fasce delle pareti, ringhiere
## dei ballatoi e oggetti (che sono rimpiccioliti anche in larghezza) sono SCALA_ALTEZZE volte la loro misura vera.
## Le piante restano 1:1 (stanze, muri, posizioni e ingombri degli arredi, punti della simulazione), e restano vere le
## quote dei piani, dei solai, delle scale e dei soffitti. È un numero fisso (0,82 × 1,03, da prima delle figurine): per
## far stare le persone all'ambiente si cambia SCALA_PERSONE, non questo.
## Come si applica arredo per arredo: res://dati/proporzioni.json.
const SCALA_ALTEZZE := 0.8446

## La vista isometrica (la telecamera dall'alto, di sbieco) taglia muri, porte, inferriate e arredi alti a questa
## altezza sopra il pavimento del piano che si guarda, così i muri davanti non coprono le stanze. Alla stessa quota
## stanno i veli delle stanze in cui non si è (lo sbiadimento). Le persone non si tagliano.
const TAGLIO_ISOMETRICA := 1.25

# strati di collisione 3D (i nomi sono anche in project.godot)
const STRATO_MONDO := 1         # muri, pavimenti, arredi fissi
const STRATO_GIOCATORI := 2
const STRATO_PNG := 4
const STRATO_INTERAGIBILI := 8
const STRATO_OGGETTI := 16
const STRATO_VISTA := 32        # quello che blocca lo sguardo (muri pieni, porte chiuse); non vetri né sbarre
# quello che pende dai soffitti (condotti, ventole, controsoffitti…): lo vede SOLO la telecamera del giocatore, che
# così ci si tiene sotto come con i solai; niente corpi, niente simulazione, niente sguardo
const STRATO_TELECAMERA := 64

var piante: Dictionary = {}     # contenuto di res://dati/piante.json
var routine: Dictionary = {}    # contenuto di res://dati/routine.json


func _enter_tree() -> void:
	piante = _leggi("res://dati/piante.json")
	routine = _leggi("res://dati/routine.json")


func _leggi(percorso: String) -> Dictionary:
	var f := FileAccess.open(percorso, FileAccess.READ)
	if f == null:
		push_error("Mondo: non trovo %s" % percorso)
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


## Dati di pianta di un piano: muri, aperture, arredi, cerchi, zone, telecamere, stanze.
func pianta(piano: String) -> Dictionary:
	return piante.get("piani", {}).get(piano, {})


## Da coordinate di pianta a posizione nel mondo (a terra sul piano dato).
func a_mondo(piano: String, x: float, y: float, alza: float = 0.0) -> Vector3:
	return Vector3(x, float(QUOTA.get(piano, 0.0)) + alza, y)


## Da posizione nel mondo a coordinate di pianta (x, y).
func a_pianta(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## Il piano a cui appartiene una quota (i piedi di un personaggio): il più alto con pavimento non sopra la quota.
## Sul tetto basso dell'Ala B (quota 3,5) restituisce "p1": la zona "roof-lo" della pianta dice che lì si è all'aperto.
func piano_di(quota: float) -> String:
	var scelto := "s"
	for p in PIANI:
		if quota >= float(QUOTA[p]) - 0.6:
			scelto = p
	return scelto


## Direzione di pianta in gradi (0 est, 90 sud) → rotazione attorno a Y di un nodo il cui davanti è -Z.
func rot_y(gradi: float) -> float:
	return -deg_to_rad(gradi) - PI / 2.0


## L'inverso di rot_y.
func gradi_da_rot_y(r: float) -> float:
	return fposmod(rad_to_deg(-r - PI / 2.0), 360.0)


## La stanza che contiene il punto, o {} se non ce n'è. Le stanze sono { id, nome, r:[x1, y1, x2, y2] }.
## Se più stanze si sovrappongono vince la più piccola.
func stanza(piano: String, x: float, y: float) -> Dictionary:
	var migliore := {}
	var area := INF
	for s in pianta(piano).get("stanze", []):
		var r: Array = s["r"]
		if x >= r[0] and x < r[2] and y >= r[1] and y < r[3]:
			var a: float = (r[2] - r[0]) * (r[3] - r[1])
			if a < area:
				area = a
				migliore = s
	return migliore
