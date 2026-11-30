// Pagina 5: routine di detenuti e agenti, con il simulatore sopra le piante di gen2.js.
// Tutto il testo delle tabelle viene da routine/dati.js, lo stesso file che muove la simulazione.
const fs = require('fs');
const path = require('path');
const { esc, publish } = require('./lib.js');
const { floors } = require('./gen2.js');
const R = require('./routine/dati.js');

const leggi = f => fs.readFileSync(path.join(__dirname, f), 'utf8');
const hhmm = s => { const [h, m] = s.split(':').map(Number); return h * 60 + m; };
const durata = (da, a) => (hhmm(a) - hhmm(da) + 1440) % 1440;
const sec = d => Array.isArray(d) ? (d[0] === d[1] ? `${d[0]} s` : `${String(d[0]).replace('.', ',')}–${String(d[1]).replace('.', ',')} s`) : d === 'resto' ? 'per il resto dell’attività' : '';
const fasciaNome = id => { const f = R.fasce.find(x => x.id === id); return f ? f.nome : id; };
const fasciaOre = id => { const f = R.fasce.find(x => x.id === id); return f ? `${f.da}–${f.a}` : ''; };
const nomeLuogo = id => id === 'cella.letto' ? 'la propria branda' : (R.luoghi[id] ? R.luoghi[id].nome : id);
const SCORTE = { piattiPuliti: 'pila dei piatti puliti', banco: 'banco', carrello: 'carrello dei vassoi', sporchi: 'vassoi sporchi in cucina', furgone: 'casse del furgone', viveri: 'dispensa', deposito: 'deposito', scivolo: 'sacchi sotto lo scivolo', biancheria: 'biancheria pulita', clienti: 'clienti allo spaccio', montacarichi: 'casse nel montacarichi' };

/* ---------------- geometria per il simulatore ---------------- */
const GEO = {}; for (const f of floors) { const g = f.p.geo; GEO[f.id] = { walls: g.walls, ops: g.ops, furn: g.furn, circ: g.circ, zones: g.zones, cams: g.cams }; }
const p0 = floors[0].p;
const SCALA = { W: p0.W, H: p0.Hpx, ml: p0.ml, mt: p0.mt, S: p0.S };
const piante = Object.keys(R.livelli).map(k => {
  const f = floors.find(x => x.id === R.livelli[k].pianta);
  return `<div class="sim-piano" data-piano="${k}"${k === 'pt' ? '' : ' hidden'}>${f.svg}</div>`;
}).join('');

/* ---------------- passi in HTML ---------------- */
function passi(lista) {
  return `<ol class="passi">${lista.map(p => {
    if (p.ramo) return `<li class="ramo"><ul>${p.ramo.map(r => `<li><b class="se">${r.se ? 'Se ' + esc(r.nome) : 'Altrimenti (' + esc(r.nome) + ')'}</b>${passi(r.passi)}</li>`).join('')}</ul></li>`;
    const fai = Array.isArray(p.fai) ? p.fai.join(', oppure ') : p.fai;
    const note = [];
    if (p.prendi) note.push(`prende da: ${SCORTE[p.prendi] || p.prendi}${p.quanti ? ` (fino a ${p.quanti})` : ''}${p.seVuoto ? ', se è vuota salta' : ', se è vuota aspetta'}`);
    if (p.prendiTutto) note.push(`prende tutto: ${SCORTE[p.prendiTutto]}`);
    if (p.metti) note.push(`aggiunge a: ${SCORTE[p.metti] || p.metti}`);
    if (p.mettiTutto) note.push(`scarica in: ${SCORTE[p.mettiTutto]}`);
    if (p.coda) note.push('se è occupato aspetta in fila');
    if (p.via) note.push('passa dal ' + p.via.map(v => R.collegamenti.find(c => c.id === v).nome).join(', '));
    if (p.bagna) note.push('lascia il pavimento bagnato');
    if (p.inizioTurno) note.push('solo a inizio turno');
    if (p.cliente) note.push('aspetta lo spesino, al massimo 45 s');
    if (p.servi) note.push('serve il primo cliente al banco');
    const dove = p.percorso ? `percorso: ${p.percorso === 'settore' ? 'il suo settore' : esc(R.percorsi[p.percorso].nome)}` : esc(nomeLuogo(p.vai));
    return `<li><span class="dove">${dove}</span> <span class="fai">${esc(fai)}</span>${p.durata ? ` <span class="dur">${sec(p.durata)}</span>` : p.giri ? ` <span class="dur">${p.giri[0]}–${p.giri[1]} giri</span>` : ''}${note.length ? `<span class="nota">${esc(note.join(' · '))}</span>` : ''}</li>`;
  }).join('')}</ol>`;
}
const fmtM = m => String(Math.floor(m / 60)).padStart(2, '0') + ':' + String(m % 60).padStart(2, '0');
function quando(t) {
  const parti = t.fasce.map(id => {
    const f = R.fasce.find(x => x.id === id);
    if (f.tipo === 'pasto' || f.tipo === 'conta') return f.nome.toLowerCase();
    const da = Math.max(hhmm(f.da), t.da ? hhmm(t.da) : 0), a = Math.min(hhmm(f.a), t.a ? hhmm(t.a) : 1440);
    return fmtM(da) + '–' + fmtM(a);
  });
  let txt = parti.join(', ');
  if (t.finoA != null) txt += `, fino a ${-t.finoA} minuti dalla fine`;
  if (t.ultimi != null) txt += `, negli ultimi ${t.ultimi} minuti`;
  if (t.nota) txt += ', ' + t.nota;
  return esc(txt.charAt(0).toUpperCase() + txt.slice(1));
}
const num = v => String(v).replace('.', ',');

