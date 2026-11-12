shader_type canvas_item;
render_mode blend_mix;

// =============================================================================
// SHADER DE ESCUDO DE SUPERVIVENCIA CELULAR: escudo_supervivencia.gdshader
// Diseñado para Lyra: Escudo morado translúcido con gradiente de profundidad
// (centro más claro y translúcido, borde morado más oscuro e intenso) y
// rayos morados bio-eléctricos visibles que aparecen y desaparecen intermitentemente.
// =============================================================================

uniform vec4 color_centro : source_color = vec4(0.85, 0.55, 1.0, 0.30);
uniform vec4 color_borde : source_color = vec4(0.50, 0.05, 0.90, 0.85);
uniform vec4 color_rayos : source_color = vec4(1.0, 0.75, 2.0, 1.0);
uniform float radio : float = 0.48;
uniform float grosor_borde : float = 0.14;

// Función de ruido pseudo-aleatorio
float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

// Ruido 2D suave (perlin-like value noise)
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
    // Normalizar coordenadas respecto al centro (0.5, 0.5)
    vec2 uv_centrada = UV - vec2(0.5, 0.5);
    float dist = length(uv_centrada);

    // Descartar fragmentos fuera del radio circular
    if (dist > radio) {
        COLOR = vec4(0.0);
    } else {
        // Factor de profundidad radial (0.0 en el centro exacto, 1.0 en la circunferencia límite)
        float factor_radial = clamp(dist / radio, 0.0, 1.0);

        // 1. GRADIENTE DE PROFUNDIDAD:
        // Centro: morado más claro y translúcido (sensación de hueco o núcleo energético)
        // Borde: morado mucho más saturado, oscuro y consistente
        vec4 col = mix(color_centro, color_borde, pow(factor_radial, 1.8));

        // Resalte de contorno en el extremo exterior del borde
        float resalte_borde = smoothstep(radio - grosor_borde, radio, dist);
        col.rgb += color_borde.rgb * (resalte_borde * 0.5);
        col.a = clamp(col.a + resalte_borde * 0.3, 0.0, 0.95);

        // 2. RAYOS Y ARCOS MORADOS BIO-ELÉCTRICOS:
        // Generamos filamentos angulares y radiales que zigzaguean dinámicamente
        float angulo = atan(uv_centrada.y, uv_centrada.x);
        float t = TIME * 5.0;

        // Varios canales de rayos para enriquecer la geometría del rayo
        // Rayo principal: curvatura por ruido
        float n_onda = noise(vec2(dist * 6.0 - t * 2.0, angulo * 4.0));
        float eje_rayo1 = abs(sin(angulo * 3.0 + n_onda * 2.5 + t * 1.5));
        float grosor_rayo1 = smoothstep(0.12, 0.0, eje_rayo1);

        // Segundo grupo de arcos cruzados
        float n_onda2 = noise(vec2(angulo * 5.0 - t * 2.5, dist * 8.0));
        float eje_rayo2 = abs(sin(angulo * 4.0 - n_onda2 * 2.0 - t * 2.0));
        float grosor_rayo2 = smoothstep(0.09, 0.0, eje_rayo2);

        // Intermitencia / parpadeo estocástico por sector angular y tiempo
        float pulso_intermitente1 = step(0.40, sin(t * 3.5 + angulo * 2.0));
        float pulso_intermitente2 = step(0.35, cos(t * 4.2 - angulo * 3.0));

        float rayos_totales = (grosor_rayo1 * pulso_intermitente1) + (grosor_rayo2 * pulso_intermitente2 * 0.8);
        rayos_totales = clamp(rayos_totales, 0.0, 1.0);

        // Si hay rayo, se sobrepone con emisión brillante morada/magenta
        if (rayos_totales > 0.01) {
            col.rgb = mix(col.rgb, color_rayos.rgb, rayos_totales * 0.85);
            col.a = max(col.a, rayos_totales * 0.95);
        }

        // Pulso global sutil del campo energético
        float pulso_aura = 0.95 + 0.05 * sin(TIME * 3.0);
        col.a *= pulso_aura;

        COLOR = col;
    }
}
