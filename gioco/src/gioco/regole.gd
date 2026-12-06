class_name Regole
## I numeri delle regole (vedi REGOLE.md). Si ritoccano qui.

const SECONDI_PER_MINUTO := 3.0          # un minuto di gioco, in secondi veri
const ORA_INIZIO := "06:50"
const ORA_FINE_GIORNATA := "21:00"
const ORA_CONTROLLO_ATTREZZI := "12:00"

const VISTA_AGENTE_METRI := 14.0
const VISTA_AGENTE_GRADI := 110.0
const VISTA_AL_BUIO_METRI := 2.0
const SECONDI_PER_ESSERE_NOTATI := 1.2    # sguardo continuo prima che l'indicatore sia pieno
const PERQUISIZIONE_METRI := 3.0
const PERQUISIZIONE_SECONDI := 3.0
## m/s: l'agente che insegue un richiamato corre più svelto di un giocatore che corre (Giocatore.VELOCITA_CORSA, 3,2;
## la corsa della simulazione, 2,1, non bastava: un richiamo si evitava correndo).
const VELOCITA_INSEGUIMENTO := 3.6

const DISTANZA_INTERAZIONE := 1.6         # metri fra il giocatore e ciò con cui interagisce
const TASCHE := 3                         # oggetti piccoli in tasca
const PORTA_SI_RICHIUDE_DOPO := 4.0       # secondi

## Parlare con le guardie (src/gioco/chiacchiere.gd, REGOLE.md «Parlare con le guardie»). Secondi della simulazione:
## a velocità normale sono secondi veri.
const CHIACCHIERA_SECONDI := 6.0          # dopo una battuta l'agente resta fermo tanto (o finché ci si allontana)
const CHIACCHIERA_MASSIMO_SECONDI := 10.0 # una chiacchierata dura al più tanto, anche continuando a parlargli
const CHIACCHIERA_PAUSA_SECONDI := 60.0   # poi quell'agente per tanto non si ferma più («Non ho tempo, circola.»)
const CHIACCHIERA_DISTANZA := 3.0         # metri: chi si allontana di più (o cambia piano) chiude la chiacchierata
const CHIACCHIERA_UTILI := 0.35           # la probabilità che la battuta sia una utile (orari, dove stare)

const RUMORE_FERRO_NEL_CARRELLO := 15.0   # raggio in metri
const RUMORE_BOTOLA := 22.0

## Le cose di tutti i giorni e il rimprovero (REGOLE.md, «Le cose di tutti i giorni» e «Il rimprovero»).
const RIMPROVERO_SECONDI := 2.0           # fermo davanti all'agente che lo rimprovera, prima di tornare in cella
const DISSOLVENZA_SECONDI := 0.8          # lo schermo che si oscura e si riaccende (il ritorno in cella sta a metà)
const TREGUA_RIMPROVERO_SECONDI := 10.0   # dopo un rimprovero niente richiami né rimproveri (gli allarmi sì)
const RIFIUTO_SECONDI := 10.0             # chi ha appena buttato un rifiuto per terra è in infrazione per tanto…
const RIFIUTO_METRI := 3.0                # …finché gli resta così vicino
const FRUGARE_METRI := 1.8                # così vicino all'armadietto di un altro, aperto da lui, sta frugando
const ABBANDONATO_SECONDI := 1.2          # un oggetto fuori posto visto da un agente per tanto torna al suo posto
const NASCOSTO_METRI := 3.0               # visto con un oggetto in mano che non va, chi lo mette in tasca o lo posa (entro
                                          # tanto) mentre l'indicatore è ancora acceso è in infrazione lo stesso

## Gli oggetti che servono a giocare (REGOLE.md, «Gli oggetti che servono a giocare»). Secondi veri a velocità normale.
## La lavagna dei turni (src/gioco/lavagna.gd): si legge da fuori, dal vetro del box agenti, tenendo premuto E.
const LAVAGNA_SECONDI := 2.5              # tenere premuto tanto per leggerla
const LAVAGNA_RAGGIO := 3.2               # metri dalla lavagna (da fuori ci si arriva solo dal vetro sul lato sud del box)
const LAVAGNA_SOSPETTO_SECONDI := 4.0     # chi l'ha appena letta, finché resta lì davanti, sta ancora sbirciando
const LAVAGNA_SOSPETTO_METRI := 3.5       # (rimprovero, se lo vede un agente)
## Gli oggetti rumorosi (src/gioco/rumorosi.gd): il secchio e la pila di vassoi cadono se ci si va addosso.
const RUMOROSO_CONTATTO := 0.12           # metri fra il corpo del giocatore e l'oggetto: più vicino di così lo tocca
const RUMOROSO_VELOCITA := 0.6            # m/s: chi lo tocca andando almeno così (in piedi) lo fa cadere
const RUMOROSO_ATTESA_SECONDI := 45.0     # rimesso a posto, per tanto non cade più (niente rumore doppio)
const RUMOROSO_RIMESSO_SECONDI := 150.0   # se nessun agente viene a vedere, dopo tanto lo raddrizza qualcuno di passaggio
const RUMOROSO_RIMETTE_METRI := 1.6       # un agente così vicino all'oggetto caduto lo rimette a posto
const RUMOROSO_TIPO := "vassoio"          # il rumore della simulazione (Sim.rumore): 15 m a piedi, un agente
## La radio e i televisori (src/gioco/distrazioni.gd): accesi fuori orario richiamano la pattuglia che li sente.
const DISTRAZIONE_RAGGIO_SILENZIO := 16.0 # metri a piedi: alle conte (e di notte) si sentono fin qui…
const DISTRAZIONE_RAGGIO := 11.0          # …ai pasti e all'ora d'aria (la sezione è vuota) fin qui
const DISTRAZIONE_ATTESA_SECONDI := 120.0 # spento da un agente, per tanto quell'apparecchio non richiama più nessuno
const DISTRAZIONE_MASSIMO_AGENTE := 3     # volte al giorno che lo stesso agente lascia il giro per spegnere qualcosa
const DISTRAZIONE_SECONDI_SPEGNERE := 2.0 # davanti all'apparecchio, prima di spegnerlo
const DISTRAZIONE_DAVANTI_METRI := 3.0    # chi l'ha acceso e gli resta così vicino è in infrazione (rimprovero)

## Il lavoro di ogni personaggio (decide divisa e luoghi permessi).
const LAVORO := {"A": "lavanderia", "B": "lavanderia", "C": "officina", "D": "pulizie"}
