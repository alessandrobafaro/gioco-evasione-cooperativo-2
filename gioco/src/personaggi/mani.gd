extends SkeletonModifier3D
## Mani — le pose che toccano una cosa del mondo (il banco di «lavora_in_piedi», il manico del carrello di «spingi»)
## sono fatte per il personaggio di riferimento, alto 1,75 m, con banchi e carrelli a misura vera. Con la statura delle
## persone (Mondo.SCALA_PERSONE) i corpi sono più piccoli; banchi e carrelli sono alti Mondo.SCALA_ALTEZZE volte il
## vero ma stanno dove stavano (le piante non cambiano): le mani resterebbero un poco più in basso e più indietro,
## dentro il piano del banco o sotto il manico. Questo modificatore dello scheletro mette i polsi dove li mette il
## riferimento: la posizione animata (nello spazio dello scheletro, con l'origine fra i piedi) moltiplicata per
## 1 / scala_mondo() in orizzontale e per SCALA_ALTEZZE / scala_mondo() in altezza; le braccia si piegano di conseguenza (cinematica inversa a due ossa, spalla–gomito–polso, con il gomito nel piano dove
## l'animazione lo teneva). La mano resta girata come sull'avambraccio; quello che c'è in mano la segue.
## Lo accende Personaggio nelle pose di POSE; si accende e si spegne in SFUMATURA secondi (influence).
##
## Prese: chi dà un oggetto in mano a un NPC (src/sim/vista_in_mano.gd, con Personaggio.imposta_prese) può dire dove
## vanno le mani, una o tutte e due: il centro del pugno va lì e il polso resta un palmo indietro, verso la spalla. Le
## prese sono nel riferimento del nodo Personaggio (metri del mondo), così seguono il corpo senza ritardo; valgono in
## qualunque posa e, per quel braccio, al posto di quello che fa la posa.

const POSE: Array[String] = ["lavora_in_piedi", "spingi", "spingi_fermo"]
const BRACCIA := [["RightUpperArm", "RightLowerArm", "RightHand"], ["LeftUpperArm", "LeftLowerArm", "LeftHand"]]
const SFUMATURA := 0.25

## Di quanto allontanare i polsi dai piedi, in orizzontale: 1 / Personaggio.scala_mondo().
var fattore := 1.0
## E in altezza: Mondo.SCALA_ALTEZZE / Personaggio.scala_mondo().
var fattore_alto := 1.0
## Se la posa che suona adesso ne ha bisogno.
var voluto := false
## Dove vanno le mani, nel riferimento di `corpo`: [destra, sinistra], ognuna Vector3 o null (vedi sopra).
var prese: Array = [null, null]
## Il Personaggio (per passare dal suo riferimento a quello dello scheletro).
var corpo: Node3D = null
## Dal polso al centro del pugno, nelle misure dello scheletro (Personaggio lo mette per la statura dell'aspetto).
var palmo := 0.075

var _ossa: Array = []          # [[spalla, gomito, polso], ...] (indici nello scheletro)
var _scheletro: Skeleton3D = null
var _ultime: Array = [null, null]   # le ultime prese, per sfumare quando le si toglie


func _init() -> void:
	name = "Mani"
	influence = 0.0
	active = false


## La posa `nome` (un'animazione di Personaggio) comincia: si accende se serve.
func per_posa(nome: String) -> void:
	voluto = nome in POSE and (absf(fattore - 1.0) > 0.01 or absf(fattore_alto - 1.0) > 0.01)
	if voluto or _con_prese():
		active = true


## Le prese delle due mani (null = dove le mette la posa).
func imposta_prese(destra: Variant, sinistra: Variant) -> void:
	prese[0] = destra          # (si riusa l'array: chi oscilla, il mocio, le cambia a ogni fotogramma)
	prese[1] = sinistra
	for i in 2:
		if prese[i] != null:
			_ultime[i] = prese[i]
	if _con_prese():
		active = true


func _con_prese() -> bool:
	return prese[0] != null or prese[1] != null


