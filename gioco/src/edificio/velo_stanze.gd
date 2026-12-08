extends Node
## VeloStanze (Gioco.velo) — le stanze in cui non si è (REGOLE.md e ARCHITETTURA.md, «Le stanze in cui non si è»).
## Lo crea Partita su ogni computer (partita.gd, SISTEMI: nodo Partita/Regole/VeloStanze), ma lavora solo dove c'è uno
## schermo: è disegno, tutto locale, secondo dove sta il personaggio che controllo QUI (Gioco.mio(), cambia con Tab).
## Regole, simulazione, rete e suoni non se ne accorgono: gli agenti continuano a vedere, i rumori a sentirsi, e
## Sim.persone (visibile compreso) resta com'è.
##
## LA MIA STANZA è quella di piante.json (<piano>.stanze) che contiene il mio personaggio sul suo piano
## (Giocatore.piano(): quello dei piedi, lo stesso della vista; sulle scale cambia a 0,6 m sotto il pavimento di sopra).
## Corridoi, nodi, ballatoi e cortile sono stanze come le altre. Dove due stanze si sovrappongono vince la più piccola,
## come in Mondo.stanza (l'ufficio del comandante sul tetto basso, le altane sui tetti, la scala S3 nei bagni del primo
## piano). Le trombe delle scale e il montacarichi (la stanza dove arriva un collegamento con lo stesso id su più piani:
## s1, s2, s3, s4, mc) sono una stanza sola per tutti i piani, chiave "tromba:<id>": chi è sulle stesse scale si vede
## anche un piano sopra o sotto; sui tetti il casotto di S1, S2 e S3, che le piante non hanno fra le stanze, è la tromba
## con il rettangolo del piano di sotto. Sulla soglia di una porta la stanza cambia a metà del vano, con ISTERESI metri di
## tolleranza (fermi sul filo non si sfarfalla). Nel cunicolo (più di SOTTO_IL_PAVIMENTO sotto il pavimento del
## sotterraneo) la stanza è "cunicolo": niente veli (il cunicolo non ha stanze) e nessun NPC. Fuori da ogni stanza (un
## pozzo, la strada) la stanza è "": tutto il piano velato, nessun NPC.
##
## LE PERSONE DELLA SIMULAZIONE (i corpi di Popolazione: detenuti, agenti, personale, visitatori) si disegnano solo se
## stanno nella mia stanza, oppure sulla soglia di un suo passaggio (porte, porte a sbarre, cancelli, serrande e varchi
## di piante.json → aperture, tipi PASSAGGI): fino a SOGLIA metri oltre il filo del muro, per la larghezza del vano più
## SOGLIA_LATO per parte, e per le porte piene (PIENE) solo se sono aperte o si stanno aprendo. Si guarda il punto del
## corpo disegnato (i piedi). Sempre visibili, su ogni computer e con quello che ogni computer sa (ECCEZIONI):
##   - chi ha appena detto qualcosa a un giocatore: l'evento &"messaggio" con «chi» = il suo nome (le battute delle
##     chiacchiere e della via, «Fermo lì!» del richiamo, «… ti perquisisce», la frase del rimprovero) o il fumetto del
##     rimprovero (&"scena_fumetto" con «per»): per FRASE_SECONDI (il fumetto per la sua durata), e comunque finché quel
##     giocatore è richiamato, perquisito o rimproverato (la fase dello stato "sguardo/<P>");
##   - un agente che corre (posa «corri»: nel gioco gli agenti corrono solo quando inseguono un richiamato, vanno a
##     vedere un rumore — che fanno solo i giocatori — o la via li manda di corsa), e per CORSA_RESTA secondi dopo.
##   Non c'è: la pattuglia mandata a spegnere la radio o la tv (ci va a passo di ronda e chi è stato mandato lo sa solo
##   il server: Gioco.distrazioni._mandati); senza dati nuovi in rete i client non possono saperlo.
## Gli altri giocatori sono Giocatori, non corpi di Popolazione: si vedono sempre, con i nomi.
##
## LE GRATE: una stanza in cui non sono si vede come se ci fossi dentro (niente velo, le sue persone si disegnano con
## quello che hanno in mano, l'ombra e il fumetto) se la guardo attraverso una GRATA, cioè un'apertura di piante.json
## fra la mia stanza e quella, sullo stesso piano, che lascia passare lo sguardo all'altezza degli occhi:
##   - SBARRE: porte a sbarre (bd: i cancelli delle celle, le porte a sbarre) e cancelli (g: scorrevoli, cancellate,
##     l'inferriata della portineria), aperti o chiusi;
##   - VETRI: le finestre con l'inferriata (w: le inferriate sui corridoi, le finestre dei muri esterni che danno sul
##     cortile o sul tetto basso, la grata del posto agente dell'isolamento) e i vetri blindati (gl), se il davanzale
##     (Muri: quote_inferriata, FINESTRE, VETRO) sta sotto OCCHI: non le inferriate alte di docce e spogliatoio.
## Le porte piene (d), anche a vetri e anche aperte, le serrande, le porte del montacarichi (r) e i varchi (o) no: di lì
## si vede solo chi sta sulla soglia, come prima. Vale nei due versi (dal corridoio la stanza, dalla stanza il corridoio;
## dalla cella la sala comune). LA GUARDO se sto nella stanza dall'altra parte della grata (la mia stanza vera, con la
## sua isteresi), sul suo piano, entro GRATA_DISTANZA metri dal filo del muro, di lato al più GRATA_LATO metri oltre il
## bordo del vano più quanto sono lontano dal muro (un cono di 45° per parte) e se la linea dai piedi al vano (al suo
## punto più vicino, GRATA_BORDO dentro i lati, o al centro, sulla mezzeria del muro) non attraversa muri della pianta.
## Non contano né il verso del corpo né la rotazione della vista. Una stanza rivelata resta tale finché non esco dalla
## zona allargata di GRATA_ISTERESI (più lontano e più di lato); il suo velo si scioglie e torna con la DISSOLVENZA di
## quando si cambia stanza (dopo un salto subito, e il conto riparte senza isteresi). Il conto si fa solo sulle grate del
## mio piano (quella di un altro piano non rivela niente), al più ogni GRATA_OGNI secondi e solo se mi sono mosso di
## GRATA_MOSSA o ho cambiato stanza: qualche rettangolo e qualche segmento, niente allocazioni.
## «Come se ci fossi dentro» vale per il velo e per chi si disegna: si toglie il velo della stanza sul mio piano e si
## disegna chi sta nei suoi pezzi di quel piano o sulle soglie dei suoi passaggi (con le stesse regole della mia).
## stanza_mia() resta la stanza in cui sono davvero: gli aloni (aloni.gd) restano lì; il cursore (puntatore.gd) segue
## si_vede() e prende anche le persone delle stanze rivelate.
## Non si tocca `visible` (le regole lo leggono): Popolazione (popolazione.gd, _strato) chiede si_vede_corpo() per ogni
## corpo a ogni fotogramma e a chi non si vede mette lo strato di resa NASCOSTO (0: nessuna telecamera lo disegna) al
## posto di Visibilita.CONTENUTO[piano]. Con il corpo spariscono quello che ha in mano (VistaInMano prende lo strato del
## corpo), la sua ombra di contatto (ombre.gd la disegna con lo strato del corpo), il fumetto (fumetti.gd lo disegna
## solo se la telecamera disegna il corpo) e il cono di debug (sguardo_coni.gd chiede si_vede). Mappa e minimappa non
## mostrano le persone della simulazione.
##
## IL VELO: ogni stanza del mio piano che non è la mia è coperta da un rettangolo orizzontale lattiginoso alla quota
## Mondo.TAGLIO_ISOMETRICA (+ SOPRA_TAGLIO) sopra il pavimento, dove la vista taglia i muri: da una telecamera di sbieco
## il rettangolo copre proprio l'interno della stanza visto dall'apertura in alto. È rientrato fino alla faccia dei muri
## che stanno sul suo bordo (mezzo muro, misurato sui muri di piante.json), così le teste dei muri restano nitide e
## disegnano la pianta. I vuoti fra un piano e l'altro (la sala comune vista dai ballatoi, il cortile visto dal primo
## piano e dai tetti, il tetto basso visto dai tetti: zone VUOTI e, sui tetti, VUOTI_TETTI) sono velati alla quota del
## pavimento (+ SOPRA_VUOTO), sempre, tranne quello su cui sto (la scala del blocco celle passa nel vuoto della sala
## comune). Non illuminato, traslucido, senza ombre, senza scrivere la profondità, disegnato dopo l'edificio e gli altri
## trasparenti (render_priority PRIORITA): COLORE, COLORE_BUIO (Stile.buio()) e OPACITA qui sotto. Cambiando stanza il
## velo della stanza dove entro si scioglie e quello della stanza che lascio torna in DISSOLVENZA secondi; cambiando
## piano o personaggio, o con un salto (rimprovero, teletrasporto), tutto subito. Un MultiMesh per piano (un'istanza
## per pezzo di stanza, quanto è velata in INSTANCE_CUSTOM.r, src/edificio/velo_stanze.gdshader) e si mostra solo
## quello del mio piano: una chiamata di disegno. Strato di resa STRATO_VELI (il 20): una telecamera che non vuole i
## veli lo toglie dalla sua cull_mask.
##
## ATTIVO solo nella partita vera: la scena corrente, con uno schermo, con il SceneTree normale (non uno script di prova
## lanciato con -s) e senza «--senza-velo» fra gli argomenti; nelle prove e negli strumenti di foto è spento finché non
## lo si accende (attivo = true). attivo = false rimette tutto com'era (strati dei corpi, niente veli).
##
## INTERFACCIA
##   var attivo: bool
##   signal stanza_cambiata(chiave: String)
##   stanza_mia() -> String              la chiave della mia stanza: "pt:C4", "tromba:s1", "cunicolo", "" (fuori)
##   piano_mio() -> String               il piano dei veli ("" se non controllo nessuno)
##   stanza_in(piano, x, y) -> String    la chiave della stanza in quel punto di pianta ("" nessuna)
##   nome_stanza(chiave) -> String       «cella C4», «scala S1», «cunicolo»…
##   si_vede(persona) -> bool            persona: una voce di Sim.persone o il suo id (guarda il corpo disegnato)
##   si_vede_corpo(id, posizione) -> bool   (per Popolazione) il corpo della persona `id` in `posizione` si disegna?
##   eccezione(id) -> String             perché si vede anche fuori dalla mia stanza: "parla", "fumetto", "corsa" o ""
##   opacita(chiave) -> float            quanto è velata adesso la stanza: 0 nitida … OPACITA
##   veli(piano) -> MultiMeshInstance3D  il MultiMesh dei veli di un piano (per le prove; null se non ancora fatto)
##   pezzi_velo(piano) -> Array          [[chiave, Rect2, quota]] i rettangoli dei veli di un piano (per le prove)
##   aggiorna_subito()                   rifà tutto adesso, senza dissolvenza (prove, foto)
## Le grate (vedi «LE GRATE»):
##   var rivela: bool                    false: niente grate, solo la mia stanza, come prima (per le foto di confronto)
##   signal rivelate_cambiate()
##   stanze_rivelate() -> Array          le chiavi delle stanze che guardo attraverso una grata adesso; mai la mia, [] se
##                                       il velo è spento
##   rivelata(chiave) -> bool            quella stanza è fra le rivelate
##   grata_di(chiave) -> String          l'id dell'apertura ("pt:48") attraverso cui la guardo, "" se non è rivelata
##   grate(piano) -> Array               le grate del piano (per le prove): [{ id, k, chiavi: [la stanza dalla parte delle
##                                       coordinate minori, quella dalla parte delle maggiori], ax, c, a, b, t }]

