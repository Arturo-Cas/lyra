shader_type canvas_item;

uniform vec4 rect_iluminado = vec4(0.0, 0.0, 0.0, 0.0); // x, y, w, h en coordenadas UV (0..1)
uniform vec4 color_oscuro : source_color = vec4(0.0, 0.02, 0.06, 0.72);
uniform float suavizado = 0.005;
uniform float radio_esquina = 0.015;
uniform bool es_circulo = false;
uniform float aspecto = 1.7777;

void fragment() {
	vec2 centro = rect_iluminado.xy + rect_iluminado.zw * 0.5;
	vec2 mitad = rect_iluminado.zw * 0.5;
	vec2 p = UV - centro;
	p.x *= aspecto;
	mitad.x *= aspecto;

	float dist = 0.0;
	if (es_circulo) {
		float radio = min(mitad.x, mitad.y);
		dist = length(p) - radio;
	} else {
		float r = min(radio_esquina, min(mitad.x, mitad.y));
		vec2 q = abs(p) - (mitad - vec2(r));
		dist = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
	}

	float alpha_factor = smoothstep(0.0, suavizado, dist);
	COLOR = vec4(color_oscuro.rgb, color_oscuro.a * alpha_factor);
}
