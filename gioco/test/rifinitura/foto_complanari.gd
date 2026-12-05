extends Node
## Fotografie per lo z-fighting e controllo a immagine: la partita vera (edificio, arredi, persone, luci), ferma, con le
## porte nello stato scelto; per ogni vista una foto e poi una serie di fotogrammi con la telecamera che avanza di
## SCOSSA_M a ogni passo (12 passi: 1,2 mm in tutto), sempre nello stesso verso. Il passo del depth buffer a 3 m è di
## un centesimo di millimetro: ogni passo cambia gli arrotondamenti, e due superfici che si contendono i pixel cambiano
## colore a caso da un fotogramma all'altro. Gli spigoli invece in tutta la serie si spostano di una frazione di pixel
## (avanzando, al centro dell'immagine non si muove nulla): su un pixel cambiano al più una o due volte. I pixel che
## cambiano almeno CAMBI_SOSPETTI volte, con almeno VICINI_SOSPETTI vicini sospetti anche loro, sono «sfarfallanti»:
## per ogni vista il loro numero e una mappa (la foto scurita, i pixel sfarfallanti in magenta). Lo strumento
## geometrico è prova_complanari.tscn; questo guarda il risultato sullo schermo (ombre, LOD, occlusione comprese).
##
## Uso: strumenti/foto.sh res://test/rifinitura/foto_complanari.tscn [-- opzioni]
##   --prefisso prima_      le foto si chiamano complanari_<prefisso><vista>.png (e _mappa.png, _ritaglio.png)
##   --vista nome           solo quella vista
##   --porte aperte         stato delle porte: chiuse, meta, aperte (predefinito: aperte)
##   --passi 12             fotogrammi della serie (0: solo le foto)
##   --scossa 0.1           mm per passo
##   --qualita media        la qualità grafica delle opzioni (non si salva)
##   --ora 12:20            l'ora della simulazione (le persone)
## Non fallisce: stampa i conteggi, da confrontare fra prima e dopo.

const VISTE := [
	# nome, piano, occhio x, y, altezza, guarda x, y, altezza, fov, ritaglio (x, y, larghezza, altezza; ingrandito 2×)
	# la vista della sala comune di foto_partita: ai lati le prime celle delle due file, con i cancelli aperti
	["sala_comune", "pt", 15.0, 6.0, 1.7, 30.0, 6.0, 1.4, 75.0, Rect2i(300, 40, 320, 780)],
	# come la foto dell'utente (e foto/ritaglio_anta.png): il cancello aperto della cella pt:47 quasi di taglio, con
	# lo stipite accanto, guardando verso nord-est lungo la fila nord
	["come_utente", "pt", 19.0, 5.3, 1.55, 20.5, 3.95, 1.25, 75.0, Rect2i(560, 0, 320, 780)],
	# lo stipite e il cancello della cella pt:47 da vicino, dalla sala comune (fila nord)
	["stipite_cella", "pt", 21.9, 5.0, 1.5, 21.3, 3.8, 1.2, 60.0, null],
	# la serratura del cancello aperto della cella pt:47, di taglio
	["serratura_cella", "pt", 22.4, 5.4, 1.2, 21.2, 4.5, 0.95, 50.0, null],
	# lo stesso cancello da più lontano, di sbieco (la «fascia a righe» dell'utente)
	["cancello_sbieco", "pt", 23.6, 6.6, 1.6, 20.9, 4.0, 1.1, 70.0, null],
	# una porta blindata dell'ala B (A6), dal corridoio
	["porta_blindata", "pt", 12.6, 24.4, 1.6, 11.3, 25.0, 1.1, 60.0, null],
	# la sala comune dal ballatoio, di fronte alla fila sud
	["ballatoio", "p1", 16.0, 4.5, 1.7, 30.0, 7.0, -2.5, 75.0, null],
	# il corridoio dell'ala B: porte lontane viste di fronte
	["corridoio_ala_b", "pt", 11.8, 32.0, 1.7, 11.8, 14.0, 1.4, 75.0, null],
	# di taglio lungo il pavimento del corridoio del sotterraneo (finiture, soglie)
	["lontano", "s", 11.8, 5.6, 0.7, 11.8, 44.0, 0.3, 75.0, null],
	# una cella dentro: letto, armadietto, tavolo, televisore
	["cella_giocatori", "pt", 26.6, 3.4, 1.7, 24.0, 0.6, 1.0, 75.0, null],
	# il cortile dal tetto basso (il campo, le linee)
	["cortile_alto", "p1", 12.0, 14.0, 3.0, 28.0, 24.0, -3.0, 75.0, null],
	# (le tre che seguono vanno guardate con --porte chiuse)
	# il regolamento della sala comune (I5) da otto metri, sopra le teste, col teleobiettivo
	["regolamento", "pt", 22.4, 7.4, 2.3, 29.4, 3.95, 1.55, 9.0, null],
	# i vetri blindati dello sportello della portineria (A30), dal corridoio
	["vetri_portineria", "pt", 44.6, 35.2, 1.55, 46.04, 35.2, 1.2, 60.0, null],
	# il cartello dei lavoranti nel corridoio di servizio del sotterraneo (I5), da otto metri
	["cartello_lavoranti", "s", 11.3, 24.0, 1.6, 12.75, 31.6, 1.7, 8.0, null],
]
const SCOSSA_M := 0.0001            # m per passo, in avanti (0,1 mm)
const SOGLIA_COLORE := 28           # su 255 (somma dei tre canali): sotto, non è un cambio
const CAMBI_SOSPETTI := 4
const VICINI_SOSPETTI := 2

