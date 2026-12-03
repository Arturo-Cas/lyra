# VentanaOpciones.gd
# Qué hace: Controla la pantalla de Opciones con la misma estética que VentanaHeroes.
# Para qué sirve: Ofrecer la opción segura (con doble confirmación) de borrar todo el progreso del juego.
# Cómo funciona: Conecta el botón de volver al menú principal y el flujo de confirmación para limpiar GestorGlobal y GlobalInventory.
extends Control

const RUTA_MENU_PRINCIPAL: String = "res://escenas/MenuPrincipal.tscn"

@onready var boton_volver: Button = %BotonVolver
@onready var boton_borrar_progreso: Button = %BotonBorrarProgreso
@onready var etiqueta_estado_borrado: Label = %EtiquetaEstadoBorrado
@onready var overlay_confirmar: ColorRect = %OverlayConfirmarBorrado
@onready var boton_cancelar_borrado: Button = %BotonCancelarBorrado
@onready var boton_confirmar_borrado: Button = %BotonConfirmarBorrado


func _ready() -> void:
	if boton_volver != null:
		boton_volver.pressed.connect(_al_pulsar_volver)
		boton_volver.mouse_entered.connect(_al_hover_sfx)

	if boton_borrar_progreso != null:
		_aplicar_estilo_boton(boton_borrar_progreso, Color(0.95, 0.30, 0.34, 1.0))
		boton_borrar_progreso.pressed.connect(_al_pulsar_borrar_progreso)
		boton_borrar_progreso.mouse_entered.connect(_al_hover_sfx)

	if boton_cancelar_borrado != null:
		_aplicar_estilo_boton(boton_cancelar_borrado, Color(0.35, 0.72, 0.92, 1.0))
		boton_cancelar_borrado.pressed.connect(_al_cancelar_borrado)
		boton_cancelar_borrado.mouse_entered.connect(_al_hover_sfx)

	if boton_confirmar_borrado != null:
		_aplicar_estilo_boton(boton_confirmar_borrado, Color(0.96, 0.25, 0.28, 1.0))
		boton_confirmar_borrado.pressed.connect(_al_confirmar_borrado_definitivo)
		boton_confirmar_borrado.mouse_entered.connect(_al_hover_sfx)

	if overlay_confirmar != null:
		overlay_confirmar.visible = false
	if etiqueta_estado_borrado != null:
		etiqueta_estado_borrado.visible = false

	if GestorGlobal != null and GestorGlobal.has_method("iniciar_musica_menus"):
		GestorGlobal.iniciar_musica_menus()

	_crear_controles_volumen()


func _crear_controles_volumen() -> void:
	var panel_audio := PanelContainer.new()
	panel_audio.name = "PanelAudio"
	panel_audio.custom_minimum_size = Vector2(820, 145)
	panel_audio.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel_audio.offset_left = -410
	panel_audio.offset_right = 410
	panel_audio.offset_top = 108
	panel_audio.offset_bottom = 253

	if boton_borrar_progreso != null:
		var panel_prog: Control = boton_borrar_progreso.get_parent().get_parent() as Control
		if panel_prog != null:
			panel_prog.position.y += 75

	var estilo_panel := StyleBoxFlat.new()
	estilo_panel.bg_color = Color(0.05, 0.08, 0.14, 0.92)
	estilo_panel.border_color = Color(0.24, 0.68, 0.92, 0.75)
	estilo_panel.set_border_width_all(2)
	estilo_panel.set_corner_radius_all(8)
	estilo_panel.set_content_margin_all(18)
	panel_audio.add_theme_stylebox_override("panel", estilo_panel)
	add_child(panel_audio)

	var caja := VBoxContainer.new()
	caja.name = "ControlesVolumen"
	caja.add_theme_constant_override("separation", 10)
	panel_audio.add_child(caja)

	var lbl_sec := Label.new()
	lbl_sec.text = "AUDIO"
	lbl_sec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sec.add_theme_font_size_override("font_size", 18)
	lbl_sec.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	caja.add_child(lbl_sec)

	_agregar_slider_volumen(caja, "Volumen de Música", GestorGlobal.volumen_musica if GestorGlobal != null else 1.0, func(v: float):
		if GestorGlobal != null and GestorGlobal.has_method("establecer_volumen_musica"):
			GestorGlobal.establecer_volumen_musica(v)
	)
	_agregar_slider_volumen(caja, "Sonidos de Combate", GestorGlobal.volumen_sfx if GestorGlobal != null else 1.0, func(v: float):
		if GestorGlobal != null and GestorGlobal.has_method("establecer_volumen_sfx"):
			GestorGlobal.establecer_volumen_sfx(v)
	)


