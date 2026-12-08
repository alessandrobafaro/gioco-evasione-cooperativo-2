extends Node
## Il controllo a immagine dello sfarfallio nella VISTA ISOMETRICA (il fratello di test/rifinitura/foto_complanari.gd,
## che guarda con una telecamera prospettica sua): la partita vera, con la telecamera vera del giocatore (ortografica,
## taglio dei muri, sagome, velo delle stanze in cui non si è), il mio personaggio (A) messo in tanti posti, e per ogni
## posto le viste chieste (le quattro direzioni, gli zoom). Per ogni vista, con la scena ferma, due serie di PASSI
## fotogrammi con la telecamera spostata di pochissimo:
##   ASSE  avanti lungo l'asse della vista, di PASSO_ASSE a ogni passo. Con la proiezione ortografica sullo schermo non
##         si sposta niente: cambiano solo gli arrotondamenti della profondità (lineare: un passo del depth buffer a
##         24 bit su 120 m è di 7 µm; i conti dei vertici in virgola mobile a 32 bit hanno qualche µm di errore a
##         50 m dall'origine) e della quota ricostruita per il taglio. Un pixel che cambia lo fa per quello: due
##         superfici alla stessa profondità (z-fighting), una superficie proprio alla quota del taglio (il discard
##         decide a caso), un velo alla profondità di quello che copre;
##   LATO  come ASSE, e in più di lato e in su di frazioni di pixel (PASSO_LATO), come fa la telecamera quando segue
##         il personaggio che cammina: gli spigoli si spostano in tutto di mezzo pixel e cambiano al più due o tre
##         volte, due superfici che si contendono i pixel cambiano a caso molte di più.
## I cambi si contano sulla scheda video (confronto_fotogrammi.gdshader: un pixel «cambia» se la somma delle differenze
## dei tre canali supera SOGLIA_COLORE su 255). Un pixel è «sfarfallante» se cambia almeno CAMBI_ASSE (o CAMBI_LATO)
## volte con almeno VICINI vicini nelle stesse condizioni. Per ogni vista: i pixel cambiati almeno una volta, gli
## sfarfallanti, e i gruppi di sfarfallanti più grandi (GRUPPI), con il punto della pianta che si vede lì (dove la retta
## di vista passa a 0,6 m dal pavimento) e la stanza. Con --superfici, per il pixel di mezzo di ogni gruppo, le
## superfici disegnate che la retta di vista incontra (i triangoli veri delle mesh, con le regole del taglio e delle
## varianti di Stile: «testa» è la faccia di dietro di un pezzo con SEZIONE), dalla prima che si vede fin 3 mm più in
## là: chi si contende quel pixel e a che distanza. La mappa (la foto scurita, in magenta gli sfarfallanti, in giallo
## scuro i pixel cambiati una volta o due) si salva se c'è almeno uno sfarfallante (o sempre, con --mappe).
##
## Uso (da gioco/): strumenti/foto.sh res://test/isometrica/foto_sfarfallio.tscn -- [opzioni]
##   --prefisso prima_       i nomi dei file (foto/sfarf_<prefisso><zona>_q<quarto>_z<zoom>_<velo>_<serie>_mappa.png)
##   --solo cella,mensa      solo le zone il cui nome comincia così
##   --punti b7:pt:42.2:0.6  al posto delle zone, A in quei punti (nome:piano:x:y di pianta, separati da virgole)
##   --viste 0@12,1@12       quarto (0–3) @ zoom (m) per ogni zona (predefinite: VISTE)
##   --velo si|no|entrambi   il velo delle stanze in cui non si è (predefinito: si, come nella partita vera)
##   --qualita alta|media|bassa    la qualità grafica delle opzioni (non si salva)
##   --scala 0.85            la scala 3D (0 = quella della qualità)
##   --stile fumetto|cartone lo stile (non si salva); --senza-linee: senza le linee d'inchiostro (le linee che tremano
##                           sono sempre spente: ribollono apposta)
##   --ora 12:20             l'ora della simulazione; --ferma: niente simulazione (niente persone)
##   --passi 12              fotogrammi per serie
##   --senza-lod             mesh_lod_threshold = 0 (niente livelli di dettaglio); --senza-occlusione
##   --porte aperte|chiuse   tutte le porte e i cancelli così (predefinito: come li lascia la simulazione)
##   --mappe                 salva le mappe di tutte le viste; --foto: anche la foto di ogni vista
##   --superfici             chi si contende i pixel di ogni gruppo (lento: un paio di minuti per zona)
##   --gruppi 5              quanti gruppi descrivere per vista
##   --limite 14400          secondi: poi si chiude da sé (se qualcosa si blocca)
## Stampa una riga per vista e in fondo i totali per zona (anche in foto/sfarf_<prefisso>.txt). Non fallisce.
## Con llvmpipe (xvfb) una zona con le sei viste predefinite ci mette 3-4 minuti, tutte le zone due ore e mezza: per
## un confronto basta una vista (--viste 0@12) e qualche zona.

