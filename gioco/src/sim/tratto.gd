class_name SimTratto
extends RefCounted
## Un tratto di percorso: "c" a piedi su un piano (pts = x0, y0, x1, y1, …) oppure "l" lungo un collegamento.

var tipo := "c"
var piano := ""
var pts := PackedFloat64Array()
var link: Dictionary = {}      # la voce di collegamenti
var da := ""
var a := ""
var tempo := 0.0
