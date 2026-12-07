extends Node
## Prova senza schermo del Giocatore e della telecamera (la vista isometrica), con input simulato, nel livello di
## prova a misura vera. I tasti di movimento sono rispetto allo schermo: le prove premono quelli giusti per come è
## girata la vista (_premi_avanti).
##   strumenti/prova.sh res://test/giocatore/prova_giocatore.tscn
## Esce con 0 se tutto va bene. Stampa una riga per ogni controllo.

const Livello := preload("res://test/giocatore/livello_prova.gd")
const SCENA := preload("res://scene/giocatore.tscn")
const AZIONI_MOTO := ["muovi_avanti", "muovi_indietro", "muovi_sinistra", "muovi_destra", "corri"]

var falliti := 0
var controlli := 0
var mondo: Node3D
var giocatori: Dictionary = {}       # "A".."D" → Giocatore
var _verso := Vector3.FORWARD        # dove porta _premi_avanti (lo mette _metti)


func _ready() -> void:
	Engine.max_fps = 60
	_esegui.call_deferred()


func _esegui() -> void:
	mondo = Node3D.new()
	mondo.name = "Mondo"
	add_child(mondo)
	Livello.new().costruisci(mondo, true)
	var cartella := Node3D.new()
	cartella.name = "Giocatori"
	mondo.add_child(cartella)
	var posti := {"A": Livello.NEL_CORRIDOIO, "B": Vector3(6.0, 0, 5.2), "C": Vector3(-5.0, 0, 5.2),
			"D": Livello.CENTRO_CELLA}
	for p in ["A", "B", "C", "D"]:
		var g: Giocatore = SCENA.instantiate()
		g.name = p
		g.personaggio = p
		g.position = posti[p]
		cartella.add_child(g)
		giocatori[p] = g
	Rete.chiedi_personaggio("A")
	await _fisica(10)

	await prova_aspetti()
	await prova_camminata()
	await prova_corsa()
	await prova_accovacciato_e_passaggio_basso()
	await prova_gradino_e_soglia()
	await prova_scale()
	await prova_rampa()
	await prova_muri()
	await prova_vista_nella_cella()
	await prova_vista_in_movimento()
	await prova_azioni()
	await prova_teletrasporto()
	await prova_cambio_personaggio()
	await prova_rete()

	print("\n%d controlli, %d falliti" % [controlli, falliti])
	get_tree().quit(1 if falliti > 0 else 0)


# ---------------------------------------------------------------- attrezzi

func _verifica(ok: bool, cosa: String) -> void:
	controlli += 1
	if not ok:
		falliti += 1
	print("%s  %s" % ["ok  " if ok else "NO  ", cosa])


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _secondi(s: float) -> void:
	await _fisica(int(round(s * Engine.physics_ticks_per_second)))


func _lascia_tutto() -> void:
	for a in AZIONI_MOTO:
		Input.action_release(a)


func _mio() -> Giocatore:
	return giocatori[Rete.mio_personaggio()]


func _rig() -> TelecameraGiocatore:
	return TelecameraGiocatore.di()


## Mette il mio giocatore in un punto, girato verso `verso` (vettore orizzontale): da qui «avanti» (_premi_avanti) va
## da quella parte.
func _metti(pos: Vector3, verso: Vector3) -> void:
	_lascia_tutto()
	var g := _mio()
	g.imposta_accovacciato(false)
	g.teletrasporta(pos, atan2(-verso.x, -verso.z))
	_verso = verso
	await _fisica(3)


## Preme i tasti di movimento che portano verso `_verso`: sono rispetto allo schermo, quindi quelli giusti per come è
## girata la vista adesso (con una levetta: la direzione; con la tastiera: una diagonale, due tasti).
func _premi_avanti() -> void:
	_premi_verso(_verso, _rig().imbardata)


func _lascia_moto() -> void:
	for a in ["muovi_avanti", "muovi_indietro", "muovi_sinistra", "muovi_destra"]:
		Input.action_release(a)


