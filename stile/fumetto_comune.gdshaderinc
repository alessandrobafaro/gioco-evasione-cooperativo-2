// Parti in comune degli shader dello stile "fumetto all'italiana" (fumetto.gdshader, fumetto_retino.gdshader,
// fumetto_post.gdshader). Le misure in pixel sono quelle di uno schermo alto 1000 pixel: gli shader le scalano con
// l'altezza vera dello schermo, così linee, tratteggio e grana restano in proporzione a ogni risoluzione.

// ---------------------------------------------------------------- parametri globali
// Si cambiano in Progetto → Impostazioni del progetto → Globali degli shader (o da codice con
// RenderingServer.global_shader_parameter_set): valgono per tutti i materiali dello stile insieme.
global uniform vec4 fumetto_inchiostro;     // colore dell'inchiostro: linee e righe del tratteggio (sRGB)
global uniform vec4 fumetto_carta;          // colore della carta (sRGB): sfondo, e i colori sbiadiscono verso questo
global uniform vec4 fumetto_ambiente;       // luce d'ambiente = il tono delle ombre (1 = colore pieno della palette).
                                            // La mette lo shader e non l'Environment, perché light() deve saperla
global uniform float fumetto_cielo;         // 0..1: quanto il cielo toglie il tratteggio incrociato alle facce che non
                                            // guardano in giù (1 all'aperto; 0 al chiuso: lì lo tolgono le lampade)
global uniform float fumetto_soglia_luce;   // N·L × attenuazione sopra cui una faccia è in luce: il bordo dell'ombra
global uniform float fumetto_luce_piena;    // una luce con colore × energia (luminanza) sopra questo valore toglie
                                            // tutto il tratteggio dove arriva ...
global uniform float fumetto_luce_debole;   // ... e sopra questo solo quello incrociato (le luci deboli schiariscono)
global uniform float fumetto_passo;         // distanza fra le righe del tratteggio, in pixel (costante sullo schermo)
global uniform float fumetto_spessore;      // spessore delle righe del tratteggio, in pixel
global uniform float fumetto_stortura;      // metri: quanto è storto il mondo (muri fuori piombo, mobili che
                                            // pendono); 0 = tutto dritto

const vec3 FUMETTO_LUMA = vec3(0.2126, 0.7152, 0.0722);

