extends RefCounted
## Le regole che fanno la tabella dei permessi delle porte (dati/porte.json, voce «porte»). Le usa il generatore
## (genera_porte.gd, che riscrive la tabella) e porte.gd, per le porte che nella tabella non ci sono.
##
## Per ogni porta si guardano i due ambienti che unisce (le `stanze` di piante.json a 45 cm dal vano, dalle due parti)
## e gli accessi dei detenuti di routine.json (accessi.detenuto: vietate, porteChiuse; grateFisse):
##   1. grata fissa (la gabbia degli attrezzi, l'inferriata della portineria)          → fissa
##   2. botola                                                                        → bloccata (si sblocca dalla via)
##      sportello dello scivolo                                                       → libera
##   3. serranda (baia di carico, porte del montacarichi)                             → chiusa
##   4. da una parte un luogo vietato ai detenuti, o fuori, o una delle porteChiuse   → elettrica se è un cancello (g),
##                                                                                      chiusa (a chiave) se no
##   5. da una parte una cella                                                        → libera dalle 07:00 alle 21:00
##   6. tutto il resto (fra luoghi permessi)                                          → libera
## Poi le eccezioni scritte a mano (porte.json, «eccezioni») si sovrappongono campo per campo.

const ORARIO_CELLE := ["07:00", "21:00"]


## La voce di una porta: { tipo, stanze: [a, b], motivo, ... }.
static func ricava(id: String, tipo_porta: String, piano: String, centro: Vector2, asse_h: bool, fissa: bool,
		piante: Dictionary, routine: Dictionary) -> Dictionary:
	var lati := stanze_ai_lati(piante, piano, centro, asse_h)
	var voce := {"stanze": lati}
	var accessi: Dictionary = routine.get("accessi", {})
	var vietate: Array = accessi.get("detenuto", {}).get("vietate", {}).get(piano, [])
	if fissa:
		voce["tipo"] = "fissa"
		voce["motivo"] = "grata fissa"
		return voce
	if tipo_porta == "botola":
		voce["tipo"] = "bloccata"
		voce["npc"] = false
		voce["motivo"] = "botola: chiusa finché qualcuno non la sblocca"
		return voce
	if tipo_porta == "sportello":
		voce["tipo"] = "libera"
		voce["npc"] = false
		voce["motivo"] = "sportello dello scivolo"
		return voce
	if tipo_porta == "r":
		voce["tipo"] = "chiusa"
		voce["motivo"] = "serranda: la manovra il personale"
		return voce
	var vietato := ""
	for s: String in lati:
		if s == "" or s in vietate:
			vietato = s if s != "" else "fuori"
			break
	for pc in accessi.get("detenuto", {}).get("porteChiuse", []):
		if String(pc[0]) == piano and Vector2(float(pc[1]), float(pc[2])).distance_to(centro) < 1.0:
			vietato = String(pc[3])
	if vietato != "":
		voce["tipo"] = "elettrica" if tipo_porta == "g" else "chiusa"
		voce["motivo"] = "verso un luogo vietato ai detenuti (%s)" % vietato
		return voce
	for s: String in lati:
		if _cella(s):
			voce["tipo"] = "libera"
			voce["orario"] = ORARIO_CELLE.duplicate()
			voce["motivo"] = "cella: aperta dalle 07:00 alle 21:00"
			return voce
	voce["tipo"] = "libera"
	voce["motivo"] = "fra luoghi permessi"
	return voce


static func _cella(s: String) -> bool:
	return s.begins_with("C") and s.substr(1).is_valid_int()


## Gli ambienti ai due lati di un vano (stringa vuota: fuori dalle stanze).
static func stanze_ai_lati(piante: Dictionary, piano: String, centro: Vector2, asse_h: bool) -> Array:
	var n := Vector2(0, 1) if asse_h else Vector2(1, 0)
	return [stanza(piante, piano, centro + n * 0.45), stanza(piante, piano, centro - n * 0.45)]


## La stanza che contiene il punto (la più piccola, se più d'una), come Mondo.stanza ma senza l'autoload.
static func stanza(piante: Dictionary, piano: String, p: Vector2) -> String:
	var migliore := ""
	var area := INF
	for s in piante.get("piani", {}).get(piano, {}).get("stanze", []):
		var r: Array = s["r"]
		if p.x >= r[0] and p.x < r[2] and p.y >= r[1] and p.y < r[3]:
			var a: float = (r[2] - r[0]) * (r[3] - r[1])
			if a < area:
				area = a
				migliore = String(s["id"])
	return migliore


## La voce di una porta di Edificio: ricavata dalle regole, con sopra le eccezioni.
static func voce_porta(p: Porta, piante: Dictionary, routine: Dictionary, eccezioni: Dictionary) -> Dictionary:
	var asse_h := true
	var parti := p.id.split(":")
	if parti.size() == 2 and parti[1].is_valid_int():
		var ap: Array = piante.get("piani", {}).get(parti[0], {}).get("aperture", [])
		var i := int(parti[1])
		if i < ap.size():
			asse_h = ap[i].get("ax") == "h"
	var voce := ricava(p.id, p.tipo, p.piano, p.centro, asse_h, p.fissa, piante, routine)
	if eccezioni.has(p.id):
		var e: Dictionary = eccezioni[p.id]
		for k in e:
			voce[k] = e[k]
		voce["eccezione"] = true
	return voce
