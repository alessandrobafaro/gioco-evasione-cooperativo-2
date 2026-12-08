extends Node3D
## Arredi — i modelli nelle stanze (vedi ARCHITETTURA.md, sezione «arredi»).
##
## In _ready() legge res://dati/arredi.json e mette ogni arredo sotto il nodo del suo piano (Piano_s, Piano_pt, …):
##   Arredi
##   ├─ Piano_pt
##   │  └─ <id>  (Node3D, gruppo "arredi", meta "modello", "nodo", "etichette", "piano", "fonte"; davanti verso -Z)
##   │     ├─ <nodo del modello>   (es. B1_LettoACastello, girato di 180°: nel glb il davanti è +Z)
##   │     │  └─ parti mobili e biancheria con i loro nomi (B1_MaterassoSotto, B2_Anta, …)
##   │     └─ Collisione  (StaticBody3D su Mondo.STRATO_MONDO, più STRATO_VISTA se è alto più di 1,5 m)
##   ├─ Punti
##   │  └─ <id>  (Marker3D, gruppo "arredi_punti"): punti segnati per le regole (porte dell'edificio, botole, …)
##   └─ Ombre
##      └─ Ombre_<piano>  (Node3D: lo mostra e lo nasconde mostra_piano)
##         ├─ Macchie     (MultiMeshInstance3D: le macchie morbide sotto gli arredi appoggiati a terra, vedi sotto;
##         │               lo mostra e lo nasconde l'opzione «occlusione_ambientale»)
##         └─ Dettagli    (MultiMeshInstance3D: le macchie delle cose posate sugli arredi, vedi sotto; come Macchie)
##
## quota_appoggio(piano, x, y, da, a): il piano di seduta o il materasso sotto un punto (vedi la funzione).
##
## Le voci di arredi.json (le scrive strumenti/arredi/genera.js) hanno i campi del contratto
## { id, modello, nodo, piano, x, y, dir, alza, collisione, etichette } e, in più:
##   collisione  "scatola" (l'ingombro del modello), "nessuna", o una lista di scatole nello spazio del modello
##               ["scatola", cx, cy, cz, larghezza X, altezza Y, profondità Z] (tavoli con gli sgabelli, gabbie, cella frigo);
##   scala       [sx, sy, sz], facoltativa; sx negativo = modello specchiato (i letti delle celle nord); i nodi
##               con «Scritta» nel nome si spostano ma non si specchiano (la gabbia degli attrezzi, D3_Scritta);
##               si moltiplica per la scala delle proporzioni (sotto);
##   togli       nomi di nodi del modello da togliere (la parete in comune fra due box doccia);
##   ingombro    il rettangolo di pianta [x, y, w, h] (o il cerchio [x, y, r]) che l'arredo rappresenta;
##   fonte       "pianta" (ingombro di piante.json), "dettaglio" (solo nelle tavole di gen3.js: la simulazione non lo
##               conosce), "aggiunto" (estintori, cartelli, lettori di badge, cestini, oggetti di scena).
## Proporzioni (res://dati/proporzioni.json, ARCHITETTURA.md «La statura delle persone»): ogni arredo è alto
## Mondo.SCALA_ALTEZZE volte la sua misura vera; «solo_altezza» (1, K, 1: l'ingombro in pianta resta, il modo di chi non
## è nominato) o «uniforme» (K, K, K); l'«alza» di arredi.json si moltiplica per K (quello che sta sopra un arredo resta
## appoggiato); «soffitto» [da, fino]: le mesh si allungano sopra «da» perché quello che sta sopra «fino» (condotti,
## tubi, tiranti) resti dov'era, al soffitto. La quota dei sedili, dei materassi e dei piani segue da sé (i triangoli).
## Le soglie in altezza (ALTEZZA_VISTA, SENZA_COLLISIONE) hanno la stessa scala: si comportano come prima.
## I modelli vengono da Stile.modello() una volta per file; ogni arredo ne è una copia, che condivide mesh e materiali.
## Ombre di contatto (l'occlusione ambientale ferma di Stile, src/stile/ombre.gd): sotto ogni arredo appoggiato a terra
## una macchia morbida a rettangolo arrotondato, grande quanto il suo ingombro. Più scura e stretta sotto chi ha la
## base piena (armadietti, lavatrici, distributori, banconi), più chiara e larga sotto chi sta sulle gambe (tavoli,
## letti, sgabelli, panche): lo dicono i triangoli del modello (_classe). Niente sotto quello che è appeso o posato
## sopra un altro arredo (alza > 0), sotto i tappeti e sotto le strutture aperte (la gabbia degli attrezzi).
## Un MultiMesh per piano (Ombre/Ombre_<piano>/Macchie, con lo strato del piano). I carrelli hanno invece la macchia come
## figlio ("Ombra"), così la portano con sé quando sono spinti; e se un altro arredo si sposta, si nasconde o sparisce
## (le regole, Movimenti.spingibile), entro CONTROLLO_OMBRE secondi la sua macchia ferma si spegne (e si riaccende se
## torna visibile allo stesso posto); se è stato spinto sul pavimento ne prende una figlia: nessuna macchia resta
## indietro sul pavimento, nessuna va per aria.
## Ombre dei dettagli (_metti_dettagli): le cose posate dentro i modelli (libri, cassette, pentole, gli oggetti sulle
## scrivanie) hanno la loro macchia sul piano su cui poggiano, dalle righe di dati/macchie-modelli.json (ricavate dalla
## geometria da src/arredi/macchie_modelli.gd); un arredo posato su un altro (alza > 0) ha le macchie dei pezzi della sua
## base sul piano che i raggi trovano sotto (_sostegno). Un MultiMesh per piano (Ombre/Ombre_<piano>/Dettagli); i
## carrelli le portano con sé (Ombre.aggiungi_cosa). Si spengono con l'arredo (e con quello sotto); quelle delle parti
## figlie (le pile della lavanderia, le parti che fanno le veci di un oggetto) solo finché la parte si vede ed è al
## suo posto (_controlla_parti). Niente macchia ai pezzi che il taglio della vista isometrica apre (_taglia).
## Gli oggetti piccoli smettono di essere disegnati da lontano (visibility range), così i 32 blocchi di celle e le
## decine di tavoli costano poco quando non si vedono. Le superfici di colore pieno di ogni modello sono unite in una
## (Stile.unisci_superfici) e ogni piano ha il suo strato di resa (Visibilita.CONTENUTO): la telecamera disegna solo
## gli arredi dei piani che si possono vedere. Nodi, nomi e visibilità restano quelli di sempre.

const Unione := preload("res://src/stile/unione.gd")
const Visibilita := preload("res://src/edificio/visibilita.gd")
const FILE := "res://dati/arredi.json"
const FILE_PUNTI := "res://dati/arredi-punti.json"
const FILE_PROPORZIONI := "res://dati/proporzioni.json"
const _Mondo := preload("res://src/nucleo/mondo.gd")
const K: float = _Mondo.SCALA_ALTEZZE
const ALTEZZA_VISTA := 1.5 * K          # più alti di così bloccano anche lo sguardo
const SENZA_COLLISIONE := 1.8 * K       # quello che comincia più in alto di così (appeso) non ha collisione
## distanza oltre la quale un pezzo non si disegna più, secondo il suo lato più lungo
const DISTANZE := [[0.3, 14.0], [0.7, 24.0], [1.6, 40.0]]
## Le macchie sotto gli arredi: [forza, sfumatura in m] per la base piena e per le gambe.
const OMBRA_PIENA := [0.42, 0.07]
const OMBRA_GAMBE := [0.24, 0.16]
## Le altezze (m sopra la base) dei raggi con cui _classe guarda se un arredo è pieno fino a terra.
const ALTEZZE_CLASSE := [0.03, 0.06, 0.10, 0.15, 0.20]
## Ogni quanti secondi si guarda se un arredo con la macchia ferma si è spostato o è sparito.
const CONTROLLO_OMBRE := 0.2
const _Ombre := preload("res://src/stile/ombre.gd")
const _Solai := preload("res://src/edificio/solai.gd")
const _Decori := preload("res://src/arredi/decori.gd")
const _Tempo := preload("res://src/arredi/tempo.gd")
const _MacchieModelli := preload("res://src/arredi/macchie_modelli.gd")
## Un arredo posato su un altro (alza > 0) cerca il piano sotto i pezzi della sua base fino a tanto (m) sotto: la pentola
## sulla griglia del fornello sta 7 cm sopra il piano di cottura. Le quote dei raggi a meno di APPOGGIO_LIVELLO sono
## lo stesso piano.
const APPOGGIO_SOTTO := 0.1
const APPOGGIO_LIVELLO := 0.005
## I raggi partono tanto sopra la base: un modello può affondare un poco nel suo piano (il registratore di cassa, 2 cm).
const APPOGGIO_DENTRO := 0.04

var statistiche := {}

