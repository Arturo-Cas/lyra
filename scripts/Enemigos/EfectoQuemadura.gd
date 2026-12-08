# ==============================================================================
# SCRIPT DE EFECTO: EfectoQuemadura.gd
# ==============================================================================
# Efecto de daño por tiempo (DoT) en el héroe quemado por Nexo Ígneo.
# Incluye animación visual de llamas vivas y sonido continuo de quemadura.
# ==============================================================================
extends Node

var tiempo_acumulado: float = 0.0
var tiempo_animacion: float = 0.0
var heroe_padre: Node2D = null
var contenedor_llamas: Node2D = null
var particulas_llamas: CPUParticles2D = null
var lenguas_fuego: Array[Dictionary] = []
var _finalizado: bool = false

func _ready() -> void:
	heroe_padre = get_parent() as Node2D
	if heroe_padre == null:
		queue_free()
		return

	# Qué hace: Registra al héroe quemado en el gestor global de audio.
	# Para qué sirve: Activar el sonido 'Quemadura Nexo igneo.ogg' mientras dure el efecto sobre el héroe.
	# Cómo funciona: Llama a registrar_heroe_quemado_nexo() si GestorGlobal está disponible.
	if GestorGlobal != null and GestorGlobal.has_method("registrar_heroe_quemado_nexo"):
		GestorGlobal.registrar_heroe_quemado_nexo(heroe_padre)

	# Qué hace: Crea el contenedor visual de llamas en primer plano sobre el héroe afectado.
	# Para qué sirve: Hacer claramente visible que el héroe está ardiendo por la quemadura del Nexo Ígneo.
	# Cómo funciona: Instancia un Node2D con z_index elevado, partículas de fuego con textura suave y lenguas animadas.
	_crear_animacion_llamas()

func _crear_animacion_llamas() -> void:
	contenedor_llamas = Node2D.new()
	contenedor_llamas.name = "ContenedorLlamasQuemadura"
	contenedor_llamas.z_index = 6
	heroe_padre.add_child(contenedor_llamas)

	# 1. Partículas ascendentes de fuego y brasas con textura radial suave
	particulas_llamas = CPUParticles2D.new()
	particulas_llamas.name = "ParticulasLlamas"
	particulas_llamas.position = Vector2(0.0, -14.0)
	particulas_llamas.amount = 26
	particulas_llamas.lifetime = 0.65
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

	var gradiente_fuego := Gradient.new()
	gradiente_fuego.offsets = PackedFloat32Array([0.0, 0.25, 0.65, 1.0])
	gradiente_fuego.colors = PackedColorArray([
		Color(1.0, 0.95, 0.55, 0.95),
		Color(1.0, 0.5, 0.08, 0.9),
		Color(0.85, 0.15, 0.03, 0.6),
		Color(0.25, 0.05, 0.02, 0.0)
	])
	particulas_llamas.color_ramp = gradiente_fuego
	contenedor_llamas.add_child(particulas_llamas)

	# 2. Lenguas de fuego animadas alrededor de la base y torso del héroe
	var posiciones_x: Array[float] = [-14.0, -5.0, 6.0, 14.0]
	var alturas: Array[float] = [22.0, 30.0, 27.0, 20.0]
	for i in range(posiciones_x.size()):
		var pivote := Node2D.new()
		pivote.name = "LenguaFuego_%d" % i
		pivote.position = Vector2(posiciones_x[i], -4.0 - (i % 2) * 5.0)
		contenedor_llamas.add_child(pivote)

		var h: float = alturas[i]
		var flama_exterior := Polygon2D.new()
		flama_exterior.name = "FlamaExterior"
		flama_exterior.polygon = PackedVector2Array([
			Vector2(-6.5, 0.0),
			Vector2(-8.0, -h * 0.42),
			Vector2(0.0, -h),
			Vector2(8.0, -h * 0.42),
			Vector2(6.5, 0.0)
		])
		flama_exterior.color = Color(1.0, 0.38, 0.05, 0.82)
		pivote.add_child(flama_exterior)

		var flama_nucleo := Polygon2D.new()
		flama_nucleo.name = "FlamaNucleo"
		flama_nucleo.polygon = PackedVector2Array([
			Vector2(-3.5, 0.0),
			Vector2(-4.2, -h * 0.35),
			Vector2(0.0, -h * 0.68),
			Vector2(4.2, -h * 0.35),
			Vector2(3.5, 0.0)
		])
		flama_nucleo.color = Color(1.0, 0.92, 0.42, 0.92)
		pivote.add_child(flama_nucleo)

		lenguas_fuego.append({
			"nodo": pivote,
			"fase": float(i) * 1.65,
			"vel": 11.0 + float(i) * 1.8,
			"base_x": pivote.position.x
		})

