extends Node
## Prova dello stile «plastica lucida» (ARCHITETTURA.md, «Lo stile plastica lucida»), il predefinito: tutti i materiali di
## Stile, le ombre di contatto, il velo e le sagome hanno il loro ramo; i parametri globali; le classi dei colori uguali
## fra Plastica e lo shader, nella tabella senza scontri; i softbox stanno dove una faccia piana non li vede, in nessuna
## vista né mentre la vista gira (niente facce che lampeggiano), e una forma tonda sì; opzione, buio, niente linee né
## grana. (Che nessun materiale legga lo schermo o la profondità lo controlla prova_fumetto, per tutti gli shader.)
##   strumenti/prova.sh res://test/stile/prova_plastica.tscn     (strumenti/foto.sh: anche linee e grana con lo schermo)
## Non salva le opzioni (imposta(…, false)) e alla fine le rimette com'erano.

const Plastica := preload("res://src/stile/plastica.gd")
const OPACHI := ["cartone", "cartone_sezione", "cartone_intero", "cartone_posato", "cartone_colori",
	"cartone_colori_sezione", "cartone_colori_intero", "cartone_colori_posato"]
const TRASPARENTI := ["cartone_trasparente", "cartone_trasparente_intero"]
const INCLUSO := "res://src/stile/plastica.gdshaderinc"
## Il nome della classe nello shader (PLASTICA_…) → il suo numero in Plastica.
const NOMI := {"LUCIDO": Plastica.LUCIDO, "METALLO": Plastica.METALLO, "STOFFA": Plastica.STOFFA, "CARTA": Plastica.CARTA,
	"FONDO": Plastica.FONDO, "PELLE": Plastica.PELLE, "OCCHI": Plastica.OCCHI, "TERRENO": Plastica.TERRENO, "MURO": Plastica.MURO}

var falliti := 0
var controlli := 0


func _ready() -> void:
	_esegui.call_deferred()


func _verifica(ok: bool, cosa: String) -> void:
	controlli += 1
	if not ok:
		falliti += 1
	print("%s  %s" % ["ok  " if ok else "NO  ", cosa])


