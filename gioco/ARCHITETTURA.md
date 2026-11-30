# Evasione — architettura del gioco

Gioco cooperativo per 4 giocatori (anche via internet), in terza persona, fatto con **Godot 4.7** e GDScript.
Questo file è il contratto fra i moduli: chi scrive un modulo rispetta i nomi e le firme scritti qui, e gli altri
moduli possono contarci. Se un contratto va cambiato, lo si scrive qui.

## Da dove viene tutto

| Cosa | Dove | Come arriva nel gioco |
|---|---|---|
| Piante del carcere (4 livelli, in metri) | `strumenti/gen2.js`, `gen3.js` | `gioco/dati/piante.json` |
| Routine di detenuti e agenti | `strumenti/routine/dati.js`, `motore.js` | `gioco/dati/routine.json` + il modulo `sim` |
| Via di fuga 1, «Il cunicolo» | `strumenti/gen4.js` (solo la via 1; le altre si ignorano) | modulo `gioco` |
| Modelli 3D | `asset/blender/*.py` → `asset/modelli/*.glb` | copiati in `gioco/modelli/` |

`node strumenti/esporta-godot.js` rifà `piante.json`, `routine.json` e la copia dei modelli. Va rilanciato dopo ogni
modifica a piante, routine o modelli. `node strumenti/routine/prova.js` deve continuare a dire «tutto a posto».

## Coordinate

- **Di pianta**: `x` verso est (0–54 m), `y` verso sud (0–44 m), più il piano: `"s"` sotterraneo, `"pt"` piano terra,
  `"p1"` primo piano, `"t"` tetti. Direzioni in gradi: 0 est, 90 sud, 180 ovest, 270 nord. Sono quelle delle piante e
  delle routine, e sono quelle che si usano nei dati e nella simulazione.
- **In Godot**: `X = x`, `Z = y`, `Y` = quota. Pavimenti a −3,5 / 0 / +3,5 / +7,0 m. Il tetto basso dell'Ala B
  (zona `roof-lo` della pianta `p1`) è all'aperto alla quota del primo piano. Scala **1:1**: niente ingrandimenti.
- Le conversioni stanno nell'autoload **`Mondo`** (`src/nucleo/mondo.gd`): `a_mondo(piano, x, y)`, `a_pianta(v3)`,
  `piano_di(quota)`, `rot_y(gradi)`, `stanza(piano, x, y)`, `pianta(piano)`, e le costanti (`QUOTA`, `ALTEZZA_MURO`,
  gli strati di collisione `STRATO_*`).
- **Modelli**: fatti in Blender con il davanti verso −Y e Z in alto; nel `.glb` importato da Godot il davanti è
  **+Z** e l'alto è +Y. L'origine è a terra al centro dell'ingombro (oggetti a muro: sul muro). Vedi `asset/blender/STILE.md`.
  Un nodo di gioco ha invece il davanti verso **−Z** (convenzione di Godot): chi istanzia un modello lo gira di conseguenza.

## `piante.json`

`{ larghezza, profondita, altezza_piano, piani: { s, pt, p1, t }, collegamenti: [...] }`. Per ogni piano:

- `muri`: `[x, y, w, h]` rettangoli pieni, già tagliati dove ci sono le aperture.
- `aperture`: `{ ax, c, a, b, k, t, h, s, sec }` — un vano nel muro lungo l'asse `ax` (`"h"`: muro orizzontale a `y = c`,
  da `x = a` a `x = b`; `"v"`: muro verticale a `x = c`, da `y = a` a `y = b`), spessore `t`. Tipo `k`:
  `d` porta, `bd` porta a sbarre, `g` cancello/grata, `w` finestra con inferriata, `gl` vetro blindato, `r` serranda,
  `o` varco aperto. Per le porte: `h` lato del cardine (`"s"` = dalla parte di `a`), `s` verso d'apertura (±1), `sec` porta di sicurezza.
- `arredi`: `[x, y, w, h, classe]` e `cerchi`: `[x, y, r, classe]` — gli ingombri disegnati in pianta. La classe `f` è un
  ostacolo (la simulazione non ci passa); le altre sono segni a terra.
