// Il contorno arancio di ciò che è a tiro: lo scafo rovesciato (le facce posteriori della mesh gonfiata lungo le
// normali). Lo spessore cresce un po' con la distanza, così resta visibile anche da lontano; con la telecamera
// ortografica della vista isometrica va invece con lo zoom (PROJECTION_MATRIX[1][1] = 2 / altezza inquadrata): circa
// PIXEL pixel sullo schermo. Si taglia come la velatura (evidenzia.gdshader).
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

#include "res://src/stile/taglio.gdshaderinc"

uniform vec4 colore : source_color = vec4(0.94, 0.64, 0.23, 1.0);
uniform float spessore = 0.012;
uniform bool intero = false;

const float PIXEL = 2.5;

varying vec3 mondo;

void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		float altezza = 2.0 / PROJECTION_MATRIX[1][1];
		VERTEX += NORMAL * PIXEL * altezza / max(VIEWPORT_SIZE.y, 1.0);
	} else {
		float distanza = length(m - CAMERA_POSITION_WORLD);
		VERTEX += NORMAL * spessore * clamp(distanza * 0.35, 0.8, 2.5);
	}
	mondo = m;
}

void fragment() {
	if (!intero && taglio_vista(PROJECTION_MATRIX) && mondo.y > taglio_soglia(mondo)) {
		discard;
	}
	ALBEDO = colore.rgb;
}
