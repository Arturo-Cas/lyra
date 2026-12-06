# EnciclopediaSupervivencia.gd
# Pantalla aislada de consulta para enemigos, jefes y estructuras del Modo Supervivencia.
# Muestra una cuadrícula con sus sprites y abre una ventana de detalle al hacer clic o tocar.
extends Control

const ScrollTactil = preload("res://scripts/ScrollTactil.gd")

const RUTA_MENU_PRINCIPAL: String = "res://escenas/MenuPrincipal.tscn"

const COLOR_ENEMIGO: Color = Color(0.95, 0.45, 0.35, 1.0)
const COLOR_JEFE: Color = Color(0.98, 0.25, 0.55, 1.0)
const COLOR_ESTRUCTURA: Color = Color(0.28, 0.88, 0.85, 1.0)
const COLOR_TODOS: Color = Color(0.45, 0.82, 1.0, 1.0)

const ENTRADAS_ENCICLOPEDIA: Array[Dictionary] = [
	# --- ENEMIGOS COMUNES ---
	{
		"id": "bacteria_tentaculos",
		"categoria": "enemigo",
		"etiqueta": "Enemigo Común",
		"nombre": "Bacteria Tentáculos",
		"sprite": "res://Assets/Heroes/Enemigos/Enemigo comun tentaculos/spritesheet.png",
		"hframes": 8,
		"color": Color(0.95, 0.48, 0.32, 1.0),
		"estadisticas": [
			["Vida Base", "140"],
			["Daño Ataque", "24"],
			["Defensa", "2"],
			["Velocidad", "90 px/s"],
			["Alcance / Cadencia", "38 px / 1.2s"],
			["Escalado", "Progresivo (tope por jefe)"]
		],
		"habilidades": "• Persecución directa: Avanza continuamente hacia el héroe más cercano para atacar cuerpo a cuerpo.\n• Presión en enjambre: Aparece desde los primeros segundos de la partida y también surge al activar un Quiste de Emboscada.\n• Su vida, daño, defensa y velocidad aumentan suavemente con el tiempo dentro del límite del tope actual."
	},
	{
		"id": "trombo_vastago",
		"categoria": "enemigo",
		"etiqueta": "Enemigo Común",
		"nombre": "Trombo Vástago",
		"sprite": "res://Assets/Enemigos/TromboVastago/spritesheet.png",
		"hframes": 12,
		"color": Color(0.95, 0.38, 0.28, 1.0),
		"estadisticas": [
			["Vida Base", "140 (Gen 1: 75% / Gen 2: 50%)"],
			["Daño Ataque", "24 / 18 / 14 por gen."],
			["Defensa", "2"],
			["Vel. Embestida", "680 px/s"],
			["Aparición", "Desde 35s de incursión"],
			["Divisiones", "Hasta 4 copias finales"]
		],
		"habilidades": "• Embestida rápida: Carga a gran velocidad hacia el objetivo para impactar en línea recta.\n• Inercia Hemática (División): Al morir en su forma original o primera división se divide en 2 copias más pequeñas hasta formar 4 vástagos finales."
	},
	{
		"id": "espiculo",
		"categoria": "enemigo",
		"etiqueta": "Enemigo Común",
		"nombre": "Espículo",
		"sprite": "res://sprites/Enemigos/Espiculo/espiculo_spritesheet.png",
		"hframes": 9,
		"color": Color(0.88, 0.42, 0.92, 1.0),
		"estadisticas": [
			["Vida Base", "160"],
			["Aplastamiento", "45"],
			["Espina / Contacto", "16 / 12"],
			["Defensa", "3"],
			["Aparición", "Desde 65s de incursión"],
			["Minas", "2 golpes para destruir"]
		],
		"habilidades": "• Lluvia de Espinas: Dispara proyectiles de espinas a distancia contra el escuadrón.\n• Caída de Aplastamiento: Se lanza desde el aire sobre un héroe infligiendo daño elevado.\n• Contacto pasivo y Minas: Daña al roce cercano y siembra minas biológicas temporales que inmunizan/dañan si no se limpian."
	},
	{
		"id": "coraza_hematica",
		"categoria": "enemigo",
		"etiqueta": "Enemigo Tanque",
		"nombre": "Coraza Hemática",
		"sprite": "res://sprites/Enemigos/CorazaHematica/coraza_caminar_sheet.png",
		"hframes": 6,
		"color": Color(0.92, 0.30, 0.35, 1.0),
		"estadisticas": [
			["Vida Base", "260"],
			["Daño Embestida", "12"],
			["Defensa", "8 (Armadura alta)"],
			["Vel. Base / Carga", "38 px/s / 240 px/s"],
			["Aparición", "Desde 135s de incursión"],
			["Rol", "Vanguardia blindada"]
		],
		"habilidades": "• Caparazón Reforzado: Posee la defensa base más alta entre los enemigos comunes, absorbiendo gran parte de golpes débiles.\n• Carga Frontal: Tras avanzar lentamente hacia los héroes, ejecuta una embestida recta a 240 px/s para romper la formación."
	},
	{
		"id": "nexo_igneo",
		"categoria": "enemigo",
		"etiqueta": "Soporte / Artillero",
		"nombre": "Nexo Ígneo",
		"sprite": "res://sprites/Enemigos/NexoIgneo/idle_sheet.png",
		"hframes": 30,
		"color": Color(1.0, 0.55, 0.22, 1.0),
		"estadisticas": [
			["Vida Base", "220"],
			["Bola de Fuego", "20 (+ quemadura 6/s)"],
			["Curación Aliada", "50 HP (cada 6.0s)"],
			["Defensa", "2"],
			["Velocidad", "0 px/s (Teletransporte c/9s)"],
			["Aparición", "Desde 180s (máx. 1 activo)"]
		],
		"habilidades": "• Enraizado e Inamovible: No camina ni sufre retroceso; se reposiciona excavando bajo tierra cada 9 segundos.\n• Soporte Global: Cura 50 de vida al enemigo vivo con menor porcentaje de salud sin importar la distancia.\n• Artillería Ígnea: Lanza bolas de fuego parabólicas de alcance global que aplican quemadura continua."
	},
	# --- JEFES ---
	{
		"id": "megacariocito",
		"categoria": "jefe",
		"etiqueta": "Jefe — Ciclo 1",
		"nombre": "Megacariocito Aberrante",
		"sprite": "res://sprites/Enemigos/JefeMundo1/spritesheet.png",
		"hframes": 9,
		"color": Color(0.98, 0.32, 0.42, 1.0),
		"estadisticas": [
			["Vida Base", "1200"],
			["Daño Base / Furia", "32 / 42 (1.25× embestida)"],
			["Defensa", "Escala con el tiempo"],
			["Velocidad / Carga", "60 px/s / 780 px/s"],
			["Aparición", "Ciclo 1 (2:00) y rotaciones"],
			["Recompensa", "Tarjeta de Héroe + Rompe tope"]
		],
		"habilidades": "• Fuerza Bruta: Presiona cuerpo a cuerpo y desata ataques pesados en área.\n• Fase Crítica (<25% Vida): Entra en furia rojiza y ejecuta 3 embestidas extremas consecutivas a 780 px/s.\n• Su derrota activa los pilares de lava del mapa, otorga una tarjeta de héroe y rompe un nivel el tope de escalado enemigo."
	},
	{
		"id": "xeno_cyst",
		"categoria": "jefe",
		"etiqueta": "Jefe — Ciclo 2",
		"nombre": "Xeno-Cyst",
		"sprite": "res://sprites/Enemigos/XenoCyst/xeno_enraizado_sheet.png",
		"hframes": 32,
		"color": Color(0.85, 0.25, 0.92, 1.0),
		"estadisticas": [
			["Vida Base", "2800"],
			["Ondas / Rayo", "28 por onda / 26 por tick"],
			["Defensa", "4"],
			["Vel. Rayo Persecutor", "145 px/s"],
			["Aparición", "Ciclo 2 (4:00) y rotaciones"],
			["Recompensa", "Tarjeta de Héroe + Rompe tope"]
		],
		"habilidades": "• Cambio de Fase (50% Vida): Comienza enraizado e invoca estrellas orbitales protectoras que interceptan ataques; al bajar de la mitad de vida asciende flotando.\n• Ondas Expansivas Elípticas: Emite pulsos destructivos de gran alcance.\n• Rayo Persecutor: Dispara un láser rojo continuo que sigue al héroe elegido quemando el suelo a su paso."
	},
	{
		"id": "nihil_genome",
		"categoria": "jefe",
		"etiqueta": "Jefe Final — Ciclo 3",
		"nombre": "Nihil-Genome",
		"sprite": "res://sprites/Enemigos/JefeFinal/vortice_sheet.png",
		"hframes": 9,
		"color": Color(1.0, 0.22, 0.58, 1.0),
		"estadisticas": [
			["Vida Vórtice / Ojo", "4000"],
			["Garra / Tentáculo", "1200 cada brazo"],
			["Daño Barrido / Rayo", "52 / 48 global"],
			["Vel. Persecución", "64 px/s"],
			["Daño Recibido", "Ojo/Brazos 100% | Cuerpo 40%"],
			["Recompensa", "Tarjeta de Héroe + Rompe tope"]
		],
		"habilidades": "• Entrada desde el Norte: Persigue activamente al escuadrón por todo el mapa; su cuerpo se vuelve translúcido si cubre a un héroe (sus brazos permanecen visibles).\n• Barrido de Extremidades: Tanto la Garra como la Tenaza barren el suelo hacia el héroe más cercano dañando en área.\n• Rayo Cataclísmico: Carga un rayo hacia el suelo que crece hasta detonar una explosión en todo el mapa, dañando a héroes y demás enemigos por igual."
	},
	# --- ESTRUCTURAS ---
	{
		"id": "vesicula",
		"categoria": "estructura",
		"etiqueta": "Estructura de Suministro",
		"nombre": "Vesícula de Recursos",
		"sprite": "res://Supervivencia/Vesicula_sheet.png",
		"hframes": 15,
		"color": Color(0.28, 0.92, 0.58, 1.0),
		"estadisticas": [
			["Tipo", "Punto de Interés Dinámico"],
			["Radio Activación", "95 px"],
			["Recompensa", "3 Células Verdes"],
			["Reaparición", "Cada 20s en el mapa"],
			["Requiere Espera", "No (recolección instantánea)"]
		],
		"habilidades": "• Depósito Biológico: Se genera por todo el mapa 5×5 tanto al inicio como de forma periódica cada 20 segundos.\n• Recolección Inmediata: Al acercarse cualquier héroe vivo dentro de 95 px, estalla al instante liberando 3 Células Verdes para llenar más rápido la barra de tarjetas de mejora."
	},
	{
		"id": "zona_contencion",
		"categoria": "estructura",
		"etiqueta": "Estructura Táctica",
		"nombre": "Zona de Contención",
		"sprite": "res://Supervivencia/Zona de contencion_sheet.png",
		"hframes": 15,
		"color": Color(0.25, 0.85, 1.0, 1.0),
		"estadisticas": [
			["Tipo", "Zona de Control / Carga"],
			["Radio de Carga", "115 px"],
			["Tiempo de Carga", "6.0s (baja -0.45/s al salir)"],
			["Recompensa", "4 Células Verdes + 2 Cruces (55 HP)"],
			["Con Contención Ígnea", "Ondas expansivas de fuego en área"]
		],
		"habilidades": "• Anillo de Estabilización: Un héroe vivo debe permanecer dentro del círculo durante 6 segundos para completarla; si los héroes salen, la barra desciende gradualmente.\n• Botín Táctico: Al completarse suelta 4 Células Verdes y 2 Cruces de Cura para todo el escuadrón.\n• Sinergia Ígnea: Con la tarjeta Contención Ígnea se torna roja y desata múltiples ondas de fuego que queman masivamente a los enemigos."
	},
	{
		"id": "pilar_lava",
		"categoria": "estructura",
		"etiqueta": "Estructura Peligrosa",
		"nombre": "Pilar Biomecánico",
		"sprite": "res://Supervivencia/Pilar_sheet.png",
		"hframes": 15,
		"color": Color(1.0, 0.42, 0.18, 1.0),
		"estadisticas": [
			["Tipo", "Obstáculo y Peligro Ambiental"],
			["Alcance Disparo", "950 px"],
			["Cadencia Lava", "7.0s – 12.5s (desde Jefe 1)"],
			["Daño Impacto", "18 a héroes / 22 a enemigos"],
			["Charco Residual", "6.5s (+ ralentización y quemadura)"]
		],
		"habilidades": "• Cobertura Sólida: Bloquea el paso y se vuelve translúcido cuando un héroe o enemigo camina detrás de su columna.\n• Erupción de Magma: A partir de la aparición del primer jefe, dispara proyectiles parabólicos de lava alrededor cuando hay héroes cerca.\n• Fuego Neutral: Tanto el impacto de la bola de lava como el charco ardiente dañan, ralentizan y queman tanto a héroes como a enemigos."
	},
	{
		"id": "piramide_torre",
		"categoria": "estructura",
		"etiqueta": "Estructura Sinérgica",
		"nombre": "Pirámide (Torre Biomecánica)",
		"sprite": "res://Supervivencia/Torre_biomecanica_sheet.png",
		"hframes": 15,
		"color": Color(0.25, 1.0, 0.78, 1.0),
		"estadisticas": [
			["Tipo", "Triángulo Energético (3 torres)"],
			["Radio de Carga", "105 px"],
			["Carga por Torre", "2.0s inicial (+1.5s c/uso, máx. 12.5s)"],
			["Duración / Recarga", "18.0s activa / 60.0s recarga"],
			["Efectos", "Cura 16 HP/s | Rayo 22/s + Stun 1.6s"]
		],
		"habilidades": "• Triángulo de Poder: Siempre aparecen 3 pirámides conectables formando un triángulo en zonas avanzadas del mapa.\n• Carga Acumulativa: Un héroe debe pararse sobre cada una de las 3 torres para activarlas (si sale antes, su progreso decae poco a poco). Cada vez que el triángulo se completa, el tiempo requerido la siguiente vez aumenta (+1.5s).\n• Campo Protector: Mientras está activo, los héroes dentro del triángulo regeneran salud y los rayos laterales aturden y electrocutan a los enemigos que intenten cruzar."
	}
]

