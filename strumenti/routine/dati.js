// Routine di detenuti e agenti: orario, mansioni, tempo libero, mensa, ora d'aria, ruoli degli agenti,
// visite e reazioni al rumore. È l'unica fonte: la usano il simulatore (motore.js) e la pagina (gen5.js).
// Coordinate in metri, nello stesso sistema delle planimetrie (origine nell'angolo nord-ovest, y verso sud).
// Direzioni in gradi: 0 est, 90 sud, 180 ovest, 270 nord.
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory(require('../arredi-cortile.js'));
  else root.ROUTINE = factory(root.ARREDI_CORTILE);
})(this, function (C) {
  'use strict';

  /* ---------------- tempo e velocità ---------------- */
  const tempo = {
    secondiPerMinuto: 2,      // un minuto di gioco dura 2 secondi reali: la giornata attiva (07–21:30) dura 29 minuti
    inizio: '06:50',          // la simulazione parte poco prima della sveglia
  };
  const velocita = {          // metri al secondo
    passo: 1.3, ronda: 1.1, scorta: 1.05, corsa: 2.1, straccio: 0.45, gioco: 2.3, carico: 1.0,
  };

  /* ---------------- livelli e collegamenti verticali ---------------- */
  const livelli = {
    s: { nome: 'Sotterraneo', quota: '−3,50', pianta: 'sotterraneo' },
    pt: { nome: 'Piano terra', quota: '±0,00', pianta: 'pt' },
    p1: { nome: 'Primo piano', quota: '+3,50', pianta: 'p1' },
    t: { nome: 'Tetti', quota: '+7,00', pianta: 'tetto' },
  };
  // punto d'ingresso su ciascun piano, ingombro della scala (da liberare nella griglia), tempo per piano
  const collegamenti = [
    { id: 'S1', nome: 'scala S1', tempo: 7, ingombro: [0.6, 6.2, 3.8, 5.2], piani: { s: [2.5, 8.8], pt: [2.5, 8.8], p1: [2.5, 8.8], t: [2.5, 8.8] }, chi: ['agente'] },
    { id: 'S2', nome: 'scala S2', tempo: 7, ingombro: [49.6, 6.2, 3.8, 5.2], piani: { pt: [51.5, 8.8], p1: [51.5, 8.8], t: [51.5, 8.8] }, chi: ['agente'] },
    { id: 'S3', nome: 'scala S3', tempo: 7, ingombro: [49.9, 34.5, 3.6, 3.6], piani: { pt: [51.7, 36.3], p1: [51.7, 36.3], t: [51.7, 36.3] }, chi: ['agente'] },
    { id: 'S4', nome: 'scala di servizio S4', tempo: 7, ingombro: [8.9, 36.9, 3.6, 3.2], piani: { s: [10.7, 38.5], pt: [10.7, 38.5] }, chi: ['agente', 'detenuto'] },
    { id: 'MC', nome: 'montacarichi', tempo: 12, ingombro: [8.6, 40.9, 2.0, 2.9], piani: { s: [9.6, 42.3], pt: [9.6, 42.3] }, chi: ['agente', 'detenuto'] },
    { id: 'SC', nome: 'scala del blocco celle', tempo: 6, ingombro: [35.6, 5.4, 4, 1.2], piani: { pt: [35.2, 6.0], p1: [40.2, 6.0] }, chi: ['agente', 'detenuto'] },
  ];

  /* ---------------- stanze (per i nomi nel registro e per i divieti) ---------------- */
  const CX = [13, 16.5, 20, 23.5, 27, 30.5, 34, 37.5];
  const stanze = { s: [], pt: [], p1: [], t: [] };
  const st = (piano, id, nome, r) => stanze[piano].push({ id, nome, r });
  for (const piano of ['pt', 'p1']) CX.forEach((x, i) => {
    const n = piano === 'pt' ? 1 : 17;
    st(piano, 'C' + (n + i), 'cella C' + (n + i), [x, 0, x + 3.5, 3.8]);
    st(piano, 'C' + (n + 8 + i), 'cella C' + (n + 8 + i), [x, 8.2, x + 3.5, 12]);
  });
  [
    ['sala_comune', 'sala comune', [13, 3.8, 41, 8.2]], ['nodo_ovest', 'nodo ovest', [10.6, 3.8, 13, 12]],
    ['pulizie', 'ripostiglio delle pulizie', [10.6, 0, 13, 3.8]], ['docce', 'docce', [0, 0, 10.6, 5.6]],
    ['disimpegno_o', 'disimpegno delle docce', [5, 5.6, 10.6, 8]], ['biancheria', 'locale biancheria', [5, 8, 10.6, 12]],
    ['s1', 'scala S1', [0, 5.6, 5, 12]], ['box', 'box agenti', [41, 0, 43.4, 3.8]], ['nodo_est', 'nodo est', [41, 3.8, 43.4, 12]],
    ['posta', 'posta e telefoni', [43.4, 0, 54, 5.6]], ['disimpegno_e', 'disimpegno dello spaccio', [43.4, 5.6, 49, 8]],
    ['spaccio', 'spaccio', [43.4, 8, 49, 12]], ['s2', 'scala S2', [49, 5.6, 54, 12]],
    ['mensa', 'mensa', [0, 12, 10.6, 22]], ['corr_b', 'corridoio Ala B', [10.6, 12, 13, 34]],
    ['cucina', 'cucina', [0, 22, 10.6, 30]], ['dispensa', 'dispensa', [0, 30, 10.6, 34]], ['baia', 'baia di carico', [0, 34, 8.4, 44]],
    ['pian_s4', 'pianerottolo della S4', [8.4, 34, 13, 36.4]], ['s4', 'scala S4', [8.4, 36.4, 13, 40.6]],
    ['mc', 'montacarichi', [8.4, 40.6, 10.8, 44]], ['quadro', 'quadro elettrico', [10.8, 40.6, 13, 44]],
    ['officina', 'officina', [13, 36.4, 26, 44]], ['corr_d', 'corridoio Ala D', [13, 34, 41, 36.4]],
    ['perquisizione', 'stanza di perquisizione', [26, 36.4, 29.5, 44]], ['visite', 'sala visite', [29.5, 36.4, 41, 44]],
    ['corr_d_est', 'corridoio oltre il cancello dell’Ala D', [41, 34, 46, 36.4]], ['controllo', 'controllo visitatori', [41, 36.4, 46, 44]],
    ['portineria', 'portineria', [46, 34, 49.4, 38.6]], ['s3', 'scala S3', [49.4, 34, 54, 38.6]], ['atrio', 'atrio d’ingresso', [46, 38.6, 54, 44]],
    ['matricola', 'matricola', [43.4, 29, 54, 34]], ['biblioteca', 'biblioteca', [43.4, 22, 54, 29]],
    ['infermeria', 'infermeria', [43.4, 12, 49, 22]], ['degenza', 'degenza', [49, 12, 54, 22]],
    ['corr_c', 'corridoio Ala C', [41, 12, 43.4, 34]], ['cortile', 'cortile', [13, 12, 41, 34]],
  ].forEach(([id, n, r]) => st('pt', id, n, r));
  [
    ['ballatoi', 'ballatoi', [13, 3.8, 41, 8.2]], ['sala_comune_p1', 'sala comune del primo piano', [0, 0, 10.6, 5.6]],
    ['nodo_ovest_p1', 'nodo ovest del primo piano', [10.6, 3.8, 13, 12]], ['deposito_p1', 'deposito del primo piano', [10.6, 0, 13, 3.8]],
    ['biancheria_p1', 'biancheria del primo piano', [5, 8, 10.6, 12]], ['disimpegno_p1o', 'disimpegno ovest', [5, 5.6, 10.6, 8]], ['s1', 'scala S1', [0, 5.6, 5, 12]],
    ['comandante', 'ufficio del comandante', [0, 12, 6.2, 15.7]], ['tetto_basso', 'tetto basso dell’Ala B', [0, 12, 13, 44]],
    ['sala_controllo', 'sala controllo', [43.4, 0, 54, 5.6]], ['sala_controllo_b', 'sala controllo', [41, 0, 43.4, 3.8]],
    ['bussola', 'bussola del piano', [41, 3.8, 43.4, 12]], ['tvcc', 'sala monitor TVCC', [43.4, 8, 49, 12]],
    ['disimpegno_p1', 'disimpegno della sala controllo', [43.4, 5.6, 49, 8]], ['s2', 'scala S2', [49, 5.6, 54, 12]],
    ['corr_c1', 'corridoio agenti', [41, 12, 43.4, 34]], ['armeria', 'armeria', [43.4, 12, 54, 16.5]],
    ['spogliatoio', 'spogliatoio agenti', [43.4, 16.5, 54, 23.5]], ['ristoro', 'sala ristoro agenti', [43.4, 23.5, 54, 34]],
    ['corr_d1', 'corridoio degli uffici', [13, 34, 49.4, 36.4]],
    ['archivio', 'archivio', [13, 36.4, 21, 44]], ['direttore', 'ufficio del direttore', [21, 36.4, 30, 44]],
    ['segreteria', 'segreteria', [30, 36.4, 34.5, 44]], ['s3', 'scala S3', [49.4, 34, 54, 38.6]], ['uffici', 'uffici amministrativi', [34.5, 36.4, 47.4, 44]],
    ['bagni_p1', 'bagni del personale', [47.4, 36.4, 54, 44]],
  ].forEach(([id, n, r]) => st('p1', id, n, r));
  [
    ['centrale', 'centrale termica', [0, 0, 10.6, 5.6]], ['contatori', 'locale contatori', [10.6, 0, 13, 3.8]], ['s1', 'scala S1', [0, 5.6, 5, 12]],
    ['disimpegno_s', 'disimpegno', [5, 5.6, 10.6, 8]], ['scivolo', 'arrivo dello scivolo', [5, 8, 10.6, 12]],
    ['corr_serv', 'corridoio di servizio', [10.6, 3.8, 13, 34]], ['isolamento', 'reparto di isolamento', [13, 0, 27, 12]],
    ['lavanderia', 'lavanderia', [0, 12, 10.6, 24]], ['deposito', 'deposito', [0, 24, 10.6, 34]],
    ['generatore', 'locale del gruppo elettrogeno', [0, 34, 8.4, 44]], ['pian_s4', 'pianerottolo della S4', [8.4, 34, 13, 36.4]],
    ['s4', 'scala S4', [8.4, 36.4, 13, 40.6]], ['mc', 'montacarichi', [8.4, 40.6, 10.8, 44]], ['pompe', 'locale pompe', [10.8, 40.6, 13, 44]],
  ].forEach(([id, n, r]) => st('s', id, n, r));
  [
    ['altana_no', 'altana nord-ovest', [0.4, 0.4, 3.2, 3.2]], ['altana_se', 'altana sud-est', [50.8, 40.8, 53.6, 43.6]],
    ['tetto_a', 'tetto dell’Ala A', [0, 0, 54, 12]], ['tetto_c', 'tetto dell’Ala C', [41, 12, 54, 34]],
    ['tetto_d', 'tetto dell’Ala D', [13, 34, 54, 44]], ['tetto_basso', 'tetto basso dell’Ala B', [0, 12, 13, 44]],
  ].forEach(([id, n, r]) => st('t', id, n, r));

  // chi può andare dove: i detenuti non entrano nelle stanze elencate, i visitatori solo in quelle elencate
  const accessi = {
    detenuto: {
      vietate: {
        pt: ['box', 's2', 'corr_d_est', 'controllo', 'portineria', 's3', 'atrio', 'matricola', 'quadro', 's1', 'infermeria', 'degenza'],
        p1: ['tetto_basso', 'sala_controllo', 'sala_controllo_b', 'bussola', 'tvcc', 'disimpegno_p1', 's2', 'corr_c1', 'armeria', 'spogliatoio', 'ristoro', 'comandante', 'corr_d1', 'archivio', 'direttore', 'segreteria', 's3', 'uffici', 'bagni_p1', 's1', 'deposito_p1'],
        s: ['centrale', 'contatori', 'isolamento', 'pompe', 's1'],
        t: ['altana_no', 'altana_se', 'tetto_a', 'tetto_c', 'tetto_d', 'tetto_basso'],
      },
      // porte che un detenuto non attraversa mai, anche se le stanze ai due lati sono permesse
      porteChiuse: [['pt', 41, 32.2, 'porta degli agenti sul cortile']],
      collegamenti: ['SC', 'S4', 'MC'],
    },
    visitatore: { solo: { pt: ['atrio', 'controllo', 'visite'] }, collegamenti: [] },
    agente: { collegamenti: ['S1', 'S2', 'S3', 'S4', 'MC', 'SC'] },
    // grate fisse disegnate come cancelli: non si attraversano
    grateFisse: [['pt', 22.5, 42.4, 'gabbia degli attrezzi'], ['pt', 23.5, 40.8, 'gabbia degli attrezzi']],
  };

  /* ---------------- luoghi: punti in cui ci si ferma a fare qualcosa ---------------- */
  // ogni luogo è un insieme di posti; un posto si prenota, così due persone non stanno nello stesso punto
  const luoghi = {};
  const L = (id, piano, punti, nome) => { luoghi[id] = { piano, punti, nome }; };
  const fila = (x0, y0, x1, y1, passo) => {
    const n = Math.max(1, Math.round(Math.hypot(x1 - x0, y1 - y0) / passo)), out = [];
    for (let i = 0; i <= n; i++) out.push([+(x0 + (x1 - x0) * i / n).toFixed(2), +(y0 + (y1 - y0) * i / n).toFixed(2)]);
    return out;
  };
  const polilinea = (pts, passo) => {
    const out = [[pts[0][0], pts[0][1]]]; let resto = 0;
    for (let i = 1; i < pts.length; i++) {
      const [ax, ay] = pts[i - 1], [bx, by] = pts[i], d = Math.hypot(bx - ax, by - ay);
      let t = passo - resto;
      while (t <= d + 1e-6) { out.push([+(ax + (bx - ax) * t / d).toFixed(2), +(ay + (by - ay) * t / d).toFixed(2)]); t += passo; }
      resto = d - (t - passo);
    }
    return out;
  };
  const sgabelli = (cx, cy, w = 1.6, h = 0.8) => [[-0.4, -1], [0.4, -1], [-0.4, 1], [0.4, 1]].map(([dx, dy]) => [cx + dx, cy + dy * (h / 2 + 0.35), dy < 0 ? 90 : 270]);

  // celle: per ognuna due brande (castello), due punti in piedi per la conta, la porta
  const celle = [];
  for (const piano of ['pt', 'p1']) CX.forEach((x, i) => {
    const n = piano === 'pt' ? 1 : 17;
    celle.push({ id: 'C' + (n + i), piano, nord: true, letti: [[x + 0.55, 1.25, 90], [x + 0.8, 1.6, 90]], inPiedi: [[x + 1.7, 3.2, 270], [x + 2.5, 3.2, 270]], porta: [x + 0.85, 3.8] });
    celle.push({ id: 'C' + (n + 8 + i), piano, nord: false, letti: [[x + 0.55, 10.45, 270], [x + 0.8, 10.8, 270]], inPiedi: [[x + 1.7, 8.8, 90], [x + 2.5, 8.8, 90]], porta: [x + 0.85, 8.2] });
  });
  celle.sort((a, b) => +a.id.slice(1) - +b.id.slice(1));

  // mensa
  const codaMensa = polilinea([[5.3, 21.15], [5.3, 12.75], [9.7, 12.75], [9.7, 15.9], [11.8, 15.9], [11.8, 4.6]], 0.62);
  L('mensa.coda', 'pt', codaMensa.map(([x, y]) => [x, y, 90]), 'fila della mensa');
  L('mensa.posti', 'pt', [3.2, 7.4].flatMap(cx => [15, 17.4, 19.8].flatMap(cy => sgabelli(cx, cy))), 'tavoli della mensa');
  L('mensa.carrello', 'pt', [[9.6, 19.3, 90]], 'carrello dei vassoi');
  L('mensa.agente', 'pt', [[0.85, 13.7, 0]], 'posto dell’agente in mensa');
  L('mensa.banco', 'pt', [3.6, 4.5, 5.4, 6.3, 7.2].map(x => [x, 22.0]), 'banco di distribuzione');
  // cucina
  L('cucina.pila', 'pt', [[3.3, 22.75, 270], [7.7, 22.75, 270]], 'pile dei piatti puliti ai due capi del banco');
  L('cucina.servizio', 'pt', [[4.6, 22.75, 270], [6.4, 22.75, 270]], 'postazioni dei cuochi al banco');
  L('cucina.lavaggio', 'pt', [[1.3, 23.6, 180], [1.3, 24.8, 180]], 'lavaggio');
  L('cucina.sporchi', 'pt', [[1.4, 26.35, 180]], 'vassoi sporchi');
  L('cucina.isola', 'pt', [[4.5, 24.55, 90], [6.3, 24.55, 90], [4.5, 26.65, 270]], 'isola di cottura');
  L('cucina.preparazione', 'pt', [[3.0, 28.45, 90], [5.5, 28.45, 90]], 'tavolo di preparazione');
  L('cucina.pasto', 'pt', [[2.4, 28.45, 90], [3.4, 28.45, 90], [4.4, 28.45, 90], [5.4, 28.45, 90]], 'tavolo di preparazione');
  L('dispensa.scaffali', 'pt', [[5.2, 32.8, 90], [1.25, 31.7, 180], [3.8, 32.8, 90]], 'scaffali della dispensa');
  L('dispensa.frigo', 'pt', [[8.25, 32.6, 0]], 'cella frigorifera');
  // baia di carico e deposito
  L('baia.furgone', 'pt', [[4.2, 36.45, 90], [3.5, 36.45, 90], [4.9, 36.45, 90]], 'portellone del furgone');
  L('baia.montacarichi', 'pt', [[7.9, 42.3, 0]], 'montacarichi della baia');
  L('montacarichi.fondo', 's', [[7.9, 42.3, 0]], 'montacarichi, al gruppo elettrogeno');
  L('deposito.scaffali', 's', [25.75, 27.25, 28.75, 30.25, 31.75].flatMap(y => [[7.3, y, 180], [4.5, y, 180]]), 'scaffali del deposito');
  // pulizie
  L('pulizie.carrello', 'pt', [[11.8, 1.5, 270], [11.8, 2.6, 270], [11.3, 2.0, 270]], 'ripostiglio delle pulizie');
  // lavanderia
  L('scivolo.arrivo', 's', [[8.85, 10.1, 90]], 'carrello sotto lo scivolo');
  L('lavanderia.lavatrici', 's', [0, 1, 2, 3].map(i => [1.95, 13.55 + i * 1.3, 180]), 'lavatrici');
  L('lavanderia.essiccatoi', 's', [0, 1, 2].map(i => [3.2 + i * 1.4, 22.0, 90]), 'essiccatoi');
  L('lavanderia.piegatura', 's', [[5.5, 16.6, 270], [5.5, 16.6, 90]], 'tavoli di piegatura e stiro');
  L('lavanderia.pulito', 's', [[8.25, 20.2, 0]], 'carrello della biancheria pulita');
  // docce e biancheria
  // come nella tavola (gen3.js): la panca lungo il muro nord (7,2–10,0; 0,5–0,9), lo scaffale degli asciugamani in
  // mezzo (8,4–10,1; 2,3–2,75): si aspetta alla panca, l'asciugamano si prende dal lato sud dello scaffale
  L('docce.asciugamani', 'pt', [[8.9, 3.1, 270], [9.7, 3.1, 270]], 'asciugamani');
  L('docce.docce', 'pt', [0, 1, 2, 3, 4, 5].map(i => [0.85 + i * 0.95, 0.75, 270]), 'docce');
  L('docce.attesa', 'pt', [[8.0, 1.3, 270], [9.2, 1.3, 270], [7.2, 3.8, 270], [6.4, 3.8, 270], [5.6, 3.8, 270], [4.8, 3.8, 270]], 'panca delle docce');
  L('biancheria.scivolo', 'pt', [[9.1, 11.3, 0]], 'bocca dello scivolo');
  // telefoni, spaccio
  L('telefoni', 'pt', [0, 1, 2, 3].map(i => [52.55, 0.95 + i * 1.15, 0]), 'telefoni');
  L('telefoni.attesa', 'pt', [[50.4, 3.0, 0], [50.4, 3.8, 0], [49.6, 3.0, 0], [49.6, 3.8, 0]], 'attesa dei telefoni');
  L('spaccio.banco', 'pt', [[46.2, 9.05, 90]], 'banco dello spaccio');
  L('spaccio.coda', 'pt', [[46.65, 7.3, 90], [45.9, 6.4, 0], [45.1, 6.4, 0], [44.3, 6.4, 0], [47.5, 6.4, 180], [48.3, 6.4, 180]], 'fila dello spaccio');
  L('spaccio.cassa', 'pt', [[46.2, 10.55, 270]], 'cassa dello spaccio');
  L('spaccio.scaffali', 'pt', [[44.5, 10.9, 90], [46.2, 10.9, 90], [47.9, 10.9, 90]], 'scaffali dello spaccio');
  // biblioteca
  L('biblioteca.banco', 'pt', [[45.3, 23.6, 270]], 'banco del prestito');
  L('biblioteca.sedie', 'pt', [...sgabelli(46, 27.2, 2.2, 0.9), ...sgabelli(51, 27.4, 2.2, 0.9)], 'tavoli della biblioteca');
  L('biblioteca.scaffali', 'pt', [[49.8, 24.2, 0], [51.05, 24.2, 0], [52.3, 24.2, 0], [49.8, 23.0, 180], [51.05, 23.0, 180]], 'scaffali della biblioteca');
  L('biblioteca.carrello', 'pt', [[47.9, 23.1, 180]], 'carrello dei resi');
  // sale comuni
  const chiacchiera = (cx, cy) => [0, 1, 2].map(k => { const a = k * 2.1 + 0.4; return [+(cx + 0.6 * Math.cos(a)).toFixed(2), +(cy + 0.6 * Math.sin(a)).toFixed(2), Math.round((a * 180 / Math.PI + 180) % 360)]; });
  L('salaComune.posti', 'pt', [...[16.6, 20.8, 32.6].flatMap(cx => sgabelli(cx, 6.0)), ...chiacchiera(25.6, 6.0), ...chiacchiera(28.8, 6.1), ...chiacchiera(14.6, 6.0)], 'sala comune');
  L('salaComuneP1.posti', 'p1', [...sgabelli(3, 2.6), ...sgabelli(6.6, 2.6), ...chiacchiera(8.6, 4.6)], 'sala comune del primo piano');
  // cortile
  const [cx0, cy0, cw, ch] = C.campo;
  L('cortile.ingresso', 'pt', [[14.4, 14.2, 0]], 'porta del cortile');
  L('cortile.panche', 'pt', C.panche.flatMap(([x, y, w, h]) => {
    const n = Math.max(1, Math.floor(w / 0.75)), out = [], dir = y < 20 ? 90 : 270;
    for (let i = 0; i < n; i++) out.push([+(x + (i + 0.5) * w / n).toFixed(2), +(y + h / 2).toFixed(2), dir]);
    return out;
  }), 'panche del cortile');
  L('cortile.pancaPiana', 'pt', C.panchePiane.map(b => [...b.sdraiato, 270]), 'panche piane');
  L('cortile.attesaPesi', 'pt', C.panchePiane.flatMap(b => [[b.assiste[0], b.assiste[1], 90], [b.assiste[0] + 0.9, b.assiste[1] + 0.1, 180]]), 'accanto alle panche piane');
  L('cortile.sbarre', 'pt', C.sbarre.map(s => [s.x, s.y, 270]), 'sbarre per le trazioni');
  L('cortile.attesaSbarre', 'pt', C.sbarre.map(s => [s.x, s.y - 0.95, 90]), 'sotto le sbarre');
  L('cortile.fontanella', 'pt', [[C.fontanella[0], C.fontanella[1] - 0.55, 90]], 'fontanella');
  L('cortile.tettoia', 'pt', [[15.6, 30.0, 0], [16.5, 29.5, 90], [17.4, 30.1, 180], [16.6, 30.9, 270], [18.6, 31.2, 180]], 'sotto la tettoia');
  L('cortile.basket', 'pt', fila(cx0 + 2, cy0 + ch / 2, cx0 + cw - 2, cy0 + ch / 2, 1.6).map(([x, y]) => [x, y, 0]), 'campo da basket');
  // agenti
  L('box.sedia', 'pt', [[42.35, 2.1, 270]], 'box agenti');
  L('controllo.console', 'p1', [[46.5, 2.6, 270]], 'console della sala controllo');
  L('tvcc.sedia', 'p1', [[46.2, 9.2, 90]], 'sala monitor TVCC');
  L('portineria.sedia', 'pt', [[47.1, 37.0, 90]], 'portineria');
  L('isolamento.posto', 's', [[15.1, 9.2, 270]], 'posto agente dell’isolamento');
  L('altana.no', 't', [[1.8, 1.8, 135]], 'altana nord-ovest');
  L('altana.se', 't', [[52.2, 42.2, 225]], 'altana sud-est');
  // sala ristoro (primo piano, Ala C): a nord si mangia, a sud ci si riposa
  L('ristoro.sedie', 'p1', [47, 48.1, 49.2, 50.3].flatMap(x => [[x, 25.6, 90], [x, 27.6, 270]]), 'tavolo della sala ristoro');
  L('ristoro.caffe', 'p1', [[51.6, 24.85, 270], [50.5, 24.85, 270]], 'cucinotto della sala ristoro');
  L('ristoro.frigo', 'p1', [[53.1, 25.05, 270]], 'frigorifero della sala ristoro');
  L('ristoro.microonde', 'p1', [[52.5, 26.1, 0], [52.5, 27.2, 0]], 'microonde della sala ristoro');
  L('ristoro.divano', 'p1', [[47.6, 31.5, 90], [48.4, 31.5, 90], [49.2, 31.5, 90]], 'divano davanti alla televisione');
  L('ristoro.distributori', 'p1', [[44.8, 28.1, 180], [44.8, 29.1, 180]], 'distributori della sala ristoro');
  L('bagni.p1', 'p1', [[50.2, 39.9, 270], [51.75, 39.9, 270], [53.25, 39.9, 270]], 'bagni del personale');
  L('bagni.lavabi', 'p1', [[48.2, 39.6, 180], [48.2, 40.6, 180], [48.2, 41.6, 180]], 'lavabi dei bagni del personale');
  // gruppo elettrogeno: la porta blindata la apre un agente, che resta a guardare
  L('generatore.agente', 's', [[7.3, 40.4, 45]], 'gruppo elettrogeno');
  L('cortile.agente', 'pt', [[15.0, 15.6, 45], [39.6, 30.4, 225]], 'posti di sorveglianza del cortile');
  // visite
  const tavoliVisite = [32.2, 35.2, 38.2].flatMap(cx => [38.7, 41.7].map(cy => ({ detenuto: [cx, cy - 0.65, 90], visitatore: [cx - 0.35, cy + 0.65, 270] })));
  L('visite.detenuto', 'pt', tavoliVisite.map(t => t.detenuto), 'sgabello del detenuto');
  L('visite.visitatore', 'pt', tavoliVisite.map(t => t.visitatore), 'sgabello del visitatore');
  L('visite.scrivania', 'pt', [[30.7, 42.5, 0]], 'scrivania dell’agente in sala visite');
  L('visite.porta', 'pt', [[40.2, 41.0, 180]], 'porta dei visitatori');
  L('perquisizione.detenuto', 'pt', [[27.75, 39.6, 0]], 'perquisizione');
  L('perquisizione.agente', 'pt', [[27.75, 40.6, 270]], 'perquisizione');
  L('controllo.armadietti', 'pt', [[42.7, 42.45, 90]], 'armadietti dei visitatori');
  L('controllo.metal', 'pt', [[43.35, 39.3, 270]], 'metal detector');
  L('controllo.visitatore', 'pt', [[43.4, 38.0, 270]], 'controllo visitatori');
  L('controllo.agente', 'pt', [[44.4, 38.0, 180]], 'controllo visitatori');
  L('atrio.ingresso', 'pt', [[50.0, 43.5, 270]], 'ingresso pedonale');
  L('atrio.attesa', 'pt', [[47.1, 42.6, 0], [47.1, 43.3, 0], [48.0, 43.3, 270]], 'panca dell’atrio');

  /* ---------------- percorsi: ronde, pulizie, passeggio ---------------- */
  // tappa: [piano, x, y, sosta in secondi, direzione in cui guarda durante la sosta]
  const percorsi = {
    celle_pt: { nome: 'Ronda del blocco celle', tappe: [['pt', 11.8, 6.4, 5, 0], ['pt', 9.6, 4.8, 4, 180], ['pt', 16, 6.6, 0], ['pt', 24.2, 4.6, 3, 270], ['pt', 33.5, 7.5, 0], ['pt', 40.1, 6.4, 6, 180], ['pt', 42.2, 9.5, 4, 90], ['pt', 30.5, 4.6, 0], ['pt', 21, 7.6, 3, 90]] },
    ballatoi: { nome: 'Ronda dei ballatoi', tappe: [['p1', 11.8, 6.0, 4, 0], ['p1', 14.0, 4.4, 0], ['p1', 24.6, 4.4, 3, 90], ['p1', 39.6, 4.4, 0], ['p1', 40.3, 6.0, 5, 180], ['p1', 39.6, 7.6, 0], ['p1', 24.6, 7.6, 3, 270], ['p1', 14.0, 7.6, 0], ['p1', 4.5, 4.6, 4, 90]] },
    ala_b: { nome: 'Ronda dell’Ala B', tappe: [['pt', 11.8, 12.6, 0], ['pt', 11.2, 15.9, 4, 180], ['pt', 11.4, 25.4, 0], ['pt', 8.6, 25.6, 7, 180], ['pt', 11.4, 25.4, 0], ['pt', 11.8, 33.2, 0], ['pt', 6.6, 35.3, 7, 180], ['pt', 11.8, 35.3, 0], ['pt', 11.8, 22, 0]] },
    ala_cd: { nome: 'Ronda delle Ali C e D', tappe: [['pt', 42.2, 9.6, 3, 270], ['pt', 42.2, 18, 0], ['pt', 42.2, 25.0, 5, 0], ['pt', 42.2, 33.0, 0], ['pt', 43.2, 35.2, 3, 180],
      ['p1', 46.8, 35.2, 0], ['p1', 42.2, 33.0, 0], ['p1', 42.2, 25.0, 4, 0], ['p1', 42.2, 14.6, 3, 0], ['p1', 42.2, 33.0, 0], ['p1', 30.0, 35.2, 3, 90], ['p1', 46.8, 35.2, 0], ['pt', 43.2, 35.2, 0], ['pt', 36.0, 35.2, 0], ['pt', 28.0, 35.3, 4, 90], ['pt', 14.6, 35.4, 6, 90], ['pt', 36.0, 35.2, 0]] },
    sotterraneo: { nome: 'Ronda del sotterraneo', tappe: [['s', 11.8, 5.2, 0], ['s', 11.8, 17.7, 0], ['s', 9.6, 17.7, 6, 180], ['s', 11.8, 28.0, 0], ['s', 9.8, 28.0, 4, 180], ['s', 11.8, 35.2, 0], ['s', 6.5, 35.3, 4, 180], ['s', 11.8, 35.2, 0], ['s', 9.2, 6.8, 4, 180]] },
    cortile: { nome: 'Sorveglianza del cortile', tappe: [['pt', 15.0, 15.6, 8, 45], ['pt', 27.0, 14.2, 0], ['pt', 39.4, 15.0, 6, 135], ['pt', 39.6, 26.6, 0], ['pt', 33.6, 30.6, 8, 0], ['pt', 24.0, 32.6, 0], ['pt', 14.6, 26.0, 6, 0]] },
    ala_d: { nome: 'Ronda esterna (Ala B sud e Ala D)', tappe: [['pt', 11.8, 28.0, 0], ['pt', 11.8, 35.2, 0], ['pt', 20.0, 35.2, 0], ['pt', 14.6, 36.0, 5, 90], ['pt', 33.0, 35.2, 0], ['pt', 39.6, 35.2, 5, 0], ['pt', 24.0, 35.2, 0]] },
    // la quarta tappa sta accanto al carrello dei vassoi della tavola (9,2–10,0; 19,9–21,2), non dentro
    mensa: { nome: 'Presidio della mensa', tappe: [['pt', 0.85, 13.7, 18, 0], ['pt', 2.0, 21.0, 0], ['pt', 9.4, 13.2, 10, 135], ['pt', 9.6, 21.6, 6, 180]] },
    isolamento: { nome: 'Giro dell’isolamento', tappe: [['s', 15.1, 9.2, 40, 270], ['s', 14.0, 5.7, 2, 270], ['s', 26.0, 5.7, 2, 270], ['s', 15.1, 9.2, 0]] },
    conta_pt: { nome: 'Conta del piano terra', tappe: CX.flatMap(x => [['pt', x + 0.85, 4.45, 1.2, 270], ['pt', x + 0.85, 7.55, 1.2, 90]]) },
    conta_p1: { nome: 'Conta del primo piano', tappe: CX.flatMap(x => [['p1', x + 0.85, 4.4, 1.2, 270], ['p1', x + 0.85, 7.6, 1.2, 90]]) },
    // pulizie: si passa lo straccio avanti e indietro
    pulizia_sala: { nome: 'sala comune e nodi', tappe: [['pt', 13.6, 4.4], ['pt', 40.4, 4.4], ['pt', 40.4, 5.6], ['pt', 13.6, 5.6], ['pt', 13.6, 7.6], ['pt', 40.4, 7.6], ['pt', 42.2, 7.0], ['pt', 42.2, 11.4], ['pt', 11.8, 11.4], ['pt', 11.8, 4.4]] },
    pulizia_bd: { nome: 'corridoi delle Ali B e D', tappe: [['pt', 11.4, 12.4], ['pt', 11.4, 33.6], ['pt', 12.2, 33.6], ['pt', 12.2, 12.4], ['pt', 11.8, 34.8], ['pt', 40.4, 34.8], ['pt', 40.4, 35.8], ['pt', 13.6, 35.8]] },
    pulizia_c: { nome: 'corridoio dell’Ala C e disimpegno dello spaccio', tappe: [['pt', 41.8, 12.4], ['pt', 41.8, 33.6], ['pt', 42.6, 33.6], ['pt', 42.6, 12.4], ['pt', 42.2, 9.8], ['pt', 44.0, 6.8], ['pt', 48.4, 6.8], ['pt', 48.4, 7.5], ['pt', 44.0, 7.5]] },
    baia: { nome: 'baia di carico', tappe: [['pt', 1.2, 41.0], ['pt', 1.2, 35.0], ['pt', 2.4, 35.0], ['pt', 2.4, 43.4], ['pt', 6.4, 43.4], ['pt', 6.4, 35.0], ['pt', 7.6, 35.0], ['pt', 7.6, 41.0]] },
    passeggio: { nome: 'passeggio lungo il muro', tappe: [['pt', 15.2, 14.8], ['pt', 39.5, 14.8], ['pt', 39.6, 26.7], ['pt', 20.6, 26.9], ['pt', 15.2, 26.9]] },
  };

  /* ---------------- orario della giornata ---------------- */
  const fasce = [
    { id: 'notte', da: '21:30', a: '07:00', nome: 'Notte', detenuti: 'In cella, in branda. Luci spente alle 23.', tipo: 'notte' },
    { id: 'sveglia', da: '07:00', a: '07:30', nome: 'Sveglia e conta', detenuti: 'In piedi in cella, vicino al blindo, finché non passa la conta.', tipo: 'conta' },
    { id: 'colazione', da: '07:30', a: '08:30', nome: 'Colazione', detenuti: 'Mensa in due turni.', tipo: 'pasto', pasto: 'colazione' },
    { id: 'mattina', da: '08:30', a: '10:30', nome: 'Lavoro e tempo libero', detenuti: 'I lavoranti alle loro mansioni, gli altri scelgono un’attività.', tipo: 'giorno' },
    { id: 'aria', da: '10:30', a: '11:30', nome: 'Ora d’aria', detenuti: 'Tutti in cortile, lavoranti compresi.', tipo: 'aria' },
    { id: 'mattina2', da: '11:30', a: '12:00', nome: 'Lavoro e tempo libero', detenuti: 'Si riprende da dove si era lasciato; i cuochi preparano il pranzo.', tipo: 'giorno' },
    { id: 'pranzo', da: '12:00', a: '13:30', nome: 'Pranzo', detenuti: 'Mensa in due turni.', tipo: 'pasto', pasto: 'pranzo' },
    { id: 'conta', da: '13:30', a: '14:00', nome: 'Conta', detenuti: 'Tutti in cella per la conta di metà giornata.', tipo: 'conta' },
    { id: 'pomeriggio', da: '14:00', a: '17:30', nome: 'Lavoro, tempo libero e visite', detenuti: 'Come la mattina; dalle 14:30 alle 16:30 arrivano i visitatori.', tipo: 'giorno' },
    { id: 'sera', da: '17:30', a: '18:00', nome: 'Fine del lavoro', detenuti: 'Si chiudono biblioteca, spaccio e officina; tempo libero in sezione.', tipo: 'sezione' },
    { id: 'cena', da: '18:00', a: '19:30', nome: 'Cena', detenuti: 'Mensa in due turni.', tipo: 'pasto', pasto: 'cena' },
    { id: 'serale', da: '19:30', a: '21:00', nome: 'Socialità serale', detenuti: 'Solo in sezione: sala comune, docce, telefoni, cella.', tipo: 'sezione' },
    { id: 'chiusura', da: '21:00', a: '21:30', nome: 'Conta e chiusura', detenuti: 'In cella; il blindo si chiude dopo la conta.', tipo: 'conta' },
  ];

  /* ---------------- mensa ---------------- */
  const mensa = {
    posti: 24,
    // turno A: celle C1–C12 (dove stanno anche i giocatori), turno B: C13–C24
    turni: { A: { celle: [1, 12], ritardo: 0 }, B: { celle: [13, 24], ritardo: { colazione: 18, pranzo: 35, cena: 35 } } },
    mangiare: { colazione: [24, 34], pranzo: [48, 70], cena: [48, 70] }, // secondi reali seduti al tavolo
    scorte: { piattiPuliti: 48, maxBanco: 5 },
    passi: [
      'Al proprio turno il detenuto va in mensa e si mette in fondo alla fila, che parte dal banco, sale lungo il corridoio centrale e se serve esce in corridoio.',
      'La fila avanza di un posto ogni volta che chi è in testa prende un piatto.',
      'In testa aspetta che sul banco ci sia un piatto pronto e che si sia liberato almeno uno sgabello.',
      'Prende il piatto (1 s), sceglie lo sgabello libero più vicino e ci si siede.',
      'Mangia per il tempo del pasto, poi riporta il vassoio sul carrello vicino alla porta ed esce.',
      'Dopo il pasto resta in sezione (sala comune, docce, telefoni, cella) fino alla fine della fascia.',
    ],
    cuochi: 'Ogni cuoco prende un piatto dalla pila dei puliti al suo capo del banco, lo riempie dalla pentola e lo appoggia sul banco; se sul banco ci sono già 5 piatti aspetta. Ci sono 48 piatti: bastano per un pasto intero, e i lavapiatti li rimettono in pila fra un pasto e l’altro.',
  };

  /* ---------------- mansioni (lavoro in loop) ---------------- */
  // passo: vai = luogo; fai = che cosa si vede fare; durata in secondi reali; prendi/metti = scorte;
  // porta = oggetto in mano; ramo = scelte alternative in ordine (la prima con 'se' vera); percorso = da passare a velocità ridotta
  const mansioni = {
    cuoco: {
      nome: 'Cuoco', posti: 2, dove: 'Cucina', colore: 'lavoro',
      turni: [
        { fasce: ['colazione'], ciclo: 'servizio', finoA: -8 },
        { fasce: ['colazione'], ciclo: 'pastoCucina', ultimi: 8 },
        { fasce: ['pranzo', 'cena'], ciclo: 'servizio', finoA: -12 },
        { fasce: ['pranzo', 'cena'], ciclo: 'pastoCucina', ultimi: 12 },
        { fasce: ['sveglia', 'mattina2', 'sera'], ciclo: 'preparazione' },
        { fasce: ['mattina'], da: '09:30', ciclo: 'preparazione' },
        { fasce: ['pomeriggio'], da: '16:15', ciclo: 'preparazione' },
      ],
      cicli: {
        servizio: { nome: 'Servizio al banco', passi: [
          { vai: 'cucina.pila', fai: 'prende un piatto pulito', durata: [0.6, 0.9], prendi: 'piattiPuliti', porta: 'piatto' },
          { vai: 'cucina.servizio', fai: 'lo riempie dalla pentola e lo appoggia sul banco', durata: [1.0, 1.5], posa: true, metti: 'banco' },
        ] },
        preparazione: { nome: 'Preparazione del pasto', passi: [
          { vai: 'dispensa.scaffali', fai: 'prende gli ingredienti in dispensa', durata: [2, 4], prendi: 'viveri', seVuoto: 'salta', porta: 'cassetta' },
          { vai: 'cucina.preparazione', fai: 'taglia e prepara', durata: [10, 16], posa: true },
          { vai: 'cucina.isola', fai: 'cucina sull’isola', durata: [10, 18] },
        ] },
        pastoCucina: { nome: 'Pasto in cucina', passi: [{ vai: 'cucina.pasto', fai: 'mangia in piedi al tavolo di preparazione', durata: [20, 30] }, { vai: 'cucina.isola', fai: 'pulisce l’isola', durata: [6, 10] }] },
      },
    },
    lavapiatti: {
      nome: 'Lavapiatti', posti: 2, dove: 'Cucina', colore: 'lavoro',
      turni: [
        { fasce: ['colazione', 'pranzo', 'cena'], ciclo: 'lavaggio', finoA: -12 },
        { fasce: ['colazione', 'pranzo', 'cena'], ciclo: 'pastoCucina', ultimi: 12 },
        { fasce: ['sveglia', 'mattina', 'mattina2', 'conta', 'sera'], ciclo: 'lavaggio' },
        { fasce: ['pomeriggio'], a: '15:00', ciclo: 'lavaggio' },
        { fasce: ['serale'], a: '20:15', ciclo: 'lavaggio' },
      ],
      cicli: {
        lavaggio: { nome: 'Lavaggio', passi: [{ ramo: [
          { se: 'sporchi > 0', nome: 'ci sono vassoi sporchi', passi: [
            { vai: 'cucina.sporchi', fai: 'prende una pila di vassoi sporchi (fino a 4)', durata: [0.8, 1.2], prendi: 'sporchi', quanti: 4, porta: 'piatti' },
            { vai: 'cucina.lavaggio', fai: 'lava i piatti', durata: [7, 10] },
            { vai: 'cucina.pila', fai: 'appoggia i piatti puliti sulla pila del banco', durata: [0.6, 0.9], posa: true, metti: 'piattiPuliti' },
          ] },
          { se: 'carrello >= 6 || carrello > 0 && !pasto', nome: 'il carrello in mensa si è riempito', passi: [
            { vai: 'mensa.carrello', fai: 'va a prendere il carrello dei vassoi in mensa', durata: [1.5, 2], prendiTutto: 'carrello', porta: 'carrello' },
            { vai: 'cucina.sporchi', fai: 'scarica i vassoi accanto al lavaggio', durata: [2, 3], posa: true, mettiTutto: 'sporchi' },
          ] },
          { nome: 'non c’è niente da lavare', passi: [
            { vai: 'cucina.isola', fai: 'raccoglie pentole e teglie', durata: [2, 3], porta: 'pentola' },
            { vai: 'cucina.lavaggio', fai: 'lava pentole e teglie', durata: [8, 12], posa: true },
          ] },
        ] }] },
        pastoCucina: { nome: 'Pasto in cucina', passi: [{ vai: 'cucina.pasto', fai: 'mangia al tavolo di preparazione', durata: [20, 30] }] },
      },
    },
    scaricatore: {
      nome: 'Scaricatore', posti: 3, dove: 'Baia di carico, dispensa, montacarichi', colore: 'lavoro',
      turni: [{ fasce: ['mattina', 'mattina2', 'pomeriggio'], ciclo: 'scarico' }],
      cicli: {
        scarico: { nome: 'Scarico del furgone', passi: [{ ramo: [
          { se: 'furgone > 0', nome: 'il furgone è in baia', passi: [
            { vai: 'baia.furgone', fai: 'prende una cassa dal furgone', durata: [1.5, 2.5], prendi: 'furgone', porta: 'cassa' },
            { ramo: [
              { se: 'caso < 40', nome: 'viveri', passi: [{ vai: 'dispensa.scaffali', fai: 'porta i viveri in dispensa', durata: [1.5, 2.5], posa: true, metti: 'viveri' }] },
              { nome: 'materiali', passi: [{ vai: 'baia.montacarichi', fai: 'carica la cassa sul montacarichi e lo manda giù', durata: [1.5, 2.5], posa: true, metti: 'montacarichi' }] },
            ] },
          ] },
          { nome: 'il furgone non c’è', passi: [{ percorso: 'baia', fai: 'spazza la baia aspettando il furgone', velocita: 'straccio' }, { vai: 'baia.furgone', fai: 'aspetta il furgone', durata: [6, 10] }] },
        ] }] },
      },
    },
    pulizie: {
      nome: 'Addetto alle pulizie', posti: 3, dove: 'Corridoi e sala comune', colore: 'lavoro',
      settori: ['pulizia_sala', 'pulizia_bd', 'pulizia_c'],
      turni: [{ fasce: ['mattina', 'mattina2', 'pomeriggio'], ciclo: 'pavimenti' }],
      cicli: {
        pavimenti: { nome: 'Pulizia dei pavimenti', passi: [
          { vai: 'pulizie.carrello', fai: 'riempie il secchio e prende il mocio', durata: [3, 5], porta: 'secchio', inizioTurno: true },
          { percorso: 'settore', fai: 'passa lo straccio', velocita: 'straccio', bagna: true },
          { vai: 'pulizie.carrello', fai: 'cambia l’acqua del secchio', durata: [3, 5] },
        ], fine: { vai: 'pulizie.carrello', fai: 'rimette a posto il carrello', durata: [2, 3], posa: true } },
      },
    },
    lavanderia: {
      nome: 'Addetto alla lavanderia', posti: 2, dove: 'Lavanderia e deposito (sotterraneo)', colore: 'lavoro',
      // 'se': il turno vale solo quando la condizione sulle scorte è vera
      turni: [{ fasce: ['mattina', 'mattina2', 'pomeriggio'], se: 'montacarichi > 0 && furgone == 0', nota: 'quando il furgone è ripartito e nel montacarichi ci sono casse', ciclo: 'montacarichi' },
        { fasce: ['mattina', 'mattina2', 'pomeriggio'], ciclo: 'bucato' }],
      cicli: {
        montacarichi: { nome: 'Dal montacarichi al deposito', passi: [{ ramo: [
          { se: 'montacarichi > 0', nome: 'ci sono casse nel montacarichi', passi: [
            { vai: 'montacarichi.fondo', fai: 'carica sul carrello le casse del montacarichi (fino a 3)', durata: [2, 3], prendi: 'montacarichi', quanti: 3, porta: 'carrello' },
            { vai: 'deposito.scaffali', fai: 'sistema il materiale sugli scaffali del deposito', durata: [3, 5], posa: true, metti: 'deposito' },
          ] },
          { nome: 'il montacarichi è vuoto', passi: [{ vai: 'lavanderia.essiccatoi', fai: 'controlla gli essiccatoi', durata: [3, 5] }] },
        ] }] },
        bucato: { nome: 'Bucato', passi: [{ ramo: [
          { se: 'scivolo > 0', nome: 'c’è biancheria sotto lo scivolo', passi: [
            { vai: 'scivolo.arrivo', fai: 'prende un sacco di biancheria sporca', durata: [1.5, 2.5], prendi: 'scivolo', porta: 'sacco' },
            { vai: 'lavanderia.lavatrici', fai: 'carica la lavatrice', durata: [3, 5], posa: true },
            { vai: 'lavanderia.essiccatoi', fai: 'sposta il bucato nell’essiccatoio', durata: [3, 4] },
            { vai: 'lavanderia.piegatura', fai: 'piega e stira', durata: [8, 12], porta: 'pila' },
            { vai: 'lavanderia.pulito', fai: 'mette la biancheria pulita sul carrello', durata: [1.5, 2], posa: true, metti: 'biancheria' },
          ] },
          { nome: 'lo scivolo è vuoto', passi: [{ vai: 'lavanderia.piegatura', fai: 'stira le divise', durata: [10, 16] }, { vai: 'lavanderia.essiccatoi', fai: 'controlla gli essiccatoi', durata: [3, 5] }] },
        ] }] },
      },
    },
    bibliotecario: {
      nome: 'Bibliotecario', posti: 1, dove: 'Biblioteca', colore: 'lavoro',
      turni: [{ fasce: ['mattina', 'mattina2', 'pomeriggio'], ciclo: 'prestito' }],
      cicli: {
        prestito: { nome: 'Prestito e riordino', passi: [
          { vai: 'biblioteca.banco', fai: 'registra i prestiti al banco', durata: [14, 22] },
          { vai: 'biblioteca.carrello', fai: 'prende i libri resi dal carrello', durata: [2, 3], porta: 'libri' },
          { vai: 'biblioteca.scaffali', fai: 'rimette i libri sugli scaffali', durata: [5, 8], posa: true },
        ] },
      },
    },
    spesino: {
      nome: 'Spesino', posti: 1, dove: 'Spaccio', colore: 'lavoro',
      turni: [{ fasce: ['mattina', 'mattina2'], da: '09:00', ciclo: 'spaccio' }, { fasce: ['pomeriggio'], a: '17:00', ciclo: 'spaccio' }],
      cicli: {
        spaccio: { nome: 'Banco dello spaccio', passi: [{ ramo: [
          { se: 'clienti > 0', nome: 'c’è qualcuno al banco', passi: [
            { vai: 'spaccio.scaffali', fai: 'prende la merce dallo scaffale', durata: [2, 3.5], porta: 'pacco' },
            { vai: 'spaccio.cassa', fai: 'consegna e la scala dal conto del detenuto', durata: [2, 3], posa: true, servi: 'spaccio' },
          ] },
          { nome: 'nessun cliente', passi: [{ vai: 'spaccio.scaffali', fai: 'riordina gli scaffali', durata: [5, 9] }, { vai: 'spaccio.cassa', fai: 'aspetta i clienti dietro la grata', durata: [3, 6] }] },
        ] }] },
      },
    },
    officina: {
      nome: 'Falegname', posti: 3, dove: 'Officina', colore: 'lavoro',
      turni: [{ fasce: ['mattina', 'mattina2', 'pomeriggio'], ciclo: 'banco' }],
      cicli: {
        banco: { nome: 'Lavoro al banco', passi: [
          { vai: 'officina.materiali', fai: 'prende un listello dal deposito materiali', durata: [2, 3], porta: 'listello' },
          { vai: 'officina.macchine', fai: 'lo taglia alla macchina', durata: [5, 8], rumoroso: true },
          { vai: 'officina.banchi', fai: 'lo monta e lo carteggia al banco', durata: [18, 28], posa: true },
          { vai: 'officina.finiti', fai: 'appoggia il pezzo finito', durata: [1.5, 2] },
        ] },
      },
    },
  };
  // (gli arredi: strumenti/arredi/genera.js, «officina»; i punti sono centri delle celle da 25 cm della griglia)
  // tre posti per ognuno dei passi del ciclo (i falegnami sono tre): chi trova i posti occupati aspetta dove si trova,
  // a 3 m dal luogo, cioè nel corridoio fra le macchine e i banchi o davanti alla porta a sbarre
  // davanti alla rastrelliera dei listelli, sul muro ovest (13,13–13,63 × 39,5–40,5), e allo scaffale, guardandoli
  L('officina.materiali', 'pt', [[14.125, 39.625, 180], [14.125, 40.375, 180], [14.125, 38.625, 180]], 'materiali dell’officina');
  // davanti alla sega a nastro, al trapano a colonna e alla mola, sul muro nord, guardandoli
  L('officina.macchine', 'pt', [[17.125, 37.625, 270], [18.375, 37.625, 270], [16.125, 37.375, 270]], 'macchine utensili');
  // sugli sgabelli davanti ai quattro banchi del muro sud, guardando il banco (chi lavora in piedi su uno sgabello alto
  // ci sta seduto: Popolazione)
  L('officina.banchi', 'pt', [16.125, 17.875, 19.625, 21.375].map(x => [x, 42.625, 90]), 'banchi dell’officina');
  // davanti al cassone dei pezzi finiti (19,92–20,84 × 36,55–37,21), al suo angolo ovest e al suo fianco est, guardandolo
  L('officina.finiti', 'pt', [[20.375, 37.625, 270], [19.625, 37.625, 315], [21.375, 37.125, 180]], 'pezzi finiti');

  /* ---------------- tempo libero ---------------- */
  // durata in minuti di gioco; 'resto' nei passi = il tempo che avanza dell'attività
  const tempoLibero = [
    { id: 'biblioteca', nome: 'Biblioteca', dove: 'Ala C', fasce: ['mattina', 'mattina2', 'pomeriggio'], minuti: [20, 40], peso: 2, gusti: { lettore: 4 },
      passi: [{ vai: 'biblioteca.scaffali', fai: 'sceglie un libro', durata: [4, 8] }, { vai: 'biblioteca.sedie', fai: 'legge', durata: 'resto' }] },
    { id: 'spaccio', nome: 'Spaccio', dove: 'testata est dell’Ala A', fasce: ['mattina', 'mattina2', 'pomeriggio'], aperto: 'spesino', minuti: [6, 12], peso: 1.2, gusti: { commerciante: 3 },
      passi: [{ vai: 'spaccio.banco', coda: 'spaccio.coda', fai: 'compra caffè e sigarette', cliente: 'spaccio', durata: [2, 3] }] },
    { id: 'docce', nome: 'Doccia', dove: 'testata ovest dell’Ala A', fasce: ['mattina', 'mattina2', 'pomeriggio', 'sezione', 'pasto'], minuti: [12, 20], peso: 1.3,
      passi: [
        { vai: 'docce.asciugamani', fai: 'prende l’asciugamano', durata: [1.5, 2.5], porta: 'asciugamano' },
        { vai: 'docce.docce', coda: 'docce.attesa', fai: 'si fa la doccia', durata: [16, 24] },
        { vai: 'biancheria.scivolo', fai: 'butta l’asciugamano nello scivolo della biancheria', durata: [1.2, 1.8], posa: true, metti: 'scivolo' },
      ] },
    { id: 'sala', nome: 'Sala comune', dove: 'Ala A', fasce: ['mattina', 'mattina2', 'pomeriggio', 'sezione', 'pasto'], minuti: [15, 35], peso: 3, gusti: { socievole: 3 },
      passi: [{ vai: 'salaComune.posti', fai: ['gioca a carte', 'chiacchiera', 'scrive una lettera', 'guarda gli altri giocare'], durata: 'resto' }] },
    { id: 'salaP1', nome: 'Sala comune del primo piano', dove: 'testata ovest, primo piano', fasce: ['mattina', 'mattina2', 'pomeriggio', 'sezione', 'pasto'], minuti: [15, 30], peso: 1.5, soloPiano: 'p1', gusti: { socievole: 2 },
      passi: [{ vai: 'salaComuneP1.posti', fai: ['gioca a dama', 'chiacchiera'], durata: 'resto' }] },
    { id: 'telefoni', nome: 'Telefonata', dove: 'posta e telefoni', fasce: ['mattina', 'mattina2', 'pomeriggio', 'sezione'], a: '20:30', minuti: [8, 14], peso: 0.8, gusti: { commerciante: 2 },
      passi: [{ vai: 'telefoni', coda: 'telefoni.attesa', fai: 'telefona a casa', durata: [10, 18] }] },
    { id: 'cella', nome: 'Riposo in cella', dove: 'la propria cella', fasce: ['mattina', 'mattina2', 'pomeriggio', 'sezione', 'pasto'], minuti: [15, 30], peso: 0.8, gusti: { solitario: 3 },
      passi: [{ vai: 'cella.letto', fai: ['riposa in branda', 'legge in branda'], durata: 'resto' }] },
    // la sala visite non si sceglie: ci si va quando arriva un visitatore (vedi visite)
  ];

  /* ---------------- ora d'aria ---------------- */
  const aria = [
    { id: 'basket', nome: 'Basket', minuti: [20, 40], peso: 2, gusti: { sportivo: 4 }, max: 8,
      descr: 'Si gioca a tutto campo da quattro giocatori in su (fino a 4 contro 4); con meno di quattro si fanno tiri a un canestro.' },
    { id: 'pancaPiana', nome: 'Panca piana', minuti: [12, 20], peso: 1, gusti: { sportivo: 3 },
      passi: [
        { vai: 'cortile.pancaPiana', coda: 'cortile.attesaPesi', fai: 'serie di panca piana', durata: [10, 16], anim: 'pesi' },
        { vai: 'cortile.attesaPesi', fai: 'recupera e fa assistenza', durata: [8, 12] },
        { vai: 'cortile.pancaPiana', coda: 'cortile.attesaPesi', fai: 'seconda serie', durata: [10, 16], anim: 'pesi' },
      ] },
    { id: 'sbarre', nome: 'Trazioni alla sbarra', minuti: [8, 14], peso: 1, gusti: { sportivo: 3 },
      passi: [
        { vai: 'cortile.sbarre', coda: 'cortile.attesaSbarre', fai: 'trazioni alla sbarra', durata: [6, 10], anim: 'trazioni' },
        { vai: 'cortile.attesaSbarre', fai: 'recupera', durata: [8, 12] },
        { vai: 'cortile.sbarre', coda: 'cortile.attesaSbarre', fai: 'trazioni alla sbarra', durata: [6, 10], anim: 'trazioni' },
      ] },
    { id: 'panche', nome: 'Seduto sulle panche', minuti: [15, 30], peso: 2, gusti: { socievole: 2, lettore: 2 },
      passi: [{ vai: 'cortile.panche', fai: ['chiacchiera seduto', 'prende il sole', 'guarda la partita'], durata: 'resto' }] },
    { id: 'passeggio', nome: 'Passeggio', minuti: [15, 30], peso: 2, gusti: { solitario: 3 },
      passi: [{ percorso: 'passeggio', fai: 'cammina lungo il muro', giri: [2, 4], velocita: 'ronda' }] },
    { id: 'tettoia', nome: 'Sotto la tettoia', minuti: [10, 20], peso: 0.8, gusti: { commerciante: 2 },
      passi: [{ vai: 'cortile.tettoia', fai: 'fuma all’ombra', durata: 'resto' }] },
    { id: 'fontanella', nome: 'Fontanella', minuti: [2, 3], peso: 0.3,
      passi: [{ vai: 'cortile.fontanella', fai: 'beve alla fontanella', durata: [3, 5] }] },
  ];

  /* ---------------- popolazione ---------------- */
  const nomi = ['Abate', 'Barone', 'Caruso', 'D’Amico', 'Esposito', 'Ferrara', 'Galli', 'Iacono', 'Lombardo', 'Mancuso', 'Neri', 'Orlando', 'Palumbo', 'Quaranta', 'Rinaldi', 'Sala', 'Testa', 'Urso', 'Valenti', 'Zanetti',
    'Amato', 'Bruno', 'Conti', 'De Luca', 'Fabbri', 'Gentile', 'Leone', 'Marino', 'Negri', 'Pace', 'Riva', 'Santoro', 'Toscano', 'Vitale', 'Bellini', 'Cattaneo', 'Donati', 'Farina', 'Grasso', 'Longo', 'Messina', 'Parisi', 'Rizzi', 'Serra'];
  const gusti = ['sportivo', 'socievole', 'lettore', 'solitario', 'commerciante', 'sportivo', 'socievole'];
  // i giocatori stanno nelle celle C4 e C5; le altre celle occupate hanno due detenuti ciascuna
  const celleOccupate = ['C1', 'C2', 'C3', 'C6', 'C7', 'C8', 'C9', 'C10', 'C11', 'C12', 'C13', 'C14', 'C15', 'C16', 'C17', 'C18', 'C19', 'C20', 'C21', 'C22', 'C23', 'C24'];
  // assegnazione dei lavori: i lavoranti di cucina sono del turno B, così i turni in mensa si equilibrano
  const lavori = {
    C13: ['cuoco', 'lavapiatti'], C14: ['cuoco', 'lavapiatti'], C1: ['scaricatore', null], C2: ['scaricatore', null], C9: ['scaricatore', null],
    C3: ['pulizie', null], C10: ['pulizie', null], C17: ['pulizie', null], C18: ['lavanderia', null], C19: ['lavanderia', null],
    C11: ['bibliotecario', null], C6: ['spesino', null], C7: ['officina', null], C15: ['officina', null], C20: ['officina', null],
  };
  const detenuti = [];
  celleOccupate.forEach((c, i) => [0, 1].forEach(k => {
    const n = detenuti.length;
    detenuti.push({ id: 'D' + (n + 1), nome: nomi[n % nomi.length], cella: c, letto: k, gusto: gusti[n % gusti.length], lavoro: (lavori[c] || [])[k] || null });
  }));

  /* ---------------- agenti ---------------- */
  // compito: posto (fermo), ronda (percorso in loop), pausa (ristoro). 'reagisce' = lascia il compito per andare a vedere un rumore
  const agenti = [
    { id: 'A1', nome: 'Ag. Ferri', ruolo: 'Box agenti del blocco celle', orario: [{ fasce: ['sveglia', 'conta', 'chiusura'], compito: { tipo: 'ronda', percorso: 'conta_pt', reagisce: false } }], base: { tipo: 'posto', luogo: 'box.sedia', reagisce: false } },
    { id: 'A2', nome: 'Ag. Russo', ruolo: 'Sala controllo (cancelli)', base: { tipo: 'posto', luogo: 'controllo.console', reagisce: false } },
    { id: 'A3', nome: 'Ag. Greco', ruolo: 'Sala monitor TVCC', base: { tipo: 'posto', luogo: 'tvcc.sedia', reagisce: false, telecamere: true } },
    { id: 'A4', nome: 'Ag. Colombo', ruolo: 'Portineria', base: { tipo: 'posto', luogo: 'portineria.sedia', reagisce: false },
      orario: [{ da: '13:00', a: '14:00', compito: { tipo: 'pranzo' } }] },
    // 'vicino': risponde solo ai rumori che sente lui e non si allontana dal posto più di tanti metri
    { id: 'A5', nome: 'Ag. Ricci', ruolo: 'Isolamento', vicino: 12, base: { tipo: 'ronda', percorso: 'isolamento', reagisce: true } },
    { id: 'A6', nome: 'Ag. Marchetti', ruolo: 'Altana nord-ovest', base: { tipo: 'posto', luogo: 'altana.no', reagisce: false, scruta: true } },
    { id: 'A7', nome: 'Ag. Pellegrini', ruolo: 'Altana sud-est', base: { tipo: 'posto', luogo: 'altana.se', reagisce: false, scruta: true } },
    { id: 'A8', nome: 'Ag. Moretti', ruolo: 'Pattuglia del blocco celle', pattuglia: true, base: { tipo: 'ronda', percorso: 'celle_pt', reagisce: true },
      orario: [{ da: '09:15', a: '09:35', compito: { tipo: 'pausa' } }] },
    { id: 'A9', nome: 'Ag. Fontana', ruolo: 'Pattuglia dei ballatoi', pattuglia: true, base: { tipo: 'ronda', percorso: 'ballatoi', reagisce: true },
      orario: [{ fasce: ['sveglia', 'conta', 'chiusura'], compito: { tipo: 'ronda', percorso: 'conta_p1', reagisce: false } }, { da: '15:00', a: '15:20', compito: { tipo: 'pausa' } }] },
    { id: 'A10', nome: 'Ag. Rinaldi', ruolo: 'Pattuglia dell’Ala B (mensa, cucina, baia)', pattuglia: true, base: { tipo: 'ronda', percorso: 'ala_b', reagisce: true },
      orario: [{ da: '16:00', a: '16:20', compito: { tipo: 'pausa' } }] },
    { id: 'A11', nome: 'Ag. Gatti', ruolo: 'Pattuglia delle Ali C e D', pattuglia: true, base: { tipo: 'ronda', percorso: 'ala_cd', reagisce: true },
      orario: [{ fasce: ['aria'], compito: { tipo: 'ronda', percorso: 'cortile', reagisce: true } }, { da: '13:00', a: '14:00', compito: { tipo: 'posto', luogo: 'portineria.sedia', reagisce: false, fai: 'sostituisce il portiere in pausa pranzo' } }, { da: '15:30', a: '15:50', compito: { tipo: 'pausa' } }] },
    { id: 'A12', nome: 'Ag. Benedetti', ruolo: 'Pattuglia del sotterraneo', pattuglia: true, base: { tipo: 'ronda', percorso: 'sotterraneo', reagisce: true },
      orario: [{ fasce: ['mattina', 'mattina2', 'pomeriggio'], se: 'montacarichi > 0 && furgone == 0', nota: 'quando c’è da svuotare il montacarichi', compito: { tipo: 'posto', luogo: 'generatore.agente', reagisce: true, fai: 'apre il gruppo elettrogeno e guarda chi svuota il montacarichi' } },
        { da: '10:00', a: '10:20', compito: { tipo: 'pausa' } }] },
    { id: 'A13', nome: 'Ag. Mariani', ruolo: 'Jolly: mensa, cortile, Ala D', pattuglia: true, base: { tipo: 'ronda', percorso: 'ala_d', reagisce: true },
      orario: [{ fasce: ['colazione', 'pranzo', 'cena'], compito: { tipo: 'ronda', percorso: 'mensa', reagisce: true } }, { fasce: ['aria'], compito: { tipo: 'ronda', percorso: 'cortile', reagisce: true } }, { da: '14:00', a: '14:20', compito: { tipo: 'pausa' } }] },
  ];
  // pausa e pranzo: soste in fila; 'prob' = percentuale di volte in cui la sosta c'è, 'tra' = ne sceglie una libera,
  // l'ultima sosta non ha durata e dura fino alla fine della finestra d'orario
  const pausa = {
    descr: 'Ogni agente di pattuglia ha venti minuti di pausa nella sala ristoro (primo piano, Ala C). Ci va per la scala più vicina, a volte passa prima dai bagni del personale, si fa un caffè al cucinotto e poi si siede al tavolo, sul divano davanti alla televisione o resta in piedi ai distributori. Intanto il suo giro resta scoperto.',
    passi: [
      { prob: 35, passi: [{ luogo: 'bagni.p1', fai: 'è in bagno', durata: [3, 5] }, { luogo: 'bagni.lavabi', fai: 'si lava le mani', durata: [1, 1.5] }] },
      { luogo: 'ristoro.caffe', fai: 'si fa un caffè al cucinotto', durata: [2, 3] },
      { tra: [
        { luogo: 'ristoro.sedie', fai: 'beve il caffè al tavolo', anim: 'seduto' },
        { luogo: 'ristoro.divano', fai: 'guarda la televisione dal divano, di spalle alla porta', anim: 'seduto' },
        { luogo: 'ristoro.distributori', fai: 'chiacchiera davanti ai distributori', anim: 'guarda' },
      ] },
    ],
  };
  const pranzo = {
    descr: 'Il portiere pranza dalle 13 alle 14 nella sala ristoro, con il pranzo che si porta da casa: lo prende dal frigorifero, lo scalda al microonde e mangia al tavolo. In portineria lo sostituisce la pattuglia delle Ali C e D.',
    passi: [
      { luogo: 'ristoro.frigo', fai: 'prende il suo pranzo dal frigorifero', durata: [1, 1.5] },
      { luogo: 'ristoro.microonde', fai: 'scalda il pranzo al microonde', durata: [4, 6] },
      { luogo: 'ristoro.sedie', fai: 'pranza al tavolo', anim: 'seduto' },
    ],
  };

  /* ---------------- rumore e reazioni ---------------- */
  const rumori = [
    { id: 'lattina', nome: 'Lattina vuota', raggio: 9, agenti: 1 },
    { id: 'vassoio', nome: 'Vassoio di metallo', raggio: 15, agenti: 1 },
    { id: 'bidone', nome: 'Bidone rovesciato', raggio: 22, agenti: 2 },
  ];
  // priorità: un comportamento ne interrompe un altro solo se ha priorità più alta; finito, si torna a quello di sotto
  const priorita = [
    { livello: 0, nome: 'Routine', esempi: 'mansioni, tempo libero, pasti, conta, ronde, posti fissi' },
    { livello: 2, nome: 'Curiosità', esempi: 'un detenuto che sente un rumore vicino si gira a guardare per qualche secondo' },
    { livello: 3, nome: 'Controllo di un rumore', esempi: 'l’agente lascia la ronda o il presidio, va sul punto e ispeziona' },
    { livello: 4, nome: 'Servizio visite', esempi: 'scorta e perquisizione del detenuto, controllo del visitatore: non si interrompe per un rumore' },
  ];
  const reazioni = {
    udito: 'Il rumore si propaga come chi cammina: conta la distanza a piedi, attraverso porte e corridoi, non in linea d’aria. Un muro pieno lo ferma.',
    curiosita: { raggio: 7, secondi: [1.5, 3] },
    ispezione: { punti: 3, raggio: 2.5, sosta: [1.2, 2], velocita: 'corsa' },
    unione: 5, // metri: un rumore vicino a un controllo già in corso sposta l'agente che sta già controllando
    radio: 'Gli agenti a un posto fisso non si muovono: se sentono il rumore e nessuna pattuglia lo ha sentito, chiamano via radio la pattuglia libera più vicina. Fa eccezione l’agente dell’isolamento, che esce a vedere ma non si allontana più di dodici metri dal suo posto.',
    telecamere: { ritardo: 2.5, descr: 'Se il rumore cade nel campo di una telecamera e l’agente del TVCC è al suo posto, dopo due secondi e mezzo manda la pattuglia libera più vicina, anche se nessuno ha sentito.' },
    ripresa: 'Finito il controllo l’agente riprende esattamente il comportamento interrotto: la ronda riparte verso la tappa a cui stava andando, il presidio torna al suo punto, il lavoratore torna al passo del ciclo in cui era.',
    pavimentoBagnato: 90, // secondi: quanto resta bagnato il pavimento dopo lo straccio
  };

  /* ---------------- visite ---------------- */
  const visite = {
    orario: ['14:30', '16:30'],
    programmate: ['14:35', '15:10', '15:45'],
    durata: 25, // minuti di gioco seduti al tavolo
    agenti: 2,
    passi: [
      ['Visitatore', 'Entra dall’ingresso pedonale e aspetta sulla panca dell’atrio.'],
      ['Sistema', 'Si attivano le due pattuglie libere più vicine alla sala visite. Se non ce ne sono due libere il visitatore aspetta.'],
      ['Agente al detenuto', 'Quello dei due più vicino al detenuto va a prenderlo dove si trova, in qualunque stanza. Il detenuto lascia quello che sta facendo e lo segue: con la scorta passa anche dai corridoi degli agenti, perché i cancelli li apre lui.'],
      ['Agente al visitatore', 'L’altro va al controllo visitatori: armadietto, metal detector, perquisizione leggera.'],
      ['Perquisizione', 'Il detenuto viene perquisito nella sua stanza, poi passa in sala visite dalla porta a sbarre.'],
      ['Colloquio', 'Detenuto e visitatore al tavolo; un agente alla scrivania, l’altro alla porta dei visitatori. Le due pattuglie restano ferme per tutto il colloquio.'],
      ['Uscita', 'Il visitatore torna all’atrio con il suo agente ed esce. Il detenuto viene perquisito di nuovo e riprende la sua giornata.'],
      ['Ripresa', 'I due agenti tornano alle loro ronde, dalla tappa a cui stavano andando.'],
    ],
  };

  const furgone = { consegne: [['09:00', 14], ['14:30', 14]], descr: 'Il furgone entra in retromarcia due volte al giorno con le casse; resta in baia finché non è vuoto.' };
  const scorteIniziali = { piattiPuliti: mensa.scorte.piattiPuliti, banco: 0, carrello: 0, sporchi: 0, furgone: 0, viveri: 6, deposito: 30, scivolo: 6, biancheria: 0, clienti: 0, montacarichi: 0 };

  return {
    tempo, velocita, livelli, collegamenti, stanze, accessi, luoghi, celle, percorsi, fasce, mensa, mansioni,
    tempoLibero, aria, detenuti, agenti, pausa, pranzo, rumori, priorita, reazioni, visite, furgone, scorteIniziali, cortile: C,
  };
});
