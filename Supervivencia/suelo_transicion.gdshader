shader_type canvas_item;

uniform sampler2D tex_calmado : repeat_enable;
uniform sampler2D tex_intermedio : repeat_enable;
uniform sampler2D tex_peligroso : repeat_enable;
uniform vec2 repeticiones = vec2(5.0, 5.0);

void fragment() {
	vec2 uv_tile = UV * repeticiones;
	vec4 col_calmado = texture(tex_calmado, uv_tile);
	vec4 col_intermedio = texture(tex_intermedio, uv_tile);
	vec4 col_peligroso = texture(tex_peligroso, uv_tile);

	// Distancia normalizada desde el centro del mapa (0.0 en centro, ~1.0 en bordes)
	vec2 d = abs(UV - vec2(0.5)) * 2.0;
	float dist = length(d * vec2(1.0, 0.85));

	// Ruido orgánico simple para que el borde no sea un círculo perfecto
	float ruido = sin(UV.x * 28.0) * cos(UV.y * 22.0) * 0.045;
	float t = dist + ruido;

	float mezcla_1 = smoothstep(0.22, 0.48, t);
	float mezcla_2 = smoothstep(0.58, 0.88, t);

	vec4 base = mix(col_calmado, col_intermedio, mezcla_1);
	COLOR = mix(base, col_peligroso, mezcla_2);
}