func _agregar_slider_volumen(contenedor: Control, titulo: String, valor_inicial: float, al_cambiar: Callable) -> void:
	var lbl := Label.new()
	lbl.text = "%s: %d%%" % [titulo, int(round(valor_inicial * 100.0))]
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	contenedor.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = valor_inicial
	slider.custom_minimum_size = Vector2(760, 22)

	var estilo_fondo := StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(0.08, 0.12, 0.18, 0.95)
	estilo_fondo.border_color = Color(0.20, 0.45, 0.65, 0.65)
	estilo_fondo.set_border_width_all(1)
	estilo_fondo.set_corner_radius_all(4)
	estilo_fondo.content_margin_top = 4
	estilo_fondo.content_margin_bottom = 4
	slider.add_theme_stylebox_override("slider", estilo_fondo)

	var estilo_fill := StyleBoxFlat.new()
	estilo_fill.bg_color = Color(0.22, 0.82, 0.96, 0.95)
	estilo_fill.set_corner_radius_all(4)
	slider.add_theme_stylebox_override("grabber_area", estilo_fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", estilo_fill)

	slider.value_changed.connect(func(nuevo_val: float):
		lbl.text = "%s: %d%%" % [titulo, int(round(nuevo_val * 100.0))]
		al_cambiar.call(nuevo_val)
	)
	contenedor.add_child(slider)


func _al_hover_sfx() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_hover"):
		GestorGlobal.reproducir_sfx_hover()


func _al_click_sfx() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
		GestorGlobal.reproducir_sfx_click()


func _al_pulsar_volver() -> void:
	_al_click_sfx()
	if ResourceLoader.exists(RUTA_MENU_PRINCIPAL):
		get_tree().change_scene_to_file(RUTA_MENU_PRINCIPAL)


func _al_pulsar_borrar_progreso() -> void:
	_al_click_sfx()
	if overlay_confirmar != null:
		overlay_confirmar.visible = true


func _al_cancelar_borrado() -> void:
	_al_click_sfx()
	if overlay_confirmar != null:
		overlay_confirmar.visible = false


func _al_confirmar_borrado_definitivo() -> void:
	_al_click_sfx()
	if GestorGlobal != null and GestorGlobal.has_method("borrar_todo_el_progreso"):
		GestorGlobal.borrar_todo_el_progreso()
	if GlobalInventory != null and GlobalInventory.has_method("borrar_todo_el_inventario"):
		GlobalInventory.borrar_todo_el_inventario()

	if overlay_confirmar != null:
		overlay_confirmar.visible = false
	if etiqueta_estado_borrado != null:
		etiqueta_estado_borrado.text = "✓ Todo el progreso ha sido borrado correctamente."
		etiqueta_estado_borrado.visible = true


func _aplicar_estilo_boton(btn: Button, color_acento: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))

	var crear_caja := func(fondo: Color, borde: Color) -> StyleBoxFlat:
		var st := StyleBoxFlat.new()
		st.bg_color = fondo
		st.border_color = borde
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		st.content_margin_left = 18.0
		st.content_margin_right = 18.0
		st.content_margin_top = 8.0
		st.content_margin_bottom = 8.0
		return st

	btn.add_theme_stylebox_override("normal", crear_caja.call(color_acento.darkened(0.70), color_acento))
	btn.add_theme_stylebox_override("hover", crear_caja.call(color_acento.darkened(0.45), color_acento.lightened(0.30)))
	btn.add_theme_stylebox_override("pressed", crear_caja.call(color_acento.darkened(0.80), Color.WHITE))
