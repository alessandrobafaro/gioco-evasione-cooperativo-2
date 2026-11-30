extends RefCounted
## Un pezzo di carcere a misura vera fatto di scatole, per provare giocatore e telecamera:
## - una cella 3,5 × 3,8 m (interno), soffitto a 3,2 m, porta da 0,9 m con una soglia di 12 cm, letto a castello,
##   armadietto, tavolo e bagno (con le loro collisioni, nel gruppo "arredi" come quelli veri);
## - un corridoio largo 2,4 m che passa davanti alla cella, con un passaggio alto 1,1 m (un condotto sotto cui ci si
##   accovaccia) e un gradino di 20 cm;
## - in fondo al corridoio una scala a rampa: 20 alzate da 17,5 cm (3,5 m di dislivello) fino a un ballatoio al
##   primo piano, e accanto una rampa liscia.
## Coordinate: X verso est, Z verso sud, Y in alto (come nel gioco). L'esterno dei muri sta fuori dalle stanze.

const SPESSORE := 0.2
const ALTO := 3.2

# punti utili per le prove (posizioni dei piedi)
const CELLA := Rect2(0.0, 0.0, 3.5, 3.8)                 # x, z, larghezza, profondità (interno)
const CENTRO_CELLA := Vector3(1.75, 0.0, 2.3)
const PORTA := Vector3(2.75, 0.0, 3.9)                   # nel vano della porta (0,9 m, da x 2,3 a 3,2)
const CORRIDOIO := Rect2(-8.0, 4.0, 22.0, 2.4)           # da x −8 a 14, da z 4 a 6,4
const NEL_CORRIDOIO := Vector3(2.75, 0.0, 5.2)
const CONDOTTO_X := Vector2(-3.0, -2.0)                  # il passaggio alto 1,1 m sta fra queste x
const GRADINO_X := -6.0                                   # da qui verso ovest il pavimento è 20 cm più alto
const PIEDE_SCALA := Vector3(13.6, 0.0, 4.6)
const SCALA_X := Vector2(14.0, 19.6)                      # 20 pedate da 28 cm, larga 1,2 m (z 4,0–5,2)
const BALLATOIO := Vector3(20.6, 3.5, 4.6)
const PIEDE_RAMPA := Vector3(13.6, 0.0, 5.8)              # rampa liscia accanto (z 5,2–6,4), sale di 1 m in 3 m

var radice: Node3D


