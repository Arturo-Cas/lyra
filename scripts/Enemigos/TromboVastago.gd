# ==============================================================================
# SCRIPT DEL ENEMIGO ESPECIAL: TromboVastago.gd
# ==============================================================================
# Enemigo "Trombo Vástago":
# Comportamiento:
# 1. Tiene un gran alcance de detección y ataque: camina muy poco, ya que en cuanto
#    divisa a los héroes dentro de su amplio rango (340 px), se detiene de inmediato a cargar.
# 2. Carga un ataque: Inmóvil, comienza a vibrar y solo su ojo emite un resplandor translúcido
#    que pulsa (se intensifica y se atenúa) con el tono anaranjado/dorado natural de su iris.
# 3. Ataque de gran alcance, ultra veloz y con margen de sobrepaso (overshoot):
#    - Se proyecta a velocidad extrema (680 px/s) hacia la dirección del héroe,
#      pero NO se detiene en su posición exacta, sino que pasa de largo una distancia media adicional
#      (margen de sobrepaso de ~180 px) para no quedar a rango fácil y para permitir al jugador
#      estrategias de esquive colocándose frente a paredes para que el enemigo choque contra ellas.
#    - Daño muy alto (48.0 base, devastador contra los héroes celulares).
#
# Pasiva: "Inercia Hemática"
# Al chocar contra un héroe o contra las paredes/obstáculos, fragmenta su masa al chocar
# y se divide generando copias más pequeñas:
# - Original (Generación 0): 100% vida máxima base (140 HP), escala completa (1.0).
#   Al chocar: Se divide en 2 enemigos (Generación 1).
# - Generación 1 (Copias 1 y 2): Tamaño un poco más pequeño (escala 0.80), vida máxima = 75% del original (25% menos = 105 HP).
#   Al chocar: Cada uno se vuelve a dividir en 2 (Generación 2, total 4 copias).
# - Generación 2 (Copias 3 y 4 de cada rama): Tamaño más pequeño aún (escala 0.62), vida máxima = 50% del original (70 HP).
#   Al chocar: Como ya no se pueden dividir, si chocan contra el héroe o una pared, ¡mueren instantáneamente!
# ==============================================================================
extends "res://scripts/Enemigo.gd"

# --- ESTADOS DE LA MÁQUINA DE ESTADOS DEL TROMBO VÁSTAGO ---
enum EstadoTrombo {
	ACECHO,      # Navega brevemente hacia los héroes hasta detectar a rango de carga
	PREPARANDO,  # Inmóvil, vibrando y pulsando el brillo translúcido de su ojo
	EMBISTIENDO, # Se desplaza a velocidad extrema en línea recta fija pasando de largo
	FATIGA       # Breve pausa tras culminar una embestida que no impactó de lleno
}

# --- CONFIGURACIÓN DE EMBESTIDA Y COMPORTAMIENTO ---
@export_group("Comportamiento Trombo Vástago")
## Gran distancia a la cual el Trombo se detiene para empezar a cargar (camina poco).
@export var distancia_preparacion_carga: float = 340.0

## Tiempo que dura la preparación (vibración y resplandor pulsante del ojo antes del lanzamiento).
@export var tiempo_carga_ataque: float = 0.75

## Velocidad extrema en px/s a la que se lanza en línea recta (muy veloz, difícil de esquivar).
@export var velocidad_embestida: float = 680.0

## Margen de sobrepaso adicional (pasa de largo de la posición del héroe para chocar con paredes o alejarse).
@export var margen_sobrepaso: float = 180.0

## Tiempo máximo de embestida para evitar que quede atascado eternamente si no colisiona.
@export var duracion_maxima_embestida: float = 1.4

## Tiempo de recuperación/fatiga al terminar una embestida si no chocó.
@export var tiempo_fatiga: float = 0.55

