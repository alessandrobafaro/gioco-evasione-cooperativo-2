// L'evidenziatura di ciò che è a tiro (interazioni.gd): una velatura calda che pulsa piano, più forte sui bordi.
// Si mette come material_overlay sulle mesh del bersaglio; il passo dopo (evidenzia_bordo.gdshader) disegna il
// contorno arancio. Colore: l'accento del tema (tema_menu.gd, ACCENTO).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 colore : source_color = vec4(0.94, 0.64, 0.23, 1.0);
uniform float forza = 0.22;

void fragment() {
	float bordo = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float pulsa = 0.75 + 0.25 * sin(TIME * 4.0);
	ALBEDO = colore.rgb * (forza + bordo * bordo * 0.55) * pulsa;
}
