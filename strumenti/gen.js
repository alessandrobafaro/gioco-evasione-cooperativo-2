// Generatore delle planimetrie: ogni stanza è descritta in metri e resa come SVG statico.
const fs = require('fs');
const path = require('path');
const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const f = v => (+v).toFixed(1);
let uid = 0;

const TE = 0.4, TI = 0.2, TP = 0.1;

class P {
  constructor(w, h, S, o = {}) {
    this.w = w; this.h = h; this.S = S;
    this.ml = o.ml ?? 52; this.mt = o.mt ?? 40; this.mr = o.mr ?? 22; this.mb = o.mb ?? 46;
    this.L = { zone: [], wall: [], furn: [], open: [], cam: [], duct: [], lbl: [], dim: [], mk: [] };
    this.id = ++uid; this.grid = o.grid !== false; this.unit = o.unit;
  }
  X(v) { return this.ml + v * this.S; }
  Y(v) { return this.mt + v * this.S; }
  get W() { return Math.round(this.ml + this.w * this.S + this.mr); }
  get Hpx() { return Math.round(this.mt + this.h * this.S + this.mb); }
  raw(layer, s) { this.L[layer].push(s); }
  pt(ax, c, al, ac = 0) { return ax === 'h' ? [this.X(al), this.Y(c) + ac * this.S] : [this.X(c) + ac * this.S, this.Y(al)]; }

  zone(x, y, w, h, cls) { this.raw('zone', `<rect class="${cls}" x="${f(this.X(x))}" y="${f(this.Y(y))}" width="${f(w * this.S)}" height="${f(h * this.S)}"/>`); }

  H(y, x1, x2, t = TI, ops = []) { this._wall('h', y, x1, x2, t, ops); }
  V(x, y1, y2, t = TI, ops = []) { this._wall('v', x, y1, y2, t, ops); }
  _wall(ax, c, a0, b0, t, ops) {
    ops = ops.slice().sort((p, q) => p.a - q.a);
    let cur = a0; const segs = [];
    for (const o of ops) { if (o.a > cur + 1e-6) segs.push([cur, o.a, cur === a0, false]); cur = o.b; }
    if (cur < b0 - 1e-6) segs.push([cur, b0, cur === a0, true]);
    for (const [s0, e0, st, en] of segs) {
      const s = s0 - (st ? t / 2 : 0), e = e0 + (en ? t / 2 : 0);
      const [x, y, w, h] = ax === 'h' ? [s, c - t / 2, e - s, t] : [c - t / 2, s, t, e - s];
      this.raw('wall', `<rect class="wall" x="${f(this.X(x))}" y="${f(this.Y(y))}" width="${f(w * this.S)}" height="${f(h * this.S)}"/>`);
    }
    for (const o of ops) this._op(ax, c, t, o);
  }
  _bars(ax, c, a, b) {
    const [x1, y1] = this.pt(ax, c, a), [x2, y2] = this.pt(ax, c, b);
    const n = Math.max(2, Math.round((b - a) * this.S / 8));
    let s = `<g class="bars"><line x1="${f(x1)}" y1="${f(y1)}" x2="${f(x2)}" y2="${f(y2)}"/>`;
    for (let i = 0; i <= n; i++) s += `<circle cx="${f(x1 + (x2 - x1) * i / n)}" cy="${f(y1 + (y2 - y1) * i / n)}" r="1.5"/>`;
    return s + '</g>';
  }
  _op(ax, c, t, o) {
    const { a, b, k } = o, S = this.S, w = b - a;
    const out = [];
    if (k === 'd' || k === 'bd') {
      const hp = o.h === 's' ? a : b, op = o.h === 's' ? b : a, s = o.s;
      const [hx, hy] = this.pt(ax, c, hp), [lx, ly] = this.pt(ax, c, hp, s * w), [ox, oy] = this.pt(ax, c, op);
      let sweep = ((o.h === 's') === (s === 1)) ? 0 : 1;
      if (ax === 'v') sweep = 1 - sweep;
      out.push(`<path class="door-arc" d="M${f(lx)} ${f(ly)}A${f(w * S)} ${f(w * S)} 0 0 ${sweep} ${f(ox)} ${f(oy)}"/>`);
      out.push(`<line class="door-leaf${o.sec || k === 'bd' ? ' sec' : ''}" x1="${f(hx)}" y1="${f(hy)}" x2="${f(lx)}" y2="${f(ly)}"/>`);
      if (k === 'bd') out.push(this._bars(ax, c, a, b));
    } else if (k === 'g') {
      out.push(this._bars(ax, c, a, b));
    } else if (k === 'w') {
      const [x, y] = this.pt(ax, c, a, -t / 2);
      const [ww, hh] = ax === 'h' ? [w * S, t * S] : [t * S, w * S];
      out.push(`<rect class="win" x="${f(x)}" y="${f(y)}" width="${f(ww)}" height="${f(hh)}"/>`);
      out.push(this._bars(ax, c, a + 0.06, b - 0.06));
    } else if (k === 'gl') {
      for (const d of [-2, 2]) {
        const [x1, y1] = this.pt(ax, c, a, d / S), [x2, y2] = this.pt(ax, c, b, d / S);
        out.push(`<line class="glass" x1="${f(x1)}" y1="${f(y1)}" x2="${f(x2)}" y2="${f(y2)}"/>`);
      }
    } else if (k === 'r') {
      const [x1, y1] = this.pt(ax, c, a), [x2, y2] = this.pt(ax, c, b);
      out.push(`<line class="roller" x1="${f(x1)}" y1="${f(y1)}" x2="${f(x2)}" y2="${f(y2)}"/>`);
    }
    this.raw('open', out.join(''));
  }

