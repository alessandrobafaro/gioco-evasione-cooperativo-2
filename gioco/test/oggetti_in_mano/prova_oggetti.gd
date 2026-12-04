extends SceneTree
## Prova degli oggetti in mano agli NPC (ARCHITETTURA.md, «Gli oggetti in mano agli NPC»), senza schermo:
##  1. i dati (dati/oggetti_in_mano.json): ogni passo di ogni mansione ha la sua regola, ogni allestimento usato esiste,
##     ogni pezzo esiste nel suo modello, pose e gesti esistono;
##  2. la regola sul server per una giornata intera (seme 3, dalle 06:30 alle 21:30): in mensa chi è in fila non ha
##     niente, chi prende il piatto fa il gesto, chi va al tavolo porta il vassoio pieno, chi mangia seduto ha il
##     vassoio davanti e il cibo cala (almeno tre livelli, mai indietro, alla fine vuoto), chi lo riporta ha il vassoio
##     vuoto, nessuno ha un vassoio fuori da queste fasi (chi esce dalla mensa ha le mani vuote); chi fa un passo di
##     una mansione ha l'oggetto della tabella;
##  3. quello che si vede (Popolazione con VistaInMano e VistaScorte) a pranzo: i pezzi montati sono quelli
##     dell'allestimento, sullo strato di resa del corpo, senza ombre né corpi fisici; il vassoio di chi mangia sta sul
##     tavolo davanti a lui; i vassoi sul banco, i piatti puliti, il portavassoi e le pile di vassoi sporchi sono
##     quanti dicono le scorte; chi non ha niente non ha pezzi;
##  4. sul corpo: ogni allestimento con pezzi attaccati al corpo (braccia, corpo, spinta), su ogni aspetto e nelle
##     pose in cui lo si porta (in cammino e da fermi), con il corpo in posa: nessun pezzo entra nella testa (un
##     ellissoide un poco più piccolo della testa vera, che segue l'osso Head) né nel busto (un cilindro ellittico fra
##     il bacino e le spalle che segue l'osso Spine, con TOLLERANZA_BUSTO); le mani arrivano alle loro prese (il polso
##     a un palmo dalla presa, con TOLLERANZA_MANO);
##  5. in mano ai giocatori: ogni tipo prendibile di oggetti.json ha il suo allestimento («in_mano», con «giocatori»:
##     true), che mostra il suo modello; su tutti gli aspetti dei giocatori (i quattro, con ogni abito) e in tutte le
##     pose in cui lo si porta (fermo, cammina, corri, accovacciato, accovacciato_cammina, e strofina per chi la nomina)
##     nessun pezzo entra nella testa né nel busto, e le mani arrivano alle prese, come nel punto 4.
## Uso (dalla cartella gioco/): godot --headless -s res://test/oggetti_in_mano/prova_oggetti.gd [-- --veloce|--corpo]
## (--veloce: la giornata solo dalle 11:50 alle 13:30; --corpo: solo i dati e i punti 4 e 5, con i casi peggiori di
## ogni allestimento). Esce con 0 se va tutto bene.

const VistaInMano := preload("res://src/sim/vista_in_mano.gd")
const VASSOI := ["prende_vassoio", "vassoio_colazione", "vassoio_pranzo", "mangia_colazione", "mangia_pranzo",
	"vassoio_colazione_al_carrello", "vassoio_pranzo_al_carrello"]
const PASSO := 0.5            # secondi di simulazione fra due controlli
## Punto 4: la testa è l'ellissoide dentro la scatola dei suoi vertici (sopra il mento), stretto di tanto (capelli,
## orecchie e naso sporgono); il busto può essere sfiorato di tanto (m); a una mano può mancare tanto (m) per
## arrivare alla presa.
const TESTA_STRETTA := 0.9
const TOLLERANZA_BUSTO := 0.015
const TOLLERANZA_MANO := 0.03
## Punto 4: le pose della simulazione (posa, andatura) in cui si porta un pezzo che sta in quel modo.
const POSE_PORTA := {
	"braccia": [["porta_in_braccio", 1], ["fermo", 0], ["lavora_in_piedi", 0]],
	"spinta": [["spingi", 1], ["lavora_in_piedi", 0]],
	"corpo": [["cammina", 1], ["fermo", 0]],
}

var errori: Array[String] = []
var _conti := {}              # messaggio d'errore → quante volte (se ne stampano solo i primi)


func ok(cond: bool, msg: String) -> bool:
	if not cond:
		_conti[msg] = int(_conti.get(msg, 0)) + 1
		if _conti[msg] == 1:
			errori.append(msg)
			print("   NO: ", msg)
	return cond


