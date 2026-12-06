class_name SimVariante
extends RefCounted
## La variante del gioco: quello che il gioco cambia rispetto alle routine di strumenti/routine/dati.js.
## Il motore lavora su una copia di routine.json a cui applica() aggiunge queste cose:
##  1. I quattro giocatori sono detenuti della cella segnata «zone-you» in pianta e fanno i lavori della via 1
##     (A e B lavanderia, C officina, D pulizie): la simulazione non crea detenuti al loro posto. Si tolgono gli
##     eventuali detenuti di quella cella e poi, per ogni lavoro dei giocatori ancora coperto, il primo detenuto
##     che lo fa; in tutto quattro. Le pulizie di D sono il settore dei corridoi delle Ali B e D.
##  2. Senza lavoranti della lavanderia nessuno svuota il montacarichi: l'agente del sotterraneo resterebbe tutto
##     il giorno davanti al gruppo elettrogeno (è lì che la via 1 deve arrivare). Il suo turno al generatore vale
##     solo se c'è almeno un addetto: la scorta «addetti_lavanderia» (0 all'inizio; il modulo gioco può alzarla
##     con Sim.imposta_scorta quando i giocatori lavorano al montacarichi).
##  3. Persone nuove della via 1: il tecnico della manutenzione (lavora in officina, all'angolo del carrello degli
##     attrezzi; la regia lo manda giù alle caldaie e al generatore e lui torna su a piedi), il medico in infermeria,
##     il capo d'arte in officina. Arrivano la mattina dall'ingresso e se ne vanno la sera. Con luoghi nuovi per loro e
##     per la regia (caldaie, contatori, bagno dell'atrio, gruppo elettrogeno…).
##  4. correzioni = true: si correggono i difetti trovati nelle routine originali (vedi SimComportamenti.Soste).
##  5. Le scale S3 e S4 nelle griglie erano murate: l'ingombro dei collegamenti è proprio il rettangolo dei gradini,
##     ma gli arredi si allargano di 8 cm e resta una fila di celle piene fra la porta e la scala (S3: y ≈ 38 al
##     piano terra, x ≈ 49,8 al primo piano; S4: y ≈ 36,8 al piano terra e nel sotterraneo). Nessuno le usava: il
##     portiere saliva dalla S2, 88 m invece di 45. Qui il loro ingombro si allarga fino ai muri (solo nella copia
##     del gioco: la prova di parità usa i dati veri).
##  6. A 2 s per minuto di gioco il portiere ci mette 17 minuti a tornare dalla sala ristoro: il sostituto (la
##     pattuglia delle Ali C e D) resta in portineria fino alle 14:20 invece che alle 14:00, così non resta vuota.
##  7. In lavanderia, accanto ad A e B, lavorano due detenuti (COLLEGHI_LAVANDERIA: i compagni di cella dei due
##     lavoranti tolti, che non avevano un lavoro). Fanno il bucato negli stessi turni dei giocatori (mattina,
##     mattina2, pomeriggio): sacco dallo scivolo, lavatrice, essiccatoio, tavolo, carrello della biancheria pulita;
##     con lo scivolo vuoto stirano le divise e controllano gli essiccatoi. Non svuotano il montacarichi (il turno
##     «montacarichi» della mansione si toglie: li porterebbe nel locale del generatore, dove arriva la via 1) e non
##     contano negli addetti del punto 2 (che restano 0: l'agente del sotterraneo non va al generatore). Non ricevono
##     visite (motore.gd, assegna_visita: l'agente che va a prendere il detenuto scenderebbe in lavanderia). Il carrello
##     della biancheria pulita si serve dal lato nord (LUOGHI, «lavanderia.pulito»): il punto originale, a ovest del
##     carrello 1, sta sulla strada dei carrelli spinti verso la porta (passo 14). I due posti ai tavoli di piegatura e
##     stiro, che erano lo stesso punto, si separano («lavanderia.piegatura»). Per lo sguardo i detenuti non
##     contano (sguardo.gd) e i loro corpi non hanno collisioni: non cambiano chi vede che cosa né fermano nessuno.
##  8. Il tempo libero (TEMPO_LIBERO, LUOGHI_TEMPO_LIBERO; misurato da test/sim/prova_tempo_libero.gd). Nelle routine
##     la «sala comune» aveva 21 posti seduti ma solo 12 sgabelli: gli altri 9 (tre terzetti fra i tavoli) e 3 dei 11
##     della sala del primo piano erano in mezzo alla stanza, e chi ci «sedeva» stava seduto a mezz'aria (nella giornata
##     del gioco circa 10 000 secondi-persona al giorno; nelle foto sembravano impalati). Nessuno usava i distributori, e
##     la tv, la bacheca, i ballatoi e i corridoi non servivano a niente. Qui:
##       - al tavolo 2 si gioca a carte, si chiacchiera, si scrive una lettera (seduti sugli sgabelli, a gruppi: chi
##         arriva si siede dove c'è già qualcuno, SimMotore.prenota «gruppo»); al tavolo 1 si gioca a scacchi e a dama
##         (in due, uno di fronte all'altro), al calcio balilla fra i tavoli 1 e 2 (in piedi, da due a quattro); al
##         tavolo 3, girati verso la tv, la si guarda; nella sala del primo piano si gioca a dama ai tavoli, a ping pong
##         (con la racchetta in mano) e si chiacchiera sulla panca;
##       - i tre terzetti diventano capannelli in piedi (posa «parla»; chi è da solo si guarda intorno finché non arriva
##         qualcuno) e il posto del caffè davanti ai distributori;
##       - ai distributori (in fila, uno per macchina) si prende un caffè, una bottiglietta d'acqua o una merendina, la si
##         consuma lì in piedi, passeggiando o seduti a un tavolo, e il vuoto si butta nel cestino accanto: quei passi
##         hanno «sempre» (SimComportamenti.EseguiPassi) e si finiscono anche a tempo scaduto, così nessuno resta con il
##         bicchierino in mano né lo lascia per terra;
##       - si passeggia per la sala comune (fermandosi a guardarsi intorno, posa «guarda», e a leggere la bacheca), per i
##         nodi e i corridoi delle Ali B, C e D, e sui ballatoi (affacciati sulla sala); a passo di ronda;
##       - al telefono si parla (posa «parla»), non si «lavora in piedi».
##     Restano biblioteca, spaccio, docce, telefoni e riposo in cella; i posti sono tutti dove i detenuti possono andare
##     (le griglie del profilo «detenuto»: niente stanze vietate) e lontano dagli arredi e dalle ante delle celle.
##  9. Gli affacci delle ronde (AFFACCI; misurati da test/sim/prova_affacci.gd). Lungo il giro l'agente di pattuglia si
##     ferma alle porte piene delle stanze che incontra: va davanti alla porta, fa un passo sulla soglia (la porta si apre:
##     porte.gd la tiene aperta finché qualcuno sta nel vano), guarda dentro qualche secondo in posa «guarda» con lo
##     sguardo che oscilla di pochi gradi, torna indietro (la porta si richiude) e riprende il giro
##     (SimComportamenti.Ronda). Dalla soglia, sul filo del muro, lo sguardo passa solo per il vano: gli angoli lungo il
##     muro della porta restano fuori, chi ci si nasconde non si vede. Ogni stanza a ogni giro, sempre allo stesso modo
##     (niente sorteggi: i giri durano già quasi mezz'ora). Stanze scelte: quelle a porta piena sulla strada o a pochi
##     metri, dove un agente guarderebbe (ripostigli, posta, dispensa, uffici); non le celle, le docce (l'indizio della via
##     dice che lì gli agenti non guardano), l'infermeria (il carrello dei farmaci della via è davanti alla porta), il box
##     degli agenti e la sala ristoro (porta a vetri: si vede già dentro). Le porte a sbarre lasciano già vedere.
## 10. Il presidio della mensa (PRESIDIO_MENSA, PRESIDIO_MENSA_ORARI; misurato da test/sim/prova_presidio_mensa.gd).
##     Nelle routine l'agente della mensa (A13) cominciava il presidio all'inizio della fascia del pasto, partendo dalla
##     sua ronda dell'Ala D: arrivava 4–7 minuti dopo i primi detenuti, e poi girava per gli angoli (uno sulla strada della
##     fila, uno dietro il carrello dei vassoi) camminando metà del tempo; la sala era nel suo sguardo per circa il 35% del
##     pasto. Qui comincia 15 minuti prima (ci arriva a passo di ronda anche dal fondo dell'Ala D) e sta lungo il muro
##     ovest, la striscia libera fra il muro e i tavoli: accanto alla pedana dell'agente e più a sud, guardando i tavoli,
##     la fila e il cancello, con lo sguardo che spazia (anim «guarda_in_giro»); ogni tanto si sposta dall'uno all'altro.
##     Quei 15 minuti prima di ogni pasto erano della sua ronda dell'Ala D (corridoio dell'Ala B sud e dell'Ala D): ora
##     lì non passa nessuno.

