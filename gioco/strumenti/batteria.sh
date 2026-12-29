#!/bin/bash
# Lancia tutte le prove del gioco e dice quali non passano. Uso, da qualunque cartella:
#   bash gioco/strumenti/batteria.sh [-j N] [parola …]
# Senza parole le fa tutte (con 4 core circa un'ora); con le parole solo quelle che le hanno nel percorso
# («batteria.sh velo stile»). Le prove le trova da sé: test/<modulo>/prova_*.tscn, .gd (se non c'è la .tscn con lo
# stesso nome) e .sh, più quella delle routine in JavaScript.
# Quelle in un processo solo girano N alla volta (-j, predefinito 3), ognuna con la sua cartella user://; quelle in rete
# (.sh) una alla volta, perché usano porte fisse. Alcune misurano dei tempi e con la macchina carica possono fallire:
# le fallite si ripetono alla fine, da sole, e conta il secondo esito.
# I registri sono in gioco/foto/batteria/ (fuori dal repository). Esce con 0 se passano tutte.
cd "$(dirname "$0")/.." || exit 2
insieme=3
if [ "$1" = "-j" ]; then insieme="$2"; shift 2; fi
export REG="$PWD/foto/batteria"
rm -rf "$REG"; mkdir -p "$REG"; touch foto/.gdignore
godot --headless --import > "$REG/import.log" 2>&1

scelte() { if [ $# -eq 0 ]; then cat; else grep -E "$(IFS='|'; echo "$*")"; fi; }
una() {
  p="$1"; r="$REG/$(echo "$p" | tr '/' '_').log"; d=$(mktemp -d); t0=$SECONDS
  case "$p" in
    *.sh)   timeout 1800 bash "$p" ;;
    *.gd)   XDG_DATA_HOME="$d" timeout 1800 godot --headless -s "res://$p" ;;
    *.tscn) XDG_DATA_HOME="$d" timeout 1800 godot --headless "res://$p" ;;
    *.js)   (cd .. && timeout 1800 node "$p") ;;
  esac > "$r" 2>&1
  e=$?; rm -rf "$d"
  if [ $e -eq 0 ]; then echo "  ok   $p ($((SECONDS - t0)) s)"; else echo "  NO   $p (esce $e, $((SECONDS - t0)) s)"; echo "$p" >> "$REG/fallite"; fi
}
export -f una

sole=$({ ls test/*/prova_*.tscn; for f in test/*/prova_*.gd; do [ -e "${f%.gd}.tscn" ] || echo "$f"; done; echo strumenti/routine/prova.js; } | scelte "$@")
rete=$(ls test/*/prova_*.sh | scelte "$@")
[ -n "$sole$rete" ] || { echo "nessuna prova con: $*"; exit 2; }
[ -n "$sole" ] && echo "$sole" | xargs -P "$insieme" -I{} bash -c 'una {}'
for p in $rete; do una "$p"; done

if [ -s "$REG/fallite" ]; then
  mv "$REG/fallite" "$REG/da_ripetere"
  echo "ripeto da sole le fallite:"
  while read -r p; do una "$p" < /dev/null; done < "$REG/da_ripetere"
fi
if [ -s "$REG/fallite" ]; then echo "NON PASSANO:"; sed 's/^/  /' "$REG/fallite"; echo "registri in $REG"; exit 1; fi
echo "tutto a posto"
