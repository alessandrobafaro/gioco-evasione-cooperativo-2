# Evasione — le regole (MVP, via di fuga 1)

Che cosa succede nel gioco e perché. La via di fuga è «Il cunicolo» (`strumenti/gen4.js`, righe 125–355, e
`planimetrie/4-vie-di-fuga.html`): questo file dice come diventa gioco. Dove la via dice una cosa e questo file tace,
vale la via. Le regole si possono ritoccare: i numeri stanno tutti in `src/gioco/regole.gd`.

## La giornata

- Si comincia alle **06:50** del giorno 1, in cella. Un minuto di gioco dura **3 secondi** (la mattina fino alle 14:30
  dura circa 23 minuti veri). L'orario dei detenuti è quello delle routine; ai giocatori **non** è chiesto di
  rispettarlo (niente conta, niente mensa obbligatoria): contano i luoghi in cui si fanno vedere e, **negli orari di
  lavoro** (08:30–10:30, 11:30–12:00, 14:00–17:30), il proprio posto di lavoro (vedi «Il turno di lavoro»).
- Ogni giorno è un tentativo. Se scatta l'**allarme**, o arrivano le **21:00**, la giornata finisce: schermo nero,
  «Giorno 2», e tutto torna com'era la mattina (oggetti, porte, valvole, personaggi). Resta solo il **taccuino** con
  gli indizi scoperti. Chi ospita può anche chiudere la giornata dal menu di pausa.
- **Vittoria**: tutti e quattro i personaggi (A, B, C, D) sono sulla strada, fuori dal portone.
- **Gli altri detenuti** seguono l'orario delle routine: in cella di notte e alle conte (07:00, 13:30, 21:00), in
  mensa a ogni pasto, in cortile all'ora d'aria (10:30–11:30), al lavoro nei loro turni (cuochi, lavapiatti,
  scaricatori, pulizie di sala comune e corridoi, lavanderia, officina, biblioteca, spaccio). Nel tempo libero giocano
  a carte, chiacchierano e scrivono ai tavoli della sala comune, guardano la tv, chiacchierano in piedi a gruppetti,
  prendono un caffè, l'acqua o una merendina ai distributori (e il vuoto lo buttano nel cestino), passeggiano per la
  sala comune, i corridoi e i ballatoi, vanno in biblioteca, allo spaccio, alle docce, al telefono o si riposano in
  cella; al primo piano giocano a dama e stanno sulla panca. Non commettono infrazioni e non si siedono dove non c'è
  un sedile. Chi è vestito da cuoco è uno dei due cuochi; la divisa da lavoro la porta chi lavora in lavanderia, in
  officina, alle pulizie e allo scarico.

## I quattro personaggi

| | Lavoro | Divisa | Dove può stare oltre alle zone comuni |
|---|---|---|---|
| A, B | lavanderia | da lavorante della lavanderia | sotterraneo: lavanderia, corridoio di servizio, arrivo dello scivolo, disimpegno, deposito, scala S4 e montacarichi |
| C | officina | da lavorante | officina |
| D | pulizie | da lavorante | i corridoi di tutto il carcere, compresi quelli degli agenti al primo piano; il locale biancheria e le docce |

Zone comuni (tutti): celle, sala comune e ballatoi, docce, locale biancheria del piano terra, mensa, cortile,
biblioteca, spaccio, posta, sala visite, corridoi del piano terra fino ai cancelli.

Con meno di quattro giocatori i personaggi liberi restano fermi dove sono; `Tab` passa a un personaggio libero.

**La vista** è isometrica: dall'alto e di sbieco, sul piano dove sta il proprio personaggio. Si gira di 90° con `Z` e
`X` (sul gamepad i dorsali) o con la rotella del mouse premuta: un clic gira come `X`, e tenendola premuta e
trascinando di lato si gira di uno scatto ogni 80 pixel nel verso del trascinamento (a destra come `Z`: si «prende» il
mondo e lo si gira; tornando dove la si è premuta si torna alla vista di prima). Si avvicina e allontana girando la
rotella (o con `=` e `−`); `W` va sempre verso l'alto dello schermo. I muri e gli
arredi alti sono tagliati a 1,25 m sopra il pavimento, così si vede dentro le stanze; le persone non si tagliano mai, e
un compagno coperto da un muro si vede come sagoma del suo colore. I piani di sopra non si vedono; quelli di sotto
solo dove c'è un buco (il vuoto della sala comune, le scale, il cortile). Per prendere o usare qualcosa conta dove è
girato il corpo, non la vista: per scegliere fra due cose vicine ci si gira verso quella, oppure ci si passa sopra con
il cursore.

**Che cosa si può usare.** La cosa su cui agisce `E` (quella «a tiro») è illuminata in arancio, con le sue azioni in
basso. Nella stanza in cui si è, le cose con cui adesso si può fare qualcosa hanno un alone tenue per terra (più tenue
per sedili, letti, lavandini e porte, che sono tanti; arancio e che pulsa piano per quella a tiro), e anche le persone
con cui si può parlare; nelle stanze velate niente aloni. Il cursore del mouse si vede sempre: passandolo su una cosa
con cui si può fare qualcosa, anche lontana, la si illumina di giallo chiaro e accanto al cursore compaiono il nome e
le azioni; se non è a tiro c'è scritto perché: «Avvicinati», «Non ci arrivi da qui» (un muro in mezzo), «Girati da
quella parte» (uno dei posti di un tavolo, alle spalle: `E` sceglie quello davanti). Si agisce sempre e solo con `E` (o `F`), mai con un clic, e solo da
vicino: se la cosa sotto il cursore è a tiro secondo le regole di sempre (distanza, niente muri in mezzo), `E` agisce
su di lei al posto di quella scelta dal corpo. Il cursore conta da quando lo si muove a quando si cammina con i tasti:
chi gioca con la tastiera o il gamepad vede tutto come prima, aloni compresi. Le persone che il velo nasconde non si
illuminano e non hanno nome nemmeno sotto il cursore; le cose delle stanze velate sì, ma senza dire chi c'è.

## Le stanze in cui non si è

- Tutte le stanze del mio piano si vedono sempre, ma quelle in cui il mio personaggio non è (quello che controllo su
  questo computer: cambia con `Tab`) sono coperte da un **velo** lattiginoso, all'altezza a cui la vista isometrica
  taglia i muri: si vede la pianta, non chi c'è dentro. Corridoi, nodi, ballatoi e cortile sono stanze come le altre;
  una tromba delle scale (o il montacarichi) è una stanza sola per tutti i piani. Si vela solo il piano su cui sto;
  anche i buchi verso il piano di sotto (il cortile e la sala comune visti dal primo piano) sono velati.
- Le **persone della simulazione** (detenuti, agenti, personale, visitatori) si vedono solo nella mia stanza e sulla
  **soglia** di un suo passaggio (porte, porte a sbarre, cancelli, serrande, varchi): fino a 60 cm oltre il filo del
  muro, per la larghezza del vano; dietro una porta piena chiusa no. E nelle stanze che sto guardando attraverso una
  grata (vedi «Le grate» qui sotto). Con la persona spariscono quello che ha in mano e il suo fumetto.
- **Sempre visibili**: gli altri giocatori, con il nome; chi ha appena detto qualcosa a un giocatore (una battuta,
  «Fermo lì!», la perquisizione, il rimprovero e il suo fumetto) per 8 secondi, e comunque finché dura il richiamo, la
  perquisizione o il rimprovero di quel giocatore; un agente che corre (insegue un richiamato, va a vedere un rumore) e
  per 2,5 secondi dopo che si è fermato. Non c'è un'eccezione per la pattuglia mandata a spegnere la radio o la tv:
  ci va camminando, e chi è stato mandato lo sa solo il computer che ospita.
- È solo quello che si vede su questo schermo: gli agenti vedono, sentono e richiamano come prima, i rumori si
  sentono, mappa e minimappa (che mostrano solo i giocatori) non cambiano.
- Cambiando stanza il velo della stanza in cui si entra si scioglie, e quello della stanza che si lascia torna, in un
  quarto di secondo. Sulla soglia la stanza cambia a metà del vano, con 15 cm di tolleranza.
- **Le grate**: una stanza in cui non sono si vede come se ci fossi dentro (senza velo, con chi c'è, quello che ha in
  mano e i fumetti) se la sto guardando attraverso una grata. Sono grate tutte le aperture fatte di sbarre o di vetro
  che lasciano vedere all'altezza degli occhi: i cancelli delle celle e le porte a sbarre, i cancelli scorrevoli e le
  cancellate, aperti o chiusi; le inferriate sui corridoi; le finestre con l'inferriata fra due posti dell'edificio
  (le celle e i corridoi sul cortile, l'ufficio del comandante e la biancheria sul tetto basso); la grata del posto
  agente dell'isolamento; i vetri blindati (portineria sull'atrio, box degli agenti, sala controllo sulla bussola), che
  lo sguardo delle guardie già attraversa. **Non** lo sono le porte piene, nemmeno quelle a vetri e nemmeno spalancate
  (di lì si vede solo chi sta sulla soglia), le serrande, le porte del montacarichi, i varchi aperti e le inferriate
  alte sopra la testa (docce, spogliatoio). La gabbia degli attrezzi sta dentro l'officina e non separa due stanze.