signal stanza_cambiata(chiave: String)
signal rivelate_cambiate()

const OPACITA := 0.72                         # quanto copre il velo di una stanza velata del tutto (0–1)
const COLORE := Color(0.82, 0.83, 0.85)       # lattiginoso, appena freddo
const COLORE_BUIO := Color(0.10, 0.11, 0.14)  # al buio della via un velo chiaro sembrerebbe nebbia illuminata
const DISSOLVENZA := 0.25                     # secondi per sciogliersi o tornare
const SOGLIA := 0.6                           # metri oltre il filo del muro in cui chi sta sulla soglia si vede
const SOGLIA_LATO := 0.15                     # metri in più per parte lungo il muro, oltre la luce del vano
const ISTERESI := 0.15                        # metri fuori dalla mia stanza prima di cambiarla
const SOPRA_TAGLIO := 0.02                    # il velo sta appena sopra le teste dei muri tagliati (niente z-fighting)
const SOPRA_VUOTO := 0.02                     # e quello dei vuoti appena sopra il pavimento del piano
const MURO_MAX := 0.35                        # il rientro più grande (mezzo muro esterno del sotterraneo: 0,25)
const STRATO_VELI := 1 << 19                  # strato di resa 20
const NASCOSTO := 0                           # lo strato di resa di chi non si vede: nessuna telecamera lo disegna
const PRIORITA := 100                         # render_priority: dopo gli altri trasparenti (vetri, ombre, scritte)
const PASSAGGI := ["d", "bd", "g", "r", "o"]  # le aperture per cui si passa (le finestre e i vetri no)
const PIENE := ["d", "r"]                     # chiuse non lasciano vedere chi c'è dietro
const TRASPARENTI := ["p1:72"]                # porte piene a vetri (come Sguardo.PORTE_TRASPARENTI)
const VUOTI := ["void", "void-b"]             # zone di piante.json che sono un buco nel pavimento
const VUOTI_TETTI := ["roof-lo"]              # sui tetti anche il tetto basso (sta 3,5 m più giù)
const SOTTO_IL_PAVIMENTO := 0.9               # come Sguardo.SOTTO_IL_PAVIMENTO: cunicolo e pozzi
const CORSA_RESTA := 2.5                      # secondi in cui un agente che ha smesso di correre resta visibile
const FRASE_SECONDI := 8.0                    # chi ha parlato a un giocatore resta visibile tanto (Regole.CHIACCHIERA_SECONDI + 2)
const ECCEZIONI_OGNI := 0.1                   # secondi fra un conto delle eccezioni e l'altro
const SALTO := 3.0                            # metri in un fotogramma: un salto, niente dissolvenza
const SBARRE := ["bd", "g"]                   # grate: porte a sbarre e cancelli, aperti o chiusi
const VETRI := ["w", "gl"]                    # grate se il davanzale sta sotto OCCHI: finestre con l'inferriata, vetri
const OCCHI := 1.15                           # metri da terra: gli occhi della persona più bassa (1,25 m)
const GRATA_DISTANZA := 3.0                   # metri dal filo del muro entro cui la guardo
const GRATA_LATO := 0.3                       # metri oltre il bordo del vano, sul filo del muro (poi il cono, 45°)
const GRATA_ISTERESI := 0.5                   # metri in più (di distanza e di lato) prima che una rivelata torni velata
const GRATA_BORDO := 0.15                     # la linea di vista arriva almeno tanto dentro i lati del vano
const GRATA_OGNI := 0.1                       # secondi: il conto delle grate al più così spesso
const GRATA_MOSSA := 0.05                     # metri: se non mi sono mosso tanto dall'ultimo conto non si rifà
const MURO_FILO := 0.01                       # i muri della pianta, per la linea di vista, stretti di tanto per parte
const Muri := preload("res://src/edificio/muri.gd")
const SHADER := preload("res://src/edificio/velo_stanze.gdshader")