const LAVORI_GIOCATORI := [
	{"lavoro": "lavanderia"}, {"lavoro": "lavanderia"}, {"lavoro": "officina"}, {"lavoro": "pulizie", "settore": "pulizia_bd"},
]

## I due detenuti che lavorano in lavanderia con A e B (punto 7): Santoro (cella C18, con Riva) e Vitale (C19, con
## Toscano). Nelle routine non hanno un lavoro: nelle ore di lavoro facevano tempo libero.
const COLLEGHI_LAVANDERIA := ["D32", "D34"]

## Luoghi nuovi: id → [piano, punti [x, y, dir], nome]
const LUOGHI := {
	"infermeria.scrivania": ["pt", [[47.0, 14.1, 270]], "scrivania del medico"],
	"infermeria.lettino": ["pt", [[45.3, 13.4, 180]], "lettino dell’infermeria"],
	"infermeria.carrello": ["pt", [[48.15, 20.2, 90]], "carrello dei farmaci"],
	"degenza.letti": ["pt", [[51.0, 19.6, 0], [50.4, 15.2, 270], [52.6, 15.2, 270]], "degenza"],
	# Il capo d'arte: seduto alla sua scrivania nella gabbia (dati/arredi.json, «officina_sedia»), guarda a ovest, oltre
	# la rete, i banchi e la porta a sbarre; il pannello degli attrezzi gli resta alle spalle, a sud-est.
	"officina.capo": ["pt", [[23.625, 41.625, 180]], "gabbia degli attrezzi"],
	"officina.pannello": ["pt", [[24.3, 42.9, 90]], "pannello degli attrezzi"],
	# il giro: dietro i banchi (guardando a sud), davanti alle macchine (a nord) e davanti alla gabbia (a est); le soste
	# a nord restano fuori dal corridoio fra le macchine e i banchi (y 38,6–40,3: test/officina/prova_officina.gd)
	"officina.giro": ["pt", [[16.875, 41.625, 90], [20.375, 41.625, 90], [18.875, 38.125, 270], [22.125, 38.125, 0]], "banchi dell’officina"],
	# Il tecnico: nell'angolo sud-ovest, davanti al lato nord del carrello degli attrezzi (dati/arredi.json,
	# «officina_carrello», 13,25–14,43 × 43,21–43,76), a 33 cm dal bordo: le mani di chi «lavora in piedi» arrivano sul
	# piano del carrello. Guarda a sud (90°): il pannello degli attrezzi (a est, nella gabbia, a circa 4°) gli resta
	# di lato a 86°, fuori dal suo sguardo (±55°). Ci arriva dalla porta a sbarre (muro nord, x 14–15,2) andando verso
	# sud-sud-ovest, con il pannello sempre di lato (test/sim/prova_regia.gd lo controlla per tutto il giorno).
	# Il punto è il centro di una cella della griglia (0,25 m): così a ogni sosta del giro non fa il passetto dal
	# centro della cella al punto, che lo girerebbe da un'altra parte.
	"officina.tecnico": ["pt", [[13.875, 42.875, 90]], "carrello degli attrezzi"],
	"atrio.bagno": ["pt", [[52.6, 43.1, 0]], "bagno dell’atrio"],
	"centrale.ingresso": ["s", [[10.0, 4.85, 180]], "porta della centrale termica"],
	"centrale.caldaie": ["s", [[2.35, 3.1, 270]], "caldaie"],
	"centrale.caldaia_1": ["s", [[1.35, 2.85, 270]], "caldaia 1"],
	"centrale.caldaia_2": ["s", [[3.35, 2.85, 270]], "caldaia 2"],
	"centrale.borsa": ["s", [[9.3, 1.6, 0]], "centrale termica"],
	# Ai contatori il tecnico guarda sempre il pannello (a nord): la porta sul corridoio e la centrale restano dietro.
	# Sul pannello, da ovest: i contatori della luce, il volantino della saracinesca (x 12,13), il contatore dell'acqua.
	"contatori.saracinesca": ["s", [[12.1, 1.3, 270]], "saracinesca dell’acqua"],
	"contatori.acqua": ["s", [[12.35, 1.25, 270]], "contatore dell’acqua"],
	"contatori.luce": ["s", [[11.25, 1.25, 270]], "contatori della luce"],
	"generatore.fuori": ["s", [[9.4, 35.2, 180]], "porta del gruppo elettrogeno"],
	"generatore.dentro": ["s", [[7.6, 35.2, 0]], "gruppo elettrogeno"],
	"generatore.quadro": ["s", [[1.1, 35.9, 180]], "quadro di scambio"],
	# (punto 7) Il carrello della biancheria pulita (dati/arredi.json, «lavanderia_carrello_1», 8,7–9,5 × 19,6–20,8)
	# si serve dal lato nord, a 45 cm dal bordo come il punto originale (8,25; 20,2) lo era dal lato ovest: quello sta
	# sulla strada dei carrelli 2 e 3 spinti verso la porta (x 7,8–8,0). Centro di una cella della griglia.
	"lavanderia.pulito": ["s", [[9.125, 19.125, 90]], "carrello della biancheria pulita"],
	# (punto 7) I due posti ai tavoli erano lo stesso punto (5,5; 16,6) girato a nord e a sud: i due colleghi ci
	# stavano uno dentro l'altro. Fra il tavolo di piegatura (y 14,6–15,8) e quello da stiro (17,4–18,6), x 4–7:
	# uno a 57 cm dal tavolo di piegatura e girato a nord, l'altro a 52 cm da quello da stiro e girato a sud, sfalsati
	# di 75 cm (90 cm fra i due). Centri di celle della griglia.
	"lavanderia.piegatura": ["s", [[5.125, 16.375, 270], [5.875, 16.875, 90]], "tavoli di piegatura e stiro"],
}

