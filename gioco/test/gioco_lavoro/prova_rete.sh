#!/bin/bash
# Prova del turno di lavoro in rete, tre processi senza schermo su questa macchina (vedi lavoro_in_rete.gd):
#   server (ospita, A) · uno (entra prima dell'inizio, B: invitato, poi rimandato in lavanderia) · tardi (entra a
#   partita iniziata e prende C: lo stato "lavoro/<P>" e il HUD).
# Uso (da qualunque cartella): test/gioco_lavoro/prova_rete.sh     Esce con 0 se va tutto bene.
set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
[ -d .godot/imported ] || godot --headless --import >/dev/null 2>&1
d="$(mktemp -d "${TMPDIR:-/tmp}/prova_lavoro.XXXXXX")"
porta=$((21000 + (RANDOM % 1000) * 7))
attore() {
	timeout 300 godot --headless --path . -s res://test/gioco_lavoro/lavoro_in_rete.gd -- --ruolo "$1" --dir "$d" --porta $porta \
		>"$d/$1.log" 2>&1
	echo $? >"$d/uscita.$1"
}
inizio=$(date +%s)
attore server &
s=$!
attore uno &
u=$!
attore tardi &
t=$!
wait $s $u $t
problemi=0
for r in server uno tardi; do
	e="$(cat "$d/esito.$r" 2>/dev/null || echo "nessun esito")"
	if [ "$e" = "OK" ]; then echo "  $r: OK"; else echo "  $r: FALLITO"; echo "$e" | sed 's/^/      /'; problemi=1; fi
	if grep -q -E "SCRIPT ERROR|^ERROR: .*\.gd" "$d/$r.log"; then
		echo "  $r: errori nel registro:"; grep -A2 -E "SCRIPT ERROR|^ERROR: .*\.gd" "$d/$r.log" | head -20 | sed 's/^/      /'; problemi=1
	fi
done
grep -h -E "HUD|frase:" "$d/uno.log" | sed 's/^/  /'
echo "  ($(($(date +%s) - inizio)) s; registri in $d)"
[ $problemi = 0 ] && echo "prova_rete (lavoro): tutto a posto" || echo "prova_rete (lavoro): problemi"
exit $problemi
