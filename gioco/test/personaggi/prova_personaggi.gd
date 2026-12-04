extends SceneTree
## Prova del modulo personaggi, senza schermo: strumenti/prova.sh res://test/personaggi/prova_personaggi.gd
## - ogni aspetto si carica, ha lo scheletro giusto (22 ossa, rotazioni di riposo identità) e la scala giusta;
## - ogni animazione di Personaggio.ANIMAZIONI c'è nella libreria, si suona e muove le ossa;
## - le velocità a terra scritte nel codice sono quelle della libreria;
## - i piedi non scivolano camminando e correndo, per un alto e un basso, un magro e un tondo;
## - fermi, i piedi stanno a terra per tutti gli aspetti;
## - il cambio d'aspetto a caldo: il modello cambia, l'animazione continua, quello che è in mano resta in mano;
## - mano() segue la mano destra;
## - le azioni singole tornano all'animazione di prima e mandano animazione_finita;
## - le risorse (libreria, mesh) sono condivise fra i personaggi.

const SCENA := "res://scene/personaggio.tscn"
const OSSA := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head",
	"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToes", "RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToes"]
## Le quote del corpo di riferimento delle animazioni (asset/blender/scheletro.py): bacino, caviglia e giuntura delle
## dita a terra (gli altri corpi le hanno in scala, Personaggio.scala()).
const BACINO := 0.4625
const CAVIGLIA := 0.13
const DITA := 0.055

var errori := 0


func _initialize() -> void:
	_prova.call_deferred()


func controlla(cond: bool, msg: String) -> void:
	if not cond:
		errori += 1
		printerr("ERRORE: ", msg)


func nuovo(aspetto: String) -> Personaggio:
	var p: Personaggio = (load(SCENA) as PackedScene).instantiate()
	p.imposta_aspetto(aspetto)
	root.add_child(p)
	p.animatore().callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return p


func osso(p: Personaggio, nome: String) -> Vector3:
	var sk := p.scheletro()
	return sk.get_bone_global_pose(sk.find_bone(nome)).origin


