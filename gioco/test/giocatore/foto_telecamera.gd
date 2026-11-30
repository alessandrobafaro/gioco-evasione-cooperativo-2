extends Node3D
## Fotografie della telecamera in terza persona nel livello di prova a misura vera (cella, porta, corridoio, scale,
## passaggio basso), con le luci da interno di Stile, e le stesse al buio. Escono in foto/giocatore/.
##   strumenti/foto.sh res://test/giocatore/foto_telecamera.tscn                 (compatibility)
##   ... -- buio                                                                 solo le foto al buio
## Il personaggio del giocatore è ancora il segnaposto del modulo Personaggi (una capsula); accanto ci sono due
## detenuti veri (i modelli M1 in T-pose) per vedere lo stile sui personaggi.

const Livello := preload("res://test/giocatore/livello_prova.gd")
const SCENA := preload("res://scene/giocatore.tscn")

# nome, posizione dei piedi, verso dove va, beccheggio, distanza, accovacciato, passi da fare (s) prima della foto
const FOTO := [
	["cella", Vector3(1.9, 0, 2.9), Vector3.FORWARD, -0.35, 2.6, false, 0.0],
	["cella_angolo", Vector3(0.45, 0, 3.35), Vector3(1, 0, -1), -0.25, 2.6, false, 0.0],
	["cella_dall_alto", Vector3(1.75, 0, 2.6), Vector3(0, 0, -1), -1.0, 3.5, false, 0.0],
	["porta", Vector3(2.75, 0, 5.3), Vector3.FORWARD, -0.3, 2.6, false, 0.8],
	["corridoio", Vector3(-0.5, 0, 5.0), Vector3.RIGHT, -0.3, 2.6, false, 0.0],
	["corridoio_indietro", Vector3(6.0, 0, 5.6), Vector3.LEFT, -0.2, 3.2, false, 0.0],
	["passaggio_basso", Vector3(-1.4, 0, 5.2), Vector3.LEFT, -0.2, 2.6, true, 1.0],
	["scale", Livello.PIEDE_SCALA, Vector3.RIGHT, -0.3, 2.6, false, 2.0],
	["scale_giu", Vector3(20.6, 3.5, 4.6), Vector3.LEFT, -0.45, 2.6, false, 1.5],
]

var _g: Giocatore


func _ready() -> void:
	var solo_buio := "buio" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto/giocatore"))
	add_child(Stile.ambiente())
	Livello.new().costruisci(self, true)
	# due detenuti veri nel corridoio e uno nella cella
	_detenuto("M1_Giallo_Lavorante", Vector3(1.0, 0, 5.6), PI * 0.5)
	_detenuto("M1_Verde_Lavorante", Vector3(5.5, 0, 4.7), -PI * 0.6)
	_detenuto("M1_Azzurro_Lavorante", Vector3(2.4, 0, 1.5), PI * 0.9)
	var cartella := Node3D.new()
	cartella.name = "Giocatori"
	add_child(cartella)
	_g = SCENA.instantiate()
	_g.personaggio = "A"
	cartella.add_child(_g)
	Rete.chiedi_personaggio("A")
	for i in 5:
		await get_tree().process_frame
	var rm := "fplus" if not Stile.compatibility() else "compat"
	if not solo_buio:
		for f in FOTO:
			await _scatta(f, "%s-%s" % [f[0], rm])
	Stile.imposta_buio(true)
	for l in find_children("*", "OmniLight3D", true, false):
		(l as Light3D).visible = false          # le lampade le spegnerebbe l'Edificio
	for f in [FOTO[0], FOTO[4], FOTO[7]]:
		await _scatta(f, "%s-buio-%s" % [f[0], rm])
	get_tree().quit()


func _detenuto(nome: String, pos: Vector3, rot: float) -> void:
	var m := Stile.modello("M1-detenuti")
	for c in m.get_children():
		if c.name != nome:
			m.remove_child(c)
			c.free()
	# il modello guarda +Z: lo si gira come un nodo di gioco
	m.position = pos
	m.rotation.y = rot
	add_child(m)


func _scatta(f: Array, nome: String) -> void:
	var rig := TelecameraGiocatore.di()
	var verso: Vector3 = (f[2] as Vector3).normalized()
	_g.imposta_accovacciato(false)
	_g.teletrasporta(f[1], atan2(-verso.x, -verso.z))
	rig.imbardata = atan2(-verso.x, -verso.z)
	rig.beccheggio = f[3]
	rig.distanza = f[4]
	await get_tree().physics_frame
	_g.imposta_accovacciato(f[5])
	if f[6] > 0.0:
		Input.action_press("muovi_avanti")
		var t := 0.0
		while t < f[6]:
			await get_tree().physics_frame
			t += 1.0 / Engine.physics_ticks_per_second
		Input.action_release("muovi_avanti")
	# la telecamera si assesta (anche la distanza, che torna indietro piano)
	for i in 90:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://foto/giocatore/%s.png" % nome)
	print("foto: ", nome, " telecamera a %.2f m dagli occhi, sfumatura %.2f" % [
		rig.camera.global_position.distance_to(_g.global_position + Vector3.UP * _g.altezza_occhi()), _g._sfuma])
