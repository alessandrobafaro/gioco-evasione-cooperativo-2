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
route({
  id: 'tetti', n: 2, name: 'I tetti',
  trick: 'La cappa della cucina sale dritta fino al tetto basso. Da lì si passa sul tetto dell’Ala D, l’unico che dà sulla strada, e ci si cala con una corda di lenzuola.',
  team: [['A', 'cucina'], ['B', 'cucina'], ['C', 'lavanderia'], ['D', 'pulizie']],
  objects: [['Coltello dell’armadio a sagome', 'Taglia. La punta fa da cacciavite. Va riportato.'], ['Lenzuola pulite', 'Morbide. Annodate fanno una corda.']],
  exit: 'Sulla strada, dal tetto dell’Ala D.',
  status: ['no', 'Solo progetto', 'Non è ancora nel gioco. Le regole comuni qui sopra valgono anche per questa via.'],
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
  text: ['Si esce dal camino della cappa, sul tetto dell’Ala B. L’ufficio del comandante è all’altro capo, a nord, e verso sud ha una parete cieca: da questa parte non viene nessuno. L’altana di nord-ovest guarda solo la parte alta del tetto: si va verso sud.', 'In fondo c’è la scala alla marinara del tetto dell’Ala D. Il primo tratto è alto: ancora la scaletta.'],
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
  objects: [['Bolla del ritiro', 'Dice l’ora del ritiro e il numero delle ceste.'], ['Ceste della biancheria', 'Ci sta dentro una persona.']],
  exit: 'Dalla carraia, dentro il furgone.',
  status: ['no', 'Solo progetto', 'Non è ancora nel gioco. Da rivedere quando si farà: nel gioco la porta del gruppo elettrogeno si apre solo con le chiavi del tecnico e l’agente del sotterraneo sta di guardia alla baia di carico, quindi il passo 3.4 (un agente apre il locale e resta a guardare) va ripensato.'],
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
  text: ['D fa le pulizie alle docce: lancia nello scivolo qualche lenzuolo, poi si butta e atterra nel carrello senza rumore. Entra in lavanderia dalla porta interna, senza passare dal corridoio, dove ci sono la grata dell’agente e la telecamera.', 'Non ha la divisa da lavorante: si chiude in una delle ceste vuote, e da qui in poi viaggia lì dentro.'],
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
  objects: [['Seghetto da ferro', 'Taglia le sbarre, un po’ per volta. Va riportato.'], ['Sapone', 'Riempie le fessure.']],
  exit: 'Sulla strada, dalla finestra.',
  status: ['no', 'Solo progetto', 'Non è ancora nel gioco. Da rivedere quando si farà: nel gioco in officina lavora tutto il giorno anche il tecnico, nell’angolo sud-ovest, ed è lui che scende quando manca la corrente; e dal corridoio dell’Ala D si vede dentro attraverso due inferriate, sopra le macchine utensili.'],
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
  <p class="lead">Ogni via è raccontata a tavole, una per passo, sulle piante del carcere: dove sta ogni giocatore, che cosa prende, dove lo porta. In tutto ${total} tavole. Le lettere A, B, C e D sono i quattro giocatori. La via 1 è già nel gioco, e qui è scritta com’è lì; le altre tre sono ancora solo progetto.</p>
  <nav class="toc" aria-label="Indice delle vie">
    ${routes.map(r => `<section><h3>Via ${r.n}</h3><ol><li><a href="#via-${r.n}"><span class="ix-t">${esc(r.name)}</span></a></li></ol></section>`).join('\n    ')}
  </nav>
</header>

<section class="legend" aria-label="Legenda dei segni"><h3>Legenda</h3><ul>${legend}</ul></section>

<section class="rules" aria-label="Regole comuni">
  <section><h3>Le azioni</h3><ul>
    <li><b>Prendere e posare.</b> In mano un oggetto alla volta, e si vede; in tasca fino a tre oggetti piccoli, che si trovano solo con una perquisizione. Leva e lenzuola stanno solo in mano.</li>
    <li><b>Dare e mettere.</b> Un oggetto si dà a un compagno vicino, anche fra le sbarre, o si mette in un contenitore: essiccatoio, borsa, carrello, frigorifero.</li>
    <li><b>Lanciare nello scivolo.</b> Il ferro fa rumore, e chi lo sente va a vedere. Sul morbido non fa rumore.</li>
    <li><b>Usare</b> un oggetto su qualcosa: una chiave su una porta, la leva su una botola.</li>
    <li><b>Parlare</b> con un personaggio. Un agente si ferma qualche secondo, ma continua a guardare.</li>
    <li><b>Sollevare in due.</b> In meno di quattro basta un personaggio libero fermo accanto.</li>
    <li><b>Carrelli.</b> Nascondersi dentro, oppure spingerne uno.</li>
    <li><b>Colpire.</b> Un compagno a pugni, solo alle docce; il tecnico con il piede di porco.</li>
    <li><b>Fare la scaletta</b> per salire dove da soli non si arriva.</li>
  </ul></section>
  <section><h3>Il carcere</h3><ul>
    <li><b>Lavori e divise.</b> Ogni personaggio ha un lavoro e la sua divisa. Per ognuno, ogni luogo è permesso, fuori posto o vietato. Chi fa le pulizie gira per i corridoi, anche quelli degli agenti, ma non entra nelle loro stanze. Nel gioco, per ora, i lavori sono quelli della via 1.</li>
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
