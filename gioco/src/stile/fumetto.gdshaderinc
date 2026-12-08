// Lo stile «fumetto all'italiana» (ARCHITETTURA.md, «Lo stile fumetto»): la parte che sta nei materiali e che serve
// anche agli altri shader dello stile. La includono cartone.gdshaderinc (tutti i materiali di Stile), le ombre di
// contatto, il velo delle stanze, la passata delle linee (linee.gdshader) e la grana della carta (carta.gdshader).
//
// Viene dalla prova di stile del ramo dello stile (stile/fumetto_comune.gdshaderinc, fumetto.gdshader,
// fumetto_retino.gdshader), con queste differenze, dovute al renderer Compatibility e alla vista isometrica:
// - niente passata a tutto schermo che legge lo schermo: i colori da stampa (meno saturi, sbiaditi verso la carta, più
//   caldi) li fa fumetto_stampa(), sul colore della palette, materiale per materiale;
// - niente SPECULAR_LIGHT (in Compatibility esce convertito): il colore in ombra con tutte le righe va in EMISSION, e
//   light() alza DIFFUSE_LIGHT, canale per canale, fin dove serve per arrivare al colore illuminato senza righe (una
//   luce forte: il sole) o al colore in ombra con le sole righe semplici (una luce debole: le lampade, la luce del
//   buio). Vedi fumetto_toni() e cartone.gdshaderinc;
// - le righe del tratteggio non usano le derivate dello schermo (dFdx, fwidth) nella vista isometrica: quanto si sposta
//   il punto sulla superficie da un pixel all'altro lo dice la proiezione ortografica, esatto (fumetto_passi_orto).
//   Così non dipendono dai pixel vicini (niente sorprese sul bordo del taglio, dove i vicini sono scartati) e non
//   costano letture;
// - niente storture (spostare i vertici): collisioni, taglio, velo, sagome e cursore sono fatti sulle forme dritte.
//
// Le misure in pixel sono quelle di uno schermo alto 1000 pixel, scalate con l'altezza vera.
//
// Colori: i parametri globali sono sRGB (come la palette); i conti della luce si fanno in lineare, e
// fumetto_uscita() porta un colore lineare a quello che ALBEDO ed EMISSION vogliono: in Compatibility sRGB (il renderer
// lo porta in lineare, ci somma la luce e all'uscita lo riporta in sRGB: provato, DIFFUSE_LIGHT 0,25 su ALBEDO 1 esce
// 0,537 = sRGB(0,25), EMISSION 0,25 esce 0,251), in Forward+ e Mobile lineare.

// ---------------------------------------------------------------- parametri globali (project.godot, [shader_globals])
global uniform float stile_fumetto;          // 1 fumetto, 0 cartone (com'era): lo mette Stile.imposta_stile
global uniform vec4 fumetto_inchiostro;      // l'inchiostro: linee e righe del tratteggio (sRGB)
global uniform vec4 fumetto_carta;           // la carta (sRGB): lo sfondo, e i colori sbiadiscono verso questa
global uniform vec4 fumetto_ombra;           // il tono delle ombre: colore in ombra = colore × questo (lineare; al buio
                                             // più scuro e freddo, Stile.imposta_buio)
global uniform vec4 fumetto_sole;            // xyz: verso il sole, nel mondo; w: 1 se c'è un sole acceso (Stile)
global uniform float fumetto_soglia_luce;    // N·L × attenuazione sopra cui una faccia è in luce: il bordo dell'ombra
global uniform float fumetto_luce_piena;     // una luce direzionale più forte di così (colore × energia, luminanza)
                                             // toglie tutto il tratteggio; le altre solo l'incrociato
global uniform float fumetto_passo;          // distanza fra le righe del tratteggio, in pixel (costante sullo schermo)
global uniform float fumetto_spessore;       // spessore delle righe, in pixel
global uniform float fumetto_saturazione;    // 1 = i colori della palette così come sono
global uniform float fumetto_sbiadito;       // quanto i colori vanno verso la carta
global uniform vec4 fumetto_caldo;           // moltiplica i colori: un po' più caldi, come stampati

const vec3 FUMETTO_LUMA = vec3(0.2126, 0.7152, 0.0722);

