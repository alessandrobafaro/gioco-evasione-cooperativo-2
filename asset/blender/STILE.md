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
- **Riflessi, ombre e contorno nero** non vanno modellati: nell'anteprima li fa il render in stile cartone, nel gioco lo
  stile scelto nelle opzioni (`gioco/ARCHITETTURA.md`, «Lo stile plastica lucida», il predefinito, e «Lo stile fumetto»).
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
  **Tutto quello che nella realtà si apre si deve aprire**: porte, ante, sportelli, portelli, coperchi di mobili,
  macchine e veicoli, e i cassetti. Dietro ci dev'essere un vano vero (pannelli, o un foro passante chiuso da un
  fondo), non il blocco pieno; i cassetti sono scatole aperte in alto.
- **Biancheria e vestiti** (lenzuola, coperte, cuscini, asciugamani, divise, biancheria sporca): ogni pezzo è un
  oggetto separato, figlio del mobile su cui sta, con l'origine al centro della faccia di sotto (o nel punto di
  aggancio se è appeso), così il gioco lo può prendere. Le pile di pezzi uguali sono un oggetto per pila; i pezzi
  singoli da dare al giocatore sono in L18.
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
- Le immagini vanno in `asset/anteprime/` e restano sul computer: nel repository ci sono solo le tavole per categoria.
- Si guarda sempre l'immagine prodotta e si corregge finché l'oggetto non si riconosce senza leggere il nome.

## Comandi

```
python asset/blender/genera.py C4 --veloce    # prova, anteprima piccola
python asset/blender/genera.py C4             # versione finale
```

## Cose imparate facendo il resto dell'elenco

- **Fori:** `C.buca` funziona bene solo con i fori passanti. Un foro cieco lascia una faccia bucata che il
  triangolatore riempie (il vano sembra pieno): in quel caso si costruisce il pezzo con pannelli separati.
  Su gusci sottili con uno smusso largo conviene mettere il foro dopo lo smusso.
- **Peso:** `C.testo` costa 200–400 triangoli per carattere e `C.tubo` circa 270 per tre punti; uno smusso su un
  cilindretto a 8–10 lati arrotonda anche gli spigoli lunghi e lo fa costare molto di più. Per scritte piccole e
  numerose, viti e cavetti molti file hanno una loro versione leggera (`scritta()`, `_testo`, `_tubo`).
- **Contorni:** reti e grigliati fitti diventano una macchia nera; si fanno a maglia più larga del vero, o con un
  telo semitrasparente e pochi fili grossi. Sfere e tubi sotto gli 8 lati fanno disegnare righe lungo gli spigoli.
- **Personaggi:** il modificatore che pesa le normali (messo da `unisci`) appiattisce le forme tonde con pochi
  poligoni: per i personaggi si toglie.
- **Anteprime:** la terra che prende le ombre sta a z = 0 e nasconde quello che c'è sotto; gli oggetti che scendono
  sotto il pavimento (solai, botole, canaline) nell'anteprima si alzano.
- **Pezzi in fila visti dall'alto:** nel gioco non ci sono ombre fra pezzi vicini (e nello stile «Cartone» nemmeno
  contorni), e la vista isometrica guarda da lontano e di sbieco: elementi di termosifone, doghe, sbarre fitte dello
  stesso colore diventano un blocco unico. Si fanno meno e più grossi del vero, con fessure larghe (almeno 3–4 cm), e
  le facce che guardano nelle fessure di un grigio d'ombra (un secondo materiale sulla stessa mesh, non un pannello a
  filo): vedi `_elemento` in `q1_pareti.py`.

## Per lo stile plastica lucida del gioco

- **Il materiale lo dice il colore.** Un colore nuovo è plastica o vernice lucida; se è metallo, stoffa, carta, pelle, un
  pavimento o un muro va scritto anche in `Plastica.CLASSI` (`gioco/src/stile/plastica.gd`: il nome della palette, o
  `#RRGGBB` se è solo di un modello). Due materiali diversi non possono avere lo stesso identico colore.
- **Spigoli smussati e forme tonde** prendono la macchia lucida e il filo di luce che fanno riconoscere l'oggetto; una
  scatola a spigoli vivi ha solo le sue tre facce e la striscia di luce sul piano. Uno smusso di 1–2 cm su mobili e
  attrezzi vale più di un particolare in più.
- **Colori distinti fra le parti** (piano, gambe, maniglia): senza contorni due parti dello stesso colore si fondono.

## Per lo stile fumetto del gioco

Le linee d'inchiostro del gioco non vengono dal modello ma dalla profondità di quello che si vede (la passata delle
linee, `gioco/src/stile/linee.gdshader`); il tratteggio e i toni dai colori della palette. Le regole sui nomi della
prova di stile (`gioco/src/stile/fumetto.gd`, `REGOLE`) nel gioco le fanno dei meccanismi che non leggono il nome
(l'Edificio e gli arredi si fondono e il nome si perde): vedi «come» di ogni regola. Quello che conta per un asset:
- **Sbarre, reti, tubi e gambe** prendono da soli la linea sottile (la passata la riconosce dalla forma: una cosa
  stretta con lo sfondo dietro da tutte e due le parti). Una rete fitta però resta una macchia: maglia larga, fili
  grossi, come sopra.
- **Una linea c'è dove la profondità salta di più di 3 cm** (più un pixel di mondo, da lontano di più): scritte,
  quadri, cartelli e oggetti appoggiati a pochi millimetri da una superficie non hanno contorno e prendono il
  tratteggio della superficie sotto. Per avere il contorno devono staccarsi di qualche centimetro (una cornice, uno
  spessore).
- **Spigoli vivi** fanno una linea (la piega) se le due facce sono a più di 25–35° fra loro; le forme tonde con pochi
  lati fanno una riga per spigolo, quelle con 12–16 lati no.
- **I vetri** (alfa sotto 1) diventano un retino a puntini del loro colore: la linea attorno la fa il telaio.
- **La pelle** si tratteggia meno (i colori `pelle_1`–`pelle_4` della palette), occhi e lenti per niente, i colori quasi
  neri a metà (`Fumetto.REGOLE_COLORI`): un colore nuovo per la pelle va aggiunto lì e in `fumetto.gdshaderinc`.
- **Niente storture**: nella prova di stile il mondo era un po' storto (muri fuori piombo); nel gioco no, perché le
  superfici che si toccano (le ombre di contatto a pochi millimetri, le teste dei pezzi tagliati) devono restare
  esattamente dove sono.