func _crear_textura_llama() -> ImageTexture:
	# Qué hace: Genera en memoria una textura circular suave de 16x16 para las partículas de fuego.
	# Para qué sirve: Evitar cuadros duros por defecto en CPUParticles2D y lograr llamas luminosas.
	# Cómo funciona: Calcula la distancia radial normalizada de cada píxel al centro y aplica caída cuadrática en alfa.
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
	if heroe_padre == null or not is_instance_valid(heroe_padre):
		_finalizar()
		return

	if "vida_actual" in heroe_padre and heroe_padre.vida_actual <= 0.0:
		_finalizar()
		return

	tiempo_animacion += delta

	# Qué hace: Anima el parpadeo y ondulación de las lenguas de fuego y el tinte ígneo del héroe.
	# Para qué sirve: Mantener una animación orgánica y llamativa mientras dura la quemadura.
	# Cómo funciona: Usa funciones senoidales desfasadas por lengua para variar escala y balanceo lateral.
	for item in lenguas_fuego:
		var raw_nodo = item.get("nodo")
		if is_instance_valid(raw_nodo):
			var nodo: Node2D = raw_nodo as Node2D
			var t: float = tiempo_animacion * item["vel"] + item["fase"]
			nodo.scale = Vector2(0.88 + 0.18 * cos(t * 1.15), 0.78 + 0.34 * sin(t))
			nodo.position.x = item["base_x"] + sin(t * 0.9) * 2.0

	if "modulate" in heroe_padre:
		var pulso: float = 0.5 + 0.5 * sin(tiempo_animacion * 12.0)
		heroe_padre.modulate = Color(1.35 + 0.2 * pulso, 0.65 + 0.15 * pulso, 0.5, 1.0)

	var tiempo_restante: float = get_meta("tiempo_restante", 0.0) - delta
	set_meta("tiempo_restante", tiempo_restante)

	tiempo_acumulado += delta
	if tiempo_acumulado >= 0.5: # Daño cada medio segundo
		tiempo_acumulado = 0.0
		var dano_tick: float = get_meta("dano_seg", 6.0) * 0.5
		if heroe_padre.has_method("recibir_dano"):
			heroe_padre.recibir_dano(dano_tick, null)

	if tiempo_restante <= 0.0:
		_finalizar()

func _exit_tree() -> void:
	if not _finalizado:
		_limpiar_estado()

func _limpiar_estado() -> void:
	_finalizado = true
	if GestorGlobal != null and GestorGlobal.has_method("desregistrar_heroe_quemado_nexo"):
		GestorGlobal.desregistrar_heroe_quemado_nexo(heroe_padre)
	if heroe_padre != null and is_instance_valid(heroe_padre):
		if "modulate" in heroe_padre:
			heroe_padre.modulate = Color(1, 1, 1, 1)
	if contenedor_llamas != null and is_instance_valid(contenedor_llamas):
		contenedor_llamas.queue_free()

func _finalizar() -> void:
	if _finalizado:
		return
	_limpiar_estado()
	queue_free()
