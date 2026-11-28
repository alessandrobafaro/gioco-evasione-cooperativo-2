// Vie di fuga: ogni via è una sequenza di tavole, una per passo, ritagliate dalle piante di gen2.js.
// Coordinate in metri di edificio, come in gen2.js e gen3.js.
const fs = require('fs');
const path = require('path');
const { esc, f, publish } = require('./lib.js');
const { floors, S } = require('./gen2.js');

const ML = 52, MT = 40;
const X = v => ML + v * S, Y = v => MT + v * S;
const LV = {
  s: { id: 'sotterraneo', code: 'S', name: 'Sotterraneo', q: '−3,50' },
  pt: { id: 'pt', code: 'PT', name: 'Piano terra', q: '±0,00' },
  t: { id: 'tetto', code: 'T', name: 'Tetti', q: '+3,50 / +7,00' },
};

// le piante, una volta sola, senza quote né agganci numerati: le tavole le richiamano con <use>
const symbols = Object.entries(LV).map(([k, lv]) => {
  const p = floors.find(o => o.id === lv.id).p;
  p.L.mk = []; p.L.dim = [];
  lv.W = p.W; lv.H = p.Hpx;
  const inner = p.svg('').replace(/^<svg[^>]*>/, '').replace(/<\/svg>$/, '').replace(/<g class="dim scale">.*?<\/g>/s, '');
  return `<symbol id="lv-${k}" viewBox="0 0 ${p.W} ${p.Hpx}">${inner}</symbol>`;
}).join('\n');

/* ---------- disegno di una tavola ---------- */
class G {
  constructor(lv, crop, wide) {
    this.lv = lv; this.crop = crop; this.wide = wide;
    const [a, b, c, d] = crop;
    this.x0 = X(a); this.y0 = Y(b); this.cw = (c - a) * S; this.ch = (d - b) * S;
    const maxW = wide ? 1000 : 470, maxH = wide ? 470 : 560;
    this.z = Math.min(maxW / this.cw, maxH / this.ch, 1.6);
    this.k = 1 / this.z;
    this.lines = []; this.marks = []; this.labels = [];
  }
  d(pts, gap = 0) {
    const P = pts.map(([x, y]) => [X(x), Y(y)]);
    if (gap) {
      const [x1, y1] = P[P.length - 2], [x2, y2] = P[P.length - 1], L = Math.hypot(x2 - x1, y2 - y1) || 1;
      P[P.length - 1] = [x2 - (x2 - x1) / L * gap, y2 - (y2 - y1) / L * gap];
    }
    const r = 7 * this.k;
    let s = `M${f(P[0][0])} ${f(P[0][1])}`;
    for (let i = 1; i < P.length - 1; i++) {
      const [px, py] = P[i - 1], [cx, cy] = P[i], [nx, ny] = P[i + 1];
      const l1 = Math.hypot(cx - px, cy - py) || 1, l2 = Math.hypot(nx - cx, ny - cy) || 1, rr = Math.min(r, l1 / 2, l2 / 2);
      s += `L${f(cx - (cx - px) / l1 * rr)} ${f(cy - (cy - py) / l1 * rr)}Q${f(cx)} ${f(cy)} ${f(cx + (nx - cx) / l2 * rr)} ${f(cy + (ny - cy) / l2 * rr)}`;
    }
    const e = P[P.length - 1];
    return s + `L${f(e[0])} ${f(e[1])}`;
  }
  _line(pts, cls, o = {}) {
    const k = this.k, d = this.d(pts, o.gap ? o.gap * k : 0), w = (o.w ?? 2.6) * k;
    const dash = o.dash ? ` stroke-dasharray="${f(o.dash[0] * k)} ${f(o.dash[1] * k)}"` : '';
    this.lines.push(`<path class="rt-halo" d="${d}" stroke-width="${f(w + 4 * k)}"/><path class="${cls}" d="${d}" stroke-width="${f(w)}"${dash} marker-end="url(#${cls === 'rt-npc' ? 'ah-n' : 'ah-a'})"/>`);
  }
  // percorso di un giocatore: con `who` mette il segnalino in fondo
  walk(pts, o = {}) {
    this._line(pts, 'rt-walk', { gap: o.who ? 13 : (o.gap ?? 0) });
    if (o.who) this.tok(o.who, ...pts[pts.length - 1], o);
    return this;
  }
  obj(pts, o = {}) { this._line(pts, 'rt-obj', { dash: [2, 6], w: 2.4, gap: o.gap ?? 0 }); return this; }
  npcPath(pts, who) {
    this._line(pts, 'rt-npc', { dash: [7, 5], w: 2.2, gap: who ? 13 : 0 });
    if (who) this.npc(who, ...pts[pts.length - 1]);
    return this;
  }
  tok(l, x, y, o = {}) {
    const k = this.k, dash = o.hid ? ` stroke-dasharray="${f(3 * k)} ${f(2.4 * k)}"` : '';
    this.marks.push(`<g class="tk${o.hid ? ' hid' : ''}"><circle cx="${f(X(x))}" cy="${f(Y(y))}" r="${f(10 * k)}" stroke-width="${f(1.6 * k)}"${dash}/><text x="${f(X(x))}" y="${f(Y(y) + 4.2 * k)}" text-anchor="middle" font-size="${f(12 * k)}">${l}</text></g>`);
    return this;
  }
  npc(l, x, y) {
    const k = this.k, r = 9 * k;
    this.marks.push(`<g class="np"><rect x="${f(X(x) - r)}" y="${f(Y(y) - r)}" width="${f(2 * r)}" height="${f(2 * r)}" rx="${f(3 * k)}" stroke-width="${f(1.4 * k)}"/><text x="${f(X(x))}" y="${f(Y(y) + 4 * k)}" text-anchor="middle" font-size="${f(11.5 * k)}">${l}</text></g>`);
    return this;
  }
  // etichetta: dx, dy in metri dal punto; a = 'l' (parte dal punto verso destra), 'r' (verso sinistra), 'c'
  chip(x, y, text, o = {}) {
    const k = this.k, fs = 11 * k, w = text.length * fs * 0.602 + 12 * k, h = 19 * k;
    const dx = o.dx ?? 0, dy = o.dy ?? 0, a = o.a ?? 'l';
    const ax = X(x + dx), ay = Y(y + dy);
    const m = 3 * k, cl = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
    const rx = cl(a === 'l' ? ax : a === 'r' ? ax - w : ax - w / 2, this.x0 + m, this.x0 + this.cw - w - m);
    const ry = cl(ay - h / 2, this.y0 + m, this.y0 + this.ch - h - m), cy = ry + h / 2;
    let s = `<g class="chip${o.n ? ' n' : ''}">`;
    if (o.lead) s += `<line x1="${f(X(x))}" y1="${f(Y(y))}" x2="${f(cl(X(x), rx, rx + w))}" y2="${f(cy)}" stroke-width="${f(1.2 * k)}"/>`;
    s += `<rect x="${f(rx)}" y="${f(ry)}" width="${f(w)}" height="${f(h)}" rx="${f(2 * k)}" stroke-width="${f(1.2 * k)}"/><text x="${f(rx + w / 2)}" y="${f(cy + 3.8 * k)}" text-anchor="middle" font-size="${f(fs)}">${esc(text)}</text></g>`;
    this.labels.push(s);
    return this;
  }
  // punto in cui si usa o si prende qualcosa
  act(x, y, text, o = {}) {
    const k = this.k;
    this.lines.push(`<circle class="act" cx="${f(X(x))}" cy="${f(Y(y))}" r="${f((o.r ?? 12) * k)}" stroke-width="${f(1.8 * k)}"/>`);
    if (text) this.chip(x, y, text, { dx: o.dx ?? 1.1, dy: o.dy ?? 0, a: o.a, lead: true });
    return this;
  }
  poo(x, y) { this.marks.push(`<ellipse class="poo" cx="${f(X(x))}" cy="${f(Y(y))}" rx="${f(4.6 * this.k)}" ry="${f(3.4 * this.k)}" stroke-width="${f(1.2 * this.k)}"/>`); return this; }
  box(x, y, w, h, cls) { this.lines.push(`<rect class="${cls}" x="${f(X(x))}" y="${f(Y(y))}" width="${f(w * S)}" height="${f(h * S)}" stroke-width="${f(1.4 * this.k)}"/>`); return this; }
  svg(label) {
    const { x0, y0, cw, ch, z } = this, W = Math.round(cw * z), H = Math.round(ch * z), lv = LV[this.lv];
    return `<svg class="plan" viewBox="${f(x0)} ${f(y0)} ${f(cw)} ${f(ch)}" width="${W}" height="${H}" style="aspect-ratio:${W}/${H}${this.wide ? `;min-width:min(${W}px,640px)` : ''}" role="img" aria-label="${esc(label)}"><use href="#lv-${this.lv}" width="${lv.W}" height="${lv.H}"/>${this.lines.join('')}${this.marks.join('')}${this.labels.join('')}</svg>`;
  }
}

