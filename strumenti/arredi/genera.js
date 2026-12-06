// Arredi del carcere: scrive gioco/dati/arredi.json (i modelli nelle stanze) e gioco/dati/arredi-punti.json (i punti
// segnati per il modulo delle regole), a partire da regole leggibili stanza per stanza.
//
//   node strumenti/arredi/genera.js
//
// Da dove vengono le posizioni:
//   - gli ingombri della pianta (gioco/dati/piante.json, cioè gen2.js): la simulazione cammina attorno a quelli, quindi
//     ogni arredo che li rappresenta ci sta dentro. Si prendono con F(piano, x, y): se la pianta cambia e l'ingombro non
//     c'è più, il programma si ferma e lo dice;
//   - le tavole di dettaglio (strumenti/gen3.js): hanno più arredi della pianta. Quelli che la pianta non ha si mettono
//     con fonte "dettaglio" e l'etichetta "fuori_pianta": la simulazione non li conosce (vedi il rapporto della prova);
//   - pochi arredi "aggiunti" (estintori, cartelli, lettori di badge, cestini), messi contro i muri fuori dai passaggi.
// Gli ingombri dei modelli vengono da strumenti/arredi/modelli.json, scritto da misura-modelli.gd.
//
// Coordinate di pianta: x verso est, y verso sud, direzioni in gradi (0 est, 90 sud, 180 ovest, 270 nord). Nei modelli
// (glTF in Godot) il davanti è +Z; "dir" è la direzione di pianta verso cui guarda il davanti. Con "scala" [-1, 1, 1] il
// modello è specchiato sul suo asse X (serve ai letti delle celle nord, che hanno la testa dall'altra parte).
'use strict';
const fs = require('fs');
const path = require('path');

const RADICE = path.join(__dirname, '..', '..');
const PIANTE = JSON.parse(fs.readFileSync(path.join(RADICE, 'gioco', 'dati', 'piante.json'), 'utf8'));
const MODELLI = JSON.parse(fs.readFileSync(path.join(__dirname, 'modelli.json'), 'utf8'));

const arredi = [];
const punti = [];
const usati = new Set();
const r3 = v => Math.round(v * 1000) / 1000;
const norm = d => ((Math.round(d) % 360) + 360) % 360;

/* =================================================================== geometria */

function radice(modello, nodo) {
  const m = MODELLI[modello];
  if (!m) throw new Error(`manca il modello ${modello}`);
  if (!nodo) {
    const k = Object.keys(m);
    if (k.length !== 1) throw new Error(`${modello} è un kit: serve il nodo (${k.join(', ')})`);
    nodo = k[0];
  }
  if (!m[nodo]) throw new Error(`${modello} non ha il nodo ${nodo}`);
  return m[nodo];
}
const nodoDi = (modello, nodo) => nodo || Object.keys(MODELLI[modello])[0];

// punto del modello (X locale, Z locale = davanti) → spostamento in pianta, per un modello girato verso dir
function ruota(lx, lz, dir) {
  const t = (90 - dir) * Math.PI / 180, c = Math.cos(t), s = Math.sin(t);
  return [lx * c + lz * s, -lx * s + lz * c];
}
// impronta del modello in pianta, relativa all'origine: { x0, x1, y0, y1, h0, h1 }
function impronta(modello, nodo, dir, scala = [1, 1, 1]) {
  const r = radice(modello, nodo), xs = [], ys = [];
  for (const lx of [r.min[0], r.max[0]]) for (const lz of [r.min[2], r.max[2]]) {
    const [px, py] = ruota(lx * scala[0], lz * scala[2], dir);
    xs.push(px); ys.push(py);
  }
  return { x0: Math.min(...xs), x1: Math.max(...xs), y0: Math.min(...ys), y1: Math.max(...ys), h0: r.min[1] * scala[1], h1: r.max[1] * scala[1] };
}

// muri pieni più i vani delle finestre e dei vetri (la faccia del muro continua davanti alla finestra)
// (con `tutte` anche le porte: sopra una porta c'è l'architrave, per i cartelli)
const MURI = {}, MURI_TUTTI = {};
const rettOp = o => o.ax === 'h' ? [o.a, o.c - o.t / 2, o.b - o.a, o.t] : [o.c - o.t / 2, o.a, o.t, o.b - o.a];
for (const [piano, q] of Object.entries(PIANTE.piani)) {
  MURI[piano] = [...q.muri, ...q.aperture.filter(o => o.k === 'w' || o.k === 'gl').map(rettOp)];
  MURI_TUTTI[piano] = [...q.muri, ...q.aperture.map(rettOp)];
}
// la faccia del primo muro che si incontra partendo da (x, y) verso n/s/e/o
function faccia(piano, x, y, verso, tutte = false, maxDist = 1.6) {
  const muri = (tutte ? MURI_TUTTI : MURI)[piano];
  let best = null;
  for (const [wx, wy, ww, wh] of muri) {
    if (verso === 'n' || verso === 's') {
      if (x < wx - 1e-6 || x > wx + ww + 1e-6) continue;
      if (verso === 'n' && wy + wh <= y + 1e-6) best = best === null ? wy + wh : Math.max(best, wy + wh);
      if (verso === 's' && wy >= y - 1e-6) best = best === null ? wy : Math.min(best, wy);
    } else {
      if (y < wy - 1e-6 || y > wy + wh + 1e-6) continue;
      if (verso === 'o' && wx + ww <= x + 1e-6) best = best === null ? wx + ww : Math.max(best, wx + ww);
      if (verso === 'e' && wx >= x - 1e-6) best = best === null ? wx : Math.min(best, wx);
    }
  }
  if (best === null) throw new Error(`nessun muro verso ${verso} da ${piano} (${x}, ${y})`);
  // chi cerca un muro parte da vicino: se il muro è lontano, in mezzo c'è un vano (una porta) e il punto è sbagliato
  const d = verso === 'n' || verso === 's' ? Math.abs(best - y) : Math.abs(best - x);
  if (d > maxDist) throw new Error(`il muro verso ${verso} da ${piano} (${x}, ${y}) è a ${d.toFixed(2)} m: c'è una porta in mezzo?`);
  return best;
}
const VERSO_DIR = { n: 90, s: 270, o: 0, e: 180 };   // il retro verso il muro → il davanti guarda dall'altra parte

// Gli ingombri sono [x, y, larghezza, profondità]; i cerchi della pianta (sgabelli e sedie) sono [x, y, raggio]: lì il
// cerchio è il posto dove ci si siede, non l'ingombro della sedia, e la prova controlla solo che la sedia ci stia sopra.
// ingombro della pianta (classe f) con l'angolo in (x, y): si ferma se non c'è
function F(piano, x, y) {
  const r = PIANTE.piani[piano].arredi.find(a => Math.abs(a[0] - x) < 0.011 && Math.abs(a[1] - y) < 0.011);
  if (!r) throw new Error(`nella pianta ${piano} non c'è l'ingombro (${x}, ${y})`);
  return { r: r.slice(0, 4), fonte: 'pianta', classe: r[4] };
}
// cerchio della pianta (sgabelli, sedie)
function FC(piano, x, y) {
  const c = PIANTE.piani[piano].cerchi.find(a => Math.abs(a[0] - x) < 0.011 && Math.abs(a[1] - y) < 0.011);
  if (!c) throw new Error(`nella pianta ${piano} non c'è il cerchio (${x}, ${y})`);
  return { r: [c[0], c[1], c[2]], fonte: 'pianta', centro: [c[0], c[1]] };
}
// ingombro che c'è solo nella tavola di dettaglio (gen3.js)
const D = (x, y, w, h) => ({ r: [x, y, w, h], fonte: 'dettaglio' });
// cerchio della tavola di dettaglio
const DC = (x, y, r) => ({ r: [x, y, r], fonte: 'dettaglio', centro: [x, y] });

function stanza(piano, x, y) {
  let best = null, area = Infinity;
  for (const s of PIANTE.piani[piano].stanze) {
    const r = s.r;
    if (x >= r[0] && x < r[2] && y >= r[1] && y < r[3]) {
      const a = (r[2] - r[0]) * (r[3] - r[1]);
      if (a < area) { area = a; best = s.id; }
    }
  }
  return best;
}

/* =================================================================== voci */

// mette un arredo con l'origine in (x, y). o: { alza, collisione, etichette, scala, togli, ingombro, fonte }
function metti(id, modello, nodo, piano, x, y, dir, o = {}) {
  if (usati.has(id)) throw new Error(`id doppio: ${id}`);
  usati.add(id);
  radice(modello, nodo);
  const st = o.stanza || stanza(piano, x, y);
  const et = [...new Set([...(o.etichette || []), ...(st ? [st] : []), ...(o.fonte === 'dettaglio' ? ['fuori_pianta'] : [])])];
  const v = { id, modello, nodo: nodoDi(modello, nodo), piano, x: r3(x), y: r3(y), dir: norm(dir), alza: r3(o.alza || 0), collisione: o.collisione || 'scatola', etichette: et };
  if (o.scala && o.scala.some(s => s !== 1)) v.scala = o.scala;
  if (o.togli) v.togli = o.togli;
  if (o.ingombro) v.ingombro = o.ingombro.map(r3);
  v.fonte = o.fonte || 'aggiunto';
  arredi.push(v);
  return v;
}

// dentro un ingombro: l'impronta del modello centrata nel rettangolo; o.retro = 'muro' mette il retro contro il muro
// più vicino dietro il rettangolo; o.dx, o.dy spostano
function dentro(id, modello, nodo, piano, ing, dir, o = {}) {
  const [rx, ry, rw, rh] = ing.r;
  const f = impronta(modello, nodo, dir, o.scala);
  let x = rx + rw / 2 - (f.x0 + f.x1) / 2, y = ry + rh / 2 - (f.y0 + f.y1) / 2;
  if (o.retro) {
    const d = norm(dir), cx = rx + rw / 2, cy = ry + rh / 2;
    if (d === 0) x = (o.retro === 'muro' ? faccia(piano, rx + 0.01, cy, 'o') : o.retro) - f.x0;
    else if (d === 180) x = (o.retro === 'muro' ? faccia(piano, rx + rw - 0.01, cy, 'e') : o.retro) - f.x1;
    else if (d === 90) y = (o.retro === 'muro' ? faccia(piano, cx, ry + 0.01, 'n') : o.retro) - f.y0;
    else if (d === 270) y = (o.retro === 'muro' ? faccia(piano, cx, ry + rh - 0.01, 's') : o.retro) - f.y1;
  }
  return metti(id, modello, nodo, piano, x + (o.dx || 0), y + (o.dy || 0), dir, { ...o, ingombro: ing.r, fonte: ing.fonte });
}

// in fila dentro un ingombro: n moduli uguali lungo il lato lungo del rettangolo, centrati
function fila(base, modello, nodo, piano, ing, dir, n, o = {}) {
  const [rx, ry, rw, rh] = ing.r;
  const lungoX = rw >= rh;
  const f = impronta(modello, nodo, dir, o.scala);
  const passo = o.passo || (lungoX ? f.x1 - f.x0 : f.y1 - f.y0);
  const out = [];
  for (let i = 0; i < n; i++) {
    const off = (i - (n - 1) / 2) * passo;
    const sub = lungoX ? [rx + rw / 2 + off - passo / 2, ry, passo, rh] : [rx, ry + rh / 2 + off - passo / 2, rw, passo];
    const v = dentro(`${base}_${i + 1}`, modello, nodo, piano, { r: sub, fonte: ing.fonte }, dir, o);
    v.ingombro = ing.r.map(r3);
    out.push(v);
  }
  return out;
}

// contro il muro: il retro del modello sulla faccia del muro che sta verso `verso` partendo da (x, y);
// lungo il muro l'impronta è centrata in x (muri n/s) o in y (muri e/o)
function controMuro(id, modello, nodo, piano, x, y, verso, o = {}) {
  const dir = VERSO_DIR[verso];
  const f = impronta(modello, nodo, dir, o.scala);
  const m = faccia(piano, x, y, verso);
  let ox, oy;
  if (verso === 'n') { oy = m - f.y0; ox = x - (f.x0 + f.x1) / 2; }
  if (verso === 's') { oy = m - f.y1; ox = x - (f.x0 + f.x1) / 2; }
  if (verso === 'o') { ox = m - f.x0; oy = y - (f.y0 + f.y1) / 2; }
  if (verso === 'e') { ox = m - f.x1; oy = y - (f.y0 + f.y1) / 2; }
  return metti(id, modello, nodo, piano, ox, oy, dir, o);
}

