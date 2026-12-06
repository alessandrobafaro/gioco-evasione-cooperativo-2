// La vita nelle celle: ogni cella doppia (C1–C32) racconta chi ci abita con 4–7 oggetti del modello M6-vita-celle
// (asset/blender/m6_vita_celle.py) e la moka del B15. Nelle quattro celle d'isolamento solo le tacche e una scritta.
//
// Chi abita una cella lo dice il suo numero, senza caso: carattere = (7 · n) mod 15, così le celle accanto, quelle di
// fronte e quella sopra (o sotto) non si somigliano mai. Le celle con lo stesso carattere (n e n + 15) prendono un
// oggetto in più diverso, e i colori (ciabatte, asciugamano, bucato, poster) e i piccoli giri e spostamenti vengono da
// un numero calcolato dal numero della cella. La C4 è quella dei quattro giocatori: ha un suo allestimento.
//
// I posti (coordinate della cella nord, x0 = inizio della cella; nella cella sud y → 12 − y e nord ↔ sud):
//   W1a, W1b, W1c  muro ovest accanto al letto basso, y 0,95 / 1,4 / 1,85, a 0,88 m (foto e disegni)
//   W2             muro ovest sopra il letto alto, y 1,4, a 2,15 m (un poster)
//   N1             muro della finestra sotto il televisore, x0 + 2,95, a 1,15 m (il calendario)
//   S1             muro della porta, x0 + 2,15: un poster a 1,45 m oppure il filo del bucato a 1,85 m
//   E1, E2         muro est: l'asciugamano a y 1,6 (fra la mensola e il lavabo), il santino sopra la mensola
//   M1, M2, M3     sulla mensola (tre posti a 25 cm); T1, T2, T3 sul tavolino (T3 è quello del fornelletto)
//   F3, F4, F5     a terra: i pesi sotto la mensola, le ciabatte accanto al letto, il tappetino in mezzo
//   MOKA           la moka al posto del pentolino sul fornelletto
// Niente a terra lungo il muro della porta (ci si va a mettere in piedi), sotto il letto (nascondiglio) e nella corsa
// delle ante degli armadietti; niente nelle fasce d'ombra degli spigoli (22 cm dagli angoli, 28 dal pavimento).
// Tutti senza collisione: sono piccoli o piatti, e la simulazione non li conosce (fonte «aggiunto»).
'use strict';

const CX = [13, 16.5, 20, 23.5, 27, 30.5, 34, 37.5];
const M6 = 'M6-vita-celle';

// un numero in [0, 1) dal numero della cella e da una chiave (sempre lo stesso)
function caso(n, k) {
  let x = Math.imul(n * 73856093 ^ (k + 1) * 19349663, 2654435761) >>> 0;
  x ^= x >>> 15; x = Math.imul(x, 2246822519) >>> 0; x ^= x >>> 13;
  return (x >>> 0) / 4294967296;
}

const VARIANTI = {
  CIABATTE: ['M6_CiabatteBlu', 'M6_CiabatteNere'],
  ASCIUGAMANO: ['M6_Asciugamano1', 'M6_Asciugamano2'],
  FILO: ['M6_Filo1', 'M6_Filo2'],
  POSTER: ['M6_PosterCalcio', 'M6_PosterMare', 'M6_PosterMoto'],
};

