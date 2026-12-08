// Le linee d'inchiostro dello stile fumetto (ARCHITETTURA.md, «Lo stile fumetto»): un quadrato davanti alla telecamera
// della vista isometrica (src/stile/linee.gd, figlio della Camera3D di TelecameraGiocatore) che legge SOLO la
// profondità della scena opaca e ci disegna sopra l'inchiostro. Niente lettura dello schermo, niente buffer delle
// normali (Compatibility non li ha), niente campioni a caso, niente derivate.
//
// Perché regge: nella vista isometrica la proiezione è ortografica e la profondità è lineare, a 24 bit su 120 m (un
// passo ogni 7 µm), e uguale in tutto lo schermo; le soglie sono in metri e in pixel, fisse. Un pixel diventa
// d'inchiostro solo per i vicini fissi (sempre gli stessi, a distanza intera: texelFetch, niente filtri) che stanno
// fuori dal suo piano tangente, e la sua decisione non dipende da nient'altro. Quando la telecamera si sposta di un
// niente una linea può spostarsi di un pixel, ma non comparire e sparire. (L'occlusione ambientale a schermo che
// sfarfallava, ef358a6, leggeva la profondità prospettica di allora, non lineare, con campioni a spirale ruotati a caso
// e la media sui quadretti 2×2 fatta con le derivate.)
//
// Per ogni pixel, `qualita` decide quanti vicini legge: alta 16 (i quattro lati e le quattro diagonali a un pixel, e
// otto «salti del cavallo» a 2,2 pixel), media 8 (lati e diagonali), bassa 4 (i lati): 17, 9 e 5 letture con il
// centro. Con i lati si stima il piano tangente (per ogni asse la differenza più piccola, a destra o a sinistra: quella
// che sta sulla stessa superficie). Poi, per ogni vicino:
//   - sagoma: il vicino sta dietro il piano di più di `salto` metri, più quanti metri fa un pixel (e un terzo per
//     ogni pixel di distanza: da lontano i piccoli salti dentro una cosa piccola, il braccio davanti al corpo di
//     una persona a zoom 30, non fanno linea, e la persona resta colorata):
//     il pixel è sull'oggetto davanti, e si annerisce se la linea, larga `sagoma` pixel per il 70 % dentro
//     l'oggetto, arriva fin lì. Contro lo sfondo (la carta) più larga (`contorno_esterno`). Se due vicini opposti
//     stanno tutti e due dietro, il pixel è su una cosa sottile (sbarre, tubi, gambe, ringhiere: le regole SOTTILE
//     della prova di stile, anche per le inferriate fuse nel pavimento, che il nome non ce l'hanno più) e la linea
//     è `sottile`;
//   - il vicino sta davanti: il pixel è dietro la sagoma di un altro oggetto, e prende al più `fuori` pixel
//     d'inchiostro (il 30 % della linea, che sporge dall'oggetto davanti);
//   - piega: con due vicini opposti sulla stessa superficie (niente salti), l'angolo fra le due pendenze (da una
//     parte e dall'altra del pixel) passa `piega_da`–`piega_a` radianti: uno spigolo vivo (un mobile sul pavimento,
//     lo spigolo di un muro). La pendenza è la profondità per metro di schermo, e l'angolo viene dall'arcotangente:
//     le facce viste di taglio non fanno pieghe finte, e le sfaccettature delle cose tonde (22° al più) restano sotto.
//     Le pieghe sono al 90 %, e da zoom 12 a zoom 30 calano fino al 45 % (le sfaccettature delle cose piccole sono di
//     un pixel o due).
// Le scritte e le decalcomanie (a pochi millimetri dalla superficie) stanno sotto `salto`: niente linea, come la regola
// «scritta|tacche|Righe» della prova di stile.
//
// Lo spessore va con l'altezza dello schermo (le misure sono per uno schermo alto 1000 pixel) e con lo zoom
// (`spessore`, lo mette linee.gd: più sottili da lontano, così a zoom 30 il disegno non diventa nero). Il
// tremolio (`tremolio` pixel, `varia_spessore`) sposta i vicini con un rumore attaccato al mondo (il punto dove cade
// l'origine del mondo sullo schermo: spostando la vista il rumore va con il disegno e le linee non ci scivolano sopra);
// con `ribollio` > 0 il rumore cambia tante volte al secondo (le linee «ribollono» come in un cartone animato a mano).
// Il registro (`registro` pixel) sposta tutte le linee rispetto ai colori, come una stampa a più passaggi fuori registro.
//
// È la prima cosa trasparente dopo le ombre di contatto (render_priority −100 in linee.gd; le ombre −128): vetri,
// aloni, evidenziatura, velo delle stanze e sagome dei compagni vengono dopo e si posano sul disegno inchiostrato.
// Solo con la telecamera ortografica della vista isometrica: con una prospettica non disegna niente.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

