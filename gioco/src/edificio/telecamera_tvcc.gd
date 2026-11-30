extends Node3D
## Una telecamera dell'edificio (gruppo "telecamere"), con i dati di piante.json: [x, y, direzione, portata, apertura].
## Il nodo sta dove sta l'obiettivo e guarda verso il suo -Z (la direzione di pianta). Chi guarda e chi viene visto
## lo decide il modulo gioco; qui ci sono solo i dati e il modello.
##   tipo: "telecamera" (modello I1), "altana" (la sentinella nella garitta H4), "faro" (il faro sull'Ala D)

var piano := ""
var x := 0.0
var y := 0.0
var direzione := 0.0           # gradi di pianta: 0 est, 90 sud
var portata := 0.0             # metri
var apertura := 0.0            # gradi
var tipo := "telecamera"
var indice := 0                # posizione nella lista `telecamere` del piano
var accesa := true             # false al buio (Edificio.imposta_buio)


## Il punto di pianta (x, y) è nel cono della telecamera (senza guardare i muri)?
func nel_cono(px: float, py: float) -> bool:
	var d := Vector2(px - x, py - y)
	if d.length() > portata:
		return false
	if d.length() < 0.01:
		return true
	var a := rad_to_deg(atan2(d.y, d.x))
	var diff := absf(wrapf(a - direzione, -180.0, 180.0))
	return diff <= apertura * 0.5
