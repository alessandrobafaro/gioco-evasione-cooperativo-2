# Guida per chi lavora al progetto

Gioco cooperativo di evasione dal carcere per 4 giocatori, anche via internet, con la vista isometrica. Godot 4.7.2,
GDScript. Questo file è il punto di partenza: dice a che punto siamo, come si lavora e dove leggere il resto.

## Come si lavora qui

- **Tutto in italiano**: risposte, codice, commenti, nomi dei file, testi del gioco, documenti, messaggi di commit.
- **Rami**: `main` è la versione buona. Ognuno lavora su un ramo suo, lo tiene corto e lo unisce a `main` quando le
  prove passano. Prima di cominciare si aggiorna da `main`.
- **Verificare guardando**: una modifica che si vede si controlla con una foto del gioco (`foto.sh`, qui sotto), non solo
  con le prove. Chi gioca trova i difetti a occhio.
- **Un modulo non modifica i file di un altro** senza motivo, e se cambia un contratto lo si scrive in `ARCHITETTURA.md`.
  Se cambia una regola di gioco, in `REGOLE.md`.

## A che punto siamo

È un MVP giocabile dall'inizio alla fine: il carcere intero su quattro livelli, 44 detenuti e 13 agenti con le loro
routine, la rete, e la **via di fuga 1, «Il cunicolo»**, in 18 passi.

