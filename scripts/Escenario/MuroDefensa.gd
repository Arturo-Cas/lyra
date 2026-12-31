# ==============================================================================
# SCRIPT DEL MURO DEFENSIVO: MuroDefensa.gd
# ==============================================================================
# Estructura biológica que debe ser defendida por los 3 héroes celulares.
# - Posee una barra de vida amplia en la parte superior con el rótulo "MURO".
# - Al recibir daño:
#   * Descuenta vida.
#   * Reproduce una sacudida/temblor visual en su sprite.
#   * Si su vida llega a 0, emite la señal 'muro_destruido' que activa la Derrota.
# - Expone 'obtener_punto_ataque_cercano(pos_atacante)' para que los enemigos
#   sepan a qué punto del contorno del muro dirigirse para atacarlo.
# ==============================================================================
class_name MuroDefensa
extends StaticBody2D

signal muro_destruido
signal vida_muro_cambiada(actual: float, maxima: float)

@export var vida_maxima: float = 1400.0
var vida_actual: float = 1400.0
var esta_destruido: bool = false
var invulnerable: bool = false

@onready var sprite_muro: Sprite2D = $SpriteMuro
var pos_base_sprite: Vector2 = Vector2.ZERO
var tween_temblor: Tween = null

func _ready() -> void:
	vida_actual = vida_maxima
	add_to_group("muro_defensa")
	if sprite_muro != null:
		pos_base_sprite = sprite_muro.position

## Entrega el punto del borde inferior del muro más cercano al atacante
func obtener_punto_ataque_cercano(pos_atacante: Vector2) -> Vector2:
	# El muro se extiende a lo largo de X (0 a 1152), y su base transcurre entre Y 240 y Y 395
	var clamped_x: float = clampf(pos_atacante.x, 20.0, 1132.0)
	var factor_x: float = clamped_x / 1152.0
	# Posición Y de ataque ubicada cómodamente en el área libre frente al muro
	# (un margen de seguridad de +22px por debajo de la línea sólida para que los atacantes nunca empujen la colisión)
	var base_y: float = lerpf(268.0, 420.0, factor_x)
	return Vector2(clamped_x, base_y)

## Recepción de daño directo de los patógenos
func recibir_dano(cantidad: float, _atacante = null) -> void:
	if esta_destruido or invulnerable:
		return

	vida_actual = maxf(0.0, vida_actual - cantidad)
	vida_muro_cambiada.emit(vida_actual, vida_maxima)

	_ejecutar_temblor()

	if vida_actual <= 0.0:
		esta_destruido = true
		muro_destruido.emit()
		print("[MuroDefensa] ¡EL MURO HA SIDO DESTRUIDO!")

## Sacudida visual al recibir daño
func _ejecutar_temblor() -> void:
	if sprite_muro == null:
		return

	if tween_temblor != null and tween_temblor.is_running():
		tween_temblor.kill()

	# Parpadeo rojizo leve y sacudida horizontal/vertical rápida
	tween_temblor = create_tween()
	var dur: float = 0.04
	var amp: float = 4.5

	sprite_muro.modulate = Color(1.3, 0.7, 0.7, 1.0)
	tween_temblor.tween_property(sprite_muro, "position", pos_base_sprite + Vector2(amp, -amp * 0.5), dur)
	tween_temblor.tween_property(sprite_muro, "position", pos_base_sprite + Vector2(-amp, amp * 0.5), dur)
	tween_temblor.tween_property(sprite_muro, "position", pos_base_sprite + Vector2(amp * 0.5, amp), dur)
	tween_temblor.tween_property(sprite_muro, "position", pos_base_sprite + Vector2(-amp * 0.5, -amp), dur)
	tween_temblor.tween_property(sprite_muro, "position", pos_base_sprite, dur)
	tween_temblor.tween_property(sprite_muro, "modulate", Color.WHITE, 0.12)
