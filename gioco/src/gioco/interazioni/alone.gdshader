// Gli aloni (aloni.gd): un rettangolo arrotondato disegnato per terra (o sul piano su cui la cosa poggia) attorno a ogni
// cosa con cui si può fare qualcosa nella stanza in cui sono. Una linea sottile chiara con un filo scuro ai lati (si
// legge sui pavimenti chiari come su quelli scuri) e un velo appena accennato dentro, fermi;
// quello della cosa a tiro più forte, arancio, che pulsa piano. Un'istanza del MultiMesh per alone: la quadra (PlaneMesh
// 1×1) è scalata alla misura dell'alone, che arriva anche in INSTANCE_CUSTOM (forza, a tiro 0/1, larghezza, profondità
// in metri) così la linea ha lo stesso spessore in metri su tutti. Si taglia come l'edificio (taglio.gdshaderinc):
// una cosa sopra il taglio non c'è, e nemmeno il suo alone.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://src/stile/taglio.gdshaderinc"

uniform vec4 colore : source_color = vec4(1.0, 0.86, 0.42, 1.0);
uniform vec4 colore_a_tiro : source_color = vec4(0.94, 0.64, 0.23, 1.0);
uniform float spessore = 0.065;     // m: la linea
uniform float raggio = 0.12;        // m: gli angoli arrotondati
uniform float velo = 0.22;          // quanto si vede il dentro rispetto alla linea
uniform vec4 filo : source_color = vec4(0.12, 0.09, 0.05, 1.0);
uniform float filo_forza = 0.6;     // il filo scuro ai lati della linea

varying vec4 dati;

void vertex() {
	dati = INSTANCE_CUSTOM;
}

void fragment() {
	vec3 mondo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (taglio_vista(PROJECTION_MATRIX) && mondo.y > taglio_soglia(mondo) + 0.05) {
		discard;
	}
	vec2 dim = max(dati.zw, vec2(0.1));
	vec2 p = (UV - 0.5) * dim;
	vec2 h = dim * 0.5 - spessore;
	float r = min(raggio, min(h.x, h.y));
	vec2 q = abs(p) - (h - r);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;    // < 0 dentro il rettangolo arrotondato
	float aa = max(fwidth(d), 0.002);
	float linea = 1.0 - smoothstep(spessore * 0.5 - aa, spessore * 0.5 + aa, abs(d));
	float bordo = (1.0 - smoothstep(spessore - aa, spessore + aa, abs(d))) * filo_forza;
	float dentro = (1.0 - smoothstep(-aa, aa, d)) * velo;
	float a_tiro = step(0.5, dati.y);
	float battito = 1.0 - a_tiro * 0.35 * (0.5 + 0.5 * sin(TIME * 2.5));
	vec3 chiaro = mix(colore.rgb, colore_a_tiro.rgb, a_tiro);
	ALBEDO = mix(filo.rgb, chiaro, max(linea, step(bordo, dentro)));
	ALPHA = clamp(max(max(linea, bordo), dentro) * dati.x * battito, 0.0, 1.0);
}