## (punto 8) I luoghi del tempo libero: id → [piano, punti [x, y, dir], nome, gruppo]. Sostituiscono quelli con lo stesso
## id. gruppo: i posti vanno a gruppi di quel numero, consecutivi (SimMotore.prenota «gruppo», SimMotore.compagni); 0
## nessuno. Le direzioni: 90 guarda verso sud (y che cresce), 270 verso nord.
## Sala comune del piano terra (13–41 × 3,8–8,2): tavoli 1, 2 e 3 a x 15,8–17,4, 20–21,6 e 31,8–33,4 (y 5,08–6,92) con
## quattro sgabelli ciascuno; sul tavolo 1 la scacchiera (x 16,2) e la dama (x 17), sul tavolo 2 le carte, sul 3 i
## giornali (strumenti/arredi/aggiunte/sala_comune.js); il calcio balilla a 18–19,4 × 5,46–6,54 (con le manopole: è
## nella pianta, gen2.js); tv sul muro nord a x 33,1; bacheca sul muro nord a x 29,4; distributori sul muro sud a
## x 28,45–30 (snack a 28,8, caffè a 29,6, davanti da y 7,5) e cestino a 30,26; scala SC a 35,6–39,6 × 5,4–6,6. Le ante
## delle celle si aprono nella sala fino a y 4,7 (fila nord) e 7,3 (fila sud), fra 0,4 e 1,3 m dall'inizio di ogni
## cella (le celle cominciano a x 13; 16,5; 20; 23,5; 27; 30,5; 34; 37,5): i posti in piedi stanno fra y 4,95 e 7,1 e
## fuori da quei tratti. Al primo piano il vuoto della sala è a y 5–7 (x 14,4–24 e 25,2–39,6): i ballatoi sono le due
## strisce a nord e a sud, con il ponte a x 24–25,2. La sala del primo piano (0,2–10,5 × 0,2–5,5): tavoli a x 2,2–3,8 e
## 5,8–7,4 (y 2,2–3,0) con una dama per coppia di posti; il ping pong a 8,49–9,51 × 1,485–3,315 (nella pianta); la panca
## a sud-ovest; la porta sul muro est (y 4,3–5,2) si apre nella sala.
const LUOGHI_TEMPO_LIBERO := {
	"salaComune.posti": ["pt", [[20.4, 5.25, 90], [21.2, 5.25, 90], [20.4, 6.75, 270], [21.2, 6.75, 270]], "tavoli della sala comune", 4],
	# al tavolo 1 si gioca in due, uno di fronte all'altro: la scacchiera a x 16,2, la dama a x 17
	"salaComune.scacchi": ["pt", [[16.2, 5.25, 90], [16.2, 6.75, 270]], "scacchiera della sala comune", 2],
	"salaComune.dama": ["pt", [[17, 5.25, 90], [17, 6.75, 270]], "dama della sala comune", 2],
	# il calcio balilla: in piedi ai lati lunghi, a 28 cm dalle manopole (le mani della posa «lavora_in_piedi» ci
	# arrivano); a coppie una per lato, così in due ci si gioca contro e in quattro si fa due contro due
	"salaComune.calcetto": ["pt", [[18.45, 5.18, 90], [18.95, 6.82, 270], [18.95, 5.18, 90], [18.45, 6.82, 270]], "calcio balilla", 2],
	# al tavolo 3 ci si gira verso la tv (33,1; 3,9): quelli del lato nord le danno le spalle al tavolo
	"salaComune.tv": ["pt", [[32.2, 6.75, 288], [33, 6.75, 272], [32.2, 5.25, 304], [33, 5.25, 274]], "tv della sala comune", 0],
	# i terzetti delle routine (girati verso il centro del terzetto): quello ovest dov'era, quello di mezzo 1,5 m più a
	# ovest (lascia il posto al caffè)
	"salaComune.capannelli": ["pt", [[24.65, 6.23, 203], [23.62, 6.36, 323], [24.03, 5.4, 84],
		[15.15, 6.23, 203], [14.12, 6.36, 323], [14.53, 5.4, 84]], "capannelli della sala comune", 3],
	"salaComune.caffe": ["pt", [[27.5, 6.2, 203], [26.47, 6.33, 323], [26.88, 5.37, 84]], "angolo del caffè", 3],
	"salaComune.distributore_caffe": ["pt", [[29.62, 7.05, 90]], "distributore del caffè", 0],
	"salaComune.distributore_snack": ["pt", [[28.82, 7.05, 90]], "distributore delle merendine", 0],
	"salaComune.coda_caffe": ["pt", [[29.95, 6.3, 105], [30.35, 5.6, 115]], "fila del distributore del caffè", 0],
	"salaComune.coda_snack": ["pt", [[28.55, 6.3, 75], [28.2, 5.6, 65]], "fila del distributore delle merendine", 0],
	"salaComune.cestino": ["pt", [[30.26, 7.3, 90], [30.6, 6.95, 109]], "cestino della sala comune", 0],
	"salaComune.bacheca": ["pt", [[29.05, 4.8, 270], [29.75, 4.8, 270]], "bacheca della sala comune", 0],
	# (i due punti fra i tavoli 1 e 2 sono andati a est della scala SC: lì c'è il calcio balilla)
	"passeggio.sala": ["pt", [[36.6, 4.85, 180], [36.6, 7.15, 180], [22.6, 4.95, 135], [22.6, 7.05, 225],
		[34.5, 5.05, 180], [34.5, 6.95, 180], [40.3, 4.95, 180], [40.3, 7.1, 180], [11.9, 5.2, 0], [42.1, 5.2, 180]], "sala comune", 0],
	"passeggio.corridoi": ["pt", [[11.8, 9.5, 270], [11.8, 16.5, 90], [11.8, 23.0, 270], [11.8, 29.5, 90],
		[42.2, 10.5, 270], [42.2, 16.0, 90], [42.2, 21.5, 270], [42.2, 30.5, 90], [20.0, 35.2, 0], [33.0, 35.2, 180]], "corridoi", 0],
	"salaComuneP1.posti": ["p1", [[2.6, 1.85, 90], [3.4, 1.85, 90], [2.6, 3.35, 270], [3.4, 3.35, 270],
		[6.2, 1.85, 90], [7, 1.85, 90], [6.2, 3.35, 270], [7, 3.35, 270]], "tavoli della sala comune del primo piano", 4],
	# la panca (dati/arredi.json, «sala_comune_p1_panca», 0,3–3,3 × 4,7–5,2), girati verso i tavoli
	"salaComuneP1.panca": ["p1", [[1.0, 4.95, 270], [1.8, 4.95, 270], [2.6, 4.95, 270]], "panca della sala comune del primo piano", 3],
	# fra i due tavoli, girati verso il centro del terzetto (dov'era, a est, c'è il ping pong)
	"salaComuneP1.capannello": ["p1", [[4.35, 2.2, 32], [5.25, 2.2, 148], [4.8, 3.05, 270]], "sala comune del primo piano", 3],
	# il ping pong: uno per lato corto, a 63 cm dal tavolo
	"salaComuneP1.pingpong": ["p1", [[9.0, 0.85, 90], [9.0, 3.95, 270]], "ping pong", 2],
	# sul ballatoio, affacciati sul vuoto (a nord guardando a sud e viceversa), a metà fra le porte delle celle
	"passeggio.ballatoio": ["p1", [[15.4, 4.6, 90], [22.4, 4.6, 90], [29.4, 4.6, 90], [36.4, 4.6, 90],
		[18.9, 7.4, 270], [25.9, 7.4, 270], [32.9, 7.4, 270], [39.9, 7.4, 270], [24.6, 6.0, 0], [11.8, 6.0, 0]], "ballatoi", 0],
}

