// Tramite: fa incontrare chi ospita una partita e i suoi amici quando i router non li lasciano collegare fra loro.
// Gira su Cloudflare Workers (piano gratuito). Ogni partita è una «stanza», un Durable Object con il nome del codice
// partita: chi ospita e gli amici aprono tutti una connessione WebSocket in uscita, che nessun router blocca, e la
// stanza passa i pacchetti dall'uno agli altri senza guardarci dentro. Gli amici non si parlano fra loro.
//
//   GET /                                              una riga che dice che il tramite è acceso
//   WS  /stanza/<CODICE>?ruolo=ospite&chiave=<segreto>  chi ospita: apre la stanza, o ci torna dopo un'interruzione
//   WS  /stanza/<CODICE>?ruolo=amico&chiave=<segreto>   chi entra: con la stessa chiave ritrova il suo numero
//
// Messaggi binari: uno o più pezzi [numero dell'amico: 1 byte][lunghezza: 2 byte, il più alto prima][pacchetto].
// Verso la stanza chi entra scrive 0 come numero; la stanza ci mette il suo. Messaggi di testo (JSON), solo dalla stanza:
//   a chi ospita {"t":"entrato","n":3,"nuovo":true} e {"t":"uscito","n":3};  a tutti {"t":"pronto"}
// Codici di chiusura: 4000 sostituito da una connessione nuova, 4001 chi ospita ha chiuso, 4003 stanza piena,
// 4004 nessuna partita con questo codice, 4009 codice già usato, 4010 messaggio sbagliato.
// L'altra metà è gioco/src/rete/tramite.gd: se cambia una cosa qui, cambia anche lì.
import { DurableObject } from 'cloudflare:workers';

const CODICE = /^[0-9A-HJKMNP-TV-Z]{6}$/;
const CHIAVE = /^[0-9a-f]{16,64}$/;
const MAX_AMICI = 7;                 // collegati insieme (ENet ne accetta 8 e manda il motivo del rifiuto ai di troppo)
const MAX_NUMERO = 250;
const MAX_MESSAGGIO = 512 * 1024;
const ATTESA_OSPITE = 60_000;        // ms: quanto la stanza aspetta che chi ospita torni dopo un'interruzione

export default {
  async fetch(richiesta, env) {
    const url = new URL(richiesta.url);
    const m = url.pathname.match(/^\/stanza\/([^/]+)$/);
    if (!m) {
      return new Response('Il tramite di Evasione è acceso.\n', { headers: { 'content-type': 'text/plain; charset=utf-8' } });
    }
    if (richiesta.headers.get('Upgrade')?.toLowerCase() !== 'websocket') return new Response('Serve un WebSocket.\n', { status: 426 });
    const ruolo = url.searchParams.get('ruolo');
    if (!CODICE.test(m[1]) || !CHIAVE.test(url.searchParams.get('chiave') ?? '') || !['ospite', 'amico'].includes(ruolo)) {
      return new Response('Richiesta sbagliata.\n', { status: 400 });
    }
    return env.STANZE.get(env.STANZE.idFromName(m[1])).fetch(richiesta);
  },
};

export class Stanza extends DurableObject {
  // Lo stato sta negli allegati delle connessioni e in `storage` (la chiave di chi ospita e i numeri dati agli amici):
  // così la stanza può addormentarsi e svegliarsi senza perdere niente.

  async fetch(richiesta) {
    const q = new URL(richiesta.url).searchParams;
    const chiave = q.get('chiave');
    const { 0: fuori, 1: dentro } = new WebSocketPair();
    const rifiuta = (codice, motivo) => {
      dentro.accept();
      dentro.close(codice, motivo);
      return new Response(null, { status: 101, webSocket: fuori });
    };
    const padrone = await this.ctx.storage.get('ospite');

    if (q.get('ruolo') === 'ospite') {
      if (padrone !== undefined && padrone !== chiave) return rifiuta(4009, 'codice già usato');
      for (const ws of this.ctx.getWebSockets('ospite')) this.congeda(ws, 4000, 'sostituito');
      await this.ctx.storage.put('ospite', chiave);
      await this.ctx.storage.deleteAlarm();
      this.ctx.acceptWebSocket(dentro, ['ospite']);
      dentro.serializeAttachment({ n: 0, chiave });
      dentro.send('{"t":"pronto"}');
      for (const ws of this.amici()) dentro.send(JSON.stringify({ t: 'entrato', n: ws.deserializeAttachment().n, nuovo: false }));
      return new Response(null, { status: 101, webSocket: fuori });
    }

    if (padrone === undefined) return rifiuta(4004, 'nessuna partita');
    for (const ws of this.amici()) {
      if (ws.deserializeAttachment().chiave === chiave) this.congeda(ws, 4000, 'sostituito');
    }
    const collegati = this.amici();
    if (collegati.length >= MAX_AMICI) return rifiuta(4003, 'stanza piena');
    const numeri = (await this.ctx.storage.get('numeri')) ?? {};
    const nuovo = numeri[chiave] === undefined;
    if (nuovo) {
      let n = 1 + Math.max(0, ...Object.values(numeri));
      if (n > MAX_NUMERO) {
        // numeri finiti: si riprende il più basso che nessuno sta usando
        const usati = new Set(collegati.map((ws) => ws.deserializeAttachment().n));
        for (n = 1; usati.has(n);) n++;
        for (const k of Object.keys(numeri)) if (numeri[k] === n) delete numeri[k];
      }
      numeri[chiave] = n;
      await this.ctx.storage.put('numeri', numeri);
    }
    this.ctx.acceptWebSocket(dentro, ['amico', `n${numeri[chiave]}`]);
    dentro.serializeAttachment({ n: numeri[chiave], chiave });
    this.aOspite(JSON.stringify({ t: 'entrato', n: numeri[chiave], nuovo }));
    dentro.send('{"t":"pronto"}');
    return new Response(null, { status: 101, webSocket: fuori });
  }

