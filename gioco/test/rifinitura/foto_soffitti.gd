extends Node
## Fotografie della telecamera del giocatore sotto i soffitti attrezzati (condotti, ventole, plafoniere) e dei nomi
## dei compagni fra un piano e l'altro, nella partita vera (senza simulazione: niente persone in mezzo).
## Uso: strumenti/foto.sh res://test/rifinitura/foto_soffitti.tscn [-- --prefisso prima_]
## Salva foto/<prefisso>soffitti_<vista>.png e foto/<prefisso>nomi_<vista>.png (il prefisso serve a confrontare due
## versioni del gioco).

const VISTE := [
	# nome, piano, x, y, verso dove guarda (gradi di pianta: 0 est, 90 sud), beccheggio (rad), distanza voluta (m)
	["corridoio_servizio_nord", "s", 11.8, 10.0, 90.0, -0.35, 2.6],         # il posto del collaudo
	["corridoio_servizio_giu", "s", 11.5, 20.0, 270.0, -0.8, 3.2],          # verso nord, guardando in giù, rasente il condotto
	["lavanderia", "s", 4.0, 18.0, 90.0, -0.7, 3.5],
	["lavanderia_traverso", "s", 6.0, 15.0, 180.0, -0.55, 4.0],
	["corridoio_ala_d", "pt", 25.0, 35.0, 180.0, -0.6, 3.0],
	["corridoio_ala_b", "pt", 11.6, 20.0, 270.0, -0.75, 3.5],
	["sala_comune", "pt", 20.0, 4.8, 0.0, -0.6, 4.5],
	["sala_comune_ventole", "pt", 24.0, 6.5, 180.0, 0.3, 3.0],
]
# chi guarda (A), e dove stanno C e D: [piano, x, y]
const NOMI := [
	# sotto terra: C e D al piano terra, sopra il corridoio di servizio: i nomi NON si devono vedere
	["sotterraneo", ["s", 11.8, 30.0, 270.0, -0.2, 2.6], ["pt", 11.8, 22.0], ["pt", 12.0, 16.0]],
	# nella sala comune: C sul ballatoio (un altro piano, ma lo si vede), D nella sala: tutti e due i nomi
	["ballatoi", ["pt", 18.0, 6.6, 0.0, 0.15, 2.6], ["p1", 27.0, 4.4], ["pt", 30.0, 6.0]],
	# corridoio dell'Ala B: C in mensa dietro il muro, stesso piano (nome sbiadito, come prima); D al primo piano sopra
	["muro", ["pt", 11.8, 26.0, 270.0, -0.2, 2.6], ["pt", 7.0, 18.0], ["p1", 11.8, 18.0]],
]

var prefisso := ""
var partita: Node
var rig: TelecameraGiocatore


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--prefisso")
	if i >= 0 and i + 1 < args.size():
		prefisso = args[i + 1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	await _fotogrammi(20)
	rig = TelecameraGiocatore.di()
	for v in VISTE:
		await _metti("A", v[1], v[2], v[3], v[4], v[5], v[6])
		await _foto("soffitti_" + v[0])
	for n in NOMI:
		var chi: Array = n[1]
		await _metti("A", chi[0], chi[1], chi[2], chi[3], chi[4], chi[5])
		for k in 2:
			var d: Array = n[2 + k]
			var g: Giocatore = partita.get_node("Giocatori/" + ["C", "D"][k])
			g.teletrasporta(Mondo.a_mondo(d[0], d[1], d[2]), Mondo.rot_y(180.0))
		await _fotogrammi(30)            # i nomi controllano i muri ogni 0,2 s
		await _foto("nomi_" + n[0])
	get_tree().quit()


func _metti(p: String, piano: String, x: float, y: float, verso: float, becc: float, dist: float) -> void:
	var g: Giocatore = partita.get_node("Giocatori/" + p)
	g.teletrasporta(Mondo.a_mondo(piano, x, y), Mondo.rot_y(verso))
	rig.imbardata = Mondo.rot_y(verso)
	rig.beccheggio = becc
	rig.distanza = dist
	rig.salta_al_bersaglio()
	await _fotogrammi(40)


func _fotogrammi(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://foto/%s%s.png" % [prefisso, nome])
	print("foto %s%s" % [prefisso, nome])
