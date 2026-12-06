shader_type canvas_item;

uniform float intensidad : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	// Perfil metálico cepillado: brillo especular en la parte superior y sombra acero abajo
	float grad_metal = 1.0 - abs(UV.y - 0.32) * 1.45;
	grad_metal = clamp(grad_metal, 0.25, 1.0);

	// Bandas sutiles de placas de blindaje
	float placa = smoothstep(0.86, 0.99, sin(UV.x * 42.0) * 0.5 + 0.5);

	// Destello diagonal metálico animado que recorre la barra
	float ciclo = fract(TIME * 0.75);
	float pos_haz = ciclo * 1.6 - 0.3;
	float diag = UV.x * 0.80 + (1.0 - UV.y) * 0.20;
	float brillo_haz = exp(-pow((diag - pos_haz) * 9.0, 2.0));

	// Borde superior e inferior biselado
	float bisel_sup = smoothstep(0.22, 0.0, UV.y);
	float bisel_inf = smoothstep(0.78, 1.0, UV.y);

	vec3 acero = mix(vec3(0.45, 0.58, 0.72), vec3(0.88, 0.95, 1.0), grad_metal);
	acero = mix(acero, vec3(0.22, 0.30, 0.40), placa * 0.45);
	acero += vec3(0.95, 0.98, 1.0) * brillo_haz * 0.85;
	acero += vec3(0.90, 0.96, 1.0) * bisel_sup * 0.55;
	acero -= vec3(0.25, 0.28, 0.32) * bisel_inf * 0.50;

	float alpha = (0.34 + brillo_haz * 0.46 + bisel_sup * 0.28 + placa * 0.14) * intensidad;
	COLOR = vec4(clamp(acero, vec3(0.0), vec3(1.5)), clamp(alpha, 0.0, 0.92));
}
