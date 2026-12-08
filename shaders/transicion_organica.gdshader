shader_type canvas_item;

// =============================================================================
// transicion_organica.gdshader
//
// Mutación celular biológica en el brazo y arma de Lyra.
// - Onda y ruido orgánico restringidos al cuadrante frontal-medio (brazo/arma).
// - Pulso bioluminiscente en cian biológico / índigo etéreo (sin tinte verde plano).
// - Micro deformación celular por ruido procedural suave sin distorsionar
//   cabeza, piernas ni espalda.
// =============================================================================

// Parámetros de deformación orgánica
uniform float wobble_strength : hint_range(0.0, 1.0) = 0.0;
uniform float wobble_frequency : hint_range(1.0, 60.0) = 38.0;
uniform float wobble_speed : hint_range(1.0, 60.0) = 45.0;

// Color bioluminiscente cian biológico / azul energía celular
uniform vec4 mutation_tint : source_color = vec4(0.18, 0.78, 0.95, 1.0);
uniform float glow_intensity : hint_range(0.0, 3.0) = 1.4;

// Número de columnas horizontales del spritesheet activo (hframes)
uniform float hframes : hint_range(1.0, 32.0) = 7.0;

// Rango normalizado dentro del cel (48x48) donde se ubica el brazo y arma:
// Cabeza (Y < 0.30), Espalda/Capa (X < 0.40), Piernas (Y > 0.80) se mantienen al 0% de deformación.
uniform vec2 mascara_x_rango = vec2(0.40, 0.98);
uniform vec2 mascara_y_rango = vec2(0.28, 0.80);

// Generador pseudo-aleatorio simple para textura orgánica celular (seguro en mediump móvil)
float pseudo_noise(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	// 1. Obtener coordenadas locales UV dentro del cel actual (0.0 a 1.0)
	vec2 cel_uv = vec2(fract(UV.x * hframes), UV.y);

	// 2. Máscara de aislamiento anatómico para el brazo y arma frontal
	float peso_x = smoothstep(mascara_x_rango.x, mascara_x_rango.x + 0.12, cel_uv.x)
	             * (1.0 - smoothstep(mascara_x_rango.y - 0.04, mascara_x_rango.y, cel_uv.x));
	float peso_y = smoothstep(mascara_y_rango.x, mascara_y_rango.x + 0.10, cel_uv.y)
	             * (1.0 - smoothstep(mascara_y_rango.y - 0.08, mascara_y_rango.y, cel_uv.y));
	float mascara_brazo = clamp(peso_x * peso_y, 0.0, 1.0);

	// 3. Deformación orgánica por ondulación y ruido
	vec2 uv_distorsionada = UV;
	float factor_efectivo = wobble_strength * mascara_brazo;

	if (factor_efectivo > 0.001) {
		float ruido = (pseudo_noise(cel_uv * 12.0 + vec2(TIME * 6.0)) - 0.5) * 0.015;
		float onda_x = sin(cel_uv.y * wobble_frequency + TIME * wobble_speed) * (0.038 / hframes);
		float onda_y = cos(cel_uv.x * wobble_frequency * 0.9 + TIME * wobble_speed * 1.2) * 0.024;

		uv_distorsionada += vec2((onda_x + ruido / hframes) * factor_efectivo, (onda_y + ruido) * factor_efectivo);
	}

	vec4 tex_color = texture(TEXTURE, uv_distorsionada);

	// 4. Pulso bioluminiscente cian/azul celular sobre el brazo y arma
	if (factor_efectivo > 0.01 && tex_color.a > 0.05) {
		// Mezcla bioluminiscente aditiva-suave con realce de brillo en los bordes
		vec3 bio_glow = mutation_tint.rgb * glow_intensity;
		float mezcla = factor_efectivo * 0.55;
		tex_color.rgb = mix(tex_color.rgb, bio_glow, mezcla);
		tex_color.rgb += bio_glow * (factor_efectivo * 0.25);
	}

	COLOR = tex_color;
}
