# Gioco evasione cooperativo 2

Gioco di evasione dal carcere in terza persona, cooperativo, per 4 giocatori.
Per ora qui dentro ci sono il **progetto del carcere** (le planimetrie) e i **modelli 3D** degli oggetti e dei personaggi. Il gioco vero non è ancora cominciato.

## Che cosa c'è

### `planimetrie/` — le piante, da aprire nel browser

Sono pagine normali: si scaricano e si aprono con un doppio clic.

| File | Che cos'è |
|---|---|
| `1-carcere-quattro-livelli.html` | Il carcere intero: un edificio a corte di 54 × 44 m su quattro livelli (sotterraneo, piano terra, primo piano, tetti), con la sezione e l'elenco di scale, montacarichi e condotti che uniscono i piani. |
| `2-stanze-in-dettaglio.html` | 28 tavole, una per stanza (o gruppo di stanze piccole), ritagliate dalle piante del file 1: stesse misure, stesse porte. Ogni tavola dice dove sta la stanza, com'è nella realtà e che cosa ci si può fare in gioco. |
| `3-stanze-tipo-prima-bozza.html` | La prima bozza: 12 stanze di carcere "tipo", non legate a un edificio preciso. Serve come riferimento, le misure non coincidono con quelle dei file 1 e 2. |

Le misure sono quelle vere di un carcere. Con la telecamera in terza persona e quattro personaggi conviene
ingrandire tutto di 1,3–1,5 volte, o almeno portare i corridoi a 2,5 m e le porte a 1,2 m.

### `strumenti/` — i programmi che disegnano le piante

Servono solo a chi vuole cambiare le piante. Ogni stanza è descritta in metri dentro questi file:

- `lib.js` — gli attrezzi da disegno (muri, porte, arredi, quote).
- `gen2.js` — il carcere su quattro livelli (file 1).
- `gen3.js` — le stanze in dettaglio (file 2). Usa gli stessi muri di `gen2.js`.
- `gen.js` — la prima bozza (file 3).
- `style.css`, `style2.css` — colori e caratteri delle pagine.

Per rifare una pagina dopo una modifica: `node strumenti/gen2.js` (serve Node.js). Il programma scrive il
contenuto della pagina accanto a sé, nella cartella `strumenti/`.

### `asset/` — gli oggetti 3D, fatti in Blender

Tutti gli oggetti dell'elenco, 131 voci in 11 categorie, con lo stile approvato sulle prime quattro: grafica
da cartone, forme semplici e arrotondate, colori pieni, niente texture. Le misure sono quelle vere delle
planimetrie, in metri; gli oggetti da raccogliere più piccoli di 15 cm sono ingranditi (fino al doppio) perché si
leggano da lontano.

| Codici | Che cosa sono |
|---|---|
| A1–A27 | Pezzi dell'edificio: muri a moduli, pavimenti, porte, cancelli, finestre (anche con l'inferriata segata), serranda, portone, scale, ballatoi, lucernari, botole, condotti, cunicolo, scivolo, montacarichi, muro di cinta, scarico nascosto fra due celle |
| B1–B15 | Celle, isolamento con il posto agente, sala comune, box agenti, docce dei detenuti con lavabi, asciugamani e ripostiglio delle pulizie, fantoccio nel letto, fornelletto e TV in cella |
| C1–C12 | Mensa con la postazione dell'agente, cucina, dispensa, carrelli d'acciaio, furgone con lo specchio d'ispezione, quadro elettrico |
| D1–D10 | Officina, sala visite, perquisizione, controllo visitatori, portineria |
| E1–E11 | Infermeria, biblioteca, matricola, posta con il controllo e il registratore delle telefonate, spaccio |
| F1–F17 | Sala controllo con le radio, armeria, spogliatoio, bagno e docce degli agenti, ristoro con i microonde e il frigo, comandante, archivio, direttore, uffici |
| G1–G8 | Sotterraneo: centrale termica, quadro generale, lavanderia, deposito, gruppo elettrogeno, pompe del cunicolo |
| H1–H6 | Cortile con il campo e la sbarra, tetti, altana con il faro, strada |
| I1–I4 | Elementi che si ripetono: telecamere, lettori di badge, luci, estintori e cartelli |
| L1–L18 | Oggetti da raccogliere per l'inventario (anche corda calata, mazzi di chiavi, pranzi al sacco, cibo scaduto e biancheria) |
| M1–M3 | Personaggi in stile figurina-giocattolo (testone, corpo a fagiolo, gambe corte): i 4 detenuti giocabili con i travestimenti, 3 agenti, 6 personaggi non giocanti |

| Cartella | Che cosa c'è |
|---|---|
| `anteprime/` | Le immagini degli oggetti. `tavola-A.png` … `tavola-M.png` mostrano una categoria per volta; `insieme.png` mette porta, letto, telecamera e chiave accanto a una sagoma alta 1,75 m. |
| `modelli/` | Per ogni voce il `.blend` da aprire in Blender e il `.glb` (glTF 2.0) da importare nel motore di gioco. In `personaggi/` un `.fbx` per ogni personaggio, da dare all'auto-rig di Mixamo. |
| `blender/` | Gli script che costruiscono gli oggetti, uno per voce; `comune.py` con la palette e gli attrezzi; `personaggi.py` con il corpo dei personaggi; `STILE.md` con le regole da seguire per farne di nuovi. |

Le anteprime restano in stile cartone (contorni neri e ombra a bande); nel gioco gli stessi `.glb` prendono lo
stile fumetto (vedi "Il gioco (Godot)"): nei `.glb` ci sono solo forme e colori, l'effetto lo fa il motore. Le parti che si muovono (porte, ante, cassetti, sportelli, coperchi,
leve, pulsanti, volantini, la testa delle telecamere e del faro) sono oggetti separati con il perno già al posto
giusto, e dietro ogni anta c'è un vano vero; in testa a ogni script c'è scritto come si muovono. Lenzuola, coperte,
asciugamani e divise sono oggetti separati che si possono prendere. I personaggi sono in T-pose, senza scheletro.

