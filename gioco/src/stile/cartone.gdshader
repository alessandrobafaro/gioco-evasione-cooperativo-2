// Materiale da cartone opaco: colore pieno, ombra a bande, luce propria. Lo crea e lo condivide Stile.
shader_type spatial;
render_mode specular_disabled, diffuse_lambert;

#include "res://src/stile/cartone.gdshaderinc"

void fragment() {
	ALBEDO = colore.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = luce_propria;
}
