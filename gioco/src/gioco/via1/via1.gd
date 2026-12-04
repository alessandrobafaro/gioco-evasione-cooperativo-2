extends Node
## Via1 (Gioco.via1) — la via di fuga 1, «Il cunicolo» (REGOLE.md, «La via, passo per passo»; strumenti/gen4.js,
## righe 125–338). Vive in Partita/Regole su ogni computer. Decide SOLO il server: i passi, i copioni delle persone
## della simulazione (con la regia di Sim), gli indizi nel taccuino, gli allarmi. Tutto quello che si deve vedere sta
## nelle chiavi "via1/…" dello stato condiviso (più le chiavi dei sistemi di base: oggetti, porte, movimenti, "buio"),
## e ogni computer lo ridisegna da lì (via1_vista.gd): chi entra a partita iniziata trova tutto com'è. A ogni
## Gioco.giorno_iniziato il server toglie tutte le chiavi "via1/…": resta solo il taccuino.
##
## I PASSI (numeri di REGOLE.md) e chi li fa scattare
##   1  il piede di porco esce dall'officina (C lo stacca dal pannello e lo passa a D fra le sbarre)
##   2  il fermaporta preso dalla porta del cortile dell'Ala B (porte: F)
##   3  leva (o fermaporta) giù dallo scivolo sul morbido; senza lenzuola sotto: rumore, l'agente dell'isolamento corre
##      al carrello e si porta via quello che trova
##   4  la leva nascosta in un essiccatoio
##   5  saracinesca dell'acqua chiusa (interagibile «via1:saracinesca»): dopo SECONDI_BLOCCO_CALDAIE le caldaie vanno
##      in blocco e il tecnico scende a piedi dall'officina (scala S4), apre la centrale termica (la tiene aperta), posa
##      la borsa, guarda le caldaie e va ai contatori: ci resta più di un minuto (riapre, spurga, aspetta la pressione,
##      annota), rivolto al pannello; poi riaccende le caldaie una alla volta
##   6  le chiavi prese dalla borsa (oggetti); il tecnico che vede qualcuno in centrale (vietata) → allarme (sguardo)
##   7  porta del generatore aperta con le chiavi e tenuta con il fermaporta (porte)
##   8  il tecnico riprende la borsa con le chiavi dentro e torna in officina; senza le chiavi → allarme. Richiudere
##      l'acqua mentre lui è in centrale lo rimanda ai contatori (per chi ha perso tempo)
##   9  pugno alle docce (interagibile «via1:pugno:<P>»), lo si dice a un agente (scelta «Parla»), l'agente porta il
##      ferito in infermeria sul lettino. Il colpo visto → allarme; chi sta accanto al ferito prima che lo si dica → allarme
##  10  il medico va a prendere il ghiaccio; il ferito si alza, prende il lassativo e torna a stendersi; il medico lo
##      rimanda in sezione. Visto in piedi in infermeria → richiamo
##  11  gli indizi del portiere (vegano, pranza alle 13) e del frigorifero: tutti e due nel taccuino
##  12  la dose in un pranzo del frigo della sala ristoro (scelta). Il portiere prende il tofu verso le 13:10
##  13  la botola forzata con la leva: la prima volta stride (l'agente dell'isolamento viene a metà corridoio), la
##      seconda, se l'agente non è più in giro, cede (porte.sblocca). Accanto alla botola forzata, visti → allarme
##  14  C e D giù dallo scivolo (interagibile «via1:scivolo»: finiscono nascosti nel carrello d'arrivo) e nei
##      carrelli fino in fondo al corridoio (pianerottolo della S4 o locale del generatore)
##  15  valvola del gasolio chiusa, poi quadro sul generatore: buio. Al contrario il generatore parte e niente buio
##  16  al buio il tecnico scende subito dall'officina al generatore, a piedi (SECONDI_REAZIONE_BUIO per accorgersene,
##      poi VELOCITA_TECNICO); colpito con la leva («via1:colpisci») resta steso; se arriva al quadro riaccende e dà
##      l'allarme
##  17  la botola della portineria si alza (dal cunicolo) senza agenti in portineria; se no → allarme
##  18  fuori dal portone (Giornata: vittoria con tutti e quattro sulla strada)
## Orari: 12:00 controllo attrezzi (perquisizioni se manca la leva) · 13:00 il portiere va a pranzo (prende il tofu) ·
## 14:30 effetto del lassativo (portiere in bagno fino alle 15:00, tracce sul pavimento) o, con la dose nel pranzo
## sbagliato, un agente sta male e la giornata si chiude.
##
## Cambi alle routine fatti qui (vedi il rapporto): la pattuglia del sotterraneo (A12) sta alla baia di carico al
## piano terra (la sua ronda entrava ogni mezz'ora nel locale del generatore e rendeva la via impossibile); dalle 14:15
## alle 15:00 portineria e atrio non sono un passaggio per il personale (PASSAGGI_PORTINERIA: la portineria vuota).
##
## INTERFACCIA
##   signal passo_fatto(n: int)               su tutti, quando un passo entra in "via1/passi"
##   passi() -> Array                          i passi riusciti oggi
##   stato(chiave, predefinito) -> Variant     una chiave "via1/<chiave>"
##   fatto(n) -> bool
## Solo server (le chiamano gli interagibili di via1_azioni.gd, e le prove):
##   saracinesca(chi), valvola(chi), quadro(chi), leva_botola(chi), buttati(chi), pugno(chi, bersaglio), alzati(chi),
##   stenditi(chi), parla_agente(chi, id), parla_portineria(chi), parla_cuoco(chi), parla_anziano(chi),
##   colpisci_tecnico(chi), frigo(chi, indice), leggi(chi, id_testo)
## Per le prove della simulazione: ORARIO_PATTUGLIA_SOTTERRANEO, PASSAGGI_PORTINERIA, ORA_PASSAGGI_CHIUSI/APERTI,
##   static chiudi_passaggi_portineria(sim, chiusi)
##
## STATO ("via1/…"; una chiave che manca vale il valore della mattina)
##   passi [n] · acqua true (saracinesca chiusa) · tecnico fase ("" al suo lavoro in officina, o fuori orario;
##   "scende", "caldaie", "contatori" (dalla centrale finché non ha finito lì), "borsa", "via" (torna in officina),
##   "generatore", "steso") · borsa true (posata in centrale) · valvola true (chiusa) · scambio true
##   (quadro sul generatore) · generatore true (acceso: ordine sbagliato) · botola "smossa"|"forzata" ·
##   ferito personaggio · ferito_fase "steso"|"detto"|"portato"|"lettino"|"dimesso"|"cacciato" · dose tipo del pranzo ·
##   pranzo "preso" · effetto "portiere"|"altro" · tracce true · portiere "bagno" · controllo true (leva mancante) ·
##   fallita motivo · frase/<chi> contatore delle frasi

signal passo_fatto(n: int)

const T := preload("res://src/gioco/via1/via1_testi.gd")
const Azioni := preload("res://src/gioco/via1/via1_azioni.gd")
const Vista := preload("res://src/gioco/via1/via1_vista.gd")

