// Carcere multipiano: quattro livelli sulla stessa impronta 54 × 44 m, scale e cavedi allineati.
const fs = require('fs');
const path = require('path');
const { P, esc, f, TE, TI, TP, publish } = require('./lib.js');
const CORTILE = require('./arredi-cortile.js');
const GIOCO = require('./segni-gioco.js');

P.prototype.steps = function (x, y, w, h, n = 10, dir = 'v') {
  this.rect(x, y, w, h);
  for (let i = 1; i < n; i++) dir === 'v' ? this.line([[x, y + h * i / n], [x + w, y + h * i / n]]) : this.line([[x + w * i / n, y], [x + w * i / n, y + h]]);
};
P.prototype.xbox = function (x, y, w, h, cls = 'f') { this.rect(x, y, w, h, cls); this.line([[x, y], [x + w, y + h]]); this.line([[x + w, y], [x, y + h]]); };
P.prototype.tag = function (t, x, y) {
  const X = this.X(x), Y = this.Y(y), w = t.length * 7.2 + 10;
  this.raw('lbl', `<rect class="tag-bg" x="${f(X - w / 2)}" y="${f(Y - 8.5)}" width="${f(w)}" height="17"/><text class="tag-t" x="${f(X)}" y="${f(Y + 4)}" text-anchor="middle">${t}</text>`);
};
P.prototype.table4 = function (cx, cy, w = 1.6, h = 0.8) {
  this.rect(cx - w / 2, cy - h / 2, w, h);
  for (const [dx, dy] of [[-0.4, -1], [0.4, -1], [-0.4, 1], [0.4, 1]]) this.circ(cx + dx, cy + dy * (h / 2 + 0.35), 0.17);
};

const S = 17, TC = 0.3;
const mk = () => { const p = new P(54, 44, S); p.minw = 860; return p; };
const CX = [13, 16.5, 20, 23.5, 27, 30.5, 34, 37.5];
const doorsN = CX.map(x => ({ a: x + 0.4, b: x + 1.3, k: 'bd', h: 's', s: 1 }));
const doorsS = CX.map(x => ({ a: x + 0.4, b: x + 1.3, k: 'bd', h: 's', s: -1 }));
const cellWins = CX.map(x => ({ a: x + 1.5, b: x + 2.5, k: 'w' }));
function cells(p) {
  for (const x of CX.slice(1)) { p.V(x, 0, 3.8, TI); p.V(x, 8.2, 12, TI); }
  for (const x of CX) {
    p.bed(x + 0.25, 0.4, 0.85, 1.95, 't', true); p.wc(x + 3.4, 3.0, 90); p.sink(x + 3.4, 2.1, 90);
    p.bed(x + 0.25, 9.65, 0.85, 1.95, 'b', true); p.wc(x + 3.4, 9.0, 90); p.sink(x + 3.4, 9.9, 90);
  }
  p.V(13, 0, 3.8, TI); p.V(13, 8.2, 12, TI); p.V(13, 3.8, 8.2, TP, [{ a: 3.9, b: 8.1, k: 'g' }]);
  p.V(41, 0, 3.8, TI); p.V(41, 8.2, 12, TI); p.V(41, 3.8, 8.2, TP, [{ a: 3.9, b: 8.1, k: 'g' }]);
  p.H(8.2, 13, 41, TI, doorsS);
}
function dims(p) {
  p.dimH(0, 13, '13,00'); p.dimH(13, 41, '28,00'); p.dimH(41, 54, '13,00');
  p.dimV(0, 12, '12,00'); p.dimV(12, 34, '22,00'); p.dimV(34, 44, '10,00');
}
const stairS1 = p => { p.steps(0.6, 6.2, 3.8, 5.2, 10); p.tag('S1', 2.5, 8.8); };
const stairS2 = p => { p.steps(49.6, 6.2, 3.8, 5.2, 10); p.tag('S2', 51.5, 8.8); };
const stairS3 = p => { p.steps(49.9, 34.5, 3.6, 3.6, 8); p.tag('S3', 51.7, 36.3); };
const stairS4 = p => { p.steps(8.9, 36.9, 3.6, 3.2, 8); p.tag('S4', 10.7, 38.5); p.xbox(8.6, 40.9, 2.0, 2.9); p.tag('MC', 9.6, 42.35); };

const floors = [];

