extends Node

## Habilita el desplazamiento táctil (y por arrastre) sobre cualquier ScrollContainer,
## incluso cuando el dedo/puntero empieza encima de botones o tarjetas hijas.
## Si se arrastra más allá del umbral, cancela el clic del botón hijo sin romper hover.

const NOMBRE_NODO_HELPER := "ScrollTactilHelper"
const UMBRAL_ARRASTRE_PX: float = 12.0

var _scroll: ScrollContainer = null
var _bloqueador: Callable = Callable()

var _activo: bool = false
var _modo_touch: bool = false
var _indice_dedo: int = -1
var _pos_inicio: Vector2 = Vector2.ZERO
var _scroll_inicio_y: int = 0
var _arrastrando: bool = false
var _ultimo_arrastre_ms: int = 0
var _boton_presionado: BaseButton = null

var _vel_y: float = 0.0
var _ultimo_y: float = 0.0
var _ultimo_t_ms: int = 0
var _scroll_frac: float = 0.0


static func adjuntar(scroll: ScrollContainer, bloqueador: Callable = Callable()) -> Node:
	if scroll == null or not is_instance_valid(scroll):
		return null
	var existente := scroll.get_node_or_null(NOMBRE_NODO_HELPER)
	if existente != null:
		if bloqueador.is_valid():
			existente.set("_bloqueador", bloqueador)
		return existente
	var helper: Node = (load("res://scripts/ScrollTactil.gd") as GDScript).new()
	helper.name = NOMBRE_NODO_HELPER
	helper.process_mode = Node.PROCESS_MODE_ALWAYS
	helper.set("_scroll", scroll)
	helper.set("_bloqueador", bloqueador)
	scroll.add_child(helper)
	return helper


static func es_arrastre_o_reciente(scroll: ScrollContainer) -> bool:
	if scroll == null or not is_instance_valid(scroll):
		return false
	var helper := scroll.get_node_or_null(NOMBRE_NODO_HELPER)
	if helper == null:
		return false
	return bool(helper.get("_arrastrando")) or (Time.get_ticks_msec() - int(helper.get("_ultimo_arrastre_ms"))) < 220


func _process(delta: float) -> void:
	if _scroll == null or not is_instance_valid(_scroll) or not _scroll.is_visible_in_tree():
		_vel_y = 0.0
		return
	if _activo or absf(_vel_y) < 18.0:
		return
	var vbar := _scroll.get_v_scroll_bar()
	var max_s: int = int(maxf(0.0, vbar.max_value - vbar.page)) if vbar != null else 0
	if max_s <= 0:
		_vel_y = 0.0
		return
	var paso: float = _vel_y * delta
	_scroll_frac += paso
	var entero: int = int(round(_scroll_frac))
	if entero != 0:
		var prev_s: int = _scroll.scroll_vertical
		var nuevo_s: int = clampi(prev_s + entero, 0, max_s)
		_scroll.scroll_vertical = nuevo_s
		_scroll_frac -= float(entero)
		if nuevo_s == prev_s and (nuevo_s == 0 or nuevo_s == max_s):
			_vel_y = 0.0
	_vel_y *= exp(-7.5 * delta)


