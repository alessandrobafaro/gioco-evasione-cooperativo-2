#!/bin/bash
# Chi ospita chiude la finestra del gioco: il client se ne deve accorgere subito (meno di 3 s), non dopo il tempo
# limite dei battiti (15 s). Due processi senza schermo, vedi test/rifinitura/rete_chiusura.gd.
# Uso (da qualunque cartella): bash test/rifinitura/prova_chiusura.sh      Esce con 0 se va bene.
cd "$(dirname "$0")/../.." || exit 2          # la cartella gioco/
[ -d .godot/imported ] || godot --headless --import >/dev/null 2>&1
dir=$(mktemp -d)
porta=$((26300 + RANDOM % 200))
godot --headless -s res://test/rifinitura/rete_chiusura.gd -- --ruolo ospite --dir "$dir" --porta "$porta" > "$dir/ospite.log" 2>&1 &
ospite=$!
godot --headless -s res://test/rifinitura/rete_chiusura.gd -- --ruolo cliente --dir "$dir" --porta "$porta" > "$dir/cliente.log" 2>&1
wait "$ospite"
esito_ospite=$?
e_o=$(cat "$dir/esito.ospite" 2>/dev/null)
e_c=$(cat "$dir/esito.cliente" 2>/dev/null)
echo "ospite: $e_o (uscito con $esito_ospite); il cliente si è accorto della chiusura dopo: ${e_c} ms"
echo "registri in $dir"
if [ "$e_o" = "OK" ] && [ "$esito_ospite" = "0" ] && [[ "$e_c" =~ ^[0-9]+$ ]] && [ "$e_c" -lt 3000 ]; then
  echo "prova_chiusura: tutto a posto"
  exit 0
fi
echo "prova_chiusura: NO"
exit 1
