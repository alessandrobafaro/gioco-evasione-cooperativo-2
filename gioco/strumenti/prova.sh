#!/bin/sh
# Lancia una prova senza schermo. Uso: strumenti/prova.sh res://test/<modulo>/<prova>.gd   (lo script estende SceneTree o MainLoop)
#                                oppure: strumenti/prova.sh res://test/<modulo>/<scena>.tscn [argomenti dopo --]
# La prova deve chiudersi da sola con quit(0) se va bene e quit(1) se no. Esce con lo stesso codice.
cd "$(dirname "$0")/.." || exit 2
# reimporta sempre: senza, dopo aver cambiato un modello Godot userebbe quello vecchio senza avvisare
godot --headless --import >/dev/null 2>&1
bersaglio="$1"; shift
case "$bersaglio" in
  *.gd) exec godot --headless -s "$bersaglio" "$@" ;;
  *) exec godot --headless "$bersaglio" "$@" ;;
esac