func _input(ev: InputEvent) -> void:
	if _scroll == null or not is_instance_valid(_scroll) or not _scroll.is_visible_in_tree():
		return

	if ev is InputEventScreenTouch:
		var ev_t := ev as InputEventScreenTouch
		if ev_t.pressed:
			if _indice_dedo == -1 and _punto_en_area_contenido(ev_t.position):
				_iniciar_gesto(ev_t.position, true, ev_t.index)
		elif _activo and _modo_touch and ev_t.index == _indice_dedo:
			var estaba := _arrastrando
			_finalizar_gesto(estaba)
			if estaba and _scroll.get_viewport() != null:
				_scroll.get_viewport().set_input_as_handled()
		return

	if ev is InputEventScreenDrag:
		var ev_d := ev as InputEventScreenDrag
		if _activo and _modo_touch and ev_d.index == _indice_dedo:
			_procesar_movimiento(ev_d.position)
		return

	if ev is InputEventMouseButton:
		var ev_m := ev as InputEventMouseButton
		if ev_m.button_index != MOUSE_BUTTON_LEFT:
			return
		# Ignorar eventos de ratón sintetizados desde pantalla táctil tras un arrastre
		if _modo_touch or (not ev_m.pressed and (Time.get_ticks_msec() - _ultimo_arrastre_ms) < 220):
			if not ev_m.pressed and (Time.get_ticks_msec() - _ultimo_arrastre_ms) < 220 and _scroll.get_viewport() != null:
				_scroll.get_viewport().set_input_as_handled()
			return
		if ev_m.pressed:
			if not _activo and _punto_en_area_contenido(ev_m.position):
				_iniciar_gesto(ev_m.position, false, -1)
		elif _activo and not _modo_touch:
			var estaba_m := _arrastrando
			_finalizar_gesto(estaba_m)
			if estaba_m and _scroll.get_viewport() != null:
				_scroll.get_viewport().set_input_as_handled()
		return

	if ev is InputEventMouseMotion:
		var ev_mm := ev as InputEventMouseMotion
		if _activo and not _modo_touch:
			if (ev_mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
				_procesar_movimiento(ev_mm.position)
			else:
				_finalizar_gesto(_arrastrando)


func _iniciar_gesto(pos: Vector2, es_touch: bool, idx_dedo: int) -> void:
	_activo = true
	_modo_touch = es_touch
	_indice_dedo = idx_dedo
	_pos_inicio = pos
	_scroll_inicio_y = _scroll.scroll_vertical
	_arrastrando = false
	_vel_y = 0.0
	_scroll_frac = 0.0
	_ultimo_y = pos.y
	_ultimo_t_ms = Time.get_ticks_msec()
	_boton_presionado = _buscar_boton_bajo(_scroll, pos)


func _procesar_movimiento(pos: Vector2) -> void:
	var delta_total: Vector2 = pos - _pos_inicio
	if not _arrastrando:
		if absf(delta_total.y) < UMBRAL_ARRASTRE_PX and delta_total.length() < UMBRAL_ARRASTRE_PX:
			return
		_arrastrando = true
		_ultimo_arrastre_ms = Time.get_ticks_msec()
		_cancelar_boton_activo()

	_ultimo_arrastre_ms = Time.get_ticks_msec()
	var vbar := _scroll.get_v_scroll_bar()
	var max_s: int = int(maxf(0.0, vbar.max_value - vbar.page)) if vbar != null else 0
	if max_s > 0:
		_scroll.scroll_vertical = clampi(int(round(float(_scroll_inicio_y) - delta_total.y)), 0, max_s)

	var ahora_ms: int = Time.get_ticks_msec()
	var dt_ms: int = maxi(4, ahora_ms - _ultimo_t_ms)
	if dt_ms <= 120:
		var vel_inst: float = -((pos.y - _ultimo_y) / (float(dt_ms) * 0.001))
		_vel_y = lerpf(_vel_y, clampf(vel_inst, -2200.0, 2200.0), 0.55)
	_ultimo_y = pos.y
	_ultimo_t_ms = ahora_ms

	if _scroll.get_viewport() != null:
		_scroll.get_viewport().set_input_as_handled()


func _finalizar_gesto(estaba_arrastrando: bool) -> void:
	if estaba_arrastrando:
		_ultimo_arrastre_ms = Time.get_ticks_msec()
		_cancelar_boton_activo()
		if absf(_vel_y) < 90.0 or (Time.get_ticks_msec() - _ultimo_t_ms) > 100:
			_vel_y = 0.0
	else:
		_vel_y = 0.0
	_activo = false
	_modo_touch = false
	_indice_dedo = -1
	_arrastrando = false
	_boton_presionado = null


func _cancelar_boton_activo() -> void:
	if is_instance_valid(_boton_presionado):
		if not _boton_presionado.disabled:
			_boton_presionado.disabled = true
			_boton_presionado.disabled = false
		_boton_presionado.release_focus()
	_boton_presionado = null


func _punto_en_area_contenido(pos: Vector2) -> bool:
	if _bloqueador.is_valid() and bool(_bloqueador.call()):
		return false
	if not _scroll.get_global_rect().has_point(pos):
		return false
	var vbar := _scroll.get_v_scroll_bar()
	if vbar != null and vbar.visible and vbar.get_global_rect().has_point(pos):
		return false
	var hbar := _scroll.get_h_scroll_bar()
	if hbar != null and hbar.visible and hbar.get_global_rect().has_point(pos):
		return false
	var vp := _scroll.get_viewport()
	if vp != null:
		var hov := vp.gui_get_hovered_control()
		if hov != null and is_instance_valid(hov):
			if hov != _scroll and not _scroll.is_ancestor_of(hov):
				return false
			if hov is Slider or hov is LineEdit or hov is TextEdit or hov is OptionButton:
				return false
	return true


func _buscar_boton_bajo(raiz: Control, pos: Vector2) -> BaseButton:
	if raiz == null or not raiz.visible:
		return null
	var hijos := raiz.get_children()
	for i in range(hijos.size() - 1, -1, -1):
		var h := hijos[i]
		if h is Control and (h as Control).visible:
			var hc := h as Control
			if hc.get_global_rect().has_point(pos):
				var encontrado := _buscar_boton_bajo(hc, pos)
				if encontrado != null:
					return encontrado
				if hc is BaseButton and not (hc is OptionButton):
					return hc as BaseButton
	return null
