extends Node
## Lavoro (Gioco.lavoro) — il posto di lavoro negli orari di lavoro (REGOLE.md, «Il turno di lavoro»). Vive in
## Partita/Regole su ogni computer. Decide solo il server; il HUD legge (orari e luoghi vengono dai dati, uguali su ogni
## computer; la scadenza della tolleranza di ognuno arriva nello stato).
##
## IL LUOGO DESIGNATO (dati/lavoro.json, uno per mestiere di Regole.LAVORO): le stanze del locale e delle sue immediate
##   vicinanze, più qualche rettangolo (il tratto di corridoio davanti all'officina). Vale anche una stanza che la partita
##   ha reso permessa al personaggio (Gioco.zone.imposta_classe: il ferito portato in infermeria ci deve stare).
## GLI ORARI: i turni della mansione in routine.json (turni → fasce, ristrette da «da»/«a» se ci sono): lavanderia,
##   officina e pulizie lavorano 08:30–10:30, 11:30–12:00, 14:00–17:30. Fuori dai turni questa regola non c'è.
## LA TOLLERANZA: da ogni inizio di turno, Regole.LAVORO_TOLLERANZA_MINUTI per arrivare. La scadenza è di ognuno:
##   - non scorre mentre il personaggio è esente (esente(): nessuno lo controlla, è in un richiamo, una perquisizione o
##     un rimprovero, è steso, portato, dentro un carrello, su una scala a pioli, fuori sulla strada): il tempo senza un
##     giocatore non conta, e chi prende un personaggio con Tab ha ancora la tolleranza che gli restava (una tolleranza
##     già finita resta finita);
##   - ricomincia intera quando le guardie l'hanno appena spostato (in cella dopo un rimprovero, in sala comune dopo
##     un richiamo o una perquisizione) o la partita gli toglie una stanza permessa (dimesso dall'infermeria); NON quando
##     l'hanno rimandato al lavoro (è già al suo posto: non è un modo per avere altra tolleranza).
## IN TOLLERANZA (server, ogni INTERVALLO): un agente che vede per Regole.SECONDI_PER_ESSERE_NOTATI un giocatore fuori
##   dal luogo designato lo INVITA soltanto: un fumetto (&"scena_fumetto" con «per», come il rimprovero: il velo lo
##   lascia vedere) e la frase nel riquadro del HUD (Gioco.messaggio, tipo "frase"). Non lo ferma, non lo sposta, non gli
##   toglie niente, e l'agente non si ferma. Lo stesso agente allo stesso giocatore al più una volta ogni
##   Regole.LAVORO_INVITO_PAUSA_AGENTE_SECONDI; un giocatore al più un invito ogni Regole.LAVORO_INVITO_PAUSA_SECONDI.
##   Niente invito se c'è già un'altra infrazione (Gioco.sguardo.infrazione): conta quella.
## DOPO LA TOLLERANZA: infrazione() dà la gravità GRAVITA, la più leggera di Gioco.sguardo (ALLARME > RICHIAMO >
##   RIMPROVERO > LAVORO: vince la più grave, e le altre mandano in cella o in sala comune come sempre), che conta solo se
##   a vedere è un agente. A indicatore pieno Gioco.scena.rimprovera fa il rimprovero di sempre ma lo rimanda AL POSTO DI
##   LAVORO (punto_arrivo) invece che in cella.
##
## INTERFACCIA (tutti, sola lettura)
##   const GRAVITA := "lavoro"
##   dati: Dictionary                        dati/lavoro.json
##   mestiere(p) -> String                   "lavanderia" | "officina" | "pulizie" | ""  (Regole.LAVORO)
##   turni(p) -> Array                       [[inizio, fine], …] in minuti dalla mezzanotte
##   turno(p, minuto) -> Array               il turno in corso a quel minuto, [inizio, fine], o []
##   al_posto(p, piano, x, y) -> bool        il punto è nel luogo designato di p (true per chi non ha un mestiere)
##   esente(p) -> String                     perché adesso la regola non lo riguarda ("" se lo riguarda)
##   stato(p) -> Dictionary                  per il HUD: {} senza mestiere, se no { turno: bool, nome, dove, fine: "HH:MM",
##                                           al_posto, restano: minuti di tolleranza (0 = finita), fuori: fuori posto dopo
##                                           la tolleranza e non esente }
##   scadenza(p) -> float                    il minuto in cui finisce la tolleranza di p in questo turno (INF fuori
##                                           turno); sui client dallo stato
## SOLO SERVER
##   signal invitato(personaggio, agente: int, frase)
##   infrazione(p) -> Dictionary             { gravita: GRAVITA, motivo, racconto, frase, lavoro: true } o {}
##   punto_arrivo(p) -> Dictionary           { piano, x, y, dir, pos: Vector3, rot } il primo punto d'arrivo libero
##   oggetto_fuori_posto_all_arrivo(p, arrivo) -> String   l'oggetto in mano che là sarebbe fuori posto ("" nessuno)
## STATO: "lavoro/<A-D>" il minuto (a passi di 0,05) in cui finisce la tolleranza, o, mentre è ferma (esente),
##   { ferma: i minuti che restano }; manca fuori turno.

