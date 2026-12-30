# Evasione — architettura del gioco

Gioco cooperativo per 4 giocatori (anche via internet), con la vista isometrica (vedi «La vista isometrica»), fatto
con **Godot 4.7** e GDScript.
Questo file è il contratto fra i moduli: chi scrive un modulo rispetta i nomi e le firme scritti qui, e gli altri
moduli possono contarci. Se un contratto va cambiato, lo si scrive qui.

È lungo: non serve leggerlo tutto. In `CLAUDE.md`, nella radice, c'è scritto quale sezione leggere per ogni argomento;
`grep -n '^#' gioco/ARCHITETTURA.md` ne dà l'indice.

## Da dove viene tutto

| Cosa | Dove | Come arriva nel gioco |
|---|---|---|
| Piante del carcere (4 livelli, in metri) | `strumenti/gen2.js`, `gen3.js`; le inferriate sui corridoi in `strumenti/inferriate.js` | `gioco/dati/piante.json` |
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
  (zona `roof-lo` della pianta `p1`) è all'aperto alla quota del primo piano. Le **piante** sono in scala **1:1**
  (stanze, muri, posizioni e ingombri degli arredi, punti della simulazione), e così le quote dei piani, dei solai,
  delle scale e dei soffitti. Le **persone** sono rimpicciolite dello stesso fattore `Mondo.SCALA_PERSONE`, e quello che
  si misura in altezza nell'ambiente (porte, finestre, arredi, oggetti…) di `Mondo.SCALA_ALTEZZE` (vedi «La statura
  delle persone e le proporzioni»).
- Le conversioni stanno nell'autoload **`Mondo`** (`src/nucleo/mondo.gd`): `a_mondo(piano, x, y)`, `a_pianta(v3)`,
  `piano_di(quota)`, `rot_y(gradi)`, `stanza(piano, x, y)`, `pianta(piano)`, e le costanti (`QUOTA`, `ALTEZZA_MURO`,
  `SCALA_PERSONE`, `SCALA_ALTEZZE`, gli strati di collisione `STRATO_*`).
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
  Le **inferriate sui corridoi** sono `w` con in più `f: "inferriata"` (e `alta: true` per quelle sopra la testa): stanno
  in fondo all'elenco di ogni piano, dopo tutte quelle di `gen2.js` (vedi «Le inferriate sui corridoi»).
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

func ospita(nome: String, porta: int = PORTA) -> Error      # crea la partita (e la rende raggiungibile: il tramite)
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
  `Sim.applica_istantanea(bytes)` (posizioni, pose, quello che le persone hanno in mano e le scorte della mensa);
  quando un client entra gli manda `Sim.anagrafe()` → `Sim.applica_anagrafe(a)`.

**Lavori lunghi e connessione: `Rete.respira()`.** La scena della partita si costruisce tutta in un fotogramma
(5–6 s): in quel tempo il gioco non serve la connessione. ENet misura il tempo di andata e ritorno dalle conferme dei
pacchetti, quindi dopo un caricamento lo crede di secondi, e da lì calcola dopo quanto rispedire un pacchetto perso
(una decina di secondi). Bastava perdere un pacchetto appena finito di caricare perché un giocatore restasse dieci
secondi senza stato: fermo per gli altri, «Sei troppo lontano» a ogni azione (succedeva quando il server finiva di
caricare prima di un client; `test/collaudo/prova_rete_intera.sh` falliva al primo passo una volta su due).
Chi fa un lavoro lungo chiama quindi `Rete.respira()` a ogni giro dei suoi cicli (i passi di `Edificio._ready`, le
aperture dei muri, i riquadri del `Fusore`, i soffitti, l'unione delle superfici, gli arredi e le loro ombre, la
popolazione, i sistemi della partita): al più ogni 25 ms serve la connessione (`ENetMultiplayerPeer.poll()`: conferma
e spedisce, i messaggi arrivati restano in coda fino al fotogramma dopo). Fuori da una sessione non fa niente. Il
tratto più lungo senza respiro, durante il caricamento, è di circa 150 ms: un pezzo nuovo e lento della scena deve
chiamarla anche lui.

## La scena di gioco

```
Partita (Node3D, src/gioco/partita.gd)   res://scene/partita.tscn
├─ Edificio                     res://scene/edificio.tscn     muri, pavimenti, soffitti, porte, scale, luci, telecamere
├─ Arredi                       res://scene/arredi.tscn       i modelli nelle stanze (e i punti segnati, Arredi/Punti)
├─ Popolazione                  res://scene/popolazione.tscn  i corpi di detenuti, agenti, visitatori
├─ Giocatori (src/rete/giocatori_rete.gd)   quattro res://scene/giocatore.tscn chiamati A, B, C, D
├─ MenuPartita (CanvasLayer)    il menu di pausa (Esc)
└─ WorldEnvironment, sole       li aggiunge Partita da Stile.ambiente() e Stile.sole()
```

Edificio, Arredi e Popolazione **si costruiscono da soli in `_ready()`** a partire dai dati, uguali su tutti i computer
(circa 3 secondi in tutto). `Partita.imposta_buio(si)` spegne insieme le luci di Edificio e l'ambiente di Stile.

## I moduli

Ogni modulo ha la sua cartella in `src/` e le sue prove in `test/<modulo>/`. **L'interfaccia completa di ogni modulo è
descritta in testa al suo script principale**: qui c'è il riassunto. Un modulo non modifica i file di un altro: se
serve, lo si segnala.

### `edificio` — `scene/edificio.tscn`, `src/edificio/edificio.gd` (`class_name Edificio`)

Costruisce i quattro livelli da `Mondo.piante`: muri (scatole generate, coincidono con la pianta), solai, soffitti
attrezzati, finestre, porte, scale a rampa percorribili, montacarichi, scivolo, cunicolo, cortile, tetti, strada.

- **Aspetto degli interni** (scelta del committente): pareti a due colori come nelle anteprime degli asset — fascia
  bassa verde-azzurra fino a 1,20 m (`zoccolo` di `asset/blender/comune.py`), parte alta chiara (`intonaco`); piastrelle
  in docce, bagni e cucina; cemento nei locali tecnici. **Ogni ambiente ha il soffitto**, con luci (`I3_Neon`,
  `I7_Plafoniera`), condotti d'aerazione (`A19`), ventole ed estrattori (`I7_VentolaPale`, `I7_Estrattore`), rilevatori.
