shader_type canvas_item;
render_mode blend_mix;

// =============================================================================
// SHADER DE AURA / FLAMA DE ENERGÍA AZUL ELÉCTRICO: aura_organica.gdshader
//
// Genera un campo de energía bioluminiscente de alta visibilidad, agresivo y
// voluminoso en tonos azul eléctrico / cian neón con brillo intenso que desborda
// ampliamente la silueta de Lyra Desatada sin alterar su Pixel Art original.
// =============================================================================

uniform vec4 color_flama_centro : source_color = vec4(0.12, 0.55, 1.15, 0.85); // Azul eléctrico templado y estilizado
uniform vec4 color_flama_borde : source_color = vec4(0.02, 0.18, 0.65, 0.0);  // Azul profundo disipado
uniform float multiplicador_brillo : hint_range(0.2, 3.0, 0.05) = 1.35;        // Brillo más suave y templado (menos deslumbrante)
uniform float velocidad_ascenso : hint_range(0.5, 8.0, 0.1) = 3.2;          // Flujo vertical de flama
uniform float velocidad_turbulencia : hint_range(0.5, 10.0, 0.1) = 3.8;     // Ondulación lateral
uniform float escala_ruido : hint_range(5.0, 50.0, 1.0) = 14.0;             // Volutas
uniform float distancia_desborde : hint_range(2.0, 16.0, 0.5) = 6.0;        // Expansión más controlada y estilizada alrededor de Lyra

// Función pseudo-aleatoria procedural en GPU
float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

// Ruido de gradiente bilineal suave
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);

    float a = hash(i + vec2(0.0, 0.0));
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));

    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Fractal Brownian Motion (FBM) para detalle orgánico y turbulento de fuego
float fbm(vec2 p) {
    float v = 0.0;
    float amp = 0.5;
    vec2 shift = vec2(100.0);
    for (int i = 0; i < 3; i++) {
        v += amp * noise(p);
        p = p * 2.0 + shift;
        amp *= 0.5;
    }
    return v;
}

void fragment() {
    vec4 col_base = texture(TEXTURE, UV);

    // Si el píxel pertenece directamente a la silueta del personaje,
    // multiplicamos por COLOR para respetar la modulación y transparencia (modulate/modulate.a) del nodo en Godot.
    if (col_base.a > 0.08) {
        COLOR = col_base * COLOR;
    } else {
        // Coordenadas con desplazamiento continuo ascendente y oscilación lateral
        vec2 uv_ruido = UV * escala_ruido;
        uv_ruido.y -= TIME * velocidad_ascenso;
        uv_ruido.x += sin(TIME * velocidad_turbulencia + UV.y * 8.0) * 0.6;

        // Muestrear mapa de turbulencia
        float n = fbm(uv_ruido);

        // Muestreo expansivo en abanico buscando la silueta más cercana
        // El ruido modula fuertemente el alcance creando picos y llamaradas hacia los lados
        vec2 ps = TEXTURE_PIXEL_SIZE;
        float peso_halo = 0.0;
        float dist_var = distancia_desborde * (0.65 + 0.85 * n);

        // 4 pasos de radio para garantizar un campo voluminoso y continuo
        for (int r = 1; r <= 4; r++) {
            float radio = dist_var * (float(r) / 4.0);
            float atenuacion = 1.0 - (float(r) / 5.0);

            // Cardinales y diagonales
            peso_halo = max(peso_halo, texture(TEXTURE, UV + vec2(ps.x * radio, 0.0)).a * atenuacion);
            peso_halo = max(peso_halo, texture(TEXTURE, UV - vec2(ps.x * radio, 0.0)).a * atenuacion);
            peso_halo = max(peso_halo, texture(TEXTURE, UV + vec2(0.0, ps.y * radio)).a * atenuacion);
            peso_halo = max(peso_halo, texture(TEXTURE, UV - vec2(0.0, ps.y * radio)).a * atenuacion);

            peso_halo = max(peso_halo, texture(TEXTURE, UV + vec2(ps.x * radio * 0.707, ps.y * radio * 0.707)).a * atenuacion);
            peso_halo = max(peso_halo, texture(TEXTURE, UV - vec2(ps.x * radio * 0.707, ps.y * radio * 0.707)).a * atenuacion);
            peso_halo = max(peso_halo, texture(TEXTURE, UV + vec2(-ps.x * radio * 0.707, ps.y * radio * 0.707)).a * atenuacion);
            peso_halo = max(peso_halo, texture(TEXTURE, UV + vec2(ps.x * radio * 0.707, -ps.y * radio * 0.707)).a * atenuacion);
        }

        // Si se detecta proximidad dentro del radio de desborde expandido
        if (peso_halo > 0.03) {
            // Pulso respiratorio enérgico
            float pulso = 0.85 + 0.3 * sin(TIME * 4.5);

            // Factor de disipación irregular hacia los bordes exteriores
            float factor_energia = clamp(peso_halo * (n + 0.45) * pulso, 0.0, 1.0);

            // Mezcla cromática del núcleo luminoso azul eléctrico al borde nebuloso
            vec4 col_aura = mix(color_flama_borde, color_flama_centro, factor_energia);
            col_aura.rgb *= multiplicador_brillo;
            col_aura.a *= factor_energia * COLOR.a;

            COLOR = col_aura;
        } else {
            COLOR = vec4(0.0);
        }
    }
}
