// Registro di riferimento per la prova di parità (test/sim/prova_giornata.gd).
// Fa girare il motore JS (strumenti/routine/motore.js) sugli STESSI dati che legge il gioco (dati/routine.json e
// dati/piante.json, già arrotondati al millimetro dall'esportatore) e rifà esattamente quello che fa
// strumenti/routine/prova.js: raggiungibilità di ogni luogo con il seme 1, poi una giornata intera con il seme 3,
// un rumore alle 09:10 e uno dopo le 22:00. Scrive test/sim/riferimento_seme3.json.
// Uso (dalla radice del repository): node gioco/test/sim/riferimento.js
// I numeri a virgola mobile sono scritti come esadecimale dei loro 64 bit, per confrontarli bit per bit.
const fs = require('fs');
const path = require('path');
const radice = path.join(__dirname, '..', '..', '..');
const R = JSON.parse(fs.readFileSync(path.join(radice, 'gioco', 'dati', 'routine.json'), 'utf8'));
const P = JSON.parse(fs.readFileSync(path.join(radice, 'gioco', 'dati', 'piante.json'), 'utf8'));
const { Mondo } = require(path.join(radice, 'strumenti', 'routine', 'motore.js'));

const geo = {};
for (const p in P.piani) { const q = P.piani[p]; geo[q.pianta] = { walls: q.muri, ops: q.aperture, furn: q.arredi, circ: q.cerchi, zones: q.zone, cams: q.telecamere }; }
const hex = v => { const b = Buffer.alloc(8); b.writeDoubleLE(v); return b.toString('hex'); };
const errori = [];
const ok = (cond, msg) => { if (!cond) errori.push(msg); };

/* ---- 1. raggiungibilità (come prova.js), con la lunghezza di ogni percorso ---- */
const M0 = new Mondo(R, geo, { seme: 1 });
const soloAgenti = /^(box|controllo\.console|tvcc|portineria|isolamento|altana|ristoro|bagni|generatore|visite\.(scrivania|porta)|perquisizione\.agente|controllo\.agente|cortile\.agente|mensa\.agente)/;
const soloVisitatori = /^(atrio|controllo\.(armadietti|metal|visitatore)|visite\.visitatore)/;
const partenza = { detenuto: { piano: 'pt', x: 14.7, y: 2.8 }, agente: { piano: 'pt', x: 42.2, y: 6 }, visitatore: { piano: 'pt', x: 50, y: 43.5 } };
const percorsi = [];
const raggiungi = (profilo, piano, x, y, via) => {
  const a = Object.assign({ profilo }, partenza[profilo]);
  const r = M0.pianifica(a, { piano, x, y }, { via });
  percorsi.push([profilo, piano, x, y, via || null, r ? hex(M0.lunghezzaPercorso(r)) : null, r ? r.legs.length : 0]);
  return r;
};
for (const id in R.luoghi) {
  const L = R.luoghi[id];
  const profilo = soloAgenti.test(id) ? 'agente' : soloVisitatori.test(id) ? 'visitatore' : 'detenuto';
  L.punti.forEach((p, k) => ok(raggiungi(profilo, L.piano, p[0], p[1]), `luogo ${id}[${k}] non raggiungibile da un ${profilo}`));
}
for (const id in R.percorsi) {
  const prof = /^(pulizia|baia|passeggio)/.test(id) ? 'detenuto' : 'agente';
  R.percorsi[id].tappe.forEach((t, k) => ok(raggiungi(prof, t[0], t[1], t[2]), `percorso ${id} tappa ${k + 1} non raggiungibile`));
}
for (const c of R.celle) for (const p of [...c.letti, ...c.inPiedi]) ok(raggiungi('detenuto', c.piano, p[0], p[1]), `cella ${c.id} punto ${p} non raggiungibile`);
ok(!raggiungi('detenuto', 'pt', 50, 41), 'un detenuto arriva nell’atrio');
ok(!raggiungi('detenuto', 'p1', 47, 26), 'un detenuto arriva al ristoro agenti');
ok(!raggiungi('visitatore', 'pt', 20, 35.2), 'un visitatore arriva in corridoio');
ok(raggiungi('detenuto', 's', 7.3, 25.75, ['MC']), 'il deposito non si raggiunge col montacarichi');

