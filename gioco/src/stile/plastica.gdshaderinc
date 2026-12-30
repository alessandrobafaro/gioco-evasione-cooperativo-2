// Lo stile «plastica lucida» (ARCHITETTURA.md, «Lo stile plastica lucida»): il diorama giocattolo. La parte che sta nei
// materiali e che serve anche alle ombre di contatto e al velo delle stanze. Si include dopo taglio.gdshaderinc e
// fumetto.gdshaderinc (usa le loro funzioni: taglio_vista, fumetto_lineare, fumetto_uscita…).
//
// Tutto il colore si calcola qui, in fragment(), e va in EMISSION: niente luci della scena (light() aggiunge solo le
// lampade di emergenza, al buio), niente letture dello schermo o della profondità. La luce è quella di uno studio
// fotografico fermo rispetto a chi guarda, fatta di conti sulla direzione:
// - luce diffusa: una chiave calda dall'alto a sinistra, un riempimento freddo da destra, il cielo da sopra. Le tre
//   facce di un mobile che si vedono (il piano, il fianco sinistro, il fianco destro) hanno tre valori ben diversi, gli
//   stessi in tutte e quattro le viste: la forma si legge senza contorni;
// - riflessi: due softbox rettangolari visti nella direzione riflessa, la chiave (a sinistra: la macchia lucida) e il
//   riempimento (a destra, più debole), un alone largo attorno alla chiave e un filo di luce sul bordo delle forme tonde.
//   Nella vista isometrica la direzione riflessa da una faccia piana è una sola: i softbox stanno dove non li vede né un
//   piano orizzontale né un fianco verticale (la prova dello stile rifà i conti), così una faccia piana non si accende
//   e non si spegne tutta insieme; li vedono gli spigoli smussati, le teste, i tubi;
// - i piani orizzontali (tavoli, armadi, panche) riflettono invece file di neon a FILA_ALTA metri dal pavimento, ferme nel
//   mondo: strisce chiare che non si muovono quando la vista si sposta.
//
// Le classi (plastica_classi, tabella di Plastica.tabella) dicono di che cosa è fatta una superficie dal suo colore.

// ---------------------------------------------------------------- parametri globali (project.godot, [shader_globals])
global uniform float stile_plastica;         // 1 plastica lucida, 0 gli altri due stili: lo mette Stile.imposta_stile
global uniform vec4 plastica_luce;           // rgb la luce dello studio, a la forza dei riflessi (1 di giorno; meno al buio)
global uniform vec4 plastica_velo;           // il colore del velo delle stanze in cui non si è (sRGB)
global uniform sampler2D plastica_classi : filter_nearest, repeat_disable;     // colore → classe (Plastica.tabella)

// Le classi, con gli stessi numeri di Plastica.
const int PLASTICA_LUCIDO = 0;       // plastica, vernice, legno verniciato, ceramica: tutto quello che non è altro
const int PLASTICA_METALLO = 1;
const int PLASTICA_STOFFA = 2;       // stoffa e gomma: opache (vinile addosso alle persone)
const int PLASTICA_CARTA = 3;        // carta, cartone, cibo
const int PLASTICA_FONDO = 4;        // pavimenti: opachi, chiari, con poco contrasto
const int PLASTICA_PELLE = 5;        // vinile color pelle
const int PLASTICA_OCCHI = 6;        // occhi e lenti: lucidissimi
const int PLASTICA_TERRENO = 7;      // prato, asfalto: come i pavimenti, più spenti
const int PLASTICA_MURO = 8;         // muri: opachi come i pavimenti, con il loro colore più pieno

const float PLASTICA_POSTI = 827.0;  // Plastica.POSTI

bool plastica_accesa() {
	return stile_plastica > 0.5;
}

// La classe di un colore della palette (sRGB). Si chiama in vertex(): una lettura per vertice.
int plastica_classe(vec3 srgb) {
	vec3 b = floor(srgb * 255.0 + 0.5);
	int chiave = int(b.r) * 65536 + int(b.g) * 256 + int(b.b);
	vec4 t = floor(texelFetch(plastica_classi, ivec2(chiave % int(PLASTICA_POSTI), 0), 0) * 255.0 + 0.5);
	return all(equal(t.rgb, b)) ? int(t.a) : PLASTICA_LUCIDO;
}

