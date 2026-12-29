extends Node2D
class_name NubeGasVirulencia

var radio: float = 105.0
var duracion: float = 4.5
var dano_veneno: float = 15.0
var factor_ralentizacion: float = 0.60

var _tiempo_restante: float = 4.5
var _temporizador_tick: float = 0.0
var _desvaneciendo: bool = false
var _particulas: CPUParticles2D = null
var _sprites_nube: Array[Sprite2D] = []
var _fase: float = 0.0

static var _textura_gas_cache: Texture2D = null

static func _obtener_textura_gas() -> Texture2D:
	if _textura_gas_cache != null:
		return _textura_gas_cache
	var tam: int = 64
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	var centro := Vector2(tam * 0.5, tam * 0.5)
	var max_r: float = tam * 0.5
	for y in range(tam):
		for x in range(tam):
			var d: float = centro.distance_to(Vector2(x + 0.5, y + 0.5)) / max_r
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			# Caída suave tipo nube de gas
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_textura_gas_cache = ImageTexture.create_from_image(img)
	return _textura_gas_cache

func configurar(p_radio: float, p_duracion: float, p_dano_veneno: float, p_factor_ralentizacion: float = 0.60) -> void:
	radio = p_radio
	duracion = p_duracion
	_tiempo_restante = p_duracion
	dano_veneno = p_dano_veneno
	factor_ralentizacion = clampf(p_factor_ralentizacion, 0.25, 0.95)

func _ready() -> void:
	z_index = 14
	var tex := _obtener_textura_gas()
	var escala_base: float = (radio * 2.0) / 64.0

	# Base difusa de la nube tóxica
	var base := Sprite2D.new()
	base.texture = tex
	base.scale = Vector2(escala_base * 1.05, escala_base * 0.85)
	base.modulate = Color(0.22, 0.88, 0.22, 0.0)
	add_child(base)
	_sprites_nube.append(base)

	# Varios cúmulos de gas que flotan suavemente dentro del área
	var offsets := [
		Vector2(-0.32, -0.14),
		Vector2(0.30, -0.10),
		Vector2(-0.18, 0.22),
		Vector2(0.24, 0.18),
		Vector2(0.0, -0.25),
	]
	for i in range(offsets.size()):
		var puff := Sprite2D.new()
		puff.texture = tex
		puff.position = offsets[i] * radio
		var esc := escala_base * (0.48 + float(i % 3) * 0.10)
		puff.scale = Vector2(esc, esc * 0.82)
		puff.modulate = Color(0.35, 1.0, 0.30, 0.0)
		add_child(puff)
		_sprites_nube.append(puff)

	# Partículas de gas verde ascendentes
	_particulas = CPUParticles2D.new()
	_particulas.texture = tex
	_particulas.amount = 26
	_particulas.lifetime = 1.6
	_particulas.preprocess = 0.25
	_particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_particulas.emission_sphere_radius = radio * 0.72
	_particulas.direction = Vector2(0.0, -1.0)
	_particulas.spread = 35.0
	_particulas.gravity = Vector2(0.0, -12.0)
	_particulas.initial_velocity_min = 6.0
	_particulas.initial_velocity_max = 18.0
	_particulas.scale_amount_min = 0.45
	_particulas.scale_amount_max = 0.95
	var grad := Gradient.new()
	grad.set_color(0, Color(0.30, 0.95, 0.25, 0.0))
	grad.add_point(0.25, Color(0.32, 0.98, 0.28, 0.32))
	grad.add_point(0.75, Color(0.18, 0.80, 0.20, 0.22))
	grad.set_color(grad.get_point_count() - 1, Color(0.12, 0.55, 0.15, 0.0))
	_particulas.color_ramp = grad
	_particulas.emitting = true
	add_child(_particulas)

	# Aparición suave de la nube
	var tw_in := create_tween().set_parallel(true)
	for i in range(_sprites_nube.size()):
		var alpha_obj: float = 0.26 if i == 0 else 0.18
		tw_in.tween_property(_sprites_nube[i], "modulate:a", alpha_obj, 0.28)

	# Primer pulso inmediato al aparecer
	_aplicar_efecto_en_area()

func _process(delta: float) -> void:
	_fase += delta
	for i in range(1, _sprites_nube.size()):
		var s := _sprites_nube[i]
		if is_instance_valid(s):
			s.position += Vector2(cos(_fase * 1.1 + float(i) * 1.7), sin(_fase * 0.9 + float(i) * 2.1)) * (6.0 * delta)

	if _desvaneciendo:
		return

	_tiempo_restante -= delta
	_temporizador_tick -= delta
	if _temporizador_tick <= 0.0:
		_temporizador_tick = 0.25
		_aplicar_efecto_en_area()

	if _tiempo_restante <= 0.0:
		_iniciar_desvanecimiento()

func _aplicar_efecto_en_area() -> void:
	if not is_inside_tree():
		return
	var _arbol_grp_128_1 := get_tree()
	var _nodos_grp_128_1: Array[Node] = []
	if _arbol_grp_128_1 != null:
		_nodos_grp_128_1 = _arbol_grp_128_1.get_nodes_in_group("enemigos")
	for e in _nodos_grp_128_1:
		if e is Node2D and is_instance_valid(e) and not e.is_queued_for_deletion():
			if global_position.distance_to((e as Node2D).global_position) <= radio:
				if e.has_method("aplicar_veneno"):
					var debe_envenenar: bool = true
					if "esta_envenenado" in e and bool(e.esta_envenenado):
						if "temporizador_veneno" in e and float(e.temporizador_veneno) > 1.2:
							debe_envenenar = false
					if debe_envenenar:
						e.aplicar_veneno(dano_veneno, 3.5)
				if e.has_method("aplicar_ralentizacion"):
					e.aplicar_ralentizacion(factor_ralentizacion, 0.45)

func _iniciar_desvanecimiento() -> void:
	_desvaneciendo = true
	if _particulas != null and is_instance_valid(_particulas):
		_particulas.emitting = false
	var tw_out := create_tween().set_parallel(true)
	for s in _sprites_nube:
		if is_instance_valid(s):
			tw_out.tween_property(s, "modulate:a", 0.0, 0.65)
	tw_out.chain().tween_callback(queue_free)
