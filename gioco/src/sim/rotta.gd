class_name SimRotta
extends RefCounted
## Un percorso pianificato: tratti a piedi su un piano e passaggi per scale o montacarichi (route del JS).

var legs: Array[SimTratto] = []
var i := 0
var k := 1


func lunghezza() -> float:
	var s := 0.0
	for l in legs:
		if l.tipo == "c":
			var p := l.pts
			var t := 0.0
			for q in range(2, p.size(), 2):
				t += SimMat.ipot(p[q] - p[q - 2], p[q + 1] - p[q - 1])
			s = s + t
		else:
			s = s + l.tempo * 1.3
	return s
