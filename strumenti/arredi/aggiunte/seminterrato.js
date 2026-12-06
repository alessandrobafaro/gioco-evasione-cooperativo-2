'use strict';
// Gli oggetti del seminterrato (modello N4, vedi asset/blender/n4_seminterrato.py): scatoloni, mobili rotti, vecchi
// materassi, secchi sotto le perdite, trappole per topi, il fusto, le ragnatele negli angoli (sotto i 2,1 m). Nel
// deposito stanno nella fascia a sud, dietro il corridoio dove si lavora agli scaffali, e dietro la prima fila; nel
// corridoio di servizio (via di fuga 1) solo due trappole al piede del muro. Niente regole e niente prese: sono arredo
// (fonte "aggiunto"). La prova è test/arredi/prova_locali_di_lavoro.tscn.
const M = 'N4-seminterrato';
const ET = ['oggetti_del_mestiere'];

module.exports = ({ metti, controMuro, faccia, impronta, VERSO_DIR }) => {
  const piccolo = { collisione: 'nessuna', etichette: ET };
  const grande = { etichette: ET };
  const K = 0.8446;                      // Mondo.SCALA_ALTEZZE (gli oggetti «uniformi» rimpiccioliscono anche in pianta)
  // controMuro con l'impronta già rimpicciolita, per gli oggetti «uniformi» (scatoloni, fusto): Godot li rimpicciolisce
  // di K, genera.js no, e il dorso resterebbe staccato dal muro di (1 − K) × la profondità dietro l'origine
  const controMuroU = (id, nodo, piano, x, y, verso, o) => {
    const dir = VERSO_DIR[verso];
    const f = impronta(M, nodo, dir, [K, 1, K]);
    const m = faccia(piano, x, y, verso);
    const ox = verso === 'o' ? m - f.x0 : verso === 'e' ? m - f.x1 : x - (f.x0 + f.x1) / 2;
    const oy = verso === 'n' ? m - f.y0 : verso === 's' ? m - f.y1 : y - (f.y0 + f.y1) / 2;
    return metti(id, M, nodo, piano, ox, oy, dir, o);
  };

  /* ------------------------------------------------------------ deposito */
  // fascia sud (dietro i posti di lavoro agli scaffali, y 31,75): mobili rotti, materassi, scatoloni
  controMuro('deposito_mobili_rotti', M, 'N4_MobiliRotti', 's', 2.2, 33.5, 's', grande);
  controMuro('deposito_materassi', M, 'N4_Materassi', 's', 4.75, 33.5, 's', grande);
  controMuroU('deposito_scatoloni_1', 'N4_Scatoloni', 's', 6.9, 33.5, 's', grande);
  // dietro la prima fila di scaffali, contro il muro nord
  controMuroU('deposito_scatoloni_2', 'N4_Scatoloni', 's', 4.5, 24.5, 'n', grande);
  // il secchio sotto la perdita, accanto al muro ovest
  metti('deposito_secchio', M, 'N4_Secchio', 's', 0.95, 32.15, 20, piccolo);
  // trappola per topi al piede del muro ovest, e la ragnatela nell'angolo sud-est (sopra le brande) e nord-ovest
  const ovestD = faccia('s', 0.6, 28.75, 'o');
  metti('deposito_trappola', M, 'N4_Trappola', 's', ovestD + 0.025 * K + 0.03, 28.75, 0, piccolo);
  metti('deposito_ragnatela_1', M, 'N4_Ragnatela', 's', faccia('s', 10.2, 33.6, 'e'), faccia('s', 10.2, 33.6, 's'), 270, { ...piccolo, alza: 1.6 });
  metti('deposito_ragnatela_2', M, 'N4_Ragnatela', 's', faccia('s', 0.6, 24.4, 'o'), faccia('s', 0.6, 24.4, 'n'), 90, { ...piccolo, alza: 1.8 });

  /* ------------------------------------------------------------ corridoio di servizio (via di fuga 1) */
  // solo due trappole al piede dei muri, lontane dal chiusino e dai nascondigli
  metti('corr_serv_trappola_1', M, 'N4_Trappola', 's', faccia('s', 11.0, 15.2, 'o') + 0.025 * K + 0.03, 15.2, 0, piccolo);
  metti('corr_serv_trappola_2', M, 'N4_Trappola', 's', faccia('s', 12.6, 24.4, 'e') - 0.025 * K - 0.03, 24.4, 180, piccolo);

  /* ------------------------------------------------------------ centrale termica */
  // il secchio sotto il tubo che perde, fra la seconda caldaia e il primo accumulo; gli scatoloni contro il muro sud
  metti('centrale_secchio', M, 'N4_Secchio', 's', 4.45, 1.5, 90, piccolo);
  controMuroU('centrale_scatoloni', 'N4_Scatoloni', 's', 2.6, 5.2, 's', grande);
  metti('centrale_trappola', M, 'N4_Trappola', 's', 6.2, faccia('s', 6.2, 5.2, 's') - 0.025 * K - 0.03, 270, piccolo);

  /* ------------------------------------------------------------ gruppo elettrogeno */
  // il fusto d'olio e la tanica nell'angolo sud-ovest, la ragnatela sopra
  controMuroU('generatore_fusto', 'N4_Fusto', 's', 0.78, 43.4, 's', grande);
  metti('generatore_ragnatela', M, 'N4_Ragnatela', 's', faccia('s', 0.6, 43.4, 'o'), faccia('s', 0.6, 43.4, 's'), 0, { ...piccolo, alza: 1.75 });
};
