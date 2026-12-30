// Ombreggiatura comune a tutti i materiali di Stile (opachi e trasparenti), nei tre stili del gioco: i parametri
// globali stile_plastica e stile_fumetto (Stile.imposta_stile, opzione «stile») scelgono, in ogni pixel, uno dei rami.
//
// Plastica lucida (il predefinito; ARCHITETTURA.md, «Lo stile plastica lucida»; le funzioni sono in
// plastica.gdshaderinc): il diorama giocattolo. Il colore, con la luce e i riflessi di uno studio, si calcola tutto in
// fragment() e va in EMISSION; la classe del materiale (plastica, metallo, stoffa, muro…) si legge in vertex().
//
// Fumetto (ARCHITETTURA.md, «Lo stile fumetto»; le funzioni sono in fumetto.gdshaderinc): colori da
// stampa, due toni (illuminato pieno, in ombra più scuro e tratteggiato a inchiostro), tratteggio semplice dove non
// arriva una luce forte e incrociato dove non arriva nessuna luce, vetri a retino, teste dei pezzi tagliati scure e
// tratteggiate fitte (cartone_testa_fumetto). Le linee d'inchiostro non sono qui: le fa la passata delle linee
// (linee.gdshader) dalla profondità.
//
// Cartone (com'era): imita l'anteprima di Blender (asset/blender/comune.py, stile_cartoon): il colore pieno della
// palette dove batte la luce, lo stesso colore più scuro (solo luce ambiente) dove non batte, con un passaggio netto.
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
//              (TAGLIO_TESTA; nel fumetto tratteggiata fitta): il muro tagliato sembra pieno, non cavo;
//   INTERO     le persone e quello che hanno in mano: non si tagliano (e scrivono nello stencil per la sagoma);
//              con anche POSATO gli oggetti delle regole posati nel mondo (non scrivono nello stencil).
// Nella mappa delle ombre (IN_SHADOW_PASS) non si taglia niente: in Forward+ le stanze restano all'ombra di muri e
// solai come prima. Con una telecamera prospettica (foto e prove con una telecamera loro) nemmeno: si vede tutto, e la
// SEZIONE scarta le facce di dietro come faceva cull_back.
//
// Il tratteggio del fumetto sta attaccato al mondo per edificio e arredi (le righe continuano da un pezzo all'altro,
// e i pezzi fusi dell'Edificio non hanno un loro spazio), all'oggetto per INTERO (le persone camminano e le righe
// vanno con loro). Quanto tratteggio: la variante (FUMETTO_FORZA: le persone 0,8 e niente incrociato, gli oggetti delle
// regole 0,35 e niente incrociato, come le regole «^M\d+_» e «^L\d+_» della prova di stile) per il colore
// (fumetto_tratteggio_colore: la pelle meno, gli occhi niente).

#include "res://src/stile/taglio.gdshaderinc"
#include "res://src/stile/fumetto.gdshaderinc"
#include "res://src/stile/plastica.gdshaderinc"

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

#ifdef SEZIONE
// 1, o −1 per i pezzi specchiati (la base del nodo ha il determinante negativo: metà dei cancelli delle celle). Con
// cull_disabled nessuno raddrizza il verso delle loro facce: FRONT_FACING dice «di dietro» per quelle davanti, e la
// NORMAL di fragment() arriva rovesciata. Si scrive in vertex() (CARTONE_TESTA_AVANTI) e la usano CARTONE_DIETRO e
// CARTONE_TAGLIA, che rimette dritta anche la normale.
varying float cartone_verso;
// La faccia è una di dietro (la testa del taglio)?
#define CARTONE_DIETRO (FRONT_FACING != (cartone_verso > 0.0))
#else
#define CARTONE_DIETRO false
#endif

// In testa a fragment(): toglie quello che sta sopra il taglio (non nella mappa delle ombre, solo per la vista
// isometrica).
#ifdef INTERO
#define CARTONE_TAGLIA
#elif defined(SEZIONE)
#define CARTONE_TAGLIA NORMAL *= sign(cartone_verso); if (!IN_SHADOW_PASS) { if (!taglio_vista(PROJECTION_MATRIX)) { if (CARTONE_DIETRO) { discard; } } else if ((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y > taglio_soglia((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) { discard; } }
#else
#define CARTONE_TAGLIA if (!IN_SHADOW_PASS && taglio_vista(PROJECTION_MATRIX) && (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y > taglio_soglia((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) { discard; }
#endif
// In fondo a fragment(), dopo ALBEDO ed EMISSION: con SEZIONE, le facce di dietro sono la testa del taglio (nel
// fumetto ci pensa CARTONE_FUMETTO, nella plastica CARTONE_PLASTICA).
#ifdef SEZIONE
#define CARTONE_TESTA if (CARTONE_DIETRO) { ALBEDO = vec3(0.0); EMISSION = cartone_testa(); }
#else
#define CARTONE_TESTA
#endif