const ZONE := [
	# nome, piano (o «scala:<id>:<da>:<a>», e allora x è a che punto della salita, 0–1), x, y (pianta), verso (gradi)
	["cella_c3", "pt", 21.75, 1.9, 90.0],
	["cancello_c3", "pt", 21.75, 4.5, 270.0],
	["sala_comune", "pt", 24.0, 6.0, 0.0],
	["sala_comune_est", "pt", 36.0, 6.0, 0.0],
	["celle_sud", "pt", 28.75, 7.6, 90.0],
	["nodo_ovest", "pt", 11.8, 8.0, 90.0],
	["docce", "pt", 5.0, 2.8, 0.0],
	["corridoio_ala_b", "pt", 11.8, 20.0, 90.0],
	["mensa", "pt", 5.3, 17.0, 90.0],
	["cucina", "pt", 5.3, 26.0, 90.0],
	["baia", "pt", 4.0, 38.0, 0.0],
	["officina", "pt", 19.5, 40.0, 90.0],
	["corridoio_ala_d", "pt", 27.0, 35.2, 0.0],
	["visite", "pt", 35.0, 40.0, 0.0],
	["atrio", "pt", 50.0, 41.0, 0.0],
	["infermeria", "pt", 46.0, 17.0, 0.0],
	["biblioteca", "pt", 48.0, 25.0, 0.0],
	["corridoio_ala_c", "pt", 42.2, 23.0, 90.0],
	["cortile", "pt", 27.0, 23.0, 90.0],
	["lavanderia", "s", 5.3, 18.0, 90.0],
	["corridoio_servizio", "s", 11.8, 10.0, 90.0],
	["isolamento", "s", 20.0, 6.0, 0.0],
	["deposito_s", "s", 5.0, 29.0, 0.0],
	["generatore", "s", 4.0, 39.0, 0.0],
	["centrale", "s", 5.0, 2.8, 0.0],
	["ballatoi", "p1", 25.0, 4.4, 0.0],
	["cella_p1", "p1", 21.75, 1.9, 90.0],
	["uffici", "p1", 40.0, 40.0, 90.0],
	["corridoio_uffici", "p1", 30.0, 35.2, 0.0],
	["direttore", "p1", 25.0, 40.0, 0.0],
	["spogliatoio", "p1", 48.0, 20.0, 0.0],
	["sala_controllo", "p1", 48.0, 2.8, 0.0],
	["corridoio_agenti", "p1", 42.2, 23.0, 90.0],
	["tetto_basso", "p1", 6.0, 25.0, 0.0],
	["tetti", "t", 27.0, 6.0, 0.0],
	["tetti_c", "t", 47.0, 23.0, 0.0],
	["scala_s1", "scala:S1:pt:p1", 0.55, 0.0, 0.0],
	["scala_s4", "scala:S4:s:pt", 0.5, 0.0, 0.0],
	# A in cella C4 appena dietro il muro con C3: dalla prima vista il muro gli sta davanti e si vede la sua sagoma (lo
	# stencil). Con --solo cella_c3,sagoma prima A si vede intero in mezzo allo schermo, poi sta coperto nello stesso
	# punto: se lo stencil non si pulisse a ogni fotogramma, lì resterebbe l'1 scritto dal corpo e la sagoma non ci sarebbe
	["sagoma_c4", "pt", 23.8, 1.2, 90.0],
]
## quarto @ zoom: le quattro direzioni allo zoom predefinito, più vicino e lontano nella prima
const VISTE := "0@12,1@12,2@12,3@12,0@6,0@30"
const PASSI := 12
const PASSO_ASSE := 0.0000077          # m per passo lungo la vista (poco più di un passo del depth buffer)
const PASSO_LATO := Vector2(1.0 / 23.0, 1.0 / 31.0)   # pixel per passo, a destra e in su
const SOGLIA_COLORE := 28              # su 255, somma dei tre canali: sotto, non è un cambio
const CAMBI_ASSE := 3
const CAMBI_LATO := 4
const VICINI := 2
const GRUPPI := 5                      # quanti gruppi di sfarfallanti descrivere per vista (--gruppi)

