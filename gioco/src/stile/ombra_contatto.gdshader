// Ombra di contatto (l'occlusione ambientale di Stile, fatta di geometria): quadrati sottili appoggiati sulle
// superfici opache che MOLTIPLICANO il colore di quello che c'è sotto. Nessuna lettura della profondità o dello
// schermo, niente rumore, niente derivate: l'aspetto dipende solo dalla geometria, ferma come i muri.
//
// Un solo quadrato unitario (vertici (0,0,0) (1,0,0) (1,0,1) (0,0,1), UV = (x, z)) in un MultiMesh: la trasformazione
// dell'istanza lo stira (asse X lungo L metri, asse Z largo W metri) e INSTANCE_CUSTOM dice che cosa disegnare:
//   modo 0, fascia lungo uno spigolo concavo (pavimento contro muro, muro contro soffitto, angolo verticale):
//       custom = (forza, sfumatura all'inizio in m, sfumatura alla fine in m, 0); lo spigolo è il lato UV.y = 0, e
//       il buio cala come (1 - t)² attraverso la fascia; ai capi liberi (una porta, la fine di un muro) sfuma;
//   modo 1, macchia morbida (sotto un mobile, sotto una persona): un rettangolo arrotondato grande quanto il
//       quadrato, pieno fino a 2·sfumatura dal bordo e poi a zero; custom = (forza, sfumatura in m, distanza, 1);
//   modo 2 e 3, macchia di un dettaglio (una cosa posata su un mobile: libri, pentole, la tastiera): come il modo 1
//       (il 3 è tonda: il cerchio nel quadrato), ma si tira verso la telecamera di un decimo (sta a 2 mm dal piano:
//       un centimetro la porterebbe sopra i fogli e i piatti posati lì) e la sua `distanza` conta;
//   se `distanza` > 0, oltre tanti metri dalla telecamera la macchia non si disegna, come la cosa che la fa (visibility
//       range degli oggetti piccoli: niente macchie senza la loro cosa).
// La forza dice di quanto si scurisce al massimo: il colore va verso `tinta` di quella frazione.
//
// Contro lo z-fighting non si conta su qualche millimetro di distacco: il vertice si tira verso la telecamera nello
// spazio della vista (VERTEX × (1 − TIRA)), cioè lungo il raggio dell'occhio, che funziona a ogni angolo, anche di
// taglio. TIRA = 0,0012: a 10 m sono 12 mm, a 40 m 48 mm, sempre più di 20 passi del depth buffer a 24 bit con
// near = 0,05 m, e sempre meno dei 10 cm del muro più sottile (oltre i LONTANO metri la fascia non si disegna più, quindi
// non può bucare un muro e farsi vedere dall'altra parte).
//
// Con la telecamera ortografica della vista isometrica (PROJECTION_MATRIX[3][3] = 1) tirare verso l'occhio non si può
// (l'«occhio» è il fuoco, in mezzo alla scena: vedi src/giocatore/telecamera.gd): si sposta il vertice di TIRA_ORTO
// verso chi guarda lungo l'asse della vista; la profondità è lineare e a 120 m di profondità un passo è di 7 µm.
// Le fasce e le macchie sopra il taglio della vista isometrica non si disegnano, come i muri su cui stanno
// (taglio.gdshaderinc).
//
// Renderer: in Compatibility i colori restano in sRGB fino allo schermo, e il prodotto si fa sui valori sRGB; in
// Forward+ (e Mobile) si fa sui valori lineari. Elevare il fattore alla 2,2 lì dà lo stesso scurimento a schermo
// (sRGB(c · f^2,2) ≈ sRGB(c) · f): così l'aspetto è lo stesso nei due renderer.
//
// Nello stile fumetto (fumetto.gdshaderinc; ARCHITETTURA.md, «Lo stile fumetto») l'ombra di contatto è una zona di
// tratteggio, come le ombre portate della prova di stile: dove la sfumatura passa una soglia (un poco mossa, attaccata
// al mondo) il colore va al tono delle ombre e ci passano le righe semplici "/", le stesse righe nel mondo dei
// materiali (sul pavimento in ombra coincidono). Le righe sono a densità costante sullo schermo: quanto si sposta il
// punto per un pixel lo dice la proiezione ortografica, come nei materiali (fumetto_passi_orto); con una telecamera
// prospettica solo il tono. Stessi dati per istanza, stesso quadrato, stesso materiale.
//
// Nella plastica lucida (ARCHITETTURA.md, «Lo stile plastica lucida») resta la sfumatura morbida del cartone, più forte:
// senza contorni sono queste ombre che appoggiano le cose a terra.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://src/stile/taglio.gdshaderinc"
#include "res://src/stile/fumetto.gdshaderinc"
#include "res://src/stile/plastica.gdshaderinc"

// 1 di giorno, meno al buio (Stile.imposta_buio): le ombre restano, ma non diventano macchie nere
uniform float intensita = 1.0;
// il colore verso cui va il fondo dello spigolo a forza 1 (un grigio appena freddo)
uniform vec3 tinta = vec3(0.30, 0.31, 0.37);
// da VICINO metri dalla telecamera le ombre cominciano a sparire; a LONTANO non ci sono più
uniform float vicino = 24.0;
uniform float lontano = 38.0;

const float TIRA = 0.0012;
const float TIRA_ORTO = 0.01;