signal invitato(personaggio: String, agente: int, frase: String)

const GRAVITA := "lavoro"
const DATI := "res://dati/lavoro.json"
const INTERVALLO := 0.25              # secondi fra un controllo e l'altro (server)

var dati: Dictionary = {}
var _turni := {}                      # mestiere → [[inizio, fine], …]
# (server)
var _t := 0.0
var _attesa := 0.0
var _ultimo_t := -1.0
var _ultimo_minuto := -1.0
var _turno := {}                      # personaggio → inizio del turno visto
var _scadenza := {}                   # personaggio → minuto in cui finisce la tolleranza
var _pubblicato := {}                 # personaggio → ultimo valore nello stato
var _in_fase := {}                    # personaggio → true: le guardie l'hanno preso (richiamo, perquisizione, rimprovero)
var _rimandato := {}                  # personaggio → true: la fase in corso lo rimanda al lavoro
var _eccezioni := {}                  # personaggio → chiavi delle stanze rese permesse dalla partita
var _visto := {}                      # personaggio → secondi di sguardo di un agente, in tolleranza e fuori posto
var _prossimo_invito := {}            # personaggio → _t prima del quale non riceve inviti
var _pausa := {}                      # "agente:personaggio" → _t prima del quale quell'agente non lo invita
var _turno_inviti := {}               # personaggio → quale frase di invito tocca


