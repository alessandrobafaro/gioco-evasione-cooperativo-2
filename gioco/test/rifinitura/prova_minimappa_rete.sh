#!/bin/bash
# La minimappa in rete (src/ui/hud/minimappa.gd): Anna ospita con A, Bruno entra con B. Ognuno guarda sulla propria
# minimappa il segnalino dell'altro (la posizione arriva dalla rete): stesso piano, poi B nel sotterraneo.
# Copioni in test/rifinitura/copioni/minimappa_*.gd (vedi test/gioco_base/attore_gioco.gd).
# Uso (da qualunque cartella): test/rifinitura/prova_minimappa_rete.sh     Esce con 0 se va tutto bene.

set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
godot --headless --import >/dev/null 2>&1

base="$(mktemp -d "${TMPDIR:-/tmp}/prova_minimappa.XXXXXX")"
porta=$((21000 + (RANDOM % 1000) * 7))
attore() {   # attore NOME COPIONE
	local n="$1" c="$2"
	timeout 240 godot --headless --path . -s res://test/gioco_base/attore_gioco.gd -- \
		--copione "res://test/rifinitura/copioni/$c.gd" --nome "$n" --dir "$base" --porta "$porta" --limite 180 >"$base/$n.log" 2>&1
	echo $? >"$base/uscita.$n"
}

attore Anna minimappa_ospite &
p1=$!
i=0; while [ ! -e "$base/aperto" ] && [ $i -lt 300 ]; do sleep 0.1; i=$((i + 1)); done
attore Bruno minimappa_cliente &
p2=$!
wait $p1 $p2

problemi=0
for n in Anna Bruno; do
	e="$(cat "$base/esito.$n" 2>/dev/null || echo "nessun esito")"
	u="$(cat "$base/uscita.$n" 2>/dev/null || echo "?")"
	grep -E "ok: .*minimappa|FALLITO" "$base/$n.log" | sed 's/^/    /'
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
echo "  (registri in $base)"
if [ $problemi = 0 ]; then echo "prova_minimappa_rete: tutto a posto"; exit 0; fi
echo "prova_minimappa_rete: $problemi problemi"
exit 1