func _esegui() -> void:
	var o: Node = Stile.opzioni()
	var prima := {"stile": o.valore("stile"), "linee": o.valore("linee")}

	# --- gli shader
	var senza: PackedStringArray = []
	for n in OPACHI:
		var c := _codice("res://src/stile/%s.gdshader" % n)
		if c.count("CARTONE_PLASTICA(") < 2 or c.count("CARTONE_PLASTICA_VERTICE(") < 2 or not c.contains("plastica_lampada("):
			senza.append(n)
	for n in TRASPARENTI:
		if not _codice("res://src/stile/%s.gdshader" % n).contains("if (plastica_accesa())"):
			senza.append(n)
	for f in ["res://src/stile/ombra_contatto.gdshader", "res://src/edificio/velo_stanze.gdshader", "res://src/stile/sagoma.gdshader"]:
		var c := _codice(f)
		if not (c.contains("if (plastica_accesa())") or c.contains("stile_plastica > 0.5")):
			senza.append(f.get_file())
	_verifica(senza.is_empty(), "materiali di Stile, ombre di contatto, velo e sagome hanno il ramo della plastica %s" % senza)
	var mancano: PackedStringArray = []
	for g in ["stile_plastica", "plastica_luce", "plastica_velo", "plastica_classi"]:
		if not ProjectSettings.has_setting("shader_globals/" + g):
			mancano.append(g)
	_verifica(mancano.is_empty(), "i parametri globali ci sono in project.godot %s" % mancano)
	_verifica(float((ProjectSettings.get_setting("shader_globals/stile_plastica", {}) as Dictionary).get("value", 0.0)) == 1.0
			and float((ProjectSettings.get_setting("shader_globals/stile_fumetto", {}) as Dictionary).get("value", 1.0)) == 0.0,
			"e partono dalla plastica (l'editor mostra lo stile predefinito)")

	# --- le classi dei colori
	var codice := FileAccess.get_file_as_string(INCLUSO)
	var diverse: PackedStringArray = []
	for n: String in NOMI:
		if not codice.contains("const int PLASTICA_%s = %d;" % [n, NOMI[n]]):
			diverse.append(n)
	_verifica(diverse.is_empty() and codice.contains("const float PLASTICA_POSTI = %d.0;" % Plastica.POSTI),
			"le classi e i posti della tabella sono gli stessi in Plastica e nello shader %s" % diverse)
	var ignoti: PackedStringArray = []
	var posti := {}
	var scontri: PackedStringArray = []
	var doppi: PackedStringArray = []
	for k: int in Plastica.CLASSI:
		for voce: String in Plastica.CLASSI[k]:
			if not voce.begins_with("#") and not Stile.PALETTA.has(voce):
				ignoti.append(voce)
				continue
			var c := Plastica.colore(voce, Stile.PALETTA)
			var chiave := c.r8 * 65536 + c.g8 * 256 + c.b8
			var i := chiave % Plastica.POSTI
			if posti.has(i) and posti[i][0] != chiave:
				scontri.append(voce)
			elif posti.has(i) and posti[i][1] != k:
				doppi.append(voce)
			posti[i] = [chiave, k]
	_verifica(ignoti.is_empty(), "le voci di CLASSI sono colori della palette (o #RRGGBB) %s" % ignoti)
	_verifica(scontri.is_empty() and doppi.is_empty(), "nella tabella ogni colore ha il suo posto e una classe sola %s %s" % [scontri, doppi])
	var immagine := Plastica.tabella(Stile.PALETTA).get_image()
	var sbagliati: PackedStringArray = []
	for nome: String in Stile.PALETTA:
		var c := Color(String(Stile.PALETTA[nome][0]))
		if _dalla_tabella(immagine, c) != Plastica.classe(c, Stile.PALETTA):
			sbagliati.append(nome)
	_verifica(sbagliati.is_empty(), "letta come fa lo shader, la tabella dà la classe giusta a tutti i colori della palette (%d) %s" % [Stile.PALETTA.size(), sbagliati])
	_verifica(_dalla_tabella(immagine, Color(String(Stile.PALETTA["pavimento"][0]))) == Plastica.FONDO
			and _dalla_tabella(immagine, Color(String(Stile.PALETTA["zoccolo"][0]))) == Plastica.MURO
			and _dalla_tabella(immagine, Color("#123456")) == Plastica.LUCIDO,
			"pavimenti e muri sono opachi, un colore che nessuno ha scritto è plastica lucida")

	# --- i riflessi: verso chi guarda nel riferimento dello studio (x destra, y in su, z verso chi guarda, in piano)
	var alzata := deg_to_rad(TelecameraGiocatore.ELEVAZIONE)
	var occhio := Vector3(0.0, sin(alzata), cos(alzata))
	var box := [_box(codice, "BOX_CHIAVE", 0.3), _box(codice, "BOX_DESTRA", 0.4)]
	var accese: PackedStringArray = []
	for b: Dictionary in box:
		if _softbox(b, _riflesso(Vector3.UP, occhio)) > 0.0:
			accese.append("%s: piano" % b["nome"])
		# i fianchi in piedi, girati di ogni angolo: le quattro viste e la vista che gira
		for gradi in range(-89, 90):
			var n := Vector3(sin(deg_to_rad(gradi)), 0.0, cos(deg_to_rad(gradi)))
			if _softbox(b, _riflesso(n, occhio)) > 0.0:
				accese.append("%s: fianco a %d°" % [b["nome"], gradi])
	_verifica(accese.is_empty(), "nessuna faccia piana, orizzontale o in piedi, vede i softbox: non si accende girando la vista %s" % accese)
	for b: Dictionary in box:
		# una sfera: quanta parte di quella che si vede riflette il softbox
		var dentro := 0
		var tutti := 0
		for i in 2000:
			var y := 1.0 - (i + 0.5) / 1000.0
			var a := i * 2.399963
			var n := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			if n.dot(occhio) > 0.0:
				tutti += 1
				dentro += 1 if _softbox(b, _riflesso(n, occhio)) > 0.5 else 0
		var parte := float(dentro) / tutti
		_verifica(parte > 0.002 and parte < 0.08, "una forma tonda lo vede: %s è una macchia piccola (%.1f %% della sfera)" % [b["nome"], parte * 100.0])

	# --- l'opzione, il buio
	o.imposta("stile", "cartone", false)
	var segnali := [0]
	var conta := func() -> void: segnali[0] += 1
	Stile.stile_cambiato.connect(conta)
	o.imposta("stile", "plastica", false)
	_verifica(Stile.plastica() and not Stile.fumetto() and Stile.stile() == "plastica" and segnali[0] == 1,
			"l'opzione «stile» passa alla plastica (e lo dice con stile_cambiato)")
	Stile.stile_cambiato.disconnect(conta)
	var giorno := Plastica.luce(false)
	var notte := Plastica.luce(true)
	_verifica(giorno == Vector4(1, 1, 1, 1) and notte.x < 0.3 and notte.y < 0.3 and notte.z < 0.4 and notte.z > notte.x and notte.w < 0.5,
			"al buio poca luce, fredda, e riflessi deboli")
	_verifica(Plastica.sfondo(true).get_luminance() < 0.2 and Plastica.velo(true).x < 0.2 and Plastica.velo(false).x > 0.6,
			"al buio sfondo e velo delle stanze scuri")

	# --- la telecamera: niente linee d'inchiostro né grana
	var rig := TelecameraGiocatore.new()
	add_child(rig)
	await get_tree().process_frame
	_verifica((rig.linee() == null or not rig.linee().visible) and (rig.carta() == null or not rig.carta().visible),
			"niente linee d'inchiostro né grana, anche con l'opzione «linee» accesa")
	if DisplayServer.get_name() != "headless":
		o.imposta("stile", "fumetto", false)
		_verifica(rig.linee() != null and rig.linee().visible and rig.carta().visible, "nel fumetto ci sono")
		o.imposta("stile", "plastica", false)
		_verifica(not rig.linee().visible and not rig.carta().visible, "e tornando alla plastica spariscono")
	rig.free()

	for k in prima:
		o.imposta(k, prima[k], false)
	print("\n%d controlli, %d falliti" % [controlli, falliti])
	get_tree().quit(1 if falliti > 0 else 0)


