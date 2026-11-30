extends Node
## Rete — sessione di gioco e stato condiviso. SEGNAPOSTO: lo scrive il modulo Rete. Il contratto è in ARCHITETTURA.md.
## Così com'è funziona solo in locale (nessuna connessione): chi lo usa nelle prove vede un server con un solo giocatore.

signal giocatore_entrato(id: int)
signal giocatore_uscito(id: int)
signal personaggi_cambiati()                       # è cambiato chi controlla A, B, C, D
signal partita_iniziata()
signal connessione_fallita(motivo: String)
signal stato_cambiato(chiave: String, valore: Variant)
signal richiesta(peer: int, azione: StringName, argomenti: Dictionary)   # solo sul server
signal evento(nome: StringName, argomenti: Dictionary)                  # su tutti

const PORTA := 24565
const PERSONAGGI: Array[String] = ["A", "B", "C", "D"]

var giocatori: Dictionary = {}          # peer id → { "nome": String }
var controllori: Dictionary = {"A": 0, "B": 0, "C": 0, "D": 0}   # personaggio → peer id (0 = libero)
var stato: Dictionary = {}              # stato del mondo replicato: chiave → valore


func sono_server() -> bool:
	return true


func mio_id() -> int:
	return 1


func mio_personaggio() -> String:
	for p in PERSONAGGI:
		if controllori[p] == mio_id():
			return p
	return ""


func imposta_stato(chiave: String, valore: Variant) -> void:
	stato[chiave] = valore
	stato_cambiato.emit(chiave, valore)


func leggi_stato(chiave: String, predefinito: Variant = null) -> Variant:
	return stato.get(chiave, predefinito)


func chiedi(azione: StringName, argomenti: Dictionary = {}) -> void:
	richiesta.emit(mio_id(), azione, argomenti)


func annuncia(nome: StringName, argomenti: Dictionary = {}) -> void:
	evento.emit(nome, argomenti)


func chiedi_personaggio(personaggio: String) -> void:
	for p in PERSONAGGI:
		if controllori[p] == mio_id():
			controllori[p] = 0
	controllori[personaggio] = mio_id()
	personaggi_cambiati.emit()
