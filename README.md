# Gioco evasione cooperativo 2

Gioco di evasione dal carcere con la vista isometrica, cooperativo, per 4 giocatori, anche via internet. È fatto con
Godot 4.7; piante, routine, modelli e suoni sono in questo repository insieme agli strumenti che li producono.

## Scaricare il gioco (Windows)

**[Scarica Evasione-windows.zip](https://github.com/alessandrobafaro/gioco-evasione-cooperativo-2/raw/main/scarica/Evasione-windows.zip)** (87 MB)

Estrai lo zip e fai doppio clic su **Evasione.exe**: non c'è niente da installare. Il file non è firmato: se Windows
mostra «PC protetto da Windows», scegli **Ulteriori informazioni → Esegui comunque**. Per giocare insieme tutti devono
avere la stessa versione; come ci si collega è scritto qui sotto, dal punto 3.

## Giocare

Il gioco è in `gioco/`, fatto con **Godot 4.7** (gratuito, [godotengine.org](https://godotengine.org)). È un MVP: c'è
tutto il carcere, con detenuti e agenti che seguono le loro routine, e una via di fuga, «Il cunicolo». Chi lavora ha in
mano quello che serve (il cuoco il mestolo e la pentola, il lavapiatti le pile di piatti, il falegname il listello), e
in mensa ognuno prende il suo vassoio dal banco, lo porta al tavolo, lo svuota e lo riporta al carrello.
Il disegno è nello stile «fumetto all'italiana» (linee d'inchiostro, ombre tratteggiate, la carta sotto); nelle
**Opzioni** si possono spegnere le linee o tornare al «Cartone» di prima (`gioco/ARCHITETTURA.md`, «Lo stile fumetto»).

1. Apri Godot, **Importa**, scegli `gioco/project.godot`. La prima apertura importa i modelli e ci mette qualche minuto.
2. Premi **F5** (o il triangolo in alto a destra) per avviare.
3. Uno dei giocatori sceglie **Ospita**: il gioco prova ad aprire da solo la porta sul router (UPnP) e mostra un
   **codice partita**. Gli altri scelgono **Entra** e scrivono il codice (oppure l'indirizzo IP di chi ospita).
   Se il router non collabora, chi ospita deve aprire a mano la porta **UDP 24565**, oppure si usa una rete privata
   virtuale tipo Tailscale o ZeroTier e ci si collega con l'indirizzo che dà quella.
4. Quando ci sono tutti, chi ospita fa partire la partita. I personaggi sono quattro, A B C D: con meno di quattro
   giocatori quelli liberi restano fermi, e con `Tab` si passa da uno all'altro.

Per avere un eseguibile da avviare con un doppio clic (e da passare a chi non ha Godot): in Godot, **Progetto →
Esporta**, scegli **Windows** (o Linux) e **Esporta progetto**; la prima volta Godot chiede di scaricare i modelli di
esportazione. Le impostazioni sono già in `gioco/export_presets.cfg`: un file solo, senza le prove. Da riga di comando:
`godot --headless --path gioco --export-release "Windows" export/Evasione.exe`.

Per una partita sempre accesa c'è anche il server senza schermo:
`godot --headless --path gioco -- --server [--porta 24565] [--senza-upnp]`.

| Tasto | Che cosa fa |
|---|---|
| `W A S D` | camminare (`W` è sempre verso l'alto dello schermo) |
| `Z` / `X`, rotella premuta | girare la vista di 90° (con la rotella premuta: un clic gira come `X`, trascinando di lato uno scatto ogni tanto; sul gamepad i dorsali) |
| rotella, `=` / `−` | avvicinare e allontanare la vista (sul gamepad la levetta destra) |
| cursore del mouse | passandoci sopra, una cosa con cui si può fare qualcosa si illumina e accanto al cursore compaiono il nome e le azioni («Avvicinati» se è lontana); se è a tiro, `E` agisce su di lei |
| `Maiusc` / `Ctrl` | correre / accovacciarsi |
| `E` / `F` | azione sull'oggetto evidenziato (in arancio) / seconda azione |
| `G` / `Q` | posare quello che si ha in mano / scorrere fra mano e tasche |
| `Tab` | passare a un personaggio libero |
| `M` / `J` | mappa / taccuino degli indizi (in basso a destra c'è sempre la minimappa del piano dove sei) |
| `Invio` / `Esc` | chat / pausa |
| `F2` / `F3` | fotogrammi al secondo / coni di vista di agenti e telecamere (per le prove) |

**La via di fuga si gioca dall'inizio alla fine**: diciotto passi, dal piede di porco dell'officina al portone, con i
modi di fallire (allarme, richiamo, perquisizione) e la schermata di vittoria quando tutti e quattro sono sulla strada.
In meno di quattro si gioca lo stesso: dove servono due persone (la botola) basta un personaggio libero fermo accanto.
L'obiettivo compare la prima mattina e resta in cima al taccuino (`J`). Se un agente ti richiama, fermati e lasciati
perquisire: corre più di te, e chi scappa fa scattare l'allarme. Dai corridoi si vede dentro le stanze attraverso le
inferriate (e da dentro si vede chi passa): se vedi un agente fra le sbarre, lui vede te. In officina ogni attrezzo che
si vede è vero: si prende dal pannello a sagome, dai banchi, dalla rastrelliera, dallo scaffale e dal carrello, si posa,
si dà e si rimette al suo posto; sul pannello, preso un attrezzo, resta la sua sagoma vuota.

Se il gioco va a scatti, nel menu **Opzioni** (dal menu iniziale o dalla pausa) si sceglie la qualità grafica
**Alta / Media / Bassa**, la risoluzione della scena, schermo intero, sincronia verticale, lo zoom con cui comincia la
vista e se mostrare la minimappa, e nella pagina **Suoni** i volumi (generale, effetti, interfaccia, ambiente) e se
tacere quando la finestra non è in primo piano; le scelte restano salvate. Le persone non hanno voce: quello che
dicono si legge. La grafica usa OpenGL (il
renderer «Compatibility» di Godot), che va anche sulle schede integrate e sui portatili non recenti.

## Che cosa c'è

| Cartella | Che cosa contiene |
|---|---|
| [`gioco/`](gioco/) | Il progetto Godot: codice, dati, modelli, suoni e prove. [`REGOLE.md`](gioco/REGOLE.md) dice come si gioca, con la via di fuga passo per passo (non leggerla se vuoi scoprirla giocando); [`ARCHITETTURA.md`](gioco/ARCHITETTURA.md) come è fatto il codice. |
| [`planimetrie/`](planimetrie/) | Le piante del carcere, le vie di fuga e le routine, come pagine da aprire nel browser. |
| [`strumenti/`](strumenti/) | I programmi che disegnano le piante e preparano i dati del gioco. |
| [`asset/`](asset/) | I modelli 3D, gli script di Blender che li costruiscono e le tavole con le loro immagini. |
| [`suoni/`](suoni/) | La raccolta di 647 suoni gratuiti da cui si scelgono quelli del gioco, con [crediti e licenze](suoni/CREDITI.md) e [altri siti dove cercarne](suoni/FONTI.md). |
| [`CLAUDE.md`](CLAUDE.md) | La guida per chi lavora al progetto, soprattutto per Claude: stato, comandi, decisioni prese, errori da non rifare. |

**Per lavorarci** si parte da [`CLAUDE.md`](CLAUDE.md). La storia di git pesa quasi 1 GB; per scaricare solo quello che
serve:

```bash
git clone --filter=blob:none https://github.com/alessandrobafaro/gioco-evasione-cooperativo-2.git
```

## Le piante, da aprire nel browser

Sono pagine normali in `planimetrie/`: si scaricano e si aprono con un doppio clic.

| File | Che cos'è |
|---|---|
| `1-carcere-quattro-livelli.html` | Il carcere intero: un edificio a corte di 54 × 44 m su quattro livelli (sotterraneo, piano terra, primo piano, tetti), con la sezione e l'elenco di scale, montacarichi e condotti che uniscono i piani. |
| `2-stanze-in-dettaglio.html` | 29 tavole, una per stanza (o gruppo di stanze piccole), ritagliate dalle piante del file 1: stesse misure, stesse porte. Ogni tavola dice dove sta la stanza, com'è nella realtà e che cosa ci si può fare in gioco. |
| `4-vie-di-fuga.html` | Le quattro vie di fuga (cunicolo, tetti, furgone, finestra dell'officina) raccontate a tavole, una per passo, sulle piante del file 1: dove sta ogni giocatore, che cosa prende, dove lo porta. La via 1 e le regole comuni sono scritte come sono nel gioco; le altre tre sono ancora solo progetto. |
| `5-routine-detenuti-agenti.html` | Le routine: orario della giornata, mansioni in loop, tempo libero, mensa, ora d'aria, ronde e posti degli agenti, visite, reazioni al rumore. In cima c'è il simulatore: 44 detenuti e 13 agenti che si muovono sulle piante dei quattro livelli; un clic lancia un oggetto rumoroso, un pulsante fa arrivare un visitatore. |

## Il carcere in breve

Quattro ali attorno a un cortile di 28 × 22 m:

- **Ala A (nord)** — blocco celle su due piani, 32 celle doppie attorno a una sala comune a doppia altezza. Sotto, l'isolamento.
- **Ala B (ovest)** — mensa, cucina, dispensa e baia di carico. Ha un piano solo: il suo tetto basso è la scorciatoia fra le altre ali.
- **Ala C (est)** — infermeria, biblioteca e matricola a terra; sopra, armeria, spogliatoio e ristoro degli agenti.
- **Ala D (sud)** — officina, sala visite e ingresso a terra; sopra, archivio, direttore e uffici.

Nel sotterraneo: lavanderia, deposito, centrale termica, gruppo elettrogeno e un cunicolo che arriva fin sotto la portineria.

Nell'atrio d'ingresso, accanto al portone, c'è il bagno di guardie e visitatori. Al primo piano l'area bagni del
personale sta fra gli uffici e la scala S3. La sala ristoro degli agenti occupa il fondo dell'Ala C, con il frigorifero
dei pranzi e i microonde; l'ufficio del comandante è un piccolo volume sul tetto basso dell'Ala B, contro l'Ala A.
Il posto agente dell'isolamento ha una grata sul corridoio di servizio del sotterraneo, che in fondo ha una telecamera.
Quasi tutte le stanze che danno su un corridoio hanno un'inferriata (sbarre senza vetro) da cui chi passa
vede dentro, segnata anche sulle piante: non i gabinetti, i ripostigli, i locali dei contatori e del gruppo elettrogeno; alle docce e nello
spogliatoio degli agenti è una feritoia alta.

## Le routine in breve

- **Orario**: sveglia e conta alle 7, tre pasti in mensa in due turni, lavoro e tempo libero, un'ora d'aria alle 10:30, visite fra le 14:30 e le 16:30, conta e chiusura alle 21.
- **Lavoranti**: 17 detenuti ripetono un ciclo (cuochi, lavapiatti, scaricatori, pulizie, lavanderia, biblioteca, spaccio, officina) che consuma e riempie scorte condivise.
- **Agenti**: 7 a posti fissi (box, sala controllo, TVCC, portineria, isolamento, due altane) e 6 di pattuglia, con venti minuti di pausa nella sala ristoro a orari fissi. Il portiere pranza dalle 13 alle 14 e lo sostituisce la pattuglia delle Ali C e D.
- **Sotterraneo**: ci scendono solo i due della lavanderia. Gli scaricatori mandano giù col montacarichi le casse del deposito; quando il furgone riparte, la lavanderia le porta sugli scaffali e l'agente del sotterraneo apre il gruppo elettrogeno e guarda.
- **Interruzioni**: un rumore manda la pattuglia più vicina *a piedi*; l'agente dell'isolamento esce a vedere ma non si allontana più di 12 m. Un visitatore ferma due pattuglie per tutto il colloquio. Finita l'interruzione, ognuno riprende quello che stava facendo.

## Da sapere

Misure, arredi e nomi delle stanze sono plausibili per un gioco, ma non vengono dal progetto di un carcere vero.

I suoni sono quasi tutti CC0; una parte dei passi va citata nei crediti del gioco, e la riga pronta è in
[`gioco/suoni/CREDITI.md`](gioco/suoni/CREDITI.md).