## false: tutto com'era (si vede chiunque, niente veli). Vedi «ATTIVO» qui sopra per il valore di partenza.
var attivo := false:
	set(v):
		_deciso = true
		if v == attivo:
			return
		attivo = v
		if is_inside_tree():
			_applica_attivo()

## false: le grate non rivelano niente (solo la mia stanza, come prima). Per le foto di confronto.
var rivela := true:
	set(v):
		rivela = v
		_grate_salto = true

var _deciso := false
var _pronto := false              # piante lette, veli fatti
var _stanze: Dictionary = {}      # piano → [{ chiave, id, nome, r: Rect2, pezzi: [Rect2] }] dalla più piccola
var _chiavi: Dictionary = {}      # chiave → { nome, pezzi: { piano: [Rect2] }, soglie: { piano: [[Rect2, Porta|null]] } }
var _vuoti: Dictionary = {}       # piano → [Rect2]
var _pezzi_velo: Dictionary = {}  # piano → [[chiave, Rect2, quota]] (un'istanza del MultiMesh per voce)
var _mm: Dictionary = {}          # piano → MultiMeshInstance3D
var _materiale: ShaderMaterial
var _buio := false

var _mia := ""                    # la chiave della mia stanza
var _mio_piano := ""
var _mio_p := ""                  # il personaggio che controllavo all'ultimo conto
var _mia_pos := Vector3.INF
var _vedo: Dictionary = {}        # piano → [[Rect2, Porta|null]]: dove chi sta si vede (la mia stanza e le sue soglie)
var _vedo_box: Dictionary = {}    # piano → Rect2 che li contiene tutti
var _velato: Dictionary = {}      # chiave (anche "vuoto:<i>") → 0..1 adesso, sul mio piano
var _fermo := true                # nessuna dissolvenza in corso

var _grate: Dictionary = {}       # piano → [{ id, k, chiavi, ax, c, a, b, t, box: [Rect2, Rect2], muri: [[Rect2], [Rect2]] }]
var _rivelate: Dictionary = {}    # chiave → id della grata attraverso cui la guardo
var _nuove: Dictionary = {}       # (il conto le mette qui, poi si scambiano: niente allocazioni)
var _attesa_grate := 0.0
var _pos_grate := Vector3.INF     # dov'ero all'ultimo conto
var _grate_ora := false           # rifare il conto adesso (ho cambiato stanza)
var _grate_salto := false         # rifarlo adesso, senza isteresi né dissolvenza (salto, piano, personaggio, acceso)

var _eccezioni: Dictionary = {}   # id → "parla" | "fumetto" | "corsa"
var _segni: Dictionary = {}       # id → { t, p, durata, legato, perche }
var _corse: Dictionary = {}       # id → t (s veri) dell'ultima volta che correva
var _per_nome: Dictionary = {}    # nome → [id]
var _attesa_eccezioni := 0.0
var _popolazione: Node = null


func _ready() -> void:
	if Gioco.has_method("iscrivi"):
		Gioco.iscrivi("velo", self)
	process_priority = 105             # dopo la telecamera del giocatore (100), prima di Visibilita (110)
	Rete.evento.connect(_su_evento)
	Rete.personaggi_cambiati.connect(func() -> void: _mio_p = "")
	if Sim.has_signal("anagrafe_cambiata"):
		Sim.anagrafe_cambiata.connect(func() -> void: _per_nome.clear())
	Gioco.giorno_iniziato.connect(func(_g: int) -> void:
		_segni.clear()
		_corse.clear()
		_eccezioni.clear())
	_aggancia_popolazione.call_deferred()
	_decidi.call_deferred()


## Popolazione chiede a me chi si disegna (popolazione.gd, var velo).
func _aggancia_popolazione() -> void:
	var partita := Gioco.partita()
	_popolazione = partita.get_node_or_null("Popolazione") if partita else null
	if _popolazione and "velo" in _popolazione:
		_popolazione.set("velo", self)


## Il valore di partenza di `attivo` (a fine fotogramma, quando la scena corrente è al suo posto), se nessuno l'ha già
## deciso: acceso solo nella partita vera (vedi «ATTIVO»).
func _decidi() -> void:
	if _deciso:
		return
	var albero := get_tree()
	var partita := Gioco.partita()
	attivo = DisplayServer.get_name() != "headless" and albero.get_script() == null and partita != null \
			and albero.current_scene == partita and not ("--senza-velo" in OS.get_cmdline_user_args())


