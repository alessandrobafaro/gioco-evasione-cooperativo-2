extends Node
## Misura (non è una prova: stampa e basta) — quanto si viene fermati portando in giro un oggetto fuori dal suo posto,
## nella partita vera (server locale, A), con le ronde vere.
##  1. geometria: un agente di prova fermo in cortile, guardando a est; A con l'oggetto in mano a varie distanze e
##     angoli: dopo quanti secondi l'indicatore si riempie e parte il rimprovero (con il solo agente di prova).
##  2. le ronde vere: A va avanti e indietro per il corridoio dell'Ala B (ronda A10) o dell'Ala D (ronda A11) con un
##     oggetto in mano (o in tasca): dopo quanti secondi, da chi e da quanto lontano viene fermato, e quanto un agente
##     l'aveva visto in tutto.
## Uso: strumenti/prova.sh res://test/scena/misura_fuori_posto.tscn [-- --solo 1,2 --oggetto asciugamano|vassoio|piede_di_porco]

const Attrezzi := preload("res://test/via1/attrezzi.gd")

var att: Node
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


## 2. Le ronde vere: A va avanti e indietro per un corridoio (1,3 m/s, a passi di teletrasporto: niente incastri) con
## l'oggetto, finché un agente non lo ferma o non passano `durata` secondi; si stampano i secondi al fermo, chi e da
## quanto lontano, e quanto un agente l'ha visto prima.
func _giri() -> void:
	var args := OS.get_cmdline_user_args()
	var solo_ogg := String(args[args.find("--oggetto") + 1]) if args.has("--oggetto") else ""
	print("\n=== 2. le ronde vere: A avanti e indietro per un corridoio con l'oggetto ===")
	await att.fino_alle("09:00", 10.0)
	var corr_b := ["pt", Vector2(11.8, 13.0), Vector2(11.8, 32.0)]       # la ronda dell'Ala B (A10)
	var corr_d := ["pt", Vector2(15.0, 35.2), Vector2(39.0, 35.2)]       # la ronda delle ali C e D (A11)
	var prove := [
		["asciugamano in mano, corridoio Ala B", "asciugamano", corr_b, false, 100.0],
		["vassoio in mano, corridoio Ala B", "vassoio", corr_b, false, 100.0],
		["piede di porco in mano, corridoio Ala B", "piede_di_porco", corr_b, false, 100.0],
		["libro in mano, corridoio Ala B (al suo posto: niente)", "libro", corr_b, false, 70.0],
		["lassativo in tasca, corridoio Ala B (in tasca: niente)", "lassativo", corr_b, true, 70.0],
		["asciugamano in mano, corridoio Ala D", "asciugamano", corr_d, false, 100.0],
		["piede di porco in mano, corridoio Ala D", "piede_di_porco", corr_d, false, 100.0],
	]
	for pr in prove:
		if solo_ogg != "" and pr[1] != solo_ogg:
			continue
		await _avanti_indietro(pr[0], pr[1], pr[2], pr[3], pr[4])


func _avanti_indietro(nome: String, tipo: String, tratto: Array, tasca: bool, durata: float) -> void:
	await att.controlla("A")
	await _svuota("A")
	_tregua_via()
	var piano: String = tratto[0]
	var a: Vector2 = tratto[1]
	var b: Vector2 = tratto[2]
	await att.metti("A", piano, a.x, a.y, 0.0)
	var id: String = O.crea_addosso("A", tipo)
	if tasca:
		O.scorri("A")
	var n0 := fermi.size()
	var t0 := Time.get_ticks_msec()
	var visto := 0.0
	var primo_visto := -1.0
	var s := 0.0                      # metri percorsi sul tratto (avanti e indietro)
	var lungo := a.distance_to(b)
	var ultimo := Time.get_ticks_msec()
	var g: Giocatore = att.g("A")
	while fermi.size() == n0 and (Time.get_ticks_msec() - t0) / 1000.0 < durata:
		await get_tree().physics_frame
		var adesso := Time.get_ticks_msec()
		var dt := (adesso - ultimo) / 1000.0
		ultimo = adesso
		if S.indicatore("A")["fase"] != "":
			continue
		s += 1.3 * dt
		var k := fmod(s, 2.0 * lungo)
		var verso := 1.0 if k < lungo else -1.0
		var q := a.lerp(b, k / lungo if k < lungo else 2.0 - k / lungo)
		var dir := (b - a) * verso
		g.teletrasporta(Mondo.a_mondo(piano, q.x, q.y, 0.02), Mondo.rot_y(rad_to_deg(atan2(dir.y, dir.x))))
		var agenti: Array = S.chi_vede("A").filter(func(o: Dictionary) -> bool: return o["tipo"] == "agente")
		if not agenti.is_empty():
			visto += dt
			if primo_visto < 0.0:
				primo_visto = (adesso - t0) / 1000.0
	var t := (Time.get_ticks_msec() - t0) / 1000.0
	var esito := "nessun fermo in %.0f s" % t
	if fermi.size() > n0:
		var f: Array = fermi[n0]
		var pe: Dictionary = Sim.persona_id(int(f[2]))
		var dist: float = g.pianta().distance_to(Vector2(float(pe.get("x", 0)), float(pe.get("y", 0))))
		esito = "FERMATO dopo %.1f s da %s a %.1f m («%s»)" % [t, pe.get("codice", "?"), dist, f[3]]
		await att.finche(func() -> bool: return S.indicatore("A")["fase"] == "", 8.0)
	print("%s (%s): %s; visto da un agente %.1f s in tutto (la prima volta dopo %.1f s)" % [nome, Sim.ora(), esito, visto, primo_visto])
	if O.esiste(id):
		O.togli(id)
	await _svuota("A")