# --- PASIVA: INERCIA HEMÁTICA (DIVISIONES) ---
@export_group("Inercia Hemática")
## Nivel de división actual (0 = original, 1 = primera división [2 copias], 2 = segunda y última división [4 copias]).
@export var nivel_division: int = 0

## Vida máxima original de referencia (generación 0).
@export var vida_maxima_original: float = 140.0

## Referencia a la escena para instanciar las subdivisiones.
@export var escena_trombo_propia: PackedScene = null

# --- VARIABLES INTERNAS DE ESTADO ---
var estado_actual: EstadoTrombo = EstadoTrombo.ACECHO
var temporizador_estado: float = 0.0

# Posición objetivo fija hacia donde se dirige la embestida (con sobrepaso)
var posicion_objetivo_embestida: Vector2 = Vector2.ZERO
var direccion_embestida: Vector2 = Vector2.ZERO

# Control de vibración y shader durante la preparación
var posicion_base_sprite: Vector2 = Vector2(0.0, -16.0)
var tween_preparacion: Tween = null
var tween_brillo_ojo: Tween = null
var ya_se_ha_dividido: bool = false

# Area2D frontal o propia para detectar colisión directa con héroes en embestida
var area_impacto_embestida: Area2D = null

# Flag de cooldown inicial para no re-dividir en el mismísimo fotograma de spawn
var inmune_a_division_temporal: float = 0.2


func _init() -> void:
	id_enemigo = "trombo_vastago"
	nombre_enemigo = "Trombo Vástago"
	poder_ataque = 24.0


func _ready() -> void:
	id_enemigo = "trombo_vastago"
	nombre_enemigo = "Trombo Vástago"
	poder_ataque = 24.0

	# Configurar estadísticas según el nivel de división (Inercia Hemática)
	_aplicar_estadisticas_por_division()

	super._ready()

	# Configurar el shader específico del Trombo Vástago (brillo selectivo del ojo y hit flash)
	_configurar_shader_trombo()

	# Guardar posición original del sprite para la vibración
	if sprite_enemigo != null:
		posicion_base_sprite = sprite_enemigo.position

	# Crear dinámicamente un Area2D para detección de impacto cuerpo a cuerpo contra Héroes (Capa 2)
	_configurar_area_impacto_embestida()


## Inicializa el ShaderMaterial para el Trombo Vástago con soporte de brillo pulsante en el ojo
func _configurar_shader_trombo() -> void:
	var sprite_nodo = sprite_enemigo if sprite_enemigo != null else get_node_or_null("SpriteEnemigo") as Sprite2D
	if sprite_nodo == null:
		return
	var ruta_shader: String = "res://shaders/trombo_vastago.gdshader"
	if ResourceLoader.exists(ruta_shader):
		material_hit_flash = ShaderMaterial.new()
		material_hit_flash.shader = load(ruta_shader)
		material_hit_flash.set_shader_parameter("destello_activo", false)
		material_hit_flash.set_shader_parameter("color_destello", Vector4(1.0, 1.0, 1.0, 1.0))
		material_hit_flash.set_shader_parameter("brillo_ojo_activo", false)
		material_hit_flash.set_shader_parameter("intensidad_brillo_ojo", 0.0)
		material_hit_flash.set_shader_parameter("color_brillo_ojo", Color(1.0, 0.78, 0.42, 1.0))
		sprite_nodo.material = material_hit_flash


## Configura tamaño físico, escala de sprite y vida máxima según su generación (Inercia Hemática)
func _aplicar_estadisticas_por_division() -> void:
	match nivel_division:
		0:
			# Original: Daño calibrado (24.0) para no desbalancear
			vida_maxima = vida_maxima_original
			vida_actual = vida_maxima
			poder_ataque = 24.0
			experiencia_al_morir = 0 # No da XP individual al dividirse; la da en Gen 2 final
		1:
			# Primera división: 25% menos de vida máxima que la original (75% de vida)
			vida_maxima = vida_maxima_original * 0.75
			vida_actual = vida_maxima
			poder_ataque = 18.0
			experiencia_al_morir = 0 # Las copias intermedias no dan XP individual
		2:
			# Segunda división: 50% de la vida máxima original (Mueren definitivamente)
			# Como se generan 4 copias finales de Gen 2, cada una da 3 XP para un total de 12 XP por todo el Trombo
			vida_maxima = vida_maxima_original * 0.50
			vida_actual = vida_maxima
			poder_ataque = 14.0
			experiencia_al_morir = 3

	_ajustar_escala_visual_y_fisica()


