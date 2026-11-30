#!/bin/bash
# Prova a più processi dei sistemi di base (oggetti, interazioni, porte, movimenti), tutta su questa macchina e senza
# schermo, con il gioco vero (giocatori, simulazione, edificio):
#   Anna ospita (server, A); Bruno entra (client, B) e prende, dà, posa, mette in un contenitore, apre una porta, manda
#   richieste false, viene buttato nello scivolo dal server e sale una scala a pioli; Carla entra a partita iniziata e
#   controlla di trovare tutto al suo posto.
# Ogni processo è guidato da un copione in test/gioco_base/copioni/ (vedi attore_gioco.gd) e scrive il suo esito.
# Uso (da qualunque cartella): test/gioco_base/prova_rete.sh     Esce con 0 se va tutto bene.

set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
godot --headless --import >/dev/null 2>&1

base="$(mktemp -d "${TMPDIR:-/tmp}/prova_gioco_base.XXXXXX")"
porta=$((21000 + (RANDOM % 1000) * 7))
attore() {   # attore NOME COPIONE
	local n="$1" c="$2"
	timeout 300 godot --headless ${VERBOSO:+--verbose} --path . -s res://test/gioco_base/attore_gioco.gd -- \
		--copione "res://test/gioco_base/copioni/$c.gd" --nome "$n" --dir "$base" --porta "$porta" >"$base/$n.log" 2>&1
	echo $? >"$base/uscita.$n"
}

inizio=$(date +%s)
attore Anna server &
p1=$!
i=0; while [ ! -e "$base/aperto" ] && [ $i -lt 300 ]; do sleep 0.1; i=$((i + 1)); done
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
if [ $problemi = 0 ]; then echo "prova_rete (gioco_base): tutto a posto"; exit 0; fi
echo "prova_rete (gioco_base): $problemi problemi"
exit 1
