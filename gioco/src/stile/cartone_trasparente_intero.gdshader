// cartone_trasparente.gdshader per le persone e quello che hanno in mano (una bottiglietta, un bicchiere): il taglio
// della vista isometrica non le tocca. La sceglie Stile.intero.
shader_type spatial;
render_mode specular_disabled, diffuse_lambert, blend_mix, depth_draw_opaque, cull_disabled;

#define INTERO
#include "res://src/stile/cartone_trasparente.gdshaderinc"