- **Le vie 2, 3 e 4** (tetti, furgone, finestra dell'officina) sono solo progetto: `planimetrie/4-vie-di-fuga.html`,
  dati in `strumenti/gen4.js`. Finora si è chiesto di fare solo la 1.
- **Via internet**: il tramite è pubblicato (`https://evasione-tramite.evasione-gioco.workers.dev`, in `project.godot`) e
  provato con quattro processi sulla stessa macchina che ci passano attraverso.
- **Mai provato**: una partita fra due case diverse, con quattro persone vere, il gamepad, il renderer Forward+.
- **Da confermare sulla Radeon integrata di chi prova**: che le linee d'inchiostro non sfarfallino e quanto costano.
- **Difetti noti**: il pavimento al piede dell'armadietto della cella C3 sfarfalla un po'; il vetro del banco della
  mensa (modello C2) entra nell'orlo d'acciaio e si contende i pixel con lui.
- **Domande aperte**: i vetri rivelano la stanza come le grate (era stato chiesto solo per le grate); una porta piena
  spalancata non la rivela; gli oggetti appesi al muro non hanno ombra di contatto.

## Dove leggere

`gioco/ARCHITETTURA.md` è lungo più di 2.500 righe: **non leggerlo tutto**. `grep -n '^#' gioco/ARCHITETTURA.md` dà l'indice;
si legge la sezione che serve. L'interfaccia completa di ogni modulo è in testa al suo script principale.

| Se tocchi… | Leggi |
|---|---|
| qualunque cosa, la prima volta | `ARCHITETTURA.md`: «Coordinate», «Chi comanda (rete)», «I moduli» |
| regole, personaggi, via di fuga | `gioco/REGOLE.md`; i numeri stanno in `gioco/src/gioco/regole.gd` |
| routine di detenuti e agenti | «`sim`»; `strumenti/routine/dati.js` |
| muri, porte, inferriate, piante | «`edificio`», «Le inferriate sui corridoi»; `strumenti/README.md` |
| arredi e modelli | «`arredi`», «L'officina», «La statura delle persone e le proporzioni»; `asset/README.md`, `asset/blender/STILE.md` |
| oggetti, interazioni, rimproveri, lavoro | «`gioco`», «`Gioco.scena`», «`Gioco.lavoro`», «Il cursore e gli aloni», «Gli oggetti che servono a giocare» |
| quello che gli NPC hanno in mano | «Gli oggetti in mano agli NPC» |
| vista, taglio dei muri, stanze velate | «La vista isometrica», «Le stanze in cui non si è» |
| grafica, ombre, prestazioni, opzioni | «Lo stile fumetto», «Prestazioni, visibilità e opzioni», «Superfici che si contendono i pixel» |
| collegamento via internet | «Via internet: il tramite»; `tramite/README.md` |
| suoni | «I suoni»; crediti in `gioco/suoni/CREDITI.md` |

## Dove stanno le cose

```
gioco/            il progetto Godot
  src/<modulo>/   codice: nucleo, edificio, arredi, sim, personaggi, giocatore, stile, rete, gioco, suoni, ui
  dati/           dati in JSON (alcuni generati, vedi sotto)
  test/<modulo>/  prove (prova_*) e foto (foto_*)
  strumenti/      prova.sh, foto.sh, batteria.sh
tramite/          il programma su Cloudflare che fa incontrare i giocatori via internet
planimetrie/      piante, vie di fuga e routine, da aprire nel browser (generate)
strumenti/        generatori di piante, routine, arredi e suoni
asset/            modelli 3D e script di Blender
suoni/            raccolta da cui si scelgono i suoni del gioco
scarica/          lo zip per Windows che scarica chi gioca (il link è nel README)
```

Autoload: `Mondo` (coordinate e piante), `Comandi`, `Stile`, `Rete`, `Sim` (la popolazione), `Gioco` (il perno delle
regole: `Gioco.porte`, `Gioco.oggetti`, `Gioco.sguardo`…), `Suoni`.

## Comandi

Serve `godot` 4.7.2 nel PATH. Su una macchina Linux nuova, per esempio una sessione di Claude nel cloud:

```bash
mkdir -p /opt/godot && cd /opt/godot && curl -sLO https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip && unzip -q Godot_v4.7.2-stable_linux.x86_64.zip && ln -sf /opt/godot/Godot_v4.7.2-stable_linux.x86_64 /usr/local/bin/godot
```

Poi, dalla cartella `gioco/`:

```bash
godot --headless --import                                              # la prima volta e dopo ogni modello nuovo
bash strumenti/prova.sh res://test/velo/prova_velo.tscn                # una prova; esce con 0 se passa
bash strumenti/batteria.sh velo stile                                  # le prove con queste parole nel percorso
bash strumenti/batteria.sh                                             # tutte
sh strumenti/foto.sh res://test/isometrica/foto_isometrica.tscn -- --velo --solo mensa   # foto in gioco/foto/
godot --headless --export-release "Windows" export/Evasione.exe        # l'eseguibile (servono i modelli di esportazione)
```

- `foto.sh` vuole Linux con `xvfb`. Senza `--velo` le stanze in cui non si è si vedono in chiaro: non è un difetto. Le
  viste disponibili sono nella tabella `VISTE` di `foto_isometrica.gd`.
- Alcune prove misurano dei tempi e con la macchina carica falliscono: prima di cercare un errore si ripetono da sole
  (`batteria.sh` lo fa già). `ERROR: … resources still in use at exit` in fondo ai registri non conta: conta il codice di uscita.
- `scarica/Evasione-windows.zip` si aggiorna solo quando esce una versione da far provare, non a ogni modifica: ogni copia
  aggiunge 87 MB alla storia di git, e GitHub rifiuta i file oltre i 100 MB.
- In `gioco/export/` e `gioco/foto/` si può scrivere liberamente: non vanno nel repository.

## File generati

Non si modificano a mano. In un conflitto di unione si risolvono le fonti e si rigenerano.

| File | Fonte | Comando (dalla radice) |
|---|---|---|
| `planimetrie/*.html` | `strumenti/gen2–5.js`, `routine/dati.js` | `bash strumenti/planimetrie.sh` |
| `gioco/dati/piante.json`, `routine.json`, `gioco/modelli/*.glb` | `gen2.js`, `inferriate.js`, `routine/dati.js`, `asset/modelli/` | `node strumenti/esporta-godot.js` |
| `strumenti/arredi/modelli.json` | `gioco/modelli/` | da `gioco/`: `godot --headless -s ../strumenti/arredi/misura-modelli.gd` |
| `gioco/dati/arredi.json`, `arredi-punti.json` | `strumenti/arredi/genera.js` e `aggiunte/` | `node strumenti/arredi/genera.js` |
| `gioco/dati/macchie-modelli.json` | i modelli e `arredi.json` | da `gioco/`: `godot --headless -s ../strumenti/arredi/macchie-modelli.gd` |
| `gioco/modelli/personaggi/`, `src/personaggi/aspetti.gd` | `asset/blender/m1–m5`, `animazioni.py` | `python asset/blender/esporta_personaggi.py` |
| `gioco/suoni/*.ogg` e i volumi in `suoni.json` | `suoni/`, `gioco/dati/suoni.json` | `python3 strumenti/suoni_sintesi.py`, poi `python3 strumenti/suoni_copia.py` |

**Un modello nuovo**, dall'inizio alla fine: script in `asset/blender/` → `python asset/blender/genera.py <codice>` →
`node strumenti/esporta-godot.js` → `godot --headless --import` → `misura-modelli.gd` → la riga in `genera.js` o in
`aggiunte/` → `node strumenti/arredi/genera.js` → `macchie-modelli.gd` → `prova_sovrapposizioni` e `prova_complanari`.

**Una routine o una pianta cambiata**: `planimetrie.sh`, `esporta-godot.js` e `node strumenti/routine/prova.js`, che deve
dire «tutto a posto».

## Decisioni già prese

Scelte di chi ha voluto il gioco: non si cambiano senza chiedere.

- **Grafica**: vista isometrica, stile «fumetto all'italiana» (il «Cartone» resta fra le opzioni). Pareti con la fascia bassa
  verde-azzurra e la parte alta chiara. Proporzioni realistiche; le persone sono rimpicciolite (`Mondo.SCALA_PERSONE`),
  non gli ambienti ingranditi.
- **Stanze**: sul piano si vedono tutte, ma quelle in cui non si è sono sbiadite e non mostrano chi c'è dentro, a meno di
  guardarci da una grata.
- **Celle**: solo l'inferriata che si apre verso l'esterno, niente porta piena.
- **Suoni**: niente voci; niente rumore delle grate che scorrono.
- **Guardie**: si fermano se ci parli; se ti vedono fare qualcosa di vietato ti rimproverano e ti riportano in cella, e gli
  oggetti spostati tornano a posto. Vale anche per gli oggetti portati fuori dalla loro stanza. In orario di lavoro
  rimandano al posto di lavoro, dopo una tolleranza in cui avvisano soltanto. Nelle ronde si affacciano alle stanze
  senza entrare, così in un angolo non ti vedono. A ogni pasto ce n'è una in mensa.
- **Detenuti**: usano gli oggetti giusti per quello che fanno e, quando non hanno niente da fare, girano e si siedono.
- **Specchi parabolici**: proposti e scartati, non sembrano verosimili.

## Errori da non rifare

- **Il renderer è Compatibility (OpenGL) e resta quello.** Con Vulkan il gioco si chiudeva all'avvio sulla scheda AMD
  integrata di chi lo prova.
- **Niente occlusione ambientale a schermo intero.** Leggeva la profondità e sulla stessa scheda sfarfallava. Le ombre di
  contatto sono geometria ferma (`src/stile/ombre.gd`). L'unica passata che legge la profondità è quella delle linee
  d'inchiostro, e si può spegnere dalle opzioni.
- **Due facce quasi sullo stesso piano sfarfallano.** Dopo aver messo o spostato geometria si lancia
  `test/rifinitura/prova_complanari.tscn`. Per lo stesso motivo il fumetto non storce le forme.
- **Un codice che vale solo in casa va detto in grande.** La prima versione dava agli amici un codice della rete di casa quando
  il router non apriva la porta, e sembrava che il gioco non funzionasse via internet.
- **Comanda il server.** Un client chiede (`Rete.chiedi`) e aspetta che lo stato cambi. Ogni cosa nuova va provata anche con
  chi entra a partita iniziata.
- **Aggiungere un modello alla scena** vuol dire passare da `Stile.applica` o `Stile.modello`, altrimenti non prende né lo stile
  né il taglio dei muri.
- **La griglia della simulazione viene dalle piante**: un arredo che ingombra va dichiarato anche lì, o gli NPC ci passano
  attraverso.
- **Gli id delle porte sono `<piano>:<indice>`**: un'apertura nuova va in fondo all'elenco, o cambiano tutti.
