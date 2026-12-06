'use strict';
// Cortile passeggi e tetti (modelli P6, e il pallone H6 che il kit del campo aveva già).
// Nel cortile i modelli stanno dove la simulazione delle routine ha sempre messo le sue cose (strumenti/arredi-cortile.js:
// panche, panche piane, telaio delle trazioni, pali dei canestri): ci si siede, ci si sdraia, ci si appende. La tettoia
// con la sua panca, le porte da calcetto e la fontanella sono di src/edificio/esterno.gd (H1).
// Sui tetti nessuno della simulazione ci va: le unità esterne dei condizionatori, l'antenna e la parabola hanno la
// collisione (ci può salire un giocatore dalle scale alla marinara) ma non sono nella pianta.
const CORTILE = require('../../arredi-cortile.js');

module.exports = ({ metti, dentro, F, S }) => {
  const M = (...e) => ['mestiere', ...e];
  const K6 = 'P6-cortile-tetti';

  /* ---------------------------------------------------------------- cortile (pt) */
  // panche (non quella della tettoia, che è del modello H1_Tettoia): lo schienale dalla parte del muro o del fondo
  CORTILE.panche.forEach(([x, y, w, h], i) => {
    if (w > 3) return;
    dentro(`cortile_panca_${i + 1}`, K6, 'P6_Panca', 'pt', F('pt', x, y), y < 20 ? 90 : 270, { etichette: M('panca') });
  });
  // panche piane: origine sulla linea del bilanciere, la panca verso sud (chi spinge è sdraiato lì, chi assiste sta a nord)
  CORTILE.panchePiane.forEach((b, i) => {
    metti(`cortile_panca_piana_${i + 1}`, K6, 'P6_PancaPiana', 'pt', b.x + b.w / 2, b.y - 0.1, 270, {
      fonte: 'pianta', ingombro: [b.x, b.y, b.w, b.h], etichette: M('panca', 'pesi'),
      collisione: [S(0, 0.215, -0.75, 0.4, 0.43, 1.3), S(-0.73, 0.575, 0, 0.1, 1.15, 0.36), S(0.73, 0.575, 0, 0.1, 1.15, 0.36)],
    });
  });
  // telaio delle trazioni sui quattro montanti della simulazione (prima c'era la sbarra H6, messa da esterno.gd)
  const m = CORTILE.montanti, xc = (m[0] + m[m.length - 1]) / 2;
  metti('cortile_telaio_trazioni', K6, 'P6_TelaioTrazioni', 'pt', xc, CORTILE.sbarre[0].y, 90, {
    fonte: 'pianta', etichette: M('trazioni'), collisione: m.map(x => S(x - xc, 1.3, 0, 0.1, 2.6, 0.1)),
  });
  // canestri: il palo fuori dal campo dietro la porta da calcetto, il tabellone sulla sua linea (tab), il ferro su (x, y)
  for (const c of CORTILE.canestri) {
    const palo = c.palo + 0.15;
    metti(`cortile_canestro_${c.lato > 0 ? 'ovest' : 'est'}`, K6, 'P6_Canestro', 'pt', palo, c.y, c.lato > 0 ? 0 : 180, {
      fonte: 'pianta', etichette: M('canestro'), collisione: [S(0, 1.8, 0, 0.2, 3.6, 0.2)],
    });
  }
  // il pallone, fermo nell'angolo del campo accanto alla porta ovest (fuori dal giro del passeggio e dai tiri a canestro)
  metti('cortile_pallone', 'H6-cortile-campo', 'H6_Pallone', 'pt', 19.55, 24.3, 0, { alza: 0.11, collisione: 'nessuna', etichette: M('pallone') });

  /* ---------------------------------------------------------------- tetti */
  // Ala C (tetto alto, t): tre unità esterne contro il parapetto est, dopo il fotovoltaico; antenna e parabola davanti
  // al torrino della scala S3
  for (const [i, y] of [29.0, 30.2, 31.4].entries())
    metti(`tetto_c_condizionatore_${i + 1}`, K6, 'P6_Condizionatore', 't', 53.55, y, 180, { etichette: M('condizionatore') });
  metti('tetto_c_antenna', K6, 'P6_AntennaTV', 't', 51.8, 31.5, 90, { etichette: M('antenna') });
  metti('tetto_c_parabola', K6, 'P6_Parabola', 't', 50.2, 32.4, 90, { etichette: M('parabola') });
  // Ala D (tetto alto, t): due unità contro il parapetto sud, sopra gli uffici
  for (const [i, x] of [41.5, 42.6].entries())
    metti(`tetto_d_condizionatore_${i + 1}`, K6, 'P6_Condizionatore', 't', x, 43.55, 270, { etichette: M('condizionatore') });
  // tetto basso dell'Ala B (p1): una unità contro il muro sud dell'ufficio del comandante
  metti('tetto_basso_condizionatore', K6, 'P6_Condizionatore', 'p1', 1.6, 16.05, 90, { etichette: M('condizionatore') });
};
