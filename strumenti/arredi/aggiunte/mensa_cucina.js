'use strict';
// Gli oggetti del mestiere della mensa, della cucina, della dispensa e della baia di carico (modello N1, vedi
// asset/blender/n1_mensa_cucina.py). Stanno dove nessuno passa: al centro dei tavoli (fra i vassoi), sulla striscia di
// dietro dei tavoli di preparazione, sui fuochi che il cuoco non usa, contro i muri e negli angoli morti. Niente regole e
// niente prese: sono arredo (fonte "aggiunto", la simulazione non li conosce). Le collisioni delle cose a terra restano
// sotto l'altezza che toglie la vista. La prova è test/arredi/prova_locali_di_lavoro.tscn.
const M = 'N1-mensa-cucina';
const ET = ['oggetti_del_mestiere'];

module.exports = ({ metti, aMuro, controMuro, faccia, impronta, VERSO_DIR, arredi, MODELLI }) => {
  const K = 0.8446;                      // Mondo.SCALA_ALTEZZE
  // Godot rimpicciolisce di K anche in pianta gli oggetti «uniformi» (dati/proporzioni.json), controMuro no: con
  // l'impronta piena il dorso resterebbe a (1 − K) × la profondità dietro l'origine dal muro. Qui è già rimpicciolita.
  const controMuroU = (id, nodo, piano, x, y, verso, o) => {
    const dir = VERSO_DIR[verso];
    const f = impronta(M, nodo, dir, [K, 1, K]);
    const m = faccia(piano, x, y, verso);
    const ox = verso === 'o' ? m - f.x0 : verso === 'e' ? m - f.x1 : x - (f.x0 + f.x1) / 2;
    const oy = verso === 'n' ? m - f.y0 : verso === 's' ? m - f.y1 : y - (f.y0 + f.y1) / 2;
    return metti(id, M, nodo, piano, ox, oy, dir, o);
  };
  const mezzaLarghezza = (nodo) => (MODELLI[M][nodo].max[0] - MODELLI[M][nodo].min[0]) / 2 * K;
  const alto = (a) => MODELLI[a.modello][a.nodo].max[1];
  const trova = (id) => {
    const a = arredi.find(v => v.id === id);
    if (!a) throw new Error(`mensa_cucina: manca l'arredo ${id}`);
    return a;
  };
  const piccolo = { collisione: 'nessuna', etichette: ET };
  const grande = { etichette: ET };

  /* ------------------------------------------------------------ mensa */
  // al centro di ogni tavolo, sulla striscia libera fra i vassoi dei due lati (i vassoi stanno a ±0,4 m dal centro):
  // caraffa, tovaglioli e sale e pepe, o il cestino del pane con olio e aceto; lungo il tavolo, un po' spostati
  for (let i = 1; i <= 6; i++) {
    const t = trova(`mensa_tavolo_${i}`);
    const dy = [0.04, -0.06, 0.08, -0.03, 0.05, -0.07][i - 1];
    metti(`mensa_centro_tavola_${i}`, M, i % 2 ? 'N1_CentroTavola_1' : 'N1_CentroTavola_2', 'pt', t.x, t.y + dy, i % 3 ? 0 : 180,
      { ...piccolo, alza: alto(t) });
  }
  // il tavolo dei vassoi puliti, delle posate e delle caraffe, contro il muro nord nell'angolo dove la fila non passa
  controMuro('mensa_stazione_vassoi', M, 'N1_StazioneVassoi', 'pt', 3.0, 12.6, 'n', grande);
  // i bidoni della differenziata nell'angolo sud-ovest, fra la finestra e il muro del banco
  const ovest = faccia('pt', 0.5, 21.6, 'o');
  controMuroU('mensa_differenziata', 'N1_Differenziata', 'pt', ovest + 0.04 + mezzaLarghezza('N1_Differenziata'), 21.6, 's', grande);

  /* ------------------------------------------------------------ cucina */
  // i fuochi dell'isola (C3_IsolaCottura, vedi c3_cucina.py): quattro, a (-1,6 | -0,85) × (-0,25 | +0,25) nel modello,
  // griglia a 0,98 m. Il cuoco dell'isola lavora sul fuoco davanti acceso (-0,85, -0,25): lì resta libero; sugli altri
  // due pentoloni dietro e la padella davanti
  const isola = trova('cucina_isola');
  const fuoco = (bx, by) => {
    const t = (90 - isola.dir) * Math.PI / 180, c = Math.cos(t), s = Math.sin(t);
    const lx = bx, lz = -by;
    return [isola.x + lx * c + lz * s, isola.y - lx * s + lz * c];
  };
  const GRIGLIA = 0.98;
  let [fx, fy] = fuoco(-1.6, 0.25);
  metti('cucina_pentolone_1', M, 'N1_Pentolone', 'pt', fx, fy, 15, { ...piccolo, alza: GRIGLIA });
  [fx, fy] = fuoco(-0.85, 0.25);
  metti('cucina_pentolone_2', M, 'N1_Pentolone', 'pt', fx, fy, 100, { ...piccolo, alza: GRIGLIA });
  // il manico in diagonale verso nord-est, lungo una razza della griglia e lontano dal cuoco: così sotto il centro
  // dell'ingombro c'è la ghisa (test/proporzioni guarda lì se l'oggetto appoggia)
  [fx, fy] = fuoco(-1.6, -0.25);
  metti('cucina_padella', M, 'N1_Padella', 'pt', fx, fy, isola.dir + 45, { ...piccolo, alza: GRIGLIA });

  // sul muro sud sopra il primo tavolo di preparazione: la barra con mestoli e padelle (fra 1,05 e 1,56 m)
  aMuro('cucina_barra_utensili', M, 'N1_BarraUtensili', 'pt', 3.05, 29.7, 's', 1.55, piccolo);
  // sulla striscia di dietro dei tavoli di preparazione (i vassoi del pasto e il tagliere del cuoco stanno davanti):
  // la bilancia al capo ovest, i taglieri fra i due tavoli, l'affettatrice al capo est
  // (C3_Tavolo, vedi c3_cucina.py: il piano a 0,90 m, y 28,88–29,62, con l'alzatina di 4 cm sul bordo di dietro; le
  // misure del modello arrivano a 1,0 m per l'alzatina, quindi qui non si usa alto())
  const PIANO_TAVOLO = 0.9;              // i tre oggetti sono «uniformi»: misure per K
  const fino = 29.62 - 0.04 - 0.006;     // davanti all'alzatina
  const indietro = (nodo) => -MODELLI[M][nodo].min[2] * K;   // dal centro al dorso (il davanti va verso il cuoco)
  metti('cucina_bilancia', M, 'N1_Bilancia', 'pt', 2.2, fino - indietro('N1_Bilancia'), 270, { ...piccolo, alza: PIANO_TAVOLO });
  metti('cucina_taglieri', M, 'N1_Taglieri', 'pt', 4.08, fino - indietro('N1_Taglieri'), 270, { ...piccolo, alza: PIANO_TAVOLO });
  metti('cucina_affettatrice', M, 'N1_Affettatrice', 'pt', 6.38, fino - indietro('N1_Affettatrice'), 270, { ...piccolo, alza: PIANO_TAVOLO });
  // i grembiuli appesi sul muro est, fra la porta dell'Ala B e l'armadio dei coltelli
  aMuro('cucina_grembiuli', M, 'N1_Grembiuli', 'pt', 10.3, 26.62, 'e', 1.62, piccolo);
  // il carrello portateglie nell'angolo sud-est, lontano dalla porta della dispensa e dal posto della ronda
  const est = faccia('pt', 10.0, 29.6, 'e');
  controMuro('cucina_carrello_teglie', M, 'N1_CarrelloTeglie', 'pt', est - 0.05 - 0.213, 29.6, 's', grande);
  // le cassette di verdura e i sacchi nell'angolo sud-ovest, dopo i forni
  controMuroU('cucina_angolo_verdure', 'N1_AngoloVerdure', 'pt', faccia('pt', 0.6, 29.6, 'o') + 0.05 + mezzaLarghezza('N1_AngoloVerdure'), 29.6, 's', grande);

  /* ------------------------------------------------------------ dispensa */
  // contro il muro nord, fra lo scaffale ovest e quello nord: le casse d'acqua e le scorte secche
  controMuroU('dispensa_casse_acqua', 'N1_CasseAcqua', 'pt', 1.27, 30.4, 'n', grande);
  controMuroU('dispensa_scorte_secche', 'N1_ScorteSecche', 'pt', 2.6, 30.4, 'n', grande);

  /* ------------------------------------------------------------ baia di carico */
  // il bidone e le cassette vuote nell'angolo sud-ovest, contro il muro ovest
  controMuroU('baia_bidone_cassette', 'N1_AngoloBaia', 'pt', 0.6, 42.95, 'o', grande);
};
