class_name Porta
extends Node3D
## Porta — ogni apertura che si apre e si chiude: porte (d), porte a sbarre (bd), cancelli e grate (g), serrande (r)
## delle piante, più botole e tombini ("botola") e gli sportelli dello scivolo ("sportello"). Vedi ARCHITETTURA.md.
##
## Il nodo sta al centro del vano, a terra, sull'asse del muro (per le botole: al centro del foro, a filo pavimento).
## `aperta` anima il battente e accende o spegne la collisione; la porta non decide chi la può aprire.

signal cambiata(porta: Porta)

const DURATA := 0.7

var id := ""                     # "<piano>:<indice in aperture>", o "<piano>:botola" ecc. per quelle fuori dalle piante
var piano := ""
var tipo := ""                   # d, bd, g, r, botola, sportello
var centro := Vector2.ZERO       # in coordinate di pianta
var larghezza := 0.9             # luce del vano, in metri
var modello := ""                # il .glb usato (senza estensione)
var fissa := false               # grata fissa disegnata come cancello (gabbia degli attrezzi): di solito non si apre
var durata := DURATA             # secondi per aprirsi o chiudersi del tutto
var sicura := false:
	set(v):
		if v == sicura:
			return
		sicura = v
		cambiata.emit(self)
var aperta: bool:
	get:
		return _aperta
	set(v):
		_imposta_aperta(v, false)

var _aperta := false
var _parti: Array = []           # [{ nodo, proprieta, chiusa, aperta, da, a }]
var _forme: Array[CollisionShape3D] = []
var _progresso := 0.0            # 0 chiusa, 1 aperta
var _tween: Tween
var _turno := 0                  # per apri_per: solo l'ultima richiesta richiude


## Una parte che si muove: `proprieta` (es. "rotation:y", "position:x", "scale:y") va da `chiusa` ad `aperta`
## mentre il progresso passa da `da` ad `a` (per i movimenti in due tempi, come la grata del tombino).
func aggiungi_parte(nodo: Node3D, proprieta: String, chiusa: float, aperta_: float, da: float = 0.0, a: float = 1.0) -> void:
	_parti.append({"nodo": nodo, "proprieta": proprieta, "chiusa": chiusa, "aperta": aperta_, "da": da, "a": a})
	nodo.set_indexed(proprieta, lerpf(chiusa, aperta_, _progresso))


## Una parte che segue una tabella invece di una retta: `tempi` (da 0 a 1, in ordine, come frazione dell'apertura
## del battente) → `valori`. Serve al braccio del chiudiporta A31, che si piega mentre l'anta gira.
func aggiungi_parte_tabella(nodo: Node3D, proprieta: String, tempi: Array, valori: Array) -> void:
	_parti.append({"nodo": nodo, "proprieta": proprieta, "tempi": tempi, "valori": valori, "da": 0.0, "a": 1.0})
	nodo.set_indexed(proprieta, _da_tabella(tempi, valori, _progresso))


static func _da_tabella(tempi: Array, valori: Array, t: float) -> float:
	if t <= float(tempi[0]):
		return valori[0]
	for i in range(1, tempi.size()):
		if t <= float(tempi[i]):
			var f := (t - float(tempi[i - 1])) / maxf(float(tempi[i]) - float(tempi[i - 1]), 1e-6)
			return lerpf(valori[i - 1], valori[i], f)
	return valori[valori.size() - 1]


## Le forme di collisione che esistono solo a porta chiusa.
func aggiungi_forma(f: CollisionShape3D) -> void:
	_forme.append(f)
	f.disabled = _aperta


func forme() -> Array[CollisionShape3D]:
	return _forme


func apri() -> void:
	aperta = true


func chiudi() -> void:
	aperta = false


## Si apre e si richiude da sola dopo `secondi`. Una nuova richiesta prima della chiusura ricomincia l'attesa;
## una chiusura o apertura esplicita nel frattempo annulla la chiusura automatica.
func apri_per(secondi: float) -> void:
	aperta = true
	_turno += 1
	var mio := _turno
	if not is_inside_tree():
		return
	await get_tree().create_timer(secondi, false, true).timeout
	if is_instance_valid(self) and mio == _turno:
		aperta = false


## Porta subito nello stato voluto, senza animazione (per chi entra in partita a metà).
func imposta_subito(si: bool) -> void:
	_imposta_aperta(si, true)


func _imposta_aperta(v: bool, subito: bool) -> void:
	if v == _aperta and not subito:
		return
	var cambia := v != _aperta
	_aperta = v
	_turno += 1
	if _tween:
		_tween.kill()
		_tween = null
	if v:
		# la collisione sparisce subito: si passa appena il battente comincia a muoversi
		for f in _forme:
			f.set_deferred("disabled", true)
	if subito or not is_inside_tree():
		_applica(1.0 if v else 0.0)
		if not v:
			for f in _forme:
				f.set_deferred("disabled", false)
	else:
		var resto := absf((1.0 if v else 0.0) - _progresso) * durata
		_tween = create_tween()
		_tween.tween_method(_applica, _progresso, 1.0 if v else 0.0, maxf(resto, 0.01))
		if not v:
			_tween.tween_callback(_riaccendi_forme)
	if cambia:
		cambiata.emit(self)


func _riaccendi_forme() -> void:
	if not _aperta:
		for f in _forme:
			f.disabled = false


func _applica(p: float) -> void:
	_progresso = p
	for q in _parti:
		var span: float = maxf(float(q["a"]) - float(q["da"]), 0.001)
		var t := clampf((p - float(q["da"])) / span, 0.0, 1.0)
		t = t * t * (3.0 - 2.0 * t)
		var n: Node3D = q["nodo"]
		if q.has("tempi"):
			n.set_indexed(q["proprieta"], _da_tabella(q["tempi"], q["valori"], t))
		else:
			n.set_indexed(q["proprieta"], lerpf(q["chiusa"], q["aperta"], t))


## Quanto è aperta adesso (0 chiusa, 1 aperta).
func progresso() -> float:
	return _progresso
