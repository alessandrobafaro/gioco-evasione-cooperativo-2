// Il corpo dei materiali da cartone opachi a un colore: cartone.gdshader e le sue varianti per il taglio della vista
// isometrica (cartone_sezione.gdshader, cartone_intero.gdshader; vedi cartone.gdshaderinc).
#include "res://src/stile/cartone.gdshaderinc"

#ifdef SEZIONE
void vertex() {
	CARTONE_TESTA_AVANTI
}
#endif

void fragment() {
	CARTONE_TAGLIA
	ALBEDO = colore.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = luce_propria;
	CARTONE_TESTA
}
