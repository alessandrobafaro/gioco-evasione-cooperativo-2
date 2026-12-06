#!/bin/bash
# Gli oggetti che servono a giocare in rete (Gioco.lavagna, Gioco.rumorosi, Gioco.distrazioni; REGOLE.md «Gli oggetti
# che servono a giocare»):
#   Anna ospita (server, A; la simulazione ferma, così nessun agente rimette a posto le cose prima del tempo); Bruno
#   entra (client, B) e con i tasti veri legge la lavagna dei turni dal vetro del box (il riquadro con le ronde si apre
#   solo da lui, non da Anna), va addosso alla pila dei vassoi in mensa (cade per tutti: vassoi sparsi, niente
#   collisione, il suono, il messaggio a lui) e accende la radio della sala comune (la spia e la musica per tutti);
#   Carla entra a partita iniziata e trova la pila per terra e la radio accesa, senza la lavagna di Bruno aperta; la
#   legge anche lei (si apre da lei, non da Bruno); infine il server rimette su la pila e spegne la radio: tutti lo
#   vedono.
# Copioni in test/gioco_oggetti/copioni/rete_*.gd (vedi test/gioco_base/attore_gioco.gd).
# Uso (da qualunque cartella): test/gioco_oggetti/prova_rete.sh     Esce con 0 se va tutto bene.

set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
godot --headless --import >/dev/null 2>&1

base="$(mktemp -d "${TMPDIR:-/tmp}/prova_gioco_oggetti_rete.XXXXXX")"
porta=$((21000 + (RANDOM % 1000) * 7))
attore() {   # attore NOME COPIONE
	local n="$1" c="$2"
	timeout 420 godot --headless --path . -s res://test/gioco_base/attore_gioco.gd -- \
		--copione "res://test/gioco_oggetti/copioni/$c.gd" --nome "$n" --dir "$base" --porta "$porta" --limite 370 >"$base/$n.log" 2>&1
	echo $? >"$base/uscita.$n"
}

inizio=$(date +%s)
attore Anna rete_ospite &
p1=$!
i=0; while [ ! -e "$base/aperto" ] && [ $i -lt 300 ]; do sleep 0.1; i=$((i + 1)); done
attore Bruno rete_cliente &
p2=$!
attore Carla rete_tardi &
p3=$!
wait $p1 $p2 $p3

problemi=0
for n in Anna Bruno Carla; do
	e="$(cat "$base/esito.$n" 2>/dev/null || echo "nessun esito")"
	u="$(cat "$base/uscita.$n" 2>/dev/null || echo "?")"
	grep -E "ok: |FALLITO" "$base/$n.log" | grep -v -E "barriera|entra|è entrato|ha B|in partita|si carica|ospita sulla" | sed 's/^/    /'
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
if [ $problemi = 0 ]; then echo "prova_gioco_oggetti_rete: tutto a posto"; exit 0; fi
echo "prova_gioco_oggetti_rete: $problemi problemi"
exit 1
