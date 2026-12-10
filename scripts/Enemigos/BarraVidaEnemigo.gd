extends ProgressBar

const ANCHO_MINIMO: float = 48.0
const ALTO_MINIMO: float = 8.0
const DURACION_ESTELA: float = 0.38
const DEMORA_ESTELA: float = 0.10

# Esta segunda barra queda detrás del valor real para mostrar de forma gradual el daño recién recibido.
var _barra_estela: ProgressBar = null
var _estilo_relleno: StyleBoxFlat = null
var _tween_estela: Tween = null
var _tween_color: Tween = null
var _tween_destello: Tween = null
var _valor_anterior: float = 0.0


func _ready() -> void:
	# Unifica tamaño e interacción de las barras sin depender de estilos distintos en cada escena enemiga.
	show_percentage = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(maxf(custom_minimum_size.x, ANCHO_MINIMO), maxf(custom_minimum_size.y, ALTO_MINIMO))
	size = Vector2(
		maxf(maxf(size.x, custom_minimum_size.x), ANCHO_MINIMO),
		maxf(maxf(size.y, custom_minimum_size.y), ALTO_MINIMO)
	)
	_configurar_estilos()
	_crear_barra_estela()
	_valor_anterior = value
	value_changed.connect(_al_cambiar_vida)
	changed.connect(_sincronizar_rango_estela)
	visibility_changed.connect(_sincronizar_visibilidad_estela)


func _configurar_estilos() -> void:
	# El fondo visible lo dibuja la estela; el relleno frontal cambia entre verde, ámbar y rojo según la vida.
	var fondo_transparente := StyleBoxFlat.new()
	fondo_transparente.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	fondo_transparente.set_corner_radius_all(4)
	add_theme_stylebox_override("background", fondo_transparente)

	_estilo_relleno = StyleBoxFlat.new()
	_estilo_relleno.bg_color = Color(0.78, 0.30, 0.98, 1.0)
	_estilo_relleno.set_corner_radius_all(3)
	_estilo_relleno.shadow_color = Color(0.72, 0.20, 1.0, 0.48)
	_estilo_relleno.shadow_size = 2
	add_theme_stylebox_override("fill", _estilo_relleno)


func _crear_barra_estela() -> void:
	# Se crea un ProgressBar hermano con la misma geometría para que el daño retrasado coincida con el relleno real.
	var padre := get_parent()
	if padre == null:
		return

	_barra_estela = ProgressBar.new()
	_barra_estela.name = "BarraVidaEstela"
	_barra_estela.min_value = min_value
	_barra_estela.max_value = max_value
	_barra_estela.step = step
	_barra_estela.value = value
	_barra_estela.show_percentage = false
	_barra_estela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra_estela.focus_mode = Control.FOCUS_NONE
	_barra_estela.custom_minimum_size = custom_minimum_size
	_barra_estela.anchor_left = anchor_left
	_barra_estela.anchor_top = anchor_top
	_barra_estela.anchor_right = anchor_right
	_barra_estela.anchor_bottom = anchor_bottom
	_barra_estela.offset_left = offset_left
	_barra_estela.offset_top = offset_top
	_barra_estela.offset_right = offset_right
	_barra_estela.offset_bottom = offset_bottom
	_barra_estela.grow_horizontal = grow_horizontal
	_barra_estela.grow_vertical = grow_vertical
	_barra_estela.position = position
	_barra_estela.size = size
	_barra_estela.scale = scale
	_barra_estela.rotation = rotation
	_barra_estela.pivot_offset = pivot_offset
	_barra_estela.z_index = z_index - 1
	_barra_estela.visible = visible

	var estilo_fondo := StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(0.035, 0.055, 0.075, 0.96)
	estilo_fondo.set_corner_radius_all(4)
	estilo_fondo.set_border_width_all(1)
	estilo_fondo.border_color = Color(0.30, 0.40, 0.46, 0.95)
	_barra_estela.add_theme_stylebox_override("background", estilo_fondo)

	var estilo_relleno := StyleBoxFlat.new()
	estilo_relleno.bg_color = Color(1.0, 0.56, 0.18, 0.95)
	estilo_relleno.set_corner_radius_all(3)
	estilo_relleno.shadow_color = Color(1.0, 0.40, 0.12, 0.35)
	estilo_relleno.shadow_size = 1
	_barra_estela.add_theme_stylebox_override("fill", estilo_relleno)

	padre.add_child(_barra_estela)
	padre.move_child(_barra_estela, get_index())


func _al_cambiar_vida(nuevo_valor: float) -> void:
	# Una bajada anima la estela; una curación la sincroniza enseguida para no mostrar daño inexistente.
	_actualizar_color_relleno()
	if _barra_estela == null or not is_instance_valid(_barra_estela):
		_valor_anterior = nuevo_valor
		return

	_sincronizar_rango_estela()
	if nuevo_valor < _valor_anterior:
		_animar_dano(nuevo_valor)
	elif nuevo_valor > _valor_anterior:
		if _tween_estela != null and _tween_estela.is_valid():
			_tween_estela.kill()
		_barra_estela.value = nuevo_valor
	_valor_anterior = nuevo_valor


func _actualizar_color_relleno() -> void:
	# El porcentaje actual determina el color objetivo y el Tween suaviza las transiciones entre estados de salud.
	if _estilo_relleno == null:
		return
	var proporcion: float = value / maxf(1.0, max_value)
	var color_objetivo: Color
	if proporcion <= 0.25:
		color_objetivo = Color(1.0, 0.22, 0.28, 1.0)
	elif proporcion <= 0.55:
		color_objetivo = Color(1.0, 0.68, 0.20, 1.0)
	else:
		color_objetivo = Color(0.78, 0.30, 0.98, 1.0)

	if _tween_color != null and _tween_color.is_valid():
		_tween_color.kill()
	_tween_color = create_tween()
	_tween_color.tween_property(_estilo_relleno, "bg_color", color_objetivo, 0.18)


func _animar_dano(valor_objetivo: float) -> void:
	# La pausa breve y el descenso de la estela resaltan cada impacto sin retrasar la vida real del enemigo.
	if _tween_estela != null and _tween_estela.is_valid():
		_tween_estela.kill()
	_tween_estela = create_tween()
	_tween_estela.tween_interval(DEMORA_ESTELA)
	_tween_estela.tween_property(_barra_estela, "value", valor_objetivo, DURACION_ESTELA).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if _tween_destello != null and _tween_destello.is_valid():
		_tween_destello.kill()
	self_modulate = Color(1.0, 0.72, 0.68, 1.0)
	_tween_destello = create_tween()
	_tween_destello.tween_property(self, "self_modulate", Color.WHITE, 0.20)


func _sincronizar_rango_estela() -> void:
	# Mantiene ambas escalas iguales cuando un enemigo recibe vida máxima adicional durante la partida.
	if _barra_estela == null or not is_instance_valid(_barra_estela):
		return
	_barra_estela.min_value = min_value
	_barra_estela.max_value = max_value
	_barra_estela.step = step


func _sincronizar_visibilidad_estela() -> void:
	# Oculta también la barra secundaria cuando la escena esconde la barra principal.
	if _barra_estela != null and is_instance_valid(_barra_estela):
		_barra_estela.visible = visible
