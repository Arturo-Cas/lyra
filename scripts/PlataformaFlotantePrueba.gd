extends Node2D

## Plataforma móvil / flotante para prueba
## Permite un balanceo flotante suave y visual para las islas

@export var amplitud_flotacion: float = 12.0
@export var velocidad_flotacion: float = 1.8
@export var desfase_tiempo: float = 0.0

var posicion_base: Vector2
var tiempo_acumulado: float = 0.0

func _ready() -> void:
	posicion_base = position
	tiempo_acumulado = desfase_tiempo

func _physics_process(delta: float) -> void:
	tiempo_acumulado += delta * velocidad_flotacion
	var offset_y: float = sin(tiempo_acumulado) * amplitud_flotacion
	position = posicion_base + Vector2(0.0, offset_y)