// appeso al muro: i modelli "a muro" hanno l'origine sul muro (piano y = 0 di Blender) e sporgono verso il davanti
function aMuro(id, modello, nodo, piano, x, y, verso, alza, o = {}) {
  const m = faccia(piano, x, y, verso, alza >= 2.1);
  const px = verso === 'o' || verso === 'e' ? m : x, py = verso === 'n' || verso === 's' ? m : y;
  return metti(id, modello, nodo, piano, px, py, VERSO_DIR[verso], { collisione: 'nessuna', ...o, alza });
}

// un punto segnato per un altro modulo (porte dell'edificio, botole, il posto dove si posa qualcosa)
function punto(id, piano, x, y, o = {}) {
  if (usati.has(id)) throw new Error(`id doppio: ${id}`);
  usati.add(id);
  const st = stanza(piano, x, y);
  const v = { id, piano, x: r3(x), y: r3(y), dir: norm(o.dir || 0), alza: r3(o.alza || 0), etichette: [...new Set([...(o.etichette || []), ...(st ? [st] : [])])] };
  if (o.porta) v.porta = o.porta;
  if (o.nota) v.nota = o.nota;
  punti.push(v);
  return v;
}
// l'id della porta dell'edificio ("<piano>:<indice in aperture>") per l'apertura che passa da (x, y)
function porta(piano, x, y) {
  const ap = PIANTE.piani[piano].aperture;
  const i = ap.findIndex(o => o.ax === 'h'
    ? Math.abs(o.c - y) < 0.2 && x >= o.a - 1e-6 && x <= o.b + 1e-6
    : Math.abs(o.c - x) < 0.2 && y >= o.a - 1e-6 && y <= o.b + 1e-6);
  if (i < 0) throw new Error(`nessuna apertura in ${piano} (${x}, ${y})`);
  return { id: `${piano}:${i}`, o: ap[i] };
}

// collisioni speciali, nello spazio del modello: ["scatola", cx, cy, cz, larghezza X, altezza Y, profondità Z]
const S = (cx, cy, cz, w, h, d) => ['scatola', r3(cx), r3(cy), r3(cz), r3(w), r3(h), r3(d)];
// il simbolo table4 della pianta: il tavolo più i quattro sgabelli (cerchi di 0,17 m a ±0,40 e a ±(h/2 + 0,35))
const T4 = (ing, w = 1.6, h = 0.8) => { const [x, y] = ing.r, e = h / 2 + 0.35 + 0.17; return { r: [x, y + h / 2 - e, w, 2 * e], fonte: ing.fonte }; };
const TAVOLO4 = (lt, pt, ht, ls, ps) => [S(0, ht / 2, 0, lt, ht, pt),
  ...[[-ls, -ps], [ls, -ps], [-ls, ps], [ls, ps]].map(([x, z]) => S(x, 0.225, z, 0.34, 0.45, 0.34))];

/* =================================================================== PIANO TERRA e PRIMO PIANO: blocco celle */

const CX = [13, 16.5, 20, 23.5, 27, 30.5, 34, 37.5];

// una cella doppia. Le celle nord e sud sono la stessa cella specchiata sull'asse y = 6 (vedi cells() in gen2.js)
function cella(piano, i, nord) {
  const x0 = CX[i];
  const nome = 'C' + ((piano === 'pt' ? 1 : 17) + i + (nord ? 0 : 8));
  const Y = v => nord ? v : 12 - v;
  const R = (x, y, w, h) => nord ? [x, y, w, h] : [x, 12 - y - h, w, h];
  const DIR = d => nord ? d : 360 - d;
  const N = nord ? 'n' : 's';
  const et = ['cella', nome];
  const p = `cella_${nome}`;
  // letto a castello: nella cella nord la testa è a nord, quindi il modello (testa verso -X) va specchiato
  dentro(`${p}_letto`, 'B1-letto-a-castello', null, piano, F(piano, x0 + 0.25, nord ? 0.4 : 9.65), 0,
    { etichette: [...et, 'letto', 'nascondiglio'], scala: nord ? [-1, 1, 1] : undefined });
  // due armadietti contro il muro ovest (tavola di dettaglio)
  [2.5, 3.05].forEach((y, k) => dentro(`${p}_armadietto_${k + 1}`, 'B2-armadietto-cella', 'B2_Armadietto', piano,
    D(...R(x0 + 0.22, y, 0.45, 0.55)), 0, { retro: 'muro', dy: (k ? 0.01 : -0.01) * (nord ? 1 : -1), etichette: [...et, 'armadietto'] }));
  // tavolino sotto la finestra e due sgabelli
  const tav = dentro(`${p}_tavolo`, 'B3-tavolo-cella', 'B3_Tavolo', piano, D(...R(x0 + 1.3, 0.28, 1.25, 0.5)), DIR(90),
    { retro: 'muro', etichette: [...et, 'tavolo'] });
  [1.6, 2.3].forEach((dx, k) => metti(`${p}_sgabello_${k + 1}`, 'B3-tavolo-cella', 'B3_Sgabello', piano, x0 + dx, Y(1.1), 0,
    { ingombro: DC(x0 + dx, Y(1.1), 0.16).r, fonte: 'dettaglio', etichette: [...et, 'sedia'] }));
  // angolo bagno: WC e lavabo contro il muro est (in pianta sono simboli, non ingombri)
  controMuro(`${p}_wc`, 'B4-bagno-cella', 'B4_WC', piano, x0 + 3.0, Y(3.0), 'e', { etichette: [...et, 'wc', 'nascondiglio'], fonte: 'pianta' });
  controMuro(`${p}_lavabo`, 'B4-bagno-cella', 'B4_Lavabo', piano, x0 + 3.0, Y(2.1), 'e', { etichette: [...et, 'lavabo'], fonte: 'pianta' });
  // mensola sul muro est e televisore sul muro della finestra, vicino all'angolo
  aMuro(`${p}_mensola`, 'B2-armadietto-cella', 'B2_Mensola', piano, x0 + 3.0, Y(0.9), 'e', 1.5, { etichette: [...et, 'mensola'] });
  aMuro(`${p}_tv`, 'B15-oggetti-cella', 'B15_TV', piano, x0 + 2.95, Y(1.0), N, 1.85, { etichette: [...et, 'tv'] });
  // il fornelletto sul tavolo, in una cella su due
  if ((i + (nord ? 0 : 1)) % 2 === 0) {
    const [dx, dy] = ruota(0.35, 0, tav.dir);
    metti(`${p}_fornelletto`, 'B15-oggetti-cella', 'B15_Fornelletto', piano, tav.x + dx, tav.y + dy, tav.dir,
      { alza: 0.75, collisione: 'nessuna', etichette: [...et, 'raccoglibile'], fonte: 'aggiunto' });
  }
}
for (const piano of ['pt', 'p1']) for (let i = 0; i < 8; i++) { cella(piano, i, true); cella(piano, i, false); }

