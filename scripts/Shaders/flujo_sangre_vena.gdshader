shader_type canvas_item;

// Parámetros de flujo sanguíneo suave y controlado:
uniform float velocidad_flujo : hint_range(0.1, 4.0) = 0.6;
uniform float escala_ondas : hint_range(1.0, 40.0) = 14.0;
// Intensidad mínima para que no desborde las paredes:
uniform float intensidad_distorsion : hint_range(0.0005, 0.015) = 0.0025;
uniform vec4 tinte_pulso : source_color = vec4(1.08, 0.92, 0.95, 1.0);
uniform float velocidad_pulso : hint_range(0.2, 4.0) = 1.6;

void fragment() {
	vec2 uv = UV;
	
	// Modulación de onda micro-fluida sin salirse del área
	float onda1 = sin(uv.x * escala_ondas - TIME * velocidad_flujo * 3.1416);
	float onda2 = cos(uv.y * (escala_ondas * 0.8) - TIME * (velocidad_flujo * 1.2) * 3.1416);
	
	// Atenuación adicional basada en el alpha del pixel original para no deformar los bordes
	vec4 col_base = texture(TEXTURE, uv);
	float factor_borde = smoothstep(0.1, 0.8, col_base.a);
	
	vec2 uv_desplazada = uv;
	uv_desplazada.x += onda1 * intensidad_distorsion * factor_borde;
	uv_desplazada.y += onda2 * (intensidad_distorsion * 0.4) * factor_borde;
	
	vec4 col = texture(TEXTURE, uv_desplazada);
	// Mantenemos el alpha original intacto para que nunca se desborde del contorno
	col.a = min(col.a, col_base.a);
	
	// Pulso de brillo interno muy suave (respiración del flujo)
	float pulso = 0.96 + 0.07 * sin(TIME * velocidad_pulso);
	col.rgb *= pulso;
	col.rgb = mix(col.rgb, col.rgb * tinte_pulso.rgb, 0.2);
	
	COLOR = col;
}