var partita: Node
var rig: TelecameraGiocatore
var cam: Camera3D
var _confronto: SubViewport
var _materiale: ShaderMaterial
var _modi := {}                        # nodo → process_mode di prima (scena ferma)
var _righe: Array[String] = []
var _totali := {}                      # zona → [asse, lato]
var _mappe := false
var _foto := false
var _prefisso := ""
var _n_gruppi := GRUPPI


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_prefisso = _arg(a, "--prefisso", "")
	var solo := _arg(a, "--solo", "")
	var viste := _viste(_arg(a, "--viste", VISTE))
	var velo := _arg(a, "--velo", "si")
	var passi := int(_arg(a, "--passi", str(PASSI)))
	_mappe = a.has("--mappe")
	_foto = a.has("--foto")
	_superfici_attive = a.has("--superfici")
	_n_gruppi = int(_arg(a, "--gruppi", str(GRUPPI)))
	# se qualcosa si inceppa (un errore nello script ferma la coroutine) non resta acceso per sempre
	get_tree().create_timer(float(_arg(a, "--limite", "14400")), true, false, true).timeout.connect(func() -> void:
		print("TEMPO SCADUTO")
		get_tree().quit(1))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://foto"))
	partita = load("res://scene/partita.tscn").instantiate()
	add_child(partita)
	if not a.has("--ferma"):
		Sim.avvia(3, {"ora": _arg(a, "--ora", "12:20")})
	if a.has("--qualita"):
		Stile.opzioni().imposta("qualita", _arg(a, "--qualita", "alta"), false)
	if a.has("--scala"):
		Stile.opzioni().imposta("scala_3d", float(_arg(a, "--scala", "0")), false)
	# lo stile (ARCHITETTURA.md, «Lo stile fumetto»): le linee che tremano si spengono sempre (ribollono apposta)
	if a.has("--stile"):
		Stile.opzioni().imposta("stile", _arg(a, "--stile", "fumetto"), false)
	Stile.opzioni().imposta("linee", not a.has("--senza-linee"), false)
	Stile.opzioni().imposta("linee_tremano", false, false)
	await _fotogrammi(30)
	if Gioco.sguardo:
		Gioco.sguardo.filtro_osservatori = func(_o: Dictionary) -> bool: return false
	rig = TelecameraGiocatore.di()
	if rig == null:
		push_error("manca la telecamera del giocatore")
		get_tree().quit(1)
		return
	cam = rig.camera
	if a.has("--senza-lod"):
		get_viewport().mesh_lod_threshold = 0.0
	if a.has("--senza-occlusione"):
		get_viewport().use_occlusion_culling = false
	_prepara_confronto()
	var vp := get_viewport()
	print("sfarfallio: renderer %s, qualità %s, msaa %d, scala 3D %.2f, lod %.1f, occlusione %s, %d passi, viste %s, velo %s" % [
		RenderingServer.get_current_rendering_method(), Stile.opzioni().valore("qualita"), vp.msaa_3d,
		vp.scaling_3d_scale, vp.mesh_lod_threshold, vp.use_occlusion_culling, passi, viste, velo])
	var porte := _arg(a, "--porte", "")
	# --punti nome:piano:x:y,…: al posto delle zone, A messo in quei punti della pianta (per guardare un caso da vicino)
	var zone: Array = ZONE
	if a.has("--punti"):
		zone = []
		for s: String in _arg(a, "--punti", "").split(",", false):
			var p := s.split(":")
			zone.append([p[0], p[1], float(p[2]), float(p[3]), 0.0])
	for z: Array in zone:
		if solo != "" and not Array(solo.split(",")).any(func(s: String) -> bool: return String(z[0]).begins_with(s)):
			continue
		await _metti(z[1], z[2], z[3], z[4])
		if porte != "":
			var f := 1.0 if porte == "aperte" else 0.0
			for p: Porta in partita.get_node("Edificio").porte().values():
				p._applica(f)
		_ferma(true)
		for v: Vector2 in viste:
			var stati: Array = [true] if velo == "si" else ([false] if velo == "no" else [true, false])
			for con_velo: bool in stati:
				await _vista(z[0], int(v.x), v.y, con_velo, passi)
		_ferma(false)
	_riassunto()
	get_tree().quit()


