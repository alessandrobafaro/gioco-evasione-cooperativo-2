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

## Il lavoro di ogni personaggio (decide divisa e luoghi permessi).
const LAVORO := {"A": "lavanderia", "B": "lavanderia", "C": "officina", "D": "pulizie"}
