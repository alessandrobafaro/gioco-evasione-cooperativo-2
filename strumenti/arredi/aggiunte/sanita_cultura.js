'use strict';
// Gli attrezzi del mestiere dell'infermeria, della degenza e della biblioteca (modelli P1, P2, e il paravento E1 che
// c'era già nel kit dell'infermeria). Tutti con l'etichetta "mestiere": li controlla test/arredi/prova_servizi_e_uffici.
// Il carrello dei farmaci davanti alla porta della degenza e il lassativo servono alla via di fuga 1: qui non si toccano
// e niente si mette fra la porta e il carrello. Le cose a muro stanno sotto i 2,1 m e lontano dai fianchi delle porte
// (lì l'agente delle pareti mette orologi, lampade d'emergenza e targhe).
module.exports = ({ metti, aMuro, controMuro, dentro, F, r3 }) => {
  const P = 'pt';
  const M = (...e) => ['mestiere', ...e];
  // contro il muro, staccato di 1 cm dall'intonaco (la prova delle compenetrazioni vuole aria fra il retro e il muro)
  const contro = (id, modello, nodo, piano, x, y, verso, o = {}) => {
    const v = controMuro(id, modello, nodo, piano, x, y, verso, o);
    if (verso === 'n') v.y = r3(v.y + 0.01);
    if (verso === 's') v.y = r3(v.y - 0.01);
    if (verso === 'o') v.x = r3(v.x + 0.01);
    if (verso === 'e') v.x = r3(v.x - 0.01);
    return v;
  };

  /* ---------------------------------------------------------------- infermeria */
  // il paravento chiude il piede del lettino verso la porta (pianta: gen2.js); il medico passa fra paravento e scrivania
  dentro('infermeria_paravento', 'E1-infermeria-letti', 'E1_Paravento', P, F(P, 43.55, 14.75), 90, { etichette: M('paravento') });
  // tabella oculistica sul muro est, a cinque metri e mezzo dal muro ovest (dove si mette il paziente)
  aMuro('infermeria_tabella_oculistica', 'P1-sanita', 'P1_TabellaOculistica', P, 48.9, 16.6, 'e', 1.45, { etichette: M('tabella') });
  // defibrillatore vicino alla porta della degenza, ma non sul fianco della porta
  aMuro('infermeria_defibrillatore', 'P1-sanita', 'P1_Defibrillatore', P, 48.9, 18.35, 'e', 1.35, { etichette: M('defibrillatore') });
  // sfigmomanometro a muro accanto alla testa del lettino, porta-cartelle dietro la scrivania del medico
  aMuro('infermeria_sfigmomanometro', 'P1-sanita', 'P1_Sfigmomanometro', P, 45.35, 12.3, 'n', 1.35, { etichette: M('sfigmomanometro') });
  aMuro('infermeria_porta_cartelle', 'P1-sanita', 'P1_PortaCartelle', P, 47.2, 12.3, 'n', 1.25, { etichette: M('cartelle') });
  // contenitore dei rifiuti sanitari fra l'armadio dei farmaci e il lavabo
  contro('infermeria_rifiuti_sanitari', 'P1-sanita', 'P1_RifiutiSanitari', P, 46.05, 21.7, 's', { etichette: M('rifiuti') });

  /* ---------------------------------------------------------------- degenza */
  // sedia a rotelle contro il muro est, fra le due finestre (pianta: gen2.js)
  dentro('degenza_sedia_rotelle', 'P1-sanita', 'P1_SediaRotelle', P, F(P, 52.85, 16.25), 180, { retro: 'muro', dx: -0.02, etichette: M('sedia_rotelle') });
  // stampelle appoggiate al muro ovest; le cartelle sul tavolo
  aMuro('degenza_stampelle', 'P1-sanita', 'P1_Stampelle', P, 49.2, 16.0, 'o', 0, { etichette: M('stampelle') });
  metti('degenza_cartelle', 'P1-sanita', 'P1_Cartelle', P, 51.3, 21.19, 90, { alza: 0.75, collisione: 'nessuna', etichette: M('cartelle') });

  /* ---------------------------------------------------------------- biblioteca */
  // lampade da lettura in testa ai due tavoli, il giornale aperto sul secondo
  metti('biblioteca_lampada_1', 'P2-biblioteca', 'P2_LampadaLettura', P, 46.85, 27.2, 90, { alza: 0.75, collisione: 'nessuna', etichette: M('lampada') });
  metti('biblioteca_lampada_2', 'P2-biblioteca', 'P2_LampadaLettura', P, 50.15, 27.4, 270, { alza: 0.75, collisione: 'nessuna', etichette: M('lampada') });
  metti('biblioteca_giornale', 'P2-biblioteca', 'P2_Giornale', P, 51.8, 27.6, 90, { alza: 0.75, collisione: 'nessuna', etichette: M('giornale') });
  // portagiornali sul muro ovest fra la porta e la finestra; mappamondo nell'angolo sud-est; timbro sul banco dei prestiti
  contro('biblioteca_portagiornali', 'P2-biblioteca', 'P2_Giornali', P, 43.6, 26.3, 'o', { etichette: M('giornali') });
  metti('biblioteca_mappamondo', 'P2-biblioteca', 'P2_Mappamondo', P, 53.5, 28.6, 180, { etichette: M('mappamondo') });
  metti('biblioteca_timbro_prestiti', 'P2-biblioteca', 'P2_TimbroPrestiti', P, 45.66, 22.68, 270, { alza: 0.76, collisione: 'nessuna', etichette: M('timbro') });
};