/* =================================================================== PIANO TERRA */
{
  const P = 'pt';
  // ---- sala comune: tre tavoli fissi da quattro (la scala aperta ai ballatoi è dell'edificio)
  [[15.8, 16.6], [20, 20.8], [31.8, 32.6]].forEach(([x, cx], k) => dentro(`sala_comune_tavolo_${k + 1}`, 'B6-tavolo-sala-comune', null, P,
    T4(F(P, x, 5.6)), 90, { collisione: TAVOLO4(1.6, 0.8, 0.76, 0.4, 0.75), etichette: ['tavolo', 'sedia'] }));
  aMuro('sala_comune_bacheca_regolamento', 'I5-cartelli-via1', 'I5_Regolamento', P, 29.4, 4.5, 'n', 1.55, { etichette: ['bacheca', 'cartello', 'via1'] });
  // i distributori dei detenuti e il cestino accanto: contro il muro sud, fra le porte delle celle C13 (pt:61) e C14
  // (pt:62), fuori dalla corsa dei loro battenti (si aprono verso la sala, con il cardine a ovest); la simulazione ci
  // gira attorno (fuori_pianta). Il televisore della sala sul muro nord, fra le porte delle celle C6 e C7.
  dentro('sala_comune_distributore_snack', 'E8-spaccio-distributori', 'E8_DistributoreSnack', P, D(28.45, 7.5, 0.75, 0.6), 270, { retro: 'muro', etichette: ['distributore'] });
  dentro('sala_comune_distributore_caffe', 'E8-spaccio-distributori', 'E8_DistributoreCaffe', P, D(29.25, 7.5, 0.75, 0.6), 270, { retro: 'muro', etichette: ['distributore'] });
  dentro('cestino_sala_comune', 'I4-estintore-cartelli', 'I4_Cestino', P, D(30.08, 7.74, 0.36, 0.36), 270, { retro: 'muro', etichette: ['cestino'] });
  aMuro('sala_comune_tv', 'B15-oggetti-cella', 'B15_TV', P, 33.1, 4.3, 'n', 1.9, { etichette: ['tv'] });

  // ---- docce: sei docce a muro, la panca, l'appendiabiti con gli asciugamani, tre lavabi con lo specchio
  for (let i = 0; i < 6; i++) {
    const x = 0.85 + i * 0.95;
    const v = aMuro(`docce_doccia_${i + 1}`, 'B8-docce', 'B8_Doccia', P, x, 0.75, 'n', 0, { etichette: ['doccia'] });
    v.ingombro = F(P, 0.4 + i * 0.95, 0.3).r; v.fonte = 'pianta';
  }
  dentro('docce_panca', 'B8-docce', 'B8_Panca', P, F(P, 7.2, 0.5), 90, { etichette: ['panca', 'sedia'] });
  aMuro('docce_appendiabiti', 'B8-docce', 'B8_Appendiabiti', P, 8.6, 1.0, 'n', 1.65, { etichette: ['asciugamani'] });
  // lo scaffale degli asciugamani dove lo mette la tavola, in mezzo alla stanza, con il davanti a sud: la simulazione fa
  // aspettare alla panca e prendere l'asciugamano dal lato sud (docce.attesa, docce.asciugamani)
  dentro('docce_scaffale_asciugamani', 'B12-asciugamani-pulizie', 'B12_Asciugamani', P, D(8.4, 2.3, 1.7, 0.45), 90, { etichette: ['asciugamani'] });
  [2, 3, 4].forEach((x, k) => {
    aMuro(`docce_lavabo_${k + 1}`, 'B11-lavabi-docce', 'B11_Lavabo', P, x, 5.0, 's', 0, { collisione: 'scatola', etichette: ['lavabo'], fonte: 'pianta' });
    aMuro(`docce_specchio_${k + 1}`, 'B11-lavabi-docce', 'B11_Specchio', P, x, 5.0, 's', 1.55, {});
    aMuro(`docce_dispenser_${k + 1}`, 'B11-lavabi-docce', 'B11_Dispenser', P, x - 0.3, 5.0, 's', 1.25, {});
  });
  // ---- ripostiglio delle pulizie
  dentro('pulizie_scaffale', 'B12-asciugamani-pulizie', 'B12_ScaffalePulizie', P, F(P, 10.9, 0.4), 90, { etichette: ['scaffale'] });
  metti('pulizie_secchio', 'B12-asciugamani-pulizie', 'B12_Secchio', P, 11.3, 1.5, 90, { ingombro: DC(11.3, 1.5, 0.2).r, fonte: 'dettaglio', etichette: ['raccoglibile'] });
  dentro('pulizie_carrello', 'B12-asciugamani-pulizie', 'B12_Carrello', P, D(12.05, 1.2, 0.5, 0.75), 180, { etichette: ['carrello'] });
  // ---- locale biancheria: carrello della biancheria sporca (via 1: le lenzuola), scaffale, bocca dello scivolo
  dentro('biancheria_carrello_1', 'B9-carrello-biancheria', null, P, F(P, 5.5, 10.4), 180, { etichette: ['carrello', 'biancheria', 'via1'] });
  dentro('biancheria_carrello_2', 'B9-carrello-biancheria', null, P, D(7.3, 10.4, 0.7, 1.1), 180, { etichette: ['carrello', 'biancheria'] });
  dentro('biancheria_scaffale', 'G4-scaffale-pulito', 'G4_Scaffale', P, D(7.4, 8.3, 2.9, 0.45), 90, { retro: 'muro', etichette: ['scaffale', 'biancheria'] });
  punto('biancheria_bocca_scivolo', P, 10.0, 11.3, { dir: 180, etichette: ['scivolo', 'via1'], nota: 'bocca dello scivolo (A21, la mette l’edificio)' });

  // ---- box agenti
  aMuro('box_quadro_chiavi', 'B7-box-agenti', 'B7_QuadroChiavi', P, 42.2, 1.0, 'n', 1.5, { etichette: ['chiavi'] }).ingombro = F(P, 41.3, 0.35).r;
  arredi[arredi.length - 1].fonte = 'pianta';
  const box = dentro('box_bancone', 'B7-box-agenti', 'B7_Bancone', P, D(41.3, 1.5, 0.6, 1.2), 0, { retro: 'muro', etichette: ['scrivania'] });
  metti('box_pulsantiera', 'B7-box-agenti', 'B7_Pulsantiera', P, box.x, box.y + 0.2, 0, { alza: 0.76, collisione: 'nessuna', etichette: ['pulsantiera'] });
  metti('box_sedia', 'B7-box-agenti', 'B7_Sedia', P, 42.35, 2.1, 180, { etichette: ['sedia'], fonte: 'dettaglio', ingombro: DC(42.35, 2.1, 0.2).r });
  // ---- posta e telefoni
  for (let i = 0; i < 4; i++) {
    const v = aMuro(`posta_telefono_${i + 1}`, 'E7-telefono-posta', 'E7_Telefono', P, 53.0, 0.925 + i * 1.15, 'e', 0, { collisione: 'scatola', etichette: ['telefono'] });
    v.ingombro = F(P, 53.2, 0.5 + i * 1.15).r; v.fonte = 'pianta';
  }
  dentro('posta_tavolo_controllo', 'E9-controllo-posta', 'E9_Tavolo', P, F(P, 46, 2.3), 90, { etichette: ['tavolo', 'posta'] });
  metti('posta_sedia_1', 'F10-postazione-ufficio', 'F10_Sedia', P, 47.1, 1.85, 90, { ingombro: FC(P, 47.1, 1.85).r, fonte: 'pianta', etichette: ['sedia'] });
  metti('posta_sedia_2', 'F10-postazione-ufficio', 'F10_Sedia', P, 47.1, 3.65, 270, { ingombro: DC(47.1, 3.65, 0.2).r, fonte: 'dettaglio', etichette: ['sedia'] });
  dentro('posta_casellario', 'E7-telefono-posta', 'E7_CasellarioPosta', P, F(P, 47.5, 0.3), 90, { retro: 'muro', etichette: ['posta'] });
  dentro('posta_registratore', 'E9-controllo-posta', 'E9_Registratore', P, D(51.6, 4.9, 1.2, 0.45), 270, { retro: 'muro', etichette: ['registratore'] });
  dentro('posta_sedie_attesa', 'D8-sedie-attesa', null, P, D(44.0, 1.6, 0.4, 2.0), 0, { retro: 'muro', etichette: ['sedia'] });
  // ---- spaccio: banco con la grata (due moduli accorciati a 3,90 m, come la pianta) e scaffali
  fila('spaccio_banco', 'E8-spaccio-distributori', 'E8_BancoSpaccio', P, F(P, 43.8, 9.5), 270, 2, { scala: [3.9 / 4.84, 1, 1], etichette: ['bancone'] });
  fila('spaccio_scaffale', 'E10-scaffali-spaccio', 'E10_Scaffale', P, F(P, 43.8, 11.3), 270, 2, { etichette: ['scaffale'] });
  metti('spaccio_registro', 'E10-scaffali-spaccio', 'E10_Registro', P, 46.2, 9.75, 270, { alza: 0.92, collisione: 'nessuna', etichette: ['registro', 'raccoglibile'] });

  // ---- mensa: sei tavoli da quattro con gli sgabelli imbullonati, carrello dei vassoi, posto dell'agente
  let k = 0;
  for (const cx of [3.2, 7.4]) for (const cy of [15, 17.4, 19.8]) dentro(`mensa_tavolo_${++k}`, 'C1-tavolo-mensa', null, P,
    T4(F(P, cx - 0.8, cy - 0.4)), 90, { collisione: TAVOLO4(1.6, 0.8, 0.76, 0.4, 0.75), etichette: ['tavolo', 'sedia'] });
  dentro('mensa_carrello_vassoi', 'C11-carrelli-inox', 'C11_Portavassoi', P, D(9.2, 19.9, 0.8, 1.3), 0, { etichette: ['carrello'] });
  dentro('mensa_postazione_agente', 'C12-postazione-agente-mensa', 'C12_Pedana', P, D(0.4, 12.4, 0.9, 0.9), 90, { etichette: ['agente'] });
  // ---- cucina
  fila('cucina_banco_distribuzione', 'C2-banco-distribuzione', 'C2_Banco', P, F(P, 3, 21.7), 270, 2, { scala: [5.0 / 5.86, 1, 1], etichette: ['bancone'] });
  const isola = dentro('cucina_isola', 'C3-cucina', 'C3_IsolaCottura', P, F(P, 3.3, 25), 270, { etichette: ['cucina'] });
  metti('cucina_cappa', 'C3-cucina', 'C3_Cappa', P, isola.x, isola.y, 270, { collisione: 'nessuna', etichette: ['cappa', 'condotto'], ingombro: F(P, 3.1, 24.8).r, fonte: 'pianta' });
  dentro('cucina_lavello', 'C3-cucina', 'C3_Lavello', P, F(P, 0.3, 23), 0, { etichette: ['lavello'] });
  fila('cucina_forno', 'C3-cucina', 'C3_Forno', P, D(0.3, 26.7, 0.8, 1.8), 0, 2, { retro: 'muro', etichette: ['forno'] });
  aMuro('cucina_armadio_coltelli', 'C4-armadio-coltelli', 'C4_ArmadioColtelli', P, 10.0, 28.1, 'e', 0, { collisione: 'scatola', etichette: ['coltelli'] }).ingombro = F(P, 9.9, 27.3).r;
  arredi[arredi.length - 1].fonte = 'pianta';
  fila('cucina_tavolo', 'C3-cucina', 'C3_Tavolo', P, F(P, 2, 28.9), 270, 2, { etichette: ['tavolo'] });
  dentro('cucina_carrello', 'C11-carrelli-inox', 'C11_Carrello', P, D(8.7, 22.6, 1.5, 0.8), 90, { etichette: ['carrello'] });
  // ---- dispensa
  fila('dispensa_scaffale_sud', 'C6-dispensa', 'C6_Scaffale', P, F(P, 3.4, 33.2), 270, 3, { etichette: ['scaffale'] });
  fila('dispensa_scaffale_ovest', 'C6-dispensa', 'C6_Scaffale', P, F(P, 0.3, 30.4), 0, 2, { etichette: ['scaffale'] });
  fila('dispensa_scaffale_nord', 'C6-dispensa', 'C6_Scaffale', P, D(3.4, 30.4, 3.2, 0.45), 90, 2, { etichette: ['scaffale'] });
  dentro('dispensa_cella_frigorifera', 'C5-cella-frigorifera', null, P, F(P, 8.7, 31.6), 270, {
    etichette: ['frigorifero', 'nascondiglio'],
    collisione: [S(0, 1.2, -1.025, 1.6, 2.4, 0.06), S(-0.78, 1.2, 0, 0.06, 2.4, 2.1), S(0.78, 1.2, 0, 0.06, 2.4, 2.1),
      S(-0.6, 1.2, 1.025, 0.4, 2.4, 0.06), S(0.6, 1.2, 1.025, 0.4, 2.4, 0.06), S(0, 2.3, 1.025, 0.8, 0.2, 0.06)],
  });
  // ---- baia di carico: il furgone (entra in retromarcia: le porte posteriori verso la dispensa), i pallet
  {
    const f = impronta('C7-furgone', null, 90);
    metti('baia_furgone', 'C7-furgone', null, P, 4.2, 37.1 - f.y0, 90, {
      etichette: ['furgone', 'veicolo', 'nascondiglio'], ingombro: F(P, 3.0, 37).r, fonte: 'pianta',
      collisione: [S(0, 1.25, -0.05, 2.0, 2.5, 5.3)],
    });
  }
  dentro('baia_pallet_1', 'C8-pallet-transpallet', 'C8_PalletCarico', P, F(P, 0.5, 37.5), 0, { etichette: ['pallet'] });
  dentro('baia_pallet_2', 'C8-pallet-transpallet', 'C8_PalletCarico', P, F(P, 0.5, 38.8), 0, { etichette: ['pallet'] });
  // ---- quadro elettrico (porta dal lato dell'officina)
  aMuro('quadro_elettrico', 'C9-quadro-elettrico', 'C9_Quadro', P, 11.2, 42.3, 'o', 0, { collisione: 'scatola', etichette: ['quadro', 'corrente'] }).ingombro = F(P, 11.05, 41).r;
  arredi[arredi.length - 1].fonte = 'pianta';

  // ---- officina (tavola di dettaglio e pianta, gen2.js e gen3.js). Le misure, in pianta:
  //   - quattro banchi da falegname (1,60 × 0,80) in fila contro il muro sud, a 4 cm dal muro, sotto le finestre (la
  //     vaschetta di dietro resta sotto il davanzale); la morsa davanti a destra; lo sgabello davanti al centro, dove
  //     si siede chi ci lavora (officina.banchi), e sopra ogni banco la sua plafoniera (soffitti.gd);
  //   - contro il muro nord, a ovest delle inferriate sul corridoio: la mola, la sega a nastro e il trapano a colonna
  //     (officina.macchine davanti), il cestino, il cassone dei pezzi finiti (officina.finiti). Sotto le inferriate
  //     (x 21,2–25,6) niente: dal corridoio si vede dentro, fino alla gabbia;
  //   - sul muro ovest lo scaffale dei materiali minuti e la rastrelliera di listelli e tavole (officina.materiali);
  //     nell'angolo sud-ovest il carrello degli attrezzi del tecnico (officina.tecnico); la porta del quadro elettrico
  //     (pt:83) resta libera davanti, con l'estintore accanto;
  //   - fra le macchine e i banchi il passaggio è libero per più di 1,20 m (in pratica y 38–42), e le porte (a sbarre,
  //     del quadro elettrico, della gabbia) hanno lo spazio libero davanti;
  //   - la gabbia degli attrezzi (3,50 × 3,20, dalle grate della pianta) con la porta sul moncone di muro a est; dentro,
  //     la scrivania del capo d'arte contro la rete ovest, con la sedia: seduto (officina.capo) guarda a ovest, oltre la
  //     rete, tutta la stanza; il pannello a sagome gli resta alle spalle, sul muro sud.
  // Gli attrezzi non sono nei modelli: sono oggetti del gioco (dati/oggetti.json, «officina_*»), nei posti che i
  // contenitori segnano su questi arredi.
  for (const [k, cx] of [16.125, 17.875, 19.625, 21.375].entries()) {
    dentro(`officina_banco_${k + 1}`, 'D1-banco-falegname', null, P, F(P, cx - 0.8, 42.83), 270, { retro: 43.76, etichette: ['banco'] });
    metti(`officina_sgabello_${k + 1}`, 'D10-officina-arredi', 'D10_Sgabello', P, cx, 42.625, 270,
      { ingombro: FC(P, cx, 42.625).r, fonte: 'pianta', etichette: ['sedia'] });
  }
  dentro('officina_mola', 'D2-macchine-utensili', 'D2_Mola', P, F(P, 15.89, 36.55), 90, { etichette: ['macchina', 'rumore'] });
  dentro('officina_sega_nastro', 'D2-macchine-utensili', 'D2_SegaNastro', P, F(P, 16.75, 36.55), 90, { etichette: ['macchina', 'rumore'] });
  dentro('officina_trapano', 'D2-macchine-utensili', 'D2_Trapano', P, F(P, 18.125, 36.55), 90, { etichette: ['macchina', 'rumore'] });
  dentro('officina_cassone', 'D10-officina-arredi', 'D10_Cassone', P, F(P, 19.915, 36.55), 90, { etichette: ['finiti'] });
  dentro('officina_scaffale', 'D10-officina-arredi', 'D10_Scaffale', P, F(P, 13.13, 37.9), 0, { etichette: ['scaffale', 'materiali'] });
  dentro('officina_rastrelliera', 'D10-officina-arredi', 'D10_Rastrelliera', P, F(P, 13.13, 39.5), 0, { etichette: ['materiali'] });
  dentro('officina_carrello', 'D10-officina-arredi', 'D10_Carrello', P, F(P, 13.25, 43.2), 270, { etichette: ['carrello', 'attrezzi'] });
  aMuro('officina_calendario', 'D10-officina-arredi', 'D10_Calendario', P, 25.6, 39.4, 'e', 1.45, {}).fonte = 'aggiunto';
  // la gabbia degli attrezzi (via 1), senza specchio: la porta (D3_Porta, x da -1,19 a -0,33 del modello) cade sulla
  // porta della pianta pt:91 (x 24,5–25,4) e la anima il gioco; le reti stanno sulle grate fisse della pianta (x 22,5 e
  // y 40,8), che fanno da collisione: l'arredo non ne ha una sua
  metti('officina_gabbia', 'D3-gabbia-attrezzi', null, P, 24.2, 42.3, 270, { collisione: 'nessuna', etichette: ['attrezzi', 'gabbia'] });
  dentro('officina_scrivania', 'D10-officina-arredi', 'D10_Scrivania', P, F(P, 22.6, 40.945), 0, { etichette: ['scrivania'] });
  metti('officina_sedia', 'D10-officina-arredi', 'D10_Sedia', P, 23.625, 41.625, 180, { ingombro: FC(P, 23.625, 41.625).r, fonte: 'pianta', etichette: ['sedia'] });
  // il pannello a sagome sulla faccia del muro sud (origine sul muro, a terra; scala uniforme K, dati/proporzioni.json):
  // il centro del pannello a x 24,21, la sagoma del piede di porco (D11, stessa origine e stessa scala) a x 25,42
  {
    const v = aMuro('officina_pannello_attrezzi', 'D12-pannello-attrezzi', 'D12_Pannello', P, 24.21, 43.5, 's', 0, {
      etichette: ['attrezzi', 'pannello', 'via1'] });
    v.ingombro = F(P, 22.79, 43.66).r; v.fonte = 'pianta';
    aMuro('officina_sagoma_piede_di_porco', 'D11-sagoma-piede-di-porco', 'D11_Sagoma', P, 24.21, 43.5, 's', 0, {
      etichette: ['attrezzi', 'piede_di_porco', 'via1'] });
  }
  punto('officina_porta_corridoio', P, 14.6, 36.4, { dir: 270, porta: porta(P, 14.6, 36.4).id, etichette: ['porta', 'via1'], nota: 'porta a sbarre fra officina e corridoio dell’Ala D (la mette l’edificio)' });

  // ---- stanza di perquisizione
  dentro('perquisizione_panca', 'D9-perquisizione', 'D9_Panca', P, F(P, 26.3, 41.5), 0, { retro: 'muro', etichette: ['panca', 'sedia'] });
  dentro('perquisizione_bancone', 'D9-perquisizione', 'D9_Bancone', P, D(28.3, 42.7, 0.9, 0.6), 270, { etichette: ['bancone'] });
  metti('perquisizione_pedana', 'D9-perquisizione', 'D9_Pedana', P, 27.75, 39.6, 0, { collisione: 'nessuna', fonte: 'dettaglio', etichette: ['pedana'] });
  // ---- sala visite: sei tavoli, lo sgabello del detenuto, due sedie per i familiari
  let t = 0;
  for (const cx of [32.2, 35.2, 38.2]) for (const cy of [38.7, 41.7]) {
    t++;
    dentro(`visite_tavolo_${t}`, 'D4-tavolo-visite', 'D4_TavoloVisite', P, F(P, cx - 0.6, cy - 0.35), 90, { etichette: ['tavolo'] });
    metti(`visite_sgabello_${t}`, 'D4-tavolo-visite', 'D4_SgabelloDetenuto', P, cx, cy - 0.65, 90, { ingombro: FC(P, cx, cy - 0.65).r, fonte: 'pianta', etichette: ['sedia', 'detenuto'] });
    [-0.35, 0.35].forEach((dx, s) => metti(`visite_sedia_${t}_${s + 1}`, 'D4-tavolo-visite', 'D4_SediaFamiliari', P, cx + dx, cy + 0.65, 270,
      { ingombro: FC(P, cx + dx, cy + 0.65).r, fonte: 'pianta', etichette: ['sedia', 'visitatore'] }));
  }
  dentro('visite_scrivania_agente', 'F10-postazione-ufficio', 'F10_Scrivania', P, D(30, 42.9, 1.4, 0.6), 270, { retro: 'muro', etichette: ['scrivania'] });
  metti('visite_sedia_agente', 'B7-box-agenti', 'B7_Sedia', P, 30.7, 42.5, 0, { ingombro: DC(30.7, 42.5, 0.2).r, fonte: 'dettaglio', etichette: ['sedia'] });
  dentro('visite_distributore_snack', 'E8-spaccio-distributori', 'E8_DistributoreSnack', P, D(39.1, 36.6, 0.75, 0.6), 90, { retro: 'muro', etichette: ['distributore'] });
  dentro('visite_distributore_caffe', 'E8-spaccio-distributori', 'E8_DistributoreCaffe', P, D(39.95, 36.6, 0.75, 0.6), 90, { retro: 'muro', etichette: ['distributore'] });
  {
    const tap = D(29.8, 36.7, 1.5, 1.1);
    dentro('visite_bambini_tappeto', 'D5-angolo-bambini', 'D5_Tappeto', P, tap, 90, { collisione: 'nessuna', etichette: ['bambini'] });
    metti('visite_bambini_tavolino', 'D5-angolo-bambini', 'D5_Tavolino', P, 30.55, 37.3, 90, { fonte: 'dettaglio', etichette: ['bambini'] });
    metti('visite_bambini_seggiolina_1', 'D5-angolo-bambini', 'D5_Seggiolina', P, 30.0, 37.3, 0, { fonte: 'dettaglio', etichette: ['bambini', 'sedia'] });
    metti('visite_bambini_seggiolina_2', 'D5-angolo-bambini', 'D5_Seggiolina', P, 31.1, 37.3, 180, { fonte: 'dettaglio', etichette: ['bambini', 'sedia'] });
    controMuro('visite_bambini_cassa', 'D5-angolo-bambini', 'D5_Cassa', P, 31.9, 37.0, 'n', { fonte: 'dettaglio', etichette: ['bambini'] });
  }
  // ---- controllo visitatori
  metti('controllo_metal_detector', 'D6-controllo-visitatori', 'D6_MetalDetector', P, 43.36, 39.3, 270, {
    ingombro: [42.8, 39, 1.12, 0.6], fonte: 'pianta', etichette: ['metal_detector'],
    collisione: [S(-0.44, 1.15, 0, 0.12, 2.3, 0.6), S(0.44, 1.15, 0, 0.12, 2.3, 0.6)],
  });
  fila('controllo_armadietti', 'D6-controllo-visitatori', 'D6_Armadietti', P, F(P, 41.4, 42.9), 270, 2, { retro: 'muro', etichette: ['armadietto'] });
  dentro('controllo_raggi_x', 'D6-controllo-visitatori', 'D6_RaggiX', P, D(44.7, 38.3, 0.7, 1.9), 180, { etichette: ['raggi_x'] });
  // ---- portineria (via 1: bancone, sedia del portiere, inferriata col cartello della pausa)
  dentro('portineria_bancone', 'D7-bancone-portineria', null, P, F(P, 46.3, 37.5), 270, { etichette: ['bancone', 'pulsanti', 'via1'] });
  metti('portineria_sedia', 'B7-box-agenti', 'B7_Sedia', P, 47.1, 37.0, 90, { ingombro: FC(P, 47.1, 37.0).r, fonte: 'pianta', etichette: ['sedia', 'portiere', 'via1'] });
  aMuro('portineria_bacheca_chiavi', 'F3-bacheca-chiavi', null, P, 49.0, 37.35, 'e', 1.55, { fonte: 'dettaglio', etichette: ['chiavi'] }).ingombro = D(49.05, 36.6, 0.22, 1.5).r;
  punto('portineria_inferriata', P, 46.0, 35.2, { dir: 180, porta: porta(P, 46.0, 35.2).id, etichette: ['inferriata', 'via1'], nota: 'grata fra il corridoio dell’Ala C e la portineria (la mette l’edificio)' });
  aMuro('portineria_cartello_pausa', 'I5-cartelli-via1', 'I5_CartelloPausa', P, 45.5, 36.15, 'e', 1.5, { etichette: ['cartello', 'via1'] });
  punto('cunicolo_botola_portineria', P, 48.7, 35.0, { etichette: ['botola', 'cunicolo', 'via1'], nota: 'botola del cunicolo sotto la portineria (la mette l’edificio)' });
  // ---- atrio: panca d'attesa, bagno di guardie e visitatori (via 1: il portiere ci si chiude)
  {
    const f = impronta('D8-sedie-attesa', null, 0);
    metti('atrio_sedie_attesa', 'D8-sedie-attesa', null, P, faccia(P, 46.5, 42.7, 'o') - f.x0, 42.7, 0,
      { ingombro: D(46.4, 42.0, 0.45, 1.6).r, fonte: 'dettaglio', etichette: ['sedia'] });
  }
  aMuro('atrio_bacheca', 'I4-estintore-cartelli', 'I4_Bacheca', P, 53.4, 40.7, 'e', 1.5, { fonte: 'dettaglio', etichette: ['bacheca'] }).ingombro = D(53.55, 39.9, 0.15, 1.6).r;
  aMuro('atrio_bagno_wc', 'F12-bagno-agenti', 'F12_WC', P, 53.4, 43.45, 'e', 0, { collisione: 'scatola', fonte: 'pianta', etichette: ['wc', 'bagno', 'via1'] });
  aMuro('atrio_bagno_lavabo', 'F12-bagno-agenti', 'F12_Lavabo', P, 52.95, 42.8, 'n', 0, { collisione: 'scatola', fonte: 'pianta', etichette: ['lavabo', 'bagno'] });
  punto('atrio_porta_bagno', P, 51.9, 42.3, { dir: 270, porta: porta(P, 51.9, 42.3).id, etichette: ['porta', 'bagno', 'via1'] });

  // ---- matricola e casellario
  dentro('matricola_scrivania', 'E5-matricola-foto', 'E5_Scrivania', P, F(P, 44.6, 32.3), 270, { etichette: ['scrivania'] });
  metti('matricola_sedia', 'F10-postazione-ufficio', 'F10_Sedia', P, 46, 31.85, 90, { ingombro: DC(46, 31.85, 0.2).r, fonte: 'dettaglio', etichette: ['sedia'] });
  aMuro('matricola_metro', 'E5-matricola-foto', 'E5_MetroMuro', P, 46.05, 29.5, 'n', 0, { fonte: 'dettaglio', etichette: ['foto'] }).ingombro = D(45.4, 29.25, 1.3, 0.12).r;
  metti('matricola_treppiede', 'E5-matricola-foto', 'E5_Treppiede', P, 46.05, 30.3, 270, { ingombro: DC(46.05, 30.3, 0.15).r, fonte: 'dettaglio', etichette: ['foto'] });
  for (const y of [29.5, 30.7, 31.9]) fila(`casellario_${y === 29.5 ? 1 : y === 30.7 ? 2 : 3}`, 'E6-casellario', 'E6_Casellario', P, F(P, 49.2, y), 90, 2, { etichette: ['casellario', 'abiti_civili'] });
  dentro('casellario_cassetta_valori', 'E6-casellario', 'E6_CassettaValori', P, D(49.2, 33.1, 0.9, 0.6), 270, { retro: 'muro', etichette: ['valori'] });
  // ---- biblioteca
  [49, 50.25, 51.5, 52.75].forEach((x, k) => fila(`biblioteca_scaffale_${k + 1}`, 'E3-biblioteca', 'E3_Scaffale', P, F(P, x, 22.6), 0, 2, { etichette: ['scaffale', 'libri'] }));
  [[44.9, 26.75, 46, 27.2], [49.9, 26.95, 51, 27.4]].forEach(([x, y, cx, cy], k) => {
    dentro(`biblioteca_tavolo_${k + 1}`, 'E3-biblioteca', 'E3_Tavolo', P, F(P, x, y), 90, { etichette: ['tavolo'] });
    [[-0.4, -1], [0.4, -1], [-0.4, 1], [0.4, 1]].forEach(([dx, dy], s) => {
      const px = cx + dx, py = r3(cy + dy * (0.45 + 0.35));
      metti(`biblioteca_sedia_${k + 1}_${s + 1}`, 'D4-tavolo-visite', 'D4_SediaFamiliari', P, px, py, dy < 0 ? 90 : 270, { ingombro: FC(P, px, py).r, fonte: 'pianta', etichette: ['sedia'] });
    });
  });
  dentro('biblioteca_banco_prestito', 'E3-biblioteca', 'E3_BancoPrestito', P, D(44.4, 22.5, 1.8, 0.7), 90, { retro: 'muro', etichette: ['bancone'] });
  metti('biblioteca_sedia_banco', 'F10-postazione-ufficio', 'F10_Sedia', P, 45.3, 23.6, 270, { ingombro: DC(45.3, 23.6, 0.2).r, fonte: 'dettaglio', etichette: ['sedia'] });
  dentro('biblioteca_carrello', 'E4-carrello-libri', null, P, D(47.2, 22.6, 0.5, 1.0), 180, { etichette: ['carrello', 'libri'] });
  // ---- infermeria (via 1: lettino e carrello dei farmaci)
  dentro('infermeria_lettino', 'E1-infermeria-letti', 'E1_Lettino', P, F(P, 44.2, 12.5), 180, { etichette: ['letto', 'lettino', 'via1'] });
  dentro('infermeria_scrivania', 'E2-armadio-farmaci', 'E2_Scrivania', P, F(P, 46.2, 13), 90, { etichette: ['scrivania', 'badge'] });
  metti('infermeria_sedia', 'F10-postazione-ufficio', 'F10_Sedia', P, 47, 14.1, 270, { ingombro: FC(P, 47, 14.1).r, fonte: 'pianta', etichette: ['sedia'] });
  dentro('infermeria_armadio_farmaci', 'E2-armadio-farmaci', 'E2_Armadio', P, F(P, 44, 21), 270, { retro: 'muro', etichette: ['farmaci', 'sonnifero'] });
  dentro('infermeria_carrello_farmaci', 'E1-infermeria-letti', 'E1_Carrello', P, F(P, 47.9, 20.7), 180, { etichette: ['carrello', 'farmaci', 'lassativo', 'via1'] });
  aMuro('infermeria_lavabo', 'F12-bagno-agenti', 'F12_Lavabo', P, 47.0, 21.5, 's', 0, { collisione: 'scatola', fonte: 'dettaglio', etichette: ['lavabo'] });
  dentro('infermeria_bilancia', 'E11-infermeria-arredi', 'E11_Bilancia', P, D(44.1, 18.3, 0.5, 0.5), 0, { retro: 'muro', etichette: ['bilancia'] });
  dentro('corr_c_sedie_attesa', 'D8-sedie-attesa', null, P, D(41.3, 13.2, 0.4, 2.2), 0, { retro: 'muro', etichette: ['sedia', 'attesa'] });
  // ---- degenza
  dentro('degenza_letto_1', 'E1-infermeria-letti', 'E1_LettoDegenza', P, F(P, 50, 12.6), 180, { etichette: ['letto'] });
  dentro('degenza_letto_2', 'E1-infermeria-letti', 'E1_LettoDegenza', P, F(P, 52.2, 12.6), 180, { etichette: ['letto'] });
  dentro('degenza_comodino_1', 'E11-infermeria-arredi', 'E11_Comodino', P, D(51.05, 12.5, 0.45, 0.45), 90, { etichette: ['comodino'] });
  dentro('degenza_comodino_2', 'E11-infermeria-arredi', 'E11_Comodino', P, D(53.25, 12.5, 0.45, 0.45), 90, { etichette: ['comodino'] });
  dentro('degenza_tavolo', 'E11-infermeria-arredi', 'E11_Tavolo', P, D(50.3, 20.6, 1.4, 0.8), 90, { etichette: ['tavolo'] });
  metti('degenza_flebo', 'E11-infermeria-arredi', 'E11_Asta', P, 51.65, 15.0, 180, { fonte: 'aggiunto', etichette: ['flebo'] });

  // ---- cortile: il fermaporta della porta dei detenuti (via 1) non ha un modello; la porta è dell'edificio
  punto('cortile_porta_ala_b', P, 13.0, 14.2, { dir: 180, porta: porta(P, 13.0, 14.2).id, etichette: ['porta', 'via1'] });
  punto('cortile_fermaporta', P, 14.02, 13.75, { etichette: ['fermaporta', 'via1'], nota: 'ingombro della pianta 13,85 13,67 0,34 × 0,16: manca il modello del fermaporta' });
}