const key = (lv, [a, b, c, d]) => {
  const x = Math.max(0, a), y = Math.max(0, b), w = Math.min(54, c) - x, h = Math.min(44, d) - y;
  return `<span class="key"><svg viewBox="-1 -1 56 46" width="50" height="41" aria-hidden="true"><rect class="kp-out" width="54" height="44"/><rect class="kp-in" x="13" y="12" width="28" height="22"/><rect class="kp-hi" x="${f(x)}" y="${f(y)}" width="${f(w)}" height="${f(h)}"/></svg>${LV[lv].code} ${LV[lv].q}</span>`;
};

const routes = [];
let cur;
const route = o => { cur = { ...o, items: [] }; routes.push(cur); };
const phase = (name, note) => cur.items.push({ phase: name, note });
const step = (o, draw) => {
  const g = new G(o.lv, o.crop, o.wide);
  draw(g);
  const n = cur.items.filter(i => !i.phase).length + 1;
  cur.items.push({ ...o, n, svg: g.svg(`${o.title}. ${o.text[0]}`) });
};

/* ================= 1 · IL CUNICOLO ================= */
route({
  id: 'cunicolo', n: 1, name: 'Il cunicolo',
  trick: 'Sotto il carcere corre un cunicolo che arriva alla portineria. Per uscirne servono tre cose: un attrezzo dell’officina per togliere la botola, la chiave del generatore per fare buio, e un lassativo per togliere di mezzo il portiere.',
  team: [['A', 'lavanderia'], ['B', 'lavanderia'], ['C', 'officina'], ['D', 'pulizie']],
  objects: ['Piede di porco dell’officina, e la sua copia in legno', 'Mazzo di chiavi del tecnico (si prende e si riporta)', 'Lassativo dell’infermeria'],
  exit: 'Dal portone, al buio, mentre il portiere è in bagno.',
  clues: [
    ['Sala comune', 'Un detenuto anziano: «Quando salta la luce le porte elettriche si aprono, portone compreso. Per questo c’è il generatore: riparte da solo.»', 'Serve il buio, e per averlo bisogna fermare il generatore.'],
    ['Sotterraneo, porta del gruppo elettrogeno', 'Targa: «Accesso riservato. La chiave è del tecnico della manutenzione.»', 'La chiave ce l’ha il tecnico.'],
    ['Lavanderia, bacheca', 'Foglio dei guasti: «Caldaie in blocco: chiamare il tecnico. Non chiudere mai la saracinesca dell’acqua, le caldaie si bloccano.»', 'Come far venire il tecnico.'],
    ['Sotterraneo, botola in fondo al corridoio', 'Scritta sul chiusino: «Cunicolo impianti · portineria». È incastrato, e sul bordo ci sono i segni di una leva.', 'Dove porta la botola, e che serve il piede di porco dell’officina.'],
    ['Corridoio dell’Ala C', 'A orari fissi il portiere viene a riempire la borraccia al distributore dell’acqua. Lo vede chiunque aspetti davanti all’infermeria o alla biblioteca.', 'Che cosa beve il portiere, e quando.'],
    ['Infermeria', 'Sullo scaffale, una scatola: «Lassativo. Effetto in pochi minuti.» In sala comune, il regolamento: chi si fa male viene portato in infermeria.', 'Come togliere di mezzo il portiere, e come entrare in infermeria.'],
  ],
});
phase('Preparazione 1 · L’attrezzo', 'C, D e A. I tre preparativi si possono fare in qualsiasi ordine');
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 45.6], title: 'La leva e la copia', who: 'C + D',
  text: ['C lavora in officina. Per aprire le casse si fa dare il piede di porco. Alla macchina ne ritaglia una copia in legno, e a fine lavoro appende quella sul pannello a sagome: il pannello è pieno e il controllo passa.', 'La leva vera esce fra le sbarre della porta. In corridoio c’è D con il carrello delle pulizie: la mette sotto i sacchi.'],
}, g => {
  g.npc('K', 23.7, 42.1);
  g.act(24.6, 43.4, '1 · piede di porco', { dx: 2, dy: 0.4 });
  g.act(23.15, 37.65, '2 · copia in legno', { dx: 3.4, dy: 0.2 });
  g.walk([[24.95, 41.4], [24.6, 40.4], [23.4, 39.6]], { who: 'C' });
  g.obj([[22.6, 39.6], [21.9, 38.15], [15.4, 38.15], [14.7, 37.2], [14.6, 36.6]], { gap: 0 });
  g.act(14.6, 36.4, '3 · fra le sbarre', { dx: 2.4, dy: -1.9, a: 'c', r: 9 });
  g.tok('D', 13.5, 35.2);
  g.chip(23.7, 42.1, 'K = capo d’arte', { dx: -1, dy: 0, a: 'r', n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, -0.4, 27, 45.4], title: 'La leva scende dallo scivolo', who: 'D, poi A',
  text: ['D attraversa l’Ala B con il carrello delle pulizie. Nel locale della biancheria avvolge la leva in un lenzuolo sporco e la lascia cadere nello scivolo.', 'Sotto, A la trova nel carrello della biancheria e la nasconde in lavanderia.'],
}, g => {
  g.walk([[13.5, 35.2], [12.2, 34.6], [11.8, 33.6], [11.8, 8.8], [11, 6.8], [6.45, 7], [6.45, 8.8], [8.2, 10.8]], { who: 'D' });
  g.act(10, 11.3, 'nello scivolo', { dx: 1.4, dy: -2.4 });
  g.chip(11.8, 24, 'la leva è nel carrello', { dx: 1.6, n: 1 });
});
phase('Preparazione 2 · La chiave del generatore', 'A e B, nel sotterraneo');
step({
  lv: 's', crop: [-0.4, -0.4, 20, 13.4], title: 'Chiudere l’acqua', who: 'A, mentre B aspetta',
  text: ['A risale il corridoio di servizio, entra nel locale contatori e chiude la saracinesca dell’acqua. Senza acqua le caldaie si bloccano e qualcuno chiama il tecnico.', 'B intanto si nasconde nel locale dove arriva lo scivolo, a due passi dalla centrale termica.'],
}, g => {
  g.walk([[11.8, 13.2], [11.8, 4.6], [11.75, 3.2], [11.8, 1.9]], { who: 'A' });
  g.act(11.8, 0.7, 'saracinesca dell’acqua', { dx: 1.6, dy: 0.5 });
  g.tok('B', 6.4, 10.9);
});
step({
  lv: 's', crop: [-0.4, -0.4, 20, 13.4], title: 'Il tecnico e la borsa', who: 'B',
  text: ['Il tecnico scende dalla scala S1, apre la centrale termica e posa la borsa. Vede che manca l’acqua e va ai contatori a riaprirla.', 'In quel momento B entra e prende dalla borsa il mazzo di chiavi: c’è quella del locale del gruppo elettrogeno.'],
}, g => {
  g.npcPath([[10.1, 4.85], [11.3, 4.85], [11.75, 3.3], [11.8, 1.9]], 'T');
  g.walk([[6.4, 10.9], [6.45, 8.5], [6.45, 7], [10, 6.6], [11.2, 6.2], [11.2, 5.3], [9.8, 4.7], [9.3, 3]], { who: 'B' });
  g.act(9.3, 1.5, 'borsa', { dx: -0.9, a: 'r' });
  g.chip(11.8, 1.9, 'T = tecnico', { dx: 1.4, dy: 0, n: 1 });
});
step({
  lv: 's', crop: [-0.4, 1.5, 22, 38], title: 'Aprire la porta del generatore', who: 'B',
  text: ['Con le chiavi in mano B corre in fondo al corridoio di servizio, trenta metri più a sud. Apre la porta blindata del gruppo elettrogeno e la lascia accostata, con la serratura aperta.', 'Poi torna indietro: le chiavi devono rientrare nella borsa prima che il tecnico finisca.'],
}, g => {
  g.walk([[9.4, 4.85], [11.3, 4.85], [11.8, 6.4], [11.8, 34.2], [10.8, 35.2], [9.6, 35.2]], { who: 'B' });
  g.act(8.4, 35.2, 'porta del generatore', { dx: -0.4, dy: -1.7, a: 'c' });
  g.npc('T', 4.6, 3.6);
  g.chip(13.2, 20, '30 m di corridoio', { dx: 0.3, n: 1 });
});
step({
  lv: 's', crop: [-0.4, -0.4, 20, 13.4], title: 'Rimettere le chiavi', who: 'A + B',
  text: ['Il tecnico è tornato alle caldaie e la borsa è accanto a lui. A chiude di nuovo la saracinesca e si allontana: il tecnico torna ai contatori una seconda volta.', 'B ne approfitta per rimettere il mazzo nella borsa. Quando il tecnico se ne va, non manca niente.'],
}, g => {
  g.act(11.8, 0.7, '1 · A richiude l’acqua', { dx: 1.6, dy: 0.5 });
  g.walk([[12.3, 2.2], [12.1, 3.6], [12.4, 5], [12.4, 9.6]], { who: 'A' });
  g.npcPath([[10, 4.9], [11.2, 4.7], [11.5, 3.3], [11.4, 2.1]], 'T');
  g.walk([[11.3, 12.6], [11.2, 5.4], [9.9, 4.5], [9.3, 3]], { who: 'B' });
  g.act(9.3, 1.5, '3 · chiavi', { dx: -0.9, a: 'r' });
  g.chip(11.4, 2.1, '2 · il tecnico torna qui', { dx: 2.2, dy: 1.6 });
});
phase('Preparazione 3 · Il lassativo', 'C e D');
step({
  lv: 'pt', crop: [-0.4, -0.6, 54.4, 23.4], wide: true, title: 'Un pugno alle docce', who: 'C + D',
  text: ['Alle docce non ci sono telecamere. C stende D con un pugno e se ne va; un compagno chiama l’agente. Chi si fa male viene portato in infermeria: due agenti attraversano con D la sala comune e lo lasciano sul lettino del medico.'],
}, g => {
  g.act(5.3, 3.2, 'C colpisce D', { dx: 0, dy: -1.9, a: 'c', r: 20 });
  g.tok('C', 3.8, 4.6);
  g.npcPath([[6.4, 3.6], [10.1, 4.75], [11.8, 6], [13.6, 7.4], [40.4, 7.4], [42.2, 8.6], [42.2, 16], [43.6, 16.5], [45.3, 15]], 'G');
  g.tok('D', 44.55, 13.4);
  g.chip(27, 7.4, 'gli agenti portano D in infermeria', { dx: 0, dy: 2.2, a: 'c', n: 1 });
});
step({
  lv: 'pt', crop: [40, 11.4, 54.4, 23], title: 'In infermeria', who: 'D',
  text: ['Il medico visita D sul lettino, poi va in degenza a prendere il ghiaccio. In quei secondi D si alza, prende la scatola di lassativo dallo scaffale e torna a stendersi.', 'Quando lo rimandano in sezione ha la scatola in tasca.'],
}, g => {
  g.npcPath([[47, 14.6], [48.4, 16.4], [48.5, 19.4], [49.4, 19.75], [51, 19.6]], 'M');
  g.chip(51, 19.6, 'M = medico', { dx: 0.4, dy: 1.3, a: 'c', n: 1 });
  g.walk([[44.9, 14.6], [43.95, 15.4], [43.95, 19.8], [46.4, 20.3]], { who: 'D' });
  g.act(46.9, 21.2, 'lassativo', { dx: 1.2, dy: 0.2 });
});
phase('Fuga', 'tutti e quattro: D in Ala C, A e B alla botola, poi insieme');
step({
  lv: 'pt', crop: [34, 11.4, 54.4, 39.2], title: 'Il lassativo nell’acqua', who: 'D',
  text: ['D passa nel corridoio dell’Ala C con il carrello delle pulizie e versa il lassativo nel distributore dell’acqua. Al suo orario il portiere viene a riempire la borraccia.', 'Pochi minuti dopo aver bevuto corre in bagno e ci resta per un po’: è il tempo che la squadra ha per arrivare in portineria.'],
}, g => {
  g.walk([[42.2, 12.4], [42.2, 26.4]], { who: 'D' });
  g.act(43.07, 27.82, 'distributore dell’acqua', { dx: -2, dy: 0.1, a: 'r', r: 10 });
  g.npcPath([[47.1, 37], [46.6, 35.3], [42.8, 35.1], [42.2, 33.6], [42.2, 30.4]], 'P');
  g.chip(42.2, 30.4, 'P = portiere', { dx: -1.4, dy: 0.4, a: 'r', n: 1 });
});
step({
  lv: 's', crop: [-0.4, 1.5, 22, 38], title: 'La botola, e il rumore', who: 'A + B',
  text: ['Intanto A e B infilano il piede di porco sotto la botola, in fondo al corridoio. Il ferro stride: l’agente dell’isolamento esce a vedere e arriva fino a metà corridoio.', 'A e B si mettono dietro l’angolo, davanti alla porta del generatore: da lì il corridoio non li vede. Quando l’agente torna al suo posto finiscono il lavoro e lasciano la botola appoggiata.'],
}, g => {
  g.act(11.75, 35, '1 · rumore', { dx: 1.8, dy: 0 });
  g.npcPath([[14.6, 6.3], [12.9, 5.7], [11.9, 7.6], [11.9, 19.4]], 'G');
  g.chip(11.9, 19.4, '2 · l’agente', { dx: 1.3, dy: 0 });
  g.tok('A', 9.1, 34.7).tok('B', 9.6, 35.8);
  g.chip(9.3, 35.2, '3 · dietro il muro', { dx: -1.3, dy: 2, a: 'r' });
});
step({
  lv: 's', crop: [-0.4, 2.6, 22, 38], title: 'Giù dallo scivolo', who: 'C + D, poi tutti',
  text: ['D torna dall’Ala C, C esce dall’officina a fine turno: si trovano alle docce e si buttano nello scivolo della biancheria, uno dopo l’altro.', 'Non hanno la divisa da lavorante. A e B li portano in fondo al corridoio dentro due carrelli, passando dalla lavanderia per non sfilare davanti al cancello dell’isolamento.'],
}, g => {
  g.act(8.85, 11.15, 'C e D cadono qui', { dx: -1, dy: -1.7, a: 'c' });
  g.walk([[8.6, 11.3], [7.95, 11.7], [7.95, 13], [9.4, 16.6], [10.2, 17.7], [11.5, 17.9], [11.9, 19.2], [11.9, 33.2]], { who: 'A' });
  g.tok('C', 11.9, 31.6, { hid: true }).tok('B', 11.9, 28.4).tok('D', 11.9, 26.8, { hid: true });
  g.chip(13.2, 5.7, 'cancello dell’isolamento', { dx: 0.3, n: 1 });
  g.chip(13.2, 29.2, 'C e D nei carrelli', { dx: 0.3, n: 1 });
});
step({
  lv: 's', crop: [-0.4, 33, 14, 44.6], title: 'Il buio', who: 'B, poi A',
  text: ['La porta del generatore è rimasta aperta dalla preparazione. Dentro, l’ordine conta: prima B chiude la valvola del gasolio, poi A sposta il quadro di scambio sul generatore. Il generatore è a secco e tutto il carcere resta al buio: telecamere spente, serrature elettriche aperte.', 'Al contrario, il generatore parte e scende un agente. Intanto C e D sollevano la botola: pesa, ci vogliono due persone.'],
}, g => {
  g.act(3.6, 41.3, '1 · valvola', { dx: 1.1, dy: -0.1 });
  g.tok('B', 5.2, 42.6);
  g.act(0.5, 35.9, '2 · quadro di scambio', { dx: 1.6, dy: 0.6 });
  g.tok('A', 1.7, 35.2);
  g.act(11.75, 35, 'botola', { dx: 0, dy: -1.5, a: 'c' });
  g.tok('C', 10.5, 35.7).tok('D', 12.6, 35.9);
});
step({
  lv: 's', crop: [8, 29.4, 52, 39.6], wide: true, title: 'Il cunicolo', who: 'tutti e quattro',
  text: ['Trentasei metri al buio, sotto il corridoio dell’Ala D. A metà c’è un ramo che sale al tombino del cortile: non porta fuori. In fondo si arriva sotto il pavimento della portineria.'],
}, g => {
  g.walk([[11.75, 35], [47.2, 35]]);
  g.tok('A', 30.6, 35).tok('B', 32, 35).tok('C', 33.4, 35).tok('D', 34.8, 35);
  g.chip(27, 32.2, 'ramo del tombino: vicolo cieco', { dx: 1, dy: 0.2, n: 1 });
  g.act(48.7, 35, 'si sale da qui', { dx: 0, dy: 1.9, a: 'c' });
});
step({
  lv: 'pt', crop: [40, 32.4, 54.4, 45.8], title: 'La portineria vuota', who: 'tutti e quattro',
  text: ['Sotto la botola ci si fa la scaletta: il primo sale e aiuta gli altri. La portineria è vuota. Il portiere è chiuso in bagno, e la strada che ha fatto si vede sul pavimento.', 'Con il buio la porta dell’atrio e il portone si aprono a mano. Si passa davanti alla porta del bagno e si esce. Se il portiere è ancora al suo posto, appena la botola si muove dà l’allarme.'],
}, g => {
  g.act(48.7, 35, 'botola: scaletta', { dx: -0.9, dy: -1.5, a: 'r' });
  for (const [x, y] of [[47.7, 37.5], [48.45, 38.2], [49.1, 39.3], [49.9, 40.2], [50.8, 41], [51.6, 41.7]]) g.poo(x, y);
  g.walk([[48.9, 35.3], [48.9, 37.6], [48.65, 38.2], [48.4, 39.4], [49.3, 42], [50, 43.4], [50, 45.4]]);
  g.tok('D', 48.9, 36).tok('C', 48.2, 39.6).tok('B', 48.9, 41.4).tok('A', 50, 43.2);
  g.npc('P', 52.4, 43.3);
  g.chip(50, 44, 'portone', { dx: -1.1, dy: -0.4, a: 'r' });
});

