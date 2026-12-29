# Gioco evasione cooperativo 2

Gioco di evasione dal carcere con la vista isometrica, cooperativo, per 4 giocatori.
Qui dentro ci sono il **progetto del carcere** (planimetrie, vie di fuga, routine di detenuti e agenti con il loro
simulatore), i **modelli 3D** di oggetti e personaggi e, in `gioco/`, il **gioco** in Godot.

## Giocare

Il gioco è in `gioco/`, fatto con **Godot 4.7** (gratuito, [godotengine.org](https://godotengine.org)). È un MVP: c'è
tutto il carcere, con detenuti e agenti che seguono le loro routine, e una via di fuga, «Il cunicolo». Chi lavora ha in
mano quello che serve (il cuoco il mestolo e la pentola, il lavapiatti le pile di piatti, il falegname il listello), e
in mensa ognuno prende il suo vassoio dal banco, lo porta al tavolo, lo svuota e lo riporta al carrello.
Il disegno è nello stile «fumetto all'italiana» (linee d'inchiostro, ombre tratteggiate, la carta sotto); nelle
**Opzioni** si possono spegnere le linee o tornare al «Cartone» di prima (`gioco/ARCHITETTURA.md`, «Lo stile fumetto»).

1. Apri Godot, **Importa**, scegli `gioco/project.godot`. La prima apertura importa i modelli e ci mette qualche minuto.
2. Premi **F5** (o il triangolo in alto a destra) per avviare.
3. Uno dei giocatori sceglie **Ospita**: il gioco prova ad aprire da solo la porta sul router (UPnP) e mostra un
   **codice partita**. Gli altri scelgono **Entra** e scrivono il codice (oppure l'indirizzo IP di chi ospita).
   Se il router non collabora, chi ospita deve aprire a mano la porta **UDP 24565**, oppure si usa una rete privata
   virtuale tipo Tailscale o ZeroTier e ci si collega con l'indirizzo che dà quella.
4. Quando ci sono tutti, chi ospita fa partire la partita. I personaggi sono quattro, A B C D: con meno di quattro
   giocatori quelli liberi restano fermi, e con `Tab` si passa da uno all'altro.

Per avere un eseguibile da avviare con un doppio clic (e da passare a chi non ha Godot): in Godot, **Progetto →
Esporta**, scegli **Windows** (o Linux) e **Esporta progetto**; la prima volta Godot chiede di scaricare i modelli di
esportazione. Le impostazioni sono già in `gioco/export_presets.cfg`: un file solo, senza le prove. Da riga di comando:
`godot --headless --path gioco --export-release "Windows" export/Evasione.exe`.

Per una partita sempre accesa c'è anche il server senza schermo:
`godot --headless --path gioco -- --server [--porta 24565] [--senza-upnp]`.

| Tasto | Che cosa fa |
|---|---|
| `W A S D` | camminare (`W` è sempre verso l'alto dello schermo) |
| `Z` / `X`, rotella premuta | girare la vista di 90° (con la rotella premuta: un clic gira come `X`, trascinando di lato uno scatto ogni tanto; sul gamepad i dorsali) |
| rotella, `=` / `−` | avvicinare e allontanare la vista (sul gamepad la levetta destra) |
| cursore del mouse | passandoci sopra, una cosa con cui si può fare qualcosa si illumina e accanto al cursore compaiono il nome e le azioni («Avvicinati» se è lontana); se è a tiro, `E` agisce su di lei |
| `Maiusc` / `Ctrl` | correre / accovacciarsi |
| `E` / `F` | azione sull'oggetto evidenziato (in arancio) / seconda azione |
| `G` / `Q` | posare quello che si ha in mano / scorrere fra mano e tasche |
| `Tab` | passare a un personaggio libero |
| `M` / `J` | mappa / taccuino degli indizi (in basso a destra c'è sempre la minimappa del piano dove sei) |
| `Invio` / `Esc` | chat / pausa |
| `F2` / `F3` | fotogrammi al secondo / coni di vista di agenti e telecamere (per le prove) |

**La via di fuga si gioca dall'inizio alla fine**: diciotto passi, dal piede di porco dell'officina al portone, con i
modi di fallire (allarme, richiamo, perquisizione) e la schermata di vittoria quando tutti e quattro sono sulla strada.
In meno di quattro si gioca lo stesso: dove servono due persone (la botola) basta un personaggio libero fermo accanto.
L'obiettivo compare la prima mattina e resta in cima al taccuino (`J`). Se un agente ti richiama, fermati e lasciati
perquisire: corre più di te, e chi scappa fa scattare l'allarme. Dai corridoi si vede dentro le stanze attraverso le
inferriate (e da dentro si vede chi passa): se vedi un agente fra le sbarre, lui vede te. In officina ogni attrezzo che
si vede è vero: si prende dal pannello a sagome, dai banchi, dalla rastrelliera, dallo scaffale e dal carrello, si posa,
si dà e si rimette al suo posto; sul pannello, preso un attrezzo, resta la sua sagoma vuota.

Se il gioco va a scatti, nel menu **Opzioni** (dal menu iniziale o dalla pausa) si sceglie la qualità grafica
**Alta / Media / Bassa**, la risoluzione della scena, schermo intero, sincronia verticale, lo zoom con cui comincia la
vista e se mostrare la minimappa, e nella pagina **Suoni** i volumi (generale, effetti, interfaccia, ambiente) e se
tacere quando la finestra non è in primo piano; le scelte restano salvate. Le persone non hanno voce: quello che
dicono si legge. La grafica usa OpenGL (il
renderer «Compatibility» di Godot), che va anche sulle schede integrate e sui portatili non recenti.

Le regole stanno in [`gioco/REGOLE.md`](gioco/REGOLE.md) (con la via di fuga passo per passo: non leggerla se vuoi
scoprirla giocando), l'organizzazione del codice in [`gioco/ARCHITETTURA.md`](gioco/ARCHITETTURA.md).

## Che cosa c'è

### `planimetrie/` — le piante, da aprire nel browser

Sono pagine normali: si scaricano e si aprono con un doppio clic.

| File | Che cos'è |
|---|---|
| `1-carcere-quattro-livelli.html` | Il carcere intero: un edificio a corte di 54 × 44 m su quattro livelli (sotterraneo, piano terra, primo piano, tetti), con la sezione e l'elenco di scale, montacarichi e condotti che uniscono i piani. |
| `2-stanze-in-dettaglio.html` | 29 tavole, una per stanza (o gruppo di stanze piccole), ritagliate dalle piante del file 1: stesse misure, stesse porte. Ogni tavola dice dove sta la stanza, com'è nella realtà e che cosa ci si può fare in gioco. |
| `3-stanze-tipo-prima-bozza.html` | La prima bozza: 12 stanze di carcere "tipo", non legate a un edificio preciso. Serve come riferimento, le misure non coincidono con quelle dei file 1 e 2. |
| `4-vie-di-fuga.html` | Le quattro vie di fuga (cunicolo, tetti, furgone, finestra dell'officina) raccontate a tavole, una per passo, sulle piante del file 1: dove sta ogni giocatore, che cosa prende, dove lo porta. La via 1 e le regole comuni sono scritte come sono nel gioco; le altre tre sono ancora solo progetto. |
| `5-routine-detenuti-agenti.html` | Le routine: orario della giornata, mansioni in loop, tempo libero, mensa, ora d'aria, ronde e posti degli agenti, visite, reazioni al rumore. In cima c'è il simulatore: 44 detenuti e 13 agenti che si muovono sulle piante dei quattro livelli; un clic lancia un oggetto rumoroso, un pulsante fa arrivare un visitatore. |

Le misure sono quelle vere di un carcere. Per un gioco con quattro personaggi conviene
ingrandire tutto di 1,3–1,5 volte, o almeno portare i corridoi a 2,5 m e le porte a 1,2 m.

### `suoni/` — i suoni del gioco

647 suoni gratuiti in OGG (14 MB), divisi per uso: `passi/` (per superficie: cemento, metallo, piastrelle,
ghiaia…), `porte/` (aprire, chiudere, sbattere, cigolii, serrature e chiavi, porte elettriche), `oggetti/`
(prendere e posare, cadere, cucina e mensa, attrezzi), `lanci/`, `interfaccia/`, `allarmi/`,
`macchine-elettronica/`, `esplosioni/`.

- `CREDITI.md` — da dove viene ogni suono e con che licenza. Quasi tutti sono CC0; solo una parte dei passi
  va citata nei crediti del gioco, e lì c'è la riga pronta.
- `FONTI.md` — altri siti dove cercare suoni gratuiti, con le parole da cercare stanza per stanza.

È la raccolta da cui si sceglie: nel gioco entrano solo i suoni usati, copiati in `gioco/suoni/` (316 file, 6,8 MB)
da `strumenti/suoni_copia.py` secondo `gioco/dati/suoni.json`, insieme a qualche rumore di fondo sintetizzato da
`strumenti/suoni_sintesi.py` (ronzii, macchine, campanella, fischietto: nella raccolta non c'erano). I crediti di quelli
usati e l'elenco dei suoni che mancano sono in `gioco/suoni/CREDITI.md`; come funziona e come aggiungerne uno in
`gioco/ARCHITETTURA.md`, «I suoni».

### `strumenti/` — i programmi che disegnano le piante

Servono solo a chi vuole cambiare le piante. Ogni stanza è descritta in metri dentro questi file:

- `lib.js` — gli attrezzi da disegno (muri, porte, arredi, quote).
- `gen2.js` — il carcere su quattro livelli (file 1).
- `gen3.js` — le stanze in dettaglio (file 2). Usa gli stessi muri di `gen2.js`.
- `gen.js` — la prima bozza (file 3).
- `gen4.js` — le vie di fuga (file 4). Ogni passo è un ritaglio delle piante di `gen2.js` con sopra giocatori, percorsi e oggetti.
- `gen5.js` — la pagina delle routine (file 5), scritta a partire dai dati delle routine.
- `arredi-cortile.js` — canestri, panche, panche piane e sbarre del cortile: li disegnano `gen2.js` e `gen3.js` e li usa la simulazione.
- `inferriate.js` — le inferriate fra i corridoi e le stanze: l'elenco è qui. Nelle tavole di `planimetrie/` sono un
  segno sopra il muro; in `gioco/dati/piante.json` le aggiunge `esporta-godot.js`, tagliando il muro.
- `segni-gioco.js` — quello che il gioco ha aggiunto e che le tavole fanno vedere: le inferriate, gli estintori e i
  cestini (questi presi da `gioco/dati/arredi.json`). Lo usano `gen2.js` e `gen3.js`; la geometria delle piante non cambia.
- `style.css`, `style2.css`, `style3.css` — colori e caratteri delle pagine.
- `planimetrie.sh` — rifà le tavole 1, 2, 4 e 5 di `planimetrie/` dai generatori, con l'intestazione delle pagine pubblicate: `bash strumenti/planimetrie.sh`.

### `strumenti/routine/` — le routine e il simulatore

- `dati.js` — **qui si cambiano le routine**: orario, luoghi, mansioni, attività di tempo libero e dell'ora d'aria, agenti, ronde, rumori, visite.
- `motore.js` — muove le persone: percorsi su una griglia da 25 cm ricavata dalle piante, comportamenti a pila con interruzione e ripresa.
- `prova.js` — controlla che ogni luogo sia raggiungibile e simula una giornata intera (pasti, ora d'aria, notte, un rumore, tre visite). `node strumenti/routine/prova.js`
- `interfaccia.js`, `stile.css` — il simulatore nella pagina 5.

Per rifare una pagina dopo una modifica: `node strumenti/gen2.js` (serve Node.js). Il programma riscrive la
pagina in `planimetrie/` e ne lascia una copia del solo contenuto accanto a sé, nella cartella `strumenti/`.
Fa eccezione `gen.js` (la prima bozza), che scrive solo la copia.

Le piante sono descritte due volte: in `gen2.js` per il carcere intero e in `gen3.js` per le tavole di dettaglio.
Un muro spostato va spostato in tutti e due; poi si rifanno tutte le pagine e si rilancia la prova delle routine,
perché un arredo nuovo può chiudere un passaggio:

```bash
node strumenti/gen2.js && node strumenti/gen3.js && node strumenti/gen4.js && node strumenti/gen5.js && node strumenti/routine/prova.js
```

### `asset/` — gli oggetti 3D, fatti in Blender

Tutti gli oggetti dell'elenco più quelli aggiunti per il gioco, 151 voci in 11 categorie, con lo stile approvato sulle prime quattro: grafica
da cartone, forme semplici e arrotondate, colori pieni, niente texture. Le misure sono quelle vere delle
planimetrie, in metri; gli oggetti da raccogliere più piccoli di 15 cm sono ingranditi (fino al doppio) perché si
leggano da lontano.

| Codici | Che cosa sono |
|---|---|
| A1–A31 | Pezzi dell'edificio: muri a moduli, pavimenti, porte, cancelli, finestre (anche con l'inferriata segata), serranda, portone, scale, ballatoi, lucernari, botole, condotti, cunicolo, scivolo, montacarichi, muro di cinta, scarico nascosto fra due celle; per il gioco: A28 botola del cunicolo, A29 grata del posto agente, A30 inferriata della portineria, A31 chiudiporta |
| B1–B15 | Celle, isolamento con il posto agente, sala comune, box agenti, docce dei detenuti con lavabi, asciugamani e ripostiglio delle pulizie, fantoccio nel letto, fornelletto e TV in cella |
| C1–C12 | Mensa con la postazione dell'agente, cucina, dispensa, carrelli d'acciaio, furgone con lo specchio d'ispezione, quadro elettrico |
| D1–D12 | Officina, sala visite, perquisizione, controllo visitatori, portineria; D10 gli arredi dell'officina (sgabelli, scaffale e rastrelliera dei materiali, carrello del tecnico, cassone dei pezzi finiti, scrivania e sedia del capo d'arte), D12 il pannello a sagome degli attrezzi (dodici sagome con il loro piolo, senza gli attrezzi), D11 la sagoma del piede di porco sullo stesso pannello |
| E1–E11 | Infermeria, biblioteca, matricola, posta con il controllo e il registratore delle telefonate, spaccio |
| F1–F17 | Sala controllo con le radio, armeria, spogliatoio, bagno e docce degli agenti, ristoro con i microonde e il frigo, comandante, archivio, direttore, uffici |
| G1–G10 | Sotterraneo: centrale termica, quadro generale, lavanderia, deposito, gruppo elettrogeno, pompe del cunicolo; G9 quadro di scambio, G10 borsa del tecnico |
| H1–H6 | Cortile con il campo e la sbarra, tetti, altana con il faro, strada |
| I1–I7 | Elementi che si ripetono: telecamere, lettori di badge, luci, estintori e cartelli; I5 i cartelli della via di fuga 1, I6 la traccia sul pavimento, I7 il corredo dei soffitti (plafoniere, condotti dell'aria, ventole) |
| L1–L25 | Oggetti da raccogliere per l'inventario (anche corda calata, mazzi di chiavi, pranzi al sacco, cibo scaduto e biancheria); L19 piede di porco, L20 fermaporta, L21 lassativo, L22 i pranzi nel frigorifero, L23 borsa del ghiaccio; L24 gli oggetti che i detenuti hanno in mano mentre lavorano e mangiano (vassoi della mensa nei quattro stati del pasto, piatti, casse, attrezzi di cucina, pulizie, lavanderia e officina, libri, il portavassoi vuoto: li mostra il gioco; in officina martello, pialla, listello e carta vetrata si raccolgono anche); L25 gli attrezzi e i materiali dell'officina (sega, trapano a mano, chiave inglese, pinze, scalpello, squadra, metro, morsetto, nastro isolante, tavola, scatola di viti, barattolo di vernice, guanti, registro) |
| M1–M5 | Personaggi in stile figurina-giocattolo (testone, corpo a fagiolo, gambe corte), tutti nello stesso stile: i 4 detenuti giocabili con i travestimenti (abiti propri, lavorante, cuoco, agente, medico); M2 tre agenti (l'agente, il giovane, la donna); M3 sei personaggi non giocanti; M4 dodici detenuti e M5 cinque agenti e il portiere, per popolare il carcere, diversi per età, corporatura, pelle, capelli, barba e abiti. Alti 1,45–1,72 m alla cima del cranio; nel gioco hanno scheletro e animazioni (`blender/esporta_personaggi.py`) e la statura `Mondo.SCALA_PERSONE` (0,86: 1,25–1,48 m) |

| Cartella | Che cosa c'è |
|---|---|
| `anteprime/` | Le immagini degli oggetti. `tavola-A.png` … `tavola-M.png` mostrano una categoria per volta; `insieme.png` mette porta, letto, telecamera e chiave accanto a una sagoma alta 1,75 m e a tutti i personaggi M1–M5, con le braccia giù. |
| `modelli/` | Per ogni voce il `.blend` da aprire in Blender e il `.glb` (glTF 2.0) da importare nel motore di gioco. In `personaggi/` un `.fbx` per ogni personaggio, da dare all'auto-rig di Mixamo. |
| `blender/` | Gli script che costruiscono gli oggetti, uno per voce; `comune.py` con la palette e gli attrezzi; `personaggi.py` con il corpo dei personaggi; `STILE.md` con le regole da seguire per farne di nuovi. |

L'ombra a bande delle anteprime imita lo shader del gioco: nei `.glb` ci sono solo forme e colori, l'effetto
cartone lo fa il motore. I contorni neri si vedono solo nelle anteprime: nel gioco non ci sono. Le parti che si muovono (porte, ante, cassetti, sportelli, coperchi,
leve, pulsanti, volantini, la testa delle telecamere e del faro) sono oggetti separati con il perno già al posto
giusto, e dietro ogni anta c'è un vano vero; in testa a ogni script c'è scritto come si muovono. Lenzuola, coperte,
asciugamani e divise sono oggetti separati che si possono prendere. I personaggi sono in T-pose, senza scheletro.

Per rifare tutto dopo una modifica serve Python 3.13 con il modulo di Blender (`pip install bpy`):
`python asset/blender/genera.py` rifà tutto e le tavole (ci vuole circa un'ora); `python asset/blender/genera.py B1`
una voce sola, `python asset/blender/genera.py C` una categoria. Con Blender installato:
`blender -b -P asset/blender/genera.py -- B1`.

`suoni_sintesi.py` sintetizza i rumori di fondo che
nella raccolta mancano (in `gioco/suoni/sintesi/`) e `suoni_copia.py` porta nel gioco i suoni usati e ne misura il
volume (numpy e ffmpeg; vedi `gioco/ARCHITETTURA.md`, «I suoni»).

## Il carcere in breve

Quattro ali attorno a un cortile di 28 × 22 m:

- **Ala A (nord)** — blocco celle su due piani, 32 celle doppie attorno a una sala comune a doppia altezza. Sotto, l'isolamento.
- **Ala B (ovest)** — mensa, cucina, dispensa e baia di carico. Ha un piano solo: il suo tetto basso è la scorciatoia fra le altre ali.
- **Ala C (est)** — infermeria, biblioteca e matricola a terra; sopra, armeria, spogliatoio e ristoro degli agenti.
- **Ala D (sud)** — officina, sala visite e ingresso a terra; sopra, archivio, direttore e uffici.

Nel sotterraneo: lavanderia, deposito, centrale termica, gruppo elettrogeno e un cunicolo che arriva fin sotto la portineria.

Nell'atrio d'ingresso, accanto al portone, c'è il bagno di guardie e visitatori. Al primo piano l'area bagni del
personale sta fra gli uffici e la scala S3. La sala ristoro degli agenti occupa il fondo dell'Ala C, con il frigorifero
dei pranzi e i microonde; l'ufficio del comandante è un piccolo volume sul tetto basso dell'Ala B, contro l'Ala A.
Il posto agente dell'isolamento ha una grata sul corridoio di servizio del sotterraneo, che in fondo ha una telecamera.
Quasi tutte le stanze che danno su un corridoio hanno un'inferriata (sbarre senza vetro) da cui chi passa
vede dentro, segnata anche sulle piante: non i gabinetti, i ripostigli, i locali dei contatori e del gruppo elettrogeno; alle docce e nello
spogliatoio degli agenti è una feritoia alta.

## Le routine in breve

- **Orario**: sveglia e conta alle 7, tre pasti in mensa in due turni, lavoro e tempo libero, un'ora d'aria alle 10:30, visite fra le 14:30 e le 16:30, conta e chiusura alle 21.
- **Lavoranti**: 17 detenuti ripetono un ciclo (cuochi, lavapiatti, scaricatori, pulizie, lavanderia, biblioteca, spaccio, officina) che consuma e riempie scorte condivise.
- **Agenti**: 7 a posti fissi (box, sala controllo, TVCC, portineria, isolamento, due altane) e 6 di pattuglia, con venti minuti di pausa nella sala ristoro a orari fissi. Il portiere pranza dalle 13 alle 14 e lo sostituisce la pattuglia delle Ali C e D.
- **Sotterraneo**: ci scendono solo i due della lavanderia. Gli scaricatori mandano giù col montacarichi le casse del deposito; quando il furgone riparte, la lavanderia le porta sugli scaffali e l'agente del sotterraneo apre il gruppo elettrogeno e guarda.
- **Interruzioni**: un rumore manda la pattuglia più vicina *a piedi*; l'agente dell'isolamento esce a vedere ma non si allontana più di 12 m. Un visitatore ferma due pattuglie per tutto il colloquio. Finita l'interruzione, ognuno riprende quello che stava facendo.

## Da sapere

Misure, arredi e nomi delle stanze sono plausibili per un gioco, ma non vengono dal progetto di un carcere vero.
