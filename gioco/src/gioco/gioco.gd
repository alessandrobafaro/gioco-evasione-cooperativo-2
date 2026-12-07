extends Node
## Gioco — il perno delle regole: segnali comuni e riferimenti ai sistemi (vedi REGOLE.md e ARCHITETTURA.md).
##
## I sistemi delle regole sono nodi figli di `Partita/Regole`, creati da partita.gd su ogni computer. Ognuno, nel suo
## _ready, si iscrive qui con `Gioco.iscrivi("oggetti", self)`: gli altri lo raggiungono con `Gioco.oggetti` (null se
## non c'è, per esempio nelle prove di un sistema da solo). Le decisioni si prendono solo sul server
## (`Gioco.sono_server()`); ciò che tutti devono vedere passa da `Rete.imposta_stato` e `Rete.annuncia`.
##
## Chiavi di stato condivise fra i sistemi (Rete.stato):
##   "porta/<id>"       bool | { aperta, sicura }            lo legge Edificio
##   "inv/<A-D>"        { "mano": tipo o "", "tasche": [tipi] }   che cosa ha addosso ogni personaggio (lo scrive `oggetti`)
##   "giorno"           int, da 1                             (lo scrive `giornata`)
##   "buio"             bool                                  (lo scrive chi fa il buio; Partita lo applica)
##   "allarme"          "" oppure il motivo                   (lo scrive `giornata`)
## Eventi (Rete.annuncia):
##   &"messaggio"       { testo, a: "" | "A".."D", tipo: "info"|"avviso"|"frase", chi: nome di chi parla }

signal iscritto(nome: String, sistema: Node)
## Comincia una giornata (anche la prima): ogni sistema rimette il mondo com'era la mattina. Su tutti i computer.
signal giorno_iniziato(giorno: int)
## Solo server. Un personaggio è stato scoperto: la giornata finisce. `motivo` è una frase per lo schermo.
signal allarme_scattato(motivo: String, personaggio: String)
## Solo server. Un agente ha deciso di raggiungere e perquisire un giocatore (fuori posto o con qualcosa in mano).
signal richiamo(personaggio: String, id_agente: int, motivo: String)
## Solo server. Un giocatore è stato perquisito; `sequestrati` sono i tipi degli oggetti tolti.
signal perquisito(personaggio: String, id_agente: int, sequestrati: Array)
## Su tutti: tutti e quattro sono fuori.
signal vittoria()

# i sistemi (null finché non si iscrivono)
var oggetti: Node          # oggetti del mondo, inventario, contenitori
var interazioni: Node      # che cosa si può fare con E / F, e chi lo decide
var porte: Node            # chi apre che cosa, chiavi, porte elettriche, botole
var movimenti: Node        # scale a pioli e altri spostamenti speciali del giocatore
var interfaccia: Node      # ora, inventario, messaggi (HUD)
var giornata: Node         # orologio, giorni, allarme, vittoria
var zone: Node             # dove può stare ogni personaggio
var sguardo: Node          # chi vede chi, indicatore, richiami, perquisizioni
var taccuino: Node         # indizi scoperti
var mappa: Node            # la pianta a schermo
var via1: Node             # la via di fuga 1
var scena: Node            # le cose di tutti i giorni (estintori, distributori, armadietti…) e i rimproveri
var chiacchiere: Node      # fermarsi a parlare con le guardie (e il personale)
var lavagna: Node          # la lavagna dei turni nel box agenti (src/gioco/lavagna.gd)
var rumorosi: Node         # il secchio e i vassoi che cadono se ci si va addosso (src/gioco/rumorosi.gd)
var distrazioni: Node      # la radio e i televisori accesi per distrarre le ronde (src/gioco/distrazioni.gd)
var lavoro: Node          # il posto di lavoro negli orari di lavoro: tolleranza, inviti, rimandati al lavoro (src/gioco/lavoro.gd)
var suoni: Node           # che cosa suona durante la partita (src/suoni/suoni_partita.gd; il motore è l'autoload Suoni)
var velo: Node            # le stanze in cui non si è: veli e NPC nascosti, solo disegno (src/edificio/velo_stanze.gd)

const PERSONAGGI: Array[String] = ["A", "B", "C", "D"]


func iscrivi(nome: String, sistema: Node) -> void:
	set(nome, sistema)
	sistema.tree_exited.connect(func() -> void:
		if get(nome) == sistema:
			set(nome, null))
	iscritto.emit(nome, sistema)


func sono_server() -> bool:
	return Rete.sono_server()


## La scena di gioco (null fuori dalla partita).
func partita() -> Node3D:
	return get_tree().get_first_node_in_group("partita") as Node3D


func edificio() -> Edificio:
	var p := partita()
	return p.get_node_or_null("Edificio") as Edificio if p else null


func arredi() -> Node3D:
	var p := partita()
	return p.get_node_or_null("Arredi") as Node3D if p else null


## Il nodo del personaggio "A".."D" (null se non c'è).
func giocatore(personaggio: String) -> Giocatore:
	var p := partita()
	return p.get_node_or_null("Giocatori/" + personaggio) as Giocatore if p else null


func giocatori() -> Array[Giocatore]:
	var out: Array[Giocatore] = []
	for q in PERSONAGGI:
		var g := giocatore(q)
		if g:
			out.append(g)
	return out


## Il personaggio che controllo su questo computer ("" se nessuno).
func mio() -> String:
	return Rete.mio_personaggio()


## Mostra una riga a schermo: a tutti (a = "") o a chi controlla un personaggio. Solo server.
func messaggio(testo: String, a: String = "", tipo: String = "info", chi: String = "") -> void:
	if sono_server():
		Rete.annuncia(&"messaggio", {"testo": testo, "a": a, "tipo": tipo, "chi": chi})


## Che cosa ha addosso un personaggio: { "mano": tipo o "", "tasche": [tipi] }.
func inventario(personaggio: String) -> Dictionary:
	var v: Variant = Rete.leggi_stato("inv/" + personaggio, null)
	return v if v is Dictionary else {"mano": "", "tasche": []}


func ha(personaggio: String, tipo: String) -> bool:
	var inv := inventario(personaggio)
	return inv.get("mano", "") == tipo or tipo in inv.get("tasche", [])
