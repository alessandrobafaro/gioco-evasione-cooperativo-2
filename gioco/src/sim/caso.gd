class_name SimCaso
extends RefCounted
## Generatore casuale «mulberry32», identico a quello di strumenti/routine/motore.js: a parità di seme dà la stessa
## sequenza di numeri, bit per bit. Lavora su interi a 32 bit senza segno tenuti in un int di GDScript (64 bit).

const M32 := 0xFFFFFFFF

var seme := 0


func _init(s: int = 7) -> void:
	seme = s & M32


## Un numero in [0, 1), come mulberry() del motore JS.
func caso() -> float:
	seme = (seme + 0x6D2B79F5) & M32
	var t := _imul(seme ^ (seme >> 15), 1 | seme)
	t = ((t + _imul(t ^ (t >> 7), 61 | t)) & M32) ^ t
	return float((t ^ (t >> 14)) & M32) / 4294967296.0


## Math.imul: i 32 bit bassi del prodotto, senza passare dal trabocco degli interi a 64 bit.
static func _imul(a: int, b: int) -> int:
	a &= M32
	b &= M32
	var basso := a * (b & 0xFFFF)
	var alto := ((a * (b >> 16)) & 0xFFFF) << 16
	return (basso + alto) & M32
