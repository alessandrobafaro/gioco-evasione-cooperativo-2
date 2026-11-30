extends SceneTree
## Sonda (non è una prova): quanto ci mettono le persone della via 1 a fare i loro giri (in minuti di gioco, a 3 s
## per minuto). Uso: strumenti/prova.sh res://test/via1/sonda_regia.gd

var S: Node
var finiti: Array = []
var segnali: Array = []


func avanza_fino(cond: Callable, max_secondi: float) -> bool:
	var n := int(max_secondi / 0.1)
	for k in n:
		S.avanza_subito(0.1)
		if cond.call():
			return true
	return false


func _initialize() -> void:
	await process_frame
	S = root.get_node("Sim")
	S.usa_thread = false
	S.avvia(1, {"ora": "08:30"})
	S.secondi_per_minuto = 3.0
	S.attiva = false
	S.ordine_finito.connect(func(id: int, et: String) -> void: finiti.append([id, et, S.ora()]))
	S.ordine_segnale.connect(func(id: int, et: String, nome: String) -> void:
		segnali.append([id, et, nome, S.ora()])
		print("   segnale %s %s alle %s" % [et, nome, S.ora()]))
	var a5: int = S.persona_da_codice("A5")
	var t1: int = S.persona_da_codice("T1")
	var m1: int = S.persona_da_codice("M1")
	print("A5 parte da ", S.persona_id(a5))
	print("percorso A5 → corridoio: ", S.percorso("s", 15.1, 9.2, "s", 11.9, 19.4, "agente").size())
	print("percorso A5 → carrello scivolo: ", S.percorso("s", 15.1, 9.2, "s", 8.85, 10.1, "agente").size())
	S.ordina(a5, [{"vai": ["s", 8.85, 9.4], "velocita": "corsa"}, {"segnale": "al_carrello"}, {"guarda": [8.85, 11.1]}, {"posa": "guarda", "secondi": 4}], 6, "rumore")
	var t0: float = S.minuto()
	avanza_fino(func() -> bool: return finiti.size() >= 1, 200)
	print("A5 al carrello e ritorno: %.1f min (%s)" % [S.minuto() - t0, finiti])
	finiti.clear()
	t0 = S.minuto()
	S.ordina(a5, [{"vai": ["s", 11.9, 19.4], "velocita": "passo"}, {"segnale": "a_meta"}, {"guarda": 90}, {"posa": "guarda", "secondi": 8}], 6, "botola")
	avanza_fino(func() -> bool: return finiti.size() >= 1, 200)
	print("A5 a metà corridoio: %.1f min" % [S.minuto() - t0])
	# il tecnico
	finiti.clear()
	t0 = S.minuto()
	S.ordina(t1, [{"vai": "centrale.ingresso"}, {"segnale": "porta"}, {"vai": "centrale.borsa"}, {"segnale": "borsa"},
		{"vai": "centrale.caldaie"}, {"posa": "lavora_in_piedi", "secondi": 5}, {"vai": "contatori.saracinesca"}, {"segnale": "contatori"},
		{"posa": "lavora_in_piedi", "secondi": 4}, {"vai": "centrale.caldaie"}, {"segnale": "caldaie"}, {"posa": "lavora_in_piedi", "secondi": 8}], 6, "caldaie")
	avanza_fino(func() -> bool: return finiti.size() >= 1, 900)
	print("tecnico caldaie: %.1f min" % [S.minuto() - t0])
	avanza_fino(func() -> bool: return not S.persona_id(t1)["visibile"], 900)
	print("tecnico di nuovo fuori: %.1f min" % [S.minuto() - t0])
	finiti.clear()
	t0 = S.minuto()
	S.ordina(t1, [{"vai": "generatore.fuori", "velocita": "corsa"}, {"segnale": "porta"}, {"vai": "generatore.dentro"}, {"segnale": "dentro"}, {"vai": "generatore.quadro"}, {"segnale": "quadro"}], 6, "generatore")
	avanza_fino(func() -> bool: return finiti.size() >= 1, 900)
	print("tecnico al generatore: %.1f min" % [S.minuto() - t0])
	# il medico
	finiti.clear()
	t0 = S.minuto()
	S.ordina(m1, [{"vai": "infermeria.lettino"}, {"segnale": "visita"}, {"posa": "lavora_in_piedi", "secondi": 4}, {"vai": ["pt", 51.0, 20.6]}, {"segnale": "ghiaccio"},
		{"posa": "lavora_in_piedi", "secondi": 8}, {"vai": "infermeria.lettino"}, {"segnale": "tornato"}], 6, "visita")
	avanza_fino(func() -> bool: return finiti.size() >= 1, 900)
	print("medico: %.1f min" % [S.minuto() - t0])
	# un agente che porta qualcuno dalle docce all'infermeria
	var a8: int = S.persona_da_codice("A8")
	finiti.clear()
	t0 = S.minuto()
	S.ordina(a8, [{"vai": ["pt", 5.2, 3.6], "velocita": "corsa"}, {"segnale": "docce"}, {"vai": ["pt", 45.3, 14.2]}, {"segnale": "lettino"}], 6, "porta")
	avanza_fino(func() -> bool: return finiti.size() >= 1, 900)
	print("agente docce → infermeria: %.1f min" % [S.minuto() - t0])
	quit(0)