/* ================= PIANO TERRA ================= */
{
  const p = mk();
  p.zone(23.5, 0, 3.5, 3.8, 'zone-you');
  p.H(0, 0, 54, TE, [{ a: 2, b: 3.2, k: 'w' }, { a: 6, b: 7.2, k: 'w' }, ...cellWins, { a: 45.5, b: 47, k: 'w' }, { a: 50, b: 51.5, k: 'w' }]);
  p.H(44, 0, 54, TE, [{ a: 2.2, b: 6.2, k: 'r' }, { a: 15, b: 17, k: 'w' }, { a: 19.5, b: 21.5, k: 'w' }, { a: 32, b: 34, k: 'w' }, { a: 36.5, b: 38.5, k: 'w' }, { a: 49.3, b: 50.7, k: 'd', h: 's', s: -1, sec: true }]);
  p.V(0, 0, 44, TE, [{ a: 14, b: 16, k: 'w' }, { a: 18, b: 20, k: 'w' }, { a: 26.6, b: 28, k: 'w' }]);
  p.V(54, 0, 44, TE, [{ a: 13.5, b: 15, k: 'w' }, { a: 18, b: 19.5, k: 'w' }, { a: 26.4, b: 28.2, k: 'w' }, { a: 30.2, b: 31.2, k: 'w' }]);
  p.H(12, 13, 41, TC, cellWins);
  p.V(13, 12, 34, TC, [{ a: 13.6, b: 14.8, k: 'bd', h: 's', s: 1 }, { a: 18, b: 20, k: 'w' }, { a: 24, b: 26, k: 'w' }, { a: 29, b: 31, k: 'w' }]);
  p.V(41, 12, 34, TC, [{ a: 18, b: 20, k: 'w' }, { a: 24, b: 26, k: 'w' }, { a: 31.6, b: 32.8, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(34, 13, 41, TC, [{ a: 16, b: 18, k: 'w' }, { a: 22, b: 24, k: 'w' }, { a: 28, b: 30, k: 'w' }, { a: 35, b: 37, k: 'w' }]);
  // Ala A
  p.H(3.8, 10.6, 43.4, TI, [{ a: 11.3, b: 12.2, k: 'd', h: 's', s: -1 }, ...doorsN, { a: 41.3, b: 42.1, k: 'gl' }, { a: 42.4, b: 43.2, k: 'd', h: 's', s: -1, sec: true }]);
  cells(p);
  p.V(10.6, 0, 5.6, TI, [{ a: 4.3, b: 5.2, k: 'd', h: 's', s: -1 }]); p.H(5.6, 0, 10.6, TI);
  p.V(5, 5.6, 12, TI, [{ a: 6.3, b: 7.3, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(8, 5, 10.6, TI, [{ a: 6, b: 6.9, k: 'd', h: 's', s: 1 }]); p.V(10.6, 8, 12, TI);
  p.H(12, 0, 13, TI, [{ a: 10.9, b: 12.7, k: 'g' }]);
  p.V(43.4, 0, 5.6, TI, [{ a: 4.3, b: 5.2, k: 'd', h: 's', s: 1 }]); p.H(5.6, 43.4, 54, TI);
  p.V(49, 5.6, 12, TI, [{ a: 6.3, b: 7.3, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(8, 43.4, 49, TI, [{ a: 46.2, b: 47.1, k: 'd', h: 's', s: 1 }]); p.V(43.4, 8, 12, TI);
  p.H(12, 41, 54, TI, [{ a: 41.3, b: 43.1, k: 'g' }]);
  // Ala B
  p.V(10.6, 12, 34, TI, [{ a: 15, b: 16.8, k: 'g' }, { a: 25, b: 25.9, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(22, 0, 10.6, TI, [{ a: 3, b: 8, k: 'o' }]); p.rect(3, 21.7, 5, 0.6);
  p.H(30, 0, 10.6, TI, [{ a: 7.5, b: 8.4, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(34, 0, 13, TI, [{ a: 1.5, b: 2.6, k: 'd', h: 's', s: 1, sec: true }, { a: 10.8, b: 12.8, k: 'o' }]);
  // blocco sud-ovest
  p.V(8.4, 34, 44, TI, [{ a: 34.6, b: 35.8, k: 'g' }, { a: 41.4, b: 43, k: 'r' }]);
  p.H(36.4, 8.4, 13, TI, [{ a: 9.2, b: 10.2, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(40.6, 8.4, 13, TI); p.V(10.8, 40.6, 44, TI);
  p.V(13, 34, 44, TI, [{ a: 34.2, b: 36.2, k: 'o' }, { a: 41.6, b: 42.5, k: 'd', h: 's', s: -1 }]);
  // Ala D
  p.H(36.4, 13, 46, TI, [{ a: 14, b: 15.2, k: 'bd', h: 's', s: 1 }, { a: 27.3, b: 28.2, k: 'bd', h: 's', s: 1 }]);
  p.V(26, 36.4, 44, TI);
  p.V(29.5, 36.4, 44, TI, [{ a: 39.5, b: 40.4, k: 'bd', h: 's', s: 1 }]);
  p.V(41, 36.4, 44, TI, [{ a: 40.5, b: 41.5, k: 'd', h: 's', s: -1, sec: true }]);
  p.V(41, 34, 36.4, TP, [{ a: 34.15, b: 36.3, k: 'g' }]);
  p.V(22.5, 40.8, 44, TP, [{ a: 40.9, b: 43.9, k: 'g' }]);
  p.H(40.8, 22.5, 26, TP, [{ a: 22.5, b: 24.5, k: 'g' }, { a: 24.5, b: 25.4, k: 'd', h: 's', s: -1, sec: true }]);
  // blocco sud-est
  p.V(46, 34, 44, TI, [{ a: 34.6, b: 35.8, k: 'g' }, { a: 40.5, b: 41.5, k: 'd', h: 's', s: -1 }]);
  p.H(38.6, 46, 54, TI, [{ a: 46.4, b: 47.8, k: 'gl' }, { a: 48.2, b: 49.1, k: 'd', h: 's', s: -1, sec: true }, { a: 50.8, b: 52, k: 'd', h: 's', s: -1 }]);
  p.V(49.4, 34, 38.6, TI);
  p.H(34, 41, 54, TI, [{ a: 41.2, b: 43.2, k: 'o' }, { a: 47, b: 47.9, k: 'd', h: 's', s: 1, sec: true }]);
  // bagno di guardie e visitatori, nell'angolo dell'atrio accanto al portone
  p.H(42.3, 51.2, 54, TP, [{ a: 51.5, b: 52.3, k: 'd', h: 's', s: -1 }]); p.V(51.2, 42.3, 44, TP);
  // Ala C
  p.V(43.4, 12, 34, TI, [{ a: 16, b: 17, k: 'd', h: 's', s: 1, sec: true }, { a: 24.5, b: 25.4, k: 'bd', h: 's', s: 1 }, { a: 30.5, b: 31.4, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(22, 43.4, 54, TI); p.H(29, 43.4, 54, TI);
  p.V(49, 12, 22, TP, [{ a: 19.3, b: 20.2, k: 'd', h: 's', s: 1 }]);

  // arredi: testata ovest
  for (let i = 0; i < 6; i++) p.shower(0.4 + i * 0.95, 0.3, 0.9, 0.9);
  p.sink(2, 5.5, 180); p.sink(3, 5.5, 180); p.sink(4, 5.5, 180);
  p.rect(7.2, 0.5, 2.8, 0.4);
  p.rect(10.9, 0.4, 1.8, 0.4);
  stairS1(p);
  p.vent(9.6, 10.9, 0.8, 0.8); p.rect(5.5, 10.4, 0.7, 1.1, 'f cart');
  // sala comune (con il calcio balilla fra i tavoli 1 e 2: mobile e manopole, 1,40 × 1,08)
  for (const cx of [16.6, 20.8, 32.6]) p.table4(cx, 6.0);
  p.rect(18.0, 5.46, 1.4, 1.08);
  p.steps(35.6, 5.4, 4, 1.2, 12, 'h');
  // testata est
  p.rect(41.3, 0.35, 1.8, 0.22, 'f heavy');
  for (let i = 0; i < 4; i++) p.rect(53.2, 0.5 + i * 1.15, 0.5, 0.85);
  p.rect(46, 2.3, 2.2, 0.9); p.circ(47.1, 1.85, 0.22); p.rect(47.5, 0.3, 2.2, 0.4);
  p.rect(43.8, 9.5, 3.9, 0.5); p.rect(43.8, 11.3, 4.8, 0.45);
  stairS2(p);
  // mensa
  for (const cx of [3.2, 7.4]) for (const cy of [15, 17.4, 19.8]) p.table4(cx, cy);
  // cucina e dispensa
  p.rect(3.3, 25, 4.2, 1.2); p.circ(3.9, 25.6, 0.2, 'fl'); p.circ(4.7, 25.6, 0.2, 'fl');
  p.rect(3.1, 24.8, 4.6, 1.6, 'fl dash'); p.vent(6.3, 25.3, 0.8, 0.6);
  p.rect(0.3, 23, 0.7, 3); p.rect(9.9, 27.3, 0.4, 1.6, 'f heavy'); p.rect(2, 28.9, 4.6, 0.7);
  p.rect(3.4, 33.2, 3.6, 0.45); p.rect(8.7, 31.6, 1.6, 2.1); p.rect(0.3, 30.4, 0.5, 2.6);
  // baia di carico
  p.rect(3.0, 37, 2.4, 6.4, 'fl dash'); p.rect(3.1, 41.9, 2.2, 1.4, 'fl dash');
  p.rect(0.5, 37.5, 1, 1); p.rect(0.5, 38.8, 1, 1);
  stairS4(p);
  p.rect(11.05, 41.0, 0.3, 2.6, 'f heavy');
  // officina: i quattro banchi contro il muro sud (sotto le finestre) con lo sgabello davanti; le macchine contro il
  // muro nord, a ovest delle inferriate (la mola, la sega a nastro, il trapano a colonna), poi il cestino e il cassone
  // dei pezzi finiti; scaffale e rastrelliera dei materiali sul muro ovest, il carrello del tecnico nell'angolo sud-ovest;
  // nella gabbia la scrivania del capo d'arte con la sedia e, sul muro sud, il pannello a sagome
  for (const cx of [16.125, 17.875, 19.625, 21.375]) { p.rect(cx - 0.8, 42.83, 1.6, 0.93); p.circ(cx, 42.625, 0.17); }
  p.machine(15.89, 36.55, 0.47, 0.4); p.machine(16.75, 36.55, 0.79, 0.79); p.machine(18.125, 36.55, 0.5, 0.74);
  p.rect(19.915, 36.55, 0.92, 0.66);
  p.rect(13.13, 37.9, 0.43, 1.21); p.rect(13.13, 39.5, 0.5, 1.0); p.rect(13.25, 43.2, 1.18, 0.56, 'f cart');
  p.rect(22.6, 40.945, 0.72, 1.41); p.circ(23.625, 41.625, 0.2);
  p.rect(22.79, 43.66, 2.84, 0.14, 'f heavy');
  // perquisizione, visite
  p.rect(26.3, 41.5, 0.45, 2.0);
  for (const cx of [32.2, 35.2, 38.2]) for (const cy of [38.7, 41.7]) {
    p.rect(cx - 0.6, cy - 0.35, 1.2, 0.7); p.circ(cx, cy - 0.65, 0.17, 'f seat-d'); p.circ(cx - 0.35, cy + 0.65, 0.17); p.circ(cx + 0.35, cy + 0.65, 0.17);
  }
  // controllo, portineria, atrio
  p.rect(42.8, 39.0, 0.12, 0.6, 'f heavy'); p.rect(43.8, 39.0, 0.12, 0.6, 'f heavy'); p.line([[42.92, 39.3], [43.8, 39.3]], 'fl dash');
  p.rect(41.4, 42.9, 2.6, 0.5);
  p.rect(46.3, 37.5, 1.6, 0.6); p.circ(47.1, 37.0, 0.2);
  p.vent(48.3, 34.55, 0.8, 0.9);
  stairS3(p);
  p.wc(53.75, 43.45, 90); p.sink(52.95, 42.4, 0);
  // fermaporta della porta del cortile (Ala B), carrello dei farmaci in infermeria
  p.rect(13.85, 13.67, 0.34, 0.16, 'f heavy'); p.rect(47.9, 20.7, 0.5, 0.75, 'f cart');
  // matricola, biblioteca, infermeria
  p.rect(44.6, 32.3, 2.8, 0.6);
  for (const y of [29.5, 30.7, 31.9]) p.rect(49.2, y, 4.4, 0.45);
  for (let i = 0; i < 4; i++) p.rect(49 + i * 1.25, 22.6, 0.4, 3.2);
  p.table4(46, 27.2, 2.2, 0.9); p.table4(51, 27.4, 2.2, 0.9);
  p.bed(44.2, 12.5, 0.7, 1.9, 't'); p.rect(46.2, 13, 1.6, 0.7); p.circ(47, 14.1, 0.2);
  p.rect(44.0, 21.0, 1.8, 0.5, 'f heavy');
  p.rect(43.55, 14.75, 1.85, 0.2); // paravento al piede del lettino
  p.bed(50, 12.6, 0.9, 2.0, 't'); p.bed(52.2, 12.6, 0.9, 2.0, 't');
  p.rect(52.85, 16.25, 0.95, 0.7); // sedia a rotelle
  // cortile
  CORTILE.disegna(p);
  p.rect(14, 28.6, 6, 4.4, 'fl dash');
  p.vent(26.55, 30.2, 0.9, 0.9);
  // telecamere
  p.cam(13.5, 4.3, 8, 11, 22); p.cam(40.4, 33.4, 218, 15, 36); p.cam(53.6, 39.0, 132, 5, 50); p.cam(8.0, 34.5, 118, 6, 44); p.cam(40.6, 34.4, 172, 12, 12);

  p.lbl(5.3, 3.3, 'DOCCE'); p.lbl(11.85, 2.2, 'PULIZIE', { cls: 'sm', rot: -90 });
  p.lbl(7.6, 9.75, 'BIANCHERIA', { cls: 'sm' });
  p.lbl(26.7, 6.15, 'ALA A · BLOCCO CELLE');
  p.lbl(25.45, 2.05, 'VOI', { cls: 'you' });
  p.lbl(42.2, 2.75, 'BOX', { cls: 'sm', rot: -90 });
  p.lbl(48.6, 4.5, 'POSTA E TELEFONI'); p.lbl(46.2, 10.75, 'SPACCIO');
  p.lbl(5.3, 13.2, 'MENSA · 24 POSTI'); p.lbl(5.3, 27.75, 'CUCINA'); p.lbl(5.2, 32.2, 'DISPENSA'); p.lbl(9.5, 31.3, 'FRIGO', { cls: 'sm' });
  p.lbl(5.0, 36.3, 'BAIA DI CARICO'); p.lbl(4.2, 40.4, 'FURGONE', { cls: 'sm' });
  p.lbl(12.05, 43.5, 'Q.E.', { cls: 'sm' });
  p.lbl(18.75, 40.4, 'OFFICINA'); p.lbl(24.25, 42.95, 'ATTREZZI', { cls: 'sm' });
  p.lbl(28.5, 41.2, 'PERQUISIZIONE', { cls: 'sm', rot: -90 });
  p.lbl(35.2, 37.35, 'SALA VISITE'); p.lbl(43.5, 37.75, 'CONTROLLO');
  p.lbl(47.7, 36.35, 'PORTINERIA', { cls: 'sm' });
  p.lbl(50, 40.7, 'ATRIO D’INGRESSO'); p.lbl(52.1, 43.55, 'WC', { cls: 'sm' });
  p.lbl(46.6, 30.2, 'MATRICOLA'); p.lbl(51.4, 33.35, 'CASELLARIO', { cls: 'sm' });
  p.lbl(46.3, 23.5, 'BIBLIOTECA');
  p.lbl(46.2, 18.6, 'INFERMERIA'); p.lbl(51.5, 17.3, 'DEGENZA');
  p.lbl(27, 14.6, 'CORTILE PASSEGGI'); p.lbl(17, 30.6, 'TETTOIA', { cls: 'sm' }); p.lbl(27, 31.9, 'TOMBINO', { cls: 'sm' }); p.lbl(37.75, 31.2, 'ATTREZZI', { cls: 'sm' });
  p.lbl(11.85, 28, 'ALA B · SERVIZI', { cls: 'sm', rot: -90 });
  p.lbl(42.25, 22, 'ALA C · SANITÀ E MATRICOLA', { cls: 'sm', rot: -90 });
  p.lbl(27, 35.4, 'ALA D · LAVORO E VISITE', { cls: 'sm' });
  p.lbl(4.2, 45.0, 'CARRAIA', { cls: 'sm' }); p.lbl(50, 45.0, 'INGRESSO PEDONALE', { cls: 'sm' }); p.lbl(27, 45.0, 'STRADA');
  p.mk(1, 8.85, 11.3); p.mk(2, 8.2, 25.6); p.mk(3, 6.6, 39.6); p.mk(4, 28.3, 30.65); p.mk(5, 24.75, 42.25); p.mk(6, 42.2, 1.25); p.mk(7, 48.3, 32.6); p.mk(8, 47.35, 35.0);
  dims(p);
  GIOCO.disegna('pt', p);
  floors.push({
    p,
    id: 'pt', code: 'PT · ±0,00', name: 'Piano terra', meta: '54 × 44 m · quattro ali attorno al cortile di 28 × 22 m · h netta 3,20 m',
    svg: p.svg('Pianta del piano terra: blocco celle a nord, mensa cucina e baia di carico a ovest, infermeria biblioteca e matricola a est, officina sala visite e ingresso a sud, cortile al centro'),
    what: 'Quattro ali attorno al cortile. L’Ala A è il blocco celle: 16 celle doppie su questo piano e una sala comune che sale a doppia altezza. Mensa, cucina e baia di carico stanno a ovest, infermeria e biblioteca a est, officina e sala visite a sud. Tutto quello che sta oltre il cancello in fondo all’Ala D è zona d’ingresso: lì, accanto al portone, c’è il bagno di guardie e visitatori. Dal fondo del corridoio dell’Ala C si arriva all’inferriata della portineria.',
    hooks: ['Scivolo della biancheria: dal locale accanto alle docce scende dritto in lavanderia, 80 × 80 cm.', 'Cappa della cucina: il condotto sbuca sul tetto basso dell’Ala B.', 'Baia di carico: la serranda sulla strada è l’unica apertura carrabile dell’istituto.', 'Tombino del cortile: scarica nel cunicolo impianti che corre sotto l’Ala D.', 'Gabbia degli attrezzi dell’officina, con il pannello a sagome.', 'Box agenti: chiavi della sezione e comando dei cancelli di testata.', 'Casellario della matricola: abiti civili e documenti dei quattro giocatori.', 'Portineria: sotto il pavimento arriva il cunicolo, oltre il vetro c’è l’atrio.'],
  });
}

/* ================= PRIMO PIANO ================= */
{
  const p = mk();
  p.zone(0, 12, 13, 32, 'roof-lo'); p.zone(13, 12, 28, 22, 'void');
  p.rect(14.4, 5, 9.6, 2, 'void-b', 'zone'); p.rect(25.2, 5, 14.4, 2, 'void-b', 'zone');
  // ufficio del comandante: un volume sul tetto basso dell'Ala B, contro la parete dell'Ala A
  p.rect(0.25, 12.2, 5.95, 3.5, 'room', 'zone');
  p.H(15.7, 0, 6.2, TI); p.V(6.2, 12, 15.7, TI, [{ a: 12.6, b: 13.5, k: 'd', h: 's', s: 1 }, { a: 14.1, b: 15.3, k: 'w' }]);
  p.V(0, 12, 44, 0.5); p.H(44, 0, 13, 0.5);
  p.line([[13, 12], [13, 34]], 'fl thick');
  p.H(0, 0, 54, TE, [{ a: 2, b: 3.5, k: 'w' }, { a: 6, b: 7.5, k: 'w' }, ...cellWins, { a: 45.5, b: 47, k: 'w' }, { a: 50, b: 51.5, k: 'w' }]);
  p.V(0, 0, 12, TE);
  p.H(12, 0, 13, TE, [{ a: 6.4, b: 7.8, k: 'w' }, { a: 11.2, b: 12.2, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(12, 13, 41, TC, cellWins);
  p.V(54, 0, 44, TE, [{ a: 19, b: 20.5, k: 'w' }, { a: 25.5, b: 27.5, k: 'w' }, { a: 31, b: 32.5, k: 'w' }, { a: 40.6, b: 41.6, k: 'w' }]);
  p.V(41, 12, 34, TC, [{ a: 14, b: 16, k: 'w' }, { a: 19, b: 21, k: 'w' }, { a: 24, b: 26, k: 'w' }, { a: 29, b: 31, k: 'w' }]);
  p.H(34, 13, 41, TC, [{ a: 16, b: 18, k: 'w' }, { a: 22, b: 24, k: 'w' }, { a: 28, b: 30, k: 'w' }, { a: 35, b: 37, k: 'w' }]);
  p.H(44, 13, 54, TE, [{ a: 15, b: 17, k: 'w' }, { a: 24, b: 26.5, k: 'w' }, { a: 31.5, b: 33, k: 'w' }, { a: 37, b: 39, k: 'w' }, { a: 43, b: 45, k: 'w' }, { a: 49, b: 51, k: 'w' }]);
  p.V(13, 34, 44, TE, [{ a: 34.7, b: 35.7, k: 'd', h: 's', s: -1, sec: true }]);
  // Ala A
  p.H(3.8, 10.6, 43.4, TI, [{ a: 11.3, b: 12.2, k: 'd', h: 's', s: -1 }, ...doorsN, { a: 41.3, b: 43.1, k: 'gl' }]);
  cells(p);
  p.steps(35.6, 5.4, 4, 1.2, 12, 'h');
  p.V(10.6, 0, 5.6, TI, [{ a: 4.3, b: 5.2, k: 'd', h: 's', s: -1 }]); p.H(5.6, 0, 10.6, TI);
  p.V(5, 5.6, 12, TI, [{ a: 6.3, b: 7.3, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(8, 5, 10.6, TI, [{ a: 6, b: 6.9, k: 'd', h: 's', s: 1 }]); p.V(10.6, 8, 12, TI);
  p.V(43.4, 3.8, 5.6, TI, [{ a: 4.4, b: 5.3, k: 'd', h: 's', s: 1, sec: true }]); p.H(5.6, 43.4, 54, TI);
  p.V(49, 5.6, 12, TI, [{ a: 6.3, b: 7.3, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(8, 43.4, 49, TI, [{ a: 46.2, b: 47.1, k: 'd', h: 's', s: 1, sec: true }]); p.V(43.4, 8, 12, TI);
  p.H(12, 41, 54, TI, [{ a: 41.3, b: 43.1, k: 'g' }]);
  // Ala C
  p.V(43.4, 12, 34, TI, [{ a: 13.6, b: 14.5, k: 'd', h: 's', s: 1, sec: true }, { a: 19, b: 19.9, k: 'd', h: 's', s: 1 }, { a: 25.5, b: 26.4, k: 'd', h: 's', s: 1 }]);
  p.H(16.5, 43.4, 54, TI); p.H(23.5, 43.4, 54, TI);
  // Ala D
  p.H(34, 41, 54, TI, [{ a: 41.2, b: 43.2, k: 'o' }]);
  p.H(36.4, 13, 49.4, TI, [{ a: 16, b: 16.9, k: 'd', h: 's', s: 1, sec: true }, { a: 31.6, b: 32.5, k: 'd', h: 's', s: 1 }, { a: 38, b: 38.9, k: 'd', h: 's', s: 1 }, { a: 45, b: 45.9, k: 'd', h: 's', s: 1 }, { a: 48.1, b: 49, k: 'd', h: 's', s: 1 }]);
  p.V(21, 36.4, 44, TI); p.V(30, 36.4, 44, TI, [{ a: 39, b: 39.9, k: 'd', h: 'e', s: -1, sec: true }]); p.V(34.5, 36.4, 44, TI);
  p.V(49.4, 34, 38.6, TI, [{ a: 34.7, b: 35.7, k: 'd', h: 's', s: 1 }]); p.H(38.6, 49.4, 54, TI);
  // area bagni del personale: antibagno con i lavabi, tre gabinetti, un bagno accessibile
  p.V(47.4, 36.4, 44, TI); p.V(49.4, 38.6, 40.3, TP); p.V(50.95, 38.6, 40.3, TP); p.V(52.5, 38.6, 40.3, TP);
  p.H(40.3, 49.4, 54, TP, [{ a: 49.65, b: 50.45, k: 'd', h: 's', s: 1 }, { a: 51.2, b: 52.0, k: 'd', h: 's', s: 1 }, { a: 52.75, b: 53.55, k: 'd', h: 's', s: 1 }]);
  p.H(41.8, 51.6, 54, TP); p.V(51.6, 41.8, 44, TP, [{ a: 42.5, b: 43.5, k: 'd', h: 's', s: -1 }]);

  // arredi
  p.wc(50.2, 38.75, 0); p.wc(51.75, 38.75, 0); p.wc(53.25, 38.75, 0); p.wc(53.75, 43.0, 90); p.sink(52.4, 41.9, 0);
  p.sink(47.5, 39.6, -90); p.sink(47.5, 40.6, -90); p.sink(47.5, 41.6, -90);
  p.rect(2.4, 13.2, 0.9, 1.9); p.circ(1.75, 14.15, 0.22); p.circ(3.75, 13.7, 0.18); p.circ(3.75, 14.6, 0.18);
  p.rect(0.4, 12.35, 0.8, 0.8, 'f heavy'); p.rect(4.4, 15.05, 1.6, 0.45); p.rect(6.3, 12.3, 4.9, 1.3, 'fl dash');
  p.table4(3, 2.6); p.table4(6.6, 2.6); p.rect(0.3, 4.7, 3, 0.5); p.rect(10.9, 0.4, 1.8, 0.4);
  p.rect(8.49, 1.485, 1.02, 1.83);   // sala comune del primo piano: il ping pong (1,83 × 0,915 più i paletti della rete)
  stairS1(p);
  p.vent(9.6, 10.9, 0.8, 0.8); p.rect(5.5, 10.4, 0.7, 1.1, 'f cart');
  p.rect(41.4, 2.9, 1.7, 0.6); p.circ(42.2, 2.4, 0.2);
  p.rect(45, 1.2, 5, 0.9); p.circ(46.5, 2.6, 0.22); p.circ(48.5, 2.6, 0.22); p.rect(53.3, 1, 0.3, 2.6, 'f heavy');
  p.rect(43.8, 11.45, 4.8, 0.3, 'f heavy'); p.rect(44.4, 9.6, 3.6, 0.7); p.circ(46.2, 9.2, 0.2);
  stairS2(p);
  p.rect(45.5, 12.4, 8, 0.4, 'f heavy'); p.rect(45.5, 15.7, 8, 0.4, 'f heavy');
  p.rect(43.8, 12.4, 1.5, 0.5); // scudi e caschi antisommossa, in fila con le rastrelliere (dietro scorre il cancello)
  p.rect(46, 17.1, 6, 0.45); p.rect(46, 18.1, 6, 0.3); p.rect(46, 18.95, 6, 0.45);
  p.shower(51.9, 22.4, 0.9, 0.9); p.shower(52.85, 22.4, 0.9, 0.9); p.wc(53.8, 21.2, 90);
  // sala ristoro: pranzo a nord, relax a sud
  p.rect(46.4, 26.0, 4.4, 1.2); for (const x of [47, 48.1, 49.2, 50.3]) { p.circ(x, 25.65, 0.18); p.circ(x, 27.55, 0.18); }
  p.rect(47.4, 23.7, 5.2, 0.6); p.circ(48.2, 24.0, 0.15, 'fl'); p.circ(49.6, 24.0, 0.13, 'fl'); p.circ(50.0, 24.0, 0.13, 'fl');
  p.rect(52.8, 23.7, 0.8, 0.8, 'f heavy');
  p.rect(53.0, 25.6, 0.6, 2.1); p.rect(53.08, 25.75, 0.44, 0.7, 'f heavy'); p.rect(53.08, 26.75, 0.44, 0.7, 'f heavy');
  p.rect(44.2, 23.65, 2.4, 0.14, 'f heavy'); p.rect(43.6, 27.6, 0.7, 0.9, 'f heavy'); p.rect(43.6, 28.6, 0.7, 0.9, 'f heavy');
  p.rect(47.0, 30.3, 2.8, 0.9); p.rect(45.4, 31.4, 0.9, 2.0); p.rect(50.5, 31.5, 0.9, 0.9);
  p.rect(47.7, 31.8, 1.4, 0.7); p.rect(47.5, 33.72, 1.8, 0.12, 'f heavy');
  p.rect(51.9, 29.0, 0.8, 1.4); p.line([[51.9, 29.7], [52.7, 29.7]]);
  p.circ(53.4, 33.4, 0.3, 'fl'); p.circ(44.0, 33.4, 0.3, 'fl'); p.circ(53.4, 28.5, 0.25, 'fl');
  for (let i = 0; i < 5; i++) p.rect(14 + i * 1.2, 37.9, 0.45, 5.4);
  p.rect(23, 41, 2.4, 1.0); p.circ(24.2, 42.5, 0.24); p.circ(23.6, 40.4, 0.19); p.circ(24.8, 40.4, 0.19);
  p.table4(27.6, 38.2, 2.2, 1.0); p.rect(21.3, 37.0, 0.7, 0.7, 'f heavy');
  p.rect(31.2, 40.2, 2, 0.8); p.circ(32.2, 41.4, 0.2); p.rect(33.7, 42, 0.5, 1.6);
  for (const x of [36, 39.5, 43]) for (const y of [39, 41.8]) { p.rect(x, y, 1.6, 0.8); p.circ(x + 0.8, y + 1.15, 0.19); }
  stairS3(p);
  // tetto basso
  p.xbox(3, 16, 2, 3, 'sky'); p.xbox(7, 16, 2, 3, 'sky'); p.vent(6.3, 25.3, 0.8, 0.6); p.circ(6.7, 25.6, 0.75, 'fl');
  p.xbox(2, 29, 2.5, 1.6); p.xbox(3, 37.5, 3, 4, 'sky');
  p.vent(8.8, 12.25, 0.6, 1.0); p.vent(11.95, 38.4, 1.0, 0.6);
  p.cam(40.5, 4.2, 172, 11, 22); p.cam(42.2, 12.5, 90, 9, 14); p.cam(48.8, 35.2, 180, 12, 12);

  p.lbl(5.3, 4.3, 'SALA COMUNE'); p.lbl(11.85, 2.2, 'DEPOSITO', { cls: 'sm', rot: -90 });
  p.lbl(7.6, 9.75, 'BIANCHERIA', { cls: 'sm' });
  p.lbl(19.2, 6.15, 'VUOTO SULLA SALA COMUNE', { cls: 'sm' }); p.lbl(30.3, 6.15, 'VUOTO', { cls: 'sm' });
  p.lbl(27, 4.6, 'BALLATOIO NORD', { cls: 'sm' }); p.lbl(27, 7.75, 'BALLATOIO SUD', { cls: 'sm' });
  p.lbl(48.2, 4.75, 'SALA CONTROLLO'); p.lbl(46.2, 10.95, 'MONITOR TVCC');
  p.lbl(49.5, 14.3, 'ARMERIA'); p.lbl(48.6, 21.3, 'SPOGLIATOIO AGENTI'); p.lbl(48.6, 29.25, 'SALA RISTORO AGENTI'); p.lbl(52.0, 25.2, 'FRIGO', { cls: 'sm' }); p.lbl(3.4, 16.6, 'COMANDANTE', { cls: 'sm' });
  p.lbl(49.5, 43.0, 'BAGNI', { cls: 'sm' });
  p.lbl(20.3, 40.6, 'ARCHIVIO', { rot: -90 }); p.lbl(25.6, 39.75, 'DIRETTORE'); p.lbl(32.25, 38.75, 'SEGRETERIA'); p.lbl(41, 37.75, 'UFFICI');
  p.lbl(6.5, 22.3, 'TETTO BASSO ALA B · +3,50'); p.lbl(4, 20.0, 'LUCERNARI MENSA', { cls: 'sm' });
  p.lbl(6.7, 27.0, 'CAMINO CAPPA', { cls: 'sm' }); p.lbl(4.5, 42.2, 'LUCERNARIO BAIA', { cls: 'sm' });
  p.lbl(1.2, 34, 'MURO DI CINTA +7,00', { cls: 'sm', rot: -90 });
  p.lbl(27, 22.6, 'VUOTO SUL CORTILE'); p.lbl(27, 23.9, 'rete anti-lancio a +7,00', { cls: 'sm' });
  p.lbl(42.25, 22, 'ALA C · AGENTI', { cls: 'sm', rot: -90 });
  p.lbl(27, 35.4, 'ALA D · DIREZIONE E UFFICI', { cls: 'sm' });
  p.mk(1, 11.7, 10.9); p.mk(2, 51.9, 3.0); p.mk(3, 44.7, 14.9); p.mk(4, 45.0, 17.6); p.mk(5, 18.4, 37.15); p.mk(6, 22.75, 37.4); p.mk(7, 14.2, 35.2); p.mk(8, 8.6, 25.6);
  dims(p);
  GIOCO.disegna('p1', p);
  floors.push({
    p,
    id: 'p1', code: 'P1 · +3,50', name: 'Primo piano', meta: 'ali A, C e D · l’Ala B si ferma al piano terra · h netta 3,20 m',
    svg: p.svg('Pianta del primo piano: ballatoi del blocco celle affacciati sul vuoto, sala controllo e monitor in testata, armeria spogliatoio e sala ristoro degli agenti a est, direzione archivio uffici e bagni a sud, tetto basso dell’ala ovest con l’ufficio del comandante'),
    what: 'Il blocco celle continua con altre 16 celle su due ballatoi affacciati sul vuoto della sala comune. Oltre il cancello di testata è territorio degli agenti: sala controllo e monitor, poi armeria, spogliatoio e una grande sala ristoro nell’Ala C (con il frigorifero dei pranzi, i microonde, i divani e il televisore), direzione e uffici nell’Ala D, con l’area bagni del personale fra gli uffici e la scala S3. L’Ala B ha un piano solo e il suo tetto fa da terrazza, chiusa su due lati dal muro di cinta: lì sopra, contro la parete dell’Ala A, c’è l’ufficio del comandante.',
    hooks: ['Porta di manutenzione in fondo al nodo ovest: dà sul tetto basso dell’Ala B e sull’ufficio del comandante.', 'Sala controllo: pulsantiera di tutti i cancelli, con vista sulla bussola del piano.', 'Armeria: sempre chiusa, a dieci metri dalla sala controllo.', 'Spogliatoio degli agenti: divise e badge negli armadietti.', 'Archivio: fascicoli, turni e le planimetrie dell’istituto.', 'Cassaforte del direttore: la chiave generale.', 'Uscita di sicurezza dell’Ala D sul tetto basso: collega gli uffici al blocco celle senza passare da un cancello.', 'Camino della cappa: arriva dalla cucina, largo quanto una persona magra.'],
  });
}

/* ================= SOTTERRANEO ================= */
{
  const p = mk();
  p.rect(0, 0, 54, 44, 'ghost', 'zone'); p.rect(13, 12, 28, 22, 'ghost', 'zone');
  const TR = 0.5;
  p.H(0, 0, 27, TR); p.V(27, 0, 12, TR); p.H(12, 13, 27, TR); p.V(13, 12, 44, TR); p.H(44, 0, 13, TR); p.V(0, 0, 44, TR);
  p.V(10.6, 0, 5.6, TI, [{ a: 4.4, b: 5.3, k: 'd', h: 's', s: -1, sec: true }]); p.H(5.6, 0, 10.6, TI);
  p.H(3.8, 10.6, 13, TI, [{ a: 11.3, b: 12.2, k: 'd', h: 's', s: -1 }]);
  p.V(5, 5.6, 12, TI, [{ a: 6.3, b: 7.3, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(8, 5, 10.6, TI, [{ a: 6, b: 6.9, k: 'd', h: 's', s: 1 }]); p.V(10.6, 8, 12, TI);
  p.H(12, 0, 10.6, TI, [{ a: 7.5, b: 8.4, k: 'd', h: 's', s: 1 }]);
  p.V(10.6, 12, 34, TI, [{ a: 17, b: 18.4, k: 'd', h: 's', s: -1, sec: true }, { a: 27.5, b: 28.5, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(24, 0, 10.6, TI); p.H(34, 0, 10.6, TI);
  p.V(8.4, 34, 44, TI, [{ a: 34.7, b: 35.7, k: 'd', h: 's', s: -1, sec: true }, { a: 41.4, b: 43, k: 'r' }]);
  p.H(36.4, 8.4, 13, TI, [{ a: 9.2, b: 10.2, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(40.6, 8.4, 13, TI, [{ a: 11.7, b: 12.5, k: 'd', h: 's', s: 1 }]); p.V(10.8, 40.6, 44, TI);
  // isolamento
  p.V(13, 0, 4.4, TI); p.V(13, 7, 12, TI, [{ a: 8.6, b: 10.4, k: 'w' }]); p.V(13, 4.4, 7, TP, [{ a: 4.5, b: 6.9, k: 'g' }]);
  p.H(4.4, 13, 27, TI, [13, 16.5, 20, 23.5].map(x => ({ a: x + 0.5, b: x + 1.4, k: 'bd', h: 's', s: 1 })));
  for (const x of [16.5, 20, 23.5]) p.V(x, 0, 4.4, TI);
  p.H(7, 13, 27, TI, [{ a: 15, b: 15.9, k: 'd', h: 's', s: 1, sec: true }, { a: 22, b: 22.9, k: 'd', h: 's', s: 1 }]);
  p.V(19, 7, 12, TI);
  for (const x of [13, 16.5, 20, 23.5]) {
    const face = x === 23.5 ? 26.75 : x + 3.4;
    p.bed(x + 0.3, 0.5, 0.8, 2.0, 't'); p.wc(face, 1.4, 90); p.sink(face, 2.4, 90);
    p.cam(face - 0.15, 0.42, 130, 2.6, 46);
  }
  p.rect(14, 9.6, 2.2, 0.8); p.circ(15.1, 9.2, 0.22); p.rect(13.3, 11.3, 2.4, 0.3, 'f heavy');
  p.rect(19.4, 11.2, 7.1, 0.45); p.rect(24, 8, 1.2, 1.2); p.rect(25.4, 8, 1, 1);
  // centrale termica
  p.machine(0.6, 0.6, 1.5, 1.8, 0.35); p.machine(2.6, 0.6, 1.5, 1.8, 0.35);
  p.circ(5.8, 1.5, 0.7); p.circ(7.6, 1.5, 0.7);
  p.line([[1.35, 2.4], [1.35, 3.0], [7.6, 3.0], [7.6, 2.2]], 'fl thick'); p.line([[3.35, 2.4], [3.35, 3.0]], 'fl thick'); p.line([[5.8, 2.2], [5.8, 3.0]], 'fl thick');
  p.rect(0.3, 3.5, 0.3, 1.8, 'f heavy');
  p.rect(10.9, 0.4, 1.8, 0.3, 'f heavy');
  stairS1(p);
  p.vent(9.6, 10.9, 0.8, 0.8); p.rect(8.4, 10.6, 0.9, 1.1, 'f cart');
  // lavanderia
  for (let i = 0; i < 4; i++) p.machine(0.4, 13 + i * 1.3, 1.1, 1.1);
  for (let i = 0; i < 3; i++) p.machine(2.6 + i * 1.4, 22.5, 1.2, 1.2);
  p.rect(4, 14.6, 3, 1.2); p.rect(4, 17.4, 3, 1.2);
  p.rect(8.7, 19.6, 0.8, 1.2, 'f cart'); p.rect(8.7, 21.2, 0.8, 1.2, 'f cart');
  // deposito
  for (let i = 0; i < 5; i++) p.rect(1, 25 + i * 1.5, 7, 0.5);
  // generatore
  p.rect(1.5, 37, 4, 1.8); p.rect(1.7, 37.2, 1.2, 1.4, 'fl'); p.circ(2.6, 41.6, 1.0); p.rect(0.3, 35, 0.3, 1.8, 'f heavy');
  stairS4(p);
  // cunicolo
  p.vent(11.3, 34.55, 0.9, 0.9);
  p.duct([[12.2, 35], [48.3, 35]]); p.duct([[27, 35], [27, 31.1]]);
  p.vent(48.3, 34.55, 0.8, 0.9); p.vent(26.55, 30.2, 0.9, 0.9);
  // telecamera del corridoio di servizio: guarda a nord, la botola resta alle sue spalle
  p.cam(11.8, 33.7, -90, 16, 8);

  p.lbl(5.4, 4.5, 'CENTRALE TERMICA'); p.lbl(11.85, 2.3, 'CONTATORI', { cls: 'sm', rot: -90 });
  p.lbl(7.2, 9.75, 'ARRIVO SCIVOLO', { cls: 'sm' });
  p.lbl(20, 5.95, 'ISOLAMENTO · 4 CELLE'); p.lbl(16, 11.0, 'POSTO AGENTE', { cls: 'sm' }); p.lbl(22.6, 10.0, 'RIPOSTIGLIO');
  p.lbl(5.6, 20.6, 'LAVANDERIA'); p.lbl(2.0, 15.5, 'LAVATRICI', { cls: 'sm', rot: -90 }); p.lbl(4.6, 22.2, 'ESSICCATOI', { cls: 'sm' });
  p.lbl(4.5, 33.2, 'DEPOSITO');
  p.lbl(4.3, 39.9, 'GRUPPO ELETTROGENO'); p.lbl(2.6, 43.3, 'CISTERNA', { cls: 'sm' });
  p.lbl(11.95, 43.4, 'POMPE', { cls: 'sm' });
  p.lbl(11.85, 24, 'CORRIDOIO DI SERVIZIO', { cls: 'sm', rot: -90 });
  p.lbl(30, 36.3, 'CUNICOLO IMPIANTI · 36 m · sezione 1,20 × 1,80', { cls: 'sm' });
  p.lbl(48.7, 33.9, 'BOTOLA IN PORTINERIA', { cls: 'sm' }); p.lbl(27, 29.6, 'TOMBINO DEL CORTILE', { cls: 'sm' });
  p.lbl(27, 21, 'TERRENO NON SCAVATO', { cls: 'sm' }); p.lbl(40, 6, 'TERRENO NON SCAVATO', { cls: 'sm' });
  p.mk(1, 7.5, 11.2); p.mk(2, 1.35, 4.5); p.mk(3, 6.4, 37.9); p.mk(4, 7.5, 42.2); p.mk(5, 9.9, 35.15); p.mk(6, 20, 2.2);
  dims(p);
  GIOCO.disegna('s', p);
  floors.push({
    p,
    id: 'sotterraneo', code: 'S · −3,50', name: 'Sotterraneo', meta: 'solo sotto l’Ala B e metà dell’Ala A · il tratteggio è l’edificio soprastante · h netta 3,00 m',
    svg: p.svg('Pianta del sotterraneo: centrale termica, quattro celle di isolamento, lavanderia, deposito, gruppo elettrogeno e cunicolo impianti verso la portineria'),
    what: 'Scavato solo sotto i servizi e sotto la metà ovest del blocco celle. Lavanderia, deposito e impianti lungo il corridoio di servizio; quattro celle di isolamento con il loro posto agente, che da una grata guarda il corridoio. In fondo al corridoio c’è una telecamera: lì sotto può stare solo chi ha la divisa della lavanderia. Il cunicolo impianti è l’unico collegamento con il lato dell’ingresso e raccoglie anche lo scarico del cortile.',
    hooks: ['Arrivo dello scivolo: si atterra in un carrello di biancheria sporca.', 'Quadro generale in centrale termica: telecamere e serrature elettriche.', 'Gruppo elettrogeno: riparte da solo in pochi secondi, va fermato prima del quadro.', 'Montacarichi: sale in baia di carico, ma si chiama solo dall’alto.', 'Botola del cunicolo: 36 m al buio fino a sotto la portineria.', 'Parete fra le celle di isolamento: colpi sul muro, per enigmi a informazione divisa.'],
  });
}

/* ================= TETTO ================= */
{
  const p = mk();
  p.zone(0, 0, 54, 12, 'roof-hi'); p.zone(41, 12, 13, 22, 'roof-hi'); p.zone(13, 34, 41, 10, 'roof-hi');
  p.zone(0, 12, 13, 32, 'roof-lo'); p.zone(13, 12, 28, 22, 'void');
  for (let x = 15; x < 41; x += 2) p.line([[x, 12], [x, 34]], 'net', 'zone');
  for (let y = 14; y < 34; y += 2) p.line([[13, y], [41, y]], 'net', 'zone');
  const TPp = 0.3;
  p.H(0, 0, 54, TPp); p.V(54, 0, 44, TPp); p.H(44, 13, 54, TPp); p.V(0, 0, 12, TPp); p.H(12, 0, 41, TPp);
  p.V(41, 12, 34, TPp); p.H(34, 13, 41, TPp); p.V(13, 34, 44, TPp);
  p.V(0, 12, 44, 0.5); p.H(44, 0, 13, 0.5);
  p.line([[13, 12], [13, 34]], 'fl thick');
  p.line([[41, 12], [54, 12]], 'ghost', 'zone'); p.line([[41, 34], [54, 34]], 'ghost', 'zone');
  p.line([[0.7, 12.6], [0.7, 43.3], [12.5, 43.3]], 'wire');
  // Ala A
  p.rect(14.4, 5, 25.2, 2, 'sky'); for (let x = 17.2; x < 39.6; x += 2.8) p.line([[x, 5], [x, 7]]);
  p.H(5.6, 0, 5, TI); p.V(5, 5.6, 12, TI, [{ a: 6.3, b: 7.3, k: 'd', h: 's', s: 1, sec: true }]); stairS1(p);
  p.H(5.6, 49, 54, TI); p.V(49, 5.6, 12, TI, [{ a: 6.3, b: 7.3, k: 'd', h: 's', s: -1, sec: true }]); stairS2(p);
  p.xbox(7, 1.5, 3, 2); p.xbox(44, 1.5, 3, 2); p.circ(30, 9.8, 0.4, 'f heavy');
  p.rect(0.4, 0.4, 2.8, 2.8, 'garitta');
  // Ala C
  p.circ(46.5, 15.5, 1.1); p.circ(49.5, 15.5, 1.1);
  for (let i = 0; i < 4; i++) for (const y of [19.5, 24]) p.rect(44.4 + i * 2.3, y, 2, 3.4);
  // Ala D
  p.H(34, 49.4, 54, TI); p.V(49.4, 34, 38.6, TI, [{ a: 34.7, b: 35.7, k: 'd', h: 's', s: -1, sec: true }]); p.H(38.6, 49.4, 54, TI); stairS3(p);
  p.circ(19.5, 40, 0.6); p.circ(21.5, 40, 0.6); p.xbox(34, 39, 3, 2);
  p.rect(50.8, 40.8, 2.8, 2.8, 'garitta');
  // Ala B
  p.xbox(3, 16, 2, 3, 'sky'); p.xbox(7, 16, 2, 3, 'sky'); p.vent(6.3, 25.3, 0.8, 0.6); p.circ(6.7, 25.6, 0.75, 'fl');
  p.xbox(2, 29, 2.5, 1.6); p.xbox(3, 37.5, 3, 4, 'sky');
  p.vent(8.8, 12.25, 0.6, 1.0); p.vent(11.95, 38.4, 1.0, 0.6);
  p.rect(0.25, 12.15, 6.05, 3.65, 'roof-box'); p.lbl(3.3, 14.2, 'UFF. COMANDANTE', { cls: 'sm' });
  p.cam(3.0, 3.0, 40, 13, 50); p.cam(51, 41, 205, 16, 44); p.cam(27, 34.3, -90, 9, 60);

  p.lbl(27, 2.6, 'TETTO ALA A · +7,00'); p.lbl(27, 8.3, 'LUCERNARIO SULLA SALA COMUNE', { cls: 'sm' });
  p.lbl(8.5, 4.3, 'UTA', { cls: 'sm' }); p.lbl(45.5, 4.3, 'UTA', { cls: 'sm' }); p.lbl(30, 11.0, 'ANTENNA', { cls: 'sm' });
  p.lbl(1.8, 4.0, 'ALTANA', { cls: 'sm' }); p.lbl(52.2, 40.2, 'ALTANA', { cls: 'sm' });
  p.lbl(47.5, 31.6, 'TETTO ALA C · +7,00'); p.lbl(48, 17.6, 'SERBATOI', { cls: 'sm' }); p.lbl(48.9, 28.5, 'FOTOVOLTAICO', { cls: 'sm' });
  p.lbl(28, 42.4, 'TETTO ALA D · +7,00'); p.lbl(20.5, 41.6, 'PARABOLE', { cls: 'sm' }); p.lbl(27, 35.6, 'FARO', { cls: 'sm' });
  p.lbl(6.5, 22.3, 'TETTO BASSO ALA B · +3,50'); p.lbl(6.7, 27.0, 'CAMINO CAPPA', { cls: 'sm' }); p.lbl(4.5, 42.2, 'LUCERNARIO BAIA', { cls: 'sm' });
  p.lbl(1.5, 33.5, 'MURO DI CINTA +7,00 · FILO SPINATO', { cls: 'sm', rot: -90 });
  p.lbl(27, 22.6, 'CORTILE'); p.lbl(27, 23.9, 'rete anti-lancio a +7,00', { cls: 'sm' });
  p.mk(1, 27, 6); p.mk(2, 10.3, 13.0); p.mk(3, 11.3, 37.5); p.mk(4, 48.3, 35.2); p.mk(5, 52.2, 38.9); p.mk(6, 7.1, 39.5);
  dims(p);
  floors.push({
    p,
    id: 'tetto', code: 'T · +7,00', name: 'Tetti', meta: 'ali A, C e D a +7,00 · Ala B a +3,50 · muro di cinta a +7,00',
    svg: p.svg('Pianta delle coperture: tetti alti delle ali A, C e D con lucernario, torrini delle scale e due altane; tetto basso dell’ala B chiuso dal muro di cinta; cortile coperto da una rete'),
    what: 'Tre ali alla stessa quota e l’Ala B tre metri e mezzo più in basso, chiusa su due lati dal muro di cinta con il filo spinato. Ogni scala esce da un torrino. Due altane agli angoli opposti sorvegliano i tetti e il cortile, coperto da una rete.',
    hooks: ['Lucernario: si vede tutta la sala comune e ci si può calare una corda.', 'Scala alla marinara dal tetto basso al tetto dell’Ala A.', 'Scala alla marinara dal tetto basso al tetto dell’Ala D.', 'Torrino della scala S3: scende agli uffici e all’atrio d’ingresso.', 'Altana sud-est: la sentinella non vede la base della propria torretta.', 'Lucernario della baia di carico: sotto c’è il tetto del furgone.'],
  });
}

/* ================= SEZIONE ================= */
let secSvg;
{
  const p = new P(54, 12.4, S, { grid: false, mt: 22, mb: 46 }); p.minw = 860;
  const y = L => 8.2 - L;
  p.zone(0, y(0), 13, 3.5, 'roof-lo');
  p.rect(0, y(7), 54, 7, 'ghost', 'zone');
  p.line([[13, y(0)], [41, y(0)]], 'fl thick'); p.line([[54, y(0)], [55, y(0)]], 'fl thick');
  // Ala B
  p.V(0, y(7), y(-3.5), 0.5); p.V(13, y(3.5), y(-3.5), 0.4);
  p.H(y(3.5), 0, 13, 0.3); p.H(y(0), 0, 13, 0.3); p.H(y(-3.5), 0, 13, 0.4);
  p.V(10.6, y(3.5), y(0), TI); p.V(10.6, y(0), y(-3.5), TI);
  p.xbox(3, y(3.5) - 0.35, 2, 0.35, 'sky');
  // Ala C
  p.V(41, y(7), y(0), 0.3); p.V(54, y(7), y(0), 0.4);
  p.H(y(7), 41, 54, 0.3); p.H(y(3.5), 41, 54, 0.3); p.H(y(0), 41, 54, 0.3);
  p.V(43.4, y(7), y(3.5), TI); p.V(43.4, y(3.5), y(0), TI);
  p.line([[13, y(7)], [41, y(7)]], 'fl dash');
  p.lbl(5.3, y(-1.6), 'LAVANDERIA'); p.lbl(5.3, y(1.6), 'MENSA'); p.lbl(6.5, y(4.1), 'TETTO BASSO', { cls: 'sm' });
  p.lbl(11.85, y(1.6), 'CORR.', { cls: 'sm' }); p.lbl(11.85, y(-1.6), 'CORR.', { cls: 'sm' });
  p.lbl(1.0, y(5.4), 'CINTA', { cls: 'sm', anchor: 'start' });
  p.lbl(27, y(1.4), 'CORTILE'); p.lbl(27, y(7.35), 'rete anti-lancio', { cls: 'sm' });
  p.lbl(27, y(4.6), 'ALA A IN VISTA · DUE PIANI DI CELLE', { cls: 'sm' });
  p.lbl(48.7, y(1.6), 'INFERMERIA'); p.lbl(48.7, y(5.1), 'SPOGLIATOIO AGENTI');
  p.lbl(42.2, y(1.6), 'CORR.', { cls: 'sm' }); p.lbl(42.2, y(5.1), 'CORR.', { cls: 'sm' });
  p.lbl(6.5, y(-4.3), 'ALA B', { cls: 'sm' }); p.lbl(47.5, y(-0.9), 'ALA C', { cls: 'sm' });
  for (const [L, t] of [[7, '+7,00'], [3.5, '+3,50'], [0, '±0,00'], [-3.5, '−3,50']]) p.raw('dim', `<text class="lvl" x="${f(p.X(0) - 12)}" y="${f(p.Y(y(L)) + 3.5)}" text-anchor="end">${t}</text>`);
  secSvg = p.svg('Sezione ovest–est: ala B con sotterraneo e un solo piano fuori terra, cortile coperto da rete, ala C su due piani');
}

/* ================= HTML ================= */
const sheet = s => `
<article class="sheet" id="${s.id}">
  <header class="sheet-head"><span class="tavno">${s.code}</span><h2>${esc(s.name)}</h2><p class="meta">${esc(s.meta)}</p></header>
  <div class="sheet-body">
    <figure class="plan-wrap"><div class="plan-scroll">${s.svg}</div></figure>
    <div class="notes">
      <section><h3>Cosa c’è</h3><p>${esc(s.what)}</p></section>
      <section><h3>Agganci di gioco</h3><ol class="hooks">${s.hooks.map(h => `<li>${esc(h)}</li>`).join('')}</ol></section>
    </div>
  </div>
</article>`;

const D = '<span class="dot" role="img" aria-label="sì"></span>', L = '<span class="dot low" role="img" aria-label="tetto basso"></span>', N = '';
const conn = [
  ['S1', 'Scala nord-ovest', [D, D, D, D], 'Detenuti accompagnati, tecnici'],
  ['S2', 'Scala nord-est', [N, D, D, D], 'Solo agenti'],
  ['S3', 'Scala dell’ingresso', [N, D, D, D], 'Direzione e amministrazione'],
  ['S4', 'Scala di servizio', [D, D, N, N], 'Lavoranti di cucina e lavanderia; il tecnico, che sta in officina'],
  ['MC', 'Montacarichi', [D, D, N, N], 'Merci; cabina 2,0 × 2,9 m'],
  ['', 'Scala interna del blocco celle', [N, D, D, N], 'Detenuti, sempre a vista'],
  ['', 'Scivolo della biancheria', [D, D, D, N], 'Condotto 80 × 80 cm'],
  ['', 'Cappa della cucina', [N, D, L, N], 'Esce sul tetto basso'],
  ['', 'Scale alla marinara', [N, N, L, D], 'Manutenzione, dal tetto basso'],
  ['', 'Tombino e cunicolo impianti', [D, D, N, N], 'Dal cortile alla portineria'],
].map(([c, n, lv, who]) => `<tr><th scope="row">${c ? `<span class="code">${c}</span>` : ''}${esc(n)}</th>${lv.map(v => `<td class="lv">${v}</td>`).join('')}<td class="who">${esc(who)}</td></tr>`).join('');

const leg = (svg, label) => `<li><svg viewBox="0 0 56 26" width="56" height="26" aria-hidden="true">${svg}</svg><span>${label}</span></li>`;
const legend = [
  leg('<rect class="wall" x="2" y="19" width="10" height="5"/><rect class="wall" x="34" y="19" width="20" height="5"/><path class="door-arc" d="M12 1A20 20 0 0 1 32 21"/><line class="door-leaf sec" x1="12" y1="21" x2="12" y2="1"/>', 'Porta blindata'),
  leg('<g class="bars"><line x1="4" y1="13" x2="52" y2="13"/><circle cx="4" cy="13" r="1.5"/><circle cx="12" cy="13" r="1.5"/><circle cx="20" cy="13" r="1.5"/><circle cx="28" cy="13" r="1.5"/><circle cx="36" cy="13" r="1.5"/><circle cx="44" cy="13" r="1.5"/><circle cx="52" cy="13" r="1.5"/></g>', 'Cancello o sbarre'),
  ...GIOCO.legenda(leg),
  leg('<line class="glass" x1="4" y1="11" x2="52" y2="11"/><line class="glass" x1="4" y1="15" x2="52" y2="15"/>', 'Vetro blindato'),
  leg('<line class="roller" x1="4" y1="13" x2="52" y2="13"/>', 'Serranda'),
  leg('<rect class="tag-bg" x="15" y="4.5" width="26" height="17"/><text class="tag-t" x="28" y="17" text-anchor="middle" style="font-family:var(--mono)">S1</text>', 'Scala o montacarichi'),
  leg('<path class="cam-cone" d="M8 13L50 3A44 44 0 0 1 50 23Z"/><circle class="cam-body" cx="8" cy="13" r="4"/>', 'Telecamera, altana, faro'),
  leg('<rect class="vent" x="4" y="6" width="16" height="14"/><line class="vent-l" x1="9" y1="6" x2="9" y2="20"/><line class="vent-l" x1="14" y1="6" x2="14" y2="20"/><polyline class="duct" points="20,13 52,13"/>', 'Passaggio non sorvegliato'),
  leg('<rect class="sky" x="8" y="5" width="40" height="16"/>', 'Lucernario'),
  leg('<rect class="roof-lo" x="4" y="5" width="22" height="16"/><rect class="void-b" x="30" y="5" width="22" height="16"/>', 'Tetto basso · vuoto'),
  leg('<g class="mk"><circle cx="28" cy="13" r="9.5"/><text x="28" y="16.8" text-anchor="middle" style="font-family:var(--mono)">1</text></g>', 'Aggancio di gioco'),
].join('');

const css = fs.readFileSync(path.join(__dirname, 'style.css'), 'utf8') + '\n' + fs.readFileSync(path.join(__dirname, 'style2.css'), 'utf8');
const html = `<title>Carcere su quattro livelli</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Big+Shoulders+Display:wght@600;800&family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:wght@400;500;600&display=swap">
<style>
${css}
</style>
<div class="page">
<header class="top">
  <p class="eyebrow">Level design · escape room cooperativa per 4</p>
  <h1>Carcere su quattro livelli</h1>
  <p class="lead">Un solo edificio a corte di 54 × 44 m: sotterraneo, piano terra, primo piano e tetti disegnati sulla stessa impronta, con scale, cavedi e condotti allineati da un livello all’altro. Le stanze sono quelle della tua lista, più le poche che servono a farle funzionare.</p>
  <ul class="wings">
    <li><b>Ala A · nord</b>Blocco celle su due piani, 32 celle doppie attorno a una sala comune a doppia altezza. Sotto la metà ovest, l’isolamento.</li>
    <li><b>Ala B · ovest</b>Mensa, cucina, dispensa e baia di carico. Un piano solo: il suo tetto è la scorciatoia fra le altre ali.</li>
    <li><b>Ala C · est</b>Infermeria, biblioteca e matricola a terra; sopra, armeria, spogliatoio e ristoro degli agenti.</li>
    <li><b>Ala D · sud</b>Officina, sala visite e ingresso a terra; sopra, archivio, direttore e uffici.</li>
  </ul>
</header>

<section class="legend" aria-label="Legenda dei simboli"><h3>Legenda</h3><ul>${legend}</ul></section>

<article class="sheet" id="sezione">
  <header class="sheet-head"><span class="tavno">SEZ. A–A</span><h2>Sezione ovest–est</h2><p class="meta">taglio attraverso mensa, cortile e infermeria · quote in metri</p></header>
  <div class="sheet-body">
    <figure class="plan-wrap"><div class="plan-scroll">${secSvg}</div></figure>
  </div>
  <nav class="index" aria-label="Indice dei livelli"><ol>
    ${floors.map(s => `<li><a href="#${s.id}"><span class="ix-n">${s.code.split(' · ')[1]}</span><span class="ix-t">${esc(s.name)}</span></a></li>`).join('')}
    <li><a href="#collegamenti"><span class="ix-n">↕</span><span class="ix-t">Collegamenti verticali</span></a></li>
  </ol></nav>
</article>

${floors.map(sheet).join('\n')}

<article class="sheet" id="collegamenti">
  <header class="sheet-head"><span class="tavno">↕</span><h2>Collegamenti verticali</h2><p class="meta">cosa unisce un livello all’altro, e chi lo usa</p></header>
  <div class="conn-wrap"><table class="conn">
    <thead><tr><th scope="col">Collegamento</th><th scope="col">S −3,50</th><th scope="col">PT ±0,00</th><th scope="col">P1 +3,50</th><th scope="col">Tetti +7,00</th><th scope="col">Chi lo usa</th></tr></thead>
    <tbody>${conn}</tbody>
  </table></div>
  <div class="notes"><section><p>Il cerchio vuoto indica il tetto basso dell’Ala B, che sta alla quota del primo piano. È il nodo che tiene insieme le vie non sorvegliate: ci arrivano la cappa della cucina e la porta di manutenzione del blocco celle, e da lì partono l’uscita di sicurezza degli uffici e le due scale alla marinara.</p></section></div>
</article>
</div>
`;
// le piante servono anche a gen4.js (vie di fuga) e a gen5.js (routine): la pagina si scrive solo se il file è lanciato direttamente
if (require.main === module) {
  const out = path.join(__dirname, 'carcere-multipiano.html');
  fs.writeFileSync(out, html);
  publish('1-carcere-quattro-livelli.html', html);
  console.log('ok', out, html.length);
}
module.exports = { floors, S, legend };