var _filtro_actual: String = "todos"
var _scroll_enciclopedia: ScrollContainer = null
var _grid_tarjetas: GridContainer = null
var _botones_filtro: Dictionary = {}
var _overlay_detalle: ColorRect = null
var _panel_detalle: PanelContainer = null
var _estilo_panel_detalle: StyleBoxFlat = null
var _tex_detalle: TextureRect = null
var _lbl_cat_detalle: Label = null
var _lbl_nombre_detalle: Label = null
var _grid_stats_detalle: GridContainer = null
var _lbl_habilidades_detalle: Label = null
var _cache_texturas: Dictionary = {}


func _ready() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("iniciar_musica_menus"):
		GestorGlobal.iniciar_musica_menus()
	_construir_interfaz()
	_construir_modal_detalle()
	_poblar_cuadricula()


func _construir_interfaz() -> void:
	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 28)
	margen.add_theme_constant_override("margin_top", 20)
	margen.add_theme_constant_override("margin_right", 28)
	margen.add_theme_constant_override("margin_bottom", 20)
	add_child(margen)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margen.add_child(vbox)

	# Barra superior
	var barra_sup := HBoxContainer.new()
	barra_sup.add_theme_constant_override("separation", 16)
	vbox.add_child(barra_sup)

	var btn_volver := Button.new()
	btn_volver.name = "BotonVolver"
	btn_volver.custom_minimum_size = Vector2(118, 38)
	btn_volver.text = "◀ VOLVER"
	_aplicar_estilo_boton(btn_volver, Color(0.35, 0.72, 0.92, 1.0))
	btn_volver.pressed.connect(_al_pulsar_volver)
	btn_volver.mouse_entered.connect(_al_hover_sfx)
	barra_sup.add_child(btn_volver)

	var lbl_titulo := Label.new()
	lbl_titulo.text = "ENCICLOPEDIA DE SUPERVIVENCIA"
	lbl_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_font_size_override("font_size", 24)
	lbl_titulo.add_theme_color_override("font_color", Color(0.82, 0.94, 1.0, 1.0))
	barra_sup.add_child(lbl_titulo)

	# Barra de filtros por categoría
	var barra_filtros := HBoxContainer.new()
	barra_filtros.add_theme_constant_override("separation", 10)
	vbox.add_child(barra_filtros)

	var filtros: Array = [
		["todos", "TODOS (12)", COLOR_TODOS],
		["enemigo", "ENEMIGOS (5)", COLOR_ENEMIGO],
		["jefe", "JEFES (3)", COLOR_JEFE],
		["estructura", "ESTRUCTURAS (4)", COLOR_ESTRUCTURA]
	]
	for item in filtros:
		var clave: String = item[0]
		var texto_f: String = item[1]
		var col_f: Color = item[2]
		var btn_f := Button.new()
		btn_f.text = texto_f
		btn_f.custom_minimum_size = Vector2(150, 36)
		_aplicar_estilo_boton(btn_f, col_f)
		btn_f.pressed.connect(_al_cambiar_filtro.bind(clave))
		btn_f.mouse_entered.connect(_al_hover_sfx)
		barra_filtros.add_child(btn_f)
		_botones_filtro[clave] = {"boton": btn_f, "color": col_f}

	var lbl_ayuda := Label.new()
	lbl_ayuda.text = "Haz clic o toca cualquier tarjeta para ver sus estadísticas y habilidades"
	lbl_ayuda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_ayuda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_ayuda.add_theme_font_size_override("font_size", 13)
	lbl_ayuda.add_theme_color_override("font_color", Color(0.70, 0.80, 0.92, 0.90))
	barra_filtros.add_child(lbl_ayuda)

	# Panel principal contenedor
	var panel_principal := PanelContainer.new()
	panel_principal.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var st_panel := StyleBoxFlat.new()
	st_panel.bg_color = Color(0.06, 0.08, 0.14, 0.92)
	st_panel.border_color = Color(0.25, 0.45, 0.75, 0.8)
	st_panel.set_border_width_all(2)
	st_panel.set_corner_radius_all(10)
	st_panel.set_content_margin_all(18)
	panel_principal.add_theme_stylebox_override("panel", st_panel)
	vbox.add_child(panel_principal)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel_principal.add_child(scroll)
	_scroll_enciclopedia = scroll
	ScrollTactil.adjuntar(scroll, func() -> bool:
		return _overlay_detalle != null and _overlay_detalle.visible
	)

	_grid_tarjetas = GridContainer.new()
	_grid_tarjetas.name = "GridEnciclopedia"
	_grid_tarjetas.columns = 4
	_grid_tarjetas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_tarjetas.add_theme_constant_override("h_separation", 14)
	_grid_tarjetas.add_theme_constant_override("v_separation", 14)
	scroll.add_child(_grid_tarjetas)

	_actualizar_estado_botones_filtro()