/* ================= 2 · I TETTI ================= */
route({
  id: 'tetti', n: 2, name: 'I tetti',
  trick: 'La cappa della cucina sale dritta fino al tetto basso. Da lì si passa sul tetto dell’Ala D, l’unico che dà sulla strada, e ci si cala con una corda di lenzuola.',
  team: [['A', 'cucina'], ['B', 'cucina'], ['C', 'lavanderia'], ['D', 'pulizie']],
  objects: ['Coltello dell’armadio a sagome (si prende e si riporta)', 'Lenzuola della lavanderia, annodate in una corda'],
  exit: 'Sulla strada, dal tetto dell’Ala D.',
});
phase('Preparazione', 'in cucina e in lavanderia');
step({
  lv: 'pt', crop: [-0.4, 21.4, 14, 30.6], title: 'La griglia della cappa', who: 'A + B',
  text: ['A prende un coltello dall’armadio a sagome e svita la griglia della cappa, mentre B la regge perché non cada. La griglia resta appoggiata: sembra chiusa.', 'Il coltello torna nell’armadio prima del controllo, altrimenti la sagoma vuota fa scattare la perquisizione.'],
}, g => {
  g.act(10.1, 28.1, 'armadio dei coltelli', { dx: -0.8, dy: 1.5, a: 'r' });
  g.walk([[9.5, 28], [8.2, 27.3], [7.7, 26.5]], { who: 'A' });
  g.act(6.7, 25.6, 'griglia della cappa', { dx: 0.3, dy: -2, a: 'c' });
  g.tok('B', 5.4, 27);
});
step({
  lv: 'pt', crop: [-0.4, 21.4, 19, 41], title: 'La corda di lenzuola', who: 'C + A',
  text: ['In lavanderia C annoda le lenzuola in una corda e la mette nel sacco degli strofinacci puliti. Sale dalla scala S4 e la consegna alla porta della cucina.', 'A la nasconde in dispensa. Servono almeno sette metri: se le lenzuola sono poche, la corda non arriva a terra.'],
}, g => {
  g.walk([[10.7, 38.2], [9.7, 37], [9.7, 35.6], [11.8, 35], [11.8, 26.4], [11.7, 25.5]], { who: 'C' });
  g.obj([[10.4, 25.45], [8.8, 27.6], [7.95, 29.4], [7.95, 30.9], [3.2, 31.5]], { gap: 12 });
  g.tok('A', 2.4, 31.6);
  g.chip(2.4, 31.6, 'corda nascosta', { dx: 0, dy: 1.3, a: 'c' });
  g.chip(11.8, 31, 'C porta il sacco del pulito', { dx: 1.6, n: 1 });
});
phase('Fuga', 'tutti e quattro, all’ultimo turno di mensa');
step({
  lv: 'pt', crop: [-0.4, 11.6, 14, 34.4], title: 'Dalla mensa alla cappa', who: 'tutti e quattro',
  text: ['C e D sono in mensa: scavalcano il banco di distribuzione ed entrano in cucina. A spegne i fuochi e l’aspiratore, B porta la corda dalla dispensa.', 'Poi la scaletta: due reggono, il primo sale nel camino con la corda e la cala agli altri.'],
}, g => {
  g.walk([[4.4, 19.9], [5.2, 22], [5.8, 23.6]], { who: 'C' });
  g.walk([[7.4, 19.9], [7, 22], [7.6, 23.6]], { who: 'D' });
  g.chip(8, 22, 'banco di distribuzione', { dx: 0.4, dy: -0.9, n: 1 });
  g.act(4.2, 25.6, '1 · fuochi spenti', { dx: -1.6, dy: -1.7, a: 'c' });
  g.tok('A', 2.4, 25.6);
  g.walk([[3, 31.5], [7.95, 30.9], [7.95, 29.2], [8.2, 26.6]], { who: 'B' });
  g.act(6.7, 25.6, '2 · cappa', { dx: 2.6, dy: -0.9 });
});
step({
  lv: 't', crop: [-0.4, 11.6, 22, 44.6], title: 'Sul tetto basso', who: 'tutti e quattro',
  text: ['Si esce dal camino della cappa, sul tetto dell’Ala B. Qui gli agenti non salgono mai. L’altana di nord-ovest guarda solo la parte alta del tetto: si va verso sud.', 'In fondo c’è la scala alla marinara del tetto dell’Ala D. Il primo tratto è alto: ancora la scaletta.'],
}, g => {
  g.act(6.7, 25.6, 'camino della cappa', { dx: 1.3, dy: -1.2 });
  g.walk([[6.9, 26.4], [8.4, 30], [11, 36], [12.3, 38.4], [14.4, 38.7]]);
  g.tok('D', 7.1, 27.2).tok('C', 8.8, 31).tok('B', 10.8, 35.4).tok('A', 15, 38.7);
  g.act(12.45, 38.7, 'scala alla marinara', { dx: -1.2, dy: 1.9, a: 'c' });
  g.chip(8.6, 14.2, 'altana: vede fin qui', { dx: 1.4, dy: 1.6, n: 1 });
});
step({
  lv: 't', crop: [12, 32.4, 46, 45.9], wide: true, title: 'La calata', who: 'tutti e quattro',
  text: ['Sul tetto dell’Ala D si resta a ovest: l’altana di sud-est guarda verso il centro del tetto e non arriva fin qui. La corda si lega al palo delle parabole e si scende sulla strada, sette metri più in basso, davanti alle finestre dell’officina.'],
}, g => {
  g.walk([[14.4, 38.7], [19.2, 38.7], [20.5, 39.6], [20.5, 45.5]]);
  g.act(20.5, 40, 'palo delle parabole: qui si lega la corda', { dx: 2.4, dy: -2.2 });
  g.tok('D', 15.4, 38.7).tok('C', 17.4, 38.7).tok('B', 20.5, 42.9).tok('A', 21.7, 45.2);
  g.chip(27, 45.2, 'STRADA', { a: 'c', n: 1 });
  g.chip(38.5, 36.6, 'l’altana guarda da questa parte', { dx: 0, dy: -2.6, a: 'c', n: 1 });
});