func _initialize() -> void:
	await process_frame
	var veloce := "--veloce" in OS.get_cmdline_user_args()
	var solo_corpo := "--corpo" in OS.get_cmdline_user_args()
	var t0 := Time.get_ticks_msec()
	_dati()
	print("1. dati controllati (%d ms)" % (Time.get_ticks_msec() - t0))
	if not solo_corpo:
		t0 = Time.get_ticks_msec()
		await _giornata("11:50" if veloce else "06:30", "13:30" if veloce else "21:30")
		print("2. giornata controllata (%d ms)" % (Time.get_ticks_msec() - t0))
		t0 = Time.get_ticks_msec()
		await _vista()
		print("3. vista controllata (%d ms)" % (Time.get_ticks_msec() - t0))
	t0 = Time.get_ticks_msec()
	await _sul_corpo(solo_corpo)
	print("4. pezzi sul corpo controllati (%d ms)" % (Time.get_ticks_msec() - t0))
	t0 = Time.get_ticks_msec()
	await _ai_giocatori(solo_corpo)
	print("5. oggetti in mano ai giocatori controllati (%d ms)" % (Time.get_ticks_msec() - t0))
	if errori.is_empty():
		print("\ntutto a posto")
		quit(0)
	else:
		print("\nPROBLEMI:")
		for e in errori:
			print(" - %s%s" % [e, " (%d volte)" % _conti[e] if _conti.get(e, 1) > 1 else ""])
		quit(1)


# ---------------------------------------------------------------- 1. dati

func _dati() -> void:
	var D := SimOggetti.dati()
	var allest: Dictionary = D["allestimenti"]
	# gli allestimenti usati da passi, porta e pasto esistono ({pasto} vale colazione e pranzo)
	var usati := {}
	for g: String in D["passi"]:
		for fai: String in D["passi"][g]:
			var r: Dictionary = D["passi"][g][fai]
			ok(r.has("fa"), "la regola «%s» (%s) non dice che cosa si fa" % [fai, g])
			for k in ["va", "fa"]:
				if String(r.get(k, "")) != "":
					usati[String(r[k])] = "passi/%s/«%s»" % [g, fai]
	for k: String in D["porta"]:
		usati[String(D["porta"][k])] = "porta/" + k
	for k in ["prende", "porta", "mangia", "riporta", "al_carrello"]:
		usati[String(D["pasto"][k])] = "pasto/" + k
	for id: String in usati:
		for p in (["colazione", "pranzo"] if id.contains("{pasto}") else [""]):
			ok(allest.has(id.replace("{pasto}", p)), "l'allestimento «%s» (%s) non c'è" % [id.replace("{pasto}", p), usati[id]])
	# ogni passo di ogni mansione ha una regola (anche vuota: «non ha niente in mano» è una scelta, non una dimenticanza)
	var Mo: Node = root.get_node("Mondo")
	var routine: Array = [Mo.routine, SimVariante.applica(Mo.routine, Mo.piante)]
	var passi := 0
	for R: Dictionary in routine:
		for m: String in R["mansioni"]:
			for c: String in R["mansioni"][m]["cicli"]:
				for fai: String in _fai_di(R["mansioni"][m]["cicli"][c]["passi"]):
					passi += 1
					ok(not SimOggetti.regola(fai).is_empty(), "il passo «%s» (%s, ciclo %s) non ha una regola in oggetti_in_mano.json" % [fai, m, c])
	ok(passi > 40, "troppo pochi passi di mansione (%d)" % passi)
	# i pezzi: esistono nel loro modello, con un modo di stare valido; pose e gesti esistono
	var stile: Node = root.get_node("Stile")
	var modelli := {}
	var pezzi := 0
	for id: String in allest:
		var d: Dictionary = allest[id]
		for k in ["posa", "posa_cammina"]:
			if d.has(k):
				ok(String(d[k]) in Personaggio.ANIMAZIONI, "«%s»: la posa %s non c'è" % [id, d[k]])
		if d.has("gesto"):
			ok(String(d["gesto"]) in Personaggio.AZIONI, "«%s»: il gesto %s non è un'azione" % [id, d["gesto"]])
		for pz: Dictionary in d.get("pezzi", []):
			pezzi += 1
			ok(String(pz.get("dove", "corpo")) in ["braccia", "mano", "corpo", "spinta", "appoggio"], "«%s»: dove «%s» non si sa fare" % [id, pz.get("dove")])
			var nome := String(pz.get("modello", D["modello"]))
			if not modelli.has(nome):
				modelli[nome] = stile.modello(nome)
			var radice: Node = modelli[nome]
			for n in (pz["livelli"] if pz.has("livelli") else [pz.get("nodo", "")]):
				if String(n) != "":
					ok(radice != null and radice.find_child(String(n), true, false) != null, "«%s»: il nodo %s non c'è nel modello %s" % [id, n, nome])
	# gli oggetti in mano ai giocatori: ogni tipo prendibile ha i suoi allestimenti, che mostrano il suo modello
	var catalogo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/oggetti.json"))["tipi"]
	var tipi := 0
	for t: String in catalogo:
		var td: Dictionary = catalogo[t]
		if not td.get("prendibile", true):
			continue
		tipi += 1
		var im: Dictionary = td.get("in_mano", {})
		ok(im.has(""), "il tipo «%s» non dice come lo tiene in mano un giocatore («in_mano»)" % t)
		for posa: String in im:
			var id := String(im[posa])
			ok(allest.has(id), "«%s»: l'allestimento «%s» (in_mano/%s) non c'è" % [t, id, posa])
			if not allest.has(id) or (allest[id]["pezzi"] as Array).is_empty():
				continue
			ok(posa in ["", "accovacciato", "seduto"] or posa in Personaggio.ANIMAZIONI, "«%s»: la posa «%s» di in_mano non c'è" % [t, posa])
			var pz: Dictionary = allest[id]["pezzi"][0]
			var nodo := String(pz.get("nodo", ""))
			if pz.has("livelli"):
				nodo = String(pz["livelli"][VistaInMano._indice_livello(pz, int(td.get("in_mano_stato", 0)))])
			ok(nodo == String(td.get("nodo", "")) and String(pz.get("modello", D["modello"])) == String(td.get("modello", "")),
				"«%s»: l'allestimento «%s» mostra %s|%s, il tipo è %s|%s" % [t, id, pz.get("modello", D["modello"]), nodo, td.get("modello"), td.get("nodo")])
			if posa == "":
				ok(allest[id].get("giocatori", false) or id in ["vassoio_pranzo", "vassoio_colazione", "asciugamano", "libro"],
					"«%s»: l'allestimento «%s» non è segnato «giocatori»" % [t, id])
	for nome in modelli:
		if modelli[nome]:
			modelli[nome].free()
	print("   %d allestimenti, %d pezzi; %d passi di mansione hanno tutti una regola; %d tipi prendibili con il loro allestimento" % [allest.size(), pezzi, passi, tipi])