## Preme i tasti di movimento (con la loro forza, come una levetta) per andare verso `verso` con la telecamera girata
## di `imbardata`.
func _premi_verso(verso: Vector3, imbardata: float) -> void:
	var v := verso.rotated(Vector3.UP, -imbardata)
	for a in [["muovi_destra", v.x], ["muovi_sinistra", -v.x], ["muovi_indietro", v.z], ["muovi_avanti", -v.z]]:
		if a[1] > 0.01:
			Input.action_press(a[0], a[1])
		else:
			Input.action_release(a[0])


func _velocita_misurata(g: Giocatore, s: float) -> float:
	var p0 := g.global_position
	await _secondi(s)
	return (g.global_position - p0).slide(Vector3.UP).length() / s


# ---------------------------------------------------------------- prove

func prova_aspetti() -> void:
	print("\n— aspetti iniziali")
	_verifica(giocatori["A"].aspetto == "M1_Rosso_Lavorante" and giocatori["B"].aspetto == "M1_Giallo_Lavorante"
			and giocatori["C"].aspetto == "M1_Azzurro_Lavorante" and giocatori["D"].aspetto == "M1_Verde_Lavorante",
			"A rosso, B giallo, C azzurro, D verde")
	_verifica(giocatori["A"].controllato_da_me() and not giocatori["B"].controllato_da_me(), "controllo A")
	_verifica(_rig() != null and _rig().bersaglio == giocatori["A"], "la telecamera segue A")
	_verifica(giocatori["A"].telecamera() != null and giocatori["B"].telecamera() == null, "telecamera() solo per il mio")


func prova_camminata() -> void:
	print("\n— cammina")
	var g := _mio()
	await _metti(Vector3(0.0, 0, 5.2), Vector3.RIGHT)
	_premi_avanti()
	await _secondi(0.25)
	var v_presto := Vector2(g.velocity.x, g.velocity.z).length()
	await _secondi(0.5)
	var v := await _velocita_misurata(g, 1.0)
	_verifica(absf(v - 1.6) < 0.1, "velocità del passo %.2f m/s (≈ 1,6)" % v)
	_verifica(v_presto > 0.8 and v_presto < 1.65, "accelerazione morbida: %.2f m/s dopo 0,25 s" % v_presto)
	_verifica(g.davanti().dot(Vector3.RIGHT) > 0.98, "il corpo guarda dove va")
	_verifica(not g.rumoroso(), "camminare non fa rumore")
	_verifica(g.animazione == "cammina", "animazione cammina (%s)" % g.animazione)
	_lascia_moto()
	await _secondi(0.08)
	var v_frena := Vector2(g.velocity.x, g.velocity.z).length()
	await _secondi(0.5)
	_verifica(v_frena > 0.3 and v_frena < 1.5, "frenata morbida: %.2f m/s dopo 0,08 s" % v_frena)
	_verifica(g.velocity.length() < 0.01 and g.animazione == "fermo", "si ferma (animazione %s)" % g.animazione)
	# girare: A va a sinistra rispetto allo schermo (con la prima vista, che guarda a nord-est: verso nord-ovest)
	var p0 := g.global_position
	Input.action_press("muovi_sinistra")
	await _secondi(0.8)
	Input.action_release("muovi_sinistra")
	var sinistra := (-_rig().camera.global_basis.x).slide(Vector3.UP).normalized()
	var fatto := (g.global_position - p0).slide(Vector3.UP).normalized()
	_verifica(g.davanti().dot(sinistra) > 0.95 and fatto.dot(sinistra) > 0.9,
			"A: va verso la sinistra dello schermo e si gira da quella parte (%s)" % g.davanti().snapped(Vector3.ONE * 0.01))
	await _secondi(0.3)


func prova_corsa() -> void:
	print("\n— corre")
	var g := _mio()
	await _metti(Vector3(-1.5, 0, 5.2), Vector3.RIGHT)
	_premi_avanti()
	Input.action_press("corri")
	await _secondi(0.8)
	var v := await _velocita_misurata(g, 1.0)
	_verifica(absf(v - 3.2) < 0.15, "velocità di corsa %.2f m/s (≈ 3,2)" % v)
	_verifica(g.rumoroso(), "correre fa rumore")
	_verifica(g.animazione == "corri", "animazione corri (%s)" % g.animazione)
	_lascia_tutto()
	await _secondi(0.6)
	_verifica(not g.rumoroso(), "fermo non fa rumore")