/* ================= 3 · IL FURGONE ================= */
route({
  id: 'furgone', n: 3, name: 'Il furgone',
  trick: 'La lavanderia lava anche per fuori, e un furgone ritira le ceste del pulito. Chi lo ispeziona conta le ceste e apre solo la prima fila: i quattro escono nelle ceste in fondo.',
  team: [['A', 'lavanderia'], ['B', 'lavanderia'], ['C', 'cucina'], ['D', 'pulizie']],
  objects: ['La bolla del ritiro: dice l’ora e quante ceste', 'Quattro ceste svuotate'],
  exit: 'Dalla carraia, dentro il furgone.',
});
phase('Preparazione', 'in lavanderia');
step({
  lv: 's', crop: [-0.4, 11.6, 14, 24.6], title: 'La bolla e le ceste', who: 'A + B',
  text: ['La bolla appesa accanto alla porta dice a che ora passa il furgone e quante ceste ritira: otto. Chi ispeziona le conta, quindi il numero non può cambiare.', 'A e B svuotano quattro ceste e fanno sparire la biancheria negli essiccatoi.'],
}, g => {
  g.act(10.3, 16.3, 'bolla del ritiro', { dx: -0.9, dy: -1.4, a: 'r' });
  g.act(9.1, 21, '4 ceste svuotate', { dx: 0.9, dy: -2.3, a: 'r', r: 20 });
  g.obj([[8.3, 21.8], [6.6, 22.3], [5.5, 22.8]], { gap: 4 });
  g.tok('A', 8, 22.7).tok('B', 2.2, 21.3);
  g.act(4.6, 23.1, 'negli essiccatoi', { dx: 0, dy: -4.1, a: 'c', r: 16 });
});
step({
  lv: 's', crop: [-0.4, 5.2, 14, 24.6], title: 'Dallo scivolo alla cesta', who: 'D + A',
  text: ['D fa le pulizie alle docce: si butta nello scivolo della biancheria e atterra nel carrello. Entra in lavanderia dalla porta interna, senza passare dal corridoio.', 'Non ha la divisa da lavorante: si chiude in una delle ceste vuote, e da qui in poi viaggia lì dentro.'],
}, g => {
  g.act(8.85, 11.15, 'arrivo dello scivolo', { dx: -1.2, dy: -1.7, a: 'c' });
  g.walk([[8.6, 11.3], [7.95, 11.7], [7.95, 13.2], [8.6, 18.6], [9.1, 19.6]]);
  g.tok('D', 9.1, 20.3, { hid: true }).tok('A', 7.9, 21.9);
  g.chip(9.1, 20.3, 'D si nasconde in una cesta', { dx: -0.4, dy: 2.6, a: 'c' });
});
phase('Fuga', 'quando il furgone è in baia');
step({
  lv: 'pt', crop: [-0.4, 21.4, 14, 44.6], title: 'Chiamare il montacarichi', who: 'C',
  text: ['Il montacarichi si chiama solo da sopra. C lavora in cucina: durante lo scarico porta le casse dalla baia alla dispensa, quindi può stare lì.', 'Passando lascia socchiusa la cella frigorifera: fra qualche minuto suonerà l’allarme. Poi entra in baia e chiama il montacarichi.'],
}, g => {
  g.walk([[8, 28.6], [7.95, 29.4], [7.95, 30.9], [7.4, 31.3], [2.8, 31.2], [2.05, 33], [2.05, 34.6], [3, 35.2], [7.6, 35.3], [7.5, 41.4]], { who: 'C' });
  g.act(8.7, 32.6, '1 · cella frigo socchiusa', { dx: -1, dy: 0.7, a: 'r' });
  g.act(8.4, 42.2, '2 · chiama il montacarichi', { dx: -1, dy: 1.5, a: 'r' });
  g.npc('G', 6.2, 38).npc('U', 1.9, 40.6);
  g.chip(1.9, 40.6, 'U = autista', { dx: -0.6, dy: 1.3, n: 1 });
  g.chip(6.2, 38, 'G = agente', { dx: -0.6, dy: 1.3, a: 'c', n: 1 });
});
step({
  lv: 's', crop: [-0.4, 15, 17, 44.6], title: 'Le ceste salgono', who: 'A + B (D nella cesta)',
  text: ['A e B spingono le ceste lungo il corridoio di servizio, attraversano il locale del gruppo elettrogeno e le caricano sul montacarichi. Fanno più viaggi: otto ceste, una con dentro D.', 'La porta del locale è blindata: per il ritiro la apre un agente, che resta lì a guardare finché l’ultima cesta è salita.'],
}, g => {
  g.walk([[9.3, 19.4], [10.2, 17.9], [11.5, 17.9], [11.9, 19.4], [11.9, 34.4], [10.6, 35.2], [7.6, 35.3], [7, 39.6], [7.4, 41.2]], { who: 'A' });
  g.tok('D', 6.2, 42.5, { hid: true }).tok('B', 11.9, 27);
  g.act(9.6, 42.35, 'montacarichi', { dx: 2.6, dy: -0.4, r: 18 });
  g.npc('G', 5.6, 35.4);
  g.chip(6.2, 42.5, 'D nella cesta', { dx: -0.2, dy: 1.2, a: 'c', n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, 33, 14, 45.6], title: 'Il carico, nell’ordine giusto', who: 'A + B + C',
  text: ['Il furgone ha il muso verso la serranda e il portellone verso l’interno. Prima si caricano le quattro ceste vuote, che finiscono in fondo, verso la cabina; poi le quattro vere, vicino al portellone.', 'Se l’ordine è sbagliato, l’ispezione aprirà proprio le ceste dove ci si nasconde.'],
}, g => {
  for (const [x, y] of [[3.25, 39.7], [4.35, 39.7], [3.25, 40.8], [4.35, 40.8]]) g.box(x, y, 0.9, 0.9, 'bx-e');
  for (const [x, y] of [[3.25, 37.3], [4.35, 37.3], [3.25, 38.4], [4.35, 38.4]]) g.box(x, y, 0.9, 0.9, 'bx-f');
  g.walk([[8.2, 42.2], [7.2, 40.6], [6.5, 38.6]], { who: 'A' });
  g.tok('B', 7.7, 43).tok('C', 1.6, 37).tok('D', 3.7, 40.15, { hid: true });
  g.chip(5.3, 40.7, 'in fondo: le 4 vuote', { dx: 0.4, dy: 0.9 });
  g.chip(5.3, 37.3, 'prima fila: le 4 vere', { dx: 0.5, dy: -0.2, n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, 29.4, 14, 45.6], title: 'Suona l’allarme del frigo', who: 'tutti e quattro',
  text: ['La cella frigorifera lasciata socchiusa fa scattare l’allarme. L’agente della baia va in dispensa a vedere; l’autista è in cabina.', 'In quei secondi A, B e C salgono sul furgone, scavalcano la prima fila e si chiudono nelle ceste in fondo, dove c’è già D.'],
}, g => {
  for (const [x, y] of [[3.25, 37.3], [4.35, 37.3], [3.25, 38.4], [4.35, 38.4]]) g.box(x, y, 0.9, 0.9, 'bx-f');
  g.npcPath([[6.2, 38], [3.2, 35.4], [2.05, 33.8], [2.6, 31.3], [7.2, 31.2]], 'G');
  g.act(9.5, 32.6, 'allarme', { dx: 0.4, dy: -2, a: 'c', r: 18 });
  g.walk([[6.6, 37.6], [4.3, 36.9], [4.25, 39.4]], { gap: 0 });
  g.tok('A', 3.7, 40.15, { hid: true }).tok('B', 4.8, 40.15, { hid: true }).tok('C', 3.7, 41.3, { hid: true }).tok('D', 4.8, 41.3, { hid: true });
  g.npc('U', 4.2, 42.9);
  g.chip(5.6, 40.7, 'tutti nelle ceste in fondo', { dx: 0.4, dy: 0.3 });
});
step({
  lv: 'pt', crop: [-0.4, 33, 14, 46.4], title: 'L’ispezione e la serranda', who: 'nessuno si muove',
  text: ['L’agente torna, richiude il frigo e ispeziona il furgone: guarda sopra, guarda sotto, conta le ceste e apre quelle della prima fila. Sono otto, e in quelle davanti c’è solo biancheria.', 'La portineria apre la serranda e il furgone esce dalla carraia.'],
}, g => {
  for (const [x, y] of [[3.25, 37.3], [4.35, 37.3], [3.25, 38.4], [4.35, 38.4]]) g.box(x, y, 0.9, 0.9, 'bx-f');
  g.tok('A', 3.7, 40.15, { hid: true }).tok('B', 4.8, 40.15, { hid: true }).tok('C', 3.7, 41.3, { hid: true }).tok('D', 4.8, 41.3, { hid: true });
  g.npc('G', 6.2, 37.8);
  g.chip(6.2, 37.8, 'apre solo la prima fila', { dx: 0.9, dy: 0 });
  g.walk([[5.8, 42.4], [5.8, 46.1]]);
  g.chip(5.8, 44, 'serranda', { dx: 0.8, dy: -0.7, n: 1 });
});

/* ================= 4 · LA FINESTRA DELL'OFFICINA ================= */
route({
  id: 'finestra', n: 4, name: 'La finestra dell’officina',
  trick: 'L’officina è l’unica stanza dei detenuti con le finestre sulla strada. Le sbarre si segano un po’ per volta: ogni volta il seghetto torna al suo posto e il taglio sparisce sotto il sapone.',
  team: [['A', 'officina'], ['B', 'officina'], ['C', 'pulizie'], ['D', 'cucina']],
  objects: ['Seghetto da ferro del pannello a sagome (si prende e si riporta)', 'Sapone delle docce, per nascondere i tagli'],
  exit: 'Sulla strada, dalla finestra.',
});
phase('Preparazione', 'si ripete finché ogni sbarra è tagliata sopra e sotto');
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 45.6], title: 'Via la corrente, si sega', who: 'B, poi A',
  text: ['B apre la porta del quadro elettrico e stacca la corrente dell’officina. Il capo d’arte esce a cercare l’elettricista e lascia aperta la gabbia degli attrezzi.', 'A prende il seghetto da ferro dal pannello a sagome e sega una sbarra della finestra. Quando il capo d’arte torna, il seghetto è di nuovo sul pannello.'],
}, g => {
  g.act(12.4, 42.05, '1 · quadro elettrico', { dx: 1.8, dy: -1.9, a: 'c' });
  g.tok('B', 13.9, 42.05);
  g.npcPath([[23.6, 41.8], [24.95, 40.3], [21.9, 40.1], [21.9, 38.15], [15.2, 38.15], [14.6, 37.2], [14.6, 36.1], [16.4, 35.2]], 'K');
  g.chip(16.4, 35.2, 'K = capo d’arte', { dx: 0.9, n: 1 });
  g.act(24.3, 43.3, '2 · seghetto', { dx: 2.4, dy: 0 });
  g.walk([[24.6, 42.5], [24.95, 41.3], [24.5, 40.5], [22.6, 40.7], [21.3, 42.8]], { who: 'A' });
  g.act(20.5, 44, '3 · sbarra', { dx: -1.2, dy: -0.2, a: 'r' });
});
step({
  lv: 'pt', crop: [-0.4, -0.4, 27, 45.4], title: 'Nascondere il taglio', who: 'C + A',
  text: ['Un taglio fresco si vede. C fa le pulizie: prende un pezzo di sapone alle docce, attraversa l’Ala B con il carrello e lo passa ad A fra le sbarre della porta dell’officina.', 'A riempie il taglio con il sapone. Al controllo il capo d’arte trova il pannello completo e la finestra intatta.'],
}, g => {
  g.act(3, 5.2, 'sapone', { dx: 0.2, dy: -2.2, a: 'c' });
  g.walk([[3.6, 4.2], [10, 4.75], [11.6, 5.6], [11.8, 11.6], [11.8, 34.4], [13.2, 34.9], [14.6, 34.9]], { who: 'C' });
  g.act(14.6, 36.4, 'passato fra le sbarre', { dx: 2, dy: -3, a: 'c', r: 8 });
  g.obj([[15.4, 39.4], [17.6, 40.3], [20.3, 43.2]], { gap: 0 });
  g.tok('A', 14.8, 38.6);
  g.act(20.5, 44, 'taglio coperto', { dx: 1.4, dy: -1.4 });
});
phase('Fuga', 'tutti e quattro, in orario di lavoro');
step({
  lv: 'pt', crop: [8, 23, 31, 45.6], title: 'Arrivano gli altri due', who: 'C + D',
  text: ['C e D non lavorano in officina. C ci entra con il carrello delle pulizie, per portare via la segatura. D è dentro il carrello, sotto i sacchi: è salito in corridoio, davanti alla cucina.'],
}, g => {
  g.act(11.8, 25.4, 'D sale nel carrello', { dx: 1.3, dy: -0.4 });
  g.walk([[11.8, 26], [11.8, 34.6], [13.4, 35.2], [14.4, 35.6], [14.6, 37.4], [17, 39.9]], { who: 'C' });
  g.tok('D', 18.5, 40.3, { hid: true });
  g.tok('A', 20.9, 42.6).tok('B', 15.2, 42.4);
  g.npc('K', 24, 42);
  g.chip(18.5, 40.3, 'D nascosto nel carrello', { dx: 0.4, dy: -1.6, a: 'c', n: 1 });
});
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 46.4], title: 'Via le sbarre', who: 'tutti e quattro',
  text: ['B stacca la corrente un’ultima volta e il capo d’arte esce. Le sbarre sono già tagliate: A e C le tolgono in due, perché sono pesanti e non devono cadere.', 'Fuori dalla finestra c’è la strada. L’altana guarda i tetti, non il marciapiede.'],
}, g => {
  g.act(12.4, 42.05, '1 · quadro elettrico', { dx: 1.8, dy: -1.9, a: 'c' });
  g.tok('B', 13.9, 42.05);
  g.npcPath([[23.6, 41.8], [24.95, 40.3], [21.9, 40.1], [21.9, 38.15], [15.2, 38.15], [14.6, 37.2], [14.6, 36.1], [16.4, 35.2]], 'K');
  g.act(20.5, 44, '2 · sbarre', { dx: 2.2, dy: -1.2 });
  g.tok('A', 19.4, 43).tok('C', 21.6, 43).tok('D', 22.4, 41.7);
  g.walk([[20.5, 44.2], [20.5, 46]]);
});

