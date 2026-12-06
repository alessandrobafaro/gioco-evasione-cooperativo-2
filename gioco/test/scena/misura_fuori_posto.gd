extends Node
## Misura (non è una prova: stampa e basta) — quanto si viene fermati portando in giro un oggetto fuori dal suo posto,
## nella partita vera (server locale, A), con le ronde vere.
##  1. geometria: un agente di prova fermo in cortile, guardando a est; A con l'oggetto in mano a varie distanze e
##     angoli: dopo quanti secondi l'indicatore si riempie e parte il rimprovero (con il solo agente di prova).
##  2. giri a piedi con le ronde vere: A cammina (o corre) con l'oggetto per un giro fisso; per ogni giro: secondi fuori
##     dal posto dell'oggetto, secondi visto da un agente mentre era fuori posto, i fermi (chi, a che distanza, dopo
##     quanti secondi di sguardo), e dove l'oggetto l'aveva (mano o tasca).
## Uso: strumenti/prova.sh res://test/scena/misura_fuori_posto.tscn [-- --solo 1,2 --oggetto asciugamano|vassoio|piede_di_porco]

const Attrezzi := preload("res://test/via1/attrezzi.gd")
const Piedi := preload("res://test/collaudo/piedi.gd")

var att: Node
var piedi: Node
var S: Node
var O: Node
var SC: Node
var fermi: Array = []          # [t, personaggio, agente, motivo]
var _t0 := 0


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	att.interrompi_con_allarme = false
	add_child(att)
	piedi = Piedi.new(att)
	piedi.name = "Piedi"
	add_child(piedi)
	await att.apri()
	S = Gioco.sguardo
	O = Gioco.oggetti
	SC = Gioco.scena
	SC.rimproverato.connect(func(p: String, ag: int, m: String) -> void: fermi.append([Time.get_ticks_msec(), p, ag, m]))
	var a := OS.get_cmdline_user_args()
	var solo := a[a.find("--solo") + 1].split(",") if a.has("--solo") else PackedStringArray(["1", "2"])
	if "1" in solo:
		await _geometria()
	if "2" in solo:
		await _giri()
	att.veloce(1.0)
	Sim.ferma()
	get_tree().quit(0)


func _tregua_via() -> void:
	if S._stato.has("A"):
		S._stato["A"]["tregua"] = 0.0


func _svuota(p: String) -> void:
	var d: Dictionary = O.di(p)
	for id in [d["mano"]] + d["tasche"]:
		if id != "":
			O.togli(id)
	await att.reale(0.15)


## 1. Un agente di prova fermo in cortile (15, 23) girato a est; A a distanza d e angolo a con l'asciugamano in mano.
func _geometria() -> void:
	print("\n=== 1. geometria (agente di prova fermo in cortile, guarda a est; A fermo con l'asciugamano in mano) ===")
	await att.fino_alle("08:40", 10.0)
	var id: int = Sim.aggiungi_persona({"tipo": "agente", "nome": "Ag. Misura", "piano": "pt", "x": 15.0, "y": 23.0, "dir": 0.0})
	await att.finche(func() -> bool: return Sim.persona_id(id).get("visibile", false), 3.0)
	S.filtro_osservatori = func(o: Dictionary) -> bool: return int(o["id"]) == id
	print("distanza | angolo | secondi al fermo (- = mai in 4 s)")
	for ang: float in [0.0, 30.0, 50.0, 54.0, 60.0, 90.0]:
		for d: float in [2.0, 6.0, 10.0, 13.5, 15.0]:
			var x: float = 15.0 + d * cos(deg_to_rad(ang))
			var y: float = 23.0 + d * sin(deg_to_rad(ang))
			if x > 40.5 or y > 33.5:
				continue
			await _svuota("A")
			_tregua_via()
			await att.metti("A", "pt", x, y, 180.0)
			O.crea_addosso("A", "asciugamano")
			var t0 := Time.get_ticks_msec()
			var n0 := fermi.size()
			var preso: bool = await att.finche(func() -> bool: return fermi.size() > n0, 4.0)
			var s := (Time.get_ticks_msec() - t0) / 1000.0
			print("%5.1f m | %3.0f° | %s" % [d, ang, ("%.2f" % s) if preso else "-"])
			if preso:
				await att.finche(func() -> bool: return S.indicatore("A")["fase"] == "", 6.0)
	S.filtro_osservatori = Callable()
	Sim.togli_persona(id)
	await _svuota("A")