func prova_accovacciato_e_passaggio_basso() -> void:
	print("\n— accovacciato e passaggio alto 1,1 m")
	var g := _mio()
	# in piedi contro il condotto: non passa
	await _metti(Vector3(-0.5, 0, 5.2), Vector3.LEFT)
	_premi_avanti()
	await _secondi(2.5)
	_lascia_moto()
	_verifica(g.global_position.x > Livello.CONDOTTO_X.y - 0.05, "in piedi non passa sotto 1,1 m (x = %.2f)" % g.global_position.x)
	# accovacciato
	Input.action_press("accovacciati")
	await _fisica(2)
	Input.action_release("accovacciati")
	await _fisica(2)
	_verifica(g.accovacciato and is_equal_approx(g.altezza_occhi(), Giocatore.OCCHI_ACCOVACCIATO), "si accovaccia")
	var forma: CollisionShape3D = g.get_node("Forma")
	var alta: float = forma.shape.get("height")
	_verifica(alta <= 1.05, "corpo basso (%.2f m)" % alta)
	_premi_avanti()
	await _secondi(0.6)
	var v := await _velocita_misurata(g, 0.8)
	_verifica(absf(v - 0.9) < 0.08, "velocità accovacciato %.2f m/s (≈ 0,9)" % v)
	_verifica(g.animazione == "accovacciato_cammina", "animazione accovacciato_cammina (%s)" % g.animazione)
	# fin sotto il condotto, poi prova ad alzarsi
	while g.global_position.x > -2.5:
		await _fisica(1)
	_lascia_moto()
	await _fisica(3)
	Input.action_press("accovacciati")
	await _fisica(2)
	Input.action_release("accovacciati")
	await _secondi(0.3)
	_verifica(g.accovacciato, "sotto il condotto non si rialza")
	_premi_avanti()
	await _secondi(1.4)
	_lascia_moto()
	await _secondi(0.2)
	_verifica(g.global_position.x < Livello.CONDOTTO_X.x - 0.3, "accovacciato passa (x = %.2f)" % g.global_position.x)
	_verifica(not g.accovacciato, "fuori dal condotto si rialza da sé (lo voleva)")
	_verifica(absf(g.altezza_occhi() - Giocatore.OCCHI) < 0.01, "di nuovo in piedi")


func prova_gradino_e_soglia() -> void:
	print("\n— gradino di 20 cm e soglia della cella")
	var g := _mio()
	await _metti(Vector3(-4.5, 0, 5.2), Vector3.LEFT)
	_premi_avanti()
	await _secondi(1.8)
	_lascia_moto()
	await _secondi(0.3)
	_verifica(g.global_position.x < Livello.GRADINO_X - 0.3 and absf(g.global_position.y - 0.2) < 0.03,
			"sale il gradino (x = %.2f, y = %.2f)" % [g.global_position.x, g.global_position.y])
	await _metti(g.global_position, Vector3.RIGHT)
	_premi_avanti()
	await _secondi(1.2)
	_lascia_moto()
	await _secondi(0.3)
	_verifica(g.global_position.x > Livello.GRADINO_X + 0.3 and absf(g.global_position.y) < 0.03,
			"lo scende (x = %.2f, y = %.2f)" % [g.global_position.x, g.global_position.y])
	# nella cella passando sulla soglia di 12 cm, nella porta da 0,9 m
	await _metti(Vector3(2.75, 0, 5.6), Vector3.FORWARD)
	_premi_avanti()
	await _secondi(2.2)
	_lascia_moto()
	await _secondi(0.2)
	_verifica(g.global_position.z < 3.4 and absf(g.global_position.y) < 0.03,
			"entra nella cella dalla porta (z = %.2f, y = %.2f)" % [g.global_position.z, g.global_position.y])
	await _metti(g.global_position, Vector3.BACK)
	_premi_avanti()
	await _secondi(2.0)
	_lascia_moto()
	_verifica(g.global_position.z > 4.4, "ed esce (z = %.2f)" % g.global_position.z)


