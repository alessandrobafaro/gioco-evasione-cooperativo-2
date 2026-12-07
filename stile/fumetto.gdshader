// Materiale degli oggetti (opachi) nello stile "fumetto all'italiana".
//
// Colore piatto della palette; ombra in due toni con il bordo netto; tratteggio diagonale dove non arriva luce,
// incrociato dove è più fondo; oggetti un po' storti. Le linee d'inchiostro, la carta e i colori da stampa li fa
// la passata a tutto schermo (fumetto_post.gdshader), che legge il peso della linea scritto qui nella ruvidità.
//
// Come fa il tratteggio "solo dove non arriva luce" con qualsiasi numero di luci: fragment() disegna sempre le
// righe nel colore (ALBEDO), e la luce d'ambiente (EMISSION) le mostra; light() viene chiamata per ogni luce e,
// oltre a dare la luce a due toni (DIFFUSE_LIGHT, che Godot moltiplica per ALBEDO), restituisce in SPECULAR_LIGHT
// (che Godot somma così com'è) il colore tolto dalle righe, moltiplicato per tutta la luce che lo avrebbe
// illuminato. DIFFUSE_LIGHT e SPECULAR_LIGHT si leggono e si scrivono a ogni luce: SPECULAR_LIGHT si ricalcola
// tutto dalla luce raccolta fin lì, così il risultato non dipende né dal numero né dall'ordine delle luci.
// Dove non arriva nessuna luce light() non compensa niente e le righe restano. Le luci forti (sopra
// fumetto_luce_piena) tolgono tutte le righe; quelle deboli (sopra fumetto_luce_debole) solo le incrociate.
//
// I parametri per oggetto sono "instance uniform": li mette Fumetto.applica() (stile/fumetto.gd) secondo la
// tabella delle regole sui nomi; quelli globali sono in fumetto_comune.gdshaderinc.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

#define FUMETTO_OGGETTI
#include "res://stile/fumetto_comune.gdshaderinc"

// ---- materiale (uno per colore della palette)
uniform vec4 colore : source_color = vec4(0.8, 0.8, 0.8, 1.0); // colore della palette (M_<voce>)
uniform float luce : hint_range(0.0, 10.0) = 0.0;               // luce propria (schermi, lampade, LED): se > 0 il
                                                                // colore resta acceso e piatto, senza tratteggio
uniform float tratteggio_materiale : hint_range(0.0, 1.0) = 1.0; // meno tratteggio su questo colore (pelle, occhi)

varying vec3 v_punto;       // punto e normale su cui si disegna il tratteggio (oggetto o mondo, prima delle storture)
varying vec3 v_normale;
varying vec3 v_colore;      // per light(): il colore senza righe ...
varying float v_righe;      // ... la copertura delle righe disegnate (le due famiglie insieme) ...
varying float v_righe1;     // ... quella del tratteggio semplice ...
varying float v_righe2;     // ... e quella dell'incrociato
varying float v_soglia;     // soglia della luce, un poco mossa: il bordo dell'ombra non è un taglio di riga

void vertex() {
	vec3 punto, normale;
	VERTEX = fumetto_vertice(VERTEX, NORMAL, MODEL_MATRIX, punto, normale);
	v_punto = punto;
	v_normale = normale;
}

void fragment() {
	vec3 A = colore.rgb;
	float numero = fumetto_numero_oggetto(id_oggetto, MODEL_MATRIX);
	ROUGHNESS = fumetto_codice_linea(peso_linea, numero);
	METALLIC = 0.0;
	if (luce > 0.0) {
		// schermi e lampade: colore acceso, piatto
		ALBEDO = vec3(0.0);
		EMISSION = A;
		v_colore = A;
		v_righe = 0.0;
		v_righe1 = 0.0;
		v_righe2 = 0.0;
		v_soglia = 2.0;
	} else {
		// le righe: due famiglie diagonali, "/" e "\", sui piani degli assi (triplanare sfumato), un poco ondulate
		vec3 n = normalize(v_normale);
		vec3 pesi = fumetto_pesi(n);
		float pixel = VIEWPORT_SIZE.y / 1000.0;
		float passo = fumetto_passo * pixel;
		float spessore = fumetto_spessore * pixel;
		const vec2 D1 = vec2(0.7880, 0.6157);   // "/" a 52°
		const vec2 D2 = vec2(0.6157, -0.7880);  // "\" a -38°
		float r1 = 0.0;
		float r2 = 0.0;
		// (niente "if" qui dentro: le derivate dello schermo vanno calcolate in tutti i pixel)
		for (int i = 0; i < 3; i++) {
			vec2 q = fumetto_piano(v_punto, i, n[i] >= 0.0 ? 1.0 : -1.0);
			q += vec2(fumetto_rumore(q * 3.1), fumetto_rumore(q * 3.1 + 7.3)) * 0.008;
			r1 += pesi[i] * fumetto_righe(dot(q, vec2(-D1.y, D1.x)), dot(q, D1), passo, spessore, 1.0);
			r2 += pesi[i] * fumetto_righe(dot(q, vec2(-D2.y, D2.x)), dot(q, D2), passo * 1.15, spessore * 0.86, 2.0);
		}
		float forza = tratteggio_materiale;
		float h1 = r1 * tratteggio * forza;
		// l'incrociato: il cielo lo toglie alle facce che non guardano in giù
		float su = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
		float fondo = incrociato * (1.0 - fumetto_cielo * smoothstep(-0.55, -0.25, su));
		float h2 = r2 * fondo * forza;
		float H = 1.0 - (1.0 - h1) * (1.0 - h2);
		ALBEDO = mix(A, fumetto_lineare(fumetto_inchiostro.rgb), H);
		EMISSION = ALBEDO * fumetto_ambiente.rgb;
		v_colore = A;
		v_righe = H;
		v_righe1 = h1;
		v_righe2 = h2;
		v_soglia = fumetto_soglia_luce + (fumetto_rumore3(v_punto * 7.0) - 0.5) * 0.12;
	}
}

void light() {
	DIFFUSE_LIGHT = fumetto_luce(DIFFUSE_LIGHT, NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, v_soglia);
	// quanto è forte la luce raccolta finora: le luci forti tolgono tutte le righe, quelle deboli le incrociate
	float forza = dot(DIFFUSE_LIGHT, FUMETTO_LUMA);
	float via1 = smoothstep(fumetto_luce_piena * 0.6, fumetto_luce_piena, forza);
	float via2 = max(via1, smoothstep(fumetto_luce_debole * 0.5, fumetto_luce_debole, forza));
	float restano = 1.0 - (1.0 - v_righe1 * (1.0 - via1)) * (1.0 - v_righe2 * (1.0 - via2));
	// il colore delle righe tolte, con tutta la luce (ambiente + luci) che lo avrebbe illuminato
	SPECULAR_LIGHT = (v_colore - fumetto_lineare(fumetto_inchiostro.rgb)) * (v_righe - restano) * (fumetto_ambiente.rgb + DIFFUSE_LIGHT);
}