const PRIORITA := 6                    # degli ordini della regia: sopra routine e rumori, sotto i richiami (7) e «steso»
const ET_TECNICO := "via1_tecnico"
const ET_ISOLAMENTO := "via1_isolamento"
const ET_MEDICO := "via1_medico"
const ET_PORTA := "via1_porta"
const ET_CAPO := "via1_capo"
const FERRO := ["piede_di_porco", "fermaporta", "chiavi_tecnico"]
const OGGETTI_TACCUINO := ["piede_di_porco", "lenzuola_sporche", "fermaporta", "chiavi_tecnico", "lassativo"]
const PRANZI := ["pranzo_ragu", "pranzo_cotoletta", "pranzo_riso", "pranzo_tofu"]
const PRANZO_PORTIERE := "pranzo_tofu"
const LETTINO := Vector3(44.55, 0.66 * preload("res://src/nucleo/mondo.gd").SCALA_ALTEZZE, 13.55)   # x, quota, y del ferito steso sul lettino
const ACCANTO_LETTINO := Vector2(45.35, 13.6)
const FUORI_INFERMERIA := Vector2(42.2, 17.2)
const BORSA := Vector2(9.3, 2.05)
const BOTOLA := Vector2(11.75, 35.0)
const META_CORRIDOIO := Vector2(11.9, 19.4)
const FONDO_CORRIDOIO := Vector2(11.9, 32.4)
const FRIGO := Vector2(53.1, 25.05)
const POSE_STESE := ["a_terra", "sdraiato"]

# --- Il tecnico (passi 5–8 e 16): durate in SECONDI VERI (un minuto di gioco ne dura Regole.SECONDI_PER_MINUTO).
# Il tecnico lavora in officina (variante.gd, «officina.tecnico») e scende a piedi dalla scala S4. Misure (REGOLE.md,
# «L'acqua» e «Il buio»; test/collaudo/prova_a_piedi.gd le stampa): dalla saracinesca chiusa al tecnico in centrale
# circa 42 s; ai contatori resta circa 88 s per visita, rivolto al pannello; dal buio alla porta del generatore circa
# 20 s: 1 s per accorgersene, poi la strada (circa 18 m in piano e la scala S4) al suo passo, senza fermarsi.
const SECONDI_BLOCCO_CALDAIE := 3.0    # dalla saracinesca chiusa alle caldaie in blocco: il tecnico parte dall'officina
const VELOCITA_TECNICO := 1.5          # m/s: scende alle caldaie e al generatore di buon passo (il passo è 1,3, la corsa 2,1)
const SECONDI_CALDAIE_GUARDA := 6.0    # in centrale guarda le caldaie ferme, poi va ai contatori
const SECONDI_RIAPRE := 6.0            # ai contatori: riapre la saracinesca,
const SECONDI_SPURGO := 14.0           #   spurga l'aria dal tubo dell'acqua,
const SECONDI_PRESSIONE := 42.0        #   aspetta che torni la pressione guardando il manometro,
const SECONDI_LETTURA := 20.0          #   annota la lettura dei contatori (in tutto 82 s, più qualche passo)
const SECONDI_CALDAIA := 12.0          # riaccende una caldaia (sono due, una alla volta)
const SECONDI_BORSA := 1.5             # riprende la borsa
const SECONDI_REAZIONE_BUIO := 1.0     # al buio il tecnico alza la testa dal carrello, poi parte (nessun'altra attesa)
const SECONDI_QUADRO := 3.0            # al quadro di scambio, prima di riaccendere

var _azioni: RefCounted
var _vista: Node
var _attese: Array = []                # (server) [{ m: minuto di gioco, fai: Callable }]
var _attesa := 0.0
var _cadute: Dictionary = {}           # (server) personaggio → true mentre cade nello scivolo (il rumore si decide all'arrivo)
var _cuochi: Array = []
var _regia := false                    # la simulazione ha la regia (in certe prove della rete c'è una simulazione finta)
var _passaggi_chiusi := false          # (server) portineria e atrio chiusi ai cammini del personale (14:15–15:00)


func _ready() -> void:
	Gioco.iscrivi("via1", self)
	for d in Mondo.routine.get("detenuti", []):
		if d.get("lavoro", "") == "cuoco":
			_cuochi.append(String(d["id"]))
	_vista = Vista.new()
	_vista.name = "Vista"
	_vista.set("via", self)
	add_child(_vista)
	Gioco.giorno_iniziato.connect(_su_giorno)
	Rete.stato_cambiato.connect(_su_stato)
	_regia = Sim.has_signal("ordine_segnale") and Sim.has_method("ordina") and Sim.has_method("persona_da_codice")
	if Gioco.sono_server() and _regia:
		Sim.ordine_segnale.connect(_su_segnale)
		Gioco.perquisito.connect(_su_perquisito)
		Gioco.richiamo.connect(_su_richiamo)
	_collega.call_deferred()


## Tolta la via (una prova dei sistemi di base la toglie), i suoi interagibili se ne vanno con lei.
func _exit_tree() -> void:
	var ia: Node = Gioco.interazioni
	if ia == null:
		return
	for id in ia._registro.keys():
		if String(id).begins_with("via1:"):
			ia.togli(id)
	if Gioco.oggetti and Gioco.oggetti.has_method("_registra_contenitore"):
		Gioco.oggetti.call("_registra_contenitore", "ristoro_frigo")


## Quando tutti i sistemi ci sono: gli interagibili (su tutti i computer) e, sul server, i segnali dei sistemi.
func _collega() -> void:
	_azioni = Azioni.new(self)
	_azioni.call("registra")
	_vista.call("prepara")
	if not Gioco.sono_server() or not _regia:
		return
	var o: Node = Gioco.oggetti
	if o:
		o.preso.connect(_su_preso)
		o.uscito.connect(_su_uscito)
		o.entrato.connect(_su_entrato)
		o.posato.connect(_su_posato)
	if Gioco.porte:
		Gioco.porte.aperta_da.connect(_su_porta_aperta)
	if Gioco.movimenti:
		Gioco.movimenti.finito.connect(_su_movimento_finito)
	if Gioco.interazioni:
		Gioco.interazioni.letto.connect(_su_letto)
	if Gioco.taccuino:
		Gioco.taccuino.scoperto.connect(func(_id: String) -> void: _controlla_indizi())
	if Gioco.giornata:
		Gioco.giornata.a_che_ora(Regole.ORA_CONTROLLO_ATTREZZI, _controllo_attrezzi)
		Gioco.giornata.a_che_ora("14:00", _pranzo_finito)
		Gioco.giornata.a_che_ora("14:30", _effetto_lassativo)
		Gioco.giornata.a_che_ora("15:00", func() -> void: _metti("portiere", null))
		Gioco.giornata.a_che_ora(ORA_PASSAGGI_CHIUSI, _passaggi_portineria.bind(true))
		Gioco.giornata.a_che_ora(ORA_PASSAGGI_APERTI, _passaggi_portineria.bind(false))
		Gioco.giornata.fuori_cambiati.connect(func(f: Array) -> void:
			if not f.is_empty():
				_passo(18))
	_controlla_indizi()


# =====================================================================================================================
# Lettura (tutti)
# =====================================================================================================================

func stato(chiave: String, predefinito: Variant = null) -> Variant:
	var v: Variant = Rete.leggi_stato("via1/" + chiave, predefinito)
	return predefinito if v == null else v


func passi() -> Array:
	var v: Variant = stato("passi", [])
	return v if v is Array else []


func fatto(n: int) -> bool:
	return n in passi()


func acqua_chiusa() -> bool:
	return bool(stato("acqua", false))


func buio() -> bool:
	return bool(Rete.leggi_stato("buio", false))


func ferito() -> String:
	return String(stato("ferito", ""))


func ferito_fase() -> String:
	return String(stato("ferito_fase", ""))


## Il personaggio è steso (a terra per il pugno, o sul lettino), fermo per la via.
func steso(p: String) -> bool:
	var m: Dictionary = Gioco.movimenti.movimento(p) if Gioco.movimenti else {}
	return m.get("tipo") == "fermo" and String(m.get("anim", "")) in POSE_STESE


func in_stanza(p: String, piano: String, stanza: String) -> bool:
	var g := Gioco.giocatore(p)
	if g == null or g.piano() != piano:
		return false
	var q := g.pianta()
	return String(Mondo.stanza(piano, q.x, q.y).get("id", "")) == stanza


