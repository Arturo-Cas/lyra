shader_type canvas_item;

// Parámetros de la cuadrícula de animación
uniform int h_frames = 6;
uniform int v_frames = 5;
uniform int total_frames = 30;
uniform float fps = 10.0; // 100ms por cuadro = 10 fps

void fragment() {
    float frame_f = floor(mod(TIME * fps, float(total_frames)));
    int frame = int(frame_f);
    
    int col = frame % h_frames;
    int row = frame / h_frames;
    
    vec2 frame_size = vec2(1.0 / float(h_frames), 1.0 / float(v_frames));
    vec2 uv = UV * frame_size + vec2(float(col) * frame_size.x, float(row) * frame_size.y);
    
    COLOR = texture(TEXTURE, uv);
}