func _exit_tree() -> void:
	if _popolazione and is_instance_valid(_popolazione) and _popolazione.get("velo") == self:
		_popolazione.set("velo", null)


# =====================================================================================================================
# Interfaccia
# =====================================================================================================================

func stanza_mia() -> String:
	return _mia


func piano_mio() -> String:
	return _mio_piano


## La chiave della stanza che contiene il punto di pianta (la più piccola, se più d'una); "" se nessuna.
func stanza_in(piano: String, x: float, y: float) -> String:
	_prepara()
	var q := Vector2(x, y)
	for st in _stanze.get(piano, []):
		if (st["r"] as Rect2).has_point(q):
			return st["chiave"]
	return ""


func nome_stanza(chiave: String) -> String:
	if chiave == "cunicolo":
		return "cunicolo"
	_prepara()
	return String(_chiavi.get(chiave, {}).get("nome", ""))


## La persona (una voce di Sim.persone, o il suo id) si disegna su questo computer? Guarda il corpo che Popolazione
## disegna; senza corpo, il punto della simulazione.
func si_vede(persona: Variant) -> bool:
	var id := int(persona["id"]) if persona is Dictionary else int(persona)
	var p: Dictionary = persona if persona is Dictionary else Sim.persona_id(id)
	var c: Node3D = _popolazione.call("corpo", id) as Node3D if _popolazione and is_instance_valid(_popolazione) else null
	if c:
		return si_vede_corpo(id, c.position)
	if p.is_empty():
		return true
	return si_vede_corpo(id, Mondo.a_mondo(String(p.get("piano", "pt")), float(p.get("x", 0.0)), float(p.get("y", 0.0))))


## Il corpo della persona `id` che sta in `pos` (coordinate del mondo, i piedi) si disegna? Lo chiede Popolazione per
## ogni corpo a ogni fotogramma: deve costare poco (qualche rettangolo).
func si_vede_corpo(id: int, pos: Vector3) -> bool:
	if not attivo or _mio_p == "":
		return true
	if _eccezioni.has(id):
		return true
	var piano := Mondo.piano_di(pos.y)
	var dove: Array = _vedo.get(piano, [])
	if dove.is_empty():
		return false
	var q := Vector2(pos.x, pos.z)
	if not (_vedo_box[piano] as Rect2).has_point(q):
		return false
	if pos.y < float(Mondo.QUOTA["s"]) - SOTTO_IL_PAVIMENTO:
		return false                    # nel cunicolo, sotto una stanza del sotterraneo
	for v in dove:
		if (v[0] as Rect2).has_point(q):
			var porta: Porta = v[1]
			if porta == null or not is_instance_valid(porta) or porta.aperta or porta.progresso() > 0.01:
				return true
	return false


func eccezione(id: int) -> String:
	return String(_eccezioni.get(id, ""))


func opacita(chiave: String) -> float:
	return OPACITA * float(_velato.get(chiave, 0.0 if chiave == _mia or _rivelate.has(chiave) else 1.0))


func stanze_rivelate() -> Array:
	return _rivelate.keys() if attivo else []


func rivelata(chiave: String) -> bool:
	return attivo and _rivelate.has(chiave)


func grata_di(chiave: String) -> String:
	return String(_rivelate.get(chiave, "")) if attivo else ""


func grate(piano: String) -> Array:
	_prepara()
	return _grate.get(piano, [])


func veli(piano: String) -> MultiMeshInstance3D:
	return _mm.get(piano) as MultiMeshInstance3D


func pezzi_velo(piano: String) -> Array:
	_prepara()
	return _pezzi_velo.get(piano, [])


func aggiorna_subito() -> void:
	if not attivo:
		_applica_attivo()
		return
	_mio_p = ""
	_aggiorna_stanza(true)
	_aggiorna_rivelate(true)
	_aggiorna_eccezioni()
	_aggiorna_veli(0.0)
	if _popolazione and is_instance_valid(_popolazione) and _popolazione.has_method("rifai_strati"):
		_popolazione.call("rifai_strati")


# =====================================================================================================================
# Ogni fotogramma
# =====================================================================================================================

func _process(dt: float) -> void:
	if not attivo:
		return
	_aggiorna_stanza(false)
	_attesa_grate -= dt
	if _grate_salto or _grate_ora or (_attesa_grate <= 0.0 and _mia_pos.distance_squared_to(_pos_grate) > GRATA_MOSSA * GRATA_MOSSA):
		_aggiorna_rivelate(_grate_salto)
	_attesa_eccezioni -= dt
	if _attesa_eccezioni <= 0.0:
		_attesa_eccezioni = ECCEZIONI_OGNI
		_aggiorna_eccezioni()
	_aggiorna_veli(dt)


func _applica_attivo() -> void:
	if attivo:
		_prepara()
		_mio_p = ""
		_aggiorna_stanza(true)
		_aggiorna_rivelate(true)
		_aggiorna_eccezioni()
		_aggiorna_veli(0.0)
	else:
		for n: MultiMeshInstance3D in _mm.values():
			n.visible = false
		_eccezioni.clear()
		if not _rivelate.is_empty():
			_rivelate.clear()
			rivelate_cambiate.emit()
	if _popolazione and is_instance_valid(_popolazione) and _popolazione.has_method("rifai_strati"):
		_popolazione.call("rifai_strati")


## Dove sto: piano e stanza (con l'isteresi sulle soglie). Se cambia, rifà l'elenco dei posti da cui si vede.
func _aggiorna_stanza(subito: bool) -> void:
	var mio := String(Gioco.mio())
	var g: Giocatore = Gioco.giocatore(mio) if mio != "" else null
	if g == null or not g.is_inside_tree():
		if _mio_p != "" or _mia != "":
			_mio_p = ""
			_mia = ""
			_mio_piano = ""
			_grate_salto = true
			_rifai_vedo()
			stanza_cambiata.emit(_mia)
		return
	var pos := g.global_position
	var salto := subito or mio != _mio_p or pos.distance_to(_mia_pos) > SALTO
	if salto:
		_grate_salto = true
	_mia_pos = pos
	var piano := g.piano()
	var chiave := ""
	if pos.y < float(Mondo.QUOTA["s"]) - SOTTO_IL_PAVIMENTO:
		chiave = "cunicolo"
		piano = "s"
	else:
		var q := Vector2(pos.x, pos.z)
		chiave = stanza_in(piano, q.x, q.y)
		# l'isteresi: resto nella stanza di prima finché non ne sono fuori di ISTERESI (sulla soglia di una porta)
		if not salto and chiave != _mia and piano == _mio_piano and _mia != "" and _mia != "cunicolo" and _dentro(_mia, piano, q, ISTERESI):
			chiave = _mia
	var cambio_piano := piano != _mio_piano
	if chiave == _mia and not cambio_piano and mio == _mio_p:
		return
	_mio_p = mio
	_mia = chiave
	_mio_piano = piano
	_rifai_vedo()
	if salto or cambio_piano:
		_velato.clear()            # i veli del piano nuovo partono già dove devono stare
		_grate_salto = true
	_grate_ora = true              # le grate da cui guardo dipendono dalla stanza in cui sono
	_fermo = false
	stanza_cambiata.emit(_mia)