func _poblar_cuadricula() -> void:
	if _grid_tarjetas == null:
		return
	for hijo in _grid_tarjetas.get_children():
		_grid_tarjetas.remove_child(hijo)
		hijo.queue_free()

	for entrada in ENTRADAS_ENCICLOPEDIA:
		if _filtro_actual != "todos" and str(entrada.get("categoria", "")) != _filtro_actual:
			continue
		var card := _crear_tarjeta_entrada(entrada)
		_grid_tarjetas.add_child(card)


func _es_entrada_desbloqueada(entrada: Dictionary) -> bool:
	var cat: String = str(entrada.get("categoria", ""))
	if cat == "estructura":
		return true
	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("esta_descubierto_enciclopedia"):
		return bool(gestor.esta_descubierto_enciclopedia(str(entrada.get("id", ""))))
	return false


func _crear_tarjeta_entrada(entrada: Dictionary) -> Control:
	var desbloqueada: bool = _es_entrada_desbloqueada(entrada)
	var col_tema: Color = entrada.get("color", COLOR_TODOS) if desbloqueada else Color(0.42, 0.46, 0.56, 1.0)
	var btn := Button.new()
	btn.name = "Entrada_%s" % str(entrada.get("id", "item"))
	btn.custom_minimum_size = Vector2(0, 178)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var st_norm := StyleBoxFlat.new()
	st_norm.bg_color = Color(0.08, 0.11, 0.19, 0.94)
	st_norm.border_color = col_tema.darkened(0.25)
	st_norm.set_border_width_all(2)
	st_norm.set_corner_radius_all(10)

	var st_hov := StyleBoxFlat.new()
	st_hov.bg_color = Color(0.11, 0.16, 0.27, 0.98)
	st_hov.border_color = col_tema.lightened(0.25)
	st_hov.set_border_width_all(2)
	st_hov.set_corner_radius_all(10)
	st_hov.shadow_color = Color(col_tema.r, col_tema.g, col_tema.b, 0.30)
	st_hov.shadow_size = 8

	var st_press := st_norm.duplicate() as StyleBoxFlat
	st_press.bg_color = Color(0.05, 0.08, 0.14, 0.98)
	st_press.border_color = Color.WHITE

	btn.add_theme_stylebox_override("normal", st_norm)
	btn.add_theme_stylebox_override("hover", st_hov)
	btn.add_theme_stylebox_override("pressed", st_press)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	btn.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	# Etiqueta categoría
	var lbl_cat := Label.new()
	lbl_cat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_cat.text = str(entrada.get("etiqueta", "")) if desbloqueada else "???"
	lbl_cat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_cat.add_theme_font_size_override("font_size", 11)
	lbl_cat.add_theme_color_override("font_color", col_tema.lightened(0.2))
	vbox.add_child(lbl_cat)

	# Preview del sprite
	var marco_sp := PanelContainer.new()
	marco_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco_sp.custom_minimum_size = Vector2(96, 92)
	marco_sp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var st_sp := StyleBoxFlat.new()
	st_sp.bg_color = Color(0.04, 0.06, 0.11, 0.90)
	st_sp.border_color = col_tema.darkened(0.50)
	st_sp.set_border_width_all(1)
	st_sp.set_corner_radius_all(8)
	st_sp.set_content_margin_all(6)
	marco_sp.add_theme_stylebox_override("panel", st_sp)
	vbox.add_child(marco_sp)

	var tr := TextureRect.new()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.texture = _obtener_frame_preview(str(entrada.get("sprite", "")), int(entrada.get("hframes", 1)))
	tr.modulate = Color.WHITE if desbloqueada else Color(0.03, 0.04, 0.07, 0.96)
	marco_sp.add_child(tr)

	# Nombre
	var lbl_nom := Label.new()
	lbl_nom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_nom.text = str(entrada.get("nombre", "")) if desbloqueada else "Desconocido"
	lbl_nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_nom.add_theme_font_size_override("font_size", 14)
	lbl_nom.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	vbox.add_child(lbl_nom)

	btn.pressed.connect(_mostrar_detalle.bind(entrada))
	btn.mouse_entered.connect(_al_hover_sfx)
	return btn