- `zone`: `[x, y, w, h, classe]` (`void` = vuoto sul piano di sotto, `roof-lo` = tetto basso, `zone-you` = la cella dei giocatori…).
- `telecamere`: `[x, y, direzione, portata, apertura]`.
- `stanze`: `{ id, nome, r: [x1, y1, x2, y2] }`.
- `collegamenti`: scale e montacarichi: `{ id, nome, tempo, ingombro: [x, y, w, h], piani: { piano: [x, y] }, chi: [...] }`.

## Chi comanda (rete)

- Il **server** (il giocatore che ospita, oppure un server dedicato senza schermo) è l'unico che fa girare la
  simulazione, apre e chiude le porte, sposta gli oggetti, fa passare il tempo e decide allarmi e vittoria.
- Ogni giocatore muove **il proprio personaggio** sul proprio computer e ne spedisce la posizione; per tutto il resto
  **chiede** al server (`Rete.chiedi`) e aspetta che lo stato cambi.
- I quattro personaggi giocabili **A, B, C, D** esistono sempre. Con meno di 4 giocatori quelli liberi restano fermi, e
  un giocatore può passare a uno libero (`cambia_personaggio`): serve a giocare in 2–3 e a provare il gioco da soli.

### Autoload `Rete` (`src/rete/rete.gd`)

```gdscript
signal giocatore_entrato(id: int)
signal giocatore_uscito(id: int)
signal personaggi_cambiati()
signal partita_iniziata()
signal connessione_fallita(motivo: String)
signal stato_cambiato(chiave: String, valore: Variant)
signal richiesta(peer: int, azione: StringName, argomenti: Dictionary)   # solo sul server
signal evento(nome: StringName, argomenti: Dictionary)                  # su tutti

var giocatori: Dictionary      # peer id → { "nome": String }
var controllori: Dictionary    # "A".."D" → peer id, 0 se libero
var stato: Dictionary          # stato del mondo replicato

func ospita(nome: String, porta: int = PORTA) -> Error      # crea la partita (prova ad aprire la porta con UPnP)
func entra(indirizzo: String, nome: String, porta: int = PORTA) -> Error
func esci() -> void
func sono_server() -> bool
func mio_id() -> int
func mio_personaggio() -> String                             # "" se non ne controllo nessuno
func chiedi_personaggio(personaggio: String) -> void         # il server lo concede se è libero
func inizia_partita() -> void                                # solo chi ospita

func imposta_stato(chiave: String, valore: Variant) -> void  # SOLO server: replica a tutti, anche a chi entra dopo
func leggi_stato(chiave: String, predefinito = null) -> Variant
func chiedi(azione: StringName, argomenti: Dictionary = {}) -> void    # client → server: emette `richiesta` sul server
func annuncia(nome: StringName, argomenti: Dictionary = {}) -> void    # SOLO server → tutti: emette `evento` ovunque
```

`stato` è il modo normale di condividere qualcosa: porte (`"porta/<id>"`), oggetti, interruttori, allarme. Le chiavi sono
stringhe con il prefisso del modulo; i valori sono tipi semplici (numeri, stringhe, Array, Dictionary). Chi disegna il
mondo ascolta `stato_cambiato`. `annuncia` è per le cose che succedono una volta (un rumore, una frase detta).

Rete spedisce anche, senza che gli altri moduli se ne occupino:

- lo stato dei giocatori: chiama `Giocatore.stato_rete()` su chi controlla il personaggio e
  `Giocatore.applica_stato_rete(a)` sugli altri, circa 20 volte al secondo;
- la simulazione: sul server chiama `Sim.istantanea()` circa 10 volte al secondo e sui client
  `Sim.applica_istantanea(bytes)`; quando un client entra gli manda `Sim.anagrafe()` → `Sim.applica_anagrafe(a)`.

## La scena di gioco

```
Partita (Node3D)                res://scene/partita.tscn
├─ Edificio                     res://scene/edificio.tscn     muri, pavimenti, porte, scale, luci
├─ Arredi                       res://scene/arredi.tscn       i modelli nelle stanze
├─ Popolazione                  res://scene/popolazione.tscn  i corpi di detenuti, agenti, visitatori
├─ Giocatori (Node3D)           quattro res://scene/giocatore.tscn chiamati A, B, C, D
└─ Interfaccia (CanvasLayer)    ora, inventario, messaggi
```

Edificio, Arredi e Popolazione **si costruiscono da soli in `_ready()`** a partire dai dati, uguali su tutti i computer.

