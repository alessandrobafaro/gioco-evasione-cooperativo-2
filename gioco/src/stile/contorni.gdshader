// Contorno nero sottile, a schermo intero: si disegna su un quadrato che copre tutto lo schermo (Stile.contorni()).
// Legge la profondità della scena opaca e trova:
// - le sagome: un salto di profondità. Si guarda la derivata seconda dell'inverso della distanza, che sui piani è
//   zero, così i pavimenti visti di sbieco non fanno righe. La riga sta a cavallo del salto: piena sul lato vicino,
//   un po' più chiara sul lato lontano (fa da antialiasing);
// - gli spigoli: in Forward+ dalle normali della scena (quelle dei modelli: gli smussi morbidi non fanno righe,
//   gli spigoli vivi sì); in compatibility, dove le normali non ci sono, dalla piega della superficie ricavata dalla
//   profondità.
// I vetri e tutto ciò che è trasparente non scrivono la profondità: non hanno contorno (e il giocatore che sfuma
// perde il contorno con lui).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D profondita : hint_depth_texture, filter_linear, repeat_disable;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D normali : hint_normal_roughness_texture, filter_linear, repeat_disable;
#endif

uniform vec4 colore : source_color = vec4(0.118, 0.129, 0.149, 1.0);
uniform float intensita = 1.0;
uniform float spessore = 1.5;              // passo di campionamento in pixel su uno schermo alto 900 (riga ≈ 2 passi)
uniform float soglia_sagoma = 0.03;        // salto relativo di distanza che fa una sagoma
uniform float soglia_spigolo = 0.6;        // coseno fra due normali sotto il quale c'è uno spigolo (≈ 53°)
uniform float soglia_piega = 0.8;          // lo stesso per la piega ricavata dalla profondità (compatibility)
uniform float lato_lontano = 0.6;          // quanto è scura la metà della riga che sta sul lato lontano
uniform float distanza_piena = 22.0;       // fin qui il contorno è pieno
uniform float distanza_nulla = 70.0;       // da qui non c'è più
uniform bool diagnosi = false;             // mostra sagome (rosso), spigoli (verde) e distanza (blu)
uniform bool economico = false;            // contorni leggeri (qualità media): niente vicini in diagonale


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


#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
vec3 normale(vec2 uv) {
	return normalize(textureLod(normali, uv, 0.0).xyz * 2.0 - 1.0);
}
#endif


// sagoma lungo la coppia di vicini (a, b) attorno a c, dagli inversi delle distanze: > 0 se c sta sul lato vicino
// di un salto, < 0 se sta sul lato lontano
float salto(float ic, float ia, float ib) {
	return (2.0 * ic - ia - ib) / max(max(ic, max(ia, ib)), 1e-6);
}


float sagoma(float lap) {
	float vicino = smoothstep(soglia_sagoma, soglia_sagoma * 2.0, lap);
	float lontano = smoothstep(soglia_sagoma, soglia_sagoma * 2.0, -lap) * lato_lontano;
	return max(vicino, lontano);
}


// piega della superficie in c lungo la coppia (a, c, b), dalle posizioni: 0 piatta, 1 spigolo
float piega(vec3 pa, vec3 pc, vec3 pb) {
	vec3 t1 = normalize(pc - pa);
	vec3 t2 = normalize(pb - pc);
	return 1.0 - smoothstep(soglia_piega - 0.08, soglia_piega + 0.08, dot(t1, t2));
}


void fragment() {
	float passo = max(1.0, spessore * VIEWPORT_SIZE.y / 900.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// in OpenGL la profondità non si filtra: un campione a mezzo pixel prenderebbe la profondità del pixel accanto e
	// le pareti viste di sbieco si riempirebbero di righe. Passi interi, al centro dei pixel.
	passo = floor(passo + 0.5);
	vec2 uv = (floor(FRAGCOORD.xy) + 0.5) / VIEWPORT_SIZE;
#else
	vec2 uv = SCREEN_UV;
#endif
	vec2 px = passo / VIEWPORT_SIZE;
	vec2 dx = vec2(px.x, 0.0);
	vec2 dy = vec2(0.0, px.y);
	vec3 pc = pos_vista(uv, INV_PROJECTION_MATRIX);
	vec3 pl = pos_vista(uv - dx, INV_PROJECTION_MATRIX);
	vec3 pr = pos_vista(uv + dx, INV_PROJECTION_MATRIX);
	vec3 pu = pos_vista(uv - dy, INV_PROJECTION_MATRIX);
	vec3 pd = pos_vista(uv + dy, INV_PROJECTION_MATRIX);

	// inverso della distanza: sui piani varia in modo lineare sullo schermo
	float ic = -1.0 / pc.z;
	float lx = salto(ic, -1.0 / pl.z, -1.0 / pr.z);
	float ly = salto(ic, -1.0 / pu.z, -1.0 / pd.z);
	float s = max(sagoma(lx), sagoma(ly));
	if (!economico) {
		vec3 p1 = pos_vista(uv - dx - dy, INV_PROJECTION_MATRIX);
		vec3 p2 = pos_vista(uv + dx + dy, INV_PROJECTION_MATRIX);
		vec3 p3 = pos_vista(uv + dx - dy, INV_PROJECTION_MATRIX);
		vec3 p4 = pos_vista(uv - dx + dy, INV_PROJECTION_MATRIX);
		float l1 = salto(ic, -1.0 / p1.z, -1.0 / p2.z);
		float l2 = salto(ic, -1.0 / p3.z, -1.0 / p4.z);
		s = max(s, max(sagoma(l1), sagoma(l2)));
	}

	float e = 0.0;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 nc = normale(uv);
	vec3 nl = normale(uv - dx);
	vec3 nr = normale(uv + dx);
	vec3 nu = normale(uv - dy);
	vec3 nd = normale(uv + dy);
	// coppie a cavallo del centro (righe continue anche sugli smussi stretti) e centro con i vicini (creste sottili)
	float m = min(dot(nl, nr), dot(nu, nd));
	if (!economico) {
		m = min(m, min(min(dot(nc, nl), dot(nc, nr)), min(dot(nc, nu), dot(nc, nd))));
	}
	e = 1.0 - smoothstep(soglia_spigolo - 0.08, soglia_spigolo + 0.08, m);
#else
	// dove c'è un salto la piega non vuol dire niente
	float ex = piega(pl, pc, pr) * (1.0 - step(soglia_sagoma, abs(lx)));
	float ey = piega(pu, pc, pd) * (1.0 - step(soglia_sagoma, abs(ly)));
	e = max(ex, ey);
#endif

	float dist = -pc.z;
	float sfuma = 1.0 - smoothstep(distanza_piena, distanza_nulla, dist);
	ALBEDO = colore.rgb;
	ALPHA = clamp(max(s, e) * sfuma * intensita, 0.0, 1.0);
	if (diagnosi) {
		ALBEDO = vec3(s, e, fract(dist) * 0.3);
		ALPHA = 1.0;
	}
}
