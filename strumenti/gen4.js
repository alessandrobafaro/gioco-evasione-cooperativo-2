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
  p1: { id: 'p1', code: 'P1', name: 'Primo piano', q: '+3,50' },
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
  trick: 'Sotto il carcere corre un cunicolo che arriva alla portineria. Per uscirne servono tre cose: il piede di porco dell’officina per togliere la botola, la chiave del generatore per fare buio, e un lassativo nel pranzo del portiere per trovare la portineria vuota.',
  team: [['A', 'lavanderia'], ['B', 'lavanderia'], ['C', 'officina'], ['D', 'pulizie']],
  objects: [
    ['Piede di porco', 'Solleva botole e chiusini. In mano è un oggetto contundente.'],
    ['Lenzuola sporche', 'Morbide: attutiscono quello che ci cade sopra.'],
    ['Fermaporta', 'Tiene aperta una porta che si chiude da sola.'],
    ['Chiavi del tecnico', 'Aprono i locali tecnici. Vanno rimesse nella borsa.'],
    ['Lassativo', 'Una dose. Fa effetto 90 minuti dopo che lo si è mangiato.'],
  ],
  exit: 'Dal portone, al buio, mentre il portiere è in bagno. Si vince quando tutti e quattro sono sulla strada.',
  status: ['ok', 'Nel gioco', 'Si gioca dall’inizio alla fine. Qui sotto la via è scritta com’è nel gioco: tempi, posti e indizi sono quelli di gioco/REGOLE.md, che la conta in diciotto passi perché separa gli indizi sul portiere e l’uscita dal portone.'],
  times: [['12:00', 'Controllo degli attrezzi in officina. Se la leva manca, da qui in poi gli agenti di ronda perquisiscono i giocatori che vedono a meno di tre metri.'], ['13:00', 'Il portiere sale a pranzare e in portineria c’è un sostituto. Verso le 13:10 prende il suo pranzo dal frigorifero: la dose deve essere già nel tofu.'], ['14:00', 'Il portiere torna in portineria.'], ['14:15', 'Fino alle 15:00 nessuno del personale passa da portineria e atrio.'], ['14:30', 'Il lassativo fa effetto: il portiere corre nel bagno dell’atrio.'], ['15:00', 'Il portiere torna al suo posto: a quell’ora bisogna essere già fuori.']],
  clues: [
    ['Sala comune', 'Un detenuto anziano racconta che quando salta la luce le porte elettriche si aprono, portone compreso; che il generatore riparte da solo; e che se non riparte il tecnico scende subito dall’officina.', 'Serve il buio. Per averlo bisogna fermare il generatore, e poi fermare il tecnico.'],
    ['Sala comune', 'Lo stesso detenuto, quarta frase: i conti fra detenuti si regolano alle docce, dove non ci sono telecamere e gli agenti non guardano dentro.', 'Un pugno a un compagno si può dare solo alle docce.'],
    ['Sotterraneo, porta del gruppo elettrogeno', 'Targa: «Accesso riservato. La chiave è del tecnico della manutenzione. Porta a chiusura automatica.»', 'La chiave ce l’ha il tecnico. La porta si richiude: serve qualcosa che la tenga aperta.'],
    ['Lavanderia, bacheca', 'Foglio dei guasti: «Caldaie in blocco: chiamare il tecnico. Non chiudere mai la saracinesca dell’acqua, le caldaie si bloccano.»', 'Come far venire il tecnico.'],
    ['Lavanderia, bacheca', 'Sullo stesso foglio: il tecnico, il signor Rota, sta in officina e scende dalla scala di servizio. «Ai contatori ci perdo quasi mezz’ora: riaprire, spurgare l’aria, aspettare la pressione, segnare la lettura. E intanto la borsa è giù in centrale.»', 'Da dove arriva il tecnico, e quanto tempo c’è per prendere le chiavi, aprire la porta del generatore e rimetterle nella borsa.'],
    ['Lavanderia, bacheca', 'Un’altra riga: «Martedì: acqua richiusa mentre il tecnico era alle caldaie. È dovuto tornare ai contatori a riaprirla, e ha lasciato la borsa in centrale.»', 'Chi è in ritardo con le chiavi può richiudere l’acqua: il tecnico torna ai contatori e la borsa resta lì.'],
    ['Ala B, porta del cortile', 'Nell’ora d’aria la porta resta aperta: per terra c’è un fermaporta. La descrizione dice a che cosa serve.', 'Che cosa tiene aperta la porta del generatore.'],
    ['Sotterraneo, botola in fondo al corridoio', 'Scritta sul chiusino: «Cunicolo impianti · portineria». È incastrato. In officina, la descrizione del piede di porco dice che solleva botole.', 'Dove porta la botola, e con che cosa si apre.'],
    ['Sotterraneo, corridoio di servizio', 'Sotto la telecamera, un cartello: «Corridoio riservato ai lavoranti della lavanderia.»', 'C e D lì sotto non possono farsi vedere: viaggiano nei carrelli.'],
    ['Inferriata della portineria', 'Il portiere parla volentieri: è vegano, e il pranzo se lo porta da casa. Sul vetro, un cartello: «Pausa del portiere dalle 13 alle 14. Lo sostituisce l’agente di turno.»', 'Che cosa mangia il portiere, e a che ora.'],
    ['Inferriata della portineria', 'Sesta frase del portiere: ha lo stomaco delicato, e quando gli prende si chiude nel bagno dell’atrio per mezz’ora.', 'Con il lassativo nel pranzo dell’una, dalle 14:30 alle 15:00 la portineria è vuota.'],
    ['Cucina e corridoi', 'Il cuoco e due agenti si lamentano del frigorifero della sala ristoro degli agenti, al primo piano.', 'Dove sta il pranzo del portiere.'],
    ['Infermeria', 'Sul carrello dei farmaci c’è una scatola di lassativo: la descrizione dice una dose, effetto dopo 90 minuti. In sala comune, il regolamento: chi si fa male viene portato in infermeria.', 'Come togliere di mezzo il portiere, a che ora succede, e come entrare in infermeria.'],
  ],
  lines: [
    ['Il portiere', 'all’inferriata, una frase per volta, a turno', ['«Io sono vegano, lo sai? Da sei anni. Mai stato meglio.»', '«Dovrebbero dare un’opzione vegana anche a voi detenuti. L’ho scritto al direttore, due volte.»', '«Mangiare animali è sbagliato. Pensaci, la prossima volta che sei in mensa.»', '«Il pranzo me lo porto da casa. Di quello che cucinano qui non mi fido: c’è il burro dappertutto.»', '«All’una stacco e salgo a mangiare. Un’ora, non un minuto di meno.»', '«Però ho lo stomaco delicato. Quando mi prende corro nel bagno qui dell’atrio, e per mezz’ora non ci sono per nessuno.»']],
    ['Il sostituto', 'all’inferriata, dalle 13 alle 14', ['«Il portiere è a pranzo. Torna alle due: che cosa vuoi?»', '«Circolare. Qui non c’è niente da vedere.»']],
    ['Il detenuto anziano', 'in sala comune, una frase per volta', ['«Vent’anni che sto qui dentro. Lo sai che quando salta la luce si aprono tutte le porte elettriche? Pure il portone.»', '«Ma il buio dura poco: giù in fondo al sotterraneo c’è un generatore che riparte da solo.»', '«E se il generatore non riparte, il tecnico scende subito dall’officina a rimetterlo in moto. Sempre lui, il signor Rota.»', '«Hai un conto da regolare con qualcuno? Fallo alle docce: lì non ci sono telecamere e gli agenti non guardano dentro. Da qualunque altra parte ti vedono.»']],
    ['Il cuoco', 'in cucina', ['«Hai visto il frigo della sala ristoro degli agenti, di sopra? Roba scaduta da settimane. Io piuttosto mangio quello che cucino per voi.»']],
    ['Gli agenti', 'la prima cosa che dicono, finché l’indizio non è nel taccuino', ['«Qualcuno ha lasciato di nuovo lo yogurt scaduto nel nostro frigo. La sala ristoro puzza.»', '«Chi dimentica il pranzo in frigo per una settimana? La prossima volta butto tutto, senza guardare di chi è.»']],
    ['Qualsiasi agente', 'scelta nuova quando gli si parla, dopo il pugno alle docce', ['«Un detenuto è scivolato in doccia e ha battuto la testa.»']],
  ],
});
phase('Preparazione 1 · La leva e il fermaporta', 'C, D e A. Va fatta prima della 2, che ha bisogno del fermaporta');
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 45.6], title: 'Rubare la leva', who: 'C + D',
  text: ['C lavora in officina, dove gli attrezzi si prendono dal pannello a sagome. Stacca il piede di porco, attraversa la stanza e lo passa fra le sbarre della porta. In corridoio c’è D, che fa le pulizie. Il gesto di staccarlo si vede: se in quel momento il capo d’arte guarda, C viene richiamato, perquisito e riportato in sala comune.', 'In officina lavora anche il tecnico, nell’angolo in fondo: il pannello gli resta di lato e non lo guarda. Sul pannello rimane una sagoma vuota. Al controllo di mezzogiorno il capo d’arte se ne accorge: da quel momento gli agenti di ronda perquisiscono i giocatori che incrociano e sequestrano gli oggetti rubati.'],
}, g => {
  g.npc('K', 23.5, 42.1);
  g.act(24.6, 43.4, '1 · piede di porco', { dx: 2, dy: 0.4 });
  g.walk([[24.9, 42.6], [24.95, 41.4], [24.6, 40.3], [21.9, 39.9], [21.9, 38.15], [15.9, 38.15], [15.0, 37.5]], { who: 'C' });
  g.act(14.6, 36.4, '2 · fra le sbarre', { dx: 2.6, dy: -1.9, a: 'c', r: 9 });
  g.obj([[14.7, 36.7], [14.3, 35.9]], { gap: 0 });
  g.tok('D', 13.7, 35.2);
  g.chip(23.5, 42.1, 'K = capo d’arte', { dx: -1, dy: 0, a: 'r', n: 1 });
  g.chip(27.6, 39.6, 'controllo alle 12:00', { a: 'c', n: 1 });
  g.npc('T', 14.9, 42.6);
  g.chip(14.9, 42.6, 'T = tecnico', { dx: 0.9, dy: 1.1, n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, -0.4, 27, 45.4], title: 'Il fermaporta e lo scivolo', who: 'D',
  text: ['D risale il corridoio dell’Ala B con la leva in mano: averla in mano non è un’infrazione, la trova solo una perquisizione. La porta del cortile è tenuta aperta da un fermaporta: lo prende, e la porta si richiude.', 'Nel locale della biancheria lancia nello scivolo prima le lenzuola sporche, poi la leva e il fermaporta. Cadono sul morbido, in silenzio. Senza lenzuola il ferro sbatte sul fondo del carrello: sotto, l’agente dell’isolamento corre a vedere e si porta via quello che trova.'],
}, g => {
  g.walk([[13.7, 35.2], [12.2, 34.6], [11.8, 33.6], [11.8, 8.8], [11, 6.8], [6.45, 7], [6.45, 8.8], [7.6, 10.3]], { who: 'D' });
  g.act(13.3, 14.2, '1 · fermaporta', { dx: 1.6, dy: 0.2, r: 10 });
  g.act(5.85, 10.95, '2 · lenzuola', { dx: 0.2, dy: 2.6, a: 'c', r: 10 });
  g.act(10, 11.3, '3 · leva e fermaporta', { dx: 3.2, dy: -1.6, r: 10 });
  g.chip(11.8, 24, 'corridoio dell’Ala B', { dx: 1.6, n: 1 });
});
step({
  lv: 's', crop: [-0.4, 2.6, 22, 24.6], title: 'In fondo allo scivolo', who: 'A + B',
  text: ['A lavora in lavanderia. Raccoglie leva e fermaporta dal carrello, sotto le lenzuola, passa dalla porta interna e nasconde la leva in un essiccatoio. Il fermaporta lo tiene B.', 'L’agente dell’isolamento è a pochi metri, e dalla grata del suo posto vede il corridoio. Un rumore in quel carrello lo avrebbe fatto arrivare prima di A. In lavanderia lavorano anche altri due detenuti: fanno il bucato e non badano a nessuno.'],
}, g => {
  g.act(8.85, 11.15, '1 · leva e fermaporta', { dx: -1.4, dy: -1.8, a: 'c' });
  g.walk([[8.3, 11.6], [7.95, 12.2], [7.6, 14], [7.6, 19], [6.1, 21.6]], { who: 'A' });
  g.act(5.4, 23.1, '2 · leva nascosta', { dx: 2.3, dy: 0.5, r: 11 });
  g.tok('B', 9.1, 16.2);
  g.npc('G', 15.1, 9.2);
  g.chip(13, 9.5, 'grata', { dx: 0.5, dy: 1.9, n: 1, lead: 1 });
  g.chip(15.1, 9.2, 'G = agente dell’isolamento', { dx: 0, dy: -1.6, a: 'c', n: 1 });
});
phase('Preparazione 2 · La chiave del generatore', 'A e B, nel sotterraneo');
step({
  lv: 's', crop: [-0.4, -0.4, 20, 13.4], title: 'Chiudere l’acqua', who: 'A, mentre B aspetta',
  text: ['A risale il corridoio di servizio, entra nel locale contatori e chiude la saracinesca dell’acqua. Dopo pochi secondi le caldaie vanno in blocco e il tecnico parte dall’officina.', 'B intanto aspetta nel locale dove arriva lo scivolo, a due passi dalla centrale termica, con il fermaporta.'],
}, g => {
  g.walk([[11.8, 13.2], [11.8, 4.6], [11.75, 3.2], [11.8, 1.9]], { who: 'A' });
  g.act(11.8, 0.6, 'saracinesca dell’acqua', { dx: 1.6, dy: 0.5 });
  g.tok('B', 6.4, 10.9);
});
step({
  lv: 's', crop: [-0.4, -0.4, 20, 13.4], title: 'Il tecnico e la borsa', who: 'B',
  text: ['Il tecnico arriva dall’officina: scende dalla scala di servizio S4, in fondo al corridoio, e lo risale tutto. Apre la centrale termica, posa la borsa e guarda le caldaie ferme. Poi va ai contatori a riaprire l’acqua, e ci resta un minuto e mezzo, voltato verso il pannello.', 'In quel momento B entra e prende dalla borsa il mazzo di chiavi: c’è quella del locale del gruppo elettrogeno. Se il tecnico lo trova in centrale termica, è allarme.'],
}, g => {
  g.npcPath([[12.3, 13.2], [12.3, 6.4], [11.5, 5.2], [10.4, 4.85]]);
  g.chip(12.3, 8.3, '1 · arriva dalla scala S4', { dx: 0.9, dy: 0, n: 1 });
  g.npcPath([[10.1, 4.6], [11.3, 4.5], [11.75, 3.3], [11.8, 1.9]], 'T');
  g.walk([[6.4, 10.9], [6.45, 8.5], [6.45, 7], [10, 6.6], [11.2, 6.2], [11.2, 5.3], [9.8, 4.7], [9.3, 3.4]], { who: 'B' });
  g.act(9.3, 2.05, 'borsa', { dx: -0.9, a: 'r' });
  g.chip(11.8, 1.9, '2 · va ai contatori', { dx: 1.3, dy: 0, n: 1 });
});
step({
  lv: 's', crop: [-0.4, 1.5, 22, 38], title: 'La porta del generatore', who: 'B',
  text: ['Con le chiavi in mano B corre in fondo al corridoio di servizio, trenta metri più a sud, e apre la porta blindata del gruppo elettrogeno. La porta si richiude da sola: B la blocca con il fermaporta.', 'La telecamera del corridoio lo vede passare, ma B ha la divisa della lavanderia e lì sotto può stare. Il tecnico è ancora ai contatori. B torna indietro: le chiavi devono rientrare nella borsa prima che lui finisca.'],
}, g => {
  g.walk([[9.4, 4.85], [11.3, 4.85], [11.8, 6.4], [11.8, 34.2], [10.8, 35.2], [9.6, 35.2]], { who: 'B' });
  g.act(8.4, 35.2, 'porta aperta, con il fermaporta', { dx: -0.4, dy: -1.7, a: 'c' });
  g.npc('T', 11.8, 2.5);
  g.chip(11.8, 2.5, 'il tecnico è ai contatori', { dx: -1, dy: 0, a: 'r', n: 1 });
  g.chip(13.2, 20, '30 m di corridoio', { dx: 0.3, n: 1 });
  g.chip(13.2, 31.6, 'telecamera', { dx: 0.3, n: 1 });
});
step({
  lv: 's', crop: [-0.4, -0.4, 20, 13.4], title: 'Rimettere le chiavi', who: 'B, e A se serve',
  text: ['B rientra in centrale termica e rimette il mazzo nella borsa mentre il tecnico è ancora ai contatori. Camminando, tutto il giro dura poco più di un minuto: il tempo basta, con un po’ di margine.', 'Chi è in ritardo ha una seconda possibilità. Il tecnico torna in centrale, riaccende le due caldaie una alla volta e poi riprende la borsa: finché non l’ha ripresa A può richiudere la saracinesca, e lui torna ai contatori da capo. Se riprende la borsa e le chiavi non ci sono, è allarme.'],
}, g => {
  g.act(11.8, 0.6, 'se serve: A richiude l’acqua', { dx: 1.6, dy: 0.5 });
  g.walk([[12.3, 2.2], [12.1, 3.6], [12.4, 5], [12.4, 7.8]], { who: 'A' });
  g.npcPath([[10, 4.9], [11.2, 4.7], [11.5, 3.3], [11.4, 2.1]], 'T');
  g.walk([[11.3, 12.6], [11.2, 5.4], [9.9, 4.5], [9.3, 3.4]], { who: 'B' });
  g.act(9.3, 2.05, 'chiavi nella borsa', { dx: -0.9, a: 'r' });
  g.chip(11.4, 2.1, 'e il tecnico torna qui', { dx: 2.2, dy: 1.6 });
});
phase('Preparazione 3 · Il lassativo', 'C e D. Deve essere nel pranzo del portiere prima delle 13:00');
step({
  lv: 'pt', crop: [-0.4, -0.6, 54.4, 23.4], wide: true, title: 'Un pugno alle docce', who: 'C + D',
  text: ['Alle docce non ci sono telecamere, e la feritoia sul disimpegno è sopra la testa: da fuori non si vede dentro. È l’unico posto dove si può colpire un compagno. C stende D con un pugno. Da quel momento, parlando con un agente, C trova una scelta nuova: «Un detenuto è scivolato in doccia e ha battuto la testa.» L’agente va a vedere, e chi si fa male viene portato in infermeria: D finisce sul lettino del medico. Chi viene visto accanto al ferito prima di averlo detto a un agente fa scattare l’allarme.'],
}, g => {
  g.act(5.3, 3.2, '1 · C colpisce D', { dx: 0, dy: -1.9, a: 'c', r: 20 });
  g.walk([[4.4, 4.5], [9.9, 4.7], [11.6, 5], [13.6, 4.75], [15.6, 4.75]], { who: 'C' });
  g.npc('G', 17.3, 4.75);
  g.chip(17.3, 4.75, '2 · «È scivolato in doccia»', { dx: 1.2, dy: 0 });
  g.npcPath([[6.4, 3.6], [10.1, 4.75], [11.8, 6.4], [13.6, 7.5], [40.4, 7.5], [42.2, 8.6], [42.2, 16], [43.6, 16.5], [45.3, 15]], 'G');
  g.tok('D', 44.55, 13.4);
  g.chip(27, 7.5, '3 · gli agenti portano D in infermeria', { dx: 0, dy: 2.2, a: 'c', n: 1 });
});
step({
  lv: 'pt', crop: [40, 11.4, 54.4, 23], title: 'In infermeria', who: 'D',
  text: ['Il medico visita D sul lettino, poi va in degenza a prendere il ghiaccio. In quei secondi D si alza, prende il lassativo dal carrello dei farmaci e torna a stendersi. La descrizione dice: una dose, effetto dopo 90 minuti.', 'L’infermeria ha due inferriate sul corridoio dell’Ala C, una proprio davanti al lettino: prima di alzarsi D guarda fra le sbarre che non arrivi la ronda. Se il medico o un agente lo vedono in piedi, viene richiamato e perquisito. Quando lo rimandano in sezione ha la scatola in tasca: dopo mezzogiorno, se la leva manca dal pannello, deve tenersi a più di tre metri dagli agenti di ronda.'],
}, g => {
  g.npcPath([[47, 14.6], [48.4, 16.4], [48.5, 19.2], [49.4, 19.75], [51, 19.6]], 'M');
  g.chip(51, 19.6, 'M = medico', { dx: 0.4, dy: 1.3, a: 'c', n: 1 });
  g.walk([[44.9, 14.6], [43.95, 15.4], [43.95, 19.6], [46.6, 20.3]], { who: 'D' });
  g.act(48.15, 21.1, 'lassativo', { dx: 1.2, dy: 0.9 });
  g.chip(43.4, 13.2, 'inferriata', { dx: -0.5, dy: -1, a: 'r', n: 1, lead: 1 });
  g.chip(43.4, 20.3, 'inferriata', { dx: -0.5, dy: 1.5, a: 'r', n: 1, lead: 1 });
});
step({
  lv: 'pt', crop: [38, 25, 54.4, 39.6], title: 'Il portiere è vegano', who: 'D, o chiunque passi di lì',
  text: ['In fondo al corridoio dell’Ala C c’è l’inferriata della portineria. Parlando con il portiere si scopre, una frase per volta, che è vegano, che il pranzo se lo porta da casa, che lo mangia all’una, di sopra, e che quando sta male si chiude per mezz’ora nel bagno dell’atrio.', 'Il cartello sul vetro conferma l’orario: dalle 13 alle 14 al suo posto c’è un altro agente, che non racconta niente. Dove tiene il pranzo lo dicono il cuoco e gli agenti, che si lamentano del frigorifero della sala ristoro. Ogni cosa letta o ascoltata finisce nel taccuino, che è di tutti e quattro.'],
}, g => {
  g.walk([[42.2, 25.6], [42.2, 33.6], [43, 35.2], [44.6, 35.2]], { who: 'D' });
  g.act(46, 35.2, '', { r: 10 });
  g.npc('P', 47, 35.4);
  g.chip(47, 35.4, 'portiere: «Sono vegano»', { dx: 3.4, dy: -4.1, a: 'c', lead: 1 });
  g.chip(45.3, 33.45, 'inferriata', { a: 'c' });
  g.chip(46, 35.8, 'cartello: pausa 13–14', { dx: -2.6, dy: 2.8, a: 'c', n: 1, lead: 1 });
});
step({
  lv: 'p1', crop: [32.6, 10.6, 54.4, 36.4], title: 'Il pranzo nel frigorifero', who: 'D',
  text: ['Chi fa le pulizie lava anche i corridoi degli agenti, al primo piano, ma nelle loro stanze non può entrare: se un agente lo vede varcare la porta della sala ristoro, o lo vede dentro, è allarme. E dentro si vede bene: la porta è a vetri, e sul corridoio ci sono due inferriate, una accanto alla porta e una in fondo. La telecamera guarda l’armeria e non arriva fin lì. D aspetta che la ronda giri l’angolo verso l’Ala D, poi entra.', 'Nel frigorifero ci sono quattro pranzi: pasta al ragù, cotoletta e patate, insalata di riso con tonno e uova, tofu e burger vegetale. La dose è una sola: D la mette nel tofu prima che il portiere venga a prenderlo, verso le 13:10, aspetta di nuovo che la ronda si allontani ed esce. Con la dose nel pranzo sbagliato alle 14:30 sta male un altro agente, e la giornata è persa.'],
}, g => {
  g.walk([[42.2, 12.6], [42.2, 25.2], [43.4, 25.95], [45.2, 25.6], [46, 24.9], [50.7, 24.9]], { who: 'D' });
  g.act(53.2, 24.1, 'la dose nel tofu', { dx: 0.6, dy: 4.2, a: 'r', r: 11 });
  g.npcPath([[42.6, 29], [42.6, 33.2], [41.6, 35.2], [39.2, 35.2]], 'G');
  g.chip(42.6, 31, 'la ronda gira l’angolo', { dx: -2, dy: 0.6, a: 'r', n: 1 });
  g.chip(42.2, 21.5, 'la telecamera arriva qui', { dx: -1.6, dy: 0, a: 'r', n: 1, lead: 1 });
  g.chip(43.4, 24.2, 'inferriata', { dx: -1.4, dy: -0.6, a: 'r', n: 1, lead: 1 });
  g.chip(43.4, 33, 'inferriata', { dx: 1.2, dy: 0.2, n: 1, lead: 1 });
});
phase('Fuga', 'tutti e quattro. Il lassativo fa effetto alle 14:30');
step({
  lv: 's', crop: [-0.4, 1.5, 22, 38], title: 'La botola, e il rumore', who: 'A + B',
  text: ['Mentre il portiere pranza, A e B portano la leva in fondo al corridoio. La botola è alle spalle della telecamera, che guarda verso nord. Infilano il piede di porco sotto il chiusino e fanno leva una prima volta. Il ferro stride: l’agente dell’isolamento esce a vedere e arriva fino a metà corridoio.', 'A e B si mettono dietro l’angolo, davanti alla porta del generatore: da lì il corridoio non li vede. Se fanno leva di nuovo mentre l’agente è ancora in giro, lui viene fino in fondo, e chi è visto accanto alla botola forzata fa scattare l’allarme. Quando è tornato al suo posto, la seconda leva fa cedere il chiusino: la botola resta appoggiata.'],
}, g => {
  g.act(11.75, 35, '1 · rumore', { dx: 1.8, dy: 0 });
  g.npcPath([[14.6, 6.3], [12.9, 5.7], [11.9, 7.6], [11.9, 19.4]], 'G');
  g.chip(11.9, 19.4, '2 · l’agente', { dx: 1.3, dy: 0 });
  g.tok('A', 9.1, 34.7).tok('B', 9.6, 35.8);
  g.chip(9.3, 35.2, '3 · dietro il muro', { dx: -1.3, dy: 2, a: 'r' });
  g.chip(13.2, 31.6, 'telecamera', { dx: 0.3, n: 1 });
});
step({
  lv: 's', crop: [-0.4, 2.6, 22, 38], title: 'Giù dallo scivolo', who: 'C + D, poi tutti',
  text: ['Verso le 14:30 C e D si trovano alle docce. Lanciano nello scivolo qualche lenzuolo, poi si buttano a mani vuote, uno dopo l’altro, e finiscono nascosti nel carrello d’arrivo.', 'Non hanno la divisa della lavanderia, e per loro tutto il sotterraneo è vietato: se la telecamera del corridoio o l’agente alla grata li vedono, suona l’allarme. Escono dal carrello, passano dalla porta interna in lavanderia e salgono in due carrelli. A e B li spingono in fondo al corridoio, oltre la telecamera: chi spinge un carrello apre le porte da sé.'],
}, g => {
  g.act(8.85, 11.15, 'C e D cadono qui', { dx: -1, dy: -1.7, a: 'c' });
  g.walk([[8.6, 11.3], [7.95, 11.7], [7.95, 13], [9.4, 16.6], [10.2, 17.7], [11.5, 17.9], [11.9, 19.2], [11.9, 33.2]], { who: 'A' });
  g.tok('C', 11.9, 31.4, { hid: true }).tok('B', 11.9, 28.4).tok('D', 11.9, 26.6, { hid: true });
  g.chip(13, 9.5, 'grata del posto agente', { dx: 0.6, dy: 0, n: 1 });
  g.chip(13.2, 29.4, 'C e D nei carrelli', { dx: 0.3, n: 1 });
  g.chip(13.2, 23, 'la telecamera vede fin qui', { dx: 0.3, n: 1 });
});
step({
  lv: 's', crop: [-0.4, 33, 14, 44.6], title: 'Il buio', who: 'B, poi A',
  text: ['La porta del generatore è ferma sul fermaporta dalla preparazione. C e D scendono dai carrelli lì davanti, fuori dalla telecamera. Dentro, l’ordine conta: prima B chiude la valvola del gasolio, poi A sposta il quadro di scambio sul generatore.', 'Il generatore è a secco e tutto il carcere resta al buio: telecamere spente, serrature elettriche aperte. Al contrario, il generatore parte e la luce non va via: si rimette il quadro sulla rete e si riprova nell’ordine giusto.'],
}, g => {
  g.act(3.6, 41.6, '1 · valvola', { dx: 1.1, dy: -0.1 });
  g.tok('B', 5.2, 42.6);
  g.act(0.5, 35.9, '2 · quadro di scambio', { dx: 1.6, dy: 0.6 });
  g.tok('A', 1.7, 35.2);
  g.tok('C', 9.3, 34.8).tok('D', 9.9, 35.8);
  g.chip(8.4, 35.2, 'fermaporta', { dx: -0.5, dy: -0.9, a: 'r', n: 1 });
});
step({
  lv: 's', crop: [-0.4, 33, 14, 44.6], title: 'Il tecnico', who: 'A, poi C + D',
  text: ['Appena salta la luce il tecnico, in officina, si accorge che il generatore non è partito e scende a piedi dalla scala S4, che sbuca proprio accanto alla porta del locale: ci arriva in una ventina di secondi. Se raggiunge il generatore torna la luce e scatta l’allarme.', 'A riprende il piede di porco, lo aspetta accanto alla porta, dentro il locale, e lo stende appena entra. C e D intanto sollevano la botola, che pesa e va alzata in due, e scendono la scala a pioli uno alla volta: al buio si vede a due metri, e la botola è a quasi tre dalla strada del tecnico. Basta che non siano dentro il locale o davanti alla porta.'],
}, g => {
  g.npcPath([[10.6, 38.6], [10.1, 36.9], [9.7, 35.7], [8.9, 35.2]], 'T');
  g.chip(10.6, 38.6, 'dalla scala S4', { dx: 1.2, dy: 1.6, n: 1 });
  g.act(8.4, 35.2, '1 · A colpisce il tecnico', { dx: -1.6, dy: 2.2, a: 'r', r: 16 });
  g.tok('A', 7.2, 34.55);
  g.tok('B', 5.7, 42.4).tok('C', 11.2, 34.3).tok('D', 12.4, 35.5);
  g.act(11.75, 35, '2 · botola, in due', { dx: 0.9, dy: -1.5, a: 'c' });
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
  text: ['Sotto la botola ci si fa la scaletta: il primo sale e aiuta gli altri. Sono passate le 14:30 e la portineria è vuota fino alle 15:00: il portiere è chiuso nel bagno dell’atrio, la strada che ha fatto si vede sul pavimento, e in quella mezz’ora di lì non passa nessun altro.', 'Con il buio la porta dell’atrio e il portone si aprono a mano. Si passa davanti alla porta del bagno e si esce: quando tutti e quattro sono sulla strada, è fatta. Se in portineria c’è ancora il portiere, o il suo sostituto, è allarme.'],
}, g => {
  g.act(48.7, 35, 'botola: scaletta', { dx: -0.9, dy: -1.5, a: 'r' });
  for (const [x, y] of [[47.7, 37.5], [48.45, 38.2], [49.1, 39.3], [49.9, 40.2], [50.8, 41], [51.6, 41.7]]) g.poo(x, y);
  g.walk([[48.9, 35.3], [48.9, 37.6], [48.65, 38.2], [48.4, 39.4], [49.3, 42], [50, 43.4], [50, 45.4]]);
  g.tok('D', 48.9, 36).tok('C', 48.2, 39.6).tok('B', 48.9, 41.4).tok('A', 50, 43.2);
  g.npc('P', 52.4, 43.3);
  g.chip(50, 44, 'portone', { dx: -1.1, dy: -0.4, a: 'r' });
});

