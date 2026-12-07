// Ombreggiatura da cartone, comune a tutti i materiali di Stile (opachi e trasparenti).
// Imita l'anteprima di Blender (asset/blender/comune.py, stile_cartoon): il colore pieno della palette dove batte la
// luce, lo stesso colore più scuro (solo luce ambiente) dove non batte, con un passaggio netto.
// La luce ambiente la mette l'Environment di Stile.ambiente(); qui c'è solo la luce diretta, a bande.
//
// Le luci non si sommano: vince la più forte (max). Così due lampade vicine in un corridoio non bruciano i colori e
// il bordo fra le bande resta uno solo.
//
// Il taglio della vista isometrica (taglio.gdshaderinc): ogni shader di Stile comincia fragment() con CARTONE_TAGLIA.
// Tre varianti, scelte con un #define prima di includere questo file (Stile.variante, «Le varianti per il taglio»):
//   (nessuna)  edificio e arredi: tagliati a taglio_quota (o a taglio_tetto sulle rampe delle scale);
//   SEZIONE    gli stessi, per i pezzi che il taglio attraversa (muri, porte, armadietti…): con cull_disabled, e le
//              facce di dietro, che si vedono solo dentro un pezzo tagliato, sono la «testa» piatta e scura del taglio
//              (TAGLIO_TESTA): il muro tagliato sembra pieno, non cavo;
//   INTERO     le persone e quello che hanno in mano: non si tagliano (e scrivono nello stencil per la sagoma).
// Nella mappa delle ombre (IN_SHADOW_PASS) non si taglia niente: in Forward+ le stanze restano all'ombra di muri e
// solai come prima. Con una telecamera prospettica (foto e prove con una telecamera loro) nemmeno: si vede tutto, e la
// SEZIONE scarta le facce di dietro come faceva cull_back.

#include "res://src/stile/taglio.gdshaderinc"

uniform vec4 colore : source_color = vec4(1.0);
uniform vec3 luce_propria = vec3(0.0);     // emissione, già in lineare e moltiplicata per l'energia

// il colore della testa dei pezzi tagliati (sRGB): un grigio scuro e freddo, come la testa dei muri nelle piante
const vec3 TAGLIO_TESTA = vec3(0.27, 0.29, 0.33);

// soglie delle bande sul coseno fra normale e luce (come il Toon BSDF dell'anteprima: Size 0.75 → cos 67,5° ≈ 0,38)
const float SOGLIA_LUCE = 0.36;       // sopra: luce piena
const float SOGLIA_PENOMBRA = 0.02;   // fra le due: penombra; sotto: solo luce ambiente
const float PENOMBRA = 0.45;          // quanta luce diretta prende la penombra
const float MORBIDO = 0.035;          // mezza larghezza del passaggio fra due bande
const float LUCE_MASSIMA = 0.6;       // tetto della luce diretta (0,44 = colore pieno): sotto una lampada niente macchie bianche



// Il colore della testa dei pezzi tagliati, pronto per EMISSION (in Forward+ i colori si scrivono in lineare).
vec3 cartone_testa() {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return TAGLIO_TESTA;
#else
	return pow(TAGLIO_TESTA, vec3(2.2));
#endif
}

// In testa a fragment(): toglie quello che sta sopra il taglio (non nella mappa delle ombre, solo per la vista
// isometrica).
#ifdef INTERO
#define CARTONE_TAGLIA
#elif defined(SEZIONE)
#define CARTONE_TAGLIA if (!IN_SHADOW_PASS) { if (!taglio_vista(PROJECTION_MATRIX)) { if (!FRONT_FACING) { discard; } } else if ((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y > taglio_soglia((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) { discard; } }
#else
#define CARTONE_TAGLIA if (!IN_SHADOW_PASS && taglio_vista(PROJECTION_MATRIX) && (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y > taglio_soglia((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) { discard; }
#endif
// In fondo a fragment(), dopo ALBEDO ed EMISSION: con SEZIONE, le facce di dietro sono la testa del taglio.
#ifdef SEZIONE
#define CARTONE_TESTA if (!FRONT_FACING) { ALBEDO = vec3(0.0); EMISSION = cartone_testa(); }
#else
#define CARTONE_TESTA
#endif

// In vertex(): con SEZIONE, nella vista isometrica, la testa (le facce di dietro) sta TESTA_AVANTI più vicina alla
// telecamera di dove sarebbe. Dentro un pezzo tagliato la testa è la faccia di dietro del pezzo, e dove il pezzo ne
// tocca un altro (un muro che continua in quello accanto, un manifesto appeso, i vestiti nell'armadietto) cade nello
// stesso piano della faccia davanti dell'altro: la profondità delle due differisce solo per gli arrotondamenti (i
// vertici compressi a 16 bit nel riquadro della mesh, i conti a 32 bit) e da un fotogramma all'altro, con la
// telecamera che si sposta di niente, vinceva ora l'una ora l'altra: le strisce che cambiano muovendo la vista
// (test/isometrica/foto_sfarfallio.gd; ARCHITETTURA.md, «Superfici che si contendono i pixel»). Spostata così vince
// sempre la testa, e il pezzo tagliato sembra pieno anche dove ne tocca un altro.
// Lo spostamento è lungo l'asse della vista, che nella proiezione ortografica non cambia il punto sullo schermo (solo la
// profondità), e la faccia è «di dietro» se la sua normale si allontana dalla telecamera: nella proiezione ortografica
// è la stessa cosa che decide FRONT_FACING. Si sposta nel vertex shader e non scrivendo DEPTH nel fragment, che
// spegnerebbe il test di profondità anticipato (early-Z) per tutti i pezzi tagliati.
// TESTA_AVANTI deve stare sopra quegli arrotondamenti (fino a qualche centesimo di millimetro, la compressione di un
// arredo di 3 m: 0,05 mm) e sotto lo spessore del pezzo più sottile che il taglio attraversa: più sottile, da davanti
// si vedrebbe la sua faccia di dietro (test/rifinitura/complanari.gd lo controlla).
const float TESTA_AVANTI = 0.0001;   // metri: un decimo di millimetro, 14 gradini della profondità a 24 bit su 120 m
#ifdef SEZIONE
#define CARTONE_TESTA_AVANTI if (taglio_vista(PROJECTION_MATRIX) && (MODELVIEW_NORMAL_MATRIX * NORMAL).z < 0.0) { VERTEX += inverse(mat3(MODEL_MATRIX)) * (INV_VIEW_MATRIX[2].xyz * TESTA_AVANTI); }
#else
#define CARTONE_TESTA_AVANTI
#endif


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
