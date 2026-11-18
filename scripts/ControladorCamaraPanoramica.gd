extends Camera2D

## Controlador de Cámara Panorámica para Prueba de Nivel
## Permite alternar entre vista normal (combate cercano) y vista panorámica alejada con la tecla P.

@export var posicion_normal: Vector2 = Vector2(1024.0, 828.0)
@export var zoom_normal: Vector2 = Vector2(1.0, 1.0)
@export var posicion_panoramica: Vector2 = Vector2(1024.0, 576.0)
@export var zoom_panoramico: Vector2 = Vector2(0.5625, 0.5625)
@export var duracion_transicion: float = 1.2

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
	es_vista_panoramica = not es_vista_panoramica
	if tween_camara != null and tween_camara.is_valid():
		tween_camara.kill()
	
	tween_camara = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	
	var target_pos: Vector2 = posicion_panoramica if es_vista_panoramica else posicion_normal
	var target_zoom: Vector2 = zoom_panoramico if es_vista_panoramica else zoom_normal
	
	tween_camara.tween_property(self, "position", target_pos, duracion_transicion)
	tween_camara.tween_property(self, "zoom", target_zoom, duracion_transicion)
	
	var modo_texto: String = "ALEJADA (Panorámica)" if es_vista_panoramica else "CERCANA (Combate)"
	print("[CamaraPanoramica] Transicionando cámara a vista: ", modo_texto)
