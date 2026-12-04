// Il contorno arancio di ciò che è a tiro: lo scafo rovesciato (le facce posteriori della mesh gonfiata lungo le
// normali). Lo spessore cresce un po' con la distanza, così resta visibile anche da lontano.
// Si disegna fra le cose trasparenti e non scrive la profondità: così l'occlusione ambientale (che legge la profondità
// della scena opaca e si disegna prima) non lo vede e non lo sporca.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_front, shadows_disabled;

uniform vec4 colore : source_color = vec4(0.94, 0.64, 0.23, 1.0);
uniform float spessore = 0.012;

void vertex() {
	vec3 mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float distanza = length(mondo - CAMERA_POSITION_WORLD);
	VERTEX += NORMAL * spessore * clamp(distanza * 0.35, 0.8, 2.5);
}

void fragment() {
	ALBEDO = colore.rgb;
	ALPHA = colore.a;
}
