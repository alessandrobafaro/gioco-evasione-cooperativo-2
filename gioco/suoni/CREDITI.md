# Crediti dei suoni del gioco

Questa cartella contiene solo i suoni che il gioco usa davvero (quelli che `gioco/dati/suoni.json` nomina), copiati
dalla raccolta `suoni/` della radice da `strumenti/suoni_copia.py`, più quelli fatti per il gioco. La raccolta
completa, con la data e il modo in cui è stata scaricata, è descritta in `suoni/CREDITI.md`. Il nome di ogni file
comincia con la sua fonte.

## L'unico obbligo: citare "Footsteps on different surfaces"

I file che cominciano con `congusbongus-` (passi su cemento, metallo, piastrelle, erba e ghiaia) sono **CC-BY 3.0**.
Nel gioco la riga è nel pannello delle opzioni, pagina «Crediti» (`src/ui/menu/pannello_opzioni.gd`, `CREDITI`):

> Passi: "Footsteps on different surfaces" di congusbongus (CC-BY 3.0), da registrazioni di swuing, Eelke,
> ceberation, EminYILDIRIM, sabotovat e Ali_6868 su Freesound. https://opengameart.org/content/footsteps-on-different-surfaces

Tutti gli altri file scaricati sono **CC0** (nessun obbligo). Sono citati lo stesso, qui e in breve nel gioco.

## Pacchetti usati

| Pacchetto | Autore | Licenza | Inizio del nome file | Usato per |
|---|---|---|---|---|
| [Footsteps on different surfaces](https://opengameart.org/content/footsteps-on-different-surfaces) | congusbongus | **CC-BY 3.0** | `congusbongus-` | passi su cemento, metallo, piastrelle, erba, ghiaia |
| [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) | Kenney | CC0 | `kenney-` | porte di legno, chiavistello, libri, stoffa, tasche, borse, pentole |
| [Interface Sounds](https://opengameart.org/content/interface-sounds) | Kenney | CC0 | `kenney-` | interfaccia (bottoni, taccuino, mappa, avvisi) |
| [Sci-Fi Sounds](https://opengameart.org/content/sci-fi-sounds) | Kenney | CC0 | `kenney-` | porte scorrevoli e del montacarichi, urti di metallo, monitor, macchine dell'officina |
| [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx) | rubberduck | CC0 | `rubberduck-sfx-` | serrature, porte che sbattono, carta, piatti, sciacquone, molle della branda, campane di fine giornata |
| [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx) | rubberduck | CC0 | `rubberduck-mw-` | porte di metallo (celle, sbarre, portone), serrande, chiavi, attrezzi, botole, cassetti, cigolii |
| [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx) | rubberduck | CC0 | `rubberduck-rpg-` | oggetti presi e posati, catene |
| [RPG Sound Pack](https://opengameart.org/node/5311) | artisticdude | CC0 | `artisticdude-` | bottiglie, stoffa, monete, metallo e legno piccoli |
| [Fantozzi's Footsteps (Grass/Sand & Stone)](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone) | qubodup, da registrazioni di Fantozzi | CC0 | `fantozzi-` | passi sulla terra |
| [Metal footsteps on concrete](https://opengameart.org/content/metal-footsteps-on-concrete) | Thimras | CC0 | `thimras-` | gli scarponi degli agenti |
| [Door Open, Door Close Set](https://opengameart.org/content/door-open-door-close-set) | qubodup | CC0 | `qubodup-` | porte blindate |
| [Door Lock Sounds](https://opengameart.org/content/door-lock-sounds) | Cough-E | CC0 | `cough-e-` | serratura, maniglia che non cede |
| [Metal Impact Sounds](https://opengameart.org/content/metal-impact-sounds) | BMacZero | CC0 | `bmaczero-` | urti, tonfi |
| [Short alarm](https://opengameart.org/content/short-alarm) | yd | CC0 | `yd-` | inizio dell'allarme |
| [Alarm](https://opengameart.org/content/alarm-1) | EZduzziteh | CC0 | `ezduzziteh-` | allarme (a ciclo) |

## Fatti per il gioco (generati, nessuna licenza da rispettare)

- `sintesi/`: **sintetizzati** da `strumenti/suoni_sintesi.py` (numpy e ffmpeg, seme fisso: rigenerarli dà gli stessi
  file). Sono le cose che nella raccolta mancavano: lavatrice, asciugatrice, frigorifero, caldaia, generatore,
  ventola, ronzio dei neon e dei quadri elettrici, ronzio della serratura elettrica, stacco della corrente,
  campanella, fischietto, brusio della televisione, ruote del carrello, rubinetto, doccia, la musica (senza parole)
  della radiolina della sala comune. I cicli sono fatti per ripetersi senza scatto.

## Suoni che mancano (da cercare)

Per ognuno le parole da cercare su OpenGameArt o Freesound (licenza CC0 o CC-BY). Quelli segnati «sintetizzato» ora
li fa `strumenti/suoni_sintesi.py`: si possono sostituire con una registrazione vera senza toccare il codice
(basta cambiare il file in `gioco/dati/suoni.json` e rilanciare `strumenti/suoni_copia.py`).

| Che cosa | Ora | Parole da cercare |
|---|---|---|
| serranda (A11) che si alza e si abbassa | lamiere di rubberduck, corte | `roller shutter`, `rolling garage door` |
| campanella del carcere | sintetizzato | `school bell`, `prison bell`, `electric bell ring` |
| fischietto dell'agente | sintetizzato | `referee whistle`, `police whistle` |
| ronzio della serratura elettrica | sintetizzato | `door buzzer`, `electric strike buzz` |
| lavatrice, asciugatrice, frigorifero, caldaia, generatore | sintetizzati | `washing machine loop`, `tumble dryer`, `fridge hum`, `boiler room`, `diesel generator loop` |
| neon e quadri elettrici | sintetizzato | `fluorescent hum`, `electrical hum loop` |
| televisione accesa | sintetizzato | `tv static murmur`, `tv in another room` |
| radiolina accesa (musica senza parole) | sintetizzato | `old radio music loop`, `transistor radio instrumental` |
| carrello con le ruote | sintetizzato | `cart wheels`, `trolley rolling` |
| rubinetto, doccia | sintetizzati | `tap running loop`, `shower loop` |
| avvio del generatore | un attrezzo | `generator pull start`, `engine start` |
| bere | per ora il suono di una bottiglia | `drinking gulp`, `gulp` |
| brusio di molte persone (mensa, cortile) | niente (le voci sono state tolte) | `indoor walla`, `canteen crowd` |
| estintore | non usato | `fire extinguisher spray` |
| passi sul legno | la raccolta li ha, ma nell'edificio non ci sono pavimenti di legno: non copiati | — |
