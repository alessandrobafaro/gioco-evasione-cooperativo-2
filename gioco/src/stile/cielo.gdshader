// Cielo da cartone: una sfumatura piatta dall'orizzonte allo zenit, più chiara verso il sole. Niente nuvole né stelle.
shader_type sky;

uniform vec4 zenit : source_color = vec4(0.47, 0.67, 0.85, 1.0);
uniform vec4 orizzonte : source_color = vec4(0.86, 0.89, 0.90, 1.0);
uniform vec4 terra : source_color = vec4(0.62, 0.64, 0.64, 1.0);
uniform float energia = 1.0;

void sky() {
	float h = EYEDIR.y;
	vec3 c = mix(orizzonte.rgb, zenit.rgb, smoothstep(0.0, 0.55, h));
	c = mix(c, terra.rgb, smoothstep(0.0, -0.06, h));
	COLOR = c * energia;
}
