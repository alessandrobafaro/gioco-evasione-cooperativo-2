extends RefCounted
## Gli interagibili della via 1 (Gioco.interazioni), uguali su tutti i computer: le condizioni leggono solo lo stato
## condiviso (Rete.stato, inventari, oggetti, porte, movimenti, Sim.persone); gli effetti («fai») girano sul server e
## chiamano le funzioni di via1.gd.
##
##   via1:saracinesca          locale contatori: chiudi / riapri l'acqua (tenuto 1,2 s)
##   via1:valvola, via1:quadro  locale del generatore: valvola del gasolio (1,5 s), quadro di scambio (1 s)
##   via1:botola               il chiusino in fondo al corridoio: fai leva con il piede di porco (2 s), leggi la scritta
##   via1:scivolo              bocca dello scivolo al piano terra: buttati (a mani vuote)
##   via1:frigo                frigorifero della sala ristoro (al posto di «cont:ristoro_frigo»)
##   via1:pugno:<P>            alle docce, F: stendi P con un pugno
##   via1:se:<P>               il personaggio steso dalla via: alzati
##   via1:lettino              in infermeria, il ferito: stenditi sul lettino
##   via1:agenti, via1:cuoco, via1:anziano, via1:portineria     parlare
##   via1:colpisci             il tecnico sceso al generatore, con il piede di porco in mano
##   via1:<cartello>           foglio dei guasti, targa del generatore, cartello dei lavoranti, cartello della pausa,
##                             regolamento della sala comune (leggi: il testo a schermo, l'indizio nel taccuino)

const T := preload("res://src/gioco/via1/via1_testi.gd")

var via: Node


func _init(v: Node) -> void:
	via = v


func _ia() -> Node:
	return Gioco.interazioni


func _mano(chi: String) -> String:
	return String(Gioco.inventario(chi).get("mano", ""))


func _libero(chi: String) -> bool:
	return Gioco.movimenti == null or Gioco.movimenti.movimento(chi).is_empty()


func registra() -> void:
	if _ia() == null:
		return
	_cartelli()
	_impianti()
	_botola_e_scivolo()
	_frigo()
	_ferito()
	_persone()


func _cartelli() -> void:
	var cartelli := {
		"lavanderia_foglio_guasti": "FOGLIO_GUASTI", "generatore_targa": "TARGA_GENERATORE",
		"corr_serv_cartello_lavoranti": "CARTELLO_LAVORANTI", "portineria_cartello_pausa": "CARTELLO_PAUSA",
		"sala_comune_bacheca_regolamento": "REGOLAMENTO",
	}
	for arredo in cartelli:
		var testo: String = cartelli[arredo]
		var t: Dictionary = (T as GDScript).get_script_constant_map()[testo]
		_ia().aggiungi("via1:" + testo.to_lower(), {
			"arredo": arredo, "nome": String(t["titolo"]), "raggio": 1.9, "priorita": 1,
			"azioni": [{"testo": "Leggi", "anim": "", "fai": func(chi: String) -> void: via.leggi(chi, testo)}],
		})


func _impianti() -> void:
	_ia().aggiungi("via1:saracinesca", {
		"arredo": "contatori_saracinesca", "parte": "G2_Volantino", "nome": "Saracinesca dell'acqua", "raggio": 1.8,
		"azioni": [{"testo": func() -> String: return "Riapri la saracinesca" if via.acqua_chiusa() else "Chiudi la saracinesca",
			"durata": 1.2, "fai": func(chi: String) -> void: via.saracinesca(chi)}],
	})
	_ia().aggiungi("via1:valvola", {
		"arredo": "generatore_cisterna", "parte": "G7_Volantino", "nome": "Valvola del gasolio", "raggio": 1.8,
		"azioni": [{"testo": func() -> String: return "Riapri la valvola" if bool(via.stato("valvola", false)) else "Chiudi la valvola",
			"durata": 1.5, "fai": func(chi: String) -> void: via.valvola(chi)}],
	})
	_ia().aggiungi("via1:quadro", {
		"arredo": "generatore_quadro_scambio", "parte": "G9_Leva", "nome": "Quadro di scambio", "raggio": 1.8,
		"azioni": [{"testo": func() -> String:
			return "Rimetti il quadro sulla rete" if bool(via.stato("scambio", false)) else "Sposta il quadro sul generatore",
			"durata": 1.0, "fai": func(chi: String) -> void: via.quadro(chi)}],
	})