/* ================= 2 · I TETTI ================= */
const SQUADRA = [['A', 'lavanderia'], ['B', 'lavanderia'], ['C', 'officina'], ['D', 'pulizie']];
route({
  id: 'tetti', n: 2, name: 'I tetti',
  trick: 'Dal nodo dei ballatoi una porta di manutenzione dà sul tetto basso; da lì una scala di ferro sale sul tetto dell’Ala D, l’unico che guarda la strada. Per arrivarci servono tre cose: una corda e un tronchese già sul tetto, l’altana di nord-ovest vuota, e qualcuno che apra la porta. All’altana pensa una pizza, alla porta un pallone.',
  team: SQUADRA,
  objects: [
    ['Corda da carico', 'Venti metri. Regge il peso di un uomo.'],
    ['Tronchese', 'Taglia lucchetti e catene. È un attrezzo contato.'],
    ['Pallone', 'Si tira a canestro. Tirato sopra il muro basso del cortile finisce sul tetto.'],
    ['Telefono dei detenuti', 'Chiama i numeri scritti nel taccuino.'],
  ],
  exit: 'Con la corda, dal tetto dell’Ala D sulla strada. Si vince quando tutti e quattro sono sulla strada.',
  status: ['no', 'Solo progetto', 'Non è ancora nel gioco. I lavori sono quelli della via 1 e le regole comuni sono le stesse. Di nuovo ci sono tre azioni, ognuna con un tasto solo: lanciare sul tetto dal cortile, telefonare, calarsi con la corda. E due personaggi: il comandante, che a mezzogiorno scende in mensa, e il fattorino della pizza.'],
  times: [
    ['11:30', 'Fino alle 13:30 la cucina ha i fuochi accesi: solo in quelle due ore un pallone nel camino fa fumo.'],
    ['11:45', 'L’ora giusta per ordinare la pizza: arriva mezz’ora dopo, e Marchetti resta via dall’altana per tre quarti d’ora.'],
    ['12:00', 'Controllo degli attrezzi in officina: se il tronchese manca, da qui in poi le ronde perquisiscono. A quell’ora deve essere già sul tetto.'],
    ['12:00', 'Il comandante lascia l’ufficio e scende in mensa ad assaggiare il pranzo. Ci resta fino alle 13:00.'],
    ['12:05', 'L’ora giusta per il pallone. Il tecnico apre la porta sul tetto un quarto d’ora dopo, e resta al camino venti minuti: un minuto vero.'],
    ['13:30', 'Conta: a quell’ora bisogna essere già sulla strada.'],
  ],
  clues: [
    ['Nodo ovest dei ballatoi, porta in fondo', 'Targa: «Porta di manutenzione · tetto basso. Chiave: comandante e tecnico. Chi esce la aggancia al muro e la richiude rientrando.»', 'Da dove si esce, e chi può aprire. Il tecnico, mentre è sul tetto, la lascia aperta.'],
    ['Biancheria del primo piano, finestra', 'Fuori ci sono la passerella, la porta e la finestra dell’ufficio del comandante e, sul tetto alto, l’altana di nord-ovest, che guarda proprio lì.', 'Chi esce dalla porta è visto due volte: dall’altana e dal comandante.'],
    ['Corridoio degli uffici, primo piano, in fondo', 'Dal vetro dell’uscita di sicurezza si vede la scala di ferro che sale sul tetto dell’Ala D, chiusa da un cancelletto con il lucchetto. Sul vetro: «Uscita allarmata».', 'Serve qualcosa che tagli un lucchetto. E da quell’uscita non si passa.'],
    ['Officina, pannello degli attrezzi', 'La descrizione del tronchese: «Taglia lucchetti e catene.»', 'Con che cosa si apre il cancelletto.'],
    ['Sotterraneo, deposito', 'Sullo scaffale della ferramenta, la corda da carico: «Venti metri. Regge il peso di un uomo.»', 'Con che cosa si scende.'],
    ['Officina, carrello del tecnico', 'Registro degli interventi: «Pallone dei detenuti nel camino della cappa. Fumo in tutta la cucina. Salito dal ballatoio: venti minuti chino sul camino per tirarlo fuori.»', 'Come far salire il tecnico sul tetto, e quanto ci resta.'],
    ['Cortile, muro ovest', 'Una riga di vernice per terra e una scritta dei detenuti: «Da qui, tre punti». Sopra il muro, a sei metri, spunta il camino della cucina.', 'Da dove si tira il pallone.'],
    ['Inferriata della portineria', 'Sul vetro c’è il volantino della pizzeria «Da Gennaro»: il numero di telefono e «consegna in 30 minuti». Il portiere racconta di chi è.', 'Come svuotare l’altana, e il numero da chiamare.'],
    ['Mensa, il cuoco', '«A mezzogiorno in punto scende il comandante ad assaggiare. Si siede e fino all’una non si alza.»', 'Quando l’ufficio del comandante è vuoto.'],
    ['Sala comune, il detenuto anziano', '«Sul tetto dell’Ala D ci sono le parabole della televisione. Lì sotto c’è la strada, mica il cortile.»', 'Dove legare la corda.'],
  ],
  lines: [
    ['Il portiere', 'all’inferriata, dopo le frasi sul suo pranzo', ['«Lo vedi il volantino? È di Marchetti, quello dell’altana di nord-ovest. Ordina da Gennaro tutti i santi giorni.»', '«Quando arriva il fattorino lo chiamo, e lui scende di corsa a prendersela. Dice che se gliela porto su io arriva fredda.»', '«Poi se la mangia qui nell’atrio, in piedi. Tre quarti d’ora con l’altana vuota. Ma tu non l’hai sentito da me.»']],
    ['Il cuoco', 'al banco della mensa', ['«A mezzogiorno in punto scende il comandante ad assaggiare. Si siede e fino all’una non si alza.»', '«L’anno scorso mi è finito un pallone nel camino della cappa. Fumo dappertutto: ho servito il pranzo con le finestre aperte.»']],
    ['Il detenuto anziano', 'in sala comune', ['«Il tetto basso lo vedi dal cortile: è alto come il muro. Un tiro buono ci arriva.»', '«Sul tetto dell’Ala D ci sono le parabole della televisione. Lì sotto c’è la strada, mica il cortile.»']],
    ['Il telefono', 'scelta nuova, quando il numero è nel taccuino', ['«Pizzeria Da Gennaro? Una margherita per Marchetti, altana di nord-ovest, casa circondariale.»']],
    ['La pizzeria', 'risponde', ['«Marchetti? Il solito. Mezz’ora e siamo lì.»']],
  ],
});
phase('Preparazione 1 · La corda e il tronchese', 'A e C, la mattina: prima delle 12:00 devono essere tutti e due sul tetto');
step({
  lv: 's', crop: [-0.4, 23, 16, 41.4], title: 'La corda del deposito', who: 'A',
  text: ['A lavora in lavanderia, e nel deposito può entrare. Sullo scaffale della ferramenta c’è una corda da carico: venti metri, regge il peso di un uomo. La prende, percorre il corridoio di servizio e sale dalla scala S4.', 'La corda è grande e si porta in mano. Averla in mano non è un’infrazione: la telecamera vede un lavorante della lavanderia che porta su del materiale.'],
}, g => {
  g.act(4.4, 28.25, 'corda da carico', { dx: 0.2, dy: -2.3, a: 'c' });
  g.walk([[4.6, 28.95], [8.6, 28.95], [10, 28.1], [11.8, 28.8], [11.8, 34.4], [10.8, 35.2], [9.7, 36], [10.4, 38.3]], { who: 'A' });
  g.chip(13.2, 31.6, 'telecamera', { dx: 0.3, n: 1 });
  g.chip(10.7, 39.4, 'scala S4: si sale', { dx: 1.4, dy: 0.4, n: 1 });
});
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 45.6], title: 'Il tronchese', who: 'C',
  text: ['C lavora in officina. Stacca il tronchese dal pannello a sagome quando il capo d’arte guarda da un’altra parte: se lo vede staccarlo, C viene richiamato e perquisito. Il tronchese è piccolo e sta in tasca, dove lo trova solo una perquisizione.', 'Sul pannello resta la sagoma vuota. Al controllo delle 12:00 il capo d’arte se ne accorge, e da quel momento le ronde perquisiscono i giocatori che incrociano: per questo il tronchese deve salire sul tetto la mattina. C esce dall’officina e va in cortile.'],
}, g => {
  g.npc('K', 23.5, 42.1);
  g.act(23.7, 43.4, 'tronchese', { dx: -1.4, dy: 0.9, a: 'r' });
  g.walk([[24.9, 42.6], [24.95, 41.4], [24.6, 40.3], [21.9, 39.9], [21.9, 38.15], [15.9, 38.15], [14.7, 37.3], [14.6, 35.6], [12.6, 35], [11.8, 33.9]], { who: 'C' });
  g.chip(23.5, 42.1, 'K = capo d’arte', { dx: 1.2, dy: -1.3, a: 'c', n: 1 });
  g.chip(27.6, 39.6, 'controllo alle 12:00', { a: 'c', n: 1 });
  g.chip(11.8, 33.9, 'verso il cortile', { dx: 1.2, dy: 0.2, n: 1 });
  g.npc('T', 14.9, 42.6);
  g.chip(14.9, 42.6, 'T = tecnico', { dx: 0.9, dy: 1.1, n: 1 });
});
step({
  lv: 'pt', crop: [8, 10.6, 31, 36], title: 'Dal cortile al tetto', who: 'A + C',
  text: ['La mattina, prima dell’ora d’aria, in cortile non c’è nessun agente, e la telecamera guarda l’angolo opposto. A e C si trovano sotto la tettoia, contro il muro ovest: è alto tre metri e mezzo, e sopra c’è il tetto basso. Da lì lanciano sul tetto prima la corda, poi il tronchese.', 'Il punto conta. Il ferro che cade sul tetto fa rumore: da sotto la tettoia l’ufficio del comandante è a più di quindici metri, e lui non sente. Tirato più a nord, il comandante esce a vedere e si porta via tutto.'],
}, g => {
  g.walk([[11.8, 33.6], [11.8, 15], [12.5, 14.2], [14.6, 14.4], [14.7, 20], [14.6, 28.9]], { who: 'A' });
  g.tok('C', 15.9, 30.3);
  g.act(13.7, 30.2, '1 · corda   2 · tronchese', { dx: 3.4, dy: 2.6, a: 'c', r: 9 });
  g.obj([[13.6, 30.2], [11.3, 30.2]], { gap: 0 });
  g.chip(11.8, 30.2, 'cadono sul tetto basso', { dx: -1.6, dy: 1.6, a: 'c', n: 1 });
  g.chip(17, 28.3, 'tettoia', { a: 'c', n: 1 });
  g.chip(11.8, 22, 'sopra il corridoio c’è il tetto', { dx: 1.5, dy: 0, n: 1 });
  g.chip(30, 24, 'la telecamera guarda di là', { a: 'r', dy: -4.2, n: 1 });
});
phase('Preparazione 2 · Che cosa c’è sul tetto', 'gli indizi: chiunque al primo piano, D nel corridoio degli uffici, C in officina');
step({
  lv: 'p1', crop: [-0.4, -0.4, 18, 17], title: 'La porta di manutenzione', who: 'chiunque',
  text: ['Al primo piano, in fondo al nodo ovest dei ballatoi, c’è una porta blindata con una targa: dà sul tetto basso, la chiave ce l’hanno il comandante e il tecnico, e chi esce la aggancia al muro per richiuderla quando rientra. Il comandante ci passa ogni volta che va in ufficio.', 'Dalla finestra della biancheria si vede che cosa c’è fuori: cinque metri di passerella all’aperto, la porta e la finestra dell’ufficio del comandante e, sul tetto alto, l’altana di nord-ovest, che guarda proprio la passerella. Chi esce di lì è visto due volte.'],
}, g => {
  g.act(11.7, 12, 'porta di manutenzione: la targa', { dx: 1.4, dy: 2.2, a: 'c' });
  g.tok('B', 11.8, 10.2);
  g.tok('D', 7.1, 11);
  g.chip(7.1, 12, 'finestra: si vede la passerella', { dx: 0.4, dy: 2.9, a: 'c', lead: 1 });
  g.chip(6.2, 14.7, 'finestra del comandante', { dx: 0.6, dy: 1.6, lead: 1, n: 1 });
  g.chip(9, 12.8, 'passerella', { dx: 0, dy: -0.1, a: 'c', n: 1 });
});
step({
  lv: 'p1', crop: [6, 31, 27, 44.6], title: 'La scala e il lucchetto', who: 'D',
  text: ['Chi fa le pulizie lava anche il corridoio degli uffici, al primo piano. In fondo, verso ovest, c’è l’uscita di sicurezza sul tetto basso: è allarmata e non si apre. Ma ha un vetro.', 'Dal vetro D vede il tetto basso da sud: tre metri più in là c’è la scala di ferro che sale sul tetto dell’Ala D, chiusa da un cancelletto con il lucchetto. Nel taccuino finisce l’indizio: per salire serve qualcosa che tagli un lucchetto.'],
}, g => {
  g.walk([[26.6, 35.2], [14.6, 35.2]], { who: 'D' });
  g.act(13, 35.2, 'uscita di sicurezza: il vetro', { dx: -0.6, dy: -1.9, a: 'c', r: 9 });
  g.act(12.45, 38.7, 'scala di ferro, con il lucchetto', { dx: -0.9, dy: 2, a: 'c', r: 10 });
  g.chip(8.8, 36.4, 'tetto basso', { a: 'c', n: 1 });
  g.chip(26.6, 33.6, 'corridoio degli uffici', { a: 'r', n: 1 });
});
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 45.6], title: 'Il registro del tecnico', who: 'C',
  text: ['Il tecnico lavora nell’angolo dell’officina, al suo carrello. Appeso al carrello c’è il registro degli interventi, e C lo legge: l’anno scorso un pallone dei detenuti è finito nel camino della cappa, la cucina si è riempita di fumo, e lui è dovuto salire sul tetto dal ballatoio. Venti minuti chino sul camino per tirarlo fuori.', 'È il modo di farsi aprire la porta: il tecnico la aggancia al muro e va al camino. In cortile, contro il muro ovest, una riga di vernice e una scritta dei detenuti dicono da dove si tira: «Da qui, tre punti».'],
}, g => {
  g.npc('T', 14.9, 42.6);
  g.act(14, 43.5, 'registro degli interventi', { dx: 2.6, dy: 1.2, r: 10 });
  g.walk([[19.6, 42.9], [17.6, 43], [16.2, 43.3]], { who: 'C' });
  g.npc('K', 23.5, 42.1);
});
phase('Preparazione 3 · Una pizza per l’altana', 'chiunque per l’indizio, B al telefono: la pizza arriva mezz’ora dopo');
step({
  lv: 'pt', crop: [38, 25, 54.4, 39.6], title: 'Il volantino della pizzeria', who: 'chiunque',
  text: ['All’inferriata della portineria, sul vetro, è attaccato un volantino: pizzeria «Da Gennaro», consegna in 30 minuti, e il numero di telefono, che finisce nel taccuino. Il portiere racconta il resto: il volantino è di Marchetti, l’agente dell’altana di nord-ovest, che ordina una pizza tutti i giorni.', 'Quando il fattorino è al portone, il portiere chiama l’altana e Marchetti scende a prendersela: poi la mangia in piedi nell’atrio. Fra le scale, la strada e la pizza, l’altana resta vuota per tre quarti d’ora.'],
}, g => {
  g.walk([[42.2, 25.6], [42.2, 33.6], [43, 35.2], [44.6, 35.2]], { who: 'B' });
  g.act(46, 35.2, '', { r: 10 });
  g.npc('P', 47, 35.4);
  g.chip(47, 35.4, 'portiere: «È di Marchetti»', { dx: 3.4, dy: -4.1, a: 'c', lead: 1 });
  g.chip(45.3, 33.45, 'inferriata', { a: 'c' });
  g.chip(46, 35.8, 'volantino: Da Gennaro, 30 minuti', { dx: -1.4, dy: 2.8, a: 'c', n: 1, lead: 1 });
});
step({
  lv: 'pt', crop: [38, -0.6, 54.4, 13], title: 'Una margherita per l’altana', who: 'B',
  text: ['I telefoni dei detenuti sono nella stanza della posta. Con il numero nel taccuino, alzando la cornetta B trova una scelta nuova: una margherita per Marchetti, altana di nord-ovest. La pizzeria risponde: «Il solito. Mezz’ora e siamo lì.»', 'Da quel momento ci sono trenta minuti, cioè un minuto e mezzo vero. La telefonata va fatta verso le 11:45: la pizza arriva alle 12:15, quando il comandante è già in mensa.'],
}, g => {
  g.walk([[40.4, 6], [42.2, 5.6], [43.8, 4.8], [49, 3.2], [52.5, 2.1]], { who: 'B' });
  g.act(53.7, 2.1, 'telefono', { dx: -3.2, dy: -1.2, a: 'c', r: 9 });
  g.chip(46, 9.8, 'spaccio', { a: 'c', n: 1 });
});
phase('Fuga', 'tutti e quattro, fra le 12:00 e le 13:00');
step({
  lv: 'pt', crop: [-0.4, 10.6, 31, 36], wide: true, title: 'Il pallone nel camino', who: 'C',
  text: ['Alle 12:05 il comandante è già seduto in mensa e la cucina ha tutti i fuochi accesi. C prende il pallone dal campo, si mette sulla riga di vernice contro il muro ovest e tira: il pallone scavalca il muro, rimbalza sul tetto basso e si infila nel camino della cappa. In un minuto la cucina è piena di fumo: i cuochi escono in mensa tossendo, il servizio si ferma e l’agente della mensa fa chiamare il tecnico. C non resta a guardare: corre verso i ballatoi.'],
}, g => {
  g.act(26.6, 21.5, '1 · pallone', { dx: 0, dy: -1.9, a: 'c', r: 9 });
  g.walk([[25.9, 21.9], [18, 24.6], [14.4, 25.6]], { who: 'C' });
  g.obj([[13.7, 25.6], [6.6, 25.6]], { gap: 8 });
  g.act(5.9, 25.6, '2 · nel camino della cappa: fumo', { dx: 0.2, dy: 2.9, a: 'c', r: 12 });
  g.chip(14.4, 25.6, 'la riga di vernice', { dx: 1.3, dy: 1.3, n: 1 });
  g.chip(5.3, 17.4, 'il comandante assaggia il pranzo', { dx: 0, dy: -4, a: 'c', n: 1 });
  g.npcPath([[4.6, 23.2], [5.2, 21.2], [6.4, 19.6]]);
  g.chip(6.4, 19.6, 'i cuochi escono', { dx: 1, dy: 0.2, n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, -0.6, 27, 45.6], title: 'Il tecnico sale sul tetto', who: 'nessuno: si aspetta',
  text: ['Il tecnico lascia il carrello, esce dall’officina e risale tutto il corridoio dell’Ala B. Al nodo ovest apre la porta blindata della scala S1, quella degli agenti, e sale al primo piano: ci arriva circa un quarto d’ora dopo il tiro, tre quarti di minuto veri.', 'C, che ha tirato, ha lo stesso tempo per arrivare ai ballatoi dall’altra parte: sala comune, scala del blocco celle, ballatoio. Di corsa ce la fa con margine.'],
}, g => {
  g.npcPath([[14.9, 42.6], [14.6, 37.2], [14.5, 35.5], [11.9, 35], [11.8, 7.4], [10, 6.8], [5.8, 6.8]], 'T');
  g.chip(11.8, 22, 'corridoio dell’Ala B', { dx: 1.5, n: 1 });
  g.chip(5.8, 6.8, 'scala S1: si sale', { dx: -1.2, dy: 2.4, a: 'c' });
  g.walk([[14.4, 25.6], [14.4, 14.6], [12.6, 14.2], [11.8, 12.6], [12.2, 7.2], [14.4, 6.2], [26.4, 6.2]], { gap: 0 });
  g.tok('C', 20, 6.2);
  g.chip(20, 6.2, 'C: ai ballatoi', { dx: 1.4, dy: 2.2, a: 'c', n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, -0.6, 54.4, 45.6], wide: true, title: 'La pizza è arrivata', who: 'nessuno: si aspetta',
  text: ['Alle 12:15 il fattorino è al portone. Il portiere chiama l’altana, e Marchetti scende: scala S1, sala comune, corridoio dell’Ala C, portineria, atrio. Da lì non torna prima dell’una. Sulle scale incrocia il tecnico che sale, e nessuno dei due si chiede niente. Se la pizza non è stata ordinata, Marchetti resta al suo posto e vede chiunque esca sulla passerella: è allarme.'],
}, g => {
  g.npcPath([[4.6, 6.8], [9.8, 6.6], [11.8, 5.8], [14, 6], [40.4, 6], [42.2, 7.4], [42.2, 33.4], [43.4, 35.2], [45.6, 35.2], [47.4, 36.4], [47.5, 38.8], [49.6, 41.2]], 'M');
  g.chip(4.6, 6.8, 'M = Marchetti, dall’altana', { dx: 0.4, dy: 2.6, a: 'c' });
  g.act(50, 43.4, 'il fattorino, con la pizza', { dx: -2.4, dy: -0.2, a: 'r', r: 10 });
  g.npc('T', 2.6, 8.4);
  g.chip(2.6, 8.4, 'T = il tecnico sale', { dx: 0.2, dy: -3.4, a: 'c', n: 1 });
  g.chip(27, 6, 'sala comune', { dx: 0, dy: 2.6, a: 'c', n: 1 });
});
step({
  lv: 'p1', crop: [-0.4, -0.4, 18, 17], title: 'La porta aperta', who: 'tutti e quattro',
  text: ['I quattro aspettano nella biancheria del primo piano: dall’inferriata vedono il nodo, dalla finestra la passerella. Il tecnico arriva dalla scala S1, apre la porta di manutenzione, la aggancia al muro ed esce. Dalla finestra lo si vede andare verso sud.', 'Prima di muoversi si controllano tre cose. L’ufficio del comandante è vuoto: è in mensa fino all’una. L’altana è vuota: Marchetti è sceso per la pizza. E la ronda dei ballatoi è appena ripartita verso est: nel nodo ripassa dopo una quarantina di secondi. Poi si esce, uno dietro l’altro.'],
}, g => {
  g.npcPath([[4.6, 6.8], [7.6, 6.8], [10.2, 5], [11.5, 5.6], [11.7, 11.2], [11.7, 13.2]], 'T');
  g.tok('A', 6.3, 9.3).tok('B', 7.7, 9.3).tok('C', 9.1, 9.3).tok('D', 7.1, 11);
  g.act(11.7, 12, 'porta agganciata al muro', { dx: 1.2, dy: 2.4, a: 'c' });
  g.npcPath([[13.6, 4.5], [17.4, 4.4]], 'G');
  g.chip(17.4, 4.4, 'la ronda va verso est', { dx: -0.4, dy: 1.5, a: 'r', n: 1 });
  g.chip(3.2, 14, 'vuoto fino alle 13:00', { dx: 0, dy: 2.2, a: 'c', n: 1 });
  g.chip(10.6, 9.4, 'inferriata', { dx: -0.4, dy: -1.2, a: 'r', n: 1, lead: 1 });
});
step({
  lv: 't', crop: [-0.4, -0.4, 20, 33], title: 'Alle spalle del tecnico', who: 'tutti e quattro',
  text: ['Fuori dalla porta ci sono la passerella e poi il tetto basso, lungo trenta metri. Il tecnico è a metà, chino sul camino della cappa e voltato verso il muro di cinta: ci resta venti minuti, un minuto vero.', 'I quattro gli passano alle spalle, lungo il parapetto del cortile, dove a quell’ora non c’è nessuno, e lontano dai lucernari della mensa: da sotto si vede chi ci cammina accanto. In fondo, vicino al parapetto, ci sono la corda e il tronchese lanciati la mattina.'],
}, g => {
  g.walk([[11.7, 12.4], [12.1, 14.4], [12.2, 28.6]]);
  g.tok('A', 12.2, 17.2).tok('B', 12.2, 20).tok('C', 12.2, 22.8).tok('D', 12.2, 14.6);
  g.npc('T', 7.9, 25.3);
  g.chip(7.9, 25.3, 'il tecnico, al camino', { dx: -0.4, dy: 2.4, a: 'c' });
  g.act(11.6, 30.2, 'corda e tronchese', { dx: -1.3, dy: 0.8, a: 'r', r: 10 });
  g.chip(1.8, 1.8, 'altana vuota', { dx: 2.4, dy: 0.4 });
  g.chip(6, 17.5, 'lucernari della mensa', { dx: 0, dy: 2.4, a: 'c', n: 1 });
  g.chip(3.2, 14, 'ufficio vuoto', { a: 'c', n: 1 });
  g.chip(11.7, 12, 'porta', { dx: 1.2, dy: -1.2, n: 1 });
});
step({
  lv: 't', crop: [-0.4, 26, 24, 45.6], title: 'Il lucchetto della scala', who: 'C, poi tutti',
  text: ['In fondo al tetto basso c’è la scala di ferro che sale sul tetto dell’Ala D. Il cancelletto è chiuso da un lucchetto: C lo taglia con il tronchese. Poi si sale, uno alla volta.', 'Il lucernario della baia è lì accanto: sotto c’è l’agente di guardia al furgone, e chi ci passa sopra gli fa ombra. Il tecnico intanto ha finito: riattraversa il tetto con il pallone sotto il braccio, rientra e richiude la porta. Indietro non si torna.'],
}, g => {
  g.walk([[12.2, 28.6], [12.2, 36.8], [12.4, 38.2]]);
  g.act(12.45, 38.7, 'lucchetto: il tronchese', { dx: -1.2, dy: 2.2, a: 'r', r: 10 });
  g.tok('C', 11.4, 37.4).tok('A', 12.2, 34.6).tok('B', 12.2, 32.4).tok('D', 12.2, 30.2);
  g.chip(4.5, 39.5, 'lucernario della baia', { dx: 0, dy: -2.9, a: 'c', n: 1 });
  g.walk([[13.1, 38.7], [16, 38.7]], { gap: 0 });
  g.chip(18, 38.7, 'tetto dell’Ala D, più in alto', { dx: 0, dy: -1.6, a: 'c', n: 1 });
});
step({
  lv: 't', crop: [10, 31, 46, 45.9], wide: true, title: 'Il palo delle parabole', who: 'A',
  text: ['Il tetto dell’Ala D è alto sette metri e guarda la strada. L’altana di sud-est ne sorveglia la metà verso il portone: si resta a ovest, dove non arriva. A pochi passi dalla scala ci sono le due parabole della televisione, su un palo murato nel tetto. A lega la corda al palo e la cala dal lato della strada.'],
}, g => {
  g.walk([[13.1, 38.7], [18.4, 38.7], [20.5, 39.4]]);
  g.act(20.5, 40, 'palo delle parabole: qui si lega la corda', { dx: 2.4, dy: -2.6 });
  g.tok('A', 19.2, 42.9).tok('B', 18.2, 38.7).tok('C', 16.2, 38.7).tok('D', 14.3, 38.7);
  g.obj([[20.5, 42.2], [20.5, 44.4]], { gap: 0 });
  g.chip(27, 45.2, 'STRADA', { a: 'c', n: 1 });
  g.chip(38.5, 36.6, 'l’altana guarda da questa parte', { dx: 0, dy: -2.6, a: 'c', n: 1 });
});
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 46.6], title: 'La calata', who: 'tutti e quattro',
  text: ['Ci si cala uno alla volta, sette metri, lungo il muro dell’officina. A quell’ora dietro le finestre non c’è nessuno: i falegnami e il capo d’arte sono a pranzo, e il tecnico sta ancora scendendo dal tetto con il pallone.', 'Quando tutti e quattro hanno i piedi sulla strada, è fatta. La conta delle 13:30 trova la cella vuota e una corda che dondola.'],
}, g => {
  g.obj([[20.5, 43.2], [20.5, 45.9]], { gap: 0 });
  g.act(20.5, 44, 'la corda scende qui', { dx: 2.2, dy: -1.4, r: 9 });
  g.tok('A', 18.2, 45.7).tok('B', 22.6, 45.7).tok('C', 20.5, 45.5).tok('D', 20.5, 42.6, { hid: true });
  g.chip(18.6, 39.8, 'officina vuota: sono tutti a pranzo', { a: 'c', n: 1 });
});