func _obtener_frame_preview(ruta_tex: String, hframes: int) -> Texture2D:
	var clave: String = "%s#%d" % [ruta_tex, hframes]
	if _cache_texturas.has(clave):
		return _cache_texturas[clave] as Texture2D
	if ruta_tex == "" or not ResourceLoader.exists(ruta_tex):
		return null
	var tex_base := load(ruta_tex) as Texture2D
	if tex_base == null:
		return null
	if hframes <= 1:
		_cache_texturas[clave] = tex_base
		return tex_base
	var atlas := AtlasTexture.new()
	atlas.atlas = tex_base
	var fw: float = float(tex_base.get_width()) / float(hframes)
	var fh: float = float(tex_base.get_height())
	atlas.region = Rect2(0.0, 0.0, fw, fh)
	_cache_texturas[clave] = atlas
	return atlas


func _construir_modal_detalle() -> void:
	_overlay_detalle = ColorRect.new()
	_overlay_detalle.name = "OverlayDetalleEnciclopedia"
	_overlay_detalle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_detalle.color = Color(0.02, 0.03, 0.07, 0.82)
	_overlay_detalle.visible = false
	_overlay_detalle.z_index = 40
	add_child(_overlay_detalle)

	_overlay_detalle.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			_overlay_detalle.visible = false
			_al_click_sfx()
	)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_detalle.add_child(centro)

	_panel_detalle = PanelContainer.new()
	_panel_detalle.name = "PanelDetalleEnciclopedia"
	_panel_detalle.custom_minimum_size = Vector2(680, 0)
	_panel_detalle.mouse_filter = Control.MOUSE_FILTER_STOP
	_estilo_panel_detalle = StyleBoxFlat.new()
	_estilo_panel_detalle.bg_color = Color(0.07, 0.10, 0.18, 0.98)
	_estilo_panel_detalle.border_color = COLOR_TODOS
	_estilo_panel_detalle.set_border_width_all(2)
	_estilo_panel_detalle.set_corner_radius_all(12)
	_estilo_panel_detalle.set_content_margin_all(22)
	_panel_detalle.add_theme_stylebox_override("panel", _estilo_panel_detalle)
	centro.add_child(_panel_detalle)

	var vbox_det := VBoxContainer.new()
	vbox_det.add_theme_constant_override("separation", 14)
	_panel_detalle.add_child(vbox_det)

	# Encabezado: Sprite grande + categoría y nombre
	var hbox_top := HBoxContainer.new()
	hbox_top.add_theme_constant_override("separation", 18)
	vbox_det.add_child(hbox_top)

	var marco_big := PanelContainer.new()
	marco_big.custom_minimum_size = Vector2(128, 128)
	var st_big := StyleBoxFlat.new()
	st_big.bg_color = Color(0.04, 0.06, 0.11, 0.95)
	st_big.border_color = Color(0.32, 0.65, 0.90, 0.65)
	st_big.set_border_width_all(2)
	st_big.set_corner_radius_all(10)
	st_big.set_content_margin_all(8)
	marco_big.add_theme_stylebox_override("panel", st_big)
	hbox_top.add_child(marco_big)

	_tex_detalle = TextureRect.new()
	_tex_detalle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_detalle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tex_detalle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marco_big.add_child(_tex_detalle)

	var vbox_tit := VBoxContainer.new()
	vbox_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox_tit.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox_tit.add_theme_constant_override("separation", 6)
	hbox_top.add_child(vbox_tit)

	_lbl_cat_detalle = Label.new()
	_lbl_cat_detalle.add_theme_font_size_override("font_size", 13)
	vbox_tit.add_child(_lbl_cat_detalle)

	_lbl_nombre_detalle = Label.new()
	_lbl_nombre_detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_nombre_detalle.add_theme_font_size_override("font_size", 24)
	_lbl_nombre_detalle.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	vbox_tit.add_child(_lbl_nombre_detalle)

	# Sección Estadísticas
	var lbl_sec_stats := Label.new()
	lbl_sec_stats.text = "ESTADÍSTICAS Y PARÁMETROS"
	lbl_sec_stats.add_theme_font_size_override("font_size", 13)
	lbl_sec_stats.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0, 1.0))
	vbox_det.add_child(lbl_sec_stats)

	var panel_stats := PanelContainer.new()
	var st_stats := StyleBoxFlat.new()
	st_stats.bg_color = Color(0.05, 0.08, 0.14, 0.90)
	st_stats.border_color = Color(0.22, 0.42, 0.65, 0.65)
	st_stats.set_border_width_all(1)
	st_stats.set_corner_radius_all(8)
	st_stats.set_content_margin_all(12)
	panel_stats.add_theme_stylebox_override("panel", st_stats)
	vbox_det.add_child(panel_stats)

	_grid_stats_detalle = GridContainer.new()
	_grid_stats_detalle.columns = 2
	_grid_stats_detalle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_stats_detalle.add_theme_constant_override("h_separation", 20)
	_grid_stats_detalle.add_theme_constant_override("v_separation", 8)
	panel_stats.add_child(_grid_stats_detalle)

	# Sección Habilidades
	var lbl_sec_hab := Label.new()
	lbl_sec_hab.text = "HABILIDADES Y COMPORTAMIENTO"
	lbl_sec_hab.add_theme_font_size_override("font_size", 13)
	lbl_sec_hab.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0, 1.0))
	vbox_det.add_child(lbl_sec_hab)

	var panel_hab := PanelContainer.new()
	var st_hab := StyleBoxFlat.new()
	st_hab.bg_color = Color(0.05, 0.08, 0.14, 0.90)
	st_hab.border_color = Color(0.22, 0.42, 0.65, 0.65)
	st_hab.set_border_width_all(1)
	st_hab.set_corner_radius_all(8)
	st_hab.set_content_margin_all(12)
	panel_hab.add_theme_stylebox_override("panel", st_hab)
	vbox_det.add_child(panel_hab)

	_lbl_habilidades_detalle = Label.new()
	_lbl_habilidades_detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_habilidades_detalle.custom_minimum_size = Vector2(610, 0)
	_lbl_habilidades_detalle.add_theme_font_size_override("font_size", 14)
	_lbl_habilidades_detalle.add_theme_color_override("font_color", Color(0.90, 0.94, 0.99, 1.0))
	panel_hab.add_child(_lbl_habilidades_detalle)

	# Botón Cerrar
	var centro_btn := CenterContainer.new()
	vbox_det.add_child(centro_btn)

	var btn_cerrar := Button.new()
	btn_cerrar.name = "BotonCerrarDetalle"
	btn_cerrar.text = "CERRAR"
	btn_cerrar.custom_minimum_size = Vector2(170, 40)
	_aplicar_estilo_boton(btn_cerrar, Color(0.38, 0.72, 0.90, 1.0))
	btn_cerrar.pressed.connect(func():
		_al_click_sfx()
		_overlay_detalle.visible = false
	)
	btn_cerrar.mouse_entered.connect(_al_hover_sfx)
	centro_btn.add_child(btn_cerrar)


