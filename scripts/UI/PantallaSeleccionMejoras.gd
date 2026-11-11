# ==============================================================================
# SCRIPT DE LA PANTALLA DE SELECCIÓN DE MEJORAS: PantallaSeleccionMejoras.gd
# ==============================================================================
# Muestra un modal interactivo con 3 cartas verticales de estadísticas/perks
# estilizadas proceduralmente en Godot 4 con StyleBoxFlat y efectos de brillo/animación.
# Se muestra al inicio de cada nivel (excepto en el Nivel 1).
# ==============================================================================
extends CanvasLayer

signal mejora_seleccionada(datos_mejora: Dictionary)

# Definición del catálogo de mejoras posibles
const MEJORAS_DISPONIBLES: Array[Dictionary] = [
	{
		"id": "dano_5",
		"titulo": "POTENCIA CELULAR",
		"valor": "+5% Daño",
		"descripcion": "Incrementa el daño de ataque de todos los héroes un 5%.",
		"icono": "⚔️",
		"color_tema": Color(1.0, 0.35, 0.3, 1.0),
		"color_borde": Color(1.4, 0.4, 0.35, 1.0),
		"color_fondo": Color(0.12, 0.04, 0.06, 0.95),
		"tipo": "dano",
		"magnitud": 0.05
	},
	{
		"id": "curacion_20",
		"titulo": "REGENERACIÓN",
		"valor": "Recuperar 20% Vida",
		"descripcion": "Restaura instantáneamente un 20% de la vida máxima a todo el escuadrón.",
		"icono": "🧪",
		"color_tema": Color(0.3, 1.2, 0.5, 1.0),
		"color_borde": Color(0.35, 1.4, 0.6, 1.0),
		"color_fondo": Color(0.04, 0.12, 0.06, 0.95),
		"tipo": "curacion",
		"magnitud": 0.20
	},
	{
		"id": "cadencia_5",
		"titulo": "CINETISMO ACTIVO",
		"valor": "+5% Vel. Ataque",
		"descripcion": "Acelera la cadencia de disparo y ataque un 5%.",
		"icono": "⚡",
		"color_tema": Color(0.35, 0.85, 1.4, 1.0),
		"color_borde": Color(0.4, 1.0, 1.6, 1.0),
		"color_fondo": Color(0.04, 0.08, 0.15, 0.95),
		"tipo": "cadencia",
		"magnitud": 0.05
	},
	{
		"id": "vida_max_10",
		"titulo": "MEMBRANA REFORZADA",
		"valor": "+10% Vida Máx.",
		"descripcion": "Aumenta la vida máxima un 10% y cura la cantidad añadida.",
		"icono": "🛡️",
		"color_tema": Color(0.9, 0.75, 0.25, 1.0),
		"color_borde": Color(1.3, 1.1, 0.3, 1.0),
		"color_fondo": Color(0.14, 0.11, 0.04, 0.95),
		"tipo": "vida_maxima",
		"magnitud": 0.10
	},
	{
		"id": "robo_vida_5",
		"titulo": "FAGOCITOSIS VITAL",
		"valor": "+5% Robo de Vida",
		"descripcion": "Cada impacto recupera salud proporcional al daño infligido.",
		"icono": "🩸",
		"color_tema": Color(1.3, 0.3, 0.85, 1.0),
		"color_borde": Color(1.5, 0.4, 1.0, 1.0),
		"color_fondo": Color(0.13, 0.04, 0.11, 0.95),
		"tipo": "robo_vida",
		"magnitud": 5.0
	}
]

var fondo_oscuro: ColorRect = null
var contenedor_principal: Control = null
var contenedor_cartas: HBoxContainer = null
var titulo_pantalla: Label = null
var subtitulo_pantalla: Label = null
var cartas_instanciadas: Array[Control] = []
var seleccion_bloqueada: bool = false


func _init() -> void:
	layer = 120 # Por encima del HUD habitual (que suele ser layer 100)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_construir_interfaz_visual()
	_generar_tres_opciones()


