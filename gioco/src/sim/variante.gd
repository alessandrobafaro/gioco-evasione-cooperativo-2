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
	"officina.capo": ["pt", [[23.5, 42.1, 180]], "gabbia degli attrezzi"],
	"officina.pannello": ["pt", [[24.3, 42.9, 90]], "pannello degli attrezzi"],
	"officina.giro": ["pt", [[17.9, 40.3, 90], [21.8, 40.4, 180], [17.9, 42.9, 270], [21.8, 39.0, 0]], "banchi dell’officina"],
	# Il tecnico: nell'angolo sud-ovest, davanti al lato nord del carrello degli attrezzi (dati/arredi.json,
	# «officina_carrello», 13,4–14,6 × 42,9–43,6), a 28 cm dal bordo: le mani di chi «lavora in piedi» arrivano sul
	# piano del carrello. Guarda a sud (90°): il pannello degli attrezzi (a est, nella gabbia, a circa 5°) gli resta
	# di lato a 85°, fuori dal suo sguardo (±55°). Ci arriva dalla porta a sbarre (muro nord, x 14–15,2) andando verso
	# sud-sud-ovest, con il pannello sempre di lato (test/sim/prova_regia.gd lo controlla per tutto il giorno).
	# Il punto è il centro di una cella della griglia (0,25 m): così a ogni sosta del giro non fa il passetto dal
	# centro della cella al punto, che lo girerebbe da un'altra parte.
	"officina.tecnico": ["pt", [[13.625, 42.625, 90]], "carrello degli attrezzi"],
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
			{"luogo": "officina.capo", "fai": "distribuisce e segna gli attrezzi", "durata": [50, 80], "anim": "fermo"},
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
	return R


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
