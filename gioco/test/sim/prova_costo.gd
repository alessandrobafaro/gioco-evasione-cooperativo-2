extends SceneTree
## Misure di costo della simulazione. Uso: strumenti/prova.sh res://test/sim/prova_costo.gd [-- giorni]
##  1. il lavoro del thread: durata di ogni passo (0,1 s di gioco) in due giornate intere del gioco (40 detenuti,
##     13 agenti, 3 civili, i visitatori), la prima con la memoria dei percorsi vuota, la seconda già piena;
##  2. il costo sul thread principale, fotogramma per fotogramma a 60 al secondo, con il thread acceso, Popolazione
##     con un Personaggio per persona e il tempo accelerato 10 volte, dalle 10:25 alle 12:10 (fine dell'ora d'aria e
##     pranzo: i momenti più pesanti); e di quanto la simulazione resta indietro rispetto al tempo vero.
## Esce sempre con 0: sono misure, i numeri vanno letti.

var S: Node
var pop: Node
var fase := 0
var ultimo := 0
var t_atteso := 0.0
var fotogrammi_sim := PackedFloat64Array()
var fotogrammi_pop := PackedFloat64Array()
var ritardi := PackedFloat64Array()
var ordini := 0
var vel := 10.0
var ora_da := "10:25"
var ora_a := "12:10"


static func riassunto(v: PackedFloat64Array) -> String:
	if v.is_empty():
		return "nessun dato"
	var o := v.duplicate()
	o.sort()
	var s := 0.0
	for x in v:
		s += x
	return "medio %.3f · mediano %.3f · 99%% %.2f · 99,9%% %.2f · massimo %.1f ms (%d campioni)" % [s / v.size(), o[o.size() / 2], o[int(o.size() * 0.99)], o[int(o.size() * 0.999)], o[o.size() - 1], v.size()]


func _initialize() -> void:
	await process_frame
	S = root.get_node("Sim")
	var giorni := 2
	var arg := OS.get_cmdline_user_args()
	if arg.size() >= 1:
		giorni = int(arg[0])
	if arg.size() >= 4:
		vel = float(arg[1])
		ora_da = arg[2]
		ora_a = arg[3]
	# ---- 1. il passo, giornate intere
	S.usa_thread = false
	S.avvia(3)
	S.attiva = false
	var M: SimMotore = S.motore
	var G := M.G
	print("persone: %d (detenuti %d, agenti %d, civili %d)" % [M.agenti.size(), M.agenti.filter(func(a): return a.tipo == "detenuto").size(), M.agenti.filter(func(a): return a.tipo == "agente").size(), M.agenti.filter(func(a): return a.tipo == "civile").size()])
	for g in giorni:
		var tempi := PackedFloat64Array()
		var a0 := G.n_astar
		var e0 := G.n_espansi
		var c0 := G.n_cache
		var peggiori := []
		for k in 14400:
			var u := Time.get_ticks_usec()
			M.passo(0.1)
			var ms := (Time.get_ticks_usec() - u) / 1000.0
			tempi.append(ms)
			if ms > 50:
				peggiori.append([ms, M.ora()])
		peggiori.sort_custom(func(x, y): return x[0] > y[0])
		print("giorno %d, passo della simulazione: %s" % [g + 1, riassunto(tempi)])
		print("   A*: %d ricerche, %d celle espanse (%.0f a ricerca), %d percorsi dalla memoria; passi oltre 50 ms: %d %s" % [G.n_astar - a0, G.n_espansi - e0, float(G.n_espansi - e0) / maxi(1, G.n_astar - a0), G.n_cache - c0, peggiori.size(), peggiori.slice(0, 5).map(func(x): return "%.0f ms alle %s" % [x[0], x[1]])])
		var somma := 0.0
		for x in tempi:
			somma += x
		print("   in media %.3f ms di thread per fotogramma a 60 fps (un passo ogni 6 fotogrammi)" % (somma / tempi.size() / 6.0))
	# ---- 2. thread principale
	S.usa_thread = true
	S.avvia(3, {"ora": ora_da})
	S.velocita = vel
	pop = load("res://scene/popolazione.tscn").instantiate()
	root.add_child(pop)
	S.set_physics_process(false)
	pop.set_process(false)
	t_atteso = S.tempo()
	ultimo = Time.get_ticks_usec()
	fase = 2


func _process(_delta: float) -> bool:
	if fase != 2:
		return false
	var ora := Time.get_ticks_usec()
	if ora - ultimo < 16667:
		return false
	ultimo = ora
	var u0 := Time.get_ticks_usec()
	S._physics_process(1.0 / 60.0)
	var u1 := Time.get_ticks_usec()
	pop._process(1.0 / 60.0)
	var u2 := Time.get_ticks_usec()
	fotogrammi_sim.append((u1 - u0) / 1000.0)
	fotogrammi_pop.append((u2 - u1) / 1000.0)
	t_atteso += vel / 60.0
	ritardi.append(t_atteso - S.tempo())
	# ogni tanto un ordine dalla regia, mentre il thread lavora
	if fotogrammi_sim.size() % 120 == 0:
		var id: int = S.persona_da_codice("A13")
		S.ordina(id, [{"aspetta": 1}], 5, "prova")
		ordini += 1
	if S.ora() >= ora_a:
		var tempi: PackedFloat64Array = S.tempi_passo()
		var r := ritardi.duplicate()
		r.sort()
		print("thread principale, dalle %s alle %s a velocità %.0f (%d fotogrammi):" % [ora_da, ora_a, vel, fotogrammi_sim.size()])
		print("   Sim (passi dovuti, raccolta, persone, segnali): ", riassunto(fotogrammi_sim))
		print("   Popolazione (%d corpi, interpolazione): %s" % [pop.get_child_count(), riassunto(fotogrammi_pop)])
		print("   passo sul thread: ", riassunto(tempi))
		print("   ritardo della simulazione sul tempo vero (secondi di gioco): mediano %.2f, massimo %.2f; %d ordini dati durante il lavoro" % [r[r.size() / 2], r[r.size() - 1], ordini])
		S._ferma_thread()
		return true
	return false