static func _fai_di(passi: Array) -> Array:
	var out := []
	for p: Dictionary in passi:
		if p.has("ramo"):
			for r: Dictionary in p["ramo"]:
				out.append_array(_fai_di(r.get("passi", [])))
		elif p.get("fai") is String:
			out.append(p["fai"])
	return out


# ---------------------------------------------------------------- 2. la giornata sul server

func _giornata(da: String, a: String) -> void:
	var S: Node = root.get_node("Sim")
	S.usa_thread = false
	S.avvia(3, {"ora": da})
	S.attiva = false
	var M: SimMotore = S.motore
	var fine := _minuti(a)
	var pasti := {}            # id → [inizio, ultimo stato, livelli visti (dizionario)]
	var pasti_finiti := 0
	var pasti_completi := 0    # visti dall'inizio alla fine
	var visti_mansioni := {}   # "mansione/«fai»" → volte con l'oggetto giusto
	var gruppo_di := {}        # «fai» → il gruppo di oggetti_in_mano.json dove sta la sua regola
	for g: String in SimOggetti.dati()["passi"]:
		for fai: String in SimOggetti.dati()["passi"][g]:
			gruppo_di[fai] = g
	var seduti_controllati := 0
	var portati := 0
	var in_coda := 0
	var riportati := 0
	while S.minuto() < fine:
		S.avanza_subito(PASSO)
		var per_id := {}
		for p in S.persone:
			per_id[p["id"]] = p
		for ag: SimPersona in M.agenti:
			var p: Dictionary = per_id.get(ag.idn, {})
			if p.is_empty() or not p["visibile"]:
				pasti.erase(ag.idn)
				continue
			var ogg: String = p["oggetto"]
			var st: int = p["oggetto_stato"]
			var pasto: SimComportamenti.Pasto = null
			var passo: SimComportamenti.EseguiPasso = null
			var figlio: SimCompito = null
			var b := ag.top()
			if b != null:
				for i in range(b.chiamate.size() - 1, -1, -1):
					var c := b.chiamate[i]
					if c is SimComportamenti.Pasto or c is SimComportamenti.EseguiPasso:
						pasto = c as SimComportamenti.Pasto
						passo = c as SimComportamenti.EseguiPasso
						figlio = b.chiamate[i + 1] if i + 1 < b.chiamate.size() else null
						break
					if c is SimComportamenti.Percorri or c is SimComportamenti.Soste:
						break
			# --- la mensa
			var tipo := "colazione" if String(M.fascia.get("pasto", "")) == "colazione" else "pranzo"
			if pasto != null:
				tipo = "colazione" if String(pasto.F.get("pasto", "")) == "colazione" else "pranzo"
				match pasto.pc:
					1, 2:
						ok(ogg == "", "in fila (o verso la mensa) con «%s» in mano" % ogg)
						in_coda += 1
					4:
						ok(ogg == "prende_vassoio", "chi prende il piatto dal banco ha «%s»" % ogg)
					5:
						ok(ogg == "vassoio_" + tipo and st == 0, "chi va al tavolo ha «%s» (stato %d), non il vassoio pieno" % [ogg, st])
						portati += 1
					7:
						if figlio is SimComportamenti.Aspetta:
							ok(ogg == "mangia_" + tipo, "chi mangia seduto ha «%s»" % ogg)
							# la posa che si vede (la simulazione a volte dà un'andatura a chi è seduto: si mangia seduti lo stesso)
							var posa := String(SimOggetti.allestimento(ogg).get("posa_cammina" if int(p["andatura"]) > 0 else "posa", p["posa"]))
							ok(posa == "mangia_seduto", "chi mangia si vede in posa «%s»" % posa)
							seduti_controllati += 1
							var v: Array = pasti.get(ag.idn, [])
							if v.is_empty():
								v = [st, st, {}]
								pasti[ag.idn] = v
							ok(st >= int(v[1]), "il cibo nel piatto torna indietro (%d dopo %d)" % [st, v[1]])
							v[1] = st
							v[2][st * 4 / 256] = true
					8:
						ok(ogg == "vassoio_" + tipo and st == 255, "chi riporta il vassoio ha «%s» (stato %d), non il vassoio vuoto" % [ogg, st])
						riportati += 1
					9:
						ok(ogg == "vassoio_%s_al_carrello" % tipo, "chi posa il vassoio sul carrello ha «%s»" % ogg)
					_:
						if pasto.pc >= 10:
							ok(not ogg in VASSOI, "uscito dalla mensa con «%s»" % ogg)
				if pasto.pc == 8 or pasto.pc == 9:
					var v: Array = pasti.get(ag.idn, [])
					if not v.is_empty():
						pasti_finiti += 1
						ok(int(v[1]) >= 192, "il piatto non è vuoto alla fine del pasto (stato %d)" % v[1])
						if int(v[0]) < 64:
							pasti_completi += 1
							ok((v[2] as Dictionary).size() >= 3, "durante il pasto si sono visti solo %d livelli di cibo" % (v[2] as Dictionary).size())
						pasti.erase(ag.idn)
			else:
				pasti.erase(ag.idn)
				ok(not ogg in VASSOI, "«%s» fuori dal pasto (%s, %s)" % [ogg, ag.ruolo, ag.desc])
			# --- le mansioni (e il tempo libero): chi fa un passo ha l'oggetto della tabella
			if passo != null:
				var fai: Variant = passo.p.get("fai")
				var r := SimOggetti.regola(fai) if fai is String else {}
				if not r.is_empty():
					var fa := passo.pc >= 13
					var voluto := ""
					if fa or r.has("va"):
						voluto = String(r["fa"] if fa else r["va"]).replace("{pasto}", tipo)
						if ok(ogg == voluto, "«%s» (%s): ha «%s» invece di «%s»" % [fai, "lo fa" if fa else "ci va", ogg, voluto]) and fa and voluto != "":
							var k := "%s/«%s»" % [gruppo_di.get(fai, "?"), fai]
							visti_mansioni[k] = int(visti_mansioni.get(k, 0)) + 1
	# i pasti controllati
	print("   alle %s: %d controlli di chi mangia seduto, %d di chi porta il vassoio, %d di chi lo riporta, %d in fila" % [S.ora(), seduti_controllati, portati, riportati, in_coda])
	print("   %d pasti finiti, %d visti per intero dal piatto pieno al piatto vuoto" % [pasti_finiti, pasti_completi])
	ok(seduti_controllati > 100 and portati > 10 and riportati > 10 and in_coda > 10, "la mensa si è vista troppo poco")
	ok(pasti_completi >= 10, "troppo pochi pasti visti per intero (%d)" % pasti_completi)
	var chiavi := visti_mansioni.keys()
	chiavi.sort()
	print("   passi con il loro oggetto (%d):" % chiavi.size())
	for k in chiavi:
		print("     %s ×%d" % [k, visti_mansioni[k]])
	var lavori := {}
	for k: String in chiavi:
		lavori[k.get_slice("/", 0)] = true
	ok(chiavi.size() >= (8 if da == "11:50" else 20), "troppo pochi passi visti con il loro oggetto (%d)" % chiavi.size())
	if da != "11:50":
		for m in ["cuoco", "lavapiatti", "scaricatore", "pulizie", "bibliotecario", "spesino", "officina"]:
			ok(lavori.has(m), "nessun passo della mansione %s visto con il suo oggetto" % m)


