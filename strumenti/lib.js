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
    this.ox = o.ox ?? 0; this.oy = o.oy ?? 0; this.pad = o.pad;
    // geometria in metri, per chi deve muovere qualcuno dentro la pianta (simulazione delle routine)
    this.geo = { walls: [], ops: [], furn: [], circ: [], zones: [], cams: [] };
  }
  X(v) { return this.ml + (v - this.ox) * this.S; }
  Y(v) { return this.mt + (v - this.oy) * this.S; }
  get W() { return Math.round(this.ml + this.w * this.S + this.mr); }
  get Hpx() { return Math.round(this.mt + this.h * this.S + this.mb); }
  raw(layer, s) { this.L[layer].push(s); }
  pt(ax, c, al, ac = 0) { return ax === 'h' ? [this.X(al), this.Y(c) + ac * this.S] : [this.X(c) + ac * this.S, this.Y(al)]; }

  zone(x, y, w, h, cls) {
    this.geo.zones.push([x, y, w, h, cls]);
    this.raw('zone', `<rect class="${cls}" x="${f(this.X(x))}" y="${f(this.Y(y))}" width="${f(w * this.S)}" height="${f(h * this.S)}"/>`); }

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
      this.geo.walls.push([x, y, w, h]);
      this.raw('wall', `<rect class="wall" x="${f(this.X(x))}" y="${f(this.Y(y))}" width="${f(w * this.S)}" height="${f(h * this.S)}"/>`);
    }
    for (const o of ops) { this.geo.ops.push({ ax, c, a: o.a, b: o.b, k: o.k, t, h: o.h, s: o.s, sec: o.sec }); this._op(ax, c, t, o); }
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

  // inferriata fra un corridoio e una stanza (strumenti/inferriate.js): solo un segno sopra il muro, p.geo non cambia
  inferriata(ax, c, t, a, b, alta) {
    const [x, y] = this.pt(ax, c, a, -t / 2), w = b - a, S = this.S;
    const [ww, hh] = ax === 'h' ? [w * S, t * S] : [t * S, w * S];
    this.raw('open', `<rect class="win inf${alta ? ' alta' : ''}" x="${f(x)}" y="${f(y)}" width="${f(ww)}" height="${f(hh)}"/>${alta ? '' : this._bars(ax, c, a + 0.06, b - 0.06)}`);
  }
  // un segno che non entra nella geometria (estintori, cestini: le cose di tutti i giorni del gioco)
  segno(x, y, r, cls) { this.raw('open', `<circle class="${cls}" cx="${f(this.X(x))}" cy="${f(this.Y(y))}" r="${f(Math.max(2.2, r * this.S))}"/>`); }

  rect(x, y, w, h, cls = 'f', layer = 'furn') {
    (layer === 'zone' ? this.geo.zones : this.geo.furn).push([x, y, w, h, cls]);
    this.raw(layer, `<rect class="${cls}" x="${f(this.X(x))}" y="${f(this.Y(y))}" width="${f(w * this.S)}" height="${f(h * this.S)}"/>`); }
  circ(x, y, r, cls = 'f') {
    this.geo.circ.push([x, y, r, cls]);
    this.raw('furn', `<circle class="${cls}" cx="${f(this.X(x))}" cy="${f(this.Y(y))}" r="${f(r * this.S)}"/>`); }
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
    this.geo.cams.push([x, y, dir, range, spread]);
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
    const by = this.mt + this.h * S + this.mb - 18, bx = this.ml;
    let bar = `<g class="dim scale"><rect class="sb1" x="${f(bx)}" y="${f(by)}" width="${f(u * S)}" height="4"/><rect class="sb2" x="${f(bx + u * S)}" y="${f(by)}" width="${f(u * S)}" height="4"/>`;
    bar += `<text x="${f(bx)}" y="${f(by + 15)}" text-anchor="middle">0</text><text x="${f(bx + u * S)}" y="${f(by + 15)}" text-anchor="middle">${u}</text><text x="${f(bx + 2 * u * S)}" y="${f(by + 15)}" text-anchor="middle">${2 * u} m</text></g>`;
    const g = this.grid ? `<defs><pattern id="grid${this.id}" x="${f(this.X(0) - S / 2)}" y="${f(this.Y(0) - S / 2)}" width="${S}" height="${S}" patternUnits="userSpaceOnUse"><circle class="griddot" cx="${S / 2}" cy="${S / 2}" r="0.9"/></pattern></defs><rect x="${this.ml}" y="${this.mt}" width="${f(this.w * S)}" height="${f(this.h * S)}" fill="url(#grid${this.id})"/>` : '';
    const lay = k => this.L[k].join('');
    const inner = ['zone', 'wall', 'furn', 'open', 'cam', 'duct'].map(lay).join('\n');
    const pd = (this.pad ?? 0) * S;
    const body = (this.pad != null ? `<clipPath id="clip${this.id}"><rect x="${f(this.ml - pd)}" y="${f(this.mt - pd)}" width="${f(this.w * S + 2 * pd)}" height="${f(this.h * S + 2 * pd)}"/></clipPath><g clip-path="url(#clip${this.id})">${inner}</g>` : inner) + ['lbl', 'dim', 'mk'].map(lay).join('\n');
    return `<svg class="plan" viewBox="0 0 ${W} ${H}" width="${W}" height="${H}" style="aspect-ratio:${W}/${H};min-width:min(${W}px,${this.minw || 640}px)" role="img" aria-label="${esc(label)}">${g}${body}${bar}</svg>`;
  }
}


// la pagina completa, da aprire con un doppio clic: il contenuto più l'intestazione minima
const wrap = html => `<!doctype html>
<html lang="it">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<style>body{margin:0;font:14px system-ui,sans-serif}img{max-width:100%}[hidden]{display:none!important}</style>
${html}
</html>
`;
const publish = (name, html) => fs.writeFileSync(path.join(__dirname, '..', 'planimetrie', name), wrap(html));

module.exports = { P, esc, f, TE, TI, TP, wrap, publish };
