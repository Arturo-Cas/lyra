# ==============================================================================
# MÓDULO DE HABILIDAD CONJUNTA: FrenesiCelular.gd
# ==============================================================================
# Qué hace:
# Gestiona la secuencia cinemática estilo cómic translúcido con los retratos de
# los héroes participantes, ejecuta 2 cortes neón diagonales por cada héroe y
# aplica el daño en área sobre los enemigos activos dentro de la vista de cámara.
#
# Para qué sirve en el contexto del juego:
# Centraliza la habilidad conjunta "Frenesí celular" para el Modo Historia de
# manera aislada y desacoplada, evitando alterar la lógica base de héroes,
# oleadas o mallas de navegación de los niveles 1 al 14.
#
# Cómo funciona:
# 1. Recibe el arreglo de índices de ranura participantes (0: Lyra, 1: Phagos, 2: Aura).
# 2. Pausa temporalmente el combate mientras despliega viñetas diagonales con
#    shader cómic (trama de puntos Ben-Day y bordes blanco/negro) en orden [1, 0, 2]
#    para situar siempre a Lyra en el centro cuando participan los tres.
# 3. Al desaparecer las viñetas, dibuja 2 cortes neón por cada participante
#    (morado para Lyra, azul para Phagos, verde para Aura).
# 4. Al concluir, inflige 135.0 * cantidad_participantes de daño a los enemigos
#    activos en el grupo "enemigos" dentro del alcance de cámara y reanuda el árbol.
# ==============================================================================
extends Node
class_name FrenesiCelular

const SFX_CORTES_FRENESI: AudioStream = preload("res://audio/Cortes frenesi.wav")
const SFX_ACTIVACION_FRENESI: AudioStream = preload("res://sounds/Frenesi celular 2.wav")

const TEX_COMIC_LYRA: Texture2D = preload("res://sprites/remake/lyra/evolution_idle/idle_0000.png")
const TEX_COMIC_PHAGOS: Texture2D = preload("res://sprites/remake/tank/idle/tank_idle_run_0.png")
const TEX_COMIC_AURA: Texture2D = preload("res://sprites/remake/support/attack/attack_0000.png")

const SHADER_PANEL_COMIC_STR: String = """
shader_type canvas_item;

uniform sampler2D hero_tex;
uniform float hero_aspect = 1.0;
uniform float screen_aspect = 1.7777;
uniform float left_top = 0.0;
uniform float left_bot = 0.0;
uniform float right_top = 1.0;
uniform float right_bot = 1.0;
uniform float center_x = 0.5;
uniform float slide_offset = 0.0;
uniform float fade_alpha = 0.0;
uniform vec4 panel_color : source_color = vec4(0.7, 0.2, 1.0, 1.0);

void fragment() {
	float x_l = mix(left_top, left_bot, UV.y);
	float x_r = mix(right_top, right_bot, UV.y);
	if (UV.x < x_l || UV.x > x_r || fade_alpha <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		// Fondo cómic translúcido con trama de puntos Ben-Day y líneas cinéticas
		vec2 p = FRAGCOORD.xy;
		float ang = 0.42;
		vec2 rot = vec2(p.x * cos(ang) - p.y * sin(ang), p.x * sin(ang) + p.y * cos(ang));
		vec2 cell = fract(rot / 16.0) - 0.5;
		float halftone = step(length(cell), 0.28);
		float raya = smoothstep(0.75, 0.98, sin((UV.y * 55.0 + UV.x * 14.0) * 3.14159));

		vec3 bg_col = panel_color.rgb * mix(0.28, 0.55, halftone) + panel_color.rgb * raya * 0.16;
		float bg_a = (0.34 + 0.10 * halftone) * fade_alpha;

		// Sprite del héroe grande y translúcido centrado dentro de su viñeta diagonal
		float sprite_h = 0.80;
		float sprite_w = sprite_h * hero_aspect / max(0.2, screen_aspect);
		vec2 s_uv = vec2((UV.x - (center_x + slide_offset)) / sprite_w + 0.5, (UV.y - 0.52) / sprite_h + 0.5);
		vec4 out_col = vec4(bg_col, bg_a);
		if (s_uv.x >= 0.0 && s_uv.x <= 1.0 && s_uv.y >= 0.0 && s_uv.y <= 1.0) {
			vec4 tex_col = texture(hero_tex, s_uv);
			if (tex_col.a > 0.05) {
				vec3 ink_col = mix(tex_col.rgb, tex_col.rgb * 1.15 + panel_color.rgb * 0.22, 0.32);
				float lum = dot(ink_col, vec3(0.299, 0.587, 0.114));
				if (lum < 0.18) {
					ink_col *= 0.65;
				}
				float h_a = tex_col.a * 0.78 * fade_alpha;
				out_col.rgb = mix(out_col.rgb, ink_col, clamp(h_a * 1.15, 0.0, 0.92));
				out_col.a = max(out_col.a, h_a);
			}
		}

		// Borde interno blanco/negro estilo viñeta de cómic en las divisiones diagonales
		float dist_l = UV.x - x_l;
		float dist_r = x_r - UV.x;
		float dist_borde = min(dist_l, dist_r);
		if (dist_borde < 0.008 && x_l > 0.001 && x_r < 0.999) {
			out_col.rgb = mix(vec3(0.05, 0.05, 0.08), vec3(1.0), smoothstep(0.003, 0.006, dist_borde));
			out_col.a = max(out_col.a, 0.85 * fade_alpha);
		}
		COLOR = out_col;
	}
}
"""