func cuochi() -> Array:
	return _cuochi


## La persona della simulazione che sta nella portineria ({} se non c'è nessuno): il portiere o chi lo sostituisce.
func in_portineria() -> Dictionary:
	for pe in Sim.persone:
		if pe.get("tipo") != "agente" or not pe.get("visibile", false) or pe.get("piano") != "pt":
			continue
		var x := float(pe["x"])
		var y := float(pe["y"])
		if x > 46.0 and x < 49.4 and y > 34.0 and y < 38.6:
			return pe
	return {}


# =====================================================================================================================
# Attrezzi del server
# =====================================================================================================================

func _metti(chiave: String, valore: Variant) -> void:
	if Gioco.sono_server():
		Rete.imposta_stato("via1/" + chiave, valore)


func _msg(testo: String, a: String = "", tipo: String = "info") -> void:
	Gioco.messaggio(testo, a, tipo)


func _passo(n: int, testo: String = "", a: String = "") -> void:
	if not Gioco.sono_server() or fatto(n):
		return
	var l := passi().duplicate()
	l.append(n)
	l.sort()
	_metti("passi", l)
	if testo != "":
		_msg(testo, a)
	print("[via1] passo %d (%s) alle %s" % [n, T.PASSI.get(n, ""), Sim.ora()])


func _scopri(id: String, chi: String = "") -> void:
	if Gioco.taccuino:
		Gioco.taccuino.scopri(id, chi)


func _allarme(motivo: String, chi: String = "") -> void:
	print("[via1] allarme: ", motivo)
	if Gioco.giornata:
		Gioco.giornata.allarme(motivo, chi)


func _id(codice: String) -> int:
	return Sim.persona_da_codice(codice)


func _ordina(id: int, passi_: Array, etichetta: String) -> void:
	if id < 0:
		return
	Sim.annulla_ordine(id, etichetta)
	Sim.ordina(id, passi_, PRIORITA, etichetta)


## Ha in corso un ordine della via con quell'etichetta (la pila del server).
func _in_ordine(id: int, etichetta: String) -> bool:
	return etichetta in Sim.persona_id(id).get("pila", [])


## Fra `minuti` minuti di gioco (si annulla con il giorno nuovo).
func _dopo(minuti: float, cosa: Callable) -> void:
	_attese.append({"m": Sim.minuto() + minuti, "fai": cosa})


## Fra `secondi` secondi veri (a velocità normale): le durate del tecnico.
func _dopo_secondi(secondi: float, cosa: Callable) -> void:
	_dopo(secondi / maxf(0.001, Sim.secondi_per_minuto), cosa)


func _segna(p: String, motivo: String, gravita: String, secondi: float) -> void:
	if Gioco.sguardo:
		Gioco.sguardo.segna(p, motivo, gravita, secondi)


# =====================================================================================================================
# Giornata
# =====================================================================================================================

func _su_giorno(_g: int) -> void:
	if not Gioco.sono_server() or not _regia:
		return
	_attese.clear()
	_cadute.clear()
	_passaggi_chiusi = false               # la simulazione è ripartita da capo: le griglie sono quelle della mattina
	for k in Rete.stato.keys():
		if String(k).begins_with("via1/"):
			Rete.imposta_stato(k, null)
	_sposta_pattuglia_sotterraneo()
	_controlla_indizi.call_deferred()


## La pattuglia del sotterraneo (A12) nelle routine fa il giro del corridoio di servizio ed entra ogni mezz'ora nel
## locale del generatore: la via 1 di gen4.js non la prevede (lì sotto ci sono solo la telecamera e l'agente
## dell'isolamento) e con lei la via non si può fare. Qui la si manda di guardia alla baia di carico, al piano terra.
const ORARIO_PATTUGLIA_SOTTERRANEO := [
	{"da": "10:00", "a": "10:20", "compito": {"tipo": "pausa"}},
	{"da": "00:00", "a": "23:59", "compito": {"tipo": "posto", "punto": ["pt", 5.0, 36.0, 90], "fai": "sorveglia la baia di carico", "reagisce": true}},
]


func _sposta_pattuglia_sotterraneo() -> void:
	var id := _id("A12")
	if id < 0:
		return
	Sim.imposta_orario(id, ORARIO_PATTUGLIA_SOTTERRANEO)


## La portineria vuota (passo 17). Nelle routine la portineria è un passaggio del personale: dalla scala S3 e
## dall'atrio alla matricola e al corridoio dell'Ala D (la simulazione passa anche dalla grata fissa dell'inferriata).
## Ci passava, verso le 14:30, la ronda dell'Ala D (A13) che torna dalla pausa, e verso le 14:40 l'agente che va al
## controllo visitatori; dalla S3 all'atrio scendeva chi va alle visite. Dalle 14:15 fino alle 15:00 (il portiere
## torna) nella simulazione la porta fra portineria e matricola, la grata e la porta fra atrio e scala S3 sono chiuse
## al personale (solo ai suoi cammini: le porte del gioco non cambiano): la portineria diventa un vicolo cieco, l'atrio
## non porta più alla S3, e chi deve andare di là fa il giro dalla sala visite o dalla scala S2. Il portiere va e
## viene dal suo posto e dal bagno per l'atrio come sempre. Prova: test/sim/prova_portineria.gd.
const PASSAGGI_PORTINERIA := ["pt:98", "pt:92", "pt:96"]
const ORA_PASSAGGI_CHIUSI := "14:15"
const ORA_PASSAGGI_APERTI := "15:00"


static func chiudi_passaggi_portineria(sim: Node, chiusi: bool) -> void:
	for id in PASSAGGI_PORTINERIA:
		sim.chiudi_porta(id, chiusi, ["agente"])


func _passaggi_portineria(chiusi: bool) -> void:
	if chiusi == _passaggi_chiusi:
		return
	_passaggi_chiusi = chiusi
	chiudi_passaggi_portineria(Sim, chiusi)


func _process(dt: float) -> void:
	if not Gioco.sono_server() or not _regia:
		return
	_attesa -= dt
	if _attesa > 0.0:
		return
	_attesa = 0.25
	if Gioco.giornata and not Gioco.giornata.in_corso():
		return
	var m: float = Sim.minuto()
	for a in _attese.duplicate():
		if m >= float(a["m"]):
			_attese.erase(a)
			(a["fai"] as Callable).call()
	_sincronizza_nascosti()
	_controlla_leva()
	_controlla_tecnico()
	_controlla_pranzo()
	_controlla_infermeria()
	_controlla_carrelli()
	_porte_per_i_carrelli()


## Chi spinge un carrello non ha le mani per aprire le porte: una porta che potrebbe aprire, davanti al carrello o a
## lui, si apre da sé e resta aperta finché passa (la porta della lavanderia sul corridoio, nel passo 14).
func _porte_per_i_carrelli() -> void:
	var e := Gioco.edificio()
	if e == null or Gioco.movimenti == null or Gioco.porte == null:
		return
	for p in Gioco.PERSONAGGI:
		var m: Dictionary = Gioco.movimenti.movimento(p)
		if m.get("tipo") != "spinge":
			continue
		var g := Gioco.giocatore(p)
		var ar: Node3D = Gioco.arredi().trova(String(m.get("arredo", ""))) if Gioco.arredi() else null
		if g == null or ar == null:
			continue
		var punti := [g.pianta(), Mondo.a_pianta(ar.global_position), Mondo.a_pianta(ar.global_position - g.davanti() * -0.7)]
		for q: Vector2 in punti:
			var porta := e.porta_vicina(g.piano(), q.x, q.y, 1.4)
			if porta and porta.tipo in ["d", "bd", "g"] and Gioco.porte.motivo(p, porta.id) == "":
				Gioco.porte.apri(porta.id, 2.0, p)


