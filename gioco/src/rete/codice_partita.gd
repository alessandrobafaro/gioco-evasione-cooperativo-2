extends RefCounted
## Codice partita: l'indirizzo e la porta di chi ospita scritti in poche lettere da dettare agli amici, e la lettura di
## quello che scrive chi entra (un codice, oppure un indirizzo IPv4, IPv6 o un nome, con o senza porta).
##
## Il codice usa l'alfabeto di Crockford: cifre e lettere senza I, L, O, U, che si confondono. Chi lo scrive può usare
## minuscole, spazi e trattini; la O vale 0, la I e la L valgono 1. L'ultimo simbolo è un controllo che scopre ogni
## errore su un simbolo solo. Lunghezze, senza trattini:
##   8   IPv4 sulla porta predefinita            es. "5W2A-0YJR"
##   11  IPv4 con un'altra porta
##   27  IPv6 sulla porta predefinita
##   30  IPv6 con un'altra porta
##   6   una stanza del tramite (tramite.gd): non è un indirizzo, vale da qualunque rete      es. "K7Q-2FM"
## Si mostra a gruppi di 4 separati da trattini (la stanza, di 3). Si usa con preload (niente class_name, così non dipende dalla cache
## delle classi globali).

const ALFABETO := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
## La porta che un codice corto (8 simboli) sottintende: è Rete.PORTA e non deve cambiare, o i codici vecchi
## porterebbero alla porta sbagliata.
const PORTA_DEI_CODICI := 24565
## simboli (compreso il controllo) → [byte dell'indirizzo, c'è la porta]
const SIMBOLI_STANZA := 6
const FORME := {8: [4, false], 11: [4, true], 27: [16, false], 30: [16, true]}


## Il codice per un indirizzo IP (v4 o v6) e una porta. "" se l'indirizzo non è un IP valido.
static func codifica(indirizzo: String, porta: int) -> String:
	var b := ipv4_a_byte(indirizzo)
	if b.is_empty():
		b = ipv6_a_byte(indirizzo)
	if b.is_empty() or porta < 1 or porta > 65535:
		return ""
	if porta != PORTA_DEI_CODICI:
		b.append((porta >> 8) & 255)
		b.append(porta & 255)
	var s := _byte_a_simboli(b)
	s.append(_controllo(s))
	var testo := ""
	for v in s:
		testo += ALFABETO[v]
	return a_gruppi(testo)


## Un codice a caso per una stanza del tramite: cinque simboli e il controllo. C'è sempre una cifra da 2 a 9, che lo
## distingue dal nome di un computer di sei lettere.
static func nuova_stanza() -> String:
	var s := PackedInt32Array()
	for x in Crypto.new().generate_random_bytes(SIMBOLI_STANZA - 1):
		s.append(x & 31)
	var c_e_cifra := false
	for v in s:
		c_e_cifra = c_e_cifra or (v >= 2 and v <= 9)
	if not c_e_cifra:
		s[s[0] % s.size()] = 2 + (s[1] & 7)
	s.append(_controllo(s))
	var testo := ""
	for v in s:
		testo += ALFABETO[v]
	return testo


## "K7Q2FM" → "K7Q-2FM"
static func stanza_a_gruppi(codice: String) -> String:
	return codice.substr(0, 3) + "-" + codice.substr(3)


## Legge il codice di una stanza: { ok, stanza } oppure { ok: false, simile, errore } come decodifica.
static func leggi_stanza(testo: String) -> Dictionary:
	var pulito := ""
	var s := PackedInt32Array()
	var c_e_cifra := false
	for c in testo.to_upper():
		if c == "-" or c == " " or c == "\t":
			continue
		if c == "O":
			c = "0"
		elif c == "I" or c == "L":
			c = "1"
		var v := ALFABETO.find(c)
		if v < 0:
			return {"ok": false, "simile": false, "errore": ""}
		c_e_cifra = c_e_cifra or (v >= 2 and v <= 9)
		s.append(v)
		pulito += c
	if s.size() != SIMBOLI_STANZA or not c_e_cifra:
		return {"ok": false, "simile": false, "errore": ""}
	var controllo := s[s.size() - 1]
	s.resize(s.size() - 1)
	if _controllo(s) != controllo:
		return {"ok": false, "simile": true,
			"errore": "Il codice non torna: ricontrollalo lettera per lettera (la O e lo 0 valgono uguale, la I e la L valgono 1)."}
	return {"ok": true, "stanza": pulito}