// i caratteri: gli oggetti fissi ([posto, nodo]; «M» e «T» = il primo posto libero sulla mensola o sul tavolino) e gli
// oggetti in più fra cui si sceglie
const CARATTERI = [
  { nome: 'famiglia', voci: [['W1a', 'M6_Foto'], ['W1b', 'M6_DisegnoCasa'], ['W1c', 'M6_DisegnoArcobaleno'], ['N1', 'M6_Calendario'], ['T', 'M6_Lettere'], ['F4', 'CIABATTE']],
    extra: [['M', 'M6_Radiolina'], ['E1', 'ASCIUGAMANO'], ['T', 'M6_Tazza']] },
  { nome: 'sportivo', voci: [['S1p', 'M6_PosterCalcio'], ['F3', 'M6_Pesi'], ['E1', 'ASCIUGAMANO'], ['F4', 'CIABATTE'], ['M', 'M6_Radiolina']],
    extra: [['T', 'M6_Tazza'], ['N1', 'M6_Calendario'], ['W1b', 'M6_Foto']] },
  { nome: 'lettore', voci: [['M', 'M6_Libri'], ['T', 'M6_Libri'], ['T', 'M6_Tazza'], ['W2', 'M6_PosterMare'], ['N1', 'M6_Calendario']],
    extra: [['F4', 'CIABATTE'], ['E1', 'ASCIUGAMANO'], ['M', 'M6_Radiolina']] },
  { nome: 'giocatore di carte', voci: [['T', 'M6_Carte'], ['T', 'M6_Tazza'], ['M', 'M6_Radiolina'], ['S1p', 'M6_PosterMoto'], ['F4', 'CIABATTE']],
    extra: [['N1', 'M6_Calendario'], ['E1', 'ASCIUGAMANO'], ['W1b', 'M6_Foto']] },
  { nome: 'devoto', voci: [['E2', 'M6_Santino'], ['W1b', 'M6_Foto'], ['T', 'M6_Lettere'], ['M', 'M6_Libri'], ['E1', 'ASCIUGAMANO']],
    extra: [['N1', 'M6_Calendario'], ['F4', 'CIABATTE'], ['T', 'M6_Tazza']] },
  { nome: 'preghiera', voci: [['F5', 'M6_Tappetino'], ['M', 'M6_Libri'], ['N1', 'M6_Calendario'], ['E1', 'ASCIUGAMANO'], ['F4', 'CIABATTE']],
    extra: [['T', 'M6_Tazza'], ['M', 'M6_Barattoli'], ['T', 'M6_Lettere']] },
  { nome: 'cuoco', voci: [['MOKA', 'B15_Moka'], ['M', 'M6_Barattoli'], ['T', 'M6_Tazza'], ['S1f', 'FILO'], ['M', 'M6_Radiolina']],
    extra: [['F4', 'CIABATTE'], ['N1', 'M6_Calendario'], ['E1', 'ASCIUGAMANO']] },
  { nome: 'veterano', voci: [['N1', 'M6_Calendario'], ['W2', 'M6_PosterMare'], ['M', 'M6_Radiolina'], ['T', 'M6_Libri'], ['S1f', 'FILO'], ['F4', 'CIABATTE']],
    extra: [['W1b', 'M6_Foto'], ['T', 'M6_Tazza'], ['E1', 'ASCIUGAMANO']] },
  { nome: 'appena arrivato', voci: [['T', 'M6_Lettere'], ['E1', 'ASCIUGAMANO'], ['W1b', 'M6_Foto'], ['F4', 'CIABATTE']],
    extra: [['N1', 'M6_Calendario'], ['M', 'M6_Libri'], ['M', 'M6_Radiolina']] },
  { nome: 'scacchista', voci: [['T', 'M6_Scacchiera'], ['M', 'M6_Libri'], ['T', 'M6_Tazza'], ['N1', 'M6_Calendario'], ['W2', 'POSTER']],
    extra: [['F4', 'CIABATTE'], ['E1', 'ASCIUGAMANO'], ['M', 'M6_Radiolina']] },
  { nome: 'motori', voci: [['W2', 'M6_PosterMoto'], ['M', 'M6_Radiolina'], ['T', 'M6_Tazza'], ['S1f', 'FILO'], ['F4', 'CIABATTE']],
    extra: [['N1', 'M6_Calendario'], ['T', 'M6_Carte'], ['W1b', 'M6_Foto']] },
  { nome: 'tifoso', voci: [['W2', 'M6_PosterCalcio'], ['M', 'M6_Radiolina'], ['T', 'M6_Carte'], ['E1', 'ASCIUGAMANO'], ['S1f', 'FILO']],
    extra: [['F4', 'CIABATTE'], ['T', 'M6_Tazza'], ['N1', 'M6_Calendario']] },
  { nome: 'ordinato', voci: [['S1f', 'FILO'], ['E1', 'ASCIUGAMANO'], ['F4', 'CIABATTE'], ['M', 'M6_Barattoli'], ['T', 'M6_Libri']],
    extra: [['N1', 'M6_Calendario'], ['M', 'M6_Radiolina'], ['W1b', 'M6_Foto']] },
  { nome: 'nostalgia del mare', voci: [['S1p', 'M6_PosterMare'], ['W1a', 'M6_Foto'], ['T', 'M6_Lettere'], ['E1', 'ASCIUGAMANO'], ['M', 'M6_Tazza']],
    extra: [['F4', 'CIABATTE'], ['N1', 'M6_Calendario'], ['M', 'M6_Radiolina']] },
  { nome: 'papà giovane', voci: [['W1a', 'M6_DisegnoArcobaleno'], ['W1c', 'M6_DisegnoCasa'], ['W1b', 'M6_Foto'], ['N1', 'M6_Calendario'], ['M', 'M6_Radiolina'], ['F4', 'CIABATTE']],
    extra: [['T', 'M6_Tazza'], ['E1', 'ASCIUGAMANO'], ['T', 'M6_Carte']] },
];
// la cella dei quattro giocatori: il calendario dei giorni che passano, le carte sul tavolino, la radiolina, il bucato
const GIOCATORI = { nome: 'giocatori', voci: [['N1', 'M6_Calendario'], ['T', 'M6_Carte'], ['M', 'M6_Radiolina'], ['S1f', 'M6_Filo1'], ['F4', 'M6_CiabatteBlu'], ['W1b', 'M6_Foto']], extra: [] };
const MASSIMO = 7;