var _cam: Camera3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ora := _opzione(a, "--ora", "12:20")
	var prefisso := _opzione(a, "--prefisso", "")
	var solo := _opzione(a, "--vista", "")
	var stato := _opzione(a, "--porte", "aperte")
	var passi := int(_opzione(a, "--passi", "12"))
	var scossa := float(_opzione(a, "--scossa", str(SCOSSA_M * 1000.0))) / 1000.0
	var partita: Node = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	Sim.avvia(3, {"ora": ora})
	if a.has("--qualita"):
		Stile.opzioni().imposta("qualita", _opzione(a, "--qualita", "alta"), false)
	for c in partita.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	_cam = Camera3D.new()
	_cam.near = 0.05                    # come TelecameraGiocatore
	_cam.far = 300.0
	add_child(_cam)
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 4000:
		await get_tree().process_frame
	var rig: Node = get_tree().get_first_node_in_group("telecamera_giocatore")
	if rig:
		rig.set_process(false)
		rig.set_physics_process(false)
	_cam.make_current()
	# tutto fermo: le persone non si muovono fra un fotogramma e l'altro, le porte restano dove le mette la prova
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	# la pausa non basta: qualcuno (gli autoload della rete e della simulazione) muove ancora le persone
	partita.process_mode = Node.PROCESS_MODE_DISABLED
	for c in get_tree().root.get_children():
		if c != self:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	# niente evidenziatura di quello che il giocatore ha a tiro: pulsa col tempo (TIME), anche a scena ferma
	# (le interazioni si fermano, se no la rimettono)
	for n in get_tree().root.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s and s.resource_path.ends_with("gioco/interazioni.gd"):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	for n in get_tree().root.find_children("*", "", true, false):
		var s: Script = n.get_script()
		if s and s.resource_path.ends_with("interazioni/evidenzia.gd"):
			n.mostra(null, Vector3.INF)
	var edificio: Node = partita.get_node("Edificio")
	var f := 1.0 if stato == "aperte" else (0.5 if stato == "meta" else 0.0)
	for p: Porta in edificio.porte().values():
		p._applica(f)
	print("porte %s, qualità %s, %d passi da %.2f mm" % [stato, Stile.opzioni().valore("qualita"), passi, scossa * 1000.0])
	var totale := 0
	for v: Array in VISTE:
		if solo != "" and v[0] != solo:
			continue
		var nome := "complanari_%s%s" % [prefisso, v[0]]
		_cam.fov = v[8]
		_cam.global_transform = Transform3D.IDENTITY
		_cam.position = Mondo.a_mondo(v[1], v[2], v[3], v[4])
		_cam.look_at(Mondo.a_mondo(v[1], v[5], v[6], v[7]))
		var base := _cam.global_transform
		var immagini: Array[Image] = []
		for k in passi + 1:
			_cam.global_transform = base
			_cam.translate_object_local(Vector3(0.0, 0.0, -scossa * k))
			for q in (6 if k == 0 else 2):
				await RenderingServer.frame_post_draw
			immagini.append(get_viewport().get_texture().get_image())
		var foto: Image = immagini[0]
		foto.save_png("res://foto/%s.png" % nome)
		if v[9] != null:
			var r: Rect2i = v[9]
			var ritaglio := foto.get_region(r)
			ritaglio.resize(r.size.x * 2, r.size.y * 2, Image.INTERPOLATE_NEAREST)
			ritaglio.save_png("res://foto/%s_ritaglio.png" % nome)
		if passi >= 2:
			var n := _sfarfallanti(immagini, "res://foto/%s_mappa.png" % nome)
			totale += n
			print("vista %-18s pixel sfarfallanti: %6d" % [v[0], n])
		else:
			print("vista %-18s fatta" % v[0])
	print("totale pixel sfarfallanti: %d" % totale)
	get_tree().paused = false
	get_tree().quit()


## Conta i pixel che cambiano colore almeno CAMBI_SOSPETTI volte nella serie (con almeno VICINI_SOSPETTI vicini nelle
## stesse condizioni) e salva la mappa.
func _sfarfallanti(immagini: Array[Image], percorso: String) -> int:
	var w := immagini[0].get_width()
	var h := immagini[0].get_height()
	var cambi := PackedByteArray()
	cambi.resize(w * h)
	var dati: Array[PackedByteArray] = []
	for im in immagini:
		im.convert(Image.FORMAT_RGB8)
		dati.append(im.get_data())
	for k in range(1, dati.size()):
		var p0 := dati[k - 1]
		var p1 := dati[k]
		for i in w * h:
			var o := i * 3
			if absi(p0[o] - p1[o]) + absi(p0[o + 1] - p1[o + 1]) + absi(p0[o + 2] - p1[o + 2]) > SOGLIA_COLORE:
				cambi[i] = mini(cambi[i] + 1, 255)
	var mappa := immagini[0].duplicate() as Image
	var md := mappa.get_data()
	for i in w * h:
		var o := i * 3
		md[o] = md[o] / 3
		md[o + 1] = md[o + 1] / 3
		md[o + 2] = md[o + 2] / 3
	var n := 0
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			if cambi[i] < CAMBI_SOSPETTI:
				continue
			var vicini := 0
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					if (dx != 0 or dy != 0) and cambi[i + dy * w + dx] >= CAMBI_SOSPETTI:
						vicini += 1
			if vicini >= VICINI_SOSPETTI:
				n += 1
				md[i * 3] = 255
				md[i * 3 + 1] = 0
				md[i * 3 + 2] = 255
	Image.create_from_data(w, h, false, Image.FORMAT_RGB8, md).save_png(percorso)
	return n


static func _opzione(a: PackedStringArray, nome: String, predefinito: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else predefinito
