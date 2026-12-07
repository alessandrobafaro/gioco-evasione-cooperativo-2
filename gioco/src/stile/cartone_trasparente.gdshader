// Materiale da cartone trasparente (vetri, liquidi, plastiche trasparenti): l'opacità è nell'alfa del colore.
// La variante per le persone (il taglio della vista isometrica non le tocca): cartone_trasparente_intero.gdshader.
shader_type spatial;
render_mode specular_disabled, diffuse_lambert, blend_mix, depth_draw_opaque, cull_disabled;

#include "res://src/stile/cartone_trasparente.gdshaderinc"
