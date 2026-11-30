// Materiale da cartone trasparente (vetri, liquidi, plastiche trasparenti): l'opacità è nell'alfa del colore.
shader_type spatial;
render_mode specular_disabled, diffuse_lambert, blend_mix, depth_draw_opaque, cull_disabled;

#include "res://src/stile/cartone.gdshaderinc"

void fragment() {
	ALBEDO = colore.rgb;
	ALPHA = colore.a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = luce_propria;
}
