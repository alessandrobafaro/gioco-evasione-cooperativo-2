// Tavole di dettaglio: ogni stanza è un ritaglio della pianta del carcere multipiano (stesse coordinate di edificio).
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
P.prototype.barsAt = function (ax, c, a, b) { this.raw('open', this._bars(ax, c, a, b)); };

// nei ritagli si disegnano solo i muri che toccano la finestra della tavola
const _wall0 = P.prototype._wall;
P.prototype._wall = function (ax, c, a0, b0, t, ops) {
  if (this.pad != null) {
    const m = 1.6, h = ax === 'h';
    const lo = (h ? this.ox : this.oy) - m, hi = (h ? this.ox + this.w : this.oy + this.h) + m;
    const clo = (h ? this.oy : this.ox) - m, chi = (h ? this.oy + this.h : this.ox + this.w) + m;
    if (c < clo || c > chi || b0 < lo || a0 > hi) return;
    ops = ops.map(o => (o.b < lo || o.a > hi) ? { a: o.a, b: o.b, k: 'o' } : o);
  }
  return _wall0.call(this, ax, c, a0, b0, t, ops);
};

const TC = 0.3;
const CX = [13, 16.5, 20, 23.5, 27, 30.5, 34, 37.5];
const doorsN = CX.map(x => ({ a: x + 0.4, b: x + 1.3, k: 'bd', h: 's', s: 1 }));
const doorsS = CX.map(x => ({ a: x + 0.4, b: x + 1.3, k: 'bd', h: 's', s: -1 }));
const cellWins = CX.map(x => ({ a: x + 1.5, b: x + 2.5, k: 'w' }));
function cellWalls(p) {
  for (const x of CX.slice(1)) { p.V(x, 0, 3.8, TI); p.V(x, 8.2, 12, TI); }
  p.V(13, 0, 3.8, TI); p.V(13, 8.2, 12, TI); p.V(13, 3.8, 8.2, TP, [{ a: 3.9, b: 8.1, k: 'g' }]);
  p.V(41, 0, 3.8, TI); p.V(41, 8.2, 12, TI); p.V(41, 3.8, 8.2, TP, [{ a: 3.9, b: 8.1, k: 'g' }]);
  p.H(8.2, 13, 41, TI, doorsS);
}
function cellFurn(p) {
  for (const x of CX) {
    p.bed(x + 0.25, 0.4, 0.85, 1.95, 't', true); p.wc(x + 3.4, 3.0, 90); p.sink(x + 3.4, 2.1, 90);
    p.bed(x + 0.25, 9.65, 0.85, 1.95, 'b', true); p.wc(x + 3.4, 9.0, 90); p.sink(x + 3.4, 9.9, 90);
  }
}
const stairS1 = p => { p.steps(0.6, 6.2, 3.8, 5.2, 10); p.tag('S1', 2.5, 8.8); };
const stairS2 = p => { p.steps(49.6, 6.2, 3.8, 5.2, 10); p.tag('S2', 51.5, 8.8); };
const stairS3 = p => { p.steps(49.9, 34.5, 3.6, 3.6, 8); p.tag('S3', 51.7, 36.3); };
const stairS4 = p => { p.steps(8.9, 36.9, 3.6, 3.2, 8); p.tag('S4', 10.7, 38.5); p.xbox(8.6, 40.9, 2.0, 2.9); p.tag('MC', 9.6, 42.35); };

