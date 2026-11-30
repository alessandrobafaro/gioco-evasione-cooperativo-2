extends SceneTree
## Quanto costano N personaggi animati (60 se non si dice): strumenti/prova.sh res://test/personaggi/costo_personaggi.gd [-- N]
## Aspetti tutti diversi (fin dove bastano) e animazioni miste: metà camminano, gli altri corrono, stanno seduti,
## lavorano, parlano, strofinano. Misura a mano, fotogramma per fotogramma (1/60 s):
##   - animazioni: AnimationPlayer.advance() di tutti (campiona le tracce, sfuma, scrive le pose delle ossa);
##   - scheletri: la posa globale di tutte le ossa (serve alla pelle e agli agganci di mano() e punto_portato()).
## Senza schermo il disegno è finto: la pelle (skinning) la fa la scheda video e qui non si misura.

const ANIM := ["cammina", "cammina", "cammina", "corri", "seduto", "lavora_in_piedi", "parla", "fermo", "strofina", "guarda"]


func _initialize() -> void:
	_misura.call_deferred()


func _misura() -> void:
	var args := OS.get_cmdline_user_args()
	var quanti := int(args[0]) if args.size() > 0 else 60
	var scena: PackedScene = load("res://scene/personaggio.tscn")
	Personaggio.libreria()
	var t0 := Time.get_ticks_usec()
	var tutti: Array[Personaggio] = []
	for i in quanti:
		var p: Personaggio = scena.instantiate()
		p.imposta_aspetto(Personaggio.ASPETTI[(i * 7) % Personaggio.ASPETTI.size()])
		p.position = Vector3((i % 10) * 1.6 - 7.2, 0, (i / 10) * 1.6 - 4.0)
		root.add_child(p)
		p.imposta_animazione(ANIM[i % ANIM.size()], 0.8 + 0.4 * randf())
		tutti.append(p)
	var crea := (Time.get_ticks_usec() - t0) / 1000.0
	for i in 10:
		await process_frame
	for p in tutti:
		p.animatore().callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var giri := 600
	var t_anim := 0.0
	var t_sch := 0.0
	for g in giri:
		var a0 := Time.get_ticks_usec()
		for p in tutti:
			p.animatore().advance(1.0 / 60.0)
		var a1 := Time.get_ticks_usec()
		for p in tutti:
			p.scheletro().force_update_all_bone_transforms()
		var a2 := Time.get_ticks_usec()
		t_anim += a1 - a0
		t_sch += a2 - a1
	t0 = Time.get_ticks_usec()
	tutti[0].imposta_aspetto("M1_Rosso_Agente")
	var cambio := (Time.get_ticks_usec() - t0) / 1000.0
	var aspetti := {}
	for p in tutti:
		aspetti[p.aspetto] = true
	print("costo_personaggi: %d personaggi, %d aspetti diversi" % [quanti, aspetti.size()])
	print("  per fotogramma: animazioni %.3f ms + scheletri %.3f ms = %.3f ms (%.1f µs a personaggio)" %
		[t_anim / giri / 1000.0, t_sch / giri / 1000.0, (t_anim + t_sch) / giri / 1000.0, (t_anim + t_sch) / giri / quanti])
	print("  creazione %.0f ms in tutto (%.1f ms l'uno, con i .glb già in memoria dopo il primo); cambio d'aspetto %.1f ms" %
		[crea, crea / quanti, cambio])
	print("  memoria statica %.1f MB, nodi %d, risorse %d" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])
	quit()