func prova_scale() -> void:
	print("\n— scala a rampa: 20 alzate da 17,5 cm (3,5 m)")
	var g := _mio()
	await _metti(Livello.PIEDE_SCALA, Vector3.RIGHT)
	_premi_avanti()
	var t := 0.0
	var max_y := 0.0
	while t < 6.0 and g.global_position.x < 20.3:
		await _fisica(1)
		t += 1.0 / 60.0
		max_y = maxf(max_y, g.global_position.y)
	_lascia_moto()
	await _secondi(0.3)
	_verifica(g.global_position.x > 20.0 and absf(g.global_position.y - 3.5) < 0.03,
			"sale fino al ballatoio in %.1f s (x = %.2f, y = %.2f)" % [t, g.global_position.x, g.global_position.y])
	# giù
	await _metti(g.global_position, Vector3.LEFT)
	_premi_avanti()
	t = 0.0
	var salti := 0
	var y_prima := g.global_position.y
	while t < 6.0 and g.global_position.x > 13.8:
		await _fisica(1)
		t += 1.0 / 60.0
		if y_prima - g.global_position.y > 0.3:
			salti += 1
		y_prima = g.global_position.y
	_lascia_moto()
	await _secondi(0.3)
	_verifica(g.global_position.x < 14.0 and absf(g.global_position.y) < 0.03,
			"la scende in %.1f s (x = %.2f, y = %.2f)" % [t, g.global_position.x, g.global_position.y])
	_verifica(salti == 0, "scendendo resta attaccato ai gradini (%d cadute)" % salti)
	# correndo su
	await _metti(Livello.PIEDE_SCALA, Vector3.RIGHT)
	_premi_avanti()
	Input.action_press("corri")
	await _secondi(3.0)
	_lascia_tutto()
	await _secondi(0.3)
	_verifica(absf(g.global_position.y - 3.5) < 0.03, "sale anche correndo (y = %.2f)" % g.global_position.y)


func prova_rampa() -> void:
	print("\n— rampa liscia (1 m in 3 m)")
	var g := _mio()
	await _metti(Livello.PIEDE_RAMPA, Vector3.RIGHT)
	_premi_avanti()
	await _secondi(2.4)
	_lascia_moto()
	await _secondi(0.3)
	_verifica(g.global_position.x > 17.0 and absf(g.global_position.y - 1.0) < 0.03,
			"sale la rampa (x = %.2f, y = %.2f)" % [g.global_position.x, g.global_position.y])
	await _metti(g.global_position, Vector3.LEFT)
	_premi_avanti()
	await _secondi(3.0)
	_lascia_moto()
	await _secondi(0.2)
	_verifica(g.global_position.x < 14.0 and absf(g.global_position.y) < 0.03, "e la scende (y = %.2f)" % g.global_position.y)


func prova_muri() -> void:
	print("\n— non attraversa i muri, nemmeno correndo")
	var g := _mio()
	var dentro := true
	for verso in [Vector3.FORWARD, Vector3.LEFT, Vector3(1, 0, -1).normalized(), Vector3(-1, 0, 1).normalized(), Vector3.RIGHT]:
		await _metti(Livello.CENTRO_CELLA, verso)
		_premi_avanti()
		Input.action_press("corri")
		for i in 150:
			await _fisica(1)
			var p := g.global_position
			if p.x < Giocatore.RAGGIO - 0.02 or p.x > 3.5 - Giocatore.RAGGIO + 0.02 or p.z < Giocatore.RAGGIO - 0.02 or p.y < -0.05:
				dentro = false
		_lascia_tutto()
	_verifica(dentro, "correndo contro muri e angoli della cella resta dentro")
	# corridoio: correndo contro il muro sud
	await _metti(Vector3(8.0, 0, 5.2), Vector3.BACK)
	_premi_avanti()
	Input.action_press("corri")
	await _secondi(1.5)
	_lascia_tutto()
	_verifica(g.global_position.z < 6.4 - Giocatore.RAGGIO + 0.02, "e contro il muro del corridoio (z = %.3f)" % g.global_position.z)


## L'angolo della vista sopra l'orizzonte (gradi) e la sua direzione in pianta (gradi dal nord, verso est).
func _angoli_vista() -> Vector2:
	var f := -_rig().camera.global_basis.z
	return Vector2(rad_to_deg(asin(-f.y)), rad_to_deg(atan2(f.x, -f.z)))


