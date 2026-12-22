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

	var tarjeta_datos := find_child("TarjetaDatos", true, false) as Control
	if tarjeta_datos != null:
		tarjeta_datos.visible = false
	if boton_borrar_progreso != null:
		boton_borrar_progreso.visible = false
		boton_borrar_progreso.disabled = true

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

	_preparar_contenedor_secciones()
	_crear_controles_volumen()
	_crear_controles_jugabilidad()
	_crear_controles_idioma()


var _lbl_audio_titulo: Label = null
var _lbl_musica: Label = null
var _lbl_sfx: Label = null
var _lbl_jugabilidad_titulo: Label = null
var _lbl_cam_follow: Label = null
var _lbl_cam_follow_desc: Label = null
var _chk_cam_follow: CheckButton = null
var _lbl_const_sel_surv: Label = null
var _lbl_const_sel_surv_desc: Label = null
var _chk_const_sel_surv: CheckButton = null
var _lbl_const_sel_story: Label = null
var _lbl_const_sel_story_desc: Label = null
var _chk_const_sel_story: CheckButton = null
var _lbl_idioma_titulo: Label = null
var _lbl_idioma_desc: Label = null
var _btn_idioma_es: Button = null
var _btn_idioma_en: Button = null
var _contenedor_secciones: VBoxContainer = null


func _preparar_contenedor_secciones() -> void:
	var centro := get_node_or_null("ContenedorMargen/ContenedorVerticalPrincipal/PanelPrincipal/MargenPanel/CentroContenido")
	if centro == null:
		return
	var tarjeta_datos := centro.get_node_or_null("TarjetaDatos")

	var scroll := ScrollContainer.new()
	scroll.name = "ScrollSecciones"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var margen_centro := centro.get_parent()
	margen_centro.add_child(scroll)

	var center_wrapper := CenterContainer.new()
	center_wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_wrapper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center_wrapper)

	_contenedor_secciones = VBoxContainer.new()
	_contenedor_secciones.name = "VBoxSecciones"
	_contenedor_secciones.add_theme_constant_override("separation", 16)
	center_wrapper.add_child(_contenedor_secciones)

	if tarjeta_datos != null:
		centro.remove_child(tarjeta_datos)
		tarjeta_datos.custom_minimum_size = Vector2(760, 0)
		_contenedor_secciones.add_child(tarjeta_datos)
	centro.queue_free()


func _crear_controles_volumen() -> void:
	var panel_audio := PanelContainer.new()
	panel_audio.name = "PanelAudio"
	panel_audio.custom_minimum_size = Vector2(760, 0)

	var estilo_panel := StyleBoxFlat.new()
	estilo_panel.bg_color = Color(0.05, 0.08, 0.14, 0.92)
	estilo_panel.border_color = Color(0.24, 0.68, 0.92, 0.75)
	estilo_panel.set_border_width_all(2)
	estilo_panel.set_corner_radius_all(8)
	estilo_panel.set_content_margin_all(18)
	panel_audio.add_theme_stylebox_override("panel", estilo_panel)

	if _contenedor_secciones != null:
		_contenedor_secciones.add_child(panel_audio)
		_contenedor_secciones.move_child(panel_audio, 0)
	else:
		add_child(panel_audio)

	var caja := VBoxContainer.new()
	caja.name = "ControlesVolumen"
	caja.add_theme_constant_override("separation", 10)
	panel_audio.add_child(caja)

	_lbl_audio_titulo = Label.new()
	_lbl_audio_titulo.text = tr("opt_audio_title")
	_lbl_audio_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_audio_titulo.add_theme_font_size_override("font_size", 18)
	_lbl_audio_titulo.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	caja.add_child(_lbl_audio_titulo)

	_lbl_musica = _agregar_slider_volumen(caja, "opt_audio_music", GestorGlobal.volumen_musica if GestorGlobal != null else 1.0, func(v: float):
		if GestorGlobal != null and GestorGlobal.has_method("establecer_volumen_musica"):
			GestorGlobal.establecer_volumen_musica(v)
	)
	_lbl_sfx = _agregar_slider_volumen(caja, "opt_audio_sfx", GestorGlobal.volumen_sfx if GestorGlobal != null else 1.0, func(v: float):
		if GestorGlobal != null and GestorGlobal.has_method("establecer_volumen_sfx"):
			GestorGlobal.establecer_volumen_sfx(v)
	)