## Ajusta la escala del sprite y colisión según el nivel de división
func _ajustar_escala_visual_y_fisica() -> void:
	var factor_escala: float = 1.0
	match nivel_division:
		0:
			factor_escala = 1.0
		1:
			factor_escala = 0.80
		2:
			factor_escala = 0.62

	scale = Vector2(factor_escala, factor_escala)


## Crea y conecta el área de detección de impacto contra héroes durante la embestida
func _configurar_area_impacto_embestida() -> void:
	area_impacto_embestida = Area2D.new()
	area_impacto_embestida.name = "AreaImpactoEmbestida"
	# Detectar Capa 2: Héroes
	area_impacto_embestida.collision_layer = 0
	area_impacto_embestida.collision_mask = 2
	area_impacto_embestida.monitoring = true

	var shape_col = CollisionShape2D.new()
	var circulo = CircleShape2D.new()
	circulo.radius = 18.0
	shape_col.shape = circulo
	shape_col.position = Vector2(0.0, -16.0)

	area_impacto_embestida.add_child(shape_col)
	add_child(area_impacto_embestida)

	area_impacto_embestida.body_entered.connect(_al_impactar_cuerpo_area)


## Sobrescritura del bucle físico
func _physics_process(delta: float) -> void:
	var factor_t: float = _obtener_factor_tiempo_crono()
	var dt_t: float = delta * factor_t
	if tween_brillo_ojo and tween_brillo_ojo.is_valid():
		tween_brillo_ojo.set_speed_scale(factor_t)
	if tween_preparacion and tween_preparacion.is_valid():
		tween_preparacion.set_speed_scale(factor_t)

	if inmune_a_division_temporal > 0.0:
		inmune_a_division_temporal -= dt_t

	# Si está aturdido o sufriendo retroceso, delegar en clase base
	if esta_aturdido or velocidad_retroceso != Vector2.ZERO:
		super._physics_process(delta)
		return

	if animation_player != null:
		animation_player.speed_scale = (2.5 if estado_actual == EstadoTrombo.EMBISTIENDO else 1.0) * factor_t

	# Procesar estados normales DoT, veneno, etc.
	procesar_veneno(dt_t)

	if temporizador_vulnerabilidad > 0.0:
		temporizador_vulnerabilidad -= dt_t
		if temporizador_vulnerabilidad <= 0.0:
			temporizador_vulnerabilidad = 0.0
			esta_vulnerable_enzimatico = false
			actualizar_modulacion_estados()

	if temporizador_ralentizacion > 0.0:
		temporizador_ralentizacion -= dt_t
		if temporizador_ralentizacion <= 0.0:
			temporizador_ralentizacion = 0.0
			esta_ralentizado = false
			factor_ralentizacion = 1.0

	# Refrescar héroe más cercano periódicamente si estamos acechando
	if estado_actual == EstadoTrombo.ACECHO:
		temporizador_busqueda -= dt_t
		if temporizador_busqueda <= 0.0:
			temporizador_busqueda = INTERVALO_BUSQUEDA_OBJETIVO
			actualizar_heroe_mas_cercano()

	# Ejecutar máquina de estados propia del Trombo Vástago
	match estado_actual:
		EstadoTrombo.ACECHO:
			_procesar_estado_acecho(dt_t)
		EstadoTrombo.PREPARANDO:
			_procesar_estado_preparando(dt_t)
		EstadoTrombo.EMBISTIENDO:
			_procesar_estado_embistiendo(dt_t)
		EstadoTrombo.FATIGA:
			_procesar_estado_fatiga(dt_t)


