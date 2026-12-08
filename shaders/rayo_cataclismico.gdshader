shader_type canvas_item;

// Parámetros del Rayo Destructor Cataclísmico
uniform vec4 color_nucleo : source_color = vec4(1.0, 0.95, 0.95, 1.0);     // Núcleo blanco incandescente
uniform vec4 color_plasma : source_color = vec4(1.0, 0.15, 0.45, 1.0);     // Resplandor carmesí brillante
uniform vec4 color_aura_exterior : source_color = vec4(0.65, 0.05, 0.85, 0.8); // Aura violácea exterior

uniform float velocidad_rayo : hint_range(0.5, 30.0) = 14.0;
uniform float turbulencia : hint_range(0.0, 2.0) = 0.85;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
	           mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 uv = UV; // uv.y va de 0.0 a 1.0 a lo largo del grosor del Line2D
	
	// Distancia al centro del haz (0.0 en el eje central, 1.0 en los bordes superior/inferior)
	float dist_centro = abs(uv.y - 0.5) * 2.0;
	
	// Ondulación y descargas eléctricas que viajan rápidamente a lo largo del rayo
	float n = noise(vec2(uv.x * 24.0 - TIME * velocidad_rayo, uv.y * 8.0));
	float micro_rayo = noise(vec2(uv.x * 60.0 - TIME * velocidad_rayo * 1.8, uv.y * 14.0));
	
	float dist_perturbada = dist_centro + (n - 0.5) * turbulencia * 0.35 + (micro_rayo - 0.5) * 0.2;
	dist_perturbada = clamp(dist_perturbada, 0.0, 1.0);
	
	// 1. Núcleo incandescente super brillante
	float nucleo = 1.0 - smoothstep(0.0, 0.35, dist_perturbada);
	
	// 2. Capa de plasma concentrado denso
	float plasma = 1.0 - smoothstep(0.12, 0.75, dist_perturbada);
	
	// 3. Aura exterior expansiva y vaporización colosal
	float aura = 1.0 - smoothstep(0.35, 1.0, dist_perturbada);
	
	// Pulso de energía
	float pulso = 0.9 + 0.2 * sin(TIME * 22.0 + uv.x * 15.0);
	
	// Composición aditiva
	vec3 col = color_aura_exterior.rgb * aura;
	col = mix(col, color_plasma.rgb, plasma * pulso);
	col = mix(col, color_nucleo.rgb * 1.6, nucleo);
	
	float alpha = clamp(aura * pulso, 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
