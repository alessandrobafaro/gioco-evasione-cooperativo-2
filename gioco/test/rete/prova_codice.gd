extends SceneTree
## Prova del codice partita, della lettura degli indirizzi e dei controlli sui valori di rete. Senza rete.
## strumenti/prova.sh res://test/rete/prova_codice.gd

const CodicePartita := preload("res://src/rete/codice_partita.gd")
const ValoriRete := preload("res://src/rete/valori_rete.gd")

var _errori := 0


func _initialize() -> void:
	_codici()
	_indirizzi()
	_valori()
	if _errori == 0:
		print("prova_codice: tutto a posto")
	quit(0 if _errori == 0 else 1)


func _controlla(cond: bool, cosa: String) -> void:
	if not cond:
		_errori += 1
		printerr("FALLITO: ", cosa)


func _codici() -> void:
	_controlla(CodicePartita.PORTA_DEI_CODICI == 24565, "la porta dei codici è quella del gioco")
	var rete := root.get_node("Rete")
	_controlla(rete.PORTA == CodicePartita.PORTA_DEI_CODICI, "Rete.PORTA coincide con la porta dei codici")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var casi: Array = [["93.41.7.200", 24565], ["192.168.1.20", 24565], ["0.0.0.0", 24565], ["255.255.255.255", 24565],
		["10.0.0.1", 25000], ["127.0.0.1", 1], ["8.8.8.8", 65535], ["2001:db8::1", 24565], ["::1", 30000],
		["2a01:e0a:1f2:3c40:1234:5678:9abc:def0", 24565], ["fe80::1", 24566]]
	for i in 300:
		casi.append(["%d.%d.%d.%d" % [rng.randi_range(0, 255), rng.randi_range(0, 255), rng.randi_range(0, 255), rng.randi_range(0, 255)],
			24565 if rng.randf() < 0.5 else rng.randi_range(1, 65535)])
	for c in casi:
		var codice := CodicePartita.codifica(c[0], c[1])
		var d := CodicePartita.decodifica(codice)
		_controlla(d.ok, "decodifica di %s (%s)" % [codice, c])
		if d.ok:
			_controlla(d.indirizzo == c[0] or CodicePartita.ipv6_a_byte(d.indirizzo) == CodicePartita.ipv6_a_byte(c[0]),
				"indirizzo di ritorno %s per %s" % [d.indirizzo, c])
			_controlla(d.porta == c[1], "porta di ritorno %d per %s" % [d.porta, c])
		var semplice := codice.replace("-", "")
		var attesa := 8 if c[1] == 24565 else 11
		if ":" in c[0]:
			attesa = 27 if c[1] == 24565 else 30
		_controlla(semplice.length() == attesa, "lunghezza %d del codice %s per %s" % [semplice.length(), codice, c])
		# minuscole, spazi, O al posto di 0 e L al posto di 1
		var storpiato := codice.to_lower().replace("-", " ").replace("0", "o").replace("1", "l")
		var d2 := CodicePartita.decodifica(storpiato)
		_controlla(d2.ok and d2.porta == c[1], "codice scritto alla buona %s" % storpiato)
	print("esempio di codice: 93.41.7.200 → ", CodicePartita.codifica("93.41.7.200", 24565),
		"; 192.168.1.20:25000 → ", CodicePartita.codifica("192.168.1.20", 25000))

	# ogni errore su un simbolo solo viene scoperto
	var base := CodicePartita.codifica("93.41.7.200", 24565).replace("-", "")
	var scoperti := 0
	var provati := 0
	for i in base.length():
		for v in CodicePartita.ALFABETO:
			if v == base[i]:
				continue
			provati += 1
			var sbagliato := base.substr(0, i) + v + base.substr(i + 1)
			if not CodicePartita.decodifica(sbagliato).ok:
				scoperti += 1
	_controlla(scoperti == provati, "errori su un simbolo scoperti: %d su %d" % [scoperti, provati])
	# scambio di due simboli vicini: quasi sempre scoperto
	var scambi := 0
	var scambi_scoperti := 0
	for i in base.length() - 1:
		if base[i] == base[i + 1]:
			continue
		scambi += 1
		var s := base.substr(0, i) + base[i + 1] + base[i] + base.substr(i + 2)
		if not CodicePartita.decodifica(s).ok:
			scambi_scoperti += 1
	print("scambi di simboli vicini scoperti: %d su %d" % [scambi_scoperti, scambi])
	_controlla(scambi_scoperti >= scambi - 1, "scambi scoperti")