## (punto 8) Le attività del tempo libero che sostituiscono «sala» e «salaP1» delle routine (le altre restano; a
## «telefoni» si aggiunge la posa). Stesse fasce della sala comune. I passi vanno come quelli delle routine
## (SimComportamenti.EseguiPasso) con in più: gruppo (si prenota vicino a chi c'è già), anim_da_solo (la posa di chi è
## da solo nel suo gruppo di posti), velocita (passo di ronda), sempre (vedi sopra). Gli oggetti in mano sono in
## dati/oggetti_in_mano.json («passi», «tempoLibero»), per il testo «fai».
const FASCE_SALA := ["mattina", "mattina2", "pomeriggio", "sezione", "pasto"]
const SOSTA_SALA := {"vai": "passeggio.sala", "intorno": true, "fai": "passeggia per la sala comune", "durata": [7, 13], "anim": "guarda_in_giro", "velocita": "ronda"}
const SOSTA_CORRIDOI := {"vai": "passeggio.corridoi", "intorno": true, "fai": "fa due passi nei corridoi", "durata": [6, 11], "anim": "guarda_in_giro", "velocita": "ronda"}
const SOSTA_BALLATOIO := {"vai": "passeggio.ballatoio", "intorno": true, "fai": "si affaccia dal ballatoio", "durata": [8, 14], "anim": "guarda_in_giro", "velocita": "ronda"}
const TEMPO_LIBERO := [
	{"id": "carte", "nome": "Carte in sala comune", "dove": "Ala A", "minuti": [15, 30], "peso": 1.0, "gusti": {"socievole": 3},
		"passi": [{"vai": "salaComune.posti", "gruppo": true, "fai": "gioca a carte", "anim": "scrivi_seduto", "durata": "resto"}]},
	{"id": "chiacchiere", "nome": "Chiacchiere al tavolo", "dove": "Ala A", "minuti": [10, 25], "peso": 0.6, "gusti": {"socievole": 3},
		"passi": [{"vai": "salaComune.posti", "gruppo": true, "fai": "chiacchiera al tavolo", "anim": "seduto", "durata": "resto"}]},
	{"id": "scacchi", "nome": "Scacchi in sala comune", "dove": "Ala A", "minuti": [15, 30], "peso": 0.5, "gusti": {"solitario": 1.5},
		"passi": [{"vai": "salaComune.scacchi", "gruppo": true, "fai": "gioca a scacchi", "anim": "scrivi_seduto", "anim_da_solo": "seduto", "durata": "resto"}]},
	{"id": "dama", "nome": "Dama in sala comune", "dove": "Ala A", "minuti": [15, 25], "peso": 0.5, "gusti": {"socievole": 1.5},
		"passi": [{"vai": "salaComune.dama", "gruppo": true, "fai": "gioca a dama", "anim": "scrivi_seduto", "anim_da_solo": "seduto", "durata": "resto"}]},
	{"id": "calcetto", "nome": "Calcio balilla", "dove": "Ala A", "minuti": [10, 20], "peso": 0.8, "gusti": {"sportivo": 2, "socievole": 1},
		"passi": [{"vai": "salaComune.calcetto", "gruppo": true, "fai": "gioca a calcio balilla", "anim": "lavora_in_piedi", "anim_da_solo": "guarda_in_giro", "durata": "resto"}]},
	{"id": "lettera", "nome": "Lettera a casa", "dove": "Ala A", "minuti": [10, 20], "peso": 0.4, "gusti": {"solitario": 2},
		"passi": [{"vai": "salaComune.posti", "fai": "scrive una lettera", "anim": "scrivi_seduto", "durata": "resto"}]},
	{"id": "tv", "nome": "Televisione", "dove": "Ala A", "minuti": [15, 30], "peso": 0.8, "gusti": {"solitario": 1.5},
		"passi": [{"vai": "salaComune.tv", "fai": "guarda la televisione", "anim": "seduto", "durata": "resto"}]},
	{"id": "capannello", "nome": "Chiacchiere in piedi", "dove": "Ala A", "minuti": [6, 14], "peso": 1.0, "gusti": {"socievole": 2},
		"passi": [{"vai": "salaComune.capannelli", "gruppo": true, "fai": "chiacchiera in piedi", "anim": "parla", "anim_da_solo": "guarda_in_giro", "durata": "resto"}]},
	{"id": "passeggio", "nome": "Passeggiata in sala comune", "dove": "Ala A", "minuti": [8, 16], "peso": 1.0, "gusti": {"sportivo": 1.5},
		"passi": [SOSTA_SALA, SOSTA_SALA,
			{"vai": "salaComune.bacheca", "fai": "legge gli avvisi in bacheca", "durata": [5, 8], "anim": "guarda_in_giro"},
			SOSTA_SALA, SOSTA_SALA]},
	{"id": "corridoi", "nome": "Giro nei corridoi", "dove": "nodi e corridoi delle Ali B, C e D", "minuti": [8, 16], "peso": 0.5, "gusti": {"sportivo": 2},
		"passi": [SOSTA_CORRIDOI, SOSTA_CORRIDOI, SOSTA_CORRIDOI, SOSTA_CORRIDOI]},
	{"id": "caffe", "nome": "Caffè al distributore", "dove": "Ala A", "minuti": [5, 8], "peso": 0.7, "gusti": {"commerciante": 1.5},
		"passi": [
			{"vai": "salaComune.distributore_caffe", "coda": "salaComune.coda_caffe", "fai": "prende un caffè al distributore", "durata": [2, 3], "anim": "fermo"},
			{"vai": "salaComune.caffe", "gruppo": true, "fai": "beve il caffè", "durata": [6, 10], "anim": "parla", "anim_da_solo": "fermo", "sempre": true},
			{"vai": "salaComune.cestino", "fai": "butta il bicchierino nel cestino", "durata": [1, 1.5], "anim": "fermo", "sempre": true}]},
	{"id": "acqua", "nome": "Acqua dal distributore", "dove": "Ala A", "minuti": [5, 8], "peso": 0.4, "gusti": {"sportivo": 2},
		"passi": [
			{"vai": "salaComune.distributore_snack", "coda": "salaComune.coda_snack", "fai": "prende una bottiglietta d’acqua al distributore", "durata": [2, 3], "anim": "fermo"},
			{"vai": "passeggio.sala", "intorno": true, "fai": "beve l’acqua passeggiando", "durata": [5, 8], "anim": "guarda_in_giro", "velocita": "ronda", "sempre": true},
			{"vai": "salaComune.cestino", "fai": "butta la bottiglietta vuota nel cestino", "durata": [1, 1.5], "anim": "fermo", "sempre": true}]},
	{"id": "merenda", "nome": "Merendina dal distributore", "dove": "Ala A", "minuti": [5, 8], "peso": 0.4,
		"passi": [
			{"vai": "salaComune.distributore_snack", "coda": "salaComune.coda_snack", "fai": "prende una merendina al distributore", "durata": [2, 3], "anim": "fermo"},
			{"vai": "salaComune.posti", "gruppo": true, "fai": "mangia la merendina al tavolo", "durata": [6, 10], "anim": "seduto", "sempre": true},
			{"vai": "salaComune.cestino", "fai": "butta la carta della merendina nel cestino", "durata": [1, 1.5], "anim": "fermo", "sempre": true}]},
	{"id": "salaP1", "nome": "Dama nella sala del primo piano", "dove": "testata ovest, primo piano", "minuti": [15, 30], "peso": 1.4, "soloPiano": "p1", "gusti": {"socievole": 2},
		"passi": [{"vai": "salaComuneP1.posti", "gruppo": true, "fai": "gioca a dama", "anim": "scrivi_seduto", "durata": "resto"}]},
	{"id": "pingpongP1", "nome": "Ping pong al primo piano", "dove": "testata ovest, primo piano", "minuti": [15, 30], "peso": 0.9, "soloPiano": "p1", "gusti": {"sportivo": 3},
		"passi": [{"vai": "salaComuneP1.pingpong", "gruppo": true, "fai": "gioca a ping pong", "anim": "in_guardia", "anim_da_solo": "guarda_in_giro", "durata": "resto"}]},
	{"id": "pancaP1", "nome": "Panca del primo piano", "dove": "testata ovest, primo piano", "minuti": [15, 25], "peso": 0.7, "soloPiano": "p1", "gusti": {"socievole": 2},
		"passi": [{"vai": "salaComuneP1.panca", "gruppo": true, "fai": "chiacchiera sulla panca", "anim": "seduto", "durata": "resto"}]},
	{"id": "capannelloP1", "nome": "Chiacchiere al primo piano", "dove": "testata ovest, primo piano", "minuti": [10, 18], "peso": 0.5, "soloPiano": "p1", "gusti": {"socievole": 2},
		"passi": [{"vai": "salaComuneP1.capannello", "gruppo": true, "fai": "chiacchiera in piedi", "anim": "parla", "anim_da_solo": "guarda_in_giro", "durata": "resto"}]},
	{"id": "ballatoio", "nome": "Giro sul ballatoio", "dove": "ballatoi del primo piano", "minuti": [10, 18], "peso": 0.8, "soloPiano": "p1",
		"passi": [SOSTA_BALLATOIO, SOSTA_BALLATOIO, SOSTA_BALLATOIO, SOSTA_BALLATOIO]},
]

