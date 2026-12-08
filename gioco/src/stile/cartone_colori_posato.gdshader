// cartone_colori.gdshader per gli oggetti delle regole posati nel mondo: non si tagliano nella vista isometrica, ma
// non scrivono nello stencil (vedi cartone_posato.gdshader). La sceglie Stile.intero_posato.
shader_type spatial;
render_mode specular_disabled, diffuse_lambert;

#define INTERO
#define POSATO
#include "res://src/stile/cartone_colori.gdshaderinc"