func _indirizzi() -> void:
	var codice := CodicePartita.codifica("93.41.7.200", 24565)
	var buoni := {
		codice: ["93.41.7.200", 24565],
		codice.to_lower(): ["93.41.7.200", 24565],
		"  192.168.1.20 ": ["192.168.1.20", 24565],
		"192.168.1.20:3000": ["192.168.1.20", 3000],
		"[::1]:3000": ["::1", 3000],
		"[2001:db8::1]": ["2001:db8::1", 24565],
		"2001:db8::1": ["2001:db8::1", 24565],
		"::ffff:10.0.0.1": ["::ffff:10.0.0.1", 24565],
		"localhost": ["localhost", 24565],
		"localhost:25001": ["localhost", 25001],
		"pc-di-anna": ["pc-di-anna", 24565],
		"evasione.example.org:4000": ["evasione.example.org", 4000],
	}
	for t in buoni:
		var r := CodicePartita.interpreta(t, 24565)
		_controlla(r.ok and r.host == buoni[t][0] and r.porta == buoni[t][1], "interpreta «%s» → %s" % [t, r])
	var cattivi := ["", "   ", "1.2.3.4:99999", "1.2.3.4:", "1.2.3.4:abc", "[::1", "[::1]x", "[zz::1]:5",
		"1:2:3", "300.1.1.1", "1.2.3.4.5", "nome con spazi",
		":5000", "ciao!", "1::2::3"]
	# un codice con un simbolo cambiato è un errore («ricontrollalo»), non un nome da cercare
	var sbagliato := codice.substr(0, 2) + ("Z" if codice[2] != "Z" else "Y") + codice.substr(3)
	cattivi.append(sbagliato)
	for t in cattivi:
		var r := CodicePartita.interpreta(t, 24565)
		_controlla(not r.ok and String(r.get("errore", "")).length() > 10, "rifiuta «%s» con un motivo: %s" % [t, r])
	var r := CodicePartita.interpreta(sbagliato, 24565)
	_controlla(not r.ok and "ricontrollalo" in String(r.errore), "un codice sbagliato dice di ricontrollarlo: %s" % r)

	_controlla(CodicePartita.byte_a_ipv6(CodicePartita.ipv6_a_byte("2001:0db8:0000:0000:0000:0000:0000:0001")) == "2001:db8::1", "forma compressa IPv6")
	_controlla(CodicePartita.byte_a_ipv6(CodicePartita.ipv6_a_byte("::")) == "::", "IPv6 tutto zero")
	_controlla(CodicePartita.byte_a_ipv6(CodicePartita.ipv6_a_byte("1:0:0:2:0:0:0:3")) == "1:0:0:2::3", "IPv6 sequenza di zeri più lunga")
	_controlla(CodicePartita.ipv4_non_pubblico("100.64.1.1") and CodicePartita.ipv4_non_pubblico("192.168.0.1")
		and CodicePartita.ipv4_non_pubblico("10.1.1.1") and CodicePartita.ipv4_non_pubblico("172.20.0.1")
		and not CodicePartita.ipv4_non_pubblico("93.41.7.200") and not CodicePartita.ipv4_non_pubblico("172.32.0.1"),
		"indirizzi non pubblici")
	_controlla(CodicePartita.ipv6_globale("2a01:e0a::1") and not CodicePartita.ipv6_globale("fe80::1")
		and not CodicePartita.ipv6_globale("fd00::1") and not CodicePartita.ipv6_globale("::1"), "IPv6 globali")


func _valori() -> void:
	_controlla(ValoriRete.semplice({"a": [1, 2.5, "x", Vector3(1, 2, 3), true, null, {"b": PackedByteArray([1, 2])}]}), "dati semplici")
	_controlla(not ValoriRete.semplice({"a": NAN}), "NaN rifiutato")
	_controlla(not ValoriRete.semplice([Vector3(INF, 0, 0)]), "vettore infinito rifiutato")
	_controlla(not ValoriRete.semplice({"x": "a".repeat(5000)}), "stringa troppo lunga rifiutata")
	var profondo: Variant = 1
	for i in 20:
		profondo = [profondo]
	_controlla(not ValoriRete.semplice(profondo), "annidamento troppo profondo rifiutato")
	var tanti := []
	tanti.resize(5000)
	_controlla(not ValoriRete.semplice(tanti, 1000), "troppi elementi rifiutati")
	var nodo := Node.new()
	_controlla(not ValoriRete.semplice({"n": nodo}), "oggetto rifiutato")
	nodo.free()
	_controlla(not ValoriRete.semplice({Vector2(1, 1): 1}), "chiave non semplice rifiutata")
	_controlla(not ValoriRete.semplice([func() -> void: pass]), "Callable rifiutato")
	_controlla(ValoriRete.pulisci_nome("  Anna\n\t  Maria  \u0007") == "Anna Maria", "nome ripulito: «%s»" % ValoriRete.pulisci_nome("  Anna\n\t  Maria  \u0007"))
	_controlla(ValoriRete.pulisci_nome("x".repeat(80)).length() == ValoriRete.MAX_NOME, "nome accorciato")
	_controlla(not ValoriRete.uguali(1, 1.0) and ValoriRete.uguali({"a": [1]}, {"a": [1]}), "uguaglianza per tipo e contenuto")