- Collisioni: muri e pavimenti su `STRATO_MONDO | STRATO_VISTA`; vetri, finestre e sbarre solo su `STRATO_MONDO`.
  Quello che pende dai soffitti (controsoffitti, dorsali dei condotti, ventole, estrattori, plafoniere, rilevatori,
  bocchette con il loro tronco di condotto, lampade d'emergenza, telecamere a muro) ha una scatola solo su
  `STRATO_TELECAMERA` (64, corpo «soffitto» fra le `Collisioni` del piano), fatta dove si mette il pezzo
  (`soffitti.gd`, `telecamere.gd`), prima che le mesh si fondano. La guardava solo la telecamera in terza persona; la
  vista isometrica sta sopra il taglio e non la guarda: oggi non la legge nessuno.
- **Inferriate sui corridoi** (le aperture `w` con `f: "inferriata"`): sbarre senza vetro fra le stanze e i corridoi,
  fuse nella mesh del piano; non ci si passa, ma lo sguardo sì. Vedi «Le inferriate sui corridoi».
- **Porte**: 127 nodi `Porta` (`src/edificio/porta.gd`, gruppo `"porte"`), chiusi alla partenza: `id`
  (`"<piano>:<indice in aperture>"`, più `s:botola`, `pt:botola`, `pt:tombino`, `pt:scivolo`, `p1:scivolo`), `piano`,
  `tipo` (`d`, `bd`, `g`, `r`, `botola`, `sportello`), `centro: Vector2`, `larghezza`, `sicura`, `fissa`, `aperta`
  (cambiarla anima e toglie la collisione), `apri()`, `chiudi()`, `apri_per(secondi)`, `imposta_subito(si)`,
  `progresso()`, segnale `cambiata`. **Edificio ascolta `Rete.stato_cambiato` sulle chiavi `"porta/<id>"`** (valore
  `bool`, oppure `{aperta, sicura}`): per aprire una porta su tutti i computer il server fa
  `Rete.imposta_stato("porta/pt:17", true)`. La porta non decide chi può aprirla.
- **Porte delle celle** (le 36 `bd` di C1–C32 e dell'isolamento, `modello == "A3-porta-cella"`): solo l'inferriata
  `A3_Cancello` del modello A3. Il blindo (`A3_Blindo`, con sportello e vecchia targhetta) e le sue cerniere sul telaio
  si tolgono in `muri.gd` (`_solo_inferriata`, a tempo di esecuzione: il .glb resta com'è). Il +Z del modello guarda
  il corridoio, così il cancello sta sul filo del muro dalla parte del corridoio (della sala comune, del ballatoio) e
  si apre di `GRADI_INFERRIATA` (100°) verso di lui, con il cardine della pianta (il modello si specchia). Sono «rade»
  (`STRATI_RADI`): fermano i corpi, non lo sguardo (come prima nella griglia della vista della simulazione, dove le
  `bd` non sono mai state chiuse). Il numero (`A 1`…`A 32`, `I 1`…`I 4`) sta su una targhetta sul muro sopra il vano,
  dalla parte del corridoio: nodo `A3_Numero` figlio della Porta (non del modello), meta `targa` = il testo.
  Prova: `test/edificio/prova_celle.tscn` (anche gli ingombri dell'anta che si apre, contro collisioni, mesh, arredi e
  altre porte; elenca le altre porte a battente che aperte entrano in qualcosa).
- `porta(id)`, `porte()`, `porta_vicina(piano, x, y, raggio)`; `punto(nome) -> Vector3` e `punti()` (i punti notevoli:
  `scivolo_dentro_pt`, `scivolo_arrivo`, `carrello_scivolo`, `botola_cunicolo`, `cunicolo_ovest`, `cunicolo_bivio`,
  `cunicolo_est`, `botola_portineria`, `portineria`, `porta_atrio`, `portone`, `strada`, `fuori`…);
  `scale_a_pioli()` (i pozzi con i pioli: botola del cunicolo, botola della portineria, tombino, due marinare);
  `montacarichi()` (`vai("s"|"pt")`, segnale `arrivato`); `percorso_collegamento(id, piano_da, piano_a)`;
  `quota_calpestio(punto)` (il gradino disegnato o la finitura del pavimento sotto il punto, NAN se non è a terra:
  per le ombre di contatto delle persone).
- **Il cunicolo ha il pavimento a −5,80 m**, sotto il sotterraneo: ci si scende dalla botola `s:botola` e si risale
  dalla `pt:botola`, per pozzi a pioli. Lo scivolo ha la bocca a 0,70 m da terra: non ci si entra camminando.
- **Telecamere**: 16 nodi (gruppo `"telecamere"`) con `piano`, `x`, `y`, `direzione`, `portata`, `apertura`, `tipo`,
  `accesa`, `nel_cono(px, py)`.
- `imposta_buio(si)`: spegne luci e neon, accende le lampade d'emergenza, ferma le ventole, spegne le telecamere.
- Segnale `giocatore_in_strada(corpo)`: un corpo sugli strati giocatori/PNG è uscito dal portone sulla strada.

### `arredi` — `scene/arredi.tscn`, `src/arredi/arredi.gd`, `dati/arredi.json`, `dati/arredi-punti.json`

879 arredi sui tre livelli, generati da `node strumenti/arredi/genera.js` (regole stanza per stanza; dopo aver
aggiunto un modello: `godot --headless -s ../strumenti/arredi/misura-modelli.gd` dalla cartella `gioco/`).

- Ogni arredo è un nodo con nome = `id`, gruppo `"arredi"`, meta `modello`, `nodo`, `etichette`, `piano`; davanti −Z;
  le parti mobili (ante, cassetti, leve, volantini) restano nodi figli con il nome che hanno nel modello.
- `trova(id)`, `con_etichetta(etichetta)`, `mostra_piano(piano, si)`. I **punti segnati** (`Arredi/Punti`, `Marker3D`,
  gruppo `"arredi_punti"`) si trovano allo stesso modo.
- `quota_appoggio(piano, x, y, da, a)`: la superficie di arredo più alta sotto un punto (sui triangoli dei modelli),
  fra `da` e `a` metri sopra il pavimento; NAN se non c'è niente. La usa Popolazione per sedili e materassi.
- I decori dei muri e dei pavimenti (etichetta `decoro`) non hanno mesh loro: sono fusi per riquadro in
  `Piano_<p>/Decori`; orologi, lavagna del menù e cartelli del pavimento bagnato li muove `Arredi/Tempo` (vedi «Decori
  dei muri e oggetti che cambiano con l'ora»).
- Gli arredi della via 1 hanno l'etichetta `via1`: `officina_pannello_attrezzi`, `officina_sagoma_piede_di_porco`,
  `biancheria_carrello_1`, `scivolo_carrello_arrivo`, `lavanderia_essiccatoio_1..3`, `lavanderia_carrello_1..3`,
  `lavanderia_bacheca`, `lavanderia_foglio_guasti`, `contatori_saracinesca`, `centrale_caldaia_1..2`,
  `generatore_gruppo`, `generatore_cisterna`, `generatore_quadro_scambio`, `generatore_targa`,
  `corr_serv_cartello_lavoranti`, `infermeria_carrello_farmaci`, `infermeria_lettino`, `portineria_bancone`,
  `portineria_sedia`, `portineria_cartello_pausa`, `ristoro_frigo`, `ristoro_microonde_1..2`, `atrio_bagno_wc`,
  `sala_comune_bacheca_regolamento`. `dati/via1_oggetti.json` dice per ogni cosa della via modello, nodo, parti mobili
  (asse e corsa), icona e posizione suggerita.

#### Attrezzi del mestiere (modelli P1–P6)

85 arredi con l'etichetta `mestiere` (più una per la cosa: `tazza`, `pianta`, `faldoni`…) nelle aggiunte
`strumenti/arredi/aggiunte/sanita_cultura.js` (infermeria, degenza, biblioteca), `ingresso.js` (posta, spaccio,
matricola, visite, controllo, atrio), `agenti.js` (box, posto dell'isolamento, uffici del primo piano) ed `esterni.js`
(cortile, tetti). Nessuno ha regole di gioco né si raccoglie.
- Le cose piccole (sui piani e a muro) hanno `collisione: 'nessuna'` e spariscono da lontano; quelle a terra contro un
  muro hanno la scatola ma la simulazione non le conosce (fonte `aggiunto`, come i cestini). Le grandi a terra sono
  nella pianta (fonte `pianta`): paravento e sedia a rotelle (`gen2.js`, piano terra), scudi e caschi dell'armeria
  (`gen2.js`, primo piano, in fila con le rastrelliere: dietro scorre il cancello del corridoio).
- Cortile: panche, panche piane, telaio delle trazioni e pali dei canestri sono arredi P6 posati sui punti di
  `strumenti/arredi-cortile.js` (che ha anche le porte da calcetto); `src/edificio/esterno.gd` tiene porte, tettoia e
  fontanella (H1). Tetti: unità esterne, antenna e parabola hanno la collisione, la pianta no (lì la simulazione non va).
- Prova: `test/arredi/prova_servizi_e_uffici.gd` (stanza, appoggio, compenetrazioni sui triangoli con arredi, muri,
  porte chiuse/a metà/aperte e parti mobili, passaggi e luoghi della simulazione); foto e chiamate di disegno:
  `test/arredi/foto_servizi_e_uffici.tscn`.

#### La vita nelle celle e i giochi della sala comune (`strumenti/arredi/aggiunte/celle.js`, `sala_comune.js`)

Modelli `M6-vita-celle` (`asset/blender/m6_vita_celle.py`: foto e disegni attaccati con lo scotch, calendario, tre
poster, santino, asciugamani, filo del bucato, ciabatte, tappetino, pesi fatti di bottiglie, radiolina, tazza, libri,
lettere, carte, scacchiera da viaggio, barattoli, tacche e scritta per l'isolamento) e `M7-sala-comune`
(`m7_sala_comune.py`: calcio balilla, tavolo da ping pong, racchetta, scacchiera, dama, carte, giornali, riviste), più
la moka di B15 (proporzione «uniforme»). Tutti senza collisione e con la distanza di disegno, tranne calcio balilla e
ping pong.

- **Celle C1–C32**: ogni cella ha un *carattere* (15, fra cui famiglia, sportivo, giocatore di carte, preghiera,
  veterano, appena arrivato, cuoco…: `CARATTERI`), scelto dal numero della cella senza caso (`(7·n) mod 15`), con le
  sue voci e un oggetto in più che cambia fra le celle con lo stesso carattere; varianti (colore delle ciabatte e
  dell'asciugamano, quale poster, quale filo) e piccoli spostamenti vengono da un hash del numero (`caso(n, k)`). Da 4
  a 7 oggetti per cella, nessuna uguale a un'altra; la C4 dei giocatori ha il suo allestimento (`GIOCATORI`). I posti
  sono fissi (`posti` in `celle.js`): muro ovest accanto al letto basso (foto e disegni) e sopra il letto alto
  (poster), sotto il televisore (calendario), muro della porta (poster o filo del bucato, mai a terra: ci si mette in
  piedi), muro est (asciugamano, santino), mensola, tavolino (il terzo posto no se c'è il fornelletto), a terra
  ciabatte, tappetino e pesi, fuori dal letto basso (nascondiglio) e dalla corsa delle ante degli armadietti. Chi
  cucina senza fornelletto ne ha uno; la moka sta sul fornelletto. Nell'isolamento solo tacche sopra la branda e, in
  due celle, una scritta.
- I quadri e i fogli stanno con il retro a 3 mm dal muro (2,5 mm dopo la scala), le cose a terra a 6 mm dal pavimento,
  quelle posate a 1 mm dal piano: fuori dalle bande d'ombra degli spigoli e dalle macchie (z-fighting).
- **Sala comune** (piano terra): calcio balilla fra i tavoli 1 e 2 (18–19,4 × 5,46–6,54, ostacolo nella pianta, gen2.js
  e gen3.js), scacchiera e dama sul tavolo 1, carte sul 2, giornali e riviste sul 3. **Primo piano**: il ping pong
  (8,49–9,51 × 1,485–3,315, nella pianta) e una dama per coppia di posti sui due tavoli. Niente sui muri delle sale.
- Nella simulazione (variante, punto 8) ci si gioca: `salaComune.scacchi`, `salaComune.dama` (in due, uno di fronte
  all'altro), `salaComune.calcetto` (in piedi ai lati lunghi, posa `lavora_in_piedi`, da due a quattro),
  `salaComuneP1.pingpong` (uno per lato corto, posa `in_guardia` con la racchetta in mano, allestimento `ping_pong`);
  chi è da solo al suo gioco aspetta guardandosi intorno.
- Prova: `test/arredi/prova_celle_vive.tscn` (vedi «Prove»); foto `strumenti/foto.sh
  res://test/arredi/foto_celle_vive.tscn [-- --cerca calcetto|scacchi|dama|pingpong|carte]` (`foto/cv_*.png`).

### `sim` — autoload `Sim`, `scene/popolazione.tscn`, `src/sim/`

Il motore delle routine in GDScript, identico al JS a parità di seme (`test/sim/prova_giornata.gd`). Sul server gira
**in un thread a parte**; la variante del gioco (`variante.gd`) toglie i quattro detenuti dei giocatori, aggiunge
tecnico (`T1`), medico (`M1`), capo d'arte (`K1`), mette due detenuti a lavorare in lavanderia con A e B (Santoro
`D32` e Vitale `D34`, nei turni di lavoro: solo il bucato, non il montacarichi) e legge gli ostacoli in più da
`dati/arredi.json`. I tre civili
hanno un orario (il tecnico in officina, al carrello degli attrezzi, dalle 06:55 alle 17:00): fuori orario sono fuori
scena, arrivano a piedi dall'ingresso e la sera ci tornano; chi all'avvio è già nel suo orario parte dal suo posto,
visibile (`motore.gd`, `crea_popolazione`). La regia della via 1 manda il tecnico giù per la scala S4 e lo fa
tornare a piedi in officina (`via1.gd`, «L'acqua e il tecnico»).

**Il tempo libero dei detenuti** (variante, `variante.gd` punto 8: `LUOGHI_TEMPO_LIBERO`, `TEMPO_LIBERO`). Fra un
turno e l'altro (fasce `giorno`, `sezione` e, finito il pasto, `pasto`) `Svago` sceglie un'attività pesata per gusto,
come nelle routine; al posto della «sala comune» delle routine (21 posti seduti, di cui 9 in mezzo alla stanza senza
sgabello) ci sono: carte, chiacchiere e lettere al tavolo 2, scacchi e dama al tavolo 1, il calcio balilla, la tv al
tavolo 3, i capannelli in piedi (posa
`parla`), caffè, acqua e merendine ai distributori (in fila; si consuma lì, passeggiando o al tavolo e il vuoto va nel
cestino), il passeggio in sala comune (con la bacheca), nei corridoi delle Ali B, C e D e sui ballatoi (soste in posa
`guarda`); al primo piano dama ai tavoli, ping pong, chiacchiere sulla panca e in piedi. Restano biblioteca, spaccio, docce,
telefoni (in posa `parla`) e riposo in cella. Nessuno si siede dove non c'è un sedile. I passi hanno quattro chiavi
nuove, che esistono solo nei dati della variante (con `fedele` il motore resta quello del JS): `gruppo` (il posto si
prenota nel gruppo di posti, un tavolo o un capannello, dove c'è già qualcuno: `SimMotore.prenota`, «gruppo», e
`SimMotore.compagni`), `intorno` (un posto a caso entro `SimMotore.INTORNO` metri), `anim_da_solo` (la posa di chi è
da solo nel suo gruppo: chi chiacchiera in piedi da solo si guarda intorno), `velocita` (il passeggio va a passo di
ronda), `sempre` (il passo si fa anche a tempo scaduto o a routine che cambia, e se non trova posto si passa al
successivo: chi ha in mano il bicchierino lo butta sempre nel cestino). Gli oggetti in mano (caffè, bottiglietta,
merendina, il vuoto, la lettera) sono in `dati/oggetti_in_mano.json`. Gli abiti delle comparse seguono il lavoro
(`Sim.ABITI_DETENUTI`): solo i cuochi vestono da cuoco, il lavapiatti il grembiule, chi lavora in lavanderia, officina,
pulizie e allo scarico la divisa da lavoro, gli altri i vestiti propri. La misura e i controlli sono in
`test/sim/prova_tempo_libero.gd` (vedi «Prove»).

**Le ronde che si affacciano nelle stanze** (variante punto 9: `AFFACCI`, `SimVariante.affacci`;
`SimComportamenti.Ronda` e `Scruta`; `SimLivello.affaccio`). Ogni voce di `AFFACCI` dice: porta, stanza, dopo quale
tappa del percorso, quanti secondi guardare. `affacci()` ne ricava dalla pianta i punti (il centro del vano, la normale
verso il centro della stanza): `fuori` 0,8 m davanti alla porta sul lato del corridoio, `soglia` 0,1 m prima del filo
del vano (`AFFACCIO_SOGLIA`: un passo nel vano, senza entrare), la direzione della stanza, l'oscillazione
(`AFFACCIO_OSCILLA`, ±10°); li scrive in `R.percorsi.<percorso>.affacci`, e mette a 0 la sosta della tappa che
l'affaccio sostituisce (chiave `sosta`). `Ronda`, finita la tappa, fa gli affacci di quella tappa: va a `fuori` a passo
di ronda, alla soglia a 0,8 m/s (mettendo `b.affaccio` = la porta, dall'arrivo davanti alla porta al ritorno), lì
`Scruta` (fermo, anim `guarda_in_giro` → posa `guarda`, la direzione che oscilla col seno; finisce con `false` se
qualcuno lo sposta di più di 0,4 m), torna a `fuori` e passa al prossimo. La porta la apre `porte.gd` su ogni computer,
come per chiunque stia fermo nel vano (entro `NEL_VANO`); quando l'agente torna indietro si richiude da sé, e
`sguardo.gd` (`_sincronizza_porte`) apre e chiude con lei la griglia della vista. Il resto non cambia: un rumore, un
ordine, `Sim.trattieni`, il cambio d'orario si mettono sopra la ronda come sempre; al ritorno `Vai` ripianifica da dove
l'agente si trova e il giro riprende dalla tappa a cui era. In rete decide il server (la simulazione); i client
vedono la posa e la direzione dalle istantanee e la porta aperta dalle persone vicine, come tutte le porte.
Le stanze (sette): ripostiglio delle pulizie `pt:44` e posta `pt:69` (A8, ronda delle celle), deposito del primo piano
`p1:43` (A9, ballatoi), dispensa `pt:76` (A10, Ala B), matricola `pt:102`, segreteria `p1:75` e uffici `p1:77` (A11, Ali
C e D). Fuori: le celle, le docce (l'indizio della via dice che lì gli agenti non guardano), l'infermeria (il carrello
dei farmaci della via 1 è davanti alla porta), il box agenti, la sala ristoro (porta a vetri) e le porte a sbarre (si
vede già). Misurato con `test/sim/prova_affacci.gd` (seme 3): occhiate da 2,9 a 4,9 s in posa `guarda`, entro ±11°
dalla direzione della stanza; celle cieche dalla soglia (8 vicine libere, lontano dai muri): pulizie 2 su 36, posta
41 su 497, deposito 2 su 48, dispensa 152 su 263, matricola 7 su 270, segreteria 2 su 250, uffici 213 su 876; il punto
1,5 m dentro davanti alla porta si vede sempre. Il giro, senza → con gli affacci (minuti di gioco fra due occhiate
nella stessa stanza): A10 24,5 → 28,5; A9 29,7 → 30,5; A8 27,7–30,5 → 32,8; A11 71–80 → 86,5 (il suo giro passa
per due piani e il portone: è lungo da prima). Ogni stanza a ogni giro, senza sorteggi.

**La guardia in mensa** (punto 10: `PRESIDIO_MENSA`, `PRESIDIO_MENSA_ORARI`, `SimVariante.presidio_mensa`). Nelle
routine A13 cominciava il presidio all'ora del pasto partendo dalla sua ronda dell'Ala D, e arrivava 4–8 minuti
dopo i primi detenuti; poi girava fra i quattro angoli (uno sulla strada della fila, uno dietro il carrello dei
vassoi), camminando circa metà del tempo: la sala era nel suo sguardo per il 31–41% del pasto (misurato). Ora il
percorso `mensa` ha due tappe lungo il muro ovest, la striscia libera fra muro e tavoli: (0,9; 13,9) accanto al posto
dell'agente (`mensa.agente`, la pedana C12), girato verso i tavoli, e (1,1; 19,0) più a sud, girato verso la fila e il
cancello; in ognuna sta 60 o 40 s veri (20 o 13 minuti di gioco) con lo sguardo che spazia (`Scruta`, ±20° in 19 s),
poi passa all'altra (5 m, a passo di ronda). A13 ha tre voci
d'orario in più (07:15–08:30, 11:45–13:30, 17:45–19:30) prima della sua fascia: il presidio comincia 15 minuti prima
dei pasti. Misurato con `test/sim/prova_presidio_mensa.gd` (semi 3, 5, 7): agente in sala il 100% del pasto (dal
primo detenuto del turno A all'ultimo del turno B), la sala nel cono (almeno il 75% dei 52 punti fra posti e fila)
l'89,6–91,6%, arriva 3,3–12,7 minuti prima, e fermo non è mai a meno di 0,9 m da fila e posti, 0,6 m da carrello e banco,
1,5 m dal cancello. Resta scoperta la ronda dell'Ala D nei 15 minuti prima di ogni pasto (corridoi dell'Ala B sud e
dell'Ala D).

```gdscript
signal registro(minuto, testo, tipo);  signal aggiornato;  signal anagrafe_cambiata
signal ordine_finito(id, etichetta);   signal ordine_segnale(id, etichetta, nome)
var attiva: bool;  var persone: Array[Dictionary];  var secondi_per_minuto
func avvia(seme := 1, opz := {})   # opz: { ora: "HH:MM", fedele, arredi }
func ferma();  func minuto() -> float;  func ora() -> String
func persona(codice) -> Dictionary;  func persona_da_codice(codice) -> int;  func persona_id(id) -> Dictionary
func istantanea() / applica_istantanea(b);  func anagrafe() / applica_anagrafe(a)
func scorte_viste() -> Dictionary      # le scorte della mensa che si vedono (vedi «Gli oggetti in mano agli NPC»)
```

**Persona**: `{ id, codice, tipo: "detenuto"|"agente"|"visitatore"|"civile", nome, ruolo, aspetto, piano, x, y, dir,
andatura: 0|1|2, posa (un nome di Personaggio.ANIMAZIONI), visibile, attivita, oggetto: "" o l'allestimento di quello
che ha in mano, oggetto_stato: 0–255 }` (gli ultimi due: «Gli oggetti in mano agli NPC»).

**Regia** (solo server; firme e passi in testa a `sim.gd`): `rumore(piano, x, y, tipo)`, `aggiungi_persona(def)`,
`togli_persona(id)`, `ordina(id, passi, priorita, etichetta)` (passi: `vai`, `aspetta`, `fino`, `posa`, `guarda`,
`segui`, `raggiungi`, `porta`, `accompagna`, `lascia`, `sparisci`, `riappari`, `colloca`, `tieni`, `segnale`,
`registro`), `annulla_ordine`, `linea_libera(piano, x1, y1, x2, y2)`, `vede(id, piano, x, y)` (cono 120°, 14 m),
`percorso(...)`, `chiudi_passaggio(...)`, `chiudi_porta(id_porta, chiusa, profili)` (anche `["vista"]`),
`stendi(id, secondi)`, `rialza(id)`, `imposta_orario` / `aggiungi_orario` / `ripristina_orario`, `scorta(nome)` /
`imposta_scorta`, `aggiungi_ostacoli(piano, rettangoli)`.

**Trattenere** (solo server; contratto completo in testa a `sim.gd`, «TRATTENERE»; chi lo usa lo cerca con
`Sim.has_method("trattieni")`):

```gdscript
func trattieni(id_persona: String, verso: Vector2, secondi: float) -> bool
func rilascia(id_persona: String) -> void
func impegno(id_persona: String) -> String   # "" = si può trattenere; se no il motivo
```

`id_persona` è l'id di `Sim.persone` scritto come testo ("12") o il codice ("A8"). La persona si ferma dov'è, si gira
(svelta, non di scatto) verso il punto di pianta `verso` dello stesso piano e resta ferma `secondi` (della
simulazione: a velocità normale secondi veri) in posa `parla`; chi è seduto resta seduto. La sua pila di
comportamenti resta congelata (`SimMotore._passo_trattenuto`: le attese non scorrono, il percorso a metà resta quello,
nessun A* e nessun numero casuale in più), così alla fine si rigira e riprende da dove era, senza salti; se intanto
è cambiato l'orario comincia il compito nuovo. Una nuova chiamata rinnova; `false` se adesso non si può (`impegno`:
fuori scena, scale, a terra, inseguimento, perquisizione, conta, scorta, visita, rumore, ordine della regia). La sosta
finisce da sola se in cima alla pila arriva qualcosa di più importante. Nessun limite anti-trucco qui: lo mette chi
chiama (le chiacchiere, sotto). In `Sim.persone` (solo server) `trattenuto` è vero durante la sosta. Senza nessuno
trattenuto il motore è identico al JS (`prova_giornata`); la prova è `test/sim/prova_trattieni.gd`.

`Popolazione` (su ogni computer) tiene un `Personaggio` per ogni persona visibile e lo muove fra un'istantanea e l'altra.
La simulazione dà solo il punto a terra: Popolazione alza chi è seduto fino al sedile vero e chi è sdraiato fino al
materasso (`Arredi.quota_appoggio`, `Personaggio.alzata_per`); dei due punti `letti` di una cella, quello verso i piedi
del letto è il letto di sopra del letto a castello; chi «lavora» dove c'è uno sgabello alto (i banchi dell'officina) ci
lavora seduto sopra (`scrivi_seduto`). È solo l'aspetto: posizioni e pose della simulazione non cambiano. Quello che
hanno in mano e le scorte della mensa li mettono `VistaInMano` e `VistaScorte` (vedi «Gli oggetti in mano agli NPC»).

### `personaggi` — `scene/personaggio.tscn`, `src/personaggi/personaggio.gd` (`class_name Personaggio`)

48 aspetti con scheletro (`modelli/personaggi/*.glb`) e una libreria unica di 31 animazioni (`animazioni.tres`).
Si rifà con `python3 asset/blender/esporta_personaggi.py`, che scrive anche `src/personaggi/aspetti.gd` (i nomi, le
misure di ogni aspetto e l'elenco `AGENTI`).

```gdscript
const ASPETTI, ANIMAZIONI, AZIONI, VELOCITA_A_TERRA, SCALA_PERSONE, SEDILE, POSE_SEDUTE, POSE_SDRAIATE
const ASPETTO_RIFERIMENTO        # "M4_Detenuto_08": il corpo delle animazioni (1,60 m nel modello)
const ALTEZZA_NOMINALE, CIMA, SCALA, OCCHI, SPALLE, MENTO, PANCIA   # gli indici delle misure (aspetti.gd, MISURE)
signal animazione_finita(nome)
func imposta_aspetto(nome);  func imposta_animazione(nome, velocita := 1.0);  func imposta_andatura(nome, m_al_s)
func mano() -> Node3D        # +Y verso il pollice, −Z verso la punta delle dita; nel mondo ha la scala SCALA_ALTEZZE
func punto_portato() -> Node3D;  func altezza() -> float   # altezza nel mondo (misura del modello × SCALA_PERSONE)
func misura(quale) -> float  # una misura di questo aspetto nel mondo;  static misura_di(nome, quale): nel modello
func dal_riferimento(p) -> Vector3   # un punto pensato per il corpo di riferimento, portato su questo corpo, nel mondo
func scala() -> float        # scala delle animazioni (motion_scale);  scala_mondo() = scala() × SCALA_PERSONE
func alzata_per(posa, quota) -> float   # di quanto alzare il nodo per stare su un sedile / un materasso a `quota`
func imposta_prese(destra, sinistra)    # dove vanno i pugni (Vector3 nel riferimento del nodo, o null): mani.gd
```

I corpi sono figurine (testa grande uguale per tutti, gambe corte, braccia lunghe uguali per tutti: la mano arriva a
0,38 m dalla spalla nel mondo). Le misure di ogni aspetto (cima del cranio, cima vera con capelli e cappello, scala
delle animazioni, occhi, spalle, mento, pancia) stanno in `aspetti.gd`; `misura()` le dà nel mondo. `dal_riferimento()`
porta su un corpo qualunque un punto pensato per il riferimento: le quote per le spalle di questo corpo su quelle del
riferimento (quello che si tiene con le mani segue le spalle; quello che sta a terra resta a terra) e quello che sta
davanti alla pancia avanti o indietro quanto questa pancia sporge più o meno di quella del riferimento.

Il figlio «Modello» ha la scala `SCALA_PERSONE` (il nodo resta a 1: chi lo mette a posto con `global_transform` non
tocca la statura). Il modificatore dello scheletro `src/personaggi/mani.gd` porta i polsi delle pose che toccano il
mondo (`lavora_in_piedi`, `spingi`, `spingi_fermo`) dove li mette il corpo di riferimento (`alza`: le sue spalle meno
quelle di questo corpo), con banchi e carrelli alti `SCALA_ALTEZZE` volte il vero e fermi dove stavano in pianta: sul
banco, sul manico del carrello. Lo stesso modificatore porta i pugni sulle prese date con `imposta_prese` (i manici
del vassoio, della cassa, del carrello che gli NPC hanno in mano), in qualunque posa.

Aspetti: `M1_<Rosso|Giallo|Azzurro|Verde>_<Propri|Lavorante|Cuoco|Agente|Medico>` (i quattro giocabili), `M2_Agente`,
`M2_AgenteGiovane`, `M2_AgenteDonna`, `M3_<CapoDArte|Direttore|Impiegato|Medico|Tecnico|Tecnico_SenzaBorsa|Visitatrice>`,
`M4_Detenuto_01..12`, `M5_Agente_01..05`, `M5_Portiere`. Gli agenti senza un aspetto loro (`Sim.scegli_aspetto`, sempre
lo stesso per lo stesso codice) lo prendono fra quelli di `aspetti.gd`, `AGENTI`: `M5_Agente_01..05`,
`M2_AgenteGiovane`, `M2_AgenteDonna`.

### `giocatore` e `stile` — `scene/giocatore.tscn`, `src/giocatore/`, `src/stile/`

`class_name Giocatore` (CharacterBody3D, strato `STRATO_GIOCATORI`): cammina, corre, si accovaccia, sale gradini e
rampe; si muove rispetto allo schermo e il corpo si gira verso dove va. La telecamera (`TelecameraGiocatore`, una
sola, gruppo `"telecamera_giocatore"`) è la vista isometrica e segue il personaggio che controllo: vedi «La vista
isometrica». Il corpo del giocatore urta solo `STRATO_MONDO`.

```gdscript
var personaggio, comandi_attivi, aspetto, accovacciato, bloccato, animazione
signal azione_finita(nome);  signal accovacciato_cambiato(si)
func controllato_da_me() -> bool
func stato_rete() -> Array     # [t_ms, pos, rot_y, indice_anim, vel_anim, accovacciato, aspetto]
func applica_stato_rete(a);  func teletrasporta(posizione, rot_y := NAN)      # teletrasporta è un RPC
func imposta_aspetto(nome);  func suona_azione(nome, durata := -1.0);  func imposta_bloccato(si, animazione := "")
func piano() -> String;  func pianta() -> Vector2;  func rumoroso() -> bool
func telecamera() -> Camera3D;  func direzione_sguardo();  func davanti();  func punto_davanti(distanza := 0.8)
func in_mano(nodo);  func oggetto_in_mano();  func figura() -> Personaggio;  func chiedi_prossimo_personaggio()
```

Autoload `Stile`: `applica(radice)`, `modello(nome)`, `materiale(colore, luce, opacita)`, `materiale_palette(nome)`,
`ambiente()`, `sole()`, `lampada(portata, energia)`, `imposta_buio(si)`, `buio()`, `ombre_contatto()` (l'occlusione
ambientale ferma, vedi «Prestazioni, visibilità e opzioni»), `PALETTA`; lo stile: `imposta_stile(nome)`
(`"plastica"`, `"fumetto"`, `"cartone"`), `stile()`, `plastica()`, `fumetto()`, `orienta_sole(imbardata)`, `signal
stile_cambiato` (vedi «Lo stile plastica lucida» e «Lo stile fumetto»). Chiunque aggiunga un modello al mondo chiama `Stile.applica` (o usa `Stile.modello`).

### Via internet: il tramite (`src/rete/tramite.gd` e la cartella `tramite/`)

I router di casa non lasciano entrare nessuno da fuori, e UPnP spesso è spento o inutile (NAT condiviso del fornitore).
Perciò chi ospita e chi entra si collegano tutti e due **in uscita** a un piccolo programma sempre acceso su Cloudflare
Workers (`tramite/src/tramite.js`, piano gratuito), che tiene una «stanza» per partita e passa i pacchetti.

- Il **codice** è quello della stanza: sei simboli, `K7Q-2FM`, un controllo compreso (`CodicePartita.nuova_stanza`). Vale
  da qualunque rete e cambia ogni volta che si ospita. I codici da 8 o più simboli restano indirizzi (casa, VPN).
- **ENet non cambia**: `Tramite` gli sta accanto su 127.0.0.1, in un thread suo, e porta i suoi pacchetti dentro un WebSocket
  cifrato. Chi ospita ha una porta UDP locale per ogni amico. Il resto di `Rete` non sa da dove arriva un giocatore.
- I pacchetti si raccolgono per 40 ms e partono insieme: Cloudflare conta i messaggi in arrivo (20 valgono una richiesta,
  100.000 richieste al giorno gratis), cioè almeno cinque ore al giorno di partita in quattro. Costa una sessantina di ms di
  ritardo, più il viaggio.
- Se la linea cade, `Tramite` ci riprova per 30 s con la stessa chiave: la stanza aspetta e ENet non si accorge delle
  interruzioni di pochi secondi.
- L'indirizzo è l'impostazione del progetto `evasione/rete/tramite`; `--tramite URL` la sostituisce, `--tramite no` la
  spegne. Senza tramite, o se non risponde, chi ospita prova UPnP; se anche quello fallisce la sala d'attesa dice in
  rosso che il codice vale solo dentro casa. Con `Rete.usa_upnp = false` (le prove) non si usa né l'uno né l'altro.
- Prove: `bash test/rete/prova_tramite.sh` accende il programma su questa macchina e ci fa passare la partita a quattro e
  una caduta di linea; con `--intera` tutta la via di fuga.

### `rete` — autoload `Rete`, `scene/principale.tscn`, `src/rete/`, `src/ui/menu/`

Menu, sala d'attesa, sessione ENet (ospite oppure server dedicato: `godot --headless --path gioco -- --server
[--porta N] [--senza-upnp]`), UPnP, codice partita, e tutto ciò che è scritto in «Chi comanda». In più rispetto al
contratto: `giocatore_di(peer)`, `peer_di(personaggio)`, `nome_di(peer)`, `mio_nome()`, `primo_libero()`,
`in_sessione()`, `dedicato()`, `torna_al_menu(messaggio)`, `partita_in_corso`, `seme`, `LAVORI`;
`imposta_stato(chiave, null)` toglie la chiave. Senza sessione aperta `Rete` si comporta da server locale con id 1:
la scena `partita.tscn` aperta da sola fa giocare da soli con A.

### `gioco` — `src/gioco/`, `src/ui/`

Le regole (`REGOLE.md`). `Partita` (`src/gioco/partita.gd`) crea un nodo per ogni sistema; ognuno si iscrive
all'autoload `Gioco` (`src/gioco/gioco.gd`), che è il perno: segnali comuni (`giorno_iniziato`, `allarme_scattato`,
`richiamo`, `perquisito`, `vittoria`), i riferimenti ai sistemi, le chiavi dello stato condiviso. I numeri stanno in
`src/gioco/regole.gd`. **L'interfaccia completa di ogni sistema è in testa al suo script**; qui solo l'indice.

| Sistema (`Gioco.<nome>`) | File | Che cosa fa | Stato condiviso |
|---|---|---|---|
| `giornata` | `giornata.gd`, `giornata_partenza.gd` | orologio, fasi, allarme, fine giornata, vittoria, `a_che_ora(ora, azione)` | `giorno`, `allarme`, `giornata/*` |
| `zone` | `zone.gd`, `dati/zone.json` | permesso / fuori posto / vietato per personaggio e stanza; eccezioni del giorno | `zone/eccezioni` |
| `sguardo` | `sguardo.gd` | coni di agenti, personale e telecamere; indicatore, richiami, perquisizioni; `segna`, `aggiungi_luogo`, `nascondi` | `sguardo/*` |
| `taccuino` | `taccuino.gd`, `dati/indizi.json` | indizi scoperti (`scopri(id)`), restano di giorno in giorno | `taccuino` |
| `oggetti` | `oggetti.gd`, `dati/oggetti.json` | catalogo, inventari, contenitori, posti degli oggetti, sequestro, ripristino | `ogg/<id>`, `inv/<A-D>`, `cont/<id>` |
| `interazioni` | `interazioni.gd` (e `interazioni/`: evidenziatura, cursore, aloni) | registro degli interagibili (E/F, tenere premuto, in due), leggere, frasi, scelte; sul computer di chi gioca la cosa a tiro, quella sotto il cursore e gli aloni (vedi «Il cursore e gli aloni») | `int/*` |
| `porte` | `porte.gd`, `dati/porte.json` | permessi delle 127 porte (libera, chiusa, elettrica, con chiave, bloccata, fissa), fermaporta, corrente | `porta/<id>`, `porte` |
| `movimenti` | `movimenti.gd` | scale a pioli, spostamenti guidati, agganci (portato, nel carrello), carrelli spinti | `mov/*` |
| `via1` | `via1/via1.gd` | la via di fuga 1: i passi, i copioni dei PNG, gli indizi | `via1/*` |
| `scena` | `scena.gd`, `dati/scena.json` (e il blocco `scena` dei tipi in `dati/oggetti.json`) | le cose di tutti i giorni (sedersi, stendersi, lavandini, tv, distributori, scaffali, l'oggetto in mano), le infrazioni leggere e il rimprovero (vedi sotto) | `scena/tv`, `scena/posa/<A-D>` |
| `chiacchiere` | `chiacchiere.gd`, `dati/chiacchiere.json` | «Parla» con agenti e personale: l'agente si ferma (`Sim.trattieni`), si gira e dice una battuta; limiti anti-trucco in `Regole.CHIACCHIERA_*` | — (solo server) |
| `lavagna` | `lavagna.gd`, `src/ui/hud/lavagna_turni.gd` | la lavagna dei turni nel box agenti: «Leggi la lavagna» manda a chi legge le ronde con i prossimi passaggi, calcolati sul giro vero (`Sim.ronde()`); «sbirciare» è un'infrazione (vedi «Gli oggetti che servono a giocare») | — (evento `&"lavagna"`) |
| `rumorosi` | `rumorosi.gd` | il secchio e la pila dei vassoi: urtati a passo cadono, `Sim.rumore`, l'agente che arriva li rimette a posto | `rumorosi/<id>` |
| `distrazioni` | `distrazioni.gd` | la radio della sala comune e i televisori: accesi da un giocatore fuori orario richiamano la pattuglia più vicina (`Sim.ordina`), che li spegne e torna al giro | `distrazioni/radio` (e `scena/tv`) |
| `lavoro` | `lavoro.gd`, `dati/lavoro.json` | il turno di lavoro: luogo designato per mestiere, tolleranza a ogni inizio turno, inviti degli agenti, l'infrazione «lavoro» (rimandati al posto di lavoro; vedi sotto) | `lavoro/<A-D>` |
| `suoni` | `src/suoni/suoni_partita.gd` (e `passi.gd`, `porte_suoni.gd`, `ambiente.gd`), `dati/suoni.json` | che cosa suona e quando, su ogni computer; il motore è l'autoload `Suoni` (vedi «I suoni») | — (legge soltanto) |
| `velo` | `src/edificio/velo_stanze.gd`, `velo_stanze.gdshader` | le stanze in cui non si è: veli sulle altre stanze del mio piano, persone della simulazione fuori dalla mia stanza non disegnate; solo disegno, su ogni computer con uno schermo (vedi «Le stanze in cui non si è») | — (locale) |
| interfaccia | `src/ui/hud.tscn`, `schermate.tscn`, `mappa.tscn`, `taccuino.tscn` | orologio e personaggi, inventario, azioni a tiro, il cartellino accanto al cursore, minimappa, indicatore dello sguardo, schermate di fine giornata, mappa (`M`), taccuino (`J`) | — |

Una chiave che manca dallo stato vale il suo valore della mattina (`giorno` assente = 1, `allarme` assente = "").
Le persone della simulazione aprono da sole le porte davanti a cui camminano (solo a vista, su ogni computer).

### `Gioco.scena` — le cose di tutti i giorni e il rimprovero

Regole in `REGOLE.md` («Le cose di tutti i giorni», «Il rimprovero»); l'interfaccia in testa a `src/gioco/scena.gd`.

- **Gli oggetti di scena** sono oggetti di `Gioco.oggetti` come gli altri (prendere, posare, dare, contenitori, stato
  `ogg/<id>`), con in più il blocco `scena` del tipo (`lecito`, `dove`, `frase`, `usa`, `rifiuto`) e un'**origine**
  (`ogg/<id>.origine`: la staffa, l'armadietto, il pavimento della lavanderia; senza origine — quelli dei distributori
  e degli scaffali — tornare a posto vuol dire sparire). `oggetti.gd` ha anche le **serie** (`oggetti.json` → `serie`):
  un contenitore per ogni arredo con un certo nodo — le staffe `I8_StaffaEstintore` (ognuna con il suo estintore ogni
  mattina), gli armadietti `B2_Armadietto` (privati: quelli della C4 sono dei quattro personaggi, con la loro
  dotazione), i cestini `I4_Cestino` (raccolte: ciò che entra sparisce, come nel carrello dei vassoi).
- **Le cose che non sono contenitori** (sedili, letti, lavandini, gabinetti, docce, tv, distributori, scaffali, il
  banco dei vassoi) sono un interagibile per tipo, `scena:<tipo>`, con la posizione `Callable(da)`: la voce più vicina
  davanti a chi guarda (`_vicina`). L'oggetto in mano è `scena:se:<P>` (solo per quel giocatore, rifatto a ogni cambio
  di inventario o di posa). Priorità basse (da −4 a −1): vincono quasi sempre gli interagibili della via.
- **Sedersi e stendersi** usano `Gioco.movimenti.blocca(p, "seduto"|"sdraiato", pos, rot)` (il controllore del
  personaggio lo tiene fermo, gli altri vedono posizione e animazione come sempre) e lo stato `scena/posa/<P>`
  (dove, e da dove ci si è seduti: «Alzati» riporta lì). L'altezza del sedile e del materasso è
  `Arredi.quota_appoggio`, la posa `Personaggio.alzata_per`.
- **Le infrazioni**: `Gioco.sguardo` chiede `Gioco.scena.infrazione(p)` (e `Gioco.lavoro.infrazione(p)`) insieme alle
  sue; le gravità `rimprovero` e `lavoro` sono le più leggere (`GRAVITA` in `sguardo.gd`: allarme 4, richiamo 3, rimprovero
  2, lavoro 1) e le contano **solo gli agenti** (`tipo == "agente"`). A
  indicatore pieno lo sguardo mette la fase `rimprovero` (l'agente è occupato) e chiama `Gioco.scena.rimprovera`;
  finito, `Gioco.sguardo.fine_rimprovero(p)` azzera e dà la tregua (`Regole.TREGUA_RIMPROVERO_SECONDI`, che vale
  anche per i richiami). Durante la fase lo stato `sguardo/<P>` tiene il perché (`m`), che l'indicatore scrive.
- **Ogni cosa al suo posto** (`infrazione_in_mano`): una regola sola per ogni tipo che ha un posto,
  `Gioco.oggetti.ha_posto(tipo)` — il blocco `scena` con `dove`, oppure `dove` (e `frase`) nel tipo stesso per gli
  oggetti della via (il piede di porco `officina`, il lassativo `infermeria`, le lenzuola, il fermaporta, le chiavi
  `nessuna`), che non possono avere il blocco `scena` perché i contenitori accettano gli oggetti di scena solo se li
  nominano. `Gioco.oggetti.zona/lecito/frase_posto` leggono l'uno o l'altro. Un tipo nuovo (gli attrezzi dell'officina,
  `"scena": {"lecito": true, "dove": "officina"}`) non chiede codice: basta la zona in `dati/scena.json`. Gli oggetti
  della via hanno un'origine nella `mattina` di `oggetti.json`: il rimprovero rimette al suo posto quello per cui si è
  ripresi (`rimetti_a_posto(p, oggetto)`), non gli altri.
- **Nascosto sotto gli occhi** (`Gioco.sguardo._ricorda_oggetto`): quando l'indicatore sale per un oggetto in mano
  (l'infrazione ha `in_mano: true`) lo sguardo se lo ricorda (`visto_con`); se poi l'oggetto è nella tasca del
  giocatore o non è addosso a nessuno ed è entro `Regole.NASCOSTO_METRI` fuori dal suo posto (`Gioco.scena.vicino_a`),
  l'infrazione resta, con il perché «(l'hai messo in tasca / posato lì: l'agente ti ha visto)». La memoria si perde
  quando l'indicatore si vede vuoto (`MEMORIA_SOTTO`).
- **Il rimprovero** (`rimprovera`, server): ferma l'agente con `Sim.trattieni(codice, verso, secondi)` /
  `Sim.rilascia(codice)` se la simulazione li ha (li fa chi lavora alla simulazione), se no con un ordine della regia
  (`Sim.ordina` con `guarda` e la posa `parla`, priorità 7); blocca il giocatore girato verso l'agente; manda gli
  eventi `&"scena_fumetto"` (tutti tranne il rimproverato, `per`, che ha la frase nel riquadro del HUD: un nodo
  «Fumetto» attaccato al corpo dell'agente, che le schermate disegnano, vedi «Fumetti») e, dopo `Regole.RIMPROVERO_SECONDI`,
  `&"scena_dissolvenza"` (solo il computer del rimproverato: un `CanvasLayer` nero); a metà della dissolvenza
  `rimetti_a_posto(p, oggetto)` e `Gioco.movimenti.libera(p, cella)` (il posto in `dati/scena.json` → `cella`). Un giorno nuovo
  annulla i rimproveri a metà (`_gen`).
- **Chi ha spostato che cosa**: il server segue i segnali di `Gioco.oggetti` (`preso`, `posato`, `entrato`, `uscito`,
  `dato`) e si ricorda l'ultimo personaggio che ha spostato ogni oggetto di scena (`_mosso_da`); i rifiuti buttati per
  terra con chi e quando (`_rifiuti`). Ogni mezzo secondo guarda gli oggetti fuori posto che un agente vede
  (`fuori_posto(id)`): dopo `Regole.ABBANDONATO_SECONDI` tornano al loro posto.
- **Le tv**: il modello `B15_TV` ha sullo schermo un paesaggio (accesa); davanti a quelle spente c'è una lastra scura
  (una `BoxMesh` con un materiale non illuminato, uno solo per tutte). Lo stato è `scena/tv`: le tv a cui un giocatore ha cambiato lo stato da inizio giornata (quelle delle celle e del ristoro partono spente, quella della sala comune accesa, `Scena.TV_ACCESE`: i detenuti la guardano nel tempo libero).
- **I modelli nuovi** sono in `I8-oggetti-di-scena.glb` (`asset/blender/i8_oggetti_di_scena.py`): la staffa
  dell'estintore, la merendina, la cartaccia, il bicchierino pieno e vuoto, la bottiglietta vuota, la foto. L'estintore
  (`I4_Estintore`), il cestino (`I4_Cestino`), i distributori, gli armadietti, i vassoi, la cesta, il mocio, il libro,
  l'asciugamano e la bottiglia c'erano già.

### `Gioco.lavoro` — il turno di lavoro

Regole in `REGOLE.md` («Il turno di lavoro»); l'interfaccia in testa a `src/gioco/lavoro.gd`.

- **I dati** (`dati/lavoro.json`, scritto a mano): per mestiere (`Regole.LAVORO`: A e B lavanderia, C officina, D
  pulizie) la `mansione` di `routine.json`, il nome, `dove` (le parole del HUD), `stanze` per piano (gli id di
  `Mondo.stanza` / `Gioco.zone.stanza_di`), `rettangoli` in pianta `[x0, y0, x1, y1]`, `arrivo` (per personaggio,
  quattro punti `[piano, x, y, dir]` in ordine di preferenza), `inviti` e `rimprovero` (le frasi). Gli orari NON sono
  qui: `turni(p)` li legge da `Mondo.routine` (la mansione → i suoi `turni` → le `fasce`, ristrette da `da`/`a`), così
  restano quelli dei lavoranti della simulazione (`routine.json` è generato: non si tocca).
- **Lo stato**: `lavoro/<P>` = il minuto (a passi di 0,05) in cui finisce la tolleranza di P nel turno in corso, o,
  mentre la tolleranza è ferma, `{ ferma: minuti che restano }` (non cambia finché resta ferma: niente traffico); manca
  fuori turno. I client lo leggono per il HUD (`stato(p)`, `scadenza(p)`); se a un cambio di turno arriva un attimo
  dopo, contano dall'inizio del turno.
- **Il server** (`_process`, ogni 0,25 s) segue per ogni personaggio il turno, la scadenza e le esenzioni
  (`esente(p)`: libero, fuori, in una fase delle guardie, portato, guidato, steso, nascosto; la scadenza si sposta in
  avanti dei minuti passati da esente, finché la tolleranza non è finita). Ricomincia intera alla fine di una fase
  delle guardie (i segnali `Gioco.richiamo`, `Gioco.perquisito`, `Scena.rimproverato`) tranne quando la fase ha
  rimandato al lavoro (`punto_arrivo` se lo segna), e quando `Gioco.zone.classi_cambiate` toglie un'eccezione della
  partita (il ferito dimesso).
- **Gli inviti** (in tolleranza, fuori posto, nessun'altra infrazione): gli agenti di `Gioco.sguardo.chi_vede(p)`;
  dopo `Regole.SECONDI_PER_ESSERE_NOTATI` di sguardo, con le pause per agente e per giocatore, l'evento
  `&"scena_fumetto"` `{ persona, testo, secondi, per }` e `Gioco.messaggio(frase, p, "frase", nome)`: niente
  `Sim.trattieni`, niente fase, niente indicatore. Il velo (`Gioco.velo`) lascia vedere l'agente per il fumetto e per
  il messaggio con `chi`.
- **L'infrazione**: `infrazione(p)` (server) dà `{ gravita: "lavoro", motivo, racconto, frase, lavoro: true }` dopo la
  tolleranza fuori dal luogo designato, se il personaggio non è esente. `Gioco.sguardo.infrazione` la aggiunge alle
  altre e `_peggiore` sceglie con `GRAVITA`; la contano solo gli agenti; a indicatore pieno è una fase `rimprovero`
  come le altre, con lo stato `sguardo/<P>` che porta `g: "lavoro"` (l'indicatore scrive «Torni al tuo posto di
  lavoro»). `Gioco.scena.rimprovera` vede `lavoro: true`: al posto di `punto_cella` usa `Gioco.lavoro.punto_arrivo(p)`
  (il primo punto d'arrivo senza persone della simulazione né altri giocatori entro `Regole.LAVORO_ARRIVO_METRI`) e,
  degli oggetti della via, rimette a posto solo quello in mano che al punto d'arrivo sarebbe fuori posto
  (`oggetto_fuori_posto_all_arrivo`, con `infrazione_in_mano` in quel punto).
- **Il HUD** (`hud.gd`, `_aggiorna_lavoro`): una riga accanto a ora e giorno (`testo_lavoro()` per le prove).
- **Contro la simulazione finta** (`test/gioco_base/sim_finta.gd`, senza persone): ogni chiamata a sistemi e
  simulazione passa da `has_method` / `has_signal` / `get()`, e senza agenti la regola non fa niente.

## Prove

- `bash strumenti/batteria.sh` — tutte le prove (circa un'ora); `bash strumenti/batteria.sh velo stile` solo quelle con
  una di quelle parole nel percorso. Trova da sé i file `test/<modulo>/prova_*`: una prova nuova basta chiamarla così.
- `strumenti/prova.sh res://test/<modulo>/<prova>.gd` (o `.tscn`) — senza schermo; esce con 0 se va bene. In uno
  script lanciato come `.gd` (con `-s`) gli autoload non sono nomi globali: si prendono con `root.get_node("Sim")`,
  oppure la prova si fa come scena `.tscn`.
- `bash test/rete/prova_multi.sh` — un server e più client in processi separati. Lo stesso per le regole:
  `bash test/gioco_base/prova_rete.sh`, `bash test/gioco_sguardo/prova_rete.sh`.
- Regole in un processo solo: `test/gioco_base/prova_base.tscn`, `test/gioco_sguardo/prova_sguardo.tscn`,
  `test/gioco_sguardo/prova_zone.tscn`, `test/integrazione/prova_partita.tscn`;
  `test/gioco_sguardo/prova_inseguimento.tscn` (un richiamato che scappa di corsa viene raggiunto e perquisito).
- `test/sim/prova_portineria.gd` (solo simulazione, con più semi): dalle 14:30 alle 15:00 nessuno del personale passa
  dalla portineria o dall'atrio (la via 1 chiude quei passaggi dalle 14:15, `Via1.PASSAGGI_PORTINERIA`).
- `strumenti/foto.sh res://test/integrazione/foto_partita.tscn [-- --ora 12:20 --vista mensa --buio]` — la partita
  intera, fotografata in diciassette inquadrature più la vista del giocatore; scrive le chiamate di disegno e le
  primitive di ogni vista. Con `--senza-ao` (l'occlusione ambientale spenta, il «prima»), `--senza-hud`, `--prefisso`,
  `--qualita`, `--passi N` (scatti in movimento), `--ombre chiave=valore,…` (prova i parametri delle ombre di contatto).
- Le ombre di contatto: `test/stile/prova_ombre.tscn`, e quelle dei dettagli `test/stile/prova_ombre_dettagli.tscn`
  (vedi «Prestazioni, visibilità e opzioni»).
- `strumenti/foto.sh res://test/<modulo>/<scena>.tscn` — con lo schermo finto, per salvare immagini in `foto/` e guardarle.
- La via 1: `test/via1/prova_via1.tscn` (la via intera giocata in un processo solo, con il tempo accelerato; con
  `foto.sh` salva anche le fotografie dei momenti chiave, `foto/via1_*.png`), `test/via1/prova_fallimenti.tscn` (che
  cosa può andare storto, un giorno per prova), `bash test/via1/prova_rete.sh` (un client gioca un tratto della via,
  un altro entra a metà e trova tutto com'è).
- Le inferriate sui corridoi: `test/edificio/prova_inferriate.tscn` (vedi la sezione); le foto con il copione
  `test/collaudo/copioni/foto_inferriate.gd` (`foto/inferriate_*.png`).
- La vista isometrica: `test/isometrica/prova_isometrica.tscn` (otto parti, `-- --solo 6,7`) e le foto
  `strumenti/foto.sh res://test/isometrica/foto_isometrica.tscn [-- --solo mensa,scala --ferma]` (vedi «La vista
  isometrica»). Il cursore e gli aloni: `test/isometrica/prova_cursore.tscn` (sette parti, `-- --solo 4,5`; vedi «Il
  cursore e gli aloni»). Lo sfarfallio, a immagine: `strumenti/foto.sh res://test/isometrica/foto_sfarfallio.tscn [--
  --viste 0@12 --solo cella,mensa --superfici]` (vedi «Superfici che si contendono i pixel»).
- Gli stili: `test/stile/prova_plastica.tscn` e `test/stile/prova_fumetto.tscn`, senza schermo e con `strumenti/foto.sh`
  (con lo schermo provano anche le linee e la grana); le foto, la misura e lo sfarfallio prendono
  `--stile plastica|fumetto|cartone` e `--senza-linee` (vedi «Lo stile plastica lucida» e «Lo stile fumetto»).
- La statura delle persone: `test/personaggi/prova_statura.tscn` (altezze, capsula, occhi, fuoco della vista, passaggio
  sotto 1,1 m, seduti, sdraiati, al banco), foto `test/personaggi/foto_statura.tscn` e il copione
  `test/collaudo/copioni/foto_statura.gd`. Le proporzioni dell'ambiente: `test/proporzioni/prova_proporzioni.tscn`, la
  tabella `test/proporzioni/misura_proporzioni.tscn`, le foto `test/proporzioni/foto_proporzioni.tscn` (vedi «La
  statura delle persone e le proporzioni»).
- Il collaudo (`test/collaudo/`): `prova_a_piedi.tscn` fa la via intera SENZA spostamenti di colpo (i personaggi
  partono dalla sala comune e camminano con i tasti, `piedi.gd`; il tempo si accelera solo nelle attese), stampa la
  tabella dei passi con i tempi a piedi e fallisce se c'è anche un solo richiamo o allarme;
  `bash test/collaudo/prova_rete_intera.sh` la via intera in rete (Anna ospita con A e B, Bruno C, Carla D; il chiusino
  in due da due computer); `prova_scale.tscn` (dai pianerottoli delle scale si
  esce), `prova_buio.tscn` (al buio le luci si spengono); `sonda_ostacoli.tscn` disegna a caratteri dove un giocatore
  urta; le foto: `strumenti/foto.sh -s res://test/gioco_base/attore_gioco.gd -- --copione
  res://test/collaudo/copioni/foto.gd --nome Foto --dir /tmp/f --porta 24800 --limite 1500`; le porte delle celle
  in partita (chiuse alle 06:50, aperte di giorno, sala comune, ballatoi, isolamento, numero): lo stesso con
  `--copione res://test/collaudo/copioni/foto_celle.gd` (foto `foto/celle_*.png`).
- Quanto si disegna: `strumenti/foto.sh res://test/rifinitura/misura_viste.tscn -- --ferma [--celle-aperte]
  [--isometrica [--zoom 12] [--quarto 0]] --etichetta <nome>` (chiamate di disegno, primitive, oggetti e ms per
  fotogramma da 28 punti di vista, fra cui le file di celle della sala comune e del ballatoio e sette corridoi su cui
  danno le inferriate; tabella in `foto/viste_<nome>.txt`). Senza `--isometrica` una telecamera prospettica all'occhio
  di ogni vista (com'era la terza persona); con `--isometrica` la vista del gioco con A in quel punto.
- Parlare con le guardie: `test/sim/prova_trattieni.gd` (le soste del motore, senza partita) e
  `test/via1/prova_chiacchiere.tscn` (la partita vera: ronda fermata e ripresa, limite, in due, occupato, personale;
  con `foto.sh` le foto `foto/chiacchiere_*.png`, con il riquadro della frase); in rete, `test/gioco_base/prova_rete.sh`
  (Bruno, client, parla a un agente di ronda: lo vede fermo, in posa «parla», girato verso di lui).
- La vita nelle celle e i giochi della sala comune: `test/arredi/prova_celle_vive.tscn` (ogni oggetto nuovo c'è, sta
  nella sua stanza, poggia sul muro, sul pavimento o su un mobile, non entra nei triangoli veri di edificio, arredi,
  macchie e bande d'ombra, né nella corsa delle porte e delle ante vicine; le celle sono diverse; con `--dettagli` su
  che cosa poggia ognuno e a che distanza).
- Il tempo libero dei detenuti: `godot --headless -s res://test/sim/prova_tempo_libero.gd [-- --semi 3,5,7
  --dettagli --solo-misura]` fa girare la giornata della partita (dalle 06:50 alle 21:30, un minuto ogni 3 s) e, fascia
  per fascia, conta i detenuti che camminano, sono seduti, in branda, fanno qualcosa che si vede, sono in fila, alla
  conta, fermi senza motivo (FERMO) o seduti dove non c'è un sedile (VUOTO), con dove stanno (sala comune, primo piano,
  ballatoi) e, con `--dettagli`, le attività con quanto ci si cammina. Controlla: i posti nuovi della variante sono in
  celle libere e raggiungibili; nei turni ogni lavorante è al lavoro almeno il 60% del tempo; a ogni pasto ogni
  detenuto che non lavora in cucina mangia in mensa; alle conte e di notte tutti in cella (dopo 22 minuti); all'ora
  d'aria almeno l'85% in cortile; nel tempo libero i FERMI sotto il 12% e mai più di 90 s di fila, nessun VUOTO, in
  sala comune in media almeno 4 detenuti e ai distributori almeno 5 detenuti diversi. Le foto:
  `strumenti/foto.sh res://test/sim/foto_tempo_libero.tscn -- --ora 09:00 --avanza 150 [--prefisso dopo_]` (sala
  comune da più lati, distributori, ballatoio, corridoi, sala del primo piano, biblioteca, cortile, e in
  `foto/tl_<prefisso>persone.txt` chi c'è con posa, oggetto e attività) e `-- --cerca pulizie|distributori|tavoli|caffe|
  capannello|tv|corridoio|ballatoio|panca` (aspetta che qualcuno lo faccia e lo fotografa da vicino e da lontano).
- I colleghi di A e B in lavanderia: `test/sim/prova_variante.gd` (la giornata: dove stanno nei turni, che cosa
  fanno) e `test/via1/prova_lavanderia.tscn` (la partita vera: gli oggetti in mano passo per passo, quanto si
  fermano vicino ai posti di A e B, le azioni di A con loro accanto, il carrello spinto fino al corridoio; le foto
  `foto/lavanderia_*.png` con `foto.sh … -- --solo-foto`, che fa ripartire la simulazione a metà turno).
- Gli oggetti in mano agli NPC: `test/oggetti_in_mano/prova_oggetti.gd`, `bash test/oggetti_in_mano/prova_oggetti_rete.sh`,
  le foto `foto_vetrina.tscn`, `foto_oggetti.tscn` e `foto_addosso.gd` (vedi la sezione).
- Gli oggetti che servono a giocare (lavagna dei turni, oggetti rumorosi, radio e televisori):
  `test/gioco_oggetti/prova_lavagna.gd`, `test/gioco_oggetti/prova_oggetti.tscn`, `bash test/gioco_oggetti/prova_rete.sh`,
  le foto `foto_giocare.tscn` (vedi la sezione).
- Il turno di lavoro: `test/gioco_lavoro/prova_lavoro.tscn` (nove parti, `-- --solo 3,5`: i dati e i punti d'arrivo,
  fuori orario, in tolleranza solo un invito, le immediate vicinanze, rimandati al lavoro, la precedenza, i
  personaggi liberi, le riprese, ogni mestiere) e `bash test/gioco_lavoro/prova_rete.sh` (server, un client invitato e
  rimandato in lavanderia con HUD e indicatore, uno che entra dopo e legge lo stato). `prova_a_piedi` stampa gli
  inviti (solo parole) e, come ogni rimprovero, fallirebbe con un rimandato al lavoro.
- Le cose di tutti i giorni e il rimprovero: `test/scena/prova_scena.tscn` (undici parti, `-- --solo 3,4` per farne
  solo alcune), `bash test/scena/prova_scena_rete.sh` (in rete, con chi entra a partita iniziata), le foto
  `strumenti/foto.sh res://test/scena/foto_scena.tscn` (`foto/scena_*.png`).
- Gli oggetti fuori posto: `test/scena/prova_fuori_posto.tscn` (ogni tipo con un posto, anche uno aggiunto al volo:
  dentro niente, fuori rimprovero entro 3 s, in tasca niente, non visto niente; nascosto sotto gli occhi; la leva
  abbandonata); la misura con le ronde vere `test/scena/misura_fuori_posto.tscn` (stampa e basta: geometria, giri
  nei corridoi, e con `-- --solo 3` la strada della leva della via 1 con i «corridori virtuali», da cui viene la
  regola d'attesa di `test/collaudo/prova_a_piedi.gd`).
- Le superfici che si contendono i pixel (z-fighting): `test/rifinitura/prova_complanari.tscn` (il mondo intero, o
  `-- --modelli` ogni modello da solo) e il controllo a immagine `strumenti/foto.sh
  res://test/rifinitura/foto_complanari.tscn` (vedi la sezione).
- I suoni: `test/suoni/prova_suoni.tscn` (dodici parti, `-- --solo 7`), `bash test/suoni/prova_suoni_rete.sh`
  (vedi «I suoni»).
- Le ronde che si affacciano (vedi «`sim`»): `godot --headless -s res://test/sim/prova_affacci.gd [-- --seme 3
  --dettagli]` — la geometria di ogni affaccio (il punto davanti libero, la soglia nel vano), la giornata dalle 06:50
  alle 21:00 (ogni stanza almeno un'occhiata, posa `guarda`, direzione entro ±11°, durata), gli angoli ciechi dalla
  soglia (celle dove ci si può mettere e che dalla soglia non si vedono, con le altre porte chiuse) e il punto davanti
  visto, i minuti fra due occhiate nella stessa stanza (al massimo 34, 90 per il giro di A11; non contano gli intervalli
  spezzati da pause, conte, aria e portineria, né i servizi sopra la ronda), e quattro interruzioni durante
  un'occhiata di A8 (un rumore, `Sim.trattieni`, un ordine di priorità 7, il cambio d'orario): dopo ognuna si allontana
  dalla porta e riprende. In rete: `bash test/gioco_sguardo/prova_rete_affacci.sh` (server e un client: porta aperta,
  vista aperta, posa e direzione sui due computer, porta richiusa; A nell'angolo accanto alla porta non visto, B in
  mezzo sì). Le foto: `strumenti/foto.sh res://test/integrazione/foto_ronde.tscn [-- --solo dispensa]` (dispensa,
  pulizie e uffici dal corridoio e da dentro, la dispensa anche dall'angolo cieco; la mensa a pranzo da due punti;
  `foto/ronde_*.png`).
- La guardia in mensa: `godot --headless -s res://test/sim/prova_presidio_mensa.gd [-- --semi 3,5,7 --dettagli
  --solo-misura]` — per ogni pasto, dal primo detenuto del turno A all'ultimo del turno B: un agente in sala (almeno il
  98%), la sala nel suo cono (almeno il 75% dei posti e dei punti della fila visti, con la regola dello sguardo, per
  almeno l'85% del pasto), quanto prima arriva (almeno 2 minuti) e che fermo non stia sulla strada di fila, posti,
  carrello, banco e cancello.
- Le stanze in cui non si è: `test/velo/prova_velo.tscn` (la partita vera, con il velo acceso a mano: la mia stanza
  in tredici punti e sulla soglia con l'isteresi, chi si disegna guardando gli strati di resa contro la `cull_mask`
  della telecamera, le soglie delle porte a sbarre e piene, le scale, `Tab`, le eccezioni, oggetto in mano, fumetto e
  cono che seguono il corpo, `visible` e `Sim.persone` che non cambiano, i veli, `attivo = false`, le grate con la
  loro isteresi e il loro costo); le foto
  `strumenti/foto.sh res://test/velo/foto_velo.tscn [-- --solo mensa]` (una telecamera ortogonale tutta sua, muri
  tagliati con copie dei materiali solo per le foto; `foto/velo_<vista>.png` e `_senza.png`, la dissolvenza a metà;
  vedi la sezione).
- La documentazione delle classi di Godot 4.7 è in `/opt/godot/doc` (XML), se in questa macchina c'è.

## Lingua

Commenti, nomi dei file, testi del gioco: italiano. Il codice è tipizzato dove costa poco.

## Le inferriate sui corridoi

Dai corridoi (e dagli altri passaggi: sala comune, ballatoi, nodi, disimpegni, bussola) si vede dentro le stanze che ci
danno sopra, attraverso aperture chiuse da un'inferriata: sbarre, niente vetro. Chi è dentro vede fuori, e chi vede
qualcuno attraverso le sbarre ne è visto.

- **Dati**: `strumenti/inferriate.js`, una riga per inferriata (`[asse, c, da, a, stanza, opzioni]`, come le aperture
  di `gen2.js`). `node strumenti/esporta-godot.js` le aggiunge a `piante.json` **in fondo** alle `aperture` di ogni piano
  (gli id delle porte, `"<piano>:<indice>"`, restano quelli: `porte.json`, la via e le prove li usano) e taglia il muro
  dove passano. Ognuna è un'apertura `w` con `f: "inferriata"`: per tutto il codice che conosce le finestre (la
  griglia del cammino della simulazione, anche quella del motore JS, il generatore degli arredi) è una finestra, cioè
  muro per chi cammina; il gioco la riconosce da `f`. Nelle tavole di `planimetrie/` le disegna `strumenti/segni-gioco.js` come un segno sopra il muro: la geometria di `gen2.js` non cambia.
  `alta: true` = sopra la testa (docce, spogliatoio degli agenti): entrano luce e aria, ma dentro non si vede.
- **Aggiungerne una**: una riga in `inferriate.js` (il tratto di muro dev'essere pieno, fra una stanza e un passaggio;
  1,20–2,40 m), `node strumenti/esporta-godot.js`, poi `test/edificio/prova_inferriate.tscn` (le aggiunge da sé ai
  controlli) e le prove della via 1 (sotto). Dove metterle: niente arredi alti, porte (telaio e anta aperta),
  telecamere davanti; almeno 0,8 m dal punto della bocchetta dell'aria che `soffitti.gd` mette sul muro sul corridoio
  (così resta dov'era); e dove non scopre un passo della via (vedi `REGOLE.md`, «Le inferriate e la via»).
- **Quote** (`Muri.quote_inferriata(alta)`): davanzale a `DAVANZALE_INFERRIATA` (0,75 m veri × `C.K`, cioè 0,63 m),
  cima alla cima delle porte (`ALTO_PORTA`, 1,84 m): le persone, alte 1,25–1,54 m, guardano dentro comode. Quella alta
  comincia sopra la testa della persona più alta (`PERSONA_PIU_ALTA + 15 cm`, 1,69 m: `PERSONA_PIU_ALTA` è in metri del
  mondo, 1,54, fisso perché l'inferriata resti dov'era, e non meno
  di `ALTO_PORTA − 0,45 × C.K`) ed è alta 30 cm. Il resto (telaio, sbarre, davanzale d'acciaio) è a misura vera, come
  i ferri dei modelli delle porte, che si scalano solo in altezza.
- **Geometria** (`muri.gd`, `_inferriata`): il muro sotto e sopra sono blocchi come gli altri (con le loro facce, le
  piastrelle o lo zoccolo, e i loro **occlusori**: nel vano no); telaio di ferro scuro largo quanto il muro più un
  centimetro per parte, sbarre tonde ogni 11 cm, due piatti orizzontali, un davanzale d'acciaio dalle due parti, come
  la grata A29 e i cancelli. È geometria generata e **fusa nella mesh del piano** (`Fusore`): nessuna mesh o nodo in più,
  nessuna chiamata di disegno in più per sé; circa 330 triangoli l'una (38 inferriate: ~12 600 triangoli su 2,17 milioni).
  Quello che costa è quello che ora si vede dentro le stanze (arredi e persone prima nascosti dall'occlusione): vedi i
  conti in «Quanto si disegna» di `test/rifinitura/misura_viste.tscn` (ci sono anche sette viste dai corridoi).
- **Fisica**: una scatola nel vano, dal davanzale alla cima, su `STRATI_RADI` (categoria `finestra`): ferma persone,
  oggetti e la telecamera del giocatore (che ci si ferma davanti come contro un cancello); sotto e sopra c'è il muro.
  Quello che si posa (`G`, `Oggetti.lascia`) va 45 cm davanti ai piedi ma di qua da quello che c'è in mezzo (un raggio
  sullo strato del mondo a 30 cm da terra): contro le sbarre, o contro un muro sottile, prima finiva dall'altra parte.
- **Sguardo**: la griglia della vista della simulazione (`griglie.gd`) è fatta dei soli muri, e lì il muro è tagliato:
  lo sguardo passa, per gli agenti, il personale e le telecamere (`Sim.linea_libera`, `Sim.vede`, `Sguardo.vede`); le
  `alta` si riempiono come muro. I raggi della fisica sullo strato della vista (nomi dei compagni, interazioni, coni di
  debug) passano anche loro: si può parlare o dare un oggetto attraverso le sbarre, se si arriva. Distanze, coni e tempi
  delle regole non cambiano.
- **Mappa e minimappa** (`pianta.gd`, `_inferriata`): un filo sottile sul muro con le sbarre di traverso (quella alta
  più chiara e più rada), diverso dalle porte (linea piena), dai cancelli e porte a sbarre (tratteggio spesso) e dai vetri.
- **Bocchette dell'aria** (`soffitti.gd`): accanto a un'inferriata ne basta 0,52 m dal bordo (non le sta sopra), invece
  degli 0,8 m delle porte. Con le posizioni scelte le bocchette restano tutte dov'erano (la prova lo controlla).
- **Prova** `test/edificio/prova_inferriate.tscn`: le inferriate in fondo alle aperture e le porte al loro posto; ogni
  stanza prevista ne ha (le escluse, col motivo, in `ESCLUSE`); niente davanti (arredi, ante in tutte le posizioni,
  telecamere); non ci si passa a nessuna altezza, lo sguardo sì (raggi e `Sim.linea_libera`: un punto del corridoio e
  uno della stanza che prima non si vedevano); griglie del cammino identiche a prima, quella della vista diversa solo nei
  vani; occlusori sotto e sopra, non nel vano; nessuna mesh in più; i soffitti come prima.

## L'officina

La stanza (`pt`, x 13–26, y 36,4–44: 13 × 7,6 m) è disposta come un laboratorio di falegnameria di un carcere; la
pianta è in `strumenti/gen2.js` (muri, aperture, ingombri) e `gen3.js` (tavola di dettaglio), gli arredi in
`strumenti/arredi/genera.js`, i luoghi della routine in `strumenti/routine/dati.js` (→ `dati/routine.json`) e quelli
dei tre civili in `src/sim/variante.gd`.

- **Muro sud: quattro banchi** D1 (1,60 × 0,93 m d'ingombro, centri a x 16,125 / 17,875 / 19,625 / 21,375, passo
  1,75 m, fronte a y 42,83), ognuno con la sua morsa (`D1_Ganascia`), lo sgabello D10 davanti (y 42,625) e una
  plafoniera sopra (`soffitti.gd`, `LUCI_STANZE`). Chi lavora siede allo sgabello guardando il banco.
- **Muro nord: le macchine** D2 (mola, sega a nastro, trapano a colonna: x 15,9–18,6), il cassone D10 dei pezzi finiti
  (x 19,9–20,8) e il cestino; chi le usa sta in piedi davanti (y 37,625). A est, sotto le due inferriate sul corridoio
  dell'Ala D (x 21,2–23 e 23,8–25,6), non c'è niente: da fuori si vedono i banchi e, oltre la rete della gabbia, il capo d'arte e il pannello, a 7 m.
- **Muro ovest: i materiali**, scaffale D10 (x 13,13–13,56, y 37,9–39,1) e rastrelliera D10 (1,00 × 0,50 m, y 39,5–40,5:
  i listelli, 1,01 m in gioco, poggiano su tutti e due i bracci); la porta di servizio `pt:83` (chiusa a chiave),
  l'estintore sulla staffa (y 41,15); nell'angolo sud-ovest il **carrello del tecnico** (x 13,25–14,43, y 43,2–43,8).
  Il tecnico T1 ci lavora davanti, nella metà est (x 13,9); chi prende o posa usa la metà ovest (il punto del
  contenitore è a x 13,45). Il carrello ha priorità −1,5 (`dati/oggetti.json`): guardando il tecnico il suo «Parla»
  (−1, come per tutti gli agenti e il personale) passa prima del carrello che gli sta dietro
  (`test/via1/prova_chiacchiere.tscn`, «il personale»); guardando la metà ovest del carrello, passa il carrello.
- **Angolo sud-est: la gabbia degli attrezzi** D3 (x 22,5–26, y 40,8–44, rete fino al soffitto; porta `pt:91`, x
  24,5–25,4, sicura, si richiude da sola; sopra la porta l'architrave in muratura dell'edificio, con la targa ATTREZZI
  sulla faccia a 2,45 m: la gabbia lì non ha rete, che ci finirebbe sepolta). Dentro la scrivania D10 e la sedia del
  **capo d'arte**, che siede guardando a ovest i banchi e la porta a sbarre (il pannello gli resta alle spalle), e sul
  muro sud il **pannello a sagome** D12
  (x 22,79–25,63, tavola verde a 1,15–2,05 m × K) con le dodici sagome e la sagoma D11 del piede di porco all'estremo est.
- **Il corridoio**: dalla porta a sbarre `pt:84` (muro nord, x 14–15,2) scende 2,2 m fra lo scaffale e la mola, poi
  corre verso est fino alla porta della gabbia, largo 1,7 m (y 38,6–40,3), senza arredi né posti di lavoro dentro.
  Fra le due file (dalla rastrelliera alla grata della gabbia) restano 3,0 m liberi anche con tutti al loro posto e il
  capo d'arte fermo a una sosta del giro (fra i mobili 5,1 m); davanti a ogni porta (0,9 m di profondità, da tutte e
  due le parti della porta della gabbia) niente.
- **I posti di lavoro**: `officina.materiali` (davanti alla rastrelliera e allo scaffale), `officina.macchine` (sega a
  nastro, trapano, mola) e `officina.finiti` (davanti al cassone, al suo angolo ovest e al suo fianco est): tre posti per
  passo, quanti sono i falegnami, perché chi trova i posti occupati aspetta dove si trova, a 3 m dal luogo, cioè nel
  corridoio; `officina.banchi` (gli sgabelli); nella variante `officina.capo` (seduto alla
  scrivania), `officina.pannello`, `officina.giro` (quattro soste: due dietro i banchi, una davanti alle macchine, una
  sotto la prima inferriata guardando a est, tutte fuori dal corridoio) e `officina.tecnico` (davanti al carrello, guardando a sud: il pannello
  gli resta di lato, fuori dal suo sguardo). Nessuna telecamera.

**Gli oggetti** (`dati/oggetti.json`): ogni attrezzo e materiale che si vede è un oggetto vero di `Gioco.oggetti`
(guardare, prendere in mano o in tasca, posare, dare, rimettere), 29 più il piede di porco. Ognuno ha il blocco
`"scena": {"lecito": true, "dove": "officina"}` (la zona `officina` di `dati/scena.json`) e l'origine nel suo
contenitore, che lo ripristina la mattina.

| Contenitore | Arredo | Oggetti della mattina |
|---|---|---|
| `officina_pannello_<posto>` (12, uno per sagoma, capienza 1, accetta solo il suo tipo) | `officina_pannello_attrezzi` | `sega`, `seghetto`, `squadra`, `martello`, `trapano_a_mano`, `chiave_inglese_1`, `pinze`, `cacciavite_1`, `cacciavite_2`, `scalpello`, `lima`, `metro` |
| `officina_pannello` (com'era: la parte `D11_PiedeDiPorco` fa le veci della leva) | `officina_sagoma_piede_di_porco` | `piede_di_porco` |
| `officina_banco_1..4` (2 posti, accettano gli `attrezzo`) | i banchi | `pialla_1`, `morsetto`, `carta_vetrata`, `pialla_2` |
| `officina_rastrelliera` (5) | la rastrelliera | `listello_1..3`, `tavola_1..2` |
| `officina_scaffale` (5) | lo scaffale | `scatola_viti_1..2`, `barattolo_vernice_1..2`, `guanti` |
| `officina_carrello` (4, accetta gli `attrezzo`) | il carrello del tecnico | `nastro_isolante`, `chiave_inglese_2` |
| `officina_scrivania` (1) | la scrivania del capo d'arte | `registro` |

- **Non si prendono** (e perché): le macchine, la morsa (avvitata al banco), il cassone e il cestino (sono contenitori:
  il cestino è una raccolta), il pannello e le sagome, la staffa dell'estintore e il cartello (l'estintore sì, come
  ovunque), il calendario, il telefono e la lampada della scrivania, la gabbia. Gli attrezzi in mano ai detenuti mentre
  lavorano (martello, pialla, listello, pezzo finito) sono allestimenti di `dati/oggetti_in_mano.json`: si vedono
  soltanto, come in cucina e in lavanderia.
- **Posti a sei valori**: `[x, y, z, rx, ry, rz]` (gradi, ordine YXZ di `Basis.from_euler`), la rotazione completa di un
  attrezzo appeso alla sua sagoma; li stampa `python asset/blender/genera.py D12`. Quelli a quattro valori sono
  `[x, y, z, giro]`. Un contenitore con un solo posto evidenzia il suo oggetto (`vista_oggetti.gd`, `evidenziabile`).
- **`posti_tipo`**: `{ tipo: [posti] }`, i posti di un tipo contati a parte (i listelli sul braccio basso della
  rastrelliera, le tavole su quello sopra; le scatole di viti sul ripiano basso dello scaffale); gli altri tipi usano
  `posti`.
- **Il punto d'interazione delle sagome** è lo stesso per tutte (quota 1,75 e 12 cm dalla tavola, nel modello) e il
  raggio 1,0 m: a 19 cm l'una dall'altra, con i punti alle quote degli attrezzi vinceva la più bassa invece di quella
  davanti; così sceglie lo sguardo. Ci si arriva solo da dentro la gabbia (da fuori, lungo le grate, la più vicina è a
  più di 1,4 m).
- **In mano ai giocatori**: un allestimento `mano_<tipo>` per ogni tipo (`"giocatori": true`), `_basso` da accovacciati
  per i tre più lunghi, listelli e tavole in spalla (`listello_portato`, `tavola_portata`) e distesi a terra.
- **Prestazioni e rete** (misurati con `test/officina/prova_officina.tscn`): 30 modelli, 22 mesh distinte, 15 736
  triangoli in tutto; lo stato `ogg/<id>` degli oggetti dell'officina è 8,3 kB dei 29,4 kB dello stato iniziale che
  riceve chi entra (72 chiavi), uno spostamento ~260 byte. Dalla vista «officina» di `test/rifinitura/misura_viste.tscn`
  (`--ferma`) prima e dopo: 212 → 256 chiamate di disegno e 279 → 323 oggetti nel fotogramma, primitive uguali (584 mila);
  dalla vista «corridoio_ala_d» 297 → 307 chiamate, primitive +0,5 %. Le chiamate in più sono gli attrezzi: i modelli
  degli oggetti non passano da `Stile.unisci_superfici` e ognuno ne costa una per colore. Il tempo del fotogramma, col
  disegno via software su una macchina carica, è cambiato meno del rumore fra due misure uguali.
- **Prove**: `test/officina/prova_officina.tscn` (nessun arredo che entra in un altro, triangolo per triangolo; le facce
  gialle delle sagome girate verso la stanza, perché le facce posteriori non si disegnano; corridoio
  e spazi davanti alle porte liberi negli ingombri, nei modelli e nella griglia della simulazione; posti raggiungibili
  dall'A* e da C a piedi con le collisioni, ai sedili da dietro, a meno di 0,6 m dal centro; ogni oggetto preso e rimesso con i tasti, uno posato a terra e ripreso, uno
  dato; da fuori della gabbia niente a tiro; il piede di porco come prima; la mattina della simulazione: nessuno fermo
  nel corridoio; `-- --senza-giornata`, `--solo-stanza`); chi entra a partita iniziata trova il martello sul banco e la
  sua sagoma vuota (`test/gioco_base/prova_rete.sh`, Carla). Le foto: `strumenti/foto.sh
  res://test/officina/foto_officina.tscn [-- --prefisso dopo_] [--togli martello] [--ora 09:00 --avanza 50]`
  (dall'alto, ad altezza d'uomo, dal corridoio attraverso l'inferriata, dalla porta, da dietro il capo d'arte, il
  pannello con un attrezzo tolto; con `--avanza` la simulazione corre e i falegnami sono al lavoro).

## La statura delle persone e le proporzioni

I modelli delle persone sono figurine: teste grandi uguali per tutti, gambe corte, corpi larghi, alte nel modello
1,45–1,72 m alla cima del cranio. Il corpo di riferimento delle animazioni (`M4_Detenuto_08`, 1,60 m) «sta per» una
persona vera di 1,75 m: si siede sugli stessi sedili, passa sotto le stesse porte, lavora agli stessi banconi. Sono
tutte rimpicciolite di un fattore unico, **`Mondo.SCALA_PERSONE`** (`src/nucleo/mondo.gd`, **0,86**: alte nel mondo
1,25–1,48 m alla cima del cranio, in media 1,38; con i capelli fino a 1,54, col cappello del cuoco 1,72), scelto
perché sedili, tavoli, banconi e porte stiano a loro come a una persona vera: la «statura in gioco» di una figurina
(la sua altezza × 1,75 / 1,60) è in media 1,51 m. Così le piante vanno bene; in altezza porte, arredi e oggetti sono
**`Mondo.SCALA_ALTEZZE`** volte la misura vera (0,8446, un numero fisso da prima delle figurine: per far stare le
persone all'ambiente si cambia `SCALA_PERSONE`, non questo). Così una porta è alta 1,17 volte la statura in gioco, un
tavolo 0,42, un sedile 0,25, un bancone 0,49–0,50, una ringhiera 0,61 (veri: 1,20, 0,43, 0,26, 0,51, 0,63; tabella e
scostamenti in `test/proporzioni/`), e il più alto col cappello (il cuoco Giallo, 1,99 × 0,86 = 1,72 m) passa sotto la
porta più bassa (1,77 m).

**Il corpo di gioco non cambia con le figurine**: capsula, occhi delle regole, mani, petto, coni di vista, botole e
telecamera sono quelli di una persona di 1,75 m per **`Mondo.STATURA_GIOCO`** (0,82, la statura di prima delle
figurine: capsula alta 1,435 m, occhi a 1,30), così il gioco si gioca come prima. La figurina che si vede è fra 1,25 e
1,54 m: la capsula sta nel mezzo. Seguono la figura che si vede, aspetto per aspetto, solo le cose dell'aspetto: il
punto che guarda la telecamera (gli occhi della figura, `Giocatore.altezza_sguardo()`), i nomi sopra la testa (`nomi.gd`,
13 cm sopra la cima della figura) e gli oggetti attaccati al corpo degli NPC (`Personaggio.dal_riferimento`).

Restano **1:1**: le piante (stanze, muri, aperture, posizioni e ingombri degli arredi, griglie di cammino e di vista
della simulazione, punti di seduta e di lavoro, percorsi, via di fuga), le quote dei piani e dei solai, le scale (alzate
di 17,5 cm), i soffitti a 3,20 m netti con quello che ci pende (luci, ventole, condotti, telecamere: un locale alto 3,20
per persone di 1,45 è come uno di 3,85 per una persona vera, cioè un carcere vecchio), il cunicolo, lo scivolo, le
botole, la serranda della baia (per i furgoni). I controsoffitti degli uffici e dell'infermeria invece scendono a
`3,0 × SCALA_ALTEZZE` (`soffitti.gd`, `H_CONTROSOFFITTO`).

**Come si applica** (le altezze dell'ambiente sono `SCALA_ALTEZZE`, fisso; la statura delle figurine si ritocca con
`SCALA_PERSONE`, e le prove dicono se porte, sedili e banconi stanno ancora a loro):

- **Porte e vani** (`muri.gd`): `ALTO_PORTA`, `ALTO_PORTONE`, `ALTO_CANCELLO`, `ALTO_VARCO`, davanzali e cime di
  `FINESTRE` e `VETRO`, `H_PARAPETTO`, la targhetta delle celle: misura vera × `C.K` (`costruttore.gd`, uguale a
  `SCALA_ALTEZZE`); i modelli di porte, cancelli, inferriate e finestre hanno `scala_y = C.K` (la cancellata a tutta
  altezza 1, la serranda 0,75 come prima, la porta del montacarichi 0,88 perché la sua luce vera è di 2,04 m).
  Collisioni dei battenti, prese e architravi seguono `cima`. La porta più bassa ha la luce di 1,77 m.
- **Pareti** (`costruttore.gd`): `ZOCCOLO` (la fascia verde, 1,20 × K) e `ALTO_PIASTRELLE` (2,00 × K).
- **Ringhiere** (`scale.gd`): `ALTO_RINGHIERA` delle scale e `ALTO_RINGHIERA_BALLATOIO` (modelli A15 e collisioni) × K.
  La scala aperta del blocco celle (A14) ha la ringhiera nel modello, insieme ai gradini: resta com'era.
- **Arredi** (`arredi.gd`, tabella **`dati/proporzioni.json`**): ogni arredo ha la scala `(1, K, 1)` («solo_altezza»,
  il modo di chi non è nominato: l'ingombro in pianta resta) oppure `(K, K, K)` («uniforme», attorno all'origine del
  modello, a terra o sul muro: le forme tonde viste di fronte come l'oblò delle lavatrici, i lavabi, i wc, i monitor, i
  cartelli, gli estintori, e gli oggetti liberi o appesi), per la `scala` che arredi.json aveva già. L'`alza` di
  arredi.json si moltiplica per K, così quello che sta su un altro arredo (PC, microonde, fornelletti, coperte…) resta
  appoggiato. «ritocco» abbassa ancora i modelli già più alti del vero (due sedie). «soffitto» `[da, fino]`: le mesh
  sopra «da» si allungano perché quello che sta sopra «fino» (tubi, condotti di scarico, tiranti, la cima della gabbia
  degli attrezzi) resti al soffitto (`Arredi._allungato`: una copia delle mesh per modello, al posto di quelle di
  prima: le mesh distinte non crescono). Le soglie in altezza di arredi.gd (`ALTEZZA_VISTA`, `SENZA_COLLISIONE`) e di
  Popolazione (`SEDILE_*`, `LETTO_*`, `SGABELLO_ALTO`) sono misure vere × K: si comportano come prima. Le quote dei
  sedili e dei materassi le trova `Arredi.quota_appoggio` sui triangoli: seguono da sé.
- **Oggetti**: in mano `Personaggio.mano()` ha nel mondo la scala K (la presa del catalogo si rimpicciolisce con
  l'oggetto); posati a terra, su un arredo, sotto una porta o in un contenitore `vista_oggetti.gd` (`_a_misura`) dà
  all'oggetto la scala che nel mondo fa K, qualunque sia quella di chi lo porta; i posti dei contenitori sono nel
  riferimento del modello e seguono i piani scalati. Le icone (2D) non cambiano. `dati/via1_oggetti.json` ha le quote
  in gioco.
- **Quote nelle regole**: la maniglia delle porte per le interazioni (1,10 × K), dove si prende un carrello e dove ci si
  nasconde (0,75 e 0,35 × K), il lettino dell'infermeria, il frigorifero e il passavoce della portineria (`via1*.gd`),
  il punto delle scale a pioli. Distanze, tempi e coni non cambiano.
- **Esterno** (`esterno.gd`): lampioni e cartelli della strada, porte del campetto, fontanella e sbarra uniformi × K, la
  tettoia solo in altezza, il parapetto del tetto basso × K.

Le persone ne hanno a loro volta (l'aspetto `SCALA_PERSONE`, il corpo di gioco `STATURA_GIOCO`):

- **Aspetto** (`Personaggio`): la scala del modello; `altezza()`, `scala_mondo()`; il punto del «portato» a scala 1
  (chi è portato ha già la sua statura; la borsa del tecnico, che fa parte del modello, si rimpicciolisce con lui). Le
  andature tengono la loro velocità a terra (`VELOCITA_A_TERRA`) con i passi più fitti: il giocatore suona camminata,
  corsa e passo accovacciato alla sua velocità vera. Le mani sul banco e sul manico del carrello: `mani.gd`. Le misure
  di ogni aspetto (`misura()`) e gli oggetti attaccati al corpo (`dal_riferimento()`).
- **Appoggi** (`Popolazione`): seduti sul sedile, sdraiati sul materasso, al lavoro seduti sugli sgabelli alti.
- **Giocatore**: `RAGGIO`, `ALTEZZA`, `ALTEZZA_ACCOVACCIATO`, `OCCHI`, `OCCHI_ACCOVACCIATO`, `MANI` (da dove arriva alle
  cose), `PETTO` (dove lo si tocca) sono quelli di una persona di 1,75 m per la statura di gioco (`Giocatore.STATURA`
  = `Mondo.STATURA_GIOCO`, 0,82); il controllo «posso rialzarmi?» e il posto dove si esce dai pioli usano l'altezza
  della capsula. Velocità e gradino non cambiano. `altezza_sguardo()`: gli occhi della figura che si vede (aspetto per
  aspetto, mai sopra `OCCHI`).
- **Vista** (`TelecameraGiocatore`): è ortografica e non va con la statura; il centro dello schermo sta
  `ALZA_FUOCO` (0,9 m) sopra i piedi, sul corpo (vedi «La vista isometrica»).
- **Interazioni**: le mani del giocatore (`altezza_mani()`) e il petto di giocatori e persone (`Giocatore.PETTO`). La
  distanza delle interazioni (`Regole.DISTANZA_INTERAZIONE`) non cambia. «Buttati nello scivolo» (`via1:scivolo`) ha
  priorità −0,5 invece di −1: lo sportello dello scivolo, che ha il punto a terra, gli passava avanti (una cosa posata
  a terra lì davanti viene ancora prima di «Buttati», come prima).
- **Movimenti**: in cima ai pioli sotto una botola chiusa ci si ferma `1,85 × STATURA_GIOCO` m sotto (la testa ci sta
  sotto).
- **Nomi** sopra la testa (`nomi.gd`): 13 cm sopra la cima della figura (`sopra()`), e il raggio che dice se c'è un
  muro in mezzo va ai suoi occhi. **Coni di debug** dello sguardo (`sguardo_coni.gd`): agli occhi del corpo di gioco
  (1,23 m, una decina di centimetri sopra gli occhi delle figurine degli agenti; sono solo un disegno di debug).
- **Sguardo e regole**: chi vede chi lo decide la griglia di pianta della simulazione (muri e porte chiuse, niente
  quote): statura e altezze non cambiano niente; distanze, coni e tempi restano quelli di `Regole`. Anche «più di 90 cm
  sotto il pavimento non si è visti» (`Sguardo.SOTTO_IL_PAVIMENTO`) resta com'era: è una quota dei piedi.

**Misure e prove**: `strumenti/prova.sh res://test/proporzioni/misura_proporzioni.tscn [-- --uscita tabella.md]` misura
tutto com'è in gioco (persone, porte e pezzi dell'edificio, ogni arredo, gli oggetti in mano) e scrive la tabella con
la misura vera, il rapporto con la statura media e lo scostamento (fuori tolleranza oltre ±12%);
`test/proporzioni/prova_proporzioni.tscn` controlla i rapporti principali, che il cuoco e la capsula passino sotto ogni
porta, che le cose appoggiate restino appoggiate, che nessun arredo sia diventato scavalcabile o
abbia cambiato che cosa ci passa sotto, e che le mesh non siano cresciute; `test/personaggi/prova_statura.tscn` le
persone (altezze, capsula, occhi, seduti, sdraiati, al banco). Foto con le stesse inquadrature, per confrontare prima e
dopo un ritocco: `strumenti/foto.sh res://test/proporzioni/foto_proporzioni.tscn [-- --prefisso dopo_ --solo mensa]`,
`res://test/personaggi/foto_statura.tscn` e il copione `test/collaudo/copioni/foto_statura.gd` (con la vista
isometrica del gioco: cella, corridoio, mensa, accovacciato, accanto a un agente, pioli, carrello); tutti gli
aspetti in fila fra una porta di cella e un tavolo della mensa con gli sgabelli, alla misura del gioco: `strumenti/foto.sh -s
res://test/personaggi/foto_fila.gd`.

## La vista isometrica

Il gioco si guarda dall'alto e di sbieco, con una telecamera ortografica (`src/giocatore/telecamera.gd`, `class_name
TelecameraGiocatore`, una sola, gruppo `"telecamera_giocatore"`) che segue il personaggio che controllo. Al posto della
terza persona di prima: il mouse gira la vista solo con la rotella premuta (vedi «Comandi») ed è sempre libero; il
cursore indica le cose (vedi «Il cursore e gli aloni»).

- **Angoli.** `ELEVAZIONE` 50° sopra l'orizzonte e quattro viste sulle diagonali della pianta
  (`IMBARDATA_INIZIALE` −45°, poi a scatti di 90°: `quarto` 0–3). Sulle diagonali di ogni muro si vedono due facce e i
  corridoi non corrono paralleli ai bordi dello schermo; la prima vista guarda verso nord-est, dalla parte del sole,
  e si vedono le facce illuminate. A 50° un muro tagliato a 1,25 m nasconde dietro di sé 1,05 m di pavimento (a 45°
  sarebbe 1,25 m), e la figura resta riconoscibile di fianco.
- **Dove sta.** La `Camera3D` sta nel fuoco (i piedi più `ALZA_FUOCO`, 0,9 m: il centro dello schermo è il corpo) con
  near −60 e far +60 (`PROFONDITA`): con la proiezione ortografica si vede lo stesso tutto quello che c'è davanti e
  dietro. Così tutto ciò che Godot misura dalla telecamera (le distanze di disegno degli arredi, le lampade accese più
  vicine di `Edificio._aggiorna_luci`, le ombre di contatto, i nomi) resta misurato dal personaggio. Il fuoco segue con
  `RAPIDITA` (9/s); con Tab il passaggio a un altro personaggio è morbido (`PASSAGGIO`, 0,6 s, a S), uno stacco oltre
  `LONTANO` (25 m).
- **Zoom.** `Camera3D.size` = metri di mondo dall'alto in basso dello schermo, da `ZOOM_MIN` 6 a `ZOOM_MAX` 30; quello
  iniziale è l'opzione «zoom» (predefinito 12, al posto della sensibilità del mouse). Ogni scatto della rotella o di
  `=`/`−` vale `PASSO_ZOOM` (1,15).
- **Comandi** (`src/nucleo/comandi.gd`): `Z` e `X` girano la vista di 90° (`ruota_vista_sinistra`/`_destra`; sul
  gamepad i dorsali LB e RB), `=` e `−` (anche del tastierino) avvicinano e allontanano (`avvicina`, `allontana`), la
  rotella e la levetta destra pure. La **rotella premuta** (`MOUSE_BUTTON_MIDDLE`, letta in
  `TelecameraGiocatore._rotella_premuta`, non è un'azione della mappa dei tasti): premuta e lasciata muovendosi meno di
  `SOGLIA_CLIC` (6 px) in tutto gira di uno scatto come `X`; tenuta premuta, trascinando di lato si gira di uno scatto
  ogni `PIXEL_SCATTO` (80 px, coordinate del HUD) contati da dove la si è premuta, troncando verso lo zero: tornando al
  punto di partenza si torna alla vista di partenza, e lasciandola dopo aver girato non c'è lo scatto del clic. Il
  verso è `VERSO_TRASCINA` (−1: a destra come `Z`, «si prende il mondo e lo si gira»; +1 lo rovescia). Il movimento in
  su e in giù non conta. Conta solo se la pressione è arrivata con i comandi attivi (un menu aperto a metà la
  annulla); gli altri pulsanti del mouse non girano niente. `W` va sempre verso l'alto dello schermo, in qualunque delle quattro viste (il
  movimento si calcola con l'imbardata voluta, anche durante lo scatto); il corpo si gira verso dove va, in otto
  direzioni con la tastiera (le direzioni lungo i muri sono due tasti insieme, perché i muri stanno sulle diagonali
  dello schermo). Accanto ai ritratti del HUD c'è il promemoria, su due righe, «Z X o rotella premuta: gira la vista» e
  «rotella: zoom». Sui pioli e quando si cambia personaggio la vista non gira da sé.
- **Il piano guardato** è quello dei piedi del corpo, con `PAVIMENTI` −5,8 (fondo del cunicolo), −3,5, 0, 3,5, 7: si
  passa a quello di sopra quando i piedi arrivano a `SOGLIA` (0,6 m) sotto il suo pavimento, e si torna giù solo
  `ISTERESI` (0,3 m) più in basso; sulle scale un cambio per verso, niente avanti e indietro sul gradino di confine. La
  telecamera lo scrive nei meta `piano_vista` (s, pt, p1, t; s anche dal cunicolo) e `quota_vista`.
- **Che piani si disegnano** (`Visibilita._aggiorna_isometrica`, senza raggi): s → il sotterraneo; pt → il piano
  terra, più il sotterraneo se un buco del solaio (scale S1 e S4, montacarichi, scivolo, pozzo della botola) è
  nell'inquadratura; p1 → primo piano e piano terra (dal vuoto della sala comune, dai ballatoi e sul cortile si vede
  giù, con i muri del piano terra interi perché stanno sotto il taglio; sotto i solai il piano terra lo nasconde
  l'occlusione); t → tetti, primo piano e piano terra. I piani di sopra non si disegnano mai (ma in Forward+ fanno
  ancora ombra al sole). Gli occlusori: accesi solo i muri dei piani sotto quello guardato e i solai fino al suo
  pavimento. Le persone e i giocatori hanno lo strato del loro piano: chi sta di sopra non galleggia sulle stanze.
  Quello che del contenuto di un piano comincia almeno `MARGINE_ALTI` (1 cm) sopra il suo taglio (lampade, condotti,
  ventole, telecamere, pensili, televisori, bacheche, quadri e orologi appesi: circa un quinto delle istanze di arredi
  ed edificio) ha lo strato
  `Visibilita.ALTI` del piano (strati 2–5 dell'editor; `Visibilita.segna_alti`, lo chiamano Edificio e Arredi a
  costruzione finita; non sopra le rampe delle scale e nel vano del montacarichi, dove il taglio segue i piedi):
  guardando quel piano non si disegna nemmeno, perché il taglio lo toglierebbe tutto; con le altre telecamere e
  guardando un piano di sopra va con il contenuto del suo piano, e fa ombra al sole come prima.
  Guardando il sotterraneo, sotto tutto c'è una distesa del colore della terra (`Terra`, a `QUOTA_TERRA` −7 m): il
  terreno di fuori sta sopra il taglio e si vedrebbe il cielo.
- **Il taglio** (`src/stile/taglio.gdshaderinc`, parametri globali in `project.godot`, `[shader_globals]`): sopra
  `taglio_quota` = pavimento guardato + `Mondo.TAGLIO_ISOMETRICA` (1,25 m) edificio e arredi non si disegnano
  (discard), così i muri davanti non coprono le stanze e non ci sono soffitti. Nelle trombe delle scale e nel vano del
  montacarichi (`taglio_mappa`, una texture di 25 cm per texel da `Scale.maschera_taglio()`) la soglia è
  `taglio_tetto`, la stessa contata dai piedi di chi gioca quando è più in alto del pavimento: le rampe che sale si
  vedono fin sopra i suoi piedi. Predefiniti a 10000: senza la vista isometrica non si taglia niente. Si taglia solo
  per le telecamere ortografiche (`taglio_vista(PROJECTION_MATRIX)`): le foto e le prove con una loro telecamera
  prospettica vedono tutto intero. Nella mappa delle ombre (`IN_SHADOW_PASS`) non si taglia mai. Tagliano anche le
  ombre di contatto e l'evidenziatura (che, se il bersaglio è tutto sopra il taglio, mostra il rombo). La soglia sta
  `TAGLIO_FILO` (20 µm, `taglio.gdshaderinc`, e uguale in `Stile`) sotto la quota: la quota di un punto si ricostruisce
  nel fragment con qualche µm di rumore, e una faccia orizzontale proprio a 1,25 m dal pavimento (ce ne sono: il piano
  di una macchina del primo piano, il traverso del portone A12, il ripiano di uno scaffale C6) si tagliava a macchie,
  diverse a ogni spostamento della telecamera; così si toglie sempre, e si vede la testa del pezzo. `Stile.attraversa_taglio`
  usa la stessa soglia, e un pezzo con la faccia di sopra alla quota ha la testa. Per lo stesso rumore la mappa si
  legge in due punti, `TAGLIO_BORDO` (1 mm) più in là e più in qua in x e in z, e il punto sta in una tromba solo se
  ci stanno tutti e due: i bordi dei texel cadono sui muri delle trombe, e una faccia lì leggeva ora un texel ora
  l'altro (il muro dietro il pianerottolo della S4 si disegnava a caso fra le due soglie).
- **Tre varianti per materiale** (`Stile.variante`, `variante_di`, `base_di`; i `.gdshader` `*_sezione`/`*_intero`
  includono gli stessi `.gdshaderinc` con un `#define`): BASE si taglia e scarta le facce di dietro; SEZIONE si taglia,
  disegna le facce di dietro (`cull_disabled`) di un grigio scuro pieno (`TAGLIO_TESTA`): un muro, una porta, un
  armadietto tagliati hanno la testa chiusa, non sono gusci vuoti; INTERO non si taglia e scrive 1 nello stencil.
  La testa sta `TESTA_AVANTI` (0,1 mm, `cartone.gdshaderinc`) più vicina alla telecamera di dove sarebbe: con la
  telecamera ortografica, nel vertex shader, i vertici delle facce di dietro si spostano lungo l'asse della vista
  (sullo schermo non si muovono). Dove un pezzo tagliato ne tocca un altro la sua testa sta sullo stesso piano della
  faccia dell'altro: senza lo spostamento le due profondità sono uguali e il pixel lo vince ora l'una ora l'altra;
  spostata, vince sempre la testa (vedi «Superfici che si contendono i pixel», «Nella vista isometrica»).
  Non si scrive `DEPTH` nel fragment, che spegnerebbe il test di profondità anticipato di tutti i pezzi tagliati.
  `Stile.prepara_sezioni(radice)` dà la SEZIONE alle mesh (fuse, per superficie) che attraversano uno dei piani di
  taglio (`Stile.PAVIMENTI_TAGLIO` + 1,25), BASE alle altre; lo chiamano Edificio, Arredi e chi aggiunge arredi dopo
  (`VistaScorte`). `Stile.intero(radice, sagoma)` fa INTERO le persone (`Personaggio`) e quello che hanno in mano
  (`VistaInMano`, oggetti delle regole); `Stile.ripristina` rimette BASE a un oggetto posato. Le lampade (`Luce_*`,
  materiali loro di `costruttore.luminoso`) si tagliano ma non hanno la testa: viste di taglio sono aperte.
- **Le sagome** (`src/stile/sagoma.gdshader`, `Stile.sagoma(colore)`): il passo dopo dei materiali di un giocatore,
  nel suo colore (`Giocatore.COLORI`), si disegna senza profondità solo dove lo stencil non vale 1, cioè dove il corpo è
  coperto (un muro sotto il taglio, un mobile, un'altra persona). La telecamera la accende fotogramma per fotogramma
  solo per i giocatori del piano guardato: attraverso un solaio non si vede nessuno.
- **«A tiro»** (`Giocatore.punto_davanti`, `direzione_sguardo` = `davanti()`): conta solo il davanti del corpo, non la
  telecamera, che guarda dall'alto. Per scegliere fra due cose vicine ci si gira verso quella (basta un tocco del
  tasto di quella direzione), o ci si passa sopra con il cursore (vedi «Il cursore e gli aloni»). Lo usano
  l'evidenziatura, le interazioni e il cono della minimappa.
- **Nomi e fumetti**: «nell'inquadratura» è `TelecameraGiocatore.inquadra` (con il fuoco in mezzo alla scena
  `is_position_behind` non dice niente), il raggio per i muri parte da `occhio_verso` (sulla retta di vista, alla quota
  del taglio) e la grandezza va con lo zoom (`vicinanza`). La minimappa non cambia (nord in alto).
- **Quanto costa** (`misura_viste --ferma`, 28 punti di vista, 1600 × 900, llvmpipe: i ms del disegno via software
  servono solo a confrontare): la terza persona di prima faceva in media 357 chiamate di disegno (al massimo 815),
  826 000 primitive, 271 ms per fotogramma; la vista isometrica a zoom 12 ne fa 415 (al massimo 880), 619 000, 394
  ms; a zoom 30 1078 (al massimo 1856), 1 100 000, 496 ms. Dall'alto si vede tutto quello che c'è nell'inquadratura
  (in terza persona i muri ne nascondevano gran parte all'occlusione): più chiamate, meno primitive. Le cose alte
  (`ALTI`) tolgono il 9 % delle chiamate (da 454 a 415 a zoom 12, da 1178 a 1078 a zoom 30) senza cambiare un
  pixel. Gli arredi piccoli spariscono oltre le loro distanze di disegno dal personaggio (14 m sotto i 30 cm, 24 m
  sotto i 70 cm: `Arredi.DISTANZE`), che a zoom 12 stanno appena fuori dallo schermo e a zoom 30 dentro.
- **Che cosa non c'è più**: la terza persona (braccio, sonde, sfumatura della propria figura vicino alla telecamera,
  `Giocatore.imposta_sfumatura`), la sensibilità del mouse, la prova della telecamera contro i soffitti e le sue foto,
  `foto_telecamera`. Le scatole di `STRATO_TELECAMERA` sotto quello che pende dai soffitti restano, ma non le legge più
  nessuno.

Prove: `test/isometrica/prova_isometrica.tscn` (la partita vera, simulazione senza sguardo; `-- --solo 6,7`): 1 la
telecamera (ortografica, angoli delle quattro viste, fuoco, near e far); 2 segue senza scatti e Tab ci arriva
morbido; 3 Z/X e i dorsali girano di 90° (lo scatto finisce in 0,6 s), il mouse che si muove no (nemmeno con il
pulsante destro o sinistro premuto), la rotella premuta sì (il clic come X; trascinando a destra di 0,6, 1,2 e 2,5
scatti, poi indietro fino al punto di partenza e lasciata: viste 0, 3, 2, 0, 0; a sinistra il verso contrario; su e giù
niente e nessun clic; senza la pressione o con i comandi spenti niente), rotella girata e `=`/`−` fra i limiti;
4 il movimento rispetto allo schermo nelle quattro viste; 5 i piani disegnati in s, pt (con e senza la tromba di S1),
p1, t, e sulla scala S1 un cambio di piano per verso, al più tre cambi dell'insieme disegnato e niente sfarfallio
avanti e indietro sul confine; 6 niente soffitti (in cinque posti ogni mesh disegnata che sale sopra il taglio si
taglia; le lampade accese ci sono); 7 chi si taglia (edificio, arredi e scorte sì e con la testa dove li attraversa il
taglio; persone, giocatori e oggetti no) e le sagome accese solo sul piano guardato; 8 «a tiro» con i tasti in tutte
le viste e a zoom 6 e 30, per tre attrezzi vicini del pannello dell'officina, l'armadietto della cella C4 e la sua
porta. Foto: `strumenti/foto.sh res://test/isometrica/foto_isometrica.tscn [-- --solo mensa,scala --ferma --ora
12:20 --prefisso dopo_]` (`foto/iso_*.png`: celle, sala comune con la sagoma di B dietro il muro, mensa nelle quattro
viste e a zoom 6 e 30, cucina, officina, cortile, lavanderia e corridoio del sotterraneo, ballatoi, uffici, tetti,
scala S1 a più punti della salita, `termosifone_*`: i termosifoni da vicino nelle quattro viste e a zoom 20 e 30;
`cursore_*` con il cursore puntato: vedi «Il cursore e gli aloni»).

## Prestazioni, visibilità e opzioni (rifinitura)

- **Superfici unite**: `Stile.unisci_superfici(radice)` (dopo `applica`) fonde in ogni mesh le superfici opache senza
  luce propria in una sola, con il colore nei vertici (attributo CUSTOM0) e il materiale unico
  `src/stile/cartone_colori.gdshader`. Lo fanno Edificio, Arredi e Personaggio; nodi, nomi e parti mobili non
  cambiano. Per colorare una parte si usa `material_overlay` (come l'evidenziatura), non il materiale di una
  superficie. Con `-- --senza-unione` non si fa (per confrontare).
- **Strati di resa per piano** (`src/edificio/visibilita.gd`, nodo `Edificio/Visibilita`): 11–14 struttura e 15–18
  contenuto di s, pt, p1, t; 2–5 il contenuto tutto sopra il taglio della vista isometrica (`ALTI`). La telecamera
  di ogni computer (`Camera3D.cull_mask`) e le ombre del sole (`Stile.imposta_maschera_ombre`) prendono solo i
  piani che da lì si possono vedere: il sotterraneo da sotto terra o quando se ne vede un buco (scale S1 e S4, montacarichi, scivolo, botole, tombino), i piani di sopra da sopra (da
  sotto terra c'è anche la struttura del piano terra, la cui lastra è il soffitto del sotterraneo). Con la vista
  isometrica la regola è un'altra, senza raggi (vedi «La vista isometrica»). Arredi, persone di Popolazione e
  giocatori (`Giocatore._aggiorna_strato`, con quello che hanno in mano) hanno lo strato del loro piano, gli oggetti
  delle regole quello del piano dove sono posati (`VistaOggetti._strato`). Quello che non ha uno di questi strati
  (montacarichi, strada) si disegna sempre. `visible` non si tocca: le regole possono continuare a usarlo.
  Le persone che stanno in una stanza in cui il mio personaggio non è hanno lo strato 0 (nessuna telecamera le
  disegna) e i veli delle stanze stanno sullo strato 20: vedi «Le stanze in cui non si è».
- **Occlusione**: muri e solai sono occlusori (`Piano_*/Occlusori`), con `rendering/occlusion_culling` acceso nel
  progetto; si spegne dalle opzioni.
- **Occlusione ambientale ferma** (`Stile.ombre_contatto()`, `src/stile/ombre.gd`): niente passaggio a schermo intero
  (quello di prima leggeva la profondità e su una Radeon integrata sfarfallava), ma quadrati sottili che scuriscono
  per moltiplicazione quello che hanno sotto. Tutti usano lo stesso quadrato e lo stesso materiale
  (`src/stile/ombra_contatto.gdshader`: `blend_mul`, `unshaded`, niente profondità né schermo, niente derivate, niente
  rumore; fermi quando la telecamera si muove). Quattro famiglie, ognuna con lo strato di resa del suo piano:
  - le fasce lungo gli spigoli concavi delle stanze, `Piano_*/Ombre` (un MultiMesh per piano,
    `src/edificio/ombre_ambiente.gd`): sul pavimento e sul piede del muro, sulla cima del muro e sul soffitto (alla
    quota del controsoffitto dove c'è), negli angoli verticali. Le ricava dai rettangoli della pianta: i davanzali sono
    muro, i vani di porte, cancelli e varchi no (niente fascia attraverso un passaggio), le grate e le cancellate non
    fanno ombra, sopra i buchi dei solai la fascia si taglia; all'aperto (cortile, tetti, piede dei muri esterni) la
    forza è metà (`FUORI`). Profilo `(1 − t)²` in larghezza, sfumate di 30 cm dove un muro finisce libero. Le fasce a
    terra stanno 3 mm sopra il pavimento che si vede davanti al muro, cioè sulla finitura della stanza
    (`Solai.finiture`/`alza_pavimento`: piastrelle, linoleum e cemento stanno tutti `ALZA_FINITURE`, 5 mm, sopra la
    lastra; vedi «Superfici che si contendono i pixel»), spezzate
    dove cambia: più in alto, viste di taglio, la riga scura salirebbe sul muro;
  - le macchie a rettangolo arrotondato sotto gli arredi appoggiati a terra, `Arredi/Ombre/Ombre_<piano>/Macchie`: più
    scure e strette sotto le basi piene, più chiare e larghe sotto le gambe (`Arredi._classe`, raggi contro i
    triangoli del modello, una volta per prototipo); niente sotto quello che è appeso o posato su un altro arredo. Le
    macchie ferme stanno 4 mm sopra la finitura più alta sotto di loro. I carrelli hanno la macchia come figlio
    (`Ombra`, 3 cm sopra la base: va su pavimenti diversi); un arredo spinto spegne la macchia ferma e ne prende una
    figlia, uno nascosto la spegne;
  - le macchie dei **dettagli**, le cose posate sui mobili (i libri sui ripiani, le pentole sui fuochi, gli oggetti sui
    tavoli e sulle scrivanie, le cassette e i secchi della dispensa), `Arredi/Ombre/Ombre_<piano>/Dettagli` (un
    MultiMesh per piano, strato del contenuto del piano): un rettangolo arrotondato o un tondo sfumato grande quanto
    l'impronta della cosa, 2 mm sopra il piano su cui poggia (`Ombre.dettaglio`, modi 2 e 3 dello shader, tirati
    verso l'occhio un decimo delle altre: 1 mm). Forza 0,45 dai 10 cm d'altezza in su (meno per piatti e fogli, più
    chiara e larga per una cosa staccata dal piano, come la pentola sulla griglia), sfumatura 0,3 volte la misura
    della cosa (fra 0,6 e 4,5 cm), scura sul bordo della cosa (`DETTAGLIO_CONTATTO`) e mai oltre il bordo del piano:
    niente alone per aria davanti a un ripiano. Dove stanno lo ricava dalla geometria
    `src/arredi/macchie_modelli.gd`: le isole di triangoli della mesh di ogni prototipo (ogni oggetto di Blender
    resta un'isola anche dopo l'unione) e delle sue parti figlie (le pile della lavanderia e del magazzino, i sacchi
    del casellario, le parti che fanno le veci di un oggetto: la loro macchia c'è finché la parte si vede ed è al suo
    posto, `Arredi._controlla_parti`; una parte non fa da piano a nessun altro, perché può andarsene), il piano su
    cui ognuna poggia (le facce in su delle altre isole, o la base del modello), i pezzi che si toccano uniti se
    riempiono il loro inviluppo; via le parti del mobile (strati,
    montanti, aste, pannelli, cornici, i pezzi quasi a terra), i pezzi aperti sopra col fondo raso al piano (la
    macchia si vedrebbe dentro) e quello che non si vede da nessuna vista dall'alto (dentro un armadietto chiuso). I
    pezzi della base di un modello posato su un altro arredo (il PC sulla scrivania, la pentola sui fuochi, il
    fornelletto sul tavolo della cella) vanno sul piano che i raggi trovano davvero sotto (`Arredi._sostegno`; quelli
    appesi al muro, senza niente sotto, restano senza). Il conto (una decina di secondi) lo fa una volta lo strumento
    `strumenti/arredi/macchie-modelli.gd` (dalla cartella `gioco/`: `godot --headless -s
    ../strumenti/arredi/macchie-modelli.gd`), che scrive `dati/macchie-modelli.json` (generato, con la firma md5 di
    ogni `.glb` importato): se un modello cambia e il file no, Arredi rifà il conto di quel modello al caricamento e
    avvisa. Niente macchia ai pezzi che il taglio della vista isometrica attraversa: il taglio li apre e la macchia si
    vedrebbe dentro la loro testa. Un arredo nascosto o spostato spegne le macchie dei suoi dettagli
    (`_controlla_dettagli`); i carrelli le portano con sé. Le cose che si spostano, cioè gli oggetti delle regole
    posati (`VistaOggetti`), i pezzi che gli NPC posano sul piano davanti (`VistaInMano`, «appoggio»: vassoi, piatti,
    pentole, cassette) e i carichi dei carrelli, si iscrivono con `Ombre.aggiungi_cosa`/`togli_cosa` (macchia
    dall'ingombro, nel riferimento della cosa) e si disegnano negli stessi MultiMesh del RenderingServer delle
    persone: nessuna chiamata di disegno in più; in mano, addosso o impilate non hanno macchia. Con
    `--senza-ombre-dettagli` (dopo `--`) i dettagli non si mettono: è il «prima» delle foto e delle misure. Quante:
    1 585 macchie al piano terra, 1 740 al primo, 125 nel sotterraneo (253 delle parti; 347 pezzi tagliati restano
    senza). Costo misurato (`foto_isometrica -- --solo dett_ --ferma`, llvmpipe, con e senza l'opzione qui sopra): da
    +1 a +3 chiamate di disegno per vista e da +260 a +6 800 triangoli (due per macchia, tutto il MultiMesh del piano
    visibile); alla costruzione 80–110 ms in più su circa 1,3 s di Arredi (tabella letta, niente conto sui modelli);
  - la macchia tonda sotto ogni `Personaggio` (si iscrive da sé in `_enter_tree`), disegnata da `ombre.gd` con il
    RenderingServer (un MultiMesh per strato, rifatto a ogni fotogramma: nessun nodo), 4 mm sopra il calpestio che si
    vede (`Edificio.quota_calpestio`: il gradino vero delle scale, dove il corpo scivola su una rampa liscia; la
    finitura del pavimento, che sta sopra la lastra su cui poggia il corpo; ai piedi se è sopra un mobile), allungata a
    terra, più piccola da seduti, nessuna a letto, in braccio, sui pioli.
  Lo z-fighting lo evita lo shader: i vertici si tirano verso l'occhio dello 0,12 % della distanza nello spazio della
  vista (a 38 m sono 4,6 cm, più di 20 passi del depth buffer e meno dei 10 cm del muro più sottile); oltre 24 m le
  ombre sfumano, a 38 m spariscono. Il materiale ha `render_priority` minima: si disegna prima di vetri e scritte. Il
  colore è una tinta grigio-blu (`tinta`), non il nero; al buio (`Stile.imposta_buio`) la forza scende a 0,65. Nel
  renderer Compatibility i colori restano in sRGB, in Forward+ lo shader li porta in lineare (`#if CURRENT_RENDERER`)
  perché il risultato sia lo stesso. Costo misurato (`foto_partita --misura-ao`, llvmpipe, simulazione ferma, stesso
  fotogramma acceso e spento): da +3 a +10 chiamate di disegno per vista (una per MultiMesh visibile) e da +4 100 a
  +6 800 triangoli. Alla costruzione: le fasce circa 0,12 s, le macchie degli arredi circa 0,3 s (quasi tutto
  `generate_triangle_mesh` dei prototipi per i raggi di `Arredi._classe`). L'opzione
  `occlusione_ambientale` le nasconde tutte (`imposta_attive`); un nodo di ombre nuovo nasce con lo stato giusto se lo
  si crea con `Stile.ombre_contatto().nodo(nome, voci)` (voci da `bordo()` e `macchia()`). Prove:
  `test/stile/prova_ombre.tscn` (ci sono, sui piani giusti, nessuna fascia attraverso un vano, gli arredi spostati,
  le persone e le pose, l'opzione, nessun orfano), `test/stile/prova_ombre_dettagli.tscn` (un MultiMesh di dettagli
  per piano con un tetto, nessuna macchia per aria né sul taglio, i libri della biblioteca, le cassette della
  dispensa, la pentola sui fuochi, il PC e le cose sulle scrivanie, il fornelletto della cella, gli attrezzi sul banco
  dell'officina, i vassoi posati in mensa, un oggetto preso in mano e rimesso giù, uno scaffale nascosto, l'opzione),
  `test/stile/prova_stile.tscn`, `test/rifinitura/prova_opzioni.tscn`.
- **Opzioni** (`Stile.opzioni()`, `src/stile/opzioni.gd`, salvate in `user://opzioni.cfg`, applicate all'avvio):
  qualità Alta/Media/Bassa, scala 3D, occlusione ambientale sì/no (`occlusione_ambientale`, predefinita sì: le ombre
  di contatto qui sotto, uguali in ogni qualità), occlusione, schermo intero, sincronia verticale, zoom iniziale
  della vista isometrica (`zoom`, 6–30 m, predefinito 12; prende il posto della sensibilità del mouse), minimappa
  sì/no (`minimappa`, predefinita sì), contatore dei fotogrammi (F2, azione `contatore_fps`), lo stile (`stile`
  plastica/fumetto/cartone; `linee` e `linee_tremano` solo per il fumetto: vedi «Lo stile plastica lucida» e «Lo stile
  fumetto»). Il file ha una versione (`Opzioni.VERSIONE`): cambiando un predefinito, `_aggiorna` porta avanti una volta
  sola i file di prima. Il pannello è
  `src/ui/menu/pannello_opzioni.gd`, nei due menu.
  Il gioco usa il renderer **Compatibility** (OpenGL; `rendering/renderer/rendering_method` in `project.godot`): è
  quello con cui sono fatte tutte le foto, e in Forward+ su Vulkan il driver di una Radeon integrata (Vulkan 1.2.196,
  Windows) rifiuta di creare altri buffer mentre si caricano gli arredi (`VK_ERROR_TOO_MANY_OBJECTS`: troppe mesh
  distinte, ognuna con i suoi buffer) e il gioco va in crash. Per provare Forward+: `--rendering-method forward_plus`.
  Nel renderer Compatibility l'FXAA non c'è: la qualità Media lì prende l'MSAA 2× (`MSAA_INVECE_DI_FXAA`), negli altri
  renderer resta l'FXAA.
- **Soffitti**: nella vista isometrica non ci sono più (il taglio toglie tutto quello che sta sopra
  `Mondo.TAGLIO_ISOMETRICA`: solai, controsoffitti, condotti, ventole, plafoniere; le lampade accese restano luci). La
  prova `test/isometrica/prova_isometrica.tscn` (sezione 6) guarda in cinque posti che ogni mesh disegnata che sale
  sopra il taglio abbia materiali che si tagliano. La vecchia prova della telecamera contro i soffitti
  (`prova_telecamera_soffitti`, `foto_soffitti`) non c'è più.
- **Nomi dei compagni** (`src/ui/schermate/nomi.gd`, disegnati sopra la scena, quindi fuori dagli strati dei piani):
  un compagno su un piano sopra quello guardato non ha il nome (quel piano non si disegna); su un piano sotto ce l'ha
  solo se fra la vista e lui non c'è niente sullo strato della vista (dal vuoto della sala comune sì, attraverso un
  solaio no); sullo stesso piano dietro un muro il nome resta, sbiadito. Il raggio parte da
  `TelecameraGiocatore.occhio_verso` (il punto della retta di vista alla quota del taglio: sopra non c'è niente che si
  veda), «davanti alla telecamera» è `inquadra` e la grandezza va con lo zoom (`vicinanza`). La regola è
  `si_vede(g, cam)`; prova: `test/rifinitura/prova_nomi.tscn`.
- **Fumetti** sopra la testa delle persone (`src/ui/schermate/fumetti.gd`, accanto ai nomi): i nodi del gruppo
  «scena_fumetti» che `Gioco.scena` attacca ai corpi di Popolazione (la frase nella meta «testo») diventano un riquadro
  di carta con la punta verso la testa, di misura fissa sullo schermo (14–17 px, righe di 250 px al massimo, a capo
  in righe uguali). Si vede se la telecamera disegna il corpo di chi parla (il suo strato del piano), sbiadito se c'è
  un muro in mezzo. Non copre i nomi: fra qualche decina di posti vicini a quello giusto (sopra la testa) prende il
  più vicino che non tocca i rettangoli dei nomi (`Nomi.rettangoli(cam)`) né i fumetti già messi; la punta, se deve
  passare sotto un nome, ci passa sotto (i fumetti si disegnano prima dei nomi). Prova: `prova_nomi.tscn`; foto:
  `foto_scena.tscn -- --solo rimprovero`.
- **Minimappa** (`src/ui/hud/minimappa.gd`, `Gioco.interfaccia.minimappa`): in basso a destra, il pezzo del piano in
  cui sono (`Giocatore.piano()`, come la mappa) per 18 m attorno al mio personaggio, col nord in alto come la mappa
  (`M`). Il foglio è `src/ui/mappa/pianta.gd`, lo stesso della mappa (stanze colorate per classe, muri, aperture,
  nomi), con `con_personaggi = false`, disegnato in una texture (un `SubViewport` solo 2D in `UPDATE_ONCE`, ai pixel
  veri dello schermo e mostrato senza filtro, così le scritte restano nitide a ogni risoluzione) una volta per piano, e
  di nuovo per Tab, per `Gioco.zone.classi_cambiate` o se cambia la finestra; poi la texture si sposta soltanto sotto
  un riquadro che la ritaglia (una chiamata di disegno). Sopra, 30 volte al secondo e solo se è cambiato qualcosa, i
  segnalini (`pianta.gd` → `segnalino()`, `verso()`, gli stessi della mappa): io al centro con la freccia e il cono di
  dove guardo (il davanti del corpo, `Giocatore.direzione_sguardo`); gli altri giocatori col loro colore, attenuati
  e con una freccetta su/giù se sono su un altro piano, sul bordo nella loro direzione se sono lontani. Come la mappa: niente agenti, detenuti,
  telecamere, né chi è già fuori sulla strada. È uno strato suo (51: sopra nomi e indicatore, sotto le pagine) creato
  dal HUD; si nasconde con mappa, taccuino, riquadri di lettura e scelta, menu di pausa, schermate della giornata e
  con l'opzione spenta, e sale quando c'è il contatore dei fotogrammi. Prove: `test/rifinitura/prova_minimappa.tscn`,
  `bash test/rifinitura/prova_minimappa_rete.sh` (chi ospita e chi entra); foto: `strumenti/foto.sh
  res://test/rifinitura/foto_minimappa.tscn` e il copione `test/rifinitura/copioni/foto_minimappa.gd` (dal menu, come
  un giocatore).
- **Porta della gabbia degli attrezzi** (`pt:91`): non ha un modello suo, anima `D3_Porta` della gabbia (arredo
  `officina_gabbia`); si apre come le altre, con `Rete.imposta_stato("porta/pt:91", true)`.
- **`Giocatore.applica_stato_rete`** sul proprio personaggio vale solo per 3 s dopo averne preso il controllo (chi entra
  a partita iniziata riparte da dov'è il personaggio sul server); dopo si ignora come prima.
- **Chiusura della finestra**: `Rete` tiene `auto_accept_quit` spento; chi ospita saluta i client e poi esce.

## Superfici che si contendono i pixel

Due superfici opache di colore diverso quasi sullo stesso piano si alternano sullo schermo a righe e a macchie che
cambiano a ogni movimento della telecamera (z-fighting). Il caso segnalato (Windows, Radeon integrata, renderer
Compatibility) era la fascia alta e stretta a righe accanto all'anta aperta di una cella: la faccia della mazzetta del
muro e quella dello stipite del telaio A3 stavano sullo stesso piano, tutte e due verso il vano.

- **Quanto vicine.** Con la telecamera prospettica di prima (terza persona: depth buffer a 24 bit, near 0,05 m, far
  300 m) a distanza d il passo era d² / (0,05 · 2²⁴) ≈ 1,2 µm · d², e due superfici a s l'una dall'altra, guardate di
  fronte, restavano pulite fin dove quattro passi arrivano a s: 14,5 m per 1 mm, 20,5 m per 2 mm, 32 m per 5 mm. La
  vista isometrica è ortografica, da −60 a +60 m attorno al fuoco: la profondità è lineare e il passo è lo stesso
  dappertutto, 120 m / 2²⁴ ≈ 7 µm, quindi bastano pochi centesimi di millimetro (di sbieco un po' di più). Le prove e
  le foto con le telecamere prospettiche (`complanari.gd`, `misura_viste` senza `--isometrica`) restano. Il rimedio è
  geometrico: due facce di colore diverso con la stessa normale non stanno mai
  a meno di qualche millimetro, oppure una finisce dentro un solido e non si vede.
- **Le regole nell'edificio.**
  - Porte con modello (`Muri.RISVOLTO`, 5 mm): il telaio si stringe di 2 × RISVOLTO, così gli stipiti stanno davanti
    alle mazzette del muro e non sul loro piano, e il muro disegnato sopra il vano parte RISVOLTO sopra la testa del
    telaio; la collisione resta quella del vano. Il telaio del cancello A4 sta `Muri.SPOSTA_CANCELLO` (1 cm) fuori dal
    filo del muro (più quanto serve oltre `FILO_ANTA_CANCELLO` nei muri spessi: con 5 mm la cornice dall'altra parte e la
    costa di gomma dell'anta restavano a 1 mm da un muro), e le ante scorrevoli di A4 e A22 hanno corse che non le
    posano sul muro accanto.
  - Finiture dei pavimenti tutte `Solai.ALZA_FINITURE` (5 mm) sopra la lastra, senza sovrapporsi (`Solai.finiture`).
  - Buchi dei solai foderati da un modello (botole A18 e A28, vasca G8): `ctx.fori_visti` buca solo il solaio
    disegnato, fino alla faccia esterna del modello (`Via1.cornice_botola`, 1,07 m); collisione e occlusori restano sul
    foro vero. I pozzi del tombino e della botola est non arrivano alla faccia di sotto del solaio.
  - La bocca dello scivolo A21 sta `Via1.RISVOLTO_BOCCA` fuori dal muro, e il vano disegnato è `VANO_BOCCA` più largo
    (dentro manicotto e cornice).
  - Arredi davanti a un muro: almeno 5 mm (la gabbia D3 dell'officina sta 9 mm fuori, la sagoma D11 2 mm davanti al
    pannello verde).
  - Altri pezzi contro la struttura: la soglia del portone A12 sporge 5 mm dalla faccia del muro; la dorsale del
    ballatoio sta a x = 4,32 e comincia a y = 13,055 (a 4,33 e 13,05 il suo fianco e il primo collare cadevano sulle
    facce del motore del cancello A4); i cartelli d'uscita sopra le porte d'emergenza (scala S3, corridoio degli uffici)
    stanno accanto alla lampada I3 e non dentro (il dietro delle due piastre era sullo stesso piano).
- **Le regole nei modelli** (`asset/blender/*.py`): un decoro (schermo, figura, etichetta, targa) sta almeno 2,4 mm
  davanti a quello che ha sotto, cioè 2 mm dopo la scala `C.K` (0,845): il televisore B15 a strati di 3 mm, i cartelli
  I5, gli schermi F2, F10, E2 ed E5, gli specchi B11 e F12, la coperta B1; sui vetri inclinati di E2 ed E5 le fasce si
  posano con `sul_vetro`, 2,4 mm fuori dal vetro lungo la sua normale. Più vicini restano solo i decori degli oggetti
  che si tengono in mano e le etichette di pochi centimetri, che si guardano da vicino. Un pezzo
  dentro un altro non ne condivide le facce di sotto o di dietro (il piano dei tavoli C1, F6, F16 finisce 2 mm sopra
  il fondo del bordo; lo zoccolo di D6, il pannello di D3, la soglia di A22 2 mm dentro); un foro in un pannello è
  qualche millimetro più largo del telaio che ci va dentro, e il telaio non arriva alla faccia di dietro del pannello
  (cella frigorifera C5: 2 mm prima); un velo trasparente (l'acqua della
  canalina A23 e del secchio B12) non sta a filo di un fondo, e un vetro entra nel telaio invece di posarsi sulle sue
  facce (le vetrate delle altane H4 entrano 1 cm in davanzale, architrave e montanti; i fermavetri e il passavoce di
  A10 3 mm; lo spioncino di H4 2,4 mm nella porta). Un pezzo annegato in un altro (la cassa di un cassetto nel
  frontale, una staffa nel fianco, un piede nel pavimento) ci entra di 2-3 mm invece di toccarlo sullo stesso piano,
  anche quando il controllo dei sepolti lo riconosce: quel controllo dipende dai casi vicini. Una regola generica non
  c'è: un intarsio a filo e un pezzo annegato hanno la stessa geometria, e si corregge a mano nel sorgente del modello.
- **Lo strumento** (`test/rifinitura/complanari.gd`, solo per le prove): raccoglie i triangoli opachi con il loro
  colore (dal materiale o dai vertici delle superfici unite; niente ombre di contatto né evidenziatura, che non
  scrivono la profondità; quelli che si vedono dalle due parti contano anche girati), li ordina per piano, trova le
  coppie che si sovrappongono (zona in comune con Sutherland–Hodgman) entro la soglia e le raccoglie in casi (stesse
  due sorgenti, stessi colori, stesso piano, entro 40 cm). Due veli trasparenti (che non scrivono la profondità: vetri,
  acqua, pellicole) non si contendono i pixel, si mescolano: la coppia non conta; un velo contro un opaco sì. Un caso
  dentro un solido non si vede: da alcuni punti del caso partono cinque raggi della fisica (lunghi 1,5 m), e se ne esce
  al più uno (quello che corre per il lungo dentro un muro alto 3,5 m non trova niente) e la maggioranza colpisce una
  faccia da dietro, una faccia a meno di 1 cm (il fondo di un piedino sul pavimento) o una faccia con una gemella
  girata nello stesso punto (un pezzo che ne tocca un altro), il caso è sepolto. Il controllo carica solo le celle
  della fisica (0,5 m) attorno ai punti dei casi: correggere un caso cambia le celle caricate, e un caso vicino che prima
  risultava sepolto può non esserlo più (e viceversa).
- **La prova** `test/rifinitura/prova_complanari.tscn`: costruisce edificio e arredi e guarda il mondo intero in tre
  passate (tutto fermo con le porte chiuse; porte e cancelli a metà e aperti; ante, sportelli e cassetti degli arredi
  aperti), con i casi per luogo, piano e sorgente; con `-- --modelli [A3,B2,…]` ogni modello da solo, posato su un
  pavimento. Un caso si vede se i colori differiscono di almeno 12 su un canale, la zona in comune supera 6 × 6 mm e
  le facce stanno a meno di 1 mm (`SOGLIA_SEMPRE`), o a meno di 2 mm se la zona supera 10 × 10 cm e non è orizzontale
  (`SOGLIA_GRANDI`). Fallisce se c'è un caso di un tipo (le due sorgenti con i loro colori) che non sta in
  `test/rifinitura/complanari_ammessi.json` («tipi» → gruppo, «motivi» gruppo → perché resta, «regole» le ragioni
  comuni): un tipo nuovo, anche in un modello già nell'elenco, la fa fallire; alla fine elenca i tipi ammessi che non
  ha più trovato (corretti, da togliere). `--tutti` elenca anche quelli scartati e quelli ammessi, con il perché,
  `--dove x,y,piano` solo quelli vicini a un punto. Ci mette 10-15 minuti. `--vicino x,y,z[,r]` non è una prova: in
  pochi secondi guarda solo i triangoli entro r m (0,5 se manca) da un punto del mondo, e dice per ogni caso la
  normale e perché si vede o no (anche quelli ammessi); serve mentre si corregge un caso.
- **Il controllo a immagine** `strumenti/foto.sh res://test/rifinitura/foto_complanari.tscn -- --prefisso dopo_
  [--qualita media] [--porte chiuse|meta|aperte] [--vista nome]`: la partita vera, ferma (simulazione, interazioni ed
  evidenziatura spente), in undici viste (fra cui `come_utente`, la stessa inquadratura della foto del giocatore) più
  tre ravvicinate da guardare con `--porte chiuse` (il regolamento della sala comune e il cartello dei lavoranti del
  sotterraneo col teleobiettivo da otto metri, i vetri dello sportello della portineria A30 dal corridoio); per
  ogni vista una foto e dodici fotogrammi con la telecamera che avanza di 0,1 mm. Gli spigoli si spostano di frazioni
  di pixel, due superfici che si contendono i pixel cambiano colore a caso: i pixel che cambiano almeno quattro volte,
  con almeno due vicini che fanno lo stesso, sono «sfarfallanti» (conteggio e mappa `_mappa.png` in magenta).
- **Quello che resta** sta in `complanari_ammessi.json`, tipo per tipo con il perché: 952 casi di 236 tipi (l'elenco
  ne ha 249: 13 la prova li trova sepolti, ma non sono stati corretti e restano, vedi la regola «Sepolti per caso»), in
  66 gruppi. I casi erano 619 prima della vista isometrica: da allora un caso che si ripete conta una volta per piano
  (vedi sotto, *La prova*), e la prova vede anche quello che il taglio scopre. Fra porte e muri e fra un oggetto e
  l'altro non resta niente. Gli altri sono:
  - decori a 0,25–1,98 mm da quello che hanno sotto: oggetti piccoli e etichette di pochi centimetri (badge F11, latte
    e pacchi di E9 ed E11, oggetti della scrivania F9…), che si guardano da vicino; di fronte puliti fino a 7–19 m;
  - pezzi a filo dentro un modello: piccoli (pochi cm²) o sotto, dietro e dentro qualcosa che non si guarda (fondi,
    piedi, schienali, cassetti chiusi); sopra i 100 cm² solo il gruppo elettrogeno G7, l'armadio E6 e l'isola di
    cottura C3, con il motivo scritto; nella vista isometrica sfarfallano l'isola C3, i cancelli A4 e il banco D1
    (una cinquantina, una decina e una ventina di pixel), da correggere nei sorgenti Blender;
  - le teste delle porte a metà A7 e A6, guardate quasi di taglio mentre la porta gira (vedi sotto);
  - veli trasparenti a filo di un opaco (pellicola dei pallet C8, tasche dei badge F11, vetri blindati nei telai delle
    altane H4 e della bussola…): va e viene solo la tinta;
  - modelli fusi nella struttura: fondo e teste dei moduli del muro di cinta A24 (sul muro dell'Ala B),
    pezzi a filo dell'intonaco sopra l'atrio e la portineria, ferri, cartelli e scale a filo della parete nei pozzi
    della via 1 (A20) e nel locale del gruppo elettrogeno, sbarre delle inferriate piantate nei davanzali, piedi delle
    altane.

  Con `--modelli`, misurato prima del secondo giro di correzioni, restavano 457 casi in 56 modelli oltre ai tipi già
  ammessi nel mondo (quella prova non ha un elenco suo e non passa): soprattutto gli oggetti che si tengono in mano
  (L*, 183 casi: etichette a 0,4–0,8 mm su oggetti di pochi centimetri, lasciate così), i vetri a filo dei telai di
  H4 e A10 (poi incassati) e pezzi che il gioco non usa (la cabina A22: il montacarichi ha la sua piattaforma). Il controllo a immagine, sulle undici viste, è passato da 78 601 pixel
  sfarfallanti a circa 430 con la qualità alta e da 83 646 a circa 520 con la media (quelli che restano sono spigoli
  sottili, a puntini, di grate, telai e cartelli, che con l'antialiasing si spostano di un pixel, e l'aliasing delle
  ringhiere lontane; la vista `lontano` in qualità media ogni tanto ne conta mille in più, da una ripetizione
  all'altra). Le tre viste ravvicinate a porte chiuse: il regolamento 6 con la qualità alta e 15 con la media (erano 7
  e 35), i vetri della portineria 0 e 35 (come prima), il cartello dei lavoranti 0 e 3.
- **Nella vista isometrica.** La profondità ha lo stesso passo dappertutto (7 µm), e il taglio apre i pezzi: si vedono
  le loro teste (la SEZIONE, vedi «La vista isometrica»), cioè le facce di dietro, che con la terza persona non si
  disegnavano.
  - *Che cosa sfarfallava* (misurato con `foto_sfarfallio`, sotto): a zoom 12 nella prima vista 78 433 pixel
    sfarfallanti lungo l'asse della vista in 38 zone (fino a 5 700 per zona; 90 294 con gli spostamenti di lato), lo
    stesso nelle altre tre viste e a zoom 6 e 30 (81 152 in nove zone), col velo e senza, con le tre qualità. Dei
    gruppi più grandi, 100 su 104 erano la testa di un pezzo tagliato contro la faccia davanti di un pezzo che tocca:
    dove un muro continua in quello accanto (le scatole dei muri fusi), i decori appesi ai muri, i vestiti dentro
    l'armadietto B2 (i due quadrati in ogni cella), lo specchio B11, la cella frigorifera C5, il furgone C7, il quadro
    C9, il cartello dell'estintore I4, le scrivanie F10, il forno C3. La faccia di dietro di uno sta sul piano della
    faccia davanti dell'altro, girata verso di lei: entro 0,03 mm (la compressione dei vertici dei `.glb`, 16 bit
    sulla scatola del modello), cioè entro quattro passi della profondità. E due del taglio: le facce orizzontali
    proprio alla quota (il piano di una macchina del primo piano: 140 pixel nel tetto basso), tagliate a macchie dal
    rumore della quota ricostruita nel fragment, e il muro dietro la rampa della scala S4 (3 600 pixel), sul bordo
    di un texel di `taglio_mappa`, che leggeva ora un texel ora l'altro (vedi «Il taglio», `TAGLIO_FILO` e
    `TAGLIO_BORDO`).
  - *Il rimedio* è `TESTA_AVANTI` (0,1 mm verso la telecamera, lungo l'asse della vista, nel vertex shader): lungo il
    raggio la faccia che tocca sta s / c davanti alla testa (s lungo la normale, c il coseno fra raggio e normale, 0,45
    per una faccia verticale e 0,77 per una orizzontale nelle quattro viste), e la testa vince se s / c < 0,1 mm, cioè
    fino a s = 0,045 mm (0,077 orizzontale). Le facce che toccano davvero stanno entro 0,03 mm: la testa vince con un
    margine da 5 a 14 passi. Le facce vere davanti a una testa stanno da 0,1 mm in su, e restano davanti con almeno 17
    passi (4 se orizzontali). Fra 0,03 e 0,1 mm la prova ne trova 49 a porte chiuse, e nessuna è contesa. Così la testa
    scura resta dov'è, e dove non tocca niente non cambia un pixel. Spostare la profondità nel fragment (`DEPTH`)
    spegnerebbe il test di profondità anticipato di tutti i pezzi tagliati; `DEPTH` non si scrive. Il costo
    (`misura_viste --isometrica --ferma`, 28 punti di vista, le due copie, senza e con, lanciate insieme sulla stessa
    macchina): chiamate di disegno e primitive uguali (a zoom 12 in media 415 e 619 000, al massimo 889; a zoom 30
    1078 e 1 100 000, al massimo 1856), i ms del disegno via software uguali entro il rumore (−1,6 % a zoom 12, −1,1 %
    a zoom 30; da una vista all'altra fra −47 % e +43 %, con la macchina condivisa). Nello shader: nel vertex, per le
    facce di dietro, un'inversa 3 × 3 della matrice del modello; nel fragment una seconda lettura di `taglio_mappa`
    solo dove la prima cade nelle trombe delle scale. Il test di profondità anticipato resta quello di prima (il
    `discard` del taglio c'era già).
  - *Dopo* (`TESTA_AVANTI`, `TAGLIO_FILO`, `TAGLIO_BORDO`): nella prima vista a zoom 12, nelle stesse 38 zone, da
    78 433 a 325 pixel sfarfallanti lungo l'asse (da 90 294 a 9 479 con gli spostamenti di lato: quasi tutti spigoli
    di un pixel, che si spostano con la telecamera come in ogni fotogramma, e le ringhiere lontane dei tetti); nelle
    altre tre viste e a zoom 6 e 30 da 81 152 a 660; senza velo, in quattro zone, da 13 504 a 116; con la qualità media
    da 12 073 a 71, con la bassa da 11 749 a 83. Lungo l'asse restano: l'isola C3 (55 pixel), colonne di un pixel
    lungo spigoli verticali (ringhiere dei ballatoi, letti, cancelli: in ortografica lo spigolo cade proprio a metà di
    un pixel e l'arrotondamento lo sposta di qua o di là; c'erano anche prima), il banco D1 e il tappeto D5 (pochi
    pixel a zoom 12; il banco una ventina a zoom 6), la giunta fra due blocchi dello stesso intonaco nel corridoio
    dell'Ala B (26 pixel nella terza vista) e, mentre girano, le porte a metà A7 e A6.
  - *Esclusi misurando*: il velo (senza velo prima sfarfallava lo stesso, e dopo non sfarfalla); la qualità (MSAA 4×,
    2× e niente, scala 3D 1, 0,85 e 0,7, LOD: le stesse cifre prima e dopo con le tre); LOD e occlusione (senza, a zoom
    30, 10, 0 e 0 pixel in tre zone, come con; la scala S4 senza LOD e occlusione 0, come con); lo stencil della
    sagoma dietro i muri (1, 9 e 25 pixel con le tre qualità, sparsi, non una fascia); le luci (le 24 più vicine,
    `Edificio._aggiorna_luci`: spente e riaccese in un altro ordine, al più 12 pixel diversi in dieci viste; più di
    otto luci per mesh, oltre il limite del renderer, non cambiano niente da un fotogramma all'altro). Le ombre del
    sole con il renderer Compatibility non ci sono (`Stile`: `shadow_enabled = not compatibility() …`), la nebbia
    non c'è. Le
    distanze di disegno degli arredi (`visibility_range`, senza dissolvenza) fanno sparire un oggetto quando il
    personaggio si allontana, non da un fotogramma all'altro. Quello che il taglio scopre dentro un pezzo (lo scudo di
    P5, il distributore E8, i cassetti del banco del prestito E3) misurato da vicino nelle quattro viste: non
    sfarfalla.
  - *Lo strumento*: `test/isometrica/foto_sfarfallio.tscn` (`strumenti/foto.sh … -- --viste 0@12 --solo cella,mensa
    --superfici`), la partita vera con la telecamera del giocatore, ferma; per ogni posto e vista dodici fotogrammi
    con la telecamera spostata lungo l'asse della vista (sullo schermo non si muove niente: cambia solo la profondità)
    e dodici con spostamenti anche di lato di frazioni di pixel. Conta e mappa (`foto/sfarf_*_mappa.png`, in magenta)
    i pixel che cambiano a caso; con `--superfici` dice quali superfici stanno lungo il raggio di ogni gruppo e a che
    distanza (`testa` è una faccia di dietro della SEZIONE). Opzioni: `--velo si|no`, `--qualita`, `--senza-lod`,
    `--senza-occlusione`, `--porte`, `--mappe`, `--punti nome:piano:x:y,…` (al posto delle zone, punti qualsiasi: per
    guardare un caso della prova).
  - *La prova*: `prova_complanari` guarda anche le coppie testa/faccia (`Complanari.testa`, le facce di dietro dei
    materiali SEZIONE, contate dalle due parti) come le vede la vista isometrica: una testa è contesa se per una fascia
    larga almeno 3 mm della zona in comune s / c resta entro 0,02 mm da `TESTA_AVANTI` (che la prova legge dallo
    shader) in uno dei quattro quarti; non contano quelle sopra la quota del taglio e quelle del colore della testa.
    Alla fine il riassunto delle teste per fascia di scarto. Poi quello che il taglio scopre: un caso sepolto più
    vicino di 0,03 mm (`soglia_iso`) da cui tre raggi paralleli verso una telecamera isometrica arrivano alla quota del
    taglio senza trovare una faccia che si disegna si vede (`scoperto`; i corpi della fisica per questi raggi si
    caricano a parte, così il controllo dei sepolti resta quello di prima). Tre raggi a 1,5 mm l'uno dall'altro,
    perché uno solo passa dalle fessure fra due triangoli; una faccia di dietro che ha una gemella girata nello stesso
    punto, cioè la faccia davanti di un altro pezzo, ferma il raggio come lei; e un caso su cui sta una testa, sullo
    stesso piano e girata come lui, non si vede (vince la testa: il quadro delle chiavi B7 appeso al muro tagliato, il
    portone A12 nel suo muro). E le facce orizzontali a filo della soglia di un taglio, `TAGLIO_FILO` sotto la quota
    (entro 10 µm la prova fallisce, entro 50 µm le elenca, con il verso e dove stanno; anche `--vicino`), e che
    `TAGLIO_FILO` sia lo stesso nello shader e in `Stile`. Nell'elenco un caso uguale a un altro (stesse sorgenti,
    stessa cella di 30 cm) non si ripete solo se sta anche sullo stesso piano: il fondo e il dietro della piastra
    dell'isola C3 sono due casi, e quello che si vede non resta nascosto dietro l'altro.

## Gli oggetti in mano agli NPC

Le persone della simulazione hanno in mano (o davanti, sul banco) quello che serve per quello che stanno facendo. In
mensa chi è in testa alla fila prende il vassoio pieno dal banco con un gesto, lo porta a due mani al suo posto, mangia
(il piatto si svuota in quattro livelli: pieno, a metà, quasi finito, vuoto), riporta il vassoio vuoto al portavassoi
ed esce a mani vuote; colazione e pranzo hanno vassoi diversi (a cena quello del pranzo). I cuochi riempiono i piatti
dalla pentola e li posano sul banco, i lavapiatti portano pile di piatti sporchi, pentole e il carrello dei vassoi; e
così scaricatori, addetti alle pulizie e alla lavanderia, bibliotecario, spesino, officina, chi va alle docce o legge
in biblioteca, il portiere che pranza in ristoro. In mensa e in cucina si vedono anche le scorte: i vassoi pronti sul
banco, le pile dei piatti puliti che calano e crescono, i vassoi sporchi sul portavassoi e accanto al lavaggio.

È **solo grafica**: la simulazione non cambia comportamento (stessi percorsi, stessi tempi: `test/sim/prova_giornata.gd`
e `node strumenti/routine/prova.js` danno gli stessi risultati), gli oggetti non hanno corpi fisici né ostacoli nelle
griglie, lo sguardo degli NPC non li vede. La via 1 non cambia: il tofu del portiere resta quello di `via1.gd`, e
nel ristoro il portiere ha davanti solo il suo coperto (piatto, posate, bicchiere).

### Chi decide che cosa (server) e il contratto

`SimOggetti` (`src/sim/oggetti_in_mano.gd`) legge, senza cambiarlo, il comportamento in corso di una persona e ne fa un
**allestimento** (una chiave di «allestimenti» in `dati/oggetti_in_mano.json`, o "") e uno **stato** 0–255. Lo chiama
`Sim._stato_persona` nel thread della simulazione, a ogni fotografia, solo per chi è visibile. Dall'alto della pila
dei comportamenti:

- `EseguiPasso` (un passo di mansione o di tempo libero): la regola del suo testo «fai» (`passi`): `va` mentre ci va (e
  aspetta), `fa` mentre lo fa (`pc ≥ 13`). `Percorri` (i passi che si fanno camminando, come il mocio) e le `Soste` del
  portiere (`pc` 2 e 3) valgono come «fa». Un passo **senza regola non mostra niente**: il carico di un'attività
  interrotta (l'asciugamano di una doccia lasciata a metà) non resta in mano mentre si gioca a carte.
- `Pasto` (in mensa), dal suo `pc` mentre il figlio gira: 1–2 a mani vuote (va in mensa, fila); 4 `prende_vassoio` (il
  gesto al banco, l'attesa di 0,8 s); 5 `vassoio_<pasto>` (lo porta al posto); 7 `mangia_<pasto>` (seduto, sul tavolo
  davanti a sé); 8 `vassoio_<pasto>` vuoto (stato 255, lo riporta); 9 `vassoio_<pasto>_al_carrello` (lo infila nel
  portavassoi); da 10 in poi niente. `{pasto}` vale `colazione` o `pranzo` (la cena come il pranzo).
- altrimenti il carico (`a.carry`) con la tabella `porta` (prima «mansione/carico», poi «carico»).

Lo stato è quanto è andata avanti l'attesa (`Aspetta`) che il passo sta facendo: il pasto mangiato, il pezzo lavorato.
La prima volta che la si vede si segna quanto doveva durare (meta `t0` sull'attesa) e da lì **cresce soltanto**.

Per persona (`Sim.persone`, server e client) ci sono due campi in più, e Sim dà le scorte che si vedono:

```gdscript
oggetto: String         # "" oppure l'allestimento (chiave di «allestimenti» in dati/oggetti_in_mano.json)
oggetto_stato: int      # 0–255
func scorte_viste() -> Dictionary   # { pasto: 0–3, banco, piattiPuliti, carrello, sporchi } (0–255 ciascuna)
```

`SimOggetti.scorte(M)` mette nella fotografia le scorte del motore che si vedono (`SimOggetti.SCORTE`, in
quest'ordine; `pasto`: 0 nessuno, 1 colazione, 2 pranzo, 3 cena); `Sim.scorte_viste()` le dà sul server
dall'ultima pubblicazione e sul client dall'ultima istantanea.

### In rete

L'istantanea è alla **versione 2** (`SimIstantanea.VERSIONE`): dopo l'intestazione (25 byte) un byte per scorta (5),
poi per persona i 9 byte di prima (12 sulle scale) e, se ha qualcosa (bit 6 delle bandierine), **2 byte**:
l'allestimento come indice in `SimOggetti.elenco()` (le chiavi in ordine: server e client leggono lo stesso file,
quindi contano allo stesso modo) e lo stato. Un'istantanea di un'altra versione si scarta. Il peso è in
«Prestazioni», qui sotto.

### Quello che si vede (ogni computer)

`Popolazione` (`src/sim/popolazione.gd`) mette `oggetto` e `oggetto_stato` nei suoi campioni (interpolati con il resto)
e, per ogni corpo che disegna, chiede a `VistaInMano` (`src/sim/vista_in_mano.gd`) la posa e poi i pezzi:

- `posa()`: un allestimento può cambiare la posa della simulazione, da fermi (`posa`) e camminando (`posa_cammina`):
  chi mangia resta `mangia_seduto` anche quando la simulazione gli dà un'andatura, chi spinge un carrello sta in
  `spingi_fermo`, chi legge o registra i prestiti in `scrivi_seduto`;
- `aggiorna()`: ogni pezzo è un nodo di un modello (`L24-oggetti-lavoro` se non è detto altro), copiato da un
  prototipo preso una volta con `Stile.modello` (le copie condividono mesh e materiali) e riusato quando si posa:
  niente `load()` né nodi nuovi a ogni fotogramma;
- `dove`: **braccia** (davanti al petto, le due mani sui fianchi), **mano** (in `Personaggio.mano()`), **corpo**
  (attaccato al corpo: il listello in spalla, il sacco sulla schiena, il mocio), **spinta** (a terra davanti: il
  carrello, il secchio), **appoggio** (sul piano davanti: il vassoio sul tavolo, il tagliere sull'isola; la quota si
  cerca sugli arredi con `Arredi.quota_appoggio`, una volta per posto); `su`: sopra un altro pezzo (le casse sul
  carrello); `livelli`: i nodi da mostrare secondo lo stato (il vassoio pieno, a metà, quasi finito, vuoto);
- le **prese delle mani**: `Personaggio.imposta_prese(destra, sinistra)` → `src/personaggi/mani.gd` piega le braccia
  (cinematica inversa a due ossa) perché i pugni vadano sui manici, in qualunque posa;
- `gesto`: un'azione di `Personaggio.AZIONI` (`interagisci`) quando l'allestimento comincia (prendere il vassoio,
  rimettere un libro), `gesto_ogni` per ripeterla; `oscilla`: il mocio che va avanti e indietro;
- niente ombre, nessun `CollisionObject3D`, lo strato di resa del corpo (`Visibilita`: spariscono con lui); oltre una
  distanza che dipende dalla grandezza (`DISTANZE`) non si disegnano.

Nessuna animazione nuova: le pose sono quelle che c'erano (`porta_in_braccio`, `mangia_seduto`, `scrivi_seduto`,
`spingi_fermo`, `lavora_in_piedi`, `interagisci`); le braccia le mettono a posto le prese.

**Sulle figurine** le braccia sono corte (la mano arriva a 0,38 m dalla spalla nel mondo, uguale per tutti) e le pance
diverse. Le posizioni «braccia», «corpo» e «spinta» del JSON sono nelle misure del corpo di riferimento
(`Personaggio.ASPETTO_RIFERIMENTO`, 1,60 m nel modello, spalle a 0,907, pancia a 0,201) e `VistaInMano` le porta su
ogni corpo con `Personaggio.dal_riferimento()`: le quote seguono le spalle, quello che sta davanti segue la pancia. In
braccio l'oggetto sta col bordo vicino a `pancia + 0,025 + avanti` e le mani ai suoi fianchi all'altezza `alto` (0,74
del riferimento se non è detto); le varianti «avanti» e «al carrello» lo alzano (`alto` 0,79–0,84) invece di
allungare le braccia. Scopa e mocio stanno di traverso davanti al corpo, con la mano sinistra in cima al manico; il
sacco sta sulla schiena con la mano dietro la spalla; il secchio col mocio si porta con la destra, camminando.

La prova (`prova_oggetti.gd`, punto 4, anche da solo con `-- --corpo`) mette ogni allestimento «braccia», «corpo» e
«spinta» su tutti i 48 aspetti, nelle pose in cui lo si porta, e controlla sui vertici veri del modello (che seguono le
ossa) che nessun pezzo entri nella testa (un ellissoide preso dai vertici sopra il mento) o nel busto (quattro fasce
ellittiche dal bacino alle spalle, 1,5 cm di tolleranza) e che i pugni arrivino alle prese (entro 3 cm). Foto da vicino
su tre corpi (il più basso e largo, il riferimento, il più alto e stretto): `strumenti/foto.sh -s
res://test/oggetti_in_mano/foto_addosso.gd [-- --solo cassa,mocio --fermi]`.

`VistaScorte` (`src/sim/vista_scorte.gd`, figlio di Popolazione) disegna le scorte: un `MultiMeshInstance3D` per
gruppo (una chiamata di disegno) con tutte le copie già al loro posto; cambiare un numero cambia solo
`visible_instance_count`. Ogni gruppo ha una scatola fissa (`custom_aabb`), così l'occlusione non lo perde quando le
copie visibili sono poche. Banco: fino a 5 vassoi del pasto in corso o, a pasto finito, dell'ultimo pasto cominciato
(`VistaScorte.ultimo_pasto`, la stessa regola della lavagna del menù: dipende solo dalle scorte e dall'ora, che
arrivano a tutti, anche a chi entra tardi; i vassoi del portavassoi seguono lo stesso tipo); piatti puliti: due pile da 24 (fino a 48);
portavassoi: il `C11_Portavassoi` dell'arredo si nasconde e al suo posto c'è `L24_PortavassoiVuoto` con i vassoi
sporchi infilati nelle guide dai due lati aperti (fino a 56); vassoi sporchi accanto al lavaggio: pile da 4 (fino a
6 pile). Le misure sono in `oggetti_in_mano.json`, «scorte».

### In mano ai giocatori

I giocatori tengono gli oggetti come gli NPC, con lo stesso meccanismo: ogni tipo prendibile di `dati/oggetti.json` ha
`in_mano`, per posa del giocatore l'allestimento da mostrare (la chiave vuota in piedi, `accovacciato`, `seduto`, o il
nome di un'animazione, come `strofina`), e `in_mano_stato` il livello dei pezzi a livelli (il vassoio sporco è vuoto).
`VistaOggetti` (`src/gioco/oggetti/vista_oggetti.gd`) lo monta con `VistaInMano.aggiorna()` sul corpo del giocatore a
ogni fotogramma (le prese delle mani comprese) e lo rimonta quando cambiano la posa o l'aspetto; usa la `VistaInMano`
di Popolazione (o una sua, nelle prove senza partita). Tutto viene da quello che ogni computer sa già (dov'è l'oggetto,
animazione e aspetto del giocatore): non c'è niente di nuovo in rete e tutti vedono lo stesso. Il nodo dell'oggetto in
mano (`Giocatore.in_mano`) resta, vuoto: dice di chi è.

Gli allestimenti dei giocatori hanno `"giocatori": true` (27; il vassoio pieno, l'asciugamano e il libro sono quelli
degli NPC). Le cose piccole stanno dritte nel pugno, tenute in alto perché si vedano sotto la mano (bottiglie per il
collo, bicchieri, merendina, cartaccia, lassativo); foto, chiavi, asciugamano, libro e fermaporta pendono dalle dita,
di taglio lungo il fianco; il piede di porco scende in avanti; vassoi, cesta e lenzuola a due mani davanti alla pancia;
estintore e mocio dritti lungo il fianco con la mano sul manico. Accovacciati: le cose a due mani più in basso, quelle
lunghe distese in avanti nella mano (l'estintore sul fianco, il mocio con la testa a terra, il piede di porco); seduti:
a terra accanto, e il vassoio sul tavolo come gli NPC (`mangia_pranzo`, `mangia_colazione`). Le pose `mano` sono
calcolate dagli assi di `mano()` nella posa (pollice, dita, dorso), non a occhio.

La prova (`prova_oggetti.gd`, punto 5, anche con `-- --corpo`) mette ogni tipo prendibile in mano ai 20 aspetti dei
giocatori (i quattro, con ogni abito) in `fermo`, `cammina`, `corri`, `accovacciato`, `accovacciato_cammina` (e
`strofina` per il mocio) e controlla testa, busto e prese come nel punto 4, per ogni pezzo, anche quelli in mano. Foto:
`strumenti/foto.sh res://test/scena/foto_scena.tscn -- --solo mani,grandi`.

### I dati: `dati/oggetti_in_mano.json`

Lo schema completo è nella sua `_nota`. In breve: `modello` (quello predefinito dei pezzi), `allestimenti` (77: pezzi,
pose, gesti), `porta` (carico → allestimento), `passi` (per mansione, «fai» → `{va, fa}`), `pasto` (le fasi del pasto
in mensa), `scorte`. Per dare un oggetto a un lavoro nuovo: un nodo in `asset/blender/l24_oggetti_lavoro.py` (o in un
altro modello), un allestimento e la riga del passo; `test/oggetti_in_mano/prova_oggetti.gd` dice se manca qualcosa
(ogni «fai» delle mansioni deve avere la sua regola).

| Mansione | Passo («fai») | Mentre ci va | Mentre lo fa | Come lo tiene |
|---|---|---|---|---|
| mensa | il pasto (vedi sopra) | — | `prende_vassoio`, `vassoio_<pasto>`, `mangia_<pasto>`, `vassoio_<pasto>_al_carrello` | braccia, appoggio, gesto |
| cuoco | prende un piatto pulito | — | `piatto_pulito` (pila di piatti) | braccia |
| cuoco | lo riempie dalla pentola e lo appoggia sul banco | pila di piatti | `riempie_piatto` (mestolo, pentola, piatto pieno) | mano + appoggio |
| cuoco | prende gli ingredienti in dispensa | — | `cassetta_viveri` | braccia |
| cuoco | taglia e prepara | cassetta | `taglia` (coltello, tagliere, cassetta) | mano + appoggio |
| cuoco | cucina sull'isola | — | `cucina` (mestolo, pentola) | mano + appoggio |
| cuoco | pulisce l'isola | — | `pulisce` (straccio) | mano |
| cuoco, lavapiatti | mangia (in piedi) al tavolo di preparazione | — | `mangia_<pasto>_in_piedi` | appoggio |
| lavapiatti | prende una pila di vassoi sporchi (fino a 4) | — | `pila_piatti_sporchi` | braccia |
| lavapiatti | lava i piatti | pila sporca | `lava_piatti` (spugna, pila) | mano + appoggio |
| lavapiatti | appoggia i piatti puliti sulla pila del banco | pila pulita | `posa_piatti` | appoggio |
| lavapiatti | va a prendere il carrello dei vassoi / scarica i vassoi | carrello | `carrello_vassoi` | spinta, `spingi_fermo` |
| lavapiatti | raccoglie / lava pentole e teglie | pentola | `pentola` / `lava_pentola` | braccia / mano + appoggio |
| scaricatore | prende una cassa dal furgone | — | `cassa` | braccia |
| scaricatore | porta i viveri in dispensa / carica la cassa sul montacarichi | cassa | `cassa_avanti` | braccia |
| scaricatore | spazza la baia aspettando il furgone | — | `scopa` | corpo |
| pulizie | riempie il secchio e prende il mocio / cambia l'acqua / rimette a posto il carrello | secchio | `secchio_riempie` | appoggio |
| pulizie | passa lo straccio | — | `mocio` (mocio e secchio spinto) | corpo + spinta |
| lavanderia | carica sul carrello le casse del montacarichi / le sistema sugli scaffali | carrello | `carrello_casse` | spinta, `spingi_fermo` |
| lavanderia | prende un sacco di biancheria sporca | — | `sacco_spalla` | corpo |
| lavanderia | carica la lavatrice / sposta il bucato nell'essiccatoio | sacco | `carica_lavatrice` (cesta) | braccia + appoggio |
| lavanderia | piega e stira / stira le divise | — | `stira` (ferro, lenzuola) | mano + appoggio |
| lavanderia | mette la biancheria pulita sul carrello | lenzuola | `pila_lenzuola_avanti` | braccia |
| bibliotecario | registra i prestiti al banco | — | `registra` (libro aperto) | appoggio, `scrivi_seduto` |
| bibliotecario | prende i libri resi dal carrello | — | `pila_libri` | braccia |
| bibliotecario | rimette i libri sugli scaffali | pila di libri | `libro_scaffale` | mano + appoggio, gesto |
| spesino | prende la merce dallo scaffale | — | `pacco` | braccia |
| spesino | consegna e la scala dal conto del detenuto | pacco | `consegna` | appoggio, gesto |
| spesino | riordina gli scaffali | — | `riordina` (pacco) | mano, gesto |
| officina | prende un listello dal deposito materiali | — | `listello` (in spalla) | corpo |
| officina | lo taglia alla macchina | listello | `taglia_listello` | appoggio |
| officina | lo monta e lo carteggia al banco | listello | `banco_falegname` (martello, pialla, carta vetrata) | mano + appoggio |
| officina | appoggia il pezzo finito | pezzo finito | `pezzo_finito_avanti` | braccia |
| tempo libero | prende l'asciugamano / si fa la doccia / lo butta nello scivolo | asciugamano | `asciugamano` / — / `butta_asciugamano` | mano, gesto |
| tempo libero | sceglie un libro / legge | libro | `libro` / `legge` (libro aperto) | mano / appoggio, `scrivi_seduto` |
| tempo libero (variante) | scrive una lettera | — | `scrive_lettera` (`E9_Lettera` sul tavolo) | appoggio, `scrivi_seduto` |
| tempo libero (variante) | gioca a ping pong | — | `ping_pong` (`M7_Racchetta`, il gesto `interagisci` ogni 1,3 s) | mano, `in_guardia` |
| tempo libero (variante) | prende un caffè / una bottiglietta d'acqua / una merendina al distributore | — | `distributore` (nessun pezzo: il gesto `interagisci` ogni 1,6 s) | gesto |
| tempo libero (variante) | beve il caffè / beve l'acqua passeggiando / mangia la merendina al tavolo | caffè, bottiglietta, merendina | `mano_caffe` / `mano_bottiglia` / `mano_merendina` | mano |
| tempo libero (variante) | butta il bicchierino / la bottiglietta vuota / la carta della merendina nel cestino | il vuoto | `mano_bicchierino` … → `butta_bicchierino` / `butta_bottiglia` / `butta_cartaccia` | mano, gesto |
| portiere | pranza al tavolo (ristoro) | — | `coperto_ristoro` (piatto, posate, bicchiere) | appoggio |

A mani vuote: «aspetta il furgone», «aspetta i clienti dietro la grata», «controlla gli essiccatoi». Nella partita la
lavanderia la fanno A e B con due colleghi NPC (`variante.gd`, punto 7): le righe del bucato le usano loro; quelle del
montacarichi servono solo alla simulazione fedele (nella partita il turno del montacarichi si toglie).

### Prestazioni

Misurate a pranzo in mensa, prima (il commit di partenza) e dopo, sulla stessa macchina e alternando le due versioni
(il carico della macchina cambia i numeri più della differenza fra le versioni).

- **Disegno** (`strumenti/foto.sh res://test/oggetti_in_mano/foto_oggetti.tscn -- --solo mensa --misura --etichetta
  <nome>`, partita vera, seme 3, 12:42, disegno via software: i millisecondi valgono solo per il confronto; media di
  due giri). Le scorte sono un `MultiMesh` per gruppo, gli oggetti in mano copie che condividono mesh e materiali:

  | Vista | Chiamate di disegno | Oggetti | ms per fotogramma |
  |---|---|---|---|
  | `mensa_tavoli` | 246 → 268 | 414 → 436 | 293,7 → 303,0 |
  | `mensa_banco` | 193 → 216 | 361 → 384 | 277,3 → 294,0 |
  | `mensa_carrello` | 212 → 225 | 422 → 435 | 334,8 → 340,5 |
  | `mensa_tavolo_vicino` | 168 → 183 | 336 → 351 | 214,5 → 215,5 |

- **Script** (senza disegno: `Popolazione._process` dalle 12:42 alle 12:52, 56 persone, 20 con qualcosa, 1200
  fotogrammi, media di tre giri): 0,50 → 0,68 ms per fotogramma. I prototipi si preparano tutti quando si costruisce
  Popolazione (ogni modello si istanzia una volta) e si liberano con lei, insieme alle copie messe da parte; a ogni
  fotogramma non si creano nodi, stringhe né array: in 1200 fotogrammi il numero degli oggetti di Godot resta lo
  stesso, i nodi crescono di 15 (copie che poi si riusano). Il fotogramma più lento di `VistaInMano` è di 1,7 ms: la prima ricerca della quota d'appoggio in un posto
  nuovo (`Arredi.quota_appoggio`), che poi resta in memoria.
- **Rete** (seme 3, dalle 06:50 alle 21:30, un campione ogni 5 s): l'istantanea pesa in media 560 byte invece di 534
  (+26: 6 per le scorte, 2 per ognuna delle 10 persone che in media hanno qualcosa), al massimo 595 (+56, con 25
  persone con qualcosa a cena); a 10 istantanee al secondo sono 0,26 kB/s in più per client.

### Prove e foto

- `godot --headless -s res://test/oggetti_in_mano/prova_oggetti.gd [-- --veloce]`: i dati (ogni passo delle mansioni
  ha la sua regola; nodi, pose e gesti esistono), una giornata intera di simulazione (ogni fase del pasto ha il suo
  oggetto, lo stato non torna mai indietro, ogni pasto finisce col vassoio vuoto dopo almeno tre livelli, fuori dal
  pasto nessuno ha un vassoio, le mansioni hanno i loro oggetti) e la vista a pranzo (i pezzi giusti, visibili, senza
  corpi fisici né ombre, sullo strato del corpo; chi mangia è seduto col vassoio sul tavolo davanti a sé; le scorte si
  vedono nel numero giusto).
- `bash test/oggetti_in_mano/prova_oggetti_rete.sh`: chi ospita e chi entra, dalle 06:50 alle 08:20 con la
  simulazione accelerata; il client annota a ogni istantanea oggetti, stati e scorte e li confronta con quelli del
  server allo stesso tempo di simulazione (devono essere uguali), e guarda che nel suo mondo si vedano.
- `test/sim/prova_istantanea.gd`: codifica e decodifica con oggetti e scorte.
- Foto: `strumenti/foto.sh res://test/oggetti_in_mano/foto_vetrina.tscn` (ogni allestimento da vicino, in 25
  inquadrature degli ambienti veri, `foto/vetrina_*.png`) e `strumenti/foto.sh
  res://test/oggetti_in_mano/foto_oggetti.tscn [-- --solo mensa|mansioni|<inizio del nome>] [--misura]` (la partita
  vera, `foto/oggetti_*.png`: per le mansioni fa correre la simulazione finché qualcuno non fa quella cosa con
  l'oggetto, mette i corpi all'ultimo stato con `Popolazione.salta()` e sceglie un punto di vista nella stessa stanza,
  senza muri, porte o altre persone davanti).

## Gli oggetti del mestiere (locali di lavoro)

Arredi in più che raccontano il lavoro nella mensa, in cucina, in dispensa, nella baia di carico, nelle docce, nel
ripostiglio delle pulizie, in lavanderia e nel seminterrato. Sono solo arredo: niente regole, niente prese, niente
suoni (fonte "aggiunto": la simulazione non li conosce, e non sono «fuori_pianta»).

- **Modelli** (`asset/blender/n1_mensa_cucina.py`, `n2_igiene.py`, `n3_lavanderia.py`, `n4_seminterrato.py` →
  `modelli/N1-mensa-cucina.glb`, `N2-igiene`, `N3-lavanderia`, `N4-seminterrato`): ogni nodo è un gruppo già composto
  (la stazione dei vassoi con le pile, le posate e le caraffe; il carrello portateglie pieno; l'angolo delle verdure
  con cassette e sacchi; i mobili rotti accatastati…), da 70 a 810 triangoli, una mesh e una superficie per nodo
  (Stile unisce le superfici opache): 49 arredi, 34 mesh diverse, 16 600 triangoli in tutto.
- **Posizioni**: `strumenti/arredi/aggiunte/mensa_cucina.js`, `igiene.js`, `seminterrato.js`, etichetta
  `oggetti_del_mestiere`; genera.js aggiunge l'etichetta `aggiunta` a tutto quello che viene da `aggiunte/`. Sopra i
  tavoli e sui fuochi `alza` è la quota del piano (i centrotavola sulla striscia fra i vassoi dei due lati, la striscia
  di dietro dei tavoli di preparazione davanti all'alzatina, i due fuochi che il cuoco non usa); a muro sotto i 2,1 m e
  lontano dai fianchi delle porte; a terra negli angoli morti, contro i muri. I piccoli non hanno collisione; quelli a
  terra sì, sotto `ALTEZZA_VISTA` (non tolgono la vista). Attenzione: `impronta`/`controMuro` di genera.js non sanno
  della scala «uniforme» che Godot applica anche in pianta, e un oggetto uniforme messo con `controMuro` resta a
  (1 − K) × la profondità dietro l'origine dal muro (qui 2–5 cm); i file delle aggiunte usano un `controMuroU` che
  prende l'impronta già per K.
- **Proporzioni**: quasi tutti «uniformi» in `dati/proporzioni.json` (cose a misura di mano); restano «solo_altezza»
  la stazione dei vassoi, il carrello portateglie, i mobili rotti e i materassi. `test/proporzioni/prova_proporzioni`
  conta il bilancio delle mesh delle stanze senza gli arredi con l'etichetta `aggiunta`.
- **Prova**: `strumenti/prova.sh res://test/arredi/prova_locali_di_lavoro.tscn [-- --senza-giornata]`: ogni oggetto
  c'è, con poche mesh condivise, nella stanza del suo prefisso, appoggiato (a terra, sul piano dell'arredo sotto, o
  col dorso sul muro vero; i grandi a terra col dorso contro il muro), senza entrare in niente (i suoi triangoli,
  scostati di 8 mm dalla parte dell'appoggio, contro quelli di edificio, porte e arredi, anche con le porte a metà e
  aperte e con ante e cassetti aperti; una prova a vuoto spinge tre oggetti di 3 cm nel loro appoggio e deve
  accorgersene), fuori
  dalle soglie, dai fianchi e dalla corsa delle porte, lontano da luoghi, tappe e affacci delle ronde; poi una
  giornata di simulazione: nessuno ci passa attraverso, nessun carrello spinto ci entra, e le cose che gli NPC posano
  (vassoi, pentole, taglieri, scorte) hanno la stessa quota con e senza gli oggetti del mestiere.
- **Foto**: `strumenti/foto.sh res://test/arredi/foto_locali_di_lavoro.tscn -- --etichetta <nome> [--vista <nome>]`
  (21 viste dei locali più 3 degli angoli nascosti, `--vista` accetta prefissi separati da virgole; la partita
  ferma senza persone; `foto/locali_<nome>_<vista>.png` e la tabella delle chiamate,
  primitive e oggetti per vista in `foto/locali_<nome>.txt`).
- **Costo** (misura_viste `--ferma`, prima → dopo): mensa 159 → 175 chiamate di disegno (+0,5% di primitive),
  corridoio dell'Ala B 362 → 378 (si vede la mensa), lavanderia 251 → 256, sotterraneo sud 213 → 217; le viste
  lontane non cambiano (oscillano di qualche chiamata da una misura all'altra). Sulle 21 viste dei locali, in media
  118 → 124 chiamate. I piccoli spariscono oltre 14–24 m (`Arredi.DISTANZE`), niente script, niente luci, niente
  `_process`.
- Lasciati fuori di proposito: il vapore sui pentoloni, gli oggetti da prendere, gli addetti che li usano, la
  biancheria del piano terra (lì c'è la bocca dello scivolo della via 1).

## I suoni

I file stanno in `gioco/suoni/` (solo quelli usati: 316 OGG, 6,8 MB, presi dalla raccolta `suoni/` della radice o
sintetizzati), i dati in `dati/suoni.json`, i crediti in `gioco/suoni/CREDITI.md` (e nel pannello Opzioni → Crediti).
Due pezzi, con l'interfaccia completa in testa ai loro script:

- **L'autoload `Suoni`** (`src/suoni/suoni.gd`, dopo `Gioco`) è il motore: carica i dati, crea i bus, tiene le voci,
  mette l'ascoltatore, fa l'occlusione e conta tutto in un registro. `suona(evento, dove, opz)` (`dove` Vector3: suono
  del mondo, 3D e attenuato; `null`: interfaccia, 2D), `avvia_ciclo` / `sposta_ciclo` / `ferma_ciclo` per i suoni che
  durano. Suona da sé i pulsanti (passaggio del mouse, clic; il meta
  `senza_suono` li zittisce) e la sala (un altro giocatore che entra o esce).
- **`Gioco.suoni`** (`src/suoni/suoni_partita.gd`, l'ultimo dei sistemi di `Partita`) decide che cosa suona durante la
  partita, con tre figli: `Passi` (`passi.gd`), `PorteSuoni` (`porte_suoni.gd`), `Ambiente` (`ambiente.gd`: macchine,
  sirena, campanella, rumori di chi lavora o mangia). Le persone non hanno voce: i borbottii della prima prova sono
  stati tolti (quello che dicono si legge nei fumetti e nei messaggi).

**Niente messaggi di rete in più.** Ogni computer ricava i suoni da quello che sa già, così tutti sentono lo stesso
suono nello stesso posto, una volta sola:

| Da dove | Che cosa suona |
|---|---|
| `Porta.cambiata` (Edificio) e lo stato `porta/<id>`, `porte` | apri, chiudi, sbatte (richiusa dal server senza un giocatore accanto), serratura e mazzo di chiavi (porte `chiave` e `chiusa`), ronzio delle elettriche, sblocco; per classe di porta (`porte.modelli`: cella, sbarre, blindata, legno, scorrevole, serranda, portone, montacarichi, sportello, botola, tombino). Le classi in `porte.senza_suono` (i cancelli scorrevoli, che si aprono di continuo davanti a chi passa) aprendosi e chiudendosi tacciono |
| `Oggetti.spostato`, `contenitore_aperto` | prendere e posare (per materiale), dare, scorrere la tasca, mettere in un contenitore (per classe), il distributore, cadere nello scivolo, bere e mangiare (il tipo che cambia in mano), il fermaporta |
| animazioni dei corpi (giocatori e persone vicine) | i passi, per andatura e superficie |
| stato `giornata/*`, `allarme`, `buio`, `via1/*`, `scena/*`, `int/tieni`, `mov/*` | notte, vittoria, sconfitta, sirena, stacco e riattacco della corrente, i passi della via 1, sedersi e stendersi, la tv, lavandini, docce e gabinetti tenuti premuti, lo scivolo, le ruote del carrello spinto |
| `Sguardo.indicatore_cambiato` | i segnali di chi è notato (solo a lui, 2D), il fischietto del richiamo, i fruscii della perquisizione |
| `Rete.evento` (`messaggio` di tipo avviso) | l'avviso |
| `Sim.minuto` e le fasce di `routine.json` | la campanella (doppia alla conta) |
| `Interazioni.negata`, `Taccuino.scoperto`, le pagine | la maniglia che non cede, l'avviso, l'indizio, mappa e taccuino |

**Lo stato iniziale non è un evento.** Chi entra a partita iniziata riceve lo stato prima della scena e i sistemi lo
applicano senza segnali; i cicli seguono lo stato da sé. Per il resto c'è il silenzio di `Gioco.suoni.zitto()`: i primi
`SILENZIO_INIZIO` (2 s) della partita, `SILENZIO_GIORNO` (1,5 s) dopo `giorno_iniziato` e al ritorno della fase
«gioco», e tutta la notte (anche passi e macchine). Si conta a fotogrammi (al più 0,05 s per fotogramma): i fotogrammi
lunghi del caricamento non lo consumano. Le porte messe subito com'erano (`imposta_subito`) non suonano. Nella sala, gli
«entrati» che arrivano con il benvenuto non suonano (la quiete parte da `Rete.entrato`).

**Ascoltatore**: alla testa del personaggio controllato, girato come la telecamera. La vista isometrica guarda
dall'alto un pezzo di piano largo da 6 a 30 m: il posto giusto per sentire è il personaggio. Alla testa le distanze (e
l'occlusione) sono quelle del personaggio, destra e sinistra quelle dello schermo.
Senza personaggio, alla telecamera; senza partita, nessuno (suonano solo i suoni 2D).

**Voci**: al massimo 24 suoni del mondo e 8 dell'interfaccia insieme (16 cicli a parte). Ogni evento ha una priorità e
un limite (contato sul suo gruppo: i passi sono un gruppo): oltre il limite il nuovo prende la voce più vecchia del
gruppo; senza voci libere quella di priorità più bassa e più lontana, se non è più importante. Oltre la sua distanza un
suono non prende nemmeno una voce. I passi: niente nodo per persona; ogni 0,25 s si scelgono le 10 persone visibili più
vicine entro 14 m, e a ogni fotogramma si guarda la fase del loro ciclo d'animazione (le «fasi» dei talloni, misurate
con `test/suoni/sonda_passi.gd`). Le macchine: al più 8 cicli, le più vicine accese.

**Occlusione** (senza raggi): sorgente su un altro piano −14 dB e acuti tagliati a 900 Hz; sullo stesso piano in
un'altra stanza (`Mondo.stanza`) −5 dB e taglio a 3000 Hz. Le stanze aperte fra loro contano come stanze diverse.

**Bus**: Master → Effetti, Interfaccia, Ambiente (li crea `Suoni` se mancano). I volumi sono opzioni
(`volume_generale`, `volume_effetti`, `volume_interfaccia`, `volume_ambiente`, 0–1, nel pannello
Opzioni → Suoni) e `muto_senza_fuoco` zittisce il gioco quando la finestra perde il fuoco.

**Senza schermo o sul server dedicato** (driver audio «Dummy») `Suoni.attivo()` è false: nessun nodo audio, nessun
file caricato. Le richieste si contano lo stesso (`Suoni.registro`, `conteggi`): le prove le leggono; quelle che
vogliono anche le voci mettono `Suoni.forza_attivo = true`.

### `dati/suoni.json`

`eventi`: nome → `file` (sotto `radice`, con gli intervalli `{0-8}`), `livello` (dB voluti per il pezzo più forte),
`volume` e `correzioni` (li scrive lo script), `variazione`, `intonazione`, `distanza` (0 = 2D), `vicino`, `bus`,
`priorita`, `limite`, `ciclo`; i mancanti da `predefiniti`. Le altre sezioni dicono quale evento suona per che cosa:
`passi` (fasi, andature, scarponi degli agenti), `superfici` (rettangoli, stanze, finiture), `porte`, `oggetti`
(materiali, consumi), `contenitori` (classi, serie, uscite), `scena`, `ambiente`, `via1` (chiave di stato → evento). Ogni sezione ha il suo `_leggimi`.

### Aggiungere un suono

1. Il file nella raccolta `suoni/` della radice (con la sua riga in `suoni/CREDITI.md`), oppure un suono nuovo in
   `strumenti/suoni_sintesi.py` (`python3 strumenti/suoni_sintesi.py` rifà `gioco/suoni/sintesi/`).
2. L'evento in `dati/suoni.json` → `eventi` (file, `livello`, `distanza`…) e chi lo suona: spesso basta una sezione
   (una classe di porta, un materiale, un contenitore, una chiave della via 1, una macchina); se no una riga in
   `suoni_partita.gd` che lo ricavi da uno stato o da un segnale che arriva a tutti i computer
   (`suona_mondo(evento, pos)`, che tace nel silenzio), o `Suoni.suona(evento)` per l'interfaccia.
3. Dalla radice `python3 strumenti/suoni_copia.py`: copia in `gioco/suoni/` i file usati, toglie quelli non più
   usati, misura il volume (ffmpeg, il pezzo più forte su 50 ms) e scrive `volume` e `correzioni`.
4. Da `gioco/` `godot --headless --import`, poi la riga in `gioco/suoni/CREDITI.md` e la prova.

### Prove

- `test/suoni/prova_suoni.tscn` (`strumenti/prova.sh`, `-- --solo 4,7`): 1 i dati (ogni file c'è e si carica, ogni
  evento nominato dalle sezioni e dal codice esiste); 2 senza schermo nessun nodo; 3 le superfici; 4 le porte (apri, chiudi, sbatte, serratura, imposta_subito
  zitto, classi di tutte le porte); 5 gli oggetti (prendere, posare, dare, tasca, contenitori, distributore); 6 nessuna voce (le frasi non suonano);
  7 i passi (a tempo con l'animazione: un passo ogni mezzo ciclo); 8 l'ambiente (buio, allarme, campanella); 9 il tetto
  delle voci e le priorità; 10 le opzioni sui bus e il silenzio senza fuoco; 11 il giorno nuovo (niente di notte, niente
  nei primi istanti della mattina); 12 il costo con una giornata di persone e quattro giocatori e i nodi orfani.
- `bash test/suoni/prova_suoni_rete.sh`: Anna ospita, Bruno (client) apre una porta e prende un oggetto con E, Carla
  (client) sta lì: tutti e tre registrano gli stessi suoni, una volta sola, nello stesso ordine e nello stesso posto
  (entro un metro). Poi Dario entra a partita iniziata con una porta tenuta dal fermaporta: lo stato non suona, lui non
  sente «entrare» chi c'era già e gli altri sentono entrare lui una volta.
- Il costo misurato (alle 07:35, 55 persone visibili, 19 entro 10 m, 4 giocatori): circa 0,1 ms per fotogramma senza
  audio, 0,3 ms con le voci vere (`forza_attivo`).

## Decori dei muri e oggetti che cambiano con l'ora

Quello che sta sui muri e sui pavimenti di corridoi, nodi, disimpegni, scale, atrio e sale comuni (non nelle celle,
non in officina): modelli Q1–Q4 (`asset/blender/q1_pareti.py`, `q2_orologio.py`, `q3_lavagna_cartello.py`,
`q4_targhe.py`), posizioni calcolate da `strumenti/arredi/aggiunte/pareti.js` (arredi con l'etichetta `decoro`,
tutti `collisione: nessuna`).

- **Dove.** Per ogni stanza le facce dei muri che guardano dentro (dai muri di `piante.json`, a passi di 5 cm);
  ogni oggetto va dove la faccia è libera (`libero()`): lontano dalle porte (con l'anta aperta), dalle finestre e
  dalle inferriate (sotto il davanzale solo i termosifoni), dalle telecamere, dagli arredi che ci sono già (estintori,
  cartelli, lettori di badge, mobili) e da quello che ci sta davanti; nel sotterraneo, sotto 1,4 m, fuori dalla
  strada dei carrelli della via 1. Targhe accanto alle porte dal lato del corridoio (1,55 m, dalla parte della
  maniglia); dentro le altre stanze solo orologio (sopra i 2,1 m), lampada d'emergenza sopra la porta che dà sul
  corridoio, termosifoni sotto le finestre, interruttore accanto alla porta. Il box agenti ha due muri liberi.
- **Proporzioni.** `dati/proporzioni.json`: `Q1-pareti|*`, `Q2-orologio|*`, `Q3-lavagna-cartello|*`, `Q4-targhe|*`
  uniformi (`«modello|*»` vale per i nodi che non hanno una voce loro: `Arredi._proporzione`), le linee e le frecce a
  terra `solo_altezza` (la lunghezza è quella della pianta). Ogni strato sta 3 mm davanti a quello che ha sotto
  (2,5 mm nel gioco), mai un velo a filo.
- **Termosifoni** (`Q1_Termosifone` 0,8 m, `Q1_TermosifoneLungo` 1,2 m; 64 nel mondo). Lo stile non ha ombre fra
  pezzi vicini (niente occlusione a schermo, niente contorni), quindi l'ombra fra un elemento e l'altro sta nel
  modello: elementi grossi (passo 10 cm, il doppio del vero: 8 e 12) con fessure di 4 cm, teste a mezzo tondo, e i
  fianchi che guardano nelle fessure, il dietro e il piede di un grigio d'ombra (`q1_ghisa_ombra`). Le quattro viste
  guardano ogni muro di sbieco a 45°: in ogni fessura si vede il fianco dell'elemento accanto, che è la riga scura,
  davanti e dall'alto; i fianchi di fuori dei due elementi di testa restano chiari. Smalto (`q1_ghisa`) un po' più
  grigio dell'intonaco, valvola in alto a sinistra con la manopola nera e il tubo che sale lungo il fianco, detentore
  in basso a destra. Gli elementi si leggono uno per uno a zoom 12 e 20, e a zoom 30 (qualità alta) ancora come
  righe (`foto_isometrica -- --solo termosifone`).
  668 e 828 triangoli (erano 892 e 1156: in tutto da 63 700 a 46 800); ingombro uguale a prima.
- **Fusi (`src/arredi/decori.gd`).** Dopo le ombre di contatto, i decori si fondono per riquadro di pianta (13,5 ×
  11 m, quello del Fusore dell'edificio, così ogni mesh prende le luci vicine) e per materiale, in
  `Arredi/Piano_<p>/Decori` (strato del piano, niente ombre, visibili fino a 40 m): i colori pieni tutti in una
  superficie col colore nei vertici (anche quelli delle mesh di una superficie sola, che Stile non unisce); a parte
  resta solo la lampadina delle lampade d'emergenza, col materiale «inverso» dell'edificio (`Edificio.materiale_luce`),
  che si accende solo al buio come le lampade sopra le porte delle vie di fuga (le altre luci proprie, il LED verde
  di carica, diventano colori pieni). Livelli di dettaglio generati come nel Fusore. Gli arredi restano (nomi,
  etichette, ombre) ma senza mesh. `Decori.attivo = false` prima di costruire li lascia uno per uno (per le prove).
- **Costo.** 382 decori in 26 mesh con 42 superfici (circa 276 000 triangoli, un quinto nei testi dei manifesti),
  fusi in circa 0,26 s al caricamento. Con `misura_viste` (28 viste, Compatibility): 9098 → 9561 chiamate di disegno
  (+5 %), primitive +10 %; le mesh dei riquadri non hanno occlusione, e ognuna si ripassa per ogni luce che la tocca.
- **Che cambiano con l'ora (`src/arredi/tempo.gd`, nodo `Arredi/Tempo`, gruppo `tempo_arredi`).** Una volta al
  secondo, mai a ogni fotogramma, e tocca qualcosa solo se cambia quello che mostra:
  - orologi (`orologio`): le lancette di un piano sono due MultiMesh (`Piano_<p>/DecoriTempo`), rimesse quando cambia
    il minuto di `Sim.minuto()`, che sul client arriva con l'istantanea;
  - lavagna del menù in mensa (`lavagna_menu`): ha la mesh solo la scritta di `Tempo.menu_per(Sim.scorte_viste(),
    minuto)`: il pasto in corso; a pasto finito, con vassoi ancora sul banco, l'ultimo pasto cominciato; se no
    «CHIUSO». Dipende solo da quello che arriva a tutti;
  - cartelli gialli del pavimento bagnato: li decide il server dove passa il mocio un addetto delle pulizie (le
    persone di `Sim` con l'oggetto `mocio`, solo se la simulazione va avanti) o un giocatore (`scena.gd`, «pulisci»,
    `Tempo.bagnato_qui`), uno per tratto di 5 m, accanto al muro più vicino (raggi sullo strato del mondo), per i 90 s
    del pavimento bagnato della simulazione dopo l'ultima passata; `Rete.stato["decori/bagnato"] = [[piano, x, y,
    dir], …]`, che arriva anche a chi entra tardi; ogni computer li disegna con un MultiMesh per piano.
    `Tempo.metti_bagnato(piano, x, y, secondi)` per le prove e le foto.
  - I vassoi sporchi che crescono durante i pasti sono le scorte `carrello` e `sporchi` di VistaScorte
    (`src/sim/vista_scorte.gd`, «Gli oggetti in mano agli NPC»): qui non c'è niente di doppio.
- **Prove.** `test/arredi/prova_sovrapposizioni.tscn` (`-- --solo <prefisso>`, `--tutti`): arredi che si compenetrano,
  che entrano nei muri, nelle finestre e inferriate, nelle porte chiuse, a metà e aperte; `ECCEZIONI` i casi voluti
  col perché, `NOTI` quelli già noti in stanze di altri (si stampano, non fanno fallire). `test/arredi/prova_tempo.tscn`;
  `bash test/arredi/prova_tempo_rete.sh` (tre computer, uno entra tardi); foto `strumenti/foto.sh
  res://test/arredi/foto_pareti.tscn -- [--prefisso p] [--vista v] [--ora 12:40] [--bagnato] [--buio]
  [--senza-decori]` (`--senza-decori`: la stessa partita senza i decori, per il «prima»).

## Gli oggetti che servono a giocare

La lavagna dei turni, gli oggetti rumorosi, la radio e i televisori (le regole per chi gioca: REGOLE.md, stesso
titolo). Tre sistemi in `Partita/Regole` (`partita.gd`, `SISTEMI`), iscritti come `Gioco.lavagna`,
`Gioco.rumorosi`, `Gioco.distrazioni`; decide solo il server, tutti disegnano e suonano dallo stato condiviso, e chi
entra a partita iniziata trova le cose come stanno. Ognuno ha un `_process` solo (non uno per oggetto) che lavora a
intervalli (0,1–0,5 s veri) e solo sul server; sui client non fa niente.

- **Modelli** (`asset/blender/r1_oggetti_rumorosi.py`, `r2_lavagna_radio.py` → `modelli/R1-oggetti-rumorosi.glb`,
  `R2-lavagna-radio.glb`, una mesh per nodo): `R1_Secchio` (2468 triangoli) e `R1_SecchioCaduto` (2436),
  `R1_PilaVassoi` (la cassetta con quattordici vassoi, 1084) e `R1_VassoiCaduti` (1124): ogni coppia ha **la stessa
  origine**, così per terra si mostra l'altro nodo nello stesso punto e si scambiano solo le mesh. `R2_LavagnaTurni`
  (1,20 × 0,80 m, 2928; le righe sono tratti, non lettere: quello che c'è scritto lo dice il gioco), `R2_Mensola`
  (756), `R2_Radio` (2212, con la figlia `R2_RadioSpia`, la spia verde accesa solo a radio accesa). Proporzioni
  `uniforme` (`dati/proporzioni.json`, `R1-oggetti-rumorosi|*`, `R2-lavagna-radio|*`). Niente facce complanari
  (`test/rifinitura/prova_complanari.tscn -- --modelli R1,R2`: 0 casi).
- **Posizioni** (`strumenti/arredi/aggiunte/gioco.js`, fonte «aggiunto», etichetta `aggiunta`; coordinate di pianta):
  la lavagna `box_lavagna_turni` sulla parete est del box agenti (pt, 43,3; 1,95, a 1,45 m), letta dal vetro sul lato
  sud del box; la pila `mensa_pila_vassoi` nell'angolo nord-est della mensa (pt, 8,7; 12,31), il secchio
  `cucina_secchio_lamiera` contro il muro sud della cucina (pt, 9,36; 29,73), il secchio `deposito_secchio_lamiera`
  contro il muro est del deposito del sotterraneo (s, 10,33; 29,59); la mensola `sala_comune_mensola_radio` e la
  radiolina `sala_comune_radio` sul muro nord della sala comune fra le porte delle celle C3 e C4 (pt, 22,6; 3,9–3,99,
  a 1,45 m). I posti degli oggetti rumorosi sono lontani dai cammini della simulazione: in una giornata intera nessuno
  passa a meno di 0,9 m dal centro senza un muro in mezzo (gli NPC non urtano i corpi fisici: non li farebbero cadere
  comunque).
- **Etichette.** Le radio sono gli arredi con l'etichetta `distrazione` (non `radio`: ce l'hanno anche le radio di
  servizio degli agenti, la scrivania del comandante, la sala controllo); i rumorosi l'etichetta `rumoroso` (e il nodo
  in `Rumorosi.CADUTI`); i televisori sono quelli di `Gioco.scena` (`scena.json`, `arredi.tv.nodi`) meno quello della
  sala ristoro.
- **`Sim.ronde()`** (aggiunta in `sim.gd`, solo lettura, con `_mx` tenuto): per ogni pattuglia id, codice, nome,
  piano e punto, luogo, il percorso della routine di base, la tappa e la fase del figlio in corso (pc del comportamento
  `Ronda`: 2 verso la tappa, 3 sosta, 5 verso il «fuori» dell'affaccio, 6 verso la soglia, 7 guarda dentro, 8 torna),
  l'affaccio, che cosa c'è sopra la routine (`cima`, `etichetta`), se reagisce ai rumori, se è trattenuta o fuori
  scena, e `resto_s` (`_resto_strada`: i secondi che mancano alla fine della strada che sta facendo, scale comprese);
  in fondo un elemento con `codice` vuoto: i percorsi delle ronde con le correzioni della variante, le fasce
  dell'orario, la velocità di ronda e il nome della stanza di ogni affaccio. Lo usano lavagna e distrazioni.
- **La lavagna** (`src/gioco/lavagna.gd`, interagibile `lavagna:turni` con `priorita` 3: dal vetro la lavagna è a
  3 m e la porta chiusa del box a un metro e mezzo; il vetro non ferma la linea di vista di `Gioco.interazioni`, i
  muri sì). All'avvio il server prepara il giro di ogni ronda (`piano_giro`): le strade verso ogni tappa e verso ogni
  affaccio con l'A* della simulazione (`Sim.percorso`, un tratto per fotogramma), a passo di ronda, più le soste, il
  tratto lento fino alla soglia (`SimComportamenti.Ronda.VEL_SOGLIA`) e l'occhiata; i tempi partono dall'arrivo alla
  tappa 1, e la somma è la durata del giro. A ogni lettura (`dati()`): dove sta adesso la ronda nel giro (tappa,
  fase, `resto_s`), le prossime volte di ogni punto chiave (`fposmod` sul periodo, questo giro e il seguente), le
  prime tre fino al prossimo cambio d'orario (`fasce`), e che cosa farà dopo (`_prossimo_cambio`: il presidio della
  mensa, il cortile, la conta; le pause, il portiere e la pattuglia del sotterraneo no: «poi fuori dal giro per un
  po'»). Il pannello (`_pannello`) va con l'evento `&"lavagna"` { a: chi l'ha letta } e l'HUD lo mostra solo a quel
  personaggio (`src/ui/hud/lavagna_turni.gd`, un riquadro modale come quello di lettura: `hud.gd`,
  `mostra_lavagna`, `contenuto()["lavagna"]`). L'infrazione «sbirciare» la chiede `Gioco.scena.infrazione`.
- **I rumorosi** (`src/gioco/rumorosi.gd`). Ogni 0,1 s il server misura lo spostamento di ogni giocatore da un
  controllo all'altro (così vale uguale per quelli degli altri computer; oltre 1 m è un teletrasporto): in piedi, ad
  almeno `RUMOROSO_VELOCITA`, col corpo a meno di `RUMOROSO_CONTATTO` dalla scatola di collisione dell'oggetto, lo fa
  cadere: stato `rumorosi/<id>` { caduto, da, t }, evento `&"rumoroso"` (il suono, una volta), `Sim.rumore` (tipo
  `vassoio`, 15 m a piedi) nel punto libero 0,9 m davanti all'oggetto, il messaggio a chi l'ha urtato. Chi va a vedere
  lo sceglie la simulazione, come per ogni rumore (la pattuglia libera più vicina a piedi fra chi l'ha sentito).
  Ogni 0,25 s: un agente a meno di `RUMOROSO_RIMETTE_METRI` lo rimette a posto (stato { fino }: per
  `RUMOROSO_ATTESA_SECONDI` non cade più), dopo `RUMOROSO_RIMESSO_SECONDI` torna su da sé. Disegno su ogni computer:
  il nodo in piedi nascosto, la copia del nodo da caduto (prototipo che condivide mesh e materiali) visibile, le forme
  di collisione disattivate.
- **Le distrazioni** (`src/gioco/distrazioni.gd`). Lo stato della radio è `distrazioni/radio` { id: true }; i
  televisori restano di `Gioco.scena` (`scena/tv`, `Scena.imposta_tv`, aggiunta), e un televisore appena acceso da
  un giocatore si riconosce dal cambio di stato (chi l'ha acceso è il giocatore più vicino entro 3,2 m). Ogni 0,5 s,
  per ogni apparecchio acceso da un giocatore, se la fascia lo rende fuori orario (`raggio_adesso`: conta e notte 16 m,
  pasti e aria 11 m, il resto 0) e non c'è già un agente mandato né l'attesa: fra le pattuglie (`Sim.ronde`) dello
  stesso piano, in giro, libere, che reagiscono, sotto il loro limite giornaliero e senza impegni, la più vicina a
  piedi (A* fino a un punto 1 / 0,7 / 1,4 m davanti all'apparecchio) riceve `Sim.ordina` (priorità 3, etichetta
  `distrazione`): va, guarda, `posa` interagisci 2 s, segnale «spegni» (spento, fumetto), posa breve; finito l'ordine
  la ronda riprende dalla tappa verso cui andava (la routine di base non è stata toccata). Senza nessuno che lo sente
  si riprova dopo 3 s. Chi è davanti entro 3 m, sullo stesso piano e senza muro in mezzo (`Sim.linea_libera` fino a
  30 cm davanti all'apparecchio), è in infrazione; il rimprovero (`Scena.rimproverato`) spegne l'apparecchio. La
  musica è il ciclo `radio:<id>` di `Suoni` (`radio_musica`, sintetizzata da `strumenti/suoni_sintesi.py`: senza
  parole, -28 dB, 12 m, bus Ambiente), la spia è `R2_RadioSpia`; tacciono nella schermata della notte.
- **Aggiunte nei file comuni** (piccole e segnate): `gioco.gd` (tre variabili), `partita.gd` (tre sistemi),
  `regole.gd` (le costanti `LAVAGNA_*`, `RUMOROSO_*`, `DISTRAZIONE_*`), `sim.gd` (`ronde`, `_resto_strada`),
  `scena.gd` (`imposta_tv`; `infrazione` chiede anche lavagna e distrazioni), `hud.gd` (il riquadro della lavagna),
  `suoni.json` (`vassoi_cadono`, `radio_musica`).
- **Prove** (`test/gioco_oggetti/`):
  - `prova_lavagna.gd` (`strumenti/prova.sh res://test/gioco_oggetti/prova_lavagna.gd [-- --seme N --dettagli]`):
    la giornata simulata dalle 06:50 alle 21:00, una lettura ogni 25 minuti di gioco; ogni passaggio previsto si
    confronta con quello vero (arrivo, sosta, occhiata), tolti quelli disturbati; tolleranza max(6 s, 5 % dell'anticipo),
    almeno 40 verificati, nessuno oltre il prossimo cambio d'orario; la durata del giro scritta contro quella vera
    (entro il 4 %); niente parole vietate (pausa, portiere, sotterraneo…), solo luoghi ammessi; e nessuno passa a meno
    di 0,9 m da un oggetto rumoroso senza un muro in mezzo. Seme 3: 324 passaggi verificati, errore medio 0,4 s,
    massimo 2,9 s; seme 7: 330, massimo 2,7 s.
  - `prova_oggetti.tscn` (la partita vera in un processo, con i tasti; `strumenti/foto.sh` per le foto
    `foto/giocare_*.png`): la lavagna dal vetro, letta, il riquadro, l'infrazione, i primi passaggi previsti visti
    davvero; la pila urtata (accovacciati no), un agente solo e il più vicino, rimessa, attesa, il secchio che torna
    su da sé; la radio di giorno (nessuno), all'aria (la pattuglia va, la spegne, riprende il giro; l'attesa; dalla
    cella dietro il muro nessuna infrazione), il televisore della cella a pranzo, il rimprovero, il limite per agente.
  - `prova_rete.sh` (`bash test/gioco_oggetti/prova_rete.sh`): Anna ospita, Bruno (client) legge la lavagna, urta la pila e accende la radio con i
    tasti, Carla entra dopo e trova tutto così; la lavagna si apre solo da chi l'ha letta.
  - `sonda_giro.gd` (`godot --headless -s res://test/gioco_oggetti/sonda_giro.gd -- A10 14:20 100`): stampa la ronda
    passo per passo, per guardare a mano un giro.
  - Foto: `strumenti/foto.sh res://test/gioco_oggetti/foto_giocare.tscn -- [--prefisso p] [--vista v] [--ora 10:40]
    [--senza-oggetti] [--caduti] [--radio] [--lavagna]` (`--senza-oggetti`: la stessa partita senza gli arredi nuovi,
    il «prima»; `--lavagna`: anche lo schermo con la lavagna letta); `foto/giocare_<prefisso>_<vista>.png`.

## Le stanze in cui non si è

Le regole sono in `REGOLE.md` («Le stanze in cui non si è»); l'interfaccia completa è in testa a
`src/edificio/velo_stanze.gd` (`Gioco.velo`, nodo `Partita/Regole/VeloStanze`, creato da Partita come gli altri
sistemi). È **solo disegno, tutto locale**: niente rete, niente stato condiviso, niente sul server senza schermo.
`Sim.persone` (`visibile` compreso), lo sguardo, i suoni e le regole non se ne accorgono.

- **Acceso solo nella partita vera** (`attivo`): c'è uno schermo, la partita è la scena corrente, lo SceneTree è
  quello normale (non uno script lanciato con `-s`) e fra gli argomenti non c'è `--senza-velo`. Prove e strumenti di
  foto lo trovano spento e lo accendono da sé; `attivo = false` rimette tutto com'era (strati dei corpi, niente veli).
- **La mia stanza** (`stanza_mia()`, segnale `stanza_cambiata`): la stanza di `piante.json` che contiene il
  personaggio di `Gioco.mio()` sul suo piano (`Giocatore.piano()`, quello dei piedi: sulle scale cambia a 0,6 m sotto
  il pavimento di sopra); dove due stanze si sovrappongono vince la più piccola (l'ufficio del comandante sul tetto
  basso); le trombe delle scale e il montacarichi (`s1`, `s2`, `s3`, `s4`, `mc`: le stanze dove arriva lo stesso
  collegamento su più piani) sono una chiave sola, `tromba:<id>`, per tutti i piani (sui tetti il casotto prende il
  rettangolo del piano di sotto); sulla soglia cambia a metà del vano con 15 cm di isteresi; `cunicolo` sotto il
  sotterraneo (niente veli, nessuno); `""` fuori da ogni stanza (la strada: tutto velato, nessuno).
- **Chi si disegna**: Popolazione (`src/sim/popolazione.gd`, le righe segnate `[velo]`) chiede
  `velo.si_vede_corpo(id, posizione)` per ogni corpo a ogni fotogramma (qualche confronto di rettangoli); chi non si
  vede prende lo strato di resa **0** al posto di `Visibilita.CONTENUTO[piano]`, così nessuna telecamera lo disegna,
  qualunque sia la sua `cull_mask`. `visible` non si tocca. Con il corpo spariscono da sé quello che ha in mano
  (VistaInMano prende lo strato del corpo), l'ombra di contatto (`ombre.gd` la fa con lo strato del corpo) e il fumetto
  (`fumetti.gd` lo disegna solo se la telecamera disegna il corpo); il cono di debug dello sguardo chiede `si_vede`
  (`sguardo_coni.gd`, `[velo]`). Il nome sopra la testa ce l'hanno solo i giocatori, e mappa e minimappa disegnano
  solo i giocatori: lì non c'è niente da nascondere.
- **Le soglie**: per ogni apertura di tipo `d`, `bd`, `g`, `r`, `o` fra due stanze diverse, il vano allungato di
  `SOGLIA` (0,6 m) oltre il filo del muro dalle due parti, e di 15 cm per lato lungo il muro, dato a tutte e due le
  stanze; le porte piene (`d`, `r`, tranne quella a vetri `p1:72`) contano solo se `Porta.aperta` o si stanno aprendo.
  Chi sta fermo a meno di 55 cm dal vano apre la porta da sé (`src/gioco/porte.gd`, `NEL_VANO`), quindi chi sta
  proprio sulla soglia di solito si vede.
- **Le grate** (`stanze_rivelate()`, `rivelata(chiave)`, `grata_di(chiave)`, segnale `rivelate_cambiate`; `grate(piano)`
  per le prove; `rivela = false` le spegne): una stanza che guardo attraverso una grata è **rivelata**, come la mia per
  il velo e per chi si disegna. `stanza_mia()` non cambia (la usano gli aloni e gli altri). *Che cosa è una grata* si
  ricava dai dati, una volta (`_prepara_grate`): ogni apertura di `piante.json` fra due stanze diverse (le chiavi ai
  due lati, come per le soglie) di tipo `SBARRE` (`bd`, `g`: aperte o chiuse) o `VETRI` (`w`, `gl`) con il davanzale
  sotto `OCCHI` (1,15 m), letto come lo costruisce `muri.gd`: `Muri.quote_inferriata(alta)` per le inferriate sui
  corridoi, `Muri.FINESTRE[Muri.tipo_finestra(piano, lati)]` per le finestre (la funzione è nuova, `_tipo_finestra` la
  usa), `Muri.VETRO` per i vetri. Escono da sole le inferriate `alta`, le finestre della mensa (davanzale 1,77 m, e
  danno fuori), quelle che danno fuori (`""` non è una stanza), la gabbia dell'officina e le celle dell'isolamento (stessa
  stanza dalle due parti); porte piene (anche a vetri, `p1:72` compresa), serrande e varchi non sono mai grate. Sono
  **108**: sotterraneo 8 (7 `w`, 1 `g`), piano terra 64 (33 `w`, 21 `bd`, 8 `g`, 2 `gl`), primo piano 36 (16 `w`, 16 `bd`,
  3 `g`, 1 `gl`), tetti nessuna. Per ogni grata e per lato: la zona più larga (dalla mezzeria del muro a `GRATA_DISTANZA
  + GRATA_ISTERESI` oltre il filo, larga quanto il cono lì) e i muri della pianta (stretti di 1 cm) che la toccano.
  *Quando la guardo* (`_davanti`): la mia stanza è una delle due; dal filo del muro dalla mia parte `d ≤ GRATA_DISTANZA`
  (3 m) e di lato oltre il bordo del vano `≤ GRATA_LATO + d` (30 cm, poi 45°); con la stanza già rivelata tutte e due
  `+ GRATA_ISTERESI` (0,5 m); il segmento dai piedi al vano (sulla mezzeria del muro, al punto più vicino `GRATA_BORDO`
  dentro i lati, se no al centro) non attraversa uno di quei muri (lastre). Né il verso del corpo né la telecamera.
  *Quando si conta* (`_aggiorna_rivelate`, in `_process` dopo la stanza): solo le grate del mio piano, prima la zona
  (`Rect2.has_point`), al più ogni `GRATA_OGNI` (0,1 s) e solo se mi sono mosso di `GRATA_MOSSA` (5 cm); subito se cambio
  stanza; da capo, senza isteresi e senza dissolvenza dopo un salto, un cambio di piano o di personaggio e accendendo il
  velo. Il conto scrive in un dizionario che si riusa e si scambia con quello di prima: se l'elenco non cambia non si fa
  altro. Se cambia: `_rifai_vedo` (la mia stanza su tutti i piani come prima; delle rivelate i pezzi e le soglie del mio
  piano), i veli ripartono (`voluto` 0 anche per le rivelate: la stessa `DISSOLVENZA`), segnale. Lo shader non cambia.
- **Chi lo segue da sé**: Popolazione (`si_vede_corpo`), quindi in mano, ombre di contatto e fumetti; il cursore
  (`puntatore.gd`, `velo.si_vede`): le persone delle stanze rivelate si prendono, con il nome; i coni di debug. Gli aloni
  (`aloni.gd`) guardano `stanza_mia()` e restano della stanza in cui sono (anche le persone: devono stare nei suoi
  pezzi). Le stanze che non si guardano da fuori sono in `REGOLE.md`.
- **Quanto costa** (`prova_velo`, «le grate», senza schermo su una macchina carica: contano gli ordini di grandezza):
  il conto 8–28 µs a chiamata (lo stesso conto 2000 volte in sette posti; il più caro in mezzo alla sala comune, 34
  grate sul piano e due celle rivelate), al più 10 volte al secondo e solo camminando: meno di 0,3 ms al secondo.
  `si_vede_corpo` per tutti i corpi a ogni fotogramma (57 nella prova): 53–87 µs con le stanze rivelate, 56 senza nello
  stesso punto; il caso più caro è la cella con la sala comune rivelata, dove le soglie della sala (16 cancelli, 2
  cancellate) entrano nell'elenco. Nessuna chiamata di disegno in più (il MultiMesh dei veli è lo stesso); si disegnano le
  persone della stanza rivelata, che senza velo si disegnerebbero comunque.
- **Le eccezioni** (`eccezione(id)`), con quello che ogni computer sa: l'evento `&"messaggio"` con `chi` (il nome,
  uguale dappertutto perché viene dall'anagrafe) → «parla» per 8 s, e finché lo stato `sguardo/<P>` del giocatore a
  cui ha parlato ha una fase (richiamo, perquisizione, rimprovero); `&"scena_fumetto"` con `per` (il rimprovero, e
  l'invito ad andare al lavoro di `Gioco.lavoro`, che manda anche il messaggio con `chi`) → «fumetto» per la durata
  del fumetto; un agente con la posa «corri» in `Sim.persone` → «corsa», e per 2,5 s dopo (gli
  agenti corrono solo per inseguire un richiamato, per andare a vedere un rumore e quando la via li manda). Manca la
  pattuglia mandata a spegnere la radio o la tv: va a passo di ronda e chi è stato mandato lo sa solo il server
  (`distrazioni._mandati`).
- **I veli**: un `MultiMeshInstance3D` per piano (`VeloStanze/Veli/Veli_<piano>`), un'istanza per pezzo di stanza (il
  rettangolo meno le stanze più piccole che ci stanno sopra e meno i vuoti, rientrato fino alla faccia dei muri del
  suo bordo), alla quota `Mondo.TAGLIO_ISOMETRICA + 0,02` sopra il pavimento; i vuoti (zone `void`, `void-b` e, sui
  tetti, `roof-lo`) alla quota del pavimento, velati tranne quello su cui sto. Si mostra solo il MultiMesh del mio
  piano: **un oggetto di disegno in più**, una chiamata. Quanto è velato un pezzo sta in `INSTANCE_CUSTOM.r` (0–1);
  il materiale `src/edificio/velo_stanze.gdshader` (unshaded, `blend_mix`, `depth_draw_never`, `cull_disabled`,
  niente ombre né nebbia, `render_priority` 100: dopo vetri e ombre di contatto) fa `ALPHA = opacita · velato` con
  il colore `COLORE` (al buio `COLORE_BUIO`) e `OPACITA` 0,72, costanti in testa allo script. La dissolvenza
  (`DISSOLVENZA`, 0,25 s) cambia solo i dati delle istanze; a velo fermo non si fa niente. Cambiando piano o
  personaggio, o dopo un salto di più di 3 m, i veli vanno subito al loro posto.
- **Strato di resa 20** (`STRATO_VELI`, il bit 19), fuori da quelli di Visibilita (11–18): la telecamera del giocatore
  lo ha nella sua `cull_mask` (Visibilita tocca solo i bit 10–17); una telecamera che non vuole i veli lo toglie.
- **Renderer**: funziona in Compatibility (i dati per istanza dei MultiMesh ci sono; le uniform per istanza no). In
  Forward+ `colore` (`source_color`) si converte da sRGB come in tutti gli shader di Stile: il colore è lo stesso, la
  miscela con quello che sta sotto può venire appena diversa.
- **Prove e foto**: `test/velo/prova_velo.tscn` (le grate: quali sono, dai dati; davanti all'inferriata dell'officina
  dal corridoio, con quello che ha in mano e il fumetto dell'agente dentro e gli aloni solo del corridoio; di lato oltre
  il cono e l'isteresi di lato; due celle insieme dalla sala comune, lontano, l'isteresi di distanza; dalla cella la
  sala comune e le soglie delle altre celle, dalla sala comune la cella con la dissolvenza; dietro un muro pieno, nella
  cella accanto e in una cella dell'isolamento; un piano sopra e sotto; `rivela` e `attivo` spenti; il costo; e la parte 5
  di `test/isometrica/prova_cursore.tscn`: il cursore prende chi sta nella cella rivelata, senza alone);
  `strumenti/foto.sh res://test/velo/foto_velo.tscn [-- --solo
  <vista>]` (viste `cella`, `sala_comune`, `sotterraneo`, `cortile` alle 10:45, `corridoio`, `mensa` alle 12:35, e la
  dissolvenza a metà dopo la mensa): ogni vista senza velo e con il velo, e per ogni foto chi si disegna e in che
  stanza, con un controllo delle soglie fatto da capo sulle piante (anche quelle delle stanze rivelate); i muri li taglia
  lo strumento stesso, con copie dei materiali di Edificio e Arredi a cui aggiunge un `discard` sopra il taglio (solo
  nelle foto). Le grate nella vista vera: `strumenti/foto.sh res://test/isometrica/foto_isometrica.tscn -- --velo --solo
  grata --ora 09:20 --prefisso dopo_` e lo stesso con `--senza-grate --prefisso prima_` (`grata_officina` dal corridoio
  dell'Ala D, `grata_cella_chiusa` dalla sala comune, `grata_dentro_cella` dalla C4, `grata_lavanderia` dal corridoio di
  servizio, `grata_cortile` davanti alla finestra della C11); ogni foto stampa da che grate guardo.

## Il cursore e gli aloni

Le regole sono in `REGOLE.md` («Che cosa si può usare», sotto «La vista»). È **solo del computer di chi gioca**:
niente rete, niente stato condiviso; il server non cambia (`Interazioni._valida` è la stessa) e il server senza schermo
non ha né cursore né aloni. `Gioco.interazioni` (`src/gioco/interazioni.gd`) ha quattro figli di disegno, in
`src/gioco/interazioni/`:

- `Evidenzia` (`evidenzia.gd`): la cosa a tiro, arancio, che pulsa (come prima). `EvidenziaCursore`: la cosa sotto il
  cursore quando non è quella a tiro, giallo chiaro (`COLORE_CURSORE` ffe9a8), ferma, un po' più piena e con il
  contorno più largo; `render_priority` `SOPRA_VELO` (110, dopo il velo delle stanze, 100) e il contorno trasparente
  (`evidenzia_bordo_sopra.gdshader`, lo stesso corpo `evidenzia_bordo.gdshaderinc`): su una cosa di una stanza velata
  resta nitida. Le due non stanno mai sulle stesse mesh (`Interazioni._parenti`: se la cosa a tiro tocca quella del
  cursore, quella del cursore si spegne prima) e ognuna, spegnendosi, rimette il `material_overlay` di prima solo se
  c'è ancora il suo.
- `Puntatore` (`puntatore.gd`): che cosa c'è sotto la punta. `Aloni` (`aloni.gd`, `alone.gdshader`): gli aloni.

**Le voci** (`Interazioni.voci()`): una per interagibile del registro (non quelli con `persone`) e una per posto di
quelli con `tutti` (la chiave nuova della definizione: `Callable() -> [[nodo, punto]]`; ce l'hanno i tipi di
`Gioco.scena`, `_aggiungi_tipo`: sedili, letti, lavandini, wc, tv, distributori, le fonti), con il nodo che si illumina
(da cui vengono le scatole), il punto, la priorità, `debole` (priorità ≤ `Puntatore.PRIORITA_DEBOLE`, −2,9: gli arredi
d'uso di `Gioco.scena`; e le porte) e `chiave` (i posti di un interagibile hanno lo stesso id). Si rifanno quando il
registro cambia (al più due volte al secondo) e comunque ogni 3 s; le condizioni (`visibile`, azioni) si guardano
dopo, solo per le poche che servono (`azioni_voce`). Le persone della simulazione si cercano fra `Sim.persone`:
`voce_persona(pe, chi)` dà l'interagibile con `persone` che vale per lei (il primo per priorità con azioni).

**Quando il cursore conta**: da quando il mouse si muove (`InputEventMouseMotion`, in `_input`) a quando si preme
un'azione di movimento (`muovi_*`, tastiera o levetta); non con un riquadro, una pagina o il menu aperti (i comandi
spenti, `Interazioni._modale`), sopra i pannelli del HUD (`Gioco.interfaccia.copre(punto)`: ore e personaggi, mano e
tasche, azioni, frase, messaggi, minimappa) o sopra un controllo che si prende il mouse, fuori dalla finestra, senza
fuoco. Chi gioca con la tastiera o il gamepad non vede niente di diverso (gli aloni sì).

**La scelta** (`Puntatore._scegli`, 30 volte al secondo mentre la vista si muove, 10 con vista e cursore fermi, subito
quando il cursore si muove). La telecamera è ortografica: il raggio (`project_ray_origin`/`normal`) è parallelo alla
vista. Senza fisica per le cose (niente collisioni da tenere al passo con i modelli):

1. le voci del piano guardato (da 0,7 m sotto a 3,3 m sopra il pavimento) a meno di `VICINO` (2,6 m) dalla retta;
2. per ognuna le scatole locali delle sue `MeshInstance3D` (`get_aabb`, in memoria per nodo: `mesh_di`) che la
   telecamera disegna davvero (visibili, con uno strato nella sua `cull_mask`: chi il velo nasconde ha lo strato 0, le
   cose tutte sopra il taglio hanno `ALTI`); il raggio portato nel riferimento della mesh e le tre lastre. **Il
   taglio**: per le mesh di Stile che si tagliano (edificio, arredi: non `INTERO`) conta solo il tratto del raggio sotto
   `quota_taglio()` (`t ≥ t_taglio`): la cima tagliata di un armadietto non c'è e non prende il cursore, che passa e
   prende quello che c'è dietro e sotto. Persone e oggetti delle regole non si tagliano e contano interi. Una voce
   senza modello è un cubetto di 60 cm attorno al punto;
3. le persone (`Sim.persone` visibili, con un interagibile) e i giocatori: una scatola fissa, in piedi (60 × 155 cm) o
   stesa (2 × 0,7 × 2 m: `sdraiato`, `dorme`, `a_terra`, `portato`; le pose animate non cambiano le scatole delle
   mesh). **Chi il velo nasconde (`not velo.si_vede(pe)`) non c'è**: niente luce, niente nome, niente alone (chi sta
   in una stanza che guardo da una grata c'è: vedi «Le stanze in cui non si è»);
4. vince la più vicina alla telecamera; entro 3 cm la priorità più alta, poi (i quattro sgabelli di un tavolo sono un
   nodo solo) il posto più vicino alla retta. Dalla più vicina, al più 8: le condizioni, e **il muro**: un raggio della
   fisica sullo strato «vista» (muri pieni e porte chiuse) dalla quota del taglio alla cosa, `hit_from_inside` (se parte
   dentro un muro il cursore è sulla sua testa e dietro non si vede); non contano le collisioni degli arredi (più
   grosse di quello che si vede, e l'attrezzo sta dentro quella del pannello), la porta o il nodo della voce stessa e
   gli urti a meno di 15 cm dalla cosa.

**E sulla cosa sotto il cursore** (`Interazioni._dal_cursore`, `scelta_voce`): se il cursore conta e la cosa è a tiro
con le regole di `_valida` (visibile, con azioni, entro il raggio, dislivello ≤ 2 m, linea di vista dagli occhi; senza
la `TOLLERANZA` del server), diventa lei «a tiro» (`a_tiro()["dal_cursore"]`) al posto di quella scelta dal verso del
corpo, e `E`/`F` mandano la stessa richiesta di sempre, che il server ricontrolla com'è (non guarda il verso del corpo:
la cosa alle spalle va bene). Per i posti di un interagibile con `tutti` solo se il server sceglierebbe proprio quel
posto (`posizione(da)` dà il più vicino davanti al corpo): se no il cartellino dice «Girati da quella parte». Mentre
si tiene premuta un'azione il bersaglio non cambia.

**Il cartellino** (`hud.gd`, `_aggiorna_cursore`; `contenuto()["cursore"]` per le prove): accanto alla punta (20 px a
destra e 22 sotto, dall'altra parte vicino ai bordi), il nome; se è a tiro bordo arancio e le azioni con i tasti piccoli
(in grigio con il motivo se adesso non si può); se no le azioni in grigio e, in giallo, il motivo: «Avvicinati»,
«Non ci arrivi da qui» (un muro in mezzo), «Girati da quella parte». Le cose delle stanze velate si illuminano e hanno
il cartellino (sono arredi: non dicono chi c'è).

**Gli aloni** (`aloni.gd`): un `MultiMeshInstance3D` (strato 1, senza ombre), un'istanza per alone (la quadra 1 × 1
scalata; in `INSTANCE_CUSTOM` forza, a tiro, larghezza, profondità). Si rifanno ogni 0,25 s e quando cambia la cosa a
tiro: le voci del mio piano nella **mia stanza** (`velo.stanza_mia()`, o la stanza sotto i piedi se il velo è spento;
i rettangoli dei veli di quella stanza, `pezzi_velo`, che arrivano alla faccia dei muri: il centro della scatola della
cosa entro 8 cm, le porte entro 45 cm; senza stanza, entro 6 m) che adesso hanno azioni; un alone per nodo; le persone
della mia stanza con cui si può fare qualcosa che il velo lascia vedere (non quelle delle stanze che guardo da una
grata; un quadrato arrotondato di 75 cm sotto i piedi, che segue il corpo a ogni
fotogramma); non gli altri giocatori. Il rettangolo arrotondato (`alone.gdshader`) sta alla quota più bassa delle mesh
della cosa (l'attrezzo sul banco ha l'alone sul banco), largo quanto la cosa più 14 cm per parte (almeno 45 cm): una
linea chiara di 5 cm con un filo scuro ai lati (si legge sui pavimenti chiari e su quelli scuri) e un velo appena
accennato dentro. Opacità `FORZA` 0,75, `DEBOLE` 0,4 (arredi d'uso e porte), `A_TIRO` 1 arancio che pulsa piano.
Unshaded, `blend_mix`, senza scrivere la profondità, `render_priority` 5 (sotto il velo), tagliato come l'edificio: una
cosa tutta sopra il taglio non ha alone. Le condizioni (`azioni_voce`, la parte cara: nell'officina gli attrezzi del
pannello) restano in memoria: dopo 1 s se ne ricontrollano al più 10 per giro, dopo 5 s (o mai viste: entrando in una
stanza) tutte; se la cosa a tiro cambia azioni (l'ho appena usata) si ricontrolla tutto, se cambia la cosa a tiro quella
di prima e quella nuova. Quello che cambiano gli altri si vede negli aloni al più dopo un paio di secondi (nel
cartellino e nella luce subito).

**Quanto costa.** *Disegno* (llvmpipe, 1600 × 900, `foto_isometrica --velo --confronta`: le chiamate con e senza,
nello stesso momento): gli aloni sono **una chiamata** in più e 2 triangoli per alone (cella C3: 411 contro 410 senza,
8 aloni; vista lontana 1131/1130; officina 394/393, 23 aloni; sala comune 34 aloni, la differenza si perde fra le
persone che si muovono). La luce del cursore è quella della cosa a tiro, una sovrimpressione con un secondo passo per
superficie: l'armadietto della C5 +18 chiamate, una persona +5, e c'è solo mentre il cursore è su una cosa che non è a
tiro. Niente passate a tutto schermo. *Conti* (senza schermo, su una macchina carica: contano i rapporti; come metro,
`Interazioni._cerca`, la scelta di sempre della cosa a tiro, misurata insieme: 7–11 ms a chiamata, 12,5 volte al
secondo): la scelta del puntatore 0,75–0,9 ms in media (su 625 punti dello schermo, nei casi peggiori 5–10 ms), 30
volte al secondo solo mentre la vista si muove e il cursore conta, 10 a vista ferma, mai senza mouse; gli aloni
1,4–2,2 ms per giro con le condizioni in memoria (3–9 ms senza: nell'officina le condizioni degli attrezzi del pannello
sono i due terzi), 4 giri al secondo; il cartellino 0,01–0,02 ms; le voci (653) si rifanno in circa 10 ms al più due
volte al secondo se il registro cambia, se no ogni 3 s (solo se le chiede qualcuno). Misurato con una sonda temporanea
(non nel repository) nella cella C4, nella sala comune, in mensa, in officina e nel corridoio degli uffici.

**Renderer**: tutto in Compatibility (i dati per istanza dei MultiMesh ci sono; niente uniform per istanza, niente
effetti a tutto schermo). In Forward+ lo stesso.

**Prove**: `test/isometrica/prova_cursore.tscn` (la partita vera, mosse del mouse finte con `Input.parse_input_event`
in coordinate della finestra: senza schermo è piccola e lo stiramento le ingrandisce; `-- --solo 4,5`): 1 prima di
muovere il mouse niente; 2 il cursore sull'armadietto 2 della C4 alle spalle del corpo: cartellino con il tasto, a tiro
dal cursore, luce arancio su di lui, E fatta dal server; 3 l'armadietto della C5 oltre il muro tagliato: luce del
cursore, «Avvicinati», a tiro resta l'altro, il cartellino accanto alla punta; 4 una scatola di prova per terra dietro
un muro (il raggio la attraversa) non si prende, una in mezzo alla sala comune sì (tolta dalla scena ma ancora
registrata, come un oggetto preso in mano, no, e senza alone), una alta presa in cima (tagliata) no
e in basso sì, una tutta sopra il taglio no e senza alone; 5 con il velo il detenuto steso nella C13 dalla sala comune
non si prende né ha l'alone, dalla sua cella sì; 6 gli aloni della C4: tutti della cella, non gli armadietti della C5
dall'altra parte del muro, quello a tiro segnato, un MultiMesh; 7 un passo con i tasti e il cursore non conta più (gli
aloni restano), sopra il HUD niente. La rotella premuta è nella parte 3 di `prova_isometrica`. Foto:
`strumenti/foto.sh res://test/isometrica/foto_isometrica.tscn -- --velo --solo cursore` (`cursore_vicino`,
`cursore_lontano`, `cursore_porta`, `cursore_officina`, `cursore_persona`, `cursore_mensa`: un movimento del mouse finto
e una freccia disegnata sopra la foto, perché xvfb non disegna il cursore); `--punta <id>` punta in tutte le viste,
`--senza-aloni` le spegne per confrontare, `--confronta` dopo ogni foto stampa le chiamate anche senza aloni e senza
cursore, due fotogrammi dopo.

## Lo stile plastica lucida

Lo stile predefinito: il gioco è un plastico giocattolo fotografato in studio. I riferimenti sono
`asset/riferimenti/plastica-cella.jpg` e `plastica-dettaglio.jpg`. Serve a **riconoscere gli oggetti a colpo d'occhio**:
oggetti e persone saturi e lucidi, con forme che si leggono da tre toni netti, macchia lucida e filo di luce; muri e
pavimenti chiari, opachi, quieti. Niente linee d'inchiostro, tratteggio, retino, grana. Gli altri due stili, nelle
opzioni, sono il «Fumetto» («Lo stile fumetto») e il «Cartone».

### Come è fatto

- **Un ramo in ogni materiale**, come il fumetto: lo sceglie il parametro globale `stile_plastica` (con `stile_plastica` e
  `stile_fumetto` a 0 si ha il cartone, perciò chi guarda solo `stile_fumetto` tratta la plastica come il cartone).
  Stesse mesh, stessi materiali, stesse chiamate di disegno. Le funzioni sono in `src/stile/plastica.gdshaderinc`, i
  numeri e le tabelle in `src/stile/plastica.gd` (`Plastica`).
- **La luce è tutta nel materiale** (`plastica_colore`, in `fragment()`, va in `EMISSION`): niente luce ambiente, niente
  sole, niente passate a tutto schermo, niente letture di schermo o profondità. È quella di uno studio fermo rispetto a
  chi guarda: una chiave calda dall'alto a sinistra, un riempimento freddo da destra, il cielo. Le tre facce visibili di
  un mobile hanno tre toni diversi, gli stessi nelle quattro viste. `light()` aggiunge solo le lampade di emergenza, al
  buio.
- **I riflessi** sono conti sulla direzione riflessa: due softbox (la macchia lucida a sinistra, una più debole a
  destra), un alone, il filo di luce sul bordo delle forme tonde. Nella vista ortografica una faccia piana riflette una
  direzione sola, e si accenderebbe o spegnerebbe tutta insieme: i softbox stanno dove non li vede né un piano
  orizzontale né una faccia in piedi, a nessun angolo della vista (`prova_plastica` rifà i conti). Li vedono smussi,
  teste, tubi. **Chi sposta un softbox rilancia la prova.** Da lontano la macchia si attenua sugli smussi più stretti di
  un pixel (`giro`, quanto gira la normale da un pixel all'altro), che altrimenti luccicano a puntini.
- **I piani orizzontali** (tavoli, mobili) riflettono file di neon ferme nel mondo (`plastica_file`): strisce chiare,
  verticali sullo schermo, che non scivolano quando la vista si sposta; da lontano si sfumano. Non ci sono su quello che
  sta a terra (righe dei percorsi, soglie).
- **Di che cosa è fatta una superficie lo dice il suo colore**, perché nelle superfici unite resta solo quello.
  `Plastica.CLASSI` elenca i colori che non sono plastica lucida (metallo, stoffa, carta, pavimenti, muri, pelle, occhi,
  terreno); `Plastica.tabella` ne fa una texture di 827 texel (`plastica_classi`, il posto è il colore modulo 827) che lo
  shader legge una volta per vertice. `plastica_superficie` dà per classe saturazione, chiarezza, quanto è lucido, quanto è
  metallo, il contrasto fra le facce, il filo di luce. **Un colore nuovo** che non è plastica va scritto in `CLASSI`; se
  cade sul posto di un altro lo dicono `tabella()` e la prova, e si cambia `POSTI` (anche nello shader).
- **Le teste dei pezzi tagliati** (`cartone_testa_plastica`): un piano pieno, bianco come l'anima di un plastico per muri,
  telai e pezzi di colore spento; del colore del pezzo per le cose colorate (un ripiano, i vestiti nell'armadietto). Il
  taglio toglie pixel interi e l'MSAA non lo sfuma: il bordo si sfuma nel materiale secondo quanto il pixel sta sotto la
  quota (`copre`). Dove lo stipite di una porta entra nel muro si vede un triangolo scuro: è il suo fianco vero.
- **I pezzi specchiati** (i cancelli di metà delle celle) hanno la base con il determinante negativo: `CARTONE_DIETRO` e
  `CARTONE_TAGLIA` raddrizzano faccia e normale (`cartone_verso`), per tutti gli stili.
- **I vetri**: plexiglas, con due colpi di luce in diagonale fermi nel mondo sulle lastre in piedi. **Le ombre di
  contatto**: macchie morbide che calano dal mezzo, calde (`PLASTICA_OMBRA`). **Il velo delle stanze**: un grigio chiaro
  che spegne i colori e lascia leggere la pianta (`Plastica.VELO`). **La sagoma** dei compagni: plastica trasparente con
  il bordo chiaro.
- **Al buio**: `Plastica.LUCE_BUIO` (poca luce fredda, riflessi deboli), sfondo e velo scuri, e le lampade di emergenza.

### Quanto costa

Nessuna passata in più, nessuna lettura dello schermo o della profondità; un texel per vertice (`plastica_classi`). Le
chiamate di disegno sono le stesse del cartone; il fumetto ne fa due in più (linee e carta). `misura_viste --ferma --stili
--isometrica --zoom 6` (i tre stili alternati nello stesso posto, il fotogramma più breve; llvmpipe, 1600 × 900, macchina
carica: valgono i rapporti, non i numeri):

| vista, zoom 6 | chiamate | cartone | plastica | fumetto con le linee |
|---|---|---|---|---|
| sala comune | 196 | 673 ms | 676 ms | 1105 ms |
| cella | 226 | 645 ms | 600 ms | 987 ms |
| mensa | 231 | 898 ms | 967 ms | 1281 ms |
| officina | 167 | 724 ms | 780 ms | 1070 ms |

Lo sfarfallio (`foto_sfarfallio --ferma --viste 0@12`, cella C3, mensa e cella del primo piano): lungo l'asse, quello
delle superfici che si contendono i pixel, è quello del cartone (74 pixel contro 64); di lato i pixel che cambiano più
volte sono di più (3 508 contro 819), come nel fumetto: sono i bordi sottili, che qui hanno più contrasto.

A zoom 12 e 30 le chiamate sono ancora quelle del cartone (sala comune 570 e 1342, mensa 511 e 1343). Sulla Radeon
integrata non è stata misurata.

### Prove e foto

- `test/stile/prova_plastica.tscn` (senza schermo; con `strumenti/foto.sh` anche linee e grana): i rami in tutti gli
  shader, i parametri globali, classi e tabella, softbox e facce piane, l'opzione, il buio. L'opzione predefinita, i file
  di prima e le righe del menu: `test/rifinitura/prova_opzioni.tscn`. Ambiente e sfondo: `test/stile/prova_stile.tscn`.
- Le foto: `strumenti/foto.sh --fixed-fps 60 res://test/isometrica/foto_isometrica.tscn -- --velo --svelta [--senza-hud]
  [--stile plastica|fumetto|cartone] [--buio] --solo cella_vicino,mensa,infermeria`. `--svelta` disegna solo gli ultimi
  fotogrammi prima di ogni foto (dieci volte più in fretta; vuole `--fixed-fps 60`).

## Lo stile fumetto

Uno dei due stili che si possono scegliere al posto della plastica lucida: il «fumetto all'italiana» di una prova di stile fatta a parte, in un altro progetto Godot
(i file `stile/fumetto*.gdshader` e `stile/fumetto.gd` citati qui e nei commenti sono i suoi, e non stanno in questo
repository). I riferimenti sono `asset/riferimenti/fumetto-disegno.png` e `fumetto-cella.png`: colori piatti un po' sbiaditi e caldi, come stampati; due toni,
la luce piena e l'ombra più scura con il tratteggio a inchiostro (incrociato dove non arriva nessuna luce); vetri a
retino; linee d'inchiostro tirate a mano; la carta, con la sua grana. L'altro è il «Cartone» (colori pieni e
ombre a bande). La prova di stile era fatta per Forward+ con una telecamera
prospettica: una passata a tutto schermo leggeva il buffer delle normali, lo schermo e la profondità (68 letture per
pixel) e il materiale storceva i vertici. Il gioco è nel renderer Compatibility (vedi «Prestazioni, visibilità e
opzioni»: Forward+ su Vulkan va in crash su una Radeon integrata), senza buffer delle normali, con la vista
isometrica ortografica, il taglio, il velo, le sagome e le ombre di contatto: lo stile è riportato pezzo per pezzo,
dove regge, così.

### Come è fatto

- **Un ramo in ogni materiale.** Tutti gli shader di Stile (`cartone*.gdshader` attraverso `cartone.gdshaderinc`, e
  `cartone_trasparente*`), le ombre di contatto e il velo delle stanze hanno il ramo del fumetto accanto
  agli altri due; lo sceglie il parametro globale `stile_fumetto` (`Stile.imposta_stile`), pixel per pixel, senza ricompilare né
  cambiare materiali: si cambia stile in un fotogramma, e materiali, varianti per il taglio, superfici unite e
  MultiMesh sono quelli di prima. Le funzioni comuni stanno in `src/stile/fumetto.gdshaderinc`, i numeri e le tabelle
  in `src/stile/fumetto.gd` (`Fumetto`).
- **I colori da stampa** (`fumetto_stampa`): il colore della palette un poco meno saturo (`fumetto_saturazione`
  0,86), sbiadito verso la carta (`fumetto_sbiadito` 0,12) e più caldo (`fumetto_caldo`). La prova di stile lo faceva
  a tutto schermo leggendo lo schermo; qui materiale per materiale, senza leggere niente.
- **Due toni.** Il colore in ombra (il colore × `fumetto_ombra`) con tutte le righe va in `EMISSION`; `light()` alza
  `DIFFUSE_LIGHT`, canale per canale, fin dove serve per arrivare al colore illuminato senza righe (una luce forte, il
  sole: colore × energia sopra `fumetto_luce_piena`) o al colore in ombra con le sole righe semplici (una luce debole:
  le lampade, le luci del buio). Le luci non si sommano: vale la più forte, come nel cartone. Il bordo dell'ombra è a
  `fumetto_soglia_luce` (N·L × attenuazione), mosso appena da un rumore attaccato al mondo. Niente `SPECULAR_LIGHT`
  (nel Compatibility esce convertito) e niente luce ambiente: nel fumetto l'`Environment` ha la luce ambiente a 0 e la
  carta come sfondo (`Stile._aggiorna_ambiente`). Le otto luci per mesh e la scelta delle lampade
  (`Edificio._aggiorna_luci`) sono quelle di prima.
- **Il sole gira con la vista** (`Stile.orienta_sole`, che `TelecameraGiocatore` chiama quando cambia l'imbardata;
  `Fumetto.SOLE_VISTA`): nel fumetto la luce viene sempre dall'alto, alle spalle di chi guarda e un po' da sinistra,
  come in una vignetta. I pavimenti e le due famiglie di pareti che si vedono sono in luce (N·L 0,41 e 0,53); in ombra
  e tratteggiato è quello che sta sotto e dietro. Con il sole fermo, in una vista su quattro tutte le pareti viste
  sarebbero tratteggiate. Nel cartone il sole resta quello di prima (`Stile.SOLE`). Le facce che il sole accende di
  sicuro non calcolano il tratteggio (`fumetto_al_sole`; `fumetto_sole.w` è 1 solo se il sole non fa ombre: in
  Forward+, con le ombre, una faccia rivolta al sole può stare all'ombra).
- **Il tratteggio** (`fumetto_tratteggio`): righe "/" a 52° (il semplice) e "\" a −38° (l'incrociato), sul piano
  dell'asse più vicino alla normale (sulle forme tonde due proiezioni sfumano l'una nell'altra), ogni 7,5 pixel e
  spesse 2 (`fumetto_passo`, `fumetto_spessore`, per uno schermo alto 1000 pixel), con lo spessore che cambia lungo la
  riga e qualche interruzione, come tirate a mano. **Densità costante sullo schermo, righe ferme sulla superficie**:
  il passo nel mondo è una potenza di 2 di 1 cm, fra due ottave sfumate (cambiando zoom metà delle righe svanisce
  piano invece di saltare); quanto si sposta il punto per un pixel lo dice la proiezione ortografica
  (`fumetto_passi_orto`), esatto, senza derivate dello schermo (quelle servono solo con una telecamera prospettica:
  foto e prove). Edificio e arredi hanno il tratteggio nel mondo (continua da un pezzo all'altro, e i pezzi fusi
  dell'Edificio non hanno uno spazio loro), le persone e le cose in mano nello spazio dell'oggetto (camminano e le
  righe vanno con loro). Quanto tratteggio: per variante (`FUMETTO_FORZA` in `cartone.gdshaderinc`) edificio e arredi
  pieno con l'incrociato, le persone (INTERO) 0,8 senza incrociato, gli oggetti delle regole posati (POSATO) 0,35;
  per colore (`fumetto_tratteggio_colore`, `Fumetto.REGOLE_COLORI`) la pelle 0,7, occhi e lenti niente, i quasi neri
  metà. Le superfici con luce propria (schermi, lampade, LED) hanno il colore pieno, senza righe.
- **Le teste dei pezzi tagliati** (`cartone_testa_fumetto`): come le sezioni nei disegni d'architettura, scure e
  tratteggiate fitte. Dentro un pezzo tagliato si vedono le sue facce di dietro (la SEZIONE, vedi «La vista
  isometrica»), in piedi e storte; le righe non stanno su di loro ma sul coperchio che il pezzo avrebbe alla quota del
  taglio, dove il raggio della vista lo attraverserebbe. Così sono le stesse su tutti i muri e gli arredi tagliati,
  dritte, ferme nel mondo, incrociate, a metà del passo dei materiali (`TESTA_PASSO` 0,5), sul colore del pezzo in
  ombra scurito ancora a metà (`TESTA_FONDO` 0,5: il muro verde e il materasso si riconoscono). Le teste restano dove
  sono: `TESTA_AVANTI`, `TAGLIO_FILO` e `TAGLIO_BORDO` non cambiano.
- **I vetri** (`cartone_trasparente.gdshaderinc`, `cartone_retino`): a retino come `fumetto_retino` della prova di
  stile, puntini in una griglia a 45° sul piano della faccia, ogni 4 pixel, attaccati alla superficie, più grossi quanto
  più il materiale è opaco, su un velo più leggero; colore piatto, senza luce. Si disegnano dopo le linee e ci si
  posano sopra. Le forme tonde trasparenti delle persone (bicchieri, bottiglie in mano) hanno la loro sagoma
  d'inchiostro dove la superficie gira di taglio; le lastre piane no (la linea la fa il telaio).
- **Le ombre di contatto** (`ombra_contatto.gdshader`: stessi dati per istanza, stesso quadrato, stesso materiale):
  dove la sfumatura passa una soglia (mossa da un rumore nel mondo) diventano una zona a due toni con le righe "/"
  dei materiali (sul pavimento in ombra coincidono), come le ombre portate della prova di stile. Il sole nel
  Compatibility non fa ombre: le ombre tratteggiate sotto i mobili e al piede dei muri sono loro.
- **Il velo delle stanze** (`velo_stanze.gdshader`): stesso stencil, stessa opacità; il colore è `fumetto_velo`, la
  carta di giorno e la notte al buio: le stanze in cui non si è sbiadiscono come una vignetta lasciata a matita. Le
  linee stanno sotto e sbiadiscono con la stanza; le sagome dei compagni stanno sopra, come prima.
- **Al buio** (`Stile.imposta_buio`): la carta diventa la notte (`Fumetto.CARTA_BUIO`), il tono delle ombre più scuro
  e freddo (`OMBRA_BUIO`), il velo scuro (`VELO_BUIO`); le luci di emergenza sono luci deboli: dove arrivano tolgono
  l'incrociato.
- **La grana della carta** (`src/stile/carta.gdshader`): un `CanvasLayer` di `TelecameraGiocatore` (strato
  `STRATO_CARTA` 14: sopra la scena, sotto i nomi sulle teste, 15, e il HUD, 20, che restano nitidi) con un
  `ColorRect` che schiarisce e scurisce appena (puntini, fibre, macchie larghe: i numeri di `fumetto_post`), senza
  leggere lo schermo né la profondità; attaccata al mondo (`ancora`: dove cade l'origine sullo schermo), così spostando
  la vista la carta va con il disegno invece di sembrare un vetro sporco.
- **L'evidenziatura** (`evidenzia_bordo.gdshader`): il contorno arancio della cosa a tiro ora è trasparente e non
  scrive la profondità (uno scafo gonfiato opaco faceva tirare alle linee un bordo nero intorno); il disegno è lo
  stesso. In `evidenzia_bordo.gdshaderinc` l'altezza della vista prende il valore assoluto di
  `PROJECTION_MATRIX[1][1]` (vedi «La proiezione rovesciata»).
- **Le linee d'inchiostro** (`src/stile/linee.gd`, `linee.gdshader`): sotto.

### Le linee d'inchiostro

Un quadrato a tutto schermo figlio della `Camera3D` della vista isometrica (`TelecameraGiocatore.aggiorna_stile`;
`render_priority` −100: dopo le ombre di contatto, −128, e prima di vetri, evidenziatura, aloni, velo e sagome) che
legge **solo la profondità della scena opaca** (`hint_depth_texture`, `texelFetch`) e ci disegna sopra l'inchiostro.
Per ogni pixel legge 16, 8 o 4 vicini fissi (qualità alta, media, bassa: 17, 9 e 5 letture con il centro; l'alta
legge i lati, le diagonali e otto salti del cavallo a 2,2 pixel); dai lati stima il piano tangente (per ogni asse la
differenza più piccola, cioè quella sulla stessa superficie) e per ogni vicino guarda:

- **sagoma**: il vicino sta dietro il piano di più di `salto` (3 cm) più un pixel di mondo (e un terzo di pixel in più
  per ogni pixel di distanza): il pixel è sull'oggetto davanti e si annerisce se la linea, larga `sagoma` (5 pixel)
  per il 70 % dentro l'oggetto, arriva fin lì; contro la carta più larga (`contorno_esterno` 1,6). Se due vicini
  opposti stanno tutti e due dietro, il pixel è su una cosa sottile (sbarre, tubi, gambe, ringhiere) e la linea è
  `sottile` (2,2 pixel): la regola delle cose sottili della prova di stile senza bisogno del nome, anche per le
  inferriate fuse nel pavimento;
- **dietro una sagoma**: il vicino sta davanti, e il pixel prende al più `fuori` (1 pixel) d'inchiostro: il 30 % della
  linea sporge dall'oggetto davanti;
- **piega**: con due vicini opposti sulla stessa superficie, l'angolo fra le due pendenze passa 24°–37°
  (`piega_da`–`piega_a`): uno spigolo vivo, il mobile sul pavimento, lo spigolo di un muro. Senza buffer delle normali
  le pieghe vengono dalla profondità; l'arcotangente delle pendenze non fa pieghe finte sulle facce viste di taglio e
  lascia sotto la soglia le sfaccettature delle cose tonde. Le pieghe sono al 90 %, e da zoom 12 a 30 calano fino al
  45 % (le sfaccettature delle persone lontane sono di un pixel o due).

Lo spessore va con l'altezza dello schermo e con lo zoom (`Linee.spessore_di`: pieno a 9 m, 0,81 a 12, 0,41 a 30, fino
a 1,15 da vicino): a zoom 30 le persone, alte una trentina di pixel, restano colorate e non diventano macchie. Le linee
sono «a mano» anche ferme: un tremolio di 0,8 pixel (`TREMOLIO`) e lo spessore che cambia del 35 % lungo la linea,
con un rumore attaccato al mondo (dove cade l'origine sullo schermo: spostando la vista il rumore va con il disegno, e
le linee non ci scivolano sopra); il registro sposta tutte le linee di un pixel rispetto ai colori, come una stampa
fuori registro. Con «Linee che tremano» il rumore cambia 8 volte al secondo (`RIBOLLIO`): le linee ribollono come in
un cartone animato disegnato a mano.

Le scritte e le decalcomanie stanno a pochi millimetri dalla superficie, sotto `salto`: niente linea (la regola
«scritta|tacche|Righe»). Con una telecamera prospettica (foto e prove con una telecamera loro) il quadrato non disegna
niente; sul server senza schermo (`DisplayServer` «headless») le linee e la grana non ci sono proprio.

**Perché non sfarfalla.** L'occlusione ambientale a schermo che sulla Radeon sfarfallava (ef358a6) leggeva la
profondità prospettica di allora, non lineare, con campioni a spirale ruotati a caso, e faceva la media sui quadretti
2 × 2 con le derivate. Qui la proiezione è ortografica: la profondità è lineare, a 24 bit su 120 m (un passo ogni
7 µm), e uguale in tutto lo schermo; i vicini sono sempre gli stessi, a distanza intera, letti con `texelFetch` (niente
filtri, niente derivate, niente campioni a caso, niente lettura dello schermo); le soglie sono in metri e in pixel,
fisse. La decisione di un pixel dipende solo da quei vicini: se la telecamera si sposta di un niente una linea può
spostarsi di un pixel con il suo spigolo, ma non comparire e sparire. Il tremolio fermo è attaccato al mondo; il
ribollio è un movimento voluto, spento per impostazione.

**La proiezione rovesciata.** Nel Compatibility, disegnando verso un render target, `PROJECTION_MATRIX[1][1]` è
negativo (l'asse y è rovesciato). Tutto quello che ne ricava i metri per pixel prende il valore assoluto (le linee,
`cartone_punto`, `cartone_testa_fumetto`, le ombre di contatto, `evidenzia_bordo.gdshaderinc`): senza, da zoom 9 in
su le soglie delle linee venivano negative e lo schermo si riempiva d'inchiostro, e il contorno arancio spariva.

**Perché dalla profondità (A), e non con una seconda telecamera (B) o con gli scafi rovesciati (C).**

- *B, una telecamera gemella* in un `SubViewport` che ridisegna la scena (per esempio senza luci, o con il numero
  dell'oggetto come colore, per avere le linee di contatto e il peso della linea per oggetto) e una passata che legge
  la sua immagine: tutta la geometria due volte. Misurata (`misura_viste --gemella`: la gemella `DEBUG_DRAW_UNSHADED`,
  senza MSAA, che copia la telecamera a ogni fotogramma, con il fumetto senza linee): a zoom 12, nelle otto viste di
  «Quanto costa», 862 chiamate di disegno invece di 425 e 1 253 526 primitive invece di 617 017 (il doppio), +126 ms
  via software (le linee di A: +71 ms). E la passata che
  legge la gemella costa le stesse letture di A (più quelle del colore), con in più una seconda immagine grande come lo
  schermo da tenere al passo: il velo, le sagome, il taglio e gli strati per piano vanno rifatti uguali anche lì.
- *C, gli scafi rovesciati* (ogni mesh ridisegnata gonfiata, con le facce davanti scartate: il trucco dei cartoni
  senza passate a schermo): un secondo passo (`next_pass`) su tutti i materiali di Stile, cioè di nuovo tutta la
  geometria opaca: le chiamate e le primitive degli opachi un'altra volta, cioè per stima quasi il doppio come per la
  gemella (a zoom 12 da 425 verso 800 chiamate e da 617 000 verso 1,2 milioni di primitive; non misurato: vorrebbe un
  secondo materiale su tutti gli 86 materiali e varianti). E non basta: gli scafi fanno solo le sagome, non le pieghe (lo spigolo di un muro, il mobile
  contro il muro dietro, alla stessa profondità); sulle mesh a facce piatte (tutti i `.glb` e i pezzi fusi
  dell'Edificio, che hanno le normali divise sugli spigoli) gonfiare lungo la normale apre fessure in ogni spigolo;
  le sbarre di 2 cm e le ringhiere andrebbero gonfiate meno, per nome, che i pezzi fusi non hanno; dove un mobile
  poggia sul pavimento lo scafo finisce sotto il pavimento e la linea di contatto manca; lo scafo va tagliato come il
  pezzo e trattato come lui dal velo, dalle sagome e dagli strati per piano.
- *A* costa un quadrato (una chiamata di disegno, 2 triangoli) e 17, 9 o 5 letture per pixel, nessuna geometria in più,
  e si spegne con un'opzione. Il rischio è quello di ogni lettura della profondità sulla Radeon (vedi sotto): per
  questo è l'unica cosa che legge un buffer, e si spegne.

### Le regole

`Fumetto.REGOLE` sono le regole sui nomi della prova di stile (`REGOLE` di `stile/fumetto.gd`), con gli stessi nomi.
Lì ogni oggetto aveva i suoi parametri per istanza (peso della linea, tratteggio, incrociato, spazio del tratteggio),
messi all'import secondo il nome del nodo; qui l'Edificio è fuso per piastrella e per materiale, gli arredi
condividono le mesh unite, persone e oggetti hanno le loro varianti dei materiali: i nomi non arrivano agli shader. Ogni
regola è fatta da un meccanismo che non ha bisogno del nome (il campo `come`):

| Regola (nome) | Linea | Tratteggio | Come |
|---|---|---|---|
| edificio `^A(1\|2\|13…)_`, `muro`, `pavimento` | normale | pieno, incrociato, nel mondo | materiali BASE e SEZIONE |
| sottili: cancelli, inferriate, sbarre, grate, scale, sedie… | sottile | pieno, nel mondo | la passata delle linee riconosce le cose sottili dalla forma |
| `^L\d+_` oggetti delle regole | grossa → normale | 0,35, niente incrociato | variante POSATO |
| `^M\d+_` persone | normale | 0,8, niente incrociato, nell'oggetto | variante INTERO |
| `scritta\|tacche\|Righe$` | nessuna | quello della superficie | stanno sotto `salto` |

`Fumetto.REGOLE_COLORI` sono le `REGOLE_MATERIALI` della prova di stile sui colori della palette invece che sui nomi
dei materiali (le superfici unite non li hanno più): la pelle (`pelle_1…4`) 0,7, occhi e lenti (`bianco_occhi`,
`lente`, `vetro_lente`) niente, i quasi neri (luminanza sotto 0,2) metà. Le applica `fumetto_tratteggio_colore`.
Differenze dalla prova di stile: le linee grosse degli oggetti delle regole sono normali (la passata legge solo la
profondità e non sa di chi è un pixel: servirebbe un buffer con il numero dell'oggetto, che il Compatibility non ha);
le scritte prendono il tratteggio della superficie su cui stanno (lì non ne avevano: qui sono a filo e coprirebbero
le righe del muro).

#### Aggiungere una regola

1. Una voce in `Fumetto.REGOLE` (nome, linea, tratteggio, incrociato, mondo, `come`, `esempi`). `Fumetto.regola(nodo)`
   cerca la prima regola sul nome del nodo e dei suoi antenati.
2. Farla fare a un meccanismo:
   - più o meno tratteggio per un gruppo di cose: una variante, come POSATO (un `#define` e il suo `FUMETTO_FORZA` in
     `cartone.gdshaderinc`, un `cartone_<variante>.gdshader` e un `cartone_colori_<variante>.gdshader` che lo
     definiscono prima di includere il corpo, la riga in `Stile._VARIANTI`, e chi la sceglie per quei nodi, come
     `Stile.intero_posato`);
   - per un colore della palette: una riga in `fumetto_tratteggio_colore` e la stessa in `REGOLE_COLORI`;
   - la linea: niente linea vuol dire stare entro `salto` (3 cm) dalla superficie; le cose sottili la prendono da sé.
     Uno spessore per oggetto non c'è (vedi sopra).
3. `test/stile/prova_fumetto.tscn` controlla che ogni nome in `esempi` prenda la sua regola, anche attraverso gli
   antenati, e che `REGOLE_COLORI` e lo shader abbiano gli stessi colori.

### Le opzioni

Nel pannello delle opzioni (`src/ui/menu/pannello_opzioni.gd`), salvate in `user://opzioni.cfg` come le altre
(`src/stile/opzioni.gd`):

- **Stile**: «Plastica lucida» (predefinito), «Fumetto» o «Cartone». `Stile.imposta_stile` cambia i parametri globali,
  l'ambiente e il sole e manda `stile_cambiato`; `TelecameraGiocatore.aggiorna_stile` accende o spegne linee e grana.
- **Linee d'inchiostro** (predefinito sì): spente, il fumetto resta tutto (colori, toni, tratteggio, retino, teste,
  ombre di contatto, grana) e **nessuna cosa legge più lo schermo o la profondità**: il quadrato delle linee non si
  disegna. Negli altri stili questa riga e la prossima non si vedono (lì le linee non ci sono).
- **Linee che tremano** (predefinito no): il ribollio, 0,8 pixel 8 volte al secondo. Spento perché muove tutto lo
  schermo otto volte al secondo anche a vista ferma, e a zoom 30 le persone piccole luccicano; il tremolio fermo, a
  mano, resta. Si accende solo con le linee.
- **Qualità**: oltre a quello di prima, le linee: alta 17 letture per pixel (sagome piene), media 9 (sagome più
  sottili: i salti del cavallo mancano), bassa 5 (linee di un paio di pixel).

### Quanto costa

**Letture per pixel** (a tutto schermo): prima 0; con le linee 17 (alta), 9 (media), 5 (bassa), tutte della
profondità, più la copia della profondità che il renderer fa una volta per fotogramma per darla allo shader; con le
linee spente 0. Nessuna lettura dello schermo. I materiali non leggono texture nuove: il tratteggio, il retino, le
teste e la grana sono conti (rumore e righe), più lunghi di quelli del cartone.

**Chiamate di disegno, primitive, ms** (`misura_viste --isometrica --zoom 6|12|30 --vista sala_comune,cella_giocatori,
mensa,corridoio_ala_b,officina,lavanderia,uffici_p1,cortile`: otto viste, la media; llvmpipe, 1600 × 900, qualità alta;
«prima» è il commit di partenza, misurato nella sua cartella). Con `--ferma` (niente persone: le chiamate sono
esatte e le versioni si confrontano pixel per pixel):

| zoom | | chiamate (max) | primitive | ms llvmpipe |
|---|---|---|---|---|
| 6 | prima | 164 (227) | 343 322 | 304 |
| 6 | fumetto senza linee | 165 (228) | 343 324 | 381 (+25 %) |
| 6 | fumetto | 166 (229) | 343 326 | 453 (+49 %) |
| 12 | prima | 424 (566) | 617 015 | 436 |
| 12 | cartone (com'era, in questa versione) | 424 (566) | 617 015 | 440 |
| 12 | fumetto senza linee | 425 (567) | 617 017 | 535 (+23 %) |
| 12 | fumetto | 426 (568) | 617 019 | 607 (+39 %) |
| 12 | fumetto senza linee + telecamera gemella (B) | 862 (1158) | 1 253 526 | 661 (+52 %) |
| 30 | prima | 1087 (1344) | 1 058 791 | 490 |
| 30 | fumetto senza linee | 1089 (1345) | 1 059 739 | 581 (+19 %) |
| 30 | fumetto | 1090 (1346) | 1 059 741 | 664 (+35 %) |

Con la simulazione (38–54 persone, senza `--ferma`) le chiamate e le primitive sono le stesse più o meno quelle delle
persone che si spostano (a zoom 12: prima 507 e 724 503, fumetto 509 e 724 904, la gemella 958 e 1 460 847); i ms
(zoom 6, 12, 30) prima 338, 594, 521, fumetto senza linee 417, 660, 621, fumetto 499, 870, 697. La macchina delle
misure era condivisa (quattro processori, carico 7–12): fra due corse uguali i ms cambiano fino al 20 %; i rapporti
qui sopra, misurati in fila nello stesso quarto d'ora, sono quelli da guardare. In sintesi, sul disegno via software:
i materiali del fumetto +19–25 %, le linee un altro +13–19 % (70–85 ms su 1,4 milioni di pixel, 17 letture l'uno);
le chiamate e le primitive non cambiano (una chiamata e due triangoli per le linee, una per la grana). La gemella
raddoppia chiamate e primitive (+103 %) e costa da sola più delle linee (+126 ms contro +71) senza ancora la passata
che legge la sua immagine. Le linee secondo la qualità (zoom 12, `--ferma`, con e senza linee, una dopo l'altra):
alta +74 ms (603 contro 529), media +36 ms (491 contro 455: 9 letture, la scena 3D allo 0,85), bassa +16 ms (164
contro 148: 5 letture, allo 0,7). Su una scheda vera i conti dei materiali e le letture pesano molto meno che
via software; le chiamate di disegno (il costo del processore, quello che conta di più nel Compatibility) restano
quelle di prima.

### Lo sfarfallio

Misurato con `foto_sfarfallio` (vedi «Superfici che si contendono i pixel»; le linee che tremano sono sempre spente
lì), nella partita vera con il velo e la qualità alta, in dieci zone (cella C3, sala comune e sala comune est, mensa,
cucina, officina, corridoio dell'Ala D, lavanderia, ballatoi, uffici) con la prima vista a zoom 12 e la terza a zoom
30, venti viste, tre volte: il cartone, il fumetto con le linee, il fumetto senza linee.

| | cartone | fumetto | fumetto senza linee |
|---|---|---|---|
| ASSE: pixel sfarfallanti (cambiati) | 1703 (2699) | 1375 (3253) | 1857 (3066) |
| LATO: pixel sfarfallanti (cambiati) | 9 980 (596 729) | 26 886 (1 494 814) | 17 778 (708 438) |

- *Lungo l'asse* (cambia solo la profondità: lo sfarfallio vero, quello delle superfici che si contendono i pixel)
  il fumetto non aggiunge niente: i grossi gruppi sono gli stessi nei tre casi e sono le persone della simulazione
  che si muovono durante la serie (negli uffici a zoom 12 circa 800 pixel nei tre casi, nella sala comune da 3 a 550
  secondo dove sono), la piastra della cucina C3 (55 pixel nei tre casi, l'orlo contro il piano: c'era) e qualcosa
  nella cella C3 a zoom 30 (70–90). Con le linee, dove c'era già una colonna di un pixel lungo uno spigolo verticale
  (lo spigolo cade a metà di un pixel, vedi «Superfici che si contendono i pixel») la linea che lo segue la allarga (il pianerottolo della S4, 72
  pixel contro 9). Uno solo è nuovo: lungo il vetro paraschizzi del banco della mensa C2 (78 pixel nella prima vista
  a zoom 12, 0 nel cartone e senza linee; rifatto con `--superfici`, sempre 78): la lastra di vetro entra nell'orlo
  d'acciaio e le sue facce stanno a 0,005–0,011 mm dall'acciaio lungo la riga dove lo attraversano, così il vetro,
  trasparente, ora passa e ora no davanti all'orlo. Succedeva anche prima, ma sull'acciaio chiaro il colore cambiava
  meno della soglia; sopra la linea d'inchiostro dell'orlo si vede. È un caso dei veli trasparenti a filo di un opaco
  («Superfici che si contendono i pixel», «Quello che resta»: «va e viene solo la tinta»); il rimedio è nel modello (C2: la lastra che finisce
  sotto l'orlo invece di entrarci), non nelle linee.
- *Di lato* (la telecamera che segue il personaggio, spostamenti di frazioni di pixel) i pixel che cambiano sono di
  più perché ci sono più righe: le righe del tratteggio, sottili e sfumate sui bordi, si spostano con la superficie
  di frazioni di pixel e cambiano un poco a ogni passo, e lo strumento le conta come «sfarfallanti»; le linee
  d'inchiostro, che non sono sfumate in base alla posizione, saltano di un pixel con il loro spigolo. È il disegno
  che si muove con il mondo, non qualcosa che compare e sparisce: la sequenza della camminata (`foto/cammina_iso_*`,
  12 fotogrammi, A che cammina e la telecamera che lo segue) messa allineata al mondo non mostra righe che scivolano
  sulle superfici.

### Quello che non c'è

- **Le storture** (la prova di stile spostava i vertici con un rumore del mondo, `fumetto_stortura` 0,08 m, più quelle
  fitte delle sbarre e quelle proprie delle cose che si spostano): a 0, cioè tolte. Il gioco è fatto di cose
  che si toccano su un piano: le decalcomanie a pochi millimetri dai muri, le ombre di contatto 3–4 mm sopra i
  pavimenti, le teste del taglio a `TESTA_AVANTI` (0,1 mm) dalle facce che toccano, le facce orizzontali a
  `TAGLIO_FILO` sotto la quota. Spostare i vertici con un rumore del mondo li sposta di quantità diverse sulle due
  superfici: un poligono grande (un pavimento di qualche metro) interpola lo spostamento in modo lineare fra i suoi
  vertici, uno piccolo (la decalcomania, il quadrato dell'ombra) lo prende punto per punto; anche con un rumore
  morbido e ridotto a un decimo (8 mm) la differenza arriva ai millimetri, dieci e cento volte i margini qui sopra, e
  tornerebbero lo sfarfallio e le cose sepolte (lo sfarfallio delle teste è stato tolto proprio con margini di 0,1
  mm). In più collisioni, taglio, velo, sagome e cursore sono fatti sulle forme dritte. Il tremolio delle linee
  dà la mano libera senza toccare le forme.
- **Il buffer delle normali** e **la lettura dello schermo**: il Compatibility non ha il primo, e la seconda non serve
  (i colori da stampa sono nei materiali, la grana non legge niente). Le pieghe vengono dalla profondità, le linee di
  contatto fra due oggetti alla stessa profondità (i piedi del letto sul pavimento) vengono dalle pieghe.
- **Le ombre tratteggiate del sole**: nel Compatibility il sole non fa ombre; le fanno le ombre di contatto.
- **Le linee con una telecamera prospettica** e **sul server senza schermo**: niente (le foto con una telecamera loro
  mostrano i materiali del fumetto senza linee).
- **Lo spessore della linea per oggetto** (sottile, normale, grossa per nome): solo «sottile», dalla forma.

### Che cosa spegnere su una Radeon

Rispetto a prima, la sola cosa che legge un buffer dello schermo è il quadrato delle linee (la profondità; nessuna
lettura dello schermo, nessun buffer delle normali): spegnendo **Linee d'inchiostro** non resta niente che legga la
profondità o lo schermo, e il resto del fumetto è fatto nei materiali come il cartone di prima. Nel Compatibility,
perché uno shader possa leggerla, il renderer copia la profondità dopo la scena opaca, una volta per fotogramma (con
l'MSAA 2× della qualità alta, quella risolta: provato con MSAA 0 e 2, le stesse linee): è la parte che un driver
potrebbe fare male, ed è quella che l'opzione toglie. **Stile → Cartone** torna esattamente al disegno di prima. La
qualità media e bassa leggono meno vicini (9 e 5).

### Prove e foto

- `test/stile/prova_fumetto.tscn` (senza schermo; con `strumenti/foto.sh` anche le parti che vogliono lo schermo): il
  ramo del fumetto in tutti gli shader di Stile (con gli `#include` espansi), che tutti i materiali e le varianti li
  usano, il
  velo e le ombre di contatto; che solo `linee.gdshader` legga la profondità e nessuno lo schermo, e che le linee usino
  `texelFetch` senza derivate; i parametri globali in `project.godot` uguali a `Fumetto`; gli esempi di `REGOLE` (anche
  attraverso gli antenati) e `REGOLE_COLORI` uguali allo shader; il sole che gira con la vista nel fumetto e resta
  fermo nel cartone; l'opzione `stile` e il segnale; la curva dello spessore; senza schermo né linee né grana; con lo
  schermo le linee figlie della camera con la loro priorità, le tre qualità, il ribollio, e che spente (o nel
  cartone) niente di visibile legga la profondità. `test/rifinitura/prova_opzioni.tscn` le opzioni nuove (predefinite,
  salvate, il pannello), `test/stile/prova_stile.tscn` e `test/rifinitura/prova_stile.tscn` l'ambiente nei tre stili.
- Le foto: `strumenti/foto.sh res://test/isometrica/foto_isometrica.tscn -- --velo [--stile cartone] [--senza-linee]
  [--tremano] [--qualita media] [--sequenza 12 --cammina 0.08]` (le sequenze: `foto/<prefisso>iso_<vista>_sNN.png`).
- Il costo: `misura_viste … --senza-linee`, `--stile cartone`, `--gemella`; lo sfarfallio: `foto_sfarfallio …
  --stile cartone`, `--senza-linee`.
