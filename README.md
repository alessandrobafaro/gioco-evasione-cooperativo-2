# Gioco evasione cooperativo 2

Gioco di evasione dal carcere in terza persona, cooperativo, per 4 giocatori.
Per ora qui dentro c'è il **progetto del carcere**: le planimetrie e le routine di detenuti e agenti, con un simulatore
che le fa girare sulle piante. Il gioco vero non è ancora cominciato.

## Che cosa c'è

### `planimetrie/` — le piante, da aprire nel browser

Sono pagine normali: si scaricano e si aprono con un doppio clic.

| File | Che cos'è |
|---|---|
| `1-carcere-quattro-livelli.html` | Il carcere intero: un edificio a corte di 54 × 44 m su quattro livelli (sotterraneo, piano terra, primo piano, tetti), con la sezione e l'elenco di scale, montacarichi e condotti che uniscono i piani. |
| `2-stanze-in-dettaglio.html` | 28 tavole, una per stanza (o gruppo di stanze piccole), ritagliate dalle piante del file 1: stesse misure, stesse porte. Ogni tavola dice dove sta la stanza, com'è nella realtà e che cosa ci si può fare in gioco. |
| `3-stanze-tipo-prima-bozza.html` | La prima bozza: 12 stanze di carcere "tipo", non legate a un edificio preciso. Serve come riferimento, le misure non coincidono con quelle dei file 1 e 2. |
| `4-routine-detenuti-agenti.html` | Le routine: orario della giornata, mansioni in loop, tempo libero, mensa, ora d'aria, ronde e posti degli agenti, visite, reazioni al rumore. In cima c'è il simulatore: 44 detenuti e 13 agenti che si muovono sulle piante dei quattro livelli; un clic lancia un oggetto rumoroso, un pulsante fa arrivare un visitatore. |

Le misure sono quelle vere di un carcere. Con la telecamera in terza persona e quattro personaggi conviene
ingrandire tutto di 1,3–1,5 volte, o almeno portare i corridoi a 2,5 m e le porte a 1,2 m.

### `strumenti/` — i programmi che disegnano le piante

Servono solo a chi vuole cambiare le piante. Ogni stanza è descritta in metri dentro questi file:

- `lib.js` — gli attrezzi da disegno (muri, porte, arredi, quote).
- `gen2.js` — il carcere su quattro livelli (file 1).
- `gen3.js` — le stanze in dettaglio (file 2). Usa gli stessi muri di `gen2.js`.
- `gen.js` — la prima bozza (file 3).
- `gen4.js` — la pagina delle routine (file 4), scritta a partire dai dati delle routine.
- `arredi-cortile.js` — canestri, panche, panche piane e sbarre del cortile: li disegnano `gen2.js` e `gen3.js` e li usa la simulazione.
- `impagina.js` — copia le pagine 1, 2 e 4 in `planimetrie/`.
- `style.css`, `style2.css` — colori e caratteri delle pagine.

### `strumenti/routine/` — le routine e il simulatore

- `dati.js` — **qui si cambiano le routine**: orario, luoghi, mansioni, attività di tempo libero e dell'ora d'aria, agenti, ronde, rumori, visite.
- `motore.js` — muove le persone: percorsi su una griglia da 25 cm ricavata dalle piante, comportamenti a pila con interruzione e ripresa.
- `prova.js` — controlla che ogni luogo sia raggiungibile e simula una giornata intera (pasti, ora d'aria, notte, un rumore, tre visite). `node strumenti/routine/prova.js`
- `interfaccia.js`, `stile.css` — il simulatore nella pagina 4.

Per rifare le pagine dopo una modifica (serve Node.js):

```bash
node strumenti/gen2.js && node strumenti/gen3.js && node strumenti/gen4.js && node strumenti/impagina.js
```

I generatori scrivono la pagina accanto a sé, in `strumenti/`; `impagina.js` la copia in `planimetrie/`.

## Il carcere in breve

Quattro ali attorno a un cortile di 28 × 22 m:

- **Ala A (nord)** — blocco celle su due piani, 32 celle doppie attorno a una sala comune a doppia altezza. Sotto, l'isolamento.
- **Ala B (ovest)** — mensa, cucina, dispensa e baia di carico. Ha un piano solo: il suo tetto basso è la scorciatoia fra le altre ali.
- **Ala C (est)** — infermeria, biblioteca e matricola a terra; sopra, armeria, spogliatoio e ristoro degli agenti.
- **Ala D (sud)** — officina, sala visite e ingresso a terra; sopra, archivio, direttore e uffici.

Nel sotterraneo: lavanderia, deposito, centrale termica, gruppo elettrogeno e un cunicolo che arriva fin sotto la portineria.

## Le routine in breve

- **Orario**: sveglia e conta alle 7, tre pasti in mensa in due turni, lavoro e tempo libero, un'ora d'aria alle 10:30, visite fra le 14:30 e le 16:30, conta e chiusura alle 21.
- **Lavoranti**: 17 detenuti ripetono un ciclo (cuochi, lavapiatti, scaricatori, pulizie, lavanderia, biblioteca, spaccio, officina) che consuma e riempie scorte condivise.
- **Agenti**: 7 a posti fissi (box, sala controllo, TVCC, portineria, isolamento, due altane) e 6 di pattuglia, con pause al ristoro a orari fissi.
- **Interruzioni**: un rumore manda la pattuglia più vicina *a piedi*; un visitatore ne ferma due per tutto il colloquio. Finita l'interruzione, ognuno riprende quello che stava facendo.

## Da sapere

Misure, arredi e nomi delle stanze sono plausibili per un gioco, ma non vengono dal progetto di un carcere vero.
