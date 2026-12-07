// Il contorno della cosa sotto il cursore (il corpo è in evidenzia_bordo.gdshaderinc): trasparente, così con la sua
// render_priority (evidenzia.gd, SOPRA_VELO) si disegna dopo il velo delle stanze in cui non si è e resta nitido anche
// su una cosa di una stanza velata. Non scrive la profondità; la legge come gli altri.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, blend_mix, depth_draw_never;

#include "res://src/gioco/interazioni/evidenzia_bordo.gdshaderinc"
