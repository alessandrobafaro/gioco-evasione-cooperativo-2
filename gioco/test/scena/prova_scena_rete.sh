#!/bin/bash
# Le cose di tutti i giorni in rete (Gioco.scena, REGOLE.md «Le cose di tutti i giorni» e «Il rimprovero»):
#   Anna ospita (server, A); Bruno entra (client, B) e con i tasti veri apre il suo armadietto, accende la tv della
#   cella, si siede sullo sgabello; Carla entra a partita iniziata e trova tutto così; poi Bruno stacca l'estintore della
#   mensa, un agente lo vede e lo rimprovera: Anna e Carla vedono il fumetto, Bruno no (ha la frase nel riquadro), B in
#   cella, l'estintore di nuovo appeso; lo schermo si oscura solo da Bruno. Infine Bruno stacca il piede di porco dal
#   pannello dell'officina e lo porta nel corridoio dell'Ala D: un agente lo vede, Bruno ha la frase nel riquadro
#   («Con quello in mano dove credi di andare?…»), il perché sull'indicatore e la conseguenza tra i messaggi; Anna e
#   Carla vedono il fumetto; B in cella, la leva di nuovo sul pannello per tutti.
# Copioni in test/scena/copioni/rete_*.gd (vedi test/gioco_base/attore_gioco.gd).
# Uso (da qualunque cartella): test/scena/prova_scena_rete.sh     Esce con 0 se va tutto bene.

set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
godot --headless --import >/dev/null 2>&1

base="$(mktemp -d "${TMPDIR:-/tmp}/prova_scena_rete.XXXXXX")"
porta=$((21000 + (RANDOM % 1000) * 7))
attore() {   # attore NOME COPIONE
	local n="$1" c="$2"
	timeout 420 godot --headless --path . -s res://test/gioco_base/attore_gioco.gd -- \
		--copione "res://test/scena/copioni/$c.gd" --nome "$n" --dir "$base" --porta "$porta" --limite 370 >"$base/$n.log" 2>&1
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
	grep -E "ok: |FALLITO|il fumetto:" "$base/$n.log" | grep -v -E "barriera|entra|è entrato|ha B|in partita|si carica|ospita sulla" | sed 's/^/    /'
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
if [ $problemi = 0 ]; then echo "prova_scena_rete: tutto a posto"; exit 0; fi
echo "prova_scena_rete: $problemi problemi"
exit 1
