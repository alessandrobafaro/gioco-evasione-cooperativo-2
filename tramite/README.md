# Il tramite

Un programma piccolo che fa incontrare i giocatori quando i router di casa non li lasciano collegare fra loro. Gira su
[Cloudflare Workers](https://workers.cloudflare.com) nel piano gratuito: non c'è un server da affittare o da tenere acceso.
Passa i pacchetti da chi ospita agli amici e viceversa, senza guardarci dentro e senza conservarli.

Quello del gioco è già acceso: `https://evasione-tramite.evasione-gioco.workers.dev` (in `gioco/project.godot`,
`rete/tramite`). Non c'è niente da fare per giocare. Quello che segue serve a chi vuole il suo.

**Pubblicare una modifica** di `src/tramite.js`: `npm install --no-package-lock`, poi `npm run deploy` da questa cartella,
con l'accesso all'account Cloudflare del progetto. In una sessione di Claude nel cloud la chiave è un segreto di rete
dell'ambiente (`api.cloudflare.com`): `CLOUDFLARE_API_TOKEN=proxy-injected CLOUDFLARE_ACCOUNT_ID=… npx wrangler deploy`,
con l'id che dà `curl https://api.cloudflare.com/client/v4/accounts`.

Il gioco controlla il certificato del tramite con l'elenco di autorità di Mozilla in `gioco/src/rete/radici.crt` (dal
pacchetto Python `certifi`, licenza MPL 2.0) e non con quello di Windows, che su un PC può non averle ancora tutte.

## Accenderne un altro

[![Deploy to Cloudflare](https://deploy.workers.cloudflare.com/button)](https://deploy.workers.cloudflare.com/?url=https://github.com/alessandrobafaro/gioco-evasione-cooperativo-2/tree/main/tramite)

1. Premi il bottone, entra in Cloudflare (o crea un account gratuito) e conferma. Cloudflare chiede di collegare GitHub,
   perché mette lì una copia di questa cartella.
2. Alla fine dà un indirizzo tipo `https://evasione-tramite.NOME.workers.dev`. Aprendolo nel browser deve rispondere
   «Il tramite di Evasione è acceso».
3. Quell'indirizzo va in `gioco/project.godot`, sezione `[evasione]`, `rete/tramite="https://…"`; poi si esporta di nuovo il
   gioco. Tutti devono avere la versione nuova.

Dal computer si fa anche così, da questa cartella: `npm install`, `npx wrangler login`, `npm run deploy`.

## Quanto regge gratis

Cloudflare conta i messaggi in arrivo: 20 valgono una richiesta e ce ne sono 100.000 al giorno. Una partita in quattro ne usa
al massimo 18.000 l'ora, quindi almeno cinque ore al giorno in tutto. Finita la quota le partite via internet si fermano
fino alla mezzanotte UTC; non si paga niente.

## Provarlo

`bash gioco/test/rete/prova_tramite.sh` lo accende sul computer e ci fa passare una partita a quattro. Il formato dei messaggi
è in testa a `src/tramite.js`; l'altra metà è `gioco/src/rete/tramite.gd`: vanno cambiati insieme.
