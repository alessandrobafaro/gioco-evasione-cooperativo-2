// Il corpo dei materiali da cartone opachi a un colore: cartone.gdshader e le sue varianti per il taglio della vista
// isometrica (cartone_sezione.gdshader, cartone_intero.gdshader, cartone_posato.gdshader; vedi cartone.gdshaderinc).
#include "res://src/stile/cartone.gdshaderinc"

#ifdef SEZIONE
void vertex() {
	CARTONE_TESTA_AVANTI
}
#endif

void fragment() {
	CARTONE_TAGLIA
	CARTONE_DERIVATE
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (fumetto_acceso()) {
		CARTONE_FUMETTO(fumetto_da_parametro(colore.rgb), dot(luce_propria, vec3(1.0)) > 0.0)
	} else {
		ALBEDO = colore.rgb;
		EMISSION = luce_propria;
		CARTONE_TESTA
	}
}
