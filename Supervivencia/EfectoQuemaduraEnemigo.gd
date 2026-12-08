extends Node

## Copia de EfectoQuemadura.gd adaptada para quemar enemigos en Supervivencia
## sin modificar el Modo Historia. Incluye llamas visuales y sonido continuo.

var tiempo_acumulado: float = 0.0
var tiempo_animacion: float = 0.0
var objetivo_padre: Node2D = null
var contenedor_llamas: Node2D = null
var particulas_llamas: CPUParticles2D = null
var lenguas_fuego: Array[Dictionary] = []
var reproductor_sonido: AudioStreamPlayer = null
var _finalizado: bool = false

func _ready() -> void:
	objetivo_padre = get_parent() as Node2D
	if objetivo_padre == null:
		queue_free()
		return
	_crear_animacion_llamas()
	_iniciar_sonido_quemadura()

func _iniciar_sonido_quemadura() -> void:
	var ruta_sfx := "res://audio/Quemadura Nexo igneo.ogg"
	if ResourceLoader.exists(ruta_sfx):
		reproductor_sonido = AudioStreamPlayer.new()
		reproductor_sonido.stream = load(ruta_sfx)
		reproductor_sonido.volume_db = -8.0
		add_child(reproductor_sonido)
		reproductor_sonido.finished.connect(func():
			if not _finalizado and is_instance_valid(reproductor_sonido):
				reproductor_sonido.play()
		)
		reproductor_sonido.play()

func _crear_animacion_llamas() -> void:
	contenedor_llamas = Node2D.new()
	contenedor_llamas.name = "ContenedorLlamasQuemaduraEnemigo"
	contenedor_llamas.z_index = 6
	objetivo_padre.add_child(contenedor_llamas)

	particulas_llamas = CPUParticles2D.new()
	particulas_llamas.position = Vector2(0.0, -14.0)
	particulas_llamas.amount = 22
	particulas_llamas.lifetime = 0.6
	particulas_llamas.local_coords = true
	particulas_llamas.texture = _crear_textura_llama()
	particulas_llamas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particulas_llamas.emission_rect_extents = Vector2(16.0, 10.0)
	particulas_llamas.direction = Vector2(0.0, -1.0)
	particulas_llamas.spread = 22.0
	particulas_llamas.gravity = Vector2(0.0, -70.0)
	particulas_llamas.initial_velocity_min = 25.0
	particulas_llamas.initial_velocity_max = 55.0
	particulas_llamas.scale_amount_min = 0.55
	particulas_llamas.scale_amount_max = 1.15

	var es_pus: bool = bool(get_meta("es_pus", false))
	var gradiente_fuego := Gradient.new()
	gradiente_fuego.offsets = PackedFloat32Array([0.0, 0.25, 0.65, 1.0])
	if es_pus:
		gradiente_fuego.colors = PackedColorArray([
			Color(0.98, 0.95, 0.72, 0.95),
			Color(0.81, 0.77, 0.48, 0.9),
			Color(0.58, 0.54, 0.28, 0.6),
			Color(0.25, 0.23, 0.1, 0.0)
		])
	else:
		gradiente_fuego.colors = PackedColorArray([
			Color(1.0, 0.95, 0.55, 0.95),
			Color(1.0, 0.5, 0.08, 0.9),
			Color(0.85, 0.15, 0.03, 0.6),
			Color(0.25, 0.05, 0.02, 0.0)
		])
	particulas_llamas.color_ramp = gradiente_fuego
	contenedor_llamas.add_child(particulas_llamas)

	var posiciones_x: Array[float] = [-14.0, -5.0, 6.0, 14.0]
	var alturas: Array[float] = [22.0, 30.0, 27.0, 20.0]
	for i in range(posiciones_x.size()):
		var pivote := Node2D.new()
		pivote.position = Vector2(posiciones_x[i], -4.0 - (i % 2) * 5.0)
		contenedor_llamas.add_child(pivote)

		var h: float = alturas[i]
		var flama_exterior := Polygon2D.new()
		flama_exterior.polygon = PackedVector2Array([
			Vector2(-6.5, 0.0), Vector2(-8.0, -h * 0.42), Vector2(0.0, -h), Vector2(8.0, -h * 0.42), Vector2(6.5, 0.0)
		])
		flama_exterior.color = Color(0.81, 0.77, 0.48, 0.86) if es_pus else Color(1.0, 0.38, 0.05, 0.82)
		pivote.add_child(flama_exterior)

		var flama_nucleo := Polygon2D.new()
		flama_nucleo.polygon = PackedVector2Array([
			Vector2(-3.5, 0.0), Vector2(-4.2, -h * 0.35), Vector2(0.0, -h * 0.68), Vector2(4.2, -h * 0.35), Vector2(3.5, 0.0)
		])
		flama_nucleo.color = Color(0.98, 0.95, 0.72, 0.94) if es_pus else Color(1.0, 0.92, 0.42, 0.92)
		pivote.add_child(flama_nucleo)

		lenguas_fuego.append({
			"nodo": pivote,
			"fase": float(i) * 1.65,
			"vel": 11.0 + float(i) * 1.8,
			"base_x": pivote.position.x
		})