## Chi è nascosto in un carrello, steso o portato a braccia non fa niente di male: lo sguardo non lo conta.
func _sincronizza_nascosti() -> void:
	if Gioco.sguardo == null or Gioco.movimenti == null:
		return
	for p in Gioco.PERSONAGGI:
		var m: Dictionary = Gioco.movimenti.movimento(p)
		var passivo: bool = bool(m.get("nascosto", false)) or (m.get("tipo") == "fermo" and String(m.get("anim", "")) in POSE_STESE) \
			or (m.get("tipo") == "aggancio" and (m.get("a", {}) as Dictionary).has("persona")) or m.get("tipo") == "linea"
		Gioco.sguardo.nascondi(p, passivo)


# =====================================================================================================================
# Oggetti (passi 1–4, 6–8, 10)
# =====================================================================================================================

func _su_preso(id: String, chi: String) -> void:
	var t: String = Gioco.oggetti.tipo_di(id)
	if t in OGGETTI_TACCUINO:
		_scopri(t, chi)
	match t:
		"fermaporta":
			_scopri("fermaporta_cortile", chi)
			_passo(2, T.M_FERMAPORTA, chi)
		"lassativo":
			_scopri("lassativo_infermeria", chi)
		"chiavi_tecnico":
			_passo(6, T.M_CHIAVI, chi)
		"piede_di_porco":
			if not fatto(1):
				_msg(T.M_LEVA_IN_MANO, chi)


func _su_uscito(id: String, cont: String, chi: String) -> void:
	if id == "piede_di_porco" and cont == "officina_pannello" and chi != "" and Gioco.sguardo:
		_segna(chi, "Hai staccato il piede di porco dal pannello", Gioco.sguardo.RICHIAMO, 2.0)


func _su_entrato(id: String, cont: String, chi: String) -> void:
	var t: String = Gioco.oggetti.tipo_di(id)
	if cont == "scivolo_carrello_arrivo":
		_caduto_nello_scivolo(t)
	elif cont.begins_with("lavanderia_essiccatoio") and t == "piede_di_porco":
		_passo(4, T.M_LEVA_NASCOSTA, chi)
	elif cont == "borsa_tecnico" and t == "chiavi_tecnico" and chi != "":
		_msg("Le chiavi sono di nuovo nella borsa del tecnico.", chi)


func _su_posato(id: String, chi: String) -> void:
	var p: Dictionary = Gioco.oggetti.posto(id)
	if Gioco.oggetti.tipo_di(id) == "fermaporta" and p.get("a") == "porta" and p.get("porta") == "s:7":
		_passo(7, T.M_PORTA_GENERATORE, chi)


## Passo 1: il piede di porco non è più sul pannello ed è fuori dall'officina (in mano a qualcuno fuori, nello scivolo…).
func _controlla_leva() -> void:
	if fatto(1) or Gioco.oggetti == null or not Gioco.oggetti.esiste("piede_di_porco"):
		return
	var p: Dictionary = Gioco.oggetti.posto("piede_di_porco")
	match String(p.get("a", "")):
		"mano", "tasca":
			if not in_stanza(String(p["chi"]), "pt", "officina"):
				_passo(1, T.M_LEVA_FUORI)
		"dentro":
			if p.get("in") != "officina_pannello":
				_passo(1, T.M_LEVA_FUORI)


func _morbido_nel_carrello() -> bool:
	for x in Gioco.oggetti.contenuto("scivolo_carrello_arrivo"):
		if Gioco.oggetti.ha_etichetta(x, "morbido"):
			return true
	return false


## Qualcosa è arrivato nel carrello sotto lo scivolo (passo 3).
func _caduto_nello_scivolo(tipo: String) -> void:
	if not tipo in FERRO:
		return
	if _morbido_nel_carrello():
		if tipo == "piede_di_porco":
			_passo(3, T.M_SCIVOLO_MORBIDO)
	else:
		_msg(T.M_SCIVOLO_RUMORE, "", "avviso")
		_isolamento_al_carrello()


func _isolamento_al_carrello() -> void:
	var id := _id("A5")
	if id < 0 or _in_ordine(id, ET_ISOLAMENTO):
		return
	_ordina(id, [{"vai": ["s", 8.85, 9.45], "velocita": "corsa", "desc": "corre a vedere che cosa è caduto nello scivolo"},
		{"guarda": [8.85, 11.15]}, {"posa": "guarda", "secondi": 1.5}, {"segnale": "carrello"}, {"posa": "guarda", "secondi": 4}], ET_ISOLAMENTO)


## L'agente dell'isolamento è al carrello dello scivolo: si porta via il ferro, e chi ci trova nascosto è scoperto.
func _isolamento_al_carrello_arrivato() -> void:
	for p in Gioco.PERSONAGGI:
		var m: Dictionary = Gioco.movimenti.movimento(p)
		if m.get("tipo") == "aggancio" and (m.get("a", {}) as Dictionary).get("arredo", "") == "scivolo_carrello_arrivo":
			_allarme("L'agente dell'isolamento trova %s nascosto nel carrello sotto lo scivolo." % p, p)
			return
	var presi := []
	for x in Gioco.oggetti.contenuto("scivolo_carrello_arrivo"):
		if Gioco.oggetti.tipo_di(x) in FERRO or Gioco.oggetti.rubato(x):
			presi.append(x)
	for x in presi:
		Gioco.oggetti.sposta(x, {"a": "nessuno"})
	_msg(T.M_SCIVOLO_SEQUESTRO if not presi.is_empty() else T.M_SCIVOLO_NIENTE, "", "avviso" if not presi.is_empty() else "info")


# =====================================================================================================================
# L'acqua e il tecnico (passi 5–8)
# =====================================================================================================================

func saracinesca(chi: String) -> void:
	if acqua_chiusa():
		_metti("acqua", null)
		_msg("Hai riaperto la saracinesca dell'acqua.", chi)
		return
	_metti("acqua", true)
	_msg(T.M_ACQUA_CHIUSA, chi)
	var f := String(stato("tecnico", ""))
	if f == "" or f == "via":
		_dopo_secondi(SECONDI_BLOCCO_CALDAIE, _caldaie_in_blocco)
	elif f in ["caldaie", "borsa"]:
		_tecnico_decidi()          # le caldaie si bloccano di nuovo mentre è lì: torna ai contatori
	# "scende" e "contatori": l'acqua chiusa la trova quando guarda le caldaie o quando ha finito ai contatori


## Le caldaie in blocco chiamano il tecnico: parte a piedi da dov'è (il suo posto in officina; fuori orario l'ingresso)
## e scende dalla S4 alla centrale termica, la apre, posa la borsa e guarda le caldaie.
func _caldaie_in_blocco() -> void:
	var f := String(stato("tecnico", ""))
	if not acqua_chiusa() or not (f == "" or f == "via"):
		return
	_passo(5, T.M_TECNICO_CHIAMATO)
	_metti("tecnico", "scende")
	_ordina(_id("T1"), [{"vai": "centrale.ingresso", "velocita": VELOCITA_TECNICO, "desc": "scende alla centrale termica: le caldaie sono in blocco"},
		{"segnale": "porta_centrale"},
		{"vai": "centrale.borsa", "desc": "posa la borsa"}, {"tieni": ""}, {"segnale": "borsa_posata"},
		{"vai": "centrale.caldaie", "desc": "controlla le caldaie in blocco"}, {"posa": "lavora_in_piedi", "secondi": SECONDI_CALDAIE_GUARDA},
		{"segnale": "caldaie_viste"}], ET_TECNICO)


