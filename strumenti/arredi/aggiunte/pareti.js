// Muri e pavimenti di corridoi, nodi, disimpegni, scale, atrio e sale comuni (decori Q1–Q4, ARCHITETTURA.md
// «Decori dei muri e oggetti che cambiano con l'ora»): termosifoni, idranti, lampade d'emergenza, prese e interruttori,
// manifesti, bacheche, piani d'evacuazione, tacche e scritte, macchie e crepe del sotterraneo, linee colorate a terra,
// targhe delle stanze accanto alle porte; gli orologi degli spazi comuni e la lavagna del menù della mensa. Dentro le
// altre stanze solo orologio (sopra i 2,1 m), lampada d'emergenza sopra la porta, termosifoni sotto le finestre e
// interruttore accanto alla porta; niente nelle celle e in officina.
//
// Le posizioni non sono scritte a mano: per ogni stanza si prendono le facce dei muri che guardano dentro (dai muri di
// piante.json) e ogni oggetto si mette dove la faccia è libera (libero()): lontano da porte (con l'anta aperta),
// finestre e inferriate, telecamere, dagli altri arredi (estintori, cartelli, lettori di badge, cestini, mobili) e da
// quello che ci sta davanti. Tutti a muro sono «collisione: nessuna»; il gioco li fonde in poche mesh per piano
// (src/arredi/decori.gd). Le misure sono quelle vere (l'«alza» la scala il gioco con Mondo.SCALA_ALTEZZE).
'use strict';