## Il punto è nella stanza `chiave` (sul piano), allargata di `margine`?
func _dentro(chiave: String, piano: String, q: Vector2, margine: float) -> bool:
	for r: Rect2 in _chiavi.get(chiave, {}).get("pezzi", {}).get(piano, []):
		if r.grow(margine).has_point(q):
			return true
	return false


## Dove chi sta si vede: la mia stanza (tutti i suoi piani, per le trombe) e le sue soglie; le stanze rivelate dalle
## grate e le loro soglie, solo sul mio piano.
func _rifai_vedo() -> void:
	_vedo.clear()
	_vedo_box.clear()
	_aggiungi_stanza(_mia, "")
	for chiave: String in _rivelate:
		_aggiungi_stanza(chiave, _mio_piano)


func _aggiungi_stanza(chiave: String, solo_piano: String) -> void:
	var info: Dictionary = _chiavi.get(chiave, {})
	if info.is_empty():
		return
	for piano: String in info["pezzi"]:
		if solo_piano == "" or piano == solo_piano:
			for r: Rect2 in info["pezzi"][piano]:
				_aggiungi_vedo(piano, r, null)
	for piano: String in info["soglie"]:
		if solo_piano == "" or piano == solo_piano:
			for s: Array in info["soglie"][piano]:
				_aggiungi_vedo(piano, s[0], s[1])


func _aggiungi_vedo(piano: String, r: Rect2, porta: Porta) -> void:
	if not _vedo.has(piano):
		_vedo[piano] = []
		_vedo_box[piano] = r
	(_vedo[piano] as Array).append([r, porta])
	_vedo_box[piano] = (_vedo_box[piano] as Rect2).merge(r)


## Le stanze che guardo attraverso una grata (vedi «LE GRATE»). `salto`: da capo, senza isteresi, e i veli che cambiano
## vanno subito al loro posto. Se l'elenco cambia rifà i posti da cui si vede e avvisa.
func _aggiorna_rivelate(salto: bool) -> void:
	_grate_ora = false
	_grate_salto = false
	_attesa_grate = GRATA_OGNI
	_pos_grate = _mia_pos
	_nuove.clear()
	if rivela and attivo and _mio_p != "" and _mia != "" and _mia != "cunicolo":
		var q := Vector2(_mia_pos.x, _mia_pos.z)
		for g: Dictionary in _grate.get(_mio_piano, []):
			var chiavi: Array = g["chiavi"]
			var lato := 0 if chiavi[0] == _mia else (1 if chiavi[1] == _mia else -1)
			if lato < 0:
				continue
			var altra: String = chiavi[1 - lato]
			if _nuove.has(altra) or not (g["box"][lato] as Rect2).has_point(q):
				continue
			if _davanti(g, lato, q, not salto and _rivelate.has(altra)):
				_nuove[altra] = g["id"]
	if _nuove == _rivelate:
		return
	if salto:
		for k: String in _rivelate:
			_velato.erase(k)
		for k: String in _nuove:
			_velato.erase(k)
	var prima := _rivelate
	_rivelate = _nuove
	_nuove = prima
	_rifai_vedo()
	_fermo = false
	rivelate_cambiate.emit()


## Sto davanti alla grata `g`, dalla parte `lato` (0: coordinate minori, 1: maggiori), nel punto di pianta `q`?
## `largo`: con l'isteresi (la stanza dall'altra parte è già rivelata).
static func _davanti(g: Dictionary, lato: int, q: Vector2, largo: bool) -> bool:
	var orizzontale: bool = g["ax"] == "h"
	var c: float = g["c"]
	var a: float = g["a"]
	var b: float = g["b"]
	var verso := -1.0 if lato == 0 else 1.0
	var qn := q.y if orizzontale else q.x                 # attraverso il muro
	var qu := q.x if orizzontale else q.y                 # lungo il muro
	var piu := GRATA_ISTERESI if largo else 0.0
	var dal_muro := maxf(0.0, verso * (qn - c) - float(g["t"]) * 0.5)
	if dal_muro > GRATA_DISTANZA + piu:
		return false
	var di_lato := maxf(0.0, maxf(a - qu, qu - b))
	if di_lato > GRATA_LATO + dal_muro + piu:
		return false
	# la linea di vista: al punto del vano più vicino (GRATA_BORDO dentro i lati), se no al centro
	var muri: Array = g["muri"][lato]
	var e := minf(GRATA_BORDO, (b - a) * 0.25)
	var u := clampf(qu, a + e, b - e)
	if _libera(q, Vector2(u, c) if orizzontale else Vector2(c, u), muri):
		return true
	var m := (a + b) * 0.5
	if absf(m - u) < 0.05:
		return false
	return _libera(q, Vector2(m, c) if orizzontale else Vector2(c, m), muri)


## Il segmento da p a q non attraversa nessuno dei rettangoli.
static func _libera(p: Vector2, q: Vector2, muri: Array) -> bool:
	for r: Rect2 in muri:
		if _tocca(p, q, r):
			return false
	return true


## Il segmento da p a q attraversa il rettangolo (le lastre).
static func _tocca(p: Vector2, q: Vector2, r: Rect2) -> bool:
	var t0 := 0.0
	var t1 := 1.0
	var d := q - p
	if absf(d.x) < 0.000001:
		if p.x < r.position.x or p.x > r.end.x:
			return false
	else:
		var a := (r.position.x - p.x) / d.x
		var b := (r.end.x - p.x) / d.x
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
		if t0 > t1:
			return false
	if absf(d.y) < 0.000001:
		if p.y < r.position.y or p.y > r.end.y:
			return false
	else:
		var a := (r.position.y - p.y) / d.y
		var b := (r.end.y - p.y) / d.y
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
		if t0 > t1:
			return false
	return true