- **Quando la guardo**: sono nella stanza dall'altra parte della grata, sullo stesso piano, a non più di **3 m** dal
  muro, e non troppo di lato: oltre il bordo della grata al più 30 cm più quanto sono lontano dal muro (un cono di 45°
  per parte); e fra me e la grata non c'è un muro. Non contano il verso del personaggio né la rotazione della vista.
  Vale nei due versi: dal corridoio si guarda la stanza, dalla stanza il corridoio; dalla cella la sala comune (da
  quasi tutta la cella: non dal fondo), dalla sala comune la cella. Si possono guardare più stanze insieme (in mezzo
  alla sala comune di solito una o due celle per fila, dal corridoio dell'Ala D l'officina e il cortile). Una stanza
  guardata resta scoperta finché non mi allontano di mezzo metro in più (oltre 3,5 m dal muro, o 80 cm più di lato), così
  sul bordo non sfarfalla; il velo va e viene nello stesso quarto di secondo di quando cambio stanza.
- Della stanza guardata si vede chi sta dentro e sulle soglie dei suoi passaggi, come se ci fossi. Il cursore indica
  anche le sue persone; gli aloni invece restano quelli della stanza in cui sono davvero. Una grata di un altro piano non
  scopre niente. Anche questo è solo quello che si vede sul mio schermo: lo sguardo delle guardie non cambia.
- Non si guardano da fuori (nessuna grata): nel sotterraneo il locale contatori, il gruppo elettrogeno, il locale
  pompe e il pianerottolo della S4; al piano terra il ripostiglio delle pulizie, le docce (la feritoia è alta) e il loro
  disimpegno, il quadro elettrico, la degenza; al primo piano il deposito, lo spogliatoio agenti (feritoia alta) e i
  bagni del personale; le scale, il montacarichi e i tetti.

## Farsi vedere

