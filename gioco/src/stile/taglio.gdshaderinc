// Il TAGLIO della vista isometrica (src/giocatore/telecamera.gd; ARCHITETTURA.md, «La vista isometrica»), comune agli
// shader di Stile (cartone.gdshaderinc), alle ombre di contatto e all'evidenziatura.
//
// Sopra la quota `taglio_quota` (metri nel mondo: il pavimento del piano guardato + Mondo.TAGLIO_ISOMETRICA) edificio e
// arredi non si disegnano (discard), così i muri davanti non coprono le stanze. Dove la mappa `taglio_mappa` vale 1
// (le rampe delle scale e il vano del montacarichi, in pianta: ci si sale sopra) la soglia è invece `taglio_tetto`, che
// è la stessa ma contata dai piedi di chi gioca quando sta più in alto del pavimento (sulle rampe): le rampe si vedono
// fin poco sopra i suoi piedi. Le persone non si tagliano mai (Stile.intero: chi sta su un altro piano lo toglie lo
// strato di resa). La telecamera isometrica aggiorna i tre valori (RenderingServer.global_shader_parameter_set); i
// predefiniti (project.godot, [shader_globals]) sono 10000: senza la vista isometrica (menu, foto delle prove con una
// telecamera loro) non si taglia niente. E si taglia solo per le telecamere ortografiche (taglio_vista): le foto e le
// prove che fermano la vista e guardano con una telecamera prospettica loro vedono tutto intero.
//
// La mappa copre la pianta dell'edificio (Mondo.LARGHEZZA × Mondo.PROFONDITA), un texel ogni 25 cm; fuori vale 0
// (Scale.maschera_taglio).

global uniform float taglio_quota;
global uniform float taglio_tetto;
global uniform sampler2D taglio_mappa : filter_nearest, repeat_disable;

const vec2 TAGLIO_PIANTA = vec2(54.0, 44.0);

// Metri: la soglia sta tanto sotto la quota. La quota di un punto si ricostruisce nel fragment dalla posizione nella
// vista (INV_VIEW_MATRIX * VERTEX), con qualche µm di rumore dei float che cambia a ogni spostamento della telecamera;
// i modelli hanno facce orizzontali proprio a 1,25 m dal pavimento (il piano di una macchina del primo piano, il
// traverso del portone A12, il ripiano di uno scaffale): lì il discard le tagliava a macchie, ora le toglie sempre e
// si vede la testa del pezzo, come per tutto quello che il taglio attraversa. Venti µm: più del rumore (le facce a
// 8 µm sopra la quota, i cuscini dei letti B1, non sfarfallano) e meno della distanza dalla quota delle facce vere che
// ci stanno vicino (decori a 36 µm sotto). Stile.TAGLIO_FILO è lo stesso (prova_complanari controlla tutti e due, e le
// facce orizzontali vicine alla soglia).
const float TAGLIO_FILO = 0.00002;


// La telecamera di adesso taglia? Solo quelle ortografiche (la vista isometrica): la proiezione prospettica ha 0
// nell'angolo in basso a destra, l'ortografica 1.
bool taglio_vista(mat4 proiezione) {
	return proiezione[3][3] > 0.5;
}


// Metri: la mappa si legge in due punti, TAGLIO_BORDO più in là e più in qua in x e in z, e il punto sta nelle trombe
// delle scale solo se ci stanno tutti e due. I bordi dei texel (ogni 25 cm) cadono proprio sui muri delle trombe: una
// faccia lì, con il rumore dei float nella posizione ricostruita, leggeva ora un texel ora l'altro, e fra le due soglie
// (quella dei piedi e quella del pavimento) si disegnava a caso, a ogni spostamento della telecamera (la scala S4, un
// muro intero dietro chi sale: 3600 pixel che sfarfallano a zoom 12). Così sta sempre fuori, come vuole la mappa (i
// rettangoli delle rampe, stretti di 5 cm: i muri intorno non ci stanno).
const float TAGLIO_BORDO = 0.001;

bool taglio_in_mappa(vec2 uv) {
	return uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0 && texture(taglio_mappa, uv).r > 0.5;
}


// La soglia del taglio di edificio e arredi nel punto `p` del mondo (TAGLIO_FILO sotto la quota): sopra non si disegna.
float taglio_soglia(vec3 p) {
	vec2 uv = p.xz / TAGLIO_PIANTA;
	vec2 d = vec2(TAGLIO_BORDO) / TAGLIO_PIANTA;
	if (taglio_in_mappa(uv + d) && taglio_in_mappa(uv - d)) {
		return taglio_tetto - TAGLIO_FILO;
	}
	return taglio_quota - TAGLIO_FILO;
}
