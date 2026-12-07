// La passata a tutto schermo dello stile "fumetto all'italiana": linee d'inchiostro, colori da stampa, carta.
// Va su un quadrato davanti alla camera (stile/fumetto_camera.tscn, da mettere sotto la Camera3D). Solo Forward+:
// legge la profondità e il buffer delle normali e della ruvidità, che Mobile e Compatibility non hanno.
// Lavora sulla scena opaca ed è la prima delle cose trasparenti (render_priority -128 nel materiale): vetri,
// particelle e trasparenti vengono dopo e si posano sul disegno finito.
//
// Linee: per ogni pixel guarda i vicini su cinque anelli (da 1 a 4 pixel). Fra il pixel e un vicino c'è una linea
//   - di sagoma (grossa) se il vicino è fuori dal piano tangente del pixel (salto di profondità), o se è un altro
//     oggetto (numero diverso nel canale della ruvidità: le linee di contatto, come i piedi del letto sul pavimento);
//   - di piega (un poco più sottile) se le normali sono molto diverse (spigoli vivi).
// Lo spessore viene dal peso della linea dell'oggetto davanti (0 nessuna, 1 sottile, 2 normale, 3 grossa),
// cresce contro lo sfondo (il contorno esterno), cala con la distanza. I campioni si spostano con un rumore che
// "ribolle" a scatti, come le linee di un cartone animato disegnato a mano: le linee tremano e cambiano spessore,
// ma non scivolano sullo schermo quando la camera si muove.
// Colori: un poco meno saturi, sbiaditi verso la carta e più caldi, spostati di un pixel rispetto al nero (il
// registro di stampa); poi l'inchiostro e la grana della carta. Dove non c'è niente, la carta.
//
// Campioni per pixel: centro 2 (profondità, normali) + 32 vicini × 2 + 1 colore + 1 profondità per lo sfondo = 68.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://stile/fumetto_comune.gdshaderinc"

uniform sampler2D schermo : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D profondita : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normali : hint_normal_roughness_texture, filter_nearest, repeat_disable;

group_uniforms linee;
uniform float sagoma = 5.0;                // spessore delle sagome, in pixel (peso normale)
uniform float sagoma_sottile = 2.2;        // ... delle cose col peso sottile (sbarre, tubi)
uniform float sagoma_grossa = 6.0;         // ... col peso grosso (oggetti da raccogliere)
uniform float piega = 2.4;                 // spessore delle pieghe (spigoli vivi), in pixel
uniform float contorno_esterno = 1.6;      // moltiplica lo spessore delle sagome contro lo sfondo
uniform float fuori = 1.8;                 // le sagome stanno dentro l'oggetto davanti; fuori ne sporgono al più
                                           // tanti pixel (così una cosa piccolissima resta un punto, non una stella)
uniform float soglia_profondita = 0.008;   // salto (diviso la distanza) oltre cui c'è una sagoma
uniform float angolo_piega = 50.0;         // gradi fra le normali oltre cui c'è una piega
uniform float distanza_piena = 15.0;       // metri: più lontano le linee si assottigliano ...
uniform float assottiglia_minimo = 0.5;    // ... fino a questa frazione
uniform float tremolio = 0.8;              // quanto tremano le linee, in pixel (0 = ferme)
uniform float varia_spessore = 0.35;       // quanto cambia lo spessore lungo le linee (0..1)
uniform float ribollio = 8.0;              // volte al secondo che il tremolio cambia (0 = mai)
group_uniforms stampa;
uniform float saturazione = 0.86;          // 1 = colori della palette
uniform float sbiadito = 0.12;             // quanto i colori vanno verso la carta
uniform vec3 caldo = vec3(1.02, 1.0, 0.95);
uniform float registro = 1.0;              // di quanti pixel i colori scivolano rispetto al nero
uniform float grana = 1.0;                 // grana della carta (0 = liscia)

const vec2 ANELLO[8] = vec2[](vec2(1.0, 0.0), vec2(0.7071, 0.7071), vec2(0.0, 1.0), vec2(-0.7071, 0.7071),
		vec2(-1.0, 0.0), vec2(-0.7071, -0.7071), vec2(0.0, -1.0), vec2(0.7071, -0.7071));
