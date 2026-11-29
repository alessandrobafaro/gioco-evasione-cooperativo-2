// Prova senza schermo delle routine: raggiungibilità dei luoghi, una giornata intera, rumore e visita.
// Uso: node strumenti/routine/prova.js   (esce con codice 1 se qualcosa non va)
const R = require('./dati.js');
const { Mondo, cammino, hhmm } = require('./motore.js');
const { floors } = require('../gen2.js');

const geo = {}; for (const f of floors) geo[f.id] = f.p.geo;
const errori = [];
const ok = (cond, msg) => { if (!cond) errori.push(msg); };

/* ---- 1. ogni luogo e ogni tappa si raggiunge con il profilo giusto ---- */
const M0 = new Mondo(R, geo, { seme: 1 });
const soloAgenti = /^(box|controllo\.console|tvcc|portineria|isolamento|altana|ristoro|visite\.(scrivania|porta)|perquisizione\.agente|controllo\.agente|cortile\.agente|mensa\.agente)/;
const soloVisitatori = /^(atrio|controllo\.(armadietti|metal|visitatore)|visite\.visitatore)/;
const partenza = { detenuto: { piano: 'pt', x: 14.7, y: 2.8 }, agente: { piano: 'pt', x: 42.2, y: 6 }, visitatore: { piano: 'pt', x: 50, y: 43.5 } };
let provati = 0;
const raggiungi = (profilo, piano, x, y, via) => {
  const a = Object.assign({ profilo }, partenza[profilo]);
  return M0.pianifica(a, { piano, x, y }, { via });
};
for (const id in R.luoghi) {
  const L = R.luoghi[id];
  const profilo = soloAgenti.test(id) ? 'agente' : soloVisitatori.test(id) ? 'visitatore' : 'detenuto';
  L.punti.forEach((p, k) => { provati++; ok(raggiungi(profilo, L.piano, p[0], p[1]), `luogo ${id}[${k}] (${L.piano} ${p[0]}, ${p[1]}) non raggiungibile da un ${profilo}`); });
}
for (const id in R.percorsi) {
  const prof = /^(pulizia|baia|passeggio)/.test(id) ? 'detenuto' : 'agente';
  R.percorsi[id].tappe.forEach((t, k) => { provati++; ok(raggiungi(prof, t[0], t[1], t[2]), `percorso ${id} tappa ${k + 1} (${t[0]} ${t[1]}, ${t[2]}) non raggiungibile da un ${prof}`); });
}
for (const c of R.celle) for (const p of [...c.letti, ...c.inPiedi]) { provati++; ok(raggiungi('detenuto', c.piano, p[0], p[1]), `cella ${c.id} punto ${p} non raggiungibile`); }
// i detenuti non devono poter arrivare nelle zone vietate
ok(!raggiungi('detenuto', 'pt', 50, 41), 'un detenuto arriva nell’atrio');
ok(!raggiungi('detenuto', 'p1', 47, 26), 'un detenuto arriva al ristoro agenti');
ok(!raggiungi('visitatore', 'pt', 20, 35.2), 'un visitatore arriva in corridoio');
ok(raggiungi('detenuto', 's', 7.3, 25.75, ['MC']), 'il deposito non si raggiunge col montacarichi');
console.log(`raggiungibilità: ${provati} punti provati`);

/* ---- 2. una giornata intera ---- */
const M = new Mondo(R, geo, { seme: 3 }); M.lancia = true;
const t0 = Date.now();
const istantanee = {};
const conta = () => { const c = {}; for (const a of M.agenti) { const k = M.categoria(a); c[k] = (c[k] || 0) + 1; } return c; };
const controlli = ['07:15', '07:55', '09:30', '11:00', '12:20', '13:45', '15:00', '17:45', '18:40', '20:00', '23:00'];
let rumoreFatto = false, rumoreGuardia = null, rumoreBase = null, ripresa = null;
const passi = Math.round(((24 * 60 + 20) * M.spm) / 0.1);
const mangiato = { colazione: new Set(), pranzo: new Set(), cena: new Set() };
for (let k = 0; k < passi; k++) {
  M.passo(0.1);
  const ora = M.ora();
  if (controlli.includes(ora) && !istantanee[ora]) istantanee[ora] = conta();
  for (const a of M.agenti) if (a.tipo === 'detenuto' && a.desc === 'mangia') mangiato[M.fascia.pasto] && mangiato[M.fascia.pasto].add(a.id);
  // rumore alle 09:10 in corridoio dell'Ala B
  if (!rumoreFatto && ora === '09:10') {
    rumoreFatto = true;
    M.rumore('pt', 11.8, 20, 'vassoio');
    rumoreGuardia = M.agenti.find(a => a.stack.some(b => b.nome === 'indagine'));
    if (rumoreGuardia) rumoreBase = rumoreGuardia.stack[0].chiave;
  }
  if (rumoreGuardia && !ripresa && rumoreFatto && !rumoreGuardia.stack.some(b => b.nome === 'indagine')) ripresa = { ora, base: rumoreGuardia.stack[0].chiave, n: rumoreGuardia.stack.length };
}
console.log(`giornata simulata in ${((Date.now() - t0) / 1000).toFixed(1)} s`);
for (const [ora, c] of Object.entries(istantanee)) console.log(ora.padEnd(6), Object.entries(c).map(([k, v]) => `${k} ${v}`).join(' · '));
console.log('pasti:', Object.entries(mangiato).map(([k, s]) => `${k} ${s.size}`).join(' · '), '| statistiche:', JSON.stringify(M.stats));
console.log('scorte a fine giornata:', JSON.stringify(M.scorte));
const nonCucina = R.detenuti.filter(d => !/cuoco|lavapiatti/.test(d.lavoro || '')).length;
for (const [k, s] of Object.entries(mangiato)) ok(s.size >= nonCucina - 1, `${k}: hanno mangiato in mensa ${s.size} detenuti su ${nonCucina}`);
ok(istantanee['11:00'] && istantanee['11:00'].aria >= 40, 'all’ora d’aria non sono tutti in cortile');
ok(istantanee['23:00'] && istantanee['23:00'].cella === R.detenuti.length, 'di notte non sono tutti in cella');
ok(rumoreGuardia, 'nessun agente è andato a controllare il rumore delle 09:10');
ok(ripresa && ripresa.base === rumoreBase && ripresa.n === 1, 'l’agente non ha ripreso la sua routine dopo il rumore: ' + JSON.stringify({ rumoreBase, ripresa }));
ok(M.stats.visite >= 3, 'meno di tre visite');
ok(M.visite.filter(v => v.chiusa).length === M.visite.length, 'qualche visita non si è chiusa: ' + M.visite.map(v => v.id + ':' + v.stato + (v.colloquio ? '+' : '')).join(' '));
ok(M.stats.bloccati === 0, `${M.stats.bloccati} volte qualcuno non ha trovato la strada`);
ok(M.stats.casse >= 20, 'scaricate solo ' + M.stats.casse + ' casse');
const err = M.logRighe.filter(r => r.tipo === 'errore');
for (const r of err.slice(0, 10)) console.log('  ', r.ora, r.testo);
console.log('\nregistro (rumore e visite):');
for (const r of M.logRighe.filter(r => r.tipo === 'rumore' || r.tipo === 'visita').slice(0, 30)) console.log('  ', r.ora, r.testo);

if (errori.length) { console.log('\nPROBLEMI:'); for (const e of errori) console.log(' -', e); process.exit(1); }
console.log('\ntutto a posto');
