// Materiale da cartone opaco con il colore nei vertici: lo stesso di cartone.gdshader, ma il colore della palette sta
// nei vertici (vedi cartone_colori.gdshaderinc). Così tutte le superfici opache senza luce propria di una mesh
// diventano una superficie sola, con un materiale solo condiviso da tutto il gioco: una chiamata di disegno invece di
// una per colore (Stile.unisci_superfici).
// Le varianti per il taglio della vista isometrica: cartone_colori_sezione.gdshader, cartone_colori_intero.gdshader.
shader_type spatial;
render_mode specular_disabled, diffuse_lambert;

#include "res://src/stile/cartone_colori.gdshaderinc"