func _mostrar_detalle(entrada: Dictionary) -> void:
	if ScrollTactil.es_arrastre_o_reciente(_scroll_enciclopedia):
		return
	_al_click_sfx()
	if _overlay_detalle == null:
		return
	var desbloqueada: bool = _es_entrada_desbloqueada(entrada)
	var col_tema: Color = entrada.get("color", COLOR_TODOS) if desbloqueada else Color(0.42, 0.46, 0.56, 1.0)
	if _estilo_panel_detalle != null:
		_estilo_panel_detalle.border_color = col_tema
	_tex_detalle.texture = _obtener_frame_preview(str(entrada.get("sprite", "")), int(entrada.get("hframes", 1)))
	_tex_detalle.modulate = Color.WHITE if desbloqueada else Color(0.03, 0.04, 0.07, 0.96)
	_lbl_cat_detalle.text = (str(entrada.get("etiqueta", "")).to_upper()) if desbloqueada else "REGISTRO BLOQUEADO"
	_lbl_cat_detalle.add_theme_color_override("font_color", col_tema.lightened(0.2))
	_lbl_nombre_detalle.text = str(entrada.get("nombre", "")) if desbloqueada else "Desconocido"
	_lbl_habilidades_detalle.text = str(entrada.get("habilidades", "")) if desbloqueada else "Desconocido. Encuentra a este enemigo en el Modo Historia o Supervivencia para desbloquear su información."

	for h in _grid_stats_detalle.get_children():
		_grid_stats_detalle.remove_child(h)
		h.queue_free()

	if desbloqueada:
		var stats: Array = entrada.get("estadisticas", [])
		for par in stats:
			var lbl_s := Label.new()
			lbl_s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl_s.text = "• %s: %s" % [str(par[0]), str(par[1])]
			lbl_s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl_s.add_theme_font_size_override("font_size", 13)
			lbl_s.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 1.0))
			_grid_stats_detalle.add_child(lbl_s)
	else:
		var lbl_lock := Label.new()
		lbl_lock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_lock.text = "• Estadísticas: Desconocido"
		lbl_lock.add_theme_font_size_override("font_size", 13)
		lbl_lock.add_theme_color_override("font_color", Color(0.65, 0.70, 0.80, 0.9))
		_grid_stats_detalle.add_child(lbl_lock)

	_overlay_detalle.visible = true


