extends RefCounted
## VistaInMano — quello che gli NPC hanno in mano o davanti, su ogni computer (contratto in ARCHITETTURA.md, «Gli
## oggetti in mano agli NPC»). La regola sta sul server (oggetti_in_mano.gd, SimOggetti); qui si disegna quello che
## dice Sim.persone (oggetto, oggetto_stato) con i dati di res://dati/oggetti_in_mano.json: server e client, che
## ricevono gli stessi campioni, vedono la stessa cosa.
##
## Popolazione chiama posa() prima di scegliere l'animazione del corpo e aggiorna() dopo averlo messo al suo posto.
## I pezzi sono copie di un prototipo per nodo (le copie condividono mesh e materiali), riusate quando si posano;
## niente ombre, niente corpi fisici, niente ostacoli: la simulazione, lo sguardo degli NPC e le regole non li vedono.
## Stanno sotto il corpo, così prendono il suo strato di resa (Visibilita) e spariscono con lui; quelli posati sul
## piano davanti (appoggio) hanno top_level e restano fermi dove sono stati messi finché il corpo non si sposta.
## Scala: gli oggetti sono grandi Mondo.SCALA_ALTEZZE volte il loro modello (come quelli posati e quelli in mano ai
## giocatori). Le posizioni attaccate al corpo («corpo», «spinta», «braccia») sono pensate per il corpo di riferimento
## (Personaggio.ASPETTO_RIFERIMENTO, la figurina di 1,60 m, nelle misure del modello) e portate su ogni corpo da
## Personaggio.dal_riferimento(): seguono le sue spalle e la sua pancia, così niente entra nella pancia o nella testa.
## Quelle sul piano davanti («appoggio») sono in metri veri dell'arredo (× Mondo.SCALA_ALTEZZE, come gli arredi).
## I pezzi posati sul piano davanti hanno la loro ombra di contatto (Ombre.aggiungi_cosa, finché non tornano fra le copie
## messe da parte); quelli in mano, addosso o posati sopra un altro pezzo no.

const Visibilita := preload("res://src/edificio/visibilita.gd")
const Ombre := preload("res://src/stile/ombre.gd")
const _Mondo := preload("res://src/nucleo/mondo.gd")
const K: float = _Mondo.SCALA_ALTEZZE
const SP: float = _Mondo.SCALA_PERSONE
## Distanza oltre la quale un pezzo non si disegna, per grandezza (come gli arredi piccoli).
const DISTANZE := [[0.3, 14.0], [0.7, 24.0], [3.0, 40.0]]
## Nelle pose in cui le mani non possono tenere niente non si mostra niente.
const SENZA_MANI: Array[String] = ["a_terra", "cade", "portato", "sdraiato", "dorme", "sali_scala_a_pioli", "perquisito"]
## Davanti alla pancia: il bordo vicino dell'oggetto portato a due mani sta BRACCIA_STACCO davanti alla pancia di chi
## lo porta (misure del modello), le prese all'altezza BRACCIA_ALTO del corpo di riferimento, sui fianchi dell'oggetto
## a BRACCIA_PRESA dal bordo vicino (le braccia sono corte: un oggetto profondo si tiene dalla parte di chi lo porta).
const BRACCIA_STACCO := 0.025
const BRACCIA_ALTO := 0.74
const BRACCIA_PRESA := 0.09
const RAPIDITA_OSCILLA := 4.0

var _pop: Node
var _mondo: Node
var _arredi: Node = null
var _modello_base := ""
var _proto := {}        # "modello|nodo" → prototipo (fuori dall'albero)
var _ingombri := {}     # "modello|nodo" → AABB nelle misure del modello
var _liberi := {}       # "modello|nodo" → [copie posate]
var _voci := {}         # id persona → Voce
var _quote := {}        # "piano|x|y|da|a" (cm) → quota dell'appoggio (NAN se non c'è)
var _radici := {}       # modello → la sua copia istanziata, solo mentre si preparano i prototipi
var _preparando := false