// Il colore di una superficie nel diorama (lineare), dal colore della palette (sRGB): più saturo dove serve a
// distinguere le cose, più chiaro e tenue per muri e pavimenti. E `che`: x quanto è lucido, y quanto è metallo,
// z quanto poco contrasto hanno le facce (il fondo), w quanto è forte il filo di luce sul bordo.
vec3 plastica_superficie(vec3 srgb, bool persona, out vec4 che) {
	int c = plastica_classe(srgb);
	float satura = 1.42;
	float chiaro = 1.04;
	che = vec4(1.0, 0.0, 0.0, 1.0);
	if (c == PLASTICA_METALLO) {
		satura = 1.0;
		che = vec4(0.8, 1.0, 0.0, 0.7);
	} else if (c == PLASTICA_STOFFA || c == PLASTICA_CARTA) {
		satura = 1.35;
		che = persona ? vec4(0.8, 0.0, 0.0, 1.0) : vec4(0.12, 0.0, 0.0, 0.35);
	} else if (c == PLASTICA_FONDO) {
		// i pavimenti chiari stanno tutti sullo stesso tono: le piastrelle quasi bianche non abbagliano
		satura = 0.95;
		chiaro = mix(1.2, 0.98, smoothstep(0.7, 0.86, dot(srgb, FUMETTO_LUMA)));
		che = vec4(0.0, 0.0, 1.0, 0.0);
	} else if (c == PLASTICA_MURO) {
		satura = 1.3;
		chiaro = 1.25;
		che = vec4(0.0, 0.0, 1.0, 0.0);
	} else if (c == PLASTICA_PELLE) {
		satura = 1.16;
		che = vec4(0.85, 0.0, 0.0, 0.8);
	} else if (c == PLASTICA_OCCHI) {
		satura = 1.0;
		che = vec4(1.0, 0.0, 0.0, 0.0);
	} else if (c == PLASTICA_TERRENO) {
		satura = 0.75;
		chiaro = 0.98;
		che = vec4(0.0, 0.0, 1.0, 0.0);
	}
	float grigio = dot(srgb, FUMETTO_LUMA);
	vec3 s = max(grigio + (srgb - grigio) * satura, vec3(0.0)) * chiaro;
	// se un canale passa 1 si scala tutto il colore: tagliandone uno solo la tinta girerebbe
	return fumetto_lineare(s / max(1.0, max(s.r, max(s.g, s.b))));
}

// ---------------------------------------------------------------- lo studio
// Le direzioni sono in un riferimento attaccato a chi guarda ma dritto: x a destra, y in su (la verticale del mondo),
// z verso chi guarda, in piano.
const vec3 CHIAVE = vec3(-0.5487, 0.7981, 0.2494);         // la luce diffusa: da sinistra, dall'alto, un po' da davanti
const vec3 CHIAVE_COLORE = vec3(1.0, 0.955, 0.88);
const vec3 RIEMPIMENTO = vec3(0.6005, 0.3003, 0.7411);     // da destra, più basso
const vec3 RIEMPIMENTO_COLORE = vec3(0.235, 0.265, 0.31);
const vec3 CIELO_COLORE = vec3(0.17, 0.175, 0.185);

// I softbox: dove stanno nella direzione riflessa (centro, e i due assi del rettangolo).
const vec3 BOX_CHIAVE = vec3(-0.5784, 0.7887, 0.2103);
const vec3 BOX_CHIAVE_X = vec3(0.3417, 0.0, 0.9398);
const vec3 BOX_CHIAVE_Y = vec3(0.7412, 0.6153, -0.2695);
const vec2 BOX_CHIAVE_MEZZO = vec2(0.30, 0.17);
const vec3 BOX_DESTRA = vec3(0.6667, 0.7385, 0.1026);
const vec3 BOX_DESTRA_X = vec3(0.1521, 0.0, -0.9884);
const vec3 BOX_DESTRA_Y = vec3(-0.7299, 0.6745, -0.1123);
const vec2 BOX_DESTRA_MEZZO = vec2(0.34, 0.10);

const float FILA_ALTA = 2.8;         // m sopra il pavimento: le file di neon che i piani orizzontali riflettono
const float FILA_PASSO = 0.95;       // m fra una fila e l'altra
const float FILA_FORZA = 0.2;