bool fumetto_acceso() {
	return stile_fumetto > 0.5;
}

vec3 fumetto_lineare(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 fumetto_srgb(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

// Un colore lineare come lo vogliono ALBEDO ed EMISSION di uno shader con la luce (vedi sopra).
vec3 fumetto_uscita(vec3 lineare) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return fumetto_srgb(lineare);
#else
	return lineare;
#endif
}

// Un colore sRGB come lo vuole ALBEDO di uno shader senza luce (unshaded): in Compatibility va com'è.
vec3 fumetto_uscita_piatta(vec3 srgb) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return srgb;
#else
	return fumetto_lineare(srgb);
#endif
}

// Un parametro «source_color» (Forward+ e Mobile l'hanno già portato in lineare, Compatibility no) di nuovo in sRGB.
vec3 fumetto_da_parametro(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return c;
#else
	return fumetto_srgb(c);
#endif
}

// Un colore della palette (sRGB) come stampato: un poco meno saturo, sbiadito verso la carta, più caldo (la prova di
// stile lo faceva nella passata a tutto schermo, su tutta l'immagine).
vec3 fumetto_stampa(vec3 c) {
	float grigio = dot(c, vec3(1.0 / 3.0));
	c = grigio + (c - grigio) * fumetto_saturazione;
	return clamp(mix(c, fumetto_carta.rgb, fumetto_sbiadito) * fumetto_caldo.rgb, 0.0, 1.0);
}

// ---------------------------------------------------------------- rumore
float fumetto_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float fumetto_hash3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

