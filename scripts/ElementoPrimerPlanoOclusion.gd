# ==============================================================================
# SCRIPT DE OCLUSIÓN DE PRIMER PLANO, SOMBRA Y PALPITACIÓN: ElementoPrimerPlanoOclusion.gd
# ==============================================================================
# Este script gestiona la oclusión dinámica de elementos visuales ubicados en el
# primer plano del escenario (Z-Index alto: venas frontales, cúmulos de glóbulos
# y bordes orgánicos), genera automáticamente sombras proyectadas de relieve 3D,
# y permite activar una palpitación orgánica bio-rítmica sutil para masas carnosas.
# ==============================================================================
extends Sprite2D

# --- PARÁMETROS CONFIGURABLES ---
@export_group("Configuración de Oclusión")
## Habilita el cambio de opacidad cuando hay entidades debajo.
@export var habilitar_oclusion: bool = true

## Opacidad mínima cuando hay entidades pasando por debajo (0.0 = invisible, 1.0 = opaco).
@export_range(0.1, 1.0, 0.05) var opacidad_oculta: float = 0.35

## Opacidad normal de reposo cuando no hay entidades debajo.
@export_range(0.1, 1.0, 0.05) var opacidad_normal: float = 1.0

## Duración en segundos de la transición de fundido.
@export var duracion_transicion: float = 0.25

## Nombre del nodo Area2D hijo encargado de la detección.
@export var nombre_area_deteccion: String = "AreaDeteccion"

@export_group("Efecto 3D / Sombra de Relieve")
## Activa la generación de una sombra de caída para resaltar el relieve 3D.
@export var habilitar_sombra: bool = true

## Desplazamiento de la sombra (Vector2 x, y en píxeles).
@export var desplazamiento_sombra: Vector2 = Vector2(0.0, 6.0)

## Color y opacidad de la sombra proyectada.
@export var color_sombra: Color = Color(0.0, 0.0, 0.0, 0.40)

@export_group("Animación Orgánica de Palpitación")
## Activa el latido / respiración celular continua en este órgano.
@export var habilitar_palpitacion: bool = false

## Intensidad máxima de la dilatación del pulso (ej. 0.08 = 8% de variación).
@export_range(0.005, 0.25, 0.005) var fuerza_palpitacion: float = 0.018

## Velocidad o frecuencia del ciclo de palpitación (latidos por segundo).
@export_range(0.5, 4.0, 0.1) var velocidad_palpitacion: float = 1.6

## Centro de anclaje anatómico del pulso en píxeles (si es Vector2.ZERO usa el centro del área).
@export var centro_pulso: Vector2 = Vector2.ZERO

# --- VARIABLES INTERNAS ---
var _cuerpos_solapados: int = 0
var _tween_opacidad: Tween = null
var _area_deteccion: Area2D = null
var _sprite_sombra: Sprite2D = null
var _tiempo_acumulado: float = 0.0
var _escala_base: Vector2 = Vector2.ONE
var _posicion_base: Vector2 = Vector2.ZERO
var _multiplicador_eclosion: float = 0.0


func _ready() -> void:
	_escala_base = scale
	_posicion_base = position

	# Generamos la sombra de profundidad si está habilitada
	if habilitar_sombra and texture != null:
		_crear_sombra_relieve()

	# Verificamos si existe el área de detección como nodo hijo únicamente si la oclusión está activa
	if habilitar_oclusion and has_node(nombre_area_deteccion):
		_area_deteccion = get_node(nombre_area_deteccion) as Area2D
		if _area_deteccion:
			_conectar_senales_area()


func _process(delta: float) -> void:
	if not habilitar_palpitacion:
		return

	_tiempo_acumulado += delta * velocidad_palpitacion
	var pulso: float = sin(_tiempo_acumulado)

	# Deformación anisotrópica suave: dilatación en X y ligera contracción en Y (volumen orgánico constante)
	var factor_x: float = 1.0 + (pulso * fuerza_palpitacion)
	var factor_y: float = 1.0 - (pulso * fuerza_palpitacion * 0.45)

	if _multiplicador_eclosion > 0.001:
		factor_x += _multiplicador_eclosion * 0.18
		factor_y += _multiplicador_eclosion * 0.18

	scale = Vector2(_escala_base.x * factor_x, _escala_base.y * factor_y)

	if _sprite_sombra and is_instance_valid(_sprite_sombra):
		_sprite_sombra.scale = scale


func _crear_sombra_relieve() -> void:
	_sprite_sombra = Sprite2D.new()
	_sprite_sombra.name = "SombraRelieve"
	_sprite_sombra.texture = texture
	_sprite_sombra.centered = centered
	_sprite_sombra.offset = offset
	_sprite_sombra.flip_h = flip_h
	_sprite_sombra.flip_v = flip_v
	_sprite_sombra.position = desplazamiento_sombra
	_sprite_sombra.modulate = color_sombra
	_sprite_sombra.z_index = -1
	_sprite_sombra.show_behind_parent = true
	add_child(_sprite_sombra)


func _conectar_senales_area() -> void:
	if not _area_deteccion.body_entered.is_connected(_al_entrar_cuerpo):
		_area_deteccion.body_entered.connect(_al_entrar_cuerpo)
	if not _area_deteccion.body_exited.is_connected(_al_salir_cuerpo):
		_area_deteccion.body_exited.connect(_al_salir_cuerpo)


func _al_entrar_cuerpo(_cuerpo: Node2D) -> void:
	if not habilitar_oclusion:
		return
	_cuerpos_solapados += 1
	if _cuerpos_solapados == 1:
		_animar_opacidad(opacidad_oculta)


func _al_salir_cuerpo(_cuerpo: Node2D) -> void:
	if not habilitar_oclusion:
		return
	_cuerpos_solapados = max(0, _cuerpos_solapados - 1)
	if _cuerpos_solapados == 0:
		_animar_opacidad(opacidad_normal)


func _animar_opacidad(opacidad_objetivo: float) -> void:
	if _tween_opacidad and _tween_opacidad.is_valid():
		_tween_opacidad.kill()

	_tween_opacidad = create_tween()
	_tween_opacidad.tween_property(self, "modulate:a", opacidad_objetivo, duracion_transicion).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
