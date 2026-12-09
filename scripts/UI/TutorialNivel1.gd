extends CanvasLayer
class_name TutorialNivel1

## ==============================================================================
## TUTORIAL SPOTLIGHT NIVEL 1 (TutorialNivel1.gd)
## ==============================================================================
## Oscurece la pantalla dejando un recuadro iluminado sin opacidad sobre:
## 1. El botón/tarjeta de Aura (para seleccionarla).
## 2. Una zona del suelo en el mapa (para moverla).
## 3. Los botones de habilidades de Aura (para usar una habilidad).
## Dibuja una línea desde el recuadro iluminado hasta un cuadro de texto explicativo,
## adaptando el mensaje automáticamente a PC o Móvil.
## ==============================================================================

signal tutorial_finalizado

enum Paso {
	SELECCIONAR_HEROE,
	MOVER_HEROE,
	USAR_HABILIDAD,
	SELECCIONAR_ENEMIGO,
	USAR_FRENESI,
	COMPLETADO
}

var _paso_actual: Paso = Paso.SELECCIONAR_HEROE
var _nivel: Node = null
var _enemigo_objetivo: Node2D = null
var _es_movil: bool = false
var _rect_objetivo_pantalla: Rect2 = Rect2()
var _cooldown_paso: float = 0.0

@onready var overlay_oscuro: ColorRect = $OverlayOscuro
@onready var linea_indicadora: Line2D = $LineaIndicadora
@onready var panel_texto: Panel = $PanelTexto
@onready var lbl_instruccion: Label = $PanelTexto/LblInstruccion


func _ready() -> void:
	layer = 95
	_es_movil = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")


func iniciar_tutorial(nivel_ref: Node) -> void:
	_nivel = nivel_ref
	_paso_actual = Paso.SELECCIONAR_HEROE
	_cooldown_paso = 0.25
	_establecer_habilidades_phagos_activas(false)
	_actualizar_paso_visual()


func iniciar_tutorial_objetivo(nivel_ref: Node, enemigo_objetivo: Node2D) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_nivel = nivel_ref
	_enemigo_objetivo = enemigo_objetivo
	_paso_actual = Paso.SELECCIONAR_ENEMIGO
	_cooldown_paso = 0.25
	_actualizar_paso_visual()


func iniciar_tutorial_frenesi(nivel_ref: Node) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_nivel = nivel_ref
	_paso_actual = Paso.USAR_FRENESI
	_cooldown_paso = 0.25
	if _nivel != null:
		var ui = _nivel.get_node_or_null("InterfazBatalla")
		if ui != null and ui.has_signal("frenesi_celular_solicitado"):
			if not ui.is_connected("frenesi_celular_solicitado", _al_solicitar_frenesi_tutorial):
				ui.connect("frenesi_celular_solicitado", _al_solicitar_frenesi_tutorial)
	await get_tree().process_frame
	if is_instance_valid(self) and _paso_actual == Paso.USAR_FRENESI:
		_actualizar_paso_visual()


func _process(delta: float) -> void:
	if _paso_actual == Paso.COMPLETADO or _nivel == null:
		return

	if _cooldown_paso > 0.0:
		_cooldown_paso -= delta
		return

	match _paso_actual:
		Paso.SELECCIONAR_HEROE:
			if "heroe_seleccionado" in _nivel and "ranuras_escuadron" in _nivel:
				if _nivel.ranuras_escuadron.size() > 1 and _nivel.heroe_seleccionado == _nivel.ranuras_escuadron[1] and _nivel.heroe_seleccionado != null:
					_avanzar_a_paso(Paso.MOVER_HEROE)

		Paso.MOVER_HEROE:
			if Input.is_action_just_pressed("ui_accept"):
				_avanzar_a_paso(Paso.USAR_HABILIDAD)

		Paso.USAR_HABILIDAD:
			pass

		Paso.USAR_FRENESI:
			if _esta_menu_pausa_abierto():
				return
			var tam_p: Vector2 = get_viewport().get_visible_rect().size
			var nuevo_rect: Rect2 = _obtener_rect_frenesi(tam_p)
			if not nuevo_rect.is_equal_approx(_rect_objetivo_pantalla):
				_actualizar_paso_visual()
			if Input.is_key_pressed(KEY_R):
				_activar_frenesi_desde_tutorial()
			elif "_frenesi_en_curso" in _nivel and bool(_nivel.get("_frenesi_en_curso")):
				_finalizar_tutorial()


