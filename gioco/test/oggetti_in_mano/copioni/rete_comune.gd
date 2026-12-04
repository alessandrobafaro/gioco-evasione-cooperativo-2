extends RefCounted
## Le note comuni ai due copioni della prova degli oggetti in mano in rete (prova_oggetti_rete.sh). Server e client
## annotano, a ogni stato nuovo della simulazione (sul server la pubblicazione, sul client l'istantanea arrivata),
## che cosa ha in mano ciascuno, con lo stato (il piatto che si svuota), e le scorte della mensa; tutto per tempo di
## simulazione. Alla fine il client confronta le sue note con quelle del server: per ogni tempo che ha ricevuto
## devono essere uguali. Il client guarda anche il SUO mondo: chi ha qualcosa da un po' lo mostra, e le scorte
## della mensa si vedono nel numero giusto.

const FINO_A := 8 * 60 + 20      # si annota fino alle 08:20 (la colazione comincia alle 07:30)
const VELOCITA := 10.0           # la simulazione del server corre dieci volte più del vero (il minuto resta quello
                                 # della partita: ci si muove e si mangia come sempre, solo più in fretta)
const FERMO := 1.5               # secondi veri da cui una persona ha lo stesso oggetto, per guardarla nel mondo

var note := {}                   # "%.4f" del tempo → "scorte|id:allestimento:stato;…"
var primo := INF
var ultimo := -INF


func annota() -> void:
	var t: float = Sim.tempo()
	var sc: Dictionary = Sim.scorte_viste()
	var valori := PackedStringArray()
	for nome in SimOggetti.SCORTE:
		valori.append(str(int(sc.get(nome, 0))))
	var chi := PackedStringArray()
	for p in Sim.persone:
		if String(p.get("oggetto", "")) != "":
			chi.append("%d:%s:%d" % [int(p["id"]), p["oggetto"], int(p.get("oggetto_stato", 0))])
	chi.sort()
	note["%.4f" % t] = ",".join(valori) + "|" + ";".join(chi)
	primo = minf(primo, t)
	ultimo = maxf(ultimo, t)


## Da qui si annota ogni stato nuovo della simulazione.
func comincia() -> void:
	Sim.aggiornato.connect(annota)


## Aspetta FINO_A (al massimo `secondi` veri), smette di annotare e scrive le note in note.<nome>.
func finisci(a: Object, secondi: float) -> void:
	await a.aspetta(func() -> bool: return Sim.minuto() >= FINO_A, secondi, "%s: la simulazione arriva alle %02d:%02d" % [a.nome, FINO_A / 60, FINO_A % 60])
	Sim.aggiornato.disconnect(annota)
	var righe := PackedStringArray()
	for k in note:
		righe.append("%s|%s" % [k, note[k]])
	a.scrivi("note.%s" % a.nome, "\n".join(righe))
	a.nota("%d stati annotati, dal tempo %.2f al %.2f" % [note.size(), primo, ultimo])


static func leggi(a: Object, file: String) -> Dictionary:
	var out := {}
	var f := FileAccess.open(String(a.dir).path_join(file), FileAccess.READ)
	if f == null:
		return out
	for riga in f.get_as_text().split("\n", false):
		var i := riga.find("|")
		out[riga.substr(0, i)] = riga.substr(i + 1)
	return out