#include "res://src/stile/fumetto.gdshaderinc"

uniform sampler2D profondita : hint_depth_texture, filter_nearest, repeat_disable;

uniform int qualita = 2;                 // 2 alta (17 letture per pixel), 1 media (9), 0 bassa (5)
uniform float sagoma = 5.0;              // larghezza delle sagome, in pixel (schermo alto 1000)
uniform float sottile = 2.2;             // ... delle cose sottili
uniform float contorno_esterno = 1.6;    // moltiplica le sagome contro lo sfondo
uniform float fuori = 1.0;               // pixel al più che la sagoma sporge dall'oggetto davanti
uniform float salto = 0.03;              // metri: un salto di profondità più piccolo non fa sagoma
uniform float piega_da = 0.42;           // radianti: angolo fra le pendenze da cui comincia una piega …
uniform float piega_a = 0.64;            // … e da cui è piena
uniform float spessore = 1.0;            // moltiplica tutte le linee (lo zoom)
uniform float tremolio = 0.0;            // pixel: quanto si spostano i vicini (0 = linee dritte)
uniform float varia_spessore = 0.0;      // quanto cambia lo spessore lungo le linee (0..1)
uniform float ribollio = 0.0;            // volte al secondo che il tremolio cambia (0 = mai: fermo)
uniform float registro = 1.0;            // pixel: le linee spostate rispetto ai colori
uniform float opacita = 1.0;

// I vicini, a coppie opposte (2k, 2k+1): lati, diagonali, salti del cavallo.
const ivec2 VICINI[16] = ivec2[](ivec2(1, 0), ivec2(-1, 0), ivec2(0, 1), ivec2(0, -1),
		ivec2(1, 1), ivec2(-1, -1), ivec2(-1, 1), ivec2(1, -1),
		ivec2(2, 1), ivec2(-2, -1), ivec2(1, 2), ivec2(-1, -2), ivec2(-1, 2), ivec2(1, -2), ivec2(-2, 1), ivec2(2, -1));

void vertex() {
	// il quadrato 2×2 copre lo schermo intero
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// Il valore grezzo del buffer di profondità nel pixel p (tenuto dentro lo schermo).
float grezza(ivec2 p, ivec2 dim) {
	return texelFetch(profondita, clamp(p, ivec2(0), dim - 1), 0).r;
}

// Lo sfondo: dove non c'è niente il buffer è al piano lontano (1 in OpenGL; 0 con la profondità rovesciata di Vulkan).
bool sfondo(float d) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return d >= 0.999999;
#else
	return d <= 0.000001;
#endif
}

// La distanza lungo la vista, in metri (più grande = più lontano), dalla proiezione ortografica.
float distanza(float d, mat4 P) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	float ndc = d * 2.0 - 1.0;
#else
	float ndc = d;
#endif
	return -(ndc - P[3][2]) / P[2][2];
}

