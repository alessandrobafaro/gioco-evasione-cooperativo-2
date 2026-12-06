#!/bin/bash
# Gli arredi che cambiano con l'ora in rete (src/arredi/tempo.gd): Anna ospita con A, Bruno entra con B prima della
# partita, Carla entra a partita iniziata. Il server mette due cartelli del pavimento bagnato (uno resta, uno asciuga
# dopo un minuto); tutti e tre annotano che cosa vedono (l'ora sugli orologi e dove puntano le lancette, la lavagna del
# menù, i cartelli disegnati e quelli dello stato) prima e dopo che il secondo asciuga, e confrontano le note: devono
# essere uguali (l'ora entro due minuti di gioco: ognuno rimette le lancette una volta al secondo).
# Copioni in test/arredi/copioni/tempo_*.gd (vedi test/gioco_base/attore_gioco.gd).
# Uso (da qualunque cartella): test/arredi/prova_tempo_rete.sh     Esce con 0 se va tutto bene.

set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
godot --headless --import >/dev/null 2>&1

base="$(mktemp -d "${TMPDIR:-/tmp}/prova_tempo_rete.XXXXXX")"
porta=$((21000 + (RANDOM % 1000) * 7))
attore() {   # attore NOME COPIONE
	local n="$1" c="$2"
	timeout 330 godot --headless --path . -s res://test/gioco_base/attore_gioco.gd -- \
		--copione "res://test/arredi/copioni/$c.gd" --nome "$n" --dir "$base" --porta "$porta" --limite 300 >"$base/$n.log" 2>&1
	echo $? >"$base/uscita.$n"
}

inizio=$(date +%s)
attore Anna tempo_ospite &
p1=$!
i=0; while [ ! -e "$base/aperto" ] && [ $i -lt 300 ]; do sleep 0.1; i=$((i + 1)); done
attore Bruno tempo_cliente &
p2=$!
attore Carla tempo_tardi &
p3=$!
wait $p1 $p2 $p3

problemi=0
for n in Anna Bruno Carla; do
	e="$(cat "$base/esito.$n" 2>/dev/null || echo "nessun esito")"
	u="$(cat "$base/uscita.$n" 2>/dev/null || echo "?")"
	grep -E "note [12]:" "$base/$n.log" | sed 's/^/    /'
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
echo "  ($(($(date +%s) - inizio)) s; registri e note in $base)"
if [ $problemi = 0 ]; then echo "prova_tempo_rete: tutto a posto"; exit 0; fi
echo "prova_tempo_rete: $problemi problemi"
exit 1