func _prova() -> void:
	var t0 := Time.get_ticks_msec()
	var lib := Personaggio.libreria()
	# ---- animazioni
	for n in Personaggio.ANIMAZIONI:
		controlla(lib.has_animation(n), "manca l'animazione " + n)
	for n in Personaggio.VELOCITA_A_TERRA:
		var a := lib.get_animation(n)
		controlla(a.has_meta("velocita_a_terra") and is_equal_approx(float(a.get_meta("velocita_a_terra")), Personaggio.VELOCITA_A_TERRA[n]),
			"velocità a terra di %s diversa da quella della libreria" % n)
	for n in Personaggio.AZIONI:
		controlla(lib.get_animation(n).loop_mode == Animation.LOOP_NONE, "l'azione %s non dovrebbe ripetersi" % n)
	# ---- aspetti: scheletro, scala, piedi a terra da fermi
	controlla(Personaggio.ASPETTI.size() >= 45, "pochi aspetti: %d" % Personaggio.ASPETTI.size())
	for nome in ["M4_Detenuto_10", "M5_Agente_05", "M5_Portiere", "M3_Tecnico_SenzaBorsa"]:
		controlla(nome in Personaggio.ASPETTI, "manca l'aspetto " + nome)
	var mesh_di := {}
	for nome in Personaggio.ASPETTI:
		var p := nuovo(nome)
		var sk := p.scheletro()
		controlla(sk != null and sk.get_bone_count() == OSSA.size(), "%s: scheletro con %d ossa" % [nome, sk.get_bone_count() if sk else 0])
		if sk == null:
			continue
		for o in OSSA:
			var i := sk.find_bone(o)
			controlla(i >= 0, "%s: manca l'osso %s" % [nome, o])
			if i >= 0:
				controlla(sk.get_bone_rest(i).basis.is_equal_approx(Basis.IDENTITY), "%s: l'osso %s non ha la rotazione di riposo identità" % [nome, o])
		controlla(is_equal_approx(sk.motion_scale, p.scala()), "%s: motion_scale sbagliata" % nome)
		# il bacino del riferimento (asset/blender/scheletro.py) è a 0,4625 m: gli altri in scala
		var hips_riposo := sk.get_bone_rest(0).origin.y
		controlla(absf(hips_riposo - BACINO * p.scala()) < 0.005, "%s: il bacino a riposo non è in scala (%.3f)" % [nome, hips_riposo])
		# l'altezza nel mondo è quella del modello per la statura delle persone (Mondo.SCALA_PERSONE): figurine fra
		# 1,45 e 1,72 m alla cima del cranio, fino a 2 m col cappello da cuoco
		var k := Personaggio.SCALA_PERSONE
		controlla(p.altezza() > 1.4 * k and p.altezza() < 2.05 * k, "%s: altezza strana %.2f" % [nome, p.altezza()])
		p.imposta_animazione("fermo")
		p.animatore().advance(0.0)
		var piede := minf(osso(p, "LeftFoot").y, osso(p, "RightFoot").y)
		controlla(absf(piede - CAVIGLIA * p.scala()) < 0.012, "%s: da fermo la caviglia è a %.3f invece di %.3f" % [nome, piede, CAVIGLIA * p.scala()])
		var mi: MeshInstance3D = sk.get_child(0) as MeshInstance3D
		for c in sk.get_children():
			if c is MeshInstance3D:
				mi = c
		controlla(mi != null and mi.skin != null, "%s: la mesh non ha la pelle (skin)" % nome)
		mesh_di[nome] = mi.mesh if mi else null
		p.free()
	# ---- condivisione
	var a1 := nuovo("M2_Agente")
	var a2 := nuovo("M2_Agente")
	controlla(a1.animatore().get_animation_library("") == a2.animatore().get_animation_library(""), "la libreria non è condivisa")
	controlla(_mesh(a1) == _mesh(a2) and _mesh(a1) != null, "la mesh dello stesso aspetto non è condivisa")
	a1.free()
	a2.free()
	# ---- ogni animazione si suona e muove qualcosa (su tre corporature)
	for nome in ["M1_Rosso_Propri", "M1_Azzurro_Propri", "M5_Agente_01"]:
		var p := nuovo(nome)
		var sk := p.scheletro()
		for n in Personaggio.ANIMAZIONI:
			var a := p.animatore()
			a.play(n, 0.0)
			a.advance(0.0)
			var prima := _posa(sk)
			a.advance(lib.get_animation(n).length * 0.37)
			var dopo := _posa(sk)
			controlla(prima.size() == OSSA.size(), "%s: %s non suona" % [nome, n])
			var riposo := true
			for i in sk.get_bone_count():
				if not sk.get_bone_pose_rotation(i).is_equal_approx(Quaternion.IDENTITY):
					riposo = false
			controlla(not riposo, "%s: %s lascia lo scheletro a riposo" % [nome, n])
			if n in ["fermo", "cammina", "corri", "parla", "pugno", "raccogli"]:
				controlla(prima != dopo, "%s: %s non si muove" % [nome, n])
		p.free()
	# ---- piedi che non scivolano
	for nome in ["M1_Rosso_Propri", "M1_Giallo_Propri", "M1_Azzurro_Propri", "M5_Agente_01", "M4_Detenuto_05"]:
		for n in ["cammina", "corri", "accovacciato_cammina", "spingi", "porta_in_braccio", "porta_borsa", "strofina", "corri_urgente"]:
			var r := _scivolamento(nome, n)
			print("  %-18s %-22s scala %.3f  ciclo %.2f s  scivola al massimo %.3f m/s (media %.3f)" % [nome, n, r[0], r[1], r[2], r[3]])
			# a terra il piede deve restare fermo: si tollera l'1,2 % della velocità (più 5 mm/s) in media, e 22 cm/s
			# nell'istante in cui la punta tocca terra rotolando sul tallone (erano 20 con le gambe lunghe: i passi delle
			# figurine sono più fitti, un ciclo di 0,4 s invece di uno di 0,65, e il piede rotola più in fretta)
			var v: float = Personaggio.VELOCITA_A_TERRA[n]
			controlla(r[3] < 0.012 * v + 0.005 and r[2] < 0.22, "%s: in %s i piedi scivolano (%.3f m/s in media, %.2f al massimo)" % [nome, n, r[3], r[2]])
	# ---- cambio d'aspetto a caldo, mano, azioni
	var p := nuovo("M1_Verde_Propri")
	var tenuto := Node3D.new()
	tenuto.name = "Attrezzo"
	p.mano().add_child(tenuto)
	p.imposta_animazione("cammina", 1.0)
	for i in 10:
		p.animatore().advance(0.05)
		await process_frame
	var pos_anim := p.animatore().current_animation_position
	var mano1 := p.mano().global_position
	p.imposta_aspetto("M1_Verde_Agente")
	await process_frame
	controlla(p.aspetto == "M1_Verde_Agente", "l'aspetto non è cambiato")
	controlla(p.get_node_or_null("Modello") != null and p.get_child_count() > 0, "manca il modello nuovo")
	controlla(p.animatore().current_animation == "cammina", "dopo il cambio d'aspetto non cammina più")
	controlla(absf(p.animatore().current_animation_position - pos_anim) < 0.05, "il cambio d'aspetto ha fatto ripartire l'animazione")
	controlla(is_instance_valid(tenuto) and tenuto.get_parent() == p.mano(), "l'oggetto in mano si è perso nel cambio d'aspetto")
	# mano() segue l'osso della mano destra
	var sk2 := p.scheletro()
	var bi := sk2.find_bone("RightHand")
	var attesa: Vector3 = sk2.global_transform * sk2.get_bone_global_pose(bi) * Personaggio.PRESA
	controlla(p.mano().global_position.distance_to(attesa) < 0.01, "mano() non sta sulla mano destra (%.3f m)" % p.mano().global_position.distance_to(attesa))
	for i in 6:
		p.animatore().advance(0.07)
		await process_frame
	controlla(p.mano().global_position.distance_to(mano1) > 0.01, "mano() non si muove con la mano")
	# azione singola che torna al ciclo di prima
	var finite: Array[String] = []
	p.animazione_finita.connect(func(n: String) -> void: finite.append(n))
	p.imposta_animazione("pugno")
	controlla(p.animazione == "pugno", "il pugno non parte")
	p.imposta_animazione("cammina", 1.0)       # chiesto durante l'azione: diventa quella a cui tornare
	for i in 30:
		p.animatore().advance(0.05)
		await process_frame
	controlla("pugno" in finite, "manca il segnale animazione_finita(pugno)")
	controlla(p.animazione == "cammina" and p.animatore().current_animation == "cammina", "dopo il pugno non torna a camminare (%s)" % p.animatore().current_animation)
	# velocità zero → posa ferma
	p.imposta_animazione("spingi", 0.0)
	controlla(p.animatore().current_animation == "spingi_fermo", "spingi a velocità zero non è spingi_fermo")
	p.imposta_animazione("cade")
	for i in 40:
		p.animatore().advance(0.05)
		await process_frame
	controlla(p.animazione == "a_terra" and "cade" in finite, "dopo cade non resta a terra")
	# nomi sconosciuti
	p.imposta_animazione("ballo_del_qua_qua")
	controlla(p.animazione == "fermo", "un nome sconosciuto non dà fermo")
	p.queue_free()
	print("prova_personaggi: %d aspetti, %d animazioni, %d errori, %d ms" % [Personaggio.ASPETTI.size(), Personaggio.ANIMAZIONI.size(), errori, Time.get_ticks_msec() - t0])
	quit(1 if errori else 0)


