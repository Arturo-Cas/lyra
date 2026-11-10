shader_type canvas_item;
render_mode blend_mix;

// =============================================================================
// SHADER DE AURA / CONTORNO BIOLUMINISCENTE: aura_desatada.gdshader
//
// Diseñado para spritesheet Pixel Art en Godot 4.
// Evalúa el borde exterior del personaje (alfa > 0) y proyecta un halo pulsante
// hacia los píxeles transparentes adyacentes, con brillo rítmico basado en TIME.
// =============================================================================

uniform vec4 color_aura : source_color = vec4(0.8, 0.2, 1.0, 1.0);
uniform float grosor_min : hint_range(0.5, 3.0, 0.1) = 1.0;
uniform float grosor_max : hint_range(1.0, 5.0, 0.1) = 2.2;
uniform float velocidad_pulso : hint_range(0.5, 10.0, 0.1) = 3.5;
uniform float intensidad_brillo : hint_range(0.5, 3.0, 0.1) = 1.3;

void fragment() {
    vec4 col_original = texture(TEXTURE, UV);

    // Si el píxel actual ya es opaco (parte del personaje), se muestra intacto
    // preservando la textura pixel art original.
    if (col_original.a > 0.05) {
        COLOR = col_original;
    } else {
        // Pulso oscilatorio suave entre grosor_min y grosor_max
        float ciclo = (sin(TIME * velocidad_pulso) + 1.0) * 0.5;
        float grosor_actual = mix(grosor_min, grosor_max, ciclo);
        float alpha_pulso = mix(0.40, 0.85, ciclo);

        // TEXTURE_PIXEL_SIZE proporciona el tamaño exacto de 1 texel en UV
        vec2 ps = TEXTURE_PIXEL_SIZE * grosor_actual;

        // Muestrear en 8 direcciones cardinales y diagonales
        float max_a = 0.0;
        max_a = max(max_a, texture(TEXTURE, UV + vec2(ps.x, 0.0)).a);
        max_a = max(max_a, texture(TEXTURE, UV - vec2(ps.x, 0.0)).a);
        max_a = max(max_a, texture(TEXTURE, UV + vec2(0.0, ps.y)).a);
        max_a = max(max_a, texture(TEXTURE, UV - vec2(0.0, ps.y)).a);
        max_a = max(max_a, texture(TEXTURE, UV + vec2(ps.x * 0.7071, ps.y * 0.7071)).a);
        max_a = max(max_a, texture(TEXTURE, UV - vec2(ps.x * 0.7071, ps.y * 0.7071)).a);
        max_a = max(max_a, texture(TEXTURE, UV + vec2(-ps.x * 0.7071, ps.y * 0.7071)).a);
        max_a = max(max_a, texture(TEXTURE, UV + vec2(ps.x * 0.7071, -ps.y * 0.7071)).a);

        if (max_a > 0.05) {
            vec3 halo = color_aura.rgb * intensidad_brillo;
            COLOR = vec4(halo, max_a * color_aura.a * alpha_pulso);
        } else {
            COLOR = vec4(0.0);
        }
    }
}