// fumetto: dove comincia la zona tratteggiata (la forza dopo la sfumatura) e quanto scuriscono le righe
const float ZONA = 0.16;
const float RIGHE = 0.2;

// plastica lucida: il colore verso cui va l'ombra, e quanto è più forte che nel cartone
const vec3 PLASTICA_OMBRA = vec3(0.36, 0.33, 0.38);
const float PLASTICA_FORZA = 1.35;
const float PLASTICA_MORBIDA = 0.45;

varying vec2 misura;      // L, W del quadrato in metri
varying vec4 dati;        // INSTANCE_CUSTOM
varying vec3 mondo;       // il punto nel mondo (per il taglio)
varying vec3 normale;     // la normale del quadrato, nel mondo (per il tratteggio del fumetto)

void vertex() {
	misura = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	dati = INSTANCE_CUSTOM;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale = normalize(mat3(MODEL_MATRIX) * vec3(0.0, 1.0, 0.0));
	vec3 v = (VIEW_MATRIX * vec4(mondo, 1.0)).xyz;
	float tira = dati.w > 1.5 ? 0.1 : 1.0;
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		v.z += TIRA_ORTO * tira;
	} else {
		v *= 1.0 - TIRA * tira;
	}
	if (dati.w > 0.5 && dati.z > 0.0 && distance((MODEL_MATRIX * vec4(0.5, 0.0, 0.5, 1.0)).xyz, CAMERA_POSITION_WORLD) > dati.z) {
		v = vec3(0.0);
	}
	VERTEX = v;
}

float liscia(float x) {
	x = clamp(x, 0.0, 1.0);
	return x * x * (3.0 - 2.0 * x);
}

void fragment() {
	if (taglio_vista(PROJECTION_MATRIX) && mondo.y > taglio_soglia(mondo)) {
		discard;
	}
	float a;
	if (dati.w < 0.5) {
		// fascia: buio pieno sullo spigolo (UV.y = 0), che cala come (1 - t)²; capi sfumati in metri
		float t = clamp(UV.y, 0.0, 1.0);
		float attraverso = (1.0 - t) * (1.0 - t);
		float s = UV.x * misura.x;
		float lungo = liscia(s / max(dati.y, 0.001)) * liscia((misura.x - s) / max(dati.z, 0.001));
		a = dati.x * attraverso * lungo;
	} else {
		// macchia: rettangolo arrotondato; pieno nel rettangolo interno, a zero sul bordo del quadrato
		vec2 meta = 0.5 * misura;
		vec2 q = abs(UV - 0.5) * misura;
		float b = max(dati.y, 0.005);
		vec2 h = max(meta - 2.0 * b, vec2(0.0));
		float w = max(min(meta.x - h.x, meta.y - h.y), 0.001);
		if (plastica_accesa() && dati.w < 1.5) {
			// plastica lucida: sotto i mobili la macchia cala piano dal mezzo al bordo, come l'ombra di una luce larga
			w = mix(w, min(meta.x, meta.y), PLASTICA_MORBIDA);
			h = max(meta - w, vec2(0.0));
		}
		float d = length(max(q - h, vec2(0.0)));
		if (dati.w > 2.5) {
			w = max(min(meta.x, 2.0 * b), 0.001);
			d = max(length(q) - (meta.x - w), 0.0);
		}
		a = dati.x * (1.0 - liscia(d / w));
	}
	a *= intensita * (1.0 - smoothstep(vicino, lontano, length(VERTEX)));
	vec3 f = mix(vec3(1.0), tinta, clamp(a, 0.0, 1.0));
	if (plastica_accesa()) {
		// la sfumatura, più scura al contatto e un po' calda (la luce che rimbalza dal pavimento chiaro)
		f = mix(vec3(1.0), PLASTICA_OMBRA, clamp(a * PLASTICA_FORZA, 0.0, 1.0));
	} else if (fumetto_acceso()) {
		// la zona: a due toni, con il bordo un poco mosso (attaccato al mondo, fermo)
		float zona = smoothstep(ZONA - 0.03, ZONA + 0.03, a + (fumetto_rumore3(mondo * 5.0) - 0.5) * 0.08);
		if (zona <= 0.0) {
			discard;
		}
		float h1 = 0.0;
		if (taglio_vista(PROJECTION_MATRIX)) {
			vec3 n = dot(normale, (INV_VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz) < 0.0 ? -normale : normale;
			vec3 nv = mat3(VIEW_MATRIX) * n;
			vec3 dpx;
			vec3 dpy;
			fumetto_passi_orto(nv, 2.0 / (abs(PROJECTION_MATRIX[1][1]) * max(VIEWPORT_SIZE.y, 1.0)), INV_VIEW_MATRIX, dpx, dpy);
			float h2;
			fumetto_tratteggio(mondo, n, dpx, dpy, VIEWPORT_SIZE.y / 1000.0, 0.0, h1, h2);
		}
		// il tono delle ombre sul colore che c'è sotto (sRGB, vedi in cima), poi le righe
		vec3 tono = pow(fumetto_ombra.rgb, vec3(1.0 / 2.2));
		f = mix(vec3(1.0), tono, zona) * mix(1.0, RIGHE, h1 * zona);
	}
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = f;
#else
	ALBEDO = pow(f, vec3(2.2));
#endif
}
