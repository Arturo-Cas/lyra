extends Control

const RUTA_MENU_INICIO: String = "res://escenas/MenuPrincipal.tscn"
const RUTA_MUSICA_SESIONES: String = "res://Assets/Audio/Musica/SesionesOpciones/sesion_musica_1_bioluminescente.wav"
const RUTA_FRAMES_FONDO: String = "res://sprites/UI/FondoSesiones/frame_%02d.png"
const TOTAL_FRAMES_FONDO: int = 30
const FPS_FONDO: float = 6.0

# Coordenadas normalizadas medidas sobre el fondo 640x360 para que cada tarjeta
# encaje exactamente dentro de los marcos dibujados en la imagen.
const TARJETA_ANCHOR_TOP: float = 124.0 / 360.0
const TARJETA_ANCHOR_BOTTOM: float = 322.0 / 360.0
const TARJETAS_ANCHOR_X: Array = [
	Vector2(64.0 / 640.0, 223.0 / 640.0),
	Vector2(240.0 / 640.0, 399.0 / 640.0),
	Vector2(416.0 / 640.0, 575.0 / 640.0)
]

var _fondo_rect: TextureRect
var _musica_player: AudioStreamPlayer
var _frames_fondo: Array[Texture2D] = []
var _indice_frame: int = 0
var _direccion_frame: int = 1
var _temporizador_fondo: float = 0.0

var _capa_tarjetas: Control
var _paneles_sesion: Array[PanelContainer] = []
var _overlay_confirmar: Control
var _lbl_confirmar_texto: Label
var _overlay_transicion: ColorRect
var _transicionando: bool = false
var _slot_a_borrar: int = -1


func _es_ingles() -> bool:
	return str(GestorGlobal.idioma_actual).begins_with("en")


func _texto(es: String, en: String) -> String:
	return en if _es_ingles() else es


func _estilizar_boton_minimalista(btn: Button, color_acento: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(color_acento.r * 0.14, color_acento.g * 0.14, color_acento.b * 0.14, 0.45)
	normal.border_color = Color(color_acento.r, color_acento.g, color_acento.b, 0.65)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(color_acento.r * 0.28, color_acento.g * 0.28, color_acento.b * 0.28, 0.72)
	hover.border_color = Color(color_acento.r, color_acento.g, color_acento.b, 1.0)
	hover.shadow_color = Color(color_acento.r, color_acento.g, color_acento.b, 0.28)
	hover.shadow_size = 8

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(color_acento.r * 0.42, color_acento.g * 0.42, color_acento.b * 0.42, 0.85)
	pressed.border_color = Color(1.0, 1.0, 1.0, 0.9)

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.08, 0.10, 0.14, 0.22)
	disabled.border_color = Color(0.45, 0.52, 0.58, 0.22)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.50, 0.58, 0.65, 0.55))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.mouse_entered.connect(func():
		if not btn.disabled:
			GestorGlobal.reproducir_sfx_hover()
	)
	btn.pressed.connect(func(): GestorGlobal.reproducir_sfx_click())


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cargar_frames_fondo()
	_construir_interfaz()
	_actualizar_tarjetas()
	_iniciar_musica_sesiones()


func _iniciar_musica_sesiones() -> void:
	if not ResourceLoader.exists(RUTA_MUSICA_SESIONES):
		return
	var stream := load(RUTA_MUSICA_SESIONES) as AudioStream
	if stream == null:
		return
	_musica_player = AudioStreamPlayer.new()
	_musica_player.stream = stream
	_musica_player.volume_db = -4.0
	if AudioServer.get_bus_index("Music") != -1:
		_musica_player.bus = "Music"
	_musica_player.finished.connect(func():
		if is_instance_valid(_musica_player) and not _transicionando:
			_musica_player.play()
	)
	add_child(_musica_player)
	_musica_player.play()


