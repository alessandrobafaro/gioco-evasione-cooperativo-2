// Il corpo dei materiali da cartone trasparenti (vetri, liquidi, plastiche trasparenti): l'opacità è nell'alfa del
// colore. cartone_trasparente.gdshader e la variante per le persone, cartone_trasparente_intero.gdshader (vedi
// cartone.gdshaderinc). Già senza cull: un vetro tagliato non ha testa.
//
// Nel fumetto (fumetto_retino.gdshader della prova di stile) il colore è stampato a retino: puntini fitti su un velo
// più leggero (cartone_retino), più coprenti quanto più il materiale è opaco; colore piatto, senza luce. I vetri si
// disegnano dopo le linee d'inchiostro (che vedono solo la scena opaca) e ci si posano sopra, come una velatura. Le
// forme tonde in mano alle persone (bicchieri, bottiglie) hanno qui la loro linea di sagoma, dove la superficie gira di
// taglio; le lastre piane no: la linea la fa il telaio.
#include "res://src/stile/cartone.gdshaderinc"

void fragment() {
	CARTONE_TAGLIA
	CARTONE_DERIVATE
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (fumetto_acceso()) {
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
