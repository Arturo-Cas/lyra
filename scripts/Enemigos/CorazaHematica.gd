# ==============================================================================
# SCRIPT DEL ENEMIGO: CorazaHematica.gd
# ==============================================================================
# Patógeno acorazado del lecho vascular:
# - Velocidad lenta, daño bajo, vida y armadura elevadas.
# - Sprite grande e imponente (tanque pesado).
# - Ataque cuerpo a cuerpo con embestida potente hacia el héroe.
# - Habilidad única: Cada cierto tiempo se detiene a depositar un huevo orgánico
#   (del cual eclosionan Trombos Vástagos). Durante la postura de puesta,
#   reproduce una animación especial con contracción y pulso celular.
# - Seleccionable manualmente por el jugador (indicador de círculo rojo).
# ==============================================================================
extends "res://scripts/Enemigo.gd"

@export_group("Coraza Hemática")
@export var intervalo_poner_huevo: float = 14.0
@export var duracion_puesta_huevo: float = 1.8
@export var escena_huevo: PackedScene = preload("res://escenas/Enemigos/HuevoCoraza.tscn")
@export var velocidad_embestida: float = 240.0
@export var distancia_embestida_fija: float = 120.0
@export var alcance_inicio_embestida: float = 110.0

var temporizador_huevo: float = 8.0 # Primer huevo a los 8 segundos
var poniendo_huevo: bool = false
var temporizador_estado_puesta: float = 0.0
var en_embestida: bool = false
var dir_embestida_fija: Vector2 = Vector2.ZERO
var punto_origen_embestida: Vector2 = Vector2.ZERO
var heroes_golpeados_en_embestida: Array[Node] = []
var tiempo_en_embestida: float = 0.0
var duracion_maxima_embestida: float = 0.75

@onready var sprite_coraza: Sprite2D = $SpriteEnemigo

func _ready() -> void:
	# Atributos de Tanque Pesado
	velocidad_movimiento = 38.0  # Lenta
	poder_ataque = 12.0          # Daño moderado-bajo de embestida
	defensa = 8.0               # Armadura alta
	vida_maxima = 260.0         # Vida alta
	alcance_ataque = alcance_inicio_embestida # Puede iniciar la embestida antes de estar pegado (distancia media)
	tiempo_entre_ataques = 2.4  # Cadencia lenta entre embestidas

	super._ready()
	id_enemigo = "coraza_hematica"
	nombre_enemigo = "Coraza Hemática"

	# Reajustar escala de Coraza Hemática para reflejar tamaño adecuado (más pequeño)
	if sprite_enemigo != null:
		sprite_enemigo.scale = Vector2(0.35, 0.35)
		sprite_enemigo.position = Vector2(0.0, -24.0)

	# Radio de colisión adecuado a su masa
	if colision_circular != null and colision_circular.shape is CircleShape2D:
		(colision_circular.shape as CircleShape2D).radius = 20.0
		colision_circular.position = Vector2(0.0, -18.0)

	_actualizar_tamano_circulo_rojo()

func _actualizar_tamano_circulo_rojo() -> void:
	if circulo_objetivo_rojo == null:
		return
	if circulo_objetivo_rojo.has_method("configurar_altura"):
		circulo_objetivo_rojo.configurar_altura(-38.0)