/* ---------- muri dei tre livelli, identici alla planimetria multipiano ---------- */
function wallsPT(p) {
  p.H(0, 0, 54, TE, [{ a: 2, b: 3.2, k: 'w' }, { a: 6, b: 7.2, k: 'w' }, ...cellWins, { a: 45.5, b: 47, k: 'w' }, { a: 50, b: 51.5, k: 'w' }]);
  p.H(44, 0, 54, TE, [{ a: 2.2, b: 6.2, k: 'r' }, { a: 15, b: 17, k: 'w' }, { a: 19.5, b: 21.5, k: 'w' }, { a: 32, b: 34, k: 'w' }, { a: 36.5, b: 38.5, k: 'w' }, { a: 49.3, b: 50.7, k: 'd', h: 's', s: -1, sec: true }]);
  p.V(0, 0, 44, TE, [{ a: 14, b: 16, k: 'w' }, { a: 18, b: 20, k: 'w' }, { a: 26.6, b: 28, k: 'w' }]);
  p.V(54, 0, 44, TE, [{ a: 13.5, b: 15, k: 'w' }, { a: 18, b: 19.5, k: 'w' }, { a: 26.4, b: 28.2, k: 'w' }, { a: 30.2, b: 31.2, k: 'w' }]);
  p.H(12, 13, 41, TC, cellWins);
  p.V(13, 12, 34, TC, [{ a: 13.6, b: 14.8, k: 'bd', h: 's', s: 1 }, { a: 18, b: 20, k: 'w' }, { a: 24, b: 26, k: 'w' }, { a: 29, b: 31, k: 'w' }]);
  p.V(41, 12, 34, TC, [{ a: 18, b: 20, k: 'w' }, { a: 24, b: 26, k: 'w' }, { a: 31.6, b: 32.8, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(34, 13, 41, TC, [{ a: 16, b: 18, k: 'w' }, { a: 22, b: 24, k: 'w' }, { a: 28, b: 30, k: 'w' }, { a: 35, b: 37, k: 'w' }]);
  p.H(3.8, 10.6, 43.4, TI, [{ a: 11.3, b: 12.2, k: 'd', h: 's', s: -1 }, ...doorsN, { a: 41.3, b: 42.1, k: 'gl' }, { a: 42.4, b: 43.2, k: 'd', h: 's', s: -1, sec: true }]);
  cellWalls(p);
  p.V(10.6, 0, 5.6, TI, [{ a: 4.3, b: 5.2, k: 'd', h: 's', s: -1 }]); p.H(5.6, 0, 10.6, TI);
  p.V(5, 5.6, 12, TI, [{ a: 6.3, b: 7.3, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(8, 5, 10.6, TI, [{ a: 6, b: 6.9, k: 'd', h: 's', s: 1 }]); p.V(10.6, 8, 12, TI);
  p.H(12, 0, 13, TI, [{ a: 10.9, b: 12.7, k: 'g' }]);
  p.V(43.4, 0, 5.6, TI, [{ a: 4.3, b: 5.2, k: 'd', h: 's', s: 1 }]); p.H(5.6, 43.4, 54, TI);
  p.V(49, 5.6, 12, TI, [{ a: 6.3, b: 7.3, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(8, 43.4, 49, TI, [{ a: 46.2, b: 47.1, k: 'd', h: 's', s: 1 }]); p.V(43.4, 8, 12, TI);
  p.H(12, 41, 54, TI, [{ a: 41.3, b: 43.1, k: 'g' }]);
  p.V(10.6, 12, 34, TI, [{ a: 15, b: 16.8, k: 'g' }, { a: 25, b: 25.9, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(22, 0, 10.6, TI, [{ a: 3, b: 8, k: 'o' }]); p.rect(3, 21.7, 5, 0.6);
  p.H(30, 0, 10.6, TI, [{ a: 7.5, b: 8.4, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(34, 0, 13, TI, [{ a: 1.5, b: 2.6, k: 'd', h: 's', s: 1, sec: true }, { a: 10.8, b: 12.8, k: 'o' }]);
  p.V(8.4, 34, 44, TI, [{ a: 34.6, b: 35.8, k: 'g' }, { a: 41.4, b: 43, k: 'r' }]);
  p.H(36.4, 8.4, 13, TI, [{ a: 9.2, b: 10.2, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(40.6, 8.4, 13, TI); p.V(10.8, 40.6, 44, TI);
  p.V(13, 34, 44, TI, [{ a: 34.2, b: 36.2, k: 'o' }, { a: 41.6, b: 42.5, k: 'd', h: 's', s: -1 }]);
  p.H(36.4, 13, 46, TI, [{ a: 14, b: 15.2, k: 'bd', h: 's', s: 1 }, { a: 27.3, b: 28.2, k: 'bd', h: 's', s: 1 }]);
  p.V(26, 36.4, 44, TI);
  p.V(29.5, 36.4, 44, TI, [{ a: 39.5, b: 40.4, k: 'bd', h: 's', s: 1 }]);
  p.V(41, 36.4, 44, TI, [{ a: 40.5, b: 41.5, k: 'd', h: 's', s: -1, sec: true }]);
  p.V(41, 34, 36.4, TP, [{ a: 34.15, b: 36.3, k: 'g' }]);
  p.V(22.5, 40.8, 44, TP, [{ a: 40.9, b: 43.9, k: 'g' }]);
  p.H(40.8, 22.5, 26, TP, [{ a: 22.5, b: 24.5, k: 'g' }, { a: 24.5, b: 25.4, k: 'd', h: 's', s: -1, sec: true }]);
  p.V(46, 34, 44, TI, [{ a: 34.6, b: 35.8, k: 'g' }, { a: 40.5, b: 41.5, k: 'd', h: 's', s: -1 }]);
  p.H(38.6, 46, 54, TI, [{ a: 46.4, b: 47.8, k: 'gl' }, { a: 48.2, b: 49.1, k: 'd', h: 's', s: -1, sec: true }, { a: 50.8, b: 52, k: 'd', h: 's', s: -1 }]);
  p.V(49.4, 34, 38.6, TI);
  p.H(34, 41, 54, TI, [{ a: 41.2, b: 43.2, k: 'o' }, { a: 47, b: 47.9, k: 'd', h: 's', s: 1, sec: true }]);
  // bagno di guardie e visitatori, nell'angolo dell'atrio accanto al portone
  p.H(42.3, 51.2, 54, TP, [{ a: 51.5, b: 52.3, k: 'd', h: 's', s: -1 }]); p.V(51.2, 42.3, 44, TP);
  p.V(43.4, 12, 34, TI, [{ a: 16, b: 17, k: 'd', h: 's', s: 1, sec: true }, { a: 24.5, b: 25.4, k: 'bd', h: 's', s: 1 }, { a: 30.5, b: 31.4, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(22, 43.4, 54, TI); p.H(29, 43.4, 54, TI);
  p.V(49, 12, 22, TP, [{ a: 19.3, b: 20.2, k: 'd', h: 's', s: 1 }]);
}
function wallsP1(p) {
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
  p.H(3.8, 10.6, 43.4, TI, [{ a: 11.3, b: 12.2, k: 'd', h: 's', s: -1 }, ...doorsN, { a: 41.3, b: 43.1, k: 'gl' }]);
  cellWalls(p);
  p.V(10.6, 0, 5.6, TI, [{ a: 4.3, b: 5.2, k: 'd', h: 's', s: -1 }]); p.H(5.6, 0, 10.6, TI);
  p.V(5, 5.6, 12, TI, [{ a: 6.3, b: 7.3, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(8, 5, 10.6, TI, [{ a: 6, b: 6.9, k: 'd', h: 's', s: 1 }]); p.V(10.6, 8, 12, TI);
  p.V(43.4, 3.8, 5.6, TI, [{ a: 4.4, b: 5.3, k: 'd', h: 's', s: 1, sec: true }]); p.H(5.6, 43.4, 54, TI);
  p.V(49, 5.6, 12, TI, [{ a: 6.3, b: 7.3, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(8, 43.4, 49, TI, [{ a: 46.2, b: 47.1, k: 'd', h: 's', s: 1, sec: true }]); p.V(43.4, 8, 12, TI);
  p.H(12, 41, 54, TI, [{ a: 41.3, b: 43.1, k: 'g' }]);
  p.V(43.4, 12, 34, TI, [{ a: 13.6, b: 14.5, k: 'd', h: 's', s: 1, sec: true }, { a: 19, b: 19.9, k: 'd', h: 's', s: 1 }, { a: 25.5, b: 26.4, k: 'd', h: 's', s: 1 }]);
  p.H(16.5, 43.4, 54, TI); p.H(23.5, 43.4, 54, TI);
  p.H(34, 41, 54, TI, [{ a: 41.2, b: 43.2, k: 'o' }]);
  p.H(36.4, 13, 49.4, TI, [{ a: 16, b: 16.9, k: 'd', h: 's', s: 1, sec: true }, { a: 31.6, b: 32.5, k: 'd', h: 's', s: 1 }, { a: 38, b: 38.9, k: 'd', h: 's', s: 1 }, { a: 45, b: 45.9, k: 'd', h: 's', s: 1 }, { a: 48.1, b: 49, k: 'd', h: 's', s: 1 }]);
  p.V(21, 36.4, 44, TI); p.V(30, 36.4, 44, TI, [{ a: 39, b: 39.9, k: 'd', h: 'e', s: -1, sec: true }]); p.V(34.5, 36.4, 44, TI);
  p.V(49.4, 34, 38.6, TI, [{ a: 34.7, b: 35.7, k: 'd', h: 's', s: 1 }]); p.H(38.6, 49.4, 54, TI);
  // area bagni del personale: antibagno con i lavabi, tre gabinetti, un bagno accessibile
  p.V(47.4, 36.4, 44, TI); p.V(49.4, 38.6, 40.3, TP); p.V(50.95, 38.6, 40.3, TP); p.V(52.5, 38.6, 40.3, TP);
  p.H(40.3, 49.4, 54, TP, [{ a: 49.65, b: 50.45, k: 'd', h: 's', s: 1 }, { a: 51.2, b: 52.0, k: 'd', h: 's', s: 1 }, { a: 52.75, b: 53.55, k: 'd', h: 's', s: 1 }]);
  p.H(41.8, 51.6, 54, TP); p.V(51.6, 41.8, 44, TP, [{ a: 42.5, b: 43.5, k: 'd', h: 's', s: -1 }]);
}
function wallsS(p) {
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
  p.V(13, 0, 4.4, TI); p.V(13, 7, 12, TI, [{ a: 8.6, b: 10.4, k: 'w' }]); p.V(13, 4.4, 7, TP, [{ a: 4.5, b: 6.9, k: 'g' }]);
  p.H(4.4, 13, 27, TI, [13, 16.5, 20, 23.5].map(x => ({ a: x + 0.5, b: x + 1.4, k: 'bd', h: 's', s: 1 })));
  for (const x of [16.5, 20, 23.5]) p.V(x, 0, 4.4, TI);
  p.H(7, 13, 27, TI, [{ a: 15, b: 15.9, k: 'd', h: 's', s: 1, sec: true }, { a: 22, b: 22.9, k: 'd', h: 's', s: 1 }]);
  p.V(19, 7, 12, TI);
}

const LEVELS = {
  pt: { code: 'PT', name: 'Piano terra', q: '±0,00', walls: wallsPT },
  p1: { code: 'P1', name: 'Primo piano', q: '+3,50', walls: wallsP1 },
  s: { code: 'S', name: 'Sotterraneo', q: '−3,50', walls: wallsS },
  t: { code: 'T', name: 'Tetti', q: '+3,50 / +7,00', walls: wallsP1 },
};
const sheets = [];
const counters = {};
function sheet(lv, o, draw) {
  const [x0, y0, x1, y1] = o.r;
  const p = new P(x1 - x0, y1 - y0, o.S, { ox: x0, oy: y0, pad: o.pad ?? 0.3, mb: o.mb });
  p.minw = Math.min(p.W, 760);
  LEVELS[lv].walls(p);
  draw(p);
  if (lv !== 't') GIOCO.disegna(lv, p);
  counters[lv] = (counters[lv] || 0) + 1;
  const n = String(counters[lv]).padStart(2, '0');
  sheets.push({ ...o, lv, n, id: `${lv}-${n}`, svg: p.svg(`${o.name}: pianta di dettaglio`), W: p.W });
}

/* ================= PIANO TERRA ================= */
sheet('pt', {
  name: 'Cella doppia', r: [23.5, 0, 27, 5.3], S: 92, meta: '3,50 × 3,80 m · ≈ 13 m² · h 3,20 m',
  where: 'Ala A, lato nord, quarta cella da ovest. Tutte le 32 celle dei due piani sono uguali a questa.',
  real: 'Poco più di 13 m², appena sotto i 14 m² che il parametro ministeriale prevede per due persone: succede in molti istituti reali. Letto a castello, due armadietti, tavolo sotto la finestra e un angolo bagno dietro un muretto, senza porta.',
  hooks: ['Sportello del blindo: da qui si vede la sala comune e si passa un oggetto a chi è fuori.', 'Inferriata della finestra, sul lato esterno nord.', 'Sotto la branda: il nascondiglio, controllato a ogni conta.', 'Scarico dell’angolo bagno: corre nella parete condivisa con la cella accanto.'],
}, p => {
  p.bed(23.75, 0.4, 0.85, 1.95, 't', true);
  p.rect(24.8, 0.28, 1.25, 0.5); p.circ(25.1, 1.1, 0.16); p.circ(25.8, 1.1, 0.16);
  p.rect(23.72, 2.5, 0.45, 0.55); p.rect(23.72, 3.05, 0.45, 0.55);
  p.wc(26.9, 3.0, 90); p.sink(26.9, 2.1, 90);
  p.rect(26.0, 2.5, 0.07, 1.2, 'f heavy'); p.rect(26.55, 0.35, 0.32, 1.1);
  p.lbl(25.25, 4.95, 'SALA COMUNE'); p.lbl(24.3, 2.95, 'ARMADIETTI', { cls: 'sm', anchor: 'start' });
  p.lbl(25.42, 0.6, 'TAVOLO', { cls: 'sm' }); p.lbl(25.75, 3.55, 'MURETTO', { cls: 'sm', anchor: 'end' });
  p.mk(1, 24.75, 3.5); p.mk(2, 26.28, 0.3); p.mk(3, 24.18, 1.4); p.mk(4, 26.55, 1.75);
  p.dimH(23.5, 27, '3,50'); p.dimV(0, 3.8, '3,80');
});

sheet('pt', {
  name: 'Blocco celle e sala comune', r: [10.6, 0, 43.4, 12], S: 27, meta: '28,00 × 12,00 m · 16 celle · sala comune 28,00 × 4,40 m a doppia altezza',
  where: 'Ala A, tutta la lunghezza fra i due cancelli di testata. Sopra la sala comune c’è il vuoto dei ballatoi.',
  real: 'Otto celle per lato affacciate su una sala comune lunga e stretta, con tavoli fissi e la scala aperta che sale ai ballatoi. I due cancelli di testata si comandano dal box agenti: a ovest si va verso mensa e docce, a est verso infermeria, visite e uscita.',
  hooks: ['Box agenti: chiavi delle celle e comando dei due cancelli.', 'Scala aperta verso i ballatoi: chi sale è visibile da tutta la sala.', 'Cancello ovest: si apre a orari fissi per mensa e docce.', 'Sotto la rampa della scala: l’unico punto che la telecamera di testata non copre.'],
}, p => {
  p.zone(23.5, 0, 3.5, 3.8, 'zone-you');
  cellFurn(p);
  for (const cx of [16.6, 20.8, 32.6]) p.table4(cx, 6.0);
  p.rect(18.0, 5.46, 1.4, 1.08); p.lbl(18.7, 6.0, 'CALCIO BALILLA', { cls: 'sm' });
  p.steps(35.6, 5.4, 4, 1.2, 12, 'h');
  p.rect(41.3, 0.35, 1.8, 0.22, 'f heavy'); p.rect(10.9, 0.4, 1.8, 0.4);
  p.cam(13.5, 4.3, 8, 11, 22); p.cam(40.5, 7.8, 188, 11, 22);
  CX.forEach((x, i) => { p.lbl(x + 1.75, 2.75, i === 3 ? 'VOI' : 'C' + (i + 1), i === 3 ? { cls: 'you' } : {}); p.lbl(x + 1.75, 9.6, 'C' + (i + 9)); });
  p.lbl(26.7, 6.15, 'SALA COMUNE'); p.lbl(37.6, 7.3, 'SCALA AI BALLATOI', { cls: 'sm' });
  p.lbl(11.85, 6.6, 'NODO OVEST', { cls: 'sm', rot: -90 }); p.lbl(42.2, 7.6, 'NODO EST', { cls: 'sm', rot: -90 }); p.lbl(42.2, 2.75, 'BOX', { cls: 'sm', rot: -90 });
  p.mk(1, 42.2, 1.3); p.mk(2, 34.7, 6.0); p.mk(3, 13.0, 7.6); p.mk(4, 37.6, 5.05);
  p.dimH(13, 41, '8 celle × 3,50 = 28,00'); p.dimV(0, 3.8, '3,80'); p.dimV(3.8, 8.2, '4,40'); p.dimV(8.2, 12, '3,80');
});

sheet('pt', {
  name: 'Docce, biancheria e scala S1', r: [0, 0, 13, 12], S: 54, meta: 'docce 10,60 × 5,60 m · biancheria 5,60 × 4,00 m · h 3,20 m',
  where: 'Testata ovest dell’Ala A, fra il cancello della sala comune e il cancello verso l’Ala B.',
  real: 'Sei docce aperte lungo la parete, una canalina di scolo a pavimento e una panca per cambiarsi. Nel locale accanto si raccoglie la biancheria sporca, che scende in lavanderia da uno scivolo. La scala S1 è l’unica che tocca tutti e quattro i livelli.',
  hooks: ['Scivolo della biancheria: 80 × 80 cm, arriva in lavanderia due piani sotto.', 'Canalina delle docce: l’unica stanza della testata senza telecamera.', 'Porta blindata della scala S1: sotterraneo, primo piano e tetto.', 'Cancello verso l’Ala B: si apre con quello della sala comune chiuso.'],
}, p => {
  for (let i = 0; i < 6; i++) p.shower(0.4 + i * 0.95, 0.3, 0.9, 0.9);
  p.vent(0.45, 1.5, 5.6, 0.22);
  p.sink(2, 5.5, 180); p.sink(3, 5.5, 180); p.sink(4, 5.5, 180);
  p.rect(7.2, 0.5, 2.8, 0.4); p.rect(8.4, 2.3, 1.7, 0.45);
  p.rect(10.9, 0.4, 1.8, 0.4); p.circ(11.3, 1.5, 0.2); p.rect(12.05, 1.2, 0.5, 0.75, 'f cart');
  stairS1(p);
  p.vent(9.6, 10.9, 0.8, 0.8); p.rect(5.5, 10.4, 0.7, 1.1, 'f cart'); p.rect(7.3, 10.4, 0.7, 1.1, 'f cart'); p.rect(7.4, 8.3, 2.9, 0.45);
  p.cam(12.7, 4.1, 105, 6, 36);
  p.lbl(5.3, 3.5, 'DOCCE'); p.lbl(8.6, 1.25, 'PANCA', { cls: 'sm' }); p.lbl(3.3, 2.1, 'CANALINA DI SCOLO', { cls: 'sm' }); p.lbl(9.25, 3.1, 'ASCIUGAMANI', { cls: 'sm' });
  p.lbl(11.85, 2.9, 'PULIZIE', { cls: 'sm', rot: -90 });
  p.lbl(7.8, 9.75, 'BIANCHERIA'); p.lbl(10.0, 10.7, 'SCIVOLO', { cls: 'sm' });
  p.lbl(7.8, 6.9, 'DISIMPEGNO', { cls: 'sm' }); p.lbl(11.85, 8.2, 'NODO OVEST', { cls: 'sm', rot: -90 });
  p.mk(1, 9.1, 11.3); p.mk(2, 6.55, 1.6); p.mk(3, 5.75, 6.8); p.mk(4, 11.8, 11.25);
  p.dimH(0, 10.6, '10,60'); p.dimH(10.6, 13, '2,40'); p.dimV(0, 5.6, '5,60'); p.dimV(5.6, 12, '6,40');
});

sheet('pt', {
  name: 'Posta, telefoni e spaccio', r: [41, 0, 54, 12], S: 54, meta: 'posta e telefoni 10,60 × 5,60 m · spaccio 5,60 × 4,00 m · h 3,20 m',
  where: 'Testata est dell’Ala A, oltre il cancello comandato dal box agenti. Qui parte la scala S2, riservata agli agenti.',
  real: 'Quattro telefoni a parete, tutti registrati, e un banco dove la posta in arrivo viene aperta e controllata prima della consegna. Lo spaccio vende sigarette, caffè e generi di conforto da dietro un banco con la grata: non si paga in contanti, si scala dal conto del detenuto.',
  hooks: ['Telefoni: ogni chiamata è registrata e ha una durata fissa.', 'Casellario della posta: pacchi e lettere in attesa di controllo.', 'Spaccio: merce utile dietro la grata, e il registro dei conti.', 'Porta della scala S2: sopra c’è la sala controllo.', 'Box agenti: il vetro guarda il nodo, non la sala comune.'],
}, p => {
  p.rect(41.3, 0.35, 1.8, 0.22, 'f heavy'); p.rect(41.3, 1.5, 0.6, 1.2); p.circ(42.35, 2.1, 0.2);
  for (let i = 0; i < 4; i++) { p.rect(53.2, 0.5 + i * 1.15, 0.5, 0.85); p.line([[52.4, 0.42 + i * 1.15], [53.75, 0.42 + i * 1.15]]); }
  p.rect(46, 2.3, 2.2, 0.9); p.circ(47.1, 1.85, 0.22); p.circ(47.1, 3.65, 0.2);
  p.rect(47.5, 0.3, 2.2, 0.4); p.rect(44.0, 1.6, 0.4, 2.0); p.rect(51.6, 4.9, 1.2, 0.45, 'f heavy');
  p.rect(43.8, 9.5, 3.9, 0.5); p.barsAt('h', 9.5, 43.8, 47.7); p.barsAt('h', 9.75, 47.75, 48.85); p.rect(43.8, 11.3, 4.8, 0.45);
  stairS2(p);
  p.cam(53.6, 5.2, 205, 5.5, 40);
  p.lbl(48.6, 5.1, 'POSTA E TELEFONI'); p.lbl(52.0, 2.75, 'TELEFONI', { cls: 'sm', rot: -90 }); p.lbl(48.6, 1.0, 'CASELLARIO POSTA', { cls: 'sm' });
  p.lbl(47.1, 2.85, 'CONTROLLO', { cls: 'sm' }); p.lbl(52.2, 4.7, 'REGISTRATORE', { cls: 'sm' });
  p.lbl(46.2, 10.6, 'SPACCIO'); p.lbl(46.2, 11.1, 'SCAFFALI', { cls: 'sm' });
  p.lbl(42.2, 0.95, 'BOX AGENTI', { cls: 'sm' }); p.lbl(42.2, 8.4, 'NODO EST', { cls: 'sm', rot: -90 }); p.lbl(46.2, 6.9, 'DISIMPEGNO', { cls: 'sm' });
  p.mk(1, 51.5, 0.95); p.mk(2, 50.1, 1.0); p.mk(3, 44.6, 10.5); p.mk(4, 48.3, 6.8); p.mk(5, 41.75, 3.2);
  p.dimH(41, 43.4, '2,40'); p.dimH(43.4, 54, '10,60'); p.dimV(0, 5.6, '5,60'); p.dimV(5.6, 12, '6,40');
});

sheet('pt', {
  name: 'Mensa', r: [0, 12, 13, 22], S: 56, meta: '10,60 × 10,00 m · 24 posti · h 3,20 m con due lucernari',
  where: 'Ala B, primo locale dopo il cancello della testata ovest. Il corridoio a fianco porta anche alla porta del cortile.',
  real: 'Sei tavoli da quattro con sgabelli imbullonati al pavimento, quindi si mangia a turni. Il banco di distribuzione è un’apertura nel muro della cucina. Due lucernari danno luce dall’alto, perché le finestre sul lato esterno sono piccole e alte.',
  hooks: ['Banco di distribuzione: l’unico varco fra mensa e cucina che non sia una porta blindata.', 'Cancello della mensa: chiuso fuori dall’orario dei pasti.', 'Porta sul cortile, in corridoio: aperta solo per l’ora d’aria.', 'Lucernari: dal tetto basso si guarda dentro, e ci si cala.'],
}, p => {
  for (const cx of [3.2, 7.4]) for (const cy of [15, 17.4, 19.8]) p.table4(cx, cy);
  p.line([[2.6, 20.95], [8.4, 20.95]], 'fl dash'); p.rect(9.2, 19.9, 0.8, 1.3, 'f cart'); p.rect(0.4, 12.4, 0.9, 0.9);
  p.rect(3, 16, 2, 3, 'fl dash'); p.rect(7, 16, 2, 3, 'fl dash');
  p.cam(10.2, 12.4, 135, 7, 44);
  p.lbl(5.3, 13.3, 'MENSA · 24 POSTI'); p.lbl(5.5, 21.5, 'BANCO DI DISTRIBUZIONE', { cls: 'sm' });
  p.lbl(5.3, 16.35, 'LUCERNARI', { cls: 'sm' }); p.lbl(0.85, 13.6, 'AGENTE', { cls: 'sm' }); p.lbl(9.6, 19.7, 'VASSOI', { cls: 'sm' });
  p.lbl(11.85, 19, 'CORRIDOIO ALA B', { cls: 'sm', rot: -90 });
  p.mk(1, 8.7, 21.35); p.mk(2, 10.0, 17.4); p.mk(3, 12.3, 15.4); p.mk(4, 5.3, 17.4);
  p.dimH(0, 10.6, '10,60'); p.dimH(10.6, 13, '2,40'); p.dimV(12, 22, '10,00');
});

sheet('pt', {
  name: 'Cucina e dispensa', r: [0, 22, 13, 34], S: 54, meta: 'cucina 10,60 × 8,00 m · dispensa 10,60 × 4,00 m · h 3,20 m',
  where: 'Ala B, fra la mensa e la baia di carico. La dispensa fa da filtro: si entra dalla cucina e si esce in baia.',
  real: 'In cucina lavorano detenuti scelti, sotto sorveglianza. I coltelli stanno in un armadio chiuso con le sagome disegnate, così un pezzo mancante si vede subito. La cappa sopra l’isola di cottura esce sul tetto basso con un camino largo.',
  hooks: ['Cappa: il condotto sale dritto fino al camino sul tetto basso.', 'Armadio dei coltelli a sagome: prendere un attrezzo fa partire il tempo prima del controllo.', 'Cella frigorifera in dispensa: si chiude da fuori.', 'Porta fra dispensa e baia di carico: aperta solo durante lo scarico.'],
}, p => {
  p.rect(3.3, 25, 4.2, 1.2);
  for (const [x, y] of [[3.8, 25.35], [4.55, 25.35], [3.8, 25.85], [4.55, 25.85]]) p.circ(x, y, 0.17, 'fl');
  p.rect(5.2, 25.1, 0.9, 1.0, 'fl'); p.vent(6.3, 25.3, 0.8, 0.6);
  p.rect(3.1, 24.8, 4.6, 1.6, 'fl dash');
  p.rect(0.3, 23, 0.7, 3); p.rect(0.38, 23.2, 0.54, 0.8, 'fl'); p.rect(0.38, 24.2, 0.54, 0.8, 'fl');
  p.rect(0.3, 26.7, 0.8, 1.8); p.rect(9.9, 27.3, 0.4, 1.6, 'f heavy'); p.rect(2, 28.9, 4.6, 0.7); p.rect(8.7, 22.6, 1.5, 0.8, 'f cart');
  p.rect(0.3, 30.4, 0.5, 2.6); p.rect(3.4, 33.2, 3.6, 0.45); p.rect(3.4, 30.4, 3.2, 0.45); p.rect(8.7, 31.6, 1.6, 2.1); p.rect(4.4, 31.5, 1.2, 0.8, 'f cart');
  p.cam(10.3, 22.4, 140, 6, 44);
  p.lbl(5.3, 27.8, 'CUCINA'); p.lbl(5.4, 24.55, 'ISOLA DI COTTURA · CAPPA', { cls: 'sm' });
  p.lbl(1.35, 24.5, 'LAVAGGIO', { cls: 'sm', rot: -90 }); p.lbl(1.45, 27.6, 'FORNO', { cls: 'sm', rot: -90 }); p.lbl(4.3, 29.3, 'PREPARAZIONE', { cls: 'sm' });
  p.lbl(5.5, 23.0, 'verso la mensa', { cls: 'sm' }); p.lbl(9.45, 23.75, 'CARRELLO', { cls: 'sm' });
  p.lbl(2.3, 32.4, 'DISPENSA'); p.lbl(9.5, 31.35, 'FRIGO', { cls: 'sm' }); p.lbl(11.85, 28, 'CORRIDOIO ALA B', { cls: 'sm', rot: -90 });
  p.mk(1, 8.15, 25.6); p.mk(2, 9.35, 28.1); p.mk(3, 9.5, 32.65); p.mk(4, 2.05, 33.25);
  p.dimH(0, 10.6, '10,60'); p.dimH(10.6, 13, '2,40'); p.dimV(22, 30, '8,00'); p.dimV(30, 34, '4,00');
});

sheet('pt', {
  name: 'Baia di carico', r: [0, 34, 13, 44], S: 56, mb: 66, meta: 'baia 8,40 × 10,00 m · serranda 4,00 m · h 4,50 m con lucernario',
  where: 'Angolo sud-ovest. Accanto ci sono la scala di servizio S4, il montacarichi e il locale del quadro elettrico.',
  real: 'L’unico accesso carrabile dell’istituto: il furgone entra in retromarcia, la serranda si richiude e solo allora si apre il cancello interno. Le merci scendono in sotterraneo con il montacarichi, i viveri passano in dispensa da una porta blindata.',
  hooks: ['Serranda sulla strada: si comanda dalla portineria, non da qui.', 'Furgone: viene ispezionato prima di ripartire, sopra e sotto.', 'Montacarichi: scende a lavanderia e deposito.', 'Lucernario: tre metri sopra il tetto del furgone.', 'Quadro elettrico: la porta è dal lato dell’officina.'],
}, p => {
  p.rect(3, 37.5, 3, 4, 'sky');
  p.rect(3.0, 37, 2.4, 6.4, 'fl dash'); p.rect(3.1, 41.9, 2.2, 1.4, 'fl dash');
  p.rect(0.5, 37.5, 1, 1); p.rect(0.5, 38.8, 1, 1); p.rect(0.5, 40.4, 1.0, 0.6, 'f cart');
  p.rect(6.4, 36.7, 1.6, 0.5); p.circ(7.2, 37.55, 0.2);
  stairS4(p); p.rect(11.05, 41.0, 0.3, 2.6, 'f heavy');
  p.cam(8.0, 34.5, 118, 6, 44);
  p.lbl(5.2, 36.1, 'BAIA DI CARICO'); p.lbl(4.2, 40.0, 'FURGONE', { cls: 'sm' }); p.lbl(4.5, 37.85, 'LUCERNARIO', { cls: 'sm' });
  p.lbl(1.8, 38.6, 'PALLET', { cls: 'sm', rot: -90 }); p.lbl(7.2, 36.5, 'BOLLE', { cls: 'sm' });
  p.lbl(10.9, 35.3, 'verso l’Ala D', { cls: 'sm' }); p.lbl(4.2, 44.7, 'SERRANDA SULLA STRADA', { cls: 'sm' });
  p.mk(1, 6.9, 43.25); p.mk(2, 6.1, 39.6); p.mk(3, 7.7, 42.2); p.mk(4, 3.6, 38.5); p.mk(5, 12.0, 43.3);
  p.dimH(0, 8.4, '8,40'); p.dimH(8.4, 13, '4,60'); p.dimV(34, 44, '10,00');
});

sheet('pt', {
  name: 'Officina', r: [13, 34, 26, 44], S: 56, meta: '13,00 × 7,60 m · gabbia attrezzi 3,50 × 3,20 m · h 3,20 m',
  where: 'Ala D, primo locale dopo l’angolo della baia di carico. Le finestre danno sulla strada.',
  real: 'Laboratorio di falegnameria e piccola carpenteria seguito da un capo d’arte. Ogni attrezzo esce dalla gabbia contro firma e torna sul pannello a sagome prima che qualcuno lasci la stanza: è il locale con più oggetti utili e più conteggi.',
  hooks: ['Gabbia degli attrezzi: sul pannello a sagome dodici attrezzi e il piede di porco. Una sagoma vuota dice che cosa manca.', 'Macchine utensili: fabbricare una chiave, coperti dal rumore.', 'Porta del quadro elettrico: togliere corrente fa uscire il capo d’arte.', 'Finestre sulla strada: inferriate, ma è l’unico lato senza cortile in mezzo.', 'Inferriate sul corridoio, dal lato della gabbia: chi passa vede dentro, ma non fino al pannello degli attrezzi.', 'Angolo del tecnico: sta qui dalle 7 alle 17, e scende dalla scala S4 quando lo chiamano.'],
}, p => {
  // banchi con la morsa (il quadratino) e lo sgabello; sopra ogni banco la sua plafoniera
  for (const cx of [16.125, 17.875, 19.625, 21.375]) {
    p.rect(cx - 0.8, 42.83, 1.6, 0.93); p.rect(cx + 0.33, 42.83, 0.24, 0.13, 'f heavy'); p.circ(cx, 42.625, 0.17);
    p.rect(cx - 0.7, 42.9, 1.4, 0.3, 'fl dash');
  }
  // macchine contro il muro nord (mola, sega a nastro, trapano a colonna), cestino, cassone dei pezzi finiti
  p.machine(15.89, 36.55, 0.47, 0.4); p.machine(16.75, 36.55, 0.79, 0.79); p.machine(18.125, 36.55, 0.5, 0.74);
  p.circ(19.3, 36.73, 0.18, 'fl'); p.rect(19.915, 36.55, 0.92, 0.66);
  // materiali: scaffale e rastrelliera; carrello del tecnico; estintore accanto alla porta del quadro elettrico
  p.rect(13.13, 37.9, 0.43, 1.21); p.rect(13.13, 39.5, 0.5, 1.0); p.rect(13.25, 43.2, 1.18, 0.56, 'f cart');
  p.rect(13.1, 41.05, 0.25, 0.2, 'f heavy');
  // gabbia: scrivania e sedia del capo d'arte, pannello a sagome sul muro sud
  p.rect(22.6, 40.945, 0.72, 1.41); p.circ(23.625, 41.625, 0.2);
  p.rect(22.79, 43.66, 2.84, 0.14, 'f heavy');
  // passaggio libero (almeno 1,20 m) fra le macchine e i banchi
  p.rect(14.4, 38.6, 8.0, 1.7, 'fl dash');
  p.lbl(18.4, 39.4, 'OFFICINA · 4 BANCHI'); p.lbl(18.4, 39.95, 'PASSAGGIO LIBERO · 1,70 m', { cls: 'sm' });
  p.lbl(17.2, 37.75, 'MACCHINE UTENSILI', { cls: 'sm' }); p.lbl(20.4, 37.6, 'FINITI', { cls: 'sm' });
  p.lbl(18.75, 42.2, 'BANCHI', { cls: 'sm' }); p.lbl(23.3, 40.55, 'CAPO D’ARTE', { cls: 'sm' });
  p.lbl(24.6, 42.4, 'GABBIA ATTREZZI', { cls: 'sm' }); p.lbl(24.2, 43.45, 'PANNELLO SAGOME', { cls: 'sm' });
  p.lbl(13.95, 39.4, 'MATERIALI', { cls: 'sm', rot: -90 }); p.lbl(13.85, 43.0, 'TECNICO', { cls: 'sm' }); p.lbl(19.5, 35.3, 'CORRIDOIO ALA D', { cls: 'sm' });
  p.mk(1, 25.2, 42.0); p.mk(2, 18.4, 37.9); p.mk(3, 13.75, 42.05); p.mk(4, 20.5, 43.55); p.mk(5, 22.1, 37.05); p.mk(6, 14.75, 43.0);
  p.dimH(13, 26, '13,00'); p.dimV(34, 36.4, '2,40'); p.dimV(36.4, 44, '7,60');
});

sheet('pt', {
  name: 'Sala visite e perquisizione', r: [26, 34, 41, 44], S: 50, meta: 'sala 11,50 × 7,60 m · 6 tavoli · perquisizione 3,50 × 7,60 m',
  where: 'Ala D, ultimo locale prima del cancello che separa la zona d’ingresso. I visitatori entrano dal lato opposto.',
  real: 'Dal 2000 il regolamento italiano prevede tavoli senza vetro divisorio, con il solo controllo visivo dell’agente. Il detenuto (sgabello pieno) entra e esce dalla stanza di perquisizione; i familiari arrivano dal controllo visitatori e non vedono mai il corridoio.',
  hooks: ['Tavoli: il punto in cui un complice esterno può passare un oggetto.', 'Perquisizione: quello che si porta via va nascosto prima di questa stanza.', 'Porta dei visitatori: l’unica dell’istituto pensata per far uscire dei civili.', 'Cancello dell’Ala D: oltre c’è la portineria.'],
}, p => {
  p.rect(26.3, 41.5, 0.45, 2.0); p.rect(28.3, 42.7, 0.9, 0.6);
  for (const cx of [32.2, 35.2, 38.2]) for (const cy of [38.7, 41.7]) {
    p.rect(cx - 0.6, cy - 0.35, 1.2, 0.7); p.circ(cx, cy - 0.65, 0.17, 'f seat-d'); p.circ(cx - 0.35, cy + 0.65, 0.17); p.circ(cx + 0.35, cy + 0.65, 0.17);
  }
  p.rect(30, 42.9, 1.4, 0.6); p.circ(30.7, 42.5, 0.2);
  p.rect(39.1, 36.6, 0.75, 0.6); p.rect(39.95, 36.6, 0.75, 0.6);
  p.rect(29.8, 36.7, 1.5, 1.1, 'fl dash');
  p.cam(40.6, 43.6, 215, 8, 50); p.cam(40.6, 34.4, 172, 12, 12);
  p.lbl(35.4, 37.3, 'SALA VISITE · 6 TAVOLI'); p.lbl(30.55, 37.35, 'BAMBINI', { cls: 'sm' }); p.lbl(31.55, 43.3, 'AGENTE', { cls: 'sm', anchor: 'start' });
  p.lbl(28.5, 39.5, 'PERQUISIZIONE', { cls: 'sm', rot: -90 }); p.lbl(39.9, 37.55, 'DISTRIBUTORI', { cls: 'sm' });
  p.lbl(31, 35.3, 'CORRIDOIO ALA D', { cls: 'sm' });
  p.mk(1, 33.7, 40.2); p.mk(2, 27.2, 39.2); p.mk(3, 40.35, 39.8); p.mk(4, 40.3, 35.6);
  p.dimH(26, 29.5, '3,50'); p.dimH(29.5, 41, '11,50'); p.dimV(34, 36.4, '2,40'); p.dimV(36.4, 44, '7,60');
});

sheet('pt', {
  name: 'Ingresso e portineria', r: [41, 34, 54, 44], S: 56, mb: 66, meta: 'atrio 8,00 × 5,40 m · portineria 3,40 × 4,60 m · controllo 5,00 × 7,60 m · bagno 2,80 × 1,70 m',
  where: 'Angolo sud-est. È l’unico punto in cui l’interno dell’istituto tocca la strada a piedi.',
  real: 'Dall’atrio si prendono tre strade: i visitatori passano dal metal detector verso la sala visite, il personale sale agli uffici dalla scala S3, i detenuti in arrivo o in uscita attraversano la portineria. Chi sta al vetro apre una porta alla volta. Nell’angolo dell’atrio, accanto al portone, c’è l’unico bagno della zona d’ingresso: lo usano i visitatori e gli agenti di portineria.',
  hooks: ['Portone sulla strada: l’ultima porta.', 'Vetro della portineria: pulsanti dell’atrio e della serranda della baia.', 'Botola del cunicolo impianti, sotto il pavimento della portineria.', 'Metal detector e armadietti dei visitatori: giacche, borse, documenti.', 'Scala S3: sale agli uffici senza passare da un cancello.', 'Bagno di guardie e visitatori: quando il portiere è lì dentro, al vetro non c’è nessuno.', 'Inferriata della portineria: da qui il portiere parla con chi arriva dal corridoio dell’Ala C. Sul vetro, il cartello con l’orario della sua pausa.'],
}, p => {
  p.rect(42.8, 39.0, 0.12, 0.6, 'f heavy'); p.rect(43.8, 39.0, 0.12, 0.6, 'f heavy'); p.line([[42.92, 39.3], [43.8, 39.3]], 'fl dash');
  p.rect(44.7, 38.3, 0.7, 1.9); p.rect(41.4, 42.9, 2.6, 0.5); p.rect(41.35, 36.9, 0.4, 1.5);
  p.rect(46.3, 37.5, 1.6, 0.6); p.circ(47.1, 37.0, 0.2); p.vent(48.3, 34.55, 0.8, 0.9); p.rect(49.05, 36.6, 0.22, 1.5, 'f heavy');
  stairS3(p);
  p.rect(46.4, 42.0, 0.45, 1.6); p.rect(53.55, 39.9, 0.15, 1.6, 'f heavy');
  p.wc(53.75, 43.45, 90); p.sink(52.95, 42.4, 0);
  p.cam(53.6, 39.0, 132, 5.5, 50);
  p.lbl(43.5, 37.4, 'CONTROLLO'); p.lbl(43.5, 37.85, 'VISITATORI'); p.lbl(43.35, 40.05, 'METAL DET.', { cls: 'sm' }); p.lbl(45.75, 39.3, 'RAGGI X', { cls: 'sm', rot: -90 });
  p.lbl(42.7, 42.7, 'ARMADIETTI', { cls: 'sm' });
  p.lbl(47.7, 36.3, 'PORTINERIA'); p.lbl(48.7, 35.75, 'BOTOLA', { cls: 'sm' });
  p.lbl(50, 40.5, 'ATRIO D’INGRESSO'); p.lbl(50, 44.7, 'STRADA'); p.lbl(52.1, 43.45, 'BAGNO', { cls: 'sm' });
  p.lbl(43.3, 35.3, 'dalle Ali C e D', { cls: 'sm' }); p.lbl(45.2, 36.05, 'INFERRIATA', { cls: 'sm' });
  p.mk(1, 50, 42.9); p.mk(2, 47.1, 39.3); p.mk(3, 47.5, 35.0); p.mk(4, 42.2, 40.6); p.mk(5, 52.7, 39.3); p.mk(6, 51.9, 41.6); p.mk(7, 45.45, 34.55);
  p.dimH(41, 46, '5,00'); p.dimH(46, 49.4, '3,40'); p.dimH(49.4, 54, '4,60'); p.dimV(34, 38.6, '4,60'); p.dimV(38.6, 44, '5,40');
});

sheet('pt', {
  name: 'Matricola e casellario', r: [41, 29, 54, 34], S: 56, meta: '10,60 × 5,00 m · h 3,20 m',
  where: 'Ala C, ultimo locale prima dell’angolo dell’ingresso. Una porta blindata la collega alla portineria.',
  real: 'L’ufficio dove si registra chi entra e chi esce: foto, impronte, fascicolo. Gli effetti personali finiscono nel casellario, in sacchi numerati; soldi e oggetti di valore in una cassetta a parte. Alla scarcerazione tutto viene restituito da qui.',
  hooks: ['Casellario: gli abiti civili e i documenti dei quattro giocatori, in sacchi numerati.', 'Cassetta dei valori: orologi, telefoni, chiavi di casa.', 'Porta verso la portineria: la via ordinaria di chi viene scarcerato.'],
}, p => {
  p.rect(44.6, 32.3, 2.8, 0.6); p.circ(46, 31.85, 0.2);
  for (const y of [29.5, 30.7, 31.9]) p.rect(49.2, y, 4.4, 0.45);
  p.rect(49.2, 33.1, 0.9, 0.6, 'f heavy');
  p.rect(45.4, 29.25, 1.3, 0.12, 'f heavy'); p.circ(46.05, 30.3, 0.15);
  p.lbl(46.9, 31.2, 'MATRICOLA'); p.lbl(52.3, 33.5, 'CASELLARIO', { cls: 'sm' }); p.lbl(47.4, 29.75, 'FOTO', { cls: 'sm' }); p.lbl(46, 33.25, 'SPORTELLO', { cls: 'sm' });
  p.lbl(42.2, 31.5, 'CORR.', { cls: 'sm' });
  p.mk(1, 48.6, 30.2); p.mk(2, 50.6, 33.4); p.mk(3, 48.3, 33.2);
  p.dimH(41, 43.4, '2,40'); p.dimH(43.4, 54, '10,60'); p.dimV(29, 34, '5,00');
});

sheet('pt', {
  name: 'Biblioteca', r: [41, 22, 54, 29], S: 56, meta: '10,60 × 7,00 m · h 3,20 m',
  where: 'Ala C, fra l’infermeria e la matricola. Ha la porta a sbarre sul corridoio, come un’aula.',
  real: 'Qualche scaffale di libri donati, due tavoli e il banco del prestito, tenuto da un detenuto bibliotecario. Chi non può venire qui riceve i libri in cella: il carrello fa il giro delle sezioni una volta alla settimana.',
  hooks: ['Scaffali: un libro scavato è il nascondiglio più vecchio del mondo.', 'Carrello dei libri: gira per le celle, anche in isolamento.', 'Finestra sul lato est, verso l’esterno.'],
}, p => {
  for (let i = 0; i < 4; i++) p.rect(49 + i * 1.25, 22.6, 0.4, 3.2);
  p.table4(46, 27.2, 2.2, 0.9); p.table4(51, 27.4, 2.2, 0.9);
  p.rect(44.4, 22.5, 1.8, 0.7); p.circ(45.3, 23.6, 0.2); p.rect(47.2, 22.6, 0.5, 1.0, 'f cart'); p.rect(43.7, 26.4, 0.3, 2.0);
  p.cam(53.6, 28.6, 215, 6, 44);
  p.lbl(46.4, 25.2, 'BIBLIOTECA'); p.lbl(45.3, 22.95, 'PRESTITO', { cls: 'sm' }); p.lbl(51.1, 26.25, 'SCAFFALI', { cls: 'sm' });
  p.lbl(42.2, 25.5, 'CORR.', { cls: 'sm' });
  p.mk(1, 48.45, 24.9); p.mk(2, 46.75, 23.1); p.mk(3, 53.3, 26.9);
  p.dimH(41, 43.4, '2,40'); p.dimH(43.4, 54, '10,60'); p.dimV(22, 29, '7,00');
});

sheet('pt', {
  name: 'Infermeria', r: [41, 12, 54, 22], S: 56, meta: 'ambulatorio 5,60 × 10,00 m · degenza 5,00 × 10,00 m · h 3,20 m',
  where: 'Ala C, primo locale dopo il cancello della testata est. Il corridoio ha le finestre sul cortile.',
  real: 'Ambulatorio e una piccola degenza a due letti, raggiungibile solo passando davanti al medico. I farmaci controllati stanno in un armadio blindato. I detenuti aspettano su una panca in corridoio e vengono chiamati uno alla volta.',
  hooks: ['Armadio blindato dei farmaci: il sonnifero per il caffè della guardia.', 'Scrivania del medico: camice, badge e cartelle con i turni.', 'Degenza: fingersi malati fa dormire qui un giocatore, fuori dal blocco celle.', 'Finestra della degenza, sul lato esterno.', 'Carrello dei farmaci da banco: cerotti, aspirine, lassativi.', 'Inferriate sul corridoio dell’Ala C, una davanti al lettino: chi passa vede se il paziente è in piedi.'],
}, p => {
  p.bed(44.2, 12.5, 0.7, 1.9, 't'); p.rect(46.2, 13.3, 1.6, 0.7); p.circ(47, 12.8, 0.2); p.circ(47, 14.5, 0.2);
  p.rect(44.0, 21.0, 1.8, 0.5, 'f heavy'); p.sink(47.0, 21.8, 180); p.rect(47.9, 20.7, 0.5, 0.75, 'f cart'); p.rect(44.1, 18.3, 0.5, 0.5);
  p.rect(41.3, 13.2, 0.4, 2.2);
  p.bed(50, 12.6, 0.9, 2.0, 't'); p.bed(52.2, 12.6, 0.9, 2.0, 't'); p.rect(51.05, 12.5, 0.45, 0.45); p.rect(53.25, 12.5, 0.45, 0.45); p.rect(50.3, 20.6, 1.4, 0.8);
  p.cam(43.1, 12.4, 100, 7, 30);
  p.lbl(46.3, 17.3, 'AMBULATORIO'); p.lbl(51.5, 17.3, 'DEGENZA · 2 LETTI'); p.lbl(44.55, 15.0, 'LETTINO', { cls: 'sm' });
  p.lbl(42.3, 19, 'CORRIDOIO ALA C', { cls: 'sm', rot: -90 }); p.lbl(42.05, 14.3, 'ATTESA', { cls: 'sm', rot: -90 });
  p.mk(1, 44.9, 20.4); p.mk(2, 48.3, 13.65); p.mk(3, 51.55, 14.1); p.mk(4, 53.3, 18.75); p.mk(5, 48.85, 20.6); p.mk(6, 43.95, 15.8);
  p.dimH(41, 43.4, '2,40'); p.dimH(43.4, 49, '5,60'); p.dimH(49, 54, '5,00'); p.dimV(12, 22, '10,00');
});

sheet('pt', {
  name: 'Cortile passeggi', r: [13, 12, 41, 34], S: 30, pad: 0.4, meta: '28,00 × 22,00 m · a cielo aperto sotto una rete a +7,00',
  where: 'Al centro dell’edificio. Tre lati salgono a 7 m; il lato ovest è il tetto basso dell’Ala B, a 3,50 m.',
  real: 'Il “passeggio”: un campo da basket con due canestri, panche lungo il muro nord e ai bordi del campo, una tettoia, una fontanella e, nell’angolo sud-est, due panche piane con il bilanciere e un telaio con tre sbarre per le trazioni. Ci si arriva solo dal corridoio dell’Ala B e solo nell’ora d’aria. Le finestre delle celle sud e dei corridoi guardano tutte qui dentro.',
  hooks: ['Tombino: scarica nel cunicolo impianti che passa sotto l’Ala D.', 'Porta dei detenuti, dal corridoio dell’Ala B: nell’ora d’aria resta aperta, tenuta da un fermaporta.', 'Porta degli agenti, dal corridoio dell’Ala C: sempre chiusa a chiave.', 'Finestre delle celle sud: da lì si vede tutto il cortile, e si è visti.', 'Lato ovest: il muro è alto solo 3,50 m, sopra c’è il tetto basso.', 'Angolo degli attrezzi: sempre affollato, e il clangore dei pesi copre una conversazione a bassa voce.'],
}, p => {
  CORTILE.disegna(p);
  p.rect(14, 28.6, 6, 4.4, 'fl dash');
  p.vent(26.55, 30.2, 0.9, 0.9); p.sink(34, 33.8, 180);
  p.cam(40.4, 33.4, 218, 15, 36); p.cam(13.6, 12.6, 42, 10, 40);
  p.rect(13.85, 13.67, 0.34, 0.16, 'f heavy'); p.lbl(15.5, 14.45, 'FERMAPORTA', { cls: 'sm' });
  p.lbl(27, 15.2, 'CORTILE PASSEGGI'); p.lbl(27, 26.0, 'CAMPO DA BASKET', { cls: 'sm' }); p.lbl(17, 30.6, 'TETTOIA', { cls: 'sm' });
  p.lbl(20.75, 23.0, 'CANESTRO', { cls: 'sm' }); p.lbl(33.25, 23.0, 'CANESTRO', { cls: 'sm' });
  p.lbl(27, 31.9, 'TOMBINO', { cls: 'sm' }); p.lbl(37.6, 30.6, 'PANCHE PIANE', { cls: 'sm' }); p.lbl(37.75, 33.45, 'SBARRE PER TRAZIONI', { cls: 'sm' });
  p.lbl(34, 32.9, 'FONTANELLA', { cls: 'sm', anchor: 'end' });
  p.lbl(27, 13.0, 'FINESTRE DELLE CELLE SUD', { cls: 'sm' }); p.lbl(14.0, 22, 'LATO BASSO · 3,50 m', { cls: 'sm', rot: -90 });
  p.mk(1, 28.4, 30.65); p.mk(2, 15.0, 15.4); p.mk(3, 40.2, 30.6); p.mk(4, 34.3, 13.7); p.mk(5, 14.2, 26.6); p.mk(6, 37.6, 27.35);
  p.dimH(13, 41, '28,00'); p.dimV(12, 34, '22,00');
});

/* ================= PRIMO PIANO ================= */
sheet('p1', {
  name: 'Ballatoi del blocco celle', r: [10.6, 0, 43.4, 12], S: 27, meta: '28,00 × 12,00 m · 16 celle · ballatoi larghi 1,20 m',
  where: 'Ala A, sopra la sala comune. Dal nodo ovest si esce sul tetto basso, dal nodo est si entra nella zona degli agenti.',
  real: 'Due passerelle larghe poco più di un metro corrono davanti alle celle, con la ringhiera sul vuoto della sala comune. Un ponte a metà e i due pianerottoli di testata le collegano. La scala aperta arriva sul lato est, sotto il vetro della sala controllo.',
  hooks: ['Ponte centrale: il punto più esposto del blocco, visibile da ogni cella.', 'Ringhiera: tre metri e mezzo fino al pavimento della sala comune.', 'Cancello est: oltre il vetro c’è la sala controllo.', 'Porta di manutenzione sul tetto basso, in fondo al nodo ovest.'],
}, p => {
  cellFurn(p);
  p.steps(35.6, 5.4, 4, 1.2, 12, 'h');
  p.rect(10.9, 0.4, 1.8, 0.4);
  p.cam(40.5, 4.2, 172, 11, 22); p.cam(13.5, 7.8, -8, 11, 22);
  CX.forEach((x, i) => { p.lbl(x + 1.75, 2.75, 'C' + (i + 17)); p.lbl(x + 1.75, 9.6, 'C' + (i + 25)); });
  p.lbl(19.2, 6.15, 'VUOTO', { cls: 'sm' }); p.lbl(30.3, 6.15, 'VUOTO', { cls: 'sm' }); p.lbl(24.6, 6.15, 'PONTE', { cls: 'sm', rot: -90 });
  p.lbl(42.2, 7.6, 'NODO EST', { cls: 'sm', rot: -90 }); p.lbl(11.85, 6.6, 'NODO OVEST', { cls: 'sm', rot: -90 });
  p.lbl(42.2, 2.2, 'SALA CONTROLLO', { cls: 'sm', rot: -90 });
  p.mk(1, 24.6, 4.6); p.mk(2, 19, 7.0); p.mk(3, 40.3, 7.6); p.mk(4, 11.8, 10.7);
  p.dimH(13, 41, '8 celle × 3,50 = 28,00'); p.dimV(0, 3.8, '3,80'); p.dimV(3.8, 8.2, '4,40'); p.dimV(8.2, 12, '3,80');
});

sheet('p1', {
  name: 'Sala controllo e monitor TVCC', r: [41, 0, 54, 12], S: 54, meta: 'sala controllo 13,00 × 5,60 m (a L) · monitor 5,60 × 4,00 m',
  where: 'Testata est dell’Ala A, sopra posta e spaccio. Ci si arriva solo dalla scala S2 o dal cancello dei ballatoi.',
  real: 'Da qui si aprono tutti i cancelli dell’istituto, uno alla volta. La console guarda la bussola del piano attraverso un vetro blindato; le chiavi dei reparti stanno in una bacheca numerata. Nella stanza accanto un agente segue le telecamere e il registratore.',
  hooks: ['Pulsantiera dei cancelli: un giocatore qui apre la strada agli altri tre.', 'Bacheca delle chiavi numerate, una per reparto.', 'Rack della videosorveglianza: spegnere o mettere in loop una telecamera alla volta.', 'Vetro sulla bussola: chi aspetta al cancello è sempre in vista.'],
}, p => {
  p.rect(41.4, 2.9, 1.7, 0.6); p.circ(42.2, 2.4, 0.2);
  p.rect(45, 1.2, 5, 0.9); for (const x of [45.6, 47.5, 49.4]) p.rect(x - 0.3, 1.3, 0.6, 0.3, 'f heavy');
  p.circ(46.5, 2.6, 0.22); p.circ(48.5, 2.6, 0.22);
  p.rect(53.3, 1, 0.3, 2.6, 'f heavy'); p.rect(51.8, 0.3, 1.2, 0.45); p.rect(50.4, 4.7, 1.8, 0.6);
  p.rect(43.8, 11.45, 4.8, 0.3, 'f heavy'); p.rect(44.4, 9.6, 3.4, 0.7); p.circ(45.4, 9.2, 0.2); p.rect(48.25, 8.3, 0.6, 1.1, 'f heavy');
  stairS2(p);
  p.lbl(47.3, 4.9, 'SALA CONTROLLO'); p.lbl(47.5, 3.35, 'PULSANTIERA CANCELLI', { cls: 'sm' }); p.lbl(52.95, 2.3, 'CHIAVI', { cls: 'sm', rot: -90 });
  p.lbl(52.4, 1.05, 'RADIO', { cls: 'sm' }); p.lbl(46.2, 10.95, 'MONITOR TVCC'); p.lbl(46.2, 6.9, 'DISIMPEGNO', { cls: 'sm' });
  p.lbl(42.2, 8.6, 'BUSSOLA DEL PIANO', { cls: 'sm', rot: -90 });
  p.mk(1, 50.6, 2.75); p.mk(2, 52.6, 4.0); p.mk(3, 48.55, 10.0); p.mk(4, 41.75, 4.5);
  p.dimH(41, 43.4, '2,40'); p.dimH(43.4, 54, '10,60'); p.dimV(0, 5.6, '5,60'); p.dimV(5.6, 12, '6,40');
});

sheet('p1', {
  name: 'Armeria', r: [41, 12, 54, 16.5], S: 56, meta: '10,60 × 4,50 m · senza finestre · h 3,20 m',
  where: 'Ala C, primo locale dopo il cancello della sala controllo.',
  real: 'Negli istituti italiani gli agenti lavorano disarmati dentro le sezioni: le armi restano qui, chiuse, e si ritirano solo per le scorte e la vigilanza esterna, con firma sul registro. Una grata con sportello separa l’ingresso dalle rastrelliere.',
  hooks: ['Porta blindata: due chiavi, tenute da due persone diverse.', 'Rastrelliere: più utili come diversivo che come obiettivo.', 'Registro delle armi: dice chi è fuori in scorta, e fino a che ora.', 'Telecamera del corridoio: guarda le porte dell’armeria e dello spogliatoio, non arriva alla sala ristoro.'],
}, p => {
  p.rect(45.5, 12.4, 8, 0.4, 'f heavy'); p.rect(45.5, 15.7, 8, 0.4, 'f heavy');
  p.barsAt('v', 44.9, 12.25, 16.3); p.rect(44.7, 13.4, 0.45, 1.3);
  p.rect(48.6, 13.7, 2.2, 0.9); p.rect(52.9, 13.4, 0.7, 1.4, 'f heavy');
  p.cam(42.2, 12.5, 90, 9, 14);
  p.lbl(47.0, 14.3, 'ARMERIA'); p.lbl(49.5, 13.2, 'RASTRELLIERE', { cls: 'sm' }); p.lbl(52.6, 14.1, 'MUNIZIONI', { cls: 'sm', rot: -90 });
  p.lbl(45.5, 15.2, 'GRATA', { cls: 'sm' }); p.lbl(42.2, 14.3, 'CORR.', { cls: 'sm' });
  p.mk(1, 44.0, 15.5); p.mk(2, 51.7, 15.15); p.mk(3, 49.7, 14.15); p.mk(4, 41.75, 13.3);
  p.dimH(41, 43.4, '2,40'); p.dimH(43.4, 54, '10,60'); p.dimV(12, 16.5, '4,50');
});

sheet('p1', {
  name: 'Spogliatoio agenti', r: [41, 16.5, 54, 23.5], S: 56, meta: '10,60 × 7,00 m · h 3,20 m',
  where: 'Ala C, fra l’armeria e la sala ristoro.',
  real: 'Due file di armadietti con una panca in mezzo, docce e un bagno. Gli agenti arrivano in borghese e si cambiano qui a inizio turno: per mezz’ora, tre volte al giorno, la stanza è piena; per il resto del tempo è vuota.',
  hooks: ['Armadietti: divise, cinturoni, badge. Lucchetti da poco.', 'Cesta delle divise sporche: nessuno le conta.', 'Finestra sul lato esterno est.'],
}, p => {
  p.rect(46, 17.1, 6, 0.45); p.rect(46, 18.1, 6, 0.3); p.rect(46, 18.95, 6, 0.45);
  for (let x = 46.6; x < 52; x += 0.6) { p.line([[x, 17.1], [x, 17.55]]); p.line([[x, 18.95], [x, 19.4]]); }
  p.shower(51.9, 22.4, 0.9, 0.9); p.shower(52.85, 22.4, 0.9, 0.9); p.wc(53.8, 21.2, 90);
  p.rect(51.6, 20.5, 0.08, 2.9, 'f heavy'); p.sink(49.5, 23.4, 180); p.sink(50.5, 23.4, 180);
  p.rect(44.0, 21.6, 1.5, 1.3, 'f cart'); p.cam(42.2, 12.5, 90, 9, 14);
  p.lbl(48.4, 20.5, 'SPOGLIATOIO AGENTI'); p.lbl(53.0, 17.5, 'ARMADIETTI', { cls: 'sm' }); p.lbl(49, 18.75, 'PANCA', { cls: 'sm' });
  p.lbl(52.8, 22.15, 'DOCCE', { cls: 'sm' }); p.lbl(44.75, 21.4, 'DIVISE SPORCHE', { cls: 'sm' }); p.lbl(42.2, 20, 'CORR.', { cls: 'sm' });
  p.mk(1, 45.4, 18.25); p.mk(2, 46.1, 22.3); p.mk(3, 53.3, 19.75);
  p.dimH(41, 43.4, '2,40'); p.dimH(43.4, 54, '10,60'); p.dimV(16.5, 23.5, '7,00');
});

sheet('p1', {
  name: 'Sala ristoro degli agenti', r: [41, 23.5, 54, 34], S: 54, meta: '10,60 × 10,50 m · zona pranzo e zona relax · h 3,20 m',
  where: 'Ala C, ultimo locale prima dell’angolo con gli uffici dell’Ala D. Occupa anche lo spazio del vecchio ufficio del comandante.',
  real: 'La pausa degli agenti, in una stanza sola. A nord si mangia: il cucinotto con la macchina del caffè, il frigorifero dove ognuno lascia il pranzo portato da casa, due fornetti a microonde e un tavolo da otto. A sud ci si riposa: divani, televisore, biliardino. Accanto alla porta, la bacheca con i turni della settimana e i distributori.',
  hooks: ['Bacheca dei turni: chi è in servizio, dove, e a che ora cambia.', 'Cucinotto: la caffettiera degli agenti.', 'Frigorifero: i pranzi al sacco degli agenti, uno per contenitore. Spesso c’è roba scaduta.', 'Divani e televisore: chi guarda la partita dà le spalle alla porta.', 'Microonde: all’ora di pranzo c’è la fila, e nessuno guarda il corridoio.', 'Porta a vetri e due inferriate sul corridoio: chi passa vede dentro; da quella in fondo il frigorifero si vede poco.'],
}, p => {
  p.rect(46.4, 26.0, 4.4, 1.2); for (const x of [47, 48.1, 49.2, 50.3]) { p.circ(x, 25.65, 0.18); p.circ(x, 27.55, 0.18); }
  p.rect(47.4, 23.7, 5.2, 0.6); p.circ(48.2, 24.0, 0.15, 'fl'); p.circ(49.6, 24.0, 0.13, 'fl'); p.circ(50.0, 24.0, 0.13, 'fl'); p.rect(51.5, 23.8, 0.5, 0.4);
  p.rect(52.8, 23.7, 0.8, 0.8, 'f heavy');
  p.rect(53.0, 25.6, 0.6, 2.1); p.rect(53.08, 25.75, 0.44, 0.7, 'f heavy'); p.rect(53.08, 26.75, 0.44, 0.7, 'f heavy');
  p.rect(44.2, 23.65, 2.4, 0.14, 'f heavy'); p.rect(43.6, 27.6, 0.7, 0.9, 'f heavy'); p.rect(43.6, 28.6, 0.7, 0.9, 'f heavy');
  p.rect(47.0, 30.3, 2.8, 0.9); p.rect(45.4, 31.4, 0.9, 2.0); p.rect(50.5, 31.5, 0.9, 0.9);
  p.rect(47.7, 31.8, 1.4, 0.7); p.rect(47.5, 33.72, 1.8, 0.12, 'f heavy');
  p.rect(51.9, 29.0, 0.8, 1.4); p.line([[51.9, 29.7], [52.7, 29.7]]);
  p.circ(53.4, 33.4, 0.3, 'fl'); p.circ(44.0, 33.4, 0.3, 'fl'); p.circ(53.4, 28.5, 0.25, 'fl');
  p.lbl(48.6, 29.1, 'SALA RISTORO AGENTI'); p.lbl(45.4, 24.3, 'TURNI', { cls: 'sm' }); p.lbl(49.4, 24.8, 'CUCINOTTO', { cls: 'sm' });
  p.lbl(53.2, 25.0, 'FRIGO', { cls: 'sm' }); p.lbl(52.75, 26.65, 'MICROONDE', { cls: 'sm', rot: -90 }); p.lbl(44.75, 28.55, 'DISTRIBUTORI', { cls: 'sm', rot: -90 });
  p.lbl(48.4, 30.85, 'DIVANO', { cls: 'sm' }); p.lbl(48.4, 33.45, 'TV', { cls: 'sm' }); p.lbl(52.3, 30.85, 'BILIARDINO', { cls: 'sm' }); p.lbl(48.6, 28.1, 'PRANZO', { cls: 'sm' });
  p.lbl(42.2, 28.5, 'CORR.', { cls: 'sm' });
  p.mk(1, 46.95, 24.15); p.mk(2, 51.0, 24.85); p.mk(3, 52.3, 25.1); p.mk(4, 49.8, 32.6); p.mk(5, 52.5, 27.3); p.mk(6, 44.2, 32.95);
  p.dimH(41, 43.4, '2,40'); p.dimH(43.4, 54, '10,60'); p.dimV(23.5, 34, '10,50');
});

sheet('p1', {
  name: 'Ufficio del comandante', r: [0, 12, 13, 17.6], S: 56, meta: '6,00 × 3,50 m · sul tetto basso dell’Ala B, a quota +3,50 · h 3,00 m',
  where: 'Un piccolo volume costruito sul tetto basso dell’Ala B, contro la parete dell’Ala A. Ci si arriva dalla porta di manutenzione del nodo ovest dei ballatoi, con pochi passi all’aperto.',
  real: 'L’ufficio del comandante di reparto, da cui dipendono ordini di servizio, scorte e perquisizioni. Sta qui per essere accanto alla sezione: per arrivarci il comandante sale dalla scala S1 e passa dal nodo ovest dei ballatoi. Ha una sola finestra, accanto alla porta, verso il cortile. Verso sud la parete è cieca: dal suo tavolo il resto del tetto non si vede.',
  hooks: ['Scrivania del comandante: ordini di servizio firmati e la radio.', 'Armadio blindato: le chiavi di riserva di tutto l’istituto.', 'Finestra verso il cortile: l’unica. Da lì si vede la passerella, non il tetto a sud.', 'Passerella dalla porta di manutenzione: cinque metri all’aperto, sotto la finestra della biancheria.'],
}, p => {
  p.rect(2.4, 13.2, 0.9, 1.9); p.circ(1.75, 14.15, 0.22); p.circ(3.75, 13.7, 0.18); p.circ(3.75, 14.6, 0.18);
  p.rect(0.4, 12.35, 0.8, 0.8, 'f heavy'); p.rect(4.4, 15.05, 1.6, 0.45); p.rect(0.4, 14.9, 1.5, 0.5); p.rect(2.5, 13.35, 0.4, 0.3, 'f heavy');
  p.rect(6.3, 12.3, 4.9, 1.3, 'fl dash'); p.vent(8.8, 12.25, 0.6, 1.0);
  p.xbox(3, 16, 2, 3, 'sky'); p.xbox(7, 16, 2, 3, 'sky');
  p.lbl(4.6, 12.95, 'COMANDANTE'); p.lbl(1.75, 13.75, 'ARMADIO', { cls: 'sm' }); p.lbl(5.2, 14.85, 'SCAFFALE', { cls: 'sm' });
  p.lbl(8.0, 14.0, 'PASSERELLA', { cls: 'sm' }); p.lbl(10.3, 12.95, 'SCALA', { cls: 'sm' }); p.lbl(9.5, 16.6, 'TETTO BASSO · +3,50'); p.lbl(6, 17.3, 'LUCERNARI MENSA', { cls: 'sm' });
  p.lbl(11.7, 11.75, 'PORTA', { cls: 'sm' });
  p.mk(1, 2.85, 12.75); p.mk(2, 1.6, 12.75); p.mk(3, 6.75, 14.7); p.mk(4, 7.0, 12.95);
  p.dimH(0, 6.2, '6,20'); p.dimH(6.2, 13, '6,80'); p.dimV(12, 15.7, '3,70');
});

sheet('p1', {
  name: 'Archivio', r: [12, 34, 21, 44], S: 56, meta: '8,00 × 7,60 m · h 3,20 m',
  where: 'Ala D, in fondo al corridoio degli uffici. La porta in testa al corridoio è l’uscita di sicurezza sul tetto basso.',
  real: 'Scaffali fitti di fascicoli personali, registri e pratiche chiuse, più una cassettiera larga per i disegni dell’edificio. Ci entra solo il personale di segreteria, di giorno; di notte la porta blindata resta chiusa e nessuno passa di qui.',
  hooks: ['Fascicoli: turni, trasferimenti, nomi. Informazioni, non oggetti.', 'Cassettiera dei disegni: le planimetrie dell’istituto, cunicolo compreso.', 'Uscita di sicurezza sul tetto basso: maniglione antipanico, allarmata.'],
}, p => {
  for (let i = 0; i < 5; i++) p.rect(14 + i * 1.2, 37.9, 0.45, 5.4);
  p.rect(19.9, 38.4, 0.9, 1.6); p.circ(19.55, 39.2, 0.18); p.rect(19.9, 41.4, 0.9, 2.0, 'f heavy');
  p.lbl(14.83, 40.6, 'FASCICOLI', { cls: 'sm', rot: -90 }); p.lbl(17.5, 35.3, 'CORRIDOIO ALA D', { cls: 'sm' });
  p.lbl(20.35, 37.7, 'TAVOLO', { cls: 'sm' }); p.lbl(12.45, 40, 'TETTO BASSO', { cls: 'sm', rot: -90 });
  p.mk(1, 17.5, 37.25); p.mk(2, 19.4, 42.4); p.mk(3, 14.4, 35.2);
  p.dimH(12, 13, '1,00'); p.dimH(13, 21, '8,00'); p.dimV(34, 36.4, '2,40'); p.dimV(36.4, 44, '7,60');
});

sheet('p1', {
  name: 'Ufficio del direttore e segreteria', r: [21, 34, 34.5, 44], S: 54, meta: 'direttore 9,00 × 7,60 m · segreteria 4,50 × 7,60 m',
  where: 'Ala D, al centro del piano. Nell’ufficio si entra solo passando dalla segreteria.',
  real: 'L’unica stanza dell’istituto arredata per ricevere: scrivania, tavolo da riunione, un divano. La porta sul corridoio non c’è: si passa dalla segretaria, che filtra tutti. In cassaforte stanno le chiavi generali e i documenti riservati.',
  hooks: ['Cassaforte: la chiave generale, quella che apre ogni cancello a mano.', 'Scrivania: timbro, carta intestata e il computer con gli ordini di scarcerazione.', 'Porta fra segreteria e ufficio: l’unico ingresso.', 'Finestra sulla strada, al primo piano.'],
}, p => {
  p.rect(23, 41, 2.4, 1.0); p.circ(24.2, 42.5, 0.24); p.circ(23.6, 40.4, 0.19); p.circ(24.8, 40.4, 0.19);
  p.table4(27.6, 38.2, 2.2, 1.0); p.rect(21.3, 37.0, 0.7, 0.7, 'f heavy');
  p.rect(21.3, 43.2, 2.4, 0.45); p.rect(27.2, 42.9, 2.2, 0.7); p.rect(21.3, 38.6, 0.45, 1.8);
  p.rect(31.2, 40.2, 2, 0.8); p.circ(32.2, 41.4, 0.2); p.rect(33.7, 42, 0.5, 1.6); p.circ(33.9, 37.4, 0.18); p.circ(33.9, 38.1, 0.18);
  p.rect(30.9, 43.2, 1.4, 0.45);
  p.lbl(25.6, 39.75, 'DIRETTORE'); p.lbl(28.3, 43.35, 'DIVANO', { cls: 'sm' }); p.lbl(27.6, 38.3, 'RIUNIONI', { cls: 'sm' });
  p.lbl(32.2, 38.9, 'SEGRETERIA'); p.lbl(27.5, 35.3, 'CORRIDOIO ALA D', { cls: 'sm' });
  p.mk(1, 22.65, 37.35); p.mk(2, 26.0, 41.5); p.mk(3, 30.65, 39.45); p.mk(4, 25.25, 43.3);
  p.dimH(21, 30, '9,00'); p.dimH(30, 34.5, '4,50'); p.dimV(34, 36.4, '2,40'); p.dimV(36.4, 44, '7,60');
});

sheet('p1', {
  name: 'Uffici amministrativi e bagni del personale', r: [34.5, 34, 54, 44], S: 42, meta: 'uffici 12,90 × 7,60 m · 6 postazioni · area bagni 6,60 × 5,40 m più antibagno · h 3,20 m',
  where: 'Ala D, lato est, sopra sala visite e ingresso. La scala S3 arriva qui dall’atrio e prosegue fino al tetto.',
  real: 'Ragioneria, ufficio del personale, educatori: impiegati civili che entrano dall’atrio, salgono la scala S3 e non mettono mai piede in una sezione. Di sera il piano è vuoto e la scala è la via più corta fra il tetto e il portone. Fra gli uffici e la scala c’è l’area bagni del personale: un antibagno con tre lavabi, tre gabinetti e un bagno accessibile.',
  hooks: ['Postazioni: computer accesi e cassetti non chiusi.', 'Stampante e plastificatrice: un pass da visitatore si rifà in cinque minuti.', 'Rastrelliera dei badge del personale civile.', 'Scala S3: giù c’è l’atrio, su il torrino del tetto.', 'Area bagni: l’unico posto del piano dove ci si chiude a chiave da dentro.'],
}, p => {
  for (const x of [36, 39.5, 43]) for (const y of [39, 41.8]) { p.rect(x, y, 1.6, 0.8); p.circ(x + 0.8, y + 1.15, 0.19); }
  p.rect(34.8, 37.0, 0.5, 2.4); p.rect(46.2, 43.0, 0.9, 0.8, 'f heavy'); p.rect(47.08, 37.0, 0.2, 1.4, 'f heavy');
  p.wc(50.2, 38.75, 0); p.wc(51.75, 38.75, 0); p.wc(53.25, 38.75, 0); p.wc(53.75, 43.0, 90); p.sink(52.4, 41.9, 0);
  p.sink(47.5, 39.6, -90); p.sink(47.5, 40.6, -90); p.sink(47.5, 41.6, -90); p.rect(47.55, 43.0, 0.5, 0.75, 'f cart');
  stairS3(p);
  p.cam(48.8, 35.2, 180, 12, 12);
  p.lbl(40.8, 37.75, 'UFFICI AMMINISTRATIVI'); p.lbl(45.5, 42.75, 'STAMPANTE', { cls: 'sm' }); p.lbl(46.75, 37.7, 'BADGE', { cls: 'sm', rot: -90 });
  p.lbl(49.6, 42.9, 'AREA BAGNI'); p.lbl(48.4, 37.7, 'ANTIBAGNO', { cls: 'sm' }); p.lbl(48.6, 40.75, 'LAVABI', { cls: 'sm', rot: -90 }); p.lbl(52.8, 43.8, 'ACCESSIBILE', { cls: 'sm' });
  p.lbl(40, 35.3, 'CORRIDOIO ALA D', { cls: 'sm' });
  p.mk(1, 41.9, 40.9); p.mk(2, 45.6, 43.45); p.mk(3, 46.5, 38.9); p.mk(4, 47.4, 35.6); p.mk(5, 50.3, 41.4);
  p.dimH(34.5, 47.4, '12,90'); p.dimH(47.4, 54, '6,60'); p.dimV(34, 36.4, '2,40'); p.dimV(36.4, 44, '7,60');
});

/* ================= SOTTERRANEO ================= */
sheet('s', {
  name: 'Reparto di isolamento', r: [13, 0, 27, 12], S: 52, meta: '14,00 × 12,00 m · 4 celle da 3,50 × 4,40 m · h 3,00 m',
  where: 'Sotto la metà ovest del blocco celle. Si entra solo dal cancello sul corridoio di servizio.',
  real: 'Quattro celle singole senza finestre, con arredi fissi in cemento e acciaio e una telecamera ciascuna. Di fronte c’è il posto dell’agente, con i monitor delle celle, e un ripostiglio di materassi e arredi rotti. Qui finisce chi viene scoperto.',
  hooks: ['Sportelli passavivande: l’unico scambio fra cella e corridoio.', 'Parete fra le celle: colpi sul muro, per enigmi a informazione divisa.', 'Posto agente: monitor delle quattro celle, chiavi appese al muro e una grata sul corridoio di servizio.', 'Cancello del reparto: dall’interno non ha serratura.'],
}, p => {
  for (const x of [13, 16.5, 20, 23.5]) {
    const face = x === 23.5 ? 26.75 : x + 3.4;
    p.bed(x + 0.3, 0.5, 0.8, 2.0, 't'); p.wc(face, 1.4, 90); p.sink(face, 2.4, 90); p.rect(x + 1.5, 0.3, 0.9, 0.4);
    p.cam(face - 0.15, 0.42, 130, 2.6, 46);
  }
  p.rect(14, 9.6, 2.2, 0.8); p.circ(15.1, 9.2, 0.22); p.rect(13.3, 11.3, 2.4, 0.3, 'f heavy'); p.rect(18.6, 8.2, 0.2, 1.0, 'f heavy');
  p.rect(19.4, 11.2, 7.1, 0.45); p.rect(24, 8, 1.2, 1.2); p.rect(25.4, 8, 1, 1); p.rect(19.4, 8.3, 0.9, 1.9, 'f cart');
  [13, 16.5, 20, 23.5].forEach((x, i) => p.lbl(x + 1.75, 3.7, 'CELLA ' + (i + 1), { cls: 'sm' }));
  p.lbl(21, 5.95, 'CORRIDOIO DI ISOLAMENTO'); p.lbl(16, 10.95, 'POSTO AGENTE'); p.lbl(13.55, 9.5, 'GRATA', { cls: 'sm', rot: -90 }); p.lbl(23, 10.2, 'RIPOSTIGLIO'); p.lbl(20.75, 9.3, 'MATERASSI', { cls: 'sm', rot: -90 });
  p.mk(1, 18.65, 5.05); p.mk(2, 20, 2.2); p.mk(3, 17.7, 8.7); p.mk(4, 13.9, 6.4);
  p.dimH(13, 27, '4 celle × 3,50 = 14,00'); p.dimV(0, 4.4, '4,40'); p.dimV(4.4, 7, '2,60'); p.dimV(7, 12, '5,00');
});

sheet('s', {
  name: 'Centrale termica e arrivo dello scivolo', r: [0, 0, 13, 12], S: 54, meta: 'centrale 10,60 × 5,60 m · arrivo scivolo 5,60 × 4,00 m · h 3,00 m',
  where: 'Sotto le docce e la testata ovest. La scala S1 arriva qui dal piano terra.',
  real: 'Due caldaie, gli accumuli dell’acqua calda e il quadro elettrico generale: i detenuti non ci entrano mai, i tecnici esterni hanno una chiave propria. Nel locale accanto arriva lo scivolo della biancheria, sopra un carrello.',
  hooks: ['Quadro generale: telecamere e serrature elettriche di tutto l’istituto.', 'Caldaie: spegnerle porta qui un tecnico esterno, con le sue chiavi.', 'Arrivo dello scivolo: si atterra nel carrello della biancheria sporca.', 'Locale contatori: la saracinesca generale dell’acqua.'],
}, p => {
  p.machine(0.6, 0.6, 1.5, 1.8, 0.35); p.machine(2.6, 0.6, 1.5, 1.8, 0.35);
  p.circ(5.8, 1.5, 0.7); p.circ(7.6, 1.5, 0.7); p.circ(9.4, 1.2, 0.45);
  p.line([[1.35, 2.4], [1.35, 3.0], [7.6, 3.0], [7.6, 2.2]], 'fl thick'); p.line([[3.35, 2.4], [3.35, 3.0]], 'fl thick'); p.line([[5.8, 2.2], [5.8, 3.0]], 'fl thick');
  p.rect(0.3, 3.5, 0.3, 1.8, 'f heavy'); p.rect(10.9, 0.4, 1.8, 0.3, 'f heavy');
  stairS1(p);
  p.vent(9.6, 10.9, 0.8, 0.8); p.rect(8.4, 10.6, 0.9, 1.1, 'f cart'); p.rect(5.3, 10.6, 0.9, 1.1, 'f cart');
  p.lbl(5.4, 4.5, 'CENTRALE TERMICA'); p.lbl(2.35, 3.5, 'CALDAIE', { cls: 'sm' }); p.lbl(6.7, 3.5, 'ACCUMULI', { cls: 'sm' });
  p.lbl(0.98, 4.4, 'QUADRO GENERALE', { cls: 'sm', rot: -90 }); p.lbl(11.85, 2.3, 'CONTATORI', { cls: 'sm', rot: -90 });
  p.lbl(7.4, 9.75, 'ARRIVO SCIVOLO'); p.lbl(11.85, 8, 'CORRIDOIO DI SERVIZIO', { cls: 'sm', rot: -90 });
  p.mk(1, 1.6, 5.0); p.mk(2, 4.6, 1.5); p.mk(3, 7.6, 11.2); p.mk(4, 12.45, 1.3);
  p.dimH(0, 10.6, '10,60'); p.dimH(10.6, 13, '2,40'); p.dimV(0, 5.6, '5,60'); p.dimV(5.6, 12, '6,40');
});

sheet('s', {
  name: 'Lavanderia', r: [0, 12, 13, 24], S: 54, meta: '10,60 × 12,00 m · h 3,00 m',
  where: 'Sotto la mensa. Una porta la collega al locale dove arriva lo scivolo; la porta grande dà sul corridoio di servizio.',
  real: 'Quattro lavatrici industriali, tre essiccatoi, i tavoli per piegare e stirare. Ci lavorano detenuti lavoranti, con una divisa diversa dagli altri. Il pulito riparte verso le sezioni sui carrelli di tela, con il montacarichi.',
  hooks: ['Porta dall’arrivo dello scivolo: chi scende di lì entra senza passare dal corridoio.', 'Carrelli di tela: un giocatore dentro, un altro che spinge.', 'Scaffale del pulito: divise da lavorante e da cuoco.', 'Armadio dei detersivi: candeggina e ammoniaca.'],
}, p => {
  for (let i = 0; i < 4; i++) p.machine(0.4, 13 + i * 1.3, 1.1, 1.1);
  for (let i = 0; i < 3; i++) p.machine(2.6 + i * 1.4, 22.5, 1.2, 1.2);
  p.rect(4, 14.6, 3, 1.2); p.rect(4, 17.4, 3, 1.2); p.rect(2.6, 12.4, 4.2, 0.45);
  p.rect(8.7, 19.6, 0.8, 1.2, 'f cart'); p.rect(8.7, 21.2, 0.8, 1.2, 'f cart'); p.rect(7.4, 21.2, 0.8, 1.2, 'f cart');
  p.rect(9.6, 13.4, 0.7, 1.6, 'f heavy'); p.cam(11.8, 33.7, -90, 16, 8);
  p.lbl(5.5, 20.3, 'LAVANDERIA'); p.lbl(2.0, 15.5, 'LAVATRICI', { cls: 'sm', rot: -90 }); p.lbl(4.6, 22.2, 'ESSICCATOI', { cls: 'sm' });
  p.lbl(5.5, 15.3, 'PIEGATURA', { cls: 'sm' }); p.lbl(5.5, 18.1, 'STIRO', { cls: 'sm' }); p.lbl(4.7, 13.25, 'BIANCHERIA PULITA', { cls: 'sm' });
  p.lbl(9.35, 14.2, 'DETERSIVI', { cls: 'sm', rot: -90 }); p.lbl(9.1, 19.35, 'CARRELLI', { cls: 'sm' });
  p.lbl(11.85, 20, 'CORRIDOIO DI SERVIZIO', { cls: 'sm', rot: -90 });
  p.mk(1, 9.0, 12.7); p.mk(2, 6.7, 21.8); p.mk(3, 2.0, 12.6); p.mk(4, 9.95, 15.55);
  p.dimH(0, 10.6, '10,60'); p.dimH(10.6, 13, '2,40'); p.dimV(12, 24, '12,00');
});

sheet('s', {
  name: 'Deposito', r: [0, 24, 13, 34], S: 56, meta: '10,60 × 10,00 m · h 3,00 m',
  where: 'Sotto cucina e dispensa, a metà del corridoio di servizio.',
  real: 'Il magazzino generale: coperte e lenzuola di scorta, vernici, ferramenta, brande smontate, tutto quello che non ha un altro posto. È inventariato una volta l’anno, quindi è il posto dove una cosa può mancare a lungo senza che nessuno se ne accorga.',
  hooks: ['Scaffali: lenzuola per una corda, vernice, fil di ferro.', 'Scala a pioli appesa al muro: tre metri.', 'Porta blindata sul corridoio: si apre con la chiave del magazziniere.', 'Telecamera del corridoio di servizio: guarda verso nord. Chi non ha la divisa della lavanderia fa scattare l’allarme.'],
}, p => {
  for (let i = 0; i < 5; i++) p.rect(1, 25 + i * 1.5, 7, 0.5);
  p.rect(8.6, 24.5, 1.2, 1.2); p.rect(8.6, 30.4, 1.2, 1.2); p.rect(8.4, 32.0, 1.8, 1.5, 'f cart'); p.rect(0.3, 32.2, 0.25, 1.5, 'f heavy'); p.cam(11.8, 33.7, -90, 16, 8);
  p.lbl(4.5, 32.9, 'DEPOSITO'); p.lbl(4.5, 24.75, 'COPERTE E LENZUOLA', { cls: 'sm' }); p.lbl(4.5, 29.2, 'VERNICI E FERRAMENTA', { cls: 'sm' });
  p.lbl(9.3, 31.85, 'BRANDE', { cls: 'sm' }); p.lbl(11.85, 30.5, 'CORRIDOIO DI SERVIZIO', { cls: 'sm', rot: -90 });
  p.mk(1, 8.65, 26.6); p.mk(2, 1.15, 33.0); p.mk(3, 11.4, 28.0); p.mk(4, 12.45, 33.1);
  p.dimH(0, 10.6, '10,60'); p.dimH(10.6, 13, '2,40'); p.dimV(24, 34, '10,00');
});

sheet('s', {
  name: 'Gruppo elettrogeno e cunicolo', r: [0, 34, 13, 44], S: 56, meta: 'locale 8,40 × 10,00 m · cunicolo 1,20 × 1,80 m, lungo 36 m',
  where: 'Sotto la baia di carico, in fondo al corridoio di servizio. Da qui partono la scala S4, il montacarichi e il cunicolo impianti.',
  real: 'Il generatore diesel che tiene accesi cancelli, luci e telecamere quando manca la corrente, con la sua cisterna e il quadro di scambio. La botola a pavimento apre il cunicolo dei tubi e dei cavi che corre sotto l’Ala D fino alla portineria.',
  hooks: ['Gruppo elettrogeno: parte da solo in pochi secondi, va fermato prima di togliere corrente.', 'Cisterna del gasolio: la valvola si chiude a mano.', 'Montacarichi: sale in baia di carico, ma si chiama solo da sopra.', 'Botola del cunicolo: 36 m al buio, con un ramo che sale al tombino del cortile. È alle spalle della telecamera del corridoio.', 'Porta del locale: blindata, si richiude da sola. La chiave è del tecnico.'],
}, p => {
  p.rect(1.5, 37, 4, 1.8); p.rect(1.7, 37.2, 1.2, 1.4, 'fl'); p.circ(2.6, 41.6, 1.0); p.rect(0.3, 35, 0.3, 1.8, 'f heavy');
  p.line([[2.6, 40.6], [2.6, 38.8]], 'fl thick');
  stairS4(p); p.circ(11.6, 42.9, 0.3); p.circ(12.35, 42.9, 0.3);
  p.vent(11.3, 34.55, 0.9, 0.9); p.duct([[12.2, 35], [13.4, 35]]);
  p.lbl(4.3, 39.9, 'GRUPPO ELETTROGENO'); p.lbl(4.9, 41.7, 'CISTERNA', { cls: 'sm' }); p.lbl(0.98, 35.9, 'QUADRO', { cls: 'sm', rot: -90 });
  p.lbl(11.75, 36.0, 'BOTOLA', { cls: 'sm' }); p.lbl(11.95, 43.6, 'POMPE', { cls: 'sm' });
  p.mk(1, 6.4, 37.9); p.mk(2, 2.6, 41.6); p.mk(3, 7.5, 42.2); p.mk(4, 10.5, 35.0); p.mk(5, 9.2, 34.5);
  p.dimH(0, 8.4, '8,40'); p.dimH(8.4, 13, '4,60'); p.dimV(34, 44, '10,00');
});

/* ================= TETTI ================= */
sheet('t', {
  name: 'Tetto basso dell’Ala B', r: [0, 12, 13, 44], S: 22, pad: 0.5, meta: '13,00 × 32,00 m · quota +3,50 · muro di cinta a +7,00 su due lati',
  where: 'Sopra mensa, cucina e baia di carico, alla quota del primo piano. Confina a nord con l’Ala A e a est con cortile e Ala D.',
  real: 'Una terrazza tecnica chiusa: lucernari, il camino della cucina, una macchina del trattamento aria e, in fondo a nord, l’ufficio del comandante. Su due lati il muro di cinta sale altri tre metri e mezzo con il filo spinato; sul lato del cortile c’è solo un parapetto. Oltre l’ufficio ci va solo la manutenzione, mai gli agenti.',
  hooks: ['Porta di manutenzione dal nodo ovest dei ballatoi.', 'Camino della cappa: ci si esce arrivando dalla cucina.', 'Lucernari della mensa.', 'Lucernario della baia di carico, sopra il furgone.', 'Scala alla marinara verso il tetto dell’Ala A e il suo lucernario.', 'Scala alla marinara verso il tetto dell’Ala D e il torrino S3.', 'Uscita di sicurezza del corridoio degli uffici: si apre solo da dentro.', 'Ufficio del comandante: la parete verso sud è cieca, da lì il tetto non si vede.'],
}, p => {
  p.xbox(3, 16, 2, 3, 'sky'); p.xbox(7, 16, 2, 3, 'sky'); p.vent(6.3, 25.3, 0.8, 0.6); p.circ(6.7, 25.6, 0.75, 'fl');
  p.xbox(2, 29, 2.5, 1.6); p.xbox(3, 37.5, 3, 4, 'sky');
  p.vent(8.8, 12.25, 0.6, 1.0); p.vent(11.95, 38.4, 1.0, 0.6);
  p.line([[0.7, 12.6], [0.7, 43.3], [12.5, 43.3]], 'wire');
  p.lbl(6, 20.0, 'LUCERNARI MENSA', { cls: 'sm' }); p.lbl(6.7, 27.3, 'CAMINO CAPPA', { cls: 'sm' }); p.lbl(3.25, 31.5, 'UTA', { cls: 'sm' });
  p.lbl(4.5, 42.4, 'LUCERNARIO BAIA', { cls: 'sm' }); p.lbl(1.7, 34, 'MURO DI CINTA +7,00', { cls: 'sm', rot: -90 });
  p.lbl(12.2, 23, 'PARAPETTO SUL CORTILE', { cls: 'sm', rot: -90 }); p.lbl(6.5, 22.6, 'TETTO BASSO · +3,50');
  p.lbl(3.2, 14.2, 'COMANDANTE', { cls: 'sm' }); p.rect(6.3, 12.3, 4.9, 1.3, 'fl dash');
  p.mk(1, 11.7, 13.5); p.mk(2, 8.4, 25.6); p.mk(3, 6, 17.5); p.mk(4, 7.1, 39.5); p.mk(5, 7.9, 13.1); p.mk(6, 11.0, 39.9); p.mk(7, 11.2, 35.2); p.mk(8, 4.6, 15.0);
  p.dimH(0, 13, '13,00'); p.dimV(12, 34, '22,00'); p.dimV(34, 44, '10,00');
});

/* ================= HTML ================= */
const K = 2.3;
const key = r => `<svg class="key" viewBox="0 0 ${f(54 * K + 2)} ${f(44 * K + 2)}" width="${f(54 * K + 2)}" height="${f(44 * K + 2)}" aria-hidden="true"><rect class="kp-out" x="1" y="1" width="${f(54 * K)}" height="${f(44 * K)}"/><rect class="kp-in" x="${f(1 + 13 * K)}" y="${f(1 + 12 * K)}" width="${f(28 * K)}" height="${f(22 * K)}"/><rect class="kp-hi" x="${f(1 + r[0] * K)}" y="${f(1 + r[1] * K)}" width="${f((r[2] - r[0]) * K)}" height="${f((r[3] - r[1]) * K)}"/></svg>`;
const sheetHtml = s => `
<article class="sheet${s.W <= 500 ? ' sheet--side' : ''}" id="${s.id}">
  <header class="sheet-head"><span class="tavno">${LEVELS[s.lv].code} · ${s.n}</span><h2>${esc(s.name)}</h2><p class="meta">${esc(s.meta)}</p></header>
  <div class="sheet-body">
    <figure class="plan-wrap"><div class="plan-scroll">${s.svg}</div></figure>
    <div class="notes">
      <section><h3>Dove si trova</h3><div class="where">${key(s.r)}<p>${esc(s.where)}</p></div></section>
      <section><h3>Com’è nella realtà</h3><p>${esc(s.real)}</p></section>
      <section><h3>Agganci di gioco</h3><ol class="hooks">${s.hooks.map(h => `<li>${esc(h)}</li>`).join('')}</ol></section>
    </div>
  </div>
</article>`;

const groups = ['pt', 'p1', 's', 't'].map(lv => ({ lv, L: LEVELS[lv], list: sheets.filter(s => s.lv === lv) }));
const toc = groups.map(g => `<section><h3>${g.L.name} · ${g.L.q}</h3><ol>${g.list.map(s => `<li><a href="#${s.id}"><span class="ix-n">${s.n}</span><span class="ix-t">${esc(s.name)}</span></a></li>`).join('')}</ol></section>`).join('');
const body = groups.map(g => `<div class="floor-h" id="${g.lv}"><h2>${g.L.name}</h2><p>quota ${g.L.q} · ${g.list.length} ${g.list.length === 1 ? 'tavola' : 'tavole'}</p></div>\n${g.list.map(sheetHtml).join('\n')}`).join('\n');

const leg = (svg, label) => `<li><svg viewBox="0 0 56 26" width="56" height="26" aria-hidden="true">${svg}</svg><span>${label}</span></li>`;
const legend = [
  leg('<rect class="wall" x="2" y="19" width="10" height="5"/><rect class="wall" x="34" y="19" width="20" height="5"/><path class="door-arc" d="M12 1A20 20 0 0 1 32 21"/><line class="door-leaf sec" x1="12" y1="21" x2="12" y2="1"/>', 'Porta blindata'),
  leg('<g class="bars"><line x1="4" y1="13" x2="52" y2="13"/><circle cx="4" cy="13" r="1.5"/><circle cx="12" cy="13" r="1.5"/><circle cx="20" cy="13" r="1.5"/><circle cx="28" cy="13" r="1.5"/><circle cx="36" cy="13" r="1.5"/><circle cx="44" cy="13" r="1.5"/><circle cx="52" cy="13" r="1.5"/></g>', 'Cancello, sbarre o grata'),
  ...GIOCO.legenda(leg),
  leg('<line class="glass" x1="4" y1="11" x2="52" y2="11"/><line class="glass" x1="4" y1="15" x2="52" y2="15"/>', 'Vetro blindato'),
  leg('<line class="roller" x1="4" y1="13" x2="52" y2="13"/>', 'Serranda'),
  leg('<rect class="f heavy" x="8" y="8" width="40" height="10"/>', 'Arredo chiuso a chiave'),
  leg('<rect class="f cart" x="14" y="5" width="28" height="16"/>', 'Carrello o oggetto mobile'),
  leg('<path class="cam-cone" d="M8 13L50 3A44 44 0 0 1 50 23Z"/><circle class="cam-body" cx="8" cy="13" r="4"/>', 'Telecamera e campo visivo'),
  leg('<rect class="vent" x="4" y="6" width="16" height="14"/><line class="vent-l" x1="9" y1="6" x2="9" y2="20"/><line class="vent-l" x1="14" y1="6" x2="14" y2="20"/><polyline class="duct" points="20,13 52,13"/>', 'Passaggio non sorvegliato'),
  leg('<rect class="sky" x="8" y="5" width="40" height="16"/>', 'Lucernario'),
  leg('<g class="mk"><circle cx="28" cy="13" r="9.5"/><text x="28" y="16.8" text-anchor="middle" style="font-family:var(--mono)">1</text></g>', 'Aggancio di gioco'),
].join('');

const css = fs.readFileSync(path.join(__dirname, 'style.css'), 'utf8') + '\n' + fs.readFileSync(path.join(__dirname, 'style2.css'), 'utf8');
const html = `<title>Stanze del carcere a corte</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Big+Shoulders+Display:wght@600;800&family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:wght@400;500;600&display=swap">
<style>
${css}
</style>
<div class="page">
<header class="top">
  <p class="eyebrow">Level design · escape room cooperativa per 4</p>
  <h1>Stanze del carcere a corte</h1>
  <p class="lead">${sheets.length} tavole di dettaglio ritagliate dalle piante del <a href="https://claude.ai/artifact/RFdEEY5WXKSZr64R6PRAJ6">carcere su quattro livelli</a>: stesse misure, stesse porte, nord sempre in alto. Ogni tavola mostra in rosso dove sta la stanza nell’edificio; la griglia a punti è di 1 m.</p>
  <nav class="toc" aria-label="Indice delle tavole">${toc}</nav>
</header>
<section class="legend" aria-label="Legenda dei simboli"><h3>Legenda</h3><ul>${legend}</ul></section>
${body}
</div>
`;
const out = path.join(__dirname, 'stanze-in-dettaglio.html');
fs.writeFileSync(out, html);
publish('2-stanze-in-dettaglio.html', html);
console.log('ok', out, html.length, sheets.map(s => s.id + ':' + s.W).join(' '));