func _process_modification_with_delta(delta: float) -> void:
	var passo := delta / SFUMATURA
	var serve := voluto or _con_prese()
	influence = minf(1.0, influence + passo) if serve else maxf(0.0, influence - passo)
	if influence <= 0.0 and not serve:
		active = false
		_ultime = [null, null]
		return
	var sk := get_skeleton()
	if sk == null:
		return
	if sk != _scheletro:
		_scheletro = sk
		_ossa.clear()
		for b in BRACCIA:
			var i := [sk.find_bone(b[0]), sk.find_bone(b[1]), sk.find_bone(b[2])]
			if not -1 in i:
				_ossa.append(i)
	# dal riferimento del corpo a quello dello scheletro (prese e ultime prese, mentre si spegne)
	var dal_corpo := Transform3D.IDENTITY
	if corpo and (_ultime[0] != null or _ultime[1] != null):
		dal_corpo = sk.global_transform.affine_inverse() * corpo.global_transform
	for i in _ossa.size():
		var o: Array = _ossa[i]
		var presa: Variant = prese[i] if i < 2 and prese[i] != null else (_ultime[i] if i < 2 and not voluto and not _con_prese() else null)
		if presa != null and corpo:
			var meta: Vector3 = dal_corpo * (presa as Vector3)
			var spalla := sk.get_bone_global_pose(o[0]).origin
			_piega(sk, o[0], o[1], o[2], meta + (spalla - meta).normalized() * palmo)
		elif voluto:
			var polso := sk.get_bone_global_pose(o[2]).origin
			_piega(sk, o[0], o[1], o[2], Vector3(polso.x * fattore, polso.y * fattore_alto, polso.z * fattore))


## Cinematica inversa a due ossa: ruota spalla e gomito (archi più corti, senza torcere) perché il polso vada in
## `meta` (spazio dello scheletro), con il gomito dalla parte dove l'animazione lo teneva.
func _piega(sk: Skeleton3D, i_a: int, i_b: int, i_c: int, meta: Vector3) -> void:
	var ga := sk.get_bone_global_pose(i_a)
	var gb := sk.get_bone_global_pose(i_b)
	var a := ga.origin
	var b := gb.origin
	var c := sk.get_bone_global_pose(i_c).origin
	var lab := a.distance_to(b)
	var lcb := c.distance_to(b)
	var verso := meta - a
	if lab < 0.001 or lcb < 0.001 or verso.length() < 0.001:
		return
	var d := verso.normalized()
	var lat := clampf(verso.length(), absf(lab - lcb) + 0.001, lab + lcb - 0.001)
	# il gomito: nel piano fra la retta spalla–meta e il gomito di adesso
	var polo := (b - a) - d * (b - a).dot(d)
	if polo.length_squared() < 1e-8:
		polo = (c - a).cross(b - a).cross(d)
	if polo.length_squared() < 1e-8:
		return
	polo = polo.normalized()
	var cos_a := clampf((lab * lab + lat * lat - lcb * lcb) / (2.0 * lab * lat), -1.0, 1.0)
	var gomito := a + (d * cos_a + polo * sqrt(1.0 - cos_a * cos_a)) * lab
	var polso := a + d * lat
	# spalla: il braccio va dal gomito di prima a quello nuovo; il resto della catena lo segue
	var q1 := Quaternion((b - a).normalized(), (gomito - a).normalized())
	var qa := ga.basis.get_rotation_quaternion()
	var qb := gb.basis.get_rotation_quaternion()
	var padre := sk.get_bone_parent(i_a)
	var qp := sk.get_bone_global_pose(padre).basis.get_rotation_quaternion() if padre >= 0 else Quaternion.IDENTITY
	var qa_nuova := q1 * qa
	# gomito: l'avambraccio (già girato con il braccio) va dal polso di prima a quello voluto
	var q2 := Quaternion((q1 * (c - b)).normalized(), (polso - gomito).normalized())
	var qb_nuova := q2 * q1 * qb
	sk.set_bone_pose_rotation(i_a, (qp.inverse() * qa_nuova).normalized())
	sk.set_bone_pose_rotation(i_b, (qa_nuova.inverse() * qb_nuova).normalized())