# ---------------------------------------------------------------- la vista e le due serie

func _vista(zona: String, quarto: int, zoom: float, con_velo: bool, passi: int) -> void:
	var t0 := Time.get_ticks_msec()
	rig.quarto = quarto
	rig.zoom = zoom
	rig.salta_al_bersaglio()
	rig.aggiorna(0.0)
	cam.position = Vector3.ZERO
	if Gioco.velo:
		Gioco.velo.attivo = con_velo
		if con_velo:
			Gioco.velo.aggiorna_subito()
	var vis: Node = partita.get_node_or_null("Edificio/Visibilita")
	if vis and vis.has_method("aggiorna_subito"):
		vis.aggiorna_subito()
	var e: Node = partita.get_node_or_null("Edificio")
	if e and e.has_method("_aggiorna_luci"):
		e.call("_aggiorna_luci", true)
	if _superfici_attive:
		_prepara_geometrie()
	var nome := "sfarf_%s%s_q%d_z%d_%s" % [_prefisso, zona, quarto, roundi(zoom), "velo" if con_velo else "senza"]
	var esiti := []
	for serie in ["asse", "lato"]:
		var immagini := await _serie(serie == "lato", passi)
		if _foto and serie == "asse":
			immagini[0].save_png("res://foto/%s.png" % nome)
		var conto := await _conta(immagini, CAMBI_LATO if serie == "lato" else CAMBI_ASSE, "%s_%s" % [nome, serie])
		esiti.append(conto)
	cam.position = Vector3.ZERO
	var riga := "%-20s q%d z%-3d %-5s | asse %6d cambiati %6d sfarf | lato %6d cambiati %6d sfarf | %4.1f s" % [zona, quarto,
		roundi(zoom), "velo" if con_velo else "senza", esiti[0]["cambiati"], esiti[0]["sfarfallanti"], esiti[1]["cambiati"],
		esiti[1]["sfarfallanti"], (Time.get_ticks_msec() - t0) / 1000.0]
	print(riga)
	_righe.append(riga)
	for k in 2:
		for g: String in esiti[k]["gruppi"]:
			var r := "    %s %s" % [["asse", "lato"][k], g]
			print(r)
			_righe.append(r)
	var tot: Array = _totali.get(zona, [0, 0])
	tot[0] += int(esiti[0]["sfarfallanti"])
	tot[1] += int(esiti[1]["sfarfallanti"])
	_totali[zona] = tot


## I fotogrammi di una serie: la telecamera del giocatore spostata a ogni passo lungo la vista (e di lato).
func _serie(di_lato: bool, passi: int) -> Array[Image]:
	var b := cam.basis
	var pixel := cam.size / float(get_viewport().get_visible_rect().size.y)
	var immagini: Array[Image] = []
	for k in passi + 1:
		var off := b.z * (-PASSO_ASSE * k)
		if di_lato:
			off += b.x * (pixel * PASSO_LATO.x * k) + b.y * (pixel * PASSO_LATO.y * k)
		cam.position = off
		for q in (3 if k == 0 else 1):
			await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		immagini.append(im)
	return immagini


# ---------------------------------------------------------------- il conto dei cambi

func _prepara_confronto() -> void:
	_confronto = SubViewport.new()
	_confronto.name = "Confronto"
	_confronto.disable_3d = true
	_confronto.transparent_bg = false
	_confronto.size = Vector2i(get_viewport().get_visible_rect().size)
	_confronto.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var r := ColorRect.new()
	r.position = Vector2.ZERO
	r.size = Vector2(_confronto.size)
	_materiale = ShaderMaterial.new()
	_materiale.shader = preload("res://test/isometrica/confronto_fotogrammi.gdshader")
	_materiale.set_shader_parameter("soglia", float(SOGLIA_COLORE))
	r.material = _materiale
	_confronto.add_child(r)
	add_child(_confronto)


