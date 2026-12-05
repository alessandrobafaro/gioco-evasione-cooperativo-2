extends RefCounted
## Le voci borbottate (dati/suoni.json → «voci»): quale voce ha una persona e quale verso fa per una frase.
## Funzioni pure (le prove le chiamano direttamente): stesso codice → stessa voce e stessa intonazione su tutti i
## computer e in tutte le partite (hash del codice, non il caso).


## La voce di una persona: «guardia» per gli agenti, per gli altri una delle voci, sempre la stessa per lo stesso codice.
static func voce_di(v: Dictionary, codice: String, tipo: String) -> String:
	if tipo == "agente":
		return String(v.get("guardia", "guardia"))
	var voci: Array = v.get("voci", [])
	if voci.is_empty():
		return String(v.get("guardia", "guardia"))
	return String(voci[_hash(codice) % voci.size()])


## L'intonazione della persona: 1 ± «spostamento», anche questa dal codice (due detenuti con la stessa voce non
## suonano identici).
static func intonazione_di(v: Dictionary, codice: String) -> float:
	var s := float(v.get("spostamento", 0.04))
	var u := float(_hash("intonazione:" + codice) % 1001) / 1000.0
	return 1.0 + (u * 2.0 - 1.0) * s


## Il verso per una frase (le «regole», in ordine: la prima che vale). Fra più toni possibili sceglie con l'hash della
## frase: la stessa frase fa lo stesso verso su tutti i computer.
static func tono_di(v: Dictionary, frase: String, guardia: bool) -> String:
	var t := frase.strip_edges().to_lower()
	for r: Dictionary in v.get("regole", []):
		if not _vale(r, t):
			continue
		if guardia and r.has("guardia"):
			return String(r["guardia"])
		if r.has("tono"):
			return String(r["tono"])
		var toni: Array = r.get("toni", [])
		if not toni.is_empty():
			return String(toni[_hash(t) % toni.size()])
	return "hmm"


static func _vale(r: Dictionary, t: String) -> bool:
	if r.has("inizia"):
		var ok := false
		for x in r["inizia"]:
			var p := String(x)
			# «no» vale per «No.», «No, …», «Non …», non per «Nonna» (dopo il prefisso: fine, spazio o punteggiatura)
			if t.begins_with(p) and (t.length() == p.length() or p.ends_with(" ") or p.ends_with(",") \
					or not t.substr(p.length(), 1).is_valid_identifier()):
				ok = true
				break
		if not ok:
			return false
	if r.has("finisce"):
		var ok := false
		for x in r["finisce"]:
			if t.ends_with(String(x)):
				ok = true
				break
		if not ok:
			return false
	if r.has("contiene"):
		var ok := false
		for x in r["contiene"]:
			if t.contains(String(x)):
				ok = true
				break
		if not ok:
			return false
	if r.has("corta") and t.length() > int(r["corta"]):
		return false
	if r.has("lunga") and t.length() < int(r["lunga"]):
		return false
	return true


## Un hash stabile (djb2): String.hash() può cambiare fra versioni di Godot, questo no.
static func _hash(s: String) -> int:
	var h := 5381
	for c in s.to_utf8_buffer():
		h = ((h << 5) + h + c) & 0x7FFFFFFF
	return h