// Un softbox: 1 dentro il rettangolo, con il bordo morbido.
float plastica_softbox(vec3 r, vec3 centro, vec3 ax, vec3 ay, vec2 mezzo, float morbido) {
	vec2 q = abs(vec2(dot(r, ax), dot(r, ay))) / mezzo;
	float d = length(max(q - 0.7, 0.0)) / 0.3;       // gli angoli arrotondati
	return smoothstep(1.0 + morbido, 1.0 - morbido, d) * step(0.0, dot(r, centro));
}

// Le file di neon nel piano orizzontale, nel punto x (metri nel mondo, in diagonale sulla pianta): una striscia larga
// un palmo e una sottile accanto, più strette di uno sgabello, così anche le cose piccole hanno un riflesso e non un
// colore diverso. Il bordo è largo almeno un pixel (`pixel` in metri): da lontano si sfumano invece di luccicare.
float plastica_file(float x, float pixel) {
	float u = fract(x / FILA_PASSO) * FILA_PASSO;
	float m = max(0.02, pixel);
	return smoothstep(0.075 + m, 0.075 - m, abs(u - 0.35)) + 0.6 * smoothstep(0.018 + m, 0.018 - m, abs(u - 0.51)) * smoothstep(0.05, 0.02, pixel);
}

// Comprime le luci alte scalando tutto il colore insieme: i colori pieni restano pieni invece di sbiadire nel bianco.
vec3 plastica_sviluppa(vec3 c) {
	float m = max(max(c.r, c.g), max(c.b, 0.0001));
	const float SPALLA = 0.72;
	float t = max(m - SPALLA, 0.0) / (1.0 - SPALLA);
	return c * (min(m, SPALLA) + (1.0 - SPALLA) * t / (1.0 + t)) / m;
}

