# Gioco evasione cooperativo 2

Gioco di evasione dal carcere in terza persona, cooperativo, per 4 giocatori.
Per ora qui dentro ci sono il **progetto del carcere** (le planimetrie) e i **primi modelli 3D** degli oggetti. Il gioco vero non è ancora cominciato.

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

Prova di stile su quattro oggetti dell'elenco: **B1** letto a castello, **A3** porta della cella (telaio, blindo
con sportello, cancello a sbarre), **I1** telecamera a muro, **L1** chiave con etichetta. Grafica da cartone:
forme semplici e arrotondate, colori pieni, niente texture. Le misure sono quelle vere delle planimetrie, in metri.

| Cartella | Che cosa c'è |
|---|---|
| `anteprime/` | Le immagini degli oggetti; `tavola.png` li mostra tutti, `insieme.png` li mette accanto a una sagoma alta 1,75 m. |
| `modelli/` | Per ogni oggetto il file `.blend` da aprire in Blender e il `.glb` (glTF 2.0) da importare nel motore di gioco. |
| `blender/` | Gli script che costruiscono gli oggetti: un file per oggetto, più `comune.py` con la palette e gli attrezzi. |

I contorni neri e l'ombra a bande delle anteprime imitano lo shader del gioco: nei `.glb` ci sono solo forme e
colori, l'effetto cartone lo farà il motore. Le parti che si muovono sono oggetti separati con il perno già al posto
giusto: il blindo e il cancello girano sulle cerniere, lo sportello si abbassa a mensola, la testa della telecamera
ruota sullo snodo.

Per rifare tutto dopo una modifica serve Python 3.13 con il modulo di Blender (`pip install bpy`):
`python asset/blender/genera.py` (oppure `python asset/blender/genera.py B1` per un oggetto solo). Con Blender
installato: `blender -b -P asset/blender/genera.py -- B1`.

## Il carcere in breve

Quattro ali attorno a un cortile di 28 × 22 m:

- **Ala A (nord)** — blocco celle su due piani, 32 celle doppie attorno a una sala comune a doppia altezza. Sotto, l'isolamento.
- **Ala B (ovest)** — mensa, cucina, dispensa e baia di carico. Ha un piano solo: il suo tetto basso è la scorciatoia fra le altre ali.
- **Ala C (est)** — infermeria, biblioteca e matricola a terra; sopra, armeria, spogliatoio e ristoro degli agenti.
- **Ala D (sud)** — officina, sala visite e ingresso a terra; sopra, archivio, direttore e uffici.

Nel sotterraneo: lavanderia, deposito, centrale termica, gruppo elettrogeno e un cunicolo che arriva fin sotto la portineria.

## Da sapere

Misure, arredi e nomi delle stanze sono plausibili per un gioco, ma non vengono dal progetto di un carcere vero.
