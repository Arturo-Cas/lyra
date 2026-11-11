shader_type canvas_item;

// Control para el hit-flash tradicional de daño
uniform bool destello_activo = false;
uniform vec4 color_destello : source_color = vec4(1.0, 1.0, 1.0, 1.0);

// Control para el resplandor pulsante translúcido del ojo durante la carga
uniform bool brillo_ojo_activo = false;
uniform float intensidad_brillo_ojo : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_brillo_ojo : source_color = vec4(1.0, 0.78, 0.42, 1.0);

void fragment() {
    vec4 tex_color = texture(TEXTURE, UV);
    
    if (tex_color.a > 0.01) {
        if (destello_activo) {
            // Si recibe daño (hit flash blanco total)
            COLOR = vec4(color_destello.rgb, tex_color.a);
        } else if (brillo_ojo_activo && intensidad_brillo_ojo > 0.0) {
            // Detectar los píxeles del ojo (iris anaranjado/dorado)
            bool es_pixel_ojo = (tex_color.r > 0.70 && tex_color.g > 0.40 && tex_color.b < 0.88);
            if (es_pixel_ojo) {
                // Mezcla translúcida brillante aditiva que intensifica y atenúa
                vec3 color_resplandor = mix(tex_color.rgb, color_brillo_ojo.rgb * 1.35, intensidad_brillo_ojo * 0.85);
                COLOR = vec4(color_resplandor, tex_color.a);
            } else {
                COLOR = tex_color;
            }
        } else {
            COLOR = tex_color;
        }
    } else {
        COLOR = tex_color;
    }
}