func _agregar_slider_volumen(contenedor: Control, clave_titulo: String, valor_inicial: float, al_cambiar: Callable) -> Label:
	var lbl := Label.new()
	lbl.text = "%s: %d%%" % [tr(clave_titulo), int(round(valor_inicial * 100.0))]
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
		lbl.text = "%s: %d%%" % [tr(clave_titulo), int(round(nuevo_val * 100.0))]
		al_cambiar.call(nuevo_val)
	)
	contenedor.add_child(slider)
	return lbl


func _crear_controles_jugabilidad() -> void:
	var panel_jug := PanelContainer.new()
	panel_jug.name = "PanelJugabilidad"
	panel_jug.custom_minimum_size = Vector2(760, 0)

	var estilo_panel := StyleBoxFlat.new()
	estilo_panel.bg_color = Color(0.05, 0.08, 0.14, 0.92)
	estilo_panel.border_color = Color(0.24, 0.68, 0.92, 0.75)
	estilo_panel.set_border_width_all(2)
	estilo_panel.set_corner_radius_all(8)
	estilo_panel.set_content_margin_all(18)
	panel_jug.add_theme_stylebox_override("panel", estilo_panel)

	if _contenedor_secciones != null:
		_contenedor_secciones.add_child(panel_jug)
		_contenedor_secciones.move_child(panel_jug, 1)
	else:
		add_child(panel_jug)

	var caja := VBoxContainer.new()
	caja.name = "ControlesJugabilidad"
	caja.add_theme_constant_override("separation", 12)
	panel_jug.add_child(caja)

	_lbl_jugabilidad_titulo = Label.new()
	_lbl_jugabilidad_titulo.text = tr("opt_gameplay_title")
	_lbl_jugabilidad_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_jugabilidad_titulo.add_theme_font_size_override("font_size", 18)
	_lbl_jugabilidad_titulo.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	caja.add_child(_lbl_jugabilidad_titulo)

	var cam_on: bool = GestorGlobal.camara_seguimiento_multiple if GestorGlobal != null else false
	var sel_surv_on: bool = GestorGlobal.seleccion_constante_supervivencia if GestorGlobal != null else false
	var sel_story_on: bool = GestorGlobal.seleccion_constante_historia if GestorGlobal != null else false

	var fila_cam := _crear_fila_switch_opcion(caja, "opt_cam_follow_squad", "opt_cam_follow_desc", cam_on, func(activo: bool):
		_al_click_sfx()
		if GestorGlobal != null and GestorGlobal.has_method("establecer_camara_seguimiento_multiple"):
			GestorGlobal.establecer_camara_seguimiento_multiple(activo)
	)
	_lbl_cam_follow = fila_cam[0]
	_lbl_cam_follow_desc = fila_cam[1]
	_chk_cam_follow = fila_cam[2]

	var fila_sel_surv := _crear_fila_switch_opcion(caja, "opt_const_sel_surv", "opt_const_sel_desc", sel_surv_on, func(activo: bool):
		_al_click_sfx()
		if GestorGlobal != null and GestorGlobal.has_method("establecer_seleccion_constante_supervivencia"):
			GestorGlobal.establecer_seleccion_constante_supervivencia(activo)
	)
	_lbl_const_sel_surv = fila_sel_surv[0]
	_lbl_const_sel_surv_desc = fila_sel_surv[1]
	_chk_const_sel_surv = fila_sel_surv[2]

	var fila_sel_story := _crear_fila_switch_opcion(caja, "opt_const_sel_story", "opt_const_sel_desc", sel_story_on, func(activo: bool):
		_al_click_sfx()
		if GestorGlobal != null and GestorGlobal.has_method("establecer_seleccion_constante_historia"):
			GestorGlobal.establecer_seleccion_constante_historia(activo)
	)
	_lbl_const_sel_story = fila_sel_story[0]
	_lbl_const_sel_story_desc = fila_sel_story[1]
	_chk_const_sel_story = fila_sel_story[2]