// ---------------------------------------------------------------- lo stile fumetto
// Quanto tratteggio prende la variante: x il semplice, y l'incrociato.
#ifdef POSATO
const vec2 FUMETTO_FORZA = vec2(0.35, 0.0);
#elif defined(INTERO)
const vec2 FUMETTO_FORZA = vec2(0.8, 0.0);
#else
const vec2 FUMETTO_FORZA = vec2(1.0, 1.0);
#endif

// Da fragment() a light(): quanta DIFFUSE_LIGHT porta al colore illuminato (una luce forte) e a quello con le sole
// righe semplici (una luce debole), e la soglia della luce in questo punto.
varying vec3 fumetto_forte;
varying vec3 fumetto_debole;
varying float fumetto_bordo;

// Il punto per il tratteggio e per il retino (nel mondo; nell'oggetto per INTERO), la sua normale e quanto si sposta
// per un pixel a destra e uno in su. vertice, normale, … sono VERTEX, NORMAL, … di fragment(); ddx e ddy le derivate
// dello schermo del punto nel mondo, che servono solo con una telecamera prospettica (foto e prove con una telecamera
// loro) e si prendono in cima a fragment(), dove tutti i pixel ci passano (CARTONE_DERIVATE).
void cartone_punto(vec3 vertice, vec3 normale, mat4 inv_vista, mat4 proiezione, vec2 schermo, mat4 modello,
		vec3 ddx, vec3 ddy, out vec3 p, out vec3 n, out vec3 dpx, out vec3 dpy) {
	p = (inv_vista * vec4(vertice, 1.0)).xyz;
	n = normalize(mat3(inv_vista) * normale);
	if (taglio_vista(proiezione)) {
		// abs: nel Compatibility la proiezione verso un render target ha l'asse y rovesciato
		fumetto_passi_orto(normalize(normale), 2.0 / (abs(proiezione[1][1]) * max(schermo.y, 1.0)), inv_vista, dpx, dpy);
	} else {
		dpx = ddx;
		dpy = ddy;
	}
#ifdef INTERO
	mat3 m = mat3(modello);
	mat3 im = inverse(m);
	p = im * (p - modello[3].xyz);
	n = normalize(transpose(m) * n);
	dpx = im * dpx;
	dpy = im * dpy;
#endif
}

// La testa dei pezzi tagliati nel fumetto (lineare): come le sezioni nei disegni d'architettura, un coperchio scuro
// tratteggiato fitto a inchiostro. Dentro un pezzo tagliato si vedono le facce di dietro (in piedi e storte): il
// tratteggio non sta su di loro ma sul coperchio che il pezzo avrebbe alla quota del taglio, dove il raggio della
// vista lo attraverserebbe. Così le righe sono le stesse su tutti i muri e gli arredi tagliati, dritte e ferme nel
// mondo come quelle dei materiali, e a densità costante sullo schermo (metà del passo del tratteggio). Il fondo è il
// colore del pezzo in ombra, scurito: una testa si riconosce ancora (il muro verde, il materasso). Con una telecamera
// prospettica la testa non si vede (CARTONE_TAGLIA scarta le facce di dietro): lì solo l'inchiostro.
const float TESTA_PASSO = 0.5;       // il passo del tratteggio della testa rispetto a quello dei materiali
const float TESTA_FONDO = 0.5;       // quanto si scurisce ancora il colore in ombra sotto le righe

