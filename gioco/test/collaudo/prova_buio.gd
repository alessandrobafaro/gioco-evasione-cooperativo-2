extends Node
## Collaudo: al buio (passo 15) le luci dell'edificio si spengono davvero? Le superfici luminose sono materiali di
## Stile («luce_propria» nello shader cartone): si contano quelle accese dei neon e delle plafoniere (luce bianca) e
## quelle delle lampade d'emergenza (gialle) prima e dopo Partita.imposta_buio(true), e dopo che la luce torna.
## Uso: strumenti/prova.sh res://test/collaudo/prova_buio.tscn

const Attrezzi := preload("res://test/via1/attrezzi.gd")

var att: Node


func _ready() -> void:
	att = Attrezzi.new()
	att.name = "Attrezzi"
	add_child(att)
	await att.apri()
	var e := Gioco.edificio()
	var prima := _accese(e)
	att.nota("con la luce: %s" % prima)
	att.ok(int(prima["neon"]) > 20, "con la luce i neon sono accesi (%d superfici)" % int(prima["neon"]))
	Rete.imposta_stato("buio", true)
	await att.reale(0.5)
	att.ok(e.buio and Stile.buio(), "è buio (Edificio e Stile)")
	var dopo := _accese(e)
	att.nota("al buio: %s" % dopo)
	att.ok(int(dopo["neon"]) == 0, "al buio i neon e le plafoniere sono spenti (accese: %d)" % int(dopo["neon"]))
	att.ok(int(dopo["emergenza"]) > 0, "al buio le lampade d'emergenza sono accese (%d)" % int(dopo["emergenza"]))
	Rete.imposta_stato("buio", null)
	await att.reale(0.5)
	var ancora := _accese(e)
	att.ok(int(ancora["neon"]) == int(prima["neon"]) and int(ancora["emergenza"]) == int(prima["emergenza"]), "torna la luce: come prima (%s)" % ancora)
	get_tree().quit(att.chiudi())


## Quante superfici delle mesh dell'edificio hanno adesso una luce propria: «neon» le bianche (neon, plafoniere),
## «emergenza» le gialle (lampade d'emergenza, luci del cunicolo, plafoniere gialle).
func _accese(e: Node) -> Dictionary:
	var out := {"neon": 0, "emergenza": 0}
	for mi: MeshInstance3D in e.find_children("*", "MeshInstance3D", true, false):
		# fuori (lampioni della strada, altane) la luce non è quella del gruppo elettrogeno
		if mi.mesh == null or "/Esterno/" in String(mi.get_path()):
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i)
			if m == null:
				m = mi.mesh.surface_get_material(i)
			var l: Variant = (m as ShaderMaterial).get_shader_parameter("luce_propria") if m is ShaderMaterial else null
			if m is BaseMaterial3D and (m as BaseMaterial3D).emission_enabled:
				var em := (m as BaseMaterial3D).emission * (m as BaseMaterial3D).emission_energy_multiplier
				l = Vector3(em.r, em.g, em.b)
			if l is Vector3 and (l as Vector3).length() > 0.05:
				var v: Vector3 = l
				if "--dettagli" in OS.get_cmdline_user_args() and Rete.leggi_stato("buio", false) and minf(v.x, minf(v.y, v.z)) > 2.0:
					att.nota("   %s %s %s" % [mi.get_path(), m.resource_name, v])
				# bianca (neon, plafoniere) o gialla (emergenza, cunicolo); le spie colorate (lettori, telecamere,
				# uscite) non contano
				if minf(v.x, minf(v.y, v.z)) > 2.0:
					out["neon"] += 1
				elif v.x > 2.0 and v.y > 1.5 and v.z < 1.5:
					out["emergenza"] += 1
	return out