class Voce:
	var id := ""              # l'allestimento
	var def: Dictionary
	var nodi: Array = []      # una copia (o null) per pezzo
	var chiavi: Array = []    # "modello|nodo" della copia di ogni pezzo ("" = niente)
	var livelli_ora: Array = []   # per i pezzi a livelli, l'indice del livello mostrato (-1 per gli altri)
	var basi: Array = []      # la trasformazione di ogni pezzo prima dell'oscillazione
	var prese: Array = [null, null]    # le prese delle mani nel riferimento del corpo (senza oscillazione)
	var prese_pezzo: Array = [-1, -1]  # il pezzo a cui sono attaccate (per l'oscillazione), -1 = fisse
	var prese_ogg: Array = [null, null]
	var livelli := false
	var appoggi := false
	var oscilla := -1         # il pezzo che oscilla, -1 nessuno
	var ampiezza := 0.0
	var fase := 0.0
	var posto := Transform3D()
	var piano := ""
	var gesto_a := 0.0        # (secondi reali) quando rifare il gesto


func _init(popolazione: Node) -> void:
	_pop = popolazione
	_mondo = popolazione.get_node_or_null("/root/Mondo")
	_modello_base = String(SimOggetti.dati().get("modello", ""))
	_prepara_prototipi()


## Prototipi e copie messe da parte stanno fuori dall'albero: quando Popolazione se ne va (e con lei questa vista) si
## liberano qui. (I pezzi in mano sono figli dei corpi e se ne vanno con loro.)
func _notification(cosa: int) -> void:
	if cosa != NOTIFICATION_PREDELETE:
		return
	for p: Variant in _proto.values():
		if p != null and is_instance_valid(p):
			(p as Node).free()
	for l: Array in _liberi.values():
		for n: Variant in l:
			if n != null and is_instance_valid(n) and (n as Node).get_parent() == null:
				(n as Node).free()
	_proto.clear()
	_liberi.clear()


## Tutti i prototipi dei pezzi e delle scorte, subito (mentre si costruisce Popolazione): ogni modello si istanzia una
## volta sola, e durante la partita prendere un oggetto nuovo non costa mai un modello intero.
func _prepara_prototipi() -> void:
	var d := SimOggetti.dati()
	var chiavi := {}
	for id: String in d.get("allestimenti", {}):
		for pz: Dictionary in d["allestimenti"][id].get("pezzi", []):
			var m := String(pz.get("modello", _modello_base))
			for nodo in (pz["livelli"] if pz.has("livelli") else [pz.get("nodo", "")]):
				if String(nodo) != "":
					chiavi[m + "|" + String(nodo)] = true
	for nome: String in d.get("scorte", {}):
		var s: Dictionary = d["scorte"][nome]
		var nodi: Array = (s["nodi"] as Dictionary).values() if s.get("nodi") is Dictionary else []
		for k in ["nodo", "vuoto"]:
			if s.has(k):
				nodi.append(s[k])
		for nodo in nodi:
			chiavi[_modello_base + "|" + String(nodo)] = true
	_preparando = true
	for chiave: String in chiavi:
		_prototipo(chiave)
	_preparando = false
	for r: Variant in _radici.values():
		if r != null:
			(r as Node).free()
	_radici.clear()


## La posa da suonare con l'allestimento `oggetto` al posto di quella della simulazione (`posa`), da fermi o camminando.
func posa(oggetto: String, posa_sim: String, andatura: int) -> String:
	if oggetto == "" or posa_sim in SENZA_MANI:
		return posa_sim
	var d := SimOggetti.allestimento(oggetto)
	return String(d.get("posa_cammina" if andatura > 0 else "posa", posa_sim))


## Mette (o toglie, o cambia) quello che la persona `id` ha addosso: `c` è il suo corpo, già al suo posto.
func aggiorna(id: int, c: Node3D, oggetto: String, stato: int, piano: String, posa_ora: String, cammina: bool, dt: float) -> void:
	if posa_ora in SENZA_MANI:
		oggetto = ""
	var v: Voce = _voci.get(id)
	if oggetto == "" or SimOggetti.allestimento(oggetto).is_empty():
		if v != null:
			_smonta(c, v)
			_voci.erase(id)
		return
	if v == null or v.id != oggetto:
		if v != null:
			_smonta(c, v)
		v = _monta(c, oggetto, stato, piano)
		_voci[id] = v
		v.fase = float(id) * 0.37
		return
	if v.livelli:
		_cambia_livelli(c, v, stato)
	if v.appoggi:
		var g := c.global_transform
		if v.piano != piano or g.origin.distance_squared_to(v.posto.origin) > 0.0004 \
				or absf(angle_difference(g.basis.get_euler().y, v.posto.basis.get_euler().y)) > 0.03:
			_posa_appoggi(c, v, piano)
	if v.oscilla >= 0:
		_oscilla(c, v, cammina, dt)
	var ogni: float = float(v.def.get("gesto_ogni", 0.0))
	if ogni > 0.0:
		var ora := Time.get_ticks_msec() / 1000.0
		if ora >= v.gesto_a:
			v.gesto_a = ora + ogni
			if c.has_method("imposta_animazione"):
				c.imposta_animazione(String(v.def.get("gesto", "interagisci")))


