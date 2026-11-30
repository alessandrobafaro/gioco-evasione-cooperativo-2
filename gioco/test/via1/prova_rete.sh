#!/bin/bash
# Prova a più processi della via 1 «Il cunicolo», tutta su questa macchina e senza
# schermo, con il gioco vero (giocatori, simulazione, edificio):
#   Anna ospita (server, A) e chiude l'acqua due volte e fa il buio; Bruno entra (client, B) e prende le chiavi del
#   tecnico, apre la porta del generatore con il fermaporta, rimette le chiavi, stende il tecnico; Carla entra dopo e
#   controlla di trovare la via com'è.
# Ogni processo è guidato da un copione in test/via1/copioni/ (vedi attore_gioco.gd) e scrive il suo esito.
# Uso (da qualunque cartella): test/via1/prova_rete.sh     Esce con 0 se va tutto bene.

set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
godot --headless --import >/dev/null 2>&1

base="$(mktemp -d "${TMPDIR:-/tmp}/prova_via1.XXXXXX")"
porta=$((21000 + (RANDOM % 1000) * 7))
attore() {   # attore NOME COPIONE
	local n="$1" c="$2"
	timeout 700 godot --headless ${VERBOSO:+--verbose} --path . -s res://test/gioco_base/attore_gioco.gd -- \
		--copione "res://test/via1/copioni/$c.gd" --nome "$n" --dir "$base" --porta "$porta" --limite 650 >"$base/$n.log" 2>&1
	echo $? >"$base/uscita.$n"
}

inizio=$(date +%s)
attore Anna server &
p1=$!
i=0; while [ ! -e "$base/aperto" ] && [ $i -lt 600 ]; do sleep 0.1; i=$((i + 1)); done
attore Bruno cliente &
p2=$!
attore Carla tardi &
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
if [ $problemi = 0 ]; then echo "prova_rete (via1): tutto a posto"; exit 0; fi
echo "prova_rete (via1): $problemi problemi"
exit 1