static func _minuti(ora: String) -> float:
	return float(ora.get_slice(":", 0)) * 60.0 + float(ora.get_slice(":", 1))


# ---------------------------------------------------------------- 3. la vista

func _vista() -> void:
	var S: Node = root.get_node("Sim")
	S.usa_thread = false
	S.avvia(3, {"ora": "12:20"})
	S.attiva = false
	var mondo := Node3D.new()
	mondo.name = "Mondo3D"
	root.add_child(mondo)
	mondo.add_child((load("res://scene/arredi.tscn") as PackedScene).instantiate())
	var pop: Node3D = (load("res://scene/popolazione.tscn") as PackedScene).instantiate()
	mondo.add_child(pop)
	await process_frame
	var controlli := 0
	var seduti := 0
	var con_pezzi := 0
	var scorte_viste := {}
	var stabili := {}          # id → [oggetto, da quanti controlli è quello]
	for giro in 240:           # 120 s di simulazione, un controllo ogni mezzo secondo
		S.avanza_subito(PASSO)
		await process_frame
		pop.salta()
		var sc: Dictionary = S.scorte_viste()
		var vs: Node = pop.scorte
		ok(vs.quanti("banco") == clampi(int(sc["banco"]), 0, 5), "sul banco si vedono %d vassoi, la scorta è %d" % [vs.quanti("banco"), sc["banco"]])
		ok(vs.quanti("piattiPuliti") == mini(int(sc["piattiPuliti"]), 48), "si vedono %d piatti puliti, la scorta è %d" % [vs.quanti("piattiPuliti"), sc["piattiPuliti"]])
		ok(vs.quanti("carrello") == mini(int(sc["carrello"]), 56), "sul portavassoi si vedono %d vassoi, la scorta è %d" % [vs.quanti("carrello"), sc["carrello"]])
		ok(vs.quanti("sporchi") == mini(ceili(int(sc["sporchi"]) / 4.0), 6), "si vedono %d pile di vassoi sporchi per %d vassoi" % [vs.quanti("sporchi"), sc["sporchi"]])
		for k in sc:
			scorte_viste["%s=%d" % [k, sc[k]]] = true
		for p in S.persone:
			var id: int = p["id"]
			var c: Node3D = pop.get_node_or_null(NodePath(String(p.get("codice", str(id)))))
			if c == null or not p["visibile"]:
				continue
			var ogg: String = p["oggetto"]
			var s: Array = stabili.get(id, ["", 0])
			s = [ogg, int(s[1]) + 1] if s[0] == ogg else [ogg, 0]
			stabili[id] = s
			var pezzi: Array = pop.in_mano.pezzi_di(id)
			var posa_vista := String(c.get("animazione"))
			if ogg == "" or posa_vista in ["a_terra", "cade", "portato", "sdraiato", "dorme", "sali_scala_a_pioli", "perquisito"]:
				ok(pezzi.is_empty(), "%s non ha niente ma ha %d pezzi addosso" % [p["codice"], pezzi.size()])
				continue
			controlli += 1
			ok(pop.in_mano.allestimento_di(id) == ogg, "%s ha «%s» e si vede «%s»" % [p["codice"], ogg, pop.in_mano.allestimento_di(id)])
			var def := SimOggetti.allestimento(ogg)
			var con_nodo := false
			for pz: Dictionary in def.get("pezzi", []):
				if String(pz.get("nodo", "")) != "" or pz.has("livelli"):
					con_nodo = true
			if con_nodo:
				ok(not pezzi.is_empty(), "%s ha «%s» ma non ha pezzi" % [p["codice"], ogg])
			if not pezzi.is_empty():
				con_pezzi += 1
			var strato := int(c.get_meta("strato", 0))
			for n: Node3D in pezzi:
				ok(n.is_inside_tree() and n.visible, "un pezzo di «%s» non è nell'albero o è nascosto" % ogg)
				ok(n.find_children("*", "CollisionObject3D", true, false).is_empty() and not n is CollisionObject3D, "un pezzo di «%s» ha un corpo fisico" % ogg)
				for g in ([n] if n is GeometryInstance3D else []) + n.find_children("*", "GeometryInstance3D", true, false):
					ok((g as GeometryInstance3D).layers == strato, "un pezzo di «%s» è sullo strato %d, il corpo sul %d" % [ogg, (g as GeometryInstance3D).layers, strato])
					ok((g as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "un pezzo di «%s» fa ombra" % ogg)
			# chi mangia seduto da almeno un secondo: il vassoio sul tavolo, davanti a lui
			if ogg.begins_with("mangia_") and not ogg.ends_with("_in_piedi") and int(s[1]) >= 2 and not pezzi.is_empty():
				var v: Node3D = pezzi[0]
				var pav: float = root.get_node("Mondo").a_mondo(p["piano"], 0.0, 0.0, 0.0).y
				var d := Vector2(v.global_position.x - c.global_position.x, v.global_position.z - c.global_position.z)
				var avanti := -c.global_transform.basis.z
				var su := v.global_position.y - pav
				ok(su > 0.55 and su < 0.75, "%s mangia con il vassoio a %.2f m da terra, non sul tavolo" % [p["codice"], su])
				# (qui il tempo della simulazione corre molto più di quello vero: il gesto di quando ha preso il piatto, un
				# secondo vero, può durare ancora; finito quello, si torna alla posa sotto)
				var sotto := String(c.get("_ritorno")) if posa_vista in Personaggio.AZIONI else posa_vista
				ok(sotto == "mangia_seduto", "%s mangia in posa «%s»" % [p["codice"], sotto])
				ok(d.length() > 0.25 and d.length() < 0.75 and d.dot(Vector2(avanti.x, avanti.z)) > 0.2, "%s mangia con il vassoio a %.2f m, non davanti a lui" % [p["codice"], d.length()])
				seduti += 1
	print("   %d controlli di persone con qualcosa (%d con dei pezzi), %d vassoi sul tavolo controllati" % [controlli, con_pezzi, seduti])
	print("   scorte viste: %s" % ", ".join(scorte_viste.keys()))
	ok(controlli > 500 and seduti > 100, "a pranzo si è visto troppo poco")
	mondo.queue_free()
	await process_frame


# ---------------------------------------------------------------- 4. sul corpo

## La forma di un corpo per il punto 4, misurata sui vertici del modello a riposo: la testa (sopra il mento) nel
## riferimento dell'osso Head, il busto (fra il bacino e un poco sotto le spalle, dove a riposo non ci sono le braccia)
## in quello dell'osso Spine, a FASCE_BUSTO fasce orizzontali ognuna con la sua ellisse (la pancia sporge più del
## petto); centri e raggi in quei riferimenti (misure dello scheletro). Le ossa si leggono da BoneAttachment3D: la
## posa letta dallo scheletro fuori dal suo aggiornamento non ha le mani messe da Mani.
const FASCE_BUSTO := 4

class Forma:
	var testa: BoneAttachment3D
	var spina: BoneAttachment3D
	var mani: Array[BoneAttachment3D] = []
	var centro_testa := Vector3.ZERO
	var raggi_testa := Vector3.ONE
	var busto_da := 0.0                 # la quota (y nel riferimento della spina) dove comincia il busto
	var fascia := 1.0                   # quanto è alta una fascia
	var centri_busto: Array[Vector2] = []   # per fascia: il centro (x, z) dell'ellisse
	var raggi_busto: Array[Vector2] = []    # per fascia: i raggi (x, z)


var _punti_di := {}       # "modello|nodo" → i punti della superficie del pezzo, nel suo riferimento


func _forma(p: Personaggio) -> Forma:
	var f := Forma.new()
	var sk := p.scheletro()
	var ossa: Array[BoneAttachment3D] = []
	for nome in ["Head", "Spine", "RightHand", "LeftHand"]:
		var a := BoneAttachment3D.new()
		a.bone_name = nome
		sk.add_child(a)
		ossa.append(a)
	f.testa = ossa[0]
	f.spina = ossa[1]
	f.mani = [ossa[2], ossa[3]]
	var inv := p.global_transform.affine_inverse()
	var sk_xf := inv * sk.global_transform
	var a_testa := (sk_xf * sk.get_bone_global_rest(sk.find_bone("Head"))).affine_inverse()
	var a_spina := (sk_xf * sk.get_bone_global_rest(sk.find_bone("Spine"))).affine_inverse()
	var mento := p.misura(Personaggio.MENTO)
	var bacino := (sk_xf * sk.get_bone_global_rest(sk.find_bone("Hips"))).origin.y
	var sotto_spalle := p.misura(Personaggio.SPALLE) - 0.07
	var largo := 0.22 * Personaggio.SCALA_PERSONE
	var t := [Vector3(INF, INF, INF), -Vector3(INF, INF, INF)]
	var busto := PackedVector3Array()
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		var xf := inv * mi.global_transform
		for s in mi.mesh.get_surface_count():
			for q: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var w := xf * q
				if w.y > mento:
					var h := a_testa * w
					t = [(t[0] as Vector3).min(h), (t[1] as Vector3).max(h)]
				elif w.y > bacino and w.y < sotto_spalle and absf(w.x) < largo:
					busto.append(a_spina * w)
	f.centro_testa = (t[0] + t[1]) / 2.0
	f.raggi_testa = (t[1] - t[0]) / 2.0 * TESTA_STRETTA
	var basso := INF
	var alto := -INF
	for c in busto:
		basso = minf(basso, c.y)
		alto = maxf(alto, c.y)
	f.busto_da = basso
	f.fascia = (alto - basso) / FASCE_BUSTO
	var tolleranza := TOLLERANZA_BUSTO / Personaggio.SCALA_PERSONE
	for i in FASCE_BUSTO:
		var lo := Vector2(INF, INF)
		var hi := -lo
		for c in busto:
			if clampi(floori((c.y - basso) / f.fascia), 0, FASCE_BUSTO - 1) == i:
				lo = lo.min(Vector2(c.x, c.z))
				hi = hi.max(Vector2(c.x, c.z))
		f.centri_busto.append((lo + hi) / 2.0)
		f.raggi_busto.append((hi - lo) / 2.0 - Vector2(tolleranza, tolleranza))
	return f


## I punti della superficie del pezzo `n` (vertici, lati e facce ogni 3 cm del mondo), nel riferimento di `n`.
func _punti(n: Node3D, chiave: String) -> PackedVector3Array:
	if _punti_di.has(chiave):
		return _punti_di[chiave]
	var out := PackedVector3Array()
	var visti := {}
	var inv := n.global_transform.affine_inverse()
	var passo := 0.03 / VistaInMano.K
	var mesh: Array = ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false)
	for mi: MeshInstance3D in mesh:
		var xf := inv * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			for i in range(0, idx.size() - 2, 3):
				var p0 := xf * v[idx[i]]
				var p1 := xf * v[idx[i + 1]]
				var p2 := xf * v[idx[i + 2]]
				var m := maxi(1, ceili(maxf(p0.distance_to(p1), maxf(p1.distance_to(p2), p2.distance_to(p0))) / passo))
				for u in m + 1:
					for w in m + 1 - u:
						var q := p0 + (p1 - p0) * (float(u) / m) + (p2 - p0) * (float(w) / m)
						var k := Vector3i((q / (passo * 0.5)).round())
						if not visti.has(k):
							visti[k] = true
							out.append(q)
	_punti_di[chiave] = out
	return out


