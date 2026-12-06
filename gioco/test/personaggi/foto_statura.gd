extends Node
## Fotografie della statura delle persone rispetto all'edificio e agli arredi (Mondo.SCALA_PERSONE), da guardare a
## occhio: sempre le stesse persone, nelle stesse pose, dagli stessi punti di vista, così si confrontano le foto prima
## e dopo un ritocco del fattore. Le persone sono quelle di Popolazione (la simulazione non gira: l'anagrafe è finta),
## quindi chi siede o è sdraiato sta dove lo mette il gioco vero.
## Uso: strumenti/foto.sh res://test/personaggi/foto_statura.tscn [-- --prefisso dopo_ --vista mensa,officina]
## Le immagini vanno in res://foto/statura_<prefisso><vista>.png (fuori dal repository); il registro stampa per ogni
## persona la quota del nodo e del bacino.

const VISTE := [
	# nome, piano, occhio x, y, altezza, guarda x, y, altezza
	["porta_cella", "pt", 28.6, 7.4, 1.55, 28.2, 3.8, 1.15],
	["mensa", "pt", 6.0, 13.1, 1.45, 3.0, 15.2, 0.55],
	["cella_scrittoio", "pt", 29.9, 3.3, 1.55, 28.8, 0.9, 0.6],
	["cella_letto", "pt", 29.7, 2.9, 1.75, 27.7, 1.5, 0.75],
	["letto_di_lato", "pt", 30.1, 1.4, 1.2, 27.65, 1.4, 1.0],
	["officina", "pt", 17.4, 40.4, 1.5, 16.5, 42.9, 0.85],
	["cucina", "pt", 7.4, 23.0, 1.5, 4.8, 25.0, 0.8],
	["corridoio_agente", "pt", 11.8, 14.6, 1.6, 11.8, 24.0, 1.1],
	["visite", "pt", 34.0, 36.9, 1.5, 32.2, 39.0, 0.6],
	["ristoro", "p1", 46.0, 29.4, 1.5, 48.6, 26.6, 0.6],
	["giocatori", "pt", 24.9, 6.9, 1.5, 24.9, 3.8, 1.1],
]

const PERSONE := [
	# aspetto, piano, x, y, direzione (gradi di pianta), posa
	# Ala B, sala comune: accanto alla porta della cella C5
	["M4_Detenuto_03", "pt", 28.75, 4.3, 90, "fermo"],
	["M4_Detenuto_07", "pt", 27.1, 4.55, 60, "fermo"],
	["M5_Agente_02", "pt", 29.9, 5.1, 160, "fermo"],
	# mensa: tre seduti al tavolo 1, uno in piedi accanto
	["M4_Detenuto_01", "pt", 2.8, 14.25, 90, "seduto"],
	["M4_Detenuto_02", "pt", 3.6, 14.25, 90, "seduto"],
	["M4_Detenuto_05", "pt", 3.6, 15.75, 270, "seduto"],
	["M4_Detenuto_06", "pt", 4.5, 15.6, 200, "fermo"],
	# cella C5: allo scrittoio e sul letto a castello (sotto e sopra)
	["M4_Detenuto_09", "pt", 28.6, 1.1, 270, "seduto"],
	["M4_Detenuto_04", "pt", 27.55, 1.25, 90, "sdraiato"],
	["M4_Detenuto_11", "pt", 27.8, 1.6, 90, "sdraiato"],
	# officina: al banco 1
	["M4_Detenuto_08", "pt", 16.125, 42.625, 90, "lavora_in_piedi"],
	["M3_CapoDArte", "pt", 17.875, 42.625, 90, "lavora_in_piedi"],
	# cucina: all'isola di cottura
	["M4_Detenuto_10", "pt", 4.5, 24.55, 90, "lavora_in_piedi"],
	["M4_Detenuto_12", "pt", 6.3, 24.55, 90, "fermo"],
	# corridoio dell'Ala B: un agente e un detenuto che passano
	["M5_Agente_05", "pt", 11.6, 20.5, 270, "fermo"],
	["M2_Agente", "pt", 12.2, 22.5, 250, "fermo"],
	# sala visite: sgabello del detenuto e sedie dei familiari
	["M4_Detenuto_03", "pt", 32.2, 38.05, 90, "seduto"],
	["M3_Visitatrice", "pt", 31.85, 39.35, 270, "seduto"],
	["M3_Impiegato", "pt", 33.3, 38.6, 200, "fermo"],
]

