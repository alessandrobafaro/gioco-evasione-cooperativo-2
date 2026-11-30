class_name Personaggio
extends Node3D
## Personaggio — il corpo visibile di un detenuto, di un agente o di un altro personaggio: modello, scheletro, animazioni.
## SEGNAPOSTO: lo scrive il modulo Personaggi (qui è una capsula colorata). Il contratto è in ARCHITETTURA.md.
## Il davanti del nodo è -Z. L'origine è a terra, fra i piedi.

const ANIMAZIONI: Array[String] = [
	"fermo", "cammina", "corri", "accovacciato", "accovacciato_cammina", "interagisci", "raccogli", "pugno", "colpo_con_attrezzo",
	"a_terra", "seduto", "sdraiato", "lavora_in_piedi", "spingi", "porta_in_braccio", "portato", "sali_scala_a_pioli", "parla",
]

var aspetto := ""
var animazione := "fermo"
var _corpo: MeshInstance3D


func _ready() -> void:
	_corpo = MeshInstance3D.new()
	var m := CapsuleMesh.new()
	m.radius = 0.28
	m.height = 1.75
	_corpo.mesh = m
	_corpo.position.y = 0.875
	add_child(_corpo)
	var naso := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.12, 0.12, 0.25)
	naso.mesh = b
	naso.position = Vector3(0, 1.5, -0.3)
	add_child(naso)
	_colora()


## Sceglie il modello: uno dei nomi in res://modelli/personaggi/ senza estensione (es. "M1_Rosso_Lavorante", "M2_Agente").
func imposta_aspetto(nome: String) -> void:
	aspetto = nome
	if is_inside_tree():
		_colora()


## Fa partire un'animazione di ANIMAZIONI (con sfumatura dalla precedente). Nomi sconosciuti → "fermo".
func imposta_animazione(nome: String, _velocita: float = 1.0) -> void:
	animazione = nome if nome in ANIMAZIONI else "fermo"


## Il punto dove si attacca un oggetto tenuto in mano (BoneAttachment3D sulla mano destra, nel modulo vero).
func mano() -> Node3D:
	return self


func _colora() -> void:
	var mat := StandardMaterial3D.new()
	var c := Color(0.9, 0.5, 0.15)
	if aspetto.contains("Agente") or aspetto.begins_with("M2"):
		c = Color(0.2, 0.3, 0.6)
	elif aspetto.begins_with("M3"):
		c = Color(0.6, 0.6, 0.6)
	elif aspetto.contains("Rosso"):
		c = Color(0.78, 0.25, 0.18)
	elif aspetto.contains("Giallo"):
		c = Color(0.93, 0.71, 0.19)
	elif aspetto.contains("Azzurro"):
		c = Color(0.49, 0.7, 0.88)
	elif aspetto.contains("Verde"):
		c = Color(0.24, 0.6, 0.36)
	mat.albedo_color = c
	if _corpo:
		_corpo.material_override = mat