/* =================================================================== PRIMO PIANO */
{
  const P = 'p1';
  // ---- sala comune del primo piano, deposito, biancheria
  dentro('sala_comune_p1_tavolo_1', 'B6-tavolo-sala-comune', null, P, T4(F(P, 2.2, 2.2)), 90, { collisione: TAVOLO4(1.6, 0.8, 0.76, 0.4, 0.75), etichette: ['tavolo', 'sedia'] });
  dentro('sala_comune_p1_tavolo_2', 'B6-tavolo-sala-comune', null, P, T4(F(P, 5.8, 2.2)), 90, { collisione: TAVOLO4(1.6, 0.8, 0.76, 0.4, 0.75), etichette: ['tavolo', 'sedia'] });
  dentro('sala_comune_p1_panca', 'B8-docce', 'B8_Panca', P, F(P, 0.3, 4.7), 270, { etichette: ['panca', 'sedia'] });
  dentro('deposito_p1_scaffale', 'B12-asciugamani-pulizie', 'B12_ScaffalePulizie', P, F(P, 10.9, 0.4), 90, { etichette: ['scaffale'] });
  dentro('biancheria_p1_carrello', 'B9-carrello-biancheria', null, P, F(P, 5.5, 10.4), 180, { etichette: ['carrello', 'biancheria'] });
  punto('biancheria_p1_bocca_scivolo', P, 10.0, 11.3, { dir: 180, etichette: ['scivolo'], nota: 'bocca dello scivolo del primo piano (la mette l’edificio)' });

  // ---- ufficio del comandante (sul tetto basso)
  dentro('comandante_scrivania', 'F7-ufficio-comandante', 'F7_Scrivania', P, F(P, 2.4, 13.2), 180, { etichette: ['scrivania', 'radio'] });
  metti('comandante_sedia', 'F10-postazione-ufficio', 'F10_Sedia', P, 1.75, 14.15, 0, { ingombro: FC(P, 1.75, 14.15).r, fonte: 'pianta', etichette: ['sedia'] });
  metti('comandante_sedia_ospite_1', 'F9-ufficio-direttore', 'F9_Sedia', P, 3.75, 13.7, 180, { ingombro: FC(P, 3.75, 13.7).r, fonte: 'pianta', etichette: ['sedia'] });
  metti('comandante_sedia_ospite_2', 'F9-ufficio-direttore', 'F9_Sedia', P, 3.75, 14.6, 180, { ingombro: FC(P, 3.75, 14.6).r, fonte: 'pianta', etichette: ['sedia'] });
  dentro('comandante_armadio_blindato', 'F7-ufficio-comandante', 'F7_ArmadioBlindato', P, F(P, 0.4, 12.35), 90, { etichette: ['chiavi', 'armadio'] });
  dentro('comandante_scaffale', 'E3-biblioteca', 'E3_Scaffale', P, F(P, 4.4, 15.05), 270, { retro: 'muro', etichette: ['scaffale'] });
  dentro('comandante_scaffale_2', 'F8-archivio', 'F8_Scaffale', P, D(0.4, 14.9, 1.5, 0.5), 270, { retro: 'muro', etichette: ['scaffale'] });

  // ---- sala controllo
  dentro('sala_controllo_bancone', 'B7-box-agenti', 'B7_Bancone', P, F(P, 41.4, 2.9), 270, { etichette: ['scrivania'] });
  metti('sala_controllo_sedia_bussola', 'B7-box-agenti', 'B7_Sedia', P, 42.2, 2.4, 90, { ingombro: FC(P, 42.2, 2.4).r, fonte: 'pianta', etichette: ['sedia'] });
  dentro('sala_controllo_console', 'F1-console-controllo', null, P, F(P, 45, 1.2), 90, { etichette: ['console', 'pulsanti', 'cancelli'] });
  metti('sala_controllo_sedia_1', 'B7-box-agenti', 'B7_Sedia', P, 46.5, 2.6, 270, { ingombro: FC(P, 46.5, 2.6).r, fonte: 'pianta', etichette: ['sedia'] });
  metti('sala_controllo_sedia_2', 'B7-box-agenti', 'B7_Sedia', P, 48.5, 2.6, 270, { ingombro: FC(P, 48.5, 2.6).r, fonte: 'pianta', etichette: ['sedia'] });
  [1.7, 2.9].forEach((y, k) => {
    const v = aMuro(`sala_controllo_bacheca_chiavi_${k + 1}`, 'F3-bacheca-chiavi', null, P, 53.4, y, 'e', 1.55, { etichette: ['chiavi'] });
    v.ingombro = F(P, 53.3, 1).r; v.fonte = 'pianta';
  });
  dentro('sala_controllo_radio', 'F14-radio-sala-controllo', null, P, D(51.8, 0.3, 1.2, 0.45), 90, { retro: 'muro', etichette: ['radio'] });
  // ---- sala monitor TVCC
  dentro('tvcc_parete_monitor', 'F2-monitor-tvcc', 'F2_PareteMonitor', P, F(P, 43.8, 11.45), 270, { retro: 'muro', etichette: ['monitor', 'telecamere'] });
  fila('tvcc_scrivania', 'F10-postazione-ufficio', 'F10_Scrivania', P, F(P, 44.4, 9.6), 270, 2, { etichette: ['scrivania'] });
  // il PC a x 46,1, non 46,2: la tastiera entrava in un oggetto della scrivania 2 (commit 9b7861e, che l'aveva
  // corretto solo in dati/arredi.json)
  metti('tvcc_pc', 'F10-postazione-ufficio', 'F10_PC', P, 46.1, 9.95, 270, { alza: 0.75, collisione: 'nessuna', etichette: ['computer'] });
  metti('tvcc_sedia', 'B7-box-agenti', 'B7_Sedia', P, 46.2, 9.2, 90, { ingombro: FC(P, 46.2, 9.2).r, fonte: 'pianta', etichette: ['sedia'] });
  dentro('tvcc_rack', 'F2-monitor-tvcc', 'F2_Rack', P, D(48.25, 8.3, 0.6, 1.1), 90, { retro: 'muro', etichette: ['registratore', 'telecamere'] });
  // ---- armeria
  fila('armeria_rastrelliera_nord', 'F4-armeria', 'F4_Rastrelliera', P, F(P, 45.5, 12.4), 90, 4, { passo: 2.0, etichette: ['armi'] });
  fila('armeria_rastrelliera_sud', 'F4-armeria', 'F4_Rastrelliera', P, F(P, 45.5, 15.7), 270, 4, { passo: 2.0, etichette: ['armi'] });
  dentro('armeria_tavolo', 'F15-tavolo-armeria', null, P, D(48.6, 13.7, 2.2, 0.9), 90, { etichette: ['tavolo'] });
  dentro('armeria_munizioni', 'F4-armeria', 'F4_ArmadioMunizioni', P, D(52.9, 13.4, 0.7, 1.4), 180, { retro: 'muro', etichette: ['munizioni'] });
  dentro('armeria_leggio', 'F4-armeria', 'F4_Leggio', P, D(44.7, 13.4, 0.45, 1.3), 180, { etichette: ['registro'] });
  // ---- spogliatoio degli agenti
  fila('spogliatoio_armadietti_nord', 'F5-spogliatoio', 'F5_Armadietti', P, F(P, 46, 17.1), 90, 2, { etichette: ['armadietto', 'divise'] });
  fila('spogliatoio_armadietti_sud', 'F5-spogliatoio', 'F5_Armadietti', P, F(P, 46, 18.95), 270, 2, { etichette: ['armadietto', 'divise'] });
  fila('spogliatoio_panca', 'F5-spogliatoio', 'F5_Panca', P, F(P, 46, 18.1), 90, 2, { etichette: ['panca', 'sedia'] });
  // un box ogni 0,95 m; spostati di 10 cm verso ovest, se no la parete del box in fondo entra nel muro est
  [[52.25, 51.9], [53.2, 52.85]].forEach(([x, rx], k) => {
    const v = aMuro(`spogliatoio_doccia_${k + 1}`, 'F13-docce-agenti', 'F13_Box', P, x, 22.85, 's', 0, { collisione: 'nessuna', etichette: ['doccia'] });
    v.ingombro = F(P, rx, 22.4).r; v.fonte = 'pianta';
    if (k === 1) v.togli = ['F13_Divisorio'];   // la parete in comune la mette il box accanto
  });
  aMuro('spogliatoio_wc', 'F12-bagno-agenti', 'F12_WC', P, 53.4, 21.2, 'e', 0, { collisione: 'scatola', fonte: 'pianta', etichette: ['wc'] });
  controMuro('spogliatoio_cabina_wc', 'F12-bagno-agenti', 'F12_Cabina', P, 53.0, 21.2, 'e', {
    scala: [-1, 1, 1], fonte: 'aggiunto', etichette: ['bagno'],
    collisione: [S(0.43, 1.0, 0, 0.04, 2.0, 1.5), S(-0.25, 1.0, 0.73, 0.4, 2.0, 0.04)],
  });
  [49.5, 50.5].forEach((x, k) => aMuro(`spogliatoio_lavabo_${k + 1}`, 'F12-bagno-agenti', 'F12_Lavabo', P, x, 23.0, 's', 0, { collisione: 'scatola', fonte: 'dettaglio', etichette: ['lavabo'] }));
  aMuro('spogliatoio_asciugamani', 'F12-bagno-agenti', 'F12_Asciugamani', P, 48.7, 23.0, 's', 1.3, { fonte: 'aggiunto' });
  dentro('spogliatoio_cesta', 'F5-spogliatoio', 'F5_Cesta', P, D(44.0, 21.6, 1.5, 1.3), 0, { etichette: ['carrello', 'divise', 'nascondiglio'] });

  // ---- sala ristoro degli agenti (via 1: frigorifero e microonde)
  dentro('ristoro_tavolo', 'F6-ristoro-agenti', 'F6_Tavolo', P, F(P, 46.4, 26), 90, { scala: [4.4 / 3.008, 1, 1], etichette: ['tavolo'] });
  [47, 48.1, 49.2, 50.3].forEach((x, k) => {
    metti(`ristoro_sedia_${k + 1}`, 'D4-tavolo-visite', 'D4_SediaFamiliari', P, x, 25.65, 90, { ingombro: FC(P, x, 25.65).r, fonte: 'pianta', etichette: ['sedia'] });
    metti(`ristoro_sedia_${k + 5}`, 'D4-tavolo-visite', 'D4_SediaFamiliari', P, x, 27.55, 270, { ingombro: FC(P, x, 27.55).r, fonte: 'pianta', etichette: ['sedia'] });
  });
  {
    const ing = F(P, 47.4, 23.7);
    const cuc = dentro('ristoro_cucinotto', 'F6-ristoro-agenti', 'F6_Cucinotto', P, { r: [48.5, 23.7, 3.0, 0.6], fonte: 'pianta' }, 90, { retro: 'muro', etichette: ['cucina', 'caffe'] });
    cuc.ingombro = ing.r;
    // la moka alzata di 3,5 mm: a 1,01 il fondo stava a 1 mm dal sotto del fornello (7454d51, corretto allora solo in
    // dati/arredi.json)
    metti('ristoro_moka', 'F6-ristoro-agenti', 'F6_Moka', P, cuc.x + 0.5, cuc.y, 90, { alza: 1.0135, collisione: 'nessuna', etichette: ['caffe', 'raccoglibile'] });
    controMuro('ristoro_tavolino_ovest', 'F16-microonde', 'F16_Tavolino', P, 47.95, 24.0, 'n', { fonte: 'pianta', etichette: ['tavolo'] }).ingombro = ing.r;
    controMuro('ristoro_tavolino_est', 'F16-microonde', 'F16_Tavolino', P, 52.05, 24.0, 'n', { fonte: 'pianta', etichette: ['tavolo'] }).ingombro = ing.r;
  }
  dentro('ristoro_frigo', 'F17-frigo-ristoro', null, P, F(P, 52.8, 23.7), 90, { retro: 'muro', etichette: ['frigorifero', 'pranzi', 'via1'] });
  [[25.75, 'F16_Microonde'], [26.75, 'F16_Microonde2']].forEach(([y, nodo], k) => {
    const tav = dentro(`ristoro_tavolino_microonde_${k + 1}`, 'F16-microonde', 'F16_Tavolino', P, { r: [53.0, y - 0.15, 0.6, 1.0], fonte: 'pianta' }, 180, { retro: 'muro', etichette: ['tavolo'] });
    tav.ingombro = F(P, 53, 25.6).r;
    const [dx, dy] = ruota(-0.03, -0.01, 180);
    metti(`ristoro_microonde_${k + 1}`, 'F16-microonde', nodo, P, tav.x + dx, tav.y + dy, 180, {
      alza: 0.85, collisione: 'nessuna', etichette: ['microonde', 'via1'], ingombro: F(P, 53.08, y).r, fonte: 'pianta' });
  });
  aMuro('ristoro_cartello_microonde', 'F16-microonde', 'F16_Cartello', P, 53.4, 26.6, 'e', 1.45, { etichette: ['cartello'] });
  aMuro('ristoro_bacheca_turni', 'F6-ristoro-agenti', 'F6_Bacheca', P, 45.4, 24.0, 'n', 1.5, { etichette: ['bacheca', 'turni'] }).ingombro = F(P, 44.2, 23.65).r;
  arredi[arredi.length - 1].fonte = 'pianta';
  dentro('ristoro_distributore_snack', 'E8-spaccio-distributori', 'E8_DistributoreSnack', P, F(P, 43.6, 27.6), 0, { retro: 'muro', etichette: ['distributore'] });
  dentro('ristoro_distributore_caffe', 'E8-spaccio-distributori', 'E8_DistributoreCaffe', P, F(P, 43.6, 28.6), 0, { retro: 'muro', etichette: ['distributore'] });
  // il divano: in pianta è (47, 30,3) 2,80 × 0,90, ma la simulazione fa sedere gli agenti in (47,6–49,2, 31,5):
  // il divano sta dove ci si siede, e sporge di quasi mezzo metro verso il televisore
  metti('ristoro_divano', 'F6-ristoro-agenti', 'F6_Divano', P, 48.4, 31.25, 90, { ingombro: F(P, 47, 30.3).r, fonte: 'pianta', etichette: ['divano', 'sedia'] });
  dentro('ristoro_divano_2', 'F6-ristoro-agenti', 'F6_Divano', P, F(P, 45.4, 31.4), 0, { etichette: ['divano', 'sedia'] });
  metti('ristoro_poltrona', 'F9-ufficio-direttore', 'F9_Sedia', P, 50.95, 31.95, 180, { ingombro: F(P, 50.5, 31.5).r, fonte: 'pianta', etichette: ['sedia'] });
  dentro('ristoro_tavolino_carte', 'E11-infermeria-arredi', 'E11_Tavolo', P, F(P, 47.7, 31.8), 90, { etichette: ['tavolo'] });
  aMuro('ristoro_tv', 'B15-oggetti-cella', 'B15_TV', P, 48.4, 33.5, 's', 1.6, { etichette: ['tv'] }).ingombro = F(P, 47.5, 33.72).r;
  arredi[arredi.length - 1].fonte = 'pianta';

  // ---- archivio
  [14, 15.2, 16.4, 17.6, 18.8].forEach((x, k) => fila(`archivio_scaffale_${k + 1}`, 'F8-archivio', 'F8_Scaffale', P, F(P, x, 37.9), 0, 5, { etichette: ['scaffale', 'fascicoli'] }));
  dentro('archivio_cassettiera', 'F8-archivio', 'F8_Cassettiera', P, D(19.9, 41.4, 0.9, 2.0), 180, { retro: 'muro', etichette: ['planimetrie', 'cassetti'] });
  dentro('archivio_tavolo', 'F10-postazione-ufficio', 'F10_Scrivania', P, D(19.9, 38.4, 0.9, 1.6), 180, { retro: 'muro', etichette: ['tavolo'] });
  metti('archivio_sedia', 'F10-postazione-ufficio', 'F10_Sedia', P, 19.55, 39.2, 0, { ingombro: DC(19.55, 39.2, 0.18).r, fonte: 'dettaglio', etichette: ['sedia'] });
  // ---- ufficio del direttore
  dentro('direttore_scrivania', 'F9-ufficio-direttore', 'F9_Scrivania', P, F(P, 23, 41), 90, { etichette: ['scrivania', 'timbro'] });
  metti('direttore_sedia', 'F10-postazione-ufficio', 'F10_Sedia', P, 24.2, 42.5, 270, { ingombro: FC(P, 24.2, 42.5).r, fonte: 'pianta', etichette: ['sedia'] });
  [23.6, 24.8].forEach((x, k) => metti(`direttore_sedia_ospite_${k + 1}`, 'F9-ufficio-direttore', 'F9_Sedia', P, x, 40.4, 90, { ingombro: FC(P, x, 40.4).r, fonte: 'pianta', etichette: ['sedia'] }));
  dentro('direttore_tavolo_riunioni', 'F9-ufficio-direttore', 'F9_TavoloRiunioni', P, F(P, 26.5, 37.7), 90, { etichette: ['tavolo'] });
  [[27.2, 37.35, 90], [28, 37.35, 90], [27.2, 39.05, 270], [28, 39.05, 270]].forEach(([x, y, d], k) =>
    metti(`direttore_sedia_riunioni_${k + 1}`, 'F9-ufficio-direttore', 'F9_Sedia', P, x, y, d, { ingombro: FC(P, x, y).r, fonte: 'pianta', etichette: ['sedia'] }));
  dentro('direttore_cassaforte', 'F9-ufficio-direttore', 'F9_Cassaforte', P, F(P, 21.3, 37), 0, { retro: 'muro', etichette: ['cassaforte', 'chiave_generale'] });
  dentro('direttore_divano', 'F9-ufficio-direttore', 'F9_Divano', P, D(27.2, 42.9, 2.2, 0.7), 270, { retro: 'muro', etichette: ['divano', 'sedia'] });
  fila('direttore_scaffale_sud', 'F8-archivio', 'F8_Scaffale', P, D(21.3, 43.2, 2.4, 0.45), 270, 2, { retro: 'muro', etichette: ['scaffale'] });
  dentro('direttore_libreria', 'E3-biblioteca', 'E3_Scaffale', P, D(21.3, 38.6, 0.45, 1.8), 0, { retro: 'muro', etichette: ['scaffale', 'libri'] });
  // ---- segreteria
  dentro('segreteria_scrivania', 'F10-postazione-ufficio', 'F10_Scrivania', P, F(P, 31.2, 40.2), 90, { etichette: ['scrivania'] });
  metti('segreteria_pc', 'F10-postazione-ufficio', 'F10_PC', P, 32.2, 40.6, 90, { alza: 0.75, collisione: 'nessuna', etichette: ['computer'] });
  metti('segreteria_sedia', 'F10-postazione-ufficio', 'F10_Sedia', P, 32.2, 41.4, 270, { ingombro: FC(P, 32.2, 41.4).r, fonte: 'pianta', etichette: ['sedia'] });
  dentro('segreteria_armadio', 'F11-stampante-badge', 'F11_Armadio', P, F(P, 33.7, 42), 180, { retro: 'muro', etichette: ['armadio'] });
  [37.4, 38.1].forEach((y, k) => metti(`segreteria_sedia_attesa_${k + 1}`, 'F9-ufficio-direttore', 'F9_Sedia', P, 33.9, y, 180, { ingombro: DC(33.9, y, 0.18).r, fonte: 'dettaglio', etichette: ['sedia'] }));
  dentro('segreteria_scaffale', 'F8-archivio', 'F8_Scaffale', P, D(30.9, 43.2, 1.4, 0.45), 270, { retro: 'muro', etichette: ['scaffale'] });
  // ---- uffici amministrativi: sei postazioni
  let u = 0;
  for (const x of [36, 39.5, 43]) for (const y of [39, 41.8]) {
    u++;
    const s = dentro(`uffici_scrivania_${u}`, 'F10-postazione-ufficio', 'F10_Scrivania', P, F(P, x, y), 90, { etichette: ['scrivania'] });
    metti(`uffici_pc_${u}`, 'F10-postazione-ufficio', 'F10_PC', P, s.x, s.y, 90, { alza: 0.75, collisione: 'nessuna', etichette: ['computer'] });
    const [cx, cy] = ruota(0.52, 0.12, 90);
    metti(`uffici_cassettiera_${u}`, 'F10-postazione-ufficio', 'F10_Cassettiera', P, s.x + cx, s.y + cy, 90, { collisione: 'nessuna', etichette: ['cassetti', 'badge'] });
    metti(`uffici_sedia_${u}`, 'F10-postazione-ufficio', 'F10_Sedia', P, x + 0.8, y + 1.15, 270, { ingombro: FC(P, x + 0.8, y + 1.15).r, fonte: 'pianta', etichette: ['sedia'] });
  }
  fila('uffici_scaffale', 'F8-archivio', 'F8_Scaffale', P, D(34.8, 37.0, 0.5, 2.4), 0, 2, { retro: 'muro', etichette: ['scaffale'] });
  dentro('uffici_stampante', 'F11-stampante-badge', 'F11_Stampante', P, D(46.2, 43.0, 0.9, 0.8), 270, { retro: 'muro', etichette: ['stampante', 'pass'] });
  aMuro('uffici_rastrelliera_badge', 'F11-stampante-badge', 'F11_Rastrelliera', P, 47.0, 37.7, 'e', 1.5, { fonte: 'dettaglio', etichette: ['badge'] }).ingombro = D(47.08, 37.0, 0.2, 1.4).r;
  // ---- area bagni del personale
  [50.2, 51.75, 53.25].forEach((x, k) => aMuro(`bagni_p1_wc_${k + 1}`, 'F12-bagno-agenti', 'F12_WC', P, x, 39.2, 'n', 0, { collisione: 'scatola', fonte: 'pianta', etichette: ['wc'] }));
  aMuro('bagni_p1_wc_accessibile', 'F12-bagno-agenti', 'F12_WC', P, 53.4, 43.0, 'e', 0, { collisione: 'scatola', fonte: 'pianta', etichette: ['wc'] });
  aMuro('bagni_p1_lavabo_accessibile', 'F12-bagno-agenti', 'F12_Lavabo', P, 52.4, 42.2, 'n', 0, { collisione: 'scatola', fonte: 'pianta', etichette: ['lavabo'] });
  [39.6, 40.6, 41.6].forEach((y, k) => aMuro(`bagni_p1_lavabo_${k + 1}`, 'F12-bagno-agenti', 'F12_Lavabo', P, 47.9, y, 'o', 0, { collisione: 'scatola', fonte: 'pianta', etichette: ['lavabo'] }));
  aMuro('bagni_p1_asciugamani', 'F12-bagno-agenti', 'F12_Asciugamani', P, 47.9, 42.6, 'o', 1.3, { fonte: 'aggiunto' });
}