func costruisci(r: Node3D, con_modelli: bool = true) -> void:
	radice = r
	# --- cella
	_pavimento(Vector3(-0.2, -0.3, -0.2), Vector3(3.7, 0.0, 4.0))
	_soffitto(Vector3(-0.2, ALTO, -0.2), Vector3(3.7, ALTO + 0.3, 4.0))
	_muro(Vector3(-SPESSORE, 0, -SPESSORE), Vector3(3.5 + SPESSORE, ALTO, 0.0))           # nord
	_muro(Vector3(-SPESSORE, 0, 0.0), Vector3(0.0, ALTO, 3.8))                            # ovest
	_muro(Vector3(3.5, 0, 0.0), Vector3(3.5 + SPESSORE, ALTO, 3.8))                       # est
	# sud, con la porta da 0,9 m (x 2,3–3,2) e l'architrave a 2,1 m
	_muro(Vector3(-SPESSORE, 0, 3.8), Vector3(2.3, ALTO, 4.0))
	_muro(Vector3(3.2, 0, 3.8), Vector3(3.5 + SPESSORE, ALTO, 4.0))
	_muro(Vector3(2.3, 2.1, 3.8), Vector3(3.2, ALTO, 4.0))
	_scatola(Vector3(2.3, 0.0, 3.8), Vector3(3.2, 0.12, 4.0), "cemento_scuro", true)     # soglia
	# --- corridoio (z 4,0–6,4), da x −8 a 14
	_pavimento(Vector3(-8.2, -0.3, 4.0), Vector3(14.0, 0.0, 6.6))
	_soffitto(Vector3(-8.2, ALTO, 4.0), Vector3(14.0, ALTO + 0.3, 6.6))
	_muro(Vector3(-8.2, 0, 3.8), Vector3(-SPESSORE, ALTO, 4.0))                           # nord, a ovest della cella
	_muro(Vector3(3.5 + SPESSORE, 0, 3.8), Vector3(14.0, ALTO, 4.0))                      # nord, a est della cella
	_muro(Vector3(-8.2, 0, 6.4), Vector3(14.0, ALTO, 6.6))                                # sud
	_muro(Vector3(-8.2, 0, 4.0), Vector3(-8.0, ALTO, 6.4))                                # ovest
	# passaggio alto 1,1 m: un condotto che riempie il corridoio da 1,1 m al soffitto
	_scatola(Vector3(CONDOTTO_X.x, 1.1, 4.0), Vector3(CONDOTTO_X.y, ALTO, 6.4), "acciaio_zincato", true)
	# gradino di 20 cm a ovest
	_scatola(Vector3(-8.0, 0.0, 4.0), Vector3(GRADINO_X, 0.2, 6.4), "cemento", true)
	# --- vano scala (x 14–23), doppia altezza
	_pavimento(Vector3(14.0, -0.3, 3.8), Vector3(23.2, 0.0, 6.6))
	_muro(Vector3(14.0, 0, 3.8), Vector3(23.2, 7.0, 4.0))                                 # nord
	_muro(Vector3(14.0, 0, 6.4), Vector3(23.2, 7.0, 6.6))                                 # sud
	_muro(Vector3(23.0, 0, 4.0), Vector3(23.2, 7.0, 6.4))                                 # est
	_muro(Vector3(14.0, ALTO, 4.0), Vector3(14.2, 7.0, 6.4))                              # sopra il corridoio
	_soffitto(Vector3(14.0, 7.0, 3.8), Vector3(23.2, 7.3, 6.6))
	# scala: 20 alzate da 17,5 cm, pedate da 28 cm, z 4,0–5,2
	for i in 20:
		var x0 := SCALA_X.x + i * 0.28
		_scatola(Vector3(x0, 0.0, 4.0), Vector3(x0 + 0.28, (i + 1) * 0.175, 5.2), "cemento", true)
	# ballatoio del primo piano: solaio da 3,2 a 3,5 m, da x 19,6 a 23
	_scatola(Vector3(SCALA_X.y, ALTO, 4.0), Vector3(23.0, 3.5, 6.4), "pavimento", true)
	# rampa liscia (z 5,2–6,4): sale di 1 m in 3 m, poi un pianerottolo
	_rampa(Vector3(14.0, 0.0, 5.2), Vector3(17.0, 1.0, 6.4))
	_scatola(Vector3(17.0, 0.0, 5.2), Vector3(18.0, 1.0, 6.4), "linoleum", true)
	# --- luci (senza ombre, come nel gioco)
	for p in [Vector3(1.75, 3.0, 1.9), Vector3(-5.0, 3.0, 5.2), Vector3(0.5, 3.0, 5.2), Vector3(6.0, 3.0, 5.2),
			Vector3(11.0, 3.0, 5.2), Vector3(16.5, 6.6, 5.2), Vector3(21.0, 6.6, 5.2)]:
		var l := Stile.lampada(6.0)
		l.position = p
		radice.add_child(l)
	if con_modelli:
		_modelli()


