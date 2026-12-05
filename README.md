# Gioco evasione cooperativo 2

Gioco di evasione dal carcere in terza persona, cooperativo, per 4 giocatori.
Per ora qui dentro c'è solo il **progetto del carcere**: le planimetrie. Il gioco vero non è ancora cominciato.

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

### `suoni/` — i suoni del gioco

647 suoni gratuiti in OGG (14 MB), divisi per uso: `passi/` (per superficie: cemento, metallo, piastrelle,
ghiaia…), `porte/` (aprire, chiudere, sbattere, cigolii, serrature e chiavi, porte elettriche), `oggetti/`
(prendere e posare, cadere, cucina e mensa, attrezzi), `lanci/`, `interfaccia/`, `allarmi/`,
`macchine-elettronica/`, `esplosioni/`.

- `CREDITI.md` — da dove viene ogni suono e con che licenza. Quasi tutti sono CC0; solo una parte dei passi
  va citata nei crediti del gioco, e lì c'è la riga pronta.
- `FONTI.md` — altri siti dove cercare suoni gratuiti, con le parole da cercare stanza per stanza.
- `voci/prove/` — prima prova di voci borbottate per i dialoghi, 5 personaggi × 12 versi, da approvare.

### `strumenti/` — i programmi che disegnano le piante

Servono solo a chi vuole cambiare le piante. Ogni stanza è descritta in metri dentro questi file:

- `lib.js` — gli attrezzi da disegno (muri, porte, arredi, quote).
- `gen2.js` — il carcere su quattro livelli (file 1).
- `gen3.js` — le stanze in dettaglio (file 2). Usa gli stessi muri di `gen2.js`.
- `gen.js` — la prima bozza (file 3).
- `style.css`, `style2.css` — colori e caratteri delle pagine.

Per rifare una pagina dopo una modifica: `node strumenti/gen2.js` (serve Node.js). Il programma scrive il
contenuto della pagina accanto a sé, nella cartella `strumenti/`.

C'è anche `borbottii.py`, che genera le voci borbottate di `suoni/voci/prove/`. In cima al file si scelgono
i personaggi (altezza, voce rauca, nasale…) e i versi. Per rifarle: `python3 strumenti/borbottii.py`
(servono Python 3 con numpy e scipy, e ffmpeg per salvare in OGG).

## Il carcere in breve

Quattro ali attorno a un cortile di 28 × 22 m:

- **Ala A (nord)** — blocco celle su due piani, 32 celle doppie attorno a una sala comune a doppia altezza. Sotto, l'isolamento.
- **Ala B (ovest)** — mensa, cucina, dispensa e baia di carico. Ha un piano solo: il suo tetto basso è la scorciatoia fra le altre ali.
- **Ala C (est)** — infermeria, biblioteca e matricola a terra; sopra, armeria, spogliatoio e ristoro degli agenti.
- **Ala D (sud)** — officina, sala visite e ingresso a terra; sopra, archivio, direttore e uffici.

Nel sotterraneo: lavanderia, deposito, centrale termica, gruppo elettrogeno e un cunicolo che arriva fin sotto la portineria.

## Da sapere

Misure, arredi e nomi delle stanze sono plausibili per un gioco, ma non vengono dal progetto di un carcere vero.
