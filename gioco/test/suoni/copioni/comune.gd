extends RefCounted
## Attrezzi comuni dei copioni della prova di rete dei suoni (test/suoni/prova_suoni_rete.sh): raccogliere le
## richieste di Suoni, tenere quelle di una scena, scriverle per gli altri processi e confrontarle.

const PORTA := "pt:67"                      # la porta della biancheria, che apre Bruno
const OGGETTO := "prova_suono"              # l'oggetto che prende Bruno
const POS_OGGETTO := Vector3(7.0, 0.0, 10.2)
const POS_BRUNO := Vector3(7.0, 0.0, 9.6)   # dove sta Bruno quando lo prende
const PORTA_TARDI := "s:7"                  # tenuta aperta dal fermaporta quando entra Dario
const RAGGIO := 2.5


## Le richieste a Suoni da quando parte, raccolte fotogramma per fotogramma (Suoni.registro tiene solo le ultime
## REGISTRO_MASSIMO, e con tanta gente in giro i passi lo riempiono in pochi secondi).
class Raccolta:
	var voci: Array = []
	var _ultima: Variant = null
	var _attiva := false

	func avvia(a: Object) -> void:
		_ultima = Suoni.registro.back() if not Suoni.registro.is_empty() else null
		_attiva = true
		_gira(a)

	func ferma() -> void:
		aggiorna()
		_attiva = false

	func aggiorna() -> void:
		var r: Array[Dictionary] = Suoni.registro
		var i := r.size() - 1
		while i >= 0 and _ultima != null and not is_same(r[i], _ultima):
			i -= 1
		for j in range(i + 1, r.size()):
			voci.append(r[j])
		if not r.is_empty():
			_ultima = r.back()

	func _gira(a: Object) -> void:
		while _attiva:
			aggiorna()
			await a.process_frame

	## Quante richieste di `evento` (con «*» in fondo: che cominciano così).
	func quante(evento: String) -> int:
		var n := 0
		for v in voci:
			var ev := String(v["evento"])
			if ev == evento or (evento.ends_with("*") and ev.begins_with(evento.trim_suffix("*"))):
				n += 1
		return n


## I suoni della scena fra quelli raccolti: le porte accanto alla porta della biancheria e i «prendi» accanto a Bruno.
## [[evento, x, y, z, ms dopo il primo]], nell'ordine in cui sono suonati.
static func suoni_della_scena(voci: Array) -> Array:
	var p: Node3D = Gioco.edificio().porta(PORTA)
	var out := []
	var t0 := -1
	for r in voci:
		if not r["dove"] is Vector3:
			continue
		var ev := String(r["evento"])
		var d: Vector3 = r["dove"]
		# (la porta: proprio lei, non quella sotto, nel seminterrato, che si apre davanti a chi passa di lì)
		var buono := (ev.begins_with("porta_") and d.distance_to(p.global_position + Vector3.UP * 1.1) < 0.5) \
			or (ev.begins_with("prendi_") and Vector2(d.x - POS_BRUNO.x, d.z - POS_BRUNO.z).length() < RAGGIO)
		if buono:
			if t0 < 0:
				t0 = int(r["t"])
			out.append([ev, snappedf(d.x, 0.01), snappedf(d.y, 0.01), snappedf(d.z, 0.01), int(r["t"]) - t0])
	return out


static func scrivi_suoni(a: Object, suoni: Array) -> void:
	a.scrivi("suoni." + String(a.nome) + ".json", JSON.stringify(suoni))


static func leggi_suoni(a: Object, chi: String) -> Array:
	var f := FileAccess.open(String(a.dir).path_join("suoni." + chi + ".json"), FileAccess.READ)
	var v: Variant = JSON.parse_string(f.get_as_text()) if f else null
	return v if v is Array else []


## I miei suoni della scena: la porta si apre e si chiude una volta, l'oggetto si prende una volta (niente doppi).
static func controlla_i_miei(a: Object, suoni: Array) -> void:
	a.nota("suoni della scena: %s" % [suoni])
	var nomi: Array = suoni.map(func(s: Array) -> String: return String(s[0]))
	var prendi := nomi.filter(func(n: String) -> bool: return n.begins_with("prendi_"))
	var apri := nomi.filter(func(n: String) -> bool: return n.ends_with("_apri"))
	var chiudi := nomi.filter(func(n: String) -> bool: return n.ends_with("_chiudi") or n.ends_with("_sbatte"))
	a.controlla(prendi.size() == 1, "%s: un «prendi» solo per l'oggetto preso da Bruno (%s)" % [a.nome, prendi])
	a.controlla(apri.size() == 1 and chiudi.size() == 1,
		"%s: la porta della biancheria si apre e si chiude una volta (%s)" % [a.nome, nomi])
	var i_apri := nomi.find(apri[0]) if apri.size() == 1 else -1
	var i_chiudi := nomi.find(chiudi[0]) if chiudi.size() == 1 else -1
	var i_prendi := nomi.find(prendi[0]) if prendi.size() == 1 else -1
	a.controlla(i_apri >= 0 and i_apri < i_chiudi and i_chiudi < i_prendi, "%s: prima la porta, poi l'oggetto" % a.nome)


## I suoni di `altri` sono gli stessi miei, nello stesso ordine e nello stesso posto (entro `tolleranza` m).
static func confronta(a: Object, miei: Array, chi: String, altri: Array, tolleranza: float = 1.0) -> void:
	var n_miei: Array = miei.map(func(s: Array) -> String: return String(s[0]))
	var n_altri: Array = altri.map(func(s: Array) -> String: return String(s[0]))
	if not a.controlla(not n_miei.is_empty() and n_miei == n_altri,
			"%s e %s sentono gli stessi suoni (%s / %s)" % [a.nome, chi, n_miei, n_altri]):
		return
	var peggio := 0.0
	for i in miei.size():
		var p := Vector3(float(miei[i][1]), float(miei[i][2]), float(miei[i][3]))
		var q := Vector3(float(altri[i][1]), float(altri[i][2]), float(altri[i][3]))
		peggio = maxf(peggio, p.distance_to(q))
	a.controlla(peggio <= tolleranza, "%s e %s li sentono nello stesso posto (al più %.2f m di differenza)" % [a.nome, chi, peggio])
