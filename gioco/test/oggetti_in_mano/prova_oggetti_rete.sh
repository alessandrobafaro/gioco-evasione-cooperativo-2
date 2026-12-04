#!/bin/bash
# Gli oggetti in mano agli NPC in rete: Anna ospita con A, Bruno entra con B. Dalle 06:50 alle 08:20 di gioco (la
# simulazione del server corre dieci volte più del vero, così la colazione arriva presto) ognuno annota a ogni stato
# della simulazione che cosa ha in mano ciascuno, con lo stato del piatto, e le scorte della mensa; Bruno guarda anche
# il suo mondo (i pezzi e le scorte che si vedono) e alla fine confronta le sue note con quelle di Anna, tempo per
# tempo: devono essere uguali.
# Copioni in test/oggetti_in_mano/copioni/rete_*.gd (vedi test/gioco_base/attore_gioco.gd).
# Uso (da qualunque cartella): test/oggetti_in_mano/prova_oggetti_rete.sh     Esce con 0 se va tutto bene.

set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
godot --headless --import >/dev/null 2>&1

base="$(mktemp -d "${TMPDIR:-/tmp}/prova_oggetti_rete.XXXXXX")"
porta=$((21000 + (RANDOM % 1000) * 7))
attore() {   # attore NOME COPIONE
	local n="$1" c="$2"
	timeout 300 godot --headless --path . -s res://test/gioco_base/attore_gioco.gd -- \
		--copione "res://test/oggetti_in_mano/copioni/$c.gd" --nome "$n" --dir "$base" --porta "$porta" --limite 240 >"$base/$n.log" 2>&1
	echo $? >"$base/uscita.$n"
}

attore Anna rete_ospite &
p1=$!
i=0; while [ ! -e "$base/aperto" ] && [ $i -lt 300 ]; do sleep 0.1; i=$((i + 1)); done
attore Bruno rete_cliente &
p2=$!
wait $p1 $p2

problemi=0
for n in Anna Bruno; do
	e="$(cat "$base/esito.$n" 2>/dev/null || echo "nessun esito")"
	u="$(cat "$base/uscita.$n" 2>/dev/null || echo "?")"
	grep -E "ok: |FALLITO|stati annotati|sul server:" "$base/$n.log" | grep -v -E "barriera|entra|è entrato|ha B|in partita|si carica|ospita sulla" | sed 's/^/    /'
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
echo "  (registri e note in $base)"
if [ $problemi = 0 ]; then echo "prova_oggetti_rete: tutto a posto"; exit 0; fi
echo "prova_oggetti_rete: $problemi problemi"
exit 1