## I moduli

Ogni modulo ha la sua cartella in `src/` e le sue prove in `test/<modulo>/`. Un modulo non modifica i file di un altro,
né `project.godot`, `src/nucleo/`, questo file: se serve, lo si segnala.

### `edificio` — `scene/edificio.tscn`, `src/edificio/`

Costruisce i quattro livelli da `Mondo.piante`: muri con i vani, pavimenti e solai (con i vuoti delle zone `void`),
finestre, vetri, grate, porte, scale percorribili a piedi, scivolo della biancheria, botole, cunicolo, cortile, tetti,
muro di cinta, strada. Nodi `Piano_s`, `Piano_pt`, `Piano_p1`, `Piano_t`.

- **Aspetto degli interni** (scelta del committente): pareti a due colori come nelle anteprime degli asset — fascia
  bassa verde-azzurra fino a 1,20 m (`zoccolo` di `asset/blender/comune.py`), parte alta chiara (`intonaco`); piastrelle
  chiare in docce e bagni. **Ogni ambiente ha il soffitto**, e sul soffitto ci sono luci (`I3_Neon`, `I7_Plafoniera`),
  condotti d'aerazione (`A19`), ventole ed estrattori (`I7_VentolaPale`, `I7_Estrattore`), rilevatori di fumo.
- Collisioni: muri e pavimenti su `STRATO_MONDO | STRATO_VISTA`; vetri, finestre e sbarre solo su `STRATO_MONDO`
  (fermano i corpi, non lo sguardo).
- **Porte**: ogni apertura `d`, `bd`, `g`, `r` è un nodo `Porta` (`class_name Porta`, gruppo `"porte"`) con
  `id` (`"<piano>:<indice in aperture>"`), `piano`, `tipo`, `centro: Vector2`, `sicura: bool`, `aperta: bool` (cambiarla
  anima il battente e accende/spegne la collisione), `segnale cambiata`. `Edificio.porta(id)`,
  `Edificio.porta_vicina(piano, x, y, raggio)`. La porta non decide chi può aprirla: lo fa il modulo `gioco`.
- **Telecamere**: un nodo per ogni telecamera, gruppo `"telecamere"`, con `piano`, `x`, `y`, `direzione`, `portata`, `apertura`.
- **Luci**: `Edificio.imposta_buio(si: bool)` spegne tutto (resta appena visibile): è il buio della via 1.
- `Edificio.percorso_collegamento(id, piano_da, piano_a) -> PackedVector3Array`: la linea che un personaggio segue per
  salire o scendere una scala.

### `arredi` — `scene/arredi.tscn`, `src/arredi/`, `dati/arredi.json`

Mette i modelli nelle stanze. `arredi.json` è una lista di
`{ id, modello, nodo, piano, x, y, dir, alza, collisione, etichette }`: `modello` è il file in `res://modelli/` senza
estensione, `nodo` (facoltativo) il pezzo da prendere quando il file è un kit, `dir` in gradi di pianta verso cui guarda
il davanti. Gli ingombri devono coincidere con gli `arredi` di `piante.json`, perché la simulazione cammina attorno a quelli.

- Ogni arredo è un nodo con il nome = `id`, nel gruppo `"arredi"`, con i meta `modello` ed `etichette`; le parti mobili
  (ante, cassetti, coperchi, leve) restano nodi figli con il nome che hanno nel modello.
- `Arredi.trova(id) -> Node3D`, `Arredi.con_etichetta(etichetta) -> Array[Node3D]`.
- Collisione ferma (`STRATO_MONDO`, e `STRATO_VISTA` se è più alto di 1,5 m) per gli arredi che ingombrano.

### `sim` — autoload `Sim`, `scene/popolazione.tscn`, `src/sim/`

Porta in GDScript il motore delle routine (`strumenti/routine/motore.js`) e i suoi dati. Gira **solo sul server**, in
coordinate di pianta, con le sue griglie da 25 cm ricavate da `piante.json`.

