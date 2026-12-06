extends RefCounted
## I testi della via 1 «Il cunicolo» che si leggono a schermo o si ascoltano (cartelli, targhe, frasi), i messaggi dei
## passi e i titoli dei passi. Vengono da strumenti/gen4.js (righe 125–338) e da dati/indizi.json: dove gen4.js dà
## solo il senso di un cartello (il regolamento, il foglio dei guasti) qui c'è il testo intero.

## I 18 passi di REGOLE.md («La via, passo per passo»).
const PASSI := {
	1: "Il piede di porco", 2: "Il fermaporta", 3: "Nello scivolo", 4: "La leva nascosta", 5: "L'acqua chiusa",
	6: "Le chiavi del tecnico", 7: "La porta del generatore", 8: "Le chiavi rimesse", 9: "In infermeria",
	10: "Il lassativo", 11: "Il pranzo del portiere", 12: "La dose", 13: "La botola forzata", 14: "Giù dallo scivolo",
	15: "Il buio", 16: "Il tecnico", 17: "Il cunicolo", 18: "Il portone",
}

# ------------------------------------------------------------------------------------------------ cartelli e targhe

const FOGLIO_GUASTI := {"titolo": "Foglio dei guasti · lavanderia",
	"testo": "GUASTI E CHIAMATE\n\n• Lavatrice 3: perde dal portello. Segnalato.\n• Caldaie in blocco: chiamare il tecnico della manutenzione (sig. Rota, sta in officina: scende dalla scala di servizio).\n• Rota: «Ogni volta che qualcuno chiude l'acqua, ai contatori ci perdo quasi mezz'ora: riaprire, spurgare l'aria, aspettare che torni la pressione, segnare la lettura. E intanto la borsa è giù in centrale.»\n• Martedì: acqua richiusa mentre il tecnico era alle caldaie. È dovuto tornare ai contatori a riaprirla, e ha lasciato la borsa in centrale. Chi è stato?\n\nATTENZIONE: non chiudere mai la saracinesca dell'acqua, le caldaie si bloccano."}
const TARGA_GENERATORE := {"titolo": "Targa sulla porta blindata",
	"testo": "LOCALE GRUPPO ELETTROGENO\n\nAccesso riservato.\nLa chiave è del tecnico della manutenzione.\nPorta a chiusura automatica."}
const CARTELLO_LAVORANTI := {"titolo": "Cartello sotto la telecamera",
	"testo": "Corridoio riservato ai lavoranti della lavanderia."}
const CARTELLO_PAUSA := {"titolo": "Cartello sul vetro della portineria",
	"testo": "Pausa del portiere dalle 13 alle 14.\nLo sostituisce l'agente di turno."}
const REGOLAMENTO := {"titolo": "Regolamento della sezione",
	"testo": "1. La sveglia è alle 7:00; la conta si fa in cella.\n2. Nelle docce si sta un quarto d'ora al massimo.\n3. Gli attrezzi dell'officina non escono dall'officina.\n4. Chi si fa male viene portato in infermeria da un agente.\n5. Il cortile si chiude alle 11:30.\n6. Le lamentele si scrivono al direttore."}
const SCRITTA_BOTOLA := {"titolo": "Scritta sul chiusino",
	"testo": "CUNICOLO IMPIANTI · PORTINERIA\n\n(Il chiusino è incastrato: a mano non si muove.)"}
const PRANZI_FRIGO := {"titolo": "Nel frigorifero",
	"testo": "Quattro vaschette con il pranzo:\n• pasta al ragù\n• cotoletta e patate\n• insalata di riso con tonno e uova\n• tofu e burger vegetale"}

# ------------------------------------------------------------------------------------------------ frasi

const PORTIERE := [
	["portiere_1", "«Io sono vegano, lo sai? Da sei anni. Mai stato meglio.»"],
	["portiere_2", "«Dovrebbero dare un'opzione vegana anche a voi detenuti. L'ho scritto al direttore, due volte.»"],
	["portiere_3", "«Mangiare animali è sbagliato. Pensaci, la prossima volta che sei in mensa.»"],
	["portiere_4", "«Il pranzo me lo porto da casa. Di quello che cucinano qui non mi fido: c'è il burro dappertutto.»"],
	["portiere_5", "«All'una stacco e salgo a mangiare. Un'ora, non un minuto di meno.»"],
	# (aggiunta del gioco: che il portiere, quando sta male, resta in bagno mezz'ora, nella via lo dice solo il testo)
	["portiere_bagno", "«Però ho lo stomaco delicato. Quando mi prende corro nel bagno qui dell'atrio, e per mezz'ora non ci sono per nessuno.»"],
]
const SOSTITUTO := ["«Il portiere è a pranzo. Torna alle due: che cosa vuoi?»", "«Circolare. Qui non c'è niente da vedere.»"]
const CUOCO := [["cuoco", "«Hai visto il frigo della sala ristoro degli agenti, di sopra? Roba scaduta da settimane. Io piuttosto mangio quello che cucino per voi.»"]]
const AGENTI := [
	["agenti_frigo_1", "«Qualcuno ha lasciato di nuovo lo yogurt scaduto nel nostro frigo. La sala ristoro puzza.»"],
	["agenti_frigo_2", "«Chi dimentica il pranzo in frigo per una settimana? La prossima volta butto tutto, senza guardare di chi è.»"],
]
## Il detenuto anziano: [id dell'indizio, frase]. L'ultima (le docce) è un'aggiunta del gioco.
const ANZIANO := [
	["anziano_buio", "«Vent'anni che sto qui dentro. Lo sai che quando salta la luce si aprono tutte le porte elettriche? Pure il portone.»"],
	["anziano_buio", "«Ma il buio dura poco: giù in fondo al sotterraneo c'è un generatore che riparte da solo.»"],
	["anziano_buio", "«E se il generatore non riparte, il tecnico scende subito dall'officina a rimetterlo in moto. Sempre lui, il signor Rota.»"],
	["docce_conti", "«Hai un conto da regolare con qualcuno? Fallo alle docce: lì non ci sono telecamere e gli agenti non guardano dentro. Da qualunque altra parte ti vedono.»"],
]
const FRASE_DOCCIA := "Un detenuto è scivolato in doccia e ha battuto la testa."

