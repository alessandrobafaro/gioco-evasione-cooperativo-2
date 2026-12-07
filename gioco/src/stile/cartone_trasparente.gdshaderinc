// Il corpo dei materiali da cartone trasparenti (vetri, liquidi, plastiche trasparenti): l'opacità è nell'alfa del
// colore. cartone_trasparente.gdshader e la variante per le persone, cartone_trasparente_intero.gdshader (vedi
// cartone.gdshaderinc). Già senza cull: un vetro tagliato non ha testa.
#include "res://src/stile/cartone.gdshaderinc"

void fragment() {
	CARTONE_TAGLIA
	ALBEDO = colore.rgb;
	ALPHA = colore.a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = luce_propria;
}
