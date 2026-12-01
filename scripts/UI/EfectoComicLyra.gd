extends CanvasLayer
class_name EfectoComicLyra

signal efecto_terminado

var _tiempo: float = 0.0
const DURACION: float = 0.95

@onready var lienzo_lineas: Control = $LienzoLineas
@onready var silueta: Polygon2D = $Silueta


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 105
	if silueta != null:
		silueta.visible = false
	if lienzo_lineas != null:
		lienzo_lineas.draw.connect(_dibujar_cortes_relampago)


func _process(delta: float) -> void:
	_tiempo += delta
	if lienzo_lineas != null:
		lienzo_lineas.queue_redraw()
	if _tiempo >= DURACION:
		_finalizar()


func _dibujar_cortes_relampago() -> void:
	var tam: Vector2 = get_viewport().get_visible_rect().size
	var p: float = clamp(_tiempo / DURACION, 0.0, 1.0)

	# Oscurecimiento breve para resaltar los cortes
	var alfa_fondo: float = 0.72 * (1.0 - max(0.0, (p - 0.75) / 0.25))
	lienzo_lineas.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.02, 0.02, 0.05, alfa_fondo))

	# 3 cortes brillantes en diagonal secuenciales
	var cortes: Array = [
		{"inicio": Vector2(tam.x * 0.15, tam.y * 0.20), "fin": Vector2(tam.x * 0.85, tam.y * 0.75), "t0": 0.05},
		{"inicio": Vector2(tam.x * 0.82, tam.y * 0.18), "fin": Vector2(tam.x * 0.20, tam.y * 0.78), "t0": 0.25},
		{"inicio": Vector2(tam.x * 0.10, tam.y * 0.55), "fin": Vector2(tam.x * 0.92, tam.y * 0.42), "t0": 0.45}
	]

	for c in cortes:
		var t0: float = c["t0"]
		if p >= t0:
			var prog: float = clamp((p - t0) / 0.22, 0.0, 1.0)
			var desvanecer: float = clamp(1.0 - max(0.0, (p - (t0 + 0.22)) / 0.35), 0.0, 1.0)
			var p_actual: Vector2 = c["inicio"].lerp(c["fin"], prog)
			var grosor: float = 14.0 * desvanecer
			if grosor > 0.5:
				lienzo_lineas.draw_line(c["inicio"], p_actual, Color(0.9, 0.4, 1.0, 0.85 * desvanecer), grosor)
				lienzo_lineas.draw_line(c["inicio"], p_actual, Color(1.0, 1.0, 1.0, 0.95 * desvanecer), grosor * 0.4)


func _finalizar() -> void:
	set_process(false)
	emit_signal("efecto_terminado")
	queue_free()
