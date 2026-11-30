extends RefCounted
## Luci economiche: per ogni stanza una griglia di OmniLight3D senza ombre (una ogni ~6,5 m), ognuna con una
## plafoniera al neon generata e fusa nel soffitto. Al buio si spengono tutte e si accendono poche luci d'emergenza fioche, una per
## stanza grande: si intravedono appena le sagome. Il cunicolo ha le sue (via1.gd), che al buio restano spente.

const C = preload("res://src/edificio/costruttore.gd")
const R = preload("res://src/edificio/rettangoli.gd")
const Solai = preload("res://src/edificio/solai.gd")
const T = preload("res://src/edificio/tavolozza.gd")

const PASSO := 6.5
const SALTA := ["cortile", "tetto_basso", "tetto_a", "tetto_c", "tetto_d", "altana_no", "altana_se"]
const COLORE := Color(1.0, 0.95, 0.86)
const COLORE_EMERGENZA := Color(1.0, 0.82, 0.5)


static func prepara(_ctx: C) -> void:
	pass


static func costruisci(ctx: C) -> void:
	var sopra := {"s": "pt", "pt": "p1", "p1": "t"}
	# plafoniera generata (la I3_Neon costa 1 200 triangoli: qui ce ne sono duecento): scatola bianca e due tubi
	var neon := StandardMaterial3D.new()
	neon.resource_name = "M_luce_neon"
	neon.albedo_color = Color("#F4F8FF")
	neon.emission_enabled = true
	neon.emission = Color("#F4F8FF")
	neon.emission_energy_multiplier = 3.0
	ctx.materiali_luce.append([neon, 3.0, false])
	for piano in ["s", "pt", "p1"]:
		var q := ctx.quota(piano)
		var soffitto := Solai.lastre(ctx, sopra[piano])
		var nodo := ctx.gruppo(piano, "Luci")
		for s in ctx.pianta(piano).get("stanze", []):
			var id: String = s["id"]
			if id in SALTA:
				continue
			var r: Array = s["r"]
			var rect := Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]).grow(-0.15)
			if rect.size.x < 0.5 or rect.size.y < 0.5:
				continue
			var nx := maxi(1, ceili(rect.size.x / PASSO))
			var ny := maxi(1, ceili(rect.size.y / PASSO))
			var cw := rect.size.x / nx
			var ch := rect.size.y / ny
			var portata := maxf(3.5, Vector2(cw, ch).length() * 0.85 + 1.0)
			for i in nx:
				for j in ny:
					var p := rect.position + Vector2(cw * (i + 0.5), ch * (j + 0.5))
					# la sala comune ha la luce sotto i ballatoi, non al centro del vuoto
					if id == "sala_comune":
						p.y = 4.5 if j == 0 else 7.5
					var l := OmniLight3D.new()
					l.name = "Luce_%s_%d_%d" % [id, i, j]
					l.position = Vector3(p.x, q + 2.85, p.y)
					l.light_color = COLORE
					l.light_energy = 1.6
					l.omni_range = portata
					l.omni_attenuation = 1.2
					l.shadow_enabled = false
					l.light_specular = 0.2
					nodo.add_child(l)
					ctx.luci_stanze.append(l)
					# la plafoniera, solo dove sopra c'è il solaio
					var coperto := false
					for lr: Rect2 in soffitto:
						if R.contiene(lr, p.x, p.y, 0.7):
							coperto = true
							break
					if coperto:
						_plafoniera(ctx.fusore(piano), Vector3(p.x, q + C.H_MURO, p.y), cw >= ch, neon)
			# luce d'emergenza: una per stanza, se la stanza è più grande di uno sgabuzzino
			if rect.get_area() >= 6.0:
				var e := OmniLight3D.new()
				e.name = "Emergenza_" + id
				var c := rect.get_center()
				e.position = Vector3(c.x, q + 2.4, c.y)
				e.light_color = COLORE_EMERGENZA
				e.light_energy = 0.18
				e.omni_range = minf(6.0, maxf(3.0, rect.size.length() * 0.45))
				e.omni_attenuation = 1.5
				e.shadow_enabled = false
				e.light_specular = 0.0
				e.visible = false
				nodo.add_child(e)
				ctx.luci_emergenza.append(e)


## Plafoniera a due tubi lunga 1,30 m appesa al soffitto (y = soffitto), lungo x o lungo z.
static func _plafoniera(f, c: Vector3, lungo_x: bool, neon: Material) -> void:
	var l := Vector3(0.65, 0, 0) if lungo_x else Vector3(0, 0, 0.65)
	var t := Vector3(0, 0, 0.11) if lungo_x else Vector3(0.11, 0, 0)
	var corpo := l + t
	f.scatola(c - corpo.abs() - Vector3(0, 0.06, 0), c + corpo.abs(), T.mat("plastica_bianca"))
	for s: float in [-0.05, 0.05]:
		var o := c + (t.normalized() * s) - Vector3(0, 0.085, 0)
		var m := (l * 0.92).abs() + Vector3(0.025, 0.025, 0.025)
		f.scatola(o - m, o + m, neon)