const CIVILI := [
	{"id": "T1", "nome": "Sig. Rota", "ruolo": "Tecnico della manutenzione", "aspetto": "M3_Tecnico",
		"orario": [{"da": "06:55", "a": "17:00", "compito": {"tipo": "giro", "id": "manutenzione", "nome": "Officina (manutenzione)", "passi": [
			{"luogo": "officina.tecnico", "fai": "ripara una pompa sul carrello degli attrezzi", "durata": [50, 80], "anim": "lavora_in_piedi"},
			{"luogo": "officina.tecnico", "fai": "riordina i ricambi nei cassetti del carrello", "durata": [12, 20], "anim": "lavora_in_piedi"},
			{"luogo": "officina.tecnico", "fai": "aggiorna il foglio dei guasti", "durata": [8, 14], "anim": "fermo"},
		]}}],
		"base": {"tipo": "fuori", "piano": "pt", "x": 50.0, "y": 43.5, "fai": "esce dal carcere"}},
	{"id": "M1", "nome": "Dott. Sereni", "ruolo": "Medico dell’infermeria", "aspetto": "M3_Medico",
		"orario": [{"da": "07:30", "a": "20:00", "compito": {"tipo": "giro", "id": "infermeria", "nome": "Infermeria", "passi": [
			{"luogo": "infermeria.scrivania", "fai": "compila le cartelle", "durata": [40, 70], "anim": "seduto"},
			{"luogo": "infermeria.carrello", "fai": "controlla il carrello dei farmaci", "durata": [4, 7], "anim": "lavora_in_piedi"},
			{"luogo": "infermeria.scrivania", "fai": "compila le cartelle", "durata": [30, 50], "anim": "seduto"},
			{"luogo": "degenza.letti", "fai": "passa in degenza", "durata": [6, 10], "anim": "fermo"},
		]}}],
		"base": {"tipo": "fuori", "piano": "pt", "x": 50.0, "y": 43.5, "fai": "esce dal carcere"}},
	{"id": "K1", "nome": "Sig. Ferrante", "ruolo": "Capo d’arte dell’officina", "aspetto": "M3_CapoDArte",
		"orario": [{"da": "08:15", "a": "17:30", "compito": {"tipo": "giro", "id": "officina", "nome": "Officina", "passi": [
			{"luogo": "officina.capo", "fai": "distribuisce e segna gli attrezzi", "durata": [50, 80], "anim": "scrivi_seduto"},
			{"luogo": "officina.giro", "fai": "controlla il lavoro ai banchi", "durata": [8, 12], "anim": "fermo", "caso": true},
			{"luogo": "officina.giro", "fai": "controlla il lavoro ai banchi", "durata": [8, 12], "anim": "fermo", "caso": true},
			{"luogo": "officina.pannello", "fai": "ricontrolla il pannello degli attrezzi", "durata": [5, 8], "anim": "lavora_in_piedi"},
		]}}],
		"base": {"tipo": "fuori", "piano": "pt", "x": 50.0, "y": 43.5, "fai": "esce dal carcere"}},
]


