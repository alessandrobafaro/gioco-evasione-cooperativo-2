// Per foto_sfarfallio.gd: quante volte cambia colore ogni pixel in una serie di fotogrammi (le foto della stessa vista,
// con la telecamera spostata di pochissimo), contato sulla scheda video invece che pixel per pixel in GDScript.
// I fotogrammi sono gli strati di un Texture2DArray (immagini RGBA8, nell'ordine). Un cambio è una differenza fra due
// fotogrammi di fila più grande di `soglia` (somma dei tre canali, su 255). Esce il conteggio in R (cambi / 255) e in
// G se il pixel è cambiato fra il primo e l'ultimo fotogramma (1) o no (0: è tornato com'era).
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2DArray fotogrammi : filter_nearest, repeat_disable;
uniform int numero = 2;
uniform float soglia = 28.0;

void fragment() {
	ivec3 misura = textureSize(fotogrammi, 0);
	ivec2 p = clamp(ivec2(UV * vec2(misura.xy)), ivec2(0), misura.xy - 1);
	vec3 primo = texelFetch(fotogrammi, ivec3(p, 0), 0).rgb;
	vec3 prima = primo;
	int cambi = 0;
	for (int k = 1; k < numero; k++) {
		vec3 c = texelFetch(fotogrammi, ivec3(p, k), 0).rgb;
		vec3 d = abs(c - prima) * 255.0;
		if (d.r + d.g + d.b > soglia + 0.5) {
			cambi++;
		}
		prima = c;
	}
	vec3 d = abs(prima - primo) * 255.0;
	COLOR = vec4(float(min(cambi, 255)) / 255.0, d.r + d.g + d.b > soglia + 0.5 ? 1.0 : 0.0, 0.0, 1.0);
}
