#!/bin/bash
# Rifà le tavole di planimetrie/ dai generatori (gen2, gen3, gen4, gen5) e ci mette intorno l'involucro delle pagine
# pubblicate (intestazione e chiusura), che i generatori non scrivono. Da lanciare dopo ogni modifica alle piante
# (gen2.js, gen3.js), alla via di fuga (gen4.js) o alle routine (routine/dati.js):  bash strumenti/planimetrie.sh
# La tavola 3 (prima bozza, gen.js) non si rifà: è ferma.
set -e
cd "$(dirname "$0")/.."
TESTA='<!doctype html>
<html lang="it">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<style>body{margin:0;font:14px system-ui,sans-serif}img{max-width:100%}[hidden]{display:none!important}</style>'
involucro() { { printf '%s\n' "$TESTA"; cat "strumenti/$1"; printf '\n</html>\n'; } > "planimetrie/$2"; }
node strumenti/gen2.js > /dev/null; involucro carcere-multipiano.html 1-carcere-quattro-livelli.html
node strumenti/gen3.js > /dev/null; involucro stanze-in-dettaglio.html 2-stanze-in-dettaglio.html
node strumenti/gen4.js > /dev/null; involucro vie-di-fuga.html 4-vie-di-fuga.html
node strumenti/gen5.js > /dev/null; involucro routine-detenuti-agenti.html 5-routine-detenuti-agenti.html
git diff --stat -- planimetrie | tail -5
