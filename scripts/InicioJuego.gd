extends Control

const DURACION_APARICION_LOGO: float = 1.2
const DURACION_LOGO_INICIAL: float = 0.8
const DURACION_FUNDIDO: float = 0.9
const ESCENA_MENU_PRINCIPAL: PackedScene = preload("res://escenas/SeleccionSesion.tscn")
const ESCENA_SELECTOR_IDIOMA: PackedScene = preload("res://escenas/SeleccionIdiomaInicial.tscn")

@onready var imagen_arranque: Sprite2D = $ImagenArranque

var _transicion_en_curso: bool = false


func _ready() -> void:
	imagen_arranque.modulate.a = 0.0
	call_deferred("_iniciar_presentacion")


func _iniciar_presentacion() -> void:
	var tween_entrada := create_tween()
	tween_entrada.tween_property(imagen_arranque, "modulate:a", 1.0, DURACION_APARICION_LOGO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween_entrada.finished
	await get_tree().create_timer(DURACION_LOGO_INICIAL).timeout
	if not is_inside_tree():
		return

	_transicion_en_curso = true
	if GestorGlobal.selector_idioma_inicial_completado:
		var menu := _instanciar_menu()
		if menu == null:
			_transicion_en_curso = false
			return
		await _transicionar_desde_arranque(menu)
	else:
		var selector := ESCENA_SELECTOR_IDIOMA.instantiate() as Control
		if selector == null:
			push_error("La escena inicial de selección de idioma debe heredar de Control.")
			_transicion_en_curso = false
			return
		if not selector.has_signal("idioma_elegido"):
			push_error("La escena inicial de selección de idioma no expone la señal idioma_elegido.")
			_transicion_en_curso = false
			return
		if not selector.has_method("habilitar_seleccion"):
			push_error("La escena inicial de selección de idioma no permite habilitar sus controles.")
			_transicion_en_curso = false
			return
		var error_conexion: Error = selector.connect("idioma_elegido", _al_elegir_idioma)
		if error_conexion != OK:
			push_error("No se pudo conectar la selección inicial de idioma: %s" % error_string(error_conexion))
			_transicion_en_curso = false
			return

		selector.name = "SelectorIdiomaInicial"
		selector.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		selector.modulate.a = 0.0
		add_child(selector)
		await _transicionar_desde_arranque(selector)
		selector.call("habilitar_seleccion")
	_transicion_en_curso = false


func _instanciar_menu() -> Control:
	var menu := ESCENA_MENU_PRINCIPAL.instantiate() as Control
	if menu == null:
		push_error("La escena del menú principal debe heredar de Control.")
		return null
	menu.name = "MenuPrincipal"
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.modulate.a = 0.0
	return menu


func _transicionar_desde_arranque(destino: Control) -> void:
	add_child(destino)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(imagen_arranque, "modulate:a", 0.0, DURACION_FUNDIDO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(destino, "modulate:a", 1.0, DURACION_FUNDIDO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	imagen_arranque.queue_free()


func _al_elegir_idioma(codigo_idioma: String) -> void:
	if _transicion_en_curso:
		return
	_transicion_en_curso = true
	GestorGlobal.establecer_idioma(codigo_idioma)

	var selector := get_node_or_null("SelectorIdiomaInicial") as Control
	if selector == null:
		push_error("No se encontró la pantalla de selección de idioma para completar la transición.")
		_transicion_en_curso = false
		return
	var menu := _instanciar_menu()
	if menu == null:
		_transicion_en_curso = false
		return
	add_child(menu)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(selector, "modulate:a", 0.0, DURACION_FUNDIDO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(menu, "modulate:a", 1.0, DURACION_FUNDIDO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	selector.queue_free()
	_transicion_en_curso = false