func _sul_corpo(dettagli: bool) -> void:
	var pop := Node3D.new()           # VistaInMano vuole un nodo nell'albero (per gli autoload)
	pop.name = "ProvaSulCorpo"
	root.add_child(pop)
	var vista := VistaInMano.new(pop)
	var corpi: Array[Personaggio] = []
	for i in Personaggio.ASPETTI.size():
		var p := Personaggio.new()
		p.aspetto = Personaggio.ASPETTI[i]
		p.position = Vector3(float(i % 8) * 3.0, 0.0, float(i / 8) * 3.0)
		pop.add_child(p)
		corpi.append(p)
	await process_frame
	var forme: Array[Forma] = []
	for p in corpi:
		forme.append(_forma(p))
	var palmo := Personaggio.PRESA.length() * Personaggio.SCALA_PERSONE
	var D := SimOggetti.dati()
	var casi := 0
	for ogg: String in D["allestimenti"]:
		var def: Dictionary = D["allestimenti"][ogg]
		if def.get("giocatori", false):
			continue
		var pose := {}
		for pz: Dictionary in def.get("pezzi", []):
			var dove := String(pz.get("dove", "corpo"))
			if not pz.has("su") and POSE_PORTA.has(dove):
				for ps: Array in POSE_PORTA[dove]:
					pose[vista.posa(ogg, ps[0], ps[1])] = int(ps[1]) > 0
		if pose.is_empty():
			continue
		# i casi peggiori: [quanto, aspetto, posa]
		var testa := [INF, "", ""]
		var busto := [INF, "", ""]
		var mano := [-INF, "", ""]
		for posa: String in pose:
			for i in corpi.size():
				corpi[i].imposta_animazione(posa)
				vista.aggiorna(i, corpi[i], ogg, 128, "pt", posa, pose[posa], 0.0)
			await create_timer(0.4).timeout
			for campione in 2:
				for i in corpi.size():
					casi += 1
					var p := corpi[i]
					var f := forme[i]
					var inv := p.global_transform.affine_inverse()
					var a_testa := (inv * f.testa.global_transform).affine_inverse()
					var a_spina := (inv * f.spina.global_transform).affine_inverse()
					var v: Variant = vista._voci.get(i)
					if v == null:
						continue
					for j in (v.nodi as Array).size():
						var pz: Dictionary = def["pezzi"][j]
						var n: Node3D = v.nodi[j]
						if n == null or pz.has("su") or not POSE_PORTA.has(String(pz.get("dove", "corpo"))):
							continue
						var xf := inv * n.global_transform
						var in_testa := a_testa * xf
						var in_busto := a_spina * xf
						var rt := INF
						var rb := INF
						for q in _punti(n, String(v.chiavi[j])):
							rt = minf(rt, ((in_testa * q - f.centro_testa) / f.raggi_testa).length())
							var c := in_busto * q
							var fa := floori((c.y - f.busto_da) / f.fascia)
							if fa >= 0 and fa < FASCE_BUSTO:
								rb = minf(rb, ((Vector2(c.x, c.z) - f.centri_busto[fa]) / f.raggi_busto[fa]).length())
						if rt < testa[0]:
							testa = [rt, p.aspetto, posa]
						if rb < busto[0]:
							busto = [rb, p.aspetto, posa]
					var prese: Array = (p.get("_mani") as Object).get("prese")
					for k in 2:
						if prese[k] != null:
							var polso := inv * f.mani[k].global_position
							var manca := polso.distance_to(prese[k]) - palmo
							if manca > mano[0]:
								mano = [manca, p.aspetto, posa]
				await create_timer(0.15).timeout
			for i in corpi.size():
				vista.togli(i, corpi[i])
		if dettagli:
			print("   %-30s testa %s  busto %s  mani %s" % [ogg,
				"-" if testa[0] == INF else "%.2f (%s, %s)" % testa,
				"-" if busto[0] == INF else "%.2f (%s, %s)" % busto,
				"-" if mano[0] == -INF else "%+.3f m (%s, %s)" % mano])
		ok(testa[0] >= 1.0, "«%s» entra nella testa di %s (%s): %.2f del raggio" % [ogg, testa[1], testa[2], testa[0]])
		ok(busto[0] >= 1.0, "«%s» entra nel busto di %s (%s): %.2f del raggio" % [ogg, busto[1], busto[2], busto[0]])
		ok(mano[0] <= TOLLERANZA_MANO, "«%s»: a una mano di %s (%s) mancano %.3f m per arrivare alla presa" % [ogg, mano[1], mano[2], mano[0]])
	print("   %d casi (allestimento, posa, aspetto, momento) controllati su %d aspetti" % [casi, corpi.size()])
	vista = null
	pop.queue_free()
	await process_frame