## In centrale il tecnico guarda le caldaie: senza acqua va ai contatori (ci resta a lungo, rivolto al pannello),
## poi torna a riaccenderle; con l'acqua riprende la borsa e torna in officina.
func _tecnico_decidi() -> void:
	var t := _id("T1")
	if acqua_chiusa():
		_metti("tecnico", "contatori")
		_ordina(t, [{"vai": "contatori.saracinesca", "desc": "va ai contatori a riaprire l'acqua"},
			{"desc": "riapre la saracinesca dell'acqua", "posa": "lavora_in_piedi", "secondi": SECONDI_RIAPRE}, {"segnale": "riapre"},
			{"vai": "contatori.acqua", "desc": "spurga l'aria dal tubo dell'acqua"}, {"posa": "lavora_in_piedi", "secondi": SECONDI_SPURGO},
			{"desc": "aspetta che torni la pressione, con gli occhi sul manometro", "posa": "fermo", "secondi": SECONDI_PRESSIONE},
			{"vai": "contatori.luce", "desc": "annota la lettura dei contatori"}, {"posa": "lavora_in_piedi", "secondi": SECONDI_LETTURA},
			{"segnale": "contatori_fatti"}], ET_TECNICO)
	else:
		_metti("tecnico", "borsa")
		_ordina(t, [{"vai": "centrale.borsa", "desc": "riprende la borsa"}, {"posa": "lavora_in_piedi", "secondi": SECONDI_BORSA},
			{"segnale": "riprende_borsa"}, {"tieni": "borsa"}, {"vai": "centrale.ingresso", "desc": "esce dalla centrale termica"},
			{"segnale": "esce"}] + _ritorno_in_officina(), ET_TECNICO)


## Finito ai contatori: se l'acqua è ancora (o di nuovo) chiusa ricomincia da capo; se no torna in centrale e riaccende
## le caldaie, una alla volta (da est a ovest: la borsa e la porta gli restano alle spalle).
func _tecnico_contatori_fatti() -> void:
	if acqua_chiusa():
		_tecnico_decidi()
		return
	_metti("tecnico", "caldaie")
	_ordina(_id("T1"), [{"vai": "centrale.caldaia_2", "desc": "riaccende le caldaie, una alla volta"},
		{"desc": "riaccende la caldaia 2", "posa": "lavora_in_piedi", "secondi": SECONDI_CALDAIA},
		{"vai": "centrale.caldaia_1", "desc": "riaccende la caldaia 1"}, {"posa": "lavora_in_piedi", "secondi": SECONDI_CALDAIA},
		{"segnale": "caldaie_fatte"}], ET_TECNICO)


## L'ultimo tratto di ogni chiamata: a piedi fino al suo posto in officina (lì il suo giro riprende la sosta che aveva
## lasciato; fuori orario, dall'officina la sua routine lo porta all'ingresso).
func _ritorno_in_officina() -> Array:
	return [{"vai": "officina.tecnico", "desc": "torna in officina"}, {"segnale": "in_officina"}]


func _riprende_borsa() -> void:
	if not "chiavi_tecnico" in Gioco.oggetti.contenuto("borsa_tecnico"):
		_allarme(T.A_CHIAVI, Gioco.oggetti.chi_ha("chiavi_tecnico"))
		return
	Gioco.oggetti.sposta("borsa_tecnico", {"a": "nessuno"})
	_metti("borsa", null)
	_metti("tecnico", "via")
	if fatto(6):
		_passo(8, T.M_TECNICO_VIA)


## Il tecnico che se ne va ("via") torna disponibile quando è di nuovo in officina (segnale "in_officina") o, se
## l'ordine è stato interrotto, appena non ha più ordini della via.
func _controlla_tecnico() -> void:
	if String(stato("tecnico", "")) != "via":
		return
	var t := _id("T1")
	if t >= 0 and not _in_ordine(t, ET_TECNICO):
		_metti("tecnico", null)


# =====================================================================================================================
# Il ferito e l'infermeria (passi 9–10)
# =====================================================================================================================

func pugno(chi: String, bersaglio: String) -> void:
	if ferito() != "" or chi == bersaglio:
		return
	var g := Gioco.giocatore(bersaglio)
	if g == null:
		return
	_metti("ferito", bersaglio)
	_metti("ferito_fase", "steso")
	Gioco.movimenti.libera(bersaglio)
	Gioco.movimenti.blocca(bersaglio, "a_terra", g.global_position, g.rotation.y)
	if Gioco.sguardo:
		_segna(chi, "Hai colpito un detenuto", Gioco.sguardo.ALLARME, 1.5)
		var q := g.pianta()
		Gioco.sguardo.aggiungi_luogo("via1_ferito", g.piano(), q.x, q.y, 1.4, Gioco.sguardo.ALLARME, "Sei accanto a un detenuto steso a terra")
	_msg(T.M_PUGNO % bersaglio)


func alzati(chi: String) -> void:
	if chi != ferito() or not steso(chi):
		return
	var f := ferito_fase()
	if f == "steso":
		Gioco.movimenti.libera(chi)
		_metti("ferito", null)
		_metti("ferito_fase", null)
		if Gioco.sguardo:
			Gioco.sguardo.togli_luogo("via1_ferito")
	elif f == "lettino":
		Gioco.movimenti.libera(chi, Mondo.a_mondo("pt", ACCANTO_LETTINO.x, ACCANTO_LETTINO.y, 0.02), Mondo.rot_y(90.0))


func stenditi(chi: String) -> void:
	if chi != ferito() or ferito_fase() != "lettino" or steso(chi):
		return
	Gioco.movimenti.blocca(chi, "sdraiato", Mondo.a_mondo("pt", LETTINO.x, LETTINO.z, LETTINO.y), Mondo.rot_y(270.0))


## La via ha qualcosa da dire con gli agenti («via1:agenti»): la scelta del ferito alle docce, o la lamentela sul
## frigorifero della sala ristoro finché non è nel taccuino. Se no, con gli agenti si chiacchiera (Gioco.chiacchiere).
## Su tutti i computer (legge solo lo stato condiviso).
func dialogo_agente(chi: String) -> bool:
	if ferito_fase() == "steso" and chi != ferito():
		return true
	return Gioco.chiacchiere == null or Gioco.taccuino == null or not Gioco.taccuino.e_scoperto("frigo_ristoro")


## Anche nei dialoghi della via l'agente si ferma a parlare (con i limiti delle chiacchiere).
func _ferma_agente(chi: String, pid: int) -> void:
	if Gioco.chiacchiere and pid >= 0:
		Gioco.chiacchiere.ferma(chi, pid)


func parla_agente(chi: String, pid: int) -> void:
	var pe: Dictionary = Sim.persona_id(pid)
	var nome := String(pe.get("nome", "L'agente"))
	_ferma_agente(chi, pid)
	if ferito_fase() == "steso" and chi != ferito():
		Gioco.interazioni.scegli(chi, "%s: «Che c'è?»" % nome, ["Niente, scusi.", T.FRASE_DOCCIA], func(i: int) -> void:
			if i == 1:
				_riferito(chi, pid))
		return
	_frase(chi, "agenti", nome, T.AGENTI, ["frigo_ristoro"])


## Una frase a turno da una lista [[id indizio, testo], …] (o di soli testi): la dice e la scrive nel taccuino.
func _frase(chi: String, chiave: String, chi_parla: String, lista: Array, indizi: Array = []) -> void:
	var n := int(stato("frase/" + chiave, 0))
	_metti("frase/" + chiave, n + 1)
	var voce: Variant = lista[n % lista.size()]
	var testo := String(voce[1]) if voce is Array else String(voce)
	Gioco.interazioni.dici(chi, chi_parla, testo)
	if voce is Array:
		_scopri(String(voce[0]), chi)
	for i in indizi:
		_scopri(String(i), chi)


