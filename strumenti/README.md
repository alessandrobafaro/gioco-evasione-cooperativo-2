# Gli strumenti

Programmi da riga di comando: disegnano le piante e preparano i dati del gioco. Servono Node.js e, per i suoni, Python
con numpy e ffmpeg. Non fanno parte del gioco.

## Le piante

Ogni stanza è descritta in metri dentro questi file:

- `lib.js` — gli attrezzi da disegno (muri, porte, arredi, quote).
- `gen2.js` — il carcere su quattro livelli (file 1).
- `gen3.js` — le stanze in dettaglio (file 2). Usa gli stessi muri di `gen2.js`.
- `gen4.js` — le vie di fuga (file 4). Ogni passo è un ritaglio delle piante di `gen2.js` con sopra giocatori, percorsi e oggetti.
- `gen5.js` — la pagina delle routine (file 5), scritta a partire dai dati delle routine.
- `arredi-cortile.js` — canestri, panche, panche piane e sbarre del cortile: li disegnano `gen2.js` e `gen3.js` e li usa la simulazione.
- `inferriate.js` — le inferriate fra i corridoi e le stanze: l'elenco è qui. Nelle tavole di `planimetrie/` sono un
  segno sopra il muro; in `gioco/dati/piante.json` le aggiunge `esporta-godot.js`, tagliando il muro.
- `segni-gioco.js` — quello che il gioco ha aggiunto e che le tavole fanno vedere: le inferriate, gli estintori e i
  cestini (questi presi da `gioco/dati/arredi.json`). Lo usano `gen2.js` e `gen3.js`; la geometria delle piante non cambia.
- `style.css`, `style2.css`, `style3.css` — colori e caratteri delle pagine.
- `planimetrie.sh` — rifà tutte le tavole di `planimetrie/`: `bash strumenti/planimetrie.sh`. Per una sola basta il suo generatore, per esempio `node strumenti/gen4.js`.

## `routine/` — le routine e il simulatore

- `dati.js` — **qui si cambiano le routine**: orario, luoghi, mansioni, attività di tempo libero e dell'ora d'aria, agenti, ronde, rumori, visite.
- `motore.js` — muove le persone: percorsi su una griglia da 25 cm ricavata dalle piante, comportamenti a pila con interruzione e ripresa.
- `prova.js` — controlla che ogni luogo sia raggiungibile e simula una giornata intera (pasti, ora d'aria, notte, un rumore, tre visite). `node strumenti/routine/prova.js`
- `interfaccia.js`, `stile.css` — il simulatore nella pagina 5.

Le piante sono descritte due volte: in `gen2.js` per il carcere intero e in `gen3.js` per le tavole di dettaglio.
Un muro spostato va spostato in tutti e due; poi si rifanno tutte le pagine e si rilancia la prova delle routine,
perché un arredo nuovo può chiudere un passaggio:

```bash
bash strumenti/planimetrie.sh && node strumenti/esporta-godot.js && node strumenti/routine/prova.js
```

## Dal progetto al gioco

- `esporta-godot.js` — scrive `gioco/dati/piante.json` e `routine.json` e copia i modelli in `gioco/modelli/`.
- `arredi/genera.js` — mette gli arredi nelle stanze: scrive `gioco/dati/arredi.json` e `arredi-punti.json`. Le aggiunte
  zona per zona sono in `arredi/aggiunte/` (vedi il suo `LEGGIMI.md`).
- `arredi/misura-modelli.gd` — misura i modelli e scrive `arredi/modelli.json`, che `genera.js` legge.
- `arredi/macchie-modelli.gd` — ricava dai modelli le ombre di contatto dei dettagli: `gioco/dati/macchie-modelli.json`.
- `suoni_copia.py` — porta in `gioco/suoni/` i suoni usati, scelti da `suoni/`, e ne misura il volume.
- `suoni_sintesi.py` — sintetizza i rumori di fondo che nella raccolta mancano (`gioco/suoni/sintesi/`).

L'ordine in cui lanciarli è in [`CLAUDE.md`](../CLAUDE.md), «File generati».