  rect(x, y, w, h, cls = 'f', layer = 'furn') { this.raw(layer, `<rect class="${cls}" x="${f(this.X(x))}" y="${f(this.Y(y))}" width="${f(w * this.S)}" height="${f(h * this.S)}"/>`); }
  circ(x, y, r, cls = 'f') { this.raw('furn', `<circle class="${cls}" cx="${f(this.X(x))}" cy="${f(this.Y(y))}" r="${f(r * this.S)}"/>`); }
  line(pts, cls = 'fl', layer = 'furn') { this.raw(layer, `<polyline class="${cls}" points="${pts.map(([x, y]) => f(this.X(x)) + ',' + f(this.Y(y))).join(' ')}"/>`); }
  bed(x, y, w, h, pill = 't', bunk = false) {
    this.rect(x, y, w, h);
    const S = this.S, m = 0.1, pl = 0.38;
    let px = x + m, py = y + m, pw = w - 2 * m, ph = pl;
    if (pill === 'b') py = y + h - m - pl;
    if (pill === 'l') { pw = pl; ph = h - 2 * m; }
    if (pill === 'r') { px = x + w - m - pl; pw = pl; ph = h - 2 * m; }
    this.raw('furn', `<rect class="f" rx="3" x="${f(this.X(px))}" y="${f(this.Y(py))}" width="${f(pw * S)}" height="${f(ph * S)}"/>`);
    if (bunk) this.raw('furn', `<rect class="fl dash" x="${f(this.X(x) + 3)}" y="${f(this.Y(y) + 3)}" width="${f(w * S - 6)}" height="${f(h * S - 6)}"/>`);
  }
  wc(x, y, rot = 0) {
    const S = this.S;
    this.raw('furn', `<g transform="translate(${f(this.X(x))} ${f(this.Y(y))}) rotate(${rot})"><rect class="f" x="${f(-0.2 * S)}" y="0" width="${f(0.4 * S)}" height="${f(0.17 * S)}"/><ellipse class="f" cx="0" cy="${f(0.41 * S)}" rx="${f(0.17 * S)}" ry="${f(0.23 * S)}"/></g>`);
  }
  sink(x, y, rot = 0) {
    const S = this.S;
    this.raw('furn', `<g transform="translate(${f(this.X(x))} ${f(this.Y(y))}) rotate(${rot})"><rect class="f" rx="2" x="${f(-0.25 * S)}" y="0" width="${f(0.5 * S)}" height="${f(0.38 * S)}"/><circle class="fl" cx="0" cy="${f(0.19 * S)}" r="${f(0.1 * S)}"/></g>`);
  }
  shower(x, y, w, h) {
    this.rect(x, y, w, h);
    this.line([[x, y], [x + w, y + h]]); this.line([[x + w, y], [x, y + h]]);
    this.circ(x + w / 2, y + h / 2, 0.07);
  }
  machine(x, y, w, h, r) { this.rect(x, y, w, h); this.circ(x + w / 2, y + h / 2, r ?? Math.min(w, h) * 0.3, 'fl'); }
  stairs(x, y, w, h, n = 8) {
    this.rect(x, y, w, h);
    for (let i = 1; i < n; i++) this.line([[x, y + h * i / n], [x + w, y + h * i / n]]);
    this.line([[x + w / 2, y + h - 0.15], [x + w / 2, y + 0.15]], 'fl arrow');
  }
  cam(x, y, dir, range = 3, spread = 60) {
    const r = range * this.S, a1 = (dir - spread / 2) * Math.PI / 180, a2 = (dir + spread / 2) * Math.PI / 180;
    const cx = this.X(x), cy = this.Y(y);
    this.raw('cam', `<path class="cam-cone" d="M${f(cx)} ${f(cy)}L${f(cx + r * Math.cos(a1))} ${f(cy + r * Math.sin(a1))}A${f(r)} ${f(r)} 0 0 1 ${f(cx + r * Math.cos(a2))} ${f(cy + r * Math.sin(a2))}Z"/><circle class="cam-body" cx="${f(cx)}" cy="${f(cy)}" r="4"/>`);
  }
  vent(x, y, w, h) {
    const X = this.X(x), Y = this.Y(y), W = w * this.S, Hh = h * this.S;
    let s = `<rect class="vent" x="${f(X)}" y="${f(Y)}" width="${f(W)}" height="${f(Hh)}"/>`;
    const n = Math.max(2, Math.round((W > Hh ? W : Hh) / 5));
    for (let i = 1; i < n; i++) s += W > Hh
      ? `<line class="vent-l" x1="${f(X + W * i / n)}" y1="${f(Y)}" x2="${f(X + W * i / n)}" y2="${f(Y + Hh)}"/>`
      : `<line class="vent-l" x1="${f(X)}" y1="${f(Y + Hh * i / n)}" x2="${f(X + W)}" y2="${f(Y + Hh * i / n)}"/>`;
    this.raw('duct', s);
  }
  duct(pts) { this.line(pts, 'duct', 'duct'); }
  lbl(x, y, text, o = {}) {
    const X = this.X(x), Y = this.Y(y);
    const tr = o.rot ? ` transform="rotate(${o.rot} ${f(X)} ${f(Y)})"` : '';
    this.raw('lbl', `<text class="lbl${o.cls ? ' ' + o.cls : ''}" x="${f(X)}" y="${f(Y)}" text-anchor="${o.anchor || 'middle'}"${tr}>${esc(text)}</text>`);
  }
  mk(n, x, y) { this.raw('mk', `<g class="mk"><circle cx="${f(this.X(x))}" cy="${f(this.Y(y))}" r="9.5"/><text x="${f(this.X(x))}" y="${f(this.Y(y) + 3.8)}" text-anchor="middle">${n}</text></g>`); }
  dimH(x1, x2, text) {
    const y = this.mt - 17, a = this.X(x1), b = this.X(x2);
    this.raw('dim', `<g class="dim"><line x1="${f(a)}" y1="${y}" x2="${f(b)}" y2="${y}"/><line x1="${f(a - 3)}" y1="${y + 3}" x2="${f(a + 3)}" y2="${y - 3}"/><line x1="${f(b - 3)}" y1="${y + 3}" x2="${f(b + 3)}" y2="${y - 3}"/><text x="${f((a + b) / 2)}" y="${y - 5}" text-anchor="middle">${text}</text></g>`);
  }
  dimV(y1, y2, text) {
    const x = this.ml - 17, a = this.Y(y1), b = this.Y(y2), m = (a + b) / 2;
    this.raw('dim', `<g class="dim"><line x1="${x}" y1="${f(a)}" x2="${x}" y2="${f(b)}"/><line x1="${x - 3}" y1="${f(a + 3)}" x2="${x + 3}" y2="${f(a - 3)}"/><line x1="${x - 3}" y1="${f(b + 3)}" x2="${x + 3}" y2="${f(b - 3)}"/><text x="${x - 6}" y="${f(m)}" text-anchor="middle" transform="rotate(-90 ${x - 6} ${f(m)})">${text}</text></g>`);
  }
  svg(label) {
    const S = this.S, W = this.W, H = this.Hpx;
    const u = this.unit ?? (S >= 44 ? 1 : 5);
    const by = this.Y(this.h) + this.mb - 18, bx = this.ml;
    let bar = `<g class="dim scale"><rect class="sb1" x="${f(bx)}" y="${f(by)}" width="${f(u * S)}" height="4"/><rect class="sb2" x="${f(bx + u * S)}" y="${f(by)}" width="${f(u * S)}" height="4"/>`;
    bar += `<text x="${f(bx)}" y="${f(by + 15)}" text-anchor="middle">0</text><text x="${f(bx + u * S)}" y="${f(by + 15)}" text-anchor="middle">${u}</text><text x="${f(bx + 2 * u * S)}" y="${f(by + 15)}" text-anchor="middle">${2 * u} m</text></g>`;
    const g = this.grid ? `<defs><pattern id="grid${this.id}" x="${f(this.ml - S / 2)}" y="${f(this.mt - S / 2)}" width="${S}" height="${S}" patternUnits="userSpaceOnUse"><circle class="griddot" cx="${S / 2}" cy="${S / 2}" r="0.9"/></pattern></defs><rect x="${this.ml}" y="${this.mt}" width="${f(this.w * S)}" height="${f(this.h * S)}" fill="url(#grid${this.id})"/>` : '';
    const body = ['zone', 'wall', 'furn', 'open', 'cam', 'duct', 'lbl', 'dim', 'mk'].map(k => this.L[k].join('')).join('\n');
    return `<svg class="plan" viewBox="0 0 ${W} ${H}" width="${W}" height="${H}" style="aspect-ratio:${W}/${H};min-width:min(${W}px,640px)" role="img" aria-label="${esc(label)}">${g}${body}${bar}</svg>`;
  }
}

const sheets = [];
const add = (o, p) => sheets.push({ ...o, svg: p.svg(o.aria), W: p.W });

/* ---------- TAV 01 · Cella a quattro posti ---------- */
{
  const p = new P(5.2, 6.5, 76);
  p.H(0, 0, 4.4, TE, [{ a: 1.5, b: 2.9, k: 'w' }]);
  p.V(0, 0, 5.5, TI); p.V(4.4, 0, 5.5, TI);
  p.H(5.5, 0, 5.2, TI, [{ a: 0.7, b: 1.6, k: 'bd', h: 's', s: 1 }, { a: 4.55, b: 5.05, k: 'd', h: 's', s: 1, sec: true }]);
  p.H(3.5, 4.4, 5.2, TI); p.V(5.2, 3.5, 5.5, TI);
  p.V(2.9, 3.6, 5.5, TP, [{ a: 3.75, b: 4.45, k: 'd', h: 's', s: -1 }]);
  p.H(3.6, 2.9, 4.4, TP);
  p.bed(0.15, 0.3, 0.9, 2.0, 't', true); p.bed(3.35, 0.3, 0.9, 2.0, 't', true);
  p.rect(1.75, 1.5, 0.9, 1.3);
  for (const [x, y] of [[1.5, 1.85], [1.5, 2.45], [2.9, 1.85], [2.9, 2.45]]) p.circ(x, y, 0.17);
  for (let i = 0; i < 4; i++) p.rect(0.12, 2.7 + i * 0.5, 0.45, 0.5);
  p.rect(4.0, 2.55, 0.28, 0.8);
  p.rect(1.7, 0.22, 1.0, 0.12);
  p.rect(1.95, 4.92, 0.85, 0.45);
  p.wc(4.3, 4.08, 90); p.sink(3.28, 3.65, 0); p.shower(3.5, 4.6, 0.8, 0.8);
  p.vent(4.3, 4.3, 0.2, 0.28);
  p.lbl(0.9, 3.72, 'ARMADIETTI', { rot: -90 });
  p.lbl(2.2, 3.3, 'CAMERA');
  p.lbl(2.375, 5.22, 'FORNELLO', { cls: 'sm' });
  p.lbl(2.2, 6.25, 'CORRIDOIO DI SEZIONE');
  p.lbl(4.92, 4.75, 'CAVEDIO', { rot: -90 });
  p.mk(1, 4.8, 3.9); p.mk(2, 1.15, 5.15); p.mk(3, 3.08, 0.45); p.mk(4, 0.6, 1.55);
  p.dimH(0, 4.4, '4,40'); p.dimV(0, 5.5, '5,50');
  add({
    id: 'tav-01', num: '01', name: 'Cella a quattro posti', meta: '4,40 × 5,50 m · ≈ 24 m² bagno compreso · h 3,00 m',
    aria: 'Pianta di una cella da quattro posti con due letti a castello, tavolo, armadietti, bagno e cavedio impianti',
    real: 'Il parametro ministeriale italiano è 9 m² per il primo detenuto più 5 m² per ogni altro: 24 m² per quattro. La porta è doppia, con cancello a sbarre e blindo esterno, che di giorno resta aperto. Fornello da campeggio e armadietti sono arredo normale.',
    hooks: ['Grata di aerazione del bagno: dà sul cavedio impianti, raggiungibile anche dal corridoio.', 'Sportello del blindo: l’unico punto da cui si vede e si tocca il corridoio.', 'Inferriata della finestra: uno lavora sulla sbarra, gli altri coprono rumore e vista.', 'Sotto la branda: nascondiglio per gli oggetti, controllato a ogni perquisizione.'],
  }, p);
}