# ---------------------------------------------------------------- 5. in mano ai giocatori

## Le pose dei giocatori in cui si tiene un oggetto (le sedute le prova test/scena: il vassoio va sul tavolo), e se
## in quella posa ci si muove (per i pezzi che oscillano).
const POSE_GIOCATORI := {"fermo": false, "cammina": true, "corri": true, "accovacciato": false, "accovacciato_cammina": true}
const COLORI := ["Rosso", "Giallo", "Azzurro", "Verde"]
const ABITI := ["Propri", "Lavorante", "Cuoco", "Agente", "Medico"]


func _ai_giocatori(dettagli: bool) -> void:
	var pop := Node3D.new()
	pop.name = "ProvaGiocatori"
	root.add_child(pop)
	var vista := VistaInMano.new(pop)
	var corpi: Array[Personaggio] = []
	for c in COLORI:
		for a in ABITI:
			var p := Personaggio.new()
			p.aspetto = "M1_%s_%s" % [c, a]
			p.position = Vector3(float(corpi.size() % 5) * 3.0, 0.0, 40.0 + float(corpi.size() / 5) * 3.0)
			pop.add_child(p)
			corpi.append(p)
	await process_frame
	var forme: Array[Forma] = []
	for p in corpi:
		forme.append(_forma(p))
	var palmo := Personaggio.PRESA.length() * Personaggio.SCALA_PERSONE
	var catalogo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/oggetti.json"))["tipi"]
	var D := SimOggetti.dati()
	# per ogni tipo: i casi peggiori [quanto, aspetto, posa]
	var peggio := {}
	var casi := 0
	var pose: Array = POSE_GIOCATORI.keys() + ["strofina"]
	for posa: String in pose:
		for p in corpi:
			p.imposta_animazione(posa)
		await create_timer(0.4).timeout
		var prima_con_prese := false
		for t: String in catalogo:
			var td: Dictionary = catalogo[t]
			var im: Dictionary = td.get("in_mano", {})
			if im.is_empty() or (posa == "strofina" and not im.has("strofina")):
				continue
			var chiave := "accovacciato" if posa.begins_with("accovacciato") else ("strofina" if posa == "strofina" else "")
			var ogg := String(im.get(chiave, im.get("", "")))
			var def: Dictionary = D["allestimenti"].get(ogg, {})
			if def.is_empty():
				continue
			var stato := int(td.get("in_mano_stato", 0))
			var con_prese := false
			for pz: Dictionary in def.get("pezzi", []):
				con_prese = con_prese or pz.has("mani") or String(pz.get("dove", "")) == "braccia"
			for i in corpi.size():
				vista.aggiorna(i, corpi[i], ogg, stato, "pt", posa, bool(POSE_GIOCATORI.get(posa, true)), 0.0)
			# (dopo un allestimento con le prese le braccia ci mettono Mani.SFUMATURA a tornare dove le mette la posa)
			if con_prese or prima_con_prese:
				await create_timer(0.35).timeout
			else:
				await process_frame
			prima_con_prese = con_prese
			if not peggio.has(t):
				peggio[t] = {"testa": [INF, "", ""], "busto": [INF, "", ""], "mano": [-INF, "", ""]}
			var w: Dictionary = peggio[t]
			for campione in 2:
				for i in corpi.size():
					casi += 1
					var p := corpi[i]
					var f := forme[i]
					var inv := p.global_transform.affine_inverse()
					var a_testa := (inv * f.testa.global_transform).affine_inverse()
					var a_spina := (inv * f.spina.global_transform).affine_inverse()
					var v: Variant = vista._voci.get(i)
					if v == null:
						continue
					for j in (v.nodi as Array).size():
						var pz: Dictionary = def["pezzi"][j]
						var n: Node3D = v.nodi[j]
						if n == null or String(pz.get("dove", "")) == "appoggio":
							continue
						var xf := inv * n.global_transform
						var in_testa := a_testa * xf
						var in_busto := a_spina * xf
						for q in _punti(n, String(v.chiavi[j])):
							var rt := ((in_testa * q - f.centro_testa) / f.raggi_testa).length()
							if rt < w["testa"][0]:
								w["testa"] = [rt, p.aspetto, posa]
							var c := in_busto * q
							var fa := floori((c.y - f.busto_da) / f.fascia)
							if fa >= 0 and fa < FASCE_BUSTO:
								var rb := ((Vector2(c.x, c.z) - f.centri_busto[fa]) / f.raggi_busto[fa]).length()
								if rb < w["busto"][0]:
									w["busto"] = [rb, p.aspetto, posa]
					var prese: Array = (p.get("_mani") as Object).get("prese")
					for k in 2:
						if prese[k] != null:
							var polso := inv * f.mani[k].global_position
							var manca := polso.distance_to(prese[k]) - palmo
							if manca > w["mano"][0]:
								w["mano"] = [manca, p.aspetto, posa]
				if bool(POSE_GIOCATORI.get(posa, true)):
					await create_timer(0.13).timeout
				else:
					break
			for i in corpi.size():
				vista.togli(i, corpi[i])
	for t: String in peggio:
		var w: Dictionary = peggio[t]
		if dettagli:
			print("   %-18s testa %s  busto %s  mani %s" % [t,
				"-" if w["testa"][0] == INF else "%.2f (%s, %s)" % w["testa"],
				"-" if w["busto"][0] == INF else "%.2f (%s, %s)" % w["busto"],
				"-" if w["mano"][0] == -INF else "%+.3f m (%s, %s)" % w["mano"]])
		ok(w["testa"][0] >= 1.0, "in mano a un giocatore, «%s» entra nella testa di %s (%s): %.2f del raggio" % [t, w["testa"][1], w["testa"][2], w["testa"][0]])
		ok(w["busto"][0] >= 1.0, "in mano a un giocatore, «%s» entra nel busto di %s (%s): %.2f del raggio" % [t, w["busto"][1], w["busto"][2], w["busto"][0]])
		ok(w["mano"][0] <= TOLLERANZA_MANO, "in mano a un giocatore, «%s»: a una mano di %s (%s) mancano %.3f m per arrivare alla presa" % [t, w["mano"][1], w["mano"][2], w["mano"][0]])
	print("   %d casi (tipo, posa, aspetto, momento) controllati su %d aspetti dei giocatori" % [casi, corpi.size()])
	vista = null
	pop.queue_free()
	await process_frame
