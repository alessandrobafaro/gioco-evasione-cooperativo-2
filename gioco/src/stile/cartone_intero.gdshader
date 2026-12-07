// cartone.gdshader per le persone e quello che hanno in mano: il taglio della vista isometrica non le tocca, e
// scrivono 1 nello stencil, così la sagoma dei giocatori (sagoma.gdshader) si disegna solo dove il corpo è coperto da
// qualcos'altro. La sceglie Stile.intero.
shader_type spatial;
render_mode specular_disabled, diffuse_lambert;
stencil_mode write, compare_always, 1;

#define INTERO
#include "res://src/stile/cartone_opaco.gdshaderinc"
