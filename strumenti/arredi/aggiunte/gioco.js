'use strict';
// Gli oggetti che servono a giocare (modelli R1 e R2): la lavagna dei turni nel box agenti, gli oggetti rumorosi che
// cadono se ci si va addosso e la radiolina della sala comune. Le regole stanno in gioco/src/gioco/lavagna.gd,
// rumorosi.gd e distrazioni.gd (REGOLE.md, «Gli oggetti che servono a giocare»), che li trovano per etichetta.
//
// Gli oggetti rumorosi stanno dove la simulazione non porta nessuno (in una giornata intera nessun NPC passa entro
// 1,2 m: test/gioco_oggetti/prova_oggetti.gd) e fuori dalla strada della via 1 a piedi (test/collaudo): contro un muro,
// con il davanti libero per almeno 0,8 m, perché da caduti (R1_SecchioCaduto, R1_VassoiCaduti) occupano più spazio.
module.exports = ({ metti, aMuro, controMuro, r3 }) => {
  const R1 = 'R1-oggetti-rumorosi', R2 = 'R2-lavagna-radio';
  // contro il muro, staccato di 2 cm (come agenti.js)
  const contro = (id, modello, nodo, piano, x, y, verso, o = {}) => {
    const v = controMuro(id, modello, nodo, piano, x, y, verso, o);
    if (verso === 'n') v.y = r3(v.y + 0.02);
    if (verso === 's') v.y = r3(v.y - 0.02);
    if (verso === 'o') v.x = r3(v.x + 0.02);
    if (verso === 'e') v.x = r3(v.x - 0.02);
    return v;
  };

  /* ---------------------------------------------------------------- la lavagna dei turni (box agenti, pt) */
  // sulla parete est del box, lasciata libera apposta (agenti.js): la si legge da fuori, dal vetro del box (pt:53)
  aMuro('box_lavagna_turni', R2, 'R2_LavagnaTurni', 'pt', 43.0, 1.95, 'e', 1.45, { etichette: ['lavagna_turni', 'mestiere'] });

  /* ---------------------------------------------------------------- gli oggetti rumorosi */
  // la pila dei vassoi di scorta nell'angolo nord-est della mensa, accanto al cestino (lontano dalla fila e dai tavoli)
  contro('mensa_pila_vassoi', R1, 'R1_PilaVassoi', 'pt', 8.7, 12.4, 'n', { etichette: ['rumoroso', 'vassoi'] });
  // il secchio di lamiera della cucina, contro il muro sud fra la porta della dispensa e il carrello delle teglie
  contro('cucina_secchio_lamiera', R1, 'R1_Secchio', 'pt', 9.35, 29.6, 's', { etichette: ['rumoroso', 'secchio'] });
  // il secchio del deposito del sotterraneo, contro il muro est a sud della porta sul corridoio di servizio
  contro('deposito_secchio_lamiera', R1, 'R1_Secchio', 's', 10.3, 29.6, 'e', { etichette: ['rumoroso', 'secchio'] });

  /* ---------------------------------------------------------------- la radiolina (sala comune, pt) */
  // su una mensola del muro nord, fra le porte delle celle C3 e C4
  const m = aMuro('sala_comune_mensola_radio', R2, 'R2_Mensola', 'pt', 22.6, 4.2, 'n', 1.45, { etichette: ['mensola'] });
  metti('sala_comune_radio', R2, 'R2_Radio', 'pt', 22.6, r3(m.y + 0.09), 90, { alza: 1.45, collisione: 'nessuna', etichette: ['radio', 'distrazione'] });
};