func _crear_fila_switch_opcion(contenedor: Control, clave_titulo: String, clave_desc: String, estado_inicial: bool, al_cambiar: Callable) -> Array:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	contenedor.add_child(hbox)

	var vb_txt := VBoxContainer.new()
	vb_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb_txt.add_theme_constant_override("separation", 2)
	hbox.add_child(vb_txt)

	var lbl_t := Label.new()
	lbl_t.text = tr(clave_titulo)
	lbl_t.add_theme_font_size_override("font_size", 15)
	lbl_t.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	vb_txt.add_child(lbl_t)

	var lbl_d := Label.new()
	lbl_d.text = tr(clave_desc)
	lbl_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_d.add_theme_font_size_override("font_size", 12)
	lbl_d.add_theme_color_override("font_color", Color(0.72, 0.80, 0.90))
	vb_txt.add_child(lbl_d)

	var chk := CheckButton.new()
	chk.focus_mode = Control.FOCUS_NONE
	chk.button_pressed = estado_inicial
	chk.text = tr("opt_switch_on") if estado_inicial else tr("opt_switch_off")
	chk.add_theme_font_size_override("font_size", 13)
	chk.mouse_entered.connect(_al_hover_sfx)
	chk.toggled.connect(func(activo: bool):
		chk.text = tr("opt_switch_on") if activo else tr("opt_switch_off")
		al_cambiar.call(activo)
	)
	hbox.add_child(chk)
	return [lbl_t, lbl_d, chk]


func _crear_controles_idioma() -> void:
	var panel_idioma := PanelContainer.new()
	panel_idioma.name = "PanelIdioma"
	panel_idioma.custom_minimum_size = Vector2(760, 0)

	var estilo_panel := StyleBoxFlat.new()
	estilo_panel.bg_color = Color(0.05, 0.08, 0.14, 0.92)
	estilo_panel.border_color = Color(0.24, 0.68, 0.92, 0.75)
	estilo_panel.set_border_width_all(2)
	estilo_panel.set_corner_radius_all(8)
	estilo_panel.set_content_margin_all(16)
	panel_idioma.add_theme_stylebox_override("panel", estilo_panel)

	if _contenedor_secciones != null:
		_contenedor_secciones.add_child(panel_idioma)
		_contenedor_secciones.move_child(panel_idioma, 2)
	else:
		add_child(panel_idioma)

	var caja := VBoxContainer.new()
	caja.name = "ControlesIdioma"
	caja.add_theme_constant_override("separation", 10)
	panel_idioma.add_child(caja)

	_lbl_idioma_titulo = Label.new()
	_lbl_idioma_titulo.text = tr("opt_lang_title")
	_lbl_idioma_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_idioma_titulo.add_theme_font_size_override("font_size", 18)
	_lbl_idioma_titulo.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	caja.add_child(_lbl_idioma_titulo)

	_lbl_idioma_desc = Label.new()
	_lbl_idioma_desc.text = tr("opt_lang_label")
	_lbl_idioma_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_idioma_desc.add_theme_font_size_override("font_size", 14)
	_lbl_idioma_desc.add_theme_color_override("font_color", Color(0.84, 0.88, 0.95))
	caja.add_child(_lbl_idioma_desc)

	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 20)
	caja.add_child(fila)

	_btn_idioma_es = Button.new()
	_btn_idioma_es.custom_minimum_size = Vector2(190, 42)
	_btn_idioma_es.text = tr("opt_lang_es")
	if ResourceLoader.exists("res://sprites/UI/bandera_mx.svg"):
		_btn_idioma_es.icon = load("res://sprites/UI/bandera_mx.svg")
	_btn_idioma_es.pressed.connect(func(): _al_seleccionar_idioma("es"))
	_btn_idioma_es.mouse_entered.connect(_al_hover_sfx)
	fila.add_child(_btn_idioma_es)

	_btn_idioma_en = Button.new()
	_btn_idioma_en.custom_minimum_size = Vector2(190, 42)
	_btn_idioma_en.text = tr("opt_lang_en")
	if ResourceLoader.exists("res://sprites/UI/bandera_us.svg"):
		_btn_idioma_en.icon = load("res://sprites/UI/bandera_us.svg")
	_btn_idioma_en.pressed.connect(func(): _al_seleccionar_idioma("en"))
	_btn_idioma_en.mouse_entered.connect(_al_hover_sfx)
	fila.add_child(_btn_idioma_en)

	_actualizar_estilos_botones_idioma()