func _al_cambiar_filtro(clave: String) -> void:
	_al_click_sfx()
	_filtro_actual = clave
	_actualizar_estado_botones_filtro()
	_poblar_cuadricula()


func _actualizar_estado_botones_filtro() -> void:
	for clave in _botones_filtro.keys():
		var info: Dictionary = _botones_filtro[clave]
		var btn: Button = info["boton"]
		var col: Color = info["color"]
		var activo: bool = (clave == _filtro_actual)
		btn.modulate = Color(1.15, 1.15, 1.15, 1.0) if activo else Color(0.75, 0.80, 0.88, 0.88)
		_aplicar_estilo_boton(btn, col.lightened(0.25) if activo else col.darkened(0.2))


func _al_pulsar_volver() -> void:
	_al_click_sfx()
	if ResourceLoader.exists(RUTA_MENU_PRINCIPAL):
		get_tree().change_scene_to_file(RUTA_MENU_PRINCIPAL)


func _al_click_sfx() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
		GestorGlobal.reproducir_sfx_click()


func _al_hover_sfx() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_hover"):
		GestorGlobal.reproducir_sfx_hover()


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
		st.content_margin_left = 14.0
		st.content_margin_right = 14.0
		st.content_margin_top = 8.0
		st.content_margin_bottom = 8.0
		return st

	btn.add_theme_stylebox_override("normal", crear_caja.call(color_acento.darkened(0.70), color_acento))
	btn.add_theme_stylebox_override("hover", crear_caja.call(color_acento.darkened(0.45), color_acento.lightened(0.30)))
	btn.add_theme_stylebox_override("pressed", crear_caja.call(color_acento.darkened(0.80), Color.WHITE))