/* ---------- TAV 02 · Sezione detentiva ---------- */
{
  const p = new P(24, 11.4, 35);
  const xs = [3, 6, 9, 12, 15, 18];
  p.zone(9, 0, 3, 4.2, 'zone-you');
  p.H(0, 0, 24, TE, xs.map(x => ({ a: x + 1.0, b: x + 2.0, k: 'w' })));
  p.H(11.4, 0, 24, TE, xs.map(x => ({ a: x + 1.0, b: x + 2.0, k: 'w' })));
  p.V(0, 0, 11.4, TE, [{ a: 5.0, b: 6.4, k: 'g' }]);
  p.V(24, 0, 11.4, TE, [{ a: 5.2, b: 6.2, k: 'w' }]);
  p.H(4.2, 0, 24, TI, [{ a: 0.4, b: 1.6, k: 'gl' }, { a: 1.9, b: 2.7, k: 'd', h: 'e', s: -1, sec: true },
    ...xs.map(x => ({ a: x + 0.3, b: x + 1.2, k: 'bd', h: 's', s: 1 })), { a: 21.7, b: 22.7, k: 'o' }]);
  p.H(7.2, 0, 24, TI, [{ a: 1.0, b: 1.9, k: 'd', h: 's', s: 1 },
    ...xs.map(x => ({ a: x + 0.3, b: x + 1.2, k: 'bd', h: 's', s: -1 })), { a: 21.8, b: 22.8, k: 'd', h: 's', s: 1, sec: true }]);
  p.V(3, 0, 4.2, TI); p.V(3, 7.2, 11.4, TI);
  p.V(3, 4.2, 7.2, TP, [{ a: 4.3, b: 7.1, k: 'g' }]);
  for (const x of [6, 9, 12, 15, 18, 21]) { p.V(x, 0, 4.2, TI); p.V(x, 7.2, 11.4, TI); }
  xs.forEach((x, i) => {
    p.bed(x + 0.2, 0.35, 0.85, 1.95, 't', true); p.rect(x + 1.85, 0.35, 0.9, 0.6);
    p.wc(x + 2.9, 3.3, 90); p.sink(x + 2.9, 2.45, 90);
    p.bed(x + 0.2, 9.1, 0.85, 1.95, 'b', true); p.rect(x + 1.85, 10.45, 0.9, 0.6);
    p.wc(x + 2.9, 8.1, 90); p.sink(x + 2.9, 8.95, 90);
    if (i === 2) p.lbl(x + 1.65, 2.75, 'VOI', { cls: 'you' }); else p.lbl(x + 1.65, 2.75, 'C' + (i + 1));
    p.lbl(x + 1.65, 9.0, 'C' + (i + 7));
  });
  // box agenti
  p.rect(0.4, 2.95, 1.4, 0.7); p.circ(1.1, 2.55, 0.2); p.rect(0.3, 0.3, 1.3, 0.25, 'f heavy');
  p.lbl(1.5, 1.55, 'BOX AGENTI');
  // deposito
  p.rect(0.3, 10.55, 2.4, 0.5); p.rect(0.35, 8.7, 0.6, 0.9);
  p.lbl(1.6, 9.9, 'DEPOSITO');
  p.lbl(1.5, 5.6, 'BUSSOLA');
  // docce
  for (let i = 0; i < 3; i++) p.shower(21.2 + i * 0.85, 0.25, 0.85, 0.85);
  p.sink(23.8, 2.2, 90); p.sink(23.8, 3.1, 90);
  p.vent(22.1, 1.75, 0.7, 0.3);
  p.lbl(22.2, 3.1, 'DOCCE');
  // scale
  p.stairs(21.4, 8.6, 2.2, 2.4, 8);
  p.lbl(22.5, 9.9, 'SCALA');
  p.cam(3.35, 4.55, 12, 7, 34); p.cam(23.65, 6.85, 192, 7, 34);
  p.lbl(12.5, 5.85, 'CORRIDOIO DI SEZIONE');
  p.mk(1, 2.1, 0.75); p.mk(2, 3.0, 6.75); p.mk(3, 21.55, 2.0); p.mk(4, 23.4, 7.8);
  p.dimH(0, 3, '3,00'); p.dimH(3, 21, '6 celle × 3,00 = 18,00'); p.dimH(21, 24, '3,00');
  p.dimV(0, 4.2, '4,20'); p.dimV(4.2, 7.2, '3,00'); p.dimV(7.2, 11.4, '4,20');
  add({
    id: 'tav-02', num: '02', name: 'Sezione detentiva', meta: '24,00 × 11,40 m · 12 celle · corridoio largo 3,00 m · h 3,20 m',
    aria: 'Pianta di una sezione detentiva: corridoio centrale con sei celle per lato, box agenti e bussola a un capo, docce e scala all’altro',
    real: 'Una sezione vera ha da 12 a 25 celle per piano lungo un corridoio centrale, chiuso da un cancello che si comanda dal box agenti. Docce comuni e scala d’emergenza stanno in testata. La cella evidenziata è quella dei giocatori.',
    hooks: ['Bacheca delle chiavi nel box agenti, visibile dal vetro ma dietro una porta blindata.', 'Cancello di sezione: si apre solo dal box. La bussola è un punto di attesa obbligato sotto telecamera.', 'Griglia di scolo delle docce, l’unica stanza della sezione senza telecamere.', 'Porta della scala d’emergenza, allarmata: aprirla avvia un conto alla rovescia.'],
  }, p);
}