func _mesh(p: Personaggio) -> Mesh:
	for c in p.scheletro().get_children():
		if c is MeshInstance3D:
			return (c as MeshInstance3D).mesh
	return null


func _posa(sk: Skeleton3D) -> Array:
	var out := []
	for i in sk.get_bone_count():
		out.append(sk.get_bone_pose_rotation(i))
	return out


## Fa andare il personaggio alla sua velocità a terra e misura quanto si muove (nel mondo, con la statura delle
## persone) la pianta del piede mentre è appoggiata: [scala, durata del ciclo per lui, scivolamento massimo, medio] in m/s.
func _scivolamento(aspetto: String, nome: String) -> Array:
	var p := nuovo(aspetto)
	p.imposta_animazione(nome, 1.0)
	var a := p.animatore()
	a.play(nome, 0.0)
	var v: float = Personaggio.VELOCITA_A_TERRA[nome]
	# con i corpi più piccoli il ciclo è più corto (passi più fitti): il passo di campionamento si accorcia allo stesso
	# modo, così ogni ciclo ha gli stessi campioni del modello a scala 1 (con un passo fisso il primo campione a terra
	# conterebbe anche un pezzo di volo del piede, più lungo quanto più il ciclo è svelto)
	var dt := 1.0 / 240.0 * Personaggio.SCALA_PERSONE
	var t := 0.0
	var massimo := 0.0
	var somma := 0.0
	var conta := 0
	var prec := {}
	var durata := a.current_animation_length / a.speed_scale
	while t < durata * 2.0:
		a.advance(dt)
		t += dt
		for o in ["LeftToes", "RightToes"]:
			# il punto a terra sotto la pianta: è il perno quando il piede rotola sulla punta
			# la giuntura delle dita (DITA × scala da terra quando è appoggiata): da appoggiata non deve andare da nessuna
			# parte. Le ossa sono nello spazio dello scheletro; nel mondo il modello è rimpicciolito di SCALA_PERSONE (e il
			# nodo avanza di v nel mondo): si misura nel mondo, negli assi del modello
			# (l'appoggio si giudica nello spazio dello scheletro, come per il modello a scala 1)
			var qs := osso(p, o) - Vector3(0, DITA * p.scala(), 0)
			var q := qs * Personaggio.SCALA_PERSONE
			var mondo_z := q.z + v * t          # il modello guarda verso +Z e il nodo avanza di v
			if qs.y < 0.003 and prec.has(o):
				var vel := absf(mondo_z - prec[o]) / dt
				massimo = maxf(massimo, vel)
				somma += vel
				conta += 1
			prec[o] = mondo_z
	var s := p.scala()
	p.free()
	return [s, durata, massimo, somma / maxi(1, conta)]
