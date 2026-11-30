extends SceneTree
## Sim.avvia chiamata più volte di fila (una volta al giorno, vedi Giornata) non deve perdere memoria: avvia la
## simulazione sei volte, la fa correre un poco ogni volta, e controlla che il motore vecchio venga liberato e che
## oggetti e memoria non crescano di giro in giro.
## Uso: strumenti/prova.sh res://test/gioco_sguardo/prova_memoria_sim.gd

func _initialize() -> void:
	await process_frame
	var S: Node = root.get_node("Sim")
	S.usa_thread = true
	var oggetti: Array[int] = []
	var memoria: Array[float] = []
	var motore_prima: WeakRef = null
	var liberati := 0
	for i in 6:
		var t0 := Time.get_ticks_msec()
		S.avvia(3)
		if motore_prima != null and motore_prima.get_ref() == null:
			liberati += 1
		S.avanza_subito(120.0)
		motore_prima = weakref(S.motore)
		oggetti.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		memoria.append(Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6)
		print("avvio %d: %d ms, oggetti %d, memoria %.2f MB" % [i, Time.get_ticks_msec() - t0, oggetti[-1], memoria[-1]])
	S.ferma()
	# un WeakRef nuovo a giro: dal secondo avvio in poi gli oggetti crescono di uno a giro
	var ok := liberati == 5 and oggetti[5] - oggetti[1] <= 10 and memoria[5] - memoria[1] < 1.0
	print("motori vecchi liberati: %d su 5; oggetti in più dal secondo al sesto avvio: %d, memoria in più: %.2f MB" % [
		liberati, oggetti[5] - oggetti[1], memoria[5] - memoria[1]])
	print("TUTTO A POSTO" if ok else "PROBLEMI: la simulazione vecchia resta in memoria a ogni avvio")
	quit(0 if ok else 1)