func _botola_e_scivolo() -> void:
	# prima la leva (due volte: rumore, poi cede); forzato, il chiusino si solleva in due (al posto di «porta:s:botola»,
	# che la scala a pioli lì sopra copre); aperto, resta la scala per scendere
	_ia().aggiungi("via1:botola", {
		"porta": "s:botola", "nome": "Chiusino · cunicolo impianti", "raggio": 1.6, "priorita": 3,
		"visibile": func() -> bool: return String(via.stato("botola", "")) != "forzata",
		"azioni": [
			{"testo": func(chi: String) -> String: return "Fai leva con il piede di porco" if _mano(chi) == "piede_di_porco" else "Solleva il chiusino",
				"se": func(chi: String) -> bool: return _mano(chi) == "piede_di_porco",
				"no": "È incastrato: a mano non si muove.",
				"durata": 2.0, "anim": "colpo_con_attrezzo", "fai": func(chi: String) -> void: via.leva_botola(chi)},
			{"testo": "Leggi la scritta", "anim": "", "fai": func(chi: String) -> void: via.leggi(chi, "SCRITTA_BOTOLA")},
		],
	})
	_ia().aggiungi("via1:botola_forzata", {
		"porta": "s:botola", "nome": "Chiusino · cunicolo impianti", "raggio": 1.6, "priorita": 3,
		"visibile": func() -> bool: return String(via.stato("botola", "")) == "forzata" and not Gioco.porte.aperta("s:botola"),
		"azioni": [
			{"testo": "Solleva il chiusino", "in_due": true, "durata": 1.5,
				"fai": func() -> void: Gioco.porte.apri("s:botola", 0.0)},
			{"testo": "Leggi la scritta", "anim": "", "fai": func(chi: String) -> void: via.leggi(chi, "SCRITTA_BOTOLA")},
		],
	})
	var e := Gioco.edificio()
	if e:
		# priorità −0,5 (era −1): davanti alla bocca, a mani vuote, una cosa posata a terra lì vicino viene prima di
		# «Buttati nello scivolo», e «Buttati» prima dello sportello (che ha il punto a terra). Con le mani più in basso
		# (la statura delle persone, Mondo.SCALA_PERSONE) le cose a terra sono più vicine: con −1 vinceva lo sportello
		_ia().aggiungi("via1:scivolo", {
			"punto": e.punto("scivolo_bocca_pt"), "nome": "Scivolo della biancheria", "raggio": 1.5, "vista": false, "priorita": -0.5,
			"visibile": func(chi: String) -> bool: return _mano(chi) == "" and _libero(chi),
			"azioni": [{"testo": "Buttati nello scivolo", "anim": "", "fai": func(chi: String) -> void: via.buttati(chi)}],
		})


func _frigo() -> void:
	_ia().togli("cont:ristoro_frigo")
	_ia().aggiungi("via1:frigo", {
		"arredo": "ristoro_frigo", "nome": "Frigorifero", "raggio": 1.8, "alza": Vector3(0, 1.2 * Mondo.SCALA_ALTEZZE, 0),
		"azioni": [
			{"testo": func(chi: String) -> String:
				if not Gioco.oggetti.aperto("ristoro_frigo"):
					return "Apri il frigorifero"
				if Gioco.oggetti.ha(chi, "lassativo") != "" and not via.pranzi_nel_frigo().is_empty():
					return "Metti la dose in un pranzo"
				return "Guarda i pranzi",
				"fai": func(chi: String) -> void: via.frigo(chi, 0)},
			{"testo": func() -> String: return "Chiudi il frigorifero" if Gioco.oggetti.aperto("ristoro_frigo") else "",
				"fai": func(chi: String) -> void: via.frigo(chi, 1)},
		],
	})


