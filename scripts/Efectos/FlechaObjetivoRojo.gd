# ==============================================================================
# INDICADOR VISUAL DE OBJETIVO PRIORITARIO: FlechaObjetivoRojo.gd
# ==============================================================================
# Flecha roja sutil suspendida por encima del enemigo u objetivo seleccionado
# manualmente por el jugador.
# - Apunta hacia abajo directamente al enemigo.
# - Animación procedural de vaivén (sube y baja flotando sutilmente).
# - Se dibuja con CanvasItem/Line2D o polígono nítido y brillante.
# ==============================================================================
class_name FlechaObjetivoRojo
extends Node2D

@export var altura_base: float = -42.0
@export var amplitud_flotacion: float = 5.0
@export var velocidad_flotacion: float = 5.5

var linea_tallo: Line2D = null
var punta_flecha: Polygon2D = null
var linea_punta: Line2D = null

func _ready() -> void:
	z_index = 10
	_construir_flecha()
	position = Vector2(0.0, altura_base)

func configurar_altura(nueva_altura: float) -> void:
	altura_base = nueva_altura
	position = Vector2(0.0, altura_base)

func _construir_flecha() -> void:
	# Tallo vertical de la flecha
	linea_tallo = Line2D.new()
	linea_tallo.name = "Tallo"
	linea_tallo.width = 3.0
	linea_tallo.default_color = Color(1.0, 0.2, 0.25, 0.95)
	linea_tallo.points = PackedVector2Array([Vector2(0.0, -18.0), Vector2(0.0, -5.0)])
	add_child(linea_tallo)

	# Cabeza triangular apuntando hacia abajo
	punta_flecha = Polygon2D.new()
	punta_flecha.name = "Punta"
	punta_flecha.color = Color(1.0, 0.15, 0.2, 0.95)
	var vertices: PackedVector2Array = PackedVector2Array([
		Vector2(-6.5, -6.0),
		Vector2(6.5, -6.0),
		Vector2(0.0, 0.0)
	])
	punta_flecha.polygon = vertices
	add_child(punta_flecha)

	# Borde nítido para la punta
	linea_punta = Line2D.new()
	linea_punta.name = "BordePunta"
	linea_punta.width = 1.5
	linea_punta.default_color = Color(1.2, 0.4, 0.4, 1.0)
	linea_punta.points = PackedVector2Array([
		Vector2(-6.5, -6.0),
		Vector2(0.0, 0.0),
		Vector2(6.5, -6.0),
		Vector2(-6.5, -6.0)
	])
	add_child(linea_punta)

func _process(delta: float) -> void:
	if not visible:
		return
	var tiempo: float = Time.get_ticks_msec() * 0.001
	var offset_y: float = sin(tiempo * velocidad_flotacion) * amplitud_flotacion
	position.y = altura_base + offset_y