## Toglie tutto alla persona `id` (prima di buttare il suo corpo).
func togli(id: int, c: Node3D) -> void:
	var v: Voce = _voci.get(id)
	if v != null:
		_smonta(c, v)
		_voci.erase(id)


## Quanti pezzi si vedono adesso (per le prove).
func pezzi_di(id: int) -> Array:
	var v: Voce = _voci.get(id)
	return v.nodi.filter(func(n: Variant) -> bool: return n != null) if v != null else []


func allestimento_di(id: int) -> String:
	var v: Voce = _voci.get(id)
	return v.id if v != null else ""


## Il prototipo del nodo `chiave` ("modello|nodo"), preparato una volta (anche per VistaScorte).
func prototipo(chiave: String) -> Node3D:
	return _prototipo(chiave)


# ---------------------------------------------------------------- dentro

func _monta(c: Node3D, oggetto: String, stato: int, piano: String) -> Voce:
	var v := Voce.new()
	v.id = oggetto
	v.def = SimOggetti.allestimento(oggetto)
	v.piano = piano
	var pezzi: Array = v.def.get("pezzi", [])
	for i in pezzi.size():
		var pz: Dictionary = pezzi[i]
		var chiave := _chiave(pz, stato)
		v.nodi.append(null)
		v.chiavi.append(chiave)
		v.basi.append(Transform3D.IDENTITY)
		v.livelli_ora.append(_indice_livello(pz, stato) if pz.has("livelli") else -1)
		if pz.has("livelli"):
			v.livelli = true
		if pz.get("dove", "") == "appoggio":
			v.appoggi = true
		if pz.has("oscilla"):
			v.oscilla = i
		_metti(c, v, i, stato)
	if v.appoggi:
		_posa_appoggi(c, v, piano)
	if c.has_method("imposta_prese"):
		c.imposta_prese(v.prese[0], v.prese[1])
	var gesto := String(v.def.get("gesto", ""))
	if gesto != "" and c.has_method("imposta_animazione"):
		c.imposta_animazione(gesto)
		v.gesto_a = Time.get_ticks_msec() / 1000.0 + float(v.def.get("gesto_ogni", 0.0))
	return v


