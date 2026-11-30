extends Node
## Sim finta per le prove di rete: ha i metodi del contratto (avvia, istantanea, applica_istantanea, anagrafe,
## applica_anagrafe, ferma) e conta quello che riceve. L'attore la mette al posto dello script dell'autoload Sim.
## Le istantanee sono grandi più di un pacchetto UDP (circa 1,6 kB), per provare anche la frammentazione di ENet.

signal registro(minuto: float, testo: String, tipo: String)
# quello che Popolazione (ora dentro partita.tscn) si aspetta dalla Sim: i due segnali, tempo() e _sono_server();
# la Sim finta non ha persone, quindi Popolazione resta vuota
signal aggiornato()
signal anagrafe_cambiata()

var attiva := false
var persone: Array = []
var anagrafe_ricevuta: Array = []
var seme := 0
var contatore := 0
var avvii := 0
var anagrafi_ricevute := 0
var istantanee_ricevute := 0
var ultimo_contatore := -1
var fuori_ordine := 0
var istantanea_prima_di_anagrafe := false
var seme_ricevuto := 0
var _riempitivo := PackedByteArray()


func _init() -> void:
	_riempitivo.resize(1500)
	for i in _riempitivo.size():
		_riempitivo[i] = i % 251


func minuto() -> float:
	return 400.0 + contatore * 0.1


func ora() -> String:
	return "06:40"


func avvia(s: int = 1) -> void:
	seme = s
	attiva = true
	avvii += 1
	contatore = 0


func ferma() -> void:
	attiva = false


func istantanea() -> PackedByteArray:
	contatore += 1
	return var_to_bytes([contatore, seme, _riempitivo])


func applica_istantanea(b: PackedByteArray) -> void:
	istantanee_ricevute += 1
	if anagrafi_ricevute == 0:
		istantanea_prima_di_anagrafe = true
	var a: Variant = bytes_to_var(b)
	if not (a is Array) or a.size() != 3 or (a[2] as PackedByteArray).size() != 1500:
		push_error("SimFinta: istantanea rovinata")
		return
	if a[0] <= ultimo_contatore:
		fuori_ordine += 1
	ultimo_contatore = a[0]
	seme_ricevuto = a[1]


func anagrafe() -> Array:
	return [{"id": 1, "codice": "D01", "tipo": "detenuto", "nome": "Mario Rossi", "aspetto": "M1_Rosso_Lavorante"},
		{"id": 2, "codice": "A01", "tipo": "agente", "nome": "Agente Bianchi", "aspetto": "M2_Agente"}]


func applica_anagrafe(a: Array) -> void:
	anagrafi_ricevute += 1
	anagrafe_ricevuta = a.duplicate(true)      # non in `persone`: Popolazione proverebbe a disegnare voci finte


func tempo() -> float:
	return minuto() * 60.0


func _sono_server() -> bool:
	return get_node("/root/Rete").sono_server()