void fragment() {
	if (PROJECTION_MATRIX[3][3] < 0.5) {
		discard;
	}
	ivec2 dim = textureSize(profondita, 0);
	float pixel = float(dim.y) / 1000.0;
	// metri di mondo per pixel (abs: nel Compatibility la proiezione verso un render target ha l'asse y rovesciato)
	float s = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * float(dim.y));
	int passo = max(1, int(floor(pixel + 0.25)));                   // i vicini più lontani sugli schermi grandi
	int n = qualita >= 2 ? 16 : (qualita == 1 ? 8 : 4);

	// il tremolio: un rumore attaccato al mondo (l'origine del mondo sullo schermo), che ribolle se si vuole
	vec4 o = PROJECTION_MATRIX * VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	vec2 ancora = (o.xy / o.w * 0.5 + 0.5) * vec2(dim);
	vec2 fc = (FRAGCOORD.xy - ancora) / pixel;
	float scatto = ribollio > 0.0 ? floor(TIME * ribollio) : 0.0;
	vec2 tr = vec2(0.0);
	float varia = 1.0;
	if (tremolio > 0.0) {
		tr = vec2(fumetto_rumore(fc / 38.0 + scatto * 13.7), fumetto_rumore(fc / 38.0 + scatto * 13.7 + 41.0)) - 0.5;
		varia = 1.0 + (fumetto_rumore(fc / 23.0 - scatto * 7.1) - 0.5) * 2.0 * varia_spessore;
	}
	ivec2 c = ivec2(floor(FRAGCOORD.xy - vec2(registro * pixel) + tr * 2.0 * tremolio * pixel));

	float d0 = grezza(c, dim);
	bool sfondo0 = sfondo(d0);
	float D0 = distanza(d0, PROJECTION_MATRIX);

	// i vicini
	float D[16];
	bool sf[16];
	for (int i = 0; i < 16; i++) {
		if (i >= n) {
			break;
		}
		float d = grezza(c + VICINI[i] * passo, dim);
		sf[i] = sfondo(d);
		D[i] = distanza(d, PROJECTION_MATRIX);
	}

	// il piano tangente, dai lati (metri per pixel): per ogni asse la differenza più piccola; se tutte e due sono un
	// salto, il pixel è una cosa sottile su quell'asse e il piano si prende di fronte
	float fp = float(passo);
	float limite = salto + 2.0 * s * fp;
	float dx1 = D[0] - D0;
	float dx2 = D0 - D[1];
	float dy1 = D[2] - D0;
	float dy2 = D0 - D[3];
	float gx = abs(dx1) < abs(dx2) ? dx1 : dx2;
	float gy = abs(dy1) < abs(dy2) ? dy1 : dy2;
	gx = abs(gx) > limite ? 0.0 : gx / fp;
	gy = abs(gy) > limite ? 0.0 : gy / fp;

	// chi sta dietro e chi davanti al piano
	bool dietro[16];
	bool davanti[16];
	bool sottile_qui = false;
	for (int i = 0; i < 16; i++) {
		if (i >= n) {
			break;
		}
		vec2 off = vec2(VICINI[i] * passo);
		float scarto = D[i] - (D0 + gx * off.x + gy * off.y);
		float soglia = salto + (0.35 * length(off) + 1.0) * s;
		dietro[i] = !sfondo0 && (scarto > soglia || sf[i]);
		davanti[i] = !sf[i] && (scarto < -soglia || sfondo0);
		if (i % 2 == 1 && dietro[i] && dietro[i - 1]) {
			sottile_qui = true;
		}
	}

	// sagome
	float largo = pixel * spessore * varia;
	float dentro = 0.7 * (sottile_qui ? sottile : sagoma) * largo;
	float fuori_px = min(0.3 * sagoma * largo, fuori * pixel * spessore);
	float inchiostro = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= n) {
			break;
		}
		float r = length(vec2(VICINI[i] * passo));
		if (dietro[i]) {
			float w = dentro * (sf[i] ? contorno_esterno : 1.0);
			inchiostro = max(inchiostro, clamp(w - (r - 1.0), 0.0, 1.0));
		} else if (davanti[i]) {
			float w = fuori_px * (sfondo0 ? contorno_esterno : 1.0);
			inchiostro = max(inchiostro, clamp(w - (r - 1.0), 0.0, 1.0));
		}
	}

	// pieghe: lati e diagonali (le coppie 0–3, e 4–7 se ci sono)
	float piega = 0.0;
	if (!sfondo0) {
		int coppie = min(n, 8) / 2;
		for (int k = 0; k < 4; k++) {
			if (k >= coppie) {
				break;
			}
			int a = 2 * k;
			int b = a + 1;
			if (dietro[a] || davanti[a] || dietro[b] || davanti[b]) {
				continue;
			}
			float r = length(vec2(VICINI[a] * passo)) * s;
			float avanti = atan((D[a] - D0) / r);
			float indietro = atan((D0 - D[b]) / r);
			piega = max(piega, smoothstep(piega_da, piega_a, abs(avanti - indietro)));
		}
	}

	// da lontano le pieghe calano (a metà a 30 m): le sfaccettature delle cose piccole (le persone) sono di un pixel o due
	piega *= mix(0.9, 0.45, smoothstep(12.0, 30.0, 2.0 / abs(PROJECTION_MATRIX[1][1])));
	float a = max(inchiostro, piega) * opacita;
	if (a < 0.004) {
		discard;
	}
	ALBEDO = fumetto_uscita_piatta(fumetto_inchiostro.rgb);
	ALPHA = a;
}