```gdscript
signal registro(minuto: float, testo: String, tipo: String)
signal ordine_finito(id: int, etichetta: String)

var attiva: bool
var persone: Array[Dictionary]      # una voce per persona, vedi sotto. Sui client la riempie applica_istantanea

func avvia(seme: int = 1) -> void    # server
func minuto() -> float               # minuti di gioco dalla mezzanotte del primo giorno (valido anche sui client)
func ora() -> String                 # "HH:MM"
func persona(codice: String) -> Dictionary
func istantanea() -> PackedByteArray           # server
func applica_istantanea(b: PackedByteArray)    # client
func anagrafe() -> Array                       # server: la parte che non cambia (id, codice, tipo, nome, aspetto)
func applica_anagrafe(a: Array)                # client
```

**Persona**: `{ id: int, codice: String, tipo: "detenuto"|"agente"|"visitatore"|"civile", nome, aspetto, piano, x, y,
dir, andatura: 0 fermo | 1 passo | 2 corsa, posa: String (un nome di Personaggio.ANIMAZIONI), visibile: bool,
attivita: String }`.

Regia, per il modulo `gioco` (solo server): `rumore(piano, x, y, tipo)`, `aggiungi_persona(def) -> int`,
`ordina(id, passi: Array, priorita, etichetta)` (una sequenza di passi «vai lì, aspetta, mettiti in posa, chiama»
che interrompe la routine e poi la lascia riprendere), `annulla_ordine(id, etichetta)`,
`linea_libera(piano, x1, y1, x2, y2) -> bool`, `vede(id, piano, x, y) -> bool`,
`percorso(piano, x1, y1, piano2, x2, y2, profilo) -> Array`.

I quattro giocatori sono detenuti della cella segnata `zone-you` e fanno i lavori della via 1 (A e B lavanderia,
C officina, D pulizie): la simulazione non crea detenuti al loro posto.

`Popolazione` (su ogni computer) tiene un `Personaggio` per ogni persona visibile e lo muove con dolcezza fra
un'istantanea e l'altra.

### `personaggi` — `scene/personaggio.tscn`, `src/personaggi/`, `modelli/personaggi/`

`class_name Personaggio` (Node3D, davanti −Z, origine fra i piedi): modello con scheletro e animazioni.

```gdscript
const ANIMAZIONI: Array[String]      # i nomi validi, vedi src/personaggi/personaggio.gd
func imposta_aspetto(nome: String)   # "M1_Rosso_Lavorante", "M2_Agente", "M3_Tecnico"…
func imposta_animazione(nome: String, velocita: float = 1.0)
func mano() -> Node3D                # dove si attacca l'oggetto tenuto in mano
```

### `giocatore` e `stile` — `scene/giocatore.tscn`, `src/giocatore/`, `src/stile/`

`class_name Giocatore` (CharacterBody3D, strato `STRATO_GIOCATORI`): movimento, corsa, accovacciarsi, telecamera in
terza persona che gira con il mouse e non attraversa i muri. `personaggio: String`, `controllato_da_me() -> bool`,
`stato_rete() -> Array`, `applica_stato_rete(a: Array)`. Le azioni di input sono in `Comandi` (`src/nucleo/comandi.gd`).

Autoload `Stile`: l'aspetto da cartone (colori pieni, ombra a bande, contorno nero sottile) per tutto il gioco.
`Stile.applica(radice)` su ogni modello istanziato; `Stile.modello(nome) -> Node3D` istanzia `res://modelli/<nome>.glb`
già con lo stile; `Stile.ambiente() -> WorldEnvironment` con cielo e luce del gioco.

### `rete` — autoload `Rete`, `scene/principale.tscn`, `src/rete/`, `src/ui/menu/`

Menu iniziale (ospita / entra / nome), sala d'attesa con la scelta del personaggio, avvio della partita, e tutto
quello che è scritto sopra in «Chi comanda».

### `gioco` — `src/gioco/`, `src/ui/`

Le regole: interazioni, inventario, porte e chiavi, sguardo di agenti e telecamere, perquisizioni, allarme, cattura,
e la via di fuga 1 dall'inizio alla fine.

## Prove

- `strumenti/prova.sh res://test/<modulo>/<prova>.gd` — senza schermo; esce con 0 se va bene.
- `strumenti/foto.sh res://test/<modulo>/<scena>.tscn` — con lo schermo finto, per salvare immagini in `foto/` e guardarle.
- La documentazione delle classi di Godot 4.7 è in `/opt/godot/doc` (XML), se in questa macchina c'è.

## Lingua

Commenti, nomi dei file, testi del gioco: italiano. Il codice è tipizzato dove costa poco.
