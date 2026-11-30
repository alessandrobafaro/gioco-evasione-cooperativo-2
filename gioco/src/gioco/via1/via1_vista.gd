extends Node3D
## Quello che della via 1 si vede, rifatto su ogni computer dallo stato condiviso "via1/…" (anche per chi entra a
## partita iniziata): il volantino della saracinesca, quello della valvola del gasolio e la leva del quadro di scambio,
## le spie del quadro, le tracce sul pavimento dell'atrio dalle 14:30, il tecnico
## senza la borsa a tracolla quando l'ha posata in centrale termica (M3_Tecnico_SenzaBorsa).

const TRACCE := [[47.7, 37.5], [48.45, 38.2], [49.1, 39.3], [49.9, 40.2], [50.8, 41.0], [51.6, 41.7]]
const MACCHIE := ["I6_Macchia_1", "I6_Macchia_2", "I6_Macchia_3"]

var via: Node
var _tracce: Node3D
var _attesa := 0.0
var _aspetto_tecnico := ""
var _corpo_tecnico: Node = null
var _spie: Dictionary = {}
var _parti: Dictionary = {}             # chiave di stato → { nodo, proprieta, riposo, spostamento, durata }


func prepara() -> void:
	_parte("via1/acqua", "contatori_saracinesca", "G2_Volantino", "rotation:y", deg_to_rad(-1080.0), 2.0)
	_parte("via1/valvola", "generatore_cisterna", "G7_Volantino", "rotation:z", deg_to_rad(-720.0), 1.5)
	_parte("via1/scambio", "generatore_quadro_scambio", "G9_Leva", "rotation:x", deg_to_rad(180.0), 0.6)
	var quadro: Node3D = Gioco.arredi().trova("generatore_quadro_scambio") if Gioco.arredi() else null
	if quadro:
		for n in ["G9_SpiaRete", "G9_SpiaGeneratore"]:
			var s := quadro.find_child(n, true, false) as Node3D
			if s:
				_spie[n] = s
	Rete.stato_cambiato.connect(_su_stato)
	_aggiorna_tracce()
	_aggiorna_spie()


## Una parte mobile di un arredo che segue una chiave di stato (come Interazioni.parte_con_stato, ma la segue questo
## nodo: finita la partita non resta niente collegato a Rete).
func _parte(chiave: String, arredo: String, nome: String, proprieta: String, spostamento: float, durata: float) -> void:
	var a: Node3D = Gioco.arredi().trova(arredo) if Gioco.arredi() else null
	var p: Node3D = a.find_child(nome, true, false) as Node3D if a else null
	if p == null:
		push_warning("Via1: non trovo %s/%s" % [arredo, nome])
		return
	_parti[chiave] = {"nodo": p, "proprieta": proprieta, "riposo": float(p.get_indexed(proprieta)), "spostamento": spostamento, "durata": durata}
	_metti_parte(chiave, true)


func _metti_parte(chiave: String, subito: bool) -> void:
	var d: Dictionary = _parti[chiave]
	var p: Node3D = d["nodo"]
	if not is_instance_valid(p):
		return
	var verso: float = float(d["riposo"]) + (float(d["spostamento"]) if bool(Rete.leggi_stato(chiave, false)) else 0.0)
	if subito or not p.is_inside_tree():
		p.set_indexed(String(d["proprieta"]), verso)
	else:
		p.create_tween().tween_property(p, NodePath(String(d["proprieta"])), verso, float(d["durata"])).set_trans(Tween.TRANS_SINE)


func _su_stato(chiave: String, _valore: Variant) -> void:
	if _parti.has(chiave):
		_metti_parte(chiave, false)
	match chiave:
		"via1/tracce":
			_aggiorna_tracce()
		"via1/scambio", "via1/generatore", "buio":
			_aggiorna_spie()


## Le spie del quadro: «rete» accesa finché c'è la rete, «generatore» accesa con il generatore in moto.
func _aggiorna_spie() -> void:
	var rete := not bool(Rete.leggi_stato("via1/scambio", false))
	var gen := bool(Rete.leggi_stato("via1/generatore", false))
	if _spie.has("G9_SpiaRete"):
		(_spie["G9_SpiaRete"] as Node3D).visible = rete
	if _spie.has("G9_SpiaGeneratore"):
		(_spie["G9_SpiaGeneratore"] as Node3D).visible = gen


func _aggiorna_tracce() -> void:
	var si := bool(Rete.leggi_stato("via1/tracce", false))
	if not si:
		if _tracce:
			_tracce.queue_free()
			_tracce = null
		return
	if _tracce:
		return
	_tracce = Node3D.new()
	_tracce.name = "Tracce"
	add_child(_tracce)
	var radice: Node3D = Stile.modello("I6-tracce")
	if radice == null:
		return
	for i in TRACCE.size():
		var q: Array = TRACCE[i]
		var nome: String = MACCHIE[i % MACCHIE.size()]
		var proto := radice.find_child(nome, true, false) as Node3D
		if proto == null:
			continue
		var m := proto.duplicate() as Node3D
		_tracce.add_child(m)
		# girate nel verso della corsa (+X del modello lungo il percorso)
		var prossimo: Array = TRACCE[mini(i + 1, TRACCE.size() - 1)] if i < TRACCE.size() - 1 else TRACCE[i]
		var prima: Array = TRACCE[maxi(i - 1, 0)]
		var d := Vector2(float(prossimo[0]) - float(prima[0]), float(prossimo[1]) - float(prima[1]))
		m.global_transform = Transform3D(Basis(Vector3.UP, -atan2(d.y, d.x)), Mondo.a_mondo("pt", float(q[0]), float(q[1]), 0.005))
	radice.free()


## Il tecnico senza la borsa addosso quando l'ha posata (lo stato "via1/borsa"); ricontrollato ogni mezzo secondo,
## perché il suo corpo può nascere dopo (anagrafe) o essere rifatto.
func _process(dt: float) -> void:
	_attesa -= dt
	if _attesa > 0.0:
		return
	_attesa = 0.5
	var p := Gioco.partita()
	var pop := p.get_node_or_null("Popolazione") if p else null
	if pop == null or not pop.has_method("corpo"):
		return
	if not Sim.has_method("persona_da_codice"):
		return
	var id: int = Sim.persona_da_codice("T1")
	if id < 0:
		return
	var corpo: Node = pop.call("corpo", id)
	if corpo == null or not corpo.has_method("imposta_aspetto"):
		return
	var voluto := "M3_Tecnico_SenzaBorsa" if bool(Rete.leggi_stato("via1/borsa", false)) else "M3_Tecnico"
	if corpo != _corpo_tecnico or voluto != _aspetto_tecnico:
		_corpo_tecnico = corpo
		_aspetto_tecnico = voluto
		corpo.call("imposta_aspetto", voluto)
		Stile.applica(corpo)