func _process(delta: float) -> void:
	if _frames_fondo.size() <= 1 or _fondo_rect == null:
		return
	_temporizador_fondo += delta
	var duracion_frame: float = 1.0 / FPS_FONDO
	if _temporizador_fondo >= duracion_frame:
		_temporizador_fondo -= duracion_frame
		# Bucle perfecto tipo ping-pong (0 -> 29 -> 0) sin saltos bruscos
		_indice_frame += _direccion_frame
		if _indice_frame >= _frames_fondo.size() - 1:
			_indice_frame = _frames_fondo.size() - 1
			_direccion_frame = -1
		elif _indice_frame <= 0:
			_indice_frame = 0
			_direccion_frame = 1
		_fondo_rect.texture = _frames_fondo[_indice_frame]


func _cargar_frames_fondo() -> void:
	_frames_fondo.clear()
	for i in range(TOTAL_FRAMES_FONDO):
		var ruta: String = RUTA_FRAMES_FONDO % i
		if ResourceLoader.exists(ruta):
			var tex := load(ruta) as Texture2D
			if tex != null:
				_frames_fondo.append(tex)


func _construir_interfaz() -> void:
	# Fondo animado de sesiones
	_fondo_rect = TextureRect.new()
	_fondo_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fondo_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_fondo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _frames_fondo.is_empty():
		_fondo_rect.texture = _frames_fondo[0]
	add_child(_fondo_rect)

	# Encabezado centrado sobre el arco superior del fondo
	var header := VBoxContainer.new()
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.anchor_top = 0.05
	header.anchor_bottom = 0.28
	header.offset_left = 0.0
	header.offset_right = 0.0
	header.offset_top = 0.0
	header.offset_bottom = 0.0
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 4)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(header)

	var subtitulo := Label.new()
	subtitulo.text = _texto("Selecciona una sesión de partida", "Select a game session")
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo.add_theme_font_size_override("font_size", 20)
	subtitulo.add_theme_color_override("font_color", Color(0.90, 0.95, 1.0, 1.0))
	subtitulo.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	subtitulo.add_theme_constant_override("shadow_offset_y", 2)
	header.add_child(subtitulo)

	# Capa posicionada para las 3 tarjetas alineadas a la imagen de fondo
	_capa_tarjetas = Control.new()
	_capa_tarjetas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capa_tarjetas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_capa_tarjetas)

	# Modal personalizado de confirmación para borrar sesión (estilo Inmunis)
	_construir_modal_confirmacion()

	# Capa para animación de transición al iniciar sesión
	_overlay_transicion = ColorRect.new()
	_overlay_transicion.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_transicion.color = Color(0.05, 0.22, 0.26, 0.0)
	_overlay_transicion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_transicion.visible = false
	add_child(_overlay_transicion)


