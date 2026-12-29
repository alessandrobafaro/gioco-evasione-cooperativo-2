#!/bin/bash
# Collaudo in rete della via 1 «Il cunicolo» intera, su questa macchina e senza schermo, con il gioco vero:
#   Anna ospita (server) e gioca A, e B con Tab; Bruno (client) gioca C; Carla (client) gioca D. Fanno insieme i passi
#   1–4, 9–18 fino alla vittoria vista da tutti e tre; il chiusino del cunicolo (passo 17) lo sollevano Bruno e Carla,
#   ognuno tenendo premuto E sul suo computer. I passi 5–8 li prova test/via1/prova_rete.sh.
# Ogni processo è guidato da un copione in test/collaudo/copioni/ (vedi test/gioco_base/attore_gioco.gd).
# Con TRAMITE=http://127.0.0.1:8787 passano dal programma di tramite/ in ascolto lì (vedi test/rete/prova_tramite.sh).
# Uso (da qualunque cartella): bash test/collaudo/prova_rete_intera.sh     Esce con 0 se va tutto bene.

set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
godot --headless --import >/dev/null 2>&1

base="$(mktemp -d "${TMPDIR:-/tmp}/prova_intera.XXXXXX")"
porta=$((21000 + (RANDOM % 1000) * 7))
attore() {   # attore NOME COPIONE
	local n="$1" c="$2"
	timeout 2000 godot --headless ${VERBOSO:+--verbose} --path . -s res://test/gioco_base/attore_gioco.gd -- \
		--copione "res://test/collaudo/copioni/$c.gd" --nome "$n" --dir "$base" --porta "$porta" --limite 1900 ${TRAMITE:+--tramite "$TRAMITE"} >"$base/$n.log" 2>&1
	echo $? >"$base/uscita.$n"
}

inizio=$(date +%s)
attore Anna anna &
p1=$!
attore Bruno bruno &
p2=$!
attore Carla carla &
p3=$!
wait $p1 $p2 $p3

problemi=0
for n in Anna Bruno Carla; do
	e="$(cat "$base/esito.$n" 2>/dev/null || echo "nessun esito")"
	u="$(cat "$base/uscita.$n" 2>/dev/null || echo "?")"
	if [ "$e" = "OK" ]; then
		echo "  $n: OK (uscita $u)"
	else
		echo "  $n: FALLITO (uscita $u)"; echo "$e" | sed 's/^/      /'
		problemi=$((problemi + 1))
	fi
	if grep -q -E "SCRIPT ERROR" "$base/$n.log" 2>/dev/null; then
		echo "  $n: errori di script nel registro:"; grep -A2 -E "SCRIPT ERROR" "$base/$n.log" | head -20 | sed 's/^/      /'
		problemi=$((problemi + 1))
	fi
done
echo "  ($(($(date +%s) - inizio)) s; registri in $base)"
if [ $problemi = 0 ]; then echo "prova_rete_intera: tutto a posto"; exit 0; fi
echo "prova_rete_intera: $problemi problemi"
exit 1