## Mette il pezzo i (la copia del suo livello per `stato`) dove va.
func _metti(c: Node3D, v: Voce, i: int, stato: int) -> void:
	var pz: Dictionary = v.def["pezzi"][i]
	var chiave: String = v.chiavi[i]
	if chiave == "":
		return
	var n := _prendi(chiave)
	if n == null:
		v.chiavi[i] = ""
		return
	v.nodi[i] = n
	var dove := String(pz.get("dove", "corpo"))
	var genitore: Node3D = c
	var xf := Transform3D.IDENTITY
	var grip: Dictionary = pz.get("mani", {})
	if pz.has("su"):
		var sotto: Variant = v.nodi[int(pz["su"])] if int(pz["su"]) < v.nodi.size() else null
		if sotto == null:
			_rendi(n, chiave)
			v.nodi[i] = null
			return
		genitore = sotto
		xf = Transform3D(_rot(pz.get("rot", [0, 0, 0])), _v3(pz.get("pos", [0, 0, 0])))
	elif dove == "mano":
		genitore = c.call("mano") if c.has_method("mano") else c
		var pl: Array = pz.get("per_livello", [])
		var d: Dictionary = pl[_indice_livello(pz, stato)] if not pl.is_empty() else pz
		xf = Transform3D(_rot(d.get("rot", [0, 0, 0])), _v3(d.get("pos", [0, 0, 0])))
	elif dove == "braccia":
		var b := Basis(Vector3.UP, deg_to_rad(float(pz.get("giro", 0.0)))).scaled(Vector3.ONE * K)
		var box: AABB = Transform3D(b, Vector3.ZERO) * (_ingombri[chiave] as AABB)
		var cx := float(pz.get("lato", 0.0)) * SP
		var pancia: float = c.call("misura", Personaggio.PANCIA) if c.has_method("misura") else 0.2 * SP
		var vicino := pancia + (BRACCIA_STACCO + float(pz.get("avanti", 0.0))) * SP
		var cz := -vicino - box.size.z / 2.0
		var alto := Vector3(0.0, float(pz.get("alto", BRACCIA_ALTO)), 0.0)
		var h: float = (c.call("dal_riferimento", alto) as Vector3).y if c.has_method("dal_riferimento") else alto.y * SP
		xf = Transform3D(b, Vector3(cx, h, cz) - box.get_center())
		var pz_presa := -vicino - minf(box.size.z / 2.0, BRACCIA_PRESA * SP)
		v.prese = [Vector3(cx + box.size.x / 2.0 + 0.012, h, pz_presa), Vector3(cx - box.size.x / 2.0 - 0.012, h, pz_presa)]
		v.prese_pezzo = [-1, -1]
	elif dove == "spinta" or dove == "corpo":
		var pos: Array = pz.get("pos", [0, 0, 0])
		var rif := Vector3(float(pos[0]), 0.0, -float(pos[1])) if dove == "spinta" \
				else Vector3(float(pos[0]), float(pos[1]), -float(pos[2]))
		var o: Vector3 = c.call("dal_riferimento", rif) if c.has_method("dal_riferimento") else rif * SP
		var b := (Basis(Vector3.UP, deg_to_rad(float(pz.get("giro", 0.0)))) if dove == "spinta" else _rot(pz.get("rot", [0, 0, 0]))).scaled(Vector3.ONE * K)
		xf = Transform3D(b, o)
	elif dove == "appoggio":
		n.top_level = true
	genitore.add_child(n)
	if dove == "appoggio" and not pz.has("su"):
		_ombra(n, chiave)
	if dove != "appoggio" or pz.has("su"):
		n.transform = xf
	v.basi[i] = xf
	for k in 2:
		var lato := "destra" if k == 0 else "sinistra"
		if grip.has(lato) and not pz.has("su") and dove != "mano" and dove != "appoggio":
			v.prese_ogg[k] = _v3(grip[lato])
			v.prese_pezzo[k] = i
			v.prese[k] = xf * (v.prese_ogg[k] as Vector3)
	Visibilita.etichetta(n, int(c.get_meta("strato", 1)))


func _smonta(c: Node3D, v: Voce) -> void:
	# prima quelli appoggiati su un altro pezzo, poi gli altri
	for i in range(v.nodi.size() - 1, -1, -1):
		var n: Variant = v.nodi[i]
		if n != null and is_instance_valid(n):
			_rendi(n, v.chiavi[i])
		v.nodi[i] = null
	if is_instance_valid(c) and c.has_method("imposta_prese"):
		c.imposta_prese(null, null)


func _cambia_livelli(c: Node3D, v: Voce, stato: int) -> void:
	var pezzi: Array = v.def["pezzi"]
	for i in pezzi.size():
		var pz: Dictionary = pezzi[i]
		if not pz.has("livelli"):
			continue
		# (a ogni fotogramma si confronta solo l'indice del livello: la chiave si rifà quando cambia)
		var livello := _indice_livello(pz, stato)
		if livello == int(v.livelli_ora[i]):
			continue
		v.livelli_ora[i] = livello
		var chiave := _chiave(pz, stato)
		if chiave == v.chiavi[i]:
			continue
		var vecchio: Variant = v.nodi[i]
		# chi stava sopra il pezzo vecchio si rimette dopo
		var sopra: Array = []
		for j in pezzi.size():
			if int(pezzi[j].get("su", -1)) == i and v.nodi[j] != null:
				_rendi(v.nodi[j], v.chiavi[j])
				v.nodi[j] = null
				sopra.append(j)
		if vecchio != null:
			_rendi(vecchio, v.chiavi[i])
		v.nodi[i] = null
		v.chiavi[i] = chiave
		_metti(c, v, i, stato)
		for j in sopra:
			_metti(c, v, j, stato)
		if pezzi[i].get("dove", "") == "appoggio" and v.nodi[i] != null:
			_posa_appoggi(c, v, v.piano)