func _construir_modal_confirmacion() -> void:
	_overlay_confirmar = Control.new()
	_overlay_confirmar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_confirmar.visible = false
	add_child(_overlay_confirmar)

	var velo := ColorRect.new()
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.color = Color(0.01, 0.03, 0.06, 0.78)
	_overlay_confirmar.add_child(velo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_confirmar.add_child(centro)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	var estilo_panel := StyleBoxFlat.new()
	estilo_panel.bg_color = Color(0.06, 0.10, 0.15, 0.96)
	estilo_panel.border_color = Color(0.95, 0.32, 0.38, 0.92)
	estilo_panel.set_border_width_all(2)
	estilo_panel.set_corner_radius_all(14)
	estilo_panel.shadow_color = Color(0.95, 0.20, 0.30, 0.30)
	estilo_panel.shadow_size = 18
	estilo_panel.content_margin_left = 28
	estilo_panel.content_margin_right = 28
	estilo_panel.content_margin_top = 24
	estilo_panel.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", estilo_panel)
	centro.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	var lbl_titulo := Label.new()
	lbl_titulo.text = _texto("BORRAR SESIÓN", "DELETE SESSION")
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_font_size_override("font_size", 24)
	lbl_titulo.add_theme_color_override("font_color", Color(1.0, 0.45, 0.48, 1.0))
	vbox.add_child(lbl_titulo)

	_lbl_confirmar_texto = Label.new()
	_lbl_confirmar_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_confirmar_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_confirmar_texto.add_theme_font_size_override("font_size", 17)
	_lbl_confirmar_texto.add_theme_color_override("font_color", Color(0.88, 0.93, 0.97, 1.0))
	vbox.add_child(_lbl_confirmar_texto)

	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 16)
	vbox.add_child(botones)

	var btn_cancelar := Button.new()
	btn_cancelar.text = _texto("Cancelar", "Cancel")
	btn_cancelar.custom_minimum_size = Vector2(150, 42)
	_estilizar_boton_minimalista(btn_cancelar, Color(0.42, 0.88, 0.88, 1.0))
	btn_cancelar.pressed.connect(func():
		_slot_a_borrar = -1
		_overlay_confirmar.visible = false
	)
	botones.add_child(btn_cancelar)

	var btn_borrar := Button.new()
	btn_borrar.text = _texto("Borrar", "Delete")
	btn_borrar.custom_minimum_size = Vector2(150, 42)
	_estilizar_boton_minimalista(btn_borrar, Color(1.0, 0.36, 0.42, 1.0))
	btn_borrar.pressed.connect(_al_confirmar_borrado)
	botones.add_child(btn_borrar)


func _actualizar_tarjetas() -> void:
	for hijo in _capa_tarjetas.get_children():
		hijo.queue_free()
	_paneles_sesion.clear()

	for slot in range(1, GestorGlobal.TOTAL_SESIONES + 1):
		var resumen: Dictionary = GestorGlobal.obtener_resumen_sesion(slot)
		var ocupada: bool = bool(resumen.get("ocupada", false))
		var porcentaje: float = float(resumen.get("porcentaje", 0.0))
		var rango_x: Vector2 = TARJETAS_ANCHOR_X[slot - 1]

		var panel := PanelContainer.new()
		panel.anchor_left = rango_x.x
		panel.anchor_right = rango_x.y
		panel.anchor_top = TARJETA_ANCHOR_TOP
		panel.anchor_bottom = TARJETA_ANCHOR_BOTTOM
		panel.offset_left = 0.0
		panel.offset_right = 0.0
		panel.offset_top = 0.0
		panel.offset_bottom = 0.0

		# Fondo transparente para dejar ver el marco luminoso de la imagen
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color(0.03, 0.08, 0.12, 0.25) if ocupada else Color(0.02, 0.05, 0.08, 0.20)
		estilo.border_color = Color(0.35, 0.90, 0.88, 0.0)
		estilo.set_border_width_all(0)
		estilo.content_margin_left = 20
		estilo.content_margin_right = 20
		estilo.content_margin_top = 24
		estilo.content_margin_bottom = 24
		panel.add_theme_stylebox_override("panel", estilo)
		_capa_tarjetas.add_child(panel)
		_paneles_sesion.append(panel)

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 12)
		panel.add_child(vbox)

		var lbl_titulo := Label.new()
		lbl_titulo.text = _texto("Sesión %d", "Session %d") % slot
		lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_titulo.add_theme_font_size_override("font_size", 24)
		lbl_titulo.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0, 1.0))
		lbl_titulo.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		lbl_titulo.add_theme_constant_override("shadow_offset_y", 2)
		vbox.add_child(lbl_titulo)

		var lbl_estado := Label.new()
		lbl_estado.text = _texto("Vacía", "Empty") if not ocupada else (_texto("Completada", "Completed") if porcentaje >= 100.0 else _texto("En progreso", "In progress"))
		lbl_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_estado.add_theme_font_size_override("font_size", 15)
		lbl_estado.add_theme_color_override(
			"font_color",
			Color(0.70, 0.78, 0.85, 1.0) if not ocupada else Color(0.45, 0.96, 0.72, 1.0)
		)
		lbl_estado.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		lbl_estado.add_theme_constant_override("shadow_offset_y", 1)
		vbox.add_child(lbl_estado)

		var lbl_porcentaje := Label.new()
		lbl_porcentaje.text = "%d%%" % roundi(porcentaje)
		lbl_porcentaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_porcentaje.add_theme_font_size_override("font_size", 42)
		lbl_porcentaje.add_theme_color_override(
			"font_color",
			Color(0.40, 0.96, 0.92, 1.0) if ocupada else Color(0.60, 0.70, 0.78, 1.0)
		)
		lbl_porcentaje.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		lbl_porcentaje.add_theme_constant_override("shadow_offset_y", 2)
		vbox.add_child(lbl_porcentaje)

		var barra := ProgressBar.new()
		barra.min_value = 0.0
		barra.max_value = 100.0
		barra.value = porcentaje
		barra.show_percentage = false
		barra.custom_minimum_size = Vector2(0, 14)
		vbox.add_child(barra)

		var espaciador := Control.new()
		espaciador.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vbox.add_child(espaciador)

		var btn_jugar := Button.new()
		btn_jugar.text = _texto("Continuar", "Continue") if ocupada else _texto("Iniciar partida", "Start game")
		btn_jugar.custom_minimum_size = Vector2(0, 42)
		_estilizar_boton_minimalista(btn_jugar, Color(0.35, 0.94, 0.90, 1.0))
		btn_jugar.pressed.connect(_al_seleccionar_sesion.bind(slot))
		vbox.add_child(btn_jugar)

		var btn_borrar := Button.new()
		btn_borrar.text = _texto("Borrar sesión", "Delete session")
		btn_borrar.disabled = not ocupada
		btn_borrar.custom_minimum_size = Vector2(0, 32)
		_estilizar_boton_minimalista(btn_borrar, Color(1.0, 0.42, 0.46, 1.0))
		btn_borrar.pressed.connect(_al_pedir_borrar_sesion.bind(slot))
		vbox.add_child(btn_borrar)