## Conta i cambi della serie e trova gli sfarfallanti: { cambiati, sfarfallanti, gruppi: [testo] }; salva la mappa.
func _conta(immagini: Array[Image], soglia_cambi: int, nome: String) -> Dictionary:
	var w := immagini[0].get_width()
	var h := immagini[0].get_height()
	if _confronto.size != Vector2i(w, h):
		_confronto.size = Vector2i(w, h)
		(_confronto.get_child(0) as ColorRect).size = Vector2(w, h)
	var arr := Texture2DArray.new()
	arr.create_from_images(immagini)
	_materiale.set_shader_parameter("fotogrammi", arr)
	_materiale.set_shader_parameter("numero", immagini.size())
	_confronto.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var esito := _confronto.get_texture().get_image()
	esito.convert(Image.FORMAT_RGBA8)
	var d := esito.get_data()
	var cambi := PackedByteArray()
	cambi.resize(w * h)
	var cambiati := 0
	for i in w * h:
		var c := d[i * 4]
		if c > 0:
			cambi[i] = c
			cambiati += 1
	var sfarf := PackedInt32Array()
	if cambiati > 0:
		for y in range(1, h - 1):
			var riga := y * w
			for x in range(1, w - 1):
				var i := riga + x
				if cambi[i] < soglia_cambi:
					continue
				var vicini := 0
				for o in [-w - 1, -w, -w + 1, -1, 1, w - 1, w, w + 1]:
					if cambi[i + o] >= soglia_cambi:
						vicini += 1
				if vicini >= VICINI:
					sfarf.append(i)
	var gruppi := _gruppi(sfarf, w)
	if _mappe or not sfarf.is_empty():
		var mappa := immagini[0].duplicate() as Image
		var md := mappa.get_data()
		for i in w * h:
			var o := i * 4
			if cambi[i] > 0:
				md[o] = 120
				md[o + 1] = 110
				md[o + 2] = 0
			else:
				md[o] = md[o] / 3
				md[o + 1] = md[o + 1] / 3
				md[o + 2] = md[o + 2] / 3
		for i in sfarf:
			md[i * 4] = 255
			md[i * 4 + 1] = 0
			md[i * 4 + 2] = 255
		Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, md).save_png("res://foto/%s_mappa.png" % nome)
	return {"cambiati": cambiati, "sfarfallanti": sfarf.size(), "gruppi": gruppi}


## I gruppi di sfarfallanti vicini (entro 3 pixel), i più grandi: quanti pixel, dove sullo schermo, che cosa c'è lì.
func _gruppi(sfarf: PackedInt32Array, w: int) -> Array[String]:
	var out: Array[String] = []
	if sfarf.is_empty():
		return out
	var dove := {}
	for i in sfarf:
		dove[i] = -1
	var gruppi: Array = []
	for i in sfarf:
		if int(dove[i]) >= 0:
			continue
		var g := gruppi.size()
		var coda: Array[int] = [i]
		dove[i] = g
		var somma := Vector2.ZERO
		var n := 0
		var lo := Vector2i(1 << 20, 1 << 20)
		var hi := Vector2i(-1, -1)
		while not coda.is_empty():
			var p: int = coda.pop_back()
			var px := Vector2i(p % w, p / w)
			somma += Vector2(px)
			n += 1
			lo = lo.min(px)
			hi = hi.max(px)
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var q := p + dy * w + dx
					if dove.has(q) and int(dove[q]) < 0:
						dove[q] = g
						coda.append(q)
		gruppi.append([n, somma / n, lo, hi, g])
	gruppi.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) > int(y[0]))
	for g: Array in gruppi.slice(0, _n_gruppi):
		# il pixel sfarfallante del gruppo più vicino al suo centro: lì si guarda che cosa c'è
		var c: Vector2 = g[1]
		var migliore := -1
		var dmin := INF
		for i in sfarf:
			if int(dove[i]) == int(g[4]):
				var dd := Vector2(i % w, i / w).distance_squared_to(c)
				if dd < dmin:
					dmin = dd
					migliore = i
		var px := Vector2(migliore % w, migliore / w) + Vector2(0.5, 0.5) if migliore >= 0 else c
		out.append("%5d px  (%d,%d)-(%d,%d)  %s" % [g[0], g[2].x, g[2].y, g[3].x, g[3].y, _che_cosa(px)])
		if _superfici_attive:
			out.append(_superfici(px))
	if gruppi.size() > _n_gruppi:
		out.append("  … e altri %d gruppi" % (gruppi.size() - _n_gruppi))
	return out