/* =================================================================== SOTTERRANEO */
{
  const P = 's';
  // ---- isolamento: quattro celle singole con arredi di cemento e il blocco d'acciaio WC-lavabo
  [13, 16.5, 20, 23.5].forEach((x, k) => {
    const n = k + 1, et = ['isolamento', 'cella'];
    dentro(`isolamento_cella_${n}_branda`, 'B5-arredo-isolamento', 'B5_Branda', P, F(P, x + 0.3, 0.5), 0, { retro: 'muro', etichette: [...et, 'letto'] });
    const br = arredi[arredi.length - 1];
    metti(`isolamento_cella_${n}_materassino`, 'B5-arredo-isolamento', 'B5_Materassino', P, br.x, br.y, 0, { alza: 0.42, collisione: 'nessuna', etichette: [...et, 'raccoglibile'] });
    dentro(`isolamento_cella_${n}_tavolo`, 'B5-arredo-isolamento', 'B5_Tavolo', P, D(x + 1.5, 0.3, 0.9, 0.4), 90, { retro: 'muro', etichette: et });
    controMuro(`isolamento_cella_${n}_wc`, 'B5-arredo-isolamento', 'B5_WCLavabo', P, x + 2.9, 1.9, 'e', { fonte: 'pianta', etichette: [...et, 'wc'] });
  });
  // ---- posto agente: bancone coi monitor, sedia, pensile, quadro delle chiavi
  dentro('isolamento_posto_bancone', 'B13-posto-agente-isolamento', 'B13_Bancone', P, F(P, 14, 9.6), 270, { etichette: ['scrivania', 'monitor'] });
  metti('isolamento_posto_sedia', 'B7-box-agenti', 'B7_Sedia', P, 15.1, 9.2, 90, { ingombro: FC(P, 15.1, 9.2).r, fonte: 'pianta', etichette: ['sedia'] });
  aMuro('isolamento_posto_pensile', 'B13-posto-agente-isolamento', 'B13_Mensola', P, 14.5, 11.4, 's', 1.65, { fonte: 'pianta', etichette: ['radio'] }).ingombro = F(P, 13.3, 11.3).r;
  aMuro('isolamento_posto_chiavi', 'B13-posto-agente-isolamento', 'B13_QuadroChiavi', P, 18.7, 8.7, 'e', 1.5, { fonte: 'dettaglio', etichette: ['chiavi'] }).ingombro = D(18.6, 8.2, 0.2, 1.0).r;
  // ---- ripostiglio dell'isolamento
  fila('isolamento_ripostiglio_scaffale', 'G5-deposito', 'G5_Scaffalatura', P, F(P, 19.4, 11.2), 270, 3, { etichette: ['scaffale'] });
  dentro('isolamento_ripostiglio_arredi_rotti', 'B10-ripostiglio-isolamento', 'B10_ArrediRotti', P, F(P, 24, 8), 90, { etichette: ['nascondiglio'] });
  dentro('isolamento_ripostiglio_pallet', 'C8-pallet-transpallet', 'C8_PalletCarico', P, F(P, 25.4, 8), 0, { etichette: ['pallet'] });
  dentro('isolamento_ripostiglio_materassi', 'B10-ripostiglio-isolamento', 'B10_PilaMaterassi', P, D(19.4, 8.3, 0.9, 1.9), 0, { etichette: ['materassi', 'nascondiglio'] });

  // ---- centrale termica (via 1: le caldaie; il quadro generale)
  dentro('centrale_caldaia_1', 'G1-centrale-termica', 'G1_Caldaia', P, F(P, 0.6, 0.6), 90, { etichette: ['caldaia', 'via1'] });
  dentro('centrale_caldaia_2', 'G1-centrale-termica', 'G1_Caldaia', P, F(P, 2.6, 0.6), 90, { etichette: ['caldaia', 'via1'] });
  [5.8, 7.6].forEach((x, k) => metti(`centrale_accumulo_${k + 1}`, 'G1-centrale-termica', 'G1_Accumulo', P, x, 1.5, 90, {
    ingombro: FC(P, x, 1.5).r, fonte: 'pianta', etichette: ['accumulo'], collisione: [S(0, 1.15, 0, 1.4, 2.3, 1.4)] }));
  // i tubi corrono sopra la fila delle macchine (y = 1,5), a 2,55 m
  [1.6, 3.6, 5.6, 7.6].forEach((x, k) => metti(`centrale_tubazione_${k + 1}`, 'G1-centrale-termica', 'G1_Tubazione', P, x, 1.5, 90, { collisione: 'nessuna', etichette: ['tubi'] }));
  dentro('centrale_quadro_generale', 'G2-quadro-generale', 'G2_Quadro', P, F(P, 0.3, 3.5), 0, { retro: 'muro', etichette: ['quadro', 'corrente', 'telecamere'] });
  punto('centrale_posto_borsa', P, 9.3, 1.5, { etichette: ['borsa', 'tecnico', 'via1'], nota: 'dove il tecnico posa la borsa (gen4, via 1)' });
  // ---- locale contatori: la saracinesca dell'acqua (via 1)
  aMuro('contatori_saracinesca', 'G2-quadro-generale', 'G2_Contatori', P, 11.8, 0.6, 'n', 0, { collisione: 'scatola', fonte: 'pianta', etichette: ['acqua', 'saracinesca', 'via1'] }).ingombro = F(P, 10.9, 0.4).r;
  // ---- arrivo dello scivolo: il carrello sotto la bocca (via 1) e un secondo carrello
  dentro('scivolo_carrello_arrivo', 'B9-carrello-biancheria', null, P, F(P, 8.4, 10.6), 180, { etichette: ['carrello', 'biancheria', 'scivolo', 'via1'] });
  dentro('scivolo_carrello_2', 'B9-carrello-biancheria', null, P, D(5.3, 10.6, 0.9, 1.1), 180, { etichette: ['carrello', 'biancheria'] });
  punto('scivolo_arrivo', P, 10.0, 11.3, { dir: 180, etichette: ['scivolo', 'via1'], nota: 'arrivo dello scivolo (A21, lo mette l’edificio)' });

  // ---- lavanderia (via 1: essiccatoi, carrelli, bacheca)
  for (let i = 0; i < 4; i++) dentro(`lavanderia_lavatrice_${i + 1}`, 'G3-lavanderia', 'G3_Lavatrice', P, F(P, 0.4, 13 + i * 1.3), 0, { etichette: ['lavatrice'] });
  for (let i = 0; i < 3; i++) dentro(`lavanderia_essiccatoio_${i + 1}`, 'G3-lavanderia', 'G3_Essiccatoio', P, F(P, 2.6 + i * 1.4, 22.5), 270, { etichette: ['essiccatoio', 'nascondiglio', 'via1'] });
  dentro('lavanderia_tavolo_piegatura', 'G3-lavanderia', 'G3_Tavolo', P, F(P, 4, 14.6), 90, { etichette: ['tavolo', 'biancheria'] });
  dentro('lavanderia_tavolo_stiro', 'G3-lavanderia', 'G3_Tavolo', P, F(P, 4, 17.4), 270, { etichette: ['tavolo', 'biancheria'] });
  dentro('lavanderia_carrello_1', 'B9-carrello-biancheria', null, P, F(P, 8.7, 19.6), 180, { etichette: ['carrello', 'nascondiglio', 'via1'] });
  dentro('lavanderia_carrello_2', 'B9-carrello-biancheria', null, P, F(P, 8.7, 21.2), 180, { etichette: ['carrello', 'nascondiglio', 'via1'] });
  dentro('lavanderia_carrello_3', 'B9-carrello-biancheria', null, P, D(7.4, 21.2, 0.8, 1.2), 180, { etichette: ['carrello', 'nascondiglio', 'via1'] });
  fila('lavanderia_scaffale_pulito', 'G4-scaffale-pulito', 'G4_Scaffale', P, D(2.6, 12.4, 4.2, 0.45), 90, 2, { retro: 'muro', etichette: ['scaffale', 'divise'] });
  dentro('lavanderia_armadio_detersivi', 'G4-scaffale-pulito', 'G4_Armadio', P, D(9.6, 13.4, 0.7, 1.6), 180, { retro: 'muro', etichette: ['detersivi'] });
  aMuro('lavanderia_bacheca', 'I4-estintore-cartelli', 'I4_Bacheca', P, 10.3, 16.0, 'e', 1.5, { etichette: ['bacheca', 'guasti', 'via1'] });
  aMuro('lavanderia_foglio_guasti', 'I5-cartelli-via1', 'I5_FoglioGuasti', P, 10.3, 16.0, 'e', 1.5, { etichette: ['cartello', 'guasti', 'via1'] });
  // ---- deposito
  for (let i = 0; i < 5; i++) fila(`deposito_scaffale_${i + 1}`, 'G5-deposito', 'G5_Scaffalatura', P, F(P, 1, 25 + i * 1.5), 90, 3, { passo: 2.0, etichette: ['scaffale'] });
  dentro('deposito_pallet_1', 'C8-pallet-transpallet', 'C8_PalletCarico', P, D(8.6, 24.5, 1.2, 1.2), 0, { etichette: ['pallet'] });
  dentro('deposito_pallet_2', 'C8-pallet-transpallet', 'C8_PalletCarico', P, D(8.6, 30.4, 1.2, 1.2), 0, { etichette: ['pallet'] });
  dentro('deposito_brande', 'G5-deposito', 'G5_Brande', P, D(8.4, 32.0, 1.8, 1.5), 90, { etichette: ['brande'] });
  {
    const v = aMuro('deposito_scala_a_pioli', 'G6-scala-a-pioli', 'G6_Ganci', P, 0.6, 32.35, 'o', 0, { fonte: 'dettaglio', etichette: ['scala', 'raccoglibile'] });
    v.ingombro = D(0.3, 32.2, 0.25, 1.5).r;
  }
  // sugli scaffali: coperte e lenzuola, ferramenta, vernice (si possono prendere)
  [[2.6, 25.25, 0.75], [4.6, 25.25, 1.35], [2.6, 26.75, 0.15]].forEach(([x, y, z], k) =>
    metti(`deposito_coperte_${k + 1}`, 'G5-deposito', 'G5_Coperte', P, x, y, 90, { alza: z, collisione: 'nessuna', etichette: ['coperte', 'lenzuola', 'raccoglibile'] }));
  metti('deposito_ferramenta', 'G5-deposito', 'G5_Ferramenta', P, 4.4, 28.25, 90, { alza: 0.75, collisione: 'nessuna', etichette: ['fil_di_ferro', 'attrezzi'] });
  [[6.2, 29.75], [6.5, 29.75]].forEach(([x, y], k) => metti(`deposito_vernice_${k + 1}`, 'G5-deposito', 'G5_Latta', P, x, y, 90, { alza: 0.75 + 0.105, collisione: 'nessuna', etichette: ['vernice', 'raccoglibile'] }));

  // ---- gruppo elettrogeno (via 1: gruppo, valvola del gasolio sulla cisterna, quadro di scambio)
  dentro('generatore_gruppo', 'G7-gruppo-elettrogeno', 'G7_Gruppo', P, F(P, 1.5, 37), 90, { etichette: ['generatore', 'via1'] });
  metti('generatore_cisterna', 'G7-gruppo-elettrogeno', 'G7_Cisterna', P, 2.6, 41.6, 0, {
    ingombro: FC(P, 2.6, 41.6).r, fonte: 'pianta', etichette: ['cisterna', 'gasolio', 'valvola', 'via1'], collisione: [S(0, 1.15, 0, 1.9, 2.3, 1.9)] });
  dentro('generatore_quadro_scambio', 'G9-quadro-scambio', 'G9_Quadro', P, F(P, 0.3, 35), 0, { retro: 'muro', etichette: ['quadro', 'scambio', 'corrente', 'via1'] });
  aMuro('generatore_targa', 'I5-cartelli-via1', 'I5_TargaGeneratore', P, 8.9, 36.05, 'o', 1.6, { etichette: ['cartello', 'via1'] });
  aMuro('corr_serv_cartello_lavoranti', 'I5-cartelli-via1', 'I5_CartelloLavoranti', P, 12.6, 31.6, 'e', 1.7, { etichette: ['cartello', 'via1'] });
  punto('generatore_porta', P, 8.4, 35.2, { dir: 0, porta: porta(P, 8.4, 35.2).id, etichette: ['porta', 'via1'], nota: 'porta blindata del gruppo elettrogeno, a chiusura automatica' });
  punto('cunicolo_botola_sotterraneo', P, 11.75, 35.0, { etichette: ['botola', 'cunicolo', 'via1'], nota: 'botola del cunicolo (A18, la mette l’edificio)' });
  // ---- pompe di sollevamento: vasca e pompe nel locale accanto
  {
    const xc = (faccia(P, 11.8, 42.9, 'o') + faccia(P, 11.8, 42.9, 'e')) / 2;
    const ys = faccia(P, 11.8, 42.9, 's') - 0.85;
    metti('pompe_pozzetto', 'G8-pompe-sollevamento', 'G8_Pozzetto', P, xc, ys, 270, { collisione: 'nessuna', fonte: 'dettaglio', etichette: ['pozzetto'] });
    metti('pompe_pompe', 'G8-pompe-sollevamento', 'G8_Pompe', P, xc, ys, 270, { fonte: 'dettaglio', etichette: ['pompe'], collisione: [S(0, 1.2, -0.75, 1.0, 2.4, 0.2)] });
  }
}