/* ================= HTML ================= */
const stepHtml = (r, s) => `
<article class="step${s.wide ? ' wide' : ''}" id="via-${r.n}-${s.n}">
  <header class="step-head"><span class="tavno">${r.n}.${s.n}</span><h3>${esc(s.title)}</h3><p class="meta">${esc(LV[s.lv].name)} · ${esc(s.who)}</p>${key(s.lv, s.crop)}</header>
  <figure><div class="plan-scroll">${s.svg}</div></figure>
  ${s.text.map(t => `<p class="cap">${esc(t)}</p>`).join('\n  ')}
</article>`;

const routeHtml = r => {
  const out = [];
  let open = false;
  for (const it of r.items) {
    if (it.phase) {
      if (open) out.push('</div>');
      out.push(`<h3 class="phase">${esc(it.phase)}<span>${esc(it.note)}</span></h3>\n<div class="steps">`);
      open = true;
    } else out.push(stepHtml(r, it));
  }
  if (open) out.push('</div>');
  return `
<section class="route" id="via-${r.n}">
  <header class="route-h"><span class="tavno">VIA ${r.n}</span><h2>${esc(r.name)}</h2></header>
  <p class="route-p">${esc(r.trick)}</p>
  <div class="card">
    <section><h3>Chi lavora dove</h3><ul>${r.team.map(([l, j]) => `<li><span class="who">${l}</span>${esc(j)}</li>`).join('')}</ul></section>
    <section><h3>Oggetti</h3><ul>${r.objects.map(o => `<li>${esc(o)}</li>`).join('')}</ul></section>
    <section><h3>Si esce</h3><ul><li>${esc(r.exit)}</li><li>${r.items.filter(i => !i.phase).length} passi</li></ul></section>
  </div>${r.clues ? `
  <div class="clues-wrap"><table class="clues">
    <caption>Gli indizi: senza questi, i giocatori non hanno motivo di fare i passi che seguono</caption>
    <thead><tr><th scope="col">Dove</th><th scope="col">Che cosa si trova</th><th scope="col">Che cosa fa capire</th></tr></thead>
    <tbody>${r.clues.map(([w, t, l]) => `<tr><th scope="row">${esc(w)}</th><td>${esc(t)}</td><td>${esc(l)}</td></tr>`).join('')}</tbody>
  </table></div>` : ''}
  ${out.join('\n')}
</section>`;
};

