extends Node
## Prova degli arredi che cambiano con l'ora (src/arredi/tempo.gd) e dei decori fusi (src/arredi/decori.gd), senza
## schermo:   strumenti/prova.sh res://test/arredi/prova_tempo.tscn
## Edificio, arredi e popolazione veri, la simulazione (seme 3) fatta correre a mano.
##  1. decori: gli arredi «decoro» non hanno più mesh loro (tranne lancette e scritte della lavagna), le mesh fuse sono
##     poche, sullo strato del loro piano, senza ombre, e hanno tutti i triangoli dei decori;
##  2. orologi: a ogni ora provata la lancetta dei minuti e quella delle ore di ogni orologio puntano dove devono (visto
##     da davanti, in senso orario da mezzogiorno), e le lancette seguono Sim.minuto() solo quando cambia il minuto;
##  3. lavagna del menù: la regola (menu_per) e, a pranzo, la scritta «PRANZO» sola sulla lavagna;
##  4. pavimento bagnato: un cartello dove si passa il mocio, accanto al muro, uno solo per tratto, nello stato di rete,
##     disegnato sul suo piano; sparisce quando asciuga; un addetto delle pulizie della simulazione che passa il mocio
##     ne fa comparire uno vicino a sé;
##  5. vassoi sporchi: dalle 11:50 alle 14:30 il portavassoi della mensa si riempie durante il pranzo e si svuota dopo,
##     le pile accanto al lavaggio crescono e calano, e VistaScorte mostra quello che dicono le scorte.
## Esce con 0 se va tutto bene.

const Decori := preload("res://src/arredi/decori.gd")
const Tempo := preload("res://src/arredi/tempo.gd")
const Visibilita := preload("res://src/edificio/visibilita.gd")

var falliti := 0
var controlli := 0
var _arredi: Node3D
var _pop: Node3D
var _tempo: Node


func ok(cond: bool, cosa: String) -> bool:
	controlli += 1
	if not cond:
		falliti += 1
		print("  FALLITO: " + cosa)
	return cond


func _ready() -> void:
	Sim.usa_thread = false
	Sim.avvia(3, {"ora": "09:10"})
	Sim.attiva = false
	var mondo := Node3D.new()
	mondo.name = "Mondo3D"
	add_child(mondo)
	mondo.add_child(load("res://scene/edificio.tscn").instantiate())
	_arredi = load("res://scene/arredi.tscn").instantiate()
	mondo.add_child(_arredi)
	_pop = load("res://scene/popolazione.tscn").instantiate()
	mondo.add_child(_pop)
	for k in 3:
		await get_tree().physics_frame
	_tempo = get_tree().get_first_node_in_group("tempo_arredi")
	if not ok(_tempo != null, "c'è la regia del tempo degli arredi"):
		get_tree().quit(1)
		return
	var orologio := _tempo.get_node_or_null("Timer") as Timer
	if orologio:
		orologio.stop()            # qui gli aggiornamenti li chiama la prova
	print("— decori fusi")
	_decori()
	print("— orologi")
	_orologi()
	print("— lavagna del menù")
	_regola_menu()
	print("— pavimento bagnato")
	await _bagnato()
	await _pulizie()
	print("— vassoi sporchi e lavagna durante il pranzo")
	await _vassoi()
	print("\nprova_tempo: %s (%d controlli, %d falliti)" % ["tutto a posto" if falliti == 0 else "CI SONO PROBLEMI", controlli, falliti])
	get_tree().quit(0 if falliti == 0 else 1)


# ------------------------------------------------------------------------------------------------ 1. decori

