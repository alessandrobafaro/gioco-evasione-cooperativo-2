// Quello che il gioco (gioco/) ha aggiunto all'edificio e che le tavole devono far vedere:
//  - le inferriate fra i corridoi e le stanze (inferriate.js): da lì si vede dentro, e si è visti;
//  - gli estintori appesi al muro e i cestini (gioco/dati/arredi.json, voci con fonte "aggiunto"): le cose di tutti i
//    giorni che si possono prendere e usare (gioco/REGOLE.md, «Le cose di tutti i giorni»).
// Sono solo segni sul disegno: la geometria delle piante (p.geo), da cui esporta-godot.js ricava gioco/dati/piante.json
// e su cui cammina la simulazione delle routine, non cambia.
const fs = require('fs');
const path = require('path');
const Inferriate = require('./inferriate.js');

const file = path.join(__dirname, '..', 'gioco', 'dati', 'arredi.json');
const arredi = fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, 'utf8')) : [];
const SEGNI = arredi.filter(o => o.fonte === 'aggiunto' && /^(staffa_estintore|cestino)_/.test(o.id))
  .map(o => ({ piano: o.piano, x: o.x, y: o.y, cls: o.id.startsWith('cestino') ? 'bin' : 'ext' }));

// piano: "s", "pt", "p1"
function disegna(piano, p) {
  Inferriate.disegna(piano, p);
  for (const s of SEGNI) if (s.piano === piano) p.segno(s.x, s.y, s.cls === 'bin' ? 0.17 : 0.13, s.cls);
}

// le voci di legenda, per gen2.js e gen3.js (leg = la loro funzione che scrive una voce)
const legenda = leg => [
  leg('<rect class="wall" x="2" y="10" width="14" height="6"/><rect class="wall" x="40" y="10" width="14" height="6"/><rect class="win inf" x="16" y="10" width="24" height="6"/><g class="bars"><line x1="18" y1="13" x2="38" y2="13"/><circle cx="18" cy="13" r="1.5"/><circle cx="24.7" cy="13" r="1.5"/><circle cx="31.3" cy="13" r="1.5"/><circle cx="38" cy="13" r="1.5"/></g>', 'Inferriata sul corridoio: si vede dentro, non si passa'),
  leg('<rect class="wall" x="2" y="10" width="14" height="6"/><rect class="wall" x="40" y="10" width="14" height="6"/><rect class="win inf alta" x="16" y="10" width="24" height="6"/>', 'Feritoia alta: non si vede dentro'),
  leg('<circle class="ext" cx="18" cy="13" r="4"/><circle class="bin" cx="38" cy="13" r="5"/>', 'Estintore · cestino'),
];

module.exports = { disegna, legenda, SEGNI };
