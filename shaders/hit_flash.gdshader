shader_type canvas_item;

uniform bool destello_activo = false;
uniform vec4 color_destello : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
    vec4 tex_color = texture(TEXTURE, UV);
    if (destello_activo && tex_color.a > 0.01) {
        COLOR = vec4(color_destello.rgb, tex_color.a);
    } else {
        COLOR = tex_color;
    }
}