var _shader_comic_cache: Shader = null


# Qué hace: Ejecuta la secuencia visual y el daño de Frenesí celular en Modo Historia.
# Para qué sirve: Ofrecer la habilidad conjunta sin bloquear ni romper estados previos de pausa o victoria.
# Cómo funciona: Construye una CanvasLayer dedicada con nodos en español, corre un Tween en PROCESS_MODE_ALWAYS
#                y aplica el daño al finalizar antes de devolver el control normal al árbol.
func ejecutar_frenesi(participantes: Array[int], centro_camara: Vector2, al_terminar: Callable, dano_personalizado: float = -1.0) -> void:
	if not is_inside_tree() or participantes.is_empty():
		if al_terminar.is_valid():
			al_terminar.call()
		return

	# Si el árbol ya estaba pausado (diálogo, tarjetas o menú pausa), abortamos por seguridad
	if get_tree().paused:
		if al_terminar.is_valid():
			al_terminar.call()
		return

	_reproducir_sfx_activacion()

	var orden_comic: Array[int] = []
	var orden_visual: Array[int] = [1, 0, 2]
	for candidato: int in orden_visual:
		if candidato in participantes:
			orden_comic.append(candidato)

	if orden_comic.is_empty():
		if al_terminar.is_valid():
			al_terminar.call()
		return

	get_tree().paused = true

	var capa := CanvasLayer.new()
	capa.name = "CapaCinematicaFrenesi"
	capa.layer = 105
	capa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(capa)

	var tam_vp: Vector2 = get_viewport().get_visible_rect().size
	if tam_vp.x <= 1.0 or tam_vp.y <= 1.0:
		tam_vp = Vector2(1152.0, 648.0)

	if _shader_comic_cache == null:
		_shader_comic_cache = Shader.new()
		_shader_comic_cache.code = SHADER_PANEL_COMIC_STR

	var texturas_heroe := {
		0: TEX_COMIC_LYRA,
		1: TEX_COMIC_PHAGOS,
		2: TEX_COMIC_AURA
	}
	var colores_heroe := {
		0: Color(0.85, 0.25, 1.0, 1.0),
		1: Color(0.18, 0.72, 1.0, 1.0),
		2: Color(0.20, 0.95, 0.52, 1.0)
	}

	var bandas: Array = []
	var n_panels: int = orden_comic.size()
	if n_panels == 1:
		bandas = [[0.0, 0.0, 1.0, 1.0]]
	elif n_panels == 2:
		bandas = [
			[0.0, 0.0, 0.55, 0.45],
			[0.55, 0.45, 1.0, 1.0]
		]
	else:
		bandas = [
			[0.0, 0.0, 0.37, 0.29],
			[0.37, 0.29, 0.71, 0.63],
			[0.71, 0.63, 1.0, 1.0]
		]

	var materiales_comic: Array[ShaderMaterial] = []
	var divisores_comic: Array = []
	for k in range(n_panels):
		var id_h: int = orden_comic[k]
		var b: Array = bandas[k]
		var rect_p := ColorRect.new()
		rect_p.name = "PanelVinetaComic_%d" % k
		rect_p.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect_p.color = Color.WHITE

		var mat := ShaderMaterial.new()
		mat.shader = _shader_comic_cache
		var tex: Texture2D = texturas_heroe[id_h]
		var asp: float = 1.0
		if tex != null and tex.get_height() > 0:
			asp = float(tex.get_width()) / float(tex.get_height())
		mat.set_shader_parameter("hero_tex", tex)
		mat.set_shader_parameter("hero_aspect", asp)
		mat.set_shader_parameter("screen_aspect", tam_vp.x / maxf(1.0, tam_vp.y))
		mat.set_shader_parameter("left_top", float(b[0]))
		mat.set_shader_parameter("left_bot", float(b[1]))
		mat.set_shader_parameter("right_top", float(b[2]))
		mat.set_shader_parameter("right_bot", float(b[3]))
		mat.set_shader_parameter("center_x", (float(b[0]) + float(b[1]) + float(b[2]) + float(b[3])) * 0.25)
		mat.set_shader_parameter("panel_color", colores_heroe[id_h])
		mat.set_shader_parameter("fade_alpha", 0.0)
		mat.set_shader_parameter("slide_offset", 0.0)
		rect_p.material = mat
		capa.add_child(rect_p)
		materiales_comic.append(mat)
		if k > 0:
			divisores_comic.append({"top": float(b[0]), "bot": float(b[1])})

	var lienzo := Control.new()
	lienzo.name = "LienzoCortesFrenesi"
	lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(lienzo)

	# 2 cortes diagonales neón por cada héroe participante (solo visual, mismo daño)
	var specs_cortes := {
		0: [
			{"ini": Vector2(tam_vp.x * 0.10, tam_vp.y * 0.16), "fin": Vector2(tam_vp.x * 0.90, tam_vp.y * 0.78), "col": Color(0.95, 0.25, 1.45)},
			{"ini": Vector2(tam_vp.x * 0.16, tam_vp.y * 0.84), "fin": Vector2(tam_vp.x * 0.86, tam_vp.y * 0.20), "col": Color(0.95, 0.25, 1.45)}
		],
		1: [
			{"ini": Vector2(tam_vp.x * 0.88, tam_vp.y * 0.14), "fin": Vector2(tam_vp.x * 0.12, tam_vp.y * 0.78), "col": Color(0.18, 0.85, 1.65)},
			{"ini": Vector2(tam_vp.x * 0.08, tam_vp.y * 0.30), "fin": Vector2(tam_vp.x * 0.92, tam_vp.y * 0.56), "col": Color(0.18, 0.85, 1.65)}
		],
		2: [
			{"ini": Vector2(tam_vp.x * 0.06, tam_vp.y * 0.56), "fin": Vector2(tam_vp.x * 0.94, tam_vp.y * 0.38), "col": Color(0.22, 1.55, 0.65)},
			{"ini": Vector2(tam_vp.x * 0.82, tam_vp.y * 0.86), "fin": Vector2(tam_vp.x * 0.20, tam_vp.y * 0.12), "col": Color(0.22, 1.55, 0.65)}
		]
	}
	var cortes_activos: Array[Dictionary] = []
	for idx_c in range(orden_comic.size()):
		var id_heroe: int = orden_comic[idx_c]
		var par_cortes: Array = specs_cortes[id_heroe]
		for sub_i in range(par_cortes.size()):
			var sp: Dictionary = (par_cortes[sub_i] as Dictionary).duplicate()
			sp["t0"] = 0.50 + float(idx_c) * 0.08 + float(sub_i) * 0.05
			sp["sonado"] = false
			cortes_activos.append(sp)

	var duracion: float = 1.75
	var estado := {"t": 0.0}
	lienzo.draw.connect(func():
		var tam: Vector2 = lienzo.get_viewport_rect().size
		var p: float = clampf(float(estado["t"]) / duracion, 0.0, 1.0)

		var alfa_fondo: float = 0.42
		if p < 0.10:
			alfa_fondo *= (p / 0.10)
		elif p > 0.82:
			alfa_fondo *= (1.0 - (p - 0.82) / 0.18)
		elif p >= 0.48:
			alfa_fondo = 0.64
		lienzo.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.02, 0.01, 0.05, alfa_fondo))

		if p < 0.50:
			var a_com: float = 1.0
			if p < 0.10:
				a_com = p / 0.10
			elif p > 0.40:
				a_com = 1.0 - (p - 0.40) / 0.10
			for div in divisores_comic:
				var p1 := Vector2(tam.x * float(div["top"]), 0.0)
				var p2 := Vector2(tam.x * float(div["bot"]), tam.y)
				lienzo.draw_line(p1, p2, Color(1.0, 1.0, 1.0, 0.92 * a_com), 11.0, true)
				lienzo.draw_line(p1, p2, Color(0.05, 0.05, 0.08, 0.96 * a_com), 5.0, true)
			lienzo.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.05, 0.05, 0.08, 0.85 * a_com), false, 8.0)
			if participantes.size() == 3:
				var col_oro := Color(1.0, 0.88, 0.25, 0.65 * a_com)
				lienzo.draw_rect(Rect2(Vector2(6, 6), tam - Vector2(12, 12)), col_oro, false, 4.0)
				for r_i in range(6):
					var y_r: float = tam.y * (0.12 + float(r_i) * 0.15)
					lienzo.draw_line(Vector2(0, y_r), Vector2(tam.x, y_r - 45.0), Color(1.0, 0.92, 0.45, 0.22 * a_com), 3.0, true)
		elif participantes.size() == 3 and p < 0.95:
			var p_ep: float = clampf((p - 0.50) / 0.45, 0.0, 1.0)
			var r_ep: float = lerpf(40.0, maxf(tam.x, tam.y) * 0.72, p_ep)
			var a_ep: float = (1.0 - p_ep) * 0.78
			lienzo.draw_arc(tam * 0.5, r_ep, 0.0, TAU, 64, Color(1.0, 0.88, 0.28, a_ep), 10.0, true)
			lienzo.draw_arc(tam * 0.5, r_ep * 0.68, 0.0, TAU, 48, Color(0.45, 0.95, 1.0, a_ep * 0.85), 6.0, true)

		for c in cortes_activos:
			var t0: float = float(c["t0"])
			if p >= t0:
				if not bool(c.get("sonado", false)):
					c["sonado"] = true
					if SFX_CORTES_FRENESI != null and lienzo.is_inside_tree():
						var asp_c := AudioStreamPlayer.new()
						asp_c.process_mode = Node.PROCESS_MODE_ALWAYS
						asp_c.stream = SFX_CORTES_FRENESI
						var gest_c := lienzo.get_node_or_null("/root/GestorGlobal")
						var v_c: float = float(gest_c.get("volumen_sfx")) if (gest_c != null and "volumen_sfx" in gest_c) else 1.0
						asp_c.volume_db = -80.0 if v_c <= 0.01 else linear_to_db(v_c) - 2.0
						asp_c.pitch_scale = randf_range(0.96, 1.06)
						lienzo.add_child(asp_c)
						asp_c.finished.connect(asp_c.queue_free)
						asp_c.play()
				var prog: float = clampf((p - t0) / 0.14, 0.0, 1.0)
				var fade: float = clampf(1.0 - maxf(0.0, (p - (t0 + 0.18)) / 0.24), 0.0, 1.0)
				var p_ini: Vector2 = c["ini"]
				var p_fin: Vector2 = p_ini.lerp(c["fin"], prog)
				var mid: Vector2 = p_ini.lerp(p_fin, 0.5)
				var perp: Vector2 = (p_fin - p_ini).orthogonal().normalized()
				var grosor_centro: float = 42.0 * fade
				if grosor_centro > 1.0:
					var col_neon: Color = c["col"]
					col_neon.a = 0.85 * fade
					var poly_ext := PackedVector2Array([
						p_ini,
						mid + perp * grosor_centro,
						p_fin,
						mid - perp * grosor_centro
					])
					lienzo.draw_colored_polygon(poly_ext, col_neon)
					var poly_nuc := PackedVector2Array([
						p_ini,
						mid + perp * (grosor_centro * 0.42),
						p_fin,
						mid - perp * (grosor_centro * 0.42)
					])
					lienzo.draw_colored_polygon(poly_nuc, Color(1.0, 1.0, 1.0, 0.96 * fade))
	)

	var tw := capa.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(func(val: float):
		estado["t"] = val
		var p: float = clampf(val / duracion, 0.0, 1.0)
		var a_com: float = 0.0
		if p < 0.50:
			a_com = 1.0
			if p < 0.10:
				a_com = p / 0.10
			elif p > 0.40:
				a_com = 1.0 - (p - 0.40) / 0.10
		for idx_m in range(materiales_comic.size()):
			var mat := materiales_comic[idx_m]
			mat.set_shader_parameter("fade_alpha", a_com)
			var dir_slide: float = -1.0 if idx_m % 2 == 0 else 1.0
			var desl: float = lerpf(0.05 * dir_slide, -0.015 * dir_slide, clampf(p / 0.48, 0.0, 1.0))
			mat.set_shader_parameter("slide_offset", desl)
		if is_instance_valid(lienzo):
			lienzo.queue_redraw()
	, 0.0, duracion, duracion)
	tw.tween_callback(func():
		if is_inside_tree():
			# Reactivamos antes de aplicar el daño para que señales de muerte o victoria actúen en estado normal
			get_tree().paused = false
			var dano_total: float = dano_personalizado if dano_personalizado >= 0.0 else (135.0 * float(participantes.size()))
			if participantes.size() == 3:
				dano_total *= 1.35
			var jefes_nihil_golpeados: Array = []
			var _arbol_grp_349_1 := get_tree()
			var _nodos_grp_349_1: Array[Node] = []
			if _arbol_grp_349_1 != null:
				_nodos_grp_349_1 = _arbol_grp_349_1.get_nodes_in_group("enemigos")
			for nodo in _nodos_grp_349_1:
				if is_instance_valid(nodo) and nodo is Node2D and not nodo.is_queued_for_deletion():
					if "vida_actual" in nodo and float(nodo.get("vida_actual")) <= 0.0:
						continue
					var n2d := nodo as Node2D
					if not n2d.is_visible_in_tree() or not nodo.has_method("recibir_dano"):
						continue
					if "jefe_padre" in nodo and nodo.get("jefe_padre") != null:
						var jp = nodo.get("jefe_padre")
						if jp in jefes_nihil_golpeados:
							continue
						if n2d.global_position.distance_to(centro_camara) <= 980.0:
							jefes_nihil_golpeados.append(jp)
							nodo.recibir_dano(dano_total, null)
					elif n2d.global_position.distance_to(centro_camara) <= 920.0:
						nodo.recibir_dano(dano_total, null)
		if is_instance_valid(capa):
			capa.queue_free()
		if al_terminar.is_valid():
			al_terminar.call()
	)


# Qué hace: Reproduce el efecto de Frenesí celular al comenzar la habilidad.
# Para qué sirve: Da confirmación sonora de activación mientras la cinemática pausa el combate.
# Cómo funciona: Crea un reproductor temporal en el bus SFX y lo mantiene activo durante la pausa.
func _reproducir_sfx_activacion() -> void:
	var reproductor := AudioStreamPlayer.new()
	reproductor.name = "ReproductorFrenesiCelular"
	reproductor.stream = SFX_ACTIVACION_FRENESI
	reproductor.bus = "SFX"
	# Qué hace: Refuerza 8 dB la salida, dejando cerca de 3 dB de margen respecto al pico medido del WAV.
	# Para qué sirve: Eleva bastante el efecto sin recortar los picos de la grabación.
	# Cómo funciona: AudioStreamPlayer aplica la ganancia antes del bus SFX, que conserva el volumen global.
	reproductor.volume_db = 8.0
	reproductor.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(reproductor)
	reproductor.finished.connect(reproductor.queue_free)
	reproductor.play()
