// Il corpo dei materiali da cartone con il colore nei vertici: cartone_colori.gdshader e le sue varianti per il
// taglio della vista isometrica (cartone_colori_sezione.gdshader, cartone_colori_intero.gdshader; vedi
// cartone.gdshaderinc).
//
// Il colore della palette sta nei vertici (attributo CUSTOM0: un float che vale r·65536 + g·256 + b, i byte sRGB della
// palette) invece che in un parametro: è un dato e non un colore, così nessun renderer lo converte per conto suo, e la
// conversione (quella che i renderer fanno sui parametri «source_color») la fa questo shader.
#include "res://src/stile/cartone.gdshaderinc"

// la stessa conversione di Color.srgb_to_linear(), che Forward+ fa sui parametri «source_color» di cartone.gdshader
vec3 da_srgb(vec3 c) {
	return mix(c * (1.0 / 12.92), pow((c + 0.055) * (1.0 / 1.055), vec3(2.4)), step(vec3(0.04045), c));
}

varying vec3 colore_srgb;

void vertex() {
	// interi sotto 2^24: in un float a 32 bit le divisioni per potenze di 2 e i floor sono esatti
	float v = CUSTOM0.r;
	float r = floor(v / 65536.0);
	float g = floor((v - r * 65536.0) / 256.0);
	float b = v - r * 65536.0 - g * 256.0;
	colore_srgb = vec3(r, g, b) / 255.0;
	CARTONE_PLASTICA_VERTICE(colore_srgb)
	CARTONE_TESTA_AVANTI
}

void fragment() {
	CARTONE_TAGLIA
	CARTONE_DERIVATE
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (plastica_accesa()) {
		CARTONE_PLASTICA(false)
	} else if (fumetto_acceso()) {
		CARTONE_FUMETTO(colore_srgb, false)
	} else {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		// in compatibility i parametri «source_color» arrivano come sono (sRGB) e il colore non si converte
		// all'uscita: provato, i pixel escono identici a quelli di cartone.gdshader
		ALBEDO = colore_srgb;
#else
		// in Forward+ e Mobile i parametri «source_color» si convertono in lineare: lo stesso qui
		ALBEDO = da_srgb(colore_srgb);
#endif
		CARTONE_TESTA
	}
}