## I pezzi «appoggio»: sul piano davanti al corpo (la quota si cerca sugli arredi) o a terra.
func _posa_appoggi(c: Node3D, v: Voce, piano: String) -> void:
	v.posto = c.global_transform
	v.piano = piano
	var giro_corpo := c.global_transform.basis.get_euler().y
	var pavimento: float = _mondo.a_mondo(piano, 0.0, 0.0, 0.0).y if _mondo else 0.0
	var pezzi: Array = v.def["pezzi"]
	for i in pezzi.size():
		var pz: Dictionary = pezzi[i]
		var n: Variant = v.nodi[i]
		if n == null or pz.get("dove", "") != "appoggio" or pz.has("su"):
			continue
		var pos: Array = pz.get("pos", [0, 0.5])
		var locale := Vector3(float(pos[0]) * K, 0.0, -float(pos[1]) * K)
		var dove: Vector3 = c.global_transform.basis.orthonormalized() * locale + c.global_position
		var q := 0.0
		if not pz.get("terra", false):
			var qa: Array = pz.get("quota", [1.2, 0.3])
			q = _quota(piano, dove.x, dove.z, float(qa[0]), float(qa[1]))
			if is_nan(q):
				q = float(pz.get("alto", 0.75 * K))
		var b := Basis(Vector3.UP, giro_corpo + deg_to_rad(float(pz.get("giro", 0.0)))).scaled(Vector3.ONE * K)
		(n as Node3D).global_transform = Transform3D(b, Vector3(dove.x, pavimento + q, dove.z))


func _oscilla(c: Node3D, v: Voce, cammina: bool, dt: float) -> void:
	var pz: Dictionary = v.def["pezzi"][v.oscilla]
	var n: Variant = v.nodi[v.oscilla]
	if n == null:
		return
	var osc: Array = pz["oscilla"]
	v.ampiezza = lerpf(v.ampiezza, 1.0 if cammina else 0.0, 1.0 - exp(-RAPIDITA_OSCILLA * maxf(dt, 0.0)))
	var t := Time.get_ticks_msec() / 1000.0
	var ang := deg_to_rad(float(osc[0])) * v.ampiezza * sin(TAU * t / maxf(0.1, float(osc[1])) + v.fase)
	var base: Transform3D = v.basi[v.oscilla]
	# gira attorno alla verticale che passa per la presa più alta (la mano sinistra), così la testa spazza il pavimento
	var perno: Vector3 = base * (v.prese_ogg[1] as Vector3) if v.prese_ogg[1] != null else base.origin
	var giro := Transform3D(Basis(Vector3.UP, ang), Vector3.ZERO)
	var xf := Transform3D(Basis.IDENTITY, perno) * giro * Transform3D(Basis.IDENTITY, -perno) * base
	(n as Node3D).transform = xf
	var destra: Variant = xf * (v.prese_ogg[0] as Vector3) if v.prese_pezzo[0] == v.oscilla and v.prese_ogg[0] != null else v.prese[0]
	var sinistra: Variant = xf * (v.prese_ogg[1] as Vector3) if v.prese_pezzo[1] == v.oscilla and v.prese_ogg[1] != null else v.prese[1]
	if c.has_method("imposta_prese"):
		c.imposta_prese(destra, sinistra)


func _chiave(pz: Dictionary, stato: int) -> String:
	var nodo := ""
	if pz.has("livelli"):
		var l: Array = pz["livelli"]
		nodo = String(l[_indice_livello(pz, stato)]) if not l.is_empty() else ""
	else:
		nodo = String(pz.get("nodo", ""))
	if nodo == "":
		return ""
	return String(pz.get("modello", _modello_base)) + "|" + nodo


static func _indice_livello(pz: Dictionary, stato: int) -> int:
	var n := maxi(1, (pz.get("livelli", pz.get("per_livello", [])) as Array).size())
	return clampi(stato * n / 256, 0, n - 1)


## Una copia del nodo `chiave` ("modello|nodo"): dalle posate, o nuova dal prototipo.
func _prendi(chiave: String) -> Node3D:
	var l: Array = _liberi.get(chiave, [])
	if not l.is_empty():
		return l.pop_back()
	var p := _prototipo(chiave)
	return p.duplicate() as Node3D if p else null