func _crear_textura_llama() -> ImageTexture:
	var tam: int = 16
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	var centro := Vector2(7.5, 7.5)
	for y in range(tam):
		for x in range(tam):
			var dist: float = Vector2(x, y).distance_to(centro) / 7.5
			var alfa: float = clampf(1.0 - dist * dist, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alfa))
	return ImageTexture.create_from_image(img)

func _process(delta: float) -> void:
	if objetivo_padre == null or not is_instance_valid(objetivo_padre):
		_finalizar()
		return
	if "vida_actual" in objetivo_padre and objetivo_padre.vida_actual <= 0.0:
		_finalizar()
		return

	tiempo_animacion += delta
	for item in lenguas_fuego:
		var raw_nodo = item.get("nodo")
		if is_instance_valid(raw_nodo):
			var nodo: Node2D = raw_nodo as Node2D
			var t: float = tiempo_animacion * item["vel"] + item["fase"]
			nodo.scale = Vector2(0.88 + 0.18 * cos(t * 1.15), 0.78 + 0.34 * sin(t))
			nodo.position.x = item["base_x"] + sin(t * 0.9) * 2.0

	if "modulate" in objetivo_padre:
		var pulso: float = 0.5 + 0.5 * sin(tiempo_animacion * 12.0)
		objetivo_padre.modulate = Color(1.35 + 0.2 * pulso, 0.65 + 0.15 * pulso, 0.5, 1.0)

	# Silenciar sonido si está muy lejos de la cámara activa
	if reproductor_sonido != null and is_instance_valid(reproductor_sonido):
		var cam := get_viewport().get_camera_2d()
		if cam != null:
			var lejos: bool = objetivo_padre.global_position.distance_to(cam.global_position) > 760.0
			reproductor_sonido.volume_db = -80.0 if lejos else -8.0

	var tiempo_restante: float = float(get_meta("tiempo_restante", 0.0)) - delta
	set_meta("tiempo_restante", tiempo_restante)

	tiempo_acumulado += delta
	if tiempo_acumulado >= 0.5:
		tiempo_acumulado = 0.0
		var dano_tick: float = float(get_meta("dano_seg", 14.0)) * 0.5
		if objetivo_padre.has_method("recibir_dano"):
			objetivo_padre.recibir_dano(dano_tick, null)

	if tiempo_restante <= 0.0:
		_finalizar()

func _exit_tree() -> void:
	if not _finalizado:
		_limpiar_estado()

func _limpiar_estado() -> void:
	_finalizado = true
	if objetivo_padre != null and is_instance_valid(objetivo_padre) and "modulate" in objetivo_padre:
		objetivo_padre.modulate = Color(1, 1, 1, 1)
	if contenedor_llamas != null and is_instance_valid(contenedor_llamas):
		contenedor_llamas.queue_free()

func _finalizar() -> void:
	if _finalizado:
		return
	_limpiar_estado()
	queue_free()
