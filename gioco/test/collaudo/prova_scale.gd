extends Node
## Collaudo: dai pianerottoli di piano delle scale a due rampe si esce verso la porta? Per ogni scala e ogni piano
## dove la scala comincia o finisce, si cerca un passaggio per il corpo del giocatore (cilindro di 28 cm di raggio,
## alto 1,75 m, appena sopra il pavimento) fra il pianerottolo (dove comincia la linea delle scale) e la striscia
## di pavimento davanti alla porta: lungo il lato del pianerottolo, a passi di 2 cm. Poi un giocatore vero scende e
## risale la S4 con i tasti (piedi.gd), dalla porta del pianerottolo del piano terra a quella del sotterraneo.
## Uso: strumenti/prova.sh res://test/collaudo/prova_scale.tscn

const Attrezzi := preload("res://test/via1/attrezzi.gd")
const Piedi := preload("res://test/collaudo/piedi.gd")
const Scale := preload("res://src/edificio/scale.gd")

var att: Node


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	add_child(att)
	await att.apri()
	var spazio := get_viewport().get_world_3d().direct_space_state
	var forma := CylinderShape3D.new()
	forma.radius = Giocatore.RAGGIO
	forma.height = Giocatore.ALTEZZA
	for s in Scale.SCALE:
		var piani: Array = s["piani"]
		for k in [0, piani.size() - 1]:
			var piano: String = piani[k]
			var u: Vector2 = s["u"]
			var v := Vector2(-u.y, u.x)
			var o: Vector2 = s["o"]
			var u0 := -minf(0.5, float(s["P0"]) * 0.5)
			var m := float(s["pozzo"]) * 0.5 + float(s["W"])
			# la linea che separa il pianerottolo dalla striscia davanti alla porta: v = ±m (il fianco esterno delle
			# rampe, dal lato della stanza che ha posto), u dal muro dietro il pianerottolo fino all'inizio delle rampe:
			# il corpo deve poterci stare a cavallo da qualche parte
			for lato in [-1.0, 1.0]:
				var vv: float = lato * m
				var stanza: Array = s["stanza"]
				if (lato < 0 and float(stanza[0]) > -m - 0.5) or (lato > 0 and float(stanza[1]) < m + 0.5):
					continue
				# quanto è largo il passaggio (per il centro del corpo), a passi di 1 cm
				var liberi := 0
				var da := INF
				var uu := -float(s["P0"])
				while uu <= 0.0:
					var p := o + u * uu + v * vv
					var q := PhysicsShapeQueryParameters3D.new()
					q.shape = forma
					q.transform = Transform3D(Basis.IDENTITY, Mondo.a_mondo(piano, p.x, p.y, Giocatore.ALTEZZA * 0.5 + 0.04))
					q.collision_mask = Mondo.STRATO_MONDO
					if spazio.intersect_shape(q, 1).is_empty():
						liberi += 1
						da = minf(da, uu)
					uu += 0.01
				var largo := liberi * 0.01
				# il passaggio serve dal lato della porta (la S4 ha la porta a nord, v < 0); un corpo largo 56 cm che ci
				# deve passare a 2 cm dal muro non ci passa: si chiede almeno un palmo di gioco
				var conta: bool = s["id"] == "S4" and lato < 0
				var testo := "%s, piano %s, lato %s: il centro del corpo passa in %.0f cm%s" % [s["id"], piano, "v<0" if lato < 0 else "v>0",
					largo * 100.0, (" (da u = %.2f)" % da) if liberi > 0 else ""]
				if conta:
					att.ok(largo >= 0.2, testo)
				else:
					att.nota(testo)
	# e un giocatore vero: giù per la S4 dal piano terra e su di nuovo
	var piedi := Piedi.new(att)
	add_child(piedi)
	await att.controlla("A")
	await att.metti("A", "pt", 10.4, 35.2, 90.0)
	att.ok(await piedi.vai("A", "s", 10.4, 35.2), "A scende la S4 fino al pianerottolo del sotterraneo (%.1f s)" % float(piedi.ultimo.get("secondi", 0.0)))
	att.ok(att.g("A").piano() == "s", "A è nel sotterraneo")
	att.ok(await piedi.vai("A", "pt", 10.4, 35.2), "A risale la S4 fino al piano terra (%.1f s)" % float(piedi.ultimo.get("secondi", 0.0)))
	att.ok(att.g("A").piano() == "pt", "A è al piano terra")
	get_tree().quit(att.chiudi())
