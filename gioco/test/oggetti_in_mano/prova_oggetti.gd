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
##     quanti dicono le scorte; chi non ha niente non ha pezzi.
## Uso (dalla cartella gioco/): godot --headless -s res://test/oggetti_in_mano/prova_oggetti.gd [-- --veloce]
## (--veloce: la giornata solo dalle 11:50 alle 13:30). Esce con 0 se va tutto bene.

const VASSOI := ["prende_vassoio", "vassoio_colazione", "vassoio_pranzo", "mangia_colazione", "mangia_pranzo",
	"vassoio_colazione_al_carrello", "vassoio_pranzo_al_carrello"]
const PASSO := 0.5            # secondi di simulazione fra due controlli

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
	var t0 := Time.get_ticks_msec()
	_dati()
	print("1. dati controllati (%d ms)" % (Time.get_ticks_msec() - t0))
	t0 = Time.get_ticks_msec()
	await _giornata("11:50" if veloce else "06:30", "13:30" if veloce else "21:30")
	print("2. giornata controllata (%d ms)" % (Time.get_ticks_msec() - t0))
	t0 = Time.get_ticks_msec()
	await _vista()
	print("3. vista controllata (%d ms)" % (Time.get_ticks_msec() - t0))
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
	for nome in modelli:
		if modelli[nome]:
			modelli[nome].free()
	print("   %d allestimenti, %d pezzi; %d passi di mansione hanno tutti una regola" % [allest.size(), pezzi, passi])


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