/* =================================================================== ELEMENTI CHE SI RIPETONO (serie I) */
{
  // estintore appeso al muro sulla sua staffa (I8), con il cartello sopra. La staffa è l'arredo; l'estintore è un oggetto
  // del gioco (gioco/dati/oggetti.json, serie «staffe_estintore»: uno per staffa ogni mattina), che si può staccare.
  // La staffa ha l'origine sul muro alla quota del fondo dell'estintore: ALZA_STAFFA (vero, × K in gioco) mette la
  // maniglia all'altezza del petto di una persona del gioco (Giocatore.PETTO, 0,94 m).
  const ALZA_STAFFA = 0.52;
  const estintori = [
    ['pt', 'corr_b_1', 11.0, 21.0, 'o'], ['pt', 'corr_b_2', 12.6, 31.0, 'e'], ['pt', 'corr_c_1', 42.9, 21.5, 'e'], ['pt', 'corr_c_2', 41.5, 29.5, 'o'],
    ['pt', 'corr_d_1', 20.5, 34.5, 'n'], ['pt', 'corr_d_2', 35.5, 34.5, 'n'], ['pt', 'nodo_ovest', 12.6, 9.6, 'e'], ['pt', 'nodo_est', 42.9, 9.6, 'e'],
    ['pt', 'cucina', 10.2, 23.6, 'e'], ['pt', 'officina', 13.5, 41.15, 'o'], ['pt', 'atrio', 53.5, 41.9, 'e'], ['pt', 'mensa', 10.2, 13.6, 'e'],
    ['p1', 'corr_c1_1', 42.9, 21.5, 'e'], ['p1', 'corr_d1_1', 25.5, 34.5, 'n'], ['p1', 'corr_d1_2', 40.5, 34.5, 'n'], ['p1', 'nodo_ovest_p1', 12.6, 9.6, 'e'],
    ['s', 'corr_serv_1', 12.5, 15.0, 'e'], ['s', 'corr_serv_2', 12.5, 30.0, 'e'], ['s', 'centrale', 9.9, 3.8, 'e'], ['s', 'generatore', 7.9, 36.5, 'e'],
    ['s', 'lavanderia', 10.2, 19.0, 'e'],
  ];
  for (const [piano, nome, x, y, verso] of estintori) {
    aMuro(`staffa_estintore_${nome}`, 'I8-oggetti-di-scena', 'I8_StaffaEstintore', piano, x, y, verso, ALZA_STAFFA, { etichette: ['estintore', 'staffa'] });
    aMuro(`cartello_estintore_${nome}`, 'I4-estintore-cartelli', 'I4_CartelloEstintore', piano, x, y, verso, 1.45, { etichette: ['cartello'] });
  }
  // il divieto della cucina a y 29 (a 27 era dietro il forno 1, con il retro sul piano del retro del forno); le due
  // uscite del p1 a y 35,56, accanto alla lampada d'emergenza e non dentro (5a928c4 e 6265143, corretti allora solo in
  // dati/arredi.json)
  const divieti = [['pt', 'cucina', 0.6, 29.0, 'o'], ['pt', 'dispensa', 5.0, 30.6, 'n'], ['s', 'deposito', 0.6, 34.0 - 0.6, 'o'], ['s', 'centrale', 9.0, 5.0, 's'],
    ['s', 'generatore', 7.0, 43.4, 's'], ['s', 'lavanderia', 9.6, 12.6, 'n'], ['p1', 'archivio', 13.6, 37.0, 'o'], ['pt', 'baia', 0.6, 36.0, 'o']];
  for (const [piano, nome, x, y, verso] of divieti) aMuro(`cartello_divieto_fumo_${nome}`, 'I4-estintore-cartelli', 'I4_CartelloDivietoFumo', piano, x, y, verso, 1.7, { etichette: ['cartello'] });
  const uscite = [['pt', 'atrio_portone', 50.0, 43.5, 's', 2.4], ['p1', 'corr_d1_uscita', 13.6, 35.56, 'o', 2.35], ['pt', 'baia_serranda', 6.8, 43.5, 's', 2.4], ['p1', 's3', 49.0, 35.56, 'e', 2.35]];
  for (const [piano, nome, x, y, verso, z] of uscite) aMuro(`cartello_uscita_${nome}`, 'I4-estintore-cartelli', 'I4_CartelloUscita', piano, x, y, verso, z, { etichette: ['cartello'] });
  const cestini = [['p1', 'uffici_1', 38.6, 43.4, 's'], ['p1', 'uffici_2', 46.6, 37.0, 'n'], ['p1', 'segreteria', 30.4, 41.0, 'o'], ['p1', 'direttore', 29.6, 41.6, 'e'],
    ['p1', 'ristoro', 44.0, 27.3, 'o'], ['pt', 'mensa', 9.9, 12.6, 'n'], ['pt', 'visite', 40.6, 37.45, 'e'], ['pt', 'atrio', 52.9, 39.1, 'n'], ['pt', 'matricola', 43.8, 29.6, 'o'], ['pt', 'officina', 19.3, 36.6, 'n']];
  // (i cestini della sala ristoro e della sala visite stanno accanto ai distributori)
  for (const [piano, nome, x, y, verso] of cestini) controMuro(`cestino_${nome}`, 'I4-estintore-cartelli', 'I4_Cestino', piano, x, y, verso, { etichette: ['cestino'] });

  // lettori di badge accanto alle porte blindate: dal lato della maniglia, sulla faccia da cui la porta si spinge
  for (const piano of ['s', 'pt', 'p1']) {
    const ap = PIANTE.piani[piano].aperture;
    ap.forEach((o, i) => {
      if (o.k !== 'd' || !o.sec) return;
      const lato = -o.s;                                        // la faccia da cui la porta si spinge
      const off = (o.t / 2 + 0.02) * lato;
      const verso = o.ax === 'h' ? (lato > 0 ? 'n' : 's') : (lato > 0 ? 'o' : 'e');
      const muri = PIANTE.piani[piano].muri;
      // prima dalla parte della maniglia, se no dalla parte dei cardini: ci vuole muro pieno per 16 cm attorno al lettore
      // e nessun altro muro (un angolo) nei 10 cm davanti alla faccia
      const posti = (o.h === 's' ? [o.b + 0.22, o.a - 0.22] : [o.a - 0.22, o.b + 0.22]).filter(lungo => {
        const pieno = muri.some(([wx, wy, ww, wh]) => o.ax === 'h'
          ? lungo - 0.08 >= wx && lungo + 0.08 <= wx + ww && o.c >= wy && o.c <= wy + wh
          : lungo - 0.08 >= wy && lungo + 0.08 <= wy + wh && o.c >= wx && o.c <= wx + ww);
        const f0 = o.c + (o.t / 2) * lato, f1 = o.c + (o.t / 2 + 0.1) * lato;
        const [bx0, bx1, by0, by1] = o.ax === 'h' ? [lungo - 0.1, lungo + 0.1, Math.min(f0, f1) + 0.005, Math.max(f0, f1)] : [Math.min(f0, f1) + 0.005, Math.max(f0, f1), lungo - 0.1, lungo + 0.1];
        const angolo = muri.some(([wx, wy, ww, wh]) => bx0 < wx + ww && bx1 > wx && by0 < wy + wh && by1 > wy);
        return pieno && !angolo;
      });
      if (!posti.length) return;
      const lungo = posti[0];
      const [x, y] = o.ax === 'h' ? [lungo, o.c + off] : [o.c + off, lungo];
      aMuro(`lettore_badge_${piano}_${i}`, 'I2-lettore-badge', 'I2_LettoreBadge', piano, x, y, verso, 1.2, { etichette: ['badge', 'lettore', `porta:${piano}:${i}`] });
    });
  }
}