## Una copia di R con la variante del gioco. piante serve a trovare la cella «zone-you». Restituisce anche, in
## R["giocatori"], le informazioni sui posti lasciati ai giocatori: { cella, tolti: [id], lavori: [...] }.
static func applica(R0: Dictionary, piante: Dictionary) -> Dictionary:
	var R: Dictionary = R0.duplicate(true)
	# --- 1. giocatori
	var cella_gioc := cella_giocatori(R, piante)
	var settori: Array = R["mansioni"]["pulizie"]["settori"]
	var k := 0
	for d in R["detenuti"]:
		if d.get("lavoro") == "pulizie":
			d["settore"] = settori[k % settori.size()]
			k += 1
	var tolti: Array[String] = []
	var da_liberare: Array = LAVORI_GIOCATORI.duplicate(true)
	for d in R["detenuti"]:
		if d["cella"] == cella_gioc and tolti.size() < 4:
			tolti.append(d["id"])
			for j in da_liberare.size():
				if da_liberare[j]["lavoro"] == d.get("lavoro"):
					da_liberare.remove_at(j)
					break
	var senza_lavoro: Array[String] = []
	for l in da_liberare:
		var scelto: Dictionary = {}
		for d in R["detenuti"]:
			if d["id"] in tolti or d.get("lavoro") != l["lavoro"]:
				continue
			if l.has("settore") and d.get("settore") != l["settore"]:
				continue
			scelto = d
			break
		if scelto.is_empty():
			continue
		if tolti.size() < 4:
			tolti.append(scelto["id"])
		else:
			scelto["lavoro"] = null      # quattro detenuti già tolti: il posto si libera togliendo solo il lavoro
			senza_lavoro.append(scelto["id"])
	R["detenuti"] = R["detenuti"].filter(func(d: Dictionary) -> bool: return not (d["id"] in tolti))
	R["giocatori"] = {"cella": cella_gioc, "tolti": tolti, "senza_lavoro": senza_lavoro, "lavori": LAVORI_GIOCATORI}
	# --- 2. montacarichi e agente del sotterraneo
	var addetti := 0
	for d in R["detenuti"]:
		if d.get("lavoro") == "lavanderia":
			addetti += 1
	R["scorteIniziali"]["addetti_lavanderia"] = addetti
	for g in R["agenti"]:
		for o in g.get("orario", []):
			if o.get("se", "") == "montacarichi > 0 && furgone == 0":
				o["se"] = "montacarichi > 0 && furgone == 0 && addetti_lavanderia > 0"
			# 6. il sostituto del portiere resta finché il portiere non è tornato (17 minuti di scale e corridoi)
			if o.get("compito", {}).get("luogo", "") == "portineria.sedia" and o.get("a", "") == "14:00":
				o["a"] = "14:20"
	# --- 7. i due colleghi di A e B in lavanderia (dopo il conto degli addetti, che non li comprende)
	var colleghi: Array[String] = []
	for d in R["detenuti"]:
		if d["id"] in COLLEGHI_LAVANDERIA and not d.get("lavoro"):
			d["lavoro"] = "lavanderia"
			colleghi.append(d["id"])
	R["giocatori"]["colleghi_lavanderia"] = colleghi
	var lav: Dictionary = R["mansioni"]["lavanderia"]
	lav["turni"] = (lav["turni"] as Array).filter(func(t: Dictionary) -> bool: return t.get("ciclo", "") != "montacarichi")
	# --- 3. luoghi e persone nuove
	for id in LUOGHI:
		var l: Array = LUOGHI[id]
		R["luoghi"][id] = {"piano": l[0], "punti": l[1].duplicate(true), "nome": l[2]}
	R["civili"] = CIVILI.duplicate(true)
	# --- 5. scala S3
	for l in R["collegamenti"]:
		if INGOMBRI_CORRETTI.has(l["id"]):
			l["ingombro"] = INGOMBRI_CORRETTI[l["id"]].duplicate()
	# --- 8. tempo libero
	for id in LUOGHI_TEMPO_LIBERO:
		var l: Array = LUOGHI_TEMPO_LIBERO[id]
		R["luoghi"][id] = {"piano": l[0], "punti": l[1].duplicate(true), "nome": l[2]}
		if int(l[3]) > 0:
			R["luoghi"][id]["gruppo"] = int(l[3])
	var libero: Array = []
	for att: Dictionary in R["tempoLibero"]:
		if att["id"] == "sala":
			for nuova: Dictionary in TEMPO_LIBERO:      # al posto della sala comune, nello stesso punto dell'elenco
				var n: Dictionary = nuova.duplicate(true)
				n["fasce"] = FASCE_SALA.duplicate()
				libero.append(n)
		elif att["id"] != "salaP1":
			if att["id"] == "telefoni":
				for p: Dictionary in att["passi"]:
					p["anim"] = "parla"
			libero.append(att)
	R["tempoLibero"] = libero
	# --- 9. affacci delle ronde
	affacci(R, piante)
	# --- 10. presidio della mensa
	presidio_mensa(R)
	return R