var _per_id := {}
var _per_etichetta := {}
var _scene := {}            # modello → nodo radice del glb (con i figli prototipo)
var _prototipi := {}        # "modello|nodo" → Node3D
var _ingombri := {}         # "modello|nodo" → AABB nello spazio del modello
var _forme := {}            # "x,y,z" → BoxShape3D condivisa
var _specchiati := {}       # "modello|nodo" → prototipo specchiato sull'asse X
var _triangoli := {}        # Mesh → triangoli
var _appoggi := {}          # arredo → [global_transform, ingombro nel mondo, MeshInstance3D] (per quota_appoggio)
var _triangoli_mesh := {}   # Mesh → TriangleMesh (per quota_appoggio)
var _proporzioni := {}      # "modello|nodo" → { modo, soffitto } (dati/proporzioni.json)
var _predefinito := "solo_altezza"
var _allungati := {}        # "modello|nodo" → prototipo con le mesh allungate fino al soffitto
var _classi := {}           # "modello|nodo" → "pieno", "gambe" o "" (vedi _classe)
var _da_ombreggiare: Array = []     # [arredo, voce di arredi.json, chiave del prototipo usato] (durante costruisci)
var _ombre_ferme: Array = []        # [arredo, MultiMesh, indice, transform, visibile, macchia locale, finita]
var _buffer_ombre := {}             # MultiMesh delle macchie ferme → il suo buffer (per spegnerne una senza rileggerlo)
var _attesa_ombre := 0.0
var _da_dettagliare: Array = []     # [arredo, voce di arredi.json, chiave del prototipo usato, alza] (durante costruisci)
var _dettagli_fermi: Array = []     # [arredo, MultiMesh, primo indice, forze, transform, visibile, finita, modello,
									#  sostegno o null, transform del sostegno, parti [[indice, parte, transform a
									#  riposo]], spente (PackedByteArray: 1 per le macchie delle parti spente)]
var _dettagli_locali := {}          # arredo → le macchie dei suoi dettagli nel riferimento del modello (Ombre.aggiungi_cosa)
var _sostegni := {}                 # piano → { "celle": Vector2i → [arredi], "box": arredo → AABB } (durante costruisci)
var _forme_sostegno := {}           # arredo → [[TriangleMesh, dal piano alla mesh, dalla mesh al piano]] (durante costruisci)
var _tagliati := 0                  # i dettagli senza macchia perché il taglio della vista li apre (durante costruisci)


func _ready() -> void:
	costruisci()


## Rifà tutto da capo (lo chiama _ready).
func costruisci() -> void:
	var t0 := Time.get_ticks_usec()
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_per_id.clear()
	_per_etichetta.clear()
	_appoggi.clear()
	_da_ombreggiare.clear()
	_ombre_ferme.clear()
	_buffer_ombre.clear()
	_da_dettagliare.clear()
	_dettagli_fermi.clear()
	_dettagli_locali.clear()
	var voci: Array = _leggi(FILE)
	_leggi_proporzioni()
	var piani := {}
	for p in Mondo.PIANI:
		var n := Node3D.new()
		n.name = "Piano_" + p
		add_child(n)
		piani[p] = n
	var fatti := 0
	for v in voci:
		Rete.respira()
		var a := _crea(v)
		if a == null:
			continue
		(piani.get(String(v.get("piano", "pt")), piani["pt"]) as Node3D).add_child(a)
		fatti += 1
	# lo strato di resa del piano: la telecamera disegna solo i piani che si possono vedere (Edificio/Visibilita)
	for p in piani:
		if Visibilita.CONTENUTO.has(p):
			Visibilita.etichetta(piani[p], Visibilita.CONTENUTO[p])
	var cont_punti := Node3D.new()
	cont_punti.name = "Punti"
	add_child(cont_punti)
	for v in _leggi(FILE_PUNTI):
		cont_punti.add_child(_crea_punto(v))
	var t_ombre := Time.get_ticks_usec()
	Rete.respira()
	var ombre := _metti_ombre(piani)
	Rete.respira()
	ombre["ms"] = (Time.get_ticks_usec() - t_ombre) / 1000.0
	var t_dettagli := Time.get_ticks_usec()
	var dettagli := _metti_dettagli(piani)
	dettagli["ms"] = (Time.get_ticks_usec() - t_dettagli) / 1000.0
	Rete.respira()
	# i decori dei muri fusi per riquadro (dopo le ombre, che si misurano sulle mesh degli arredi) e le cose che
	# cambiano con l'ora (lancette, lavagna del menù, cartelli del pavimento bagnato): src/arredi/decori.gd e tempo.gd
	var t_decori := Time.get_ticks_usec()
	var tempo := _Tempo.new()
	tempo.name = "Tempo"
	add_child(tempo)
	tempo.prepara(self, piani)
	var decori := _Decori.unisci(con_etichetta(_Decori.ETICHETTA), piani, get_parent().get_node_or_null("Edificio") if get_parent() else null)
	for p in piani:
		for nome in ["Decori", _Tempo.CONTENITORE]:
			if Visibilita.CONTENUTO.has(p) and (piani[p] as Node3D).has_node(nome):
				Visibilita.etichetta((piani[p] as Node3D).get_node(nome), Visibilita.CONTENUTO[p])
	decori["ms"] = (Time.get_ticks_usec() - t_decori) / 1000.0
	# la vista isometrica taglia gli arredi alti: quelli che il taglio attraversa hanno la testa chiusa, quelli tutti
	# sopra non si disegnano nemmeno quando si guarda il loro piano (Visibilita.ALTI)
	Stile.prepara_sezioni(self)
	var alti := Visibilita.segna_alti(self)
	for k in _scene:
		(_scene[k] as Node).free()
	for k in _specchiati:
		(_specchiati[k] as Node).free()
	for k in _allungati:
		(_allungati[k] as Node).free()
	_scene.clear()
	_prototipi.clear()
	_specchiati.clear()
	_allungati.clear()
	statistiche = _conta(Time.get_ticks_usec() - t0, fatti, voci.size())
	statistiche["ombre"] = ombre
	statistiche["dettagli"] = dettagli
	statistiche["decori"] = decori
	statistiche["alti"] = alti


## L'arredo (o il punto) con quell'id, o null.
func trova(id: String) -> Node3D:
	return _per_id.get(id)