## Le eccezioni: chi ha a che fare con un giocatore (vedi «LE PERSONE DELLA SIMULAZIONE»).
func _aggiorna_eccezioni() -> void:
	var ora := Time.get_ticks_msec() / 1000.0
	_eccezioni.clear()
	for p in Sim.persone:
		if p.get("tipo", "") == "agente" and p.get("posa", "") == "corri" and p.get("visibile", false):
			_corse[int(p["id"])] = ora
	for id: int in _corse.keys():
		if ora - float(_corse[id]) > CORSA_RESTA:
			_corse.erase(id)
		else:
			_eccezioni[id] = "corsa"
	for id: int in _segni.keys():
		var s: Dictionary = _segni[id]
		var fase := _fase(String(s["p"]))
		if fase != "":
			s["legato"] = true
		if ora - float(s["t"]) < float(s["durata"]) or (bool(s["legato"]) and fase != ""):
			_eccezioni[id] = s["perche"]
		else:
			_segni.erase(id)


## La fase dello sguardo di un giocatore ("richiamo", "perquisizione", "rimprovero" o ""): lo stato condiviso.
static func _fase(p: String) -> String:
	if p == "":
		return ""
	var v: Variant = Rete.leggi_stato("sguardo/" + p, null)
	return String((v as Dictionary).get("f", "")) if v is Dictionary else ""


func _su_evento(nome: StringName, a: Dictionary) -> void:
	match nome:
		&"messaggio":
			var chi := String(a.get("chi", ""))
			if chi == "":
				return
			for id: int in _ids_di(chi):
				_segna(id, String(a.get("a", "")), FRASE_SECONDI, "parla")
		&"scena_fumetto":
			# solo il fumetto rivolto a un giocatore (il rimprovero); «E questo cosa ci fa qui?» e la radio spenta no
			var per := String(a.get("per", ""))
			if per != "":
				_segna(int(a.get("persona", -1)), per, float(a.get("secondi", 2.0)) + 0.5, "fumetto")
		_:
			return
	if attivo:
		_aggiorna_eccezioni()


func _segna(id: int, p: String, durata: float, perche: String) -> void:
	if id < 0:
		return
	var ora := Time.get_ticks_msec() / 1000.0
	var s: Dictionary = _segni.get(id, {"legato": false, "t": ora, "durata": 0.0, "p": p})
	var resta := float(s["t"]) + float(s["durata"]) - ora
	if String(s["p"]) != p:
		s["legato"] = false          # parla con un altro giocatore: conta la fase di quello
		resta = 0.0
	s["t"] = ora
	s["durata"] = maxf(durata, resta)
	s["p"] = p
	s["perche"] = perche
	_segni[id] = s


## Gli id delle persone della simulazione che si chiamano così (i nomi vengono dall'anagrafe, uguali su ogni computer).
func _ids_di(nome: String) -> Array:
	if _per_nome.is_empty():
		for p in Sim.persone:
			var n := String(p.get("nome", ""))
			if n != "":
				if not _per_nome.has(n):
					_per_nome[n] = []
				(_per_nome[n] as Array).append(int(p["id"]))
	return _per_nome.get(nome, [])


# =====================================================================================================================
# I veli
# =====================================================================================================================

## Mostra il MultiMesh del mio piano e porta ogni velo verso quanto deve essere velato (in DISSOLVENZA secondi; dt 0:
## subito).
func _aggiorna_veli(dt: float) -> void:
	var buio := bool(Stile.buio()) if Stile.has_method("buio") else false
	if buio != _buio and _materiale:
		_buio = buio
		_materiale.set_shader_parameter("colore", COLORE_BUIO if buio else COLORE)
	var piano := _mio_piano if _mia != "cunicolo" else ""
	for pp: String in _mm:
		(_mm[pp] as MultiMeshInstance3D).visible = pp == piano
	if piano == "" or not _mm.has(piano):
		return
	if _fermo and dt > 0.0:
		return
	var mm: MultiMesh = (_mm[piano] as MultiMeshInstance3D).multimesh
	var voci: Array = _pezzi_velo[piano]
	var passo := 1.0 if dt <= 0.0 else dt / DISSOLVENZA
	var q := Vector2(_mia_pos.x, _mia_pos.z)
	var fatti := {}
	var tutti_fermi := true
	for i in voci.size():
		var chiave: String = voci[i][0]
		if not fatti.has(chiave):
			var voluto := 1.0
			if chiave == _mia or _rivelate.has(chiave) or (chiave.begins_with("vuoto:") and (voci[i][1] as Rect2).has_point(q)):
				voluto = 0.0
			var prima := float(_velato.get(chiave, voluto))
			var ora := move_toward(prima, voluto, passo)
			fatti[chiave] = ora
			_velato[chiave] = ora
			if ora != voluto:
				tutti_fermi = false
		mm.set_instance_custom_data(i, Color(float(fatti[chiave]), 0.0, 0.0, 0.0))
	_fermo = tutti_fermi


## Legge le piante una volta: stanze, pezzi, soglie, veli (e fa i MultiMesh).
func _prepara() -> void:
	if _pronto:
		return
	_pronto = true
	var trombe := _trombe()
	for piano: String in Mondo.PIANI:
		var pt: Dictionary = Mondo.pianta(piano)
		var elenco: Array = []
		for s in pt.get("stanze", []):
			var r: Array = s["r"]
			elenco.append({"id": String(s["id"]), "nome": String(s["nome"]),
				"r": Rect2(float(r[0]), float(r[1]), float(r[2]) - float(r[0]), float(r[3]) - float(r[1]))})
		# i casotti delle scale sui tetti: la tromba con il rettangolo del piano di sotto
		for id: String in trombe:
			var r := _rett_tromba(id, piano)
			if r.has_area() and not elenco.any(func(e: Dictionary) -> bool: return e["id"] == id):
				var nome := String(trombe[id])
				elenco.append({"id": id, "nome": nome, "r": r})
		elenco.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["r"] as Rect2).get_area() < (b["r"] as Rect2).get_area())
		for i in elenco.size():
			var st: Dictionary = elenco[i]
			var pezzi: Array = [st["r"]]
			for j in i:
				var piccola: Rect2 = elenco[j]["r"]
				if piccola.get_area() < (st["r"] as Rect2).get_area() and piccola.intersects(st["r"]):
					pezzi = _togli(pezzi, piccola)
			st["pezzi"] = pezzi
			st["chiave"] = ("tromba:" + String(st["id"])) if trombe.has(st["id"]) else piano + ":" + String(st["id"])
			if not _chiavi.has(st["chiave"]):
				_chiavi[st["chiave"]] = {"nome": st["nome"], "pezzi": {}, "soglie": {}}
			(_chiavi[st["chiave"]]["pezzi"] as Dictionary)[piano] = pezzi
		_stanze[piano] = elenco
		var vuoti: Array = []
		for z in pt.get("zone", []):
			var classe := String(z[4])
			if classe in VUOTI or (piano == "t" and classe in VUOTI_TETTI):
				vuoti.append(Rect2(float(z[0]), float(z[1]), float(z[2]), float(z[3])))
		_vuoti[piano] = vuoti
	for piano: String in Mondo.PIANI:
		_prepara_soglie(piano)
		_prepara_grate(piano)
		_prepara_veli(piano)
		Rete.respira()
	_fai_multimesh()


