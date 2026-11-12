extends Node2D

@export var velocidad_flotacion: float = 30.0
@export var amplitud_ondulacion: float = 14.0
@export var frecuencia_ondulacion: float = 1.6
@export var direccion: Vector2 = Vector2(-1.0, 0.15)
@export var escala_base: float = 1.0

var _desfase_tiempo: float = 0.0
var _posicion_base: Vector2 = Vector2.ZERO
var _limite_izq: float = -60.0
var _limite_der: float = 1220.0
var _limite_arr: float = 30.0
var _limite_abj: float = 620.0

@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	_desfase_tiempo = randf() * 100.0
	_posicion_base = position
	
	if anim_player:
		anim_player.speed_scale = randf_range(0.85, 1.25)
		anim_player.play("idle")
		anim_player.seek(randf() * 0.8) # Comenzar en frame desincronizado
	
	if sprite:
		sprite.rotation = randf_range(-0.4, 0.4)
	
	modulate.a = randf_range(0.65, 0.95)
	var scale_var = escala_base * randf_range(0.85, 1.2)
	scale = Vector2(scale_var, scale_var)

func _process(delta: float) -> void:
	# Movimiento continuo en la dirección de la corriente
	_posicion_base += direccion.normalized() * velocidad_flotacion * delta
	
	# Ondulación armónica
	var tiempo = (Time.get_ticks_msec() / 1000.0) + _desfase_tiempo
	var offset_y = sin(tiempo * frecuencia_ondulacion) * amplitud_ondulacion
	var offset_x = cos(tiempo * (frecuencia_ondulacion * 0.7)) * (amplitud_ondulacion * 0.5)
	
	position = _posicion_base + Vector2(offset_x, offset_y)
	
	if sprite:
		sprite.rotation += sin(tiempo) * 0.15 * delta
	
	# Envolver bordes para flujo infinito
	if _posicion_base.x < _limite_izq:
		_posicion_base.x = _limite_der
		_posicion_base.y = randf_range(_limite_arr, _limite_abj)
	elif _posicion_base.x > _limite_der:
		_posicion_base.x = _limite_izq
		_posicion_base.y = randf_range(_limite_arr, _limite_abj)
		
	if _posicion_base.y > _limite_abj + 60.0:
		_posicion_base.y = _limite_arr
	elif _posicion_base.y < _limite_arr - 60.0:
		_posicion_base.y = _limite_abj
