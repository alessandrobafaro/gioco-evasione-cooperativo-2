// Arredi del cortile passeggi, in metri e in coordinate di edificio.
// Li disegnano gen2.js (pianta del piano terra) e gen3.js (tavola del cortile),
// e li usa la simulazione delle routine per sapere dove ci si siede, dove si gioca e dove ci si allena.
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.ARREDI_CORTILE = factory();
})(this, function () {
  const campo = [19, 16.5, 16, 10]; // x, y, larghezza, profondità
  // un canestro per lato corto: tabellone a 0,35 m dalla linea di fondo, palo fuori dal campo, dietro la porta da
  // calcetto (il braccio del modello P6_Canestro è lungo 2,2 m: dal centro del palo alla faccia del tabellone)
  const canestri = [
    { x: 19.95, y: 21.5, tab: 19.6, palo: 17.25, lato: 1 },
    { x: 34.05, y: 21.5, tab: 34.4, palo: 36.45, lato: -1 },
  ];
  // porte da calcetto (H1_Porta di src/edificio/esterno.gd, alte come le vere): x, y, profondità, larghezza
  const porte = [[18.1, 20.15, 0.86, 2.7], [35.04, 20.15, 0.86, 2.7]];
  // panche per sedersi: x, y, lunghezza, profondità (tutte orizzontali)
  const panche = [
    [15.2, 12.55, 2.4, 0.45], [22.0, 12.55, 2.4, 0.45], [29.6, 12.55, 2.4, 0.45], [36.4, 12.55, 2.4, 0.45],
    [21.0, 27.3, 2.4, 0.45], [30.6, 27.3, 2.4, 0.45],
    [14.4, 32.2, 4.4, 0.4], // quella sotto la tettoia
  ];
  // panche piane con il bilanciere sul rack: dove sta sdraiato chi spinge, dove sta in piedi chi assiste
  const panchePiane = [
    { x: 36.2, y: 28.6, w: 0.36, h: 1.3, sdraiato: [36.38, 29.3], assiste: [36.38, 28.05] },
    { x: 38.6, y: 28.6, w: 0.36, h: 1.3, sdraiato: [38.78, 29.3], assiste: [38.78, 28.05] },
  ];
  // telaio delle trazioni: quattro montanti, tre sbarre ad altezze diverse
  const montanti = [35.8, 37.1, 38.4, 39.7], ySbarre = 32.6;
  const sbarre = montanti.slice(1).map((x, i) => ({ x: (montanti[i] + x) / 2, y: ySbarre }));
  const fontanella = [34, 33.8];

  function disegna(p) {
    const [cx, cy, cw, ch] = campo, mid = cy + ch / 2;
    p.rect(cx, cy, cw, ch, 'fl'); p.line([[cx + cw / 2, cy], [cx + cw / 2, cy + ch]]); p.circ(cx + cw / 2, mid, 1.5, 'fl');
    for (const c of canestri) {
      const fondo = c.lato > 0 ? cx : cx + cw, area = 3.4;
      p.rect(c.lato > 0 ? fondo : fondo - area, mid - 1.8, area, 3.6, 'fl');
      p.circ(fondo + c.lato * area, mid, 1.2, 'fl');
      p.line([[c.tab, mid - 0.8], [c.tab, mid + 0.8]], 'fl thick');
      p.line([[c.palo + (c.lato > 0 ? 0.3 : 0), mid], [c.tab, mid]]);
      p.circ(c.x, c.y, 0.23, 'fl');
      p.rect(c.palo, mid - 0.15, 0.3, 0.3);
    }
    for (const [x, y, w, h] of porte) p.rect(x, y, w, h);
    for (const [x, y, w, h] of panche) p.rect(x, y, w, h);
    for (const b of panchePiane) {
      p.rect(b.x, b.y, b.w, b.h);
      const bx = b.x + b.w / 2, by = b.y - 0.1;
      p.line([[bx - 0.8, by], [bx + 0.8, by]], 'fl thick');
      p.rect(bx - 0.78, by - 0.16, 0.1, 0.32); p.rect(bx + 0.68, by - 0.16, 0.1, 0.32);
      p.circ(bx - 0.45, by, 0.06); p.circ(bx + 0.45, by, 0.06);
    }
    montanti.forEach((x, i) => { if (i) p.line([[montanti[i - 1], ySbarre], [x, ySbarre]], 'fl thick'); });
    for (const x of montanti) p.circ(x, ySbarre, 0.09);
  }

  return { campo, canestri, porte, panche, panchePiane, sbarre, montanti, fontanella, disegna };
});
