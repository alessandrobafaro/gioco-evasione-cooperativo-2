// Il corpo dei materiali da cartone trasparenti (vetri, liquidi, plastiche trasparenti): l'opacità è nell'alfa del
// colore. cartone_trasparente.gdshader e la variante per le persone, cartone_trasparente_intero.gdshader (vedi
// cartone.gdshaderinc). Già senza cull: un vetro tagliato non ha testa.
//
// Nel fumetto (fumetto_retino.gdshader della prova di stile) il colore è stampato a retino: puntini fitti su un velo
// più leggero (cartone_retino), più coprenti quanto più il materiale è opaco; colore piatto, senza luce. I vetri si
// disegnano dopo le linee d'inchiostro (che vedono solo la scena opaca) e ci si posano sopra, come una velatura. Le
// forme tonde in mano alle persone (bicchieri, bottiglie) hanno qui la loro linea di sagoma, dove la superficie gira di
// taglio; le lastre piane no: la linea la fa il telaio.
//
// Nella plastica lucida il vetro è una lastra di plexiglas: poco colore, più coprente dove gira di taglio, e i riflessi
// di uno studio; sulle lastre in piedi due colpi di luce in diagonale, fermi nel mondo.
#include "res://src/stile/cartone.gdshaderinc"

// I colpi di luce sulle lastre in piedi: x metri in diagonale lungo la lastra.
float vetro_colpi(float x) {
	float u = fract(x / 1.1) * 1.1;
	return smoothstep(0.10, 0.07, abs(u - 0.3)) + 0.8 * smoothstep(0.035, 0.015, abs(u - 0.48));
}

void vertex() {
	CARTONE_PLASTICA_VERTICE(fumetto_da_parametro(colore.rgb))
}

void fragment() {
	CARTONE_TAGLIA
	CARTONE_DERIVATE
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (plastica_accesa()) {
		vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 nv = normalize(NORMAL);
		vec3 nm = mat3(INV_VIEW_MATRIX) * nv;
		vec3 vv = plastica_verso_occhio(VERTEX, PROJECTION_MATRIX);
		float ndv = abs(dot(nv, vv));
		vec3 r = mat3(INV_VIEW_MATRIX) * (2.0 * dot(nv, vv) * nv - vv);
		float bordo = pow(1.0 - ndv, 3.0);
		float colpi = PLASTICA_PERSONA ? 0.0 : (1.0 - smoothstep(0.05, 0.2, abs(nm.y))) * vetro_colpi(p.x + p.z + p.y * 0.8);
		float luce = clamp(colpi * 0.55 + bordo * 0.6 + smoothstep(0.55, 0.95, r.y) * 0.2, 0.0, 1.0) * plastica_luce.a;
		ALBEDO = vec3(0.0);
		EMISSION = fumetto_uscita(mix(plastica_a * plastica_luce.rgb, vec3(1.0), luce));
		ALPHA = clamp(mix(colore.a * 0.85 + bordo * 0.35, 1.0, luce * 0.7), 0.0, 1.0);
	} else if (fumetto_acceso()) {
		float alfa = colore.a;
		float puntini = cartone_retino(VERTEX, NORMAL, INV_VIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE, MODEL_MATRIX,
				f_ddx, f_ddy, alfa);
		vec3 A = fumetto_lineare(fumetto_stampa(fumetto_da_parametro(colore.rgb)));
		float a = mix(alfa * 0.6, clamp(alfa * 1.4 + 0.25, 0.0, 0.9), puntini);
#ifdef INTERO
		float nv = abs(dot(normalize(NORMAL), normalize(VIEW)));
		float bordo = smoothstep(0.3, 0.12, nv);
		A = mix(A, fumetto_lineare(fumetto_inchiostro.rgb), bordo);
		a = max(a, bordo);
#endif
		ALBEDO = vec3(0.0);
		EMISSION = fumetto_uscita(A);
		ALPHA = a;
		fumetto_forte = vec3(0.0);
		fumetto_debole = vec3(0.0);
		fumetto_bordo = 2.0;
	} else {
		ALBEDO = colore.rgb;
		ALPHA = colore.a;
		EMISSION = luce_propria;
	}
}