func prova_vista_nella_cella() -> void:
	print("\n— la vista isometrica nella cella (3,5 × 3,8 m)")
	var g := _mio()
	var rig := _rig()
	var errori := []
	var posti := [Livello.CENTRO_CELLA, Vector3(0.6, 0, 3.2), Vector3(2.0, 0, 2.6), Vector3(1.3, 0, 2.0), Vector3(2.4, 0, 1.2),
			Vector3(0.35, 0, 0.35)]
	for pos in posti:
		await _metti(pos, Vector3.FORWARD)
		for q in 4:
			rig.quarto = q
			rig.salta_al_bersaglio()
			rig.aggiorna(1.0 / 60.0)
			var cam := rig.camera
			var a := _angoli_vista()
			# (la prima guarda a nord-est; ogni vista in più gira lo sguardo di 90° in senso antiorario visto da sopra)
			var voluto := wrapf(45.0 - 90.0 * q, -180.0, 180.0)
			var fuoco := g.global_position + Vector3.UP * TelecameraGiocatore.ALZA_FUOCO
			if cam.projection != Camera3D.PROJECTION_ORTHOGONAL:
				errori.append("non ortografica")
			if absf(a.x - TelecameraGiocatore.ELEVAZIONE) > 0.1 or absf(angle_difference(deg_to_rad(a.y), deg_to_rad(voluto))) > 0.002:
				errori.append("vista %d: angoli %s (voluti %.0f°, %.0f°)" % [q, a, TelecameraGiocatore.ELEVAZIONE, voluto])
			if cam.global_position.distance_to(fuoco) > 0.01 or not cam.is_position_in_frustum(fuoco):
				errori.append("vista %d da %s: il personaggio non è nel mezzo" % [q, pos])
			# la testa sopra il taglio: niente la copre (sopra il taglio non si disegna né muro né arredo)
			var taglio := rig.quota_taglio()
			if absf(taglio - Mondo.TAGLIO_ISOMETRICA) > 0.001 or g.global_position.y + g.altezza_occhi() < taglio:
				errori.append("taglio a %.2f (atteso %.2f)" % [taglio, Mondo.TAGLIO_ISOMETRICA])
	_verifica(errori.is_empty(), "in %d posti × 4 viste: ortografica, %.0f° sopra l'orizzonte e sulle diagonali, il personaggio nel mezzo, testa sopra il taglio %s" % [posti.size(), TelecameraGiocatore.ELEVAZIONE, errori.slice(0, 3)])
	rig.quarto = 0
	rig.salta_al_bersaglio()
	# sotto il taglio un muro lo può coprire: allora si vede la sagoma (materiale «intero», che scrive nello stencil,
	# con la sagoma del suo colore come passata in più), accesa per chi sta sul piano guardato
	var mesh := g.figura().find_children("*", "MeshInstance3D", true, false)
	var interi := 0
	var con_sagoma := 0
	for mi: MeshInstance3D in mesh:
		var m: Material = mi.material_override if mi.material_override else (mi.get_surface_override_material(0) if mi.get_surface_override_material(0) else mi.mesh.surface_get_material(0))
		if m and Stile.variante_di(m) == Stile.INTERO:
			interi += 1
			if m.next_pass == Stile.sagoma(g.colore()):
				con_sagoma += 1
	_verifica(mesh.size() > 0 and interi == mesh.size() and con_sagoma == mesh.size(),
			"il corpo non si taglia e ha la sagoma del suo colore (%d mesh, %d intere, %d con la sagoma)" % [mesh.size(), interi, con_sagoma])
	await get_tree().process_frame
	_verifica(bool(Stile.sagoma(g.colore()).get_shader_parameter("attiva")), "la sagoma è accesa sul piano guardato")