/* ---------------- orario ---------------- */
const attive = R.fasce.filter(f => f.id !== 'notte');
const BREVI = { sveglia: 'Conta', colazione: 'Colazione', mattina: 'Lavoro', aria: 'Aria', mattina2: '', pranzo: 'Pranzo', conta: 'Conta', pomeriggio: 'Lavoro e visite', sera: '', cena: 'Cena', serale: 'Sezione', chiusura: '' };
const T0 = hhmm('07:00'), TT = durata('07:00', '21:30');
const striscia = attive.map(f => `<div class="seg t-${f.tipo}" style="flex:${durata(f.da, f.a)}" title="${esc(f.nome)} ${f.da}–${f.a}"><span>${esc(BREVI[f.id] || '')}</span></div>`).join('');
const tacche = [7, 9, 11, 13, 15, 17, 19, 21].map(h => `<span style="left:${((h * 60 - T0) / TT * 100).toFixed(2)}%">${String(h).padStart(2, '0')}</span>`).join('');
const agentiPerFascia = id => R.agenti.flatMap(g => (g.orario || []).filter(o => o.fasce && o.fasce.includes(id) && !o.se).map(o => `${g.nome}: ${o.compito.tipo === 'ronda' ? R.percorsi[o.compito.percorso].nome.toLowerCase() : o.compito.tipo}`));
const breveOrario = o => o.compito.tipo === 'pausa' ? 'in pausa' : o.compito.tipo === 'pranzo' ? 'a pranzo' : o.compito.fai || compito(o.compito).toLowerCase();
const orarioRighe = R.fasce.map(f => {
  const ag = agentiPerFascia(f.id).concat(R.agenti.flatMap(g => (g.orario || []).filter(o => o.da && hhmm(o.da) >= hhmm(f.da) && hhmm(o.da) < hhmm(f.a)).map(o => `${o.da} ${g.nome} ${breveOrario(o)}`)));
  const visite = f.id === 'pomeriggio' ? `Visite ${R.visite.orario.join('–')}. ` : '';
  const furgone = R.furgone.consegne.filter(([o]) => hhmm(o) >= hhmm(f.da) && hhmm(o) < hhmm(f.a)).map(([o, n]) => `furgone alle ${o} (${n} casse)`);
  return `<tr class="t-${f.tipo}"><th scope="row"><span class="ore">${f.da}–${f.a}</span>${esc(f.nome)}</th><td>${esc(f.detenuti)}${furgone.length ? ' <span class="nota">' + esc(furgone.join(', ')) + '</span>' : ''}</td><td>${esc(visite)}${ag.length ? esc(ag.join(' · ')) : '<span class="muto">Ronde e posti di sempre.</span>'}</td></tr>`;
}).join('');

/* ---------------- mansioni ---------------- */
const mansioni = Object.entries(R.mansioni).map(([id, m]) => {
  const chi = R.detenuti.filter(d => d.lavoro === id).map(d => `${d.nome} (${d.cella})`).join(', ');
  const turni = m.turni.map(t => `<tr><td>${quando(t)}</td><td>${esc(m.cicli[t.ciclo].nome)}</td></tr>`).join('');
  const cicli = Object.entries(m.cicli).map(([cid, c]) => `<section class="ciclo"><h4>${esc(c.nome)}<span>in loop</span></h4>${passi(c.passi)}${c.passi === m.cicli[cid].passi && m.cicli[cid].fine ? `<p class="nota">A fine turno: ${esc(nomeLuogo(m.cicli[cid].fine.vai))}, ${esc(m.cicli[cid].fine.fai)}.</p>` : ''}${id === 'pulizie' ? `<p class="nota">Settori: ${m.settori.map(s => esc(R.percorsi[s].nome)).join(' · ')}, uno per addetto.</p>` : ''}</section>`).join('');
  return `<article class="mansione" id="m-${id}"><header><h3>${esc(m.nome)}</h3><p>${esc(m.dove)} · ${m.posti} ${m.posti === 1 ? 'posto' : 'posti'}</p></header>
  <p class="chi">${esc(chi)}</p>
  <table class="mini"><thead><tr><th scope="col">Quando</th><th scope="col">Che cosa fa</th></tr></thead><tbody>${turni}</tbody></table>
  ${cicli}</article>`;
}).join('');

