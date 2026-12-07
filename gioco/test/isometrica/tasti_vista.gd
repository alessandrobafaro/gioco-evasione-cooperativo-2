extends RefCounted
## I tasti di movimento come li preme chi gioca nella vista isometrica: i movimenti sono rispetto allo schermo, quindi
## per andare verso un punto si premono insieme (con la loro forza, come una levetta) i due tasti giusti per come è
## girata la vista adesso. Per gli attrezzi delle prove che camminano «con i tasti veri».
## Uso: const TastiVista := preload("res://test/isometrica/tasti_vista.gd"); TastiVista.premi_verso(g, rot); ...;
## TastiVista.lascia().

const MOTO: Array[String] = ["muovi_destra", "muovi_sinistra", "muovi_indietro", "muovi_avanti"]


## Preme i tasti che portano il personaggio `g` verso `rot` (rotazione y del corpo, come Mondo.rot_y: 0 è −Z).
static func premi_verso(g: Giocatore, rot: float) -> void:
	premi_vettore(Vector3.FORWARD.rotated(Vector3.UP, rot), imbardata_per(g))


## Preme i tasti per andare lungo `verso` (vettore orizzontale del mondo) con la vista girata di `imbardata`.
static func premi_vettore(verso: Vector3, imbardata: float) -> void:
	var v := verso.normalized().rotated(Vector3.UP, -imbardata)
	for a in [["muovi_destra", v.x], ["muovi_sinistra", -v.x], ["muovi_indietro", v.z], ["muovi_avanti", -v.z]]:
		if a[1] > 0.01:
			Input.action_press(a[0], a[1])
		else:
			Input.action_release(a[0])


## L'imbardata con cui il gioco gira i tasti di `g` (quella della vista se la vista segue lui; se no il suo corpo,
## come Giocatore._muovi).
static func imbardata_per(g: Giocatore) -> float:
	var rig := TelecameraGiocatore.di(g)
	if rig and rig.bersaglio == g:
		return rig.imbardata
	return g.rotation.y


static func lascia() -> void:
	for a in MOTO:
		Input.action_release(a)
