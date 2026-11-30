#!/bin/bash
# Prova delle regole in rete, tre processi senza schermo su questa macchina (vedi regole_in_rete.gd):
#   server (ospita, A) · uno (entra prima dell'inizio, B) · tardi (entra a partita iniziata, al giorno 2).
# Uso (da qualunque cartella): test/gioco_sguardo/prova_rete.sh     Esce con 0 se va tutto bene.
set -u
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
[ -d .godot/imported ] || godot --headless --import >/dev/null 2>&1
d="$(mktemp -d "${TMPDIR:-/tmp}/prova_regole.XXXXXX")"
porta=$((21000 + (RANDOM % 1000) * 7))
attore() {
	timeout 200 godot --headless --path . -s res://test/gioco_sguardo/regole_in_rete.gd -- --ruolo "$1" --dir "$d" --porta $porta \
		>"$d/$1.log" 2>&1
	echo $? >"$d/uscita.$1"
}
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
grep -h -E "indicatore di B|schermate:" "$d/uno.log" | sed 's/^/  /'
echo "registri in $d"
[ $problemi = 0 ] && echo "prova_rete: tutto a posto" || echo "prova_rete: problemi"
exit $problemi
