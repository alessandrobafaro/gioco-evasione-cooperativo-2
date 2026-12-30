// Il velo delle stanze in cui non si è (src/edificio/velo_stanze.gd): rettangoli orizzontali in un MultiMesh, un'istanza
// per pezzo di stanza; INSTANCE_CUSTOM.r dice quanto è velata adesso la sua stanza (0 nitida, 1 velata del tutto).
// Non illuminato, traslucido, niente ombre né nebbia, non scrive la profondità: quello che sta sotto si vede attraverso,
// sbiadito; quello che sta sopra (la testa di un compagno nella stanza velata) resta nitido.
// Le persone che si disegnano (i compagni, chi sta sulla soglia, le eccezioni) e quello che hanno in mano scrivono 1
// nello stencil (cartone_intero.gdshader): lì il velo non si disegna, così restano nitide dalla testa ai piedi anche
// in una stanza velata. Gli oggetti posati no (cartone_posato.gdshader): sbiadiscono con la stanza.
// Il colore è un parametro «source_color»: Forward+ lo porta in lineare da sé e Compatibility lo usa com'è (vedi
// cartone_colori.gdshader), così a schermo è lo stesso colore. La mescolanza con quello che c'è sotto si fa sui valori
// lineari in Forward+ e su quelli sRGB in Compatibility: in Forward+ lo stesso velo copre un po' di più.
// Nello stile fumetto (ARCHITETTURA.md, «Lo stile fumetto») il colore è quello di fumetto_velo (sRGB, lo mette Stile:
// la carta di giorno, la notte al buio) invece di `colore`: le stanze in cui non si è sbiadiscono verso la carta, come
// una vignetta lasciata a matita. Le linee d'inchiostro stanno sotto il velo (si disegnano prima) e sbiadiscono con la
// stanza.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 1;

global uniform float stile_fumetto;
global uniform vec4 fumetto_velo;
global uniform float stile_plastica;
global uniform vec4 plastica_velo;

uniform vec4 colore : source_color = vec4(0.82, 0.83, 0.85, 1.0);
uniform float opacita = 0.72;

varying float velato;

void vertex() {
	velato = INSTANCE_CUSTOM.r;
}

void fragment() {
	if (velato < 0.004) {
		discard;
	}
	ALBEDO = colore.rgb;
	if (stile_fumetto > 0.5) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		ALBEDO = fumetto_velo.rgb;
#else
		ALBEDO = pow(fumetto_velo.rgb, vec3(2.2));
#endif
	}
	if (stile_plastica > 0.5) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		ALBEDO = plastica_velo.rgb;
#else
		ALBEDO = pow(plastica_velo.rgb, vec3(2.2));
#endif
	}
	ALPHA = opacita * velato;
}