func prova_vista_in_movimento() -> void:
	print("\n— la vista mentre il giocatore va per corridoio, porta e scale, girandola a scatti")
	var g := _mio()
	var rig := _rig()
	var lontano := 0.0
	var scatti := 0
	var fotogrammi := 0
	var storti := 0
	var cambi_piano := []
	var percorsi := [
		[Vector3(-1.0, 0, 5.2), Vector3.RIGHT, 3.0, false],          # corridoio
		[Vector3(2.75, 0, 5.4), Vector3.FORWARD, 2.5, false],         # dentro la cella dalla porta
		[Vector3(1.75, 0, 2.0), Vector3.BACK, 2.5, false],            # fuori dalla cella
		[Livello.PIEDE_SCALA, Vector3.RIGHT, 4.5, false],             # su per le scale
		[Vector3(20.4, 3.5, 4.6), Vector3.LEFT, 4.5, false],          # giù per le scale
		[Vector3(10.0, 0, 5.2), Vector3.LEFT, 2.0, true],             # corridoio correndo
	]
	for p in percorsi:
		await _metti(p[0], p[1])
		for i in 20:
			await get_tree().process_frame
		if p[3]:
			Input.action_press("corri")
		var t := 0.0
		var prima := rig.camera.global_position
		var piano := rig.piano_vista()
		var giri := 0
		while t < p[2]:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			# chi gioca gira la vista ogni tanto (Z/X) e intanto continua a andare dritto: i tasti sono rispetto allo
			# schermo, quindi cambia quelli che preme mentre la vista gira
			if int(t / 0.9) > giri:
				giri += 1
				rig.ruota_vista(1 if giri % 3 else -1)
			_premi_verso(p[1], rig.imbardata)
			t += dt
			fotogrammi += 1
			var fuoco := g.global_position + Vector3.UP * TelecameraGiocatore.ALZA_FUOCO
			lontano = maxf(lontano, rig.camera.global_position.distance_to(fuoco))
			var salto := rig.camera.global_position.distance_to(prima)
			# uno scatto: in un fotogramma il fuoco fa più strada di quanta ne faccia il personaggio (3,2 m/s), con
			# abbondanza
			if salto > maxf(0.1, dt * 6.0):
				scatti += 1
				print("      balzo di %.2f m a t = %.2f s (percorso da %s)" % [salto, t, p[0]])
			prima = rig.camera.global_position
			if g.velocity.slide(Vector3.UP).length() > 0.8 and g.velocity.slide(Vector3.UP).normalized().dot(p[1]) < 0.9:
				storti += 1
			if rig.piano_vista() != piano:
				cambi_piano.append("%s→%s a y %.2f" % [piano, rig.piano_vista(), g.global_position.y])
				piano = rig.piano_vista()
		print("      percorso da %s → arrivato a %s" % [p[0], g.global_position.snapped(Vector3.ONE * 0.01)])
		_lascia_tutto()
		await _secondi(0.3)
	_verifica(lontano < 0.8, "il fuoco della vista resta sul personaggio (al più %.2f m dietro)" % lontano)
	_verifica(scatti == 0, "nessun balzo della vista in %d fotogrammi (%d)" % [fotogrammi, scatti])
	_verifica(storti < fotogrammi / 20, "girando la vista il personaggio va sempre dritto (%d fotogrammi storti su %d)" % [storti, fotogrammi])
	_verifica(cambi_piano.size() == 2 and String(cambi_piano[0]).begins_with("pt→p1") and String(cambi_piano[1]).begins_with("p1→pt"),
			"sulla scala il piano guardato cambia una volta salendo e una scendendo, senza andare avanti e indietro: %s" % [cambi_piano])
	rig.quarto = 0
	rig.salta_al_bersaglio()