func _ferito() -> void:
	for p in Gioco.PERSONAGGI:
		var bersaglio: String = p
		_ia().aggiungi("via1:pugno:" + p, {
			"giocatore": p, "priorita": 3,
			"visibile": func(chi: String) -> bool:
				return chi != bersaglio and via.ferito() == "" and via.in_stanza(chi, "pt", "docce") and via.in_stanza(bersaglio, "pt", "docce") \
					and _libero(bersaglio) and _libero(chi),
			"nome": func() -> String: return "%s · %s" % [bersaglio, String(Rete.LAVORI.get(bersaglio, ""))],
			"azioni": [{"testo": "Stendi %s con un pugno" % p, "tasto": "F", "anim": "pugno",
				"fai": func(chi: String) -> void: via.pugno(chi, bersaglio)}],
		})
		_ia().aggiungi("via1:se:" + p, {
			"giocatore": p, "solo": [p], "vista": false, "raggio": 3.0, "priorita": 5, "evidenzia": false,
			"nome": "Steso",
			"azioni": [{"testo": func() -> String:
				return "Alzati" if via.ferito() == bersaglio and via.steso(bersaglio) and via.ferito_fase() in ["steso", "lettino"] else "",
				"anim": "", "fai": func(chi: String) -> void: via.alzati(chi)}],
		})
	_ia().aggiungi("via1:lettino", {
		"arredo": "infermeria_lettino", "nome": "Lettino", "raggio": 1.9, "priorita": 2,
		"visibile": func(chi: String) -> bool: return chi == via.ferito() and via.ferito_fase() == "lettino" and _libero(chi),
		"azioni": [{"testo": "Stenditi sul lettino", "anim": "", "fai": func(chi: String) -> void: via.stenditi(chi)}],
	})


func _persone() -> void:
	# Solo quando la via ha qualcosa da dire (la scelta del ferito, la lamentela sul frigorifero finché non è nel
	# taccuino); se no si chiacchiera (Gioco.chiacchiere, "chiacchiere:agenti", priorità più bassa).
	_ia().aggiungi("via1:agenti", {
		"persone": func(pe: Dictionary) -> bool:
			return pe.get("tipo") == "agente" and not String(pe.get("posa", "")) in ["a_terra", "portato", "sdraiato"],
		"visibile": func(chi: String) -> bool: return via.dialogo_agente(chi),
		"nome": "Agente", "raggio": 1.8,
		"azioni": [{"testo": "Parla", "anim": "parla", "fai": func(chi: String, ctx: Dictionary) -> void: via.parla_agente(chi, int(ctx["persona"]))}],
	})
	_ia().aggiungi("via1:cuoco", {
		"persone": func(pe: Dictionary) -> bool: return String(pe.get("codice", "")) in via.cuochi(),
		"nome": "Il cuoco", "raggio": 1.8,
		"azioni": [{"testo": "Parla", "anim": "parla", "fai": func(chi: String) -> void: via.parla_cuoco(chi)}],
	})
	_ia().aggiungi("via1:anziano", {
		"persone": func(pe: Dictionary) -> bool:
			if pe.get("tipo") != "detenuto" or pe.get("piano") != "pt" or String(pe.get("codice", "")) in via.cuochi():
				return false
			var x := float(pe["x"])
			var y := float(pe["y"])
			return x > 13.0 and x < 41.0 and y > 3.8 and y < 8.2,          # la sala comune
		"nome": "Un detenuto anziano", "raggio": 1.8,
		"azioni": [{"testo": "Parla", "anim": "parla", "fai": func(chi: String) -> void: via.parla_anziano(chi)}],
	})
	_ia().aggiungi("via1:portineria", {
		"punto": Mondo.a_mondo("pt", 45.85, 35.2, 1.3 * Mondo.SCALA_ALTEZZE), "raggio": 1.6, "vista": false, "evidenzia": false,
		"visibile": func() -> bool: return not via.in_portineria().is_empty(),
		"nome": func() -> String:
			var pe: Dictionary = via.in_portineria()
			return "Il portiere" if String(pe.get("codice", "")) == "A4" else String(pe.get("nome", "Portineria")),
		"azioni": [{"testo": "Parla", "anim": "parla", "fai": func(chi: String) -> void: via.parla_portineria(chi)}],
	})
	_ia().aggiungi("via1:colpisci", {
		"persone": func(pe: Dictionary) -> bool: return String(pe.get("codice", "")) == "T1" and pe.get("posa", "") != "a_terra",
		"nome": "Il tecnico", "raggio": 1.9, "priorita": 4,
		"azioni": [{"testo": func(chi: String) -> String:
			return "Colpisci con il piede di porco" if String(via.stato("tecnico", "")) == "generatore" and _mano(chi) == "piede_di_porco" else "",
			"anim": "colpo_con_attrezzo", "fai": func(chi: String) -> void: via.colpisci_tecnico(chi)}],
	})