## Legge un codice. Restituisce { ok, indirizzo, porta } oppure { ok: false, errore }; `simile` dice se il testo è
## di sicuro un codice sbagliato (lunghezza e lettere giuste, diviso a gruppi di 4) e non, per esempio, il nome di un
## computer come "pc-di-anna".
static func decodifica(testo: String) -> Dictionary:
	var a_gruppi_di_4 := _diviso_a_gruppi(testo)
	var s := PackedInt32Array()
	for c in testo.to_upper():
		if c == "-" or c == " " or c == "\t":
			continue
		if c == "O":
			c = "0"
		elif c == "I" or c == "L":
			c = "1"
		var v := ALFABETO.find(c)
		if v < 0:
			return {"ok": false, "simile": false, "errore": "Nel codice c'è un carattere che non va: «%s»." % c}
		s.append(v)
	if not FORME.has(s.size()):
		return {"ok": false, "simile": false, "errore": "Il codice deve avere 8 o 11 lettere e cifre (o 27/30 per IPv6)."}
	var controllo := s[s.size() - 1]
	s.resize(s.size() - 1)
	if _controllo(s) != controllo:
		return {"ok": false, "simile": a_gruppi_di_4,
			"errore": "Il codice non torna: ricontrollalo lettera per lettera (la O e lo 0 valgono uguale, la I e la L valgono 1)."}
	var forma: Array = FORME[s.size() + 1]
	var nbyte: int = forma[0] + (2 if forma[1] else 0)
	var b := _simboli_a_byte(s, nbyte)
	if b.is_empty():
		return {"ok": false, "simile": a_gruppi_di_4, "errore": "Il codice non torna: ricontrollalo lettera per lettera."}
	var porta := PORTA_DEI_CODICI
	if forma[1]:
		porta = (b[nbyte - 2] << 8) | b[nbyte - 1]
		b.resize(nbyte - 2)
	if porta < 1:
		return {"ok": false, "simile": a_gruppi_di_4, "errore": "Il codice non torna: ricontrollalo lettera per lettera."}
	var indirizzo := byte_a_ipv4(b) if b.size() == 4 else byte_a_ipv6(b)
	return {"ok": true, "indirizzo": indirizzo, "porta": porta}


## Capisce quello che ha scritto chi vuole entrare: un codice partita, "1.2.3.4", "1.2.3.4:5000", "[2001:db8::1]:5000",
## "2001:db8::1", "nome-del-pc", "nome.example.org:5000". Senza porta vale `porta_predefinita` (il codice invece dice
## sempre la sua). Restituisce { ok, host, porta, da_codice }, { ok, stanza } se è il codice di una stanza del tramite, oppure
## { ok: false, errore } con un messaggio da mostrare così com'è.
static func interpreta(testo: String, porta_predefinita: int) -> Dictionary:
	var t := testo.strip_edges()
	if t.is_empty():
		return {"ok": false, "errore": "Scrivi il codice della partita o l'indirizzo di chi ospita."}
	if t.length() > 300:
		return {"ok": false, "errore": "Il testo è troppo lungo per essere un codice o un indirizzo."}
	var host := t
	var porta := porta_predefinita
	var testo_porta := ""
	if t.begins_with("["):
		var chiusa := t.find("]")
		if chiusa < 0:
			return {"ok": false, "errore": "Manca la parentesi quadra di chiusura dopo l'indirizzo IPv6."}
		host = t.substr(1, chiusa - 1)
		var resto := t.substr(chiusa + 1)
		if resto.begins_with(":"):
			testo_porta = resto.substr(1)
		elif not resto.is_empty():
			return {"ok": false, "errore": "Dopo «]» può venire solo «:» e la porta."}
		if ipv6_a_byte(host).size() != 16 or not host.is_valid_ip_address():
			return {"ok": false, "errore": "«%s» non è un indirizzo IPv6 valido." % host}
	elif t.count(":") >= 2:
		# IPv6 senza porta (con la porta va scritto fra parentesi quadre)
		if ipv6_a_byte(t).size() != 16 or not t.is_valid_ip_address():
			return {"ok": false, "errore": "«%s» non è un indirizzo IPv6 valido. Con la porta si scrive [indirizzo]:porta." % t}
	elif t.count(":") == 1:
		var parti := t.split(":")
		host = parti[0].strip_edges()
		testo_porta = parti[1]
	elif not "." in t:
		# niente punti né due punti: un codice, oppure il nome di un computer di casa ("localhost", "pc-di-anna")
		var st := leggi_stanza(t)
		if st.ok:
			return {"ok": true, "stanza": st.stanza, "host": "", "porta": porta_predefinita, "da_codice": true}
		if st.simile:
			return {"ok": false, "errore": st.errore}
		var d := decodifica(t)
		if d.ok:
			return {"ok": true, "host": d.indirizzo, "porta": d.porta, "da_codice": true}
		if d.get("simile", false):
			return {"ok": false, "errore": d.errore}
	if not testo_porta.is_empty() or t.ends_with(":"):
		testo_porta = testo_porta.strip_edges()
		if not testo_porta.is_valid_int() or int(testo_porta) < 1 or int(testo_porta) > 65535:
			return {"ok": false, "errore": "La porta dev'essere un numero fra 1 e 65535 (quella del gioco è %d)." % porta_predefinita}
		porta = int(testo_porta)
	if host.is_empty():
		return {"ok": false, "errore": "Manca l'indirizzo prima dei due punti."}
	if not host.is_valid_ip_address() and not _nome_valido(host):
		return {"ok": false, "errore": "«%s» non è né un codice partita né un indirizzo valido." % host}
	if _sembra_ipv4(host) and not host.is_valid_ip_address():
		return {"ok": false, "errore": "«%s» non è un indirizzo IPv4 valido (quattro numeri da 0 a 255)." % host}
	return {"ok": true, "host": host, "porta": porta, "da_codice": false}