## Le trombe: id della stanza → nome, per ogni collegamento (scale, montacarichi) che arriva nella stanza con lo stesso id
## su almeno due piani.
func _trombe() -> Dictionary:
	var out := {}
	for l in Mondo.piante.get("collegamenti", []):
		var visti := {}             # id → quante volte
		var nomi := {}              # id → nome della stanza
		for piano: String in l.get("piani", {}):
			var q: Array = l["piani"][piano]
			var st: Dictionary = Mondo.stanza(piano, float(q[0]), float(q[1]))
			if not st.is_empty():
				visti[String(st["id"])] = int(visti.get(String(st["id"]), 0)) + 1
				nomi[String(st["id"])] = String(st["nome"])
		for id: String in visti:
			if int(visti[id]) >= 2:
				out[id] = nomi[id]
	return out


## Il rettangolo della tromba `id` per un piano dove le piante non ce l'hanno (i tetti): quello del piano di sotto, se
## un collegamento con quella tromba arriva fin lì. Rect2() se no.
func _rett_tromba(id: String, piano: String) -> Rect2:
	var i := Mondo.PIANI.find(piano)
	if i <= 0:
		return Rect2()
	var sotto: String = Mondo.PIANI[i - 1]
	for l in Mondo.piante.get("collegamenti", []):
		var piani: Dictionary = l.get("piani", {})
		if not (piani.has(piano) and piani.has(sotto)):
			continue
		var q: Array = piani[sotto]
		var st: Dictionary = Mondo.stanza(sotto, float(q[0]), float(q[1]))
		if String(st.get("id", "")) == id:
			var r: Array = st["r"]
			return Rect2(float(r[0]), float(r[1]), float(r[2]) - float(r[0]), float(r[3]) - float(r[1]))
	return Rect2()


## I rettangoli `pezzi` meno il rettangolo `buco` (ognuno si spezza in al più quattro).
static func _togli(pezzi: Array, buco: Rect2) -> Array:
	var out: Array = []
	for p: Rect2 in pezzi:
		var b := p.intersection(buco)
		if not b.has_area():
			out.append(p)
			continue
		var parti := [
			Rect2(p.position.x, p.position.y, p.size.x, b.position.y - p.position.y),                 # sopra
			Rect2(p.position.x, b.end.y, p.size.x, p.end.y - b.end.y),                                # sotto
			Rect2(p.position.x, b.position.y, b.position.x - p.position.x, b.size.y),                 # a ovest
			Rect2(b.end.x, b.position.y, p.end.x - b.end.x, b.size.y),                                # a est
		]
		for r: Rect2 in parti:
			if r.size.x > 0.01 and r.size.y > 0.01:
				out.append(r)
	return out


## Le soglie: per ogni passaggio fra due stanze diverse, il rettangolo del vano allungato di SOGLIA oltre il filo del
## muro dalle due parti, a tutte e due le stanze (con la porta, se è piena: conta solo aperta).
func _prepara_soglie(piano: String) -> void:
	var ed: Node = Gioco.edificio()
	var aperture: Array = Mondo.pianta(piano).get("aperture", [])
	for i in aperture.size():
		var ap: Dictionary = aperture[i]
		var k := String(ap.get("k", ""))
		if not k in PASSAGGI:
			continue
		var t := float(ap.get("t", 0.2))
		var c := float(ap["c"])
		var a := float(ap["a"])
		var b := float(ap["b"])
		var m := (a + b) * 0.5
		var d := t * 0.5 + 0.15
		var p1 := Vector2(m, c - d) if ap["ax"] == "h" else Vector2(c - d, m)
		var p2 := Vector2(m, c + d) if ap["ax"] == "h" else Vector2(c + d, m)
		var r := Rect2(a - SOGLIA_LATO, c - t * 0.5 - SOGLIA, b - a + 2.0 * SOGLIA_LATO, t + 2.0 * SOGLIA) if ap["ax"] == "h" \
				else Rect2(c - t * 0.5 - SOGLIA, a - SOGLIA_LATO, t + 2.0 * SOGLIA, b - a + 2.0 * SOGLIA_LATO)
		var k1 := stanza_in(piano, p1.x, p1.y)
		var k2 := stanza_in(piano, p2.x, p2.y)
		if k1 == k2:
			continue
		var id := "%s:%d" % [piano, i]
		var porta: Porta = null
		if k in PIENE and not id in TRASPARENTI and ed and ed.has_method("porta"):
			porta = ed.call("porta", id) as Porta
		for chiave in [k1, k2]:
			if chiave == "":
				continue
			var soglie: Dictionary = _chiavi[chiave]["soglie"]
			if not soglie.has(piano):
				soglie[piano] = []
			(soglie[piano] as Array).append([r, porta])


## Le grate di un piano (vedi «LE GRATE»): le aperture SBARRE e VETRI (con il davanzale sotto OCCHI) fra due stanze
## diverse; per ognuno dei due lati la zona più larga da cui la si può guardare (dalla mezzeria del muro fino a
## GRATA_DISTANZA + GRATA_ISTERESI oltre il filo, larga quanto il cono lì) e i muri della pianta che la toccano.
func _prepara_grate(piano: String) -> void:
	var pt: Dictionary = Mondo.pianta(piano)
	var muri: Array = []
	for m: Array in pt.get("muri", []):
		var r := Rect2(float(m[0]), float(m[1]), float(m[2]), float(m[3])).grow(-MURO_FILO)
		if r.size.x > 0.0 and r.size.y > 0.0:
			muri.append(r)
	var elenco: Array = []
	var aperture: Array = pt.get("aperture", [])
	for i in aperture.size():
		var ap: Dictionary = aperture[i]
		var k := String(ap.get("k", ""))
		if not (k in SBARRE or k in VETRI):
			continue
		var orizzontale: bool = ap["ax"] == "h"
		var t := float(ap.get("t", 0.2))
		var c := float(ap["c"])
		var a := float(ap["a"])
		var b := float(ap["b"])
		var m := (a + b) * 0.5
		var d := t * 0.5 + 0.15
		var k1 := stanza_in(piano, m, c - d) if orizzontale else stanza_in(piano, c - d, m)
		var k2 := stanza_in(piano, m, c + d) if orizzontale else stanza_in(piano, c + d, m)
		if k1 == k2 or k1 == "" or k2 == "":
			continue
		if k in VETRI and _davanzale(piano, ap) >= OCCHI:
			continue
		var g := {"id": "%s:%d" % [piano, i], "k": k, "chiavi": [k1, k2], "ax": ap["ax"], "c": c, "a": a, "b": b, "t": t,
			"box": [], "muri": []}
		var lungo := t * 0.5 + GRATA_DISTANZA + GRATA_ISTERESI
		var largo := GRATA_LATO + GRATA_DISTANZA + 2.0 * GRATA_ISTERESI
		for verso in [-1.0, 1.0]:
			var n0 := minf(c, c + verso * lungo)
			var n1 := maxf(c, c + verso * lungo)
			var box := Rect2(a - largo, n0, b - a + 2.0 * largo, n1 - n0) if orizzontale \
					else Rect2(n0, a - largo, n1 - n0, b - a + 2.0 * largo)
			var vicini: Array = []
			for r: Rect2 in muri:
				if r.intersects(box):
					vicini.append(r)
			(g["box"] as Array).append(box)
			(g["muri"] as Array).append(vicini)
		elenco.append(g)
	_grate[piano] = elenco