func _riferito(chi: String, pid: int) -> void:
	if ferito_fase() != "steso":
		return
	var f := ferito()
	var g := Gioco.giocatore(f)
	if g == null:
		return
	var nome := String(Sim.persona_id(pid).get("nome", "L'agente"))
	_scopri("agente_doccia", chi)
	Gioco.interazioni.dici(chi, nome, "«Vado a vedere. Tu stai lontano.»")
	_metti("ferito_fase", "detto")
	if Gioco.sguardo:
		Gioco.sguardo.togli_luogo("via1_ferito")
	var q := g.pianta()
	var meta := _punto_raggiungibile(pid, g.piano(), q)
	_metti("portatore", pid)
	_ordina(pid, [{"vai": [g.piano(), meta.x, meta.y], "velocita": "corsa", "desc": "corre a vedere chi si è fatto male"},
		{"guarda": [q.x, q.y]}, {"posa": "guarda", "secondi": 1.5}, {"segnale": "raccoglie"}, {"tieni": "persona"},
		{"vai": ["pt", 45.4, 14.7], "desc": "porta un detenuto in infermeria"}, {"guarda": [LETTINO.x, LETTINO.z]},
		{"tieni": ""}, {"segnale": "sul_lettino"}], ET_PORTA)


## Un punto accanto a q dove la persona può arrivare (prova quattro lati).
func _punto_raggiungibile(pid: int, piano: String, q: Vector2) -> Vector2:
	var pe: Dictionary = Sim.persona_id(pid)
	for d in [Vector2(0.7, 0), Vector2(0, 0.7), Vector2(-0.7, 0), Vector2(0, -0.7)]:
		var r: Array = Sim.percorso(String(pe.get("piano", piano)), float(pe.get("x", 0.0)), float(pe.get("y", 0.0)), piano, q.x + d.x, q.y + d.y)
		if not r.is_empty():
			return q + d
	return q + Vector2(0.7, 0)


func _sul_lettino() -> void:
	var f := ferito()
	if f == "" or ferito_fase() != "portato":
		return
	Gioco.movimenti.blocca(f, "sdraiato", Mondo.a_mondo("pt", LETTINO.x, LETTINO.z, LETTINO.y), Mondo.rot_y(270.0))
	if Gioco.zone:
		Gioco.zone.imposta_classe(f, "pt", "infermeria", Gioco.zone.PERMESSO, "Ti hanno portato in infermeria: finché il medico non ti rimanda in sezione ci puoi stare")
	_metti("ferito_fase", "lettino")
	_passo(9, T.M_PORTATO % f)
	_ordina(_id("M1"), [{"vai": "infermeria.lettino", "desc": "visita il detenuto"}, {"guarda": [LETTINO.x, LETTINO.z]},
		{"posa": "lavora_in_piedi", "secondi": 5}, {"segnale": "ghiaccio"},
		{"vai": ["pt", 51.0, 20.7], "desc": "va a prendere il ghiaccio in degenza"}, {"guarda": 0}, {"posa": "lavora_in_piedi", "secondi": 9},
		{"vai": "infermeria.lettino", "desc": "torna con il ghiaccio"}, {"guarda": [LETTINO.x, LETTINO.z]}, {"segnale": "tornato"},
		{"posa": "lavora_in_piedi", "secondi": 4}, {"segnale": "dimetti"}], ET_MEDICO)


func _dimetti() -> void:
	var f := ferito()
	if f == "" or ferito_fase() != "lettino":
		return
	Gioco.movimenti.libera(f, Mondo.a_mondo("pt", FUORI_INFERMERIA.x, FUORI_INFERMERIA.y, 0.02), Mondo.rot_y(90.0))
	if Gioco.zone:
		Gioco.zone.togli_classe(f, "pt", "infermeria")
	if Gioco.sguardo:
		Gioco.sguardo.togli_segno(f, "Sei in piedi in infermeria")
	_metti("ferito_fase", "dimesso")
	_msg(T.M_DIMESSO % f)
	if Gioco.oggetti.ha(f, "lassativo") != "":
		_passo(10)


## Il ferito in piedi in infermeria: chi lo vede lo richiama (il medico chiama un agente).
func _controlla_infermeria() -> void:
	if ferito_fase() != "lettino" or Gioco.sguardo == null:
		return
	var f := ferito()
	if not steso(f) and in_stanza(f, "pt", "infermeria"):
		_segna(f, "Sei in piedi in infermeria", Gioco.sguardo.RICHIAMO, 0.6)


## Il ferito visto in piedi in infermeria: è il medico che lo vede, e il richiamo lo fa lui, lì: gli toglie quello che
## ha preso e lo rimanda in sezione (riaccompagnato in sala comune), invece di aspettare un agente da lontano.
func _su_richiamo(p: String, _agente: int, motivo: String) -> void:
	if p != ferito() or ferito_fase() != "lettino" or motivo != "Sei in piedi in infermeria":
		return
	if Gioco.sguardo:
		Gioco.sguardo.annulla_richiamo(p)
		Gioco.sguardo.togli_segno(p, motivo)
	var tolti: Array = Gioco.oggetti.sequestra(p)
	if Gioco.zone:
		Gioco.zone.togli_classe(p, "pt", "infermeria")
	_metti("ferito_fase", "cacciato")
	Sim.annulla_ordine(_id("M1"), ET_MEDICO)
	if Gioco.giornata:
		Gioco.giornata.riporta_al_punto_di_partenza(p)
	_msg("Il medico ti ha visto in piedi: %s e ti rimanda in sezione." % ("ti toglie quello che hai preso" if not tolti.is_empty() else "ti rimprovera"), p, "avviso")


func _su_perquisito(p: String, _agente: int, _sequestrati: Array) -> void:
	if p == ferito() and ferito_fase() == "lettino":
		if Gioco.zone:
			Gioco.zone.togli_classe(p, "pt", "infermeria")
		_metti("ferito_fase", "cacciato")
		Sim.annulla_ordine(_id("M1"), ET_MEDICO)


# =====================================================================================================================
# Indizi e pranzo (passi 11–12)
# =====================================================================================================================

func parla_portineria(chi: String) -> void:
	var pe := in_portineria()
	if pe.is_empty():
		return
	_ferma_agente(chi, int(pe.get("id", -1)))
	if String(pe.get("codice", "")) == "A4":
		_frase(chi, "portiere", "Il portiere", T.PORTIERE, ["portiere_vegano"])
	else:
		_frase(chi, "sostituto", String(pe.get("nome", "L'agente di turno")), T.SOSTITUTO)


func parla_cuoco(chi: String) -> void:
	_frase(chi, "cuoco", "Il cuoco", T.CUOCO, ["frigo_ristoro"])


func parla_anziano(chi: String) -> void:
	_frase(chi, "anziano", "Un detenuto anziano", T.ANZIANO)


func leggi(chi: String, id_testo: String) -> void:
	var c: Variant = (T as GDScript).get_script_constant_map().get(id_testo, {})
	var t: Dictionary = c if c is Dictionary else {}
	if t.is_empty():
		return
	Gioco.interazioni.mostra_testo(chi, String(t["titolo"]), String(t["testo"]), "via1:" + id_testo)


const INDIZI_DEI_TESTI := {"via1:FOGLIO_GUASTI": ["foglio_guasti", "tecnico_officina", "tecnico_contatori"],
	"via1:TARGA_GENERATORE": ["targa_generatore"], "via1:CARTELLO_LAVORANTI": ["cartello_lavoranti"],
	"via1:CARTELLO_PAUSA": ["portiere_vegano"], "via1:REGOLAMENTO": ["lassativo_infermeria"],
	"via1:SCRITTA_BOTOLA": ["botola_cunicolo"]}


