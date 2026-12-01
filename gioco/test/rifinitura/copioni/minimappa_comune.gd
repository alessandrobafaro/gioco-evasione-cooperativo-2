extends RefCounted
## I controlli comuni ai due copioni della prova della minimappa in rete: dove stanno A e B, e che cosa deve mostrare
## la minimappa di chi guarda.

const A := Vector2(11.8, 26.0)         # A nel corridoio dell'Ala B (piano terra)
const B := Vector2(16.8, 23.0)         # B nel cortile: 5 m a est e 3 m a nord di A
const B_GIU := Vector2(11.8, 30.0)     # B nel corridoio di servizio del sotterraneo: 4 m a sud di A


## Sulla minimappa di questo computer (io controllo `mio`, al piano `piano`): centrata su di me, e `altro` (che sta
## in `dove`) al punto giusto, con il verso giusto (+1 più su, −1 più giù, 0 sul mio piano).
static func controlla(a: Object, mio: String, altro: String, piano: String, dove: Vector2, verso: int) -> void:
	var mm: Node = Gioco.interfaccia.minimappa
	var g: Giocatore = Gioco.giocatore(mio)
	var o: Giocatore = Gioco.giocatore(altro)
	# la posizione dell'altro arriva dalla rete: si aspetta che ci sia
	var pronto := func() -> bool:
		var arrivato := o.pianta().distance_to(dove) < 0.3
		return arrivato and mm.mostrata() and mm.piano == piano and mm.centro.distance_to(g.pianta()) < 0.05
	await a.aspetta(pronto, 15.0, "%s: la minimappa mostra il piano %s e %s è arrivato" % [a.nome, piano, altro])
	await a.pausa(0.3)
	var s := {}
	for x in mm.segnalini():
		if x["personaggio"] == altro:
			s = x
	var meta: Vector2 = mm.riquadro().size * 0.5
	var atteso: Vector2 = meta + (o.pianta() - g.pianta()) * float(mm.scala)
	a.controlla(not s.is_empty() and (s["punto"] as Vector2).distance_to(atteso) < 1.0 and s["dentro"] and s["verso"] == verso,
		"%s (%s, %s): sulla minimappa %s è a %s (atteso %s), verso %s (atteso %d)" % [a.nome, mio,
		"ospita" if Rete.sono_server() else "client", altro, s.get("punto"), atteso, s.get("verso"), verso])
	a.controlla(mm.freccia().length() > 0.9, "%s: la mia freccia c'è (%s)" % [a.nome, mm.freccia()])