module.exports = (S) => {
  const { PIANTE, MODELLI, arredi, impronta, metti } = S;
  const K = 0.8446;                         // Mondo.SCALA_ALTEZZE: serve solo per i limiti dati in metri di gioco
  const ALTO_PORTA = 2.18;                  // cima dei vani delle porte (vera)
  const ETICHETTA = 'decoro';               // tutti gli arredi di questo file (src/arredi/decori.gd li fonde)

  // ---------------------------------------------------------------- dove
  const CORRIDOI = ['corr_b', 'corr_c', 'corr_d', 'corr_d_est', 'nodo_ovest', 'nodo_est', 'corr_serv', 'corr_c1', 'corr_d1',
    'nodo_ovest_p1', 'bussola', 'disimpegno_s', 'disimpegno_o', 'disimpegno_e', 'disimpegno_p1o', 'disimpegno_p1', 'pian_s4', 'atrio'];
  const SALE = ['sala_comune', 'sala_comune_p1', 'ballatoi'];
  const MIEI = new Set([...CORRIDOI, ...SALE]);
  // dove passano i detenuti (manifesti, tacche, scritte) e dove passano solo agenti e visitatori
  const DETENUTI = new Set(['sala_comune', 'sala_comune_p1', 'ballatoi', 'nodo_ovest', 'nodo_est', 'corr_b', 'corr_c', 'corr_d',
    'disimpegno_o', 'disimpegno_e', 'nodo_ovest_p1', 'disimpegno_p1o', 'corr_serv', 'disimpegno_s']);
  const NIENTE = new Set(['officina']);     // e le celle
  const cella = id => /^C\d+$/.test(id || '');
  // stanze degli altri dove vanno solo orologio, lampada sopra la porta, termosifoni sotto le finestre, interruttore
  const ALTRE_CON_OROLOGIO = { pt: ['mensa', 'biblioteca', 'infermeria', 'box'], s: ['lavanderia'], p1: ['uffici'] };
  const TARGHE = {
    sala_comune: 'SalaComune', sala_comune_p1: 'SalaComune', docce: 'Docce', biancheria: 'Biancheria', biancheria_p1: 'Biancheria',
    pulizie: 'Pulizie', box: 'BoxAgenti', posta: 'Posta', spaccio: 'Spaccio', mensa: 'Mensa', cucina: 'Cucina', dispensa: 'Dispensa',
    officina: 'Officina', quadro: 'QuadroElettrico', visite: 'SalaVisite', perquisizione: 'Perquisizione',
    controllo: 'ControlloVisitatori', portineria: 'Portineria', matricola: 'Matricola', biblioteca: 'Biblioteca',
    infermeria: 'Infermeria', degenza: 'Degenza', cortile: 'Cortile', lavanderia: 'Lavanderia', deposito: 'Deposito',
    deposito_p1: 'Deposito', centrale: 'CentraleTermica', contatori: 'Contatori', pompe: 'LocalePompe',
    generatore: 'GruppoElettrogeno', isolamento: 'Isolamento', s1: 'ScalaS1', s2: 'ScalaS2', s3: 'ScalaS3', s4: 'ScalaS4',
    mc: 'Montacarichi', comandante: 'Comandante', direttore: 'Direttore', segreteria: 'Segreteria', archivio: 'Archivio',
    armeria: 'Armeria', spogliatoio: 'Spogliatoio', ristoro: 'SalaRistoro', uffici: 'Uffici', sala_controllo: 'SalaControllo',
    tvcc: 'SalaTvcc', bagni_p1: 'Bagni',
  };
  // la strada dei carrelli spinti della via 1 (sotterraneo, dallo scivolo alla botola): niente che sporga
  const CARRELLI = [{ piano: 's', r: [10.6, 3.8, 13.0, 34.0] }, { piano: 's', r: [5.0, 5.6, 10.6, 12.0] }];

  // ---------------------------------------------------------------- geometria della pianta
  const rettOp = o => o.ax === 'h' ? [o.a, o.c - o.t / 2, o.b - o.a, o.t] : [o.c - o.t / 2, o.a, o.t, o.b - o.a];
  const dentroR = (r, x, y) => x > r[0] + 1e-6 && x < r[0] + r[2] - 1e-6 && y > r[1] + 1e-6 && y < r[1] + r[3] - 1e-6;
  const incrocia = (a, b) => a[0] < b[0] + b[2] && b[0] < a[0] + a[2] && a[1] < b[1] + b[3] && b[1] < a[1] + a[3];
  const stanzaIn = (piano, x, y) => {
    let best = null, area = Infinity;
    for (const s of PIANTE.piani[piano].stanze) {
      const r = s.r;
      if (x >= r[0] && x < r[2] && y >= r[1] && y < r[3]) {
        const a = (r[2] - r[0]) * (r[3] - r[1]);
        if (a < area) { area = a; best = s.id; }
      }
    }
    return best;
  };
  const PORTE = new Set(['d', 'bd', 'g', 'o', 'r']);
  const FINESTRE = new Set(['w', 'gl']);

  // Facce dei muri: tratti di muro che guardano dentro una stanza. { piano, ax ('h': il muro corre lungo x), c (piano
  // della faccia), n (+1/-1: verso dove guarda, +y/+x), a, b (estensione), stanza, verso ('n','s','e','o' come aMuro) }
  const FACCE = {};
  for (const [piano, q] of Object.entries(PIANTE.piani)) {
    if (piano === 't') continue;
    const pieni = [...q.muri, ...q.aperture.map(rettOp)];
    const out = [];
    for (const [wx, wy, ww, wh] of q.muri) {
      const lati = [
        { ax: 'h', c: wy, n: -1, a: wx, b: wx + ww }, { ax: 'h', c: wy + wh, n: 1, a: wx, b: wx + ww },
        { ax: 'v', c: wx, n: -1, a: wy, b: wy + wh }, { ax: 'v', c: wx + ww, n: 1, a: wy, b: wy + wh },
      ];
      for (const l of lati) {
        let corsa = null;
        const chiudi = () => { if (corsa && corsa.b - corsa.a > 0.3) out.push(corsa); corsa = null; };
        for (let s = l.a; s < l.b - 1e-6; s += 0.05) {
          const m = Math.min(s + 0.025, l.b);
          const px = l.ax === 'h' ? m : l.c + l.n * 0.03, py = l.ax === 'h' ? l.c + l.n * 0.03 : m;
          const libero = !pieni.some(r => dentroR(r, px, py));
          const st = libero ? stanzaIn(piano, px, py) : null;
          if (!st || (corsa && corsa.stanza !== st)) chiudi();
          if (!st) continue;
          if (!corsa) corsa = { piano, ax: l.ax, c: l.c, n: l.n, a: s, b: Math.min(s + 0.05, l.b), stanza: st };
          else corsa.b = Math.min(s + 0.05, l.b);
        }
        chiudi();
      }
    }
    for (const f of out) f.verso = f.ax === 'h' ? (f.n > 0 ? 'n' : 's') : (f.n > 0 ? 'o' : 'e');
    FACCE[piano] = out;
  }
  const VERSO_DIR = { n: 90, s: 270, o: 0, e: 180 };

  // punto della faccia a distanza s lungo il muro e d davanti
  const sulla = (f, s, d = 0) => f.ax === 'h' ? [s, f.c + f.n * d] : [f.c + f.n * d, s];
  // rettangolo [x, y, w, h] di pianta fra s0..s1 lungo il muro e d0..d1 davanti
  const fascia = (f, s0, s1, d0, d1) => {
    const p0 = f.c + f.n * d0, p1 = f.c + f.n * d1;
    const lo = Math.min(p0, p1), hi = Math.max(p0, p1);
    return f.ax === 'h' ? [s0, lo, s1 - s0, hi - lo] : [lo, s0, hi - lo, s1 - s0];
  };

  // ---------------------------------------------------------------- ostacoli
  // gli arredi messi finora (e quelli di questo file man mano): rettangolo di pianta e quote vere
  const ostacoli = { s: [], pt: [], p1: [] };
  const ostacolo = v => {
    if (!ostacoli[v.piano] || !MODELLI[v.modello]) return;
    const f = impronta(v.modello, v.nodo, v.dir, v.scala || [1, 1, 1]);
    ostacoli[v.piano].push({ id: v.id, r: [v.x + f.x0, v.y + f.y0, f.x1 - f.x0, f.y1 - f.y0], z0: v.alza + f.h0, z1: v.alza + f.h1 });
  };
  for (const v of arredi) ostacolo(v);
  // le lampade d'emergenza che mette src/edificio/soffitti.gd sopra le porte delle vie di fuga (dal lato da cui ci si
  // arriva) e le bocchette dell'aria non sono arredi: ai lati delle porte ci si tiene lontani (vedi libero()), e sopra i
  // 2,1 m vanno solo orologi e lampade (le bocchette stanno più in alto, a 47 cm dal soffitto).

  const finestraTipo = (piano, o) => {
    if (o.f === 'inferriata') return { davanzale: o.alta ? 2.0 : 0.75 };
    if (o.k === 'gl') return { davanzale: 0.0 };
    if (piano === 's') return { davanzale: 1.0 };
    const n = o.ax === 'h' ? [0, 1] : [1, 0];
    const lati = [-1, 1].map(k => stanzaIn(piano, (o.ax === 'h' ? (o.a + o.b) / 2 : o.c) + k * n[0] * (o.t / 2 + 0.3),
      (o.ax === 'h' ? o.c : (o.a + o.b) / 2) + k * n[1] * (o.t / 2 + 0.3)));
    if (lati.some(cella)) return { davanzale: 1.2 };
    if (lati.includes('mensa')) return { davanzale: 2.1 };
    return { davanzale: 0.9 };
  };

  // La faccia è libera per un oggetto largo w (centrato in s), da z0 a z1 (quote vere da terra), che sporge d?
  // o: { porta: margine dalle porte, davanti: quanto davanti deve restare libero (sopra z0), finestra: true se può stare
  // sotto una finestra il cui davanzale è sopra z1 + 0.08, telecamera, ignora: id da non contare }
  function libero(f, s, w, z0, z1, d, o = {}) {
    const q = PIANTE.piani[f.piano];
    const s0 = s - w / 2, s1 = s + w / 2;
    if (s0 < f.a + (o.angolo ?? 0.12) || s1 > f.b - (o.angolo ?? 0.12)) return false;
    const corpo = fascia(f, s0 - 0.03, s1 + 0.03, 0, d + 0.03);
    for (const ap of q.aperture) {
      const r = rettOp(ap);
      if (PORTE.has(ap.k)) {
        const anta = ap.h ? ap.b - ap.a : 0.3;
        const m = o.porta ?? 0.2;
        const z = ap.ax === 'h' ? [r[0] - m, r[1] - anta, r[2] + 2 * m, r[3] + 2 * anta] : [r[0] - anta, r[1] - m, r[2] + 2 * anta, r[3] + 2 * m];
        if (incrocia(corpo, z)) return false;
      } else if (FINESTRE.has(ap.k)) {
        const sotto = o.finestra && finestraTipo(f.piano, ap).davanzale >= z1 + 0.08;
        if (sotto) continue;
        const m = 0.1;
        const z = ap.ax === 'h' ? [r[0] - m, r[1] - 0.3, r[2] + 2 * m, r[3] + 0.6] : [r[0] - 0.3, r[1] - m, r[2] + 0.6, r[3] + 2 * m];
        if (incrocia(corpo, z)) return false;
      }
    }
    const fronte = fascia(f, s0, s1, 0, o.davanti ?? 0.6);
    for (const b of ostacoli[f.piano]) {
      if (o.ignora && o.ignora.includes(b.id)) continue;
      if (incrocia(corpo, b.r) && b.z0 < z1 + 0.05 && b.z1 > z0 - 0.05) return false;
      if (incrocia(fronte, b.r) && b.z1 > z0 + 0.1 && b.z0 < z1) return false;
    }
    const [cx, cy] = sulla(f, s);
    for (const t of q.telecamere || []) if (Math.hypot(t[0] - cx, t[1] - cy) < (o.telecamera ?? 1.0)) return false;
    if (d > 0.03 && z0 < 1.4 && CARRELLI.some(c => c.piano === f.piano && incrocia(fascia(f, s0, s1, 0, d + 0.5), [c.r[0], c.r[1], c.r[2] - c.r[0], c.r[3] - c.r[1]]))) return false;
    return true;
  }

  // ---------------------------------------------------------------- mettere
  // un numero da 0 a 1 fisso per una posizione (per variare senza caso)
  const hash = (...v) => { let h = 2166136261; for (const c of v.join('|')) h = Math.imul(h ^ c.charCodeAt(0), 16777619); return ((h >>> 0) % 1000) / 1000; };
  const conta = {};
  const misura = (modello, nodo) => {
    const r = MODELLI[modello][nodo];
    return { w: r.max[0] - r.min[0], z0: r.min[1], z1: r.max[1], d: r.max[2], cx: (r.min[0] + r.max[0]) / 2 };
  };
  function appendi(base, modello, nodo, f, s, alza, extra = []) {
    const n = (conta[base] = (conta[base] || 0) + 1);
    const [x, y] = sulla(f, s);
    const v = metti(`${base}_${f.piano}_${n}`, modello, nodo, f.piano, x, y, VERSO_DIR[f.verso],
      { collisione: 'nessuna', alza, etichette: [ETICHETTA, ...extra], stanza: f.stanza });
    ostacolo(v);
    return v;
  }
  // prova a mettere l'oggetto in s (o vicino, entro `cerca` m, a passi di 5 cm); restituisce la voce o null
  function prova(base, modello, nodo, f, s, alza, o = {}, extra = []) {
    const m = misura(modello, nodo);
    const cerca = o.cerca ?? 0.6;
    for (let k = 0; k <= cerca / 0.05; k++) {
      for (const seg of k ? [1, -1] : [1]) {
        const ss = s + seg * k * 0.05;
        if (libero(f, ss + m.cx, m.w, alza + m.z0, alza + m.z1, m.d, o)) return appendi(base, modello, nodo, f, ss, alza, extra);
      }
    }
    return null;
  }
  // lungo tutte le facce delle stanze date, uno ogni `passo` m (il primo a metà del primo passo)
  // (le facce corte, fra due porte, ne prendono uno con la probabilità lunghezza / passo, sempre la stessa)
  function lungo(stanze, piani, fn, passo, seme = 0.5) {
    for (const piano of piani) {
      for (const f of FACCE[piano]) {
        if (!stanze.has(f.stanza)) continue;
        const L = f.b - f.a, n = Math.floor(L / passo + hash('lungo', seme, f.piano, f.c, f.a));
        for (let k = 0; k < n; k++) fn(f, f.a + L * (k + 0.5) / n);
      }
    }
  }
  const facceDi = (piano, st) => FACCE[piano].filter(f => f.stanza === st);

  // le porte di un piano con le stanze ai due lati: { o, i, n: normale (lungo +y o +x), lati: [meno, più], cerniera }
  const porteDi = piano => PIANTE.piani[piano].aperture.map((o, i) => ({ o, i })).filter(({ o }) => PORTE.has(o.k) && o.k !== 'r').map(({ o, i }) => {
    const c = (o.a + o.b) / 2, d = o.t / 2 + 0.45;
    const meno = o.ax === 'h' ? stanzaIn(piano, c, o.c - d) : stanzaIn(piano, o.c - d, c);
    const piu = o.ax === 'h' ? stanzaIn(piano, c, o.c + d) : stanzaIn(piano, o.c + d, c);
    return { o, i, lati: [meno, piu] };
  });
  // la faccia del muro accanto alla porta, dalla parte della stanza st (lato -1 o +1 della porta)
  const facciaAccanto = (piano, p, lato, st) => {
    const o = p.o, c = o.c + lato * o.t / 2;
    const ax = o.ax;
    return FACCE[piano].filter(f => f.stanza === st && f.ax === ax && Math.abs(f.c - c) < 0.02 && f.n === lato &&
      (Math.abs(f.b - o.a) < 0.06 || Math.abs(f.a - o.b) < 0.06 || (f.a < o.a && f.b > o.b)));
  };

  // ================================================================ targhe accanto alle porte
  // dalla parte del corridoio (o della sala), sul lato della maniglia se c'è posto, a 1,55 m; altrimenti dall'altro lato
  for (const piano of ['s', 'pt', 'p1']) {
    for (const p of porteDi(piano)) {
      const [meno, piu] = p.lati;
      for (const [lato, mio, altra] of [[-1, meno, piu], [1, piu, meno]]) {
        if (!MIEI.has(mio) || !altra || MIEI.has(altra) || cella(altra) || !TARGHE[altra]) continue;
        if (piano === 'p1' && altra === 'sala_comune_p1') continue;
        const nodo = 'Q4_Targa' + TARGHE[altra];
        const m = misura('Q4-targhe', nodo);
        const lati = p.o.h === 'e' ? ['a', 'b'] : ['b', 'a'];   // prima il lato della maniglia (opposto alla cerniera)
        let fatto = false;
        for (const lt of lati) {
          for (const f of facciaAccanto(piano, p, lato, mio)) {
            const s = lt === 'b' ? p.o.b + 0.12 + m.w / 2 : p.o.a - 0.12 - m.w / 2;
            if (s - m.w / 2 < f.a || s + m.w / 2 > f.b) continue;
            if (prova('targa', 'Q4-targhe', nodo, f, s, 1.55, { porta: 0.0, cerca: 0.25, angolo: 0.02, davanti: 0.5 }, ['targa', altra])) { fatto = true; break; }
          }
          if (fatto) break;
        }
      }
    }
  }

  // ================================================================ orologi
  // uno per spazio comune, sopra i 2,1 m di gioco (il bordo di sotto a 2,1 / K veri), sulla faccia più lunga e libera
  const ALZA_OROLOGIO = 2.1 / K + 0.17;
  function orologio(piano, st, preferenza) {
    const fs = facceDi(piano, st).sort((a, b) => (b.b - b.a) - (a.b - a.a));
    const ordinate = preferenza ? fs.sort(preferenza) : fs;
    for (const f of ordinate) {
      const mezzo = (f.a + f.b) / 2;
      if (prova('orologio', 'Q2-orologio', 'Q2_Orologio', f, mezzo, ALZA_OROLOGIO, { porta: 0.6, cerca: (f.b - f.a) / 2, davanti: 1.0 }, ['orologio', 'tempo'])) return;
    }
    console.log(`(pareti) nessun posto per l'orologio in ${piano}:${st}`);
  }
  const corte = (a, b) => (a.b - a.a) - (b.b - b.a);     // prima le facce corte: in fondo ai corridoi
  for (const st of ['sala_comune', 'mensa', 'biblioteca', 'infermeria', 'box']) orologio('pt', st);
  for (const st of ['corr_b', 'corr_c', 'corr_d']) orologio('pt', st, corte);
  orologio('s', 'lavanderia');
  orologio('s', 'corr_serv', corte);
  for (const st of ['sala_comune_p1', 'uffici']) orologio('p1', st);
  for (const st of ['corr_c1', 'corr_d1']) orologio('p1', st, corte);

  // ================================================================ lavagna del menù (mensa)
  // sul muro ovest, sotto le finestre alte, accanto al banco della distribuzione: la vede chi fa la fila
  {
    const fs = facceDi('pt', 'mensa').filter(f => f.ax === 'v' && f.n > 0);
    let v = null;
    for (const f of fs) {
      v = v || prova('lavagna', 'Q3-lavagna-cartello', 'Q3_LavagnaMenu', f, 19.4, 1.55, { porta: 0.4, cerca: 3.0, finestra: true, davanti: 1.0 }, ['lavagna_menu', 'tempo']);
    }
    if (!v) console.log('(pareti) nessun posto per la lavagna del menù in mensa');
  }

  // ================================================================ termosifoni
  // sotto le finestre (davanzale abbastanza alto) nelle stanze dove si può, e lungo i muri lunghi di corridoi e sale
  const SENZA_TERMOSIFONI = new Set(['officina', 'cortile', 'tetto_basso', 'mc', 'ballatoi']);
  for (const piano of ['s', 'pt', 'p1']) {
    const q = PIANTE.piani[piano];
    for (const ap of q.aperture) {
      if (ap.k !== 'w' || ap.f) continue;
      const dav = finestraTipo(piano, ap).davanzale;
      if (dav < 0.85) continue;
      const largo = ap.b - ap.a;
      const nodo = largo >= 1.6 ? 'Q1_TermosifoneLungo' : largo >= 0.9 ? 'Q1_Termosifone' : null;
      if (!nodo) continue;
      for (const lato of [-1, 1]) {
        const c = ap.c + lato * ap.t / 2;
        const mezzo = (ap.a + ap.b) / 2;
        const px = ap.ax === 'h' ? mezzo : c + lato * 0.05, py = ap.ax === 'h' ? c + lato * 0.05 : mezzo;
        const st = stanzaIn(piano, px, py);
        if (!st || cella(st) || SENZA_TERMOSIFONI.has(st)) continue;
        // la faccia «finta» della finestra: stessa geometria di una faccia di muro
        const f = { piano, ax: ap.ax, c, n: lato, a: ap.a - 0.6, b: ap.b + 0.6, stanza: st };
        f.verso = f.ax === 'h' ? (f.n > 0 ? 'n' : 's') : (f.n > 0 ? 'o' : 'e');
        prova('termosifone', 'Q1-pareti', nodo, f, mezzo, 0.0, { porta: 0.45, cerca: 0.1, finestra: true, davanti: 0.4, angolo: 0 }, ['termosifone']);
      }
    }
  }
  // nei corridoi lunghi e nelle sale, dove non ci sono finestre: uno ogni 9 m circa
  lungo(new Set(['corr_c', 'corr_d', 'corr_c1', 'corr_d1', 'sala_comune', 'sala_comune_p1', 'atrio', 'nodo_ovest', 'nodo_est']), ['pt', 'p1'],
    (f, s) => prova('termosifone', 'Q1-pareti', 'Q1_Termosifone', f, s, 0.0, { porta: 0.5, cerca: 1.5, davanti: 0.45 }, ['termosifone']), 9.0, 0.5);

  // ================================================================ idranti a cassetta
  // uno per corridoio lungo, a metà circa (il bordo di sotto a 0,95 m)
  for (const [piano, st] of [['pt', 'corr_b'], ['pt', 'corr_c'], ['pt', 'corr_d'], ['s', 'pian_s4'], ['p1', 'corr_c1'], ['p1', 'corr_d1'], ['pt', 'atrio']]) {
    const fs = facceDi(piano, st).sort((a, b) => (b.b - b.a) - (a.b - a.a));
    let v = null;
    for (const f of fs) {
      if (v) break;
      v = prova('idrante', 'Q1-pareti', 'Q1_Idrante', f, (f.a + f.b) / 2, 0.95, { porta: 0.4, cerca: (f.b - f.a) / 2, davanti: 0.8 }, ['idrante']);
    }
    if (!v) console.log(`(pareti) nessun posto per l'idrante in ${piano}:${st}`);
  }

  // ================================================================ lampade d'emergenza
  // sopra le porte delle stanze, dalla parte di dentro (quelle delle vie di fuga, dalla parte da cui ci si arriva, le
  // mette già soffitti.gd), e lungo i corridoi ogni 10 m circa
  const ALZA_LAMPADA = (ALTO_PORTA * K + 0.22) / K;        // come soffitti.gd: 22 cm di gioco sopra la cima del vano
  const SCALE = new Set(['s1', 's2', 's3', 's4']);
  for (const piano of ['s', 'pt', 'p1']) {
    for (const p of porteDi(piano)) {
      const [meno, piu] = p.lati;
      for (const [lato, st, altra] of [[-1, meno, piu], [1, piu, meno]]) {
        if (!st || cella(st) || NIENTE.has(st) || SCALE.has(st) || st === 'cortile' || st === 'tetto_basso' || MIEI.has(st)) continue;
        if (SCALE.has(altra) || !altra || altra === 'cortile') continue;   // vie di fuga: le lampade sono di soffitti.gd
        if (!MIEI.has(altra) || p.o.k === 'bd' || p.o.k === 'o') continue;  // solo sulla porta che esce nel corridoio
        if (p.o.k === 'g') continue;          // i cancelli a grata hanno il telaio più alto della lampada
        if (['pt:17', 'pt:95', 's:7'].includes(`${piano}:${p.i}`)) continue;
        const r = PIANTE.piani[piano].stanze.find(x => x.id === st).r;
        if ((r[2] - r[0]) * (r[3] - r[1]) < 8) continue;
        const f = { piano, ax: p.o.ax, c: p.o.c + lato * p.o.t / 2, n: lato, a: p.o.a - 0.5, b: p.o.b + 0.5, stanza: st };
        f.verso = f.ax === 'h' ? (f.n > 0 ? 'n' : 's') : (f.n > 0 ? 'o' : 'e');
        // sopra il vano il muro c'è (l'architrave): qui si controllano solo gli arredi e le telecamere
        const m = misura('I3-luci-sirena', 'I3_LampadaEmergenza');
        const s = (p.o.a + p.o.b) / 2;
        const ok = !ostacoli[piano].some(b => incrocia(fascia(f, s - m.w / 2 - 0.05, s + m.w / 2 + 0.05, 0, 0.3), b.r) && b.z1 > ALZA_LAMPADA - 0.2);
        if (ok) appendi('lampada', 'I3-luci-sirena', 'I3_LampadaEmergenza', f, s, ALZA_LAMPADA, ['lampada_emergenza']);
      }
    }
  }
  lungo(new Set(['corr_b', 'corr_c', 'corr_d', 'corr_serv', 'corr_c1', 'corr_d1', 'sala_comune']), ['s', 'pt', 'p1'],
    (f, s) => { if (f.b - f.a > 6) prova('lampada', 'I3-luci-sirena', 'I3_LampadaEmergenza', f, s, ALZA_LAMPADA + 0.1, { porta: 0.5, cerca: 1.0, davanti: 0.3, telecamera: 1.5 }, ['lampada_emergenza']); }, 11.0, 0.5);

  // ================================================================ prese e interruttori
  // l'interruttore accanto alla porta, dalla parte della maniglia, a 1,10 m, dentro le stanze (non celle né officina) e
  // nei corridoi accanto alle porte che li chiudono (16 cm dal vano, 19 dalle porte blindate, che hanno il telaio più
  // largo: test/arredi/prova_sovrapposizioni); le prese a 30 cm lungo corridoi e sale, una ogni 7 m circa
  for (const piano of ['s', 'pt', 'p1']) {
    for (const p of porteDi(piano)) {
      if (p.o.k === 'o' || p.o.k === 'g' || p.o.k === 'bd' || p.lati[0] === p.lati[1]) continue;
      const [meno, piu] = p.lati;
      for (const [lato, st] of [[-1, meno], [1, piu]]) {
        if (!st || cella(st) || NIENTE.has(st) || st === 'cortile' || st === 'tetto_basso' || SCALE.has(st)) continue;
        const altra = lato < 0 ? piu : meno;
        if (MIEI.has(st) && !SCALE.has(altra)) continue;
        const m = misura('Q1-pareti', 'Q1_Interruttore');
        const lt = p.o.h === 'e' ? 'a' : 'b';
        const g = p.o.sec ? 0.19 : 0.16;
        // dalla parte della maniglia; se lì il muro finisce prima (porta in un angolo), dall'altra, ma solo se l'anta
        // non si apre da questa parte (non dietro la porta aperta: o.s è il verso d'apertura, come in muri.gd)
        let messo = null;
        const lati_porta = (p.o.s ?? 1) === lato ? [lt] : [lt, lt === 'a' ? 'b' : 'a'];
        for (const lv of lati_porta) {
          for (const f of facciaAccanto(piano, p, lato, st)) {
            const s = lv === 'b' ? p.o.b + g + m.w / 2 : p.o.a - g - m.w / 2;
            if (s - m.w / 2 < f.a || s + m.w / 2 > f.b) continue;
            messo = prova('interruttore', 'Q1-pareti', 'Q1_Interruttore', f, s, 1.1, { porta: 0.0, cerca: 0.15, angolo: 0.02, davanti: 0.3 }, ['interruttore']);
            if (messo) break;
          }
          if (messo) break;
        }
      }
    }
  }
  lungo(new Set([...CORRIDOI, ...SALE]), ['s', 'pt', 'p1'],
    (f, s) => prova('presa', 'Q1-pareti', 'Q1_Presa', f, s, 0.3, { porta: 0.3, cerca: 1.0, davanti: 0.3 }, ['presa']), 7.0, 0.35);

  // ================================================================ piani d'evacuazione e bacheche
  // il piano d'evacuazione accanto alle porte delle scale, dalla parte del corridoio (entro 3 m), e nell'atrio
  for (const piano of ['s', 'pt', 'p1']) {
    for (const p of porteDi(piano)) {
      const [meno, piu] = p.lati;
      for (const [lato, st, altra] of [[-1, meno, piu], [1, piu, meno]]) {
        if (!SCALE.has(altra) || !MIEI.has(st)) continue;
        for (const f of facceDi(piano, st)) {
          const s = (p.o.a + p.o.b) / 2;
          const vicino = f.ax === p.o.ax ? s : (f.a + f.b) / 2;
          const [fx, fy] = sulla(f, Math.max(f.a, Math.min(f.b, vicino)));
          const [px, py] = p.o.ax === 'h' ? [s, p.o.c] : [p.o.c, s];
          if (Math.hypot(fx - px, fy - py) > 3) continue;
          if (prova('evacuazione', 'Q1-pareti', 'Q1_PianoEvacuazione', f, Math.max(f.a + 0.4, Math.min(f.b - 0.4, vicino + 0.8)), 1.55, { porta: 0.3, cerca: 1.5 }, ['piano_evacuazione'])) break;
        }
      }
    }
  }
  const unoIn = (piano, st, modello, nodo, alza, o = {}, extra = []) => {
    const fs = facceDi(piano, st).sort((a, b) => (b.b - b.a) - (a.b - a.a));
    for (const f of fs) {
      const v = prova(o.base || nodo.toLowerCase(), modello, nodo, f, (f.a + f.b) / 2 + (o.sposta || 0), alza, { porta: 0.4, cerca: (f.b - f.a) / 2, ...o }, extra);
      if (v) return v;
    }
    console.log(`(pareti) nessun posto per ${nodo} in ${piano}:${st}`);
    return null;
  };
  unoIn('pt', 'atrio', 'Q1-pareti', 'Q1_PianoEvacuazione', 1.55, { base: 'evacuazione' }, ['piano_evacuazione']);
  unoIn('pt', 'atrio', 'Q1-pareti', 'Q1_BachecaVetri', 1.5, { base: 'bacheca' }, ['bacheca']);
  unoIn('pt', 'corr_d', 'Q1-pareti', 'Q1_BachecaVetri', 1.5, { base: 'bacheca', sposta: 4 }, ['bacheca']);
  unoIn('pt', 'sala_comune', 'Q1-pareti', 'Q1_BachecaVetri', 1.5, { base: 'bacheca' }, ['bacheca']);
  // (nei corridoi C1 e D1 non c'è un tratto di muro abbastanza lungo fra le porte degli uffici)
  unoIn('p1', 'disimpegno_p1', 'Q1-pareti', 'Q1_LavagnaAvvisi', 1.5, { base: 'avvisi' }, ['bacheca']);
  unoIn('pt', 'nodo_est', 'Q1-pareti', 'Q1_LavagnaAvvisi', 1.5, { base: 'avvisi' }, ['bacheca']);

  // ================================================================ manifesti
  // dove passano i detenuti, a 1,5 m, uno ogni 4 m circa, a rotazione fra i sei
  const MANIFESTI = ['Q1_ManifestoCalcio', 'Q1_ManifestoColloqui', 'Q1_ManifestoMani', 'Q1_ManifestoCorsi', 'Q1_ManifestoBiblioteca', 'Q1_ManifestoSilenzio'];
  let im = 0;
  lungo(new Set([...DETENUTI].filter(s => s !== 'corr_serv' && s !== 'disimpegno_s')), ['pt', 'p1'], (f, s) => {
    const nodo = MANIFESTI[im % MANIFESTI.length];
    const alza = 1.45 + hash(f.piano, f.c, s) * 0.15;
    if (prova('manifesto', 'Q1-pareti', nodo, f, s, alza, { porta: 0.35, cerca: 1.0 }, ['manifesto'])) im++;
  }, 4.5, 0.6);

  // ================================================================ tacche e scritte
  // pochi segni a matita o graffiati dove si aspetta: nelle sale comuni, nei nodi, nei disimpegni e nel sotterraneo
  const SEGNI = ['Q1_Tacche', 'Q1_ScrittaGiorni', 'Q1_ScrittaIniziali', 'Q1_ScrittaMancaPoco'];
  let is = 0;
  lungo(new Set(['sala_comune', 'sala_comune_p1', 'nodo_ovest', 'nodo_est', 'disimpegno_o', 'disimpegno_e', 'corr_serv', 'disimpegno_s', 'nodo_ovest_p1', 'ballatoi']), ['s', 'pt', 'p1'], (f, s) => {
    if (hash('segno', f.piano, f.c, s) < 0.6) return;
    const nodo = SEGNI[is % SEGNI.length];
    const alza = 0.95 + hash('alza', f.piano, f.c, s) * 0.45;
    if (prova('segno', 'Q1-pareti', nodo, f, s, alza, { porta: 0.3, cerca: 0.8 }, ['scritta'])) is++;
  }, 6.0, 0.3);

  // ================================================================ sotterraneo: macchie d'umidità e crepe
  let ic = 0;
  lungo(new Set(['corr_serv', 'disimpegno_s', 'pian_s4']), ['s'], (f, s) => {
    const h = hash('umido', f.c, s);
    if (h < 0.3) return;
    const nodo = h < 0.65 ? 'Q1_Macchia1' : 'Q1_Macchia2';
    prova('macchia', 'Q1-pareti', nodo, f, s, 0.0, { porta: 0.3, cerca: 0.8, davanti: 0.2 }, ['umidita']);
  }, 3.2, 0.4);
  lungo(new Set(['corr_serv', 'disimpegno_s', 'pian_s4']), ['s'], (f, s) => {
    if (hash('crepa', f.c, s) < 0.4) return;
    const nodo = ic++ % 2 ? 'Q1_Crepa2' : 'Q1_Crepa1';
    prova('crepa', 'Q1-pareti', nodo, f, s, 1.35 + hash('zc', f.c, s) * 0.6, { porta: 0.3, cerca: 0.8, davanti: 0.2 }, ['crepa']);
  }, 4.0, 0.7);

  // ================================================================ linee colorate a terra
  // dal punto dove arrivano i detenuti (i nodi delle sezioni, il fondo della scala S1 nel sotterraneo) fino alla porta
  // del reparto, con la freccia: gialla la mensa, verde infermeria e biblioteca, blu il lavoro, rossa le visite. Corrono
  // a 0,5–0,9 m dal muro (lontane dalle ombre di contatto a filo dei muri), a terra nei corridoi senza finitura.
  const LINEE = [
    { colore: 'Gialla', piano: 'pt', punti: [[11.3, 5.0], [11.3, 15.9], [10.9, 15.9]] },
    { colore: 'Blu', piano: 'pt', punti: [[11.6, 5.0], [11.6, 35.5], [14.6, 35.5], [14.6, 36.1]] },
    { colore: 'Rossa', piano: 'pt', punti: [[11.9, 5.0], [11.9, 35.2], [27.75, 35.2], [27.75, 36.1]] },
    { colore: 'Verde', piano: 'pt', punti: [[42.6, 5.0], [42.6, 24.95], [43.1, 24.95]] },
    { colore: 'Verde', piano: 'pt', punti: [[42.6, 16.5], [43.1, 16.5]] },
    { colore: 'Blu', piano: 's', punti: [[5.5, 6.8], [11.3, 6.8], [11.3, 17.7], [10.9, 17.7]] },
  ];
  // le stanze con la finitura del pavimento 5 mm sopra la lastra (src/edificio/solai.gd, PIASTRELLE, LINOLEUM, CEMENTO;
  // nel sotterraneo solo l'isolamento): lì la linea sta sopra la finitura
  const FINITURE = new Set(['docce', 'bagni_p1', 'cucina', 'infermeria', 'degenza', 'dispensa', 'pulizie', 'uffici', 'direttore',
    'segreteria', 'archivio', 'comandante', 'sala_controllo', 'sala_controllo_b', 'tvcc', 'ristoro', 'biblioteca', 'matricola', 'posta',
    'spaccio', 'spogliatoio', 'disimpegno_p1', 'sala_comune_p1', 'officina', 'baia', 'pian_s4', 's4', 'mc', 'quadro', 's1', 's2', 's3',
    'tetto_basso', 'armeria', 'deposito_p1']);
  const alzaTerra = (piano, x, y) => {
    const st = stanzaIn(piano, x, y);
    const fin = piano === 's' ? st === 'isolamento' : FINITURE.has(st);
    return fin ? 0.005 / K : 0;
  };
  let il = 0;
  const lineaTerra = (l, x0, y0, x1, y1, dir) => {
    // spezzata dove cambia la quota del pavimento
    const L = Math.hypot(x1 - x0, y1 - y0), n = Math.max(1, Math.ceil(L / 0.05));
    let i0 = 0;
    for (let i = 1; i <= n; i++) {
      const za = alzaTerra(l.piano, x0 + (x1 - x0) * (i0 + 0.5) / n, y0 + (y1 - y0) * (i0 + 0.5) / n);
      const zb = i < n ? alzaTerra(l.piano, x0 + (x1 - x0) * (i + 0.5) / n, y0 + (y1 - y0) * (i + 0.5) / n) : NaN;
      if (zb === za) continue;
      const ax = x0 + (x1 - x0) * i0 / n, ay = y0 + (y1 - y0) * i0 / n, bx = x0 + (x1 - x0) * i / n, by = y0 + (y1 - y0) * i / n;
      const lung = Math.hypot(bx - ax, by - ay);
      il++;
      const v = metti(`linea_${l.piano}_${il}`, 'Q1-pareti', 'Q1_Linea' + l.colore, l.piano, ax, ay, dir,
        { collisione: 'nessuna', alza: za, scala: [S.r3(lung), 1, 1], etichette: [ETICHETTA, 'linea_terra'] });
      ostacolo(v);
      i0 = i;
    }
  };
  for (const l of LINEE) {
    const pts = l.punti;
    for (let i = 0; i < pts.length - 1; i++) {
      const [x0, y0] = pts[i], [x1, y1] = pts[i + 1];
      const L = Math.hypot(x1 - x0, y1 - y0);
      const dir = 90 + Math.atan2(y1 - y0, x1 - x0) * 180 / Math.PI;
      const ultimo = i === pts.length - 2;
      const t = ultimo ? (L - 0.24) / L : 1;
      if (t * L > 0.03) lineaTerra(l, x0, y0, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, dir);
      if (ultimo) {
        const fx = x0 + (x1 - x0) * t, fy = y0 + (y1 - y0) * t;
        il++;
        ostacolo(metti(`freccia_${l.piano}_${il}`, 'Q1-pareti', 'Q1_Freccia' + l.colore, l.piano, fx, fy, dir,
          { collisione: 'nessuna', alza: alzaTerra(l.piano, fx, fy), etichette: [ETICHETTA, 'linea_terra'] }));
      }
    }
  }
  // quello che sta a terra sulla strada delle linee (per saperlo: le linee non lo scansano)
  for (const piano of ['s', 'pt']) {
    const linee = ostacoli[piano].filter(b => /^(linea|freccia)_/.test(b.id));
    for (const b of ostacoli[piano]) {
      if (/^(linea|freccia)_/.test(b.id) || b.z0 > 0.05) continue;
      const tocca = linee.find(l => incrocia(l.r, b.r));
      if (tocca) console.log(`(pareti) la linea ${tocca.id} passa sotto ${b.id}`);
    }
  }

  const tot = arredi.filter(v => (v.etichette || []).includes(ETICHETTA)).length;
  console.log(`(pareti) ${tot} decori: ` + Object.entries(conta).map(([k, n]) => `${k} ${n}`).join(', '));
};
