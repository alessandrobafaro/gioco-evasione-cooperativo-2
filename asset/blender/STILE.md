# Come si fa un asset del carcere

Regole comuni per tutti gli oggetti di `asset/`. Gli esempi da copiare sono i primi quattro, già approvati:
`b1_letto_a_castello.py` (arredo), `a3_porta_cella.py` (parti mobili e plastico con il muro),
`i1_telecamera.py` (oggetto a muro), `l1_chiave.py` (oggetto da raccogliere). Gli attrezzi stanno in `comune.py`.

## Lo stile

- **Cartone semplice ma riconoscibile.** Ogni oggetto deve leggersi a colpo d'occhio dai 2–4 particolari che lo
  distinguono (l'estintore: corpo rosso, manichetta nera, maniglia, manometro). Meglio pochi particolari grossi
  che tanti piccoli.
- **Forme morbide:** tutti gli spigoli smussati (`smussa=`). Per il metallo 5–20 mm; per stoffa, cuscini e
  plastica morbida anche il 20–35 % del lato più corto, con `seg=3` o `4`. Tubi, maniglie e bulloni un po' più
  grossi del vero.
- **Colori pieni dalla palette** di `comune.py`, niente texture. Le scritte, poche, in rilievo con `C.testo`.
- **Il contorno nero sottile e l'ombra a bande** li fa l'anteprima (e nel gioco lo shader): non vanno modellati.
- **Misure vere**, in metri, prese dalle planimetrie quando ci sono (`strumenti/gen3.js` ha le stanze in dettaglio,
  `strumenti/gen2.js` il carcere intero: cercare il nome della stanza). L'ingombro è quello vero; i particolari
  possono essere esagerati.

## Il file

- Un file per codice dell'elenco: `<lettera><numero>_<nome>.py`, tutto minuscolo (es. `c4_armadio_coltelli.py`).
  `genera.py` lo trova da solo: non serve registrarlo.
- In testa un commento che dice che cos'è, le misure, gli oggetti per il gioco con origine e perni, e come si
  muovono le parti mobili (asse, verso, gradi).
- `NOME = 'C4-armadio-coltelli'` (codice maiuscolo, poi il nome con i trattini): è il nome dei file prodotti.
- Una funzione `costruisci(contorno=True)` che restituisce un dizionario:

  ```python
  return {
      'nome': NOME,
      'radici': [oggetto, ...],      # quello che si esporta (con i figli)
      'contorno': [...],             # plastico e muri dell'anteprima, non si esportano
      'pezzi': {'anta': anta},       # facoltativo: le parti mobili, per altre scene
      'fbx': True,                   # facoltativo: esporta anche .fbx (personaggi)
      'viste': [dict(nome='', azimut=30, quota=20, lente=50, posa=posa, inquadra=[...], margine=0.92, lato=(1200, 1100))],
  }
  ```

- I nomi degli oggetti esportati cominciano con il codice: `C4_ArmadioColtelli`, `C4_Anta`.
- Le parti di un oggetto si fondono con `C.unisci(nome, parti, perno)`: una mesh sola con più materiali.
- I colori nuovi che servono a un solo oggetto si aggiungono nel proprio file con
  `C.colori({'c4_sagome': ('#RRGGBB', ruvidità, luce)})`, con il codice davanti. Per vetri e liquidi c'è un
  quarto valore, l'opacità. Non si modifica `comune.py`, né `genera.py`, né i file degli altri.

## Origini e orientamento

- **Oggetti a terra:** origine a terra, al centro dell'ingombro; il davanti guarda verso **-Y**, il retro (quello
  che va contro il muro) verso +Y.
- **Oggetti appesi al muro:** origine sul muro (piano y = 0), l'oggetto sporge verso **-Y**. (La telecamera I1,
  fatta prima di questa regola, sporge verso +Y: è un'eccezione.)
- **Oggetti da raccogliere:** origine al centro, appoggiati sul piano XY come se fossero a terra.
- **Parti mobili** (ante, cassetti, coperchi, sportelli, leve, valvole): oggetti separati, con l'origine sull'asse
  di rotazione o di scorrimento, agganciati al pezzo fisso con `C.figlio(parte, padre)`. Si esportano chiusi.
- **Kit e serie** (pezzi di muro, set di oggetti): più radici nello stesso file, tutte esportate nell'origine;
  per l'anteprima si mettono in fila con `C.in_fila(radici)` dentro `posa`.
- La messa in scena dell'anteprima (spostamenti, aperture, oggetti in fila) va sempre dentro `posa()`, che gira
  **dopo** l'esportazione: il file per il gioco resta in posizione di riposo.

## Peso

Triangoli indicativi: oggetti piccoli fino a 1.500, arredi 1.000–6.000, macchinari grandi e veicoli fino a 12.000.
Cilindri piccoli con `seg=8`–`12`, sfere piccole `seg=8`–`10`.

## L'anteprima

- Arredi e oggetti di stanza su un plastico: `C.plastico(x0, y0, x1, y1, muri=('N', 'W'))` (lastra di pavimento e
  muri con lo zoccolo verde). Oggetti a muro davanti a `C.parete(...)`. Oggetti piccoli senza niente, sulla terra
  che prende solo l'ombra.
- Una vista basta; due quando l'oggetto ha uno stato che conta (aperto/chiuso). Di solito `azimut` 20–45 (da
  davanti a destra), `quota` 15–25.
- Si guarda sempre l'immagine prodotta e si corregge finché l'oggetto non si riconosce senza leggere il nome.

## Comandi

```
python asset/blender/genera.py C4 --veloce    # prova, anteprima piccola
python asset/blender/genera.py C4             # versione finale
```
