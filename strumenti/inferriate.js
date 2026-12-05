// Le inferriate sui corridoi: aperture chiuse da sbarre (senza vetro) nei muri fra le stanze e i corridoi (e gli altri
// spazi di passaggio: sala comune, ballatoi, disimpegni, atrio), da cui chi passa vede dentro la stanza, e chi è dentro
// vede fuori. Nel gioco non ci si passa, ma lo sguardo sì (gioco/ARCHITETTURA.md, «Le inferriate sui corridoi»).
//
// Stanno in due posti, a partire da questo elenco:
//  - nelle tavole di planimetrie/ le disegna `disegna()`, chiamata da gen2.js e gen3.js: è solo un segno sopra il
//    muro, la geometria delle piante (p.geo) non cambia;
//  - in gioco/dati/piante.json le aggiunge esporta-godot.js con `applica()`, IN FONDO alle aperture di ogni piano
//    (così gli id delle porte, "<piano>:<indice>", non cambiano), tagliando il muro dove passano. Lì ognuna è
//    un'apertura «w» (come le finestre: niente passaggio per nessuno, nemmeno per la griglia della simulazione) con
//    in più f: "inferriata":
//   { ax, c, a, b, k: "w", t, f: "inferriata" }            davanzale a 0,75 m, cima alla quota della cima delle porte
//   { ..., alta: true }                                       sopra la testa (docce, spogliatoio): non si vede dentro,
//                                                             e nemmeno la griglia della vista della simulazione
// Per aggiungerne una: una riga qui sotto (asse, quota del muro, da, a: il tratto di muro dev'essere pieno, fra la
// stanza e un passaggio), poi le pagine (gen2, gen3, gen4, gen5) e `node strumenti/esporta-godot.js`, poi la prova
// res://test/edificio/prova_inferriate.tscn (arredi alti, ante, telecamere davanti; si passa? si vede?) e le prove
// della via 1.
// [asse, c, da, a, stanza, opzioni]: asse "h" muro orizzontale a y = c, da x = da a x = a; "v" verticale a x = c.
// Dove: niente arredi alti, porte, telecamere davanti (la prova lo controlla); lontano dalle bocchette dell'aria che
// soffitti.gd mette sul muro sul corridoio (a 0,8 m dal punto della bocchetta, come le porte: così restano dove sono;
// solo nella dispensa l'inferriata le sta accanto); e dove la via 1 lo permette (REGOLE.md, «Le inferriate»).

const INFERRIATE = {
  s: [
    ['h', 5.6, 7.2, 8.6, 'centrale'],             // sul disimpegno della S1, fra la bocchetta e il cartello
    ['v', 10.6, 8.3, 9.5, 'scivolo'],             // a nord: dalla grata dell'isolamento non si vede il carrello d'arrivo
    ['v', 10.6, 12.25, 13.45, 'lavanderia'],      // fra l'angolo e l'armadio dei detersivi
    ['v', 10.6, 20.85, 22.85, 'lavanderia'],
    ['v', 10.6, 24.6, 26.6, 'deposito'],
    ['v', 10.6, 30.9, 32.9, 'deposito'],
  ],
  pt: [
    ['h', 5.6, 6.2, 8.6, 'docce', { alta: true }],
    ['v', 10.6, 8.4, 10.4, 'biancheria'],
    ['v', 10.6, 18.85, 20.75, 'mensa'],
    ['v', 10.6, 22.1, 23.35, 'cucina'],           // il resto del muro: estintore, porta, armadio dei coltelli
    ['v', 10.6, 30.25, 31.45, 'dispensa'],        // accanto alla cella frigorifera (e alla bocchetta)
    // officina: solo a est di x = 21 (passo 1 della via: da lì dal corridoio non si vede dentro la gabbia degli attrezzi
    // con lo sguardo di chi passa; più a ovest sì)
    ['h', 36.4, 21.2, 23.0, 'officina'],
    ['h', 36.4, 23.8, 25.6, 'officina'],
    ['h', 36.4, 30.6, 32.6, 'visite'],
    ['h', 36.4, 36.4, 38.4, 'visite'],
    ['h', 36.4, 44.3, 45.7, 'controllo'],
    ['h', 34.0, 43.9, 45.5, 'matricola'],         // (sul corridoio dell'Ala C c'è la bocchetta)
    ['v', 43.4, 27.35, 28.75, 'biblioteca'],
    ['v', 43.4, 22.3, 24.0, 'biblioteca'],
    ['v', 43.4, 12.6, 13.8, 'infermeria'],        // davanti al lettino
    ['v', 43.4, 19.6, 21.0, 'infermeria'],
    ['h', 8.0, 47.35, 48.75, 'spaccio'],
    ['h', 5.6, 45.4, 47.4, 'posta'],
  ],
  p1: [
    ['h', 5.6, 7.15, 9.35, 'sala_comune_p1'],
    ['v', 10.6, 8.4, 10.4, 'biancheria_p1'],
    ['h', 5.6, 45.4, 47.6, 'sala_controllo'],
    ['v', 43.4, 8.7, 10.5, 'tvcc'],                // sulla bussola
    ['v', 43.4, 15.0, 16.3, 'armeria'],           // lo sportello dell'armeria
    ['v', 43.4, 16.8, 18.6, 'spogliatoio', { alta: true }],
    ['v', 43.4, 23.6, 24.8, 'ristoro'],           // fra il muro dello spogliatoio e la porta a vetri
    ['v', 43.4, 32.3, 33.7, 'ristoro'],           // in fondo (passo 12: da qui il frigorifero si vede poco)
    ['h', 36.4, 13.7, 15.3, 'archivio'],
    ['h', 36.4, 19.0, 20.7, 'archivio'],
    ['h', 36.4, 22.4, 24.4, 'direttore'],
    ['h', 36.4, 26.4, 28.4, 'direttore'],
    ['h', 36.4, 32.9, 34.3, 'segreteria'],
    ['h', 36.4, 35.3, 37.3, 'uffici'],
    ['h', 36.4, 42.6, 44.4, 'uffici'],
  ],
};