## "ABCDEFGH" → "ABCD-EFGH"
static func a_gruppi(testo: String) -> String:
	var gruppi := PackedStringArray()
	var i := 0
	while i < testo.length():
		gruppi.append(testo.substr(i, 4))
		i += 4
	return "-".join(gruppi)


## Un indirizzo da mostrare con la porta: "1.2.3.4:24565", "[2001:db8::1]:24565".
static func con_porta(indirizzo: String, porta: int) -> String:
	if ":" in indirizzo:
		return "[%s]:%d" % [indirizzo, porta]
	return "%s:%d" % [indirizzo, porta]


# --- indirizzi ------------------------------------------------------------------------------------------------------

static func ipv4_a_byte(s: String) -> PackedByteArray:
	var parti := s.split(".")
	if parti.size() != 4:
		return PackedByteArray()
	var b := PackedByteArray()
	for p in parti:
		if p.is_empty() or p.length() > 3 or not p.is_valid_int() or not _solo_cifre(p):
			return PackedByteArray()
		var v := int(p)
		if v < 0 or v > 255:
			return PackedByteArray()
		b.append(v)
	return b


static func byte_a_ipv4(b: PackedByteArray) -> String:
	return "%d.%d.%d.%d" % [b[0], b[1], b[2], b[3]]


## Accetta la forma compressa con "::", lo zone id ("%eth0", scartato) e un IPv4 in coda ("::ffff:1.2.3.4").
static func ipv6_a_byte(testo: String) -> PackedByteArray:
	var s := testo.strip_edges()
	if "%" in s:
		s = s.substr(0, s.find("%"))
	if s.is_empty() or s.count("::") > 1 or s.contains(":::"):
		return PackedByteArray()
	var gruppi_testa: PackedStringArray
	var gruppi_coda: PackedStringArray
	var compressa := s.contains("::")
	if compressa:
		var due := s.split("::")
		gruppi_testa = due[0].split(":", false) if not due[0].is_empty() else PackedStringArray()
		gruppi_coda = due[1].split(":", false) if not due[1].is_empty() else PackedStringArray()
	else:
		gruppi_testa = s.split(":")
	var valori_testa: Array = _gruppi_ipv6(gruppi_testa, not compressa)
	var valori_coda: Array = _gruppi_ipv6(gruppi_coda, true)
	if valori_testa.has(-1) or valori_coda.has(-1):
		return PackedByteArray()
	var valori: Array = []
	if compressa:
		var mancanti := 8 - valori_testa.size() - valori_coda.size()
		if mancanti < 1:
			return PackedByteArray()
		valori.append_array(valori_testa)
		for i in mancanti:
			valori.append(0)
		valori.append_array(valori_coda)
	else:
		valori = valori_testa
	if valori.size() != 8:
		return PackedByteArray()
	var b := PackedByteArray()
	for v in valori:
		b.append((v >> 8) & 255)
		b.append(v & 255)
	return b


## Forma compressa (RFC 5952): minuscole, senza zeri in testa, la sequenza di zeri più lunga diventa "::".
static func byte_a_ipv6(b: PackedByteArray) -> String:
	var g: Array[int] = []
	for i in 8:
		g.append((b[i * 2] << 8) | b[i * 2 + 1])
	var migliore_inizio := -1
	var migliore_lungh := 1
	var i := 0
	while i < 8:
		if g[i] == 0:
			var j := i
			while j < 8 and g[j] == 0:
				j += 1
			if j - i > migliore_lungh:
				migliore_inizio = i
				migliore_lungh = j - i
			i = j
		else:
			i += 1
	var testo := ""
	i = 0
	while i < 8:
		if i == migliore_inizio:
			testo += "::"
			i += migliore_lungh
			continue
		if not testo.is_empty() and not testo.ends_with(":"):
			testo += ":"
		testo += "%x" % g[i]
		i += 1
	return testo