# ==============================================================================
# FASES DE COMPORTAMIENTO (IA TROMBO VÁSTAGO)
# ==============================================================================

## Fase 1: Acecho con navegación - camina poco debido a su gran alcance de detección/carga
func _procesar_estado_acecho(_delta: float) -> void:
	if objetivo_actual == null or not es_objetivo_valido_y_vivo(objetivo_actual):
		actualizar_heroe_mas_cercano()
		if objetivo_actual == null:
			velocity = Vector2.ZERO
			esta_moviendose = false
			return

	var distancia_al_heroe: float = global_position.distance_to(objetivo_actual.global_position)

	# Si el héroe entra en el gran alcance de detección/ataque:
	if distancia_al_heroe <= distancia_preparacion_carga:
		# Se detiene en seco e inicia la carga
		_iniciar_preparacion_ataque()
	else:
		# Persecución inteligente por NavMesh
		procesar_movimiento_hacia_objetivo()


## Inicia la fase de carga: inmovilidad, vibración y resplandor pulsante en el ojo
func _iniciar_preparacion_ataque() -> void:
	estado_actual = EstadoTrombo.PREPARANDO
	temporizador_estado = tiempo_carga_ataque
	velocity = Vector2.ZERO
	esta_moviendose = false

	# Posición del héroe en el momento exacto en que inicia la carga
	var posicion_heroe: Vector2 = global_position + Vector2.RIGHT * 150.0
	if objetivo_actual != null and is_instance_valid(objetivo_actual):
		posicion_heroe = objetivo_actual.global_position

	# Dirección hacia la que estaba el héroe
	var dir_al_heroe: Vector2 = global_position.direction_to(posicion_heroe)
	if dir_al_heroe == Vector2.ZERO:
		dir_al_heroe = Vector2.RIGHT

	# ALCANCE EXTENDIDO (MARGEN DE SOBREPASO):
	# No se detiene en ese mismo punto donde estaba el héroe, sino que se proyecta
	# más lejos con un margen medio adicional (margen_sobrepaso) para permitir que el jugador
	# use la estrategia de ponerse junto a una pared para que el enemigo choque con ella.
	var distancia_al_punto: float = global_position.distance_to(posicion_heroe)
	posicion_objetivo_embestida = global_position + dir_al_heroe * (distancia_al_punto + margen_sobrepaso)

	# Orientar sprite hacia el objetivo
	if sprite_enemigo != null:
		var dir_x = posicion_heroe.x - global_position.x
		if dir_x != 0.0:
			sprite_enemigo.flip_h = dir_x < 0.0

	# 1. Resplandor translúcido exclusivo en su ojo que se intensifica y atenúa
	_iniciar_resplandor_ojo_pulsante()

	# 2. Efecto de vibración con Tween
	_iniciar_vibracion_carga()