/* ---------------- tempo libero e aria ---------------- */
const quandoLib = a => [...new Set(a.fasce.map(f => f === 'sezione' ? 'la sera in sezione' : f === 'pasto' ? 'attorno al proprio turno in mensa' : 'di giorno'))].join(', ');
const libRighe = R.tempoLibero.map(a => `<tr><th scope="row">${esc(a.nome)}</th><td>${esc(a.dove)}</td><td>${esc(quandoLib(a))}${a.a ? ', fino alle ' + a.a : ''}${a.aperto ? ', solo se lo spesino è al banco' : ''}</td><td class="num">${a.minuti[0]}–${a.minuti[1]}′</td><td class="num">${num(a.peso)}</td><td>${esc(Object.entries(a.gusti || {}).map(([g, v]) => `${g} ×${v}`).join(', '))}</td><td>${passi(a.passi)}</td></tr>`).join('');
const ariaRighe = R.aria.map(a => `<tr><th scope="row">${esc(a.nome)}</th><td class="num">${a.minuti[0]}–${a.minuti[1]}′</td><td class="num">${num(a.peso)}</td><td>${esc(Object.entries(a.gusti || {}).map(([g, v]) => `${g} ×${v}`).join(', '))}</td><td>${a.passi ? passi(a.passi) : `<p class="nota">${esc(a.descr)}</p>`}</td></tr>`).join('');

/* ---------------- agenti ---------------- */
const compito = c => c.tipo === 'posto' ? (c.fai ? c.fai.charAt(0).toUpperCase() + c.fai.slice(1) + ' (' + nomeLuogo(c.luogo) + ')' : 'Fermo: ' + nomeLuogo(c.luogo)) : c.tipo === 'ronda' ? R.percorsi[c.percorso].nome : c.tipo === 'pranzo' ? 'Pranzo nella sala ristoro' : 'Pausa nella sala ristoro';
const agRighe = R.agenti.map(g => `<tr><th scope="row">${esc(g.nome)}</th><td>${esc(g.ruolo)}</td><td>${esc(compito(g.base))}</td><td>${(g.orario || []).map(o => `<span class="var">${esc((o.fasce ? o.fasce.map(fasciaNome).join(', ') : o.da + '–' + o.a) + (o.nota ? ', ' + o.nota : ''))}: ${esc(compito(o.compito))}</span>`).join('') || '<span class="muto">sempre uguale</span>'}</td><td class="c">${g.base.reagisce ? '<span class="pill si">va a vedere</span>' : '<span class="pill no">' + (g.base.telecamere ? 'manda una pattuglia' : 'chiama via radio') + '</span>'}</td></tr>`).join('');
const rondeHtml = Object.entries(R.percorsi).filter(([id]) => R.agenti.some(g => [g.base, ...(g.orario || []).map(o => o.compito)].some(c => c.percorso === id))).map(([id, p]) => {
  const piani = [...new Set(p.tappe.map(t => R.livelli[t[0]].nome))].join(', ');
  const soste = p.tappe.filter(t => t[3]).length;
  return `<li><b>${esc(p.nome)}</b><span class="nota">${esc(piani)} · ${p.tappe.length} tappe, ${soste} soste</span></li>`;
}).join('');

/* ---------------- reazioni e visite ---------------- */
const prioRighe = R.priorita.map(p => `<tr><td class="num">${p.livello}</td><th scope="row">${esc(p.nome)}</th><td>${esc(p.esempi)}</td></tr>`).join('');
const rumoriRighe = R.rumori.map(r => `<tr><th scope="row">${esc(r.nome)}</th><td class="num">${r.raggio} m</td><td class="num">${r.agenti}</td></tr>`).join('');
const visitePassi = R.visite.passi.map(([chi, cosa]) => `<li><b>${esc(chi)}</b> ${esc(cosa)}</li>`).join('');