const vec2 ANELLO_RUOTATO[8] = vec2[](vec2(0.9239, 0.3827), vec2(0.3827, 0.9239), vec2(-0.3827, 0.9239),
		vec2(-0.9239, 0.3827), vec2(-0.9239, -0.3827), vec2(-0.3827, -0.9239), vec2(0.3827, -0.9239),
		vec2(0.9239, -0.3827));

vec3 a_srgb(vec3 c) {
	c = clamp(c, 0.0, 1.0);
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

vec3 da_srgb(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

struct Punto {
	vec3 pos;      // nello spazio della vista
	vec3 nor;
	float peso;
	float numero;
	bool sfondo;
};

Punto leggi(vec2 uv, mat4 inv_proj) {
	Punto p;
	float d = texture(profondita, uv).r;
	p.sfondo = d <= 1e-7;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	p.pos = v.xyz / v.w;
	vec4 nr = texture(normali, uv);
	p.nor = normalize(nr.xyz * 2.0 - 1.0);
	float c = floor(nr.w * 127.0 + 0.5);
	p.peso = floor(c / 32.0);
	p.numero = c - p.peso * 32.0;
	return p;
}

float spessore_sagoma(float peso) {
	return peso < 0.5 ? 0.0 : (peso < 1.5 ? sagoma_sottile : (peso < 2.5 ? sagoma : sagoma_grossa));
}

// Le linee si assottigliano con la distanza.
float lontano(Punto o) {
	return clamp(distanza_piena / max(-o.pos.z, 0.01), assottiglia_minimo, 1.0);
}

// Linea di sagoma fra il centro a e un vicino b: fin dove arriva l'inchiostro dalla parte del centro, in pixel (0 se
// non c'è linea). La linea è dell'oggetto davanti: dentro di lui va per il 70% dello spessore, fuori per il resto.
float sagoma_fra(Punto a, Punto b) {
	if (a.sfondo && b.sfondo) {
		return 0.0;
	}
	float s;
	bool dentro;
	if (a.sfondo != b.sfondo) {
		Punto o = a.sfondo ? b : a;
		s = spessore_sagoma(o.peso) * contorno_esterno * lontano(o);
		dentro = !a.sfondo;
		return dentro ? s * 0.7 : min(s * 0.3, fuori);
	}
	float z = max(-a.pos.z, 0.01);
	float da = dot(b.nor, a.pos - b.pos);         // quanto a sta davanti al piano tangente di b ...
	float db = dot(a.nor, b.pos - a.pos);         // ... e b davanti a quello di a
	float salto = min(abs(da), abs(db)) / z;
	if (salto < soglia_profondita && (a.numero == b.numero || min(a.peso, b.peso) < 0.5)) {
		return 0.0;   // stessa superficie, o un contatto con una cosa senza linea (segni, scritte, vetri)
	}
	// la linea è dell'oggetto davanti all'altro (non del più vicino alla camera: un segno sul muro visto di
	// sbieco può essere più lontano del muro nel pixel accanto)
	dentro = da >= db;
	s = spessore_sagoma(dentro ? a.peso : b.peso) * lontano(dentro ? a : b);
	return dentro ? s * 0.7 : min(s * 0.3, fuori);
}

// Linea di piega fra il centro e un vicino (spigolo vivo: normali molto diverse): la larghezza, 0 se non c'è.
// Viene dal peso della linea (la metà per il sottile); niente pieghe sulle cose senza linea.
float piega_fra(Punto a, Punto b, float coseno_piega) {
	if (a.sfondo || b.sfondo || min(a.peso, b.peso) < 0.5) {
		return 0.0;
	}
	float forte = smoothstep(coseno_piega + 0.12, coseno_piega - 0.12, dot(a.nor, b.nor));
	return piega * min(min(a.peso, b.peso), 2.0) / 2.0 * forte * lontano(a);
}

// Quanto inchiostro mette sul pixel una linea che passa fra lui e un vicino a r pixel e che dalla sua parte arriva
// a "portata" pixel.
float copertura(float portata, float r, float pixel) {
	return clamp(portata - (r - 1.0) * pixel, 0.0, 1.0);
}

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	float pixel = VIEWPORT_SIZE.y / 1000.0;
	vec2 px = 1.0 / VIEWPORT_SIZE;
	// ---- linee
	float scatto = ribollio > 0.0 ? floor(TIME * ribollio) : 0.0;
	vec2 fc = FRAGCOORD.xy / pixel;
	vec2 tr = vec2(fumetto_rumore(fc / 38.0 + scatto * 13.7), fumetto_rumore(fc / 38.0 + scatto * 13.7 + 41.0)) - 0.5;
	vec2 uv = SCREEN_UV + tr * 2.0 * tremolio * pixel * px;
	float varia = 1.0 + (fumetto_rumore(fc / 23.0 - scatto * 7.1) - 0.5) * 2.0 * varia_spessore;
	Punto c = leggi(uv, INV_PROJECTION_MATRIX);
	float coseno_piega = cos(radians(angolo_piega));
	float inchiostro = 0.0;
	// cinque anelli di vicini (1, 1.2, 2, 3 e 4 pixel): un vicino a distanza r annerisce il pixel se la linea fra
	// i due arriva fin lì. Le pieghe (metà da una parte, metà dall'altra) sono sottili: bastano i primi anelli.
	float k_px = pixel * varia;
	for (int k = 0; k < 8; k++) {
		float r = (k % 2 == 0) ? 1.0 : 1.2;
		Punto v = leggi(uv + ANELLO[k] * r * pixel * px, INV_PROJECTION_MATRIX);
		float w = max(sagoma_fra(c, v), piega_fra(c, v, coseno_piega) * 0.5) * k_px;
		inchiostro = max(inchiostro, copertura(w, r, pixel));
	}
	for (int k = 0; k < 8; k++) {
		Punto v = leggi(uv + ANELLO_RUOTATO[k] * 2.0 * pixel * px, INV_PROJECTION_MATRIX);
		float w = max(sagoma_fra(c, v), piega_fra(c, v, coseno_piega) * 0.5) * k_px;
		inchiostro = max(inchiostro, copertura(w, 2.0, pixel));
	}
	for (int k = 0; k < 8; k++) {
		Punto v = leggi(uv + ANELLO[k] * 3.0 * pixel * px, INV_PROJECTION_MATRIX);
		inchiostro = max(inchiostro, copertura(sagoma_fra(c, v) * k_px, 3.0, pixel));
	}
	for (int k = 0; k < 8; k++) {
		Punto v = leggi(uv + ANELLO_RUOTATO[k] * 4.0 * pixel * px, INV_PROJECTION_MATRIX);
		inchiostro = max(inchiostro, copertura(sagoma_fra(c, v) * k_px, 4.0, pixel));
	}
	// ---- colori da stampa, spostati del registro
	vec2 uvc = SCREEN_UV + vec2(registro, registro) * pixel * px;
	vec3 carta = fumetto_carta.rgb;
	vec3 col = a_srgb(texture(schermo, uvc).rgb);
	if (texture(profondita, uvc).r <= 1e-7) {
		col = carta;
	} else {
		float grigio = dot(col, vec3(1.0 / 3.0));
		col = grigio + (col - grigio) * saturazione;
		col = mix(col, carta, sbiadito) * caldo;
	}
	col = mix(col, fumetto_inchiostro.rgb, inchiostro);
	// ---- grana della carta: puntini fini, fibre orizzontali, macchie larghe (ferma sullo schermo: è la carta)
	float gr = (fumetto_rumore(fc / 1.3) - 0.5) * 0.055 + (fumetto_rumore(fc / vec2(14.0, 2.0)) - 0.5) * 0.05
			+ (fumetto_rumore(fc / 160.0) - 0.5) * 0.04;
	col *= 1.0 + gr * grana;
	ALBEDO = da_srgb(clamp(col, 0.0, 1.0));
}
