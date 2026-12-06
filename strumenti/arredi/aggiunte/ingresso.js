'use strict';
// Gli attrezzi del mestiere di posta, spaccio, matricola, sala visite, controllo e atrio (modelli P3, P4, e i giocattoli
// D5 dell'angolo dei bambini che il kit aveva già). Etichetta "mestiere": vedi test/arredi/prova_servizi_e_uffici.
// La portineria resta com'è: è piccola e ogni cosa lì serve alla via di fuga 1.
module.exports = ({ metti, aMuro, controMuro, r3 }) => {
  const P = 'pt';
  const M = (...e) => ['mestiere', ...e];
  const contro = (id, modello, nodo, piano, x, y, verso, o = {}) => {
    const v = controMuro(id, modello, nodo, piano, x, y, verso, o);
    if (verso === 'n') v.y = r3(v.y + 0.01);
    if (verso === 's') v.y = r3(v.y - 0.01);
    if (verso === 'o') v.x = r3(v.x + 0.01);
    if (verso === 'e') v.x = r3(v.x - 0.01);
    return v;
  };
  const SOTTILE = { collisione: 'nessuna' };

  /* ---------------------------------------------------------------- posta */
  // sacchi e pacchi in arrivo nell'angolo nord-ovest, lontano dalle sedie d'attesa; il pesalettere sul tavolo del controllo
  contro('posta_sacchi', 'P3-posta-spaccio-matricola', 'P3_SacchiPostali', P, 43.98, 0.5, 'n', { etichette: M('sacchi') });
  contro('posta_pacchi', 'P3-posta-spaccio-matricola', 'P3_Pacchi', P, 44.95, 0.5, 'n', { etichette: M('pacchi') });
  metti('posta_pesalettere', 'P3-posta-spaccio-matricola', 'P3_Pesalettere', P, 47.3, 2.95, 270, { ...SOTTILE, alza: 0.75, etichette: M('pesalettere') });

  /* ---------------------------------------------------------------- spaccio */
  // la cassa sul ripiano dalla parte del banconiere (il display guarda chi compra); le cassette delle bibite in fondo,
  // nell'angolo cieco dietro il banco (il passaggio del banconiere è dall'altra parte, a est)
  metti('spaccio_cassa', 'P3-posta-spaccio-matricola', 'P3_Cassa', P, 45.6, 9.895, 270, { ...SOTTILE, alza: 1.005, etichette: M('cassa') });
  contro('spaccio_cassette_bibite', 'P3-posta-spaccio-matricola', 'P3_CassetteBibite', P, 43.6, 10.6, 'o', { etichette: M('bibite') });

  /* ---------------------------------------------------------------- matricola */
  // tampone delle impronte accanto al cartellino (che la scrivania E5 ha già) e lavagnetta delle foto segnaletiche fra il
  // lettore d'impronte e il registro; scatole degli effetti personali a terra accanto alla cassetta dei valori
  metti('matricola_tampone', 'E5-matricola-foto', 'E5_Tampone', P, 44.71, 32.45, 270, { ...SOTTILE, alza: 0.761, etichette: M('impronte') });
  metti('matricola_lavagnetta', 'P3-posta-spaccio-matricola', 'P3_Lavagnetta', P, 46.72, 32.48, 0, { ...SOTTILE, alza: 0.75, etichette: M('lavagnetta') });
  contro('matricola_scatole_effetti', 'P3-posta-spaccio-matricola', 'P3_ScatoleEffetti', P, 50.8, 33.6, 's', { etichette: M('scatole') });

  /* ---------------------------------------------------------------- sala visite */
  // i giocattoli sparsi nell'angolo dei bambini (i modelli hanno l'origine al centro: alza = piano d'appoggio + metà altezza)
  metti('visite_bambini_orsetto', 'D5-angolo-bambini', 'D5_Orsetto', P, 30.75, 37.3, 0, { ...SOTTILE, alza: 0.48 + 0.154, etichette: M('giocattolo') });
  metti('visite_bambini_cubi', 'D5-angolo-bambini', 'D5_Cubi', P, 30.0, 36.85, 0, { ...SOTTILE, alza: 0.016 + 0.15, etichette: M('giocattolo') });
  metti('visite_bambini_camion', 'D5-angolo-bambini', 'D5_Camion', P, 31.0, 37.65, 0, { ...SOTTILE, alza: 0.016 + 0.075, etichette: M('giocattolo') });
  metti('visite_bambini_palla', 'D5-angolo-bambini', 'D5_Palla', P, 32.55, 37.05, 0, { ...SOTTILE, alza: 0.112, etichette: M('giocattolo') });
  // registro dei visitatori sulla scrivania dell'agente; regolamento dei colloqui accanto alla porta dei visitatori (non
  // sul fianco); una pianta nell'angolo sud-est
  metti('visite_registro', 'P4-ingresso', 'P4_RegistroVisitatori', P, 30.45, 43.35, 270, { ...SOTTILE, alza: 0.75, etichette: M('registro') });
  aMuro('visite_regolamento', 'P4-ingresso', 'P4_Regolamento', P, 40.8, 38.6, 'e', 1.5, { etichette: M('regolamento') });
  metti('visite_pianta', 'P5-uffici-agenti', 'P5_PiantaMedia', P, 40.7, 43.55, 180, { etichette: M('pianta') });

  /* ---------------------------------------------------------------- controllo */
  // la pila delle vaschette sul piano d'uscita della macchina dei raggi X
  metti('controllo_vaschette', 'P4-ingresso', 'P4_PilaVaschette', P, 45.165, 39.99, 90, { ...SOTTILE, alza: 0.78, etichette: M('vaschette') });

  /* ---------------------------------------------------------------- atrio */
  // portaombrelli fra il portone e il muro del bagno (fuori dall'anta del portone, che si apre dall'altra parte); una
  // pianta sul muro est fra l'angolo della telecamera e la bacheca
  metti('atrio_portaombrelli', 'P4-ingresso', 'P4_Portaombrelli', P, 50.93, 43.62, 270, { etichette: M('portaombrelli') });
  metti('atrio_pianta', 'P5-uffici-agenti', 'P5_PiantaGrande', P, 53.45, 39.6, 180, { etichette: M('pianta') });
};
