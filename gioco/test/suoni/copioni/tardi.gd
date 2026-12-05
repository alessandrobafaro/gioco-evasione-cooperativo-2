extends RefCounted
## Copione di Dario: entra a partita iniziata (quando il server ha scritto `pronto_tardi`), con una porta tenuta
## aperta dal fermaporta e un oggetto in mano a Bruno. Lo stato che riceve non deve suonare: né la porta né il
## fermaporta né l'oggetto, niente «ui_entra» per chi c'era già, e nei primi 1,5 s nessun suono del mondo (tranne
## passi e cicli). Dopo, le porte che si aprono davanti alle persone della simulazione suonano: è la vita di sempre.

const Comune := preload("res://test/suoni/copioni/comune.gd")
const OGGETTI := ["prendi_", "posa_", "metti_", "dai", "tasca", "distributore_"]


func esegui(a: Object) -> void:
	var rete: Node = a.rete
	await a.aspetta(func() -> bool: return a.esiste("pronto_tardi"), 240.0, "gli altri hanno fatto la loro scena")
	var r := Comune.Raccolta.new()
	r.avvia(a)
	rete.entra("127.0.0.1:%d" % int(a.porta), "Dario")
	await a.aspetta(func() -> bool: return rete.in_sessione() and rete.partita_in_corso, 20.0, "Dario entra a partita iniziata")
	rete.raggiungi_partita()
	await a.aspetta(func() -> bool: return a.in_partita() and rete.mio_personaggio() != "", 30.0, "la partita si carica e ho un personaggio")
	var t_in := Time.get_ticks_msec()
	if Gioco.via1:
		Gioco.via1.queue_free()
	await a.pausa(5.0)
	r.ferma()
	var p_tardi: Node3D = Gioco.edificio().porta(Comune.PORTA_TARDI)
	a.controlla(Gioco.porte.aperta(Comune.PORTA_TARDI) and p_tardi.aperta, "la porta del fermaporta è aperta anche qui")
	a.controlla(Gioco.inventario("B").get("mano", "") == "lassativo", "e Bruno ha l'oggetto in mano")

	var entrati := 0
	var primi := []           # nei primi 1,5 s della partita: suoni del mondo che non sono passi o cicli
	var di_stato := []        # suoni dello stato ricevuto: la porta del fermaporta, il fermaporta, l'oggetto di Bruno
	var b: Vector3 = Gioco.giocatore("B").global_position
	for v in r.voci:
		var ev := String(v["evento"])
		var t := int(v["t"])
		if ev == "ui_entra":
			entrati += 1
		if not v["dove"] is Vector3:
			continue
		var d: Vector3 = v["dove"]
		# 1,5 s e non 2: il silenzio (SILENZIO_INIZIO, 2 s) parte quando nasce il sistema dei suoni, qualche decimo
		# prima di t_in; in quel margine una porta aperta davvero da qualcuno suona, ed è giusto
		if t >= t_in and t <= t_in + 1500 and not ev.begins_with("passo_") and not bool(v["ciclo"]):
			primi.append(ev)
		if (ev.begins_with("porta_") and d.distance_to(p_tardi.global_position) < Comune.RAGGIO) or ev == "porta_fermaporta" \
				or (d.distance_to(b) < Comune.RAGGIO and OGGETTI.any(func(s: String) -> bool: return ev.begins_with(s))):
			di_stato.append(ev)
	a.nota("raccolti %d suoni dall'ingresso" % r.voci.size())
	a.controlla(entrati == 0, "Dario non sente «entrare» chi c'era già (%d)" % entrati)
	a.controlla(primi.is_empty(), "nei primi 1,5 s nessun suono del mondo tranne passi e cicli (%s)" % [primi])
	a.controlla(di_stato.is_empty(), "la porta aperta, il fermaporta e l'oggetto in mano, arrivati con lo stato, non suonano (%s)" % [di_stato])
	await a.barriera("visto", 4, 120.0)
	await a.barriera("fine", 4)
