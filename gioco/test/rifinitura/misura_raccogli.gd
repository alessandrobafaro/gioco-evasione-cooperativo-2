extends SceneTree
## Quanto scende la mano nell'animazione «raccogli»: l'altezza minima da terra del polso (l'osso RightHand) e della
## punta delle dita (circa 15 cm più in là, nel verso del pugno di Personaggio.mano()), per tre corporature. Prima della correzione la mano restava
## 10–15 cm sopra il pavimento (la cinematica inversa non arrivava al bersaglio: 14 cm fuori portata).
## Uso: strumenti/prova.sh res://test/rifinitura/misura_raccogli.gd   (esce con 1 se le dita restano sopra i 5 cm)

const ASPETTI := ["M1_Rosso_Propri", "M4_Detenuto_03", "M3_Direttore"]


func _initialize() -> void:
	_misura.call_deferred()


func _misura() -> void:
	var scena: PackedScene = load("res://scene/personaggio.tscn")
	var peggiore := 0.0
	for nome in ASPETTI:
		var p: Personaggio = scena.instantiate()
		root.add_child(p)
		p.imposta_aspetto(nome)
		p.imposta_animazione("raccogli")
		var ap := p.animatore()
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var sk := p.scheletro()
		var osso := sk.find_bone("RightHand")
		var polso := INF
		var dita := INF
		var quando := 0.0
		var t := 0.0
		while t < 1.3:
			ap.advance(1.0 / 60.0)
			t += 1.0 / 60.0
			sk.force_update_all_bone_transforms()
			var m := sk.global_transform * sk.get_bone_global_pose(osso)
			# il centro del pugno (dove mano() attacca gli oggetti) sta 6,8 cm dal polso lungo il −X dell'osso, le dita
			# arrivano a circa il doppio
			var punta := m * (Personaggio.PRESA * 2.2)
			if punta.y < dita:
				dita = punta.y
				polso = m.origin.y
				quando = t
		print("%-18s scala %.2f: polso a %.3f m, punta delle dita a circa %.3f m (a %.2f s)" % [nome, p.scala(), polso, dita, quando])
		peggiore = maxf(peggiore, dita)
		p.free()
	print("raccogli: dita al più a %.3f m da terra" % peggiore)
	quit(0 if peggiore <= 0.05 else 1)