/* =================================================================== aggiunte */
// Gli oggetti che arricchiscono le stanze (segni di vita nelle celle, oggetti del mestiere, pareti…) stanno in file a
// parte, uno per zona: strumenti/arredi/aggiunte/<zona>.js esporta una funzione che riceve gli strumenti di questo
// programma e mette i suoi arredi (fonte "aggiunto": la simulazione non li conosce). I file si leggono in ordine
// alfabetico, dopo tutte le stanze: così vedono gli arredi che ci sono già (in `arredi`).
const AGGIUNTE = path.join(__dirname, 'aggiunte');
if (fs.existsSync(AGGIUNTE)) {
  const strumenti = { PIANTE, MODELLI, arredi, punti, usati, r3, norm, radice, nodoDi, ruota, impronta, faccia, VERSO_DIR,
    F, FC, D, DC, S, stanza, metti, dentro, fila, controMuro, aMuro, punto, porta };
  for (const f of fs.readdirSync(AGGIUNTE).filter(f => f.endsWith('.js')).sort()) {
    const prima = arredi.length;
    require(path.join(AGGIUNTE, f))(strumenti);
    // l'etichetta "aggiunta" li distingue dagli arredi delle stanze (le misure di prima, in test/proporzioni, non li contano)
    for (const v of arredi.slice(prima)) if (!v.etichette.includes('aggiunta')) v.etichette.push('aggiunta');
    console.log(`aggiunte/${f}: ${arredi.length - prima} arredi`);
  }
}

/* =================================================================== scrittura */
const out =path.join(RADICE, 'gioco', 'dati', 'arredi.json');
const outPunti = path.join(RADICE, 'gioco', 'dati', 'arredi-punti.json');
const json = a => '[\n' + a.map(v => '  ' + JSON.stringify(v)).join(',\n') + '\n]\n';
fs.writeFileSync(out, json(arredi));
fs.writeFileSync(outPunti, json(punti));
const perPiano = {};
for (const a of arredi) perPiano[a.piano] = (perPiano[a.piano] || 0) + 1;
const tri = arredi.reduce((s, a) => s + radice(a.modello, a.nodo).tri, 0);
console.log(`ok: ${arredi.length} arredi (${Object.entries(perPiano).map(([k, v]) => k + ' ' + v).join(', ')}), ${punti.length} punti, ` +
  `${new Set(arredi.map(a => a.modello)).size} modelli usati, ~${Math.round(tri / 1000)}k triangoli`);