const leg = (svg, label) => `<li><svg class="lgs" viewBox="0 0 56 26" width="56" height="26" aria-hidden="true">${svg}</svg><span>${label}</span></li>`;
const legend = [
  leg('<g class="tk"><circle cx="28" cy="13" r="10" stroke-width="1.6"/><text x="28" y="17.2" text-anchor="middle" font-size="12">A</text></g>', 'Giocatore (A, B, C, D)'),
  leg('<g class="tk hid"><circle cx="28" cy="13" r="10" stroke-width="1.6" stroke-dasharray="3 2.4"/><text x="28" y="17.2" text-anchor="middle" font-size="12">C</text></g>', 'Giocatore nascosto in un carrello o in una cesta'),
  leg('<path class="rt-walk" d="M4 13L46 13" stroke-width="2.6" marker-end="url(#ah-a)"/>', 'Dove va un giocatore'),
  leg('<path class="rt-obj" d="M4 13L46 13" stroke-width="2.4" stroke-dasharray="2 6" marker-end="url(#ah-a)"/>', 'Dove va un oggetto'),
  leg('<circle class="act" cx="28" cy="13" r="10" stroke-width="1.8"/>', 'Punto in cui si prende o si usa qualcosa'),
  leg('<g class="np"><rect x="19" y="4" width="18" height="18" rx="3" stroke-width="1.4"/><text x="28" y="17" text-anchor="middle" font-size="11.5">T</text></g>', 'Personale del carcere'),
  leg('<path class="rt-npc" d="M4 13L46 13" stroke-width="2.2" stroke-dasharray="7 5" marker-end="url(#ah-n)"/>', 'Dove va il personale'),
].join('');