vec3 cartone_testa_fumetto(vec3 A, vec3 vertice, mat4 inv_vista, mat4 proiezione, vec2 schermo) {
	vec3 ink = fumetto_lineare(fumetto_inchiostro.rgb);
	if (!taglio_vista(proiezione)) {
		return ink;
	}
	vec3 p = (inv_vista * vec4(vertice, 1.0)).xyz;
	vec3 avanti = -inv_vista[2].xyz;
	vec3 coperchio = p + avanti * ((taglio_soglia(p) - p.y) / min(avanti.y, -0.05));
	vec3 nv = transpose(mat3(inv_vista)) * vec3(0.0, 1.0, 0.0);
	vec3 dpx;
	vec3 dpy;
	fumetto_passi_orto(nv, 2.0 / (abs(proiezione[1][1]) * max(schermo.y, 1.0)), inv_vista, dpx, dpy);
	float h1;
	float h2;
	fumetto_tratteggio(coperchio, vec3(0.0, 1.0, 0.0), dpx, dpy, schermo.y / 1000.0 * TESTA_PASSO, 1.0, h1, h2);
	return mix(A * fumetto_ombra.rgb * TESTA_FONDO, ink, 1.0 - (1.0 - h1) * (1.0 - h2));
}

// Il colore di un materiale opaco nel fumetto. A_srgb il colore della palette (sRGB), `propria` per le superfici con
// luce propria (schermi, lampade, LED: colore acceso e piatto, senza tratteggio), `dietro` per la testa del taglio
// (cartone_testa_fumetto). In albedo ed emissione quello che va in ALBEDO ed EMISSION, in forte, debole e soglia quello
// che serve a light().
void cartone_fumetto(vec3 A_srgb, bool propria, bool dietro, vec3 vertice, vec3 normale, mat4 inv_vista,
		mat4 proiezione, vec2 schermo, mat4 modello, vec3 ddx, vec3 ddy, out vec3 albedo, out vec3 emissione,
		out vec3 forte, out vec3 debole, out float soglia) {
	forte = vec3(0.0);
	debole = vec3(0.0);
	soglia = 2.0;
	vec3 A = fumetto_lineare(fumetto_stampa(A_srgb));
	if (dietro) {
		albedo = vec3(0.0);
		emissione = fumetto_uscita(cartone_testa_fumetto(A, vertice, inv_vista, proiezione, schermo));
		return;
	}
	if (propria) {
		albedo = vec3(0.0);
		emissione = fumetto_uscita(A);
		return;
	}
	vec3 p_mondo = (inv_vista * vec4(vertice, 1.0)).xyz;
	vec3 n_mondo = normalize(mat3(inv_vista) * normale);
	soglia = fumetto_soglia(p_mondo);
	float forza = fumetto_tratteggio_colore(A_srgb);
	float h1 = 0.0;
	float h2 = 0.0;
	// dove il sole accende di sicuro la faccia le righe non si vedrebbero: non si calcolano
	if (forza * FUMETTO_FORZA.x > 0.0 && !fumetto_al_sole(n_mondo, soglia)) {
		vec3 p;
		vec3 n;
		vec3 dpx;
		vec3 dpy;
		cartone_punto(vertice, normale, inv_vista, proiezione, schermo, modello, ddx, ddy, p, n, dpx, dpy);
		fumetto_tratteggio(p, n, dpx, dpy, schermo.y / 1000.0, forza * FUMETTO_FORZA.y, h1, h2);
		h1 *= forza * FUMETTO_FORZA.x;
	}
	vec3 e;
	fumetto_toni(A, h1, h2, e, forte, debole);
	albedo = fumetto_uscita(A);
	emissione = fumetto_uscita(e);
}

// In fragment(), dopo CARTONE_TAGLIA, al posto di ALBEDO = …, EMISSION = …: il colore nel fumetto.
// Le derivate dello schermo (solo per le telecamere prospettiche, vedi cartone_punto): in cima a fragment(), fuori
// dai rami, subito dopo CARTONE_TAGLIA. E quanto gira la normale da un pixel all'altro (per la plastica).
#define CARTONE_DERIVATE vec3 f_p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 f_ddx = dFdx(f_p); vec3 f_ddy = dFdy(f_p); float f_giro = length(fwidth(NORMAL));
#define CARTONE_FUMETTO(A_SRGB, PROPRIA) { vec3 f_al; vec3 f_em; vec3 f_fo; vec3 f_de; float f_so; cartone_fumetto(A_SRGB, PROPRIA, CARTONE_DIETRO, VERTEX, NORMAL, INV_VIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE, MODEL_MATRIX, f_ddx, f_ddy, f_al, f_em, f_fo, f_de, f_so); ALBEDO = f_al; EMISSION = f_em; fumetto_forte = f_fo; fumetto_debole = f_de; fumetto_bordo = f_so; }