func _ready() -> void:
	var f := FileAccess.open(DATI, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	dati = d if d is Dictionary else {}
	if dati.is_empty():
		push_error("Lavoro: non riesco a leggere %s" % DATI)
	Gioco.iscrivi("lavoro", self)
	Gioco.giorno_iniziato.connect(_su_giorno)
	Gioco.richiamo.connect(func(p: String, _a: int, _m: String) -> void: _in_fase[p] = true)
	Gioco.perquisito.connect(func(p: String, _a: int, _s: Array) -> void: _in_fase[p] = true)
	_collega.call_deferred()


func _collega() -> void:
	if Gioco.scena and Gioco.scena.has_signal("rimproverato"):
		Gioco.scena.rimproverato.connect(func(p: String, _a: int, _m: String) -> void: _in_fase[p] = true)
	if Gioco.zone and Gioco.zone.has_signal("classi_cambiate"):
		Gioco.zone.classi_cambiate.connect(_su_classi)
		_eccezioni = _eccezioni_adesso()


# =====================================================================================================================
# Lettura (tutti)
# =====================================================================================================================

func mestiere(p: String) -> String:
	var m := String(Regole.LAVORO.get(p, ""))
	return m if (dati.get("mestieri", {}) as Dictionary).has(m) else ""


func _m(p: String) -> Dictionary:
	return (dati.get("mestieri", {}) as Dictionary).get(mestiere(p), {})


## I turni del mestiere di p: [[inizio, fine], …] in minuti dalla mezzanotte, in ordine, senza doppioni.
func turni(p: String) -> Array:
	var nome := mestiere(p)
	if nome == "":
		return []
	if _turni.has(nome):
		return _turni[nome]
	var fasce := {}
	for fa in Mondo.routine.get("fasce", []):
		fasce[String(fa.get("id", ""))] = [_minuti(String(fa.get("da", "00:00"))), _minuti(String(fa.get("a", "00:00")))]
	var mansione: Dictionary = (Mondo.routine.get("mansioni", {}) as Dictionary).get(String(_m(p).get("mansione", nome)), {})
	var out: Array = []
	for tu in mansione.get("turni", []):
		for id in tu.get("fasce", []):
			if not fasce.has(String(id)):
				continue
			var da: int = fasce[String(id)][0]
			var a: int = fasce[String(id)][1]
			if tu.has("da"):
				da = maxi(da, _minuti(String(tu["da"])))
			if tu.has("a"):
				a = mini(a, _minuti(String(tu["a"])))
			if a > da and not out.has([da, a]):
				out.append([da, a])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	_turni[nome] = out
	return out


func turno(p: String, minuto_: float) -> Array:
	var m := fmod(minuto_, 1440.0)
	for t in turni(p):
		if m >= float(t[0]) and m < float(t[1]):
			return t
	return []


func al_posto(p: String, piano: String, x: float, y: float) -> bool:
	var mm := _m(p)
	if mm.is_empty():
		return true
	var s: Dictionary = Gioco.zone.stanza_di(piano, x, y) if Gioco.zone else Mondo.stanza(piano, x, y)
	var id := String(s.get("id", ""))
	if id != "" and id in (mm.get("stanze", {}) as Dictionary).get(piano, []):
		return true
	for r in (mm.get("rettangoli", {}) as Dictionary).get(piano, []):
		if x >= float(r[0]) and x <= float(r[2]) and y >= float(r[1]) and y <= float(r[3]):
			return true
	# una stanza che la partita gli ha reso permessa (il ferito sul lettino dell'infermeria) è il suo posto
	if id != "" and Gioco.zone:
		var d: Dictionary = Gioco.zone.descrivi(p, piano, x, y)
		if d["motivo"] == "partita" and d["classe"] == Gioco.zone.PERMESSO:
			return true
	return false


## Perché adesso la regola non riguarda p ("" se lo riguarda). Vale su ogni computer.
func esente(p: String) -> String:
	if Rete.peer_di(p) == 0:
		return "libero"               # nessuno lo controlla: resta fermo dove l'hanno lasciato
	var gi: Node = Gioco.giornata
	if gi and (not gi.in_corso() or gi.e_fuori(p)):
		return "fuori"
	if _in_fase_adesso(p):
		return "fase"                 # in un richiamo, una perquisizione, un rimprovero
	if Gioco.movimenti:
		var mv: Dictionary = Gioco.movimenti.movimento(p)
		match String(mv.get("tipo", "")):
			"aggancio":
				return "portato"      # in braccio a qualcuno, dentro un carrello
			"scala", "linea":
				return "guidato"      # su una scala a pioli, giù per lo scivolo
			"fermo":
				if String(mv.get("anim", "")) == "a_terra":
					return "steso"
		if bool(mv.get("nascosto", false)):
			return "nascosto"
	return ""


func _in_fase_adesso(p: String) -> bool:
	if Gioco.sguardo == null:
		return false
	if Gioco.sono_server():
		return Gioco.sguardo.richiamo_in_corso(p)
	return String(Gioco.sguardo.indicatore(p).get("fase", "")) != ""


## Per il HUD (e per le prove): come sta p rispetto al suo turno, adesso.
func stato(p: String) -> Dictionary:
	var mm := _m(p)
	if mm.is_empty():
		return {}
	var out := {"turno": false, "nome": String(mm.get("nome", "")), "dove": String(mm.get("dove", "")), "fine": "",
		"al_posto": true, "restano": 0.0, "fuori": false}
	var m := minuto()
	var t := turno(p, m)
	if t.is_empty():
		return out
	var g := Gioco.giocatore(p)
	var q := g.pianta() if g else Vector2.ZERO
	var posto := al_posto(p, g.piano(), q.x, q.y) if g else true
	var sc := scadenza(p)
	out["turno"] = true
	out["fine"] = _ora(int(t[1]))
	out["al_posto"] = posto
	out["restano"] = clampf(sc - m, 0.0, Regole.LAVORO_TOLLERANZA_MINUTI)
	out["fuori"] = not posto and m >= sc and esente(p) == ""
	return out


## Il minuto in cui finisce la tolleranza di p nel turno in corso (INF fuori turno). Sul server la sua, sui client quella
## dello stato (che a un cambio di turno può arrivare un attimo dopo: allora si conta dall'inizio del turno).
func scadenza(p: String) -> float:
	var m := minuto()
	var t := turno(p, m)
	if t.is_empty():
		return INF
	var da_inizio := float(t[0]) + Regole.LAVORO_TOLLERANZA_MINUTI
	if Gioco.sono_server():
		if int(_turno.get(p, -1)) != int(t[0]):
			return da_inizio
		return float(_scadenza.get(p, da_inizio))
	var v: Variant = Rete.leggi_stato("lavoro/" + p, null)
	if v is Dictionary:
		return m + float(v.get("ferma", 0.0))      # ferma: quella che resta va avanti con l'ora
	if v == null or float(v) < float(t[0]):
		return da_inizio
	return float(v)


func minuto() -> float:
	if Sim.has_method("minuto"):
		return fmod(float(Sim.minuto()), 1440.0)
	return Gioco.giornata.minuto() if Gioco.giornata else 0.0


static func _minuti(hhmm: String) -> int:
	var parti := hhmm.split(":")
	return int(parti[0]) * 60 + (int(parti[1]) if parti.size() > 1 else 0)


static func _ora(m: int) -> String:
	return "%02d:%02d" % [(m / 60) % 24, m % 60]


# =====================================================================================================================
# Le regole (server)
# =====================================================================================================================

## Fuori dal luogo designato, in turno, dopo la tolleranza, non esente: l'infrazione più leggera (Gioco.sguardo).
func infrazione(p: String) -> Dictionary:
	if not Gioco.sono_server():
		return {}
	var mm := _m(p)
	if mm.is_empty():
		return {}
	var m := minuto()
	if turno(p, m).is_empty() or m < scadenza(p) or esente(p) != "":
		return {}
	var g := Gioco.giocatore(p)
	if g == null:
		return {}
	var q := g.pianta()
	if al_posto(p, g.piano(), q.x, q.y):
		return {}
	var dove := String(mm.get("dove", ""))
	var motivo := "Sei fuori dal tuo posto di lavoro (%s)" % dove
	return {"gravita": GRAVITA, "motivo": motivo, "racconto": "%s è fuori dal suo posto di lavoro (%s)" % [p, dove],
		"frase": String(mm.get("rimprovero", "Al lavoro, subito!")), "lavoro": true}


## Dove arriva p rimandato al lavoro: il primo dei suoi punti d'arrivo senza nessuno (persone della simulazione, altri
## giocatori) entro Regole.LAVORO_ARRIVO_METRI; se sono tutti occupati, il primo. La chiama Gioco.scena.rimprovera
## (e da qui si sa che la fase in corso lo rimanda al lavoro: la tolleranza non ricomincia).
func punto_arrivo(p: String) -> Dictionary:
	_rimandato[p] = true
	var lista: Array = (_m(p).get("arrivo", {}) as Dictionary).get(p, [])
	if lista.is_empty():
		return {}
	var scelto: Array = lista[0]
	for a in lista:
		if _libero(p, a):
			scelto = a
			break
	var piano := String(scelto[0])
	var x := float(scelto[1])
	var y := float(scelto[2])
	var dir := float(scelto[3]) if scelto.size() > 3 else 0.0
	return {"piano": piano, "x": x, "y": y, "dir": dir, "pos": Mondo.a_mondo(piano, x, y, 0.05), "rot": Mondo.rot_y(dir)}


func _libero(p: String, a: Array) -> bool:
	var piano := String(a[0])
	var q := Vector2(float(a[1]), float(a[2]))
	for pe in Sim.persone:
		if pe.get("visibile", false) and String(pe.get("piano", "")) == piano \
				and q.distance_to(Vector2(float(pe.get("x", 0.0)), float(pe.get("y", 0.0)))) < Regole.LAVORO_ARRIVO_METRI:
			return false
	for altro in Gioco.PERSONAGGI:
		var g := Gioco.giocatore(altro)
		if altro != p and g and g.piano() == piano and g.pianta().distance_to(q) < Regole.LAVORO_ARRIVO_METRI:
			return false
	return true


## L'oggetto che p ha in mano, se all'arrivo sarebbe fuori dal suo posto (un libro in lavanderia): torna al suo posto
## con le cose di tutti i giorni, così non arriva al lavoro già in infrazione. "" se non c'è.
func oggetto_fuori_posto_all_arrivo(p: String, arrivo: Dictionary) -> String:
	var og: Node = Gioco.oggetti
	var sc: Node = Gioco.scena
	if og == null or sc == null or arrivo.is_empty() or not sc.has_method("infrazione_in_mano"):
		return ""
	var id := String(og.in_mano(p))
	if id == "":
		return ""
	var inf: Dictionary = sc.infrazione_in_mano(p, id, String(arrivo["piano"]), Vector2(float(arrivo["x"]), float(arrivo["y"])))
	return id if not inf.is_empty() else ""


func _process(dt: float) -> void:
	_t += dt
	if not Gioco.sono_server() or not Rete.partita_in_corso:
		return
	_attesa -= dt
	if _attesa > 0.0:
		return
	_attesa = INTERVALLO
	var passo := clampf(_t - _ultimo_t, 0.0, 0.5) if _ultimo_t >= 0.0 else INTERVALLO
	_ultimo_t = _t
	var m := minuto()
	# i minuti passati dall'ultimo controllo (un salto indietro è un giorno nuovo, o la simulazione riavviata)
	var dm := m - _ultimo_minuto if _ultimo_minuto >= 0.0 and m >= _ultimo_minuto else 0.0
	_ultimo_minuto = m
	for p in Gioco.PERSONAGGI:
		_controlla(p, m, dm, passo)


func _controlla(p: String, m: float, dm: float, passo: float) -> void:
	var mm := _m(p)
	var t := turno(p, m) if not mm.is_empty() else []
	# finita una fase delle guardie (richiamo, perquisizione, rimprovero): chi è stato spostato ha la tolleranza intera,
	# chi è stato rimandato al lavoro no
	if _in_fase.get(p, false) and not (Gioco.sguardo and Gioco.sguardo.richiamo_in_corso(p)):
		_in_fase.erase(p)
		if not _rimandato.get(p, false):
			_ricomincia(p, m)
		_rimandato.erase(p)
	if t.is_empty():
		_turno.erase(p)
		_visto[p] = 0.0
		_pubblica(p, null)
		return
	if int(_turno.get(p, -1)) != int(t[0]):
		_turno[p] = int(t[0])
		_scadenza[p] = float(t[0]) + Regole.LAVORO_TOLLERANZA_MINUTI
		_annuncia_turno(p, t)
	var ferma := esente(p) != ""
	if ferma:
		# il tempo senza un giocatore (o in mano alle guardie) non conta; di un salto di tempo, solo quello nel turno.
		# Una tolleranza già finita resta finita (non si allunga mentre si è esenti)
		if m - dm < float(_scadenza[p]):
			_scadenza[p] = float(_scadenza[p]) + minf(dm, m - float(t[0]))
		_visto[p] = 0.0
	elif m < float(_scadenza[p]):
		_forse_invita(p, passo)
	else:
		_visto[p] = 0.0
	# nello stato la scadenza, o, mentre è ferma, quella che resta (non cambia: niente traffico a ogni controllo)
	if ferma:
		_pubblica(p, {"ferma": snappedf(maxf(0.0, float(_scadenza[p]) - m), 0.05)})
	else:
		_pubblica(p, snappedf(float(_scadenza[p]), 0.05))


func _ricomincia(p: String, m: float) -> void:
	if turno(p, m).is_empty() or not _scadenza.has(p):
		return
	_scadenza[p] = maxf(float(_scadenza[p]), m + Regole.LAVORO_TOLLERANZA_MINUTI)


func _annuncia_turno(p: String, t: Array) -> void:
	if Rete.peer_di(p) == 0:
		return
	var mm := _m(p)
	var g := Gioco.giocatore(p)
	var testo := "Comincia il turno di lavoro, fino alle %s: %s." % [_ora(int(t[1])), String(mm.get("dove", ""))]
	if g and not al_posto(p, g.piano(), g.pianta().x, g.pianta().y):
		testo += " Hai %d minuti per arrivarci." % int(Regole.LAVORO_TOLLERANZA_MINUTI)
	Gioco.messaggio(testo, p, "info")


func _forse_invita(p: String, passo: float) -> void:
	var g := Gioco.giocatore(p)
	var sg: Node = Gioco.sguardo
	if g == null or sg == null or al_posto(p, g.piano(), g.pianta().x, g.pianta().y):
		_visto[p] = 0.0
		return
	# c'è già qualcosa di peggio (un luogo fuori posto o vietato, un oggetto in mano che non va): conta quello
	if not sg.infrazione(p).is_empty():
		_visto[p] = 0.0
		return
	var agenti: Array = sg.chi_vede(p).filter(func(o: Dictionary) -> bool: return o["tipo"] == "agente")
	if agenti.is_empty():
		_visto[p] = 0.0
		return
	_visto[p] = float(_visto.get(p, 0.0)) + passo
	if float(_visto[p]) < Regole.SECONDI_PER_ESSERE_NOTATI or _t < float(_prossimo_invito.get(p, 0.0)):
		return
	for o in agenti:
		var k := "%d:%s" % [int(o["id"]), p]
		if _t < float(_pausa.get(k, 0.0)):
			continue
		_invita(p, int(o["id"]), String(o["nome"]))
		_pausa[k] = _t + Regole.LAVORO_INVITO_PAUSA_AGENTE_SECONDI
		_prossimo_invito[p] = _t + Regole.LAVORO_INVITO_PAUSA_SECONDI
		_visto[p] = 0.0
		return


func _invita(p: String, agente: int, nome: String) -> void:
	var frasi: Array = _m(p).get("inviti", ["Al lavoro."])
	var n := int(_turno_inviti.get(p, 0))
	_turno_inviti[p] = n + 1
	var frase := String(frasi[n % frasi.size()])
	Rete.annuncia(&"scena_fumetto", {"persona": agente, "testo": frase, "secondi": Regole.LAVORO_INVITO_FUMETTO_SECONDI, "per": p})
	Gioco.messaggio(frase, p, "frase", nome if nome != "" else "L'agente")
	invitato.emit(p, agente, frase)


func _pubblica(p: String, v: Variant) -> void:
	var prima: Variant = _pubblicato.get(p, null)
	if typeof(prima) == typeof(v) and prima == v:     # (un numero e un dizionario non si confrontano)
		return
	_pubblicato[p] = v
	Rete.imposta_stato("lavoro/" + p, v)


## Le stanze rese permesse dalla partita: chi ne perde una (dimesso dall'infermeria) ha la tolleranza intera da lì.
func _su_classi() -> void:
	var adesso := _eccezioni_adesso()
	if Gioco.sono_server():
		var m := minuto()
		for p in _eccezioni:
			for k in _eccezioni[p]:
				if not (adesso.get(p, []) as Array).has(k):
					_ricomincia(p, m)
					break
	_eccezioni = adesso


func _eccezioni_adesso() -> Dictionary:
	var v: Variant = Rete.leggi_stato("zone/eccezioni", {})
	var out := {}
	if v is Dictionary:
		for p in v:
			out[p] = (v[p] as Dictionary).keys() if v[p] is Dictionary else []
	return out


func _su_giorno(_g: int) -> void:
	_turno.clear()
	_scadenza.clear()
	_in_fase.clear()
	_rimandato.clear()
	_visto.clear()
	_prossimo_invito.clear()
	_pausa.clear()
	_turno_inviti.clear()
	_ultimo_minuto = -1.0
	_eccezioni = {}
	if Gioco.sono_server():
		for p in Gioco.PERSONAGGI:
			_pubblica(p, null)