func _al_seleccionar_sesion(slot: int) -> void:
	if _transicionando:
		return
	_transicionando = true
	GestorGlobal.seleccionar_sesion(slot)

	_overlay_transicion.visible = true
	_overlay_transicion.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_transicion.color = Color(0.18, 0.85, 0.88, 0.0)

	var tw := create_tween().set_parallel(true)
	for i in range(_paneles_sesion.size()):
		var p: PanelContainer = _paneles_sesion[i]
		p.pivot_offset = p.size * 0.5
		if i + 1 == slot:
			tw.tween_property(p, "scale", Vector2(1.12, 1.12), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(p, "modulate", Color(1.35, 1.55, 1.55, 1.0), 0.25)
		else:
			tw.tween_property(p, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tw.tween_property(p, "scale", Vector2(0.92, 0.92), 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	tw.tween_property(_overlay_transicion, "color", Color(0.02, 0.06, 0.10, 1.0), 0.55).set_delay(0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if _musica_player != null and is_instance_valid(_musica_player) and _musica_player.playing:
		tw.tween_property(_musica_player, "volume_db", -40.0, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw.finished
	if _musica_player != null and is_instance_valid(_musica_player):
		_musica_player.stop()
	get_tree().change_scene_to_file(RUTA_MENU_INICIO)


func _al_pedir_borrar_sesion(slot: int) -> void:
	if _transicionando:
		return
	_slot_a_borrar = slot
	_lbl_confirmar_texto.text = _texto(
		"¿Seguro que deseas borrar todo el progreso de la Sesión %d?\nEsta acción no se puede deshacer.",
		"Are you sure you want to delete all progress from Session %d?\nThis action cannot be undone."
	) % slot
	_overlay_confirmar.visible = true


func _al_confirmar_borrado() -> void:
	_overlay_confirmar.visible = false
	if _slot_a_borrar >= 1:
		GestorGlobal.borrar_sesion(_slot_a_borrar)
		_slot_a_borrar = -1
		_actualizar_tarjetas()
