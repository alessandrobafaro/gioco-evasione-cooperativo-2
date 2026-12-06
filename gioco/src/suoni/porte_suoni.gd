extends Node
## PorteSuoni — i suoni delle porte (figlio di Gioco.suoni). Vedi dati/suoni.json → «porte».
##
## Si agganciano da fuori, senza toccare Porta: il segnale Porta.cambiata (su ogni computer, sia per le aperture dello
## stato condiviso sia per quelle davanti alle persone della simulazione, che ogni computer fa da sé) e lo stato
## «porta/<id>» e «porte» di Gioco.porte.
##   apri / chiudi    la porta comincia ad aprirsi o a chiudersi (animata). Le porte messe subito com'erano
##                    (imposta_subito: chi entra a partita iniziata, il giorno nuovo) non suonano: quando Porta emette,
##                    il progresso è già quello finale.
##   sbatte           si richiude per lo stato condiviso (la chiusura automatica del server) senza un giocatore entro
##                    «vicino_per_chiudere»: se l'ha chiusa un giocatore con E, ce n'è uno lì accanto.
##   serratura        aprendosi, una porta di tipo «chiave» o «chiusa» (porte.json) fa sentire la serratura (la chiave
##                    giusta, o l'agente con il suo mazzo: le «chiusa», che aprono solo agenti e personale, anche il
##                    tintinnio del mazzo, «mazzo»); una «elettrica» il ronzio dello sblocco.
##   sblocca          una porta che entra in «sbloccate» (la chiave del tecnico, la botola forzata): la serratura.
##   chiusa a chiave  premere E su una porta che non si apre (Interazioni.negata, solo su questo computer): la
##                    maniglia che non cede.
## Le classi in «senza_suono» (i cancelli scorrevoli) aprendosi e chiudendosi tacciono: resta solo «chiusa a chiave».
## Il fermaporta lo suona il sistema degli oggetti (posto «porta»).

var dati: Dictionary = {}
var _aperte: Dictionary = {}      # id → com'era l'ultima volta (per non suonare i cambi della sicura)
var _stato: Dictionary = {}       # id → l'ultimo valore dello stato condiviso visto qui
var _sbloccate: Array = []
var _collegate := false


func _ready() -> void:
	dati = Suoni.sezione("porte")
	Rete.stato_cambiato.connect(_su_stato)
	_sbloccate = (Rete.leggi_stato("porte", {}) as Dictionary).get("sbloccate", []).duplicate() if Rete.leggi_stato("porte", {}) is Dictionary else []
	_collega.call_deferred()


func _collega() -> void:
	var e := Gioco.edificio()
	if e == null or _collegate:
		return
	_collegate = true
	for id in e.porte():
		var p: Porta = e.porte()[id]
		_aperte[id] = p.aperta
		_stato[id] = _aperta_nello_stato(id)
		p.cambiata.connect(_su_porta)
	if Gioco.interazioni and Gioco.interazioni.has_signal("negata"):
		Gioco.interazioni.negata.connect(_su_negata)


## La classe di suono di una porta (cella, sbarre, blindata, legno, scorrevole, serranda, portone, montacarichi,
## sportello, botola, tombino).
func classe(p: Porta) -> String:
	if p.modello != "" and p.modello != "-":
		for pre in dati.get("modelli", {}):
			if p.modello.begins_with(String(pre)):
				return String(dati["modelli"][pre])
	var t: Dictionary = dati.get("tipi_porta", {})
	if t.has(p.tipo):
		return String(t[p.tipo])
	if p.modello == "":
		return String(dati.get("senza_modello", "sbarre"))
	return String(dati.get("predefinita", "legno"))


func _evento(cl: String, cosa: String) -> String:
	var ev := "porta_%s_%s" % [cl, cosa]
	if Suoni.esiste(ev):
		return ev
	if cosa == "sbatte":
		return _evento(cl, "chiudi")
	ev = "porta_%s_%s" % [String(dati.get("predefinita", "legno")), cosa]
	return ev if Suoni.esiste(ev) else ""


func _su_porta(p: Porta) -> void:
	var prima := bool(_aperte.get(p.id, false))
	var ora := p.aperta
	_aperte[p.id] = ora
	if prima == ora:
		return                       # la sicura, non il battente
	# messa subito nella posizione finale (imposta_subito): niente suono
	if is_equal_approx(p.progresso(), 1.0 if ora else 0.0):
		return
	var sp: Node = get_parent()
	var cl := classe(p)
	if cl in dati.get("senza_suono", []):
		return                       # i cancelli scorrevoli: né il battente né la serratura
	var pos := p.global_position + Vector3.UP * (0.1 if p.tipo == "botola" else 1.1)
	var opz := {"piano": p.piano}
	if ora:
		var tipo := _tipo(p.id)
		if tipo in dati.get("serratura", []) and not _per_fermaporta(p.id):
			if tipo in dati.get("mazzo", []):
				sp.suona_mondo("porta_mazzo_chiavi", pos, opz)
			sp.suona_mondo("porta_serratura", pos, opz)
		elif tipo in dati.get("elettrica", []) and Gioco.porte and Gioco.porte.corrente():
			sp.suona_mondo("porta_elettrica", pos, opz)
		sp.suona_mondo(_evento(cl, "apri"), pos, opz)
	else:
		var cosa := "chiudi"
		if bool(_stato.get(p.id, false)) and not _aperta_nello_stato(p.id) and not _giocatore_vicino(p):
			cosa = "sbatte"
		sp.suona_mondo(_evento(cl, cosa), pos, opz)


func _su_stato(chiave: String, valore: Variant) -> void:
	if chiave.begins_with("porta/"):
		var id := chiave.substr(6)
		# dopo _su_porta (Edificio è collegato prima): ora si ricorda il valore nuovo
		_stato[id] = _aperta_nello_stato(id)
	elif chiave == "porte":
		var nuove: Array = (valore as Dictionary).get("sbloccate", []) if valore is Dictionary else []
		for id in nuove:
			if not id in _sbloccate:
				var p: Porta = Gioco.porte.porta(String(id)) if Gioco.porte else null
				if p:
					get_parent().suona_mondo("porta_serratura", p.global_position + Vector3.UP * 1.0, {"piano": p.piano})
		_sbloccate = nuove.duplicate()


func _su_negata(id: String, _motivo: String) -> void:
	if not id.begins_with("porta:") or Gioco.porte == null:
		return
	var p: Porta = Gioco.porte.porta(id.substr(6))
	if p == null:
		return
	var ev := "porta_chiusa_metallo" if classe(p) in dati.get("chiusa_metallo", []) else "porta_chiusa"
	get_parent().suona_mondo(ev, p.global_position + Vector3.UP * 1.0, {"piano": p.piano})


func _tipo(id: String) -> String:
	if Gioco.porte == null:
		return ""
	# il tipo della tabella (quello di Gioco.porte.tipo diventa «libera» quando è sbloccata)
	return String(Gioco.porte.voce(id).get("tipo", "libera"))


func _per_fermaporta(id: String) -> bool:
	return Gioco.porte != null and Gioco.porte.fermaporta(id) != ""


func _aperta_nello_stato(id: String) -> bool:
	var v: Variant = Rete.leggi_stato("porta/" + id, false)
	if v is Dictionary:
		return bool(v.get("aperta", false))
	return bool(v) if v != null else false


func _giocatore_vicino(p: Porta) -> bool:
	var r := float(dati.get("vicino_per_chiudere", 2.2))
	for g in Gioco.giocatori():
		if g.global_position.distance_to(p.global_position) <= r:
			return true
	return false