/* ================= 3 · IL FURGONE ================= */
route({
  id: 'furgone', n: 3, name: 'Il furgone',
  trick: 'Due volte al giorno un furgone entra a marcia indietro nella baia di carico, viene scaricato e riparte vuoto. Per ripartire con lui servono tre cose: sapere come l’agente della baia lo fa uscire, un tiramisù che lo attiri nella cella frigorifera, e una divisa da cuoco per essere lì a chiudergli la porta.',
  team: SQUADRA,
  objects: [
    ['Caffè del distributore', 'Un bicchierino. Si beve, o si porta a qualcuno.'],
    ['Divisa da cuoco', 'Chi la indossa, in cucina e in dispensa è al suo posto. Da meno di tre metri un agente guarda la faccia.'],
    ['Mestolo', 'Di legno, lungo un braccio. Robusto.'],
    ['Citofono della baia', 'Chiama la portineria.'],
  ],
  exit: 'Dalla carraia, dentro il furgone. Si vince quando il furgone è sulla strada con tutti e quattro a bordo.',
  status: ['no', 'Solo progetto', 'Non è ancora nel gioco. I lavori sono quelli della via 1 e le regole comuni sono le stesse. Di nuovo ci sono tre azioni, ognuna con un tasto solo: indossare una divisa, bussare sul furgone, parlare al citofono. L’agente della baia è quello che nel gioco sta già lì di guardia; il cuoco, Rinaldi e il portiere hanno qualche frase in più.'],
  times: [
    ['09:00', 'Primo furgone. Riparte verso le 09:40: è il momento di guardare come si fa.'],
    ['13:00', 'Entro quest’ora il cuoco deve avere i suoi tre caffè.'],
    ['13:15', 'Il cuoco porta la teglia nella cella frigorifera: dal corridoio si vede passare.'],
    ['14:30', 'Secondo furgone. Gli scaricatori lo svuotano in mezz’ora.'],
    ['15:00', 'Benedetti manda via gli scaricatori e va «a controllare la dispensa».'],
    ['15:30', 'L’autista si stanca di aspettare e scende a cercare l’agente: a quell’ora bisogna essere già partiti.'],
  ],
  clues: [
    ['Pianerottolo della scala S4, cancello della baia', 'Fra le sbarre si vede e si sente tutto. Verso le 09:40 Benedetti finisce l’ispezione, va al citofono e dice: «Portineria? Furgone in uscita.» Poi batte due colpi sulla fiancata: l’autista mette in moto e la serranda si alza.', 'Che cosa fa partire il furgone: una frase al citofono e due colpi.'],
    ['Cancello della baia, cartello', '«Baia di carico. L’autista non scende dal mezzo. La serranda si comanda dalla portineria. Il cancello si apre dall’interno.»', 'L’autista resta in cabina, voltato verso la strada. E il cancello qualcuno lo deve aprire da dentro.'],
    ['Cancello della baia', 'La telecamera è appena dentro il cancello e guarda il fianco del furgone dalla parte del montacarichi. Il muro della dispensa e l’altro fianco restano fuori.', 'Da dove si passa senza finire davanti alla telecamera.'],
    ['Mensa, il cuoco al banco', 'Il tiramisù, Benedetti che alle tre va a mangiarselo nella cella frigorifera, la cella che si chiude da fuori. E oggi il tiramisù non si fa: è finito il caffè.', 'Che cosa attira l’agente della baia, dove e a che ora. E che cosa manca.'],
    ['Sala comune, distributore', 'La descrizione del caffè: «Un bicchierino. Si beve, o si porta a qualcuno.»', 'Dove trovare il caffè per il cuoco.'],
    ['Corridoio dell’Ala B, l’agente Rinaldi', '«Alle tre Benedetti non cercarlo: controlla la dispensa. Mezz’ora, tutti i giorni. Io non ho visto niente.»', 'Dalle tre nessuno si stupisce se Benedetti non è in baia.'],
    ['Corridoio dell’Ala B, inferriata della dispensa', 'Alle 13:15 il cuoco passa con la teglia e la chiude nella cella frigorifera. Sopra c’è un biglietto: «Non toccare. Benedetti, dico a te.»', 'Il tiramisù c’è: alle tre Benedetti lascerà la baia.'],
    ['Lavanderia, scaffale del pulito', 'Due divise da cuoco di ricambio. La descrizione dice dove si può stare con quella addosso, e che da vicino non inganna nessuno.', 'Come stare in cucina senza essere richiamati.'],
    ['Sotterraneo, corridoio di servizio', 'Il cartello sotto la telecamera: «Corridoio riservato ai lavoranti della lavanderia.»', 'La divisa da cuoco non si indossa nel sotterraneo: lì sotto farebbe scattare l’allarme.'],
    ['Cucina, sopra l’isola di cottura', 'La descrizione del mestolo: «Di legno, lungo un braccio. Robusto.»', 'Che cosa infilare negli occhielli della cella.'],
  ],
  lines: [
    ['Il cuoco', 'al banco della mensa, una frase per volta', ['«Il mio tiramisù lo conoscono anche al ministero. Lo faccio la mattina, e alle tre è pronto in cella frigorifera.»', '«Solo che alle tre in punto arriva Benedetti, quello della baia. Entra nella cella, si tira dietro la porta e me ne mangia mezza teglia. Crede che non lo sappia nessuno.»', '«Un giorno lo chiudo dentro. Da dentro c’è il maniglione, ma basta infilare un mestolo negli occhielli del lucchetto e non esce più nessuno.»', '«Oggi però niente tiramisù: è finito il caffè. Se prima dell’una mi porti tre caffè del distributore, lo faccio. E una fetta è tua.»']],
    ['Il cuoco', 'al terzo caffè', ['«Questo è parlare. All’una e un quarto è in cella. Tu non hai visto niente.»']],
    ['L’agente Benedetti', 'dal cancello della baia', ['«Circolare. Qui si lavora.»', '«Alle tre ho da controllare la dispensa. Tutti i giorni. È il regolamento.»']],
    ['L’agente Rinaldi', 'nel corridoio dell’Ala B', ['«Alle tre Benedetti non cercarlo: controlla la dispensa. Mezz’ora, tutti i giorni. Io non ho visto niente.»']],
    ['Il citofono della baia', 'tre scelte: quella giusta è la prima', ['«Portineria? Furgone in uscita.»', '«Aprite la serranda.»', '«Qui baia, tutto a posto.»']],
    ['Il portiere', 'al citofono', ['«Ricevuto. Alzo.»', 'Con una frase sbagliata: «Chi parla? Passami Benedetti.»']],
  ],
});
phase('Preparazione 1 · Guardare il furgone delle nove', 'D, che lava i corridoi dell’Ala B; o chiunque passi di lì');
step({
  lv: 'pt', crop: [-0.4, 29.4, 17, 46.4], title: 'Il furgone delle nove', who: 'D',
  text: ['Alle 09:00 il primo furgone entra a marcia indietro nella baia: il muso resta verso la serranda, il portellone verso l’interno. Tre detenuti lo scaricano. D lava il pavimento del pianerottolo della scala S4, dove può stare: fra le sbarre del cancello vede tutta la baia.', 'L’autista non scende mai: resta in cabina, voltato verso la strada. L’agente della baia, Benedetti, non perde d’occhio il furgone: finché c’è lui, lì dentro non si fa niente.'],
}, g => {
  g.tok('D', 10.6, 35.2);
  g.chip(8.4, 35.2, 'cancello a sbarre', { dx: 1.2, dy: -1.6, a: 'c', lead: 1 });
  g.npc('G', 6.7, 38.6);
  g.chip(6.7, 38.6, 'G = Benedetti', { dx: 1, dy: 1.4, n: 1 });
  g.npc('U', 4.2, 42.3);
  g.chip(4.2, 42.3, 'U = autista, in cabina', { dx: -0.2, dy: 1.3, a: 'c', n: 1 });
  g.obj([[3.9, 36.5], [2.2, 35.2], [2.05, 33.2], [3.6, 32.2]], { gap: 0 });
  g.chip(4.2, 36.7, 'portellone', { dx: -1.5, dy: 1.1, a: 'r', lead: 1 });
  g.chip(4, 31.2, 'le casse vanno in dispensa', { a: 'c', n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, 29.4, 17, 46.4], title: 'Il cartello e la telecamera', who: 'D',
  text: ['Sul cancello c’è un cartello: «Baia di carico. L’autista non scende dal mezzo. La serranda si comanda dalla portineria. Il cancello si apre dall’interno.» Dal corridoio, quindi, in baia non si entra: qualcuno deve arrivarci da un’altra parte e aprire. L’altra porta è quella della dispensa, da dove passano le casse.', 'La telecamera è appena dentro il cancello e guarda il fianco del furgone dalla parte del montacarichi. Il muro della dispensa e l’altro fianco restano fuori: da lì si arriva al portellone, e poi al citofono, senza passarle davanti.'],
}, g => {
  g.tok('D', 10.6, 35.2);
  g.act(8.4, 35.2, 'cartello del cancello', { dx: 3.6, dy: -1.7, a: 'c', r: 9 });
  g.obj([[7.6, 34.8], [4.4, 34.8], [2.5, 35.8], [2.3, 43.3], [6.5, 43.5]], { gap: 0 });
  g.chip(2.3, 39.6, 'fuori dalla telecamera', { dx: -0.3, dy: 5.6, lead: 1 });
  g.chip(7.2, 38.6, 'la telecamera guarda qui', { dx: 0.5, dy: 0.3, n: 1 });
  g.chip(2.05, 34, 'porta della dispensa', { dx: -0.6, dy: -3.1, n: 1, lead: 1 });
  g.npc('U', 4.2, 42.3);
});
step({
  lv: 'pt', crop: [-0.4, 29.4, 17, 46.4], title: 'Furgone in uscita', who: 'D',
  text: ['Verso le 09:40 il furgone è vuoto. Benedetti manda via gli scaricatori, guarda dentro, sopra e sotto, e chiude il portellone. Poi va al citofono accanto alla serranda e dice: «Portineria? Furgone in uscita.» Torna al furgone e batte due colpi sulla fiancata.', 'L’autista mette in moto, il portiere alza la serranda, il furgone esce. La frase e i colpi finiscono nel taccuino: il furgone parte quando li sente, chiunque li dia.'],
}, g => {
  g.tok('D', 10.6, 35.2);
  g.npcPath([[6.6, 37.6], [7, 42.4]]);
  g.act(7.3, 43.4, '1 · citofono: «Furgone in uscita»', { dx: 2.4, dy: 1.6, a: 'c', r: 9 });
  g.npcPath([[6.7, 42.6], [5.9, 40]], 'G');
  g.act(5.4, 40, '2 · due colpi', { dx: 2.1, dy: -1.4, r: 8 });
  g.walk([[4.2, 43.4], [4.2, 46.1]], { gap: 0 });
  g.chip(4.2, 44, 'serranda', { dx: -1, dy: -0.6, a: 'r', n: 1 });
});
phase('Preparazione 2 · Il tiramisù', 'B, C e D: tre caffè al cuoco prima delle 13:00');
step({
  lv: 'pt', crop: [-0.4, 11.6, 14, 34.6], title: 'Il cuoco e Benedetti', who: 'chiunque, a colazione',
  text: ['Il banco di distribuzione è il punto in cui si parla con i cuochi. Il cuoco racconta, una frase per volta: il suo tiramisù, pronto alle tre nella cella frigorifera; Benedetti, che alle tre in punto lascia la baia, si chiude nella cella e gliene mangia mezza teglia; la cella, da cui non si esce se qualcuno infila un mestolo negli occhielli del lucchetto.', 'L’ultima frase è il problema: oggi il tiramisù non si fa, perché è finito il caffè. Lo fa se prima dell’una qualcuno gli porta tre caffè del distributore.'],
}, g => {
  g.tok('B', 6.6, 21.1);
  g.npc('Q', 5.5, 23);
  g.chip(5.5, 23, 'Q = cuoco', { dx: 1, dy: 1.2, n: 1 });
  g.chip(5.7, 21, 'banco della mensa', { a: 'r', n: 1 });
  g.act(9.5, 32.75, 'cella frigorifera', { dx: -1.6, dy: -2.3, a: 'r', r: 18 });
  g.npcPath([[6, 34.4], [2.4, 34.3], [2.1, 33], [5, 32.3], [8, 32.6]]);
  g.chip(4.6, 32.3, 'Benedetti, alle tre', { dx: 0, dy: 1.1, a: 'c', n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, -0.6, 44, 24], wide: true, title: 'Tre caffè', who: 'B, C e D',
  text: ['Il distributore del caffè è in sala comune. In mano si porta un oggetto alla volta, e un bicchierino in tasca non ci sta: servono tre viaggi, oppure tre persone. B, C e D prendono un caffè a testa, passano dal nodo ovest, scendono lungo il corridoio dell’Ala B e lo danno al cuoco attraverso il banco. Girare con un caffè in mano non è un’infrazione. Al terzo bicchierino il cuoco si mette al lavoro.'],
}, g => {
  g.act(29.6, 7.8, 'distributore del caffè', { dx: 0.6, dy: 2, a: 'c', r: 9 });
  g.walk([[29.2, 7], [20, 6.4], [13.8, 6.2], [11.8, 7.4], [11.8, 15], [10.4, 15.9], [8.8, 17.6], [6.2, 20.8]], { who: 'B' });
  g.tok('C', 17.6, 6.4).tok('D', 11.8, 11.2);
  g.npc('Q', 5.5, 23);
  g.chip(5.5, 23, 'il cuoco, al banco', { dx: 1.2, dy: 0, n: 1 });
  g.chip(11.8, 13.4, 'tre bicchierini, uno a testa', { dx: 1.6, dy: 0.4 });
});
step({
  lv: 'pt', crop: [-0.4, 21.4, 17, 36], title: 'La teglia in cella', who: 'C o D, tornando dal pranzo',
  text: ['Alle 13:15 il cuoco attraversa la dispensa con la teglia e la chiude nella cella frigorifera. Dal corridoio dell’Ala B si vede tutto fra le sbarre dell’inferriata della dispensa, quella accanto alla cella. Sulla teglia c’è un biglietto: «Non toccare. Benedetti, dico a te.»', 'Se la teglia non passa, i caffè non sono arrivati in tempo: alle tre Benedetti resta in baia, e per oggi il furgone riparte senza passeggeri.'],
}, g => {
  g.npcPath([[7.2, 26.4], [7.7, 28.6], [7.95, 30], [7.9, 31.4], [8.2, 32.4]], 'Q');
  g.act(9.5, 32.75, 'la teglia, con il biglietto', { dx: -3.4, dy: 1.1, a: 'c', r: 16 });
  g.tok('D', 11.9, 30.85);
  g.chip(10.6, 30.85, 'inferriata della dispensa', { dx: 2.6, dy: -1.7, a: 'c', lead: 1 });
});
phase('Preparazione 3 · La divisa da cuoco', 'A, nel primo pomeriggio');
step({
  lv: 's', crop: [-0.4, 10, 16, 41.4], title: 'La divisa dello scaffale', who: 'A',
  text: ['In lavanderia, sullo scaffale del pulito, ci sono due divise da cuoco di ricambio. A ne prende una piegata: è grande, si porta in mano. Non la indossa lì: nel corridoio di servizio la telecamera lascia passare solo la divisa della lavanderia, e chiunque altro fa scattare l’allarme.', 'Con la divisa sotto il braccio A percorre il corridoio e sale la scala S4.'],
}, g => {
  g.act(3.64, 12.5, 'divise da cuoco', { dx: 2.8, dy: 1.7, a: 'c', r: 10 });
  g.walk([[4, 13.6], [7.4, 15.6], [9.6, 17.4], [10.8, 17.7], [11.8, 18.8], [11.8, 34.4], [10.8, 35.2], [9.7, 36], [10.4, 38.3]], { who: 'A' });
  g.chip(13.2, 31.6, 'telecamera', { dx: 0.3, n: 1 });
  g.chip(13.2, 24, 'con la divisa in mano, non addosso', { dx: 0.3, n: 1 });
});
step({
  lv: 'pt', crop: [5, 30.4, 18, 42.4], title: 'Cambiarsi sulla scala', who: 'A',
  text: ['A si cambia sulla scala S4, a metà rampa: lì non passa nessuno e non guarda nessuna telecamera. È un tasto solo. Chi viene visto mentre si cambia è richiamato, e la divisa da cuoco torna in lavanderia.', 'Vestito da cuoco, in cucina e in dispensa A è al suo posto, e nel corridoio dell’Ala B è un cuoco che va al lavoro. In sezione, in cortile e nel sotterraneo un cuoco non ha niente da fare: lì è fuori posto come prima, e si nota di più.'],
}, g => {
  g.act(10.7, 38.5, 'qui si cambia', { dx: 3.4, dy: 1.8, a: 'c', r: 12 });
  g.tok('A', 10.2, 37.5);
  g.chip(8.4, 35.2, 'cancello della baia', { dx: -0.4, dy: -1.9, a: 'c', n: 1, lead: 1 });
  g.chip(14.2, 34.9, 'corridoio dell’Ala B, a nord', { a: 'c', n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, 21.4, 17, 41.4], title: 'Un cuoco in corridoio', who: 'A',
  text: ['I cuochi sono due, e gli agenti li conoscono: da meno di tre metri guardano la faccia, ed è un richiamo. Da lontano vedono una divisa bianca dove ce n’è sempre una.', 'A esce dal pianerottolo quando Rinaldi, la ronda dell’Ala B, è appena uscito dalla cucina e risale verso la mensa: per un giro intero non torna. A entra dalla porta della cucina, come i cuochi. Il cuoco alza gli occhi, lo riconosce e torna alle pentole: «Io non ho visto niente.»'],
}, g => {
  g.walk([[10.1, 37.3], [9.7, 36.1], [11.4, 35], [11.8, 33.6], [11.8, 26.4], [11, 25.5], [9.6, 25.5]], { who: 'A' });
  g.act(10.6, 25.45, 'porta della cucina', { dx: 2.4, dy: 1.7, a: 'c', r: 8 });
  g.npcPath([[11.9, 24.4], [11.9, 22.4]], 'G');
  g.chip(11.9, 22.4, 'G = Rinaldi, di spalle', { dx: 1, dy: 0.2, n: 1 });
  g.npc('Q', 5.5, 23.6);
  g.chip(5.5, 23.6, '«Io non ho visto niente»', { dx: -0.2, dy: -1.3, a: 'c', n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, 21.4, 14, 34.6], title: 'In cucina, con il mestolo', who: 'A',
  text: ['Appeso sopra l’isola di cottura c’è un mestolo di legno lungo un braccio. A lo prende: un cuoco con un mestolo in mano non lo guarda nessuno. Rinaldi entra in cucina a ogni giro e si ferma sette secondi accanto alla porta: A resta al tavolo in fondo, a più di tre metri.', 'Verso le tre A si mette accanto alla porta della dispensa, dal lato della cucina. Benedetti, prima di entrare nella cella, guarda che in dispensa non ci sia nessuno: se vede qualcuno torna in baia, e riprova dopo dieci minuti.'],
}, g => {
  g.act(5.4, 25.65, '1 · mestolo', { dx: -1.4, dy: -1.7, a: 'c', r: 12 });
  g.walk([[5.2, 26.9], [4.8, 28.4], [6.6, 28.6], [7.9, 29.3]], { who: 'A' });
  g.chip(7.9, 29.3, '2 · aspetta qui', { dx: 0.4, dy: -1.25 });
  g.npc('G', 8.9, 25.6);
  g.chip(8.9, 25.6, 'Rinaldi: sette secondi', { dx: -0.2, dy: -1.5, a: 'c', n: 1 });
  g.act(8.5, 32.6, 'occhielli del lucchetto', { dx: -1.2, dy: 0.9, a: 'r', r: 8 });
});
phase('Fuga', 'tutti e quattro: il furgone delle 14:30');
step({
  lv: 'pt', crop: [-0.4, 27, 17, 46.4], title: 'Lo scarico del pomeriggio', who: 'B, C e D aspettano',
  text: ['Alle 14:30 entra il secondo furgone. Per mezz’ora gli scaricatori vanno e vengono fra il portellone, la dispensa e il montacarichi, e la porta fra baia e dispensa resta aperta. Benedetti è accanto al furgone.', 'B, C e D aspettano sul pianerottolo della scala S4, davanti al cancello: lì possono stare, e D ha il mocio in mano. A è in cucina con il mestolo. Alle 15:00 il furgone è vuoto e Benedetti manda via gli scaricatori.'],
}, g => {
  g.tok('B', 10, 34.8).tok('C', 11.3, 35.7).tok('D', 12.3, 34.7);
  g.npc('G', 6.6, 38.4).npc('U', 4.2, 42.3);
  g.tok('A', 7.9, 29.3);
  g.chip(7.9, 29.3, 'A, vestito da cuoco', { dx: -1, dy: -1.3, a: 'r', n: 1 });
  g.obj([[3.9, 36.5], [2.2, 35.2], [2.05, 33.2], [3.6, 32.2]], { gap: 0 });
  g.chip(2.05, 34, 'porta aperta', { dx: 1.1, dy: 0.9, n: 1 });
  g.chip(11.2, 35.2, 'pianerottolo della S4', { dx: 0, dy: 2.2, a: 'c', n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, 26, 14, 42], title: 'Benedetti e il tiramisù', who: 'A',
  text: ['Benedetti si guarda intorno, attraversa la dispensa, apre la cella frigorifera ed entra: la porta gli si richiude alle spalle. A esce dalla cucina, fa tre passi e infila il mestolo negli occhielli del lucchetto. Da dentro il maniglione non si muove più.', 'La porta è spessa, la radio lì dentro non prende, e la cucina è rumorosa: Benedetti può bussare quanto vuole. Rinaldi, che passa in corridoio, sa dov’è il collega alle tre e non lo cerca.'],
}, g => {
  g.npcPath([[6.2, 37.8], [3.2, 35.6], [2.05, 33.6], [4.2, 32.3], [7.6, 32.5], [9.3, 32.7]], 'G');
  g.chip(4.2, 32.3, '1 · Benedetti entra nella cella', { dx: 0, dy: 1.2, a: 'c' });
  g.walk([[7.95, 29.3], [7.95, 30.9], [8.05, 31.7]], { who: 'A' });
  g.act(8.5, 32.6, '2 · il mestolo', { dx: -2.6, dy: -2.3, a: 'c', r: 8 });
});
step({
  lv: 'pt', crop: [-0.4, 29.4, 17, 46.4], title: 'Il cancello, da dentro', who: 'A',
  text: ['Con Benedetti chiuso nella cella, la baia è vuota. A attraversa la dispensa, entra in baia dalla porta rimasta aperta e cammina lungo il muro fino al cancello: da dentro si apre con un tasto. B, C e D sono lì davanti, sul pianerottolo.', 'Da qui in poi nessuno dei quattro è dove dovrebbe stare. In baia anche un cuoco è fuori posto, e la telecamera è lì sopra.'],
}, g => {
  g.walk([[8.05, 31.7], [5, 32.4], [2.3, 33.2], [2.05, 34.5], [3.2, 34.85], [7.2, 34.9]], { who: 'A' });
  g.act(8.4, 35.2, 'il cancello, da dentro', { dx: 3.4, dy: -1.8, a: 'c', r: 9 });
  g.tok('B', 9.8, 35.3).tok('C', 11.2, 35.9).tok('D', 12.3, 34.8);
  g.npc('G', 9.5, 32.75);
  g.chip(9.5, 32.75, 'Benedetti, chiuso dentro', { dx: 1.5, dy: -1.4, n: 1 });
  g.npc('U', 4.2, 42.3);
  g.chip(7.2, 38.6, 'la telecamera guarda qui', { dx: 0.5, dy: 0.3, n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, 29.4, 17, 46.4], title: 'Lungo il muro della dispensa', who: 'tutti e quattro',
  text: ['Il cancello si richiude da solo. Si cammina lungo il muro della dispensa e si arriva al portellone da dietro: è la strada che resta fuori dalla telecamera. Chi taglia per il centro della baia finisce sullo schermo della sala controllo, ed è allarme.', 'Rinaldi entra in baia a ogni giro e ci resta sette secondi: si passa quando è appena ripartito verso nord. A, B e C salgono dal portellone e vanno in fondo, contro la cabina, fra le casse vuote.'],
}, g => {
  g.walk([[8.2, 35.1], [7.4, 34.85], [4.5, 34.85], [4.25, 36.3]], { gap: 0 });
  g.tok('D', 7.6, 34.9).tok('C', 6.1, 34.85).tok('B', 4.7, 34.9).tok('A', 4.2, 39.4, { hid: true });
  g.chip(5.6, 34.85, '1 · lungo il muro', { dx: 0, dy: -1.5, a: 'c' });
  g.act(4.2, 36.7, '2 · dal portellone', { dx: -1.4, dy: 0.5, a: 'r', r: 8 });
  g.npc('U', 4.2, 42.3);
  g.chip(7.2, 38.6, 'la telecamera guarda qui', { dx: 0.5, dy: 0.3, n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, 33, 14, 46.4], title: 'Furgone in uscita', who: 'D',
  text: ['A, B e C sono già nel furgone. D va al citofono accanto alla serranda, girando intorno al furgone dal lato del muro: dall’altro lato c’è la telecamera.', 'Al citofono ci sono tre frasi. Quella giusta è «Portineria? Furgone in uscita.», e il portiere risponde: «Ricevuto. Alzo.» Con un’altra chiede di parlare con Benedetti, e dopo mezzo minuto manda qualcuno a vedere.'],
}, g => {
  g.tok('A', 3.7, 41.2, { hid: true }).tok('B', 4.8, 41.2, { hid: true }).tok('C', 4.2, 39.9, { hid: true });
  g.walk([[4.2, 36.3], [2.3, 36.6], [2.2, 43.4], [5.9, 43.5]], { who: 'D' });
  g.act(7.3, 43.4, 'citofono', { dx: 0.2, dy: -1.6, a: 'c', r: 9 });
  g.chip(2.2, 40, 'dal lato del muro', { dx: -0.2, dy: -4.4 });
  g.chip(7.2, 38.6, 'telecamera', { dx: 0.4, dy: 0, n: 1 });
});
step({
  lv: 'pt', crop: [-0.4, 33, 14, 46.4], title: 'Due colpi', who: 'D',
  text: ['D torna indietro dallo stesso lato, e passando batte due colpi sulla fiancata. Poi sale dal portellone e lo tira a sé. Va fatto fra un giro di Rinaldi e l’altro: con il portellone chiuso, chi entra in baia vede un furgone pronto a partire.', 'Senza i due colpi l’autista non si muove. Con i colpi ma senza citofono parte, trova la serranda abbassata e suona il clacson: il portiere chiama la baia, e nessuno risponde.'],
}, g => {
  g.tok('A', 3.7, 41.2, { hid: true }).tok('B', 4.8, 41.2, { hid: true }).tok('C', 4.2, 39.9, { hid: true });
  g.walk([[5.9, 43.5], [2.2, 43.4], [2.3, 36.6], [4.2, 36.2]], { who: 'D' });
  g.act(2.9, 39.9, 'due colpi', { dx: -0.3, dy: -4.6, r: 8 });
  g.act(4.2, 36.9, 'il portellone', { dx: 2.4, dy: -1.3, r: 8 });
});
step({
  lv: 'pt', crop: [-0.4, 33, 14, 46.6], title: 'La serranda', who: 'tutti e quattro',
  text: ['L’autista sente i due colpi e mette in moto. La serranda è già alzata. Il furgone esce dalla carraia e svolta sulla strada, con i quattro seduti al buio fra le casse vuote.', 'Quando il furgone è sulla strada, è fatta. Verso le 15:30 il cuoco va alla cella a prendere il burro.'],
}, g => {
  g.tok('A', 3.7, 40.2, { hid: true }).tok('B', 4.8, 40.2, { hid: true }).tok('C', 3.7, 41.4, { hid: true }).tok('D', 4.8, 41.4, { hid: true });
  g.npc('U', 4.2, 42.8);
  g.walk([[4.2, 43.6], [4.2, 46.3]], { gap: 0 });
  g.chip(4.2, 44, 'serranda alzata', { dx: 2.2, dy: -0.5 });
  g.chip(9.6, 46, 'STRADA', { a: 'c', n: 1 });
});

/* ================= 4 · LA FINESTRA DELL'OFFICINA ================= */
route({
  id: 'finestra', n: 4, name: 'La finestra dell’officina',
  trick: 'L’officina è l’unica stanza dei detenuti con le finestre sulla strada, e le sbarre sono di ferro dolce. Per segarle servono tre cose: un seghetto da ferro, che in una falegnameria non c’è; l’officina senza il capo d’arte e senza il tecnico; e il corridoio senza ronde. Il capo d’arte lo porta via una sigaretta, il tecnico una telenovela, le ronde una mamma.',
  team: SQUADRA,
  objects: [
    ['Seghetto da ferro', 'Taglia il ferro. Sul ferro fa rumore.'],
    ['Accendino', 'È del capo d’arte. Senza, non fuma.'],
    ['Cavo dell’antenna', 'Dietro il televisore della sala comune. Si stacca e si riattacca.'],
    ['Sega a nastro', 'Si accende e si spegne. Finché gira, in officina non si sente altro.'],
    ['Telefono dei detenuti', 'Chiama i numeri scritti nel taccuino. Quello di casa c’è dall’inizio.'],
  ],
  exit: 'Dalla finestra dell’officina, sul marciapiede. Si vince quando tutti e quattro sono sulla strada.',
  status: ['no', 'Solo progetto', 'Non è ancora nel gioco. I lavori sono quelli della via 1 e le regole comuni sono le stesse. Il tecnico sta nell’angolo dell’officina e le ronde guardano dentro dalla porta, come nel gioco: la via li toglie di mezzo tutti e due. Di nuovo ci sono due azioni, ognuna con un tasto solo: telefonare e segare tenendo premuto. E un personaggio: la mamma.'],
  times: [
    ['10:00', 'Prima sigaretta del capo d’arte: cinque minuti in cortile. Poi posa di nuovo l’accendino sulla scrivania.'],
    ['12:00', 'Ultima ora per prenotare un colloquio. In officina c’è il controllo degli attrezzi: dal pannello non manca niente.'],
    ['14:55', 'L’ora giusta per staccare il cavo dell’antenna.'],
    ['15:00', 'Tre cose insieme: la seconda sigaretta del capo d’arte, la sigla di «Cuori in gabbia», la mamma al controllo visitatori.'],
    ['15:20', 'Finisce il colloquio: le due ronde tornano al loro giro.'],
    ['15:45', 'Il capo d’arte e il tecnico sono di nuovo in officina.'],
  ],
  clues: [
    ['Officina, finestre', 'Guardando le sbarre: «Ferro dolce, vecchio di sessant’anni. Un seghetto da ferro lo taglia in pochi secondi.» Fuori c’è il marciapiede.', 'Da dove si esce, e con che cosa.'],
    ['Officina, pannello degli attrezzi', 'Seghe da legno, scalpelli, cacciaviti, un tronchese, un piede di porco. Nessun seghetto da ferro.', 'Quello che serve non è in officina.'],
    ['Sotterraneo, deposito', 'Sullo scaffale della ferramenta: «Seghetto da ferro. Taglia il ferro. Sul ferro fa rumore.»', 'Dove sta il seghetto, e che il rumore va coperto.'],
    ['Officina, sega a nastro', '«Si accende e si spegne. Finché gira, in officina non si sente altro.»', 'Che cosa copre il rumore.'],
    ['Officina, il capo d’arte', 'Fuma due sigarette al giorno, alle dieci e alle tre, in cortile. Quella volta che non trovava l’accendino è salito fino alla sala ristoro degli agenti.', 'Come allungare la sua assenza da cinque minuti a tre quarti d’ora.'],
    ['Officina, scrivania del capo d’arte', 'Il pacchetto e l’accendino, posati accanto al registro.', 'Dove sta l’accendino.'],
    ['Lavanderia, foglio dei guasti', '«Tv della sala comune senza segnale durante la telenovela. I detenuti hanno fatto il diavolo a quattro. Era il cavo dell’antenna staccato dietro il mobile: venti minuti per trovarlo.»', 'Come far uscire il tecnico dall’officina, e per quanto.'],
    ['Sala comune, davanti al televisore', 'I detenuti: alle tre c’è «Cuori in gabbia», e se salta la puntata viene giù il carcere.', 'A che ora staccare il cavo.'],
    ['Sala comune, bacheca', '«Colloqui: si prenotano per telefono entro le 12:00. Durante un colloquio due agenti di ronda restano in sala visite fino alla fine.»', 'Come togliere le ronde dal corridoio dell’Ala D.'],
    ['Corridoio dell’Ala D', 'A ogni giro la ronda si ferma cinque secondi davanti alla porta a sbarre dell’officina e guarda dentro.', 'Perché le ronde vanno tolte di mezzo.'],
  ],
  lines: [
    ['Il capo d’arte', 'in officina, una frase per volta', ['«Due sigarette al giorno: una alle dieci e una alle tre. In cortile, cinque minuti. Me l’ha ordinato il medico: prima erano quaranta.»', '«L’accendino lo tengo qui sulla scrivania. In tasca me lo dimentico, e poi lo lavo insieme ai pantaloni.»', '«Se alle tre non fumo divento una bestia. Una volta l’accendino non si trovava: sono salito fino alla sala ristoro degli agenti a farmi accendere. Tre quarti d’ora, fra andare e tornare.»']],
    ['I detenuti davanti al televisore', 'in sala comune', ['«Alle tre c’è “Cuori in gabbia”. Oggi Ridge esce di prigione.»', '«L’ultima volta che è saltata la puntata abbiamo battuto le gavette per un’ora. È dovuto venire il tecnico.»']],
    ['L’agente Ferri', 'dal box, quando salta la puntata', ['«Chiamatemi Rota. Subito. Prima che mi smontino la sala.»']],
    ['La mamma', 'al telefono', ['«Finalmente ti fai sentire. Alle tre? Vengo, vengo. Ti porto la parmigiana.»']],
    ['La mamma', 'al colloquio, senza prendere fiato', ['«Sei sciupato. Mangi? Qui dentro vi danno da mangiare?»', '«La maglia di lana ce l’hai? Lo so che è giugno.»', '«La signora del terzo piano chiede sempre di te. Le ho detto che lavori all’estero.»', '«La parmigiana me l’hanno presa all’ingresso. Se la mangiano loro, lo so.»']],
  ],
});
phase('Preparazione 1 · Il seghetto da ferro', 'A e C, la mattina');
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 46.4], title: 'Le sbarre sulla strada', who: 'C',
  text: ['C lavora in officina. Le finestre danno sulla strada, ad altezza d’uomo. Guardando le sbarre si legge che sono di ferro dolce, vecchie di sessant’anni: un seghetto da ferro le taglia in pochi secondi. Ma sul pannello a sagome ci sono solo attrezzi da falegname.', 'In officina, oltre al capo d’arte, c’è il tecnico, al suo carrello nell’angolo: fra tutti e due vedono ogni finestra. E a ogni giro la ronda dell’Ala D si ferma cinque secondi davanti alla porta a sbarre e guarda dentro.'],
}, g => {
  g.act(20.5, 44, 'sbarre di ferro dolce', { dx: 2.6, dy: 1.5, a: 'c', r: 10 });
  g.tok('C', 20.5, 42.8);
  g.npc('K', 23.5, 42.1).npc('T', 14.9, 42.6);
  g.chip(23.5, 42.1, 'K = capo d’arte', { dx: 1.2, dy: -1.3, a: 'c', n: 1 });
  g.chip(14.9, 42.6, 'T = tecnico', { dx: 0.9, dy: 1.1, n: 1 });
  g.npcPath([[21, 35.2], [15.6, 35.2], [14.6, 35.9]], 'G');
  g.chip(14.6, 35.9, 'la ronda guarda dentro', { dx: 1.4, dy: 1.4 });
});
step({
  lv: 's', crop: [-0.4, 23, 16, 41.4], title: 'Il seghetto da ferro', who: 'A',
  text: ['Il seghetto da ferro è nel deposito del sotterraneo, sullo scaffale della ferramenta. A lavora in lavanderia, e nel deposito può entrare: lo prende e sale dalla scala S4. Non è un attrezzo dell’officina: nessuno lo conta, e al controllo di mezzogiorno dal pannello non manca niente.', 'È grande e si porta in mano. La descrizione avverte: sul ferro fa rumore.'],
}, g => {
  g.act(4.4, 28.25, 'seghetto da ferro', { dx: 0.2, dy: -2.3, a: 'c' });
  g.walk([[4.6, 28.95], [8.6, 28.95], [10, 28.1], [11.8, 28.8], [11.8, 34.4], [10.8, 35.2], [9.7, 36], [10.4, 38.3]], { who: 'A' });
  g.chip(13.2, 31.6, 'telecamera', { dx: 0.3, n: 1 });
  g.chip(10.7, 39.4, 'scala S4: si sale', { dx: 1.4, dy: 0.4, n: 1 });
});
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 45.6], title: 'Fra le sbarre, e nel cassetto', who: 'A + C',
  text: ['A arriva dal pianerottolo della scala S4 e passa il seghetto a C fra le sbarre della porta dell’officina, appena la ronda è ripartita. C attraversa la stanza e lo mette nel cassetto del suo banco, quello vicino alla finestra.', 'Va nascosto subito: il capo d’arte gira fra i banchi, e un attrezzo che non viene dal suo pannello lo sequestra e chiama un agente.'],
}, g => {
  g.tok('A', 13.6, 35.2);
  g.act(14.6, 36.4, '1 · fra le sbarre', { dx: 2.8, dy: -1.9, a: 'c', r: 9 });
  g.walk([[14.9, 37.3], [17.6, 37.9], [18, 40.3], [18.2, 42.8], [19.3, 42.9]], { who: 'C' });
  g.act(19.9, 41.6, '2 · nel cassetto del banco', { dx: 3, dy: -1.4, r: 10 });
  g.npc('K', 23.5, 42.1).npc('T', 14.9, 42.6);
});
phase('Preparazione 2 · L’accendino del capo d’arte', 'C, fra le 10:05 e le 15:00');
step({
  lv: 'pt', crop: [8, 11, 31, 45.6], title: 'Una sigaretta alle dieci', who: 'C guarda',
  text: ['Alle 10:00 il capo d’arte prende pacchetto e accendino dalla scrivania, esce dall’officina, risale il corridoio dell’Ala B e va a fumare in cortile. Cinque minuti, cioè un quarto di minuto vero: troppo poco per fare qualsiasi cosa. Poi torna e posa tutto sulla scrivania.', 'A parlarci racconta il resto: la seconda sigaretta è alle tre, e quella volta che l’accendino non si trovava è salito fino alla sala ristoro degli agenti a farsi accendere. Tre quarti d’ora, fra andare e tornare.'],
}, g => {
  g.npcPath([[23.6, 39.2], [21.9, 38.15], [15.6, 38.15], [14.6, 37], [14.5, 35.5], [11.9, 34.8], [11.8, 15], [12.6, 14.2], [15.6, 15]], 'K');
  g.chip(15.6, 15, 'K = capo d’arte: fuma qui', { dx: 1.2, dy: 0 });
  g.act(23.9, 39.85, 'pacchetto e accendino', { dx: 2.6, dy: 2.6, a: 'c', r: 9 });
  g.tok('C', 19.3, 42.9);
});
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 45.6], title: 'L’accendino', who: 'C',
  text: ['Dopo la sigaretta delle dieci l’accendino è di nuovo sulla scrivania. C lo prende quando il capo d’arte è voltato verso il pannello: è piccolo e sta in tasca. Se il capo d’arte lo vede con la mano sulla scrivania, è un richiamo.', 'Preso prima delle dieci non serve: il capo d’arte se ne accorge alla prima sigaretta, e per le tre se n’è già fatto prestare un altro.'],
}, g => {
  g.npc('K', 23.9, 42.6);
  g.chip(23.9, 42.6, 'voltato verso il pannello', { dx: 0.4, dy: 1.5, a: 'c', n: 1 });
  g.walk([[19.3, 42.9], [21.7, 41.2], [22.6, 40.2]], { who: 'C' });
  g.act(23.9, 39.85, 'accendino', { dx: 2, dy: -1.4, r: 9 });
  g.npc('T', 14.9, 42.6);
});
phase('Preparazione 3 · La mamma e la telenovela', 'B al telefono entro le 12:00; D in sala comune alle 14:55');
step({
  lv: 'pt', crop: [38, -0.6, 54.4, 13], title: 'Telefonare a casa', who: 'B',
  text: ['In sala comune la bacheca spiega i colloqui: si prenotano per telefono entro mezzogiorno, e per tutto il colloquio due agenti di ronda restano in sala visite. I più vicini sono quelli che passano nel corridoio dell’Ala D.', 'B va ai telefoni e chiama casa: il numero è nel taccuino dall’inizio. Risponde la mamma. Alle tre viene, e porta la parmigiana.'],
}, g => {
  g.walk([[40.4, 6], [42.2, 5.6], [43.8, 4.8], [49, 3.2], [52.5, 2.1]], { who: 'B' });
  g.act(53.7, 2.1, 'telefono: casa', { dx: -3.4, dy: -1.2, a: 'c', r: 9 });
  g.chip(46, 9.8, 'spaccio', { a: 'c', n: 1 });
});
step({
  lv: 's', crop: [-0.4, 10, 16, 26], title: 'Il foglio dei guasti', who: 'A o B',
  text: ['Sulla bacheca della lavanderia c’è il foglio dei guasti del tecnico. Una riga parla della televisione della sala comune: senza segnale durante la telenovela, i detenuti che fanno il diavolo a quattro, e lui che ci mette venti minuti a trovare il cavo dell’antenna staccato dietro il mobile.', 'In sala comune i detenuti dicono il resto: la telenovela si chiama «Cuori in gabbia», comincia alle tre, e nessuno se ne perde una puntata.'],
}, g => {
  g.act(10.5, 16, 'foglio dei guasti', { dx: -1.4, dy: -1.6, a: 'r', r: 9 });
  g.tok('B', 9.4, 16.6);
});
step({
  lv: 'pt', crop: [10, -0.6, 44, 13], wide: true, title: 'Il cavo dell’antenna', who: 'D',
  text: ['Alle 14:55 mezza sezione è già seduta davanti al televisore. D passa il mocio lungo il muro e, arrivato sotto lo schermo, stacca il cavo dell’antenna: il televisore resta acceso, senza immagine. Se un agente lo vede con la mano dietro il mobile è un rimprovero: D si ritrova in cella, e il cavo qualcuno lo riattacca.'],
}, g => {
  g.walk([[13.8, 6.2], [26, 5], [32.2, 4.6]], { who: 'D' });
  g.act(33.1, 3.9, 'cavo dell’antenna', { dx: 2.6, dy: 2, a: 'c', r: 9 });
  g.npc('F', 42.2, 2.2);
  g.chip(42.2, 2.2, 'F = Ferri, nel box', { dx: -1.2, dy: 0, a: 'r', n: 1 });
  g.chip(32.6, 6, 'aspettano la puntata', { dx: 0, dy: 1.4, a: 'c', n: 1 });
});
phase('Fuga', 'tutti e quattro: alle 15:00 succedono tre cose insieme');
step({
  lv: 'pt', crop: [10, 33, 48, 45.6], wide: true, title: 'Arriva la mamma', who: 'B',
  text: ['Alle 15:00 la mamma è al controllo dei visitatori. Le due ronde più vicine lasciano il giro: una va a prendere B, che si fa trovare nel corridoio dell’Ala D, lo perquisisce e lo porta in sala visite; l’altra accompagna la mamma. Poi restano lì tutte e due, una alla scrivania e una alla porta. B si siede e ascolta: venti minuti, cioè un minuto vero. In tasca non deve avere niente. Per tutto il colloquio davanti all’officina non passa nessuno.'],
}, g => {
  g.walk([[25, 35.2], [27.8, 36.2], [27.8, 39.8], [30.4, 39.4], [32.2, 38.3]], { who: 'B' });
  g.npc('M', 31.85, 39.5);
  g.chip(31.85, 39.5, 'M = la mamma', { dx: 0, dy: 1.5, a: 'c' });
  g.npc('G', 30.7, 42.6).npc('G', 40.2, 41);
  g.chip(36, 42.6, 'le due ronde restano qui', { a: 'c', n: 1 });
  g.tok('A', 11.6, 35.3).tok('D', 12.4, 34.4);
  g.chip(12, 34.9, 'A e D aspettano qui', { dx: 1.2, dy: -1.3 });
});
step({
  lv: 'pt', crop: [8, -0.6, 44, 45.6], title: 'Salta la puntata', who: 'nessuno: si aspetta',
  text: ['Alle 15:00 parte la sigla, e sullo schermo c’è la neve. In sala comune scoppia il finimondo. L’agente Ferri, dal box, fa chiamare il tecnico. Il tecnico lascia il carrello, esce dall’officina, risale il corridoio dell’Ala B e va al televisore.', 'Ci arriva in quaranta secondi e ci resta venti minuti, cioè un minuto vero, prima di trovare il cavo staccato. Poi torna da dove è venuto.'],
}, g => {
  g.npcPath([[14.9, 42.6], [14.6, 37.2], [14.5, 35.5], [11.9, 35], [11.8, 7.4], [13.8, 6.2], [28, 5], [32.2, 4.6]], 'T');
  g.act(33.1, 3.9, 'televisore senza segnale', { dx: 0.4, dy: 3.6, a: 'c', r: 12 });
  g.chip(11.8, 22, 'il tecnico risale il corridoio', { dx: 1.5, dy: 0 });
  g.chip(18.6, 39.8, 'officina', { a: 'c', n: 1 });
});
step({
  lv: 'pt', crop: [10, 33, 54.4, 45.6], wide: true, title: 'Senza accendino', who: 'nessuno: si aspetta',
  text: ['Nello stesso momento il capo d’arte allunga la mano verso la scrivania. Il pacchetto c’è, l’accendino no. Fruga nei cassetti, impreca, e parte verso la scala S3 e la sala ristoro degli agenti: fra andare, farsi accendere e tornare, tre quarti d’ora. In officina restano C e i tre falegnami, che sono detenuti come lui: vedono e non dicono niente.'],
}, g => {
  g.npcPath([[23.6, 39.2], [21.9, 38.15], [15.6, 38.15], [14.6, 37], [15.2, 35.4], [40, 35.2], [45.4, 35.2], [47.6, 36.4], [50.2, 36.3]], 'K');
  g.chip(50.2, 36.3, 'scala S3: alla sala ristoro', { dx: 0, dy: -1.7, a: 'c' });
  g.act(23.9, 39.85, 'l’accendino non c’è', { dx: 2.4, dy: 1.8, a: 'c', r: 9 });
  g.tok('C', 19.3, 42.9);
});
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 46.4], title: 'La sega a nastro', who: 'C, poi A e D',
  text: ['C accende la sega a nastro. Finché gira, dal corridoio e dalla baia non si sente altro: senza, il seghetto sul ferro farebbe arrivare l’agente di guardia al furgone.', 'A e D, che aspettavano sul pianerottolo, entrano dalla porta a sbarre. L’officina non è il loro posto, ma non c’è più nessuno che possa richiamarli: il capo d’arte e il tecnico sono lontani, e le ronde sono in sala visite.'],
}, g => {
  g.walk([[19.3, 42.9], [21.4, 39.8], [22.4, 38.6]], { who: 'C' });
  g.act(23.2, 37.75, '1 · sega a nastro', { dx: 3, dy: 1.6, a: 'c', r: 10 });
  g.walk([[12.4, 35.2], [14.5, 35.9], [15.2, 38.2], [17.6, 42.8]], { who: 'A' });
  g.tok('D', 16, 40.4);
  g.chip(14.6, 36.4, '2 · dalla porta a sbarre', { dx: 1.6, dy: -1.9, a: 'c' });
});
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 46.4], title: 'Quattro tagli', who: 'C',
  text: ['C prende il seghetto dal cassetto e taglia due sbarre, sopra e sotto: quattro tagli, pochi secondi l’uno, tenendo premuto. Si può smettere e riprendere: il taglio fatto resta. Le sbarre tagliate si sfilano con un gesto e si posano per terra.', 'Dalle inferriate sul corridoio la finestra non si vede. Si vede dalla porta: se la mamma non è venuta, la ronda ripassa ogni minuto e mezzo, e chi è visto segare fa scattare l’allarme.'],
}, g => {
  g.act(19.9, 41.6, '1 · il seghetto, dal cassetto', { dx: -1.6, dy: -1.9, a: 'c', r: 10 });
  g.act(20.5, 44, '2 · quattro tagli', { dx: 2.6, dy: 1.5, a: 'c', r: 10 });
  g.tok('C', 20.5, 42.9).tok('A', 18.4, 43.1).tok('D', 22, 43.1);
  g.chip(23.2, 37.75, 'la sega gira', { dx: 1.6, dy: 0.2, n: 1 });
});
step({
  lv: 'pt', crop: [10.4, 33.4, 31, 46.6], title: 'Fuori dalla finestra', who: 'C, A e D',
  text: ['C, A e D scavalcano il davanzale, uno dopo l’altro, e sono sul marciapiede. L’altana di sud-est guarda i tetti, non la strada.', 'Manca B, che è ancora seduto davanti alla mamma. Lo aspettano contro il muro, sotto la finestra: da dentro non si vedono.'],
}, g => {
  g.walk([[20.5, 43], [20.5, 45.9]], { gap: 0 });
  g.tok('C', 19, 45.8).tok('A', 22, 45.8).tok('D', 20.5, 42.6);
  g.act(20.5, 44, 'la finestra, senza sbarre', { dx: 1.2, dy: -1.4, r: 10 });
});
step({
  lv: 'pt', crop: [10, 33, 48, 46.6], wide: true, title: 'B arriva per ultimo', who: 'B',
  text: ['Alle 15:20 il colloquio finisce. La mamma viene riaccompagnata all’atrio; B è perquisito un’altra volta e lasciato andare. La stanza della perquisizione è accanto all’officina: B fa dieci passi nel corridoio, entra dalla porta a sbarre, attraversa la stanza e scavalca. Le due ronde riprendono il giro in quel momento; il tecnico e il capo d’arte tornano verso le 15:45, e trovano la sega a nastro che gira. Quando tutti e quattro sono sulla strada, è fatta.'],
}, g => {
  g.walk([[32.2, 38.3], [30.2, 39.6], [27.8, 39.8], [27.8, 36.4], [26, 35.2], [15.6, 35.2], [14.6, 36.2], [15.4, 38.4], [19.8, 42.8], [20.5, 44.2], [20.5, 45.6]], { who: 'B' });
  g.tok('C', 18.6, 45.8).tok('A', 22.4, 45.8).tok('D', 23.8, 45.8);
  g.npcPath([[31.6, 40.6], [36, 41.2], [40.6, 41], [43.4, 40], [47, 41.4]], 'M');
  g.chip(47, 41.4, 'la mamma torna all’atrio', { dx: -0.4, dy: 1.7, a: 'r', n: 1 });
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
  <p class="route-p">${esc(r.trick)}</p>${r.status ? `
  <p class="route-st ${r.status[0]}"><b>${esc(r.status[1])}</b>${esc(r.status[2])}</p>` : ''}
  <div class="card">
    <section><h3>Chi lavora dove</h3><ul>${r.team.map(([l, j]) => `<li><span class="who">${l}</span>${esc(j)}</li>`).join('')}</ul></section>
    <section><h3>Oggetti, con la descrizione che si legge passandoci sopra</h3><ul>${r.objects.map(([o, d]) => `<li><span><b>${esc(o)}.</b> ${esc(d)}</span></li>`).join('')}</ul></section>
    <section><h3>Si esce</h3><ul><li>${esc(r.exit)}</li><li>${r.items.filter(i => !i.phase).length} passi</li></ul></section>${r.times ? `
    <section><h3>Gli orari che contano</h3><ul>${r.times.map(([t, d]) => `<li><span class="hh">${t}</span>${esc(d)}</li>`).join('')}</ul></section>` : ''}
  </div>${r.clues ? `
  <div class="clues-wrap"><table class="clues">
    <caption>Gli indizi: senza questi, i giocatori non hanno motivo di fare i passi che seguono</caption>
    <thead><tr><th scope="col">Dove</th><th scope="col">Che cosa si trova</th><th scope="col">Che cosa fa capire</th></tr></thead>
    <tbody>${r.clues.map(([w, t, l]) => `<tr><th scope="row">${esc(w)}</th><td>${esc(t)}</td><td>${esc(l)}</td></tr>`).join('')}</tbody>
  </table></div>` : ''}${r.lines ? `
  <h3 class="phase">Che cosa dicono<span>le frasi che i personaggi dicono quando ci si parla</span></h3>
  <div class="card lines">${r.lines.map(([w, n, l]) => `
    <section><h3>${esc(w)}</h3><p class="when">${esc(n)}</p><ul>${l.map(q => `<li>${esc(q)}</li>`).join('')}</ul></section>`).join('')}
  </div>` : ''}
  ${out.join('\n')}
</section>`;
};

const leg = (svg, label) => `<li><svg class="lgs" viewBox="0 0 56 26" width="56" height="26" aria-hidden="true">${svg}</svg><span>${label}</span></li>`;
const legend = [
  leg('<g class="tk"><circle cx="28" cy="13" r="10" stroke-width="1.6"/><text x="28" y="17.2" text-anchor="middle" font-size="12">A</text></g>', 'Giocatore (A, B, C, D)'),
  leg('<g class="tk hid"><circle cx="28" cy="13" r="10" stroke-width="1.6" stroke-dasharray="3 2.4"/><text x="28" y="17.2" text-anchor="middle" font-size="12">C</text></g>', 'Giocatore nascosto: in un carrello, in una cesta, nel furgone'),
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
  <p class="lead">Ogni via è raccontata a tavole, una per passo, sulle piante del carcere: dove sta ogni giocatore, che cosa prende, dove lo porta. In tutto ${total} tavole. Le lettere A, B, C e D sono i quattro giocatori. La via 1 è già nel gioco, e qui è scritta com’è lì; le altre tre sono ancora solo progetto. Sono lunghe quanto la prima, hanno gli stessi lavori e usano solo azioni che si fanno da soli, con un tasto.</p>
  <nav class="toc" aria-label="Indice delle vie">
    ${routes.map(r => `<section><h3>Via ${r.n}</h3><ol><li><a href="#via-${r.n}"><span class="ix-t">${esc(r.name)}</span></a></li></ol></section>`).join('\n    ')}
  </nav>
</header>

<section class="legend" aria-label="Legenda dei segni"><h3>Legenda</h3><ul>${legend}</ul></section>

<section class="rules" aria-label="Regole comuni">
  <section><h3>Le azioni</h3><ul>
    <li><b>Prendere e posare.</b> In mano un oggetto alla volta, e si vede; in tasca fino a tre oggetti piccoli, che si trovano solo con una perquisizione. Leva e lenzuola stanno solo in mano.</li>
    <li><b>Dare e mettere.</b> Un oggetto si dà a un compagno vicino, anche fra le sbarre, o si mette in un contenitore: essiccatoio, borsa, carrello, frigorifero.</li>
    <li><b>Lanciare.</b> Nello scivolo della biancheria o, dal cortile, sopra il muro. Il ferro che cade fa rumore, e chi lo sente va a vedere. Sul morbido non fa rumore.</li>
    <li><b>Usare</b> un oggetto su qualcosa: una chiave su una porta, la leva su una botola, il tronchese su un lucchetto, il seghetto su una sbarra.</li>
    <li><b>Parlare</b> con un personaggio. Un agente si ferma qualche secondo, ma continua a guardare.</li>
    <li><b>Sollevare in due.</b> Solo nella via 1. In meno di quattro basta un personaggio libero fermo accanto.</li>
    <li><b>Carrelli.</b> Nascondersi dentro, oppure spingerne uno.</li>
    <li><b>Colpire.</b> Un compagno a pugni, solo alle docce; il tecnico con il piede di porco.</li>
    <li><b>Fare la scaletta</b> per salire dove da soli non si arriva. Solo nella via 1.</li>
    <li><b>Nelle vie 2, 3 e 4</b> le azioni nuove si fanno tutte da soli e con un tasto: telefonare o parlare al citofono scegliendo una frase, indossare una divisa, bussare, calarsi con la corda. Nessuna va fatta in due nello stesso momento: si collabora stando in posti diversi all’ora giusta.</li>
  </ul></section>
  <section><h3>Il carcere</h3><ul>
    <li><b>Lavori e divise.</b> Ogni personaggio ha un lavoro e la sua divisa. Per ognuno, ogni luogo è permesso, fuori posto o vietato. Chi fa le pulizie gira per i corridoi, anche quelli degli agenti, ma non entra nelle loro stanze. I lavori sono gli stessi in tutte e quattro le vie: A e B in lavanderia, C in officina, D alle pulizie.</li>
    <li><b>Farsi vedere.</b> Guardano gli agenti, il personale e le telecamere; gli altri detenuti no. Dopo poco più di un secondo di sguardo: in un luogo vietato è <b>allarme</b>; fuori posto è un <b>richiamo</b>, cioè l’agente arriva, perquisisce, sequestra gli oggetti rubati e riaccompagna in sala comune. Chi scappa da un richiamo fa scattare l’allarme.</li>
    <li><b>Inferriate.</b> Quasi tutte le stanze hanno un’inferriata sul corridoio: chi passa vede dentro, e chi è dentro vede chi passa. Non ci si passa. Alle docce è una feritoia alta, e non si vede niente.</li>
    <li><b>Attrezzi contati.</b> In officina ogni attrezzo ha la sua sagoma. Se al controllo delle 12:00 ne manca uno, gli agenti di ronda perquisiscono i giocatori che vedono a meno di tre metri.</li>
    <li><b>Guasti e rumori.</b> Acqua chiusa, corrente staccata o un rumore fanno spostare qualcuno per un po’. Poi torna a quello che stava facendo.</li>
    <li><b>Botte.</b> Chi viene colpito va a terra. Un detenuto a terra, se lo si dice a un agente, viene portato in infermeria. Chi è visto colpire, o accanto a qualcuno steso a terra, fa scattare l’allarme.</li>
    <li><b>Cose di tutti i giorni.</b> Estintori, distributori, vassoi, libri, armadietti, letti, docce, televisori: si usano tutti. Fare una cosa non consentita davanti a un agente, come girare con un estintore in mano o buttare una cartaccia per terra, costa un <b>rimprovero</b>: si torna in cella, e gli oggetti della via restano dove sono.</li>
  </ul></section>
  <section><h3>Come si capisce che cosa fare</h3><ul>
    <li><b>Descrizioni.</b> Guardando un oggetto si leggono il nome e a che cosa serve. Esempio: «Piede di porco. Solleva botole e chiusini.»</li>
    <li><b>Frasi.</b> Ogni personaggio ha le sue frasi e ne dice una per volta, a turno. Certe azioni ne fanno comparire una nuova.</li>
    <li><b>Taccuino.</b> Ogni cartello letto e ogni frase ascoltata diventa un indizio nel taccuino, che è di tutti i giocatori. In cima c’è sempre l’obiettivo.</li>
    <li><b>Orologio.</b> La partita è una giornata di carcere: comincia in cella alle 06:50 e un minuto di gioco dura tre secondi veri. Dalle 06:50 alle 14:30 passano circa 23 minuti; i 90 minuti del lassativo sono quattro minuti e mezzo.</li>
    <li><b>Ogni giorno è un tentativo.</b> Con l’allarme, o alle 21:00, la giornata finisce e si ricomincia dal mattino: oggetti, porte e personaggi tornano com’erano. Resta solo il taccuino.</li>
    <li><b>Gli altri detenuti</b> seguono l’orario del carcere: conta, mensa, ora d’aria dalle 10:30 alle 11:30, lavoro. Ai giocatori non è chiesto di rispettarlo: conta solo dove si fanno vedere.</li>
  </ul></section>
</section>

${routes.map(routeHtml).join('\n')}
</div>
`;
const out = path.join(__dirname, 'vie-di-fuga.html');
fs.writeFileSync(out, html);
publish('4-vie-di-fuga.html', html);
console.log('ok', out, html.length, total, 'tavole');