func prova_azioni() -> void:
	print("\n— azioni e blocco")
	var g := _mio()
	await _metti(Vector3(0.0, 0, 5.2), Vector3.RIGHT)
	var finite: Array = []
	var su_finita := func(n: String) -> void: finite.append(n)
	g.azione_finita.connect(su_finita)
	g.suona_azione("raccogli", 0.5)
	_premi_avanti()
	await _secondi(0.3)
	_verifica(g.velocity.length() < 0.01 and g.animazione == "raccogli", "durante l'azione non si muove")
	await _secondi(0.6)
	_verifica(finite == ["raccogli"], "azione_finita emesso")
	_verifica(g.velocity.length() > 0.5, "poi riparte")
	_lascia_moto()
	await _secondi(0.5)
	g.imposta_bloccato(true, "a_terra")
	_premi_avanti()
	var p0 := g.global_position
	g.global_position += Vector3.UP * 0.5          # chi lo porta lo può mettere dove vuole: non cade
	await _secondi(0.5)
	_lascia_moto()
	_verifica(g.global_position.distance_to(p0 + Vector3.UP * 0.5) < 0.001 and g.animazione == "a_terra",
			"bloccato: non si muove, non cade, resta a terra")
	g.imposta_bloccato(false)
	await _secondi(0.6)
	_verifica(absf(g.global_position.y) < 0.03, "sbloccato ricade a terra")
	g.azione_finita.disconnect(su_finita)
	# oggetto in mano
	var chiave := Stile.modello("L1-chiave")
	g.in_mano(chiave)
	_verifica(g.oggetto_in_mano() == chiave and chiave.get_parent() == g.figura().mano(), "in_mano attacca l'oggetto alla mano")
	g.in_mano(null)
	await get_tree().process_frame
	_verifica(g.oggetto_in_mano() == null and not is_instance_valid(chiave), "in_mano(null) lo toglie")
	# interfaccia per le regole
	_verifica(g.piano() == "pt" and g.pianta().distance_to(Vector2(g.global_position.x, g.global_position.z)) < 0.001, "piano() e pianta()")
	var davanti := g.punto_davanti()
	_verifica(davanti.distance_to(g.global_position) > 0.5 and davanti.y > 0.5, "punto_davanti() %s" % davanti)
	_verifica(g.direzione_sguardo().is_normalized(), "direzione_sguardo()")


