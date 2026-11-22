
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
var esta_destruida: bool = false
var temporizador_regeneracion: float = 0.0
@export var tiempo_reaparecer_isla: float = 12.0 # Segundos antes de regenerarse y reaparecer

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
	if esta_destruida:
		# Si el jefe está en Fase 2 o superior, las islas quedan permanentemente retiradas
		var nodo_jefe = get_tree().current_scene.get_node_or_null("JefeFinalNihil")
		if nodo_jefe != null and "fase_actual" in nodo_jefe and nodo_jefe.fase_actual >= 2:
			return
		
		temporizador_regeneracion -= delta
		if temporizador_regeneracion <= 0.0:
			regenerar_isla()
		return

	tiempo_acumulado += delta * velocidad_flotacion
	var offset_y: float = sin(tiempo_acumulado) * amplitud_flotacion
	position = posicion_actual_base + Vector2(0.0, offset_y)

## Ordena a la isla viajar hacia su posición deseada
func viajar_a_destino() -> void:
	if esta_destruida:
		return
	if tween_viaje != null and tween_viaje.is_valid():
		tween_viaje.kill()
	
	esta_en_destino = true
	tween_viaje = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween_viaje.tween_property(self, "posicion_actual_base", posicion_destino, duracion_viaje)

## Retira la isla permanentemente (por ejemplo al entrar a la fase final del jefe)
func retirar_isla_definitiva() -> void:
	esta_destruida = true
	if tween_viaje != null and tween_viaje.is_valid():
		tween_viaje.kill()
	tween_viaje = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween_viaje.tween_property(self, "position:y", position.y + 350.0, 1.2)
	tween_viaje.tween_property(self, "modulate:a", 0.0, 1.2)
	await tween_viaje.finished
	visible = false

## Simula la destrucción o caída de la isla por el ataque del jefe
func destruir_o_caer() -> void:
	if esta_destruida:
		return
	esta_destruida = true
	temporizador_regeneracion = tiempo_reaparecer_isla
	if tween_viaje != null and tween_viaje.is_valid():
		tween_viaje.kill()
	
	# Si un héroe está parado sobre esta isla, cae al vacío y muere inmediatamente
	_hacer_caer_heroes_encima()
	
	tween_viaje = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# Tiembla y cae hacia el abismo inferior
	var destino_caida: Vector2 = posicion_actual_base + Vector2(randf_range(-40.0, 40.0), 450.0)
	tween_viaje.tween_property(self, "position", destino_caida, 1.2)
	tween_viaje.parallel().tween_property(self, "rotation_degrees", randf_range(-35.0, 35.0), 1.2)
	tween_viaje.parallel().tween_property(self, "modulate:a", 0.0, 1.2)
	await tween_viaje.finished
	visible = false

## Reaparece y se regenera flotando de regreso
func regenerar_isla() -> void:
	# Si ya estamos en la fase final, no regenerar
	var nodo_jefe = get_tree().current_scene.get_node_or_null("JefeFinalNihil")
	if nodo_jefe != null and "fase_actual" in nodo_jefe and nodo_jefe.fase_actual >= 2:
		return
	
	esta_destruida = false
	visible = true
	rotation_degrees = 0.0
	position = posicion_destino + Vector2(0, 300.0)
	modulate.a = 0.0
	posicion_actual_base = posicion_destino
	
	if tween_viaje != null and tween_viaje.is_valid():
		tween_viaje.kill()
	
	print("[Isla] Regenerándose y ascendiendo de regreso a su posición...")
	tween_viaje = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween_viaje.tween_property(self, "position", posicion_destino, 2.0)
	tween_viaje.tween_property(self, "modulate:a", 1.0, 1.8)

## Comprueba si hay héroes en la superficie de la isla para eliminarlos al caer
func _hacer_caer_heroes_encima() -> void:
	var heroes = get_tree().get_nodes_in_group("heroes")
	for h in heroes:
		if is_instance_valid(h) and not h.is_queued_for_deletion():
			# Verificamos si el héroe está situado específicamente sobre esta isla:
			# Coincidencia precisa en X (|dx| <= 70.0) y en la cota superior del suelo de la isla (-35 <= dy <= 20)
			var dx: float = absf(h.global_position.x - global_position.x)
			var dy: float = h.global_position.y - global_position.y
			if dx <= 70.0 and dy >= -35.0 and dy <= 20.0:
				print("[Isla] ¡Héroe ", h.name, " estaba sobre la isla ", name, " al caer! Cayendo al vacío...")
				if h.has_method("caer_al_vacio"):
					h.caer_al_vacio()
				else:
					if "vida_actual" in h:
						h.vida_actual = 0.0
					if h.has_method("recibir_dano"):
						h.recibir_dano(99999.0)
					else:
						h.queue_free()

## Restaura la isla si se reinicia la prueba
func restaurar_isla() -> void:
	esta_destruida = false
	visible = true
	modulate.a = 1.0
	rotation_degrees = 0.0
	position = posicion_actual_base