func _decori() -> void:
	var st: Dictionary = _arredi.statistiche.get("decori", {})
	print("  %s" % st)
	var con_mesh := []
	var tri_attesi := 0
	var decori: Array = _arredi.con_etichetta(Decori.ETICHETTA)
	for a: Node3D in decori:
		for mi: MeshInstance3D in a.find_children("*", "MeshInstance3D", true, false):
			var tenuto := String(mi.name).begins_with("Q2_Lancetta") or String(mi.name).begins_with("Q3_Menu")
			if mi.mesh != null and not tenuto:
				con_mesh.append("%s/%s" % [a.name, mi.name])
	ok(decori.size() >= 300, "almeno 300 decori (%d)" % decori.size())
	ok(con_mesh.is_empty(), "i decori non hanno più mesh loro %s" % [con_mesh.slice(0, 5)])
	ok(int(st.get("arredi", 0)) >= decori.size() - 2, "fusi quasi tutti i decori (%d di %d)" % [st.get("arredi", 0), decori.size()])
	ok(int(st.get("mesh", 99)) <= 30 and int(st.get("mesh", 0)) > 0, "poche mesh fuse (%d)" % st.get("mesh", 0))
	var strati_ok := true
	var ombre_ok := true
	var tri := 0
	for p in Mondo.PIANI:
		var pn := _arredi.get_node_or_null("Piano_" + p)
		if pn == null or not pn.has_node("Decori"):
			continue
		for mi: MeshInstance3D in pn.get_node("Decori").get_children():
			if Visibilita.CONTENUTO.has(p) and mi.layers != Visibilita.CONTENUTO[p]:
				strati_ok = false
			if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				ombre_ok = false
			for i in mi.mesh.get_surface_count():
				tri += mi.mesh.surface_get_array_index_len(i) / 3
	var materiali := {}
	for p in Mondo.PIANI:
		var pn := _arredi.get_node_or_null("Piano_" + p)
		if pn == null or not pn.has_node("Decori"):
			continue
		for mi: MeshInstance3D in pn.get_node("Decori").get_children():
			for i in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(i)
				var k := "%s (%s)" % [m.resource_name if m else "nessuno", m.get_class() if m else ""]
				materiali[k] = int(materiali.get(k, 0)) + 1
	print("  superfici per materiale: %s" % materiali)
	var colori := 0
	var lampade := 0
	var pieni := 0
	for k: String in materiali:
		if k.begins_with("Cartone_colori"):
			colori += int(materiali[k])
		elif k.begins_with("Luce_M_luce_gialla_inversa"):
			lampade += int(materiali[k])
		else:
			pieni += int(materiali[k])
	ok(colori > 0 and pieni == 0, "i colori pieni sono tutti nelle superfici col colore nei vertici (%d superfici a parte)" % pieni)
	ok(lampade > 0, "le lampade d'emergenza hanno il materiale dell'edificio che il buio accende (%d superfici)" % lampade)
	ok(strati_ok, "le mesh fuse stanno sullo strato di resa del loro piano")
	ok(ombre_ok, "le mesh fuse non fanno ombre")
	ok(tri == int(st.get("triangoli", -1)) and tri > 100000, "le mesh fuse hanno i triangoli dei decori (%d)" % tri)
	print("  fusione in %.0f ms" % float(st.get("ms", 0.0)))


# ------------------------------------------------------------------------------------------------ 2. orologi