## Il davanzale (metri da terra) del vano di una finestra (w) o di un vetro blindato (gl), come lo fa muri.gd; 0 per il
## resto.
static func _davanzale(piano: String, ap: Dictionary) -> float:
	match String(ap.get("k", "")):
		"gl":
			return float(Muri.VETRO[0])
		"w":
			if String(ap.get("f", "")) == "inferriata":
				return Muri.quote_inferriata(bool(ap.get("alta", false))).x
			var c := float(ap["c"])
			var m := (float(ap["a"]) + float(ap["b"])) * 0.5
			var lati: Array = []
			for d in [0.45, -0.45]:
				var st: Dictionary = Mondo.stanza(piano, m, c + d) if ap["ax"] == "h" else Mondo.stanza(piano, c + d, m)
				lati.append(String(st.get("id", "")))
			return float(Muri.FINESTRE[Muri.tipo_finestra(piano, lati)][0])
	return 0.0


## I rettangoli dei veli di un piano: i pezzi di ogni stanza meno i vuoti, rientrati fino alla faccia dei muri, alla
## quota del taglio; i vuoti alla quota del pavimento.
func _prepara_veli(piano: String) -> void:
	var quota := float(Mondo.QUOTA[piano])
	var muri: Array = Mondo.pianta(piano).get("muri", [])
	var voci: Array = []
	var vuoti: Array = _vuoti[piano]
	for st: Dictionary in _stanze[piano]:
		var pezzi: Array = st["pezzi"]
		for v: Rect2 in vuoti:
			pezzi = _togli(pezzi, v)
		for r: Rect2 in pezzi:
			var dentro := _rientra(muri, r)
			if dentro.size.x > 0.05 and dentro.size.y > 0.05:
				voci.append([st["chiave"], dentro, quota + Mondo.TAGLIO_ISOMETRICA + SOPRA_TAGLIO])
	for i in vuoti.size():
		voci.append(["vuoto:%d" % i, vuoti[i], quota + SOPRA_VUOTO])
	_pezzi_velo[piano] = voci


## Il rettangolo stretto, lato per lato, fino alla faccia dei muri che ci stanno sopra (mezzo muro: i lati delle stanze
## passano per la mezzeria dei muri).
static func _rientra(muri: Array, r: Rect2) -> Rect2:
	var o := _mezzo_muro(muri, true, r.position.x, r.position.y, r.end.y, 1.0)
	var e := _mezzo_muro(muri, true, r.end.x, r.position.y, r.end.y, -1.0)
	var n := _mezzo_muro(muri, false, r.position.y, r.position.x, r.end.x, 1.0)
	var s := _mezzo_muro(muri, false, r.end.y, r.position.x, r.end.x, -1.0)
	return Rect2(r.position.x + o, r.position.y + n, r.size.x - o - e, r.size.y - n - s)


## Di quanto entra nella stanza il muro più spesso che sta sul lato (verticale: x = c da y = a a y = b; verso +1: la
## stanza è dalla parte delle coordinate più grandi). Solo i muri paralleli al lato che lo contengono; al più MURO_MAX.
static func _mezzo_muro(muri: Array, verticale: bool, c: float, a: float, b: float, verso: float) -> float:
	var meglio := 0.0
	for m: Array in muri:
		var x1 := float(m[0])
		var y1 := float(m[1])
		var x2 := x1 + float(m[2])
		var y2 := y1 + float(m[3])
		var d := 0.0
		if verticale:
			if float(m[3]) < float(m[2]) or c < x1 - 0.001 or c > x2 + 0.001 or minf(y2, b) - maxf(y1, a) < 0.05:
				continue
			d = (x2 - c) if verso > 0.0 else (c - x1)
		else:
			if float(m[2]) < float(m[3]) or c < y1 - 0.001 or c > y2 + 0.001 or minf(x2, b) - maxf(x1, a) < 0.05:
				continue
			d = (y2 - c) if verso > 0.0 else (c - y1)
		meglio = maxf(meglio, d)
	return clampf(meglio, 0.0, MURO_MAX)


## Un MultiMesh per piano, figlio di un Node3D «Veli»: un quadrato unitario (da (0,0,0) a (1,0,1)) stirato su ogni
## rettangolo, quanto è velato in INSTANCE_CUSTOM.r.
func _fai_multimesh() -> void:
	var radice := Node3D.new()
	radice.name = "Veli"
	add_child(radice)
	_materiale = ShaderMaterial.new()
	_materiale.shader = SHADER
	_materiale.render_priority = PRIORITA
	_materiale.set_shader_parameter("colore", COLORE)
	_materiale.set_shader_parameter("opacita", OPACITA)
	var quadrato := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	quadrato.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	for piano: String in Mondo.PIANI:
		var voci: Array = _pezzi_velo[piano]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = quadrato
		mm.instance_count = voci.size()
		for i in voci.size():
			var r: Rect2 = voci[i][1]
			var xf := Transform3D(Basis.from_scale(Vector3(r.size.x, 1.0, r.size.y)), Vector3(r.position.x, float(voci[i][2]), r.position.y))
			mm.set_instance_transform(i, xf)
			mm.set_instance_custom_data(i, Color(1, 0, 0, 0))
		var n := MultiMeshInstance3D.new()
		n.name = "Veli_" + piano
		n.multimesh = mm
		n.material_override = _materiale
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		n.ignore_occlusion_culling = true
		n.layers = STRATO_VELI
		n.visible = false
		radice.add_child(n)
		_mm[piano] = n
