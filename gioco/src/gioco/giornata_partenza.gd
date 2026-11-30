class_name GiornataPartenza
extends RefCounted
## Dove cominciano la giornata i quattro personaggi: nella sala comune, davanti alla loro cella (la zona `zone-you`
## di piante.json, piano terra), in fila dalla porta verso il centro della sala e girati lungo la sala (verso ovest,
## dove cominciano le strade di tutti e quattro: Ala B, docce, officina, scala del sotterraneo). Così la telecamera,
## che parte alle spalle del personaggio, ha tutta la sala davanti invece del muro della cella.
## Lo usano Giornata (ogni mattina) e giocatori_rete.gd (dove nascono i giocatori).

const DALLA_PORTA := 0.9      # metri fra la porta della cella e il primo (A)
const FRA_LORO := 0.75        # metri fra un personaggio e l'altro, verso il centro della sala
const PERSONAGGI: Array[String] = ["A", "B", "C", "D"]


## Per A, B, C, D: { posizione: Vector3, rotazione: float (rotation.y di un nodo col davanti a −Z), piano, x, y, dir
## (gradi di pianta) }.
static func punti() -> Array[Dictionary]:
	var pianta: Dictionary = Mondo.pianta("pt")
	var cella: Array = []
	for z in pianta.get("zone", []):
		if z.size() >= 5 and z[4] == "zone-you":
			cella = z
			break
	var porta := Vector2(25.25, 3.8)      # di riserva, se mancano i dati: la porta della cella C4
	var fuori := Vector2(0, 1)            # dalla cella verso la sala comune
	if not cella.is_empty():
		var x: float = cella[0]
		var y: float = cella[1]
		var w: float = cella[2]
		var h: float = cella[3]
		var centro := Vector2(x + w / 2.0, y + h / 2.0)
		porta = centro
		for a in pianta.get("aperture", []):
			if not ["d", "bd", "g", "o"].has(a.get("k", "")):
				continue
			var c: float = a.c
			if a.ax == "h" and (absf(c - y) < 0.3 or absf(c - (y + h)) < 0.3) and a.a >= x - 0.1 and a.b <= x + w + 0.1:
				porta = Vector2((a.a + a.b) / 2.0, c)
				fuori = Vector2(0, signf(c - centro.y))
				break
			if a.ax == "v" and (absf(c - x) < 0.3 or absf(c - (x + w)) < 0.3) and a.a >= y - 0.1 and a.b <= y + h + 0.1:
				porta = Vector2(c, (a.a + a.b) / 2.0)
				fuori = Vector2(signf(c - centro.x), 0)
				break
	# lungo il muro della cella, verso ovest (o verso nord se il muro è verticale)
	var verso := Vector2(-absf(fuori.y), -absf(fuori.x))
	var gradi := fposmod(rad_to_deg(atan2(verso.y, verso.x)), 360.0)
	var out: Array[Dictionary] = []
	for i in PERSONAGGI.size():
		var q := porta + fuori * (DALLA_PORTA + FRA_LORO * i)
		out.append({"posizione": Mondo.a_mondo("pt", q.x, q.y, 0.05), "rotazione": Mondo.rot_y(gradi), "piano": "pt",
			"x": q.x, "y": q.y, "dir": gradi})
	return out


static func punto(personaggio: String) -> Dictionary:
	var i := PERSONAGGI.find(personaggio)
	return punti()[maxi(i, 0)]
