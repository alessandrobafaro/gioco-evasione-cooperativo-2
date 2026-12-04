// Occlusione ambientale a schermo intero: scurisce dove la luce diffusa arriva meno (gli angoli fra muri, pavimento
// e soffitto, sotto i mobili, dietro e fra le persone). Si disegna su un quadrato che copre tutto lo schermo
// (Stile.occlusione_ambientale()), prima di vetri e scritte, e legge solo la profondità della scena opaca: funziona
// uguale in OpenGL (compatibility) e in Vulkan, e costa uguale con 10 o 10.000 oggetti.
//
// Per ogni pixel: la posizione e la normale ricavate dalla profondità, poi `campioni` punti a spirale in un disco di
// `raggio` metri; ogni punto che sta sopra il piano della superficie toglie luce, meno se è lontano. La spirale è
// ruotata in modo diverso nei quattro pixel di ogni quadretto 2×2 e il risultato è la loro media (con le derivate):
// così pochi campioni bastano e non resta la grana.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D profondita : hint_depth_texture, filter_nearest, repeat_disable;

uniform vec4 colore : source_color = vec4(0.05, 0.06, 0.09, 1.0);   // il colore dell'ombra (quasi nero, appena freddo)
uniform int campioni = 16;                 // punti per pixel (qualità alta 16, media 10)
uniform float raggio = 0.45;               // metri: fin dove un oggetto toglie luce
uniform float intensita = 1.0;
uniform float massimo = 0.62;              // l'ombra più scura (0 niente, 1 nero)
uniform float distanza_piena = 28.0;       // fin qui l'effetto è pieno
uniform float distanza_nulla = 55.0;       // da qui non c'è più
uniform bool diagnosi = false;             // mostra solo l'occlusione, bianco su nero

const int CAMPIONI_MASSIMI = 16;
const float GIRI = 7.0;                    // giri della spirale
const float RAGGIO_SCHERMO = 0.14;         // il disco non supera questa frazione dell'altezza dello schermo


void vertex() {
	// il quadrato 2×2 copre lo schermo intero, davanti a tutto
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}


vec3 pos_vista(vec2 uv, mat4 inv_proj) {
	float d = textureLod(profondita, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = inv_proj * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
#else
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
#endif
	return v.xyz / v.w;
}


void fragment() {
	// sempre al centro dei pixel: la profondità non si filtra
	vec2 pixel = floor(FRAGCOORD.xy);
	vec2 uv = (pixel + 0.5) / VIEWPORT_SIZE;
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec3 pc = pos_vista(uv, INV_PROJECTION_MATRIX);
	float dist = -pc.z;
	float sfuma = 1.0 - smoothstep(distanza_piena, distanza_nulla, dist);
	float occ = 0.0;
	if (sfuma > 0.0) {
		// normale dalla profondità: per ogni asse il vicino che sta sulla stessa superficie (quello con meno salto)
		vec3 pl = pos_vista(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
		vec3 pr = pos_vista(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
		vec3 pu = pos_vista(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
		vec3 pd = pos_vista(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
		vec3 tx = abs(pr.z - pc.z) < abs(pc.z - pl.z) ? pr - pc : pc - pl;
		vec3 ty = abs(pd.z - pc.z) < abs(pc.z - pu.z) ? pd - pc : pc - pu;
		vec3 n = normalize(cross(tx, ty));
		if (dot(n, pc) > 0.0) {
			n = -n;
		}

		// il disco sullo schermo: `raggio` metri alla distanza del pixel, con un tetto vicino alla telecamera
		float scala = abs(PROJECTION_MATRIX[1][1]) * 0.5 * VIEWPORT_SIZE.y / dist;     // pixel per metro
		float r_px = min(raggio * scala, RAGGIO_SCHERMO * VIEWPORT_SIZE.y);
		float r = r_px / scala;
		float r2 = r * r;
		if (r_px >= 2.0) {
			// rotazione: quattro quarti di passo diversi nei pixel del quadretto 2×2, e un giro a caso per quadretto
			vec2 q = floor(pixel * 0.5);
			float caso = fract(52.9829189 * fract(dot(q, vec2(0.06711056, 0.00583715))));
			vec2 m = mod(pixel, 2.0);
			float quarto = m.x * 2.0 + m.y * (3.0 - 4.0 * m.x);      // 0 2 / 3 1
			int n_campioni = clamp(campioni, 4, CAMPIONI_MASSIMI);
			float passo_angolo = 6.2831853 / float(n_campioni);
			float fase = caso * 6.2831853 + quarto * 0.25 * passo_angolo;
			float margine = 0.012 + 0.0025 * dist;
			float somma = 0.0;
			for (int i = 0; i < n_campioni; i++) {
				float a = (float(i) + 0.5 + quarto * 0.25) / float(n_campioni);
				float ang = a * GIRI * 6.2831853 + fase;
				vec2 sposta = floor(vec2(cos(ang), sin(ang)) * (a * r_px) + 0.5);
				vec3 v = pos_vista(uv + sposta * px, INV_PROJECTION_MATRIX) - pc;
				float vv = dot(v, v);
				float vn = dot(v, n);
				// quanto il punto sta sopra il piano della superficie (il coseno con la normale), meno se è lontano.
				// Ogni campione pesa al più 1: un oggetto sottile che ne prende uno solo non fa grana
				float f = max(1.0 - vv / r2, 0.0);
				somma += f * f * max((vn - margine) * inversesqrt(vv + 0.0001), 0.0);
			}
			occ = clamp(somma * 3.4 / float(n_campioni) * intensita, 0.0, 1.0);
		}
	}
	// media sui quattro pixel del quadretto 2×2. Sempre, anche a cavallo di un bordo: saltarla solo in certi pixel
	// trasforma le fessure sottili e oblique in righe tratteggiate
	vec2 pari = mod(pixel, 2.0) - 0.5;
	occ -= dFdx(occ) * pari.x;
	occ -= dFdy(occ) * pari.y;
	occ = clamp(occ, 0.0, 1.0) * sfuma;
	ALBEDO = colore.rgb;
	ALPHA = min(occ, massimo);
	if (diagnosi) {
		ALBEDO = vec3(1.0 - occ);
		ALPHA = 1.0;
	}
}