## Sala ristoro (primo piano): sedie del tavolo e divano.

const RISTORO := [
	["M5_Agente_01", "p1", 47.0, 25.65, 90, "seduto"],
	["M5_Agente_03", "p1", 48.1, 27.55, 270, "seduto"],
	["M5_Agente_04", "p1", 48.0, 31.5, 270, "seduto"],
	["M3_Direttore", "p1", 45.2, 26.4, 0, "fermo"],
]

## I quattro giocatori in fila davanti alla porta della cella C4, come nella foto di inizio partita.
const GIOCATORI := [
	["M1_Rosso_Lavorante", "pt", 23.9, 4.45, 90, "fermo"],
	["M1_Giallo_Lavorante", "pt", 24.55, 4.45, 90, "fermo"],
	["M1_Azzurro_Lavorante", "pt", 25.2, 4.45, 90, "fermo"],
	["M1_Verde_Lavorante", "pt", 25.85, 4.45, 90, "fermo"],
]

var _pop: Node3D
var _cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var prefisso := ""
	var solo := ""
	if args.has("--prefisso") and args.find("--prefisso") + 1 < args.size():
		prefisso = args[args.find("--prefisso") + 1]
	if args.has("--vista") and args.find("--vista") + 1 < args.size():
		solo = args[args.find("--vista") + 1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	add_child(Stile.ambiente())
	add_child(Stile.sole())
	var mondo := Node3D.new()
	mondo.name = "Mondo3D"
	add_child(mondo)
	for s in ["res://scene/edificio.tscn", "res://scene/arredi.tscn"]:
		mondo.add_child((load(s) as PackedScene).instantiate())
	# l'anagrafe finta, prima di Popolazione
	var defs: Array = PERSONE + RISTORO + GIOCATORI
	Sim.persone.clear()
	var id := 1
	for d in defs:
		Sim.persone.append({"id": id, "codice": "F%d" % id, "tipo": "detenuto", "nome": d[0], "aspetto": d[0],
			"piano": d[1], "x": float(d[2]), "y": float(d[3]), "dir": float(d[4]), "andatura": 0, "posa": d[5],
			"visibile": true, "collegamento": "", "progresso": 0.0, "piano_da": "", "piano_a": ""})
		id += 1
	_pop = (load("res://scene/popolazione.tscn") as PackedScene).instantiate()
	mondo.add_child(_pop)
	Sim.anagrafe_cambiata.emit()
	Sim.aggiornato.emit()
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.far = 200.0
	add_child(_cam)
	_cam.make_current()
	# le pose si sfumano: si aspetta che siano arrivate, poi si fermano tutte allo stesso istante
	for k in 90:
		await get_tree().process_frame
	for c in _pop.get_children():
		if c is Personaggio and c.visible:
			var p := c as Personaggio
			var an := p.animatore()
			if an.current_animation != "":
				an.seek(minf(0.8, an.current_animation_length * 0.3), true)
			an.speed_scale = 0.0
	await get_tree().process_frame
	_misure()
	for v in VISTE:
		if solo != "" and not v[0] in solo.split(","):
			continue
		_cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
		_cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://foto/statura_%s%s.png" % [prefisso, v[0]])
		print("foto statura_%s%s" % [prefisso, v[0]])
	get_tree().quit()


## Per ogni persona: posa, quota del nodo sopra il pavimento, quota del bacino e della cima della testa.
func _misure() -> void:
	for c in _pop.get_children():
		if not (c is Personaggio) or not c.visible:
			continue
		var p := c as Personaggio
		var sk := p.scheletro()
		var piano := Mondo.piano_di(p.global_position.y + 0.3)
		var q0 := float(Mondo.QUOTA[piano])
		var bacino := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hips"))).origin
		var testa := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))).origin
		var gomito := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftLowerArm"))).origin
		var polso := p.osso_mano().global_position          # dopo il modificatore delle mani (le ossa sono prima)
		print("  %-22s %-16s nodo %+.3f  bacino %.3f  gomito %.3f  polso %.3f  testa %.3f  cima %.2f  (x %.2f, y %.2f)" % [
			p.aspetto, p.animazione, p.global_position.y - q0, bacino.y - q0, gomito.y - q0, polso.y - q0, testa.y - q0,
			p.altezza(), p.global_position.x, p.global_position.z])