func _orologi() -> void:
	var n := 0
	for p in Mondo.PIANI:
		n += _tempo.lancette_di(p, "minuti").size()
	ok(n == _arredi.con_etichetta("orologio").size() and n >= 10, "una lancetta dei minuti per orologio (%d)" % n)
	for ora in ["00:00", "03:00", "09:15", "12:30", "17:45", "23:59"]:
		var m := int(ora.get_slice(":", 0)) * 60 + int(ora.get_slice(":", 1))
		_tempo.call("_aggiorna_orologi", m)
		var sbagliate := []
		for p in Mondo.PIANI:
			for tipo in ["ore", "minuti"]:
				var gradi := (float(m % 720) / 2.0) if tipo == "ore" else float(m % 60) * 6.0
				for xf: Transform3D in _tempo.lancette_di(p, tipo):
					var davanti := (xf.basis * Vector3.BACK).normalized()        # il quadrante guarda +Z nel glb
					var punta := (xf.basis * Vector3.UP).normalized()            # la lancetta a riposo punta in su
					var destra := (-davanti).cross(Vector3.UP).normalized()      # la destra di chi guarda l'orologio
					var attesa := Vector3.UP * cos(deg_to_rad(gradi)) + destra * sin(deg_to_rad(gradi))
					if punta.dot(attesa) < 0.995:
						sbagliate.append("%s %s %s" % [p, tipo, xf.origin.snappedf(0.01)])
		ok(sbagliate.is_empty(), "alle %s le lancette puntano giuste %s" % [ora, sbagliate.slice(0, 4)])
	# segue Sim.minuto(): cambia solo quando cambia il minuto
	_tempo.call("_aggiorna")
	ok(int(_tempo.lancette_mostrate().get("minuto", -1)) == int(Sim.minuto()), "le lancette mostrano il minuto della simulazione (%s, %s)" % [_tempo.lancette_mostrate(), Sim.ora()])
	var prima: Array[Transform3D] = _tempo.lancette_di("pt", "minuti")
	_tempo.call("_aggiorna")
	ok(_tempo.lancette_di("pt", "minuti") == prima, "nello stesso minuto non si rimette niente")
	Sim.avanza_subito(2.5)
	_tempo.call("_aggiorna")
	ok(int(_tempo.lancette_mostrate().get("minuto", -1)) == int(Sim.minuto()) and _tempo.lancette_di("pt", "minuti") != prima,
		"un minuto dopo le lancette si muovono (%s)" % Sim.ora())


# ------------------------------------------------------------------------------------------------ 3. lavagna

func _regola_menu() -> void:
	var casi := [
		[{"pasto": 1, "banco": 0}, "07:40", 1], [{"pasto": 2, "banco": 4}, "12:30", 2], [{"pasto": 3, "banco": 0}, "18:10", 3],
		[{"pasto": 0, "banco": 3}, "13:40", 2], [{"pasto": 0, "banco": 1}, "08:40", 1], [{"pasto": 0, "banco": 2}, "19:45", 3],
		[{"pasto": 0, "banco": 2}, "16:00", 2], [{"pasto": 0, "banco": 1}, "06:00", 3],
		[{"pasto": 0, "banco": 0}, "13:40", 0], [{"pasto": 0, "banco": 0}, "03:00", 0], [{}, "12:00", 0],
	]
	var sbagliati := []
	for c in casi:
		var m := int(String(c[1]).get_slice(":", 0)) * 60 + int(String(c[1]).get_slice(":", 1))
		if Tempo.menu_per(c[0], m) != int(c[2]):
			sbagliati.append("%s %s → %d" % [c[0], c[1], Tempo.menu_per(c[0], m)])
	ok(sbagliati.is_empty(), "la regola della lavagna %s" % [sbagliati])
	ok(_arredi.con_etichetta("lavagna_menu").size() == 1, "una lavagna del menù in mensa")


func _scritta_sola(attesa: String) -> bool:
	var lav: Node3D = _arredi.con_etichetta("lavagna_menu")[0]
	var con := []
	for n in Tempo.MENU:
		var mi := lav.find_child(n, true, false) as MeshInstance3D
		if mi and mi.mesh:
			con.append(n)
	return con == [attesa]


# ------------------------------------------------------------------------------------------------ 4. bagnato

