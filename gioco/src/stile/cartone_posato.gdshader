// cartone.gdshader per gli oggetti delle regole posati nel mondo: il taglio della vista isometrica non li tocca, come
// le persone (cartone_intero.gdshader), ma NON scrivono nello stencil: così il velo delle stanze in cui non si è
// (src/edificio/velo_stanze.gdshader), che risparmia solo le persone, li sbiadisce come il resto della stanza.
// La sceglie Stile.intero_posato.
shader_type spatial;
render_mode specular_disabled, diffuse_lambert;

#define INTERO
#define POSATO
#include "res://src/stile/cartone_opaco.gdshaderinc"
