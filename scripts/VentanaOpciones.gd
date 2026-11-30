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
