#!/bin/bash
# Prova il collegamento via internet: accende su questa macchina il programma di tramite/ (nell'ambiente di prova di
# Cloudflare, wrangler) e ci fa passare
#   1. due ENet veri con la linea che cade a metà (prova_linea_tramite.gd);
#   2. la partita a quattro di prova_multi.sh, con tutti che entrano con il codice della stanza;
#   3. con --intera, anche la via di fuga intera con il gioco vero (test/collaudo/prova_rete_intera.sh: molti minuti).
# Vuole Node 22 e, la prima volta, internet per scaricare wrangler (in tramite/node_modules, fuori dal repository).
# Se wrangler non si può installare la prova si salta e lo dice.
# Uso (da qualunque cartella): bash test/rete/prova_tramite.sh [--intera]     Esce con 0 se va tutto bene.

set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
[ -d .godot/imported ] || godot --headless --import >/dev/null 2>&1

if [ ! -x ../tramite/node_modules/.bin/wrangler ]; then
	(cd ../tramite && npm install --no-audit --no-fund >/dev/null 2>&1)
fi
if [ ! -x ../tramite/node_modules/.bin/wrangler ]; then
	echo "prova_tramite: SALTATA, wrangler non si installa (npm install in tramite/)"; exit 0
fi
unset HTTPS_PROXY HTTP_PROXY https_proxy http_proxy      # tutto resta su 127.0.0.1

porta=$((28000 + RANDOM % 1000))
registro="$(mktemp "${TMPDIR:-/tmp}/tramite.XXXXXX")"
(cd ../tramite && WRANGLER_SEND_METRICS=false exec setsid node_modules/.bin/wrangler dev --ip 127.0.0.1 --port $porta) >"$registro" 2>&1 &
programma=$!
trap 'kill -- -$programma 2>/dev/null; wait $programma 2>/dev/null' EXIT
i=0; until curl -s "http://127.0.0.1:$porta/" | grep -q "acceso" || [ $i -ge 60 ]; do sleep 0.5; i=$((i + 1)); done
[ $i -lt 60 ] || { echo "prova_tramite: il programma non si accende"; tail -20 "$registro"; exit 1; }

falliti=0
timeout 120 godot --headless --path . -s res://test/rete/prova_linea_tramite.gd -- --verso "127.0.0.1:$porta" || falliti=$((falliti + 1))
bash test/rete/prova_multi.sh --solo-ospitata --tramite "http://127.0.0.1:$porta" || falliti=$((falliti + 1))
if [ "${1:-}" = "--intera" ]; then
	TRAMITE="http://127.0.0.1:$porta" bash test/collaudo/prova_rete_intera.sh || falliti=$((falliti + 1))
fi
[ $falliti = 0 ] && { echo "prova_tramite: tutto a posto"; exit 0; }
echo "prova_tramite: $falliti prove fallite (registro del programma: $registro)"
exit 1