## Dove sta il pixel `p`: il punto della sua retta di vista a mezza altezza fra il pavimento guardato e il taglio, e la
## stanza delle piante lì (per trovare il posto; che cosa c'è davvero lo dice --superfici).
func _che_cosa(p: Vector2) -> String:
	var o := _punto_schermo(p)
	var d := -cam.global_basis.z
	var y := rig.quota_vista() + 0.6
	var x := o + d * ((o.y - y) / -d.y) if d.y < -0.01 else o
	var st: Dictionary = Mondo.stanza(rig.piano_vista(), x.x, x.z)
	return "≈ (%.2f, %.2f) a %.1f m, %s" % [x.x, x.z, y, st.get("nome", "fuori dalle stanze")]


## --superfici: le superfici disegnate che la retta di vista del pixel `p` incontra, dalla prima che si vede, fino a
## 3 mm più in là: la sorgente (il nodo; per gli arredi il modello), la faccia (davanti, o «testa» se è una faccia di
## dietro di una SEZIONE), il colore, la distanza dalla prima. Sono i triangoli veri delle mesh (LOD 0) con le regole
## degli shader di Stile: sopra il taglio non c'è niente (tranne le varianti INTERO), le facce di dietro solo nelle
## SEZIONI e nei trasparenti.
func _superfici(p: Vector2) -> String:
	var d := -cam.global_basis.z
	var o := _punto_schermo(p) - d * 60.0
	var fine := o + d * 120.0
	var taglio := rig.quota_taglio()
	var colpi: Array = []                  # [t, testo]
	for g: GeometryInstance3D in _geometrie:
		if not is_instance_valid(g):
			continue
		var xfs: Array[Transform3D] = []
		var mesh: Mesh = null
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
			xfs.append(g.global_transform)
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			var mm := (g as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			for i in mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count:
				xfs.append(g.global_transform * mm.get_instance_transform(i))
		if mesh == null:
			continue
		var aabb := mesh.get_aabb()
		for xf in xfs:
			if not (xf * aabb).grow(0.01).intersects_segment(o, fine):
				continue
			var inv := xf.affine_inverse()
			var lo := inv * o
			var ld := inv.basis * d
			var specchio := xf.basis.determinant() < 0.0
			for s in mesh.get_surface_count():
				var mat: Material = (g as MeshInstance3D).get_active_material(s) if g is MeshInstance3D else \
						(g.material_override if g.material_override else mesh.surface_get_material(s))
				var dati := _triangoli(mesh, s)
				if dati.is_empty():
					continue
				var vv: PackedVector3Array = dati[0]
				var ind: PackedInt32Array = dati[1]
				var colori: PackedFloat32Array = dati[2]
				var tipo := Stile.variante_di(mat)
				var base := Stile.base_di(mat)
				var di_stile := Stile.e_mio(mat)
				var codice := (base as ShaderMaterial).shader.code if base is ShaderMaterial and (base as ShaderMaterial).shader else ""
				if not di_stile and ("blend_mul" in codice or "depth_draw_never" in codice):
					continue           # ombre di contatto, veli, evidenziatura: non si contendono la profondità
				var trasparente := "blend_mix" in codice
				var due_facce := tipo == Stile.SEZIONE or "cull_disabled" in codice
				for k in range(0, ind.size() - 2, 3):
					var a := vv[ind[k]]
					var b := vv[ind[k + 1]]
					var c := vv[ind[k + 2]]
					var t := _raggio_triangolo(lo, ld, a, b, c)
					if t < 0.0:
						continue
					var x := o + d * t
					# la faccia davanti gira in senso orario vista da chi guarda (con un riferimento specchiato Godot
					# gira il verso): (b − a) × (c − a) va lontano da chi guarda
					var wa := xf * a
					var nf := (xf * b - wa).cross(xf * c - wa)
					var davanti := (nf.dot(d) > 0.0) != specchio
					if not davanti and not due_facce:
						continue
					if di_stile and tipo != Stile.INTERO and x.y > taglio:
						continue
					var colore := "testa" if (not davanti and tipo == Stile.SEZIONE) else _nome_colore(mat, colori, ind[k])
					var nome := _nome_sorgente(g)
					colpi.append([t, "%s [%s%s%s]" % [nome, colore, "" if davanti else ", dietro",
						", trasparente" if trasparente else ""], trasparente])
	colpi.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var primo := -1.0
	var righe: PackedStringArray = []
	for c: Array in colpi:
		if primo < 0.0:
			if bool(c[2]):
				righe.append("trasparente prima: " + String(c[1]))
				continue
			primo = float(c[0])
		var dt := (float(c[0]) - primo) * 1000.0
		if dt > 3.0:
			righe.append("poi a %.1f mm: %s" % [dt, c[1]])
			break
		righe.append("%+.4f mm %s" % [dt, c[1]])
	var x0 := o + d * primo if primo >= 0.0 else Vector3.ZERO
	return "          in (%.3f, %.3f, %.3f): %s" % [x0.x, x0.y, x0.z, " | ".join(righe)]


var _superfici_attive := false
var _geometrie: Array = []
var _cache_triangoli := {}


## Le geometrie che la telecamera disegna adesso (strato nella sua maschera, visibili).
func _prepara_geometrie() -> void:
	_geometrie.clear()
	for g in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.is_visible_in_tree() and (gi.layers & cam.cull_mask) != 0:
			_geometrie.append(gi)


func _triangoli(mesh: Mesh, s: int) -> Array:
	var k := "%d|%d" % [mesh.get_instance_id(), s]
	if _cache_triangoli.has(k):
		return _cache_triangoli[k]
	var out := []
	# le PrimitiveMesh (PlaneMesh, BoxMesh…) non hanno surface_get_primitive_type: sono sempre triangoli
	var tipo := (mesh as ArrayMesh).surface_get_primitive_type(s) if mesh is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES
	if tipo == Mesh.PRIMITIVE_TRIANGLES:
		var arr := mesh.surface_get_arrays(s)
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vv.size()))
		var colori: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0] if arr[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array else PackedFloat32Array()
		out = [vv, ind, colori]
	_cache_triangoli[k] = out
	return out


## Möller–Trumbore, dalle due facce: t ≥ 0 se la retta o + d·t colpisce il triangolo, −1 se no.
static func _raggio_triangolo(o: Vector3, d: Vector3, a: Vector3, b: Vector3, c: Vector3) -> float:
	var e1 := b - a
	var e2 := c - a
	var pv := d.cross(e2)
	var det := e1.dot(pv)
	if absf(det) < 1e-12:
		return -1.0
	var inv := 1.0 / det
	var tv := o - a
	var u := tv.dot(pv) * inv
	if u < 0.0 or u > 1.0:
		return -1.0
	var qv := tv.cross(e1)
	var v := d.dot(qv) * inv
	if v < 0.0 or u + v > 1.0:
		return -1.0
	var t := e2.dot(qv) * inv
	return t if t >= 0.0 else -1.0


func _nome_colore(mat: Material, colori: PackedFloat32Array, vi: int) -> String:
	var c := 0
	if not colori.is_empty():
		c = int(colori[vi])
	else:
		var b := Stile.base_di(mat)
		var col: Variant = (b as ShaderMaterial).get_shader_parameter("colore") if b is ShaderMaterial else null
		if col is Color:
			c = (col as Color).r8 * 65536 + (col as Color).g8 * 256 + (col as Color).b8
	var html := "#%06X" % c
	for nome in Stile.PALETTA:
		if String(Stile.PALETTA[nome][0]).to_upper() == html:
			return nome
	return html.to_lower()


func _nome_sorgente(g: Node) -> String:
	var x := g
	while x and x != partita:
		if x.has_meta("modello"):
			return "arredo %s/%s" % [x.get_meta("modello"), g.name]
		if x is Porta:
			return "porta %s/%s" % [(x as Porta).modello, g.name]
		x = x.get_parent()
	return str(partita.get_path_to(g))


## Il punto della retta di vista del pixel `p` che passa per il piano della telecamera (proiezione ortografica: tutte
## le rette sono parallele all'asse della vista).
func _punto_schermo(p: Vector2) -> Vector3:
	var schermo := get_viewport().get_visible_rect().size
	var pixel := cam.size / schermo.y
	var b := cam.global_basis
	return cam.global_position + b.x * ((p.x - schermo.x * 0.5) * pixel) + b.y * ((schermo.y * 0.5 - p.y) * pixel)


# ---------------------------------------------------------------- posto, scena ferma, riassunto

func _metti(piano: String, x: float, y: float, verso: float) -> void:
	var g: Giocatore = partita.get_node("Giocatori/A")
	if Gioco.movimenti and Gioco.movimenti.has_method("libera"):
		Gioco.movimenti.libera("A")
	if piano.begins_with("scala:"):
		var parti := piano.split(":")
		var linea: PackedVector3Array = partita.get_node("Edificio").percorso_collegamento(parti[1], parti[2], parti[3])
		var punto := _lungo(linea, x)
		g.teletrasporta(punto[0] + Vector3.UP * 0.05, atan2(-punto[1].x, -punto[1].z))
	else:
		g.teletrasporta(Mondo.a_mondo(piano, x, y), Mondo.rot_y(verso))
	rig.salta_al_bersaglio()
	await _fotogrammi(30)
	if Gioco.velo and Gioco.velo.attivo:
		Gioco.velo.aggiorna_subito()
	await _fotogrammi(4)


## Ferma (o fa ripartire) tutto quello che si muove da sé: simulazione, rete, persone, porte, ventole, interazioni.
## Le persone restano dove sono e nella posa che hanno fra un fotogramma e l'altro.
func _ferma(si: bool) -> void:
	if si:
		_modi.clear()
		for c in get_tree().root.get_children():
			if c != self:
				_modi[c] = c.process_mode
				c.process_mode = Node.PROCESS_MODE_DISABLED
		_modi[partita] = partita.process_mode
		partita.process_mode = Node.PROCESS_MODE_DISABLED
		process_mode = Node.PROCESS_MODE_ALWAYS
		# l'interfaccia (HUD, minimappa, nomi) non c'entra: si conta solo la scena 3D
		for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(c as CanvasLayer).visible = false
		# niente evidenziatura di quello che il giocatore ha a tiro: pulsa col tempo
		for n in get_tree().root.find_children("*", "", true, false):
			var s: Script = n.get_script()
			if s and s.resource_path.ends_with("interazioni/evidenzia.gd"):
				n.mostra(null, Vector3.INF)
	else:
		for c: Node in _modi:
			if is_instance_valid(c):
				c.process_mode = _modi[c]
		_modi.clear()


func _riassunto() -> void:
	var testo := "\n".join(_righe) + "\n\nzona                  sfarfallanti asse   lato\n"
	var ta := 0
	var tl := 0
	for z: String in _totali:
		testo += "%-20s %18d %6d\n" % [z, _totali[z][0], _totali[z][1]]
		ta += int(_totali[z][0])
		tl += int(_totali[z][1])
	testo += "%-20s %18d %6d\n" % ["TOTALE", ta, tl]
	print("\n" + testo.substr(testo.find("\n\nzona") + 2))
	var f := FileAccess.open("res://foto/sfarf_%s.txt" % _prefisso.trim_suffix("_"), FileAccess.WRITE)
	if f:
		f.store_string(testo)


func _viste(s: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for v in s.split(",", false):
		var p := v.split("@")
		out.append(Vector2(int(p[0]), float(p[1]) if p.size() > 1 else 12.0))
	return out


## Il punto della spezzata `linea` a una frazione `f` della sua lunghezza, e la direzione lì: [Vector3, Vector3].
func _lungo(linea: PackedVector3Array, f: float) -> Array:
	var tot := 0.0
	for i in range(1, linea.size()):
		tot += linea[i].distance_to(linea[i - 1])
	var resta := tot * f
	for i in range(1, linea.size()):
		var l := linea[i].distance_to(linea[i - 1])
		if resta <= l and l > 0.0:
			return [linea[i - 1].lerp(linea[i], resta / l), (linea[i] - linea[i - 1]).slide(Vector3.UP).normalized()]
		resta -= l
	return [linea[linea.size() - 1], Vector3.FORWARD]


func _fotogrammi(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _arg(a: PackedStringArray, nome: String, predefinito: String) -> String:
	var i := a.find(nome)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else predefinito