# ------------------------------------------------------------------------------------------------ messaggi dei passi

const M_LEVA_FUORI := "Il piede di porco è uscito dall'officina."
const M_LEVA_IN_MANO := "Hai il piede di porco. Fuori dall'officina in mano si vede: un agente che te lo vede te lo toglie e ti rimanda in cella. A mezzogiorno il capo d'arte controlla gli attrezzi: se manca, da lì in poi gli agenti di ronda perquisiscono chi incontrano."
const M_FERMAPORTA := "Hai il fermaporta. La porta del cortile si richiude."
const M_SCIVOLO_MORBIDO := "Qualcosa è caduto nel carrello sotto lo scivolo, sul morbido: nessun rumore."
const M_SCIVOLO_RUMORE := "CLANG! Il ferro sbatte sul fondo del carrello sotto lo scivolo: un rumore che si sente da lontano."
const M_SCIVOLO_SEQUESTRO := "L'agente dell'isolamento ha guardato nel carrello dello scivolo e si è portato via quello che ha trovato."
const M_SCIVOLO_NIENTE := "L'agente dell'isolamento guarda nel carrello dello scivolo, non trova niente e torna al suo posto."
const M_LEVA_NASCOSTA := "Il piede di porco è nascosto nell'essiccatoio."
const M_ACQUA_CHIUSA := "La saracinesca è chiusa: l'acqua non arriva più alle caldaie."
const M_TECNICO_CHIAMATO := "Le caldaie sono in blocco: hanno chiamato il tecnico della manutenzione, che scende dall'officina."
const M_CHIAVI := "Hai le chiavi del tecnico. Tienile in tasca (Q): in mano, un agente che le vede te le toglie. Vanno rimesse nella borsa prima che lui la riprenda."
const M_PORTA_GENERATORE := "La porta del gruppo elettrogeno resta aperta: la tiene il fermaporta."
const M_TECNICO_VIA := "Il tecnico riprende la borsa e torna in officina: non si è accorto di niente."
const M_PUGNO := "%s è a terra, svenuto."
const M_PORTATO := "Un agente porta %s in infermeria e lo mette sul lettino."
const M_GHIACCIO := "Il medico va in degenza a prendere il ghiaccio."
const M_DIMESSO := "Il medico rimanda %s in sezione: niente di grave."
const M_DOSE := "La dose è nel pranzo: %s."
const M_PRANZO_PRESO := "Il portiere ha preso il suo pranzo dal frigorifero."
const M_BOTOLA_RUMORE := "Il ferro stride sul chiusino: un rumore forte, giù nel sotterraneo."
const M_BOTOLA_FORZATA := "Il chiusino cede: ora è appoggiato e si solleva in due."
const M_CARRELLI := "C e D sono in fondo al corridoio del sotterraneo."
const M_BUIO := "Buio! Il generatore è a secco: luci e telecamere spente, le porte elettriche si aprono a mano."
const M_GENERATORE_ACCESO := "Il gruppo elettrogeno si avvia: la corrente non va via."
const M_GENERATORE_SPENTO := "Il gruppo elettrogeno si ferma."
const M_TECNICO_SCENDE := "Il generatore non riparte: il tecnico scende subito dall'officina a controllarlo."
const M_TECNICO_STESO := "Il tecnico è a terra. Al buio nessuno ha visto niente."
const M_BOTOLA_PORTINERIA := "La botola della portineria si alza: in portineria non c'è nessuno."
const M_LASSATIVO_EFFETTO := "Il portiere si alza di corsa e si chiude nel bagno dell'atrio: ne ha per mezz'ora, fino alle 15:00. La portineria è vuota."
const M_PRANZO_SBAGLIATO := "In sala ristoro un agente sta male: ha mangiato il pranzo con la dose. Il portiere resta al suo posto. Per oggi la via è chiusa."
const M_CONTROLLO_ATTREZZI := "Controllo degli attrezzi in officina: manca un piede di porco! Da adesso gli agenti di ronda perquisiscono chi incontrano."

# ------------------------------------------------------------------------------------------------ allarmi

const A_CHIAVI := "Il tecnico riprende la borsa: mancano le chiavi del gruppo elettrogeno."
const A_GENERATORE := "Il tecnico ha rimesso in moto il generatore e ha trovato la valvola del gasolio chiusa."
const A_PORTINERIA := "La botola della portineria si alza sotto gli occhi di %s."
