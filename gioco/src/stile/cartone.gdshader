// Materiale da cartone opaco: colore pieno, ombra a bande, luce propria. Lo crea e lo condivide Stile.
// Le varianti per il taglio della vista isometrica: cartone_sezione.gdshader, cartone_intero.gdshader.
shader_type spatial;
render_mode specular_disabled, diffuse_lambert;

#include "res://src/stile/cartone_opaco.gdshaderinc"
