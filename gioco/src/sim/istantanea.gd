class_name SimIstantanea
extends RefCounted
## Codifica compatta dello stato della simulazione per la rete (Sim.istantanea / Sim.applica_istantanea).
##
## Intestazione (24 byte): "S", versione (2), numero di persone (u16), t in secondi di simulazione (f64),
## minuto di gioco (f64), secondi per minuto (f32).
## Poi le scorte che si vedono (SimOggetti.SCORTE): quante sono (u8) e un u8 ciascuna (0–255).
## Per persona 9 byte, 12 se è sulle scale, 2 in più se ha qualcosa in mano:
##   id u16 · x u16 (mm) · y u16 (mm) · direzione u8 (256 passi) · bandierine u8 · posa u8 (indice in POSE)
##   bandierine: bit 0-1 piano (s, pt, p1, t), bit 2-3 andatura, bit 4 visibile, bit 5 sulle scale, bit 6 oggetto
##   sulle scale: collegamento u8 (indice in piante.json) · avanzamento u8 (0-255) · piano di partenza (bit 0-1)
##   e di arrivo (bit 2-3).
##   oggetto: allestimento u8 (indice in SimOggetti.elenco()) · stato u8 (0-255).
## Errore massimo: mezzo millimetro di posizione, 0,7° di direzione, 0,2% della salita.

const VERSIONE := 2
const PIANI: Array[String] = ["s", "pt", "p1", "t"]
## Le pose possibili sono Personaggio.ANIMAZIONI: server e client le contano nello stesso ordine.
static var POSE: Array[String] = Personaggio.ANIMAZIONI


## stato: Array di persone come in Sim.persone (dizionari con id, piano, x, y, dir, andatura, posa, visibile e,
## se sulle scale, collegamento, progresso, piano_da, piano_a; oggetto e oggetto_stato se ha qualcosa in mano).
## collegamenti: gli id dei collegamenti, in ordine. scorte: i valori di SimOggetti.SCORTE, in ordine.
static func codifica(t: float, minuto: float, spm: float, stato: Array, collegamenti: Array, scorte: Array = []) -> PackedByteArray:
	var b := PackedByteArray()
	var testa := 25 + scorte.size()
	b.resize(testa + stato.size() * 14)
	b.encode_u8(0, 0x53)
	b.encode_u8(1, VERSIONE)
	b.encode_u16(2, stato.size())
	b.encode_double(4, t)
	b.encode_double(12, minuto)
	b.encode_float(20, spm)
	b.encode_u8(24, scorte.size())
	for i in scorte.size():
		b.encode_u8(25 + i, clampi(int(scorte[i]), 0, 255))
	var o := testa
	for p in stato:
		b.encode_u16(o, int(p["id"]) & 0xFFFF)
		b.encode_u16(o + 2, clampi(roundi(float(p["x"]) * 1000.0), 0, 65535))
		b.encode_u16(o + 4, clampi(roundi(float(p["y"]) * 1000.0), 0, 65535))
		b.encode_u8(o + 6, roundi(fposmod(float(p["dir"]), 360.0) / 360.0 * 256.0) & 0xFF)
		var piano := maxi(0, PIANI.find(p["piano"]))
		var scale: bool = p.get("collegamento", "") != ""
		var ogg := SimOggetti.indice(String(p.get("oggetto", ""))) if p.get("oggetto", "") != "" else -1
		var flag := piano | (clampi(int(p["andatura"]), 0, 3) << 2) | ((1 << 4) if p["visibile"] else 0) | ((1 << 5) if scale else 0) \
				| ((1 << 6) if ogg >= 0 else 0)
		b.encode_u8(o + 7, flag)
		b.encode_u8(o + 8, maxi(0, POSE.find(p["posa"])))
		o += 9
		if scale:
			b.encode_u8(o, maxi(0, collegamenti.find(p["collegamento"])))
			b.encode_u8(o + 1, clampi(roundi(float(p["progresso"]) * 255.0), 0, 255))
			b.encode_u8(o + 2, maxi(0, PIANI.find(p["piano_da"])) | (maxi(0, PIANI.find(p["piano_a"])) << 2))
			o += 3
		if ogg >= 0:
			b.encode_u8(o, ogg)
			b.encode_u8(o + 1, clampi(int(p.get("oggetto_stato", 0)), 0, 255))
			o += 2
	b.resize(o)
	return b


## Il contrario di codifica: { t, minuto, spm, scorte: [...], persone: [ { id, piano, x, y, dir, andatura, posa,
## visibile, collegamento, progresso, piano_da, piano_a, oggetto, oggetto_stato } ] }. {} se i byte non sono
## un'istantanea valida.
static func decodifica(b: PackedByteArray, collegamenti: Array) -> Dictionary:
	if b.size() < 25 or b.decode_u8(0) != 0x53 or b.decode_u8(1) != VERSIONE:
		return {}
	var elenco := SimOggetti.elenco()
	var n := b.decode_u16(2)
	var ns := b.decode_u8(24)
	if b.size() < 25 + ns:
		return {}
	var scorte := []
	for i in ns:
		scorte.append(b.decode_u8(25 + i))
	var out := {"t": b.decode_double(4), "minuto": b.decode_double(12), "spm": b.decode_float(20), "scorte": scorte, "persone": []}
	var o := 25 + ns
	for i in n:
		if o + 9 > b.size():
			return {}
		var flag := b.decode_u8(o + 7)
		var p := {
			"id": b.decode_u16(o), "x": b.decode_u16(o + 2) / 1000.0, "y": b.decode_u16(o + 4) / 1000.0,
			"dir": b.decode_u8(o + 6) * 360.0 / 256.0, "piano": PIANI[flag & 3], "andatura": (flag >> 2) & 3,
			"visibile": (flag & 16) != 0, "posa": POSE[mini(b.decode_u8(o + 8), POSE.size() - 1)],
			"collegamento": "", "progresso": 0.0, "piano_da": "", "piano_a": "", "oggetto": "", "oggetto_stato": 0,
		}
		o += 9
		if flag & 32:
			if o + 3 > b.size():
				return {}
			var li := b.decode_u8(o)
			p["collegamento"] = collegamenti[li] if li < collegamenti.size() else ""
			p["progresso"] = b.decode_u8(o + 1) / 255.0
			var pp := b.decode_u8(o + 2)
			p["piano_da"] = PIANI[pp & 3]
			p["piano_a"] = PIANI[(pp >> 2) & 3]
			o += 3
		if flag & 64:
			if o + 2 > b.size():
				return {}
			var oi := b.decode_u8(o)
			p["oggetto"] = elenco[oi] if oi < elenco.size() else ""
			p["oggetto_stato"] = b.decode_u8(o + 1)
			o += 2
		out["persone"].append(p)
	return out