## (punto 9) Gli affacci, percorso → elenco nell'ordine del giro. porta: l'id dell'apertura in piante.json
## ("piano:indice"); stanza: l'id della stanza in cui guarda (il lato della porta); dopo: l'indice della tappa dopo la cui
## sosta ci va; durata: secondi sulla soglia. I punti li calcola affacci() dalla pianta (vedi lì).
##   celle_pt (A8): il ripostiglio delle pulizie dal nodo ovest, la posta dal nodo est (la sosta del nodo, poi 5 m a nord);
##   ballatoi (A9): il deposito del primo piano dal nodo ovest (la biancheria è a 5 m dalla strada, dietro la sala: no);
##   ala_b (A10): la dispensa, dalla cucina, subito dopo la sosta in cucina;
##   ala_cd (A11): la matricola dal corridoio dell'Ala C, la segreteria e gli uffici dal corridoio del primo piano.
## sosta (facoltativa): la nuova sosta della tappa `dopo`, quando l'affaccio la sostituisce (vedi sotto).
const AFFACCI := {
	"celle_pt": [{"porta": "pt:44", "stanza": "pulizie", "dopo": 0, "durata": 3.0, "sosta": 0},
		{"porta": "pt:69", "stanza": "posta", "dopo": 6, "durata": 4.0, "sosta": 0}],
	"ballatoi": [{"porta": "p1:43", "stanza": "deposito_p1", "dopo": 0, "durata": 3.0, "sosta": 0}],
	"ala_b": [{"porta": "pt:76", "stanza": "dispensa", "dopo": 3, "durata": 4.0}],
	"ala_cd": [{"porta": "pt:102", "stanza": "matricola", "dopo": 2, "durata": 4.0},
		{"porta": "p1:75", "stanza": "segreteria", "dopo": 10, "durata": 3.0},
		{"porta": "p1:77", "stanza": "uffici", "dopo": 10, "durata": 4.0}],
}
## Il punto davanti alla porta, dall'asse del muro verso il corridoio (m): ci arriva a passo di ronda.
const AFFACCIO_FUORI := 0.8
## Il punto sulla soglia, dall'asse del muro verso la stanza (m): −0,1 è il filo del muro dalla parte del corridoio, nel
## vano (porte.gd: a 10 cm dal vano la porta resta aperta). Da lì nella griglia della vista (celle di 25 cm, muri
## allargati di 8 cm) il vano di una porta da 90 cm è largo due celle e lascia vedere uno spicchio di circa ±32°: gli
## angoli lungo il muro della porta restano dietro gli stipiti (sull'asse del muro lo spicchio sarebbe di ±40° e nei
## ripostigli resterebbe cieca una cella per parte).
const AFFACCIO_SOGLIA := -0.1
## Di quanti gradi oscilla lo sguardo sulla soglia, a destra e a sinistra della direzione della stanza.
const AFFACCIO_OSCILLA := 10.0