const css = ['style.css', 'style2.css', 'style3.css'].map(n => fs.readFileSync(path.join(__dirname, n), 'utf8')).join('\n');
const total = routes.reduce((n, r) => n + r.items.filter(i => !i.phase).length, 0);
const html = `<title>Quattro vie di fuga</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Big+Shoulders+Display:wght@600;800&family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:wght@400;500;600&display=swap">
<style>
${css}
</style>
<svg class="plan defs" aria-hidden="true" focusable="false"><defs>
<marker id="ah-a" viewBox="0 0 10 10" refX="7.5" refY="5" markerWidth="4" markerHeight="4" orient="auto"><path class="ah-a" d="M0 0.5L10 5L0 9.5z"/></marker>
<marker id="ah-n" viewBox="0 0 10 10" refX="7.5" refY="5" markerWidth="4" markerHeight="4" orient="auto"><path class="ah-n" d="M0 0.5L10 5L0 9.5z"/></marker>
</defs>
${symbols}
</svg>
<div class="page">
<header class="top">
  <p class="eyebrow">Level design · escape room cooperativa per 4</p>
  <h1>Quattro vie di fuga</h1>
  <p class="lead">Ogni via è raccontata a tavole, una per passo, sulle piante del carcere: dove sta ogni giocatore, che cosa prende, dove lo porta. In tutto ${total} tavole. Le lettere A, B, C e D sono i quattro giocatori.</p>
  <nav class="toc" aria-label="Indice delle vie">
    ${routes.map(r => `<section><h3>Via ${r.n}</h3><ol><li><a href="#via-${r.n}"><span class="ix-t">${esc(r.name)}</span></a></li></ol></section>`).join('\n    ')}
  </nav>
</header>

<section class="legend" aria-label="Legenda dei segni"><h3>Legenda</h3><ul>${legend}</ul></section>

<section class="rules" aria-label="Regole comuni">
  <section><h3>Le azioni</h3><ul>
    <li>Prendere, posare o passare un oggetto, anche fra le sbarre.</li>
    <li>Usare un oggetto su qualcosa.</li>
    <li>Portare o sollevare in due.</li>
    <li>Nascondersi in un carrello, oppure spingerlo.</li>
    <li>Fare la scaletta per salire.</li>
    <li>Colpire: a pugni, o con un oggetto contundente che si ha in mano.</li>
  </ul></section>
  <section><h3>Il carcere</h3><ul>
    <li><b>Lavori.</b> All’inizio ognuno sceglie dove lavorare: officina, cucina, lavanderia o pulizie. Lì può stare senza dare nell’occhio. Ogni via chiede una squadra diversa.</li>
    <li><b>Attrezzi contati.</b> In officina e in cucina ogni attrezzo ha la sua sagoma: al controllo deve essere al suo posto.</li>
    <li><b>Guasti.</b> Acqua chiusa, corrente staccata o un allarme fanno spostare qualcuno per un po’.</li>
    <li><b>Botte.</b> Chi viene colpito va a terra per un po’. Un detenuto a terra viene portato in infermeria. Colpire qualcuno del personale fa scattare l’allarme, a meno che nessuno lo trovi.</li>
  </ul></section>
</section>

${routes.map(routeHtml).join('\n')}
</div>
`;
const out = path.join(__dirname, 'vie-di-fuga.html');
fs.writeFileSync(out, html);
publish('4-vie-di-fuga.html', html);
console.log('ok', out, html.length, total, 'tavole');