// ---------------------------------------------------------------- lo stile plastica lucida
#if defined(INTERO) && !defined(POSATO)
#define PLASTICA_PERSONA true
#else
#define PLASTICA_PERSONA false
#endif

// Da vertex() a fragment(): il colore della superficie (lineare) e di che cosa è fatta (plastica_superficie). Uguali
// su tutto un triangolo.
varying vec3 plastica_a;
varying vec4 plastica_che;

// In vertex(): C_SRGB il colore della palette.
#define CARTONE_PLASTICA_VERTICE(C_SRGB) if (plastica_accesa()) { vec4 p_che; plastica_a = plastica_superficie(C_SRGB, PLASTICA_PERSONA, p_che); plastica_che = p_che; }

// La testa dei pezzi tagliati (lineare): un piano pieno e pulito, bianco come l'anima di forex di un plastico per i muri
// e per quello che ha un colore spento (i telai e le porte di ferro: dove un telaio abbraccia il muro le due teste cadono
// una dentro l'altra, e di due colori sembrerebbero una scatola vuota). Le cose colorate (un ripiano, i vestiti
// nell'armadietto, un mobile giallo) sono invece plastica piena: la testa è del loro colore, un po' più chiaro.
const vec3 PLASTICA_TESTA = vec3(0.90, 0.885, 0.85);
// Il bordo della testa verso quello che c'è dietro: mezzo tono, per mezzo pixel (vedi cartone_plastica).
const vec3 PLASTICA_BORDO = vec3(0.62, 0.61, 0.58);

vec3 cartone_testa_plastica() {
	float alto = max(plastica_a.r, max(plastica_a.g, plastica_a.b));
	float basso = min(plastica_a.r, min(plastica_a.g, plastica_a.b));
	float colorato = smoothstep(0.75, 0.88, (alto - basso) / max(alto, 0.001)) * step(plastica_che.z, 0.0);
	return mix(mix(plastica_a, PLASTICA_TESTA, 0.9), plastica_a * 1.05 + 0.02, colorato);
}

void cartone_plastica(bool propria, bool dietro, vec3 vertice, vec3 normale, float giro, mat4 vista, mat4 inv_vista,
		mat4 proiezione, vec2 schermo, out vec3 albedo, out vec3 emissione) {
	albedo = vec3(0.0);
	if (propria) {
		emissione = fumetto_uscita(plastica_a);
		return;
	}
	vec3 c;
	vec3 p = (inv_vista * vec4(vertice, 1.0)).xyz;
	float pixel = 2.0 / (abs(proiezione[1][1]) * max(schermo.y, 1.0));
#ifdef SEZIONE
	// Il taglio toglie pixel interi (discard), quindi l'antialiasing non sfuma il bordo della testa: senza le linee
	// d'inchiostro resterebbe a scalini. Vicino alla quota si sfuma qui, secondo quanto il pixel sta sotto il taglio:
	// la faccia davanti verso la testa, la testa verso un mezzo tono (quello che c'è dietro non si può sapere).
	float copre = 1.0;
	float manca = taglio_quota - TAGLIO_FILO - p.y;
	if (taglio_vista(proiezione) && manca > -TAGLIO_FILO && manca < pixel * 2.0) {
		vec3 dpx;
		vec3 dpy;
		fumetto_passi_orto(normalize(normale), pixel, inv_vista, dpx, dpy);
		copre = clamp(manca / max(abs(dpx.y) + abs(dpy.y), 0.00001) + 0.5, 0.0, 1.0);
	}
#endif
	if (dietro) {
		c = cartone_testa_plastica();
#ifdef SEZIONE
		c = mix(PLASTICA_BORDO, c, copre);
#endif
		c *= plastica_luce.rgb;
	} else {
		c = plastica_colore(plastica_a, plastica_che, normalize(normale), plastica_verso_occhio(vertice, proiezione),
				vista, inv_vista, p, plastica_alto(p), pixel, giro, PLASTICA_PERSONA);
#ifdef SEZIONE
		c = mix(cartone_testa_plastica() * plastica_luce.rgb, c, copre);
#endif
		albedo = fumetto_uscita(plastica_a);     // per le lampade di emergenza (light(), solo al buio)
	}
	emissione = fumetto_uscita(plastica_sviluppa(c));
}

