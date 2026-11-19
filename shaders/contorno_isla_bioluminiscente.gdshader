shader_type canvas_item;

// Color bioluminiscente del contorno (cian / azul bioeléctrico intenso)
uniform vec4 color_borde : source_color = vec4(0.4, 0.95, 1.4, 1.0);
// Color del aura exterior de resplandor
uniform vec4 color_aura : source_color = vec4(0.1, 0.6, 1.2, 0.7);
// Grosor del trazo en píxeles de textura
uniform float ancho_borde : hint_range(1.0, 15.0, 0.5) = 4.5;
// Multiplicador general de brillo HDR
uniform float intensidad_brillo : hint_range(1.0, 4.0, 0.1) = 2.4;
// Realce sutil del brillo interno de la propia isla
uniform float brillo_interior : hint_range(1.0, 2.0, 0.05) = 1.15;

void fragment() {
	vec4 color_original = texture(TEXTURE, UV);
	vec2 pixel_size = TEXTURE_PIXEL_SIZE * ancho_borde;
	
	// Muestreo en 16 direcciones radiales para un contorno redondeado y suave
	float max_alfa_borde = 0.0;
	float acumulado_aura = 0.0;
	
	const int PASOS = 16;
	for (int i = 0; i < PASOS; i++) {
		float angulo = float(i) * (6.2831853 / float(PASOS));
		vec2 dir = vec2(cos(angulo), sin(angulo));
		
		// Borde inmediato definido
		float a_borde = texture(TEXTURE, UV + dir * pixel_size).a;
		max_alfa_borde = max(max_alfa_borde, a_borde);
		
		// Halo/aura exterior difusa más amplia (1.8x distancia)
		float a_aura = texture(TEXTURE, UV + dir * (pixel_size * 1.8)).a;
		acumulado_aura += a_aura;
	}
	float promedio_aura = acumulado_aura / float(PASOS);
	
	// Cálculo del contorno nítido
	float silueta_borde = clamp(max_alfa_borde - color_original.a, 0.0, 1.0);
	
	// Cálculo del resplandor difuso exterior
	float silueta_aura = clamp(promedio_aura - color_original.a, 0.0, 1.0);
	
	// Pulsación bioeléctrica constante
	float pulso = 0.88 + 0.12 * sin(TIME * 2.8);
	
	// Composición del color de borde y aura
	vec4 resplandor = mix(color_aura, color_borde, silueta_borde);
	resplandor *= pulso * intensidad_brillo;
	float alfa_efecto = max(silueta_borde * color_borde.a, silueta_aura * color_aura.a);
	
	// Textura original ligeramente más viva para que no se vea apagada
	vec4 cuerpo_isla = vec4(color_original.rgb * brillo_interior, color_original.a);
	
	// Superposición: si hay textura original se muestra ella con su tinte, si es el borde/halo se muestra el resplandor
	COLOR = mix(vec4(resplandor.rgb, alfa_efecto), cuerpo_isla, color_original.a);
}