func prova_teletrasporto() -> void:
	print("\n— teletrasporto")
	var g := _mio()
	g.teletrasporta(Vector3(5.0, 0.0, 5.0), 0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var cam := _rig().camera.global_position
	_verifica(g.global_position.distance_to(Vector3(5, 0, 5)) < 0.001, "il giocatore è lì")
	_verifica(cam.distance_to(g.global_position) < 4.0, "la telecamera l'ha seguito subito (%.2f m)" % cam.distance_to(g.global_position))
	await _fisica(10)


func prova_cambio_personaggio() -> void:
	print("\n— cambio di personaggio")
	var a: Giocatore = giocatori["A"]
	var b: Giocatore = giocatori["B"]
	var c: Giocatore = giocatori["C"]
	b.teletrasporta(Vector3(9.0, 0, 5.2), PI / 2.0)
	await _metti(Vector3(7.0, 0, 5.2), Vector3.RIGHT)
	# A cammina, poi si passa a B: A si deve fermare
	_premi_avanti()
	await _secondi(0.5)
	Input.action_press("cambia_personaggio")
	await _fisica(2)
	Input.action_release("cambia_personaggio")
	await _fisica(2)
	print("      controllori: ", Rete.controllori)
	_verifica(Rete.mio_personaggio() == "B", "Tab chiede il prossimo libero: B (ho %s)" % Rete.mio_personaggio())
	_verifica(_rig().bersaglio == b, "la telecamera passa a B")
	await _secondi(0.8)
	_lascia_moto()
	var pa := a.global_position
	await _secondi(0.5)
	_verifica(a.global_position.distance_to(pa) < 0.001 and a.animazione == "fermo", "A, che non controlla nessuno, sta fermo")
	_verifica(_rig().camera.global_position.distance_to(b.global_position) < 3.5, "la telecamera è arrivata a B")
	# di nuovo: C è il prossimo libero
	Input.action_press("cambia_personaggio")
	await _fisica(2)
	Input.action_release("cambia_personaggio")
	await _fisica(3)
	var d_bc := b.global_position.distance_to(c.global_position)
	_verifica(Rete.mio_personaggio() == "C" and _rig().bersaglio == c, "poi C (a %.0f m da B: la vista ci scorre sopra)" % d_bc)
	await _secondi(0.8)
	var fuoco_c := c.global_position + Vector3.UP * TelecameraGiocatore.ALZA_FUOCO
	_verifica(_rig().camera.global_position.distance_to(fuoco_c) < 0.1, "dopo 0,8 s la vista è su C (%.2f m)" % _rig().camera.global_position.distance_to(fuoco_c))
	# torna ad A per le prove dopo
	Rete.chiedi_personaggio("A")
	await _fisica(3)
	_verifica(_rig().bersaglio == a, "e di nuovo A")


func prova_rete() -> void:
	print("\n— rete: B riproduce lo stato di A (20 pacchetti al secondo, ritardi variabili, qualche perdita)")
	var a: Giocatore = giocatori["A"]
	var b: Giocatore = giocatori["B"]
	await _metti(Vector3(-1.0, 0, 5.2), Vector3.RIGHT)
	b.teletrasporta(Vector3(-1.0, 0, 5.0), 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var coda: Array = []           # [quando consegnare (s), stato]
	var prossimo := 0.0
	var ora := 0.0
	var traccia_b: Array = []       # [t del motore, posizione]
	var t_motore := 0.0
	var copione := [[0.0, "muovi_avanti", true], [1.5, "corri", true], [2.6, "corri", false], [2.6, "muovi_sinistra", true],
			[3.4, "muovi_sinistra", false], [3.4, "muovi_avanti", false], [4.2, "muovi_avanti", true], [5.0, "muovi_avanti", false]]
	var fine := 6.5
	var t0 := Time.get_ticks_usec() / 1e6
	while ora < fine:
		await get_tree().process_frame
		ora = Time.get_ticks_usec() / 1e6 - t0
		for passo in copione:
			if ora >= passo[0] and not passo.has("fatto"):
				passo.append("fatto")
				if passo[2]:
					Input.action_press(passo[1])
				else:
					Input.action_release(passo[1])
		if ora >= prossimo:
			prossimo += 0.05
			if rng.randf() > 0.05:
				coda.append([ora + rng.randf_range(0.03, 0.09), a.stato_rete()])
		while not coda.is_empty() and coda[0][0] <= ora:
			b.applica_stato_rete(coda.pop_front()[1])
		t_motore += get_process_delta_time()
		traccia_b.append([t_motore, b.global_position])
	_lascia_tutto()
	var finale := a.global_position
	# analisi: velocità di B fotogramma per fotogramma
	var v_max := 0.0
	var strappi := 0
	var v_prima := -1.0
	for i in range(1, traccia_b.size()):
		if traccia_b[i][0] < 0.4:
			continue        # il primo pacchetto mette B dov'è A
		var dt: float = traccia_b[i][0] - traccia_b[i - 1][0]
		if dt <= 0.0005:
			continue
		var v: float = (traccia_b[i][1] as Vector3).distance_to(traccia_b[i - 1][1]) / dt
		if v > 5.0:
			print("      picco %.1f m/s a t = %.3f (dt %.4f): %s → %s" % [v, traccia_b[i][0], dt, traccia_b[i - 1][1], traccia_b[i][1]])
		v_max = maxf(v_max, v)
		if v_prima >= 0.0 and absf(v - v_prima) > 30.0 * dt + 0.6:
			strappi += 1
			print("      strappo a t = %.2f: %.2f → %.2f m/s" % [traccia_b[i][0], v_prima, v])
		v_prima = v
	_verifica(v_max < 3.2 * 1.6, "B non scatta: velocità massima %.2f m/s (A al massimo 3,2)" % v_max)
	_verifica(strappi <= 2, "B si muove fluido: %d strappi di velocità" % strappi)
	var oltre := 0.0
	for s in traccia_b:
		if s[0] > 5.4:
			oltre = maxf(oltre, (s[1] as Vector3).distance_to(finale))
	_verifica(b.global_position.distance_to(finale) < 0.02, "B si ferma dove si è fermato A (%.3f m)" % b.global_position.distance_to(finale))
	_verifica(oltre < 0.25, "senza scivolare oltre (%.3f m)" % oltre)
	_verifica(b.animazione == "fermo", "e con l'animazione giusta (%s)" % b.animazione)
	# accovacciato e aspetto passano
	a.imposta_accovacciato(true)
	a.imposta_aspetto("M1_Rosso_Cuoco")
	await _fisica(3)
	b.applica_stato_rete(a.stato_rete())
	await _secondi(0.3)
	_verifica(b.accovacciato and b.aspetto == "M1_Rosso_Cuoco", "accovacciato e travestimento arrivano")
	a.imposta_accovacciato(false)
	a.imposta_aspetto("M1_Rosso_Lavorante")
	_verifica(a.stato_rete().size() == 7, "stato_rete: %s" % str(a.stato_rete()))