func _modelli() -> void:
	# letto a castello contro il muro ovest (il davanti dei modelli è +Z: lo si gira verso la stanza)
	_arredo("B1-letto-a-castello", Vector3(0.48, 0, 1.25), PI / 2.0, Vector3(0.92, 1.84, 1.97))
	_arredo("B2-armadietto-cella", Vector3(3.24, 0, 0.75), -PI / 2.0, Vector3(0.5, 1.85, 0.6), ["B2_Armadietto"])
	_arredo("B3-tavolo-cella", Vector3(1.9, 0, 0.3), 0.0, Vector3(1.26, 0.76, 0.52), ["B3_Tavolo"])
	_arredo("B3-tavolo-cella", Vector3(1.6, 0, 0.85), 0.0, Vector3(0.33, 0.46, 0.33), ["B3_Sgabello"])
	_arredo("B4-bagno-cella", Vector3(3.15, 0, 2.55), -PI / 2.0, Vector3(0.64, 0.8, 0.4), ["B4_WC"])
	_arredo("B4-bagno-cella", Vector3(3.25, 0, 1.75), -PI / 2.0, Vector3(0.44, 1.03, 0.49), ["B4_Lavabo"])


## Un modello con lo stile e una scatola di collisione grande quanto il suo ingombro (dimensioni già ruotate).
## `solo`: i pezzi del modello da tenere (i kit hanno più pezzi nell'origine).
func _arredo(nome: String, pos: Vector3, rot: float, ingombro: Vector3, solo: Array = []) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.add_to_group("arredi")
	n.position = pos
	radice.add_child(n)
	var m := Stile.modello(nome)
	if m:
		if not solo.is_empty():
			for c in m.get_children():
				if not String(c.name) in solo:
					m.remove_child(c)
					c.free()
		m.rotation.y = rot
		n.add_child(m)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Mondo.STRATO_MONDO
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = ingombro
	f.shape = b
	f.position.y = ingombro.y / 2.0
	corpo.add_child(f)
	n.add_child(corpo)
	return n


func _muro(a: Vector3, b: Vector3) -> void:
	_scatola(a, b, "intonaco", true, true)
	# zoccolo verde da 1,2 m solo sulle facce verso l'interno: basta un velo sopra la scatola
	var alto := minf(b.y, a.y + 1.2)
	if a.y < 0.01:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(b.x - a.x + 0.012, alto - a.y, b.z - a.z + 0.012)
		m.mesh = bm
		m.position = Vector3((a.x + b.x) / 2.0, (a.y + alto) / 2.0, (a.z + b.z) / 2.0)
		m.material_override = Stile.materiale_palette("zoccolo")
		radice.add_child(m)


func _pavimento(a: Vector3, b: Vector3) -> void:
	_scatola(a, b, "pavimento", true, true)


func _soffitto(a: Vector3, b: Vector3) -> void:
	_scatola(a, b, "intonaco", true, true)


func _scatola(a: Vector3, b: Vector3, colore: String, collisione: bool, vista: bool = false) -> Node3D:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Mondo.STRATO_MONDO | (Mondo.STRATO_VISTA if vista else 0)
	corpo.position = (a + b) / 2.0
	var size := (b - a).abs()
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = Stile.materiale_palette(colore)
	corpo.add_child(m)
	if collisione:
		var f := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = size
		f.shape = s
		corpo.add_child(f)
	radice.add_child(corpo)
	return corpo


## Una rampa liscia piena (prisma) da `a` (in basso, lato ovest) a `b` (in alto, lato est), larga quanto z.
func _rampa(a: Vector3, b: Vector3) -> void:
	var p := PackedVector3Array([
		Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z),
		Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z),
	])
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Mondo.STRATO_MONDO
	var f := CollisionShape3D.new()
	var s := ConvexPolygonShape3D.new()
	s.points = p
	f.shape = s
	corpo.add_child(f)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in [[0, 2, 1], [3, 4, 5], [0, 3, 5], [0, 5, 2], [1, 2, 5], [1, 5, 4], [0, 1, 4], [0, 4, 3]]:
		for i in t:
			st.add_vertex(p[i])
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = Stile.materiale_palette("linoleum")
	corpo.add_child(m)
	radice.add_child(corpo)