## Resplandor translúcido en el ojo del Trombo que se intensifica y se atenúa
func _iniciar_resplandor_ojo_pulsante() -> void:
	if material_hit_flash == null:
		return

	if tween_brillo_ojo and tween_brillo_ojo.is_valid():
		tween_brillo_ojo.kill()

	material_hit_flash.set_shader_parameter("brillo_ojo_activo", true)
	material_hit_flash.set_shader_parameter("intensidad_brillo_ojo", 0.0)

	tween_brillo_ojo = create_tween()
	# Pulso 1: Sube a 0.90 de intensidad translúcida, luego baja a 0.35
	tween_brillo_ojo.tween_method(
		func(val: float):
			if material_hit_flash != null:
				material_hit_flash.set_shader_parameter("intensidad_brillo_ojo", val),
		0.0, 0.90, tiempo_carga_ataque * 0.35
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween_brillo_ojo.tween_method(
		func(val: float):
			if material_hit_flash != null:
				material_hit_flash.set_shader_parameter("intensidad_brillo_ojo", val),
		0.90, 0.30, tiempo_carga_ataque * 0.25
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	# Pulso 2 (Pico máximo justo antes de lanzarse):
	tween_brillo_ojo.tween_method(
		func(val: float):
			if material_hit_flash != null:
				material_hit_flash.set_shader_parameter("intensidad_brillo_ojo", val),
		0.30, 1.0, tiempo_carga_ataque * 0.40
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Vibración visual oscilando rápidamente la posición del sprite
func _iniciar_vibracion_carga() -> void:
	if sprite_enemigo == null:
		return

	if tween_preparacion and tween_preparacion.is_valid():
		tween_preparacion.kill()

	tween_preparacion = create_tween()
	var pasos: int = int(tiempo_carga_ataque / 0.035)
	for i in range(pasos):
		var offset_rand = Vector2(randf_range(-2.5, 2.5), randf_range(-2.0, 2.0))
		tween_preparacion.tween_property(sprite_enemigo, "position", posicion_base_sprite + offset_rand, 0.035)

	tween_preparacion.tween_property(sprite_enemigo, "position", posicion_base_sprite, 0.02)


## Fase 2: Procesa el tiempo de preparación
func _procesar_estado_preparando(delta: float) -> void:
	velocity = Vector2.ZERO
	temporizador_estado -= delta

	if temporizador_estado <= 0.0:
		_iniciar_lanzamiento_embestida()


## Comienza el ataque veloz en línea recta hacia la posición con margen de sobrepaso
func _iniciar_lanzamiento_embestida() -> void:
	estado_actual = EstadoTrombo.EMBISTIENDO
	temporizador_estado = duracion_maxima_embestida

	# Apagar el brillo del ojo al salir disparado
	if material_hit_flash != null:
		material_hit_flash.set_shader_parameter("brillo_ojo_activo", false)
		material_hit_flash.set_shader_parameter("intensidad_brillo_ojo", 0.0)

	if sprite_enemigo != null:
		sprite_enemigo.position = posicion_base_sprite

	# Dirección fija en línea recta
	direccion_embestida = global_position.direction_to(posicion_objetivo_embestida)
	if direccion_embestida == Vector2.ZERO:
		direccion_embestida = Vector2.RIGHT

	# Orientar sprite
	if sprite_enemigo != null:
		sprite_enemigo.flip_h = direccion_embestida.x < 0.0

	# Reproducir animación rápida a velocidad amplificada
	if animation_player != null and animation_player.has_animation("caminar"):
		animation_player.speed_scale = 2.5
		animation_player.play("caminar")


## Fase 3: Desplazamiento ultra veloz en línea recta
func _procesar_estado_embistiendo(delta: float) -> void:
	temporizador_estado -= delta

	# Asignar velocidad cinemática extrema de embestida
	var vel_efectiva = velocidad_embestida * (factor_ralentizacion if esta_ralentizado else 1.0) * _obtener_factor_tiempo_crono()
	velocity = direccion_embestida * vel_efectiva

	# move_and_slide resuelve colisiones con paredes / obstáculos (Capa 1)
	var colisiono_pared = move_and_slide()

	# Comprobar si chocó directamente contra una pared u obstáculo sólido
	if colisiono_pared and get_slide_collision_count() > 0:
		for i in range(get_slide_collision_count()):
			var col = get_slide_collision(i)
			var col_obj = col.get_collider()
			if col_obj != null and col_obj != self:
				# Chocó con una pared / obstáculo estático
				_activar_inercia_hematica("pared", col.get_position())
				return

	# Si ya alcanzó la posición lejana con el sobrepaso o se acabó el tiempo
	var distancia_restante = global_position.distance_to(posicion_objetivo_embestida)
	if distancia_restante <= 18.0 or temporizador_estado <= 0.0:
		_terminar_embestida_sin_impacto()


## Finaliza la embestida cuando concluye el recorrido sin chocar
func _terminar_embestida_sin_impacto() -> void:
	estado_actual = EstadoTrombo.FATIGA
	temporizador_estado = tiempo_fatiga
	velocity = Vector2.ZERO
	if animation_player != null:
		animation_player.speed_scale = 1.0


## Fase 4: Breve fatiga tras fallar el choque
func _procesar_estado_fatiga(delta: float) -> void:
	velocity = Vector2.ZERO
	temporizador_estado -= delta
	if temporizador_estado <= 0.0:
		# Volver a acechar
		estado_actual = EstadoTrombo.ACECHO
		actualizar_heroe_mas_cercano()


## Callback de colisión del AreaImpactoEmbestida contra héroes
func _al_impactar_cuerpo_area(cuerpo: Node2D) -> void:
	if ya_se_ha_dividido or inmune_a_division_temporal > 0.0:
		return

	# Solo activa el impacto si estamos en estado EMBISTIENDO
	if estado_actual != EstadoTrombo.EMBISTIENDO:
		return

	# Verificar si es un héroe válido
	if cuerpo != null and is_instance_valid(cuerpo) and not cuerpo.is_queued_for_deletion() and (cuerpo.is_in_group("heroes") or (cuerpo.get("collision_layer") == 2)):
		if "ultimo_atacante" in cuerpo:
			cuerpo.ultimo_atacante = self

		if cuerpo.has_method("recibir_dano"):
			cuerpo.recibir_dano(poder_ataque)

		ataque_ejecutado.emit(poder_ataque, global_position)
		call_deferred("_activar_inercia_hematica", "heroe", cuerpo.global_position)


# ==============================================================================
# PASIVA: INERCIA HEMÁTICA (FRAGMENTACIÓN Y SUBDIVISIÓN)
# ==============================================================================
## Busca el nodo gestor del nivel en la jerarquía de ancestros
func _obtener_nodo_nivel() -> Node:
	var actual: Node = self
	while actual != null:
		if actual.has_method("_al_morir_enemigo"):
			return actual
		actual = actual.get_parent()
	var arbol: SceneTree = get_tree()
	return arbol.current_scene if arbol != null else null


## Se activa cuando impacta a un héroe o choca contra una pared/obstáculo.
func _activar_inercia_hematica(origen_impacto: String, posicion_choque: Vector2) -> void:
	if ya_se_ha_dividido or inmune_a_division_temporal > 0.0:
		return

	ya_se_ha_dividido = true
	velocity = Vector2.ZERO
	# Desactivamos colisiones y lo removemos del grupo de enemigos de inmediato
	collision_layer = 0
	collision_mask = 0
	if is_in_group("enemigos"):
		remove_from_group("enemigos")
	if area_impacto_embestida != null:
		area_impacto_embestida.set_deferred("monitoring", false)
		area_impacto_embestida.set_deferred("monitorable", false)

	# Efecto visual de sangre / fragmentación celular
	_emitir_efecto_fragmentacion(posicion_choque)

	# Reproducimos el sonido de choque y división en el pool global antes de subdividir o liberar al nodo
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_trombo_division"):
		GestorGlobal.reproducir_sfx_trombo_division()

	print("[TromboVastago] Inercia Hemática activada por choque con: ", origen_impacto, " (Generación: ", nivel_division, ")")

	# REGLA:
	# Si está en su última división (nivel_division >= 2), como ya no se pueden dividir,
	# si chocan con el héroe o con una pared ¡mueren!
	if nivel_division >= 2:
		print("[TromboVastago] Última división alcanzada (Gen 2). La masa colapsa y muere tras el impacto.")
		# Notificar al nivel para que remueva a este enemigo final de la lista de activos
		var nodo_nivel_fin = _obtener_nodo_nivel()
		if nodo_nivel_fin != null and nodo_nivel_fin.has_method("_al_morir_enemigo"):
			nodo_nivel_fin._al_morir_enemigo(self)
		else:
			enemigo_muerto.emit(self)
		queue_free()
		return

	# Si es nivel_division 0 o 1, se fragmenta y engendra 2 copias de la siguiente generación
	# Primero generamos síncronamente las subdivisiones para que el nivel registre a las copias vivas
	_generar_subdivisiones()

	# Y luego notificamos la baja del progenitor al nivel (evita ventana vacía de 0 enemigos)
	var nodo_nivel = _obtener_nodo_nivel()
	if nodo_nivel != null and nodo_nivel.has_method("_al_morir_enemigo"):
		nodo_nivel._al_morir_enemigo(self)
	else:
		enemigo_muerto.emit(self)

	# El progenitor original desaparece al dividirse en las nuevas masas
	queue_free()


## Genera dos copias del enemigo más pequeñas y con la vida reducida
func _generar_subdivisiones() -> void:
	var escena_a_usar: PackedScene = escena_trombo_propia
	if escena_a_usar == null:
		var ruta_escena: String = "res://escenas/Enemigos/TromboVastago.tscn"
		if ResourceLoader.exists(ruta_escena):
			escena_a_usar = load(ruta_escena)

	if escena_a_usar == null:
		push_error("[TromboVastago] No se pudo encontrar la escena para subdividir.")
		return

	var nuevo_nivel: int = nivel_division + 1
	var angulo_base: float = direccion_embestida.angle() if direccion_embestida != Vector2.ZERO else 0.0

	# Dos direcciones ortogonales / diagonales para expulsar las dos copias
	var offsets_dispersion = [
		Vector2.RIGHT.rotated(angulo_base + PI * 0.35) * 22.0,
		Vector2.RIGHT.rotated(angulo_base - PI * 0.35) * 22.0
	]

	var contenedor = get_parent()
	if contenedor == null:
		return

	for i in range(2):
		var copia = escena_a_usar.instantiate() as CharacterBody2D
		if copia == null:
			continue

		# Asignar atributos de la nueva generación
		copia.nivel_division = nuevo_nivel
		copia.vida_maxima_original = vida_maxima_original
		copia.name = "%s_Div_G%d_%d" % [name, nuevo_nivel, i + 1]

		# Posición con pequeño impulso de separación
		copia.global_position = global_position + offsets_dispersion[i]
		copia.inmune_a_division_temporal = 0.25 # Margen breve para no subdividir al instante

		# Copiar escena propia para propagar la subdivisión
		copia.escena_trombo_propia = escena_a_usar

		# Agregar al contenedor de entidades
		contenedor.add_child(copia)

		# Conectar señal de muerte si el nivel lo requiere
		var nodo_nivel = _obtener_nodo_nivel()
		if nodo_nivel != null and nodo_nivel.has_method("_al_morir_enemigo"):
			copia.enemigo_muerto.connect(nodo_nivel._al_morir_enemigo)
			if "enemigos_en_batalla" in nodo_nivel:
				if copia not in nodo_nivel.enemigos_en_batalla:
					nodo_nivel.enemigos_en_batalla.append(copia)

		print("[TromboVastago] Instanciada copia ", copia.name, " con ", copia.vida_actual, "/", copia.vida_maxima, " HP.")

	# Tras instanciar todas las copias en este turno de subdivisión, verificamos estado del nivel
	var nivel_ref = _obtener_nodo_nivel()
	if nivel_ref != null and nivel_ref.has_method("verificar_condicion_victoria"):
		nivel_ref.call_deferred("verificar_condicion_victoria")


## Emite partículas rojas/oscuras de impacto hemático
func _emitir_efecto_fragmentacion(pos_choque: Vector2) -> void:
	var padre = get_parent()
	if padre == null:
		padre = self

	var script_impacto = load("res://scripts/Efectos/EfectoImpacto.gd")
	if script_impacto != null and script_impacto.has_method("crear_impacto"):
		script_impacto.crear_impacto(padre, pos_choque, Color(0.85, 0.1, 0.15, 1.0), 18)