func _su_letto(chi: String, id: String, _titolo: String, _testo: String) -> void:
	for i in INDIZI_DEI_TESTI.get(id, []):
		_scopri(String(i), chi)


func _controlla_indizi() -> void:
	if Gioco.taccuino and Gioco.taccuino.e_scoperto("portiere_vegano") and Gioco.taccuino.e_scoperto("frigo_ristoro"):
		_passo(11)


## Il frigorifero della sala ristoro: 0 apre o mette la dose o mostra i pranzi, 1 chiude.
func frigo(chi: String, indice: int) -> void:
	var o: Node = Gioco.oggetti
	if indice == 1:
		o.apri_contenitore("ristoro_frigo", false)
		return
	if not o.aperto("ristoro_frigo"):
		o.apri_contenitore("ristoro_frigo", true)
		return
	var dentro := pranzi_nel_frigo()
	if o.ha(chi, "lassativo") == "" or dentro.is_empty():
		Gioco.interazioni.mostra_testo(chi, T.PRANZI_FRIGO["titolo"], T.PRANZI_FRIGO["testo"])
		return
	var nomi := dentro.map(func(x: String) -> String: return o.nome(x))
	Gioco.interazioni.scegli(chi, "In quale pranzo metti la dose?", nomi, func(i: int) -> void:
		if i >= 0 and i < dentro.size():
			metti_dose(chi, String(dentro[i])))


func pranzi_nel_frigo() -> Array:
	return Gioco.oggetti.contenuto("ristoro_frigo").filter(func(x: String) -> bool: return x in PRANZI)


func metti_dose(chi: String, pranzo: String) -> void:
	var lid: String = Gioco.oggetti.ha(chi, "lassativo")
	if lid == "" or not pranzo in pranzi_nel_frigo():
		return
	Gioco.oggetti.sposta(lid, {"a": "nessuno"})
	_metti("dose", pranzo)
	_msg(T.M_DOSE % Gioco.oggetti.con_articolo(pranzo), chi)
	if pranzo == PRANZO_PORTIERE:
		_passo(12)


## Dalle 13:00 il portiere va in sala ristoro: quando arriva al frigorifero prende il suo pranzo (il tofu). Se non ci
## arriva entro le 13:40 lo si dà per preso.
func _controlla_pranzo() -> void:
	if stato("pranzo", "") != "":
		return
	var m := fmod(Sim.minuto(), 1440.0)
	if m < 13 * 60:
		return
	var id := _id("A4")
	var pe: Dictionary = Sim.persona_id(id)
	var arrivato: bool = pe.get("piano") == "p1" and Vector2(float(pe.get("x", 0)), float(pe.get("y", 0))).distance_to(FRIGO) < 1.6
	if not arrivato and m < 13 * 60 + 40:
		return
	_metti("pranzo", "preso")
	if PRANZO_PORTIERE in pranzi_nel_frigo():
		Gioco.oggetti.sposta(PRANZO_PORTIERE, {"a": "persona", "id": id} if arrivato else {"a": "nessuno"})
	var dose := String(stato("dose", ""))
	if dose == PRANZO_PORTIERE:
		_metti("effetto", "portiere")
		Sim.aggiungi_orario(id, {"da": "14:30", "a": "15:00", "compito": {"tipo": "posto", "luogo": "atrio.bagno", "anim": "fermo",
			"fai": "è chiuso in bagno", "reagisce": false}})
	elif dose != "":
		_metti("effetto", "altro")


func _pranzo_finito() -> void:
	if Gioco.oggetti.posto(PRANZO_PORTIERE).get("a") == "persona":
		Gioco.oggetti.sposta(PRANZO_PORTIERE, {"a": "nessuno"})


func _effetto_lassativo() -> void:
	match String(stato("effetto", "")):
		"portiere":
			_metti("tracce", true)
			_metti("portiere", "bagno")
			_msg(T.M_LASSATIVO_EFFETTO)
		"altro":
			_metti("fallita", "pranzo")
			_msg(T.M_PRANZO_SBAGLIATO, "", "avviso")
			get_tree().create_timer(4.0).timeout.connect(func() -> void:
				if Gioco.giornata and Gioco.giornata.in_corso() and stato("fallita", "") == "pranzo":
					Gioco.giornata.chiudi_giornata(T.M_PRANZO_SBAGLIATO))


func _controllo_attrezzi() -> void:
	if Gioco.oggetti.posto("piede_di_porco").get("in", "") == "officina_pannello":
		return
	_metti("controllo", true)
	if Gioco.sguardo:
		Gioco.sguardo.perquisizioni_attive = true
	_msg(T.M_CONTROLLO_ATTREZZI, "", "avviso")
	_ordina(_id("K1"), [{"vai": "officina.pannello", "desc": "controlla il pannello degli attrezzi"}, {"posa": "guarda", "secondi": 8}], ET_CAPO)


# =====================================================================================================================
# La botola e lo scivolo (passi 13–14)
# =====================================================================================================================

func leva_botola(chi: String) -> void:
	var b := String(stato("botola", ""))
	if b == "forzata" or Gioco.inventario(chi).get("mano", "") != "piede_di_porco":
		return
	var a5 := _id("A5")
	if b == "":
		_metti("botola", "smossa")
		_msg(T.M_BOTOLA_RUMORE, "", "avviso")
		_isolamento_alla_botola(META_CORRIDOIO, "passo")
	elif _in_ordine(a5, ET_ISOLAMENTO):
		# l'agente è ancora in giro: un altro stridio lo fa venire fino in fondo
		_msg(T.M_BOTOLA_RUMORE, "", "avviso")
		_isolamento_alla_botola(FONDO_CORRIDOIO, "corsa")
	else:
		_metti("botola", "forzata")
		Gioco.porte.sblocca("s:botola")
		if Gioco.sguardo:
			Gioco.sguardo.aggiungi_luogo("via1_botola", "s", BOTOLA.x, BOTOLA.y, 1.5, Gioco.sguardo.ALLARME, "Sei accanto alla botola forzata")
		_passo(13, T.M_BOTOLA_FORZATA)


func _isolamento_alla_botola(meta: Vector2, velocita: String) -> void:
	_ordina(_id("A5"), [{"vai": ["s", meta.x, meta.y], "velocita": velocita, "desc": "esce a vedere da dove viene il rumore"},
		{"guarda": 90}, {"posa": "guarda", "secondi": 10}], ET_ISOLAMENTO)


func buttati(chi: String) -> void:
	var e := Gioco.edificio()
	if e == null or not Gioco.movimenti.movimento(chi).is_empty() or Gioco.inventario(chi).get("mano", "") != "":
		return
	_cadute[chi] = true            # se fa rumore si decide all'arrivo (_su_movimento_finito)
	var carrello: Node3D = Gioco.arredi().trova("scivolo_carrello_arrivo")
	var giu: Vector3 = carrello.global_position + Vector3.UP * (0.45 * Mondo.SCALA_ALTEZZE) if carrello else e.punto("carrello_scivolo")
	Gioco.movimenti.porta_lungo(chi, [e.punto("scivolo_bocca_pt"), e.punto("scivolo_dentro_pt"), e.punto("scivolo_arrivo") + Vector3.UP * 0.6, giu],
		1.6, "cade", "accovacciato")


