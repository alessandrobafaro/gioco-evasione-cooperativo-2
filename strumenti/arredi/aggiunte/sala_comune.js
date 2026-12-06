// I giochi della sala comune (modello M7-sala-comune, asset/blender/m7_sala_comune.py).
//
// Piano terra: il calcio balilla fra i tavoli 1 e 2, nell'ingombro della pianta (gen2.js, 18,0–19,4 × 5,46–6,54: la
// simulazione ci gira attorno); sul tavolo 1 la scacchiera e la dama (ci si gioca in due, uno per lato: variante.gd,
// «salaComune.scacchi» e «salaComune.dama»), sul tavolo 2 le carte (al centro, fuori dal posto della lettera di chi
// scrive), sul tavolo 3, quello della tv, giornali e riviste.
// Primo piano: il ping pong nell'ingombro della pianta (8,49–9,51 × 1,485–3,315, il lato lungo nord-sud), e sui due
// tavoli le dame (ci si gioca in due, uno per lato: «salaComuneP1.posti»).
// Niente sui muri: orologi, bacheche e decorazioni delle sale li mette chi fa i muri.
'use strict';

const M7 = 'M7-sala-comune';
const SOPRA_TAVOLO = 0.7612;     // il piano dei tavoli B6 è a 0,76: un millimetro sopra

module.exports = ({ dentro, metti, F }) => {
  const P = 'pt';
  dentro('sala_comune_calcio_balilla', M7, 'M7_CalcioBalilla', P, F(P, 18.0, 5.46), 270, { etichette: ['calcio_balilla', 'gioco'] });
  const sul = (id, nodo, piano, x, y, dir) =>
    metti(id, M7, nodo, piano, x, y, dir, { alza: SOPRA_TAVOLO, collisione: 'nessuna', etichette: ['gioco', 'sul_tavolo'] });
  // tavolo 1 (15,8–17,4 × 5,6–6,4): i posti sono a x 16,2 e 17,0, a nord e a sud
  sul('sala_comune_scacchiera', 'M7_Scacchiera', P, 16.2, 6.0, 90);
  sul('sala_comune_dama', 'M7_Dama', P, 17.0, 6.0, 270);
  // tavolo 2 (20–21,6): le carte in mezzo
  sul('sala_comune_carte', 'M7_CarteTavolo', P, 20.8, 6.0, 90);
  // tavolo 3 (31,8–33,4): giornali e riviste
  sul('sala_comune_giornali', 'M7_Giornali', P, 32.2, 6.02, 90);
  sul('sala_comune_riviste', 'M7_Riviste', P, 33.0, 5.98, 270);

  const Q = 'p1';
  dentro('sala_comune_p1_ping_pong', M7, 'M7_PingPong', Q, F(Q, 8.49, 1.485), 0, { etichette: ['ping_pong', 'gioco'] });
  // le dame sui due tavoli (2,2–3,8 e 5,8–7,4 × 2,2–3,0), una per coppia di posti
  [[2.6, 90], [3.4, 270], [6.2, 270], [7.0, 90]].forEach(([x, d], k) => sul(`sala_comune_p1_dama_${k + 1}`, 'M7_Dama', Q, x, 2.6, d));
};