func _construir_interfaz_visual() -> void:
	# Fondo atenuador con tinte biológico
	fondo_oscuro = ColorRect.new()
	fondo_oscuro.name = "FondoOscuro"
	fondo_oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo_oscuro.color = Color(0.02, 0.01, 0.04, 0.78)
	fondo_oscuro.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fondo_oscuro)

	contenedor_principal = Control.new()
	contenedor_principal.name = "ContenedorPrincipal"
	contenedor_principal.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenedor_principal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(contenedor_principal)

	var cabecera = VBoxContainer.new()
	cabecera.name = "Cabecera"
	cabecera.set_anchors_preset(Control.PRESET_TOP_WIDE)
	cabecera.offset_top = 40.0
	cabecera.offset_bottom = 120.0
	cabecera.alignment = BoxContainer.ALIGNMENT_CENTER
	cabecera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	contenedor_principal.add_child(cabecera)

	titulo_pantalla = Label.new()
	titulo_pantalla.text = "MUTACIÓN CELULAR ADAPTATIVA"
	titulo_pantalla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo_pantalla.add_theme_font_size_override("font_size", 26)
	titulo_pantalla.add_theme_color_override("font_color", Color(1.2, 1.2, 1.2, 1.0))
	titulo_pantalla.add_theme_color_override("font_shadow_color", Color(0.1, 0.6, 0.9, 0.8))
	titulo_pantalla.add_theme_constant_override("shadow_offset_x", 0)
	titulo_pantalla.add_theme_constant_override("shadow_offset_y", 2)
	cabecera.add_child(titulo_pantalla)

	subtitulo_pantalla = Label.new()
	subtitulo_pantalla.text = "Selecciona 1 mejora biológica para potenciar a tu escuadrón en este nivel"
	subtitulo_pantalla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitulo_pantalla.add_theme_font_size_override("font_size", 14)
	subtitulo_pantalla.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95, 0.9))
	cabecera.add_child(subtitulo_pantalla)

	contenedor_cartas = HBoxContainer.new()
	contenedor_cartas.name = "ContenedorCartas"
	contenedor_cartas.set_anchors_preset(Control.PRESET_CENTER)
	contenedor_cartas.custom_minimum_size = Vector2(860, 420)
	contenedor_cartas.alignment = BoxContainer.ALIGNMENT_CENTER
	contenedor_cartas.add_theme_constant_override("separation", 32)
	contenedor_cartas.offset_left = -430
	contenedor_cartas.offset_top = -180
	contenedor_cartas.offset_right = 430
	contenedor_cartas.offset_bottom = 240
	contenedor_principal.add_child(contenedor_cartas)


func _generar_tres_opciones() -> void:
	var opciones_barajadas: Array[Dictionary] = MEJORAS_DISPONIBLES.duplicate()
	opciones_barajadas.shuffle()

	var seleccionadas: Array[Dictionary] = []
	for i in range(min(3, opciones_barajadas.size())):
		seleccionadas.append(opciones_barajadas[i])

	for i in range(seleccionadas.size()):
		var carta: Control = _crear_carta_vertical(seleccionadas[i], i)
		contenedor_cartas.add_child(carta)
		cartas_instanciadas.append(carta)


