// La sagoma di un giocatore attraverso quello che lo copre, nella vista isometrica: il passo dopo (next_pass) dei
// materiali del suo corpo (Stile.intero con il personaggio). Il corpo scrive 1 nello stencil dove si vede
// (cartone_intero.gdshader); questo passo si disegna, senza guardare la profondità, solo dove lo stencil NON vale 1:
// dove il corpo è coperto da un muro, da un mobile, da un'altra persona. Così nella striscia subito dietro un muro si
// vede lo stesso dov'è, nel colore del personaggio, e dove si vede il corpo non cambia niente.
// `attiva` la spegne per chi non sta al piano guardato (non deve vedersi attraverso un solaio): la accende e la spegne
// TelecameraGiocatore, fotogramma per fotogramma. Una per giocatore, nel suo colore (Stile.sagoma). Con una telecamera
// prospettica (foto e prove con una telecamera loro) non si disegna: niente taglio, niente sagoma.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, blend_mix, cull_back, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 1;

global uniform float stile_plastica;

uniform vec4 colore : source_color = vec4(0.88, 0.35, 0.29, 1.0);
uniform float opacita = 0.6;
uniform bool attiva = true;

void fragment() {
	if (!attiva || PROJECTION_MATRIX[3][3] < 0.5) {
		discard;
	}
	// un po' più chiara dove la superficie guarda la telecamera: la sagoma non è una macchia piatta
	float fronte = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(colore.rgb * 0.7, colore.rgb, fronte);
	if (stile_plastica > 0.5) {
		// plastica lucida: una figura di plastica trasparente, con il filo di luce sul bordo
		ALBEDO = mix(colore.rgb, vec3(1.0), 0.5 * pow(1.0 - fronte, 3.0));
	}
	ALPHA = opacita;
}