const EPS = 1e-6;

// Taglia i muri di `geo` (walls) dove passano le inferriate del piano e le aggiunge in fondo alle aperture (ops).
// Restituisce { walls, ops } nuovi; `geo` non cambia. Un'inferriata che non cade dentro un muro pieno è un errore.
function applica(piano, geo) {
  const walls = geo.walls.map(w => w.slice());
  const ops = geo.ops.slice();
  for (const [ax, c, a, b, stanza, opz] of INFERRIATE[piano] || []) {
    if (!(b - a >= 1.2 - EPS && b - a <= 2.4 + EPS)) throw new Error(`inferriata ${piano} ${stanza} ${a}–${b}: larga ${b - a} m (1,20–2,40)`);
    const i = walls.findIndex(([x, y, w, h]) => ax === 'h'
      ? w > h && Math.abs(y + h / 2 - c) < 0.01 && x < a - EPS && x + w > b + EPS
      : h > w && Math.abs(x + w / 2 - c) < 0.01 && y < a - EPS && y + h > b + EPS);
    if (i < 0) throw new Error(`inferriata ${piano} ${stanza} ${ax} ${c} ${a}–${b}: nessun muro pieno da tagliare`);
    const [x, y, w, h] = walls[i];
    const t = ax === 'h' ? h : w;
    const pezzi = ax === 'h' ? [[x, y, a - x, h], [b, y, x + w - b, h]] : [[x, y, w, a - y], [x, b, w, y + h - b]];
    walls.splice(i, 1, ...pezzi);
    const o = { ax, c: ax === 'h' ? y + h / 2 : x + w / 2, a, b, k: 'w', t, f: 'inferriata' };
    if (opz && opz.alta) o.alta = true;
    ops.push(o);
  }
  return { walls, ops };
}

// Disegna le inferriate del piano sulla tavola `p` (un P di lib.js con i muri già tracciati): il segno della finestra
// con le sbarre sopra il muro pieno. Quelle alte (feritoie sopra la testa) hanno il tratteggio. Non tocca p.geo.
function disegna(piano, p) {
  for (const [ax, c, a, b, , opz] of INFERRIATE[piano] || []) {
    const m = p.geo.walls.find(([x, y, w, h]) => ax === 'h'
      ? w > h && Math.abs(y + h / 2 - c) < 0.01 && x < a - EPS && x + w > b + EPS
      : h > w && Math.abs(x + w / 2 - c) < 0.01 && y < a - EPS && y + h > b + EPS);
    if (!m) continue; // il muro non è in questa tavola
    p.inferriata(ax, c, ax === 'h' ? m[3] : m[2], a, b, !!(opz && opz.alta));
  }
}

module.exports = { INFERRIATE, applica, disegna };
