#!/bin/bash
# Prova di rete dei suoni, a più processi su questa macchina, senza schermo e con il gioco vero. I suoni non si
# sentono (driver audio «Dummy»), ma ogni processo conta le sue richieste a Suoni (Suoni.registro):
#   Anna ospita (server, A); Bruno (client, B) apre la porta della biancheria con E, aspetta che si richiuda e prende
#   un oggetto; Carla (client, C) sta lì vicino. Tutti e tre devono avere gli stessi suoni (porta che si apre, porta
#   che si chiude, oggetto preso), una volta sola, nello stesso ordine e nello stesso posto (entro un metro).
#   Poi Dario entra a partita iniziata, con una porta tenuta aperta dal fermaporta: lo stato che riceve non suona,
#   lui non sente «entrare» chi c'era già, e gli altri tre sentono entrare lui una volta.
# I copioni sono in test/suoni/copioni/ (l'attore è test/gioco_base/attore_gioco.gd).
# Uso (da qualunque cartella): test/suoni/prova_suoni_rete.sh     Esce con 0 se va tutto bene.

set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
godot --headless --import >/dev/null 2>&1

base="$(mktemp -d "${TMPDIR:-/tmp}/prova_suoni_rete.XXXXXX")"
porta=$((22000 + (RANDOM % 1000) * 7))
attore() {   # attore NOME COPIONE
	local n="$1" c="$2"
	timeout 300 godot --headless ${VERBOSO:+--verbose} --path . -s res://test/gioco_base/attore_gioco.gd -- \
		--copione "res://test/suoni/copioni/$c.gd" --nome "$n" --dir "$base" --porta "$porta" --limite 280 >"$base/$n.log" 2>&1
	echo $? >"$base/uscita.$n"
}

inizio=$(date +%s)
attore Anna server &
p1=$!
i=0; while [ ! -e "$base/aperto" ] && [ $i -lt 300 ]; do sleep 0.1; i=$((i + 1)); done
attore Bruno cliente &
p2=$!
attore Carla altro &
p3=$!
attore Dario tardi &
p4=$!
wait $p1 $p2 $p3 $p4

problemi=0
for n in Anna Bruno Carla Dario; do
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
for n in Anna Bruno Carla; do
	[ -e "$base/suoni.$n.json" ] && echo "  suoni della scena per $n: $(cat "$base/suoni.$n.json")"
done
echo "  ($(($(date +%s) - inizio)) s; registri in $base)"
if [ $problemi = 0 ]; then echo "prova_suoni_rete: tutto a posto"; exit 0; fi
echo "prova_suoni_rete: $problemi problemi"
exit 1
