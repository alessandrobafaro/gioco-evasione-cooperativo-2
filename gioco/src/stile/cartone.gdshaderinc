// Ombreggiatura da cartone, comune a tutti i materiali di Stile (opachi e trasparenti).
// Imita l'anteprima di Blender (asset/blender/comune.py, stile_cartoon): il colore pieno della palette dove batte la
// luce, lo stesso colore più scuro (solo luce ambiente) dove non batte, con un passaggio netto.
// La luce ambiente la mette l'Environment di Stile.ambiente(); qui c'è solo la luce diretta, a bande.
//
// Le luci non si sommano: vince la più forte (max). Così due lampade vicine in un corridoio non bruciano i colori e
// il bordo fra le bande resta uno solo.

uniform vec4 colore : source_color = vec4(1.0);
uniform vec3 luce_propria = vec3(0.0);     // emissione, già in lineare e moltiplicata per l'energia

// soglie delle bande sul coseno fra normale e luce (come il Toon BSDF dell'anteprima: Size 0.75 → cos 67,5° ≈ 0,38)
const float SOGLIA_LUCE = 0.36;       // sopra: luce piena
const float SOGLIA_PENOMBRA = 0.02;   // fra le due: penombra; sotto: solo luce ambiente
const float PENOMBRA = 0.45;          // quanta luce diretta prende la penombra
const float MORBIDO = 0.035;          // mezza larghezza del passaggio fra due bande
const float LUCE_MASSIMA = 0.6;       // tetto della luce diretta (0,44 = colore pieno): sotto una lampada niente macchie bianche


float cartone_banda(float ndl) {
	float b = smoothstep(SOGLIA_PENOMBRA - MORBIDO, SOGLIA_PENOMBRA + MORBIDO, ndl) * PENOMBRA;
	return mix(b, 1.0, smoothstep(SOGLIA_LUCE - MORBIDO, SOGLIA_LUCE + MORBIDO, ndl));
}


void light() {
	float ndl = dot(NORMAL, LIGHT);
	float att = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		// per il sole ATTENUATION è l'ombra: bordo netto
		att = smoothstep(0.1, 0.9, att);
	}
	// le luci puntiformi calano piano con la distanza (luce morbida negli interni); le bande le fa l'angolo
	vec3 c = min(LIGHT_COLOR * (cartone_banda(ndl) * att / PI), vec3(LUCE_MASSIMA));
	DIFFUSE_LIGHT = max(DIFFUSE_LIGHT, c);
}