  webSocketMessage(ws, dati) {
    if (typeof dati === 'string') return;
    const io = ws.deserializeAttachment();
    if (!io || io.via) return;
    const b = new Uint8Array(dati);
    if (b.length > MAX_MESSAGGIO) return this.congeda(ws, 4010, 'messaggio troppo grande');
    const pezzi = new Map();                     // numero → [inizio, fine] dei pezzi, uniti se vengono di seguito
    for (let i = 0; i < b.length;) {
      const fine = i + 3 + (i + 3 <= b.length ? (b[i + 1] << 8) | b[i + 2] : Infinity);
      if (fine > b.length) return this.congeda(ws, 4010, 'messaggio sbagliato');
      if (io.n > 0) {
        b[i] = io.n;
      } else {
        const tratti = pezzi.get(b[i]) ?? [];
        const ultimo = tratti[tratti.length - 1];
        if (ultimo && ultimo[1] === i) ultimo[1] = fine;
        else tratti.push([i, fine]);
        pezzi.set(b[i], tratti);
      }
      i = fine;
    }
    if (io.n > 0) return this.aOspite(b);
    for (const [n, tratti] of pezzi) {
      let messaggio = b.subarray(...tratti[0]);
      if (tratti.length > 1) {
        messaggio = new Uint8Array(tratti.reduce((s, [da, a]) => s + a - da, 0));
        let p = 0;
        for (const [da, a] of tratti) {
          messaggio.set(b.subarray(da, a), p);
          p += a - da;
        }
      }
      for (const amico of this.ctx.getWebSockets(`n${n}`)) this.manda(amico, messaggio);
    }
  }

  async webSocketClose(ws, codice) {
    await this.uscito(ws, codice);
  }

  async webSocketError(ws) {
    await this.uscito(ws, 1006);
  }

  // chi ospita non è tornato in tempo
  async alarm() {
    if (this.ctx.getWebSockets('ospite').some((ws) => !ws.deserializeAttachment()?.via)) return;
    await this.sgombera();
  }

  async uscito(ws, codice) {
    const io = ws.deserializeAttachment();
    if (!io || io.via) return;                   // l'abbiamo congedata noi
    this.congeda(ws, 1000, '');
    if (io.n > 0) this.aOspite(JSON.stringify({ t: 'uscito', n: io.n }));
    else if (codice === 1000) await this.sgombera();
    else await this.ctx.storage.setAlarm(Date.now() + ATTESA_OSPITE);
  }

  async sgombera() {
    for (const ws of this.amici()) this.congeda(ws, 4001, 'chi ospita ha chiuso');
    await this.ctx.storage.deleteAlarm();
    await this.ctx.storage.deleteAll();
  }

  amici() {
    return this.ctx.getWebSockets('amico').filter((ws) => !ws.deserializeAttachment()?.via);
  }

  aOspite(messaggio) {
    for (const ws of this.ctx.getWebSockets('ospite')) this.manda(ws, messaggio);
  }

  manda(ws, messaggio) {
    if (ws.deserializeAttachment()?.via) return;
    try {
      ws.send(messaggio);
    } catch {
      // connessione appena caduta: se ne occupa webSocketClose
    }
  }

  // chiude una connessione e la segna: quello che ne arriva dopo non conta più
  congeda(ws, codice, motivo) {
    ws.serializeAttachment({ ...ws.deserializeAttachment(), via: true });
    try {
      ws.close(codice, motivo);
    } catch {
      // era già chiusa
    }
  }
}