// I colori globali arrivano agli shader come sono scritti (sRGB): per la luce vanno portati in lineare.
vec3 fumetto_lineare(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

#ifdef FUMETTO_OGGETTI
// ---------------------------------------------------------------- parametri per oggetto
// "instance uniform": uno per nodo. Li mette Fumetto.applica() (stile/fumetto.gd) secondo la tabella delle regole
// sui nomi. Sono qui, nello stesso ordine per fumetto.gdshader e fumetto_retino.gdshader, perché un oggetto con i
// due materiali (un telaio col vetro) li deve avere uguali.
instance uniform float peso_linea = 2.0;       // linea d'inchiostro: 0 nessuna, 1 sottile, 2 normale, 3 grossa
instance uniform float tratteggio = 1.0;       // intensità del tratteggio semplice (0..1)
instance uniform float incrociato = 1.0;       // intensità del tratteggio incrociato (0..1)
instance uniform float stortura = 1.0;         // quanto l'oggetto si piega con le storture del mondo: 1 come i
                                               // muri (le cose appese restano attaccate), 0 dritto (ma si sposta
                                               // con quello che ha sotto)
instance uniform float stortura_fine = 0.0;    // storture piccole e fitte, in frazioni di fumetto_stortura (sbarre)
instance uniform float stortura_oggetto = 0.0; // 1: storture proprie che seguono l'oggetto (cose che si spostano)
instance uniform float tratteggio_mondo = 0.0; // 1: tratteggio nello spazio del mondo (moduli dell'edificio
                                               // accostati: le righe continuano da un pezzo all'altro)
instance uniform float id_oggetto = -1.0;      // numero per le linee di contatto (-1: dalla posizione)
#endif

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
	float a = mix(fumetto_hash3(i), fumetto_hash3(i + vec3(1, 0, 0)), f.x);
	float b = mix(fumetto_hash3(i + vec3(0, 1, 0)), fumetto_hash3(i + vec3(1, 1, 0)), f.x);
	float c = mix(fumetto_hash3(i + vec3(0, 0, 1)), fumetto_hash3(i + vec3(1, 0, 1)), f.x);
	float d = mix(fumetto_hash3(i + vec3(0, 1, 1)), fumetto_hash3(i + vec3(1, 1, 1)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

// ---------------------------------------------------------------- storture
// Spostamento orizzontale morbido nel punto p, fra -1 e 1 (va moltiplicato per l'ampiezza in metri): il pavimento
// resta piano, i muri vanno fuori piombo, i mobili pendono. Continuo: due pezzi accostati si spostano insieme e
// restano attaccati (per questo l'ampiezza è una sola per tutto il mondo, fumetto_stortura).
vec3 fumetto_storto(vec3 p) {
	vec3 q = p * vec3(0.33, 0.26, 0.33);
	return vec3(fumetto_rumore3(q) - 0.5, 0.0, fumetto_rumore3(q + vec3(17.1, 5.3, 9.7)) - 0.5) * 2.0;
}

// Le storture piccole e fitte (sbarre non parallele), fra -1 e 1.
vec3 fumetto_storto_fine(vec3 p) {
	vec3 r = p * 4.1;
	return vec3(fumetto_rumore3(r + 3.7) - 0.5, 0.0, fumetto_rumore3(r + vec3(8.3, 1.1, 4.4)) - 0.5) * 2.0;
}

// ---------------------------------------------------------------- tratteggio
// Coordinate piane per il tratteggio: il punto p proiettato sul piano perpendicolare all'asse (0 x, 1 y, 2 z),
// dalla parte s (+1 o -1) della faccia: guardando la faccia da fuori le righe "/" vengono "/". I piani orizzontali
// sono girati di 30°: con la camera alta e obliqua del gioco anche le righe sui pavimenti vengono "/".
vec2 fumetto_piano(vec3 p, int asse, float s) {
	if (asse == 1) {
		vec2 h = s > 0.0 ? vec2(p.x, -p.z) : vec2(p.x, p.z);
		return vec2(h.x * 0.8660 + h.y * 0.5, h.y * 0.8660 - h.x * 0.5);
	} else if (asse == 0) {
		return vec2(-p.z * s, p.y);
	}
	return vec2(p.x * s, p.y);
}

// Quanto vale ogni proiezione (0 x, 1 y, 2 z) per la normale n: quasi sempre una sola; sulle forme tonde sfumano
// l'una nell'altra dove la normale è a metà fra due assi (niente cuciture nette, niente cerchi concentrici).
vec3 fumetto_pesi(vec3 n) {
	vec3 w = pow(abs(n), vec3(6.0));
	return w / (w.x + w.y + w.z);
}

// Una famiglia di righe con il passo P (unità della superficie), g = unità per pixel: copertura 0..1, antialiasata.
// Lo spessore cambia lungo la riga e ogni tanto la riga si interrompe, come tirata a mano.
float fumetto_righe_ottava(float u, float a, float P, float g, float spessore, float seme) {
	float x = u / P;
	float n = floor(x + 0.5);                      // numero della riga
	float d = abs(x - n) * P / g;                  // distanza dal centro della riga, in pixel
	float h = fumetto_hash(vec2(n, seme));
	float varia = 0.65 + 0.5 * (0.5 + 0.5 * sin(a / (2.7 * P) + h * 6.2832));
	float buchi = fumetto_rumore(vec2(a / (1.1 * P), x + seme * 7.0));
	return clamp(spessore * varia * 0.5 + 0.5 - d, 0.0, 1.0) * smoothstep(0.13, 0.22, buchi);
}

// Righe a densità costante sullo schermo: u è la coordinata perpendicolare alle righe, a quella lungo le righe.
// Il passo in unità della superficie si sceglie con le derivate dello schermo, fra due ottave (una il doppio
// dell'altra, con le righe in comune) sfumate fra loro: da vicino non vengono righe enormi, da lontano non si
// infittiscono fino al grigio (moiré). Le righe restano attaccate alla superficie.
float fumetto_righe(float u, float a, float passo_px, float spessore_px, float seme) {
	float g = max(length(vec2(dFdx(u), dFdy(u))), 1e-7);
	float liv = log2(passo_px * g / 0.01);
	float i = floor(liv);
	float t = smoothstep(0.0, 1.0, liv - i);
	float P = 0.01 * exp2(i);
	return mix(fumetto_righe_ottava(u, a, P, g, spessore_px, seme),
			fumetto_righe_ottava(u, a, 2.0 * P, g, spessore_px, seme), t);
}

// ---------------------------------------------------------------- linee: il codice nel canale della ruvidità
// Gli oggetti dello stile non usano la ruvidità: nel buffer delle normali (solo Forward+) ci scrivono il peso della
// linea (0 nessuna, 1 sottile, 2 normale, 3 grossa) e un numero dell'oggetto 0..31, per le linee di contatto fra
// oggetti diversi. Godot ne tiene 7 bit (0..127): codice = peso × 32 + numero.
float fumetto_codice_linea(float peso, float numero) {
	return (clamp(floor(peso + 0.5), 0.0, 3.0) * 32.0 + mod(floor(numero + 0.5), 32.0)) / 127.0;
}

float fumetto_numero_oggetto(float id, mat4 modello) {
	if (id >= 0.0) {
		return id;
	}
	return floor(fumetto_hash3(floor(modello[3].xyz * 20.0) + 0.5) * 31.99);
}

// ---------------------------------------------------------------- luce a due toni
// Una luce illumina dove N·L × attenuazione (ombre comprese) supera la soglia: tono pieno, senza sfumature. Le luci
// non si sommano: vale la più forte (canale per canale), così dove due lampade si sovrappongono non viene un terzo
// tono. Restituisce la luce raccolta finora (DIFFUSE_LIGHT viene poi moltiplicato per ALBEDO da Godot).
vec3 fumetto_luce(vec3 diffusa, vec3 normale, vec3 verso_luce, float attenuazione, vec3 colore_luce, float soglia) {
	float l = dot(normale, verso_luce) * attenuazione;
	float acceso = smoothstep(soglia - 0.025, soglia + 0.025, l);
	return max(diffusa, colore_luce / PI * acceso);
}

#ifdef FUMETTO_OGGETTI
// ---------------------------------------------------------------- vertice degli oggetti
// Restituisce il vertice spostato dalle storture; in punto e normale_tratteggio il punto e la normale su cui si
// disegna il tratteggio (dell'oggetto o del mondo, prima delle storture: le righe restano attaccate).
vec3 fumetto_vertice(vec3 vertice, vec3 normale, mat4 modello, out vec3 punto, out vec3 normale_tratteggio) {
	vec3 mondo = (modello * vec4(vertice, 1.0)).xyz;
	if (tratteggio_mondo > 0.5) {
		punto = mondo;
		normale_tratteggio = normalize(mat3(modello) * normale);
	} else {
		punto = vertice;
		normale_tratteggio = normale;
	}
	if (fumetto_stortura <= 0.0) {
		return vertice;
	}
	// tutto l'oggetto si sposta con il mondo nel punto dove sta (anche quelli dritti: una chiave su una mensola
	// storta resta sulla mensola) ...
	vec3 s = fumetto_storto(modello[3].xyz) * fumetto_stortura;
	if (stortura_oggetto > 0.5) {
		// ... più storture sue, che lo seguono quando si sposta (in metri dell'oggetto)
		return vertice + inverse(mat3(modello)) * s
				+ (fumetto_storto(vertice + 7.7) * stortura + fumetto_storto_fine(vertice) * stortura_fine) * fumetto_stortura;
	}
	// ... e si piega quanto dice "stortura" (1: come i muri, 0: dritto)
	s = mix(s, fumetto_storto(mondo) * fumetto_stortura, stortura) + fumetto_storto_fine(mondo) * stortura_fine * fumetto_stortura;
	return vertice + inverse(mat3(modello)) * s;
}
#endif
