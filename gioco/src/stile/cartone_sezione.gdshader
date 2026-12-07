// cartone.gdshader per i pezzi che il taglio della vista isometrica attraversa: le facce di dietro si disegnano, e
// sono la testa scura del taglio (vedi cartone.gdshaderinc). La sceglie Stile.prepara_sezioni.
shader_type spatial;
render_mode specular_disabled, diffuse_lambert, cull_disabled;

#define SEZIONE
#include "res://src/stile/cartone_opaco.gdshaderinc"