func _crear_carta_vertical(datos: Dictionary, indice: int) -> Control:
	var tarjeta = PanelContainer.new()
	tarjeta.name = "CartaMejora_%d" % indice
	tarjeta.custom_minimum_size = Vector2(240, 380)
	tarjeta.pivot_offset = Vector2(120, 190)
	tarjeta.mouse_filter = Control.MOUSE_FILTER_PASS

	var color_borde: Color = datos.get("color_borde", Color.CYAN)
	var color_fondo: Color = datos.get("color_fondo", Color(0.08, 0.08, 0.12, 0.95))
	var color_tema: Color = datos.get("color_tema", Color.WHITE)

	# Estilo normal de la tarjeta
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = color_fondo
	style_normal.set_border_width_all(2)
	style_normal.border_color = color_borde.darkened(0.2)
	style_normal.set_corner_radius_all(14)
	style_normal.shadow_color = Color(0.0, 0.0, 0.0, 0.6)
	style_normal.shadow_size = 12
	style_normal.shadow_offset = Vector2(0, 6)
	tarjeta.add_theme_stylebox_override("panel", style_normal)

	# Contenedor interno con márgenes
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tarjeta.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(vbox)

	# Icono circular / insignia superior
	var icono_label = Label.new()
	icono_label.text = datos.get("icono", "★")
	icono_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icono_label.add_theme_font_size_override("font_size", 42)
	vbox.add_child(icono_label)

	# Título de la mutación
	var lbl_titulo = Label.new()
	lbl_titulo.text = datos.get("titulo", "MEJORA")
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_titulo.add_theme_font_size_override("font_size", 14)
	lbl_titulo.add_theme_color_override("font_color", color_tema)
	vbox.add_child(lbl_titulo)

	# Línea decorativa
	var separador = ColorRect.new()
	separador.custom_minimum_size = Vector2(0, 2)
	separador.color = color_borde * 0.7
	vbox.add_child(separador)

	# Badge de valor destacado (ej. +5% Daño)
	var panel_badge = PanelContainer.new()
	var style_badge = StyleBoxFlat.new()
	style_badge.bg_color = color_tema.darkened(0.7)
	style_badge.set_border_width_all(1)
	style_badge.border_color = color_tema
	style_badge.set_corner_radius_all(8)
	panel_badge.add_theme_stylebox_override("panel", style_badge)

	var lbl_valor = Label.new()
	lbl_valor.text = datos.get("valor", "+10%")
	lbl_valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_valor.add_theme_font_size_override("font_size", 18)
	lbl_valor.add_theme_color_override("font_color", Color(1.3, 1.3, 1.3, 1.0))
	panel_badge.add_child(lbl_valor)
	vbox.add_child(panel_badge)

	# Descripción explicativa
	var lbl_desc = Label.new()
	lbl_desc.text = datos.get("descripcion", "")
	lbl_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl_desc.add_theme_font_size_override("font_size", 12)
	lbl_desc.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92, 0.85))
	vbox.add_child(lbl_desc)

	# Botón interactivo de selección
	var btn_seleccionar = Button.new()
	btn_seleccionar.text = "MUTAR"
	btn_seleccionar.custom_minimum_size = Vector2(0, 36)
	btn_seleccionar.focus_mode = Control.FOCUS_NONE

	var btn_style_norm = StyleBoxFlat.new()
	btn_style_norm.bg_color = color_borde.darkened(0.5)
	btn_style_norm.set_border_width_all(1)
	btn_style_norm.border_color = color_borde
	btn_style_norm.set_corner_radius_all(8)
	btn_seleccionar.add_theme_stylebox_override("normal", btn_style_norm)

	var btn_style_hover = StyleBoxFlat.new()
	btn_style_hover.bg_color = color_borde
	btn_style_hover.set_border_width_all(2)
	btn_style_hover.border_color = Color.WHITE
	btn_style_hover.set_corner_radius_all(8)
	btn_seleccionar.add_theme_stylebox_override("hover", btn_style_hover)
	btn_seleccionar.add_theme_color_override("font_hover_color", Color(0.05, 0.05, 0.05, 1.0))
	btn_seleccionar.add_theme_font_size_override("font_size", 13)
	vbox.add_child(btn_seleccionar)

	# Conexión del botón
	btn_seleccionar.pressed.connect(_al_pulsar_carta.bind(datos, tarjeta))

	# Conexiones para efecto hover en la tarjeta entera
	tarjeta.mouse_entered.connect(_al_entrar_raton_carta.bind(tarjeta, style_normal, color_borde))
	tarjeta.mouse_exited.connect(_al_salir_raton_carta.bind(tarjeta, style_normal, color_borde.darkened(0.2)))

	# Animación de entrada escalonada
	tarjeta.scale = Vector2(0.85, 0.85)
	tarjeta.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween_in = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween_in.tween_interval(0.08 * indice)
	tween_in.parallel().tween_property(tarjeta, "scale", Vector2.ONE, 0.4)
	tween_in.parallel().tween_property(tarjeta, "modulate:a", 1.0, 0.3)

	return tarjeta


func _al_entrar_raton_carta(tarjeta: PanelContainer, style: StyleBoxFlat, color_borde_resaltado: Color) -> void:
	if seleccion_bloqueada:
		return
	style.border_color = color_borde_resaltado
	style.border_width_bottom = 3
	style.border_width_top = 3
	style.border_width_left = 3
	style.border_width_right = 3
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(tarjeta, "scale", Vector2(1.04, 1.04), 0.15)


func _al_salir_raton_carta(tarjeta: PanelContainer, style: StyleBoxFlat, color_borde_normal: Color) -> void:
	if seleccion_bloqueada:
		return
	style.border_color = color_borde_normal
	style.set_border_width_all(2)
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(tarjeta, "scale", Vector2.ONE, 0.15)


func _al_pulsar_carta(datos_mejora: Dictionary, tarjeta_pulsada: PanelContainer) -> void:
	if seleccion_bloqueada:
		return
	seleccion_bloqueada = true

	# Animación de selección: destaca la elegida, desvanece las otras
	for carta in cartas_instanciadas:
		if carta != tarjeta_pulsada:
			var tw_fade = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw_fade.tween_property(carta, "modulate:a", 0.0, 0.25)
			tw_fade.parallel().tween_property(carta, "scale", Vector2(0.8, 0.8), 0.25)

	var tw_sel = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw_sel.tween_property(tarjeta_pulsada, "scale", Vector2(1.12, 1.12), 0.2)
	tw_sel.tween_property(tarjeta_pulsada, "modulate:a", 0.0, 0.3)

	var tw_fondo = create_tween()
	tw_fondo.tween_property(fondo_oscuro, "color:a", 0.0, 0.45)
	tw_fondo.parallel().tween_property(titulo_pantalla, "modulate:a", 0.0, 0.3)
	tw_fondo.parallel().tween_property(subtitulo_pantalla, "modulate:a", 0.0, 0.3)

	await tw_fondo.finished

	mejora_seleccionada.emit(datos_mejora)
	queue_free()