// rumore a valori, morbido, 0..1 (celle di lato 1)
float fumetto_rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fumetto_hash(i);
	float b = fumetto_hash(i + vec2(1.0, 0.0));
	float c = fumetto_hash(i + vec2(0.0, 1.0));
	float d = fumetto_hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fumetto_rumore3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(fumetto_hash3(i), fumetto_hash3(i + vec3(1.0, 0.0, 0.0)), f.x);
	float b = mix(fumetto_hash3(i + vec3(0.0, 1.0, 0.0)), fumetto_hash3(i + vec3(1.0, 1.0, 0.0)), f.x);
	float c = mix(fumetto_hash3(i + vec3(0.0, 0.0, 1.0)), fumetto_hash3(i + vec3(1.0, 0.0, 1.0)), f.x);
	float d = mix(fumetto_hash3(i + vec3(0.0, 1.0, 1.0)), fumetto_hash3(i + vec3(1.0, 1.0, 1.0)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

// ---------------------------------------------------------------- tratteggio
// Coordinate piane per il tratteggio: il punto p proiettato sul piano perpendicolare all'asse (0 x, 1 y, 2 z), dalla
// parte s (+1 o -1) della faccia: guardando la faccia da fuori le righe "/" vengono "/". I piani orizzontali sono
// girati di 30°. Lineare in p (niente costanti): la stessa funzione proietta gli spostamenti.
vec2 fumetto_piano(vec3 p, int asse, float s) {
	if (asse == 1) {
		vec2 h = s > 0.0 ? vec2(p.x, -p.z) : vec2(p.x, p.z);
		return vec2(h.x * 0.8660 + h.y * 0.5, h.y * 0.8660 - h.x * 0.5);
	} else if (asse == 0) {
		return vec2(-p.z * s, p.y);
	}
	return vec2(p.x * s, p.y);
}

// Quanto vale ogni proiezione per la normale n: quasi sempre una sola; sulle forme tonde sfumano l'una nell'altra.
vec3 fumetto_pesi(vec3 n) {
	vec3 w = pow(abs(n), vec3(6.0));
	return w / (w.x + w.y + w.z);
}

// Una famiglia di righe con il passo P (unità della superficie), g = unità per pixel: copertura 0..1, antialiasata. Lo
// spessore cambia lungo la riga e ogni tanto la riga si interrompe, come tirata a mano.
float fumetto_righe_ottava(float u, float a, float P, float g, float spessore, float seme) {
	float x = u / P;
	float n = floor(x + 0.5);
	float d = abs(x - n) * P / g;
	float h = fumetto_hash(vec2(n, seme));
	float varia = 0.65 + 0.5 * (0.5 + 0.5 * sin(a / (2.7 * P) + h * 6.2832));
	float buchi = fumetto_rumore(vec2(a / (1.1 * P), x + seme * 7.0));
	return clamp(spessore * varia * 0.5 + 0.5 - d, 0.0, 1.0) * smoothstep(0.13, 0.22, buchi);
}

// Righe a densità costante sullo schermo: u perpendicolare alle righe, a lungo le righe, g = quante unità di u per
// pixel. Il passo in unità della superficie è una potenza di 2 per 1 cm, fra due ottave (una il doppio dell'altra, con
// le righe in comune) sfumate fra loro: da vicino niente righe enormi, da lontano niente grigio (moiré), e cambiando
// zoom metà delle righe svanisce piano invece di saltare. Le righe restano attaccate alla superficie.
float fumetto_righe(float u, float a, float g, float passo_px, float spessore_px, float seme) {
	g = max(g, 1e-7);
	float liv = log2(passo_px * g / 0.01);
	float i = floor(liv);
	float t = smoothstep(0.0, 1.0, liv - i);
	float P = 0.01 * exp2(i);
	return mix(fumetto_righe_ottava(u, a, P, g, spessore_px, seme),
			fumetto_righe_ottava(u, a, 2.0 * P, g, spessore_px, seme), t);
}

const vec2 FUMETTO_D1 = vec2(0.7880, 0.6157);    // "/" a 52°
const vec2 FUMETTO_D2 = vec2(0.6157, -0.7880);   // "\" a -38°

// Il tratteggio di una superficie: p e n nello spazio dove le righe stanno ferme (il mondo per quello che non si muove,
// l'oggetto per le persone e le cose delle regole), dpx e dpy quanto si sposta p sulla superficie per un pixel a destra
// e uno in su, pixel = altezza dello schermo / 1000. h1 il tratteggio semplice ("/"), h2 l'incrociato ("\"); con
// forza2 = 0 l'incrociato non si calcola nemmeno.
void fumetto_tratteggio(vec3 p, vec3 n, vec3 dpx, vec3 dpy, float pixel, float forza2, out float h1, out float h2) {
	vec3 pesi = fumetto_pesi(n);
	float passo = fumetto_passo * pixel;
	float spessore = fumetto_spessore * pixel;
	vec2 a1 = vec2(-FUMETTO_D1.y, FUMETTO_D1.x);
	vec2 a2 = vec2(-FUMETTO_D2.y, FUMETTO_D2.x);
	h1 = 0.0;
	h2 = 0.0;
	for (int i = 0; i < 3; i++) {
		if (pesi[i] < 0.002) {
			continue;
		}
		float s = n[i] >= 0.0 ? 1.0 : -1.0;
		vec2 q = fumetto_piano(p, i, s);
		vec2 qx = fumetto_piano(dpx, i, s);
		vec2 qy = fumetto_piano(dpy, i, s);
		q += vec2(fumetto_rumore(q * 3.1), fumetto_rumore(q * 3.1 + 7.3)) * 0.008;
		float g1 = length(vec2(dot(qx, a1), dot(qy, a1)));
		h1 += pesi[i] * fumetto_righe(dot(q, a1), dot(q, FUMETTO_D1), g1, passo, spessore, 1.0);
		if (forza2 > 0.0) {
			float g2 = length(vec2(dot(qx, a2), dot(qy, a2)));
			h2 += pesi[i] * fumetto_righe(dot(q, a2), dot(q, FUMETTO_D2), g2, passo * 1.15, spessore * 0.86, 2.0);
		}
	}
	h2 *= forza2;
}

// Nella proiezione ortografica: quanto si sposta, nel mondo, il punto di una superficie con normale nv (nella vista)
// per un pixel a destra (dx) e uno in su (dy). Il raggio della vista è parallelo all'asse z della vista: un pixel più
// in là il raggio incontra il piano della superficie un po' più avanti o più indietro, lungo z. `pixel_mondo` = metri
// per pixel; inv_vista = INV_VIEW_MATRIX. Le facce quasi di taglio si fermano a 1/0,03: righe fitte ma finite.
void fumetto_passi_orto(vec3 nv, float pixel_mondo, mat4 inv_vista, out vec3 dx, out vec3 dy) {
	float nz = abs(nv.z) < 0.03 ? (nv.z < 0.0 ? -0.03 : 0.03) : nv.z;
	dx = mat3(inv_vista) * (pixel_mondo * vec3(1.0, 0.0, -nv.x / nz));
	dy = mat3(inv_vista) * (pixel_mondo * vec3(0.0, 1.0, -nv.y / nz));
}

// Quanto tratteggio prende un colore della palette (sRGB): meno la pelle, niente gli occhi e le lenti, metà i colori
// quasi neri (sul nero le righe non si vedono, e fanno solo grana). È REGOLE_MATERIALI della prova di stile sui colori
// invece che sui nomi: con le superfici unite (Stile.unisci_superfici) il nome del materiale non c'è più. I colori
// sono quelli della palette di Stile (pelle_1…4, bianco_occhi, lente, vetro_lente; Fumetto.REGOLE_COLORI).
float fumetto_tratteggio_colore(vec3 c) {
	vec3 b = floor(c * 255.0 + 0.5);
	if (all(equal(b, vec3(241.0, 201.0, 165.0))) || all(equal(b, vec3(217.0, 162.0, 122.0)))
			|| all(equal(b, vec3(168.0, 113.0, 74.0))) || all(equal(b, vec3(110.0, 70.0, 48.0)))) {
		return 0.7;
	}
	if (all(equal(b, vec3(250.0, 250.0, 247.0))) || all(equal(b, vec3(26.0, 34.0, 48.0)))
			|| all(equal(b, vec3(58.0, 110.0, 158.0)))) {
		return 0.0;
	}
	if (dot(c, FUMETTO_LUMA) < 0.2) {
		return 0.5;
	}
	return 1.0;
}

// ---------------------------------------------------------------- luce a due toni
// A il colore illuminato (lineare), h1 e h2 le righe (già pesate). Restituisce in emissione il colore in ombra con
// tutte le righe (quello che resta dove non arriva luce), in forte e debole quanta DIFFUSE_LIGHT, canale per canale,
// porta al colore illuminato senza righe e a quello in ombra con le sole righe semplici. Tutto lineare.
void fumetto_toni(vec3 A, float h1, float h2, out vec3 emissione, out vec3 forte, out vec3 debole) {
	vec3 ink = fumetto_lineare(fumetto_inchiostro.rgb);
	vec3 ombra = A * fumetto_ombra.rgb;
	float H = 1.0 - (1.0 - h1) * (1.0 - h2);
	emissione = mix(ombra, ink, H);
	vec3 a = max(A, vec3(0.001));
	forte = max((A - emissione) / a, vec3(0.0));
	debole = max((mix(ombra, ink, h1) - emissione) / a, vec3(0.0));
}

// Il bordo dell'ombra, un poco mosso sulla superficie (non è un taglio di riga): la soglia in un punto del mondo.
float fumetto_soglia(vec3 p) {
	return fumetto_soglia_luce + (fumetto_rumore3(p * 7.0) - 0.5) * 0.12;
}

// true se il sole di Stile accende di sicuro questa faccia (normale nel mondo): lì il tratteggio non si vedrebbe, e non
// si calcola. Il margine sta sopra la mezza larghezza del passaggio di light() (0,025).
bool fumetto_al_sole(vec3 n_mondo, float soglia) {
	return fumetto_sole.w > 0.5 && dot(n_mondo, fumetto_sole.xyz) > soglia + 0.04;
}

// In light(): la luce raccolta finora, alzata se questa luce accende la faccia. Le luci non si sommano: vale la più
// forte, canale per canale (dove due lampade si sovrappongono non viene un terzo tono).
vec3 fumetto_luce(vec3 raccolta, vec3 normale, vec3 verso_luce, float attenuazione, vec3 colore_luce,
		bool direzionale, float soglia, vec3 forte, vec3 debole) {
	float l = dot(normale, verso_luce) * attenuazione;
	float acceso = smoothstep(soglia - 0.025, soglia + 0.025, l);
	bool e_forte = direzionale && dot(colore_luce / PI, FUMETTO_LUMA) > fumetto_luce_piena;
	return max(raccolta, (e_forte ? forte : debole) * acceso);
}