/* ---------------- agganci ---------------- */
const pause = R.agenti.flatMap(g => (g.orario || []).filter(o => o.compito.tipo === 'pausa').map(o => ({ g, o }))).sort((a, b) => hhmm(a.o.da) - hhmm(b.o.da));
const agganci = [
  `Un visitatore toglie due pattuglie per tutto il colloquio (${R.visite.durata} minuti al tavolo) più il tempo per andare a prendere il detenuto e perquisirlo due volte: di solito quaranta minuti di gioco o più. Un complice che chiede un colloquio svuota due giri di ronda.`,
  'Il rumore arriva a chi è vicino a piedi, non in linea d’aria. Un oggetto lanciato dietro un muro pieno può non sentirlo nessuno; lo stesso oggetto in corridoio richiama la pattuglia dall’altra parte dell’ala.',
  'Chi va a controllare un rumore lascia la ronda o il presidio e ci torna da solo, dalla tappa a cui stava andando. Due rumori vicini spostano la stessa guardia, non ne chiamano un’altra: per tirarne fuori due ci vuole un oggetto rumoroso o due punti lontani.',
  'Gli agenti ai posti fissi (box, sala controllo, TVCC, portineria, altane) non si muovono per un rumore: chiamano via radio e mandano la pattuglia libera più vicina, che arriva dalla sua ronda.',
  `L’agente dell’isolamento invece esce a vedere, ma non si allontana più di ${R.agenti.find(g => g.vicino).vicino} metri: si ferma a metà corridoio, guarda e torna al posto. Dalla grata vede il corridoio di servizio.`,
  'Dalle 13 alle 14 il portiere pranza al primo piano, nella sala ristoro: il pranzo se lo porta da casa e lo tiene nel frigorifero. In portineria c’è la pattuglia delle Ali C e D, e per un’ora le Ali C e D restano senza ronda.',
  'La ronda delle Ali C e D sale anche al primo piano: passa davanti alla sala ristoro e poi gira l’angolo verso gli uffici dell’Ala D. Fra un passaggio e l’altro il corridoio degli agenti resta vuoto.',
  'Un rumore nel campo di una telecamera fa partire una pattuglia anche se nessuno lo ha sentito, ma solo se l’agente del TVCC è seduto al suo posto.',
  `Pause nella sala ristoro, venti minuti ciascuna: ${pause.map(({ g, o }) => `${o.da} ${g.nome}`).join(', ')}. In quel tempo il loro giro è scoperto.`,
  'Ora d’aria: tutti i detenuti sono in cortile, celle e sezione restano vuote e due agenti in più guardano il cortile. Le pattuglie delle Ali B e del sotterraneo continuano il loro giro.',
  'Il turno B aspetta in sezione mentre mangia il turno A: la sala comune e le docce sono piene proprio quando la mensa è piena.',
  'Il lavapiatti attraversa il corridoio dell’Ala B col carrello dei vassoi ogni volta che in mensa se ne sono accumulati sei: un passaggio prevedibile fra cucina e mensa.',
  `Dietro gli addetti alle pulizie il pavimento resta bagnato per ${Math.round(R.reazioni.pavimentoBagnato / R.tempo.secondiPerMinuto)} minuti di gioco: un buon posto per far scivolare o sentire chi corre.`,
  'Gli scaricatori non scendono nel sotterraneo, dove può stare solo chi ha la divisa della lavanderia: caricano le casse del deposito sul montacarichi. Quando il furgone riparte, i due della lavanderia le portano in deposito col carrello e l’agente del sotterraneo apre il gruppo elettrogeno e resta a guardare.',
  'Chi fa la doccia butta l’asciugamano nello scivolo; i lavoranti della lavanderia scendono a prenderlo nel sotterraneo. Lo scivolo è un percorso di oggetti fra due piani con orari leggibili.',
];

/* ---------------- legenda del simulatore ---------------- */
const cat = (k, nome, forma) => `<li data-cat="${k}"><svg viewBox="0 0 16 16" width="16" height="16" aria-hidden="true">${forma}</svg><span>${nome}</span><b>0</b></li>`;
const cerchio = v => `<circle cx="8" cy="8" r="5.5" style="fill:var(${v})"/>`;
const quadro = (v, cavo) => cavo ? `<rect x="3" y="3" width="10" height="10" style="fill:var(--sheet);stroke:var(${v});stroke-width:2.5"/>` : `<rect x="2.5" y="2.5" width="11" height="11" style="fill:var(${v})"/>`;
const legendaSim = [
  cat('lavoro', 'Al lavoro', cerchio('--c-lavoro')), cat('libero', 'Tempo libero', cerchio('--c-libero')), cat('pasto', 'In mensa', cerchio('--c-pasto')),
  cat('aria', 'Ora d’aria', cerchio('--c-aria')), cat('cella', 'In cella', cerchio('--c-cella')), cat('visita', 'Colloquio o scorta', `${cerchio('--c-visita')}`),
  cat('pattuglia', 'Agenti di pattuglia', quadro('--cam')), cat('posto', 'Agenti al posto fisso', quadro('--c-posto', true)), cat('indagine', 'Agenti su un rumore', quadro('--accent')),
  cat('pausa', 'Agenti in pausa', quadro('--c-pausa', true)), cat('visitatore', 'Visitatori', `<rect x="4" y="4" width="8" height="8" transform="rotate(45 8 8)" style="fill:var(--c-visita)"/>`),
].join('');