func _rendi(n: Node3D, chiave: String) -> void:
	var stile: Node = _pop.get_node_or_null("/root/Stile") if is_instance_valid(_pop) else null
	if stile and stile.has_method("ombre_contatto"):
		stile.ombre_contatto().togli_cosa(n)
	if n.get_parent():
		n.get_parent().remove_child(n)
	n.top_level = false
	# (un giocatore con la telecamera addosso nasconde o sfuma quello che ha in mano: la copia torna com'era)
	for g in [n] + n.find_children("*", "GeometryInstance3D", true, false):
		if g is GeometryInstance3D:
			(g as GeometryInstance3D).visible = true
			(g as GeometryInstance3D).transparency = 0.0
	if chiave == "":
		n.queue_free()
		return
	if not _liberi.has(chiave):
		_liberi[chiave] = []
	_liberi[chiave].append(n)


func _prototipo(chiave: String) -> Node3D:
	if _proto.has(chiave):
		return _proto[chiave]
	var parti := chiave.split("|")
	var p: Node3D = null
	var stile: Node = _pop.get_node_or_null("/root/Stile")
	# il modello si istanzia una volta per tutti i suoi nodi (_prepara_prototipi); fuori da lì, per un nodo che i dati
	# non nominano, si istanzia e si butta
	var tieni := _preparando
	var radice: Node3D = _radici.get(parti[0])
	if radice == null:
		radice = stile.modello(parti[0]) if stile else null
		if radice and stile.has_method("unisci_superfici"):
			stile.unisci_superfici(radice)
		if tieni:
			_radici[parti[0]] = radice
	if radice:
		var n := radice.find_child(parti[1], true, false) as Node3D
		if n:
			p = n.duplicate() as Node3D
			p.transform = Transform3D.IDENTITY
			_prepara(p)
			# quello che si ha in mano non si taglia nella vista isometrica, come chi lo tiene (Stile.intero)
			if stile and stile.has_method("intero"):
				stile.intero(p)
		if not tieni:
			radice.free()
	if p == null:
		push_warning("VistaInMano: manca il nodo %s" % chiave)
	_proto[chiave] = p
	_ingombri[chiave] = _aabb(p, Transform3D.IDENTITY) if p else AABB()
	return p


## L'ombra di contatto di un pezzo posato sul piano davanti (nel suo riferimento: la base del pezzo all'origine).
func _ombra(n: Node3D, chiave: String) -> void:
	var stile: Node = _pop.get_node_or_null("/root/Stile") if is_instance_valid(_pop) else null
	if stile == null or not stile.has_method("ombre_contatto"):
		return
	var distanza := 0.0
	for g in [n] + n.find_children("*", "GeometryInstance3D", true, false):
		if g is GeometryInstance3D:
			distanza = maxf(distanza, (g as GeometryInstance3D).visibility_range_end)
	var voce := Ombre.dettaglio_ingombro(_ingombri.get(chiave, AABB()), K, distanza)
	if not voce.is_empty():
		stile.ombre_contatto().aggiungi_cosa(n, [voce])


func _prepara(n: Node) -> void:
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if g is MeshInstance3D and (g as MeshInstance3D).mesh:
			var s := (g as MeshInstance3D).mesh.get_aabb().size * K
			var lato := maxf(s.x, maxf(s.y, s.z))
			for d in DISTANZE:
				if lato < float(d[0]):
					g.visibility_range_end = float(d[1])
					g.visibility_range_end_margin = 1.0
					break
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


func _quota(piano: String, x: float, z: float, da: float, a: float) -> float:
	var chiave := "%s|%d|%d|%d|%d" % [piano, roundi(x * 100.0), roundi(z * 100.0), roundi(da * 100.0), roundi(a * 100.0)]
	if _quote.has(chiave):
		return _quote[chiave]
	if _arredi == null and _pop.get_parent():
		_arredi = _pop.get_parent().get_node_or_null("Arredi")
	if _arredi == null and _pop.is_inside_tree():
		var partita := _pop.get_tree().get_first_node_in_group("partita")
		_arredi = partita.get_node_or_null("Arredi") if partita else null
	var q := NAN
	if _arredi and _arredi.has_method("quota_appoggio"):
		q = _arredi.quota_appoggio(piano, x, z, da, a)
	_quote[chiave] = q
	return q


static func _v3(a: Variant) -> Vector3:
	if a is Array and (a as Array).size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return Vector3.ZERO


static func _rot(a: Variant) -> Basis:
	return Basis.from_euler(_v3(a) * (PI / 180.0))