func _physics_process(delta: float) -> void:
	var factor_t: float = _obtener_factor_tiempo_crono()
	var dt_c: float = delta * factor_t

	# Si está en embestida, no puede cancelarse manualmente: avanza en línea recta fija la distancia exacta
	if en_embestida:
		tiempo_en_embestida += dt_c

		# Mantener orientación fija hacia donde arrancó la embestida (evita que se voltee al chocar de lado)
		if sprite_enemigo != null and dir_embestida_fija.x != 0.0:
			sprite_enemigo.flip_h = dir_embestida_fija.x < 0.0
		if animation_player != null:
			animation_player.speed_scale = factor_t

		velocity = dir_embestida_fija * velocidad_embestida * factor_t
		move_and_slide()

		# Detectar impactos durante la trayectoria recta
		_detectar_impactos_embestida()

		# Comprobar si recorrió la distancia fija establecida
		var distancia_recorrida = global_position.distance_to(punto_origen_embestida)
		if distancia_recorrida >= distancia_embestida_fija or tiempo_en_embestida >= duracion_maxima_embestida:
			_finalizar_embestida()
			return

		# Si colisionó frontalmente con un obstáculo sólido o el muro y se frenó, terminar embestida
		if get_slide_collision_count() > 0:
			var normal_acum := Vector2.ZERO
			var bloqueo_frontal := false
			for i in range(get_slide_collision_count()):
				var col = get_slide_collision(i)
				var normal = col.get_normal()
				normal_acum += normal
				# Si la normal se opone al avance de embestida (producto punto negativo)
				if normal.dot(dir_embestida_fija) < -0.35:
					bloqueo_frontal = true
			if bloqueo_frontal:
				if normal_acum.length_squared() > 0.001:
					global_position += normal_acum.normalized() * 3.0
				_finalizar_embestida()
				return
		return

	# Si está poniendo el huevo, queda inmóvil con efecto sutil
	if poniendo_huevo:
		velocity = Vector2.ZERO
		temporizador_estado_puesta -= dt_c
		if animation_player != null:
			animation_player.speed_scale = 0.15 * factor_t

		# Efecto visual muy suave y sutil: leve respiración orgánica y tenue brillo rosado
		if sprite_coraza != null:
			var progreso_puesta = 1.0 - (temporizador_estado_puesta / max(0.1, duracion_puesta_huevo))
			var pulso_suave: float = sin(progreso_puesta * PI * 2.0) * 0.015
			sprite_coraza.scale = Vector2(0.35 + pulso_suave, 0.35 - pulso_suave * 0.7)

		if temporizador_estado_puesta <= 0.0:
			_finalizar_puesta_huevo()
		return

	# Control del temporizador de habilidad de poner huevo (máximo 2 huevos simultáneos)
	temporizador_huevo -= dt_c
	if temporizador_huevo <= 0.0 and not en_embestida:
		var _arbol_grp_130_1 := get_tree()
		var huevos_actuales: Array[Node] = []
		if _arbol_grp_130_1 != null:
			huevos_actuales = _arbol_grp_130_1.get_nodes_in_group("huevos_coraza")
		var huevos_vivos: int = 0
		for h in huevos_actuales:
			if is_instance_valid(h) and not h.is_queued_for_deletion():
				huevos_vivos += 1
		if huevos_vivos >= 2:
			# Ya hay 2 huevos vivos en el campo, posponer chequeo 3 segundos
			temporizador_huevo = 3.0
		else:
			iniciar_puesta_huevo()
		return

	# Si está dentro de alcance_inicio_embestida y listo para atacar, detenerse e iniciar embestida
	if listo_para_atacar and not en_embestida and not poniendo_huevo and objetivo_actual != null and es_objetivo_valido_y_vivo(objetivo_actual):
		var pos_obj: Vector2 = objetivo_actual.global_position
		if objetivo_actual.has_method("obtener_punto_ataque_cercano"):
			pos_obj = objetivo_actual.obtener_punto_ataque_cercano(global_position)
		var dist = global_position.distance_to(pos_obj)
		if dist <= alcance_inicio_embestida:
			velocity = Vector2.ZERO
			esta_moviendose = false
			ejecutar_ataque()
			return

	super._physics_process(delta)

## Inicia la postura y animación de poner el huevo con efecto sutil
func iniciar_puesta_huevo() -> void:
	poniendo_huevo = true
	temporizador_estado_puesta = duracion_puesta_huevo
	velocity = Vector2.ZERO
	esta_moviendose = false

	# Detener animación de caminar para mantener la postura quieta
	if animation_player != null and animation_player.has_animation("caminar"):
		animation_player.play("caminar")
		animation_player.speed_scale = 0.15

	# Tinte muy tenue y suave (sin saturar ni volverse rojo intenso)
	if sprite_coraza != null:
		var tw = create_tween()
		tw.tween_property(sprite_coraza, "modulate", Color(1.12, 0.92, 0.92, 1.0), 0.5)

	print("[CorazaHemática] ¡Se detiene con un suave pujo para depositar un huevo patógeno!")

## Concluye la puesta y deposita el HuevoCoraza en el suelo
func _finalizar_puesta_huevo() -> void:
	poniendo_huevo = false
	temporizador_huevo = intervalo_poner_huevo

	if animation_player != null:
		animation_player.speed_scale = 1.0
		animation_player.play("caminar")

	if sprite_coraza != null:
		sprite_coraza.scale = Vector2(0.35, 0.35)
		var tw = create_tween()
		tw.tween_property(sprite_coraza, "modulate", Color.WHITE, 0.3)

	# Instanciar el huevo en la posición actual de la Coraza (un poco atrás/lado)
	if escena_huevo != null:
		var _arbol_grp_191_2 := get_tree()
		var huevos_actuales: Array[Node] = []
		if _arbol_grp_191_2 != null:
			huevos_actuales = _arbol_grp_191_2.get_nodes_in_group("huevos_coraza")
		var huevos_vivos: int = 0
		for h in huevos_actuales:
			if is_instance_valid(h) and not h.is_queued_for_deletion():
				huevos_vivos += 1

		if huevos_vivos < 2:
			var huevo = escena_huevo.instantiate() as CharacterBody2D
			if huevo != null:
				# Ligero offset detrás de la coraza según hacia donde mira
				var offset_x: float = 28.0 if sprite_coraza.flip_h else -28.0
				huevo.global_position = global_position + Vector2(offset_x, 6.0)
				huevo.name = "HuevoCoraza_%d" % Time.get_ticks_msec()

				var contenedor = get_parent()
				var arbol_huevo: SceneTree = get_tree()
				var nivel = arbol_huevo.current_scene if arbol_huevo != null else null
				if contenedor != null:
					contenedor.add_child(huevo)
				elif nivel != null:
					nivel.add_child(huevo)

				if nivel != null and "enemigos_en_batalla" in nivel:
					nivel.enemigos_en_batalla.append(huevo)
					if huevo.has_signal("huevo_destruido"):
						huevo.huevo_destruido.connect(nivel._al_morir_enemigo)

				if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_coraza_poner_huevo"):
					GestorGlobal.reproducir_sfx_coraza_poner_huevo()

				print("[CorazaHemática] ¡Huevo depositado con éxito en ", huevo.global_position, "!")
		else:
			print("[CorazaHemática] Ya existen 2 huevos en batalla, se omite instanciación.")

