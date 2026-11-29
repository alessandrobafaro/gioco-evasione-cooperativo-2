// Interfaccia del simulatore nella pagina 4: disegna sopra le piante, gestisce orologio, piani, clic e registro.
(function () {
  'use strict';
  const R = window.ROUTINE, Mo = window.MOTORE, GEO = window.GEO_PIANTE, K = window.SCALA_PIANTE;
  const $ = s => document.querySelector(s);
  const box = $('#sim');
  if (!box || !R || !Mo) return;
  const tela = $('#sim-tela'), ctx = tela.getContext('2d');
  const PIANI = ['s', 'pt', 'p1', 't'];
  const AVVIO = '10:44', SEME = 11;
  let M, piano = 'pt', vel = 4, inPausa = false, sel = null, ronde = false, rumore = 'vassoio', colori = {}, ultimoDom = 0, svgAttivo = null;

  /* ---------- mondo ---------- */
  function costruisci(hhmm) {
    M = new Mo.Mondo(R, GEO, { seme: SEME });
    const meta = Mo.hhmm(hhmm), inizio = Mo.hhmm(R.tempo.inizio);
    const minuti = (meta - inizio + 1440) % 1440;
    M.avanza(minuti * M.spm, 0.1);
    sel = null; aggiornaDom(true);
  }

  /* ---------- colori dai token della pagina ---------- */
  function leggiColori() {
    const cs = getComputedStyle(document.documentElement), v = n => cs.getPropertyValue(n).trim();
    colori = {
      ink: v('--ink'), ink2: v('--ink-2'), sheet: v('--sheet'), accent: v('--accent'), cam: v('--cam'), duct: v('--duct'), rule: v('--rule'),
      lavoro: v('--c-lavoro'), libero: v('--c-libero'), pasto: v('--c-pasto'), aria: v('--c-aria'), cella: v('--c-cella'), visita: v('--c-visita'),
      pattuglia: v('--cam'), posto: v('--c-posto'), indagine: v('--accent'), pausa: v('--c-pausa'), visitatore: v('--c-visita'), acqua: v('--c-acqua'),
    };
  }

  /* ---------- geometria dello schermo ---------- */
  let k = 1, rect = null;
  function misura() {
    svgAttivo = box.querySelector('.sim-piano:not([hidden]) svg');
    if (!svgAttivo) return;
    const par = tela.parentElement, r = svgAttivo.getBoundingClientRect(), wrap = par.getBoundingClientRect();
    rect = { x: r.left - wrap.left + par.scrollLeft, y: r.top - wrap.top + par.scrollTop, w: r.width, h: r.height };
    k = r.width / K.W;
    const dpr = window.devicePixelRatio || 1;
    tela.style.left = rect.x + 'px'; tela.style.top = rect.y + 'px';
    tela.style.width = rect.w + 'px'; tela.style.height = rect.h + 'px';
    tela.width = Math.round(rect.w * dpr); tela.height = Math.round(rect.h * dpr);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  }
  const X = x => (K.ml + x * K.S) * k, Y = y => (K.mt + y * K.S) * k, Lm = m => m * K.S * k;

  /* ---------- disegno ---------- */
  function disegna() {
    if (!rect) return;
    ctx.clearRect(0, 0, rect.w, rect.h);
    const t = M.t;
    // pavimento bagnato
    ctx.fillStyle = colori.acqua;
    for (const b of M.bagnato) if (b.piano === piano) { ctx.globalAlpha = 0.35 * (1 - (t - b.t) / R.reazioni.pavimentoBagnato); ctx.beginPath(); ctx.arc(X(b.x), Y(b.y), Lm(0.45), 0, 7); ctx.fill(); }
    ctx.globalAlpha = 1;
    // ronde
    if (ronde) {
      ctx.setLineDash([Lm(0.5), Lm(0.4)]); ctx.lineWidth = Math.max(1, Lm(0.08)); ctx.strokeStyle = colori.cam; ctx.globalAlpha = 0.55;
      const usate = new Set(R.agenti.flatMap(g => [g.base, ...(g.orario || []).map(o => o.compito)]).filter(c => c.tipo === 'ronda').map(c => c.percorso));
      for (const id of usate) {
        const T = R.percorsi[id].tappe.filter(q => q[0] === piano); if (T.length < 2) continue;
        ctx.beginPath(); T.forEach((q, i) => i ? ctx.lineTo(X(q[1]), Y(q[2])) : ctx.moveTo(X(q[1]), Y(q[2]))); ctx.closePath(); ctx.stroke();
      }
      ctx.setLineDash([]); ctx.globalAlpha = 1;
    }
    // percorso della persona seguita
    if (sel && sel.route && !sel.via) {
      ctx.strokeStyle = colori.accent; ctx.lineWidth = Math.max(1.5, Lm(0.1)); ctx.setLineDash([Lm(0.25), Lm(0.2)]);
      const r = sel.route;
      for (let i = r.i; i < r.legs.length; i++) {
        const l = r.legs[i]; if (l.tipo !== 'c' || l.piano !== piano) continue;
        ctx.beginPath(); ctx.moveTo(X(i === r.i ? sel.x : l.pts[0][0]), Y(i === r.i ? sel.y : l.pts[0][1]));
        for (let j = i === r.i ? r.k : 1; j < l.pts.length; j++) ctx.lineTo(X(l.pts[j][0]), Y(l.pts[j][1]));
        ctx.stroke();
      }
      ctx.setLineDash([]);
    }
    // cose: furgone, banco, carrello
    if (piano === 'pt') {
      if (M.furgone.presente) {
        ctx.fillStyle = colori.ink2; ctx.globalAlpha = 0.22; ctx.fillRect(X(3.0), Y(37), Lm(2.4), Lm(6.4)); ctx.globalAlpha = 1;
        etichetta(M.scorte.furgone + ' casse', X(4.2), Y(40.2));
      }
      ctx.fillStyle = colori.sheet; ctx.strokeStyle = colori.ink;
      R.luoghi['mensa.banco'].punti.forEach((p, i) => { if (i < M.scorte.banco) { ctx.beginPath(); ctx.arc(X(p[0]), Y(p[1]), Lm(0.22), 0, 7); ctx.fill(); ctx.lineWidth = 1; ctx.stroke(); } });
      if (M.scorte.carrello) etichetta(M.scorte.carrello + ' vassoi', X(9.6), Y(20.4));
      if (M.scorte.sporchi) etichetta(M.scorte.sporchi + ' sporchi', X(1.6), Y(27.2));
    }
    // rumori
    for (const e of M.eventi) if (e.piano === piano) {
      const u = Math.min(1, (t - e.t) / 1.6);
      ctx.strokeStyle = colori.accent; ctx.lineWidth = 2; ctx.globalAlpha = 1 - (t - e.t) / 6;
      ctx.beginPath(); ctx.arc(X(e.x), Y(e.y), Lm(e.raggio * u), 0, 7); ctx.stroke();
      ctx.fillStyle = colori.accent; ctx.beginPath(); ctx.arc(X(e.x), Y(e.y), Lm(0.35), 0, 7); ctx.fill();
      ctx.globalAlpha = 1;
    }
    // persone
    const qui = M.agenti.filter(a => a.visibile && !a.via && a.piano === piano);
    for (const a of qui) if (a.tipo === 'agente') {
      const c = colori[M.categoria(a)] || colori.cam;
      ctx.fillStyle = c; ctx.globalAlpha = 0.1;
      ctx.beginPath(); ctx.moveTo(X(a.x), Y(a.y)); ctx.arc(X(a.x), Y(a.y), Lm(5), a.dir - 0.6, a.dir + 0.6); ctx.closePath(); ctx.fill();
      ctx.globalAlpha = 1;
    }
    for (const a of qui) persona(a);
    // palla
    const p = M.basket.palla;
    if (p && piano === 'pt' && M.basket.giocatori.length) { ctx.fillStyle = colori.accent; ctx.strokeStyle = colori.ink; ctx.lineWidth = 1; ctx.beginPath(); ctx.arc(X(p.x), Y(p.y - (p.volo ? 0.4 * Math.sin(Math.PI * p.volo.t / p.volo.T) : 0)), Lm(0.15), 0, 7); ctx.fill(); ctx.stroke(); }
  }
  function etichetta(txt, x, y) {
    ctx.font = '600 ' + Math.max(9, Lm(0.55)) + 'px "IBM Plex Mono", monospace'; ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    ctx.lineWidth = 3; ctx.strokeStyle = colori.sheet; ctx.strokeText(txt, x, y); ctx.fillStyle = colori.ink; ctx.fillText(txt, x, y);
  }
  function persona(a) {
    const cat = M.categoria(a), c = colori[cat] || colori.ink2, x = X(a.x), y = Y(a.y), r = Math.max(2.6, Lm(0.3));
    ctx.save(); ctx.translate(x, y);
    ctx.lineWidth = Math.max(1, r * 0.28); ctx.strokeStyle = colori.sheet; ctx.fillStyle = c;
    if (a.tipo === 'agente') {
      ctx.rotate(a.dir);
      const cavo = cat === 'posto' || cat === 'pausa';
      ctx.beginPath(); ctx.rect(-r, -r, 2 * r, 2 * r);
      if (cavo) { ctx.fillStyle = colori.sheet; ctx.fill(); ctx.strokeStyle = c; ctx.lineWidth = Math.max(1.5, r * 0.45); ctx.stroke(); }
      else { ctx.fill(); ctx.stroke(); }
      ctx.fillStyle = cavo ? c : colori.sheet; ctx.fillRect(r * 0.2, -r * 0.25, r * 0.7, r * 0.5);
    } else if (a.tipo === 'visitatore') {
      ctx.rotate(Math.PI / 4); ctx.beginPath(); ctx.rect(-r * 0.9, -r * 0.9, 1.8 * r, 1.8 * r); ctx.fill(); ctx.stroke();
    } else {
      if (a.anim === 'sdraiato') { ctx.rotate(Math.PI / 2); ctx.scale(1.5, 0.75); }
      ctx.beginPath(); ctx.arc(0, 0, r, 0, 7); ctx.fill(); ctx.stroke();
      if (a.anim === 'seduto') { ctx.fillStyle = colori.sheet; ctx.beginPath(); ctx.arc(0, 0, r * 0.38, 0, 7); ctx.fill(); }
    }
    ctx.restore();
    if (a.carry) { ctx.fillStyle = colori.ink; ctx.fillRect(x + r * 0.55, y - r * 1.25, r * 0.9, r * 0.9); }
    if (a.anim === 'perquisisce' || a.anim === 'perquisito' || a.anim === 'pesi' || a.anim === 'trazioni') {
      ctx.strokeStyle = c; ctx.lineWidth = 1.2; ctx.beginPath(); ctx.arc(x, y, r * (1.6 + 0.3 * Math.sin(M.t * 6)), 0, 7); ctx.stroke();
    }
    if (a === sel) { ctx.strokeStyle = colori.accent; ctx.lineWidth = 2.5; ctx.beginPath(); ctx.arc(x, y, r * 2.2, 0, 7); ctx.stroke(); }
  }

  /* ---------- pannello ---------- */
  const NOMI = {
    lavoro: 'Al lavoro', libero: 'Tempo libero', pasto: 'In mensa', aria: 'Ora d’aria', cella: 'In cella', visita: 'Colloquio o scorta',
    pattuglia: 'Agenti di pattuglia', posto: 'Agenti al posto fisso', indagine: 'Agenti che controllano un rumore', pausa: 'Agenti in pausa', visitatore: 'Visitatori',
  };
  function aggiornaDom(forza) {
    const ora = performance.now();
    if (!forza && ora - ultimoDom < 250) return;
    ultimoDom = ora;
    $('#sim-ora').textContent = M.ora();
    $('#sim-fascia').textContent = M.fascia.nome;
    // conteggi
    const c = {}, perPiano = { s: 0, pt: 0, p1: 0, t: 0 };
    for (const a of M.agenti) { if (a.via) continue; const g = M.categoria(a); c[g] = (c[g] || 0) + 1; if (a.visibile) perPiano[a.piano]++; }
    for (const li of box.querySelectorAll('[data-cat]')) li.querySelector('b').textContent = c[li.dataset.cat] || 0;
    for (const b of box.querySelectorAll('[data-piano-btn]')) { b.querySelector('small').textContent = perPiano[b.dataset.pianoBtn]; b.setAttribute('aria-pressed', b.dataset.pianoBtn === piano); }
    // persona seguita
    const s = $('#sim-scheda');
    if (sel && !sel.via) {
      const d = M.descrivi(sel);
      s.hidden = false;
      $('#sim-nome').textContent = d.nome;
      $('#sim-ruolo').textContent = [d.ruolo, d.cella ? 'cella ' + d.cella : '', d.turno ? 'turno mensa ' + d.turno : ''].filter(Boolean).join(' · ');
      $('#sim-adesso').textContent = (d.attivita ? d.attivita + ': ' : '') + (d.ora || '…');
      $('#sim-dove').textContent = d.dove + (d.piano !== piano ? ' (' + R.livelli[d.piano].nome.toLowerCase() + ')' : '');
      $('#sim-pila').innerHTML = d.pila.slice().reverse().map((b, i) => `<li class="${i ? 'sotto' : 'sopra'}"><span>${b.prio}</span>${esc(b.nome)}${b.ferma ? ' <em>(finisce il giro e smette)</em>' : ''}${i ? ' <em>· in pausa, riprende dopo</em>' : ''}</li>`).join('');
    } else { s.hidden = true; if (sel && sel.via) sel = null; }
    // registro
    const righe = M.logRighe.slice(-14).reverse();
    $('#sim-log').innerHTML = righe.map(r => `<li class="t-${r.tipo}"><time>${r.ora}</time><span>${esc(r.testo)}</span></li>`).join('');
  }
  const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;');

  /* ---------- comandi ---------- */
  function mostraPiano(p) {
    piano = p;
    for (const d of box.querySelectorAll('.sim-piano')) d.hidden = d.dataset.piano !== p;
    misura(); aggiornaDom(true);
  }
  box.addEventListener('click', e => {
    const b = e.target.closest('button'); if (!b) return;
    if (b.dataset.pianoBtn) mostraPiano(b.dataset.pianoBtn);
    if (b.dataset.vel != null) { vel = +b.dataset.vel; inPausa = vel === 0; for (const x of box.querySelectorAll('[data-vel]')) x.setAttribute('aria-pressed', x === b); }
    if (b.dataset.rumore) { rumore = b.dataset.rumore; for (const x of box.querySelectorAll('[data-rumore]')) x.setAttribute('aria-pressed', x === b); }
    if (b.id === 'sim-visita') { M.nuovaVisita(); aggiornaDom(true); }
    if (b.id === 'sim-ronde') { ronde = !ronde; b.setAttribute('aria-pressed', ronde); }
    if (b.id === 'sim-chiudi') { sel = null; aggiornaDom(true); }
  });
  $('#sim-vai').addEventListener('change', e => { if (e.target.value) { costruisci(e.target.value); e.target.value = ''; } });
  tela.addEventListener('click', e => {
    const r = tela.getBoundingClientRect(), mx = ((e.clientX - r.left) / k - K.ml) / K.S, my = ((e.clientY - r.top) / k - K.mt) / K.S;
    if (mx < 0 || my < 0 || mx > 54 || my > 44) return;
    let best = null, bd = 0.8;
    for (const a of M.agenti) if (a.visibile && !a.via && a.piano === piano) { const d = Math.hypot(a.x - mx, a.y - my); if (d < bd) { bd = d; best = a; } }
    if (best) { sel = best; aggiornaDom(true); return; }
    M.rumore(piano, mx, my, rumore); aggiornaDom(true);
  });

  /* ---------- ciclo ---------- */
  let prima = performance.now();
  function giro(ora) {
    const dt = Math.min(0.1, (ora - prima) / 1000); prima = ora;
    if (!inPausa) { let resto = dt * vel; while (resto > 1e-6) { const p = Math.min(0.1, resto); M.passo(p); resto -= p; } }
    if (sel && !sel.via && sel.visibile && sel.piano !== piano && $('#sim-segui').checked) mostraPiano(sel.piano);
    disegna(); aggiornaDom(false);
    requestAnimationFrame(giro);
  }
  leggiColori();
  const mq = window.matchMedia('(prefers-color-scheme: dark)');
  if (mq.addEventListener) mq.addEventListener('change', leggiColori);
  new MutationObserver(leggiColori).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });
  window.addEventListener('resize', misura);
  if (window.ResizeObserver) new ResizeObserver(misura).observe(tela.parentElement);
  costruisci(AVVIO);
  mostraPiano('pt');
  requestAnimationFrame(giro);
})();
