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

## Intensidad máxima de la dilatación del pulso (ej. 0.015 = 1.5% de variación).
@export_range(0.005, 0.08, 0.005) var fuerza_palpitacion: float = 0.018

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

	# Verificamos si existe el área de detección como nodo hijo
	if has_node(nombre_area_deteccion):
		_area_deteccion = get_node(nombre_area_deteccion) as Area2D
		if _area_deteccion:
			_area_deteccion.body_entered.connect(_al_entrar_cuerpo)
			_area_deteccion.body_exited.connect(_al_salir_cuerpo)
	else:
		push_warning("ElementoPrimerPlanoOclusion: No se encontró el nodo hijo '%s' en %s" % [nombre_area_deteccion, name])


## Estimulación temporal del tejido cuando emerge un patógeno (eclosión orgánica)
func animar_impulso_eclosion(amplitud_extra: float = 0.04, duracion: float = 0.4) -> void:
	var tween_impulso = create_tween()
	tween_impulso.set_trans(Tween.TRANS_SINE)
	tween_impulso.set_ease(Tween.EASE_OUT)
	tween_impulso.tween_property(self, "_multiplicador_eclosion", amplitud_extra, duracion * 0.35)
	tween_impulso.tween_property(self, "_multiplicador_eclosion", 0.0, duracion * 0.65)


func _process(delta: float) -> void:
	if habilitar_palpitacion:
		_tiempo_acumulado += delta * velocidad_palpitacion
		# Onda fisiológica unipolar suave: oscila entre 0.0 (estado normal) y 1.0 (dilatación máxima)
		# usando (1.0 - cos(t)) * 0.5 para que comience en 0.0, crezca suavemente y regrese al tamaño normal:
		var pulso: float = (1.0 - cos(_tiempo_acumulado)) * 0.5
		var amplitud_total: float = fuerza_palpitacion + _multiplicador_eclosion
		
		# Variación suave hacia afuera (crece sobre el tamaño original y vuelve a su reposo normal):
		var factor_escala_x: float = 1.0 + (pulso * amplitud_total * 0.7)
		var factor_escala_y: float = 1.0 + (pulso * amplitud_total)
		scale = Vector2(_escala_base.x * factor_escala_x, _escala_base.y * factor_escala_y)

		# Anclaje de posición respecto al centro anatómico para que el tejido palpite
		# expandiéndose hacia el centro de la pantalla desde su base orgánica:
		if centro_pulso != Vector2.ZERO:
			position = _posicion_base + Vector2(
				centro_pulso.x * (1.0 - factor_escala_x),
				centro_pulso.y * (1.0 - factor_escala_y)
			)

		# Sincronizamos la sombra gemela:
		if _sprite_sombra != null and is_instance_valid(_sprite_sombra):
			_sprite_sombra.scale = scale
			_sprite_sombra.position = position + desplazamiento_sombra


## Instancia un sprite gemelo detrás (Z-index menor) con tinte oscuro y desplazamiento
func _crear_sombra_relieve() -> void:
	_sprite_sombra = Sprite2D.new()
	_sprite_sombra.name = "SombraRelieve"
	_sprite_sombra.texture = texture
	_sprite_sombra.centered = centered
	_sprite_sombra.position = position + desplazamiento_sombra
	_sprite_sombra.modulate = color_sombra
	_sprite_sombra.z_as_relative = false
	_sprite_sombra.z_index = z_index - 1

	get_parent().call_deferred("add_child", _sprite_sombra)
	get_parent().call_deferred("move_child", _sprite_sombra, get_index())


## Método disparado cuando cualquier CharacterBody2D entra en el área.
func _al_entrar_cuerpo(cuerpo: Node2D) -> void:
	if _es_entidad_valida(cuerpo):
		_cuerpos_solapados += 1
		if _cuerpos_solapados == 1:
			_transicionar_opacidad(opacidad_oculta)


## Método disparado cuando una entidad abandona el área.
func _al_salir_cuerpo(cuerpo: Node2D) -> void:
	if _es_entidad_valida(cuerpo):
		_cuerpos_solapados = maxi(0, _cuerpos_solapados - 1)
		if _cuerpos_solapados == 0:
			_transicionar_opacidad(opacidad_normal)


func _es_entidad_valida(nodo: Node2D) -> bool:
	return nodo.is_in_group("heroes") or nodo.is_in_group("enemigos") or nodo.is_in_group("player")


func _transicionar_opacidad(alfa_destino: float) -> void:
	if _tween_opacidad and _tween_opacidad.is_valid():
		_tween_opacidad.kill()
	
	_tween_opacidad = create_tween()
	_tween_opacidad.set_trans(Tween.TRANS_SINE)
	_tween_opacidad.set_ease(Tween.EASE_OUT)
	_tween_opacidad.tween_property(self, "modulate:a", alfa_destino, duracion_transicion)
	if _sprite_sombra != null and is_instance_valid(_sprite_sombra):
		var alfa_sombra: float = color_sombra.a * (alfa_destino / opacidad_normal)
		_tween_opacidad.parallel().tween_property(_sprite_sombra, "modulate:a", alfa_sombra, duracion_transicion)
