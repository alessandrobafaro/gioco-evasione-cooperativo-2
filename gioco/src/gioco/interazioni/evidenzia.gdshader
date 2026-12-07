// L'evidenziatura di ciò che è a tiro (interazioni.gd): una velatura calda che pulsa piano, più forte sui bordi.
// Si mette come material_overlay sulle mesh del bersaglio; il passo dopo (evidenzia_bordo.gdshader) disegna il
// contorno arancio. Colore: l'accento del tema (tema_menu.gd, ACCENTO).
// Come il bersaglio, si taglia nella vista isometrica (taglio.gdshaderinc), se non è `intero` (persone e oggetti delle
// regole, Stile.intero): sopra il taglio non c'è niente da velare.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

#include "res://src/stile/taglio.gdshaderinc"

uniform vec4 colore : source_color = vec4(0.94, 0.64, 0.23, 1.0);
uniform float forza = 0.22;
uniform bool intero = false;

void fragment() {
	vec3 mondo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (!intero && taglio_vista(PROJECTION_MATRIX) && mondo.y > taglio_soglia(mondo)) {
		discard;
	}
	float bordo = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float pulsa = 0.75 + 0.25 * sin(TIME * 4.0);
	ALBEDO = colore.rgb * (forza + bordo * bordo * 0.55) * pulsa;
}
