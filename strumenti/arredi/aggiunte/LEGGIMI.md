# Aggiunte agli arredi

Ogni file `<zona>.js` di questa cartella esporta una funzione che `../genera.js` chiama dopo aver messo gli arredi di
tutte le stanze:

```js
'use strict';
module.exports = ({ metti, aMuro, controMuro, dentro, faccia, stanza, arredi, PIANTE, MODELLI }) => {
  aMuro('sala_comune_orologio', 'Q1-orologio', 'Q1_Orologio', 'pt', 20.0, 6.1, 'n', 2.2, { etichette: ['orologio'] });
};
```

- Gli strumenti sono quelli di `genera.js` (stesse firme, vedi lì): `metti`, `dentro`, `fila`, `controMuro`, `aMuro`,
  `punto`, `porta`, `stanza`, `faccia`, `F`, `FC`, `D`, `DC`, `S`, `impronta`, `ruota`, `radice`, e i dati `PIANTE`,
  `MODELLI`, `arredi` (quelli già messi), `punti`.
- La fonte predefinita è `"aggiunto"`: la simulazione non conosce questi arredi. Quello che ingombra il passaggio va
  dichiarato anche alla simulazione (vedi ARCHITETTURA.md).
- Gli id sono unici in tutto il carcere: cominciano con il nome della stanza o della zona.
- Dopo un modello nuovo: `godot --headless -s ../strumenti/arredi/misura-modelli.gd` dalla cartella `gioco/`, poi
  `node strumenti/arredi/genera.js` dalla radice.
- `gioco/dati/arredi.json` e `strumenti/arredi/modelli.json` sono file generati: in un conflitto di unione si
  rigenerano, non si aggiustano a mano.