Vedono: gli **agenti**, il **personale** (tecnico, medico, capo d'arte) e le **telecamere** accese. Gli altri detenuti no.
Un agente vede in un cono di 110° fino a 14 m, se non ci sono muri in mezzo; al buio, 2 m. Una telecamera vede nel
cono disegnato in pianta.

Le **inferriate sui corridoi** (sbarre senza vetro fra un corridoio e la stanza che ci dà sopra: mensa, cucina,
lavanderia, officina, biblioteca, infermeria, uffici, sala ristoro…) non fermano lo sguardo, come i cancelli e le porte
delle celle: chi passa nel corridoio vede dentro la stanza, chi è dentro vede chi passa, e **se vedi un agente
attraverso le sbarre, lui vede te**. Non ci si passa (né in piedi né accovacciati, né con gli oggetti). Quelle delle
docce e dello spogliatoio degli agenti sono strette e in alto, sopra la testa: da lì non si vede dentro e non si è visti.
Sulla mappa e sulla minimappa sono un filo sottile con le sbarre di traverso.

Ogni luogo, per ogni personaggio, è **permesso**, **fuori posto** o **vietato**:

- *vietato*: le stanze che le routine vietano ai detenuti (uffici, armeria, sala ristoro, sala controllo, portineria,
  atrio, infermeria senza essere stati portati, locali tecnici, isolamento, tetti…), e tutto il sotterraneo per C e D.
- *fuori posto*: i luoghi di lavoro degli altri (officina per chi non è C, cucina e dispensa, sotterraneo consentito
  ad A e B ma non in quel momento…). Per ora: officina per A, B, D; cucina, dispensa e baia per tutti.
- *permesso*: il resto, secondo la tabella sopra.

Chi è visto si accorge di essere guardato (indicatore sullo schermo che si riempie in **1,2 secondi** di sguardo
continuo e si svuota quando lo sguardo cessa). Quando è pieno:

- in un luogo **vietato**, o mentre si colpisce qualcuno, o accanto a una persona stesa a terra, o davanti a una
  botola forzata → **allarme**;
- in un luogo **fuori posto**, o mentre si stacca il piede di porco dal pannello dell'officina → **richiamo**:
  l'agente raggiunge il giocatore, lo perquisisce, sequestra gli oggetti rubati e lo riaccompagna in sala comune.
  Il personale non insegue: chiama un agente.
- facendo una cosa **non consentita** di tutti i giorni (l'estintore in mano, una cartaccia per terra, un oggetto in
  mano fuori dal suo posto: il vassoio fuori dalla mensa, **il piede di porco fuori dall'officina**…), e solo se a
  vedere è un **agente** → **rimprovero** (vedi «Il rimprovero»). Vale meno del richiamo e dell'allarme: se il
  giocatore è anche in un luogo fuori posto o vietato, conta quello.
- negli orari di lavoro, finita la tolleranza, **fuori dal proprio posto di lavoro**, e solo se a vedere è un
  **agente** → **rimandato al lavoro** (un rimprovero che porta al posto di lavoro invece che in cella; vedi «Il turno
  di lavoro»). È la più leggera di tutte: conta solo se non c'è nient'altro.

**Scoperto** con un oggetto vuol dire: un agente lo vede **in mano** fuori dal suo posto (vedi «Ogni cosa al suo
posto») per 1,2 secondi di sguardo. La mano si vede sempre; le **tasche no**: un oggetto piccolo in tasca lo trova solo
una perquisizione (e i rubati, trovati, si sequestrano). Il personale e le telecamere non tolgono niente a nessuno.

**Richiamati, non si scappa.** L'agente che insegue corre più svelto di un giocatore che corre (3,6 m/s contro 3,2) e
va dove il giocatore è stato visto l'ultima volta (da lui, da una telecamera o dal personale). Chi si ferma viene
perquisito; chi corre via viene raggiunto e perquisito lo stesso; chi gli sparisce alla vista (l'agente arriva dove
l'aveva visto e per 8 secondi non lo vede più) è **scappato → allarme**. Se l'agente non riesce nemmeno ad arrivare
(strada sbarrata) lascia perdere dopo un minuto.

**Perquisizioni** (dalle 12:00, se in officina manca il piede di porco): gli agenti di ronda fermano e perquisiscono
ogni giocatore che vedono entro 3 m. Gli oggetti rubati sequestrati sono persi per la giornata.

**Le ronde guardano nelle stanze.** Lungo il giro l'agente di ronda si ferma davanti alle porte di alcune stanze,
apre, fa un passo sulla soglia **senza entrare**, guarda dentro 3–5 secondi girando appena la testa, torna indietro e
la porta si richiude. Dalla soglia vede solo quello che si vede dal vano: **chi sta in un angolo lungo il muro della
porta non lo vede**, chi sta in mezzo alla stanza o davanti alla porta sì (e allora vale tutto quello che vale di solito:
richiamo, allarme, rimprovero; se va incontro a qualcuno, entra e vede anche gli angoli). Le stanze, sempre le stesse e
a ogni giro: ripostiglio delle pulizie e posta (ronda delle celle, circa ogni 33 minuti di gioco), deposito del primo
piano (ronda dei ballatoi, circa 30), dispensa (ronda dell'Ala B, circa 28), matricola, segreteria e uffici (ronda delle
Ali C e D, circa ogni ora e mezza). Mai nelle celle, nelle docce, in infermeria, nel box degli agenti e nella sala
ristoro. L'angolo cieco è largo nella dispensa e negli uffici (tutta la parte ovest), nella posta è una fascia lungo il
muro della porta, verso nord; nel ripostiglio
delle pulizie e nel deposito del primo piano è un quadratino accanto alla porta, nella segreteria e nella matricola
quasi niente. Mentre guarda dentro gli si può parlare, sente i rumori e insegue come sempre; poi riprende il giro.

**In mensa c'è sempre una guardia.** A ogni pasto un agente arriva in sala circa un quarto d'ora prima (07:15,
11:45, 17:45) e ci resta finché non è uscito l'ultimo detenuto del secondo turno: in piedi lungo il muro ovest, accanto
alla pedana dell'agente o più a sud, guardando tavoli, fila e cancello, e ogni tanto si sposta dall'uno all'altro
punto. Non intralcia la fila, i tavoli, il banco, il carrello né il cancello. In quel quarto d'ora prima dei pasti la
sua ronda dell'Ala D resta senza nessuno.

## Parlare con le guardie

`E` «Parla» davanti a un agente (entro 1,8 m): l'agente **si ferma**, si gira verso chi gli parla e dice una battuta
(nel riquadro delle frasi, a chi parla e ai compagni entro 3 m). Le battute cambiano con l'agente, l'ora della
giornata e quello che sta facendo; ogni tanto ne dice una **utile**: a che ora c'è il prossimo appuntamento
dell'orario (pranzo, conta, ora d'aria…), dove si dovrebbe stare adesso, dov'è il posto di lavoro di chi gli parla.

- Resta fermo **6 secondi**, o meno se ci si allontana più di **3 m** (o si cambia piano), poi riprende la sua giornata
  da dove l'aveva lasciata: la stessa ronda, la stessa tappa; se nel frattempo è cambiato l'orario, il compito nuovo.
- Un'altra battuta (anche di un compagno: l'agente si gira verso l'ultimo che gli ha parlato) lo tiene fermo ancora,
  ma una chiacchierata dura **al massimo 10 secondi**. Poi riparte e per **60 secondi** non si ferma più con nessuno:
  «Non ho tempo, circola.» Non si tiene una guardia ferma per sempre.
- Mentre parla **continua a guardare**: è girato verso chi gli parla, e chi è fuori posto davanti a lui viene
  richiamato come sempre.
- Non si ferma mai durante un allarme, un inseguimento o una perquisizione, la conta, una scorta o una visita, il
  controllo di un rumore, un ordine della via, né con chi è stato richiamato: risponde con una battuta secca e tira
  dritto. Se mentre parla arriva qualcosa di più importante (un rumore, un richiamo, la conta) se ne va subito.
- Il **personale** (tecnico, medico, capo d'arte) risponde ma non si ferma.
- I dialoghi della via restano quelli: finché la lamentela sul frigorifero della sala ristoro non è nel taccuino, la
  prima cosa che dice un agente è quella; con un ferito alle docce, «Parla» apre la scelta. Anche lì l'agente si ferma,
  con gli stessi limiti.

I numeri stanno in `src/gioco/regole.gd` (`CHIACCHIERA_*`), le battute in `dati/chiacchiere.json`.

## Oggetti

- In **mano** un oggetto alla volta, visibile a tutti; in **tasca** fino a tre oggetti piccoli, che non si vedono e si
  trovano solo con una perquisizione. La regola delle tasche è una sola: **in tasca va quello che sta in un pugno**
  (`"grande": false` in `dati/oggetti.json`): fermaporta, chiavi del tecnico, lassativo, bottiglietta, merendina,
  caffè, foto, libro, rifiuti. Il resto è **grande** e si porta solo in mano, in vista: piede di porco, lenzuola
  sporche, asciugamano, vassoi, cesta, mocio, estintore.
- `E` prende / usa ciò che è evidenziato davanti al giocatore; `F` è la seconda azione (colpire, nascondere, dare);
  `G` posa a terra; `Q` scorre fra mano e tasche: l'oggetto piccolo in mano va in tasca, se c'è posto (la mano resta
  vuota), se no si scambia con il primo in tasca; a mano vuota il primo in tasca va in mano.
- Un oggetto si può **dare** a un compagno vicino (anche attraverso le sbarre), **posare**, **mettere dentro** a un
  contenitore (essiccatoio, borsa, carrello, frigorifero), **lanciare nello scivolo**.
- Oggetti rubati (li sequestrano): piede di porco, chiavi del tecnico, lassativo.

### Ogni cosa al suo posto

Quasi ogni oggetto ha un **posto** (tabella sotto): lì in mano va bene. Fuori, chi lo tiene **in mano** ed è visto
da un **agente** per 1,2 secondi è **rimproverato** (vedi «Il rimprovero»): l'agente glielo toglie, il giocatore torna
nella sua cella e l'oggetto torna dove stava la mattina. La regola è una per tutti: gli oggetti di tutti i giorni (il
blocco `scena` del tipo, con `dove`), gli oggetti della via (`dove` nel tipo) e ogni tipo nuovo che ne ha uno (gli
attrezzi dell'officina con `"scena": {"lecito": true, "dove": "officina"}`). Il personale e le telecamere non fanno
niente; le tasche non si vedono; un oggetto **dentro** un contenitore (l'essiccatoio, il carrello) non è in giro.

Niente scorciatoie:

- **sotto gli occhi**: chi è visto con l'oggetto in mano (l'indicatore si è cominciato a riempire) e intanto lo mette in
  tasca o lo posa lì accanto (entro 3 m, per terra o in un contenitore che non è il suo posto) è rimproverato lo
  stesso, e l'oggetto torna al suo posto: l'agente l'ha visto. Vale finché l'indicatore non si è svuotato del tutto
  (da pieno, 2,4 secondi senza essere guardati). Rimetterlo davvero al suo posto, o darlo a un compagno, chiude lì;
- **posato in giro**: un oggetto lasciato fuori dal suo posto (per terra in corridoio, anche il piede di porco), quando
  un agente lo vede per 1,2 secondi, torna al suo posto («E questo cosa ci fa qui? Al suo posto.»).

Dove si può stare lo decidono i luoghi (sopra); il turno di lavoro dice soltanto dove si **deve** stare negli orari
di lavoro (vedi «Il turno di lavoro») e non cambia dove si tengono gli oggetti. La leva in mano a C in officina va
bene perché C ci lavora; A, in officina, è fuori posto lui (richiamo), con o senza la leva.

| Oggetto | Dove si può tenere in mano | Grande / piccolo | Rimproverati, torna… |
|---|---|---|---|
| **piede di porco**, e ogni attrezzo dell'officina | in officina | grande: sempre in vista | sul pannello degli attrezzi |
| **chiavi del tecnico** | da nessuna parte (non sono roba tua) | piccole: in tasca non si vedono | nella borsa del tecnico |
| **lassativo** | in infermeria (anche nella degenza) | piccolo | sul carrello dei farmaci |
| **lenzuola sporche** | locale biancheria (piano terra e primo piano), lavanderia, corridoio di servizio, arrivo dello scivolo, disimpegno, deposito | grandi | sul carrello della biancheria |
| **fermaporta** | corridoio dell'Ala B e cortile; **sotto una porta** fa il suo lavoro e non è mai fuori posto | piccolo | alla porta del cortile |
| borsa del tecnico | non si prende (la porta lui) | — | — |
| estintore | da nessuna parte: in mano è sempre un'infrazione | grande | sulla staffa |
| vassoi (colazione, pranzo, sporco) | in mensa | grandi | al banco (sparisce) |
| cesta del bucato | in lavanderia (lavanderia, corridoio di servizio, arrivo dello scivolo, disimpegno, deposito) | grande | in lavanderia |
| mocio | dove si fanno le pulizie: corridoi, nodi, sala comune, mensa, docce, biancheria, biblioteca, spaccio, posta, ballatoi… | grande | sul carrello delle pulizie |
| asciugamano | celle, sala comune, docce, disimpegno ovest, nodo ovest, biancheria; al primo piano lo stesso con i ballatoi; in lavanderia | grande | nell'armadietto (o sparisce) |
| libro | biblioteca, celle, sala comune, corridoi B, C, D, nodi, disimpegno est, cortile, ballatoi | piccolo | sparisce (alla biblioteca) |
| bottiglie, merendine, caffè, rifiuti, la propria foto | ovunque | piccoli | — |

Le zone sono in `dati/scena.json` → `zone` (gruppi di stanze per piano), le frasi in `frasi` (`fuori_posto_<zona>`,
o la `frase` del tipo), il perché dell'indicatore in `dove_si_tiene`, dove torna un oggetto della via in `dove_torna`.

## Le cose di tutti i giorni

Oltre agli oggetti della via, nel carcere ci sono le cose di tutti i giorni (`src/gioco/scena.gd`, `dati/scena.json`,
gli oggetti con il blocco `scena` in `dati/oggetti.json`). Tutto quello che succede si vede su tutti i computer e chi
entra a partita iniziata lo trova così. Le azioni con una durata si fanno fermi (si può smettere lasciando il tasto).

| Dove | Che cosa (tasto) | Che cosa succede |
|---|---|---|
| 21 **estintori** appesi al muro, all'altezza del petto, con il cartello: corridoi, nodi, mensa, cucina, officina, atrio, lavanderia, centrale, generatore… | `E` Prendi l'estintore; con l'estintore in mano `E` Riappendi alla staffa | la staffa resta al muro, vuota. **Tenerlo in mano è sempre un'infrazione** |
| **distributori** (sala comune, sala visite, sala ristoro degli agenti) | `E` Usa il distributore → si sceglie: bottiglia d'acqua, merendina, caffè | lo si ha in mano (non con le mani occupate e le tasche piene) |
| con in mano bottiglia, merendina, caffè | `E` Bevi / Mangia la merendina / Bevi il caffè (1,2–1,5 s) | resta la bottiglia vuota, la cartaccia, il bicchierino: **rifiuti** |
| **cestini** accanto a ogni gruppo di distributori (e in mensa, atrio, sala visite, uffici) | `E` Butta … nel cestino | il rifiuto sparisce. Posato per terra (`G`) è un'infrazione |
| **armadietti** delle celle (quelli della C4 sono di A, B, C, D) | `E` Apri; aperto `E` Prendi qualcosa / Metti … nell'armadietto, `F` Chiudi (a mani vuote) | dentro: asciugamano, bottiglia d'acqua, foto di casa. Quello di un altro si apre lo stesso: è **frugare** |
| con in mano la foto | `E` Guarda la foto | si legge il retro |
| **scaffali degli asciugamani** (docce, biancheria, lavanderia) e **dei libri** (biblioteca) | `E` Prendi un asciugamano / un libro; `F` Rimetti … sullo scaffale | con il libro in mano `E` Leggi (un passo del libro) |
| **banco della distribuzione** in mensa, solo ai pasti (colazione, pranzo, cena) | `E` Prendi il vassoio | il vassoio della colazione o del pranzo |
| **sedie, sgabelli, panche** (gli arredi con l'etichetta «sedia»: tavoli della mensa e della sala comune, celle, biblioteca, sala visite, officina, docce…) | `E` Siediti (girati verso il tavolo); seduti `E`/`F` Alzati | seduti con il vassoio: `E` Mangia / Fai colazione (2,5 s) → vassoio sporco |
| **carrello dei vassoi** in mensa | `E` Rimetti il vassoio sul carrello | il vassoio sparisce |
| **letto di sotto** di ogni cella | `E` Stenditi sul letto (a mani vuote); `E` Alzati | sul letto di un'altra cella è un'infrazione |
| **lavandini**, **gabinetti**, **docce** | `E` Lavati le mani, `F` Bevi un sorso d'acqua; Usa il gabinetto; Fatti la doccia (1–3 s) | un messaggio |
| **televisori** (sala comune, tutte le celle, sala ristoro) | `E` Accendi / Spegni la tv | lo schermo si accende per tutti; quella della sala comune è già accesa al mattino. Accesa fuori orario richiama una guardia: «Gli oggetti che servono a giocare» |
| **mocio** sul carrello delle pulizie | `E` Prendi; in mano `E` Passa il mocio (2 s); `E` sul carrello lo rimette | il pavimento luccica |
| **ceste del bucato** in lavanderia | `E` Prendi, `G` posa | restano in lavanderia |

Dove può stare ogni cosa: la tabella di «Ogni cosa al suo posto», sopra.

Sono **infrazioni** (le vede solo un agente; il personale e le telecamere no; le tasche non si vedono):

- avere in mano l'estintore;
- avere in mano un oggetto fuori dal suo posto (il vassoio fuori dalla mensa, la cesta fuori dalla lavanderia, il
  piede di porco fuori dall'officina…), o averlo appena messo in tasca o posato sotto gli occhi dell'agente;
- avere in mano la roba di un altro (la foto presa dall'armadietto di un'altra cella);
- buttare un rifiuto per terra: per 10 secondi, finché si resta entro 3 m;
- frugare: stare entro 1,8 m dall'armadietto di un altro che si è aperto;
- stare sdraiati sul letto di un'altra cella.

Un oggetto lasciato fuori posto (un rifiuto per terra, la cesta in corridoio, il vassoio in sala comune, il piede di
porco in corridoio), quando un agente lo vede per 1,2 secondi, torna al suo posto («E questo cosa ci fa qui? Al suo
posto.»). Il giorno dopo tutto torna com'era la mattina.

## Il rimprovero

Quando l'indicatore si riempie per un'infrazione di tutti i giorni (in ambra, «Rimprovero»):

1. l'agente si ferma, si gira verso il giocatore e dice la sua frase («Ehi! L'estintore non è un giocattolo! In cella,
   subito!»): il giocatore rimproverato la legge nel riquadro in basso, gli altri la vedono in un fumetto sopra la
   testa dell'agente;
2. il giocatore resta fermo per **2 secondi**; sul suo indicatore, in ambra, c'è il perché («Il piede di porco si
   tiene in mano solo in officina. Torni in cella, e quello che hai spostato torna a posto.») e tra i messaggi la
   conseguenza («… e il piede di porco torna sul pannello dell'officina.»);
3. il suo schermo si oscura (**0,8 secondi**) e, a metà, il giocatore è **nella sua cella** (la C4), senza camminare;
4. nello stesso momento **gli oggetti di tutti i giorni che ha spostato tornano al loro posto**: quelli che ha in mano o
   in tasca e quelli che ha lasciato in giro (l'estintore sulla staffa, la cesta in lavanderia, la foto nell'armadietto
   di chi è; i rifiuti, i vassoi, le bottiglie spariscono), e l'armadietto che aveva aperto si richiude. Degli
   oggetti della via torna al suo posto **solo quello per cui è stato rimproverato** (il piede di porco sul pannello,
   le chiavi nella borsa del tecnico), se ce l'ha ancora addosso o l'ha appena posato lì; gli altri restano dove sono
   (il rimprovero non è una perquisizione: il lassativo in tasca resta in tasca);
5. poi **10 secondi di tregua**: niente rimproveri e niente richiami (gli allarmi sì).

Durante un richiamo o un allarme non ci sono rimproveri. Gli altri giocatori leggono «B è stato rimproverato da … ed è
tornato in cella.». Una perquisizione rimette al suo posto anche l'estintore e la roba degli altri.

Negli orari di lavoro c'è anche il rimprovero che **rimanda al posto di lavoro** invece che in cella: è lo stesso, con
le differenze dette in «Il turno di lavoro».

## Il turno di lavoro

Negli orari di lavoro ogni personaggio ha un **luogo designato**: il suo posto di lavoro e le sue immediate
vicinanze. Gli agenti che lo vedono altrove prima lo invitano ad andarci, poi ce lo rimandano.

**Gli orari** sono quelli dei turni dei lavoranti nelle routine (`dati/routine.json`, le fasce `mattina`,
`mattina2`, `pomeriggio`), uguali per i tre mestieri: **08:30–10:30**, **11:30–12:00**, **14:00–17:30**. Fuori da
questi orari (colazione, ora d'aria 10:30–11:30, pranzo e conta 12:00–14:00, la sera) la regola non c'è.

**I luoghi** (`dati/lavoro.json`):

| | Luogo designato | Dove si arriva, rimandati |
|---|---|---|
| A, B (lavanderia) | sotterraneo: lavanderia, corridoio di servizio, arrivo dello scivolo, disimpegno, deposito; la scala S4 con i suoi pianerottoli (anche quello del piano terra) e il montacarichi | in mezzo alla lavanderia, lontano dalle macchine |
| C (officina) | l'officina e il tratto del corridoio dell'Ala D davanti alla sua porta a sbarre | in officina, nello spazio libero a sud |
| D (pulizie) | il ripostiglio delle pulizie e dove si fanno le pulizie: corridoi e nodi del piano terra, disimpegni, sala comune, pianerottolo della S4, docce, locale biancheria, mensa, biblioteca, spaccio, posta; al primo piano ballatoi, sala comune, nodo ovest, disimpegni, biancheria, bussola e i corridoi delle Ali C e D | nel ripostiglio delle pulizie, accanto al carrello |

Ogni stanza del luogo designato è anche un luogo permesso a quel personaggio (la prova lo controlla): il turno non
rende lecito niente che prima non lo fosse. Il ferito sul lettino dell'infermeria (passo 9) è al suo posto finché ci
resta.

**La tolleranza.** A ogni inizio turno (08:30, 11:30, 14:00) chi non è al suo posto ha **25 minuti di gioco (75
secondi veri)** per arrivarci. Bastano per il tragitto più lungo, a passo: dal fondo del cortile alla lavanderia,
circa 87 m e una scala, 62 secondi; la prova lo rimisura sulla griglia della simulazione e vuole almeno il 15% di
margine. Ogni ripresa (dopo l'ora d'aria, dopo pranzo) ha la sua tolleranza intera. Un messaggio la annuncia:
«Comincia il turno di lavoro, fino alle 10:30: in lavanderia. Hai 25 minuti per arrivarci.»

- **Durante la tolleranza** un agente che vede il giocatore fuori dal suo posto per 1,2 secondi (come per
  accorgersi di qualunque cosa) lo **invita** soltanto: un fumetto sopra la sua testa e la frase nel riquadro del
  giocatore, con il suo nome («Al lavoro: in lavanderia.», «Il tuo turno è in officina. Muoviti.»). Non si ferma, non
  ferma nessuno, non toglie niente, l'indicatore non si riempie; il velo lascia vedere l'agente che parla. Lo stesso
  agente non invita lo stesso giocatore più di una volta ogni **30 secondi**, e fra due inviti allo stesso giocatore
  passano almeno **8 secondi**. Se c'è un'altra infrazione (un luogo fuori posto, un oggetto in mano) vale quella, e
  niente invito.
- **Finita la tolleranza**, chi è fuori dal suo posto è in infrazione: un agente che lo vede per 1,2 secondi lo
  **rimprovera e lo rimanda al lavoro**. È il rimprovero di sempre (si ferma 2 secondi, lo schermo si oscura, gli
  oggetti di tutti i giorni che ha spostato tornano al loro posto, 10 secondi di tregua), ma il giocatore si ritrova
  **al suo posto di lavoro**, non in cella: in un punto dentro il locale, fuori dagli arredi, lontano dalle porte; il
  primo libero di quattro, così non si finisce addosso a un altro. Degli oggetti della via torna al suo posto solo
  quello che **là** sarebbe fuori posto (il fermaporta in mano a C, rimandato in officina, torna alla porta del
  cortile). La frase è del mestiere («Il turno è cominciato da un pezzo! Giù in lavanderia, subito!»); sull'indicatore
  «Sei fuori dal tuo posto di lavoro (in lavanderia). Torni al tuo posto di lavoro, e quello che hai spostato torna a
  posto.»; gli altri leggono «… ed è tornato al lavoro.». La tolleranza non ricomincia: uscito di nuovo, dopo la
  tregua, è di nuovo rimandato.
- Come ogni rimprovero lo fanno **solo gli agenti**: il personale e le telecamere no.

**Precedenza**: vince l'infrazione più grave. **Allarme** (luogo vietato, il pugno, il ferito, la botola) >
**richiamo** (luogo fuori posto, il gesto di staccare la leva) > **rimprovero in cella** (oggetti, estintore, rifiuti…)
> **rimandato al lavoro**. Così D in cucina è richiamato, non rimandato; A con l'estintore in mano fuori dalla
lavanderia torna in cella, e l'estintore sulla staffa.

**Quando la tolleranza si ferma o ricomincia.**

- Si **ferma** (i minuti non contano) per chi nessuno controlla (i personaggi liberi: restano dove li si è lasciati, e
  nessuno li invita o li rimprovera), per chi è in mano alle guardie (richiamo, perquisizione, rimprovero), portato in
  braccio, steso a terra, su una scala a pioli o giù per lo scivolo, nascosto (nel carrello), o fuori dal portone. Chi
  prende un personaggio con `Tab` gli trova la tolleranza che gli restava.
- **Ricomincia intera** quando le guardie lo hanno messo altrove: dopo un richiamo o una perquisizione (riaccompagnato
  in sala comune), dopo un rimprovero in cella, e quando il medico rimanda il ferito in sezione.

**Sullo schermo**, accanto all'ora, una riga per il proprio personaggio negli orari di lavoro: «Al lavoro fino alle
10:30 · in lavanderia · 24 min per arrivarci» durante la tolleranza, «Al lavoro fino alle 10:30 · in lavanderia» al
suo posto, e, discreto, in ambra, «Sei fuori dal tuo posto di lavoro: in lavanderia» quando un agente che lo vedesse
lo rimanderebbe al lavoro.

Decide il computer che ospita; i client leggono la scadenza della tolleranza dallo stato condiviso. I numeri sono in
`src/gioco/regole.gd` (`LAVORO_TOLLERANZA_MINUTI` 25, `LAVORO_TOLLERANZA_MARGINE` 1,15,
`LAVORO_INVITO_PAUSA_AGENTE_SECONDI` 30, `LAVORO_INVITO_PAUSA_SECONDI` 8, `LAVORO_INVITO_FUMETTO_SECONDI` 3,
`LAVORO_ARRIVO_METRI` 0,7); i luoghi, i punti d'arrivo e le frasi in `dati/lavoro.json`.

I numeri sono in `src/gioco/regole.gd`: `RIMPROVERO_SECONDI` 2, `DISSOLVENZA_SECONDI` 0,8, `TREGUA_RIMPROVERO_SECONDI`
10, `RIFIUTO_SECONDI` 10, `RIFIUTO_METRI` 3, `FRUGARE_METRI` 1,8, `ABBANDONATO_SECONDI` 1,2, `NASCOSTO_METRI` 3. Le
frasi degli agenti, le zone e la cella dove si torna sono in `dati/scena.json`.

## Porte

- Le porte fra luoghi permessi ai detenuti si aprono a mano (`E`) e si richiudono da sole. Le celle sono aperte dalle
  07:00 alle 21:00. Le porte delle celle sono inferriate: si aprono verso la sala comune (o il ballatoio) e, anche
  chiuse, non fermano lo sguardo (chi è in cella si vede da fuori, e da dentro si vede fuori).
- Le porte verso i luoghi vietati sono chiuse a chiave per i detenuti, salvo quelle che la via lascia aperte
  (locale contatori, sala ristoro, corridoi degli agenti per chi fa le pulizie). Agenti e personale passano ovunque.
- Porta del **gruppo elettrogeno**: si apre con le chiavi del tecnico e si richiude da sola; il fermaporta la tiene aperta.
- Porte **elettriche** (porta dell'atrio, portone, cancelli): chiuse; con il **buio** si aprono a mano.
- **Botole**: quella del corridoio si forza con il piede di porco (prima un rumore, poi cede) e la sollevano in due;
  quella della portineria si apre da sotto.

## Rumori

Un rumore ha un punto e un raggio: gli agenti che lo sentono a piedi (secondo le routine) vanno a vedere, guardano
attorno per qualche secondo e tornano. Fanno rumore: ferro che cade nel carrello senza lenzuola sotto (15 m), una
persona che cade nel carrello senza lenzuola (15 m), il piede di porco sul chiusino (22 m), la pila dei vassoi o un
secchio urtati (15 m, qui sotto).

## Gli oggetti che servono a giocare

Tre cose del carcere aiutano chi gioca, se le usa con giudizio. Tutto quello che succede si vede su tutti i computer e
chi entra a partita iniziata lo trova così (la pila per terra, la radio accesa). I numeri sono in
`src/gioco/regole.gd` (`LAVAGNA_*`, `RUMOROSO_*`, `DISTRAZIONE_*`); un minuto di gioco dura 3 secondi.

### La lavagna dei turni

- È nel **box agenti** (piano terra, nodo est), appesa alla parete est. Il box è chiuso, ma la lavagna si legge da
  fuori, **attraverso il vetro** sul lato sud del box, stando nel nodo est (entro 3,2 m). Si vede bene dal lato ovest
  del vetro, accanto all'inferriata della sala comune; da più a est la nasconde il telaio della finestra.
- `E` tenuto **2,5 secondi**, «Leggi la lavagna»: si apre un riquadro, solo per chi l'ha letta. Per ogni ronda (Moretti,
  blocco celle; Fontana, ballatoi; Rinaldi, Ala B; Gatti, Ali C e D; Mariani, Ala B sud e Ala D) dice in che stanze
  l'agente guarda dentro, quanto dura un giro, dove sta adesso e che cosa fa, i **prossimi tre passaggi** nei punti
  chiave (le soste e le occhiate dentro le stanze) con l'ora, e che cosa farà dopo (il presidio della mensa, il
  cortile, la conta). In fondo: chi presidia la mensa e quando, chi sta in cortile all'ora d'aria, chi fa le conte.
  `E`, `F` o `Esc` la chiudono.
- I passaggi sono quelli veri della giornata, calcolati sul giro della ronda: sbagliano di qualche secondo al più
  (nella prova di una giornata intera mai più di un minuto di gioco). Valgono **finché nessuno disturba la ronda**:
  un rumore, una chiacchierata, una radio accesa la portano fuori tempo, e la lavagna non lo sa (va riletta).
- **Non dice** le pause degli agenti, il cambio del portiere a pranzo, la pattuglia del sotterraneo: lì scrive solo
  «poi fuori dal giro per un po'», senza ora, e non prevede passaggi oltre il prossimo cambio d'orario. (Sono cose
  della via 1, che non deve diventare più facile per caso.)
- **Il rischio**: mentre la si legge, e per **4 secondi** dopo se si resta entro 3,5 m da dove la si è letta, si sta
  «sbirciando nel box»: è un'infrazione (rimprovero) se la vede un agente. Davanti al box passano le ronde (Moretti e
  Gatti si fermano nel nodo est); l'agente del box guarda il quadro delle chiavi, con il vetro alle spalle.

### Gli oggetti rumorosi

- La **pila dei vassoi** di scorta in mensa (nell'angolo nord-est, accanto al cestino), il **secchio di lamiera**
  della cucina (contro il muro sud, fra la porta della dispensa e il carrello delle teglie) e quello del **deposito**
  del sotterraneo (contro il muro est, a sud della porta).
- Chi ci va addosso **a passo o di corsa** (almeno 0,6 m/s, toccandolo) lo fa cadere: un gran fracasso, un messaggio
  a chi l'ha urtato e un rumore come un vassoio che cade (**15 m** a piedi): i detenuti vicini si girano e **una
  pattuglia sola**, la più vicina a piedi fra quelle libere che l'hanno sentito, va a vedere (come per ogni rumore).
  **Accovacciati** ci si passa accanto, e anche contro, senza farlo cadere.
- Per terra si vedono i vassoi sparsi o il secchio rovesciato, e non ci si sbatte più contro. L'agente che arriva
  (a 1,6 m) **lo rimette a posto** e torna al suo giro; se non viene nessuno torna su da sé dopo **150 secondi**, e
  comunque il giorno dopo.
- Rimesso a posto, per **45 secondi** non cade più: un fracasso per volta, la stessa guardia non si richiama a
  ripetizione.
- Serve a portare via una pattuglia da dove passerebbe: per qualche decina di secondi va lì. Ma chi l'ha urtato è lì
  vicino, e l'agente arriva proprio lì.

### La radio e i televisori

- La **radiolina** sulla mensola della sala comune (`E` «Accendi la radio» / «Spegni la radio»: la spia verde, una
  musica allegra senza parole, a basso volume, che si sente solo lì vicino) e i **televisori** delle celle e della sala
  comune (`E` «Accendi / Spegni la tv»). Quello della sala ristoro degli agenti non conta: è il loro.
- Conta solo un apparecchio **acceso da un giocatore**, e solo **fuori orario**: alla conta e di notte si sente fino a
  **16 m** a piedi, ai pasti e all'ora d'aria (la sezione è vuota) fino a **11 m**. Di giorno (lavoro e tempo libero,
  la sera in sezione) è normale e nessuno si muove; la tv della sala comune accesa dalla mattina non conta.
- La pattuglia più vicina a piedi che lo sente, se è libera (in giro; non ferma a parlare, non a controllare
  qualcos'altro; non chi fa la conta o sta a un posto fisso), **lascia il giro**: va davanti all'apparecchio, in 2
  secondi lo spegne («Chi ha lasciato acceso? Fuori orario si spegne tutto.») e **riprende il giro** dalla tappa verso
  cui andava.
- Non all'infinito: spento da un agente, per **120 secondi** (40 minuti di gioco) riaccenderlo non richiama nessuno;
  lo stesso agente lascia il giro **al più 3 volte al giorno**; un apparecchio richiama un agente per volta.
- Chi resta **davanti** (entro 3 m, senza un muro in mezzo: dalla cella accanto no) all'apparecchio acceso fuori
  orario è in infrazione, chiunque l'abbia acceso: se lo vede un agente (di
  solito quello che arriva a spegnerlo) è un **rimprovero** («Spegni subito la radio! Fuori orario non si accende
  niente. In cella!») e l'apparecchio si spegne. Chi si allontana prima non rischia niente.

## Il buio

Con il gruppo elettrogeno a secco (prima la **valvola del gasolio**, poi il **quadro di scambio**): luci e
telecamere spente, porte elettriche aperte. Il tecnico scende subito dall'officina a riaccendere: se arriva al
generatore, la luce torna e scatta l'allarme. Nell'ordine sbagliato il generatore parte e non succede niente.

## Indizi e taccuino

Cartelli, targhe e frasi dei personaggi (portiere, cuoco, agenti, il detenuto anziano) sono quelli elencati nella
via. Leggere o ascoltare un indizio lo scrive nel **taccuino** (`J`), che è di tutti i giocatori e resta di giorno in giorno.
In cima al taccuino c'è sempre l'obiettivo («Portate A, B, C e D fuori dal portone, sulla strada»), che la prima
mattina arriva anche come messaggio.

## La via, passo per passo

| # | Che cosa | Dove | Chi | Che cosa può andare storto |
|---|---|---|---|---|
| 1 | Prendere il **piede di porco** dal pannello e darlo a D fra le sbarre | officina, pt | C → D | il capo d'arte vede C staccarlo → richiamo. Fuori dall'officina la leva in mano vista da un agente → rimprovero, e torna sul pannello. Alle 12:00 controllo degli attrezzi: partono le perquisizioni |
| 2 | Prendere il **fermaporta** della porta del cortile, portando la leva su per il corridoio senza farsi vedere | corridoio Ala B, pt | D | la ronda dell'Ala B vede la leva → rimprovero (la porta si richiude) |
| 3 | Nello scivolo: prima le **lenzuola**, poi leva e fermaporta | locale biancheria, pt | D | senza lenzuola il ferro fa rumore: l'agente dell'isolamento va al carrello e sequestra tutto |
| 4 | Raccogliere dal carrello, **nascondere la leva** in un essiccatoio; B tiene il fermaporta (in tasca) | sotterraneo | A, B | — |
| 5 | **Chiudere la saracinesca** dell'acqua: le caldaie si bloccano e il tecnico scende dall'officina | locale contatori, s | A | — |
| 6 | Il tecnico posa la borsa in centrale termica e va ai contatori: **prendere le chiavi** dalla borsa (e metterle in tasca) | centrale termica, s | B | il tecnico vede B in centrale → allarme; le chiavi in mano viste da un agente → rimprovero, tornano nella borsa |
| 7 | Aprire la **porta del generatore** con le chiavi e bloccarla con il fermaporta | fondo del corridoio, s | B | — (la telecamera vede B, ma ha la divisa) |
| 8 | B **rimette le chiavi** prima che il tecnico torni dai contatori (chi è in ritardo: A richiude l'acqua e il tecnico ci torna) | s | B (A) | se il tecnico riprende la borsa senza chiavi → allarme |
| 9 | C **stende D** con un pugno alle docce; C lo dice a un agente; D viene portato in infermeria | docce → infermeria, pt | C, D | pugno visto → allarme. Negli orari di lavoro, finita la tolleranza, C visto da un agente fuori dall'officina è rimandato in officina (vedi «Il turno di lavoro e la via») |
| 10 | Mentre il medico va a prendere il ghiaccio, D prende il **lassativo** e torna a stendersi | infermeria | D | il medico vede D in piedi → richiamo |
| 11 | (indizi) il portiere è vegano, pranza alle 13; il suo pranzo è nel frigo della sala ristoro | portineria, cucina | chiunque | — |
| 12 | Mettere la dose nel **tofu**, prima delle 13:00 | sala ristoro, p1 | D | visto entrare o dentro → allarme. Pranzo sbagliato: sta male un altro |
| 13 | Forzare la **botola**: rumore, l'agente dell'isolamento viene a metà corridoio; nascondersi dietro l'angolo, poi finire | fondo del corridoio, s | A, B | visti accanto alla botola forzata → allarme |
| 14 | Verso le 14:30 C e D lanciano lenzuola e **si buttano nello scivolo**; nei **carrelli** fino in fondo al corridoio, spinti da A e B | pt → s | tutti | C o D visti da telecamera o agente → allarme. Dalle 14:25 C, visto da un agente fuori dall'officina (per strada, al locale biancheria), è rimandato in officina (vedi «Il turno di lavoro e la via») |
| 15 | **Valvola** del gasolio, poi **quadro di scambio**: buio | gruppo elettrogeno | B, A | ordine sbagliato: niente buio |
| 16 | **Stendere il tecnico** con la leva quando entra | porta del generatore | A | se arriva al generatore → luce e allarme |
| 17 | C e D **sollevano la botola**; cunicolo fino alla portineria; scaletta | s → pt | tutti | portiere (o sostituto) in portineria → allarme |
| 18 | Porta dell'atrio e **portone** a mano, al buio | atrio | tutti | — |

Orari che contano: 12:00 controllo degli attrezzi · 13:00 il portiere sale a pranzare (lo sostituisce un agente)
· 14:00 torna in portineria · 14:30 il lassativo fa effetto (90 minuti dopo il pranzo): il portiere corre nel bagno
dell'atrio e ci resta fino alle 15:00, lasciando una traccia sul pavimento. Dalle 14:15 alle 15:00 il personale non
passa da portineria e atrio (vedi sotto, «La portineria vuota»).

### Gli oggetti proibiti, passo per passo

Gli oggetti della via fuori dal loro posto non si tengono in mano sotto gli occhi di un agente (vedi «Ogni cosa al suo
posto»). Ecco come si portano senza farseli togliere. È quello che fanno le prove della via:
`test/via1/prova_via1.gd` (a salti) e `test/collaudo/prova_a_piedi.gd` (a piedi, come chi gioca).

- **Piede di porco** (grande: non va in tasca, si porta solo in mano).
  1. C lo stacca dal pannello, dentro la gabbia, quando il capo d'arte non guarda. Il gesto lo lascia «segnato» due
     secondi, e C li fa passare lì dentro.
  2. In officina, in mano, va bene. C lo porta alla porta a sbarre e **aspetta lì dentro il momento buono**: la ronda
     dell'Ala B è scesa in cucina o alla baia e se ne va, e nessun altro agente guarda verso la strada (l'agente
     davanti alle sbarre, quello del corridoio dell'Ala D, quello della sala comune). Una strada vuota non c'è quasi
     mai; il momento buono torna ogni 20 minuti circa.
  3. Allora C dà la leva a D fra le sbarre. D corre su per il corridoio dell'Ala B fino alla porta del cortile,
     stacca il fermaporta (che va in tasca da solo: la mano è occupata), poi va per il nodo ovest e il disimpegno fino
     allo scivolo. Sono circa 40 m, 15 secondi di corsa. Se un agente lo vede per 1,2 secondi è un rimprovero: D
     torna in cella e la leva torna sul pannello. Si può riprovare, perché la gabbia si riapre.
  4. Allo scivolo D la posa un attimo per prendere le lenzuola. Posata è «in giro», e un agente che la vede la rimanda
     al pannello. Poi D la butta giù. Da lì in poi la leva è **dentro le cose** (il carrello d'arrivo, l'essiccatoio),
     dove nessuno la toglie.
  5. Nel sotterraneo A la porta dal carrello all'essiccatoio e, al passo 13, dall'essiccatoio al chiusino. Lì la vede
     solo la telecamera, che non toglie niente. L'agente dell'isolamento invece la toglierebbe: quando esce a vedere,
     A si nasconde dietro l'angolo, come prima (accanto alla botola forzata sarebbe allarme).
  6. Nel locale del generatore A la posa a terra (lì non entra nessun agente) e la riprende al buio per il tecnico, che
     è personale.
- **Fermaporta** (piccolo). Nel corridoio dell'Ala B e in cortile è al suo posto. D lo porta **in tasca** fino allo
  scivolo. Nel sotterraneo B lo tiene in tasca (`Q`) e blocca la porta del generatore direttamente dalla tasca. Sotto
  la porta fa il suo lavoro e non è mai fuori posto.
- **Chiavi del tecnico** (piccole, e non sono di nessuno di voi: in mano sono sempre fuori posto). B le prende dalla
  borsa e le mette subito **in tasca** (`Q`). La porta del generatore si apre anche con le chiavi in tasca. Davanti
  alla borsa, `Q` le riporta in mano ed `E` «Rimetti».
- **Lassativo** (piccolo: in mano va bene solo in infermeria). D lo prende dal carrello dei farmaci e lo tiene in mano
  sul lettino. Prima di uscire dall'infermeria lo mette **in tasca** (`Q`). Nel frigorifero si mette dalla tasca.
- **Lenzuola sporche** (grandi). Non escono dalla loro zona: si prendono dal carrello della biancheria e si buttano
  nello scivolo lì accanto, o le prendono A e B in lavanderia.

## Precisazioni della via 1 nel gioco

Come la tabella diventa gioco (`src/gioco/via1/`). Dove questo elenco aggiunge qualcosa alla via di `gen4.js`, lo dice.

- **Chi c'è nel sotterraneo.** Lo guardano la telecamera del corridoio e l'agente dell'isolamento (dalla grata). La
  pattuglia del sotterraneo delle routine (A12) faceva il giro del corridoio ed entrava ogni mezz'ora nel locale del
  generatore: la via originale non la prevede e con lei la via non si può fare. Nel gioco sta di guardia alla baia di
  carico, al piano terra (aggiunta).
- **La leva** (passi 1, 2, 4, 13, 16). Si vede il gesto di staccarla dal pannello: chi la stacca resta «segnato» per
  due secondi, e se in quel momento lo vede il capo d'arte (o un agente, o una telecamera) è richiamato. Poi è un
  attrezzo dell'officina come gli altri (vedi «Ogni cosa al suo posto»; prima la via la lasciava girare in mano e
  nessuno diceva niente, cambiato): fuori dall'officina, in mano, un agente che la vede per 1,2 secondi glielo toglie
  (rimprovero: in cella, la leva sul pannello). È grande, non va in tasca: si porta **senza farsi vedere**, aspettando
  che la ronda giri l'angolo, oppure dentro le cose (lo scivolo, il carrello, l'essiccatoio). Le telecamere e il
  personale non la tolgono (il corridoio di servizio sotto la telecamera va bene; al buio il tecnico è personale).
  Dalle 12:00, se manca dal pannello, gli agenti di ronda perquisiscono chi incrociano entro 3 m.
- **Azioni in due** (la botola): il secondo può essere anche un personaggio libero (che nessuno controlla) fermo entro
  1,5 m da chi tiene premuto. Così la via si fa anche in meno di quattro (aggiunta).
- **Ferro nello scivolo**: fanno rumore il piede di porco, il fermaporta e le chiavi del tecnico, se nel carrello di
  sotto non ci sono lenzuola. L'agente dell'isolamento corre al carrello: si porta via il ferro e gli oggetti rubati che
  ci trova, e chi ci trova nascosto è scoperto. Ci si butta nello scivolo a mani vuote (`E`, «Buttati nello scivolo»)
  e si finisce nascosti nel carrello d'arrivo; senza lenzuola, rumore anche così.
- **Il tecnico** (aggiunta: nella via non si dice da dove arriva). Lavora in officina dalle 06:55 alle 17:00:
  arriva a piedi dall'ingresso, sta nell'angolo sud-ovest, al carrello degli attrezzi (ripara una pompa, riordina i
  cassetti, aggiorna il foglio dei guasti), e la sera se ne va dall'ingresso. Da lì, e mentre entra dalla porta a
  sbarre, il pannello degli attrezzi gli resta di lato, fuori dal suo sguardo: il passo 1 non cambia. Quando lo
  chiamano scende a piedi dalla scala di servizio S4 (che sbuca nel sotterraneo accanto alla porta del generatore) e
  alla fine torna in officina a piedi, dalla stessa scala; fuori orario arriva camminando dall'ingresso. Non compare
  mai dal nulla.
- **L'acqua**. I tempi sono in secondi veri (`via1.gd`, costanti `SECONDI_*`). Tre secondi dopo aver chiuso la
  saracinesca le caldaie vanno in blocco e il tecnico parte dall'officina: è in centrale termica circa 42 s dopo la
  chiusura, la apre (la tiene aperta finché c'è), posa la borsa e guarda le caldaie (6 s). Poi va ai contatori e ci
  resta circa 88 s, sempre rivolto al pannello (dalla centrale e dal corridoio non vede niente): riapre la
  saracinesca (6 s), spurga l'aria dal tubo (14 s), aspetta che torni la pressione (42 s), annota la lettura (20 s).
  Poi torna in centrale e riaccende le due caldaie, una alla volta (12 s l'una), riprende la borsa ed esce; se
  mancano le chiavi, allarme. In una sola assenza, camminando, B fa tutto il giro (le chiavi, la porta del generatore
  con il fermaporta, le chiavi rimesse: circa 60–70 s) con margine. Chi ha perso tempo può ancora richiudere l'acqua
  mentre il tecnico riaccende le caldaie o riprende la borsa: lui torna ai contatori e ricomincia da capo.
- **Il pugno** si dà solo alle docce (`F` su un compagno). Chi colpisce resta «segnato» per un secondo e mezzo; chi è
  visto accanto al ferito prima che lo si dica a un agente fa scattare l'allarme. Il ferito può rialzarsi (`E`).
  Lo si dice a un agente parlandogli (`E`, «Parla»: una scelta). L'agente porta il ferito sul lettino; finché il medico
  non lo rimanda in sezione l'infermeria per lui è un luogo permesso, ma in piedi, se visto, è richiamato.
- **Il pranzo del portiere**: il portiere prende il tofu quando arriva al frigorifero (verso le 13:10); conta la dose
  che c'è in quel momento. Con la dose in un altro pranzo, alle 14:30 un agente sta male e la giornata si chiude.
  Nel frigorifero si mette la dose scegliendo il pranzo (`E`).
- **La botola**: la prima leva stride e l'agente dell'isolamento viene a metà corridoio; se si fa leva di nuovo mentre
  è ancora in giro, viene fino in fondo; quando è tornato al suo posto la seconda leva la forza.
- **Il buio**: rimettere il quadro sulla rete riporta la luce (senza allarme) e ferma il generatore partito per
  l'ordine sbagliato: si può riprovare nell'ordine giusto. Al buio il tecnico, in officina, si accorge che il
  generatore non è partito (1 secondo) e scende subito a piedi, al suo passo (1,5 m/s, come quando va alle caldaie),
  per la scala S4: alla porta del generatore arriva circa 20 s dopo il buio, senza altre attese (prima aspettava 18 s
  e poi correva: circa 33 s). Lo si può colpire (`E`, con il piede di porco in mano) solo quando scende al
  generatore. In 20 s A fa in tempo a riprendere la leva e mettersi accanto alla porta (4–5 s). C e D, che aprono il
  chiusino in due e scendono la scala a pioli uno alla volta (circa 23 s in tutto), quando arriva il tecnico possono
  essere ancora al chiusino o sulla scala: il chiusino è a circa 2,6 m dalla sua strada (dalla scala S4 alla porta
  del locale) e al buio si vede a 2 m, così non li vede; basta che a quel punto siano fuori dal locale e lontani dalla
  porta. Possono anche scendere prima del buio, appena arrivati in fondo al corridoio: il chiusino è alle spalle della
  telecamera, che guarda verso nord.
- **Carrelli**: chi spinge un carrello apre da sé le porte che potrebbe aprire a mano (la porta della lavanderia).
- **I colleghi in lavanderia**: negli stessi turni di A e B (08:30–10:30, 11:30–12:00, 14:00–17:30) in lavanderia
  lavorano due detenuti, Santoro e Vitale. Fanno il bucato: un sacco dal carrello sotto lo scivolo, la lavatrice,
  l'essiccatoio, i tavoli di piegatura e stiro (ognuno al suo posto), la biancheria pulita sul carrello 1 (dal lato
  nord). Come tutti i detenuti non contano per lo sguardo e non fermano nessuno; non si fermano sulla strada dei
  carrelli 2 e 3, davanti alla bacheca o sulla scala S4, e al montacarichi non vanno. Non ricevono visite: l'agente
  che va a prendere il detenuto per il colloquio scenderebbe in lavanderia.
- **La portineria vuota** (passo 17). Nelle routine portineria e atrio sono un passaggio del personale: dalla scala S3
  e dall'atrio alla matricola e al corridoio dell'Ala D (la simulazione passava anche dalla grata dell'inferriata).
  Verso le 14:30 ci passava la ronda dell'Ala D che tornava dalla pausa, verso le 14:45 l'agente che scendeva dalla S3
  per le visite: da sotto la botola non si vede né si sente niente, e chi usciva poteva trovarselo a due metri.
  Dalle 14:15 alle 15:00 il personale non passa più di lì: chi deve andare di là fa il giro dalla sala visite o dalla
  scala S2; il portiere va e viene dal suo posto e dal bagno come sempre (aggiunta). Così dalle 14:30, con il portiere
  in bagno, in portineria e nell'atrio non passa nessuno: non sono più sulla strada di nessuno, qualunque sia il seme
  (`test/sim/prova_portineria.gd` lo controlla con sei semi, e con le ronde trattenute dai giocatori).
- **Indizi**: il detenuto anziano è uno qualunque dei detenuti in sala comune; il cuoco è uno dei due detenuti cuochi;
  le frasi del portiere si sentono all'inferriata quando lui è al suo posto (dalle 13 alle 14:20 risponde il sostituto).
  Per chi non conosce la via ce ne sono alcuni in più (aggiunta; in `dati/indizi.json` hanno la voce «aggiunto»): la
  quarta frase del detenuto anziano (i conti fra detenuti si regolano alle docce, dove non ci sono telecamere e gli
  agenti non guardano dentro: il pugno), una riga del foglio dei guasti (l'acqua richiusa mentre il tecnico era alle
  caldaie lo ha fatto tornare ai contatori, con la borsa lasciata in centrale; e un'altra: il tecnico sta in
  officina, scende dalla scala di servizio, e ai contatori ci perde quasi mezz'ora), la sesta frase del portiere (quando
  sta male resta mezz'ora nel bagno dell'atrio); alle 14:30 il messaggio dice che il portiere torna alle 15:00. Le
  frasi si dicono una alla volta, a turno, e il turno riparte ogni mattina.
- **Il turno di lavoro e la via** (aggiunta: nella via i giocatori non hanno turni; vedi «Il turno di lavoro»). Passo
  per passo:
  - passi 1–3: C in officina è al suo posto; D nel corridoio dell'Ala B, alla porta del cortile, nel nodo ovest e nel
    locale biancheria è alle pulizie. Niente di nuovo.
  - passi 4–8, 13, 15, 16 (A e B nel sotterraneo): lavanderia, corridoio di servizio, arrivo dello scivolo, deposito
    sono il loro posto; contatori, centrale termica e gruppo elettrogeno erano e restano locali vietati, dove non
    entra nessun agente. Niente di nuovo.
  - passo 9: C va dall'officina alle docce e poi parla con un agente in sezione, fuori dal suo posto. Si fa fuori
    dagli orari di lavoro (prima delle 08:30, all'ora d'aria, fra le 12:00 e le 14:00) o nei primi 25 minuti di un
    turno, quando gli agenti lo invitano soltanto; un agente in sezione a cui dirlo c'è in quasi ogni minuto di
    queste finestre. Le prove lo fanno in turno con la tolleranza di C ancora intera, perché fino a lì C era libero
    (quella a salti verso le 09:10, quella a piedi alle 09:55–10:18, con due inviti). D steso e portato non conta; sul
    lettino è al suo posto.
  - passi 10–12: D in infermeria (al suo posto finché è il ferito) e nei corridoi del primo piano (pulizie); la sala
    ristoro era e resta vietata. Le frasi del portiere (passo 11) all'inferriata le ascolta D, o gli altri fuori
    dagli orari di lavoro.
  - passo 14: C va dall'officina al locale biancheria: dalle 14:25, visto da un agente per strada o dal nodo ovest, è
    rimandato in officina. Nascosto nel carrello e giù per lo scivolo la tolleranza è ferma. Si fa entro le 14:25, o
    prima (la prova a piedi fra le 11:29 e le 12:09, quella a salti alle 12:55; poi C e D aspettano nel sotterraneo),
    oppure senza farsi vedere.
  - passi 17–18: portineria e atrio erano e restano vietati; fuori dal portone la regola non c'è più.
  - In quattro, negli orari di lavoro chi non serve alla via sta al suo posto (C in officina, D alle pulizie, che sono
    quasi dappertutto, A e B in lavanderia). Con meno giocatori i personaggi liberi non rischiano niente.

## Le inferriate e la via

Dai corridoi si vede dentro le stanze attraverso le inferriate (vedi «Farsi vedere»): dove stanno è stato scelto anche
per la via, che resta quella di prima, con gli stessi orari e le stesse routine. Passo per passo, nelle stanze dove la
via si gioca:

- **Officina** (passo 1): le due inferriate stanno a est nel muro nord (x 21,2–23 e 23,8–25,6 m), sopra lo spazio
  libero davanti alla gabbia degli attrezzi; le macchine utensili sono più a ovest lungo lo stesso muro. Chi passa
  nel corridoio dell'Ala D guarda lungo il corridoio, e da lì il pannello degli attrezzi nella gabbia resta fuori dal
  suo sguardo; più a ovest le inferriate l'avrebbero scoperto alle ronde (A13, A11) che vengono dall'Ala B. Il gesto di
  staccare la leva lo vede, come prima, il capo d'arte; dalla porta a sbarre, come prima, chi ci passa davanti.
- **Locale biancheria** (passi 3 e 14): dal nodo ovest ora si vede chi è allo scivolo; è un luogo permesso, e buttare
  le lenzuola, il ferro o sé stessi nello scivolo non è un'infrazione.
- **Arrivo dello scivolo, lavanderia, deposito** (passi 4, 13, 14): A e B ci stanno al loro posto. C e D (per loro il
  sotterraneo è vietato) escono dal carrello d'arrivo e vanno a piedi, per la porta, ai carrelli della lavanderia:
  l'inferriata dell'arrivo dello scivolo sta a nord, così dalla grata dell'isolamento, attraverso il corridoio, quel
  tratto resta nascosto (davanti al carrello d'arrivo l'agente dell'isolamento li vedeva uscire); quella della
  lavanderia accanto ai carrelli dà su un pezzo di corridoio dove a quell'ora non passa nessuno.
- **Centrale termica** (passi 6 e 8): l'inferriata dà sul disimpegno della scala S1, non sul corridoio: dal corridoio
  la borsa del tecnico non si vede, e il tecnico, ai contatori, non vede dentro. **Locale contatori** e **gruppo
  elettrogeno** (passi 5, 7, 15, 16) non hanno inferriate.
- **Docce** (passo 9): la feritoia è alta, sopra la testa: il pugno non lo vede nessuno, come prima.
- **Infermeria** (passo 10): un'inferriata davanti al lettino e una più a sud. Adesso, mentre il medico è in degenza,
  D in piedi può essere visto anche da chi passa nel corridoio dell'Ala C (la ronda delle Ali C e D): prima di alzarsi
  conviene guardare fra le sbarre che non arrivi nessuno.
- **Sala ristoro** (passo 12): un'inferriata accanto alla porta a vetri (che già lasciava vedere dentro) e una in
  fondo, lontana dal frigorifero. Come prima: si entra quando nel corridoio degli agenti non c'è nessuno.
- **Portineria e atrio** (passi 11, 17, 18): niente di nuovo (la portineria aveva già l'inferriata dello sportello e il
  vetro sull'atrio; il controllo visitatori ha l'inferriata sul corridoio, non sull'atrio).
