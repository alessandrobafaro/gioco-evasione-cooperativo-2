// Il contorno arancio di ciò che è a tiro (il corpo è in evidenzia_bordo.gdshaderinc). Trasparente e senza scrivere la
// profondità: la passata delle linee d'inchiostro (src/stile/linee.gdshader) legge la profondità della scena opaca, e
// uno scafo gonfiato opaco le farebbe tirare una linea nera intorno al contorno. Si disegna dopo le linee (render
// priority 0, le linee −100) e sotto il velo delle stanze (100), come quando era opaco.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, blend_mix, depth_draw_never;

#include "res://src/gioco/interazioni/evidenzia_bordo.gdshaderinc"
