shader_type canvas_item;

// =============================================================================
// niebla_oscuridad_jefe.gdshader
//
// Oscuridad atmosférica pre-jefe con profundidad de campo multidimensional,
// degradado de perspectiva abisal, múltiples capas de niebla y corrientes de
// gas/miasma rojizo orgánico en primer y segundo plano.
// =============================================================================

// Tonalidades de la oscuridad y niebla ambiental
uniform vec4 color_abismo_profundo : source_color = vec4(0.005, 0.003, 0.012, 0.99); // Negro/índigo abisal
uniform vec4 color_niebla_media : source_color = vec4(0.04, 0.025, 0.08, 0.85);     // Plano medio sombrío
uniform vec4 color_niebla_cercana : source_color = vec4(0.09, 0.06, 0.16, 0.65);   // Capa frontal iluminada

// Nube rojiza / miasma celular en dos planos de profundidad
uniform vec4 color_nube_roja_frontal : source_color = vec4(0.88, 0.14, 0.20, 0.58);
uniform vec4 color_nube_roja_fondo : source_color = vec4(0.50, 0.06, 0.12, 0.35);

uniform float velocidad_niebla : hint_range(0.01, 1.0) = 0.055;
uniform float velocidad_rojo : hint_range(0.01, 1.0) = 0.050;

// Densidad global interactiva (modulada con tecla O)
uniform float densidad_niebla : hint_range(0.0, 1.0) = 1.0;

// Generador pseudo-aleatorio FBM libre de seno y constantes grandes (seguro para mediump en móvil/GLES)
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

float fbm(vec2 p) {
	float valor = 0.0;
	float amplitud = 0.5;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		valor += amplitud * noise(p);
		p = rot * p * 2.03 + vec2(17.1, 31.7);
		amplitud *= 0.5;
	}
	return valor;
}

void fragment() {
	vec2 uv = UV;
	
	// -------------------------------------------------------------------------
	// 1. PROFUNDIDAD ATMOSFÉRICA (Perspectiva vertical y viñeta abisal):
	// En el horizonte superior (fondo lejano del cerebro), la oscuridad es total y profunda.
	// Hacia el suelo (plano medio/cercano), la atmósfera adquiere densidad difusa y volumen.
	// -------------------------------------------------------------------------
	float gradiente_profundidad = smoothstep(0.0, 0.72, uv.y);
	// Iluminación central lejana (como un vórtice o fosa en el centro donde estará el coloso)
	float centro_dist = length(vec2(uv.x - 0.5, (uv.y - 0.40) * 1.5));
	float vinyeta_abisal = smoothstep(0.15, 0.75, centro_dist);
	
	// -------------------------------------------------------------------------
	// 2. CAPAS DE NIEBLA EN PARALAJE PROCEDURAL (Profundidad por planos):
	// - Capa de fondo (lenta, escala grande, densa)
	// - Capa media/frontal (más rápida, partículas finas, turbulencia cruzada)
	// -------------------------------------------------------------------------
	vec2 mov_fondo = vec2(TIME * velocidad_niebla * 0.4, TIME * velocidad_niebla * 0.15);
	vec2 mov_frente = vec2(-TIME * velocidad_niebla * 0.85, TIME * velocidad_niebla * 0.35);
	
	float n_fondo = fbm(uv * 3.2 + mov_fondo);
	float n_frente = fbm(uv * 6.5 + mov_frente);
	float niebla_volumetrica = mix(n_fondo, n_frente, 0.45);
	
	// -------------------------------------------------------------------------
	// 3. LÍMITE DE LA OSCURIDAD (Bajada pronunciada sobre el suelo):
	// Situamos la base de la niebla en UV ~0.762 (Y ~878 px), penetrando notablemente
	// en el lecho del suelo principal (y descendiendo a ~0.825 en la rampa diagonal izquierda).
	// De este modo, la masa de oscuridad y gas cubre el suelo superior.
	// Al tener los héroes y enemigos un z_index superior (Z=5 / Z=10), ellos caminan
	// y resaltan por encima de la niebla sin ser tapados por ella.
	// -------------------------------------------------------------------------
	float x_rel = uv.x;
	float limite_suelo_y = 0.762;
	if (x_rel < 0.225) { // Rampa izquierda de X=460 hacia X=0
		float t = 1.0 - (x_rel / 0.225);
		limite_suelo_y += t * 0.065; // Desciende hasta ~0.827
	}
	
	float dist_al_suelo = limite_suelo_y - uv.y;
	// Suavizado del contacto con el suelo
	float borde_contacto = dist_al_suelo + (niebla_volumetrica - 0.5) * 0.035;
	
	// Transición firme: 1.0 en la oscuridad, desvanece a 0.0 adentrándose en el suelo
	float factor_oscuridad = smoothstep(-0.010, 0.045, borde_contacto);
	
	// -------------------------------------------------------------------------
	// 4. NUBES ROJIZAS MULTI-PLANO (Profundidad en el miasma carmesí):
	// - Plano profundo: nubes rojas lentas, más oscuras y difusas.
	// - Plano frontal: volutas más vivas, rápidas, con borde nítido y bioluminiscencia.
	// -------------------------------------------------------------------------
	vec2 mov_rojo_bg = vec2(TIME * velocidad_rojo * 0.6, sin(TIME * 0.25) * 0.04);
	vec2 mov_rojo_fg = vec2(TIME * velocidad_rojo * 1.15, sin(TIME * 0.45) * 0.06);
	
	float n_rojo_bg = fbm(uv * 2.5 + mov_rojo_bg);
	float n_rojo_fg = fbm(uv * 5.2 - mov_rojo_fg);
	
	float masa_roja_bg = smoothstep(0.40, 0.75, n_rojo_bg);
	float masa_roja_fg = smoothstep(0.48, 0.80, n_rojo_fg);
	
	// Atenuación suave solo justo en la línea de corte con el suelo
	float mascara_corte_suelo = smoothstep(0.002, 0.04, dist_al_suelo);
	
	// -------------------------------------------------------------------------
	// 5. COMPOSICIÓN FINAL CON PROFUNDIDAD ATMOSFÉRICA
	// -------------------------------------------------------------------------
	// Color base con degradado de profundidad y viñeteado
	vec3 color_base = mix(color_abismo_profundo.rgb, color_niebla_media.rgb, gradiente_profundidad);
	color_base = mix(color_base, color_niebla_cercana.rgb, niebla_volumetrica * 0.5);
	color_base = mix(color_base, color_abismo_profundo.rgb * 0.6, vinyeta_abisal * 0.4);
	
	// Incorporación del plano rojizo profundo y plano rojizo frontal
	vec3 color_con_rojo = mix(color_base, color_nube_roja_fondo.rgb, masa_roja_bg * color_nube_roja_fondo.a * mascara_corte_suelo);
	color_con_rojo = mix(color_con_rojo, color_nube_roja_frontal.rgb, masa_roja_fg * color_nube_roja_frontal.a * mascara_corte_suelo);
	// Leve emisión bioluminiscente en las crestas del humo frontal
	color_con_rojo += color_nube_roja_frontal.rgb * (masa_roja_fg * 0.28 * mascara_corte_suelo);
	
	// Opacidad total modulada por la densidad global (activada/desactivada con tecla O)
	float alpha_final = factor_oscuridad * densidad_niebla;
	
	COLOR = vec4(color_con_rojo, alpha_final);
}
