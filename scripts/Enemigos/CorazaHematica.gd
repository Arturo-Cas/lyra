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
@export var duracion_puesta_huevo: float = 2.4
@export var escena_huevo: PackedScene = preload("res://escenas/Enemigos/HuevoCoraza.tscn")
@export var velocidad_embestida: float = 180.0

var temporizador_huevo: float = 8.0 # Primer huevo a los 8 segundos
var poniendo_huevo: bool = false
var temporizador_estado_puesta: float = 0.0
var en_embestida: bool = false
var objetivo_embestida: Vector2 = Vector2.ZERO

@onready var sprite_coraza: Sprite2D = $SpriteEnemigo

func _ready() -> void:
	# Atributos de Tanque Pesado
	velocidad_movimiento = 38.0  # Lenta
	poder_ataque = 10.0          # Daño bajo
	defensa = 8.0               # Armadura alta
	vida_maxima = 260.0         # Vida alta
	alcance_ataque = 55.0       # Rango de melee
	tiempo_entre_ataques = 2.0  # Cadencia lenta

	super._ready()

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
	# Si está poniendo el huevo, queda totalmente inmóvil
	if poniendo_huevo:
		velocity = Vector2.ZERO
		temporizador_estado_puesta -= delta

		# Efecto visual de respiración celular y contracción durante la puesta
		if sprite_coraza != null:
			var pulso_freq: float = 12.0
			var pulso_w: float = 0.35 + sin(temporizador_estado_puesta * pulso_freq) * 0.04
			var pulso_h: float = 0.35 - cos(temporizador_estado_puesta * pulso_freq) * 0.03
			sprite_coraza.scale = Vector2(pulso_w, pulso_h)

		if temporizador_estado_puesta <= 0.0:
			_finalizar_puesta_huevo()
		return

	# Control del temporizador de habilidad de poner huevo (máximo 2 huevos simultáneos)
	temporizador_huevo -= delta
	if temporizador_huevo <= 0.0 and not en_embestida:
		var huevos_actuales = get_tree().get_nodes_in_group("huevos_coraza")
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

	super._physics_process(delta)

## Inicia la postura y animación de poner el huevo
func iniciar_puesta_huevo() -> void:
	poniendo_huevo = true
	temporizador_estado_puesta = duracion_puesta_huevo
	velocity = Vector2.ZERO
	esta_moviendose = false

	# Animación visual en Godot: contracción y cambio a color rojizo concentrado
	if animation_player != null and animation_player.has_animation("caminar"):
		animation_player.play("caminar")
		animation_player.speed_scale = 0.4

	if sprite_coraza != null:
		var tw = create_tween()
		tw.tween_property(sprite_coraza, "modulate", Color(1.4, 0.6, 0.6, 1.0), 0.3)

	print("[CorazaHemática] ¡Se detiene y comienza a poner un huevo patógeno!")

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
		tw.tween_property(sprite_coraza, "modulate", Color.WHITE, 0.2)

	# Instanciar el huevo en la posición actual de la Coraza (un poco atrás/lado)
	if escena_huevo != null:
		var huevos_actuales = get_tree().get_nodes_in_group("huevos_coraza")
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
				if contenedor != null:
					contenedor.add_child(huevo)
				else:
					get_tree().current_scene.add_child(huevo)

				var nivel = get_tree().current_scene
				if nivel != null and "enemigos_en_batalla" in nivel:
					nivel.enemigos_en_batalla.append(huevo)
					if huevo.has_signal("huevo_destruido"):
						huevo.huevo_destruido.connect(nivel._al_morir_enemigo)

				print("[CorazaHemática] ¡Huevo depositado con éxito en ", huevo.global_position, "!")
		else:
			print("[CorazaHemática] Ya existen 2 huevos en batalla, se omite instanciación.")

## Sobrescritura de ataque: Embestida cuerpo a cuerpo pesada
func ejecutar_ataque() -> bool:
	if not listo_para_atacar or esta_moviendose or velocity != Vector2.ZERO or poniendo_huevo or en_embestida:
		return false

	if objetivo_actual == null or not es_objetivo_valido_y_vivo(objetivo_actual):
		return false

	en_embestida = true
	listo_para_atacar = false

	# Orientar hacia el héroe
	var dir: Vector2 = global_position.direction_to(objetivo_actual.global_position)
	if sprite_enemigo != null and dir.x != 0.0:
		sprite_enemigo.flip_h = dir.x < 0.0

	# Reproducir animación de ataque (embestida)
	if animation_player != null and animation_player.has_animation("ataque"):
		animation_player.play("ataque")

	# Impulso de embestida física mediante Tween
	var posicion_impacto: Vector2 = global_position + dir * 45.0
	var tw = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position", posicion_impacto, 0.28)
	tw.tween_callback(func():
		# Impacto al final de la embestida
		if objetivo_actual != null and es_objetivo_valido_y_vivo(objetivo_actual):
			var dist = global_position.distance_to(objetivo_actual.global_position)
			if dist <= (alcance_ataque + 30.0):
				if objetivo_actual.has_method("recibir_dano"):
					if "ultimo_atacante" in objetivo_actual:
						objetivo_actual.ultimo_atacante = self
					objetivo_actual.recibir_dano(poder_ataque)

				# Pequeño retroceso al héroe por la embestida
				if objetivo_actual.has_method("aplicar_retroceso"):
					objetivo_actual.aplicar_retroceso(dir * 120.0)

		en_embestida = false
		temporizador_ataque = tiempo_entre_ataques

		# Retomar animación de caminar
		if animation_player != null and animation_player.has_animation("caminar"):
			animation_player.play("caminar")
	)

	ataque_ejecutado.emit(poder_ataque, global_position)
	return true
