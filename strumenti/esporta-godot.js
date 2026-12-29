// Porta nel progetto Godot (gioco/) quello che il gioco legge dal progetto del carcere:
//   gioco/dati/piante.json  — muri, aperture, arredi, zone e telecamere dei quattro livelli, in metri (da gen2.js),
//                             più le inferriate sui corridoi (inferriate.js: in fondo alle aperture, muri tagliati;
//                             nelle tavole sono solo un segno, e la geometria di gen2.js non le ha)
//   gioco/dati/routine.json — i dati delle routine così come sono in routine/dati.js
//   gioco/modelli/*.glb     — copia dei modelli di asset/modelli/ (Godot legge solo dentro la cartella del progetto)
// Si rilancia dopo ogni modifica alle piante, alle routine o ai modelli:  node strumenti/esporta-godot.js
const fs = require('fs');
const path = require('path');
const { floors } = require('./gen2.js');
const R = require('./routine/dati.js');
const Inferriate = require('./inferriate.js');

const radice = path.join(__dirname, '..');
const dati = path.join(radice, 'gioco', 'dati');
const modelli = path.join(radice, 'gioco', 'modelli');
fs.mkdirSync(dati, { recursive: true });
fs.mkdirSync(modelli, { recursive: true });

const r3 = v => Math.round(v * 1000) / 1000;
const pulisci = o => JSON.parse(JSON.stringify(o, (k, v) => typeof v === 'number' ? r3(v) : v));
const QUOTA = { s: -3.5, pt: 0, p1: 3.5, t: 7 };
const piani = {};
for (const [piano, lv] of Object.entries(R.livelli)) {
  const fl = floors.find(f => f.id === lv.pianta);
  if (!fl) throw new Error('manca la pianta ' + lv.pianta);
  const g = fl.p.geo;
  const inf = Inferriate.applica(piano, g);
  piani[piano] = {
    nome: lv.nome, quota: QUOTA[piano], pianta: lv.pianta,
    muri: inf.walls,        // [x, y, w, h]
    aperture: inf.ops,      // { ax:'h'|'v', c, a, b, k, t, h, s, sec, f, alta } — vedi gioco/ARCHITETTURA.md
    arredi: g.furn,         // [x, y, w, h, classe]
    cerchi: g.circ,         // [x, y, r, classe]
    zone: g.zones,          // [x, y, w, h, classe]
    telecamere: g.cams,     // [x, y, direzione in gradi, portata, apertura in gradi]
    stanze: R.stanze[piano], // { id, nome, r:[x1, y1, x2, y2] }
  };
}
const piante = pulisci({ larghezza: 54, profondita: 44, altezza_piano: 3.5, piani, collegamenti: R.collegamenti });
fs.writeFileSync(path.join(dati, 'piante.json'), JSON.stringify(piante));
fs.writeFileSync(path.join(dati, 'routine.json'), JSON.stringify(pulisci(R)));

const src = path.join(radice, 'asset', 'modelli');
let n = 0;
// i personaggi (M1–M5) non si copiano: il gioco usa quelli con lo scheletro di gioco/modelli/personaggi/; dalla M6 in su
// sono arredi (la vita nelle celle, i giochi della sala comune) e si copiano come gli altri
for (const f of fs.readdirSync(src)) if (f.endsWith('.glb') && !/^M[1-5]-/.test(f)) {
  const a = path.join(src, f), b = path.join(modelli, f);
  if (!fs.existsSync(b) || !fs.readFileSync(a).equals(fs.readFileSync(b))) { fs.copyFileSync(a, b); n++; }
}
console.log('ok: piante.json', fs.statSync(path.join(dati, 'piante.json')).size, '· routine.json', fs.statSync(path.join(dati, 'routine.json')).size, '· modelli copiati', n);
