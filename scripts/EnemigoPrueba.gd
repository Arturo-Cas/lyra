class_name EnemigoPrueba
extends CharacterBody2D

## Maniquí de pruebas estático para evaluar detección de rango/melee y recepción de daño
@export var vida_maxima: float = 200.0
var vida: float = 200.0

@onready var barra_vida: ProgressBar = $BarraVida
@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("enemigos")
	collision_layer = 4 # Capa 3: Enemigos (0b0100 = 4)
	collision_mask = 0
	vida = vida_maxima
	if barra_vida:
		barra_vida.max_value = vida_maxima
		barra_vida.value = vida


func recibir_dano(cantidad: float) -> void:
	vida = maxf(vida - cantidad, 0.0)
	if barra_vida:
		barra_vida.value = vida

	# Parpadeo blanco al recibir golpe
	if sprite:
		sprite.modulate = Color(2.5, 2.5, 2.5)
		var t := create_tween()
		t.tween_property(sprite, "modulate", Color(1.0, 0.45, 0.45), 0.12)

	if vida <= 0.0:
		# Reiniciar maniquí para seguir probando indefinidamente
		var t_respawn := create_tween()
		t_respawn.tween_interval(0.5)
		t_respawn.tween_callback(func():
			vida = vida_maxima
			if barra_vida:
				barra_vida.value = vida
			if sprite:
				sprite.modulate = Color(1.0, 0.45, 0.45)
		)


func take_damage(cantidad: float) -> void:
	recibir_dano(cantidad)

