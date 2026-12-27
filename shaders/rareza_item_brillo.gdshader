shader_type canvas_item;

// Shader ligero de rareza para íconos de ítems (PC y móvil).
// Conserva 100% los colores originales del sprite:
// - Dibuja un halo/contorno del color de rareza alrededor de la silueta.
// - Añade pulso y destello diagonal (shimmer) en Legendario y Reliquia.
uniform vec4 color_rareza : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform float intensidad_borde : hint_range(0.0, 2.0) = 0.7;
uniform float velocidad_pulso : hint_range(0.0, 8.0) = 0.0;
uniform float fuerza_shimmer : hint_range(0.0, 1.0) = 0.0;
uniform float grosor_halo : hint_range(0.5, 3.0) = 1.25;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float pulso = 1.0;
	if (velocidad_pulso > 0.01) {
		pulso = 0.78 + 0.22 * sin(TIME * velocidad_pulso);
	}

	if (base.a < 0.1) {
		vec2 px = TEXTURE_PIXEL_SIZE * grosor_halo;
		float a_max = 0.0;
		a_max = max(a_max, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
		a_max = max(a_max, texture(TEXTURE, UV + vec2(-px.x, 0.0)).a);
		a_max = max(a_max, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
		a_max = max(a_max, texture(TEXTURE, UV + vec2(0.0, -px.y)).a);
		a_max = max(a_max, texture(TEXTURE, UV + vec2(px.x, px.y)).a * 0.75);
		a_max = max(a_max, texture(TEXTURE, UV + vec2(-px.x, px.y)).a * 0.75);
		a_max = max(a_max, texture(TEXTURE, UV + vec2(px.x, -px.y)).a * 0.75);
		a_max = max(a_max, texture(TEXTURE, UV + vec2(-px.x, -px.y)).a * 0.75);
		float halo_a = clamp(a_max * intensidad_borde * pulso, 0.0, 1.0);
		COLOR = vec4(color_rareza.rgb, halo_a * color_rareza.a);
	} else {
		vec3 col = base.rgb;
		if (fuerza_shimmer > 0.01) {
			float diag = UV.x + UV.y;
			float pos = fract(TIME * 0.42) * 3.0 - 0.5;
			float banda = smoothstep(0.20, 0.0, abs(diag - pos));
			col = mix(col, mix(color_rareza.rgb, vec3(1.0, 1.0, 1.0), 0.55), banda * fuerza_shimmer);
		}
		COLOR = vec4(col, base.a);
	}
}