func _bagnato() -> void:
	_tempo.call("metti_bagnato", "pt", 11.8, 22.0, 2.0)
	var c: Array = _tempo.cartelli_mostrati()
	ok(c.size() == 1, "un cartello dove si passa il mocio (%s)" % [c])
	if c.size() == 1:
		var d := Vector2(c[0][1], c[0][2]).distance_to(Vector2(11.8, 22.0))
		ok(d < 1.7, "vicino a dove si è passato il mocio (%.2f m)" % d)
		ok(absf(float(c[0][1]) - 11.8) > 0.4, "spostato verso un muro del corridoio (x %.2f)" % c[0][1])
	var stato: Variant = Rete.leggi_stato(Tempo.CHIAVE_BAGNATO)
	ok(stato is Array and (stato as Array).size() == 1, "nello stato di rete (%s)" % [stato])
	var mmi := _arredi.get_node_or_null("Piano_pt/%s/CartelliBagnato" % Tempo.CONTENITORE) as MultiMeshInstance3D
	ok(mmi != null and mmi.visible and mmi.multimesh.instance_count == 1 and mmi.layers == Visibilita.CONTENUTO["pt"],
		"disegnato al piano terra, sullo strato del piano")
	var xfs: Array[Transform3D] = _tempo.cartelli_di("pt")
	if ok(xfs.size() == 1, "una trasformazione per cartello"):
		ok(absf(xfs[0].origin.y - Mondo.QUOTA["pt"]) < 0.02 and absf(xfs[0].basis.get_scale().y - Mondo.SCALA_ALTEZZE) < 0.001,
			"a terra, alto come il vero per le persone (%.3f)" % xfs[0].origin.y)
	_tempo.call("metti_bagnato", "pt", 11.8, 23.5, 2.0)
	ok(_tempo.cartelli_mostrati().size() == 1, "chi pulisce lì vicino non ne aggiunge un altro")
	_tempo.call("metti_bagnato", "pt", 11.8, 31.0, 30.0)
	ok(_tempo.cartelli_mostrati().size() == 2, "più in là, un secondo cartello")
	_tempo.call("metti_bagnato", "s", 11.8, 20.0, 30.0)
	var nel_sotterraneo := _arredi.get_node_or_null("Piano_s/%s/CartelliBagnato" % Tempo.CONTENITORE) as MultiMeshInstance3D
	ok(nel_sotterraneo != null and nel_sotterraneo.multimesh.instance_count == 1, "e uno nel sotterraneo, al suo piano")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2600:
		await get_tree().process_frame
	_tempo.call("_aggiorna")
	ok(_tempo.cartelli_mostrati().size() == 2, "il primo cartello sparisce quando asciuga (%s)" % [_tempo.cartelli_mostrati()])
	ok((Rete.leggi_stato(Tempo.CHIAVE_BAGNATO, []) as Array).size() == 2, "anche dallo stato di rete")
	_tempo.call("bagnato_qui", Mondo.a_mondo("p1", 42.2, 20.0))
	var sopra := false
	for v in _tempo.cartelli_mostrati():
		sopra = sopra or (v[0] == "p1" and Vector2(v[1], v[2]).distance_to(Vector2(42.2, 20.0)) < 1.7)
	ok(sopra, "dove passa il mocio un giocatore (posizione nel mondo, primo piano)")
	# via tutti, per la parte dopo
	_tempo.set("_bagnati", [])
	_tempo.call("_pubblica")
	ok(_tempo.cartelli_mostrati().is_empty(), "si tolgono tutti")


func _pulizie() -> void:
	var trovato := {}
	for k in 600:                    # fino a 5 minuti di simulazione
		Sim.avanza_subito(0.5)
		for p: Dictionary in Sim.persone:
			if p.get("visibile", false) and String(p.get("oggetto", "")) == "mocio":
				trovato = p
				break
		if not trovato.is_empty():
			break
	if not ok(not trovato.is_empty(), "un addetto delle pulizie passa il mocio fra le %s e le %s" % ["09:10", Sim.ora()]):
		return
	_tempo.call("_aggiorna")
	var vicino := false
	for v in _tempo.cartelli_mostrati():
		vicino = vicino or (v[0] == trovato["piano"] and Vector2(v[1], v[2]).distance_to(Vector2(trovato["x"], trovato["y"])) < Tempo.DISTANZA_CARTELLI + 0.5)
	ok(vicino, "e accanto a lui compare il cartello (%s a %s; cartelli %s)" % [trovato.get("codice", trovato["id"]), [trovato["piano"], snappedf(trovato["x"], 0.1), snappedf(trovato["y"], 0.1)], _tempo.cartelli_mostrati()])
	# a simulazione ferma chi pulisce non mette altri cartelli (resterebbe lì a rinnovarli per sempre)
	_tempo.set("_bagnati", [])
	_tempo.call("_pubblica")
	_tempo.call("_aggiorna")
	ok(_tempo.cartelli_mostrati().is_empty(), "a simulazione ferma non si mettono cartelli")