## Indirizzo IPv4 che da internet non si raggiunge: privato, locale, di loopback o del NAT condiviso dei fornitori (CGNAT).
static func ipv4_non_pubblico(ip: String) -> bool:
	var b := ipv4_a_byte(ip)
	if b.is_empty():
		return false
	return (b[0] == 10 or b[0] == 127 or b[0] == 0
		or (b[0] == 172 and b[1] >= 16 and b[1] <= 31)
		or (b[0] == 192 and b[1] == 168)
		or (b[0] == 169 and b[1] == 254)
		or (b[0] == 192 and b[1] == 0 and b[2] == 2)      # riservato agli esempi dei documenti
		or (b[0] == 100 and b[1] >= 64 and b[1] <= 127))


## Indirizzo IPv4 di una rete di casa (10/8, 172.16/12, 192.168/16).
static func ipv4_di_casa(ip: String) -> bool:
	var b := ipv4_a_byte(ip)
	if b.is_empty():
		return false
	return b[0] == 10 or (b[0] == 172 and b[1] >= 16 and b[1] <= 31) or (b[0] == 192 and b[1] == 168)


## Indirizzo IPv6 globale (2000::/3), cioè raggiungibile da internet se il firewall del router lo lascia passare.
static func ipv6_globale(ip: String) -> bool:
	var b := ipv6_a_byte(ip)
	return b.size() == 16 and (b[0] & 0xE0) == 0x20


# --- interni ---------------------------------------------------------------------------------------------------------

## I valori dei gruppi esadecimali; [-1] se uno non va.
static func _gruppi_ipv6(gruppi: PackedStringArray, ipv4_in_coda_ammesso: bool) -> Array:
	var valori: Array = []
	for k in gruppi.size():
		var gr := gruppi[k]
		if k == gruppi.size() - 1 and "." in gr and ipv4_in_coda_ammesso:
			var v4 := ipv4_a_byte(gr)
			if v4.is_empty():
				return [-1]
			valori.append((v4[0] << 8) | v4[1])
			valori.append((v4[2] << 8) | v4[3])
			continue
		if gr.is_empty() or gr.length() > 4 or not gr.is_valid_hex_number(false):
			return [-1]
		valori.append(gr.hex_to_int())
	return valori


static func _byte_a_simboli(b: PackedByteArray) -> PackedInt32Array:
	var out := PackedInt32Array()
	var acc := 0
	var nbit := 0
	for x in b:
		acc = (acc << 8) | x
		nbit += 8
		while nbit >= 5:
			nbit -= 5
			out.append((acc >> nbit) & 31)
		acc &= (1 << nbit) - 1
	if nbit > 0:
		out.append((acc << (5 - nbit)) & 31)
	return out


## L'inverso di _byte_a_simboli; vuoto se i simboli non danno esattamente `nbyte` byte con i bit avanzati a zero.
static func _simboli_a_byte(s: PackedInt32Array, nbyte: int) -> PackedByteArray:
	var out := PackedByteArray()
	var acc := 0
	var nbit := 0
	for v in s:
		acc = (acc << 5) | v
		nbit += 5
		if nbit >= 8:
			nbit -= 8
			out.append((acc >> nbit) & 255)
			acc &= (1 << nbit) - 1
	if out.size() != nbyte or acc != 0:
		return PackedByteArray()
	return out


## Somma pesata con pesi dispari modulo 32: un errore su un simbolo solo cambia sempre il risultato.
static func _controllo(s: PackedInt32Array) -> int:
	var somma := 7
	for i in s.size():
		somma += s[i] * (2 * i + 3)
	return somma % 32


## "ABCD-EFGH", "abcd efgh jk": separatori solo fra gruppi di 4 (l'ultimo può essere più corto), almeno due gruppi.
static func _diviso_a_gruppi(t: String) -> bool:
	var parti := t.strip_edges().replace("\t", " ").replace(" ", "-").split("-", false)
	if parti.size() < 2:
		return false
	for i in parti.size():
		if parti[i].length() > 4 or (i < parti.size() - 1 and parti[i].length() != 4):
			return false
	return true


static func _solo_cifre(t: String) -> bool:
	for c in t:
		if c < "0" or c > "9":
			return false
	return true


static func _sembra_ipv4(t: String) -> bool:
	for c in t:
		if c != "." and (c < "0" or c > "9"):
			return false
	return true


static func _nome_valido(t: String) -> bool:
	if t.length() > 253:
		return false
	for c in t:
		var ok := (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == "-" or c == "." or c == "_"
		if not ok:
			return false
	return not t.begins_with(".") and not t.begins_with("-")
