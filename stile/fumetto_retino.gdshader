// Vetri, acqua e trasparenti nello stile "fumetto all'italiana": una velatura del loro colore stampata a retino.
//
// La passata a tutto schermo (fumetto_post.gdshader) inchiostra solo la scena opaca e va per prima fra le cose
// trasparenti (render_priority -128): i vetri vengono dopo e si posano sopra il disegno già finito, con le sue
// linee e la sua carta, come una velatura di colore. Il colore è fatto di puntini fitti (il retino tipografico dei
// fumetti stampati) su un velo più leggero: più il materiale di partenza era opaco (alfa), più copre. Come il
// tratteggio, i puntini sono attaccati alla superficie e hanno una densità costante sullo schermo (due griglie, una
// il doppio dell'altra, sfumate fra loro). Le forme tonde (bicchieri, bottiglie) hanno la loro linea di sagoma,
// fatta qui (la passata non le vede); le lastre piane no: la linea la fa il telaio.
// I vetri non fanno ombra.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

#define FUMETTO_OGGETTI
#include "res://stile/fumetto_comune.gdshaderinc"

uniform vec4 colore : source_color = vec4(0.66, 0.83, 0.9, 1.0); // colore della palette (M_vetro, M_acqua, ...)
uniform float alfa : hint_range(0.0, 1.0) = 0.35;                // opacità del materiale di partenza
uniform float passo_puntini = 4.0;                               // distanza fra i puntini, in pixel (schermo alto 1000)
uniform float sagoma = 2.5;                                      // linea di sagoma delle forme tonde, in pixel

varying vec3 v_punto;
varying vec3 v_normale;

void vertex() {
	vec3 punto, normale;
	VERTEX = fumetto_vertice(VERTEX, NORMAL, MODEL_MATRIX, punto, normale);
	v_punto = punto;
	v_normale = normale;
}

// distanza (in passi della griglia) dal centro del puntino più vicino di una griglia a passo 1
float dal_puntino(vec2 g) {
	return length(g - floor(g + 0.5));
}

void fragment() {
	if (IN_SHADOW_PASS) {
		discard;
	}
	float pixel = VIEWPORT_SIZE.y / 1000.0;
	// ---- i puntini, sul piano della superficie, in una griglia a 45° come il retino da stampa
	vec3 n = abs(normalize(v_normale));
	int asse = (n.y >= n.x && n.y >= n.z) ? 1 : (n.x >= n.z ? 0 : 2);
	vec2 q = fumetto_piano(v_punto, asse, v_normale[asse] >= 0.0 ? 1.0 : -1.0);
	q = vec2(q.x + q.y, q.y - q.x) * 0.70711;
	vec2 gq = max(fwidth(q), vec2(1e-7));
	float g = max(gq.x, gq.y);                      // unità per pixel
	float liv = log2(passo_puntini * pixel * g / 0.01);
	float i = floor(liv);
	float t = smoothstep(0.0, 1.0, liv - i);
	float P = 0.01 * exp2(i);
	float r = sqrt(clamp(0.2 + alfa * 0.6, 0.2, 0.7) / PI);  // raggio dei puntini, in passi della griglia
	float px_a = P / g;                             // pixel per passo, griglia fine e grossa
	float da = dal_puntino(q / P);
	float db = dal_puntino(q / (2.0 * P));
	// griglia fine (passo P) che sparisce, griglia grossa (passo 2P) che cresce: antialiasati
	float pa = clamp((r * (1.0 - t) - da) * px_a + 0.5, 0.0, 1.0);
	float pb = clamp((r * mix(0.5, 1.0, t) - db) * 2.0 * px_a + 0.5, 0.0, 1.0);
	float puntini = max(pa, pb);
	// ---- colore: come quelli della passata, un poco sbiadito verso la carta
	vec3 A = mix(colore.rgb, fumetto_lineare(fumetto_carta.rgb), 0.12);
	float velo = alfa * 0.6;
	float pieno = clamp(alfa * 1.4 + 0.25, 0.0, 0.9);
	ALBEDO = A;
	ALPHA = mix(velo, pieno, puntini);
	// ---- la sagoma delle forme tonde: dove la superficie gira di taglio (N·V va a 0), larga "sagoma" pixel
	float nv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float d_px = nv / max(fwidth(nv), 1e-5);        // pixel fino al bordo
	float bordo = clamp(sagoma * pixel - d_px + 0.5, 0.0, 1.0) * smoothstep(0.5, 0.25, nv);
	ALBEDO = mix(ALBEDO, fumetto_lineare(fumetto_inchiostro.rgb), bordo);
	ALPHA = max(ALPHA, bordo);
	EMISSION = ALBEDO * fumetto_ambiente.rgb;
	// (il peso della linea e il numero non servono: i vetri non scrivono il buffer delle normali)
	ROUGHNESS = fumetto_codice_linea(peso_linea, fumetto_numero_oggetto(id_oggetto, MODEL_MATRIX));
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT = fumetto_luce(DIFFUSE_LIGHT, NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, fumetto_soglia_luce);
}