Per rifare tutto dopo una modifica serve Python 3.13 con il modulo di Blender (`pip install bpy`):
`python asset/blender/genera.py` rifà tutto e le tavole (ci vuole circa un'ora); `python asset/blender/genera.py B1`
una voce sola, `python asset/blender/genera.py C` una categoria. Con Blender installato:
`blender -b -P asset/blender/genera.py -- B1`.

## Il gioco (Godot)

Il progetto Godot sta nella radice del repository (`project.godot`). Serve **Godot 4.7** con il renderer
**Forward+**: Mobile e Compatibility non hanno il buffer delle normali che serve alle linee. Si apre da Godot con
Importa → `project.godot`; la prima volta Godot importa tutti i modelli di `asset/modelli/` e li mette già nello
stile. Per ora c'è solo lo stile, con due scene di prova.

Lo stile è il **fumetto all'italiana** (riferimento `asset/prove-stile/2-fumetto.png`, confronto con Godot in
`asset/prove-stile/godot-confronto.png`): colori piatti un po' sbiaditi, ombra a due toni con il tratteggio
diagonale (incrociato dove è più buio), linee d'inchiostro che tremano, carta.

| File | Che cosa fa |
|---|---|
| `stile/fumetto.gdshader` | Il materiale degli oggetti: colore, ombra a due toni, tratteggio, storture. |
| `stile/fumetto_retino.gdshader` | Vetri, acqua e trasparenti: una velatura del loro colore a retino. |
| `stile/fumetto_post.gdshader` | La passata a tutto schermo: linee, colori da stampa, carta. |
| `stile/fumetto_camera.tscn` | Il quadrato con la passata: va messo sotto ogni `Camera3D`. |
| `stile/ambiente_fumetto.tres` | L'`Environment` da usare: sfondo carta, niente luce d'ambiente (la mette lo shader). |
| `stile/fumetto.gd` | `Fumetto.applica(nodo)`: converte i materiali e mette i parametri agli oggetti. |
| `addons/stile_fumetto/` | Il plugin che chiama `Fumetto.applica` a ogni import di `.glb` e `.fbx`. |
| `prove/` | Le scene di prova: `prova_cella.tscn` (la cella della prova di stile) e `prova_modelli.tscn`. |

In una scena: la `Camera3D` con sotto `stile/fumetto_camera.tscn`, un `WorldEnvironment` con
`stile/ambiente_fumetto.tres` e le luci che servono, quante si vuole, con le ombre. Un sole o una lampada forte
toglie il tratteggio dove arriva; una luce debole schiarisce e toglie solo l'incrociato. Le luci non si sommano:
vale la più forte.

**L'aspetto di un oggetto** lo decide la tabella `REGOLE` in `stile/fumetto.gd`, sul nome del nodo o di un suo
genitore: peso della linea (nessuna, sottile, normale, grossa), quanto tratteggio e incrociato, quanto è storto,
tratteggio nel mondo per i moduli dell'edificio. `REGOLE_MATERIALI` toglie tratteggio a certi colori (pelle,
occhi). Dopo una modifica si reimportano i modelli (o si chiama `Fumetto.applica` sul nodo).

**I parametri:**

- per tutti i materiali insieme, in Impostazioni del progetto → Globali degli shader: `fumetto_passo` e
  `fumetto_spessore` (le righe del tratteggio, in pixel su uno schermo alto 1000), `fumetto_ambiente` (il tono
  delle ombre), `fumetto_soglia_luce` (dove cade il bordo dell'ombra), `fumetto_luce_piena` e
  `fumetto_luce_debole` (quanto forte dev'essere una luce per togliere tutto il tratteggio o solo l'incrociato),
  `fumetto_cielo` (1 all'aperto, 0 al chiuso), `fumetto_stortura` (in metri: quanto è storto il mondo),
  `fumetto_inchiostro` e `fumetto_carta`;
- le linee e la carta, nel materiale di `stile/fumetto_camera.tscn`: `sagoma`, `sagoma_sottile`, `sagoma_grossa`
  (spessori in pixel), `piega`, `contorno_esterno`, `distanza_piena`, `tremolio`, `ribollio`; `saturazione`,
  `sbiadito`, `registro`, `grana`.

Le immagini `asset/prove-stile/godot-*.png` si rifanno con
`godot --path . --resolution 1600x1000 res://prove/prova_cella.tscn -- --scatta` (e `res://prove/prova_modelli.tscn`);
con `-- --tempi` la cella misura quanto costa lo stile.

## Il carcere in breve

Quattro ali attorno a un cortile di 28 × 22 m:

- **Ala A (nord)** — blocco celle su due piani, 32 celle doppie attorno a una sala comune a doppia altezza. Sotto, l'isolamento.
- **Ala B (ovest)** — mensa, cucina, dispensa e baia di carico. Ha un piano solo: il suo tetto basso è la scorciatoia fra le altre ali.
- **Ala C (est)** — infermeria, biblioteca e matricola a terra; sopra, armeria, spogliatoio e ristoro degli agenti.
- **Ala D (sud)** — officina, sala visite e ingresso a terra; sopra, archivio, direttore e uffici.

Nel sotterraneo: lavanderia, deposito, centrale termica, gruppo elettrogeno e un cunicolo che arriva fin sotto la portineria.

## Da sapere

Misure, arredi e nomi delle stanze sono plausibili per un gioco, ma non vengono dal progetto di un carcere vero.