## Sobrescritura de ataque: Embestida fija en línea recta a distancia media
func ejecutar_ataque() -> bool:
	if not listo_para_atacar or poniendo_huevo or en_embestida:
		return false

	if objetivo_actual == null or not es_objetivo_valido_y_vivo(objetivo_actual):
		return false

	var pos_destino: Vector2 = objetivo_actual.global_position
	if objetivo_actual.has_method("obtener_punto_ataque_cercano"):
		pos_destino = objetivo_actual.obtener_punto_ataque_cercano(global_position)

	# Fijar la dirección recta en el instante de inicio hacia el objetivo
	dir_embestida_fija = global_position.direction_to(pos_destino)
	if dir_embestida_fija == Vector2.ZERO:
		dir_embestida_fija = Vector2.LEFT if (sprite_enemigo != null and sprite_enemigo.flip_h) else Vector2.RIGHT

	en_embestida = true
	tiempo_en_embestida = 0.0
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_coraza_embestida"):
		GestorGlobal.reproducir_sfx_coraza_embestida()
	listo_para_atacar = false
	punto_origen_embestida = global_position
	heroes_golpeados_en_embestida.clear()

	# Orientar el sprite hacia el sentido de la embestida recta
	if sprite_enemigo != null and dir_embestida_fija.x != 0.0:
		sprite_enemigo.flip_h = dir_embestida_fija.x < 0.0

	# Reproducir animación de ataque
	if animation_player != null and animation_player.has_animation("ataque"):
		animation_player.play("ataque")

	ataque_ejecutado.emit(poder_ataque, global_position)
	print("[CorazaHemática] ¡Inicia embestida en línea recta fija hacia %s!" % dir_embestida_fija)
	return true

## Detecta colisiones contra héroes o el muro durante la trayectoria de embestida recta
func _detectar_impactos_embestida() -> void:
	var _arbol_grp_264_3 := get_tree()
	var heroes: Array[Node] = []
	if _arbol_grp_264_3 != null:
		heroes = _arbol_grp_264_3.get_nodes_in_group("heroes")
	for heroe in heroes:
		if heroe != null and is_instance_valid(heroe) and not heroe.is_queued_for_deletion():
			if not (heroe in heroes_golpeados_en_embestida):
				var dist = global_position.distance_to(heroe.global_position)
				# Radio de impacto frontal
				if dist <= 38.0:
					heroes_golpeados_en_embestida.append(heroe)
					if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_coraza_golpe"):
						GestorGlobal.reproducir_sfx_coraza_golpe()
					if heroe.has_method("recibir_dano"):
						if "ultimo_atacante" in heroe:
							heroe.ultimo_atacante = self
						heroe.recibir_dano(poder_ataque)

					# Empuje/retroceso en la misma dirección de la embestida
					if heroe.has_method("aplicar_retroceso"):
						heroe.aplicar_retroceso(dir_embestida_fija * 140.0)

					print("[CorazaHemática] ¡Embestida impactó a %s infligiendo %.1f!" % [heroe.name, poder_ataque])

	# Impacto contra el Muro defensivo si está en su radio de impacto
	var arbol_muro: SceneTree = get_tree()
	var nivel = arbol_muro.current_scene if arbol_muro != null else null
	if nivel != null and "muro_defensa" in nivel and nivel.muro_defensa != null:
		var muro = nivel.muro_defensa
		if is_instance_valid(muro) and not (muro in heroes_golpeados_en_embestida):
			var punto_muro: Vector2 = muro.obtener_punto_ataque_cercano(global_position) if muro.has_method("obtener_punto_ataque_cercano") else muro.global_position
			if global_position.distance_to(punto_muro) <= 52.0:
				heroes_golpeados_en_embestida.append(muro)
				if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_coraza_golpe"):
					GestorGlobal.reproducir_sfx_coraza_golpe()
				if muro.has_method("recibir_dano"):
					muro.recibir_dano(poder_ataque)
				print("[CorazaHemática] ¡Embestida impactó al Muro infligiendo %.1f!" % poder_ataque)
				# Concluir la embestida al impactar contra el Muro para no quedar corriendo contra la pared
				_finalizar_embestida()

## Concluye la embestida una vez alcanzada la distancia fija
func _finalizar_embestida() -> void:
	en_embestida = false
	velocity = Vector2.ZERO
	temporizador_ataque = tiempo_entre_ataques
	heroes_golpeados_en_embestida.clear()

	# Retomar animación de caminar
	if animation_player != null and animation_player.has_animation("caminar"):
		animation_player.play("caminar")
