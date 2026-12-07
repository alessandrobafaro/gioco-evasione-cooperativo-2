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


// La telecamera di adesso taglia? Solo quelle ortografiche (la vista isometrica): la proiezione prospettica ha 0
// nell'angolo in basso a destra, l'ortografica 1.
bool taglio_vista(mat4 proiezione) {
	return proiezione[3][3] > 0.5;
}


// La soglia del taglio di edificio e arredi nel punto `p` del mondo: sopra non si disegna.
float taglio_soglia(vec3 p) {
	vec2 uv = p.xz / TAGLIO_PIANTA;
	if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0 && texture(taglio_mappa, uv).r > 0.5) {
		return taglio_tetto;
	}
	return taglio_quota;
}
