# I modelli 3D, fatti in Blender

170 voci in 15 categorie, tutte con lo stesso stile: grafica
da cartone, forme semplici e arrotondate, colori pieni, niente texture. Le misure sono quelle vere delle
planimetrie, in metri; gli oggetti da raccogliere più piccoli di 15 cm sono ingranditi (fino al doppio) perché si
leggano da lontano.

| Codici | Che cosa sono |
|---|---|
| A1–A31 | Pezzi dell'edificio: muri a moduli, pavimenti, porte, cancelli, finestre (anche con l'inferriata segata), serranda, portone, scale, ballatoi, lucernari, botole, condotti, cunicolo, scivolo, montacarichi, muro di cinta, scarico nascosto fra due celle; per il gioco: A28 botola del cunicolo, A29 grata del posto agente, A30 inferriata della portineria, A31 chiudiporta |
| B1–B15 | Celle, isolamento con il posto agente, sala comune, box agenti, docce dei detenuti con lavabi, asciugamani e ripostiglio delle pulizie, fantoccio nel letto, fornelletto e TV in cella |
| C1–C12 | Mensa con la postazione dell'agente, cucina, dispensa, carrelli d'acciaio, furgone con lo specchio d'ispezione, quadro elettrico |
| D1–D12 | Officina, sala visite, perquisizione, controllo visitatori, portineria; D10 gli arredi dell'officina (sgabelli, scaffale e rastrelliera dei materiali, carrello del tecnico, cassone dei pezzi finiti, scrivania e sedia del capo d'arte), D12 il pannello a sagome degli attrezzi (dodici sagome con il loro piolo, senza gli attrezzi), D11 la sagoma del piede di porco sullo stesso pannello |
| E1–E11 | Infermeria, biblioteca, matricola, posta con il controllo e il registratore delle telefonate, spaccio |
| F1–F17 | Sala controllo con le radio, armeria, spogliatoio, bagno e docce degli agenti, ristoro con i microonde e il frigo, comandante, archivio, direttore, uffici |
| G1–G10 | Sotterraneo: centrale termica, quadro generale, lavanderia, deposito, gruppo elettrogeno, pompe del cunicolo; G9 quadro di scambio, G10 borsa del tecnico |
| H1–H6 | Cortile con il campo e la sbarra, tetti, altana con il faro, strada |
| I1–I8 | Elementi che si ripetono: telecamere, lettori di badge, luci, estintori e cartelli; I5 i cartelli della via di fuga 1, I6 la traccia sul pavimento, I7 il corredo dei soffitti (plafoniere, condotti dell'aria, ventole), I8 le piccole cose di scena (staffa dell'estintore, merendina, bicchierino del caffè) |
| L1–L25 | Oggetti da raccogliere per l'inventario (anche corda calata, mazzi di chiavi, pranzi al sacco, cibo scaduto e biancheria); L19 piede di porco, L20 fermaporta, L21 lassativo, L22 i pranzi nel frigorifero, L23 borsa del ghiaccio; L24 gli oggetti che i detenuti hanno in mano mentre lavorano e mangiano (vassoi della mensa nei quattro stati del pasto, piatti, casse, attrezzi di cucina, pulizie, lavanderia e officina, libri, il portavassoi vuoto: li mostra il gioco; in officina martello, pialla, listello e carta vetrata si raccolgono anche); L25 gli attrezzi e i materiali dell'officina (sega, trapano a mano, chiave inglese, pinze, scalpello, squadra, metro, morsetto, nastro isolante, tavola, scatola di viti, barattolo di vernice, guanti, registro) |
| M1–M5 | Personaggi in stile figurina-giocattolo (testone, corpo a fagiolo, gambe corte), tutti nello stesso stile: i 4 detenuti giocabili con i travestimenti (abiti propri, lavorante, cuoco, agente, medico); M2 tre agenti (l'agente, il giovane, la donna); M3 sei personaggi non giocanti; M4 dodici detenuti e M5 cinque agenti e il portiere, per popolare il carcere, diversi per età, corporatura, pelle, capelli, barba e abiti. Alti 1,45–1,72 m alla cima del cranio; nel gioco hanno scheletro e animazioni (`blender/esporta_personaggi.py`) e la statura `Mondo.SCALA_PERSONE` (0,86: 1,25–1,48 m) |
| M6, M7 | Arredi, non personaggi: la vita nelle celle (foto, disegni, calendario, poster) e i giochi della sala comune (calcio balilla, ping pong, scacchi, dama, carte) |
| N1–N4 | Gli oggetti del mestiere: mensa e cucina, docce e pulizie, lavanderia, seminterrato |
| P1–P6 | Gli oggetti del mestiere: infermeria, biblioteca, posta e spaccio e matricola, ingresso e visite, uffici e posti degli agenti, cortile e tetti |
| Q1–Q4 | Pareti: termosifoni, idranti, prese, manifesti e bacheche; orologio; lavagna del menù e cartello «pavimento bagnato»; targhe delle stanze |
| R1, R2 | Oggetti che servono a giocare: secchio e pila di vassoi che cadono; lavagna dei turni e radiolina |

| Cartella | Che cosa c'è |
|---|---|
| `anteprime/` | `tavola-A.png` … `tavola-R.png`: tutti gli oggetti di una categoria in un'immagine; `insieme.png`: porta, letto, telecamera e chiave accanto a una sagoma alta 1,75 m e ai personaggi. Le immagini dei singoli oggetti (`B1-letto-a-castello.png`…) non stanno nel repository: le rifà `genera.py`. |
| `riferimenti/` | Le immagini da cui vengono gli stili del gioco: `plastica-*.jpg` per la plastica lucida (il predefinito), `fumetto-*.png` per il fumetto. |
| `modelli/` | Per ogni voce il `.blend` da aprire in Blender e il `.glb` (glTF 2.0) da importare nel motore di gioco. In `personaggi/` un `.fbx` per ogni personaggio, da dare all'auto-rig di Mixamo. |
| `blender/` | Gli script che costruiscono gli oggetti, uno per voce; `comune.py` con la palette e gli attrezzi; `personaggi.py` con il corpo dei personaggi; `STILE.md` con le regole da seguire per farne di nuovi. |

L'ombra a bande delle anteprime imita lo shader del gioco: nei `.glb` ci sono solo forme e colori, l'aspetto finale
(plastica lucida, fumetto o cartone) lo dà il motore, linee comprese. Le parti che si muovono (porte, ante, cassetti, sportelli, coperchi,
leve, pulsanti, volantini, la testa delle telecamere e del faro) sono oggetti separati con il perno già al posto
giusto, e dietro ogni anta c'è un vano vero; in testa a ogni script c'è scritto come si muovono. Lenzuola, coperte,
asciugamani e divise sono oggetti separati che si possono prendere. I personaggi sono in T-pose, senza scheletro.

Per rifare tutto dopo una modifica serve Python 3.13 con il modulo di Blender (`pip install bpy`):
`python asset/blender/genera.py` rifà tutto e le tavole (ci vuole circa un'ora); `python asset/blender/genera.py B1`
una voce sola, `python asset/blender/genera.py C` una categoria. Con Blender installato:
`blender -b -P asset/blender/genera.py -- B1`.

Dopo un modello nuovo o cambiato, i passi per portarlo nel gioco sono in [`CLAUDE.md`](../CLAUDE.md), «File generati».
Prima di farne uno nuovo si legge [`blender/STILE.md`](blender/STILE.md).
