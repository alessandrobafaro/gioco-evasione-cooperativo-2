// Motore delle routine: muove detenuti, agenti e visitatori dentro le planimetrie seguendo routine/dati.js.
// Funziona sia in Node (prove senza schermo) sia nel browser (pagina 4).
//
// Idee principali
// - Navigazione: ogni piano è una griglia da 25 cm costruita dai muri e dagli arredi delle piante; A* + taglio degli angoli.
//   Tre griglie per piano: agente (va ovunque), detenuto (stanze vietate chiuse), visitatore (solo atrio, controllo, sala visite).
// - Comportamenti: ogni persona ha una pila. In fondo c'è la routine decisa dall'orario; sopra si impilano le interruzioni
//   (curiosità, controllo di un rumore, servizio visite). Quando un'interruzione finisce si toglie dalla pila e quella di sotto
//   riprende da dove era rimasta: chi stava camminando ricalcola il percorso verso la stessa meta.
// - Ogni comportamento è una funzione generatrice: si scrive in sequenza ("vai lì, aspetta, prendi") e si ferma a ogni fotogramma.
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.MOTORE = factory();
})(this, function () {
  'use strict';
  const CELLA = 0.25, GW = 216, GH = 176, N = GW * GH;
  const ORDINE = { s: 0, pt: 1, p1: 2, t: 3 };
  const rad = d => d * Math.PI / 180;
  const hhmm = s => { const [h, m] = s.split(':').map(Number); return h * 60 + m; };
  const fmt = m => { m = ((Math.floor(m) % 1440) + 1440) % 1440; return String(Math.floor(m / 60)).padStart(2, '0') + ':' + String(m % 60).padStart(2, '0'); };
  const inFascia = (m, da, a) => da <= a ? (m >= da && m < a) : (m >= da || m < a);

  function mulberry(seed) {
    return function () { seed |= 0; seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
  }

  /* =================== griglie =================== */
  const ci = x => Math.floor(x / CELLA), cid = (i, j) => j * GW + i;
  const dentro = (i, j) => i >= 0 && j >= 0 && i < GW && j < GH;
  function riempi(g, x, y, w, h, infl, v) {
    const i0 = Math.max(0, Math.ceil((x - infl) / CELLA - 0.5)), i1 = Math.min(GW - 1, Math.floor((x + w + infl) / CELLA - 0.5));
    const j0 = Math.max(0, Math.ceil((y - infl) / CELLA - 0.5)), j1 = Math.min(GH - 1, Math.floor((y + h + infl) / CELLA - 0.5));
    for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) g[j * GW + i] = v;
  }
  function rettOp(o) { // rettangolo occupato da un'apertura nel muro
    return o.ax === 'h' ? [o.a, o.c - o.t / 2, o.b - o.a, o.t] : [o.c - o.t / 2, o.a, o.t, o.b - o.a];
  }
  function opVicina(geo, x, y) {
    let best = null, bd = 1e9;
    for (const o of geo.ops) {
      const [rx, ry, rw, rh] = rettOp(o), cx = Math.max(rx, Math.min(x, rx + rw)), cy = Math.max(ry, Math.min(y, ry + rh));
      const d = Math.hypot(cx - x, cy - y); if (d < bd) { bd = d; best = o; }
    }
    return bd < 0.8 ? best : null;
  }
  function costruisciGriglie(geo, R) {
    const out = {};
    for (const piano of Object.keys(R.livelli)) {
      const G = geo[R.livelli[piano].pianta]; if (!G) continue;
      const base = new Uint8Array(N);
      for (const [x, y, w, h, cls] of G.furn) if (String(cls).split(' ')[0] === 'f') riempi(base, x, y, w, h, 0.08, 1);
      for (const [x, y, r, cls] of G.circ) if (String(cls).split(' ')[0] === 'f' && r >= 0.4) riempi(base, x - r * 0.85, y - r * 0.85, r * 1.7, r * 1.7, 0.08, 1);
      for (const [x, y, w, h, cls] of G.zones) if (cls === 'void' || cls === 'void-b') riempi(base, x, y, w, h, 0.05, 1);
      for (const l of R.collegamenti) if (l.piani[piano]) { const [x, y, w, h] = l.ingombro; riempi(base, x, y, w, h, 0, 0); }
      for (const [x, y, w, h] of G.walls) riempi(base, x, y, w, h, 0.14, 1);
      for (const o of G.ops) if (o.k === 'w' || o.k === 'gl') { const [x, y, w, h] = rettOp(o); riempi(base, x, y, w, h, 0.14, 1); }
      for (const [p, x, y] of R.accessi.grateFisse) if (p === piano) { const o = opVicina(G, x, y); if (o) { const [rx, ry, rw, rh] = rettOp(o); riempi(base, rx, ry, rw, rh, 0.14, 1); } }
      // detenuti
      const det = base.slice();
      const vietate = (R.accessi.detenuto.vietate[piano] || []);
      for (const s of R.stanze[piano]) if (vietate.includes(s.id)) { const [x0, y0, x1, y1] = s.r; riempi(det, x0, y0, x1 - x0, y1 - y0, 0, 1); }
      for (const [p, x, y] of R.accessi.detenuto.porteChiuse) if (p === piano) { const o = opVicina(G, x, y); if (o) { const [rx, ry, rw, rh] = rettOp(o); riempi(det, rx - 0.2, ry - 0.2, rw + 0.4, rh + 0.4, 0.1, 1); } }
      // visitatori
      const vis = new Uint8Array(N).fill(1);
      const solo = (R.accessi.visitatore.solo[piano] || []);
      for (const s of R.stanze[piano]) if (solo.includes(s.id)) { const [x0, y0, x1, y1] = s.r; riempi(vis, x0, y0, x1 - x0, y1 - y0, 0, 0); }
      for (let k = 0; k < N; k++) vis[k] = vis[k] | base[k];
      out[piano] = { agente: base, detenuto: det, visitatore: vis };
    }
    return out;
  }

  /* =================== A* =================== */
  const gS = new Float32Array(N), da = new Int32Array(N), visto = new Uint32Array(N), chiuso = new Uint32Array(N);
  const hI = new Int32Array(N * 2), hF = new Float32Array(N * 2); let hN = 0, gen = 1;
  const push = (i, f) => { let k = hN++; while (k > 0) { const p = (k - 1) >> 1; if (hF[p] <= f) break; hI[k] = hI[p]; hF[k] = hF[p]; k = p; } hI[k] = i; hF[k] = f; };
  const pop = () => {
    const top = hI[0], li = hI[--hN], lf = hF[hN]; let k = 0;
    for (;;) { let c = 2 * k + 1; if (c >= hN) break; if (c + 1 < hN && hF[c + 1] < hF[c]) c++; if (hF[c] >= lf) break; hI[k] = hI[c]; hF[k] = hF[c]; k = c; }
    hI[k] = li; hF[k] = lf; return top;
  };
  const DX = [1, -1, 0, 0, 1, 1, -1, -1], DY = [0, 0, 1, -1, 1, -1, 1, -1], DC = [1, 1, 1, 1, Math.SQRT2, Math.SQRT2, Math.SQRT2, Math.SQRT2];
  function astar(g, s, t) {
    if (s === t) return [s];
    gen++; hN = 0;
    const ti = t % GW, tj = (t / GW) | 0;
    const h = k => { const dx = Math.abs(k % GW - ti), dy = Math.abs(((k / GW) | 0) - tj); return (dx + dy) + (Math.SQRT2 - 2) * Math.min(dx, dy); };
    gS[s] = 0; visto[s] = gen; da[s] = -1; push(s, h(s));
    while (hN > 0) {
      const c = pop(); if (chiuso[c] === gen) continue; chiuso[c] = gen;
      if (c === t) { const out = []; for (let k = t; k !== -1; k = da[k]) out.push(k); return out.reverse(); }
      const cx = c % GW, cy = (c / GW) | 0;
      for (let d = 0; d < 8; d++) {
        const nx = cx + DX[d], ny = cy + DY[d]; if (!dentro(nx, ny)) continue;
        const n = ny * GW + nx; if (g[n] || chiuso[n] === gen) continue;
        if (d >= 4 && (g[cy * GW + nx] || g[ny * GW + cx])) continue;
        const ng = gS[c] + DC[d];
        if (visto[n] !== gen || ng < gS[n]) { visto[n] = gen; gS[n] = ng; da[n] = c; push(n, ng + h(n)); }
      }
    }
    return null;
  }
  function libero(g, x, y, raggio = 6) {
    const i = ci(x), j = ci(y);
    if (dentro(i, j) && !g[cid(i, j)]) return cid(i, j);
    let best = -1, bd = 1e9;
    for (let r = 1; r <= raggio && best < 0; r++) for (let dj = -r; dj <= r; dj++) for (let di = -r; di <= r; di++) {
      if (Math.max(Math.abs(di), Math.abs(dj)) !== r) continue;
      const a = i + di, b = j + dj; if (!dentro(a, b) || g[cid(a, b)]) continue;
      const d = di * di + dj * dj; if (d < bd) { bd = d; best = cid(a, b); }
    }
    return best;
  }
  function visibile(g, x0, y0, x1, y1) {
    const d = Math.hypot(x1 - x0, y1 - y0), n = Math.ceil(d / 0.08);
    for (let k = 1; k < n; k++) { const x = x0 + (x1 - x0) * k / n, y = y0 + (y1 - y0) * k / n; if (g[cid(ci(x), ci(y))]) return false; }
    return true;
  }
  const centro = k => [(k % GW + 0.5) * CELLA, (((k / GW) | 0) + 0.5) * CELLA];
  function cammino(g, x0, y0, x1, y1) {
    const s = libero(g, x0, y0), t = libero(g, x1, y1);
    if (s < 0 || t < 0) return null;
    const celle = astar(g, s, t); if (!celle) return null;
    const pts = celle.map(centro);
    const out = [[x0, y0]];
    let anc = pts[0]; out.push(anc);
    for (let k = 1; k < pts.length; k++) {
      if (k === pts.length - 1 || !visibile(g, anc[0], anc[1], pts[k + 1][0], pts[k + 1][1])) { anc = pts[k]; out.push(anc); }
    }
    out.push([x1, y1]);
    const pulito = [out[0]];
    for (const p of out.slice(1)) { const q = pulito[pulito.length - 1]; if (Math.hypot(p[0] - q[0], p[1] - q[1]) > 0.02) pulito.push(p); }
    return pulito;
  }
  const lunghezza = pts => { let s = 0; for (let k = 1; k < pts.length; k++) s += Math.hypot(pts[k][0] - pts[k - 1][0], pts[k][1] - pts[k - 1][1]); return s; };

  /* =================== mondo =================== */
  function Mondo(R, geo, opz = {}) {
    const M = this;
    M.R = R; M.geo = geo; M.caso = mulberry(opz.seme || 7);
    M.griglie = costruisciGriglie(geo, R);
    M.spm = R.tempo.secondiPerMinuto;
    M.t = 0; M.dt = 0.1; M.inizio = hhmm(R.tempo.inizio) + (opz.giornoDopo ? 0 : 0);
    M.agenti = []; M.logRighe = []; M.eventi = []; M.indagini = []; M.timers = []; M.visite = []; M.bagnato = [];
    M.scorte = Object.assign({}, R.scorteIniziali);
    M.capienza = { banco: R.mensa.scorte.maxBanco, carrello: 40, piattiPuliti: 60 };
    M.posti = {}; M.code = {}; M.codaMensa = []; M.clienti = []; M.furgone = { presente: false, casse: 0 };
    M.stats = { piattiServiti: 0, piattiLavati: 0, casse: 0, rumori: 0, controlli: 0, visite: 0, bloccati: 0 };
    M.basket = { giocatori: [], palla: null, prossimo: 0, punti: [0, 0], ultimo: 0 };
    M.nidV = 0; M.consegneFatte = {}; M.visiteFatte = {};
    for (const id in R.luoghi) M.posti[id] = R.luoghi[id].punti.map(() => null);
    M.stanzeIdx = R.stanze;
    M._cache = {};
    M.creaPopolazione();
    M.fasciaCorrente(); M.aggiornaRoutine(true);
  }
  const P = Mondo.prototype;

  P.minuto = function () { return this.inizio + this.t / this.spm; };
  P.ora = function () { return fmt(this.minuto()); };
  P.giorno = function () { return 1 + Math.floor(this.minuto() / 1440); };
  P.fasciaCorrente = function () {
    const m = this.minuto() % 1440;
    this.fascia = this.R.fasce.find(f => inFascia(m, hhmm(f.da), hhmm(f.a))) || this.R.fasce[0];
    return this.fascia;
  };
  P.log = function (testo, tipo = '') {
    this.logRighe.push({ ora: this.ora(), testo, tipo, t: this.t });
    if (this.logRighe.length > 400) this.logRighe.splice(0, 100);
  };
  P.stanza = function (piano, x, y) {
    const l = this.R.stanze[piano] || [];
    for (const s of l) if (x >= s.r[0] && x <= s.r[2] && y >= s.r[1] && y <= s.r[3]) return s;
    return null;
  };
  P.nomeLuogo = function (piano, x, y) { const s = this.stanza(piano, x, y); return s ? s.nome : this.R.livelli[piano].nome.toLowerCase(); };
  P.rnd = function (a, b) { return Array.isArray(a) ? a[0] + (a[1] - a[0]) * this.caso() : a + (b - a) * this.caso(); };
  P.scegli = function (arr) { return arr[Math.floor(this.caso() * arr.length)]; };

  /* ---------- popolazione ---------- */
  P.creaPopolazione = function () {
    const R = this.R;
    const celle = {}; for (const c of R.celle) celle[c.id] = c;
    for (const d of R.detenuti) {
      const c = celle[d.cella], n = +d.cella.slice(1);
      const a = this.nuovoAgente({ tipo: 'detenuto', profilo: 'detenuto', id: d.id, nome: d.nome, dati: d, piano: c.piano, x: c.letti[d.letto][0], y: c.letti[d.letto][1] });
      a.cella = c; a.turno = n <= R.mensa.turni.A.celle[1] ? 'A' : 'B';
      a.mansione = d.lavoro ? R.mansioni[d.lavoro] : null;
      a.ruolo = a.mansione ? a.mansione.nome : 'Senza lavoro';
    }
    // settori delle pulizie
    this.agenti.filter(a => a.dati.lavoro === 'pulizie').forEach((a, k) => { a.settore = R.mansioni.pulizie.settori[k % R.mansioni.pulizie.settori.length]; });
    for (const g of R.agenti) {
      const a = this.nuovoAgente({ tipo: 'agente', profilo: 'agente', id: g.id, nome: g.nome, dati: g });
      a.ruolo = g.ruolo;
      const pos = this.posizioneCompito(g.base);
      Object.assign(a, pos);
    }
  };
  P.nuovoAgente = function (o) {
    const a = Object.assign({ x: 0, y: 0, piano: 'pt', dir: 0, vel: 1.3, stack: [], carry: null, anim: 'fermo', desc: '', visibile: true, route: null, tok: null }, o);
    this.agenti.push(a); return a;
  };
  P.posizioneCompito = function (c) {
    const R = this.R;
    if (c.tipo === 'posto') { const l = R.luoghi[c.luogo], p = l.punti[0]; return { piano: l.piano, x: p[0], y: p[1], dir: rad(p[2] || 0) }; }
    if (c.tipo === 'ronda') { const t = R.percorsi[c.percorso].tappe[0]; return { piano: t[0], x: t[1], y: t[2] }; }
    return {};
  };

  /* ---------- prenotazione dei posti e code ---------- */
  P.prenota = function (id, a, modo = 'vicino') {
    const posti = this.posti[id], L = this.R.luoghi[id]; if (!posti) throw new Error('luogo sconosciuto ' + id);
    const liberi = []; posti.forEach((o, k) => { if (!o) liberi.push(k); });
    if (!liberi.length) return -1;
    let k;
    if (modo === 'caso') k = this.scegli(liberi);
    else { k = liberi[0]; let bd = 1e9; for (const q of liberi) { const p = L.punti[q], d = Math.hypot(p[0] - a.x, p[1] - a.y) + (L.piano === a.piano ? 0 : 30) + this.caso() * 1.5; if (d < bd) { bd = d; k = q; } } }
    posti[k] = a.id; return k;
  };
  P.libera = function (id, k, a) { if (k >= 0 && this.posti[id][k] === a.id) this.posti[id][k] = null; };
  P.liberi = function (id) { return this.posti[id].filter(o => !o).length; };
  P.punto = function (id, k) { const L = this.R.luoghi[id], p = L.punti[Math.max(0, Math.min(k, L.punti.length - 1))]; return { piano: L.piano, x: p[0], y: p[1], dir: p[2] }; };

  /* ---------- pianificazione dei percorsi fra i piani ---------- */
  P.griglia = function (piano, profilo) { return this.griglie[piano][profilo]; };
  P.linkPermessi = function (a, via) {
    const ids = this.R.accessi[a.profilo].collegamenti;
    return this.R.collegamenti.filter(l => ids.includes(l.id) && (!via || via.includes(l.id)));
  };
  P.pianifica = function (a, dest, opz = {}) {
    if (a.piano === dest.piano) {
      const pts = cammino(this.griglia(a.piano, a.profilo), a.x, a.y, dest.x, dest.y);
      if (pts) return { legs: [{ tipo: 'c', piano: a.piano, pts }], i: 0, k: 1 };
    }
    // catene di collegamenti (al massimo tre), ordinate per stima di lunghezza
    const links = this.linkPermessi(a, opz.via), catene = [];
    const esplora = (piano, x, y, catena, stima) => {
      if (catena.length > 3) return;
      for (const l of links) {
        if (!l.piani[piano] || catena.some(c => c.l === l)) continue;
        const [lx, ly] = l.piani[piano];
        for (const p2 of Object.keys(l.piani)) {
          if (p2 === piano) continue;
          const s = stima + Math.hypot(lx - x, ly - y) + l.tempo * Math.abs(ORDINE[p2] - ORDINE[piano]) * 1.3;
          const c2 = catena.concat([{ l, da: piano, a: p2 }]);
          if (p2 === dest.piano) { const [ex, ey] = l.piani[p2]; catene.push({ c: c2, s: s + Math.hypot(dest.x - ex, dest.y - ey) }); }
          else esplora(p2, l.piani[p2][0], l.piani[p2][1], c2, s);
        }
      }
    };
    esplora(a.piano, a.x, a.y, [], 0);
    catene.sort((p, q) => p.s - q.s);
    for (const { c } of catene.slice(0, 6)) {
      const legs = []; let piano = a.piano, x = a.x, y = a.y, ok = true;
      for (const step of c) {
        const [lx, ly] = step.l.piani[step.da];
        const pts = cammino(this.griglia(piano, a.profilo), x, y, lx, ly); if (!pts) { ok = false; break; }
        legs.push({ tipo: 'c', piano, pts });
        legs.push({ tipo: 'l', link: step.l, da: step.da, a: step.a, tempo: step.l.tempo * Math.abs(ORDINE[step.a] - ORDINE[step.da]) });
        piano = step.a; [x, y] = step.l.piani[step.a];
      }
      if (!ok) continue;
      const pts = cammino(this.griglia(piano, a.profilo), x, y, dest.x, dest.y); if (!pts) continue;
      legs.push({ tipo: 'c', piano, pts });
      return { legs, i: 0, k: 1 };
    }
    return null;
  };
  P.lunghezzaPercorso = function (route) {
    if (!route) return 1e9;
    return route.legs.reduce((s, l) => s + (l.tipo === 'c' ? lunghezza(l.pts) : l.tempo * 1.3), 0);
  };
  // fa avanzare l'agente lungo il suo percorso; true quando è arrivato
  P.muovi = function (a, dt) {
    const r = a.route; if (!r) return true;
    let resto = a.vel * dt;
    while (r.i < r.legs.length) {
      const leg = r.legs[r.i];
      if (leg.tipo === 'l') {
        if (!a.transito) { a.transito = { leg, t: leg.tempo }; a.visibile = false; a.anim = 'scala'; }
        a.transito.t -= dt;
        if (a.transito.t > 0) return false;
        a.piano = leg.a; [a.x, a.y] = leg.link.piani[leg.a]; a.transito = null; a.visibile = true; r.i++; r.k = 1; continue;
      }
      if (leg.piano !== a.piano) { r.i++; r.k = 1; continue; }
      while (r.k < leg.pts.length) {
        const [tx, ty] = leg.pts[r.k], dx = tx - a.x, dy = ty - a.y, d = Math.hypot(dx, dy);
        if (d > 1e-6) a.dir = Math.atan2(dy, dx);
        if (d <= resto) { a.x = tx; a.y = ty; resto -= d; r.k++; }
        else { a.x += dx / d * resto; a.y += dy / d * resto; return false; }
      }
      r.i++; r.k = 1;
      if (resto <= 0) return r.i >= r.legs.length;
    }
    return true;
  };

  /* =================== comportamenti di base (generatori) =================== */
  function* aspetta(M, a, sec, ferma) {
    let t = sec;
    while (t > 0) { if (ferma && ferma()) return false; t -= M.dt; yield; }
    return true;
  }
  // cammina fino a dest; si ricalcola il percorso se nel frattempo un'altra azione ha spostato l'agente
  function* vai(M, a, dest, opz = {}) {
    const tok = {}; let falliti = 0;
    for (;;) {
      if (opz.finche && !opz.finche()) return false;
      if (a.tok !== tok) {
        a.tok = tok; a.route = M.pianifica(a, dest, opz);
        if (!a.route) {
          falliti++; a.tok = null; a.anim = 'fermo';
          if (falliti === 1) M.bloccato(a, dest);
          if (falliti > 4) return false;
          yield* aspetta(M, a, 1.5); continue;
        }
      }
      a.vel = opz.vel || M.R.velocita.passo; a.anim = opz.anim || 'cammina';
      if (M.muovi(a, M.dt)) {
        a.route = null; a.anim = 'fermo';
        if (dest.dir != null) a.dir = rad(dest.dir);
        return true;
      }
      yield;
    }
  }
  // segue un'altra persona (anche se cambia piano) finché 'finche' resta vero
  function* segui(M, a, b, opz = {}) {
    const dist = opz.dist || 1.2;
    let tok = null, meta = null, t0 = -9;
    for (;;) {
      if (opz.finche && !opz.finche()) return true;
      if (!b.visibile && !b.transito && b.via) return false;
      const vicino = !b.transito && b.piano === a.piano && Math.hypot(b.x - a.x, b.y - a.y) < dist;
      if (vicino) { a.anim = 'fermo'; a.dir = Math.atan2(b.y - a.y, b.x - a.x); a.route = null; a.tok = null; if (opz.arrivo) return true; yield; continue; }
      const nuovaMeta = b.transito ? { piano: b.transito.leg.a, x: b.transito.leg.link.piani[b.transito.leg.a][0], y: b.transito.leg.link.piani[b.transito.leg.a][1] } : { piano: b.piano, x: b.x, y: b.y };
      if (!meta || a.tok !== tok || meta.piano !== nuovaMeta.piano || Math.hypot(meta.x - nuovaMeta.x, meta.y - nuovaMeta.y) > 1.5 || M.t - t0 > 3) {
        meta = nuovaMeta; t0 = M.t; tok = {}; a.tok = tok; a.route = M.pianifica(a, meta, opz);
        if (!a.route) { yield* aspetta(M, a, 1); continue; }
      }
      a.vel = opz.vel || M.R.velocita.passo; a.anim = 'cammina';
      M.muovi(a, M.dt);
      yield;
    }
  }

  /* ---------- interprete dei passi (mansioni, tempo libero, ora d'aria) ---------- */
  P.valuta = function (cond, a) {
    const M = this;
    const atom = s => {
      s = s.trim(); let neg = false; if (s[0] === '!') { neg = true; s = s.slice(1).trim(); }
      let v;
      const m = s.match(/^([\w.]+)\s*(>=|<=|>|<|==)\s*(-?\d+(?:\.\d+)?)$/);
      if (m) { const x = m[1] === 'caso' ? M.caso() * 100 : (M.scorte[m[1]] || 0), n = +m[3]; v = { '>=': x >= n, '<=': x <= n, '>': x > n, '<': x < n, '==': x === n }[m[2]]; }
      else if (s === 'pasto') v = M.fascia.tipo === 'pasto';
      else v = !!M.scorte[s];
      return neg ? !v : v;
    };
    return cond.split('||').some(o => o.split('&&').every(atom));
  };
  function testo(M, fai) { return Array.isArray(fai) ? M.scegli(fai) : fai; }

  function* eseguiPassi(M, a, b, passi, ctx) {
    for (const p of passi) {
      if (b.stop && !a.preso) return 'stop';
      if (ctx.fine && M.t >= ctx.fine && !a.preso) return 'tempo';
      if (p.ramo) {
        const r = p.ramo.find(x => !x.se || M.valuta(x.se, a));
        if (r) { a.ramo = r.nome; const e = yield* eseguiPassi(M, a, b, r.passi, ctx); if (e) return e; }
        continue;
      }
      if (p.percorso) { const e = yield* percorri(M, a, b, p, ctx); if (e) return e; continue; }
      const e = yield* eseguiPasso(M, a, b, p, ctx); if (e) return e; // 'salta': il resto della sequenza non ha senso

    }
    return null;
  }
  function* percorri(M, a, b, p, ctx) {
    const id = p.percorso === 'settore' ? a.settore : p.percorso, perc = M.R.percorsi[id];
    const giri = p.giri ? Math.round(M.rnd(p.giri)) : 1, vel = M.R.velocita[p.velocita || 'passo'];
    a.desc = testo(M, p.fai) + (p.percorso === 'settore' ? ' (' + perc.nome + ')' : '');
    // si parte dalla tappa più vicina
    let i0 = 0, bd = 1e9; perc.tappe.forEach((t, k) => { const d = (t[0] === a.piano ? 0 : 50) + Math.hypot(t[1] - a.x, t[2] - a.y); if (d < bd) { bd = d; i0 = k; } });
    for (let g = 0; g < giri; g++) for (let n = 0; n < perc.tappe.length; n++) {
      if (b.stop) return 'stop';
      if (ctx.fine && M.t >= ctx.fine) return 'tempo';
      const t = perc.tappe[(i0 + n) % perc.tappe.length];
      let ultimo = { x: a.x, y: a.y };
      const ok = yield* vai(M, a, { piano: t[0], x: t[1], y: t[2] }, {
        vel, anim: p.bagna ? 'straccio' : 'cammina',
        finche: () => {
          if (p.bagna && Math.hypot(a.x - ultimo.x, a.y - ultimo.y) > 0.5) { ultimo = { x: a.x, y: a.y }; M.bagnato.push({ piano: a.piano, x: a.x, y: a.y, t: M.t }); }
          return !b.stop;
        },
      });
      if (!ok && b.stop) return 'stop';
    }
    return null;
  }
  function* eseguiPasso(M, a, b, p, ctx) {
    const R = M.R;
    let slot = -1, dest, id = p.vai, inCoda = false, cliente = null;
    try {
      if (id === 'cella.letto') { const l = a.cella.letti[a.dati.letto]; dest = { piano: a.cella.piano, x: l[0], y: l[1], dir: l[2] }; }
      else {
        // prima ci si avvicina, poi si prenota il posto: così chi è lontano non tiene occupato un posto per strada
        const L = R.luoghi[id], vicino = () => a.piano === L.piano && L.punti.some(q => Math.hypot(q[0] - a.x, q[1] - a.y) < 3);
        if (!vicino()) {
          let q0 = L.punti[0], bd = 1e9; for (const q of L.punti) { const d = Math.hypot(q[0] - a.x, q[1] - a.y); if (d < bd) { bd = d; q0 = q; } }
          a.desc = testo(M, p.fai);
          const vel0 = a.carry === 'cassa' || a.carry === 'carrello' ? R.velocita.carico : R.velocita.passo;
          yield* vai(M, a, { piano: L.piano, x: q0[0], y: q0[1] }, { via: p.via, vel: vel0, finche: () => !vicino() });
        }
        slot = M.prenota(id, a, p.caso ? 'caso' : 'vicino');
        if (slot < 0 && p.coda) {
          // posti tutti occupati: si aspetta in fila
          const coda = M.code[id] || (M.code[id] = []); coda.push(a); inCoda = true;
          const pazienza = M.t + 60;
          for (;;) {
            if (b.stop || M.t > pazienza || (ctx.fine && M.t > ctx.fine + 20)) return 'stop';
            const pos = coda.indexOf(a);
            if (pos === 0) { slot = M.prenota(id, a); if (slot >= 0) break; }
            const q = M.punto(p.coda, pos);
            a.desc = 'aspetta il suo turno: ' + R.luoghi[id].nome;
            if (Math.hypot(q.x - a.x, q.y - a.y) > 0.15 || q.piano !== a.piano) yield* vai(M, a, q, { finche: () => coda.indexOf(a) === pos && !(pos === 0 && M.liberi(id) > 0) });
            else { a.anim = 'fermo'; if (q.dir != null) a.dir = rad(q.dir); yield; }
          }
          coda.splice(coda.indexOf(a), 1); inCoda = false;
        }
        // posto occupato e niente fila: si aspetta un po' che si liberi, poi si rinuncia
        const limite = M.t + 20;
        while (slot < 0 && M.t < limite && !b.stop) { a.desc = 'aspetta che si liberi: ' + R.luoghi[id].nome; a.anim = 'fermo'; yield* aspetta(M, a, 0.5); slot = M.prenota(id, a, p.caso ? 'caso' : 'vicino'); }
        if (slot < 0) return 'salta';
        dest = M.punto(id, slot);
      }
      a.desc = testo(M, p.fai);
      const vel = a.carry === 'cassa' || a.carry === 'carrello' ? R.velocita.carico : R.velocita.passo;
      const ok = yield* vai(M, a, dest, { via: p.via, vel });
      if (!ok) return 'salta';
      if (p.prendi) {
        let salta = false;
        while ((M.scorte[p.prendi] || 0) <= 0) {
          if (p.seVuoto === 'salta') { salta = true; break; }
          a.desc = 'aspetta: ' + testo(M, p.fai); a.anim = 'fermo';
          if (b.stop) return 'stop';
          yield;
        }
        if (!salta) { const n = Math.min(p.quanti || 1, M.scorte[p.prendi]); M.scorte[p.prendi] -= n; a.preso = p.prendi; a.carico = n; }
      }
      if (p.prendiTutto) { a.carico = M.scorte[p.prendiTutto]; M.scorte[p.prendiTutto] = 0; a.preso = p.prendiTutto; }
      if (p.porta) a.carry = p.porta;
      a.desc = testo(M, p.fai);
      a.anim = p.anim || (/sedie|posti|panche|banco$|sedia|letto/.test(id) ? (id === 'cella.letto' ? 'sdraiato' : 'seduto') : 'lavora');
      if (id === 'mensa.carrello' || id === 'spaccio.banco') a.anim = 'fermo';
      if (p.cliente) {
        const c = cliente = { a, servito: false }; M.clienti.push(c); M.scorte.clienti = M.clienti.length;
        const fine = M.t + 45;
        while (!c.servito && M.t < fine && !b.stop) { a.desc = 'aspetta al banco dello spaccio'; yield; }
        a.desc = c.servito ? 'paga e se ne va' : 'si stanca di aspettare';
      }
      const durata = p.durata === 'resto' ? Math.max(2, (ctx.fine || M.t + 20) - M.t) : M.rnd(p.durata);
      yield* aspetta(M, a, durata, p.durata === 'resto' ? () => b.stop : null);
      if (p.metti) {
        while ((M.scorte[p.metti] || 0) >= (M.capienza[p.metti] || 1e9)) { a.desc = 'aspetta che si liberi posto: ' + testo(M, p.fai); a.anim = 'fermo'; yield; }
        M.scorte[p.metti] = (M.scorte[p.metti] || 0) + (a.preso ? a.carico : 1);
        if (p.metti === 'piattiPuliti') M.stats.piattiLavati += a.carico || 1;
        if (p.metti === 'deposito' || p.metti === 'viveri') M.stats.casse += a.preso ? a.carico : 1;
        a.preso = null; a.carico = 0;
      }
      if (p.mettiTutto) { M.scorte[p.mettiTutto] = (M.scorte[p.mettiTutto] || 0) + (a.carico || 0); a.preso = null; a.carico = 0; }
      if (p.posa) { a.carry = null; if (!p.metti && !p.mettiTutto) { a.preso = null; } }
      if (p.servi) { const c = M.clienti.find(x => !x.servito); if (c) { c.servito = true; } }
      return null;
    } finally {
      if (slot >= 0) M.libera(id, slot, a);
      if (cliente) { const k = M.clienti.indexOf(cliente); if (k >= 0) M.clienti.splice(k, 1); M.scorte.clienti = M.clienti.length; }
      if (inCoda) { const coda = M.code[id], k = coda.indexOf(a); if (k >= 0) coda.splice(k, 1); }
    }
  }
  // se un ciclo viene interrotto a metà, quello che l'agente aveva preso torna dove stava
  function restituisci(M, a) {
    if (a.preso) { M.scorte[a.preso] = (M.scorte[a.preso] || 0) + (a.carico || 0); a.preso = null; a.carico = 0; }
    a.carry = null;
  }

  /* ---------- routine dei detenuti ---------- */
  function* notte(M, a, b) {
    const l = a.cella.letti[a.dati.letto];
    a.desc = 'torna in cella'; yield* vai(M, a, { piano: a.cella.piano, x: l[0], y: l[1], dir: l[2] });
    a.desc = 'dorme'; a.anim = 'sdraiato';
    for (;;) yield;
  }
  function* conta(M, a, b) {
    const p = a.cella.inPiedi[a.dati.letto];
    a.desc = 'rientra in cella per la conta'; yield* vai(M, a, { piano: a.cella.piano, x: p[0], y: p[1], dir: p[2] });
    a.desc = 'in piedi accanto al blindo, aspetta la conta'; a.anim = 'fermo';
    for (;;) yield;
  }
  P.attivitaAperta = function (att, chiave, a) {
    if (!att.fasce.includes(chiave)) return false;
    const m = this.minuto() % 1440;
    if (att.a && m >= hhmm(att.a)) return false;
    if (att.soloPiano && a.cella.piano !== att.soloPiano) return false;
    if (att.aperto === 'spesino' && !this.agenti.some(x => x.dati.lavoro === 'spesino' && x.stack[0] && x.stack[0].chiave === 'lavoro:spaccio')) return false;
    return true;
  };
  function* svago(M, a, b, chiave) {
    let ultima = null;
    while (!b.stop) {
      const R = M.R;
      const elenco = R.tempoLibero.filter(x => M.attivitaAperta(x, chiave, a));
      if (!elenco.length) { a.desc = 'resta in cella'; yield* eseguiPasso(M, a, b, { vai: 'cella.letto', fai: 'resta in cella', durata: [20, 30] }, {}); continue; }
      const pesi = elenco.map(x => x.peso * ((x.gusti || {})[a.dati.gusto] || 1) * (x.id === ultima ? 0.25 : 1));
      let r = M.caso() * pesi.reduce((s, v) => s + v, 0), att = elenco[0];
      for (let k = 0; k < elenco.length; k++) { r -= pesi[k]; if (r <= 0) { att = elenco[k]; break; } }
      ultima = att.id; a.attivita = att.nome;
      const ctx = { fine: M.t + M.rnd(att.minuti) * M.spm };
      yield* eseguiPassi(M, a, b, att.passi, ctx);
      a.attivita = null;
      yield* aspetta(M, a, M.rnd(0.5, 2));
    }
  }
  function* lavoro(M, a, b, cicloId) {
    const ciclo = a.mansione.cicli[cicloId];
    let primo = true;
    try {
      while (!b.stop) {
        const passi = ciclo.passi.filter(p => !p.inizioTurno || primo);
        primo = false;
        const e = yield* eseguiPassi(M, a, b, passi, {});
        if (e === 'stop') break;
        if (e === 'salta') { restituisci(M, a); yield* aspetta(M, a, 1); }
        yield;
      }
      if (ciclo.fine && a.carry) { b.stop = false; yield* eseguiPasso(M, a, b, ciclo.fine, {}); }
    } finally { restituisci(M, a); }
  }
  function* pasto(M, a, b) {
    try { yield* pastoInMensa(M, a, b); } finally { if (a.carry === 'vassoio') { a.carry = null; M.scorte.carrello++; } }
  }
  function* pastoInMensa(M, a, b) {
    const R = M.R, F = M.fascia, coda = M.codaMensa, punti = R.luoghi['mensa.coda'].punti;
    a.desc = 'va in mensa per la ' + F.pasto;
    yield* vai(M, a, { piano: 'pt', x: 11.8, y: 15.9 });
    coda.push(a);
    try {
      for (;;) {
        const i = coda.indexOf(a), q = punti[Math.min(i, punti.length - 1)];
        const pronto = i === 0 && M.scorte.banco > 0 && M.liberi('mensa.posti') > 0;
        if (pronto && Math.hypot(q[0] - a.x, q[1] - a.y) < 0.2) break;
        const fermo = Math.hypot(q[0] - a.x, q[1] - a.y) <= 0.2;
        a.desc = i > 0 ? 'in fila per la ' + F.pasto + ' (' + (i + 1) + '°)' : !fermo ? 'arriva in testa alla fila' : M.scorte.banco <= 0 ? 'in testa alla fila: aspetta il piatto' : 'in testa alla fila: aspetta che si liberi uno sgabello';
        if (Math.hypot(q[0] - a.x, q[1] - a.y) > 0.15) yield* vai(M, a, { piano: 'pt', x: q[0], y: q[1], dir: q[2] }, { finche: () => coda.indexOf(a) === i });
        else { a.anim = 'fermo'; a.dir = rad(90); yield; }
      }
      a.desc = 'prende il piatto dal banco'; a.dir = rad(90);
      yield* aspetta(M, a, 0.8);
      M.scorte.banco--; M.stats.piattiServiti++; a.carry = 'vassoio';
    } finally { const k = coda.indexOf(a); if (k >= 0) coda.splice(k, 1); }
    const k = M.prenota('mensa.posti', a);
    try {
      if (k >= 0) {
        a.desc = 'cerca posto'; yield* vai(M, a, M.punto('mensa.posti', k));
        a.desc = 'mangia'; a.anim = 'seduto';
        yield* aspetta(M, a, M.rnd(R.mensa.mangiare[F.pasto]));
      }
    } finally { M.libera('mensa.posti', k, a); }
    a.desc = 'riporta il vassoio sul carrello'; yield* vai(M, a, M.punto('mensa.carrello', 0));
    yield* aspetta(M, a, 0.8);
    a.carry = null; M.scorte.carrello++;
    b.fatto = true;
    yield* svago(M, a, b, 'pasto');
  }

  /* ---------- ora d'aria ---------- */
  function* aria(M, a, b) {
    a.desc = 'esce in cortile'; yield* vai(M, a, M.punto('cortile.ingresso', 0));
    let ultima = null;
    while (!b.stop) {
      const R = M.R;
      const elenco = R.aria.filter(x => x.id !== 'basket' || M.basket.giocatori.length < x.max);
      const pesi = elenco.map(x => x.peso * ((x.gusti || {})[a.dati.gusto] || 1) * (x.id === ultima ? 0.2 : 1));
      let r = M.caso() * pesi.reduce((s, v) => s + v, 0), att = elenco[0];
      for (let k = 0; k < elenco.length; k++) { r -= pesi[k]; if (r <= 0) { att = elenco[k]; break; } }
      ultima = att.id; a.attivita = att.nome;
      const ctx = { fine: M.t + M.rnd(att.minuti) * M.spm };
      if (att.id === 'basket') yield* basket(M, a, b, ctx);
      else yield* eseguiPassi(M, a, b, att.passi, ctx);
      a.attivita = null;
      yield* aspetta(M, a, M.rnd(0.5, 1.5));
    }
  }
  function* basket(M, a, b, ctx) {
    const B = M.basket, [cx, cy, cw, ch] = M.R.cortile.campo;
    a.desc = 'va al campo da basket';
    yield* vai(M, a, { piano: 'pt', x: cx + 1 + M.caso() * (cw - 2), y: cy + 0.8 + M.caso() * (ch - 1.6) });
    B.giocatori.push(a); a.squadra = B.prossimo++ % 2; a.meta = null;
    try {
      while (!b.stop && M.t < ctx.fine) {
        const n = B.giocatori.length;
        a.desc = n >= 4 ? 'gioca a basket (' + Math.ceil(n / 2) + ' contro ' + Math.floor(n / 2) + ')' : 'tira a canestro';
        a.anim = 'basket';
        if (a.meta) {
          const dx = a.meta[0] - a.x, dy = a.meta[1] - a.y, d = Math.hypot(dx, dy), s = M.R.velocita.gioco * M.dt;
          if (d > 0.05) { a.dir = Math.atan2(dy, dx); if (d <= s) { a.x = a.meta[0]; a.y = a.meta[1]; } else { a.x += dx / d * s; a.y += dy / d * s; } }
        }
        yield;
      }
    } finally {
      const k = B.giocatori.indexOf(a); if (k >= 0) B.giocatori.splice(k, 1);
      if (B.palla && B.palla.chi === a) B.palla.chi = B.giocatori[0] || null;
      a.meta = null;
    }
  }
  P.tickBasket = function () {
    const B = this.basket, G = B.giocatori, C = this.R.cortile, [cx, cy, cw, ch] = C.campo;
    if (!G.length) { B.palla = null; return; }
    if (!B.palla) B.palla = { chi: G[0], x: G[0].x, y: G[0].y, volo: null, attacco: 0, tenuta: 0 };
    const pa = B.palla;
    const pieno = G.length >= 4;
    const canestroDi = sq => C.canestri[sq === 0 ? 1 : 0];
    if (pa.volo) {
      pa.volo.t += this.dt;
      const u = Math.min(1, pa.volo.t / pa.volo.T);
      pa.x = pa.volo.da[0] + (pa.volo.a[0] - pa.volo.da[0]) * u; pa.y = pa.volo.da[1] + (pa.volo.a[1] - pa.volo.da[1]) * u;
      if (u >= 1) {
        const v = pa.volo; pa.volo = null;
        if (v.tiro) {
          if (this.caso() < 0.45 && pieno) B.punti[pa.attacco] += 2;
          const altri = pieno ? G.filter(g => g.squadra !== pa.attacco) : G;
          pa.chi = this.scegli(altri.length ? altri : G); pa.attacco = pa.chi.squadra;
        } else pa.chi = v.verso;
        pa.tenuta = 0;
      }
    } else if (pa.chi && G.includes(pa.chi)) {
      pa.x = pa.chi.x + 0.25; pa.y = pa.chi.y; pa.tenuta += this.dt; pa.attacco = pa.chi.squadra;
      const hoop = pieno ? canestroDi(pa.attacco) : C.canestri[1];
      const dh = Math.hypot(hoop.x - pa.chi.x, hoop.y - pa.chi.y);
      if (pa.tenuta > 1.2 + this.caso() * 2) {
        const compagni = G.filter(g => g !== pa.chi && (!pieno || g.squadra === pa.attacco));
        if (dh < 5 || !compagni.length) pa.volo = { da: [pa.x, pa.y], a: [hoop.x, hoop.y], t: 0, T: 0.9, tiro: true };
        else { const v = this.scegli(compagni); pa.volo = { da: [pa.x, pa.y], a: [v.x, v.y], t: 0, T: 0.5, verso: v }; }
      }
    } else pa.chi = G[0];
    // posizioni: ogni tanto ciascuno sceglie dove andare
    if (this.t - B.ultimo < 0.7) return;
    B.ultimo = this.t;
    const clamp = (x, y) => [Math.max(cx + 0.4, Math.min(cx + cw - 0.4, x)), Math.max(cy + 0.4, Math.min(cy + ch - 0.4, y))];
    const att = G.filter(g => !pieno || g.squadra === pa.attacco), dif = pieno ? G.filter(g => g.squadra !== pa.attacco) : [];
    const hoop = pieno ? canestroDi(pa.attacco) : C.canestri[1];
    att.forEach((g, k) => {
      if (g === pa.chi) { const d = Math.hypot(hoop.x - g.x, hoop.y - g.y), r = Math.max(2.5, d - 1.5), ang = Math.atan2(g.y - hoop.y, g.x - hoop.x); g.meta = clamp(hoop.x + r * Math.cos(ang), hoop.y + r * Math.sin(ang)); return; }
      const ang = (k / Math.max(1, att.length)) * Math.PI - Math.PI / 2 + (this.caso() - 0.5) * 0.6, r = 2.5 + this.caso() * 3.5, s = hoop.lato;
      g.meta = clamp(hoop.x + s * r * Math.cos(ang), hoop.y + r * Math.sin(ang));
    });
    dif.forEach((g, k) => {
      const o = att[k % Math.max(1, att.length)] || g, base = hoop;
      const ox = o.meta ? o.meta[0] : o.x, oy = o.meta ? o.meta[1] : o.y, d = Math.hypot(base.x - ox, base.y - oy) || 1;
      g.meta = clamp(ox + (base.x - ox) / d * 0.9, oy + (base.y - oy) / d * 0.9);
    });
  };

  /* ---------- routine degli agenti ---------- */
  function* posto(M, a, b, c) {
    const p = M.punto(c.luogo, 0);
    a.desc = 'va al suo posto: ' + M.R.luoghi[c.luogo].nome;
    yield* vai(M, a, p);
    a.anim = c.scruta ? 'guarda' : 'seduto';
    a.desc = c.fai || (c.telecamere ? 'guarda i monitor delle telecamere' : c.scruta ? 'scruta i tetti e il cortile' : 'al suo posto: ' + M.R.luoghi[c.luogo].nome);
    const d0 = p.dir || 0;
    for (;;) {
      if (c.scruta) a.dir = rad(d0 + 55 * Math.sin(M.t / 4));
      yield;
    }
  }
  function* ronda(M, a, b, c) {
    const perc = M.R.percorsi[c.percorso], T = perc.tappe;
    let i = 0, bd = 1e9;
    T.forEach((t, k) => { const d = (t[0] === a.piano ? 0 : 80) + Math.hypot(t[1] - a.x, t[2] - a.y); if (d < bd) { bd = d; i = k; } });
    b.tappa = () => i;
    for (;;) {
      const t = T[i];
      a.desc = perc.nome + ': verso la tappa ' + (i + 1) + ' di ' + T.length + ' (' + M.nomeLuogo(t[0], t[1], t[2]) + ')';
      yield* vai(M, a, { piano: t[0], x: t[1], y: t[2] }, { vel: M.R.velocita.ronda });
      if (t[3]) { a.desc = perc.nome + ': sosta e controlla (' + M.nomeLuogo(t[0], t[1], t[2]) + ')'; a.anim = 'guarda'; if (t[4] != null) a.dir = rad(t[4]); yield* aspetta(M, a, t[3]); }
      i = (i + 1) % T.length;
    }
  }
  // pausa e pranzo: soste una dopo l'altra nelle stanze del personale; l'ultima dura finché non finisce la finestra d'orario
  function* soste(M, a, passi) {
    for (let i = 0; i < passi.length; i++) {
      const p = passi[i], ultima = i === passi.length - 1;
      if (p.prob != null && M.caso() * 100 >= p.prob) continue;
      if (p.passi) { yield* soste(M, a, p.passi); continue; }
      const q = p.tra ? (M.scegli(p.tra.filter(o => M.liberi(o.luogo) > 0)) || p.tra[0]) : p;
      const k = M.prenota(q.luogo, a);
      if (k < 0 && !ultima) continue; // occupato: salta questa sosta
      try {
        a.desc = 'va: ' + M.R.luoghi[q.luogo].nome;
        yield* vai(M, a, M.punto(q.luogo, Math.max(0, k)));
        a.desc = q.fai; a.anim = q.anim || 'fermo';
        if (q.durata) yield* aspetta(M, a, M.rnd(q.durata));
        else for (;;) yield;
      } finally { M.libera(q.luogo, k, a); }
    }
    a.desc = 'in pausa'; a.anim = 'fermo';
    for (;;) yield;
  }
  function* pausaAgente(M, a, b, c) { yield* soste(M, a, (c.tipo === 'pranzo' ? M.R.pranzo : M.R.pausa).passi); }

  /* ---------- interruzioni ---------- */
  function* curiosita(M, a, b, ev) {
    a.dir = Math.atan2(ev.y - a.y, ev.x - a.x); a.anim = 'guarda'; a.desc = 'si gira verso il rumore';
    yield* aspetta(M, a, M.rnd(M.R.reazioni.curiosita.secondi));
  }
  function* indagine(M, a, b, ind) {
    const R = M.R, I = R.reazioni.ispezione, x0 = a.x, y0 = a.y;
    const lontano = () => ind.limite && Math.hypot(a.x - x0, a.y - y0) >= ind.limite;
    for (;;) {
      const ver = ind.ver;
      a.desc = 'ha sentito un rumore: va a controllare (' + M.nomeLuogo(ind.piano, ind.x, ind.y) + ')';
      const ok = yield* vai(M, a, { piano: ind.piano, x: ind.x, y: ind.y }, { vel: R.velocita[I.velocita], anim: 'corre', finche: () => ind.ver === ver && !lontano() });
      if (ind.ver !== ver) continue;
      if (lontano()) {
        // non lascia il posto scoperto: si ferma a metà strada e guarda
        a.anim = 'guarda'; a.dir = Math.atan2(ind.y - a.y, ind.x - a.x); a.desc = 'si ferma a metà strada e guarda verso il rumore';
        yield* aspetta(M, a, M.rnd(I.sosta) * 2);
        ind.meta = true;
        break;
      }
      if (!ok) break;
      // ispezione attorno al punto
      let spostato = false;
      for (let n = 0; n < I.punti && !spostato; n++) {
        const g = M.griglia(ind.piano, 'agente');
        let q = null;
        for (let tent = 0; tent < 12 && !q; tent++) {
          const ang = M.caso() * Math.PI * 2, r = 0.8 + M.caso() * (I.raggio - 0.8);
          const x = ind.x + Math.cos(ang) * r, y = ind.y + Math.sin(ang) * r, k = libero(g, x, y, 0);
          if (k >= 0 && visibile(g, ind.x, ind.y, x, y)) q = { piano: ind.piano, x, y };
        }
        a.desc = 'ispeziona la zona del rumore';
        if (q) yield* vai(M, a, q, { vel: R.velocita.passo, finche: () => ind.ver === ver });
        if (ind.ver !== ver) { spostato = true; break; }
        a.anim = 'guarda'; a.dir = M.caso() * Math.PI * 2;
        yield* aspetta(M, a, M.rnd(I.sosta));
        if (ind.ver !== ver) spostato = true;
      }
      if (!spostato) break;
    }
    ind.finita = true;
    const sotto = a.stack[a.stack.length - 2];
    if (ind.meta) M.log(a.nome + ' si ferma a metà strada, guarda e torna indietro: non lascia il posto scoperto.', 'rumore');
    else M.log(a.nome + ': niente di strano, riprende ' + (sotto ? '«' + sotto.etichetta + '»' : 'il suo giro') + '.', 'rumore');
  }

  /* ---------- visite ---------- */
  function* visitatore(M, a, b, v) {
    const R = M.R;
    const k0 = M.prenota('atrio.attesa', a);
    a.desc = 'entra e aspetta sulla panca dell’atrio';
    yield* vai(M, a, M.punto('atrio.attesa', Math.max(0, k0)));
    a.anim = 'seduto';
    while (!v.agV) { a.desc = 'aspetta che arrivino gli agenti'; if (!(yield* aspetta(M, a, 2.5, () => !!v.agV))) break; M.assegnaVisita(v); }
    while (v.stato !== 'controllo') { a.desc = 'aspetta l’agente al controllo'; yield; }
    M.libera('atrio.attesa', k0, a);
    a.desc = 'lascia borsa e telefono nell’armadietto'; yield* vai(M, a, M.punto('controllo.armadietti', 0)); yield* aspetta(M, a, 4);
    a.desc = 'passa il metal detector'; yield* vai(M, a, M.punto('controllo.metal', 0)); yield* aspetta(M, a, 2.5);
    a.desc = 'si fa perquisire'; yield* vai(M, a, M.punto('controllo.visitatore', 0)); v.visPronto = true; a.anim = 'perquisito';
    while (!v.visPerquisito) yield;
    a.desc = 'va al tavolo ' + (v.tavolo + 1) + ' della sala visite'; yield* vai(M, a, M.punto('visite.visitatore', v.tavolo));
    a.anim = 'seduto'; v.visSeduto = true;
    while (v.stato !== 'fine') { a.desc = v.colloquio ? 'colloquio con ' + v.det.nome : 'aspetta il detenuto al tavolo'; a.anim = 'seduto'; yield; }
    a.desc = 'esce'; yield* vai(M, a, M.punto('controllo.visitatore', 0)); v.visUscito = true;
    yield* vai(M, a, M.punto('atrio.ingresso', 0));
    M.rimuovi(a);
    M.log(a.nome + ' è uscito.', 'visita');
    for (;;) yield;
  }
  function* servizioVisitatore(M, a, b, v) {
    a.desc = 'chiamato per una visita: va al controllo visitatori';
    yield* vai(M, a, M.punto('controllo.agente', 0), { vel: M.R.velocita.passo });
    v.stato = 'controllo';
    while (!v.visPronto) { a.desc = 'aspetta il visitatore al metal detector'; a.anim = 'fermo'; yield; }
    a.desc = 'perquisisce il visitatore'; a.anim = 'perquisisce'; a.dir = Math.atan2(v.vis.y - a.y, v.vis.x - a.x);
    yield* aspetta(M, a, 5); v.visPerquisito = true;
    a.desc = 'accompagna il visitatore al tavolo';
    yield* segui(M, a, v.vis, { finche: () => !v.visSeduto, dist: 1.4 });
    a.desc = 'sorveglia il colloquio dalla porta dei visitatori';
    yield* vai(M, a, M.punto('visite.porta', 0));
    while (v.stato !== 'fine') { a.anim = 'guarda'; yield; }
    a.desc = 'riaccompagna il visitatore all’uscita';
    yield* segui(M, a, v.vis, { finche: () => !v.visUscito && v.vis.visibile, dist: 1.4 });
    M.log(a.nome + ' ha accompagnato fuori il visitatore e torna alla ronda.', 'visita');
  }
  function* servizioDetenuto(M, a, b, v) {
    const d = v.det;
    a.desc = 'va a prendere ' + d.nome + ' per il colloquio';
    for (;;) {
      yield* segui(M, a, d, { dist: 1.6, arrivo: true, vel: M.R.velocita.passo });
      const top = d.stack[d.stack.length - 1];
      if (d.transito || (top && top.prio >= 4)) { yield; continue; }
      M.interrompi(d, 'colloquio', 4, (MM, aa, bb) => colloquio(MM, aa, bb, v), 'colloquio con un visitatore');
      M.log(a.nome + ' prende ' + d.nome + ' (' + M.nomeLuogo(d.piano, d.x, d.y) + ') e lo porta in perquisizione.', 'visita');
      break;
    }
    a.desc = 'scorta ' + d.nome + ' alla perquisizione';
    yield* vai(M, a, M.punto('perquisizione.agente', 0), { vel: M.R.velocita.scorta });
    v.agDPerq = true;
    while (!v.detPronto) { a.desc = 'aspetta che ' + d.nome + ' arrivi in perquisizione'; a.anim = 'fermo'; yield; }
    a.desc = 'perquisisce ' + d.nome; a.anim = 'perquisisce'; a.dir = rad(270);
    yield* aspetta(M, a, 8); v.detPerquisito = true;
    a.desc = 'sorveglia il colloquio dalla scrivania'; yield* vai(M, a, M.punto('visite.scrivania', 0)); a.anim = 'seduto';
    while (v.stato !== 'fine') yield;
    a.desc = 'riporta ' + d.nome + ' in perquisizione'; yield* vai(M, a, M.punto('perquisizione.agente', 0));
    while (!v.detPronto2) { a.anim = 'fermo'; yield; }
    a.desc = 'perquisisce ' + d.nome + ' all’uscita dal colloquio'; a.anim = 'perquisisce';
    yield* aspetta(M, a, 6); v.detLibero = true;
    M.log(a.nome + ' ha finito la perquisizione di uscita e torna alla ronda.', 'visita');
  }
  function* colloquio(M, a, b, v) {
    restituisci(M, a); b.riavvia = true;
    // scortato, passa dove passa l'agente: i cancelli li apre lui. Senza scorta farebbe il giro lungo dal blocco celle
    a.profilo = 'agente';
    try { yield* colloquioScortato(M, a, v); } finally { a.profilo = 'detenuto'; }
  }
  function* colloquioScortato(M, a, v) {
    a.desc = 'segue ' + v.agD.nome + ' verso la sala visite';
    yield* segui(M, a, v.agD, { finche: () => !v.agDPerq, dist: 1.1, vel: M.R.velocita.scorta });
    a.desc = 'entra in perquisizione'; yield* vai(M, a, M.punto('perquisizione.detenuto', 0));
    v.detPronto = true; a.anim = 'perquisito'; a.desc = 'braccia aperte, viene perquisito';
    while (!v.detPerquisito) yield;
    a.desc = 'passa in sala visite'; yield* vai(M, a, M.punto('visite.detenuto', v.tavolo));
    v.detSeduto = true; a.anim = 'seduto';
    while (v.stato !== 'fine') { a.desc = v.colloquio ? 'colloquio con ' + v.vis.nome : 'aspetta il visitatore al tavolo'; a.anim = 'seduto'; yield; }
    a.desc = 'torna in perquisizione'; yield* vai(M, a, M.punto('perquisizione.detenuto', 0));
    v.detPronto2 = true; a.anim = 'perquisito'; a.desc = 'perquisizione di uscita';
    while (!v.detLibero) yield;
    a.desc = 'riprende la sua giornata';
    a.route = null; a.tok = null; // il percorso da qui in poi lo rifà col suo profilo
  }

  /* =================== gestione delle pile =================== */
  // b: { nome, etichetta, prio, chiave, gen, stop, morbido }
  P.installa = function (a, att) {
    const b = { nome: att.nome, etichetta: att.etichetta || att.nome, prio: 0, chiave: att.chiave, morbido: !!att.morbido, reagisce: att.reagisce !== false, compito: att.compito, stop: false };
    b.gen = att.crea(this, a, b);
    if (a.stack.length) { this.termina(a.stack[0], a); a.stack[0] = b; } else a.stack.push(b);
    a.tok = null; a.attivita = null; a.ramo = null;
  };
  P.termina = function (b, a) { try { b.gen.return(); } catch (e) { /* già chiuso */ } if (a && b.prio === 0) restituisci(this, a); };
  P.interrompi = function (a, nome, prio, crea, etichetta) {
    const top = a.stack[a.stack.length - 1];
    if (a.transito || (top && top.prio >= prio)) return false;
    const b = { nome, etichetta: etichetta || nome, prio, stop: false, chiave: nome };
    b.gen = crea(this, a, b);
    a.stack.push(b); a.route = null; a.tok = null;
    return true;
  };
  P.rimuovi = function (a) { a.via = true; a.visibile = false; };

  P.attesaDetenuto = function (a) {
    const R = this.R, F = this.fascia, m = this.minuto() % 1440;
    const rel = (m - hhmm(F.da) + 1440) % 1440, dur = (hhmm(F.a) - hhmm(F.da) + 1440) % 1440;
    if (F.tipo === 'notte') return { chiave: 'notte', nome: 'Notte in cella', crea: notte };
    if (a.mansione) {
      const t = a.mansione.turni.find(t => t.fasce.includes(F.id) && (!t.da || m >= hhmm(t.da)) && (!t.a || m < hhmm(t.a)) && (t.finoA == null || rel < dur + t.finoA) && (t.ultimi == null || rel >= dur - t.ultimi) && (!t.se || this.valuta(t.se, a)));
      if (t) {
        const c = a.mansione.cicli[t.ciclo];
        return { chiave: 'lavoro:' + t.ciclo, nome: a.mansione.nome + ' · ' + c.nome, morbido: true, crea: (M, aa, bb) => lavoro(M, aa, bb, t.ciclo) };
      }
    }
    if (F.tipo === 'conta') return { chiave: 'conta:' + F.id, nome: F.nome, crea: conta };
    if (F.tipo === 'aria') return { chiave: 'aria', nome: 'Ora d’aria', crea: aria };
    if (F.tipo === 'pasto') {
      const rit = a.turno === 'A' ? 0 : R.mensa.turni.B.ritardo[F.pasto];
      if (rel >= rit && !(a.mansione && /cuoco|lavapiatti/.test(a.dati.lavoro))) return { chiave: 'pasto:' + F.id, nome: F.nome + ' (turno ' + a.turno + ')', morbido: true, crea: pasto };
      return { chiave: 'libero:pasto', nome: 'Tempo libero in sezione', crea: (M, aa, bb) => svago(M, aa, bb, 'pasto') };
    }
    if (F.tipo === 'sezione') return { chiave: 'libero:sezione', nome: 'Socialità in sezione', crea: (M, aa, bb) => svago(M, aa, bb, 'sezione') };
    return { chiave: 'libero:' + F.id, nome: 'Tempo libero', crea: (M, aa, bb) => svago(M, aa, bb, F.id) };
  };
  P.compitoAgente = function (a) {
    const F = this.fascia, m = this.minuto() % 1440;
    for (const o of a.dati.orario || []) {
      if (o.fasce && !o.fasce.includes(F.id)) continue;
      if (o.da && !inFascia(m, hhmm(o.da), hhmm(o.a))) continue;
      if (o.se && !this.valuta(o.se, a)) continue;
      return o.compito;
    }
    return a.dati.base;
  };
  P.attesaAgente = function (a) {
    const c = this.compitoAgente(a), R = this.R;
    if (c.tipo === 'posto') return { chiave: 'posto:' + c.luogo, nome: a.ruolo, compito: c, reagisce: c.reagisce, crea: (M, aa, bb) => posto(M, aa, bb, c) };
    if (c.tipo === 'ronda') return { chiave: 'ronda:' + c.percorso, nome: R.percorsi[c.percorso].nome, compito: c, reagisce: c.reagisce, crea: (M, aa, bb) => ronda(M, aa, bb, c), etichetta: R.percorsi[c.percorso].nome.charAt(0).toLowerCase() + R.percorsi[c.percorso].nome.slice(1) };
    if (c.tipo === 'pausa' || c.tipo === 'pranzo') return { chiave: 'pausa:' + c.tipo, nome: c.tipo === 'pranzo' ? 'Pranzo nella sala ristoro' : 'Pausa nella sala ristoro', compito: c, reagisce: false, crea: (M, aa, bb) => pausaAgente(M, aa, bb, c) };
    throw new Error('compito sconosciuto');
  };
  P.aggiornaRoutine = function (forza) {
    for (const a of this.agenti) {
      if (a.via || a.tipo === 'visitatore') continue;
      const att = a.tipo === 'detenuto' ? this.attesaDetenuto(a) : this.attesaAgente(a);
      const base = a.stack[0];
      if (!base) { this.installa(a, att); continue; }
      if (base.chiave === att.chiave) continue;
      if (base.morbido && !base.fatto && !forza) {
        if (!base.stop) { base.stop = true; base.stopAt = this.t; base.prossima = att; }
        else base.prossima = att;
        if (this.t - base.stopAt < 60) continue;
      }
      this.installa(a, att);
    }
  };

  /* =================== rumore, telecamere, radio =================== */
  // distanza a piedi dal punto del rumore, entro il raggio
  P.campoSonoro = function (piano, x, y, raggio) {
    const g = this.griglia(piano, 'agente'), s = libero(g, x, y, 6); const dist = new Map();
    if (s < 0) return dist;
    gen++; hN = 0; gS[s] = 0; visto[s] = gen; push(s, 0);
    const max = raggio / CELLA;
    while (hN > 0) {
      const c = pop(); if (chiuso[c] === gen) continue; chiuso[c] = gen; dist.set(c, gS[c] * CELLA);
      const cx = c % GW, cy = (c / GW) | 0;
      for (let d = 0; d < 8; d++) {
        const nx = cx + DX[d], ny = cy + DY[d]; if (!dentro(nx, ny)) continue;
        const n = ny * GW + nx; if (g[n] || chiuso[n] === gen) continue;
        if (d >= 4 && (g[cy * GW + nx] || g[ny * GW + cx])) continue;
        const ng = gS[c] + DC[d]; if (ng > max) continue;
        if (visto[n] !== gen || ng < gS[n]) { visto[n] = gen; gS[n] = ng; push(n, ng); }
      }
    }
    return dist;
  };
  P.distanzaSonora = function (campo, a) {
    const g = this.griglia(a.piano, 'agente'), k = libero(g, a.x, a.y, 4);
    return k >= 0 && campo.has(k) ? campo.get(k) : Infinity;
  };
  // chi può lasciare quello che fa per un rumore o una visita. Chi ha 'vicino' (l'agente dell'isolamento) risponde
  // solo a un rumore che sente lui, sul suo piano, e non si allontana dal posto più di quei metri
  P.disponibile = function (g, prioMax = 3, piano = null) {
    if (g.tipo !== 'agente' || g.transito || g.via) return false;
    if (!g.dati.pattuglia && !(g.dati.vicino && piano === g.piano)) return false;
    const top = g.stack[g.stack.length - 1], base = g.stack[0];
    if (!top || top.prio >= prioMax) return false;
    if (base.chiave.startsWith('pausa')) return false;
    return top.prio > 0 || base.reagisce;
  };
  P.rumore = function (piano, x, y, tipoId) {
    const R = this.R, tipo = R.rumori.find(r => r.id === tipoId) || R.rumori[0];
    this.stats.rumori++;
    const ev = { piano, x, y, raggio: tipo.raggio, t: this.t, nome: tipo.nome };
    this.eventi.push(ev);
    const dove = this.nomeLuogo(piano, x, y);
    const campo = this.campoSonoro(piano, x, y, tipo.raggio);
    const sentono = this.agenti.filter(a => a.piano === piano && a.visibile && !a.via).map(a => ({ a, d: this.distanzaSonora(campo, a) })).filter(o => o.d <= tipo.raggio);
    ev.sentito = sentono.map(o => o.a.id);
    // curiosità dei detenuti vicini
    for (const { a, d } of sentono) if (a.tipo === 'detenuto' && d <= R.reazioni.curiosita.raggio) this.interrompi(a, 'curiosita', 2, (M, aa, bb) => curiosita(M, aa, bb, ev), 'curiosità');
    // c'è già qualcuno che controlla lì vicino?
    const attiva = this.indagini.find(i => !i.finita && i.piano === piano && Math.hypot(i.x - x, i.y - y) <= R.reazioni.unione);
    if (attiva) {
      attiva.x = x; attiva.y = y; attiva.ver++;
      this.log(tipo.nome + ' (' + dove + '): ' + attiva.agente.nome + ', che stava già controllando lì vicino, si sposta sul nuovo punto.', 'rumore');
      return ev;
    }
    const pattuglie = sentono.filter(o => this.disponibile(o.a, 3, piano)).sort((p, q) => p.d - q.d).slice(0, tipo.agenti);
    for (const { a, d } of pattuglie) this.manda(a, ev, `${tipo.nome} (${dove}): ${a.nome} lo sente a ${d.toFixed(0)} m a piedi e va a controllare.`);
    if (!pattuglie.length) {
      const fissi = sentono.filter(o => o.a.tipo === 'agente');
      fissi.forEach(o => { if (!o.a.stack[o.a.stack.length - 1].prio) o.a.dir = Math.atan2(y - o.a.y, x - o.a.x); });
      if (fissi.length) {
        const chi = fissi[0].a;
        const g = this.piuVicino(piano, x, y);
        if (g) this.manda(g, ev, `${tipo.nome} (${dove}): lo sente ${chi.nome} (${chi.ruolo.toLowerCase()}), che resta al suo posto e chiama via radio ${g.nome}.`);
        else this.log(`${tipo.nome} (${dove}): lo sente ${chi.nome}, ma non c’è nessuna pattuglia libera da mandare.`, 'rumore');
      } else {
        this.log(`${tipo.nome} (${dove}): nessun agente lo sente` + (sentono.length ? ' (solo ' + sentono.length + ' detenuti si girano).' : '.'), 'rumore');
      }
    }
    // telecamere
    const tvcc = this.agenti.find(a => a.dati.base && a.dati.base.telecamere);
    const inQuadro = (this.geo[R.livelli[piano].pianta].cams || []).some(([cx, cy, dir, r, sp]) => {
      const d = Math.hypot(x - cx, y - cy); if (d > r) return false;
      let da = Math.atan2(y - cy, x - cx) * 180 / Math.PI - dir; da = ((da + 540) % 360) - 180;
      return Math.abs(da) <= sp / 2 && visibile(this.griglia(piano, 'agente'), cx + (x - cx) * 0.05, cy + (y - cy) * 0.05, x, y);
    });
    if (inQuadro && tvcc) this.timers.push({ t: this.t + R.reazioni.telecamere.ritardo, fn: () => {
      const top = tvcc.stack[tvcc.stack.length - 1];
      if (!top || top.prio !== 0 || tvcc.anim !== 'seduto') return;
      if (this.indagini.some(i => !i.finita && i.piano === piano && Math.hypot(i.x - x, i.y - y) <= R.reazioni.unione)) return;
      const g = this.piuVicino(piano, x, y);
      if (g) this.manda(g, ev, `${tvcc.nome} vede il punto del rumore sui monitor (${dove}) e manda ${g.nome}.`);
    } });
    return ev;
  };
  P.piuVicino = function (piano, x, y, esclusi = []) {
    let best = null, bd = 1e9;
    for (const g of this.agenti) {
      if (!this.disponibile(g) || esclusi.includes(g)) continue;
      const d = this.lunghezzaPercorso(this.pianifica(g, { piano, x, y }));
      if (d < bd) { bd = d; best = g; }
    }
    return best;
  };
  P.manda = function (g, ev, msg) {
    const ind = { piano: ev.piano, x: ev.x, y: ev.y, ver: 0, finita: false, agente: g, limite: g.dati.vicino || 0 };
    if (!this.interrompi(g, 'indagine', 3, (M, a, b) => indagine(M, a, b, ind), 'controllo di un rumore')) return false;
    this.indagini.push(ind); this.stats.controlli++;
    this.log(msg, 'rumore');
    return true;
  };

  /* ---------- visite ---------- */
  P.nuovaVisita = function () {
    const m = this.minuto() % 1440, F = this.fascia;
    if (F.tipo === 'notte' || F.tipo === 'conta') { this.log('Un visitatore si presenta fuori orario: la portineria lo rimanda indietro.', 'visita'); return null; }
    const tavolo = this.posti['visite.visitatore'].findIndex(o => !o);
    if (tavolo < 0) { this.log('Un visitatore arriva ma tutti i tavoli della sala visite sono occupati: torna un’altra volta.', 'visita'); return null; }
    const id = 'V' + (++this.nidV);
    const v = { id, tavolo, stato: 'attesa' };
    this.posti['visite.visitatore'][tavolo] = id; this.posti['visite.detenuto'][tavolo] = id;
    const p = this.punto('atrio.ingresso', 0);
    const nomiV = ['Sig.ra Lodi', 'Sig. Caputo', 'Sig.ra Ferretti', 'Sig. Villa', 'Sig.ra Ruggiero', 'Sig. Monti', 'Sig.ra Sartori', 'Sig. Pagano'];
    const a = this.nuovoAgente({ tipo: 'visitatore', profilo: 'visitatore', id, nome: nomiV[(this.nidV - 1) % nomiV.length], dati: {}, piano: 'pt', x: p.x, y: p.y });
    a.ruolo = 'Visitatore'; v.vis = a; this.visite.push(v);
    this.installa(a, { chiave: 'visita', nome: 'Visita', crea: (M, aa, bb) => visitatore(M, aa, bb, v) });
    this.log(a.nome + ' arriva all’ingresso per un colloquio.', 'visita');
    this.stats.visite++;
    return v;
  };
  P.assegnaVisita = function (v) {
    const R = this.R;
    const liberi = this.agenti.filter(g => this.disponibile(g, 3) && g.stack.length === 1);
    if (liberi.length < R.visite.agenti) { if (!v.avvisato) { this.log('Visita in attesa: non ci sono due pattuglie libere.', 'visita'); v.avvisato = true; } return false; }
    const meta = this.punto('controllo.agente', 0);
    const vicini = liberi.map(g => ({ g, d: this.lunghezzaPercorso(this.pianifica(g, meta)) })).sort((p, q) => p.d - q.d).slice(0, 2).map(o => o.g);
    if (vicini.length < 2) return false;
    // il detenuto: uno qualunque che non stia mangiando, in conta o già impegnato
    const cand = this.agenti.filter(d => d.tipo === 'detenuto' && !d.transito && d.stack.length === 1 && !/^(pasto|conta|notte)/.test(d.stack[0].chiave));
    if (!cand.length) return false;
    const det = this.scegli(cand);
    const dist = g => this.lunghezzaPercorso(this.pianifica(g, { piano: det.piano, x: det.x, y: det.y }));
    const [g1, g2] = dist(vicini[0]) <= dist(vicini[1]) ? vicini : [vicini[1], vicini[0]];
    v.det = det; v.agD = g1; v.agV = g2;
    this.interrompi(g1, 'visitaDetenuto', 4, (M, a, b) => servizioDetenuto(M, a, b, v), 'servizio visite');
    this.interrompi(g2, 'visitaVisitatore', 4, (M, a, b) => servizioVisitatore(M, a, b, v), 'servizio visite');
    this.log(`Visita per ${det.nome}: si attivano le due pattuglie più vicine. ${g1.nome} va a prendere il detenuto, ${g2.nome} va al controllo visitatori.`, 'visita');
    return true;
  };
  P.tickVisite = function () {
    for (const v of this.visite) {
      if (v.chiusa) continue;
      if (!v.colloquio && v.detSeduto && v.visSeduto) { v.colloquio = true; v.tFine = this.t + this.R.visite.durata * this.spm; this.log(`Inizia il colloquio di ${v.det.nome} con ${v.vis.nome}.`, 'visita'); }
      if (v.colloquio && v.stato !== 'fine' && this.t >= v.tFine) { v.stato = 'fine'; this.log(`Finisce il colloquio di ${v.det.nome}.`, 'visita'); }
      if (v.stato === 'fine' && v.detLibero && v.vis.via) {
        v.chiusa = true;
        this.posti['visite.visitatore'][v.tavolo] = null; this.posti['visite.detenuto'][v.tavolo] = null;
      }
    }
  };

  /* =================== passo di simulazione =================== */
  P.bloccato = function (a, dest) {
    this.stats.bloccati++;
    if (this.stats.bloccati < 40) this.log(`${a.nome} non trova la strada verso ${this.nomeLuogo(dest.piano, dest.x, dest.y)} (${dest.piano} ${dest.x.toFixed(1)}, ${dest.y.toFixed(1)}).`, 'errore');
  };
  P.passo = function (dt) {
    this.dt = dt; this.t += dt;
    const R = this.R, m = this.minuto() % 1440;
    const f0 = this.fascia; this.fasciaCorrente();
    if (f0 !== this.fascia) this.log('Inizia: ' + this.fascia.nome + '.', 'orario');
    if (Math.floor((this.t - dt) / 0.5) !== Math.floor(this.t / 0.5) || f0 !== this.fascia) this.aggiornaRoutine();
    // furgone
    for (const [ora, n] of R.furgone.consegne) {
      const k = this.giorno() + ora;
      if (!this.consegneFatte[k] && m >= hhmm(ora) && m < hhmm(ora) + 30) { this.consegneFatte[k] = true; this.scorte.furgone += n; this.furgone.presente = true; this.furgone.vuotoDa = null; this.log(`Il furgone entra in baia con ${n} casse.`, 'lavoro'); }
    }
    if (this.furgone.presente && this.scorte.furgone <= 0) {
      if (this.furgone.vuotoDa == null) this.furgone.vuotoDa = this.t;
      else if (this.t - this.furgone.vuotoDa > 15) { this.furgone.presente = false; this.log('Il furgone è vuoto e riparte.', 'lavoro'); }
    }
    // visite programmate
    for (const ora of R.visite.programmate) {
      const k = this.giorno() + ora;
      if (!this.visiteFatte[k] && m >= hhmm(ora) && m < hhmm(ora) + 10) { this.visiteFatte[k] = true; this.nuovaVisita(); }
    }
    // timer (telecamere)
    for (let k = this.timers.length - 1; k >= 0; k--) if (this.t >= this.timers[k].t) { const tm = this.timers.splice(k, 1)[0]; tm.fn(); }
    // comportamenti
    for (const a of this.agenti) {
      if (a.via) continue;
      let guardia = 0;
      while (a.stack.length && guardia++ < 4) {
        const b = a.stack[a.stack.length - 1];
        let r;
        try { r = b.gen.next(); } catch (e) { this.log('Errore nel comportamento ' + b.nome + ' di ' + a.nome + ': ' + e.message, 'errore'); if (this.lancia) throw e; r = { done: true }; }
        if (!r.done) break;
        a.stack.pop(); a.route = null; a.tok = null;
        const att = !a.stack.length || b.riavvia ? (a.tipo === 'detenuto' ? this.attesaDetenuto(a) : a.tipo === 'agente' ? this.attesaAgente(a) : null) : null;
        if (att) { this.installa(a, att); break; }
        if (!a.stack.length) break;
      }
    }
    this.agenti = this.agenti.filter(a => !a.via || this.t - (a.viaT || (a.viaT = this.t)) < 1);
    this.tickBasket(); this.tickVisite();
    // pulizia degli eventi vecchi
    if (this.eventi.length && this.t - this.eventi[0].t > 6) this.eventi = this.eventi.filter(e => this.t - e.t <= 6);
    if (this.indagini.length > 20) this.indagini = this.indagini.filter(i => !i.finita);
    const asciutto = R.reazioni.pavimentoBagnato;
    if (this.bagnato.length && this.t - this.bagnato[0].t > asciutto) this.bagnato = this.bagnato.filter(b => this.t - b.t <= asciutto);
  };
  P.avanza = function (sec, dt = 0.1) { const n = Math.round(sec / dt); for (let k = 0; k < n; k++) this.passo(dt); };

  /* ---------- per l'interfaccia ---------- */
  P.categoria = function (a) {
    const top = a.stack[a.stack.length - 1], base = a.stack[0];
    if (!top) return 'altro';
    if (a.tipo === 'visitatore') return 'visitatore';
    if (a.tipo === 'agente') {
      if (top.nome === 'indagine') return 'indagine';
      if (top.prio === 4) return 'visita';
      if (base.chiave.startsWith('pausa')) return 'pausa';
      return base.compito && base.compito.tipo === 'ronda' && base.compito.reagisce ? 'pattuglia' : 'posto';
    }
    if (top.prio === 4) return 'visita';
    const k = base.chiave;
    if (k.startsWith('lavoro')) return 'lavoro';
    if (k.startsWith('pasto')) return base.fatto ? 'libero' : 'pasto';
    if (k === 'aria') return 'aria';
    if (k === 'notte' || k.startsWith('conta')) return 'cella';
    return 'libero';
  };
  P.descrivi = function (a) {
    return {
      nome: a.nome, ruolo: a.ruolo, tipo: a.tipo, cella: a.cella ? a.cella.id : null, turno: a.turno, gusto: a.dati.gusto,
      dove: a.transito ? 'sulla ' + a.transito.leg.link.nome : this.nomeLuogo(a.piano, a.x, a.y), piano: a.piano,
      pila: a.stack.map(b => ({ nome: b.etichetta || b.nome, prio: b.prio, ferma: !!b.stop })), ora: a.desc, attivita: a.attivita, ramo: a.ramo,
    };
  };

  return { Mondo, costruisciGriglie, cammino, hhmm, fmt, CELLA, GW, GH };
});