# La classe di un colore letta nella tabella come fa plastica_classe() nello shader.
func _dalla_tabella(immagine: Image, c: Color) -> int:
	var t := immagine.get_pixel((c.r8 * 65536 + c.g8 * 256 + c.b8) % Plastica.POSTI, 0)
	return t.a8 if t.r8 == c.r8 and t.g8 == c.g8 and t.b8 == c.b8 else Plastica.LUCIDO


func _riflesso(n: Vector3, occhio: Vector3) -> Vector3:
	return 2.0 * n.dot(occhio) * n - occhio


# Un softbox con i numeri dello shader (nome, nome_X, nome_Y, nome_MEZZO).
func _box(codice: String, nome: String, morbido: float) -> Dictionary:
	return {"nome": nome, "morbido": morbido, "centro": _numeri(codice, nome), "x": _numeri(codice, nome + "_X"),
		"y": _numeri(codice, nome + "_Y"), "mezzo": _numeri(codice, nome + "_MEZZO")}


func _numeri(codice: String, nome: String) -> Vector3:
	var r := RegEx.create_from_string("const vec[23] %s = vec[23]\\(([^)]*)\\);" % nome).search(codice)
	if r == null:
		_verifica(false, "nello shader c'è %s" % nome)
		return Vector3.ZERO
	var p := r.get_string(1).split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]) if p.size() > 2 else 0.0)


# plastica_softbox() dello shader.
func _softbox(b: Dictionary, r: Vector3) -> float:
	if r.dot(b["centro"]) < 0.0:
		return 0.0
	var q := Vector2(absf(r.dot(b["x"])) / b["mezzo"].x, absf(r.dot(b["y"])) / b["mezzo"].y)
	var d := Vector2(maxf(q.x - 0.7, 0.0), maxf(q.y - 0.7, 0.0)).length() / 0.3
	return smoothstep(1.0 + b["morbido"], 1.0 - b["morbido"], d)


# Il codice di uno shader con gli #include espansi (ognuno una volta).
func _codice(percorso: String, visti: Dictionary = {}) -> String:
	if visti.has(percorso):
		return ""
	visti[percorso] = true
	var fuori := ""
	for riga in FileAccess.get_file_as_string(percorso).split("\n"):
		if riga.strip_edges().begins_with("#include"):
			fuori += _codice(riga.get_slice("\"", 1), visti) + "\n"
		else:
			fuori += riga + "\n"
	return fuori
