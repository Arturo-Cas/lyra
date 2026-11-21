extends Camera2D

## Controlador de Cámara Panorámica para Prueba de Nivel
## Permite alternar entre vista normal (combate cercano) y vista panorámica alejada con la tecla P.
## Notifica a las islas flotantes para que viajen a su destino al ampliar la cámara.

signal vista_cambiada(es_panoramica: bool)

@export var posicion_normal: Vector2 = Vector2(1024.0, 828.0)
@export var zoom_normal: Vector2 = Vector2(1.0, 1.0)
@export var posicion_panoramica: Vector2 = Vector2(1024.0, 576.0)
@export var zoom_panoramico: Vector2 = Vector2(0.5625, 0.5625)
@export var duracion_transicion: float = 1.4

var es_vista_panoramica: bool = false
var tween_camara: Tween

func _ready() -> void:
	position = posicion_normal
	zoom = zoom_normal

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_P:
			alternar_camara()
			get_viewport().set_input_as_handled()

func alternar_camara() -> void:
	fijar_vista_panoramica(not es_vista_panoramica)

func fijar_vista_panoramica(panoramica: bool) -> void:
	es_vista_panoramica = panoramica
	if tween_camara != null and tween_camara.is_valid():
		tween_camara.kill()
	
	tween_camara = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	
	var target_pos: Vector2 = posicion_panoramica if es_vista_panoramica else posicion_normal
	var target_zoom: Vector2 = zoom_panoramico if es_vista_panoramica else zoom_normal
	
	tween_camara.tween_property(self, "position", target_pos, duracion_transicion)
	tween_camara.tween_property(self, "zoom", target_zoom, duracion_transicion)
	
	var modo_texto: String = "ALEJADA (Panorámica)" if es_vista_panoramica else "CERCANA (Combate)"
	print("[CamaraPanoramica] Transicionando cámara a vista: ", modo_texto)
	
	# Notificamos a las islas flotantes
	vista_cambiada.emit(es_vista_panoramica)
	_actualizar_islas_flotantes(es_vista_panoramica)
	
	# Si se abre la cámara panorámica, activamos también el combate del Jefe si sigue en Fase 0
	if es_vista_panoramica:
		var nodo_jefe = get_parent().get_node_or_null("JefeFinalNihil")
		if nodo_jefe != null and nodo_jefe.has_method("activar_fase_combate"):
			nodo_jefe.activar_fase_combate()

func _actualizar_islas_flotantes(panoramica: bool) -> void:
	var nodo_islas = get_parent().get_node_or_null("IslasFlotantes")
	if nodo_islas == null:
		return
	
	for isla in nodo_islas.get_children():
		if panoramica:
			if isla.has_method("viajar_a_destino"):
				isla.viajar_a_destino()
		else:
			if isla.has_method("viajar_a_fuera_pantalla"):
				isla.viajar_a_fuera_pantalla()
