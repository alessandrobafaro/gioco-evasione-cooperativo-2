// SOLO PER LA MISURA DEI COSTI (test/stile/costo.gd): il contorno col «guscio rovesciato», l'alternativa scartata.
// Ridisegna ogni mesh una seconda volta, gonfiata lungo le normali di un numero fisso di pixel, solo le facce dietro.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform float pixel = 1.5;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = mat3(PROJECTION_MATRIX) * (MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec2 spinta = normalize(n.xy + vec2(1e-5)) * pixel * 2.0 / VIEWPORT_SIZE * clip.w;
	clip.xy += spinta;
	POSITION = clip;
}

void fragment() {
	ALBEDO = vec3(0.118, 0.129, 0.149);
}