// In fragment(), dopo CARTONE_TAGLIA: il colore nello stile plastica lucida (PROPRIA: ha luce propria).
#define CARTONE_PLASTICA(PROPRIA) { vec3 p_al; vec3 p_em; cartone_plastica(PROPRIA, CARTONE_DIETRO, VERTEX, NORMAL, f_giro, VIEW_MATRIX, INV_VIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE, p_al, p_em); ALBEDO = p_al; EMISSION = p_em; }

// Il retino dei vetri (fumetto_retino.gdshader della prova di stile): puntini in una griglia a 45° sul piano della
// faccia, attaccati alla superficie, a densità costante sullo schermo (due griglie, una il doppio dell'altra, sfumate
// fra loro). 0..1: quanto è coperto il pixel. `alfa` l'opacità del materiale: più è opaco, più grossi i puntini.
const float RETINO_PASSO = 4.0;      // pixel (schermo alto 1000) fra un puntino e l'altro

float cartone_retino(vec3 vertice, vec3 normale, mat4 inv_vista, mat4 proiezione, vec2 schermo, mat4 modello,
		vec3 ddx, vec3 ddy, float alfa) {
	vec3 p;
	vec3 n;
	vec3 dpx;
	vec3 dpy;
	cartone_punto(vertice, normale, inv_vista, proiezione, schermo, modello, ddx, ddy, p, n, dpx, dpy);
	vec3 an = abs(n);
	int asse = (an.y >= an.x && an.y >= an.z) ? 1 : (an.x >= an.z ? 0 : 2);
	float s = n[asse] >= 0.0 ? 1.0 : -1.0;
	vec2 q = fumetto_piano(p, asse, s);
	vec2 qx = fumetto_piano(dpx, asse, s);
	vec2 qy = fumetto_piano(dpy, asse, s);
	q = vec2(q.x + q.y, q.y - q.x) * 0.70711;
	qx = vec2(qx.x + qx.y, qx.y - qx.x) * 0.70711;
	qy = vec2(qy.x + qy.y, qy.y - qy.x) * 0.70711;
	float g = max(max(length(vec2(qx.x, qy.x)), length(vec2(qx.y, qy.y))), 1e-7);   // unità per pixel
	float liv = log2(RETINO_PASSO * schermo.y / 1000.0 * g / 0.01);
	float i = floor(liv);
	float t = smoothstep(0.0, 1.0, liv - i);
	float P = 0.01 * exp2(i);
	float r = sqrt(clamp(0.2 + alfa * 0.6, 0.2, 0.7) / PI);
	float px = P / g;
	vec2 qa = q / P;
	vec2 qb = q / (2.0 * P);
	float da = length(qa - floor(qa + 0.5));
	float db = length(qb - floor(qb + 0.5));
	float pa = clamp((r * (1.0 - t) - da) * px + 0.5, 0.0, 1.0);
	float pb = clamp((r * mix(0.5, 1.0, t) - db) * 2.0 * px + 0.5, 0.0, 1.0);
	return max(pa, pb);
}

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
#define CARTONE_TESTA_AVANTI cartone_verso = determinant(mat3(MODEL_MATRIX)) < 0.0 ? -1.0 : 1.0; if (taglio_vista(PROJECTION_MATRIX) && (MODELVIEW_NORMAL_MATRIX * NORMAL).z < 0.0) { VERTEX += inverse(mat3(MODEL_MATRIX)) * (INV_VIEW_MATRIX[2].xyz * TESTA_AVANTI); }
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
	if (plastica_accesa()) {
		DIFFUSE_LIGHT = plastica_lampada(DIFFUSE_LIGHT, NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR, LIGHT_IS_DIRECTIONAL);
	} else if (fumetto_acceso()) {
		// due toni: la luce porta al colore illuminato (o, se è debole, toglie solo l'incrociato); vedi fumetto_toni
		DIFFUSE_LIGHT = fumetto_luce(DIFFUSE_LIGHT, NORMAL, LIGHT, att, LIGHT_COLOR, LIGHT_IS_DIRECTIONAL,
				fumetto_bordo, fumetto_forte, fumetto_debole);
	} else {
		// le luci puntiformi calano piano con la distanza (luce morbida negli interni); le bande le fa l'angolo
		vec3 c = min(LIGHT_COLOR * (cartone_banda(ndl) * att / PI), vec3(LUCE_MASSIMA));
		DIFFUSE_LIGHT = max(DIFFUSE_LIGHT, c);
	}
}