## (client) Le note del server: hanno tutto quello che serve? E le mie sono uguali, tempo per tempo?
func confronta(a: Object, server: Dictionary) -> void:
	# le note del server non sono vuote: piatti pieni che si svuotano, vassoi sul banco e sul portavassoi, mansioni
	var allestimenti := {}
	var stati := {}             # id → stati di "mangia_colazione" visti, in ordine
	var banco := 0
	var carrello := 0
	var piatti := 48
	var t_server := []
	for k in server:
		t_server.append(float(k))
		var parti: PackedStringArray = String(server[k]).split("|")
		var sc := parti[0].split(",")
		banco = maxi(banco, int(sc[SimOggetti.SCORTE.find("banco")]))
		carrello = maxi(carrello, int(sc[SimOggetti.SCORTE.find("carrello")]))
		piatti = mini(piatti, int(sc[SimOggetti.SCORTE.find("piattiPuliti")]))
		for x in parti[1].split(";", false):
			var c := x.split(":")
			allestimenti[c[1]] = true
			if c[1] == "mangia_colazione":
				var l: Array = stati.get(c[0], [])
				if l.is_empty() or l[l.size() - 1] != int(c[2]):
					l.append(int(c[2]))
				stati[c[0]] = l
	var svuotati := 0
	for id in stati:
		var l: Array = stati[id]
		if l.size() >= 3 and l[l.size() - 1] > l[0]:
			svuotati += 1
	a.nota("sul server: %d stati, allestimenti %s" % [server.size(), ", ".join(PackedStringArray(allestimenti.keys()))])
	a.controlla(server.size() > 200, "il server ha annotato %d stati (> 200)" % server.size())
	a.controlla(allestimenti.has("vassoio_colazione") and allestimenti.has("mangia_colazione") and allestimenti.has("prende_vassoio"),
		"a colazione si prende il vassoio, lo si porta e si mangia")
	a.controlla(allestimenti.size() >= 8, "%d allestimenti diversi (>= 8)" % allestimenti.size())
	a.controlla(svuotati >= 5, "%d persone con il piatto che si svuota in almeno tre passi (>= 5)" % svuotati)
	a.controlla(banco > 0 and carrello > 0 and piatti < 48, "le scorte cambiano: fino a %d vassoi sul banco e %d sul portavassoi, %d piatti puliti" % [banco, carrello, piatti])
	# le mie note: ogni stato che mi è arrivato, mentre anche il server annotava, è uguale al suo
	t_server.sort()
	var da: float = t_server[0]
	var a_: float = t_server[t_server.size() - 1]
	var confrontati := 0
	var mancano := 0
	var diversi := PackedStringArray()
	for k in note:
		var t := float(k)
		if t < da or t > a_:
			continue
		if not server.has(k):
			mancano += 1
			continue
		confrontati += 1
		if server[k] != note[k] and diversi.size() < 3:
			diversi.append("al tempo %s il server ha\n        %s\n      il client\n        %s" % [k, server[k], note[k]])
		elif server[k] != note[k]:
			diversi.append("")
	a.controlla(confrontati > 100, "%d stati confrontati (> 100)" % confrontati)
	a.controlla(mancano == 0, "%d stati del client hanno un tempo che il server non ha annotato" % mancano)
	a.controlla(diversi.is_empty(), "%d stati diversi fra client e server%s" % [diversi.size(),
		("\n      " + "\n      ".join(diversi.slice(0, 3))) if not diversi.is_empty() else ""])


## (client) Guarda il mondo di questo computer per `secondi`: chi ha qualcosa da FERMO secondi lo mostra (quello
## giusto) e le scorte della mensa si vedono nel numero giusto.
static func guarda(a: Object, secondi: float) -> void:
	var pop: Node = a.current_scene.get_node("Popolazione")
	var da_quando := {}         # id → [oggetto, da quando, in secondi veri]
	var controlli := 0
	var sbagliati := PackedStringArray()
	var scorte_sbagliate := 0
	var scorte_controllate := 0
	var fine := Time.get_ticks_msec() + int(secondi * 1000.0)
	while Time.get_ticks_msec() < fine:
		await a.pausa(0.25)
		var ora := Time.get_ticks_msec() / 1000.0
		var sc: Dictionary = Sim.scorte_viste()
		var vs: Node = pop.scorte
		scorte_controllate += 1
		if vs.quanti("banco") != clampi(int(sc.get("banco", 0)), 0, 5) or vs.quanti("piattiPuliti") != mini(int(sc.get("piattiPuliti", 0)), 48) \
				or vs.quanti("carrello") != mini(int(sc.get("carrello", 0)), 56) or vs.quanti("sporchi") != mini(ceili(int(sc.get("sporchi", 0)) / 4.0), 6):
			scorte_sbagliate += 1
		for p in Sim.persone:
			var id: int = p["id"]
			var ogg := String(p.get("oggetto", ""))
			var d: Array = da_quando.get(id, ["", ora])
			if d[0] != ogg:
				d = [ogg, ora]
				da_quando[id] = d
			if ogg == "" or not p["visibile"] or ora - float(d[1]) < FERMO or String(p["posa"]) in pop.in_mano.SENZA_MANI:
				continue
			controlli += 1
			var visto: String = pop.in_mano.allestimento_di(id)
			if visto != ogg and sbagliati.size() < 5:
				sbagliati.append("%s ha «%s» da %.1f s e si vede «%s»" % [p.get("codice", id), ogg, ora - float(d[1]), visto])
	a.controlla(controlli > 100, "%s: %d controlli nel mondo di persone con qualcosa (> 100)" % [a.nome, controlli])
	a.controlla(sbagliati.is_empty(), "%s: nel mondo si vede quello che hanno in mano%s" % [a.nome,
		("\n      " + "\n      ".join(sbagliati)) if not sbagliati.is_empty() else ""])
	a.controlla(scorte_sbagliate == 0, "%s: le scorte della mensa si vedono giuste (%d volte su %d no)" % [a.nome, scorte_sbagliate, scorte_controllate])