## (punto 10) Le tappe del presidio della mensa: [piano, x, y, sosta, direzione, ampiezza]. L'ampiezza (gradi) è nuova:
## durante la sosta lo sguardo va da direzione − ampiezza a direzione + ampiezza (SimComportamenti.Scruta). Sala
## 0–10,6 × 12–22: tavoli a x 2,4–4 e 6,6–8,2, posti a x 2,8–3,6 e 7–7,8; la fila sale lungo x 5,3 e poi va al cancello
## (x 10,6, y 15–16,8) lungo y 12,75 e x 9,7; banco a y 21,7–22,3; carrello dei vassoi 9,2–10 × 19,9–21,2; pedana
## dell'agente 0,4–1,3 × 12,4–13,3. La striscia fra il muro ovest e i tavoli (x < 2,3) è libera: niente posti, niente
## fila. Da (0,9; 13,9), guardando a 20° (est-sud-est), e da (1,1; 19), guardando a 340°, il cono di 110° prende tutti
## i posti e la fila; con ±20° di oscillazione restano nel cono almeno l'83% e il 92% di quei punti. Soste lunghe
## (20 e 13 minuti di gioco): da un punto all'altro sono 5 m, 1,5 minuti, mentre la sala gli è meno davanti.
const PRESIDIO_MENSA := [["pt", 0.9, 13.9, 60, 20, 20], ["pt", 1.1, 19.0, 40, 340, 20]]
## Quando: 15 minuti prima di ogni pasto, fino alla fine della fascia (i turni B finiscono di mangiare qualche minuto prima).
const PRESIDIO_MENSA_ORARI := [["07:15", "08:30"], ["11:45", "13:30"], ["17:45", "19:30"]]


## (punto 9) Calcola i punti degli affacci di R["percorsi"] dalla pianta: per ogni porta il centro del vano, la normale
## verso la stanza (dal centro della stanza nelle routine), «fuori» a AFFACCIO_FUORI dall'asse del muro dalla parte del
## corridoio, «soglia» a AFFACCIO_SOGLIA dalla parte della stanza, «dir» la direzione della normale (gradi).
static func affacci(R: Dictionary, piante: Dictionary) -> void:
	for perc in AFFACCI:
		if not R["percorsi"].has(perc):
			continue
		var lista: Array = []
		for f: Dictionary in AFFACCI[perc]:
			var parti: PackedStringArray = String(f["porta"]).split(":")
			var piano := parti[0]
			var o: Dictionary = piante["piani"][piano]["aperture"][int(parti[1])]
			var r: Array = []
			for s in R["stanze"].get(piano, []):
				if s["id"] == f["stanza"]:
					r = s["r"]
			if r.is_empty():
				push_error("SimVariante: stanza %s dell'affaccio %s non trovata" % [f["stanza"], f["porta"]])
				continue
			var m: float = (float(o["a"]) + float(o["b"])) / 2.0
			var c: float = o["c"]
			var centro := Vector2(m, c) if o["ax"] == "h" else Vector2(c, m)
			var n := Vector2.ZERO
			if o["ax"] == "h":
				n = Vector2(0, 1 if (float(r[1]) + float(r[3])) / 2.0 > c else -1)
			else:
				n = Vector2(1 if (float(r[0]) + float(r[2])) / 2.0 > c else -1, 0)
			var fuori := centro - n * AFFACCIO_FUORI
			var soglia := centro + n * AFFACCIO_SOGLIA
			lista.append({"porta": f["porta"], "stanza": f["stanza"], "dopo": f["dopo"], "durata": f["durata"], "piano": piano,
				"fuori": [fuori.x, fuori.y], "soglia": [soglia.x, soglia.y], "dir": rad_to_deg(n.angle()), "osc": AFFACCIO_OSCILLA})
			if f.has("sosta"):
				var t: Array = R["percorsi"][perc]["tappe"][int(f["dopo"])]
				if t.size() > 3:
					t[3] = f["sosta"]
		R["percorsi"][perc]["affacci"] = lista


## (punto 10) Il presidio della mensa: le tappe nuove e, per l'agente che lo faceva nelle fasce dei pasti, gli orari.
static func presidio_mensa(R: Dictionary) -> void:
	if not R["percorsi"].has("mensa"):
		return
	R["percorsi"]["mensa"]["tappe"] = PRESIDIO_MENSA.duplicate(true)
	for g in R["agenti"]:
		var orario: Array = g.get("orario", [])
		for k in orario.size():
			var o: Dictionary = orario[k]
			if o.get("compito", {}).get("percorso", "") != "mensa" or not o.has("fasce"):
				continue
			var nuovi: Array = []
			for da_a in PRESIDIO_MENSA_ORARI:
				nuovi.append({"da": da_a[0], "a": da_a[1], "compito": o["compito"].duplicate(true)})
			orario.remove_at(k)
			for j in nuovi.size():
				orario.insert(k + j, nuovi[j])
			break


## Scale murate nelle griglie (vedi il punto 5): l'ingombro allargato fino ai muri, che poi si ridisegnano sopra.
const INGOMBRI_CORRETTI := {"S3": [49.5, 34.2, 4.3, 4.3], "S4": [8.6, 36.55, 4.3, 3.9]}


## L'id della cella che in pianta è segnata «zone-you» (quella dei giocatori), o "".
static func cella_giocatori(R: Dictionary, piante: Dictionary) -> String:
	for piano in piante.get("piani", {}):
		for z in piante["piani"][piano].get("zone", []):
			if z[4] != "zone-you":
				continue
			var cx: float = z[0] + z[2] / 2.0
			var cy: float = z[1] + z[3] / 2.0
			for s in R["stanze"].get(piano, []):
				var r: Array = s["r"]
				if cx >= r[0] and cx <= r[2] and cy >= r[1] and cy <= r[3] and String(s["id"]).begins_with("C"):
					return s["id"]
	return ""
