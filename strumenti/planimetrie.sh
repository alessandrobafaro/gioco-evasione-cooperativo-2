#!/bin/bash
# Rifà tutte le tavole di planimetrie/ dai generatori. Da lanciare dopo ogni modifica alle piante (gen2.js, gen3.js),
# alle vie di fuga (gen4.js) o alle routine (routine/dati.js):  bash strumenti/planimetrie.sh
set -e
cd "$(dirname "$0")/.."
for n in 2 3 4 5; do node "strumenti/gen$n.js"; done
git diff --stat -- planimetrie | tail -5
