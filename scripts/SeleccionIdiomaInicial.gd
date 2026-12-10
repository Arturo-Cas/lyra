extends Control

signal idioma_elegido(codigo_idioma: String)

const BANDERA_MX: Texture2D = preload("res://sprites/UI/bandera_mx.svg")
const BANDERA_ESTADOS_UNIDOS: Texture2D = preload("res://sprites/UI/bandera_us.svg")

var _botones_idioma: Array[Button] = []
var _seleccion_confirmada: bool = false


func _ready() -> void:
	_construir_interfaz()


func _construir_interfaz() -> void:
	var fondo := ColorRect.new()
	fondo.name = "Fondo"
	fondo.color = Color(0.0156863, 0.027451, 0.0509804, 1.0)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var centrador := CenterContainer.new()
	centrador.name = "Centrador"
	centrador.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centrador)

	var panel := PanelContainer.new()
	panel.name = "PanelIdioma"
	panel.custom_minimum_size = Vector2(700, 300)
	panel.add_theme_stylebox_override("panel", _crear_estilo_panel())
	centrador.add_child(panel)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	panel.add_child(columna)

	var titulo_es := Label.new()
	titulo_es.text = "ELIGE TU IDIOMA"
	titulo_es.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_es.add_theme_font_size_override("font_size", 28)
	titulo_es.add_theme_color_override("font_color", Color(0.54, 0.91, 1.0))
	columna.add_child(titulo_es)

	var titulo_en := Label.new()
	titulo_en.text = "SELECT YOUR LANGUAGE"
	titulo_en.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_en.add_theme_font_size_override("font_size", 20)
	titulo_en.add_theme_color_override("font_color", Color(0.82, 0.9, 0.97))
	columna.add_child(titulo_en)

	var fila_botones := HBoxContainer.new()
	fila_botones.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_botones.add_theme_constant_override("separation", 24)
	columna.add_child(fila_botones)

	_botones_idioma = [
		_crear_boton_idioma("Español", "es", BANDERA_MX),
		_crear_boton_idioma("English", "en", BANDERA_ESTADOS_UNIDOS)
	]
	for boton in _botones_idioma:
		fila_botones.add_child(boton)

	var nota := Label.new()
	nota.text = "Podrás cambiarlo después en Opciones / You can change it later in Options"
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nota.add_theme_font_size_override("font_size", 14)
	nota.add_theme_color_override("font_color", Color(0.7, 0.77, 0.86))
	columna.add_child(nota)

	for boton in _botones_idioma:
		boton.disabled = true


func habilitar_seleccion() -> void:
	if _seleccion_confirmada:
		return
	for boton in _botones_idioma:
		boton.disabled = false
	_botones_idioma[0].grab_focus()


func _crear_estilo_panel() -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.035, 0.065, 0.12, 0.97)
	estilo.border_color = Color(0.18, 0.68, 0.86, 0.9)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(10)
	estilo.set_content_margin_all(24)
	return estilo


func _crear_boton_idioma(texto: String, codigo_idioma: String, bandera: Texture2D) -> Button:
	var boton := Button.new()
	boton.custom_minimum_size = Vector2(230, 60)
	boton.text = texto
	boton.icon = bandera
	boton.add_theme_font_size_override("font_size", 21)
	boton.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
	boton.add_theme_color_override("font_hover_color", Color.WHITE)
	boton.add_theme_stylebox_override("normal", _crear_estilo_boton(Color(0.07, 0.15, 0.24), Color(0.2, 0.68, 0.82)))
	boton.add_theme_stylebox_override("hover", _crear_estilo_boton(Color(0.09, 0.25, 0.34), Color(0.37, 0.88, 0.95)))
	boton.add_theme_stylebox_override("pressed", _crear_estilo_boton(Color(0.05, 0.31, 0.37), Color(0.62, 0.96, 0.95)))
	boton.pressed.connect(_seleccionar_idioma.bind(codigo_idioma))
	return boton


func _crear_estilo_boton(color_fondo: Color, color_borde: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color_fondo
	estilo.border_color = color_borde
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	estilo.set_content_margin_all(10)
	return estilo


func _seleccionar_idioma(codigo_idioma: String) -> void:
	if _seleccion_confirmada:
		return
	_seleccion_confirmada = true
	for boton in _botones_idioma:
		boton.disabled = true
	idioma_elegido.emit(codigo_idioma)
