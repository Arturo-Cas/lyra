shader_type canvas_item;

uniform float brillo : hint_range(0.5, 2.5) = 1.35;
uniform float pulso_velocidad : hint_range(0.0, 8.0) = 3.2;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// Detectar zonas predominantemente verdes de la vesícula y convertirlas a morado brillante
	float es_verde = clamp((tex.g - max(tex.r, tex.b)) * 2.6, 0.0, 1.0);
	float pulso = 1.0 + 0.18 * sin(TIME * pulso_velocidad);
	vec3 morado = vec3(
		clamp(tex.g * 0.78 + tex.r * 0.45, 0.0, 1.0),
		clamp(tex.g * 0.16 + tex.b * 0.18, 0.0, 1.0),
		clamp(tex.g * 1.05 + tex.b * 0.55, 0.0, 1.0)
	) * brillo * pulso;
	vec3 final_rgb = mix(tex.rgb, morado, es_verde);
	COLOR = vec4(final_rgb, tex.a) * COLOR;
}
