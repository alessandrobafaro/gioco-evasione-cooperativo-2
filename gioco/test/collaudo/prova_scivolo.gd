extends Node
## Collaudo: chi butta le lenzuola nello scivolo e subito dopo ci si butta (E, E: appena ha le mani vuote la bocca
## dice «Buttati nello scivolo») cade sul morbido? Le lenzuola arrivano nel carrello di sotto in 1,2 s, la persona in
## 1,6 s: quando arriva sono già lì, e non deve fare rumore (REGOLE.md, «Ferro nello scivolo»). Poi la stessa cosa
## senza lenzuola: rumore, l'agente dell'isolamento va al carrello.
## Uso: strumenti/prova.sh res://test/collaudo/prova_scivolo.tscn

const Attrezzi := preload("res://test/via1/attrezzi.gd")

var att: Node


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	add_child(att)
	await att.apri()
	var via: Node = Gioco.via1
	var a5 := Sim.persona_da_codice("A5")
	await att.controlla("D")
	await att.metti("D", "pt", 5.87, 9.75, 90.0)
	att.ok(await att.usa("carrello:biancheria_carrello_1", "Prendi"), "D prende le lenzuola sporche")
	if not Gioco.interfaccia.contenuto()["scelta"].is_empty():
		await att.rispondi(0)
	await att.metti("D", "pt", 8.35, 11.3, 0.0)
	att.ok(await att.usa("cont:scivolo_pt", "Butta"), "D butta le lenzuola nello scivolo")
	# subito: la bocca dice già «Buttati» (mani vuote)
	att.ok(await att.usa("via1:scivolo", "Buttati", 0.5), "D si butta subito dopo")
	att.ok(await att.finche(func() -> bool: return Gioco.movimenti.nascosto("D"), 6.0), "D è nel carrello sotto lo scivolo")
	att.nota("nel carrello: %s" % [Gioco.oggetti.contenuto("scivolo_carrello_arrivo")])
	await att.reale(1.0)
	att.ok(not via.call("_in_ordine", a5, via.ET_ISOLAMENTO), "è caduto sul morbido: l'agente dell'isolamento non si muove")
	att.ok(not att.messaggi().any(func(m: String) -> bool: return "tonfo" in m), "nessun tonfo nei messaggi (%s)" % [att.messaggi()])
	await att.fino_alle("07:20", 6.0)
	att.ok(Gioco.giornata.in_corso(), "nessun allarme (%s)" % Gioco.giornata.esito().get("motivo", ""))
	# senza niente di morbido: C si butta nel carrello vuoto (lo si svuota), e si sente
	att.ok(await att.usa("carrello:scivolo_carrello_arrivo", "Esci"), "D esce dal carrello")
	for x in Gioco.oggetti.contenuto("scivolo_carrello_arrivo"):
		Gioco.oggetti.sposta(x, {"a": "nessuno"})
	await att.controlla("C")
	await att.metti("C", "pt", 8.35, 11.3, 0.0)
	att.ok(await att.usa("via1:scivolo", "Buttati"), "C si butta nello scivolo senza lenzuola sotto")
	att.ok(await att.finche(func() -> bool: return via.call("_in_ordine", a5, via.ET_ISOLAMENTO), 6.0), "tonfo: l'agente dell'isolamento corre al carrello")
	get_tree().quit(att.chiudi())