/* ---- 2. una giornata intera (come prova.js) ---- */
const M = new Mondo(R, geo, { seme: 3 }); M.lancia = true;
const registro = [];
const log0 = M.log.bind(M);
M.log = (testo, tipo = '') => { registro.push([hex(M.t), M.ora(), testo, tipo]); log0(testo, tipo); };
const passi = Math.round(((24 * 60 + 20) * M.spm) / 0.1);
const somme = [];
const fotografie = [];
const conta = () => { const c = {}; for (const a of M.agenti) { const k = M.categoria(a); c[k] = (c[k] || 0) + 1; } return c; };
const controlli = ['07:15', '07:55', '09:30', '11:00', '12:20', '13:45', '15:00', '17:45', '18:40', '20:00', '23:00'];
const istantanee = {};
const mangiato = { colazione: new Set(), pranzo: new Set(), cena: new Set() };
const ag = id => M.agenti.find(a => a.id === id);
const portiere = ag('A4'), sostituto = ag('A11'), isol = ag('A5');
let rumoreFatto = false, rumoreGuardia = null, rumoreBase = null, ripresa = null;
let pranzoVisto = null, sottoAbusivi = new Set(), isolPartenza = null, isolMax = 0, isolIndagine = false, rumoreIsol = false;
const ordPiano = { s: 1, pt: 2, p1: 3, t: 4 };
for (let k = 0; k < passi; k++) {
  M.passo(0.1);
  // somma di controllo delle posizioni di tutti, nell'ordine di M.agenti
  let s = 0; for (const a of M.agenti) s += a.x + 2 * a.y + ordPiano[a.piano];
  somme.push(hex(s));
  if (k % 3000 === 2999) fotografie.push({ passo: k, ora: M.ora(), persone: M.agenti.map(a => [a.id, a.piano, hex(a.x), hex(a.y), a.desc, a.stack.map(b => b.chiave).join('>')]), scorte: JSON.stringify(M.scorte) });
  const ora = M.ora();
  if (controlli.includes(ora) && !istantanee[ora]) istantanee[ora] = conta();
  for (const a of M.agenti) if (a.tipo === 'detenuto' && a.desc === 'mangia') mangiato[M.fascia.pasto] && mangiato[M.fascia.pasto].add(a.id);
  if (!rumoreFatto && ora === '09:10') {
    rumoreFatto = true;
    M.rumore('pt', 11.8, 20, 'vassoio');
    rumoreGuardia = M.agenti.find(a => a.stack.some(b => b.nome === 'indagine'));
    if (rumoreGuardia) rumoreBase = rumoreGuardia.stack[0].chiave;
  }
  if (ora === '13:40' && !pranzoVisto) pranzoVisto = { portiere: M.stanza(portiere.piano, portiere.x, portiere.y), desc: portiere.desc, sostituto: M.stanza(sostituto.piano, sostituto.x, sostituto.y) };
  if (k % 20 === 0) for (const a of M.agenti) if (a.tipo === 'detenuto' && a.piano === 's' && a.dati.lavoro !== 'lavanderia') sottoAbusivi.add(a.nome + ' (' + a.desc + ', ' + ora + ')');
  const postoIsol = R.luoghi['isolamento.posto'].punti[0];
  if (!rumoreIsol && ora >= '22:00' && Math.hypot(isol.x - postoIsol[0], isol.y - postoIsol[1]) < 0.5) { rumoreIsol = true; isolPartenza = { x: isol.x, y: isol.y }; M.rumore('s', 11.8, 19, 'bidone'); }
  if (isolPartenza && isol.stack.some(b => b.nome === 'indagine')) { isolIndagine = true; isolMax = Math.max(isolMax, Math.hypot(isol.x - isolPartenza.x, isol.y - isolPartenza.y)); }
  if (rumoreGuardia && !ripresa && rumoreFatto && !rumoreGuardia.stack.some(b => b.nome === 'indagine')) ripresa = { ora, base: rumoreGuardia.stack[0].chiave, n: rumoreGuardia.stack.length };
}
const nonCucina = R.detenuti.filter(d => !/cuoco|lavapiatti/.test(d.lavoro || '')).length;
for (const [k, s] of Object.entries(mangiato)) ok(s.size >= nonCucina - 1, `${k}: hanno mangiato ${s.size} su ${nonCucina}`);
ok(istantanee['11:00'] && istantanee['11:00'].aria >= 40, 'ora d’aria');
ok(istantanee['23:00'] && istantanee['23:00'].cella === R.detenuti.length, 'notte');
ok(rumoreGuardia, 'rumore delle 09:10');
ok(ripresa && ripresa.base === rumoreBase && ripresa.n === 1, 'ripresa dopo il rumore');
ok(M.stats.visite >= 3, 'visite');
ok(M.visite.filter(v => v.chiusa).length === M.visite.length, 'visite chiuse');
ok(M.stats.bloccati === 0, 'bloccati');
ok(M.stats.casse >= 20, 'casse');
ok(pranzoVisto && pranzoVisto.portiere && pranzoVisto.portiere.id === 'ristoro', 'portiere al ristoro');
ok(pranzoVisto && pranzoVisto.sostituto && pranzoVisto.sostituto.id === 'portineria', 'sostituto in portineria');
ok(!sottoAbusivi.size, 'sotterraneo');
ok(isolIndagine && isolMax <= 13, 'isolamento');
ok(M.scorte.montacarichi === 0, 'montacarichi');

const out = {
  nota: 'Generato da gioco/test/sim/riferimento.js con il motore JS sugli stessi dati JSON del gioco. Non modificare a mano.',
  percorsi, registro, somme: somme.join(''), fotografie,
  fine: { stats: M.stats, scorte: M.scorte, istantanee, mangiato: Object.fromEntries(Object.entries(mangiato).map(([k, s]) => [k, s.size])), isolMax: hex(isolMax), ripresa, pranzo: pranzoVisto && { portiere: pranzoVisto.portiere && pranzoVisto.portiere.id, desc: pranzoVisto.desc, sostituto: pranzoVisto.sostituto && pranzoVisto.sostituto.id } },
  errori,
};
fs.writeFileSync(path.join(__dirname, 'riferimento_seme3.json'), JSON.stringify(out));
console.log('percorsi', percorsi.length, '· righe di registro', registro.length, '· passi', passi, '· errori', errori.length ? errori : 'nessuno');