func _al_seleccionar_idioma(codigo_idioma: String) -> void:
	_al_click_sfx()
	if GestorGlobal != null and GestorGlobal.has_method("establecer_idioma"):
		GestorGlobal.establecer_idioma(codigo_idioma)
	else:
		TranslationServer.set_locale(codigo_idioma)
	_actualizar_textos_dinamicos()
	_actualizar_estilos_botones_idioma()


func _actualizar_estilos_botones_idioma() -> void:
	var es_ingles: bool = TranslationServer.get_locale().begins_with("en")
	if _btn_idioma_es != null:
		_aplicar_estilo_boton(_btn_idioma_es, Color(0.25, 0.85, 0.98) if not es_ingles else Color(0.35, 0.45, 0.58))
	if _btn_idioma_en != null:
		_aplicar_estilo_boton(_btn_idioma_en, Color(0.25, 0.85, 0.98) if es_ingles else Color(0.35, 0.45, 0.58))


func _actualizar_textos_dinamicos() -> void:
	if _lbl_audio_titulo != null:
		_lbl_audio_titulo.text = tr("opt_audio_title")
	if _lbl_musica != null:
		var vol_m: float = GestorGlobal.volumen_musica if GestorGlobal != null else 1.0
		_lbl_musica.text = "%s: %d%%" % [tr("opt_audio_music"), int(round(vol_m * 100.0))]
	if _lbl_sfx != null:
		var vol_s: float = GestorGlobal.volumen_sfx if GestorGlobal != null else 1.0
		_lbl_sfx.text = "%s: %d%%" % [tr("opt_audio_sfx"), int(round(vol_s * 100.0))]
	if _lbl_idioma_titulo != null:
		_lbl_idioma_titulo.text = tr("opt_lang_title")
	if _lbl_idioma_desc != null:
		_lbl_idioma_desc.text = tr("opt_lang_label")
	if _lbl_jugabilidad_titulo != null:
		_lbl_jugabilidad_titulo.text = tr("opt_gameplay_title")
	if _lbl_cam_follow != null:
		_lbl_cam_follow.text = tr("opt_cam_follow_squad")
	if _lbl_cam_follow_desc != null:
		_lbl_cam_follow_desc.text = tr("opt_cam_follow_desc")
	if _chk_cam_follow != null:
		_chk_cam_follow.text = tr("opt_switch_on") if _chk_cam_follow.button_pressed else tr("opt_switch_off")
	if _lbl_const_sel_surv != null:
		_lbl_const_sel_surv.text = tr("opt_const_sel_surv")
	if _lbl_const_sel_surv_desc != null:
		_lbl_const_sel_surv_desc.text = tr("opt_const_sel_desc")
	if _chk_const_sel_surv != null:
		_chk_const_sel_surv.text = tr("opt_switch_on") if _chk_const_sel_surv.button_pressed else tr("opt_switch_off")
	if _lbl_const_sel_story != null:
		_lbl_const_sel_story.text = tr("opt_const_sel_story")
	if _lbl_const_sel_story_desc != null:
		_lbl_const_sel_story_desc.text = tr("opt_const_sel_desc")
	if _chk_const_sel_story != null:
		_chk_const_sel_story.text = tr("opt_switch_on") if _chk_const_sel_story.button_pressed else tr("opt_switch_off")
	if _btn_idioma_es != null:
		_btn_idioma_es.text = tr("opt_lang_es")
	if _btn_idioma_en != null:
		_btn_idioma_en.text = tr("opt_lang_en")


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
		etiqueta_estado_borrado.text = tr("opt_progress_status_deleted")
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