## 2. I giri con le ronde vere.
func _giri() -> void:
	var args := OS.get_cmdline_user_args()
	var solo_ogg := String(args[args.find("--oggetto") + 1]) if args.has("--oggetto") else ""
	print("\n=== 2. giri a piedi con le ronde vere ===")
	# il giro largo: dalla cella per la sala comune, il nodo ovest, il corridoio dell'Ala B, l'Ala D, l'Ala C, il nodo est
	var giro_largo := [["pt", 12.0, 6.0], ["pt", 11.8, 20.0], ["pt", 11.8, 33.0], ["pt", 25.0, 35.2], ["pt", 40.0, 35.2],
		["pt", 42.2, 24.0], ["pt", 42.2, 12.5], ["pt", 42.2, 6.0], ["pt", 25.0, 6.0]]
	# l'uso di tutti i giorni dell'asciugamano: dalla cella alle docce e ritorno
	var giro_docce := [["pt", 12.0, 6.0], ["pt", 8.0, 6.8], ["pt", 6.0, 3.0], ["pt", 8.0, 6.8], ["pt", 25.0, 6.0]]
	if solo_ogg == "" or solo_ogg == "asciugamano":
		await att.fino_alle("08:45", 10.0)
		await _giro("asciugamano in mano, giro delle docce (camminando)", "asciugamano", giro_docce, false, false)
		await _giro("asciugamano in mano, giro largo (camminando)", "asciugamano", giro_largo, false, false)
		await _giro("asciugamano in mano, giro largo (di corsa)", "asciugamano", giro_largo, true, false)
		await _giro("asciugamano in tasca, giro largo (camminando)", "asciugamano", giro_largo, false, true)
		await _giro("libro in mano, giro largo (camminando)", "libro", giro_largo, false, false)
	if solo_ogg == "" or solo_ogg == "piede_di_porco":
		await _giro("piede di porco in mano, giro largo (camminando)", "piede_di_porco", giro_largo, false, false)
	if solo_ogg == "" or solo_ogg == "vassoio":
		await att.fino_alle("12:05", 10.0)
		# dal banco della mensa per il corridoio dell'Ala B alla sala comune, e ritorno
		var giro_vassoio := [["pt", 8.0, 16.0], ["pt", 11.8, 15.0], ["pt", 11.8, 8.0], ["pt", 25.0, 6.0], ["pt", 12.0, 6.0],
			["pt", 11.8, 15.0], ["pt", 8.0, 16.0]]
		await att.controlla("A")
		await att.metti("A", "pt", 8.0, 16.0, 0.0)
		await _giro("vassoio in mano, dalla mensa alla sala comune e ritorno (camminando)", "vassoio", giro_vassoio, false, false)
		await att.metti("A", "pt", 8.0, 16.0, 0.0)
		await _giro("vassoio in mano, dalla mensa alla sala comune e ritorno (di corsa)", "vassoio", giro_vassoio, true, false)


## Un giro: A con un oggetto di quel tipo (in mano, o in tasca con una bottiglia in mano) cammina per le tappe. Si
## ricomincia da dove si è (dopo un fermo, dalla cella) e si prosegue con un oggetto nuovo.
func _giro(nome: String, tipo: String, tappe: Array, corsa: bool, tasca: bool) -> void:
	await att.controlla("A")
	await _svuota("A")
	_tregua_via()
	var dati := {"fuori": 0.0, "visto_fuori": 0.0, "fermi": [], "t": 0.0, "primo_sguardo": -1.0, "metri": 0.0}
	var n0 := fermi.size()
	var dai := func() -> void:
		O.crea_addosso("A", tipo)
		if tasca:
			O.crea_addosso("A", "bottiglia_acqua")
	dai.call()
	var t0 := Time.get_ticks_msec()
	var i := 0
	while i < tappe.size():
		var tp: Array = tappe[i]
		var fermato := {"si": false}
		var smetti := func() -> bool:
			_campione(dati, tipo)
			if fermi.size() > n0 + dati["fermi"].size():
				fermato["si"] = true
				return true
			return false
		await piedi.vai("A", String(tp[0]), float(tp[1]), float(tp[2]), corsa, smetti)
		if fermato["si"] or fermi.size() > n0 + dati["fermi"].size():
			var f: Array = fermi[n0 + dati["fermi"].size()]
			var pe: Dictionary = Sim.persona_id(int(f[2]))
			var dist: float = att.g("A").pianta().distance_to(Vector2(float(pe.get("x", 0)), float(pe.get("y", 0))))
			dati["fermi"].append("%s a %.1f m in %s (sguardo %.1f s)" % [pe.get("codice", "?"), dist, att.stanza("A"),
				(Time.get_ticks_msec() - float(dati["primo_sguardo"])) / 1000.0 if dati["primo_sguardo"] > 0 else -1.0])
			dati["primo_sguardo"] = -1.0
			await att.finche(func() -> bool: return S.indicatore("A")["fase"] == "", 8.0)
			await att.reale(0.5)
			_tregua_via()
			await _svuota("A")
			dai.call()
			continue        # riparte dalla cella verso la stessa tappa
		i += 1
	var s := (Time.get_ticks_msec() - t0) / 1000.0
	print("%s: %.0f s di giro (%s–%s), fuori posto %.0f s, visto da un agente mentre era fuori posto %.1f s, fermi %d: %s"
		% [nome, s, "", Sim.ora(), dati["fuori"], dati["visto_fuori"], dati["fermi"].size(), dati["fermi"]])
	await _svuota("A")


var _ultimo_campione := 0


func _campione(dati: Dictionary, tipo: String) -> void:
	var adesso := Time.get_ticks_msec()
	var dt := (adesso - _ultimo_campione) / 1000.0 if _ultimo_campione > 0 else 0.0
	_ultimo_campione = adesso
	if dt <= 0.0 or dt > 0.5:
		return
	var id: String = O.ha("A", tipo)
	if id == "":
		return
	var g: Giocatore = att.g("A")
	var q: Vector2 = g.pianta()
	var dove: String = String(O.scena(tipo).get("dove", "ovunque")) if not O.scena(tipo).is_empty() else String(O.definizione(tipo).get("dove", "ovunque"))
	if SC.zona_ok(dove, g.piano(), q.x, q.y):
		return
	dati["fuori"] += dt
	var agenti: Array = S.chi_vede("A").filter(func(o: Dictionary) -> bool: return o["tipo"] == "agente")
	if not agenti.is_empty():
		dati["visto_fuori"] += dt
		if dati["primo_sguardo"] < 0.0:
			dati["primo_sguardo"] = float(adesso)
	elif S.indicatore("A")["livello"] <= 0.0:
		dati["primo_sguardo"] = -1.0