func _su_movimento_finito(p: String, tipo: String) -> void:
	if tipo == "linea" and _cadute.has(p):
		# conta quello che c'è nel carrello quando ci si arriva, non quando ci si butta: le lenzuola buttate un attimo
		# prima (cadono in 1,2 s, una persona in 1,6 s) sono già lì
		var rumore := not _morbido_nel_carrello()
		_cadute.erase(p)
		Gioco.movimenti.aggancia(p, {"arredo": "scivolo_carrello_arrivo", "alza": [0.0, 0.35 * Mondo.SCALA_ALTEZZE, 0.0]}, "accovacciato", true)
		if rumore:
			_msg("%s cade nel carrello sotto lo scivolo con un tonfo: senza niente di morbido si è sentito." % p, "", "avviso")
			_isolamento_al_carrello()
		else:
			_msg("%s è caduto sul morbido, nel carrello sotto lo scivolo." % p, p)


## Passo 14: C e D sono in fondo al corridoio (pianerottolo della S4 o locale del generatore).
func _controlla_carrelli() -> void:
	if fatto(14):
		return
	for p in ["C", "D"]:
		if not (in_stanza(p, "s", "pian_s4") or in_stanza(p, "s", "generatore")):
			return
	_passo(14, T.M_CARRELLI)


# =====================================================================================================================
# Il buio e il tecnico (passi 15–16)
# =====================================================================================================================

func valvola(chi: String) -> void:
	var chiusa := not bool(stato("valvola", false))
	_metti("valvola", true if chiusa else null)
	_msg("Hai chiuso la valvola del gasolio." if chiusa else "Hai riaperto la valvola del gasolio.", chi)


func quadro(chi: String) -> void:
	var sul_generatore := not bool(stato("scambio", false))
	_metti("scambio", true if sul_generatore else null)
	if sul_generatore:
		if bool(stato("valvola", false)):
			_fai_buio()
		else:
			_metti("generatore", true)
			_msg(T.M_GENERATORE_ACCESO, chi)
	else:
		if bool(stato("generatore", false)):
			_metti("generatore", null)
			_msg(T.M_GENERATORE_SPENTO, chi)
		if buio():
			Rete.imposta_stato("buio", null)
			_msg("Il quadro è di nuovo sulla rete: la luce torna.", chi)


func _fai_buio() -> void:
	Rete.imposta_stato("buio", true)
	_passo(15, T.M_BUIO)
	_tecnico_al_generatore()


## Al buio il tecnico scende subito dall'officina al generatore (scala S4: la porta del generatore è in fondo alle
## scale): il tempo di accorgersi che il generatore non è partito (SECONDI_REAZIONE_BUIO, dentro l'ordine: lo conta la
## simulazione) e poi a piedi, al suo passo come quando scende alle caldaie (VELOCITA_TECNICO). Nessun'altra attesa:
## il tempo che i giocatori hanno è quello della sua strada.
func _tecnico_al_generatore() -> void:
	if not buio() or String(stato("tecnico", "")) == "steso":
		return
	_metti("tecnico", "generatore")
	_msg(T.M_TECNICO_SCENDE)
	_ordina(_id("T1"), [{"posa": "guarda", "secondi": SECONDI_REAZIONE_BUIO, "desc": "si accorge del buio: il generatore non è partito"},
		{"vai": "generatore.fuori", "velocita": VELOCITA_TECNICO, "desc": "scende a controllare il generatore"},
		{"vai": "generatore.dentro"}, {"vai": "generatore.quadro", "desc": "controlla il quadro di scambio"},
		{"posa": "lavora_in_piedi", "secondi": SECONDI_QUADRO}, {"segnale": "riaccende"}] + _ritorno_in_officina(), ET_TECNICO)


func colpisci_tecnico(chi: String) -> void:
	if String(stato("tecnico", "")) != "generatore" or Gioco.inventario(chi).get("mano", "") != "piede_di_porco":
		return
	var t := _id("T1")
	Sim.annulla_ordine(t, ET_TECNICO)
	Sim.stendi(t, 0)
	_metti("tecnico", "steso")
	var pe: Dictionary = Sim.persona_id(t)
	if Gioco.sguardo:
		_segna(chi, "Hai colpito il tecnico", Gioco.sguardo.ALLARME, 2.0)
		Gioco.sguardo.aggiungi_luogo("via1_tecnico", String(pe.get("piano", "s")), float(pe.get("x", 0)), float(pe.get("y", 0)), 1.3,
			Gioco.sguardo.ALLARME, "Sei accanto al tecnico steso a terra")
	_passo(16, T.M_TECNICO_STESO)


# =====================================================================================================================
# Portineria (passo 17)
# =====================================================================================================================

func _su_porta_aperta(id: String, chi: String) -> void:
	if id == "pt:botola":
		var pe := in_portineria()
		if not pe.is_empty() and _osserva(pe):
			_allarme(T.A_PORTINERIA % String(pe.get("nome", "un agente")), chi)
			return
		_passo(17, T.M_BOTOLA_PORTINERIA)


## La persona conta come osservatore (le prove possono spegnere gli sguardi con Gioco.sguardo.filtro_osservatori).
func _osserva(pe: Dictionary) -> bool:
	var f: Callable = Gioco.sguardo.filtro_osservatori if Gioco.sguardo else Callable()
	if not f.is_valid():
		return true
	return bool(f.call({"tipo": "agente", "id": int(pe.get("id", -1)), "nodo": null, "nome": pe.get("nome", ""), "piano": pe.get("piano", ""),
		"x": float(pe.get("x", 0.0)), "y": float(pe.get("y", 0.0)), "dir": float(pe.get("dir", 0.0)), "portata": Regole.VISTA_AGENTE_METRI,
		"apertura": Regole.VISTA_AGENTE_GRADI, "ronda": false}))


# =====================================================================================================================
# Segnali della regia
# =====================================================================================================================

func _su_segnale(id: int, etichetta: String, nome: String) -> void:
	match etichetta:
		ET_TECNICO:
			match nome:
				"porta_centrale":
					Gioco.porte.tieni_aperta("s:0", true)
				"borsa_posata":
					Gioco.oggetti.sposta("borsa_tecnico", {"a": "terra", "pos": Mondo.a_mondo("s", BORSA.x, BORSA.y, 0.0), "rot": Mondo.rot_y(90.0)})
					_metti("borsa", true)
					_metti("tecnico", "caldaie")
				"caldaie_viste", "caldaie_fatte":
					_tecnico_decidi()
				"riapre":
					_metti("acqua", null)
				"contatori_fatti":
					_tecnico_contatori_fatti()
				"riprende_borsa":
					_riprende_borsa()
				"esce":
					Gioco.porte.tieni_aperta("s:0", false)
				"in_officina":
					if String(stato("tecnico", "")) == "via":
						_metti("tecnico", null)
				"riaccende":
					if String(stato("tecnico", "")) == "generatore":
						# trova la valvola chiusa o il quadro sul generatore: riaccende e dà l'allarme; se qualcuno ha già
						# rimesso tutto a posto, non trova niente e se ne va
						if bool(stato("valvola", false)) or bool(stato("scambio", false)):
							Rete.imposta_stato("buio", null)
							_metti("valvola", null)
							_metti("scambio", null)
							_allarme(T.A_GENERATORE)
						else:
							_metti("tecnico", "via")
		ET_ISOLAMENTO:
			if nome == "carrello":
				_isolamento_al_carrello_arrivato()
		ET_PORTA:
			if nome == "raccoglie" and ferito_fase() == "detto":
				Gioco.movimenti.aggancia(ferito(), {"persona": id}, "portato")
				_metti("ferito_fase", "portato")
			elif nome == "sul_lettino":
				_sul_lettino()
		ET_MEDICO:
			match nome:
				"ghiaccio":
					if ferito_fase() == "lettino":
						_msg(T.M_GHIACCIO, ferito())
				"dimetti":
					_dimetti()


func _su_stato(chiave: String, valore: Variant) -> void:
	if chiave == "via1/passi" and valore is Array:
		for n in valore:
			passo_fatto.emit(int(n))