// Il colore di un punto. A e che da plastica_superficie; nv la normale e vista_v il verso di chi guarda (nella vista);
// p il punto nel mondo; alto quanto sta sopra il pavimento guardato (< 0: non si sa); pixel quanti metri è un pixel;
// giro quanto cambia la normale da un pixel all'altro; persona: niente file di neon.
vec3 plastica_colore(vec3 A, vec4 che, vec3 nv, vec3 vista_v, mat4 vista, mat4 inv_vista, vec3 p, float alto, float pixel,
		float giro, bool persona) {
	// il riferimento dello studio
	vec3 su = vista[1].xyz;
	vec3 avanti = normalize(vec3(0.0, 0.0, 1.0) - su * su.z + vec3(0.0, 0.0001, 0.0));
	vec3 destra = cross(su, avanti);
	mat3 studio = transpose(mat3(destra, su, avanti));
	vec3 n = studio * nv;
	vec3 v = studio * vista_v;
	float ndv = clamp(dot(n, v), 0.0, 1.0);

	// luce diffusa
	float k = clamp((dot(n, CHIAVE) + 0.3) / 1.3, 0.0, 1.0);
	vec3 luce = CHIAVE_COLORE * (0.98 * k) + RIEMPIMENTO_COLORE * (0.5 + 0.5 * dot(n, RIEMPIMENTO)) + CIELO_COLORE * (0.5 + 0.5 * n.y);
	// il fondo: contrasto fra le facce dimezzato
	luce = mix(luce, vec3(0.93, 0.925, 0.915), che.z * 0.55);
	if (alto >= 0.0) {
		// le cose si scuriscono un poco verso terra
		luce *= mix(1.0, mix(0.72, 1.0, smoothstep(0.0, 0.5, alto)), (1.0 - che.z) * (1.0 - clamp(n.y, 0.0, 1.0)));
	}
	luce *= plastica_luce.rgb;
	vec3 c = A * luce;
	if (che.x > 0.0) {
		vec3 r = 2.0 * dot(n, v) * n - v;
		float bordo = 1.0 - ndv;
		float bordo2 = bordo * bordo;
		float chiave = plastica_softbox(r, BOX_CHIAVE, BOX_CHIAVE_X, BOX_CHIAVE_Y, BOX_CHIAVE_MEZZO, 0.3);
		float destro = plastica_softbox(r, BOX_DESTRA, BOX_DESTRA_X, BOX_DESTRA_Y, BOX_DESTRA_MEZZO, 0.4);
		if (!persona) {
			// uno smusso più stretto di un pixel si accenderebbe e spegnerebbe muovendo la vista (l'MSAA non sfuma quello
			// che sta dentro un triangolo): da lontano la macchia si attenua sulle sfaccettature piane (giro 0) e dove la
			// normale gira tutta in un pixel; resta piena sulle forme tonde
			float stretto = max(step(giro, 0.001), smoothstep(0.3, 0.8, giro));
			float resta = 1.0 - 0.8 * stretto * smoothstep(0.007, 0.013, pixel);
			chiave *= resta;
			destro *= resta;
		}
		float alone = pow(max(dot(r, BOX_CHIAVE), 0.0), 9.0);
		float fila = 0.0;
		// niente file su quello che è dipinto o posato a terra (le righe dei percorsi, le soglie): il pavimento è quieto
		float piano = smoothstep(0.985, 0.998, n.y) * smoothstep(0.03, 0.08, alto);
		if (!persona && piano > 0.0) {
			vec3 q = p + mat3(inv_vista) * (r * studio) * (max(FILA_ALTA - alto, 0.0) / max(r.y, 0.2));
			// le file corrono lungo l'una o l'altra diagonale della pianta, quella che nella vista di adesso è verticale
			// sullo schermo; mentre la vista gira le une sfumano nelle altre, senza scivolare sui tavoli
			vec2 lato = inv_vista[0].xz * 0.70711;
			float quale = smoothstep(0.3, 0.7, abs(lato.x + lato.y));
			if (quale > 0.0) {
				fila += quale * plastica_file((q.x + q.z) * 0.70711, pixel);
			}
			if (quale < 1.0) {
				fila += (1.0 - quale) * plastica_file((q.x - q.z) * 0.70711, pixel);
			}
			fila *= piano;
		}
		// il filo di luce: dove una forma tonda gira via, dalla metà in su
		float filo = bordo2 * bordo2 * smoothstep(-0.35, 0.45, r.y) * che.w;
		vec3 riflesso = vec3(1.0, 0.985, 0.96) * (chiave * 0.62 + alone * 0.13 + fila * FILA_FORZA)
				+ vec3(0.85, 0.93, 1.0) * (destro * 0.22 + filo * 0.5);
		riflesso *= plastica_luce.a;
		if (che.y > 0.0) {
			// metallo: riflette lo studio col suo colore (il pavimento chiaro sotto, una fascia scura all'orizzonte, il
			// soffitto chiaro sopra)
			float cielo = mix(0.42, 1.0, smoothstep(-0.5, 0.7, r.y)) - 0.38 * smoothstep(0.3, 0.0, abs(r.y - 0.12));
			c = A * (luce * 0.45 + cielo * 0.55 * plastica_luce.rgb) + A * riflesso * 1.5 + riflesso * 0.35;
		} else {
			// i colori chiari si scuriscono un poco sul bordo (la forma bianca stacca dal pavimento chiaro)
			c *= 1.0 - 0.30 * bordo2 * smoothstep(0.25, 0.8, dot(A, FUMETTO_LUMA));
			c += riflesso * che.x;
		}
	}
	return c;
}

// Nella vista isometrica: quanto sta un punto sopra il pavimento del piano guardato; −1 con un'altra telecamera.
float plastica_alto(vec3 p) {
	return taglio_quota < 9000.0 ? max(p.y - (taglio_quota - 1.25), 0.0) : -1.0;
}

// Verso chi guarda, nella vista: con la proiezione ortografica è lo stesso per tutti i punti.
vec3 plastica_verso_occhio(vec3 vertice, mat4 proiezione) {
	return taglio_vista(proiezione) ? vec3(0.0, 0.0, 1.0) : normalize(-vertice);
}

// In light(): le lampade di emergenza, solo al buio. La più forte, come negli altri stili.
vec3 plastica_lampada(vec3 raccolta, vec3 normale, vec3 verso_luce, float attenuazione, vec3 colore_luce, bool direzionale) {
	if (direzionale || plastica_luce.a > 0.99) {
		return raccolta;
	}
	float d = clamp((dot(normale, verso_luce) + 0.35) / 1.35, 0.0, 1.0);
	return max(raccolta, colore_luce * (d * attenuazione * 1.4 / PI));
}
