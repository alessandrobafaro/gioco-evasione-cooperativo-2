// La grana della carta dello stile fumetto (ARCHITETTURA.md, «Lo stile fumetto»): un velo a tutto schermo sopra la
// scena 3D e sotto i nomi e il HUD (un CanvasLayer di TelecameraGiocatore, strato STRATO_CARTA), che schiarisce e
// scurisce appena: puntini fini, fibre orizzontali, macchie larghe (i numeri della prova di stile, fumetto_post).
// Non legge lo schermo: mescola verso il bianco o verso l'inchiostro di quanto dice il rumore.
// La grana è attaccata al mondo, non allo schermo: `ancora` (frazione dello schermo, da TelecameraGiocatore) è dove
// cade l'origine del mondo, e spostando la vista la carta va con il disegno (niente «vetro sporco» davanti alla scena).
shader_type canvas_item;

#include "res://src/stile/fumetto.gdshaderinc"

uniform vec2 ancora = vec2(0.0);
uniform float grana = 1.0;

void fragment() {
	vec2 dim = 1.0 / SCREEN_PIXEL_SIZE;
	float pixel = dim.y / 1000.0;
	vec2 fc = (SCREEN_UV - ancora) * dim / pixel;
	float gr = (fumetto_rumore(fc / 1.3) - 0.5) * 0.055 + (fumetto_rumore(fc / vec2(14.0, 2.0)) - 0.5) * 0.05
			+ (fumetto_rumore(fc / 160.0) - 0.5) * 0.04;
	gr *= grana;
	COLOR = gr > 0.0 ? vec4(1.0, 1.0, 1.0, gr) : vec4(fumetto_inchiostro.rgb, -gr);
}
