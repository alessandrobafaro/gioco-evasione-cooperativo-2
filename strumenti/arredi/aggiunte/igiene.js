'use strict';
// Gli oggetti del mestiere delle docce, del ripostiglio delle pulizie e della lavanderia (modelli N2 e N3, vedi
// asset/blender/n2_igiene.py e n3_lavanderia.py). Contro i muri e negli angoli dove nessuno passa: lontani dalle docce
// e dalla panca, dalla corsa delle porte, dalle lavatrici, dagli essiccatoi e dai carrelli della via di fuga. Niente
// regole e niente prese: sono arredo (fonte "aggiunto"). La prova è test/arredi/prova_locali_di_lavoro.tscn.
const M2 = 'N2-igiene';
const M3 = 'N3-lavanderia';
const ET = ['oggetti_del_mestiere'];

module.exports = ({ metti, aMuro, controMuro, faccia }) => {
  const piccolo = { collisione: 'nessuna', etichette: ET };
  const grande = { etichette: ET };
  const K = 0.8446;                      // Mondo.SCALA_ALTEZZE: gli oggetti «uniformi» rimpiccioliscono anche in pianta

  /* ------------------------------------------------------------ docce */
  // gli accappatoi ai ganci sul muro ovest (le docce sono sul muro nord), le ciabatte sotto
  aMuro('docce_accappatoi', M2, 'N2_Accappatoi', 'pt', 0.4, 2.9, 'o', 1.65, piccolo);
  const ovest = faccia('pt', 0.4, 2.9, 'o');
  metti('docce_ciabatte', M2, 'N2_Ciabatte', 'pt', ovest + 0.204 * K + 0.04, 2.95, 0, piccolo);
  // i tappetini di gomma davanti a tre docce, dove si esce dall'acqua
  [[1.75, 1.45, 93], [2.72, 1.5, 84], [4.62, 1.46, 97]].forEach(([x, y, d], i) =>
    metti(`docce_tappetino_${i + 1}`, M2, 'N2_Tappetino', 'pt', x, y, d, piccolo));
  // la mensola dei flaconi sul muro sud, fra l'ultimo lavabo e l'inferriata alta
  aMuro('docce_mensola_saponi', M2, 'N2_MensolaSaponi', 'pt', 5.4, 5.3, 's', 1.25, piccolo);

  /* ------------------------------------------------------------ ripostiglio delle pulizie */
  // il portascope sul muro est, fuori dalla corsa della porta e dietro il carrello; la mensola dei detersivi sul muro
  // ovest sopra il secchio
  aMuro('pulizie_portascope', M2, 'N2_Portascope', 'pt', 12.7, 2.62, 'e', 1.42, piccolo);
  aMuro('pulizie_mensola', M2, 'N2_MensolaPulizie', 'pt', 10.9, 1.45, 'o', 1.25, piccolo);

  /* ------------------------------------------------------------ lavanderia (seminterrato) */
  // nell'angolo nord-ovest, prima delle lavatrici: i fustini e le taniche, la bilancia col sacco da pesare
  controMuro('lavanderia_detersivi', M3, 'N3_Detersivi', 's', 0.9, 12.4, 'n', grande);
  controMuro('lavanderia_bilancia', M3, 'N3_Bilancia', 's', 1.98, 12.4, 'n', grande);
  // lungo il muro ovest, dopo le lavatrici: lo stendino coi panni e l'asse da stiro
  controMuro('lavanderia_stendino', M3, 'N3_Stendino', 's', 0.6, 19.55, 'o', grande);
  controMuro('lavanderia_asse_da_stiro', M3, 'N3_AsseDaStiro', 's', 0.6, 21.5, 'o', grande);
  // i sacchi della biancheria nell'angolo sud-ovest, prima del primo essiccatoio
  controMuro('lavanderia_sacchi', M3, 'N3_SacchiBiancheria', 's', 1.1, 23.6, 's', grande);
};