/* ---------- TAV 03 · Isolamento ---------- */
{
  const p = new P(5, 5.6, 78);
  p.H(0, 0, 5, TE, [{ a: 0.95, b: 1.55, k: 'w' }, { a: 3.45, b: 4.05, k: 'w' }]);
  p.V(0, 0, 5.6, TE, [{ a: 4.15, b: 5.25, k: 'g' }]);
  p.V(5, 0, 5.6, TE, [{ a: 4.25, b: 5.15, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(5.6, 0, 5, TE);
  p.V(2.5, 0, 3.8, TI);
  p.H(3.8, 0, 5, TI, [{ a: 0.6, b: 1.45, k: 'bd', h: 's', s: 1 }, { a: 3.1, b: 3.95, k: 'bd', h: 's', s: 1 }]);
  for (const [dx, wx] of [[0, 2.4], [2.5, 4.8]]) {
    p.bed(dx + (dx ? 0.12 : 0.22), 0.95, 0.8, 2.0, 't');
    p.rect(dx + 1.2, 0.22, 1.0, 0.45); p.circ(dx + 1.7, 0.95, 0.16);
    p.wc(wx, 1.45, 90); p.sink(wx, 2.3, 90);
    p.cam(wx - 0.12, 0.34, 132, 2.3, 56);
  }
  p.rect(1.9, 5.0, 1.0, 0.4); p.circ(2.4, 4.72, 0.16);
  p.lbl(1.5, 3.4, 'CELLA A'); p.lbl(3.95, 3.4, 'CELLA B');
  p.lbl(1.0, 5.25, 'CORRIDOIO');
  p.mk(1, 1.8, 3.55); p.mk(2, 0.55, 0.45); p.mk(3, 2.5, 2.95); p.mk(4, 4.55, 4.1);
  p.dimH(0, 2.5, '2,50'); p.dimH(2.5, 5, '2,50'); p.dimV(0, 3.8, '3,80'); p.dimV(3.8, 5.6, '1,80');
  add({
    id: 'tav-03', num: '03', name: 'Reparto di isolamento', meta: '5,00 × 5,60 m · due celle da 2,50 × 3,80 m (≈ 9 m²) · h 3,00 m',
    aria: 'Pianta di due celle di isolamento affiancate con branda fissa, wc e lavabo in acciaio, telecamera e corridoio di servizio',
    real: 'Arredi fissi in cemento e acciaio, niente che si possa smontare. Finestra alta e stretta, telecamera in cella, blindo con sportello passavivande. Il reparto è separato dalle sezioni e ha un proprio cortiletto per l’ora d’aria.',
    hooks: ['Sportello passavivande: l’unico scambio di oggetti fra cella e corridoio.', 'Finestra alta: da dentro non ci si arriva, da fuori un compagno può calare qualcosa.', 'Parete divisoria: colpi sul muro fra le due celle, per enigmi a informazione divisa.', 'Porta blindata verso il cortiletto singolo, la sola uscita che non passa dal cancello.'],
  }, p);
}

/* ---------- TAV 04 · Sala regia e bussola ---------- */
{
  const p = new P(9, 5.2, 78);
  p.H(0, 0, 9, TE, [{ a: 0.8, b: 2.2, k: 'g' }]);
  p.H(5.2, 0, 9, TE, [{ a: 0.8, b: 2.2, k: 'g' }]);
  p.V(0, 0, 5.2, TE); p.V(9, 0, 5.2, TE, [{ a: 1.0, b: 2.2, k: 'w' }]);
  p.V(3, 0, 5.2, TI, [{ a: 1.1, b: 3.3, k: 'gl' }, { a: 3.9, b: 4.8, k: 'd', h: 'e', s: 1, sec: true }]);
  p.rect(3.25, 1.0, 0.8, 2.4);
  for (const y of [1.2, 1.95, 2.7]) p.rect(3.32, y, 0.22, 0.5, 'f heavy');
  p.circ(4.45, 1.6, 0.2); p.circ(4.45, 2.8, 0.2);
  p.rect(4.9, 0.25, 2.8, 0.28, 'f heavy');
  p.rect(5.1, 1.35, 2.4, 0.8); p.circ(6.3, 2.5, 0.2);
  p.rect(8.48, 2.6, 0.28, 1.3, 'f heavy');
  p.rect(7.6, 4.25, 1.1, 0.7); p.rect(5.5, 4.45, 1.7, 0.5);
  p.rect(2.84, 2.0, 0.32, 0.4);
  p.cam(0.38, 0.38, 62, 3.2, 50);
  p.lbl(6.3, 0.85, 'PARETE MONITOR TVCC');
  p.lbl(6.3, 3.45, 'SALA REGIA');
  p.lbl(8.15, 4.05, 'RACK'); p.lbl(6.35, 4.3, 'ARMADIO');
  p.lbl(1.5, 2.75, 'BUSSOLA');
  p.lbl(1.5, 4.75, 'CANCELLO B'); p.lbl(1.5, 0.52, 'CANCELLO A');
  p.mk(1, 4.5, 2.2); p.mk(2, 8.15, 3.25); p.mk(3, 7.35, 4.6); p.mk(4, 1.5, 1.2);
  p.dimH(0, 3, '3,00'); p.dimH(3, 9, '6,00'); p.dimV(0, 5.2, '5,20');
  add({
    id: 'tav-04', num: '04', name: 'Sala regia e bussola', meta: '9,00 × 5,20 m · regia 6,00 × 5,20 m · h 3,00 m',
    aria: 'Pianta della sala regia con console e parete monitor, affiancata da una bussola con due cancelli interbloccati e vetro blindato',
    real: 'La bussola è un passaggio con due cancelli interbloccati: il secondo si apre solo quando il primo è chiuso. L’operatore li comanda da dietro un vetro blindato e segue tutto l’istituto dalla parete monitor.',
    hooks: ['Pulsantiera dei cancelli: un giocatore in regia apre, gli altri tre passano.', 'Bacheca delle chiavi numerate, una per reparto.', 'Rack della videosorveglianza: spegnere o mettere in loop una telecamera alla volta.', 'Interblocco: dentro la bussola si resta chiusi fra due cancelli finché la regia non decide.'],
  }, p);
}

/* ---------- TAV 05 · Mensa e cucina ---------- */
{
  const p = new P(20, 10, 41);
  p.H(0, 0, 20, TE, [{ a: 1.6, b: 3.6, k: 'w' }, { a: 4.6, b: 6.6, k: 'w' }, { a: 7.6, b: 9.6, k: 'w' }]);
  p.H(10, 0, 20, TE, [{ a: 1.5, b: 3.3, k: 'g' }]);
  p.V(0, 0, 10, TE); p.V(20, 0, 10, TE, [{ a: 6.6, b: 8.6, k: 'r' }]);
  p.V(12, 0, 10, TI, [{ a: 2.0, b: 6.0, k: 'o' }, { a: 8.3, b: 9.2, k: 'd', h: 's', s: 1, sec: true }]);
  p.rect(11.7, 2.0, 0.6, 4.0);
  p.line([[10.9, 1.9], [10.9, 6.3]], 'fl dash');
  for (const cx of [2.6, 5.6, 8.6]) for (const cy of [2.9, 6.7]) {
    p.rect(cx - 0.75, cy - 0.45, 1.5, 0.9);
    for (const [dx, dy] of [[-0.4, -0.8], [0.4, -0.8], [-0.4, 0.8], [0.4, 0.8]]) p.circ(cx + dx, cy + dy, 0.18);
  }
  p.rect(10.7, 7.3, 0.7, 1.9); p.rect(0.35, 4.4, 0.8, 0.8);
  p.cam(11.6, 0.4, 148, 6.5, 44);
  // cucina
  p.V(14, 0, 2.6, TP); p.V(17, 0, 2.6, TP);
  p.H(2.6, 14, 20, TP, [{ a: 14.5, b: 15.4, k: 'd', h: 's', s: 1 }, { a: 17.4, b: 18.3, k: 'd', h: 's', s: 1, sec: true }]);
  p.rect(14.2, 0.3, 2.6, 0.4); p.rect(19.2, 0.3, 0.5, 2.0);
  p.rect(12.3, 0.3, 1.5, 0.6); p.rect(12.4, 0.36, 0.6, 0.48, 'fl'); p.rect(13.1, 0.36, 0.6, 0.48, 'fl');
  p.rect(14.2, 4.4, 3.2, 1.2);
  for (const [x, y] of [[14.6, 4.75], [15.3, 4.75], [14.6, 5.25], [15.3, 5.25]]) p.circ(x, y, 0.17, 'fl');
  p.rect(14.0, 4.2, 3.6, 1.6, 'fl dash');
  p.rect(13.4, 9.0, 3.6, 0.7); p.rect(12.45, 6.5, 0.9, 1.4);
  p.rect(18.3, 6.9, 0.9, 0.75); p.rect(18.3, 7.85, 0.9, 0.75);
  p.rect(19.45, 3.6, 0.33, 1.5, 'f heavy');
  p.lbl(5.6, 4.85, 'REFETTORIO · 24 POSTI');
  p.lbl(1.25, 4.85, 'AGENTE', { anchor: 'start', cls: 'sm' });
  p.lbl(11.05, 9.55, 'VASSOI', { cls: 'sm' });
  p.lbl(15.5, 1.5, 'DISPENSA'); p.lbl(18.2, 1.3, 'FRIGO');
  p.lbl(15.8, 7.4, 'CUCINA'); p.lbl(15.2, 8.75, 'PREPARAZIONE', { cls: 'sm' });
  p.lbl(18.2, 9.4, 'CARICO MERCI');
  p.lbl(13.05, 1.25, 'LAVAGGIO', { cls: 'sm' });
  p.mk(1, 11.2, 6.7); p.mk(2, 19.0, 4.35); p.mk(3, 16.75, 5.0); p.mk(4, 19.5, 6.2);
  p.dimH(0, 12, '12,00'); p.dimH(12, 20, '8,00'); p.dimV(0, 10, '10,00');
  add({
    id: 'tav-05', num: '05', name: 'Mensa e cucina', meta: '20,00 × 10,00 m · refettorio 12 × 10 m · cucina 8 × 10 m · h 3,50 m',
    aria: 'Pianta di refettorio con sei tavoli fissi e cucina con banco di distribuzione, isola di cottura, dispensa, cella frigorifera e carico merci',
    real: 'Tavoli e sgabelli sono imbullonati al pavimento. In cucina lavorano detenuti sorvegliati e i coltelli stanno in un armadio chiuso con le sagome disegnate: un pezzo mancante si vede subito. In Italia si mangia spesso in cella, ma il refettorio comune esiste.',
    hooks: ['Banco di distribuzione: collega refettorio e cucina senza passare dalla porta blindata.', 'Armadio dei coltelli a sagome: prendere un attrezzo fa partire il tempo prima del controllo.', 'Cappa sopra l’isola di cottura: condotto verticale verso il tetto.', 'Serranda del carico merci: il furgone dei fornitori arriva a orari fissi.'],
  }, p);
}

/* ---------- TAV 06 · Lavanderia ---------- */
{
  const p = new P(9, 7, 70);
  p.H(0, 0, 9, TE);
  p.H(7, 0, 9, TE, [{ a: 0.8, b: 1.9, k: 'd', h: 's', s: -1, sec: true }]);
  p.V(0, 0, 7, TE); p.V(9, 0, 7, TE, [{ a: 4.6, b: 6.2, k: 'r' }]);
  p.V(6, 0, 3, TP); p.H(3, 6, 9, TP, [{ a: 6.4, b: 7.3, k: 'd', h: 's', s: 1 }]);
  for (let i = 0; i < 4; i++) p.machine(0.5 + i * 1.0, 0.3, 0.9, 0.9);
  for (let i = 0; i < 3; i++) p.machine(0.3, 1.9 + i * 1.0, 0.9, 0.9);
  p.rect(3.0, 2.6, 2.4, 1.0); p.rect(3.0, 4.3, 2.4, 1.0);
  p.rect(6.4, 4.75, 0.7, 1.05, 'f cart'); p.rect(7.4, 4.75, 0.7, 1.05, 'f cart'); p.rect(4.95, 0.35, 0.7, 1.05, 'f cart');
  p.rect(8.3, 0.3, 0.45, 2.4); p.rect(6.2, 0.3, 1.9, 0.45);
  p.shower(2.4, 5.9, 0.8, 0.8);
  p.rect(3.7, 6.3, 1.5, 0.45, 'f heavy');
  p.duct([[1.2, 3.35], [1.6, 3.35], [1.6, 1.5], [-0.2, 1.5]]);
  p.vent(-0.2, 1.36, 0.4, 0.28);
  p.lbl(3.4, 1.55, 'LAVATRICI');
  p.lbl(1.5, 4.45, 'ESSICCATOI', { rot: -90 });
  p.lbl(4.2, 3.15, 'PIEGATURA'); p.lbl(4.2, 4.85, 'STIRO');
  p.lbl(7.3, 1.75, 'DEPOSITO PULITO');
  p.lbl(2.8, 5.7, 'SCIVOLO', { cls: 'sm' });
  p.lbl(4.45, 6.15, 'DETERSIVI', { cls: 'sm' });
  p.lbl(7.25, 4.55, 'CARRELLI', { cls: 'sm' });
  p.lbl(7.6, 6.55, 'CARICO BIANCHERIA');
  p.mk(1, 3.55, 5.85); p.mk(2, 7.25, 6.1); p.mk(3, 8.55, 5.4); p.mk(4, 2.0, 1.5);
  p.dimH(0, 9, '9,00'); p.dimV(0, 7, '7,00');
  add({
    id: 'tav-06', num: '06', name: 'Lavanderia', meta: '9,00 × 7,00 m · seminterrato · h 3,50 m',
    aria: 'Pianta della lavanderia con quattro lavatrici industriali, tre essiccatoi, tavoli di piegatura, carrelli, deposito del pulito e serranda di carico',
    real: 'Macchine industriali da 20–30 kg, carrelli in tela e un deposito del pulito chiuso a chiave dove stanno anche le divise dei lavoranti. La biancheria esce su furgone e i carrelli vengono controllati al cancello.',
    hooks: ['Scivolo della biancheria sporca dal piano delle sezioni: un ingresso che non passa dalla porta.', 'Carrelli in tela: un giocatore nascosto dentro, un altro che spinge.', 'Serranda di carico verso il cortile di servizio.', 'Tubo di scarico degli essiccatoi: l’unico condotto che attraversa il muro esterno.'],
  }, p);
}

/* ---------- TAV 07 · Infermeria ---------- */
{
  const p = new P(10, 7, 66);
  p.H(0, 0, 10, TE, [{ a: 1.4, b: 2.8, k: 'w' }, { a: 7.4, b: 8.8, k: 'w' }]);
  p.H(7, 0, 10, TE, [{ a: 5.0, b: 6.2, k: 'd', h: 's', s: -1, sec: true }]);
  p.V(0, 0, 7, TE); p.V(10, 0, 7, TE);
  p.V(4.2, 0, 4.2, TI, [{ a: 3.1, b: 4.0, k: 'd', h: 'e', s: -1 }]);
  p.V(6.4, 0, 4.2, TI, [{ a: 3.1, b: 4.0, k: 'd', h: 'e', s: 1 }]);
  p.H(2.6, 4.2, 6.4, TI, [{ a: 4.85, b: 5.75, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(4.2, 0, 4.2, TI); p.H(4.2, 6.4, 10, TI);
  p.V(8, 4.2, 7, TP, [{ a: 5.2, b: 6.0, k: 'd', h: 's', s: 1 }]);
  p.V(3.2, 4.2, 7, TP, [{ a: 4.3, b: 6.9, k: 'g' }]);
  // ambulatorio
  p.bed(0.35, 0.4, 0.7, 1.9, 't');
  p.rect(2.3, 1.2, 1.4, 0.7); p.circ(3.0, 0.78, 0.2); p.circ(3.0, 2.3, 0.2);
  p.rect(0.4, 2.9, 0.5, 0.7); p.sink(1.7, 4.1, 180);
  // farmacia
  p.rect(4.4, 0.3, 1.8, 0.4); p.rect(5.72, 0.85, 0.5, 0.9, 'f heavy');
  // degenza
  p.bed(7.0, 0.5, 0.9, 2.0, 't'); p.bed(8.6, 0.5, 0.9, 2.0, 't');
  p.rect(8.03, 0.4, 0.45, 0.45); p.rect(8.6, 3.2, 1.0, 0.7);
  // wc
  p.wc(9.8, 4.95, 90); p.sink(9.8, 6.1, 90);
  // attesa
  p.rect(0.3, 6.3, 2.5, 0.42);
  // disimpegno
  p.rect(6.75, 6.25, 1.0, 0.5); p.circ(7.25, 5.92, 0.2);
  p.cam(3.5, 4.5, 28, 3.6, 50);
  p.lbl(2.1, 3.15, 'AMBULATORIO'); p.lbl(5.0, 1.3, 'FARMACIA');
  p.lbl(8.25, 2.9, 'DEGENZA'); p.lbl(1.6, 5.35, 'SALA D’ATTESA');
  p.lbl(5.3, 3.5, 'DISIMPEGNO');
  p.lbl(8.75, 6.7, 'WC', { cls: 'sm' });
  p.mk(1, 5.97, 2.1); p.mk(2, 3.8, 0.7); p.mk(3, 8.25, 1.6); p.mk(4, 3.2, 6.3);
  p.dimH(0, 4.2, '4,20'); p.dimH(4.2, 6.4, '2,20'); p.dimH(6.4, 10, '3,60'); p.dimV(0, 4.2, '4,20'); p.dimV(4.2, 7, '2,80');
  add({
    id: 'tav-07', num: '07', name: 'Infermeria', meta: '10,00 × 7,00 m · quattro locali più disimpegno · h 3,00 m',
    aria: 'Pianta dell’infermeria con ambulatorio, farmacia, degenza a due letti, sala d’attesa chiusa da sbarre, bagno e disimpegno sorvegliato',
    real: 'Ambulatorio, piccola degenza e farmacia con armadio blindato per i farmaci controllati. I detenuti aspettano in una saletta chiusa da sbarre e vengono chiamati uno alla volta dall’agente del disimpegno.',
    hooks: ['Armadio blindato dei farmaci: il sonnifero per il caffè della guardia.', 'Scrivania del medico: camice, badge e cartelle con i turni del personale.', 'Degenza: fingersi malati è il modo per far dormire qui un giocatore, fuori dalla sezione.', 'Sala d’attesa: chi aspetta dietro le sbarre vede tutto il disimpegno e fa da palo.'],
  }, p);
}

/* ---------- TAV 08 · Sala colloqui ---------- */
{
  const p = new P(10, 8, 62);
  p.H(0, 0, 10, TE, [{ a: 1.2, b: 2.6, k: 'w' }, { a: 4.2, b: 5.6, k: 'w' }, { a: 8.2, b: 9.2, k: 'bd', h: 's', s: 1 }]);
  p.H(8, 0, 10, TE, [{ a: 8.2, b: 9.3, k: 'd', h: 's', s: -1, sec: true }]);
  p.V(0, 0, 8, TE); p.V(10, 0, 8, TE);
  p.V(7.5, 0, 8, TI, [{ a: 1.6, b: 2.5, k: 'bd', h: 's', s: -1 }, { a: 3.6, b: 5.2, k: 'gl' }, { a: 6.2, b: 7.1, k: 'd', h: 'e', s: -1, sec: true }]);
  p.H(3.2, 7.5, 10, TI, [{ a: 9.0, b: 9.7, k: 'd', h: 's', s: 1 }]);
  p.H(5.6, 7.5, 10, TI);
  for (const cx of [1.3, 3.4, 5.5]) for (const cy of [2.3, 5.4]) {
    p.rect(cx - 0.6, cy - 0.35, 1.2, 0.7);
    p.circ(cx, cy - 0.7, 0.18, 'f seat-d');
    p.circ(cx - 0.35, cy + 0.7, 0.18); p.circ(cx + 0.35, cy + 0.7, 0.18);
  }
  p.rect(0.35, 6.85, 1.7, 0.85, 'fl dash');
  p.rect(3.0, 7.25, 0.8, 0.5); p.rect(3.9, 7.25, 0.8, 0.5);
  p.rect(9.3, 1.75, 0.4, 1.2);
  p.rect(7.7, 3.7, 0.6, 1.4); p.circ(8.65, 4.4, 0.2);
  p.rect(8.0, 6.25, 0.1, 0.5, 'f heavy'); p.rect(8.8, 6.25, 0.1, 0.5, 'f heavy');
  p.line([[8.1, 6.5], [8.8, 6.5]], 'fl dash');
  p.cam(0.4, 0.4, 45, 4.2, 56); p.cam(7.2, 7.6, 222, 4.2, 56);
  p.lbl(3.4, 3.9, 'SALA COLLOQUI · 6 TAVOLI');
  p.lbl(1.2, 7.35, 'BAMBINI', { cls: 'sm' });
  p.lbl(3.85, 7.05, 'DISTRIBUTORI', { cls: 'sm' });
  p.lbl(8.5, 1.45, 'PERQUISIZIONE');
  p.lbl(8.9, 5.3, 'POSTO AGENTE');
  p.lbl(8.75, 5.98, 'VISITATORI');
  p.lbl(9.38, 6.55, 'METAL DET.', { cls: 'sm' });
  p.mk(1, 2.35, 2.3); p.mk(2, 7.12, 4.4); p.mk(3, 8.0, 2.4); p.mk(4, 9.6, 7.3);
  p.dimH(0, 7.5, '7,50'); p.dimH(7.5, 10, '2,50'); p.dimV(0, 8, '8,00');
  add({
    id: 'tav-08', num: '08', name: 'Sala colloqui', meta: '10,00 × 8,00 m · sala 7,50 × 8,00 m · h 3,00 m',
    aria: 'Pianta della sala colloqui con sei tavoli, posto agente dietro un vetro, stanza di perquisizione per i detenuti e ingresso visitatori con metal detector',
    real: 'Dal 2000 il regolamento italiano prevede tavoli senza vetro divisorio, con il solo controllo visivo dell’agente. Detenuti e familiari entrano da porte opposte; il detenuto (sgabello pieno) viene perquisito prima di rientrare.',
    hooks: ['Tavoli: il punto in cui un complice esterno può passare un oggetto.', 'Vetro del posto agente: una linea di vista da interrompere al momento giusto.', 'Perquisizione: quello che si porta via va nascosto prima di questa stanza.', 'Uscita dei visitatori: l’unica porta dell’istituto pensata per far uscire dei civili.'],
  }, p);
}

/* ---------- TAV 09 · Cortile passeggi ---------- */
{
  const p = new P(20, 14, 39, { mr: 34 });
  const T = 0.5;
  p.zone(17.85, 2.55, 1.9, 2.5, 'zone-blind');
  p.H(0, 0, 20, T); p.V(0, 0, 14, T); p.V(20, 0, 14, T);
  p.H(14, 0, 20, T, [{ a: 3.0, b: 4.2, k: 'bd', h: 's', s: -1 }]);
  p.V(17.6, 0, 2.4, TI, [{ a: 0.4, b: 2.0, k: 'gl' }]);
  p.H(2.4, 17.6, 20, TI, [{ a: 18.0, b: 19.6, k: 'gl' }]);
  p.rect(0.4, 0.4, 3.2, 6.2, 'fl dash'); p.rect(0.5, 1.4, 0.45, 4.0);
  p.rect(6, 2.6, 9, 6.6, 'fl'); p.line([[10.5, 2.6], [10.5, 9.2]]); p.circ(10.5, 5.9, 1.2, 'fl');
  p.rect(6, 4.9, 1.2, 2.0, 'fl'); p.rect(13.8, 4.9, 1.2, 2.0, 'fl');
  p.line([[1.0, 9.6], [3.0, 9.6]], 'fl thick'); p.circ(1.0, 9.6, 0.09); p.circ(3.0, 9.6, 0.09);
  p.sink(10.5, 13.75, 180);
  p.vent(15.8, 11.2, 0.9, 0.9);
  p.duct([[16.7, 11.65], [20.6, 11.65]]);
  p.cam(18.3, 2.05, 148, 9.5, 52); p.cam(0.55, 13.45, -38, 8, 46);
  p.lbl(18.8, 1.3, 'GARITTA');
  p.lbl(18.8, 3.55, 'ANGOLO', { cls: 'sm' }); p.lbl(18.8, 3.95, 'CIECO', { cls: 'sm' });
  p.lbl(2.3, 3.4, 'TETTOIA', { rot: -90 });
  p.lbl(10.5, 10.0, 'CAMPO DA CALCETTO');
  p.lbl(2.0, 10.15, 'SBARRA TRAZIONI', { cls: 'sm' });
  p.lbl(10.5, 12.9, 'FONTANELLA', { cls: 'sm' });
  p.lbl(16.25, 12.55, 'TOMBINO', { cls: 'sm' });
  p.lbl(6.3, 13.2, 'DALLA SEZIONE', { cls: 'sm' });
  p.mk(1, 15.35, 10.85); p.mk(2, 18.8, 4.6); p.mk(3, 4.75, 13.2); p.mk(4, 2.3, 0.95);
  p.dimH(0, 20, '20,00'); p.dimV(0, 14, '14,00');
  add({
    id: 'tav-09', num: '09', name: 'Cortile passeggi', meta: '20,00 × 14,00 m · muro cieco alto 5–6 m · a cielo aperto',
    aria: 'Pianta del cortile passeggi con campo da calcetto, tettoia, garitta di sorveglianza in un angolo, tombino di scolo e porta dalla sezione',
    real: 'Il “passeggio” è un cortile chiuso da muri ciechi, sorvegliato dalla garitta e spesso coperto da una rete contro i lanci. Tettoia, panca e fontanella sono tutto l’arredo. Si esce solo nelle ore d’aria.',
    hooks: ['Tombino di scolo: accesso alla rete di drenaggio che passa sotto il muro.', 'Angolo cieco sotto la garitta: la sentinella non vede la base della propria torretta.', 'Porta dalla sezione: aperta solo nell’ora d’aria, scandisce il tempo della stanza.', 'Tettoia: per salirci serve una scaletta umana di più giocatori.'],
  }, p);
}

/* ---------- TAV 10 · Officina ---------- */
{
  const p = new P(12, 8, 60);
  p.H(0, 0, 12, TE, [{ a: 1, b: 3, k: 'w' }, { a: 4.5, b: 6.5, k: 'w' }]);
  p.H(8, 0, 12, TE, [{ a: 0.8, b: 1.9, k: 'bd', h: 's', s: -1 }]);
  p.V(0, 0, 8, TE); p.V(12, 0, 8, TE, [{ a: 3.5, b: 5.2, k: 'r' }]);
  p.V(8.5, 0, 3, TP, [{ a: 0.1, b: 3, k: 'g' }]);
  p.H(3, 8.5, 12, TP, [{ a: 8.5, b: 9.3, k: 'g' }, { a: 9.3, b: 10.2, k: 'd', h: 's', s: 1, sec: true }, { a: 10.2, b: 11.9, k: 'g' }]);
  p.V(9, 5.6, 8, TI, [{ a: 6.4, b: 7.3, k: 'd', h: 's', s: -1 }]);
  p.H(5.6, 9, 12, TI, [{ a: 9.5, b: 11.5, k: 'gl' }]);
  for (const [x, y] of [[1.3, 1.9], [4.7, 1.9], [1.3, 4.3], [4.7, 4.3]]) {
    p.rect(x, y, 2.4, 0.9); p.rect(x + 0.15, y + 0.12, 0.35, 0.25, 'f heavy');
    p.circ(x + 0.7, y + 1.22, 0.17); p.circ(x + 1.7, y + 1.22, 0.17);
  }
  p.machine(3.0, 6.9, 0.7, 0.7); p.machine(4.3, 6.8, 0.8, 0.8); p.machine(5.7, 6.9, 0.65, 0.7); p.rect(7.0, 6.8, 1.0, 0.8);
  p.rect(0.28, 1.0, 0.5, 4.4); p.rect(0.24, 6.1, 0.2, 0.8, 'f heavy');
  p.rect(8.9, 0.28, 2.8, 0.2, 'f heavy'); p.rect(11.3, 0.8, 0.45, 1.8);
  p.rect(10.3, 3.75, 1.0, 1.0);
  p.rect(10.2, 6.5, 1.4, 0.7); p.circ(10.9, 6.2, 0.2);
  p.lbl(4.2, 3.95, 'OFFICINA · 4 BANCHI');
  p.lbl(1.0, 3.2, 'SCAFFALE MATERIALI', { rot: -90 });
  p.lbl(5.4, 6.55, 'MACCHINE UTENSILI', { cls: 'sm' });
  p.lbl(10.2, 1.9, 'GABBIA ATTREZZI');
  p.lbl(10.3, 0.75, 'PANNELLO SAGOME', { cls: 'sm' });
  p.lbl(10.55, 7.65, 'CAPO D’ARTE');
  p.lbl(10.6, 5.2, 'CARICO MATERIALI', { cls: 'sm' });
  p.mk(1, 9.4, 1.2); p.mk(2, 6.55, 7.2); p.mk(3, 11.6, 4.3); p.mk(4, 0.85, 6.5);
  p.dimH(0, 8.5, '8,50'); p.dimH(8.5, 12, '3,50'); p.dimV(0, 8, '8,00');
  add({
    id: 'tav-10', num: '10', name: 'Officina', meta: '12,00 × 8,00 m · gabbia attrezzi 3,50 × 3,00 m · h 4,00 m',
    aria: 'Pianta dell’officina con quattro banchi da lavoro, macchine utensili, gabbia attrezzi in rete, ufficio del capo d’arte e serranda per i materiali',
    real: 'Laboratorio di falegnameria o carpenteria seguito da un capo d’arte. Ogni attrezzo esce dalla gabbia contro firma e torna sul pannello a sagome prima che qualcuno lasci la stanza: è il posto con più oggetti utili e più conteggi.',
    hooks: ['Gabbia attrezzi: seghetto, cacciaviti, tronchese. Il pannello a sagome rivela cosa manca.', 'Macchine utensili: fabbricare una chiave. Il rumore copre quello che succede altrove.', 'Serranda dei materiali verso il cortile di servizio.', 'Quadro elettrico: togliere corrente fa uscire il capo d’arte dal suo ufficio.'],
  }, p);
}

/* ---------- TAV 11 · Centrale termica ---------- */
{
  const p = new P(8, 6, 76, { mr: 44 });
  p.H(0, 0, 8, TE); p.V(0, 0, 6, TE); p.V(8, 0, 6, TE);
  p.H(6, 0, 8, TE, [{ a: 6.2, b: 7.3, k: 'd', h: 'e', s: -1, sec: true }]);
  p.machine(0.6, 0.5, 1.3, 1.6, 0.3); p.machine(2.3, 0.5, 1.3, 1.6, 0.3);
  p.circ(4.7, 1.2, 0.55); p.circ(6.0, 1.2, 0.55);
  p.line([[1.25, 2.1], [1.25, 2.6], [6.6, 2.6], [6.6, 3.4]], 'fl thick');
  p.line([[2.95, 2.1], [2.95, 2.6]], 'fl thick'); p.line([[4.7, 1.75], [4.7, 2.6]], 'fl thick'); p.line([[6.0, 1.75], [6.0, 2.6]], 'fl thick');
  p.rect(0.24, 3.0, 0.3, 2.3, 'f heavy');
  p.rect(1.6, 4.0, 2.2, 1.2); p.rect(1.75, 4.15, 0.7, 0.9, 'fl');
  p.rect(4.3, 5.25, 1.3, 0.5);
  p.vent(6.1, 3.4, 1.0, 1.0);
  p.duct([[7.1, 3.9], [8.5, 3.9]]);
  p.vent(7.8, 0.7, 0.4, 1.1);
  p.lbl(1.25, 1.85, 'CALDAIA 1', { cls: 'sm' }); p.lbl(2.95, 1.85, 'CALDAIA 2', { cls: 'sm' });
  p.lbl(5.35, 0.42, 'ACCUMULI');
  p.lbl(3.6, 3.1, 'CENTRALE TERMICA');
  p.lbl(0.78, 4.15, 'QUADRO GENERALE', { rot: -90 });
  p.lbl(2.95, 5.45, 'GRUPPO ELETTROGENO', { cls: 'sm' });
  p.lbl(4.95, 5.1, 'CENTRALINA ALLARMI', { cls: 'sm' });
  p.lbl(6.6, 4.65, 'BOTOLA', { cls: 'sm' });
  p.lbl(8.28, 4.8, 'CUNICOLO', { cls: 'sm', rot: -90 });
  p.mk(1, 1.2, 3.35); p.mk(2, 4.1, 4.25); p.mk(3, 5.75, 3.6); p.mk(4, 7.4, 1.25);
  p.dimH(0, 8, '8,00'); p.dimV(0, 6, '6,00');
  add({
    id: 'tav-11', num: '11', name: 'Centrale termica', meta: '8,00 × 6,00 m · seminterrato · h 3,50 m',
    aria: 'Pianta della centrale termica con due caldaie, accumuli, quadro elettrico generale, gruppo elettrogeno, centralina allarmi e botola del cunicolo impianti',
    real: 'Caldaie, accumuli, quadro generale e gruppo elettrogeno in un locale dove i detenuti non entrano mai. Da qui partono i cunicoli degli impianti che corrono sotto i padiglioni; i tecnici esterni hanno una chiave propria.',
    hooks: ['Quadro generale: togliere corrente a telecamere e serrature elettriche.', 'Gruppo elettrogeno: riparte da solo dopo pochi secondi, va sabotato prima del quadro.', 'Botola del cunicolo impianti: passaggio verso lavanderia e cucina.', 'Griglia di ventilazione sul muro esterno.'],
  }, p);
}

/* ---------- TAV 12 · Block house ---------- */
{
  const p = new P(14, 10, 52, { mb: 62 });
  p.H(0, 0, 14, TE, [{ a: 0.8, b: 4.2, k: 'r' }, { a: 11.2, b: 12.3, k: 'g' }]);
  p.H(10, 0, 14, TE, [{ a: 0.8, b: 4.2, k: 'r' }, { a: 11.2, b: 12.3, k: 'd', h: 's', s: -1, sec: true }]);
  p.V(0, 0, 10, TE); p.V(14, 0, 10, TE);
  p.V(5, 0, 10, TI, [{ a: 3.2, b: 6.2, k: 'gl' }]);
  p.V(9.5, 0, 10, TI, [{ a: 3.2, b: 5.4, k: 'gl' }, { a: 6.0, b: 6.9, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(2.4, 5, 9.5, TI, [{ a: 6.0, b: 6.9, k: 'd', h: 's', s: -1, sec: true }]);
  p.H(7.6, 5, 9.5, TI, [{ a: 7.4, b: 8.3, k: 'd', h: 's', s: 1 }]);
  p.H(5.6, 9.5, 14, TP, [{ a: 9.6, b: 13.9, k: 'g' }]);
  // carraia
  p.rect(1.5, 3.0, 2.0, 5.2, 'fl dash'); p.rect(1.6, 3.1, 1.8, 1.3, 'fl dash');
  // armeria
  p.rect(5.3, 0.32, 3.9, 0.4, 'f heavy'); p.rect(8.65, 1.05, 0.6, 1.0, 'f heavy');
  // corpo di guardia
  p.rect(5.25, 3.3, 0.8, 2.8); p.circ(6.45, 4.7, 0.2);
  p.rect(8.5, 3.3, 0.75, 2.0); p.circ(8.1, 4.3, 0.2);
  p.rect(5.3, 6.95, 1.3, 0.3, 'f heavy');
  // casellario
  p.rect(5.3, 9.3, 3.9, 0.4); p.rect(5.3, 8.0, 0.4, 1.2);
  // passo pedonale
  p.rect(11.3, 7.3, 0.1, 0.5, 'f heavy'); p.rect(12.1, 7.3, 0.1, 0.5, 'f heavy');
  p.line([[11.4, 7.55], [12.1, 7.55]], 'fl dash');
  p.rect(12.75, 6.4, 0.7, 2.0);
  p.rect(9.75, 8.2, 0.45, 1.4);
  p.cam(0.4, 0.4, 62, 4.6, 50); p.cam(13.6, 9.6, 238, 4, 50);
  p.lbl(2.5, 1.5, 'PORTA CARRAIA');
  p.lbl(2.5, 0.72, 'LATO INTERNO', { cls: 'sm' }); p.lbl(11.75, 0.72, 'LATO INTERNO', { cls: 'sm' });
  p.lbl(2.5, 5.9, 'FURGONE', { cls: 'sm' });
  p.lbl(7.6, 1.5, 'ARMERIA');
  p.lbl(7.3, 6.55, 'CORPO DI GUARDIA');
  p.lbl(6.75, 8.9, 'CASELLARIO');
  p.lbl(11.75, 2.9, 'PASSO PEDONALE');
  p.lbl(11.75, 6.95, 'METAL DET.', { cls: 'sm' });
  p.lbl(13.1, 6.2, 'RAGGI X', { cls: 'sm' });
  p.lbl(7.0, 10.75, 'STRADA');
  p.mk(1, 4.2, 7.0); p.mk(2, 6.85, 3.65); p.mk(3, 5.6, 1.35); p.mk(4, 8.85, 8.85); p.mk(5, 12.95, 9.3);
  p.dimH(0, 5, '5,00'); p.dimH(5, 9.5, '4,50'); p.dimH(9.5, 14, '4,50'); p.dimV(0, 10, '10,00');
  add({
    id: 'tav-12', num: '12', name: 'Block house', meta: '14,00 × 10,00 m · carraia 5,00 × 10,00 m · h 4,50 m in carraia',
    aria: 'Pianta dell’ingresso dell’istituto: porta carraia a due cancelli, corpo di guardia centrale con armeria e casellario, passo pedonale con metal detector',
    real: 'L’ingresso dell’istituto. Porta carraia a due cancelli per i veicoli, passo pedonale con metal detector e, in mezzo, il corpo di guardia che comanda entrambi. Qui stanno anche l’armeria e il casellario, il deposito degli effetti personali dei detenuti.',
    hooks: ['Furgone in carraia: viene ispezionato fra i due cancelli. È la fuga classica, e la più controllata.', 'Console del corpo di guardia: apre un cancello alla volta, mai due insieme.', 'Armeria, sempre chiusa: funziona meglio come diversivo che come obiettivo.', 'Casellario: gli abiti civili e i documenti dei quattro giocatori.', 'Porta pedonale sulla strada: l’ultima.'],
  }, p);
}

/* ---------- TAV 00 · Planimetria generale ---------- */
let siteSvg, siteW;
{
  const p = new P(64, 50, 12, { grid: false, unit: 5, ml: 30, mt: 44, mr: 30 });
  const T = 0.8;
  p.H(0, 0, 64, T); p.V(0, 0, 50, T); p.V(64, 0, 50, T);
  p.H(50, 0, 64, T, [{ a: 26.8, b: 30.2, k: 'r' }, { a: 37.2, b: 38.3, k: 'o' }]);
  p.raw('zone', `<rect class="fence" x="${f(p.X(3.2))}" y="${f(p.Y(3.2))}" width="${f(57.6 * 12)}" height="${f(43.6 * 12)}"/>`);
  const corr = [
    [[32, 11.7], [34, 11.7]], [[18, 11.7], [23, 11.7]], [[26, 14.4], [26, 17]], [[27, 24], [27, 27]],
    [[29.5, 22], [31, 22]], [[46, 17.4], [46, 19.5]], [[33, 35], [33, 40]], [[22, 31], [24, 31]],
    [[15, 34], [15, 36]], [[16, 26], [16, 28]], [[24.5, 43], [26, 43]], [[40, 43], [44, 43]],
    [[33, 36.5], [42, 36.5], [42, 39.5], [44, 39.5]],
  ];
  for (const c of corr) p.line(c, 'corr', 'zone');
  for (const [x, y] of [[-0.4, -0.4], [61.4, -0.4], [-0.4, 47.4], [61.4, 47.4]]) p.rect(x, y, 3, 3, 'garitta');
  const blocks = [
    ['02', 'SEZIONE DETENTIVA', 34, 6, 24, 11.4], ['04', 'SALA REGIA', 23, 9.2, 9, 5.2], ['05', 'MENSA E CUCINA', 8, 6, 10, 20],
    ['09', 'CORTILE PASSEGGI', 38, 19.5, 20, 14], ['03', 'ISOLAM.', 31, 19.5, 5, 5.6], ['07', 'INFERMERIA', 19.5, 17, 10, 7],
    ['10', 'OFFICINA', 24, 27, 12, 8], ['11', 'C. TERMICA', 14, 28, 8, 6], ['06', 'LAVANDERIA', 7, 36, 9, 7],
    ['08', 'COLLOQUI', 44, 37, 10, 8], ['12', 'BLOCK HOUSE', 26, 40, 14, 10],
  ];
  const tag = (num, cx, cy) => `<rect class="tag-bg" x="${f(cx - 13)}" y="${f(cy - 9)}" width="26" height="17"/><text class="tag-t" x="${f(cx)}" y="${f(cy + 4)}" text-anchor="middle">${num}</text>`;
  for (const [num, name, x, y, w, h] of blocks) {
    const cx = p.X(x + w / 2), cy = p.Y(y + h / 2);
    const yard = num === '09' ? ' yard' : '';
    p.raw('furn', `<a href="#tav-${num}"><rect class="blk${yard}" x="${f(p.X(x))}" y="${f(p.Y(y))}" width="${f(w * 12)}" height="${f(h * 12)}"/>${num === '02' ? `<rect class="zone-you" x="${f(p.X(43))}" y="${f(p.Y(6))}" width="36" height="${f(4.2 * 12)}"/>` : ''}${tag(num, cx, cy - 7)}<text class="lbl blkname" x="${f(cx)}" y="${f(cy + 17)}" text-anchor="middle">${name}</text></a>`);
  }
  p.raw('furn', `<a href="#tav-01">${tag('01', p.X(44.5), p.Y(7.9))}</a>`);
  p.rect(17.5, 38, 7, 8, 'blk minor');
  p.lbl(21, 41.8, 'DIREZIONE', { cls: 'blkname' }); p.lbl(21, 43.0, 'MATRICOLA', { cls: 'blkname' });
  p.lbl(32, -0.9, 'MURO DI CINTA · h 6–7 m');
  p.lbl(32, 2.3, 'INTERCINTA · FASCIA DI RONDA', { cls: 'sm' });
  p.lbl(1.5, 4.6, 'GARITTA', { cls: 'sm', anchor: 'start' });
  p.lbl(28.5, 51.6, 'CARRAIA', { cls: 'sm' }); p.lbl(37.75, 51.6, 'PEDONI', { cls: 'sm' });
  p.lbl(52, 51.6, 'STRADA');
  siteSvg = p.svg('Planimetria generale schematica dell’istituto: undici corpi dentro il muro di cinta, collegati da corridoi, con il block house sul lato strada');
  siteW = p.W;
}

/* ---------- HTML ---------- */
const sheetHtml = s => `
<article class="sheet${s.W <= 500 ? ' sheet--side' : ''}" id="${s.id}">
  <header class="sheet-head">
    <span class="tavno">TAV. ${s.num}</span>
    <h2>${esc(s.name)}</h2>
    <p class="meta">${esc(s.meta)}</p>
  </header>
  <div class="sheet-body">
    <figure class="plan-wrap"><div class="plan-scroll">${s.svg}</div></figure>
    <div class="notes">
      <section><h3>Com’è nella realtà</h3><p>${esc(s.real)}</p></section>
      <section><h3>Agganci di gioco</h3><ol class="hooks">${s.hooks.map(h => `<li>${esc(h)}</li>`).join('')}</ol></section>
    </div>
  </div>
</article>`;

const leg = (svg, label) => `<li><svg viewBox="0 0 56 26" width="56" height="26" aria-hidden="true">${svg}</svg><span>${label}</span></li>`;
const legend = [
  leg('<rect class="wall" x="4" y="8" width="48" height="10"/>', 'Muro in cemento armato'),
  leg('<rect class="wall" x="2" y="19" width="10" height="5"/><rect class="wall" x="34" y="19" width="20" height="5"/><path class="door-arc" d="M12 1A20 20 0 0 1 32 21"/><line class="door-leaf sec" x1="12" y1="21" x2="12" y2="1"/>', 'Porta blindata (blindo)'),
  leg('<g class="bars"><line x1="4" y1="13" x2="52" y2="13"/><circle cx="4" cy="13" r="1.5"/><circle cx="12" cy="13" r="1.5"/><circle cx="20" cy="13" r="1.5"/><circle cx="28" cy="13" r="1.5"/><circle cx="36" cy="13" r="1.5"/><circle cx="44" cy="13" r="1.5"/><circle cx="52" cy="13" r="1.5"/></g>', 'Cancello o parete a sbarre'),
  leg('<rect class="wall" x="2" y="8" width="8" height="10"/><rect class="wall" x="46" y="8" width="8" height="10"/><rect class="win" x="10" y="8" width="36" height="10"/><g class="bars"><line x1="12" y1="13" x2="44" y2="13"/><circle cx="12" cy="13" r="1.5"/><circle cx="20" cy="13" r="1.5"/><circle cx="28" cy="13" r="1.5"/><circle cx="36" cy="13" r="1.5"/><circle cx="44" cy="13" r="1.5"/></g>', 'Finestra con inferriata'),
  leg('<line class="glass" x1="4" y1="11" x2="52" y2="11"/><line class="glass" x1="4" y1="15" x2="52" y2="15"/>', 'Vetro blindato'),
  leg('<line class="roller" x1="4" y1="13" x2="52" y2="13"/>', 'Serranda o cancello carraio'),
  leg('<path class="cam-cone" d="M8 13L50 3A44 44 0 0 1 50 23Z"/><circle class="cam-body" cx="8" cy="13" r="4"/>', 'Telecamera e campo visivo'),
  leg('<rect class="vent" x="4" y="6" width="16" height="14"/><line class="vent-l" x1="9" y1="6" x2="9" y2="20"/><line class="vent-l" x1="14" y1="6" x2="14" y2="20"/><polyline class="duct" points="20,13 52,13"/>', 'Griglia, condotto, cunicolo'),
  leg('<g class="mk"><circle cx="28" cy="13" r="9.5"/><text x="28" y="16.8" text-anchor="middle">1</text></g>', 'Aggancio di gioco, vedi note'),
  leg('<circle class="griddot" cx="10" cy="13" r="1.2"/><circle class="griddot" cx="28" cy="13" r="1.2"/><circle class="griddot" cx="46" cy="13" r="1.2"/>', 'Griglia a punti: 1 m'),
].join('');

const index = sheets.map(s => `<li><a href="#${s.id}"><span class="ix-n">${s.num}</span><span class="ix-t">${esc(s.name)}</span></a></li>`).join('');

const css = fs.readFileSync(path.join(__dirname, 'style.css'), 'utf8');

const html = `<title>Planimetrie del carcere</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Big+Shoulders+Display:wght@600;800&family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:wght@400;500;600&display=swap">
<style>
${css}
</style>
<div class="page">
<header class="top">
  <p class="eyebrow">Level design · escape room cooperativa per 4</p>
  <h1>Planimetrie del carcere</h1>
  <p class="lead">Dodici stanze e una planimetria generale, disegnate con quote reali in metri e con i nomi che si usano negli istituti italiani. Ogni tavola segna i punti che si prestano a un enigma o a un passaggio per quattro giocatori.</p>
  <dl class="brief">
    <div><dt>Scala di gioco</dt><dd>Le quote sono quelle vere. Con la camera in terza persona e quattro personaggi conviene scalare tutto di 1,3–1,5×, o almeno portare i corridoi a 2,5 m e le porte a 1,2 m.</dd></div>
    <div><dt>Soffitti</dt><dd>Le altezze reali stanno fra 3 e 3,5 m. Sotto i 3 m la camera alle spalle entra nel soffitto: 3,2 m è un buon minimo di gioco.</dd></div>
    <div><dt>Orientamento</dt><dd>Ogni tavola è girata per leggersi bene, non allineata al nord. La planimetria generale mostra dove sta ogni stanza e come si collega alle altre.</dd></div>
  </dl>
</header>

<section class="legend" aria-label="Legenda dei simboli">
  <h3>Legenda</h3>
  <ul>${legend}</ul>
</section>

<article class="sheet" id="tav-00">
  <header class="sheet-head">
    <span class="tavno">TAV. 00</span>
    <h2>Planimetria generale</h2>
    <p class="meta">lotto 64 × 50 m · muro di cinta con quattro garitte · schema dei collegamenti</p>
  </header>
  <div class="sheet-body">
    <figure class="plan-wrap"><div class="plan-scroll">${siteSvg}</div></figure>
    <div class="notes">
      <section><h3>Come si legge</h3><p>Ogni corpo porta il numero della sua tavola: toccalo per aprirla. Le fasce grigie sono i corridoi di collegamento, la linea tratteggiata è la recinzione interna. Fra questa e il muro di cinta corre l’intercinta, la fascia di ronda sorvegliata dalle garitte.</p></section>
      <section><h3>Percorso di fuga tipo</h3><p>Cella e sezione (01, 02), bussola della sala regia (04), poi una delle tre vie di servizio: cucina (05), lavanderia (06) o centrale termica (11), collegate dal cunicolo impianti. Tutte finiscono al block house (12), dove ci sono abiti civili e l’ultima porta.</p></section>
    </div>
  </div>
  <nav class="index" aria-label="Indice delle tavole"><ol>${index}</ol></nav>
</article>

${sheets.map(sheetHtml).join('\n')}
</div>
`;
const out = path.join(__dirname, 'planimetrie-carcere.html');
fs.writeFileSync(out, html);
console.log('ok', out, html.length, sheets.map(s => s.num + ':' + s.W).join(' '), 'site', siteW);
