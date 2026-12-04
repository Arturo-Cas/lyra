extends Node2D
class_name BarraCircularSupervivencia

var max_value: float = 1.0
var value: float = 0.0:
	set(v):
		value = clampf(v, 0.0, max_value)
		queue_redraw()

@export var radio: float = 54.0:
	set(r):
		radio = r
		queue_redraw()
@export var grosor: float = 9.0
@export var color_fondo: Color = Color(0.08, 0.1, 0.14, 0.72)
@export var color_relleno: Color = Color(0.2, 0.95, 1.0, 0.95)

func _draw() -> void:
	# Anillo base de fondo
	draw_arc(Vector2.ZERO, radio, 0.0, TAU, 48, color_fondo, grosor, true)
	if max_value <= 0.0 or value <= 0.0:
		return
	var fraccion: float = clampf(value / max_value, 0.0, 1.0)
	var ang_inicio: float = -PI * 0.5
	var ang_fin: float = ang_inicio + (TAU * fraccion)
	# Anillo de progreso brillante
	draw_arc(Vector2.ZERO, radio, ang_inicio, ang_fin, 48, color_relleno, grosor, true)