func _input(event: InputEvent) -> void:
	if _paso_actual == Paso.COMPLETADO or _cooldown_paso > 0.0:
		return
	if _esta_menu_pausa_abierto():
		return

	if _paso_actual != Paso.USAR_HABILIDAD and event is InputEventKey and event.pressed:
		if event.keycode == KEY_W or event.keycode == KEY_S:
			get_viewport().set_input_as_handled()
			return

	var es_clic_o_toque: bool = (
		(event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or
		(event is InputEventScreenTouch and event.pressed)
	)

	if _paso_actual == Paso.MOVER_HEROE and es_clic_o_toque:
		var pos_pantalla: Vector2 = event.position
		if _rect_objetivo_pantalla.has_point(pos_pantalla):
			_avanzar_a_paso(Paso.USAR_HABILIDAD)

	elif _paso_actual == Paso.USAR_HABILIDAD:
		if es_clic_o_toque and _rect_objetivo_pantalla.has_point(event.position):
			_finalizar_tutorial()
		elif event is InputEventKey and event.pressed and (event.keycode == KEY_W or event.keycode == KEY_S or event.keycode == KEY_SPACE):
			_finalizar_tutorial()

	elif _paso_actual == Paso.SELECCIONAR_ENEMIGO:
		if es_clic_o_toque and _rect_objetivo_pantalla.has_point(event.position):
			_finalizar_tutorial()
		elif event.is_action_pressed("ui_accept"):
			_finalizar_tutorial()

	elif _paso_actual == Paso.USAR_FRENESI:
		if es_clic_o_toque and _rect_objetivo_pantalla.has_point(event.position):
			get_viewport().set_input_as_handled()
			var gestor = get_node_or_null("/root/GestorGlobal")
			if gestor != null and gestor.has_method("reproducir_sfx_click"):
				gestor.reproducir_sfx_click()
			_activar_frenesi_desde_tutorial()


func _avanzar_a_paso(nuevo_paso: Paso) -> void:
	_paso_actual = nuevo_paso
	_cooldown_paso = 0.25
	_actualizar_paso_visual()


func _actualizar_paso_visual() -> void:
	var tam_pantalla: Vector2 = get_viewport().get_visible_rect().size
	if tam_pantalla.x <= 0 or tam_pantalla.y <= 0:
		return

	var es_circulo: bool = false
	match _paso_actual:
		Paso.SELECCIONAR_HEROE:
			_rect_objetivo_pantalla = _obtener_rect_tarjeta_phagos(tam_pantalla)
			if _es_movil:
				lbl_instruccion.text = tr("Toca el recuadro de Phagos para seleccionarlo.")
			else:
				lbl_instruccion.text = tr("Haz clic en Phagos o presiona '2' para seleccionarlo.")

		Paso.MOVER_HEROE:
			es_circulo = true
			var diametro: float = 120.0
			_rect_objetivo_pantalla = Rect2(
				tam_pantalla.x * 0.42,
				tam_pantalla.y * 0.60,
				diametro,
				diametro
			)
			if _es_movil:
				lbl_instruccion.text = tr("Toca esta zona del suelo para mover a Phagos.")
			else:
				lbl_instruccion.text = tr("Haz clic en esta zona del suelo para mover a Phagos.")

		Paso.USAR_HABILIDAD:
			_establecer_habilidades_phagos_activas(true)
			_rect_objetivo_pantalla = _obtener_rect_habilidades_phagos(tam_pantalla)
			if _es_movil:
				lbl_instruccion.text = tr("Toca una habilidad de Phagos para activarla.")
			else:
				lbl_instruccion.text = tr("Haz clic en la habilidad de Phagos (o presiona 'W').")

		Paso.SELECCIONAR_ENEMIGO:
			es_circulo = true
			var pos_pantalla_enemigo: Vector2 = tam_pantalla * 0.65
			if is_instance_valid(_enemigo_objetivo):
				pos_pantalla_enemigo = _enemigo_objetivo.get_global_transform_with_canvas().origin
			var diam: float = 95.0
			_rect_objetivo_pantalla = Rect2(pos_pantalla_enemigo.x - diam * 0.5, pos_pantalla_enemigo.y - diam * 0.5, diam, diam)
			if _es_movil:
				lbl_instruccion.text = tr("Toca a este enemigo débil para fijarlo como prioridad de ataque.")
			else:
				lbl_instruccion.text = tr("Haz clic en este enemigo débil para que los héroes lo ataquen primero.")

		Paso.USAR_FRENESI:
			_rect_objetivo_pantalla = _obtener_rect_frenesi(tam_pantalla)
			if _es_movil:
				lbl_instruccion.text = tr("Frenesí Celular: cada héroe carga su barra al atacar. Al tocar aquí, los que tengan la barra llena lanzan un ataque conjunto: ¡con los 3 llenos logras el daño máximo!")
			else:
				lbl_instruccion.text = tr("Frenesí Celular: cada héroe carga su barra al atacar. Al activarlo (clic aquí o [R]), los que tengan la barra llena atacan juntos: ¡con los 3 llenos logras el daño máximo!")

	_aplicar_spotlight_y_linea(tam_pantalla, es_circulo)


func _obtener_rect_tarjeta_phagos(tam_pantalla: Vector2) -> Rect2:
	if _nivel != null:
		var ui = _nivel.get_node_or_null("InterfazBatalla")
		if ui != null:
			var fila2 = ui.get_node_or_null("ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2")
			if fila2 != null and fila2 is Control:
				return fila2.get_global_rect().grow(6.0)
	return Rect2(tam_pantalla.x - 160.0, 100.0, 140.0, 70.0)


func _obtener_rect_habilidades_phagos(tam_pantalla: Vector2) -> Rect2:
	if _nivel != null:
		var ui = _nivel.get_node_or_null("InterfazBatalla")
		if ui != null:
			var col2 = ui.get_node_or_null("ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2")
			if col2 != null and col2 is Control:
				return col2.get_global_rect().grow(6.0)
	return Rect2(tam_pantalla.x - 220.0, 100.0, 60.0, 70.0)


func _obtener_rect_frenesi(tam_pantalla: Vector2) -> Rect2:
	if _nivel != null:
		var ui = _nivel.get_node_or_null("InterfazBatalla")
		if ui != null and "_boton_frenesi" in ui and ui.get("_boton_frenesi") != null:
			var btn: Control = ui.get("_boton_frenesi") as Control
			if btn != null:
				return btn.get_global_rect().grow(6.0)
	return Rect2(tam_pantalla.x - 160.0, 260.0, 140.0, 46.0)


func _esta_menu_pausa_abierto() -> bool:
	if _nivel == null or not is_instance_valid(_nivel):
		return false
	var ui = _nivel.get_node_or_null("InterfazBatalla")
	if ui != null and "menu_pausa" in ui and ui.get("menu_pausa") != null:
		return bool(ui.get("menu_pausa").visible)
	return false


func _al_solicitar_frenesi_tutorial() -> void:
	if _paso_actual == Paso.USAR_FRENESI and not _esta_menu_pausa_abierto():
		_activar_frenesi_desde_tutorial()


func _activar_frenesi_desde_tutorial() -> void:
	if _paso_actual == Paso.COMPLETADO:
		return
	var nivel_ref := _nivel
	_finalizar_tutorial()
	if nivel_ref != null and is_instance_valid(nivel_ref) and nivel_ref.has_method("_activar_frenesi_celular"):
		nivel_ref.call_deferred("_activar_frenesi_celular")


func _aplicar_spotlight_y_linea(tam_pantalla: Vector2, es_circulo: bool) -> void:
	if overlay_oscuro != null and overlay_oscuro.material is ShaderMaterial:
		var mat: ShaderMaterial = overlay_oscuro.material as ShaderMaterial
		var uv_rect := Vector4(
			_rect_objetivo_pantalla.position.x / tam_pantalla.x,
			_rect_objetivo_pantalla.position.y / tam_pantalla.y,
			_rect_objetivo_pantalla.size.x / tam_pantalla.x,
			_rect_objetivo_pantalla.size.y / tam_pantalla.y
		)
		mat.set_shader_parameter("rect_iluminado", uv_rect)
		mat.set_shader_parameter("es_circulo", es_circulo)
		mat.set_shader_parameter("aspecto", tam_pantalla.x / tam_pantalla.y)

	# Tamaño adaptado al contenido y dentro de los márgenes de pantalla
	var ancho_panel: float = 340.0 if _paso_actual == Paso.USAR_FRENESI else 240.0
	var alto_panel: float = 122.0 if _paso_actual == Paso.USAR_FRENESI else 68.0
	if lbl_instruccion != null:
		lbl_instruccion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel_texto.custom_minimum_size = Vector2(ancho_panel, alto_panel)
	panel_texto.size = Vector2(ancho_panel, alto_panel)
	var pos_panel_x: float = clamp(_rect_objetivo_pantalla.position.x - ancho_panel - 24.0, 16.0, tam_pantalla.x - ancho_panel - 16.0)
	var pos_panel_y: float = clamp(_rect_objetivo_pantalla.position.y, 16.0, tam_pantalla.y - alto_panel - 16.0)
	panel_texto.position = Vector2(pos_panel_x, pos_panel_y)

	# Dibujar línea desde el borde izquierdo del recuadro iluminado hasta el borde derecho del panel de texto
	if linea_indicadora != null:
		var inicio_linea: Vector2 = Vector2(_rect_objetivo_pantalla.position.x, _rect_objetivo_pantalla.get_center().y)
		var fin_linea: Vector2 = Vector2(panel_texto.position.x + ancho_panel, panel_texto.position.y + alto_panel * 0.5)
		linea_indicadora.points = PackedVector2Array([inicio_linea, fin_linea])


func _establecer_habilidades_phagos_activas(activas: bool) -> void:
	if _nivel == null:
		return
	var ui = _nivel.get_node_or_null("InterfazBatalla")
	if ui == null:
		return
	var col2 = ui.get_node_or_null("ControlRaiz/MargenSuperiorDerecho/ContenedorVerticalTarjetas/FilaHeroe2/ColumnaHabilidades2")
	if col2 == null:
		return
	for hijo in col2.get_children():
		for sub in hijo.get_children():
			if sub is BaseButton:
				sub.disabled = not activas


func _finalizar_tutorial() -> void:
	_establecer_habilidades_phagos_activas(true)
	_paso_actual = Paso.COMPLETADO
	emit_signal("tutorial_finalizado")
	queue_free()