# ------------------------------------------------------------------------------------------------ 5. vassoi

func _vassoi() -> void:
	Sim.avvia(3, {"ora": "11:50"})
	Sim.attiva = false
	await get_tree().process_frame
	var serie := []                  # [ora, pasto, banco, carrello, sporchi]
	var vista_ok := true
	var max_carrello := 0
	var max_sporchi := 0
	var svuotato_dopo := false
	var menu_pranzo := false
	var menu_dopo := false
	_tempo.call("_aggiorna")
	ok(_tempo.menu_mostrato() == "Q3_MenuChiuso" and _scritta_sola("Q3_MenuChiuso"), "prima del pranzo, a banco vuoto, sulla lavagna c'è solo «CHIUSO» (%s)" % _tempo.menu_mostrato())
	var ultimo_minuto := -1
	while Sim.minuto() < 14 * 60 + 30:
		Sim.avanza_subito(1.0)
		await get_tree().process_frame
		_pop.salta()
		var sc: Dictionary = Sim.scorte_viste()
		var vs: Node = _pop.scorte
		if vs.quanti("carrello") != mini(int(sc["carrello"]), 56) or vs.quanti("sporchi") != mini(ceili(int(sc["sporchi"]) / 4.0), 6):
			vista_ok = false
		max_carrello = maxi(max_carrello, int(sc["carrello"]))
		max_sporchi = maxi(max_sporchi, int(sc["sporchi"]))
		var m := int(Sim.minuto())
		_tempo.call("_aggiorna")
		if int(sc["pasto"]) == 2 and _tempo.menu_mostrato() == "Q3_MenuPranzo" and _scritta_sola("Q3_MenuPranzo"):
			menu_pranzo = true
		if m > 13 * 60 + 40 and int(sc["pasto"]) == 0:
			# i vassoi rimasti sul banco sono quelli del pranzo, e così la lavagna
			var attesa := "Q3_MenuPranzo" if int(sc["banco"]) > 0 else "Q3_MenuChiuso"
			menu_dopo = _tempo.menu_mostrato() == attesa and _scritta_sola(attesa) \
				and (int(sc["banco"]) == 0 or _pop.scorte.gruppo("banco", "pranzo").visible)
		if m >= 14 * 60 + 15 and int(sc["carrello"]) == 0:
			svuotato_dopo = true
		if m / 5 != ultimo_minuto / 5:
			ultimo_minuto = m
			serie.append("%s p%d b%d c%d s%d" % [Sim.ora(), sc["pasto"], sc["banco"], sc["carrello"], sc["sporchi"]])
	print("  " + ", ".join(serie))
	ok(vista_ok, "VistaScorte mostra sempre i vassoi del portavassoi e le pile che dicono le scorte")
	ok(max_carrello >= 3, "durante il pranzo il portavassoi si riempie (al più %d vassoi)" % max_carrello)
	ok(max_sporchi >= 4, "accanto al lavaggio si accumulano i vassoi sporchi (al più %d)" % max_sporchi)
	ok(svuotato_dopo, "dopo il pranzo il portavassoi è vuoto")
	ok(int(Sim.scorte_viste()["sporchi"]) < max_sporchi, "e le pile accanto al lavaggio calano (%d)" % int(Sim.scorte_viste()["sporchi"]))
	ok(menu_pranzo, "a pranzo sulla lavagna c'è solo «PRANZO»")
	ok(menu_dopo, "finito il pranzo, la lavagna dice ancora il pranzo finché ci sono i suoi vassoi sul banco (poi «CHIUSO»)")
