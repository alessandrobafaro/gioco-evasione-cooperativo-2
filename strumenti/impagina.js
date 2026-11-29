// Copia le pagine generate in planimetrie/, dentro lo stesso involucro HTML che hanno le pagine pubblicate.
// Uso: node strumenti/gen2.js && node strumenti/gen3.js && node strumenti/gen4.js && node strumenti/impagina.js
const fs = require('fs');
const path = require('path');
const testa = `<!doctype html>
<html lang="it">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<style>body{margin:0;font:14px system-ui,sans-serif}img{max-width:100%}[hidden]{display:none!important}</style>
`;
const pagine = [
  ['carcere-multipiano.html', '1-carcere-quattro-livelli.html'],
  ['stanze-carcere.html', '2-stanze-in-dettaglio.html'],
  ['routine-detenuti-agenti.html', '4-routine-detenuti-agenti.html'],
];
for (const [da, a] of pagine) {
  const src = path.join(__dirname, da);
  if (!fs.existsSync(src)) { console.log('manca', da, '(lancia prima il suo generatore)'); continue; }
  fs.writeFileSync(path.join(__dirname, '..', 'planimetrie', a), testa + fs.readFileSync(src, 'utf8') + '\n</html>\n');
  console.log('ok', a);
}