/* ---------------- pagina ---------------- */
const css = leggi('style.css') + '\n' + leggi('style2.css') + '\n' + leggi('routine/stile.css');
const nDet = R.detenuti.length, nLav = R.detenuti.filter(d => d.lavoro).length;
const html = `<title>Routine di detenuti e agenti</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Big+Shoulders+Display:wght@600;800&family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:wght@400;500;600&display=swap">
<style>
${css}
</style>
<div class="page">
<header class="top">
  <p class="eyebrow">Level design · escape room cooperativa per 4</p>
  <h1>Routine di detenuti e agenti</h1>
  <p class="lead">Che cosa fanno, ora per ora, i ${nDet} detenuti e i ${R.agenti.length} agenti del carcere a corte, e come cambiano idea quando succede qualcosa. Tutto quello che c’è in questa pagina viene da un solo file di dati, lo stesso che muove la simulazione qui sotto sulle piante dei quattro livelli.</p>
  <dl class="brief">
    <div><dt>Orario fisso</dt><dd>La giornata è divisa in ${R.fasce.length} fasce; ognuna dice a ciascuno che cosa fare. Un minuto di gioco dura ${R.tempo.secondiPerMinuto} secondi.</dd></div>
    <div><dt>Mansioni in loop</dt><dd>${nLav} lavoranti ripetono un ciclo di passi (prendi, porta, posa) che consuma e riempie scorte condivise: piatti, casse, biancheria.</dd></div>
    <div><dt>Interruzioni con ripresa</dt><dd>Un rumore, una visita o la curiosità si mettono sopra la routine; finito, la routine riparte dal passo in cui era.</dd></div>
    <div><dt>Visite</dt><dd>Quando arriva un visitatore le due pattuglie libere più vicine si fermano: una perquisisce il detenuto, l’altra controlla il visitatore.</dd></div>
  </dl>
</header>

<article class="sheet sim" id="sim">
  <header class="sheet-head"><span class="tavno">SIM</span><h2>La giornata, in movimento</h2><p class="meta">1 minuto di gioco = ${R.tempo.secondiPerMinuto} s · griglia di navigazione da 25 cm</p></header>
  <div class="sim-bar">
    <div class="sim-clock"><span id="sim-ora" class="orologio">10:44</span><span id="sim-fascia" class="fascia-now">Ora d’aria</span></div>
    <div class="seg" role="group" aria-label="Velocità">
      <button class="btn" type="button" data-vel="0" aria-pressed="false">Pausa</button><button class="btn" type="button" data-vel="1" aria-pressed="false">1×</button><button class="btn" type="button" data-vel="4" aria-pressed="true">4×</button><button class="btn" type="button" data-vel="16" aria-pressed="false">16×</button><button class="btn" type="button" data-vel="60" aria-pressed="false">60×</button>
    </div>
    <label class="vai"><span>Salta a</span><select id="sim-vai"><option value="">fascia…</option>${R.fasce.filter(f => f.id !== 'notte').map(f => `<option value="${f.da === '07:00' ? '07:01' : f.da}">${f.da} ${esc(f.nome)}</option>`).join('')}<option value="12:36">12:36 Pranzo, arriva il turno B</option><option value="14:34">14:34 Primo visitatore</option><option value="21:40">21:40 Notte</option></select></label>
    <div class="seg" role="group" aria-label="Piano">${['s', 'pt', 'p1', 't'].map(k => `<button class="btn" type="button" data-piano-btn="${k}" aria-pressed="${k === 'pt'}">${k === 'pt' ? 'PT' : k.toUpperCase()} <small>0</small></button>`).join('')}</div>
  </div>
  <div class="sim-bar sim-bar2">
    <div class="seg" role="group" aria-label="Oggetto da lanciare"><span class="seg-l">Clic sulla pianta lancia</span>${R.rumori.map(r => `<button class="btn" type="button" data-rumore="${r.id}" aria-pressed="${r.id === 'vassoio'}">${esc(r.nome)} · ${r.raggio} m</button>`).join('')}</div>
    <button class="btn accent" type="button" id="sim-visita">Arriva un visitatore</button>
    <button class="btn" type="button" id="sim-ronde" aria-pressed="false">Mostra le ronde</button>
  </div>
  <div class="sim-main">
    <div class="sim-pianta">${piante}<canvas id="sim-tela" aria-label="Persone sulla pianta: clic su una persona per seguirla, clic altrove per lanciare un oggetto rumoroso"></canvas></div>
    <aside class="sim-lato">
      <section class="sim-scheda" id="sim-scheda" hidden>
        <div class="sch-h"><h3 id="sim-nome"></h3><button class="btn mini" type="button" id="sim-chiudi">Chiudi</button></div>
        <p id="sim-ruolo" class="sch-ruolo"></p>
        <p class="sch-adesso"><span>Adesso</span><span id="sim-adesso"></span></p>
        <p class="sch-adesso"><span>Dove</span><span id="sim-dove"></span></p>
        <h4>Pila dei comportamenti</h4>
        <ol id="sim-pila" class="pila"></ol>
        <label class="segui"><input type="checkbox" id="sim-segui" checked> cambia piano con lui</label>
      </section>
      <section><h4>Chi c’è adesso</h4><ul class="conti">${legendaSim}</ul></section>
      <section class="sim-reg"><h4>Registro</h4><ol id="sim-log" class="log"></ol></section>
    </aside>
  </div>
  <p class="sim-nota">Clic su una persona per seguirla: il pannello mostra che cosa fa e la sua pila di comportamenti, la pianta il percorso che sta facendo. Clic in un punto vuoto per lanciare l’oggetto scelto: l’anello mostra il raggio massimo, ma il rumore si propaga solo a piedi, attraverso porte e corridoi. La simulazione parte alle 10:44, durante l’ora d’aria: “Salta a” la rifà partire da un’altra ora.</p>
</article>

<article class="sheet" id="orario">
  <header class="sheet-head"><span class="tavno">24 H</span><h2>Orario della giornata</h2><p class="meta">fasce dalle 07:00 alle 21:30 · poi notte</p></header>
  <div class="striscia-wrap" aria-hidden="true"><div class="striscia">${striscia}</div><div class="tacche">${tacche}</div></div>
  <div class="tab-wrap"><table class="tab"><thead><tr><th scope="col">Fascia</th><th scope="col">Detenuti</th><th scope="col">Agenti: che cosa cambia</th></tr></thead><tbody>${orarioRighe}</tbody></table></div>
  <div class="notes"><section><h3>Come si sceglie che cosa fare</h3><p>Ogni mezzo secondo il gioco guarda la fascia in corso e ricava per ciascuno la routine attesa. Per un lavorante vale prima la sua mansione, se quella fascia è nei suoi turni; poi la regola della fascia (conta, ora d’aria, pasto, socialità in sezione). Chi non lavora sceglie un’attività di tempo libero. Se la routine attesa cambia, quella vecchia finisce il passo in corso quando ha in mano qualcosa (un piatto, una cassa), altrimenti si ferma subito.</p></section>
  <section><h3>Turni in mensa</h3><p>Le celle da C1 a C12 mangiano nel turno A, all’inizio della fascia; le celle da C13 a C24 nel turno B, ${R.mensa.turni.B.ritardo.pranzo} minuti dopo a pranzo e a cena, ${R.mensa.turni.B.ritardo.colazione} a colazione. I quattro lavoranti di cucina mangiano in cucina a fine servizio. I giocatori stanno nelle celle C4 e C5 e mangiano con il turno A.</p></section></div>
</article>

<article class="sheet" id="mansioni">
  <header class="sheet-head"><span class="tavno">LAVORO</span><h2>Mansioni in loop</h2><p class="meta">${nLav} lavoranti · ${Object.keys(R.mansioni).length} mansioni</p></header>
  <div class="notes"><section><p>Ogni mansione è un ciclo di passi che si ripete per tutto il turno. Un passo dice dove andare, che cosa si vede fare e per quanto; può prendere o aggiungere qualcosa a una scorta condivisa. Se la scorta è vuota il lavorante aspetta, o sceglie il ramo alternativo: è così che la cucina dipende dai lavapiatti e gli scaricatori dal furgone. I posti (lavelli, sgabelli, docce) si prenotano quando si è a tre metri, così due persone non si fermano mai nello stesso punto.</p></section></div>
  <div class="mansioni">${mansioni}</div>
</article>

<article class="sheet" id="mensa">
  <header class="sheet-head"><span class="tavno">MENSA</span><h2>Il pasto in mensa</h2><p class="meta">${R.mensa.posti} sgabelli · ${R.mensa.scorte.piattiPuliti} piatti · banco da ${R.mensa.scorte.maxBanco} piatti</p></header>
  <div class="notes">
    <section><h3>Il detenuto</h3><ol class="seq">${R.mensa.passi.map(p => `<li>${esc(p)}</li>`).join('')}</ol></section>
    <section><h3>La cucina</h3><p>${esc(R.mensa.cuochi)}</p><p>Il tempo al tavolo è di ${R.mensa.mangiare.pranzo[0]}–${R.mensa.mangiare.pranzo[1]} secondi a pranzo e a cena, ${R.mensa.mangiare.colazione[0]}–${R.mensa.mangiare.colazione[1]} a colazione. Un agente presidia la mensa per tutta la fascia, alternando la sua postazione accanto alla porta a un giro fra i tavoli.</p><p>In prova, su una giornata intera, mangiano in mensa tutti i 40 detenuti che non lavorano in cucina a ogni pasto, e i piatti lavati pareggiano quelli serviti.</p></section>
  </div>
</article>

<article class="sheet" id="libero">
  <header class="sheet-head"><span class="tavno">LIBERO</span><h2>Tempo libero e ora d’aria</h2><p class="meta">attività scelte a caso, pesate sui gusti di ciascuno</p></header>
  <div class="notes"><section><p>“Di giorno” vuol dire 08:30–12:00 e 14:00–17:30, fuori dall’ora d’aria. Chi non lavora sceglie un’attività fra quelle aperte in quel momento; il peso dice quanto è probabile, il gusto del detenuto lo moltiplica (sportivo, socievole, lettore, solitario, commerciante). Chi ha appena fatto un’attività la sceglie di nuovo con un quarto della probabilità. La durata è in minuti di gioco; finita, se ne sceglie un’altra. La sala visite non si sceglie: ci si va quando arriva un visitatore.</p></section></div>
  <div class="tab-wrap"><table class="tab"><thead><tr><th scope="col">Attività</th><th scope="col">Dove</th><th scope="col">Quando</th><th scope="col">Durata</th><th scope="col">Peso</th><th scope="col">Gusti</th><th scope="col">Passi</th></tr></thead><tbody>${libRighe}</tbody></table></div>
  <h3 class="sub">Ora d’aria, ${R.fasce.find(f => f.id === 'aria').da}–${R.fasce.find(f => f.id === 'aria').a}</h3>
  <div class="notes"><section><p>Escono tutti, lavoranti compresi. Il cortile ha ora un campo da basket con due canestri, sette panche, due panche piane con il bilanciere e un telaio con tre sbarre per le trazioni: sono disegnati anche nelle tavole 1 e 2. Le panche piane e le sbarre hanno una fila; il basket si gioca a tutto campo da quattro giocatori in su.</p></section></div>
  <div class="tab-wrap"><table class="tab"><thead><tr><th scope="col">Attività</th><th scope="col">Durata</th><th scope="col">Peso</th><th scope="col">Gusti</th><th scope="col">Passi</th></tr></thead><tbody>${ariaRighe}</tbody></table></div>
</article>

<article class="sheet" id="agenti">
  <header class="sheet-head"><span class="tavno">AGENTI</span><h2>Agenti: posti, ronde, pause</h2><p class="meta">${R.agenti.length} agenti · ${R.agenti.filter(g => g.pattuglia).length} di pattuglia</p></header>
  <div class="tab-wrap"><table class="tab"><thead><tr><th scope="col">Agente</th><th scope="col">Ruolo</th><th scope="col">Compito di base</th><th scope="col">Cambi d’orario</th><th scope="col">Se sente un rumore</th></tr></thead><tbody>${agRighe}</tbody></table></div>
  <div class="notes">
    <section><h3>Ronde</h3><p>Una ronda è un giro di tappe; a certe tappe l’agente si ferma qualche secondo e guarda in una direzione precisa (dentro la cucina, nella baia, lungo il ballatoio). “Mostra le ronde” le disegna sulla pianta.</p></section>
    <section><h3>Pausa</h3><p>${esc(R.pausa.descr)}</p></section>
    <section><h3>Pranzo del portiere</h3><p>${esc(R.pranzo.descr)}</p></section>
  </div>
  <ul class="ronde">${rondeHtml}</ul>
</article>

<article class="sheet" id="reazioni">
  <header class="sheet-head"><span class="tavno">REAZIONI</span><h2>Routine dinamiche</h2><p class="meta">interruzioni a pila con priorità</p></header>
  <div class="notes">
    <section><h3>La pila</h3><p>Ogni persona ha una pila di comportamenti. In fondo sta la routine dell’orario; sopra si impilano le interruzioni. Un comportamento si impila solo se ha priorità più alta di quello in cima. Quando finisce si toglie, e quello di sotto riprende: se stava camminando ricalcola il percorso dal punto in cui si trova verso la stessa meta.</p>
    <div class="tab-wrap"><table class="tab"><thead><tr><th scope="col">Priorità</th><th scope="col">Comportamento</th><th scope="col">Esempi</th></tr></thead><tbody>${prioRighe}</tbody></table></div></section>
    <section><h3>Rumore</h3><p>${esc(R.reazioni.udito)}</p>
    <div class="tab-wrap"><table class="tab"><thead><tr><th scope="col">Oggetto</th><th scope="col">Si sente fino a</th><th scope="col">Agenti mandati</th></tr></thead><tbody>${rumoriRighe}</tbody></table></div>
    <ol class="seq">
      <li>Le pattuglie che lo sentono, ordinate per distanza a piedi: va la più vicina (le due più vicine per il bidone).</li>
      <li>L’agente corre sul punto, ispeziona ${R.reazioni.ispezione.punti} punti a meno di ${String(R.reazioni.ispezione.raggio).replace('.', ',')} m guardandosi intorno, poi torna alla sua routine.</li>
      <li>Se mentre controlla cade un altro rumore a meno di ${R.reazioni.unione} m, si sposta su quello invece di chiamare un secondo agente.</li>
      <li>${esc(R.reazioni.radio)}</li>
      <li>${esc(R.reazioni.telecamere.descr)}</li>
      <li>I detenuti a meno di ${R.reazioni.curiosita.raggio} m si girano verso il rumore per qualche secondo e poi continuano.</li>
    </ol>
    <p>${esc(R.reazioni.ripresa)}</p></section>
  </div>
</article>

<article class="sheet" id="visite">
  <header class="sheet-head"><span class="tavno">VISITE</span><h2>Protocollo delle visite</h2><p class="meta">${R.visite.orario.join('–')} · programmate alle ${R.visite.programmate.join(', ')} · colloquio di ${R.visite.durata} minuti</p></header>
  <div class="notes"><section><ol class="seq">${visitePassi}</ol></section>
  <section><h3>Le stanze</h3><p>Il visitatore percorre solo atrio, controllo visitatori e sala visite; non vede mai il corridoio dell’Ala D. Il detenuto passa dal corridoio alla stanza di perquisizione e da lì alla sala visite, dalla porta a sbarre. Il detenuto da visitare è uno qualunque che in quel momento non sia in mensa, in conta o già in colloquio: il suo agente lo va a prendere dove si trova, anche al primo piano o nel sotterraneo.</p><p>Se arriva un visitatore quando non ci sono due pattuglie libere, aspetta sulla panca dell’atrio. Fuori orario (notte e conte) la portineria lo rimanda indietro.</p></section></div>
</article>

<article class="sheet" id="agganci">
  <header class="sheet-head"><span class="tavno">GIOCO</span><h2>Agganci di gioco</h2><p class="meta">quello che i giocatori possono leggere e sfruttare</p></header>
  <div class="notes"><section><ol class="hooks">${agganci.map(a => `<li>${esc(a)}</li>`).join('')}</ol></section></div>
</article>

<article class="sheet" id="codice">
  <header class="sheet-head"><span class="tavno">CODICE</span><h2>Per chi programma il gioco</h2><p class="meta">strumenti/routine/</p></header>
  <div class="notes">
    <section><h3>File</h3><ul class="plain">
      <li><code>dati.js</code> orario, luoghi, mansioni, attività, agenti, ronde, rumori, visite. Si cambia qui.</li>
      <li><code>motore.js</code> navigazione e comportamenti. Gira nel browser e in Node.</li>
      <li><code>prova.js</code> controlla che ogni luogo sia raggiungibile e simula una giornata intera: pasti, ora d’aria, notte, un rumore, tre visite, il pranzo del portiere, chi scende nel sotterraneo, l’agente dell’isolamento.</li>
      <li><code>../gen5.js</code> rigenera questa pagina dagli stessi dati.</li>
    </ul></section>
    <section><h3>Come funziona</h3><p>Ogni piano è una griglia da 25 cm ricavata dai muri, dalle aperture e dagli arredi delle piante (tavoli, letti, banchi, macchine). Ci sono tre griglie per piano: gli agenti vanno ovunque, i detenuti non entrano nelle zone degli agenti, i visitatori stanno in atrio, controllo e sala visite. I percorsi si trovano con A* e si accorciano tagliando gli angoli; fra i piani si passa da scale e montacarichi, ognuno con il suo tempo e con chi lo può usare. Ogni comportamento è una coroutine: si scrive come una sequenza (“vai, aspetta, prendi”) e si ferma a ogni fotogramma, così la pila può sospenderlo e riprenderlo.</p></section>
    <section><h3>Semplificazioni</h3><p>Le persone non si scontrano fra loro: due che si incrociano si attraversano. Porte e cancelli sono sempre aperti per chi ha diritto di passare. I giocatori non sono simulati, le celle dell’isolamento sono vuote e il capo d’arte dell’officina non c’è. Dalle vie di fuga mancano anche il furgone che ritira le ceste della lavanderia e il controllo degli attrezzi di mezzogiorno. Nel gioco vero servono l’evitamento fra persone e le serrature comandate dalla sala controllo.</p></section>
  </div>
</article>
</div>
<script>
${leggi('arredi-cortile.js')}
${leggi('routine/dati.js')}
${leggi('routine/motore.js')}
window.GEO_PIANTE = ${JSON.stringify(GEO)};
window.SCALA_PIANTE = ${JSON.stringify(SCALA)};
${leggi('routine/interfaccia.js')}
</script>
`;
const out = path.join(__dirname, 'routine-detenuti-agenti.html');
fs.writeFileSync(out, html);
publish('5-routine-detenuti-agenti.html', html);
console.log('ok', out, html.length);
