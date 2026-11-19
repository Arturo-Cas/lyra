extends Node2D

## Plataforma móvil / flotante para prueba
## Permite un balanceo flotante suave y visual para las islas,
## así como un viaje de aproximación desde fuera de la pantalla al activar la cámara panorámica.

@export var amplitud_flotacion: float = 2.0
@export var velocidad_flotacion: float = 1.4
@export var desfase_tiempo: float = 0.0

## Posición objetivo deseada (en el camino vertical conectado al piso)
@export var posicion_destino: Vector2 = Vector2.ZERO

## Posición de inicio fuera de pantalla (antes de alejar la cámara)
@export var posicion_fuera_pantalla: Vector2 = Vector2.ZERO

## Tiempo en segundos del viaje de entrada
@export var duracion_viaje: float = 1.8

var posicion_actual_base: Vector2
var tiempo_acumulado: float = 0.0
var tween_viaje: Tween = null
var esta_en_destino: bool = false

func _ready() -> void:
	if posicion_destino == Vector2.ZERO:
		posicion_destino = position
	
	# Si se definió posición inicial fuera de pantalla, comenzamos allí
	if posicion_fuera_pantalla != Vector2.ZERO:
		posicion_actual_base = posicion_fuera_pantalla
		position = posicion_fuera_pantalla
	else:
		posicion_actual_base = posicion_destino
		position = posicion_destino
	
	tiempo_acumulado = desfase_tiempo

func _physics_process(delta: float) -> void:
	tiempo_acumulado += delta * velocidad_flotacion
	var offset_y: float = sin(tiempo_acumulado) * amplitud_flotacion
	position = posicion_actual_base + Vector2(0.0, offset_y)

## Ordena a la isla viajar hacia su posición deseada
func viajar_a_destino() -> void:
	if tween_viaje != null and tween_viaje.is_valid():
		tween_viaje.kill()
	
	esta_en_destino = true
	tween_viaje = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween_viaje.tween_property(self, "posicion_actual_base", posicion_destino, duracion_viaje)

## Ordena a la isla retirarse fuera de la vista
func viajar_a_fuera_pantalla() -> void:
	if posicion_fuera_pantalla == Vector2.ZERO:
		return
	if tween_viaje != null and tween_viaje.is_valid():
		tween_viaje.kill()
	
	esta_en_destino = false
	tween_viaje = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween_viaje.tween_property(self, "posicion_actual_base", posicion_fuera_pantalla, duracion_viaje * 0.8)