## Tutti gli arredi (e i punti) che hanno quell'etichetta.
func con_etichetta(etichetta: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.assign(_per_etichetta.get(etichetta, []))
	return out


## Mostra o nasconde gli arredi di un piano (per chi vuole disegnare solo il piano dove sta la telecamera).
func mostra_piano(piano: String, si: bool) -> void:
	var n := get_node_or_null("Piano_" + piano) as Node3D
	if n:
		n.visible = si
	var o := get_node_or_null("Ombre/Ombre_" + piano) as Node3D
	if o:
		o.visible = si


## La quota, sopra il pavimento del piano, della superficie di arredo più alta sotto il punto di pianta (x, y),
## cercata scendendo da `da` fino ad `a` metri sopra il pavimento; NAN se lì non c'è niente. Guarda i triangoli dei
## modelli, non le scatole di collisione (troppo grossolane): serve a mettere chi siede sul sedile e chi è sdraiato
## sul materasso (Popolazione). Gli arredi si spostano solo se spinti (i carrelli): l'ingombro si ricalcola.
func quota_appoggio(piano: String, x: float, y: float, da: float, a: float) -> float:
	var n := get_node_or_null("Piano_" + piano) as Node3D
	if n == null:
		return NAN
	var q0 := float(Mondo.QUOTA.get(piano, 0.0))
	var inizio := Vector3(x, q0 + da, y)
	var fine := Vector3(x, q0 + a, y)
	var migliore := NAN
	for ar: Node3D in n.get_children():
		var voce: Array = _appoggi.get(ar, [])
		if voce.is_empty() or not (voce[0] as Transform3D).is_equal_approx(ar.global_transform):
			voce = [ar.global_transform, _ingombro_mondo(ar), ar.find_children("*", "MeshInstance3D", true, false)]
			_appoggi[ar] = voce
		var box: AABB = voce[1]
		if x < box.position.x or x > box.end.x or y < box.position.z or y > box.end.z \
				or box.position.y > inizio.y or box.end.y < fine.y:
			continue
		for mi: MeshInstance3D in voce[2]:
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			if not _triangoli_mesh.has(mi.mesh):
				_triangoli_mesh[mi.mesh] = mi.mesh.generate_triangle_mesh()
			var tm: TriangleMesh = _triangoli_mesh[mi.mesh]
			if tm == null:
				continue
			var inv := mi.global_transform.affine_inverse()
			var r := tm.intersect_segment(inv * inizio, inv * fine)
			if r.is_empty():
				continue
			var h := (mi.global_transform * (r["position"] as Vector3)).y - q0
			if is_nan(migliore) or h > migliore:
				migliore = h
	return migliore


func _ingombro_mondo(ar: Node3D) -> AABB:
	var out := AABB()
	var vuoto := true
	for mi: MeshInstance3D in ar.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		out = b if vuoto else out.merge(b)
		vuoto = false
	return out


# ------------------------------------------------------------------------------------------------ costruzione

func _crea(v: Dictionary) -> Node3D:
	var modello := String(v.get("modello", ""))
	var nodo := String(v.get("nodo", ""))
	var proto := _prototipo(modello, nodo)
	if proto == null:
		push_warning("Arredi: %s: manca %s/%s" % [v.get("id"), modello, nodo])
		return null
	var a := Node3D.new()
	a.name = String(v["id"])
	var piano := String(v.get("piano", "pt"))
	var alza := float(v.get("alza", 0.0)) * K
	a.position = Mondo.a_mondo(piano, float(v["x"]), float(v["y"]), alza)
	a.rotation.y = Mondo.rot_y(float(v.get("dir", 0.0)))
	var sc := _scala(v)
	var chiave := modello + "|" + nodo
	if _proporzione(chiave).has("soffitto"):
		var s0: Array = _proporzione(chiave)["soffitto"]
		proto = _allungato(chiave, proto, float(s0[0]), float(s0[1]))
		chiave += "|allungato"
	if sc.x < 0.0:
		proto = _specchiato(chiave, proto)
	var m: Node3D = proto.duplicate()
	m.rotation.y = PI        # nel glb il davanti è +Z, nel nodo di gioco è -Z
	m.scale = sc.abs()
	for t in v.get("togli", []):
		var via := m.find_child(String(t), true, false)
		if via:
			via.get_parent().remove_child(via)
			via.free()
	a.add_child(m)
	var corpo := _collisione(v, chiave, sc, alza)
	if corpo:
		a.add_child(corpo)
	var et := PackedStringArray(v.get("etichette", []))
	a.set_meta("modello", modello)
	a.set_meta("nodo", nodo)
	a.set_meta("etichette", et)
	a.set_meta("piano", piano)
	a.set_meta("fonte", String(v.get("fonte", "")))
	a.add_to_group("arredi")
	_indicizza(a, et)
	if alza <= 0.0:
		_da_ombreggiare.append([a, v, chiave])
	_da_dettagliare.append([a, v, chiave, alza])
	return a


func _crea_punto(v: Dictionary) -> Marker3D:
	var p := Marker3D.new()
	p.name = String(v["id"])
	var piano := String(v.get("piano", "pt"))
	p.position = Mondo.a_mondo(piano, float(v["x"]), float(v["y"]), float(v.get("alza", 0.0)) * K)
	p.rotation.y = Mondo.rot_y(float(v.get("dir", 0.0)))
	var et := PackedStringArray(v.get("etichette", []))
	p.set_meta("etichette", et)
	p.set_meta("piano", piano)
	if v.has("porta"):
		p.set_meta("porta", String(v["porta"]))
	if v.has("nota"):
		p.set_meta("nota", String(v["nota"]))
	p.add_to_group("arredi_punti")
	_indicizza(p, et)
	return p


func _indicizza(n: Node3D, et: PackedStringArray) -> void:
	if _per_id.has(String(n.name)):
		push_warning("Arredi: id doppio %s" % n.name)
	_per_id[String(n.name)] = n
	for e in et:
		if not _per_etichetta.has(e):
			_per_etichetta[e] = []
		_per_etichetta[e].append(n)


func _scala(v: Dictionary) -> Vector3:
	var s: Array = v.get("scala", [1, 1, 1])
	return Vector3(float(s[0]), float(s[1]), float(s[2])) * scala_proporzioni(String(v.get("modello", "")) + "|" + String(v.get("nodo", "")))


## La scala delle proporzioni di un arredo ("modello|nodo"): (1, K, 1) o (K, K, K), vedi dati/proporzioni.json;
## «ritocco» moltiplica l'altezza dei modelli che sono già più alti del vero (le sedute di alcune sedie).
func scala_proporzioni(chiave: String) -> Vector3:
	if _proporzioni.is_empty():
		_leggi_proporzioni()
	var p := _proporzione(chiave)
	var r := float(p.get("ritocco", 1.0))
	match String(p.get("modo", _predefinito)):
		"uniforme":
			return Vector3(K, K * r, K)
		"fisso":
			return Vector3(1.0, r, 1.0)
	return Vector3(1.0, K * r, 1.0)


func _proporzione(chiave: String) -> Dictionary:
	var m: Dictionary = _proporzioni.get("modelli", {})
	# «modello|*»: per i nodi di quel modello che non hanno una voce loro
	return m.get(chiave, m.get(chiave.get_slice("|", 0) + "|*", {}))


func _leggi_proporzioni() -> void:
	var f := FileAccess.open(FILE_PROPORZIONI, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	if not d is Dictionary:
		push_error("Arredi: non trovo %s" % FILE_PROPORZIONI)
		d = {"modelli": {}}
	_proporzioni = d
	_predefinito = String(d.get("predefinito", "solo_altezza"))


# Il prototipo con le mesh allungate verso il soffitto ("soffitto": [da, fino] in proporzioni.json), una volta sola.
# Il nodo dell'arredo ha poi la scala K in altezza: qui la quota y (nel riferimento del prototipo) diventa g(y), con
# g(y) = y fino a «da» (scalato come il resto), g(y) = y / K da «fino» in su (dopo la scala resta dov'era) e una retta in
# mezzo. Le parti mobili e i posti degli oggetti stanno sotto «da» e non cambiano.
func _allungato(chiave: String, proto: Node3D, da: float, fino: float) -> Node3D:
	if _allungati.has(chiave):
		return _allungati[chiave]
	var p: Node3D = proto.duplicate()
	var fatte := {}
	for mi: MeshInstance3D in [p] + p.find_children("*", "MeshInstance3D", true, false) if p is MeshInstance3D else p.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != p and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var k := "%d|%s" % [mi.mesh.get_instance_id(), var_to_str(xf)]
		if not fatte.has(k):
			var inv := xf.affine_inverse()
			var vertice := func(q: Vector3) -> Vector3:
				var r := xf * q
				r.y = allunga_quota(r.y, da, fino)
				return inv * r
			var normale := func(q: Vector3, nn: Vector3) -> Vector3:
				# la normale con la pendenza di g nel punto (la scala in altezza va divisa)
				var y := (xf * q).y
				var d := 1.0 if y <= da else (1.0 / K if y >= fino else (fino / K - da) / (fino - da))
				var nr := xf.basis * nn
				nr.y /= d
				return (inv.basis * nr).normalized()
			fatte[k] = _trasforma_mesh(mi.mesh, vertice, normale)
		mi.mesh = fatte[k]
	_allungati[chiave] = p
	_ingombri[chiave + "|allungato"] = _aabb(p, Transform3D.IDENTITY)
	return p


## g(y) di _allungato.
static func allunga_quota(y: float, da: float, fino: float) -> float:
	if y <= da:
		return y
	if y >= fino:
		return y / K
	return da + (y - da) * (fino / K - da) / (fino - da)


# Il pezzo `nodo` del file `modello`, preparato una volta: le copie condividono mesh e materiali.
func _prototipo(modello: String, nodo: String) -> Node3D:
	var chiave := modello + "|" + nodo
	if _prototipi.has(chiave):
		return _prototipi[chiave]
	if not _scene.has(modello):
		var s: Node3D = Stile.modello(modello)
		if s == null:
			return null
		Stile.unisci_superfici(s)
		_scene[modello] = s
	var radice: Node3D = _scene[modello]
	var p: Node3D = radice.get_node_or_null(NodePath(nodo)) if nodo != "" else (radice.get_child(0) if radice.get_child_count() == 1 else null)
	if p == null:
		return null
	p.transform = Transform3D.IDENTITY
	_prepara(p)
	_prototipi[chiave] = p
	_ingombri[chiave] = _aabb(p, Transform3D.IDENTITY)
	return p


# "scala" con la X negativa vuol dire specchiato. Una scala negativa sul nodo farebbe vedere le facce dal di dentro (nel
# renderer Compatibility i modelli diventano neri): si fa invece una copia del prototipo con le mesh specchiate davvero
# (vertici e normali con la X cambiata di segno, triangoli girati), una volta sola, che le copie condividono.
# Le parti mobili restano al loro posto specchiato: chi le ruota attorno a Y o a Z deve cambiare il segno dell'angolo
# (attorno a X no: il materasso del letto a castello si alza come prima).
func _specchiato(chiave: String, proto: Node3D) -> Node3D:
	if _specchiati.has(chiave):
		return _specchiati[chiave]
	var p: Node3D = proto.duplicate()
	var mesh_fatte := {}
	_specchia_nodo(p, true, mesh_fatte)
	_specchiati[chiave] = p
	if not _ingombri.has(chiave) and _ingombri.has(chiave.trim_suffix("|allungato")):
		_ingombri[chiave] = _aabb(p, Transform3D.IDENTITY)
	return p


func _specchia_nodo(n: Node, radice: bool, fatte: Dictionary) -> void:
	if n is Node3D and not radice and String(n.name).contains("Scritta"):
		# le scritte (D3_Scritta, il cartello ATTREZZI) si spostano dove va il loro posto ma non si specchiano:
		# si leggono sempre per il verso giusto
		var ts := (n as Node3D).transform
		ts.origin.x = -ts.origin.x
		(n as Node3D).transform = ts
		return
	if n is Node3D and not radice:
		var t := (n as Node3D).transform
		var m := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
		t.basis = m * t.basis * m
		t.origin.x = -t.origin.x
		(n as Node3D).transform = t
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mi := n as MeshInstance3D
		if not fatte.has(mi.mesh):
			fatte[mi.mesh] = _specchia_mesh(mi.mesh)
		mi.mesh = fatte[mi.mesh]
	for c in n.get_children():
		_specchia_nodo(c, false, fatte)


func _specchia_mesh(m: Mesh) -> ArrayMesh:
	return _trasforma_mesh(m, func(q: Vector3) -> Vector3: return Vector3(-q.x, q.y, q.z),
		func(_q: Vector3, nn: Vector3) -> Vector3: return Vector3(-nn.x, nn.y, nn.z), true)


# Una copia della mesh con i vertici mossi da `vertice(q)` e le normali da `normale(q, n)`; `specchia`: i triangoli si
# girano (e le tangenti) perché le facce restino davanti. Tiene gli altri attributi (anche quelli delle superfici unite)
# e i livelli di dettaglio (ImporterMesh).
func _trasforma_mesh(m: Mesh, vertice: Callable, normale: Callable, specchia := false) -> ArrayMesh:
	var im := ImporterMesh.from_mesh(m)
	var out := ArrayMesh.new()
	for i in im.get_surface_count():
		var arr := im.get_surface_arrays(i)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var prima := v.duplicate()
		for k in v.size():
			v[k] = vertice.call(v[k])
		arr[Mesh.ARRAY_VERTEX] = v
		if arr[Mesh.ARRAY_NORMAL] != null:
			var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for k in nn.size():
				nn[k] = normale.call(prima[k], nn[k])
			arr[Mesh.ARRAY_NORMAL] = nn
		if specchia and arr[Mesh.ARRAY_TANGENT] != null:
			var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
			for k in range(0, tg.size(), 4):
				tg[k] = -tg[k]
				tg[k + 3] = -tg[k + 3]
			arr[Mesh.ARRAY_TANGENT] = tg
		if specchia and arr[Mesh.ARRAY_INDEX] != null:
			arr[Mesh.ARRAY_INDEX] = _gira_triangoli(arr[Mesh.ARRAY_INDEX])
		var lods := {}
		for l in im.get_surface_lod_count(i):
			var ind := im.get_surface_lod_indices(i, l)
			lods[im.get_surface_lod_size(i, l)] = _gira_triangoli(ind) if specchia else ind
		out.add_surface_from_arrays(im.get_surface_primitive_type(i), arr, [], lods, Unione.flag_formato(im.get_surface_format(i)))
		out.surface_set_material(i, im.get_surface_material(i))
		out.surface_set_name(i, im.get_surface_name(i))
	return out


func _gira_triangoli(idx: PackedInt32Array) -> PackedInt32Array:
	for k in range(0, idx.size() - 2, 3):
		var a := idx[k + 1]
		idx[k + 1] = idx[k + 2]
		idx[k + 2] = a
	return idx


# Distanze di disegno e ombre dei pezzi piccoli, una volta sul prototipo.
func _prepara(n: Node) -> void:
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		var lato := 0.0
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			var s := (g as MeshInstance3D).mesh.get_aabb().size
			lato = maxf(s.x, maxf(s.y, s.z))
		for d in DISTANZE:
			if lato < float(d[0]):
				g.visibility_range_end = float(d[1])
				g.visibility_range_end_margin = 1.0
				break
		if lato < 0.3:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_prepara(c)


func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var vuoto := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out = xf * (n as MeshInstance3D).mesh.get_aabb()
		vuoto = false
	for c in n.get_children():
		if c is Node3D:
			var a := _aabb(c, xf * (c as Node3D).transform)
			if a.size != Vector3.ZERO:
				out = a if vuoto else out.merge(a)
				vuoto = false
	return out


# Collisione ferma: "scatola" (l'ingombro del modello), "nessuna", oppure una lista di scatole nello spazio del
# modello: ["scatola", cx, cy, cz, larghezza, altezza, profondità].
func _collisione(v: Dictionary, chiave: String, sc: Vector3, alza: float) -> StaticBody3D:
	var c: Variant = v.get("collisione", "scatola")
	var scatole := []          # [centro nel modello, dimensioni]
	if c is String:
		if c == "nessuna":
			return null
		var a: AABB = _ingombri.get(chiave, AABB())
		var y0 := maxf(a.position.y, -alza / maxf(sc.y, 0.001))     # non sotto il pavimento
		var y1 := a.end.y
		if a.size == Vector3.ZERO or y1 - y0 < 0.05 or y0 * sc.y + alza > SENZA_COLLISIONE:
			return null
		scatole.append([Vector3(a.get_center().x, (y0 + y1) / 2.0, a.get_center().z), Vector3(a.size.x, y1 - y0, a.size.z)])
	elif c is Array:
		for f in c:
			if f is Array and f.size() == 7 and String(f[0]) == "scatola":
				scatole.append([Vector3(f[1], f[2], f[3]), Vector3(f[4], f[5], f[6])])
	if scatole.is_empty():
		return null
	var corpo := StaticBody3D.new()
	corpo.name = "Collisione"
	corpo.collision_mask = 0
	var cima := 0.0
	for s in scatole:
		var centro: Vector3 = s[0]
		var dim: Vector3 = (s[1] as Vector3) * sc.abs()
		var cs := CollisionShape3D.new()
		cs.shape = _forma(dim)
		# dallo spazio del modello a quello dell'arredo: scala, poi mezzo giro attorno a Y
		cs.position = Vector3(-centro.x * sc.x, centro.y * sc.y, -centro.z * sc.z)
		corpo.add_child(cs)
		cima = maxf(cima, alza + cs.position.y + dim.y / 2.0)
	corpo.collision_layer = Mondo.STRATO_MONDO | (Mondo.STRATO_VISTA if cima > ALTEZZA_VISTA else 0)
	return corpo


func _forma(dim: Vector3) -> BoxShape3D:
	var k := "%.3f,%.3f,%.3f" % [dim.x, dim.y, dim.z]
	if not _forme.has(k):
		var b := BoxShape3D.new()
		b.size = dim
		_forme[k] = b
	return _forme[k]


func _leggi(percorso: String) -> Array:
	var f := FileAccess.open(percorso, FileAccess.READ)
	if f == null:
		push_error("Arredi: non trovo %s" % percorso)
		return []
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Array else []


# ------------------------------------------------------------------------------------------------ ombre di contatto

# Le macchie sotto gli arredi appena creati (_da_ombreggiare): un MultiMesh per piano in Ombre/Ombre_<piano>, una
# macchia figlia per i carrelli. Restituisce quante macchie per piano (più "figlie").
func _metti_ombre(piani: Dictionary) -> Dictionary:
	var conta := {"figlie": 0}
	var per_piano := {}
	for d in _da_ombreggiare:
		var a: Node3D = d[0]
		var v: Dictionary = d[1]
		Rete.respira()
		var locale := _macchia_locale(a, String(v.get("modello", "")) + "|" + String(v.get("nodo", "")), String(d[2]))
		if locale.is_empty():
			continue
		if String(a.name).contains("carrello"):
			_ombra_figlia(a, locale)
			conta["figlie"] += 1
			continue
		var piano := String(v.get("piano", "pt"))
		if not per_piano.has(piano):
			per_piano[piano] = []
		per_piano[piano].append([a, locale])
	_da_ombreggiare.clear()
	var cont := Node3D.new()
	cont.name = "Ombre"
	add_child(cont)
	for piano in per_piano:
		var lista: Array = per_piano[piano]
		var voci: Array = []
		var pianta: Dictionary = Mondo.piante.get("piani", {}).get(piano, {})
		var fin := _Solai.indice_finiture(pianta, piano)
		var sopra := _Ombre.SOPRA if not pianta.is_empty() else _Ombre.SOPRA_INCERTO   # senza pianta: sopra ogni finitura
		for e in lista:
			# la macchia ferma sta sul pavimento che si vede: la finitura più alta sotto il centro e i quattro angoli
			var xf: Transform3D = (e[0] as Node3D).transform * (e[1][0] as Transform3D)
			var alza := 0.0
			for t: Vector2 in [Vector2(0.5, 0.5), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				var p := xf * Vector3(t.x, 0, t.y)
				alza = maxf(alza, _Solai.alza_pavimento(fin, p.x, p.z))
			xf.origin.y += alza + sopra
			voci.append([xf, e[1][1]])
		# il contenitore del piano segue mostra_piano, il MultiMesh dentro l'opzione: le due cose non si pestano i piedi
		var cp := Node3D.new()
		cp.name = "Ombre_" + piano
		cont.add_child(cp)
		var n: MultiMeshInstance3D = Stile.ombre_contatto().nodo("Macchie", voci)
		cp.add_child(n)
		if Visibilita.CONTENUTO.has(piano):
			Visibilita.etichetta(n, Visibilita.CONTENUTO[piano])
		if piani.has(piano) and not (piani[piano] as Node3D).visible:
			cp.visible = false
		_buffer_ombre[n.multimesh] = _Ombre.buffer(voci)
		for i in lista.size():
			var a: Node3D = lista[i][0]
			_ombre_ferme.append([a, n.multimesh, i, a.global_transform if a.is_inside_tree() else a.transform, true, lista[i][1], false])
		conta[piano] = voci.size()
	return conta


# La macchia di un arredo nel suo riferimento ([Transform3D, Color] di Ombre.macchia), o [] se non ne vuole. Sta alla
# quota della base: chi la mette la alza sopra il pavimento.
func _macchia_locale(a: Node3D, base: String, chiave: String) -> Array:
	var classe := _classe(base)
	if classe == "" or a.get_child_count() == 0:
		return []
	var m := a.get_child(0) as Node3D
	var box: AABB = m.transform * (_ingombri.get(chiave, _ingombri.get(base, AABB())) as AABB)
	if box.size.x < 0.05 or box.size.z < 0.05 or box.size.y < 0.05 or box.position.y > 0.15:
		return []           # appeso, o piatto come un tappeto
	var dati: Array = OMBRA_PIENA if classe == "pieno" else OMBRA_GAMBE
	var b: float = dati[1]
	var c := box.get_center()
	return _Ombre.macchia(Vector3(c.x, 0.0, c.z), Vector3(box.size.x + 2.0 * b, 0, 0),
		Vector3(0, 0, box.size.z + 2.0 * b), float(dati[0]), b)


# Una macchia figlia dell'arredo (lo segue quando è spinto o portato altrove), con lo strato di resa del suo corpo.
# Va su pavimenti diversi: sta sopra la finitura più alta (SOPRA_INCERTO).
func _ombra_figlia(a: Node3D, locale: Array) -> void:
	var xf: Transform3D = locale[0]
	xf.origin.y += _Ombre.SOPRA_INCERTO / maxf(a.scale.y, 0.01)
	var n: MultiMeshInstance3D = Stile.ombre_contatto().nodo("Ombra", [[xf, locale[1]]])
	var corpo: GeometryInstance3D = null
	for g in a.find_children("*", "GeometryInstance3D", true, false):
		corpo = g
		break
	a.add_child(n)
	if corpo:
		n.layers = corpo.layers


# Le macchie ferme seguono i loro arredi (un controllo ogni CONTROLLO_OMBRE secondi):
#   - nascosto o fuori dall'albero: la macchia si spegne, e si riaccende quando torna visibile allo stesso posto;
#   - spostato (o messo sotto un altro genitore): la macchia ferma si spegne per sempre e, se l'arredo è ancora
#     dritto sul pavimento di prima (spinto, girato), ne prende una figlia che da lì in poi lo segue; se è stato
#     sollevato o rovesciato niente (una macchia figlia resterebbe per aria);
#   - liberato: la macchia si spegne per sempre.
func _process(dt: float) -> void:
	if _ombre_ferme.is_empty() and _dettagli_fermi.is_empty():
		return
	_attesa_ombre -= dt
	if _attesa_ombre > 0.0:
		return
	_attesa_ombre = CONTROLLO_OMBRE
	_controlla_dettagli()
	for voce in _ombre_ferme:
		if voce[6]:
			continue
		var a: Node3D = voce[0] if is_instance_valid(voce[0]) else null
		if a == null:
			_accendi_ferma(voce, false)
			voce[6] = true
			continue
		var vis := a.is_inside_tree() and a.is_visible_in_tree()
		if a.is_inside_tree() and not a.global_transform.is_equal_approx(voce[3]):
			_accendi_ferma(voce, false)
			voce[6] = true
			var xf := a.global_transform
			if xf.basis.y.normalized().dot(Vector3.UP) > 0.95 and absf(xf.origin.y - (voce[3] as Transform3D).origin.y) < 0.05:
				_ombra_figlia(a, voce[5])
		elif vis != bool(voce[4]):
			_accendi_ferma(voce, vis)
			voce[4] = vis


# Accende o spegne (forza 0) una macchia ferma. Si riscrive il buffer intero (poche decine di kB, e succede di rado):
# così non si rilegge dalla scheda e vale anche con il renderer finto delle prove senza schermo.
func _accendi_ferma(voce: Array, si: bool) -> void:
	var mm: MultiMesh = voce[1]
	var b: PackedFloat32Array = _buffer_ombre.get(mm, PackedFloat32Array())
	var k := int(voce[2]) * 16 + 12
	if k >= b.size():
		return
	b[k] = float((voce[5][1] as Color).r) if si else 0.0
	_buffer_ombre[mm] = b
	mm.buffer = b


# ------------------------------------------------------------------------------------------------ ombre dei dettagli

# Le macchie delle cose posate sui mobili (vedi src/arredi/macchie_modelli.gd e dati/macchie-modelli.json): per ogni
# arredo quelle dentro il suo modello (i libri sui ripiani, le cassette, gli oggetti sulla scrivania) e, se è posato su
# un altro arredo (alza > 0), quelle dei pezzi della sua base, sul piano che i raggi trovano sotto (_sostegno). Un
# MultiMesh per piano (Ombre/Ombre_<piano>/Dettagli, strato del contenuto del piano); i carrelli le portano con sé
# (Ombre.aggiungi_cosa, nel riferimento del modello). Restituisce quante per piano.
func _metti_dettagli(piani: Dictionary) -> Dictionary:
	var conta := {"carrelli": 0, "posati": 0, "senza_sostegno": 0, "senza": {}, "ricalcolati": [], "tagliati": 0, "parti": 0}
	_sostegni.clear()
	_forme_sostegno.clear()
	_tagliati = 0
	if _Ombre.dettagli_spenti():
		_da_dettagliare.clear()
		return conta
	var tabella: Dictionary = _MacchieModelli.leggi().get("modelli", {})
	var buone := {}            # modello → la tabella vale (la firma torna)
	var rifatte := {}          # "modello|nodo" → le righe ricalcolate qui
	var per_piano := {}        # piano → [[arredo, macchie (nel piano), modello, sostegno]]
	for d in _da_dettagliare:
		var a: Node3D = d[0]
		var v: Dictionary = d[1]
		var m := a.get_child(0) as Node3D if a.get_child_count() > 0 else null
		if m == null:
			continue
		var righe := _righe_dettagli(tabella, buone, rifatte, String(v.get("modello", "")), String(v.get("nodo", "")), conta)
		var dentro: Array = righe.get("dentro", [])
		var base: Array = righe.get("base", []) if float(d[3]) > 0.0 else []
		if dentro.is_empty() and base.is_empty():
			continue
		Rete.respira()
		var piano := String(v.get("piano", "pt"))
		var xf: Transform3D = a.transform * m.transform
		var specchiato := _scala(v).x < 0.0
		var soffitto: Array = _proporzione(String(v.get("modello", "")) + "|" + String(v.get("nodo", ""))).get("soffitto", [])
		var distanza := (m as GeometryInstance3D).visibility_range_end if m is GeometryInstance3D else 0.0
		var carrello := String(a.name).contains("carrello")
		var nomi_parti: Array = righe.get("parti", [])
		var macchie: Array = []
		var parti: Array = []       # [indice in macchie, parte, il suo transform a riposo]
		for r: Array in dentro:
			var parte := _parte_di(m, r, nomi_parti, carrello)
			if parte == m and r.size() > 14 and int(r[14]) >= 0:
				continue
			var mc := _dettaglio_riga(r, xf, specchiato, soffitto, distanza)
			if not mc.is_empty():
				if parte != m:
					parti.append([macchie.size(), parte, parte.transform])
				macchie.append(mc)
		var sostegno: Node3D = null
		for r: Array in base:
			var parte := _parte_di(m, r, nomi_parti, carrello)
			if parte == m and r.size() > 14 and int(r[14]) >= 0:
				continue
			var tagliati := _tagliati
			var mc := _dettaglio_posato(piano, a, r, xf, specchiato, distanza)
			if mc.is_empty() and _tagliati > tagliati:
				continue
			if mc.is_empty():
				conta["senza_sostegno"] += 1
				var k := String(v.get("nodo", ""))
				conta["senza"][k] = int(conta["senza"].get(k, 0)) + 1
				continue
			conta["posati"] += 1
			if parte != m:
				parti.append([macchie.size(), parte, parte.transform])
			macchie.append(mc[0])
			if mc[1] != null:
				sostegno = mc[1]
		if macchie.is_empty():
			continue
		conta["parti"] += parti.size()
		# nel riferimento del modello, per quando l'arredo si sposta (o è un carrello); senza quelle delle parti, che
		# vanno e vengono
		var inv := xf.affine_inverse()
		var locali: Array = []
		var di_parte := {}
		for p in parti:
			di_parte[int(p[0])] = true
		for j in macchie.size():
			if not di_parte.has(j):
				locali.append([inv * (macchie[j][0] as Transform3D), macchie[j][1]])
		_dettagli_locali[a] = locali
		if carrello:
			if not locali.is_empty():
				Stile.ombre_contatto().aggiungi_cosa(m, locali)
			conta["carrelli"] += locali.size()
			continue
		if not per_piano.has(piano):
			per_piano[piano] = []
		per_piano[piano].append([a, macchie, m, sostegno, parti])
	_da_dettagliare.clear()
	_sostegni.clear()
	_forme_sostegno.clear()
	conta["tagliati"] = _tagliati
	var cont := get_node_or_null("Ombre") as Node3D
	if cont == null:
		cont = Node3D.new()
		cont.name = "Ombre"
		add_child(cont)
	for piano in per_piano:
		var voci: Array = []
		for e in per_piano[piano]:
			voci.append_array(e[1])
		var cp := cont.get_node_or_null("Ombre_" + piano) as Node3D
		if cp == null:
			cp = Node3D.new()
			cp.name = "Ombre_" + piano
			cont.add_child(cp)
			if piani.has(piano) and not (piani[piano] as Node3D).visible:
				cp.visible = false
		var n: MultiMeshInstance3D = Stile.ombre_contatto().nodo("Dettagli", voci)
		cp.add_child(n)
		if Visibilita.CONTENUTO.has(piano):
			Visibilita.etichetta(n, Visibilita.CONTENUTO[piano])
		_buffer_ombre[n.multimesh] = _Ombre.buffer(voci)
		var i := 0
		for e in per_piano[piano]:
			var a: Node3D = e[0]
			var forze := PackedFloat32Array()
			for mc: Array in e[1]:
				forze.append((mc[1] as Color).r)
			var s: Node3D = e[3]
			var spente := PackedByteArray()
			spente.resize(forze.size())
			var voce := [a, n.multimesh, i, forze, a.global_transform if a.is_inside_tree() else a.transform, true, false,
				e[2], s, (s.global_transform if s.is_inside_tree() else s.transform) if s else Transform3D.IDENTITY, e[4], spente]
			_dettagli_fermi.append(voce)
			_controlla_parti(voce)
			i += (e[1] as Array).size()
		conta[piano] = voci.size()
	return conta


# Il nodo di chi è il pezzo di una riga: il modello `m`, o la sua parte figlia (l'ultimo numero della riga, un indice
# in `nomi`). Una parte che non c'è, o in un carrello (che porta le sue macchie con sé, tutte accese): torna `m` (e la
# riga, che ha una parte, si salta).
func _parte_di(m: Node3D, r: Array, nomi: Array, carrello: bool) -> Node3D:
	var k := int(r[14]) if r.size() > 14 else -1
	if k < 0:
		return m
	if carrello or k >= nomi.size():
		return m
	var p := m.get_node_or_null(NodePath(String(nomi[k]))) as Node3D
	return p if p else m


# Le macchie delle parti di un arredo (le pile della lavanderia, le parti che fanno le veci di un oggetto): accese solo
# se la parte si vede ed è al suo posto (un'anta aperta, un cassetto tirato fuori, la parte nascosta da VistaOggetti
# quando l'oggetto è preso).
func _controlla_parti(voce: Array) -> void:
	var parti: Array = voce[10]
	if parti.is_empty():
		return
	var spente: PackedByteArray = voce[11]
	var forze: PackedFloat32Array = voce[3]
	var mm: MultiMesh = voce[1]
	var b: PackedFloat32Array = _buffer_ombre.get(mm, PackedFloat32Array())
	var cambiate := false
	for p: Array in parti:
		var j: int = p[0]
		var n: Node3D = p[1] if is_instance_valid(p[1]) else null
		var su := n != null and n.is_visible_in_tree() and n.transform.is_equal_approx(p[2])
		if su == (spente[j] == 0):
			continue
		spente[j] = 0 if su else 1
		var k := (int(voce[2]) + j) * 16 + 12
		if k < b.size():
			b[k] = forze[j] if su and bool(voce[5]) else 0.0
			cambiate = true
	voce[11] = spente
	if cambiate:
		_buffer_ombre[mm] = b
		mm.buffer = b


# Le righe di dati/macchie-modelli.json di un nodo di modello ({ "dentro", "base" }). Se il file non ha il modello o la
# sua firma non è quella del .glb importato (un modello rifatto senza rifare il file) le ricalcola sul prototipo e avvisa.
func _righe_dettagli(tabella: Dictionary, buone: Dictionary, rifatte: Dictionary, modello: String, nodo: String,
		conta: Dictionary) -> Dictionary:
	if not buone.has(modello):
		var t: Dictionary = tabella.get(modello, {})
		var f := _MacchieModelli.firma(modello)
		buone[modello] = not t.is_empty() and (f == "" or f == String(t.get("firma", "")))
		if not buone[modello]:
			push_warning("Arredi: le ombre dei dettagli di %s mancano in %s o sono di un altro modello: le ricalcolo (rifare strumenti/arredi/macchie-modelli.gd)"
				% [modello, _MacchieModelli.FILE])
			(conta["ricalcolati"] as Array).append(modello)
	if buone[modello]:
		return ((tabella[modello] as Dictionary).get("nodi", {}) as Dictionary).get(nodo, {})
	var k := modello + "|" + nodo
	if not rifatte.has(k):
		var proto: Node3D = _prototipi.get(k)
		rifatte[k] = _MacchieModelli.analizza(proto) if proto else {}
	return rifatte[k]


# La macchia di una riga «dentro» (nel riferimento del modello) messa al suo posto: `xf` dal modello al piano,
# `specchiato` (la X girata), `soffitto` [da, fino] se il modello è allungato verso il soffitto.
func _dettaglio_riga(r: Array, xf: Transform3D, specchiato: bool, soffitto: Array, distanza: float) -> Array:
	var c := Vector3(float(r[0]), float(r[1]), float(r[2]))
	var u := Vector2(float(r[3]), float(r[4]))
	var x0 := float(r[10])
	var x1 := float(r[12])
	if specchiato:
		c.x = -c.x
		u.x = -u.x
		var t := x0
		x0 = -x1
		x1 = -t
	var cima := c.y + float(r[7])
	if soffitto.size() == 2:
		cima = allunga_quota(cima, float(soffitto[0]), float(soffitto[1]))
		c.y = allunga_quota(c.y, float(soffitto[0]), float(soffitto[1]))
	var v := Vector2(-u.y, u.x)
	var du := xf.basis * Vector3(u.x, 0.0, u.y)
	var dv := xf.basis * Vector3(v.x, 0.0, v.y)
	var su := du.length()
	var sv := dv.length()
	var sy := xf.basis.y.length()
	if su < 1e-6 or sv < 1e-6:
		return []
	var w := xf * c
	if _taglia(w.y, (cima - c.y) * sy):
		return []
	var c2 := Vector2(c.x, c.z)
	var z0 := float(r[11])
	var z1 := float(r[13])
	var spazio := [_portata(c2, -u, x0, z0, x1, z1) * su, _portata(c2, u, x0, z0, x1, z1) * su,
		_portata(c2, -v, x0, z0, x1, z1) * sv, _portata(c2, v, x0, z0, x1, z1) * sv]
	return _Ombre.dettaglio(w, du / su, dv / sv, float(r[5]) * su, float(r[6]) * sv, (cima - c.y) * sy, int(r[9]) > 0,
		maxf(float(r[8]), 0.0) * sy, spazio, distanza)


# Un pezzo che va da y a y + alto attraversa il taglio della vista isometrica? Lì il pezzo si vede aperto, con la
# testa (Stile.prepara_sezioni), e la macchia sul piano sotto si vedrebbe dentro: niente macchia.
func _taglia(y: float, alto: float) -> bool:
	if not Stile.attraversa_taglio(AABB(Vector3(0.0, y, 0.0), Vector3(0.0, maxf(alto, 0.0), 0.0))):
		return false
	_tagliati += 1
	return true


# Quanto si va dal punto c nel verso d prima di uscire dal rettangolo [x0, x1] × [z0, z1].
static func _portata(c: Vector2, d: Vector2, x0: float, z0: float, x1: float, z1: float) -> float:
	var t := INF
	if d.x > 1e-6:
		t = minf(t, (x1 - c.x) / d.x)
	elif d.x < -1e-6:
		t = minf(t, (x0 - c.x) / d.x)
	if d.y > 1e-6:
		t = minf(t, (z1 - c.y) / d.y)
	elif d.y < -1e-6:
		t = minf(t, (z0 - c.y) / d.y)
	return maxf(t, 0.0)


# La macchia di un pezzo della base di un arredo posato (una riga «base»), sul piano che c'è davvero sotto (_sostegno).
# [macchia, arredo sotto o null (il pavimento)] o [].
func _dettaglio_posato(piano: String, a: Node3D, r: Array, xf: Transform3D, specchiato: bool, distanza: float) -> Array:
	var c := Vector3(float(r[0]), float(r[1]), float(r[2]))
	var u := Vector2(float(r[3]), float(r[4]))
	if specchiato:
		c.x = -c.x
		u.x = -u.x
	var du := xf.basis * Vector3(u.x, 0.0, u.y)
	var dv := xf.basis * Vector3(-u.y, 0.0, u.x)
	var su := du.length()
	var sv := dv.length()
	if su < 1e-6 or sv < 1e-6:
		return []
	du /= su
	dv /= sv
	var eu := float(r[5]) * su
	var ev := float(r[6]) * sv
	var alto := float(r[7]) * xf.basis.y.length()
	var w := xf * c
	if _taglia(w.y, alto):
		return []
	var b := _Ombre.sfumo_dettaglio(alto, eu, ev)
	var s := _sostegno(piano, a, w, du, dv, eu, ev, maxf(b, 0.015))
	if s.is_empty():
		return []
	var stacco := maxf(w.y - float(s[0]), 0.0)
	var mc := _Ombre.dettaglio(Vector3(w.x, float(s[0]), w.z), du, dv, eu, ev, alto, int(r[9]) > 0, stacco, s[1], distanza)
	if s[2] == null:
		# sul pavimento: come le macchie degli arredi, SOPRA (le finiture si toccano)
		var t: Transform3D = mc[0]
		t.origin.y += _Ombre.SOPRA - _Ombre.DETTAGLIO_SOPRA
		mc[0] = t
	return [mc, s[2]]


# Il piano sotto un pezzo (centro della base w, assi du e dv, metà eu ed ev, alone fino a `fuori`): raggi verso il
# basso dal centro e da quattro punti dell'impronta (almeno tre trovano qualcosa a quella quota o più su) e da due punti
# fuori da ogni lato, oltre l'alone (da quella parte l'alone c'è solo se tutti e due trovano il piano alla stessa quota:
# il bordo di un tavolo, una griglia). Il piano più alto che va bene. [quota, spazio [verso -u, +u, -v, +v] per
# Ombre.dettaglio, arredo sotto o null (il pavimento)] o [].
func _sostegno(piano: String, a: Node3D, w: Vector3, du: Vector3, dv: Vector3, eu: float, ev: float, fuori: float) -> Array:
	var punti: Array = [w]
	for su in [-0.6, 0.6]:
		for sv in [-0.6, 0.6]:
			punti.append(w + du * eu * su + dv * ev * sv)
	for lato in 4:              # due punti per lato: -u, +u, -v, +v
		var asse: Vector3 = du if lato < 2 else dv
		var altro: Vector3 = dv if lato < 2 else du
		var e: float = (eu if lato < 2 else ev) + fuori
		var f: float = (ev if lato < 2 else eu) * 0.5
		var segno := -1.0 if lato % 2 == 0 else 1.0
		punti.append(w + asse * e * segno - altro * f)
		punti.append(w + asse * e * segno + altro * f)
	var candidati := _candidati_sostegno(piano, w, eu + ev + fuori)
	var fin: Dictionary = _sostegni[piano]["finiture"]
	var q0 := float(Mondo.QUOTA.get(piano, 0.0))
	var da := w.y + APPOGGIO_DENTRO
	var fino := w.y - APPOGGIO_SOTTO
	var colpi: Array = []       # [quota o NAN, arredo o null] per punto
	for p: Vector3 in punti:
		var h := _colpo_giu(candidati, a, p, da, fino)
		var pav := q0 + _Solai.alza_pavimento(fin, p.x, p.z)
		if pav <= da and pav >= fino and (is_nan(float(h[0])) or pav > float(h[0])):
			h = [pav, null]
		colpi.append(h)
	var quote: Array = []
	for h in colpi:
		if not is_nan(float(h[0])):
			quote.append(float(h[0]))
	quote.sort()
	quote.reverse()
	var prima := INF
	for q: float in quote:
		if prima - q <= APPOGGIO_LIVELLO:
			continue
		prima = q
		var sopra := 0
		for k in 5:
			if not is_nan(float(colpi[k][0])) and float(colpi[k][0]) >= q - APPOGGIO_LIVELLO:
				sopra += 1
		if sopra < 3:
			continue
		var spazio: Array = []
		var lati := 0
		for lato in 4:
			var regge := true
			for j in 2:
				var h: float = colpi[5 + lato * 2 + j][0]
				if is_nan(h) or absf(h - q) > APPOGGIO_LIVELLO:
					regge = false
			spazio.append(INF if regge else (eu if lato < 2 else ev))
			lati += 1 if regge else 0
		if lati == 0:
			continue
		# chi regge: il primo punto interno colpito a quella quota
		var chi: Node3D = null
		for k in 5:
			if not is_nan(float(colpi[k][0])) and absf(float(colpi[k][0]) - q) <= APPOGGIO_LIVELLO:
				chi = colpi[k][1]
				break
		return [q, spazio, chi]
	return []


# Gli arredi del piano la cui scatola sta vicino al punto w (entro `raggio` in pianta): [{ arredo: scatola nel piano }].
# Una griglia di celle di un metro, fatta la prima volta (con le finiture del pavimento del piano).
func _candidati_sostegno(piano: String, w: Vector3, raggio: float) -> Array:
	if not _sostegni.has(piano):
		var celle := {}
		var box := {}
		for d in _da_dettagliare:
			if String(d[1].get("piano", "pt")) != piano or (d[0] as Node3D).get_child_count() == 0:
				continue
			var a: Node3D = d[0]
			var m := a.get_child(0) as Node3D
			var b: AABB = a.transform * m.transform * (_ingombri.get(String(d[2]), AABB()) as AABB)
			if b.size == Vector3.ZERO:
				continue
			box[a] = b
			for cx in range(floori(b.position.x), floori(b.end.x) + 1):
				for cz in range(floori(b.position.z), floori(b.end.z) + 1):
					var k := Vector2i(cx, cz)
					if not celle.has(k):
						celle[k] = []
					celle[k].append(a)
		_sostegni[piano] = {"celle": celle, "box": box,
			"finiture": _Solai.indice_finiture(Mondo.piante.get("piani", {}).get(piano, {}), piano)}
	var g: Dictionary = _sostegni[piano]
	var out := {}
	for cx in range(floori(w.x - raggio), floori(w.x + raggio) + 1):
		for cz in range(floori(w.z - raggio), floori(w.z + raggio) + 1):
			for a in (g["celle"] as Dictionary).get(Vector2i(cx, cz), []):
				out[a] = g["box"][a]
	return [out]


# Il primo triangolo di un arredo vicino (non `escluso`) lungo la verticale del punto p, scendendo da `da` a `fino`:
# [quota, arredo] o [NAN, null].
func _colpo_giu(candidati: Array, escluso: Node3D, p: Vector3, da: float, fino: float) -> Array:
	var migliore := NAN
	var chi: Node3D = null
	var box_di: Dictionary = candidati[0]
	for ar: Node3D in box_di:
		if ar == escluso:
			continue
		var b: AABB = box_di[ar]
		if p.x < b.position.x or p.x > b.end.x or p.z < b.position.z or p.z > b.end.z or b.end.y < fino or b.position.y > da:
			continue
		for f in _forme_di(ar):
			var r := (f[0] as TriangleMesh).intersect_segment((f[1] as Transform3D) * Vector3(p.x, da, p.z), (f[1] as Transform3D) * Vector3(p.x, fino, p.z))
			if r.is_empty():
				continue
			var h := ((f[2] as Transform3D) * (r["position"] as Vector3)).y
			if is_nan(migliore) or h > migliore:
				migliore = h
				chi = ar
	return [migliore, chi]


# Le mesh di un arredo (modello e parti mobili visibili) per i raggi: [TriangleMesh, dal piano alla mesh, dalla mesh al piano].
func _forme_di(ar: Node3D) -> Array:
	if _forme_sostegno.has(ar):
		return _forme_sostegno[ar]
	var out: Array = []
	var m := ar.get_child(0) as Node3D
	var nodi: Array = [m] if m is MeshInstance3D else []
	nodi.append_array(m.find_children("*", "MeshInstance3D", true, false))
	for mi: MeshInstance3D in nodi:
		if mi.mesh == null or not mi.visible:
			continue
		var xf := mi.transform
		var n: Node = mi.get_parent()
		while n != ar and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		xf = ar.transform * xf
		if not _triangoli_mesh.has(mi.mesh):
			_triangoli_mesh[mi.mesh] = mi.mesh.generate_triangle_mesh()
		if _triangoli_mesh[mi.mesh] != null:
			out.append([_triangoli_mesh[mi.mesh], xf.affine_inverse(), xf])
	_forme_sostegno[ar] = out
	return out


# Accende o spegne le macchie dei dettagli di un arredo (forza 0), come _accendi_ferma.
func _accendi_dettagli(voce: Array, si: bool) -> void:
	var mm: MultiMesh = voce[1]
	var b: PackedFloat32Array = _buffer_ombre.get(mm, PackedFloat32Array())
	var forze: PackedFloat32Array = voce[3]
	var spente: PackedByteArray = voce[11]
	for j in forze.size():
		var k := (int(voce[2]) + j) * 16 + 12
		if k < b.size():
			b[k] = forze[j] if si and spente[j] == 0 else 0.0
	_buffer_ombre[mm] = b
	mm.buffer = b


# Le macchie dei dettagli seguono i loro arredi (con le macchie ferme, ogni CONTROLLO_OMBRE secondi): si spengono se il
# modello è nascosto (il portavassoi che VistaScorte sostituisce) o fuori dall'albero, o se è nascosto l'arredo sotto;
# per sempre se l'arredo o quello sotto si sposta o è liberato. Un arredo spinto ancora dritto sul pavimento di prima
# (non posato su un altro) se le porta dietro come cose di Ombre, nel riferimento del modello.
func _controlla_dettagli() -> void:
	for voce in _dettagli_fermi:
		if voce[6]:
			continue
		var a: Node3D = voce[0] if is_instance_valid(voce[0]) else null
		var m: Node3D = voce[7] if is_instance_valid(voce[7]) else null
		var con_sostegno: bool = voce[8] != null
		var s: Node3D = voce[8] if con_sostegno and is_instance_valid(voce[8]) else null
		if a == null or m == null or (con_sostegno and s == null):
			_accendi_dettagli(voce, false)
			voce[6] = true
			continue
		var mosso := a.is_inside_tree() and not a.global_transform.is_equal_approx(voce[4])
		if s and s.is_inside_tree() and not s.global_transform.is_equal_approx(voce[9]):
			mosso = true
		if mosso:
			_accendi_dettagli(voce, false)
			voce[6] = true
			var xf := a.global_transform
			if s == null and xf.basis.y.normalized().dot(Vector3.UP) > 0.95 and absf(xf.origin.y - (voce[4] as Transform3D).origin.y) < 0.05 \
					and _dettagli_locali.has(a):
				Stile.ombre_contatto().aggiungi_cosa(m, _dettagli_locali[a])
			continue
		var vis := a.is_inside_tree() and m.is_visible_in_tree() and (s == null or (s.is_inside_tree() and s.is_visible_in_tree()))
		if vis != bool(voce[5]):
			voce[5] = vis
			_accendi_dettagli(voce, vis)
		if vis:
			_controlla_parti(voce)


# Com'è appoggiato a terra un prototipo ("modello|nodo"): "pieno" se la base tocca terra quasi dappertutto
# (armadietti, lavatrici, distributori, banconi), "gambe" se sotto si vede il pavimento (tavoli, letti, sgabelli,
# panche), "" se non vuole ombra (le strutture aperte, come la gabbia degli attrezzi: dall'alto si vede il pavimento
# quasi dappertutto). Lo dicono raggi contro i triangoli del modello: orizzontali a qualche altezza fra 3 e 20 cm
# (ALTEZZE_CLASSE), dai quattro lati (una base piena li ferma tutti vicino al bordo, delle gambe solo qualcuno), e
# verticali dall'alto. Una volta per prototipo, quando c'è ancora (in costruisci).
func _classe(chiave: String) -> String:
	if _classi.has(chiave):
		return _classi[chiave]
	var esito := ""
	var proto: Node3D = _prototipi.get(chiave)
	var a: AABB = _ingombri.get(chiave, AABB())
	if proto and a.size.x > 0.02 and a.size.z > 0.02 and a.size.y > 0.02:
		var forme: Array = []       # [TriangleMesh, dal prototipo alla mesh, dalla mesh al prototipo]
		var nodi: Array = proto.find_children("*", "MeshInstance3D", true, false)
		if proto is MeshInstance3D:
			nodi.push_front(proto)
		for mi: MeshInstance3D in nodi:
			if mi.mesh == null:
				continue
			var xf := Transform3D.IDENTITY
			var nd: Node = mi
			while nd != proto and nd is Node3D:
				xf = (nd as Node3D).transform * xf
				nd = nd.get_parent()
			if not _triangoli_mesh.has(mi.mesh):
				_triangoli_mesh[mi.mesh] = mi.mesh.generate_triangle_mesh()
			if _triangoli_mesh[mi.mesh] != null:
				forme.append([_triangoli_mesh[mi.mesh], xf.affine_inverse(), xf])
		# le altezze dei raggi orizzontali, fino a un quarto dell'arredo: chi è pieno ad almeno due altezze di fila è
		# pieno (un armadio o un distributore sui piedini di 10 cm lo è da 10 cm in su; il traverso basso di un letto
		# d'ospedale ferma i raggi a una sola altezza)
		var altezze: Array = []
		for h in ALTEZZE_CLASSE:
			if h <= a.size.y * 0.25:
				altezze.append(a.position.y + h)
		if altezze.is_empty():
			altezze.append(a.position.y + a.size.y * 0.3)
		# dall'alto prima: se non copre almeno 8 punti su 25 non vuole ombra (e i raggi orizzontali non servono);
		# ci si ferma appena l'esito è deciso
		var sopra := 0
		for ij in 25:
			var x := a.position.x + a.size.x * (floorf(ij / 5.0) + 0.5) / 5.0
			var z := a.position.z + a.size.z * (ij % 5 + 0.5) / 5.0
			if _primo_colpo(forme, Vector3(x, a.end.y + 0.05, z), Vector3(x, float(altezze[0]), z)) >= 0.0:
				sopra += 1
				if sopra >= 8:
					break
		if sopra >= 8:
			esito = "gambe"
			var di_fila := 0
			for h: float in altezze:
				var pieni := 0
				for fila in 12:
					if pieni >= 8 or fila - pieni > 4:
						break             # già deciso: 8 file su 12 (due terzi) piene, o non ci arriva più
					var asse: int = 0 if fila < 6 else 2
					var lato: int = 2 - asse
					var p0 := Vector3(0, h, 0)
					p0[lato] = a.position[lato] + a.size[lato] * (fila % 6 + 0.5) / 6.0
					var p1 := p0
					p0[asse] = a.position[asse] - 0.05
					p1[asse] = a.end[asse] + 0.05
					var bordo: float = a.size[asse] * 0.25 + 0.05
					var d0 := _primo_colpo(forme, p0, p1)
					if d0 < 0.0 or d0 >= bordo:
						continue
					var d1 := _primo_colpo(forme, p1, p0)
					if d1 >= 0.0 and d1 < bordo:
						pieni += 1
				di_fila = di_fila + 1 if pieni >= 8 else 0
				if di_fila >= mini(2, altezze.size()):
					esito = "pieno"
					break
	_classi[chiave] = esito
	return esito


# La distanza da `da` del primo triangolo lungo il segmento da→a (nel riferimento del prototipo), o -1.
func _primo_colpo(forme: Array, da: Vector3, a: Vector3) -> float:
	var migliore := -1.0
	for f in forme:
		var r := (f[0] as TriangleMesh).intersect_segment((f[1] as Transform3D) * da, (f[1] as Transform3D) * a)
		if r.is_empty():
			continue
		var d := da.distance_to((f[2] as Transform3D) * (r["position"] as Vector3))
		if migliore < 0.0 or d < migliore:
			migliore = d
	return migliore


# ------------------------------------------------------------------------------------------------ misure

func _conta(us: int, fatti: int, voci: int) -> Dictionary:
	var s := {"tempo_ms": us / 1000.0, "voci": voci, "arredi": fatti, "punti": get_tree().get_nodes_in_group("arredi_punti").size() if is_inside_tree() else 0,
		"mesh": 0, "superfici": 0, "triangoli": 0, "corpi": 0, "forme": 0, "forme_condivise": _forme.size(), "mesh_condivise": 0, "per_piano": {}}
	var risorse := {}
	for p in Mondo.PIANI:
		var n := get_node_or_null("Piano_" + p)
		if n == null:
			continue
		var c := {"arredi": n.get_child_count(), "mesh": 0, "superfici": 0, "triangoli": 0}
		_conta_nodo(n, c, s, risorse)
		s["per_piano"][p] = c
		s["mesh"] += c["mesh"]
		s["superfici"] += c["superfici"]
		s["triangoli"] += c["triangoli"]
	s["mesh_condivise"] = risorse.size()
	return s


func _conta_nodo(n: Node, c: Dictionary, s: Dictionary, risorse: Dictionary) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var m := (n as MeshInstance3D).mesh
		risorse[m] = true
		c["mesh"] += 1
		c["superfici"] += m.get_surface_count()
		c["triangoli"] += _tri(m)
	elif n is StaticBody3D:
		s["corpi"] += 1
		s["forme"] += n.get_child_count()
	for k in n.get_children():
		_conta_nodo(k, c, s, risorse)


func _tri(m: Mesh) -> int:
	if _triangoli.has(m):
		return _triangoli[m]
	var t := 0
	for i in m.get_surface_count():
		var arr := m.surface_get_arrays(i)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		t += (idx.size() if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	_triangoli[m] = t
	return t
