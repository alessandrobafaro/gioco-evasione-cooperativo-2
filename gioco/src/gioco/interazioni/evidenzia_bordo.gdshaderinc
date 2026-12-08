// Il contorno di ciò che si illumina (evidenzia.gd): lo scafo rovesciato (le facce posteriori della mesh gonfiata lungo
// le normali). Lo spessore cresce un po' con la distanza, così resta visibile anche da lontano; con la telecamera
// ortografica della vista isometrica va invece con lo zoom (PROJECTION_MATRIX[1][1] = 2 / altezza inquadrata): circa
// `pixel` pixel sullo schermo. Si taglia come la velatura (evidenzia.gdshader).
// Lo includono evidenzia_bordo.gdshader (opaco: la cosa a tiro) ed evidenzia_bordo_sopra.gdshader (trasparente, per il
// cursore: con una render_priority più alta di quella del velo delle stanze si disegna dopo, e resta vivo anche su
// una cosa di una stanza velata).

#include "res://src/stile/taglio.gdshaderinc"

uniform vec4 colore : source_color = vec4(0.94, 0.64, 0.23, 1.0);
uniform float spessore = 0.012;
uniform float pixel = 2.5;
uniform bool intero = false;

varying vec3 mondo;

void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		// abs: nel Compatibility la proiezione verso un render target ha l'asse y rovesciato (PROJECTION_MATRIX[1][1]
		// negativo), e senza lo scafo si stringeva invece di gonfiarsi
		float altezza = 2.0 / abs(PROJECTION_MATRIX[1][1]);
		VERTEX += NORMAL * pixel * altezza / max(VIEWPORT_SIZE.y, 1.0);
	} else {
		float distanza = length(m - CAMERA_POSITION_WORLD);
		VERTEX += NORMAL * spessore * clamp(distanza * 0.35, 0.8, 2.5);
	}
	mondo = m;
}

void fragment() {
	if (!intero && taglio_vista(PROJECTION_MATRIX) && mondo.y > taglio_soglia(mondo)) {
		discard;
	}
	ALBEDO = colore.rgb;
}