module.exports = ({ arredi, metti, aMuro, ruota }) => {
  // quante celle prima di questa hanno lo stesso carattere (per dare a ognuna un oggetto in più diverso)
  const visti = {};
  const elenco = [];
  for (const piano of ['pt', 'p1']) for (const nord of [true, false]) for (let i = 0; i < 8; i++) elenco.push({ piano, nord, i, n: (piano === 'pt' ? 1 : 17) + i + (nord ? 0 : 8) });
  elenco.sort((a, b) => a.n - b.n);
  for (const c of elenco) cella(c);

  function cella({ piano, nord, i, n }) {
    const nome = 'C' + n, x0 = CX[i], p = `cella_${nome}`;
    const Y = v => nord ? v : 12 - v;
    const N = nord ? 'n' : 's', SUD = nord ? 's' : 'n';
    const trova = s => arredi.find(a => a.id === `${p}_${s}`);
    const tav = trova('tavolo'), mens = trova('mensola');
    let forn = trova('fornelletto');
    if (!tav || !mens) throw new Error(`celle.js: alla cella ${nome} mancano il tavolino o la mensola`);
    const indice = (7 * n) % 15;
    const car = n === 4 ? GIOCATORI : CARATTERI[indice];
    const k = visti[indice] = (visti[indice] === undefined ? 0 : visti[indice] + 1);
    const et = ['cella', nome, 'vita_in_cella'];
    const scegli = (nodo, chiave) => VARIANTI[nodo] ? VARIANTI[nodo][Math.floor(caso(n, chiave) * VARIANTI[nodo].length)] : nodo;
    const spost = (chiave, m) => (caso(n, chiave) * 2 - 1) * m;
    // le direzioni restano multipli di 90° (come tutti gli arredi); la tazza e la moka girano il manico dove capita
    // (la moka mai verso la bomboletta del fornelletto, che sta dietro il suo +x)
    const girato = (nodo, dir, chiave) => dir + (nodo === 'M6_Tazza' ? [0, 90, 180, 270] : nodo === 'B15_Moka' ? [0, 90, 270] : [0])
      .find((_, i, l) => i === Math.floor(caso(n, chiave) * l.length));
    // il cuoco senza fornelletto se n'è procurato uno
    if (!forn && car.voci.some(v => v[0] === 'MOKA')) {
      const [dx, dy] = ruota(0.35, 0, tav.dir);
      forn = metti(`${p}_vita_fornelletto`, 'B15-oggetti-cella', 'B15_Fornelletto', piano, tav.x + dx, tav.y + dy, tav.dir,
        { alza: 0.75, collisione: 'nessuna', etichette: [...et, 'raccoglibile'] });
    }
    // i posti sul tavolino: T3 è dalla parte del fornelletto (+x nelle celle nord, −x in quelle sud)
    const lato = nord ? 1 : -1;
    const posti = {
      W1a: { muro: 'o', x: x0 + 0.5, y: Y(0.95), alza: 0.88 }, W1b: { muro: 'o', x: x0 + 0.5, y: Y(1.4), alza: 0.88 },
      W1c: { muro: 'o', x: x0 + 0.5, y: Y(1.85), alza: 0.88 }, W2: { muro: 'o', x: x0 + 0.5, y: Y(1.4), alza: 2.15 },
      N1: { muro: N, x: x0 + 2.95, y: Y(0.5), alza: 1.15 },
      S1p: { muro: SUD, x: x0 + 2.15, y: Y(3.3), alza: 1.45, occupa: 'S1' }, S1f: { muro: SUD, x: x0 + 2.15, y: Y(3.3), alza: 1.85, occupa: 'S1' },
      E1: { muro: 'e', x: x0 + 3.0, y: Y(1.6), alza: 1.45 }, E2: { muro: 'e', x: x0 + 3.0, y: Y(0.9), alza: 1.95 },
      M1: { x: mens.x - 0.102, y: mens.y - 0.25, alza: mens.alza + 0.0012, dir: 180 },
      M2: { x: mens.x - 0.102, y: mens.y, alza: mens.alza + 0.0012, dir: 180 },
      M3: { x: mens.x - 0.102, y: mens.y + 0.25, alza: mens.alza + 0.0012, dir: 180 },
      T1: { x: tav.x - 0.375 * lato, y: tav.y + 0.02 * lato, alza: 0.7512, dir: tav.dir },
      T2: { x: tav.x, y: tav.y + 0.02 * lato, alza: 0.7512, dir: tav.dir },
      T3: { x: tav.x + 0.375 * lato, y: tav.y + 0.02 * lato, alza: 0.7512, dir: tav.dir, vieta: !!forn },
      F3: { x: x0 + 3.27, y: Y(0.95), alza: 0.0072, dir: 180 },
      F4: { x: x0 + 1.3, y: Y(2.0), alza: 0.0072, dir: 0 },
      F5: { x: x0 + 2.15, y: Y(2.15), alza: 0.0072, dir: 90 },
      MOKA: forn ? { x: forn.x, y: forn.y, alza: 0.922, dir: forn.dir, vieta: false } : { vieta: true },
    };
    const presi = new Set();
    const libero = s => {
      if (s === 'M') return ['M1', 'M2', 'M3'].find(libero);
      if (s === 'T') return ['T1', 'T2', 'T3'].find(libero);
      const q = posti[s];
      return q && !q.vieta && !presi.has(s) && !presi.has(q.occupa) ? s : undefined;
    };
    // gli oggetti: quelli del carattere, uno in più (diverso per ogni cella con lo stesso carattere) e, nelle celle
    // col fornelletto, a volte la moka
    const voci = [];
    for (const [s, nodo] of car.voci) { const q = libero(s); if (q) { presi.add(q); if (posti[q].occupa) presi.add(posti[q].occupa); voci.push([q, nodo]); } }
    for (let j = 0; j < car.extra.length && voci.length < MASSIMO; j++) {
      const [s, nodo] = car.extra[(k + j) % car.extra.length];
      const q = libero(s);
      if (!q || voci.some(v => v[1] === nodo)) continue;
      presi.add(q); voci.push([q, nodo]);
      break;
    }
    if (forn && !presi.has('MOKA') && voci.length < MASSIMO && caso(n, 99) < 0.4) { presi.add('MOKA'); voci.push(['MOKA', 'B15_Moka']); }
    voci.forEach(([s, nodo0], j) => {
      const q = posti[s], nodo = scegli(nodo0, 10 + j), id = `${p}_vita_${s.toLowerCase()}`;
      if (s === 'MOKA') {
        forn.togli = ['B15_Pentolino'];
        metti(id, 'B15-oggetti-cella', nodo, piano, q.x, q.y, girato(nodo, q.dir, 20 + j), { alza: q.alza, collisione: 'nessuna', etichette: [...et, 'moka'] });
      } else if (q.muro) {
        // lungo il muro si sposta di qualche centimetro (non i disegni e le foto vicine fra loro)
        const d = s.startsWith('W1') ? 0.02 : 0.06;
        const lungoY = q.muro === 'o' || q.muro === 'e';
        aMuro(id, M6, nodo, piano, q.x + (lungoY ? 0 : spost(30 + j, d)), q.y + (lungoY ? spost(30 + j, d) : 0), q.muro, q.alza + spost(40 + j, 0.03), { etichette: [...et, 'appeso'] });
      } else {
        metti(id, M6, nodo, piano, q.x + spost(50 + j, 0.012), q.y + spost(60 + j, 0.012), girato(nodo, q.dir, 70 + j), { alza: q.alza, collisione: 'nessuna', etichette: et });
      }
    });
  }

  // isolamento: le tacche dei giorni graffiate sopra la branda e una scritta sul muro di fronte
  [13, 16.5, 20, 23.5].forEach((x, k) => {
    const et = ['isolamento', 'cella', 'vita_in_cella', 'appeso'];
    aMuro(`isolamento_cella_${k + 1}_vita_tacche`, M6, 'M6_Tacche', 's', x + 0.5, 1.2 + k * 0.17, 'o', 0.9 + (k % 2) * 0.12, { etichette: et });
    if (k % 2 === 0) aMuro(`isolamento_cella_${k + 1}_vita_scritta`, M6, 'M6_Scritta', 's', x + 3.0, 3.0 - k * 0.1, 'e', 1.4, { etichette: et });
  });
};
