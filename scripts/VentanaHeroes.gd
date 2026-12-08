# VentanaHeroes.gd
# Pantalla dedicada a la gestión visual, niveles, experiencia y árbol de habilidades de los Héroes.
# Cuenta con vista animada del busto de los personajes (Idle), barras de nivel/XP,
# botones interactivos para desbloquear pasivas y activables con puntos de habilidad,
# y la opción de configurar o resetear puntos para pruebas.
extends Control

const ScrollTactil = preload("res://scripts/ScrollTactil.gd")

const RUTA_MENU_PRINCIPAL: String = "res://escenas/MenuPrincipal.tscn"

# Referencias a los datos de animación de busto de cada héroe
const DATOS_BUSTOS: Dictionary = {
	"lyra": {
		"patron_ruta": "res://sprites/remake/lyra/idle/lyra_dl_%d.png",
		"hframes": 10,
		"escala": Vector2(0.30, 0.30),
		"offset": Vector2(0, 30), # Enfoca de los hombros hacia arriba
		"fps": 8.0
	},
	"macrofago": {
		"patron_ruta": "res://sprites/remake/tank/idle/tank_idle_run_%d.png",
		"hframes": 18,
		"escala": Vector2(0.28, 0.28),
		"offset": Vector2(0, 32),
		"fps": 10.0
	},
	"dendritica": {
		"patron_ruta": "res://sprites/remake/support/idle/idle_%04d.png",
		"hframes": 5,
		"escala": Vector2(0.30, 0.30),
		"offset": Vector2(0, 30),
		"fps": 6.0
	}
}

# Iconos de habilidades y pasivas para la pantalla de gestión
const ICONOS_HABILIDADES: Dictionary = {
	"lyra": {
		"pasiva1": preload("res://sprites/UI/Habilidades/icono_pasiva_lyra_maestria.png"),
		"pasiva2": preload("res://sprites/UI/Habilidades/icono_pasiva_lyra_supervivencia.png"),
		"act1": preload("res://sprites/UI/Habilidades/icono_desatada.png"),
		"act2": preload("res://sprites/UI/Habilidades/icono_rafaga.png")
	},
	"macrofago": {
		"pasiva1": preload("res://sprites/UI/Habilidades/icono_pasiva_phagos_regeneracion.png"),
		"pasiva2": preload("res://sprites/UI/Habilidades/icono_pasiva_phagos_contraataque.png"),
		"act1": preload("res://sprites/UI/Habilidades/icono_escudo.png"),
		"act2": preload("res://sprites/UI/Habilidades/icono_provocar.png")
	},
	"dendritica": {
		"pasiva1": preload("res://sprites/UI/Habilidades/icono_pasiva_expansion_aura.png"),
		"pasiva2": preload("res://sprites/UI/Habilidades/icono_pasiva_aura_vulnerabilidad.png"),
		"act1": preload("res://sprites/UI/Habilidades/icono_curacion.png"),
		"act2": preload("res://sprites/UI/Habilidades/icono_resonancia_escudo.png")
	}
}

# IDs de los tres héroes disponibles
const LISTA_HEROES: Array[String] = ["lyra", "macrofago", "dendritica"]
var heroe_seleccionado_id: String = "lyra"

# Referencias a nodos UI principales
@onready var boton_volver: Button = %BotonVolver
@onready var boton_heroe_anterior: Button = %BotonHeroeAnterior
@onready var boton_heroe_siguiente: Button = %BotonHeroeSiguiente
@onready var etiqueta_nombre: Label = %EtiquetaNombreHeroe
@onready var etiqueta_rol: Label = %EtiquetaRolHeroe
@onready var sprite_busto: Sprite2D = %SpriteBustoHeroe
@onready var etiqueta_nivel: Label = %EtiquetaNivel
@onready var barra_experiencia: ProgressBar = %BarraExperiencia
@onready var etiqueta_xp_texto: Label = %EtiquetaXPTexto
@onready var etiqueta_puntos_disp: Label = %EtiquetaPuntosDisponibles
@onready var boton_resetear_puntos: Button = %BotonResetearPuntos
@onready var boton_resetear_nivel: Button = %BotonResetearNivel
@onready var boton_subir_nivel_prueba: Button = %BotonSubirNivelPrueba

# Estadísticas base escaladas
@onready var etiqueta_hp: Label = %EtiquetaHP
@onready var etiqueta_ataque: Label = %EtiquetaAtaque
@onready var etiqueta_defensa: Label = %EtiquetaDefensa
@onready var etiqueta_cadencia: Label = %EtiquetaCadencia

# Paneles de habilidades y pasivas
@onready var boton_comprar_pasiva1: Button = %BotonComprarPasiva1
@onready var boton_comprar_pasiva2: Button = %BotonComprarPasiva2
@onready var boton_comprar_mejora_act: Button = %BotonComprarMejoraActivable
@onready var boton_comprar_segunda_act: Button = %BotonComprarSegundaActivable

@onready var etiqueta_pasiva1_titulo: Label = %EtiquetaPasiva1Titulo
@onready var etiqueta_pasiva1_desc: Label = %EtiquetaPasiva1Desc
@onready var etiqueta_pasiva2_titulo: Label = %EtiquetaPasiva2Titulo
@onready var etiqueta_pasiva2_desc: Label = %EtiquetaPasiva2Desc
@onready var etiqueta_act1_titulo: Label = %EtiquetaAct1Titulo
@onready var etiqueta_act1_desc: Label = %EtiquetaAct1Desc
@onready var etiqueta_act2_titulo: Label = %EtiquetaAct2Titulo
@onready var etiqueta_act2_desc: Label = %EtiquetaAct2Desc

@onready var icono_pasiva_1: TextureRect = %IconoPasiva1
@onready var icono_pasiva_2: TextureRect = %IconoPasiva2
@onready var icono_activable_1: TextureRect = %IconoActivable1
@onready var icono_activable_2: TextureRect = %IconoActivable2

# Pestañas de secciones principales: Habilidades vs Objetos
@onready var boton_seccion_habilidades: Button = %BotonSeccionHabilidades
@onready var boton_seccion_objetos: Button = %BotonSeccionObjetos
@onready var vbox_habilidades: VBoxContainer = $ContenedorMargen/ContenedorVerticalPrincipal/ContenedorCuerpo/PanelHabilidadesDerecho/MargenHabilidades/VBoxHabilidades
@onready var vbox_objetos: VBoxContainer = %VBoxObjetos

# Elementos del sistema de Objetos integrado
@onready var icono_moneda_atp: TextureRect = %IconoMonedaATP
@onready var etiqueta_cantidad_atp: Label = %EtiquetaCantidadATP
@onready var filtro_rareza_obj: OptionButton = %FiltroRarezaObj
@onready var filtro_nivel_obj: OptionButton = %FiltroNivelObj
@onready var filtro_rol_obj: OptionButton = %FiltroRolObj
@onready var boton_limpiar_filtros_obj: Button = %BotonLimpiarFiltrosObj
@onready var contenedor_ranuras_heroe: HBoxContainer = %ContenedorRanurasHeroe
@onready var cuadricula_items: GridContainer = %CuadriculaItems
@onready var icono_detalle_grande: TextureRect = %IconoDetalleGrande
@onready var etiqueta_detalle_nombre_obj: Label = %EtiquetaDetalleNombreObj
@onready var etiqueta_detalle_desc_obj: Label = %EtiquetaDetalleDescObj
@onready var boton_equipar_obj: Button = %BotonEquiparObj
@onready var boton_mejorar_obj: Button = %BotonMejorarObj
@onready var boton_vender_obj: Button = %BotonVenderObj

var seccion_actual: String = "habilidades" # "habilidades" o "objetos"
var item_seleccionado_obj: Item = null
var _scroll_habilidades: ScrollContainer = null
var _scroll_cuadricula: ScrollContainer = null
var items_seleccionados_venta: Array[Item] = []
var modo_seleccion_multiple_obj: bool = false
var boton_sel_multiple_obj: Button = null
var filtro_rareza_activa_obj: int = -1
var filtro_nivel_activo_obj: int = 0
var filtro_rol_activo_obj: int = -1

# Variables de animación de sprite
var _tiempo_anim: float = 0.0
var _frames_actuales: Array[Texture2D] = []
var _frame_actual: int = 0
var _hframes_actual: int = 1
var _fps_actual: float = 10.0
var _tiempo_flechas: float = 0.0


func _ready() -> void:
	_scroll_habilidades = get_node_or_null("ContenedorMargen/ContenedorVerticalPrincipal/ContenedorCuerpo/PanelHabilidadesDerecho/MargenHabilidades/VBoxHabilidades/DesplazamientoHabilidades") as ScrollContainer
	_scroll_cuadricula = get_node_or_null("ContenedorMargen/ContenedorVerticalPrincipal/ContenedorCuerpo/PanelHabilidadesDerecho/MargenHabilidades/VBoxObjetos/DesplazamientoCuadricula") as ScrollContainer
	if _scroll_habilidades != null:
		ScrollTactil.adjuntar(_scroll_habilidades)
	if _scroll_cuadricula != null:
		ScrollTactil.adjuntar(_scroll_cuadricula)
	boton_volver.pressed.connect(_al_pulsar_volver)
	boton_volver.mouse_entered.connect(_al_hover_sfx)
	boton_resetear_puntos.pressed.connect(_al_pulsar_resetear)
	boton_resetear_puntos.mouse_entered.connect(_al_hover_sfx)
	if boton_resetear_nivel != null:
		boton_resetear_nivel.pressed.connect(_al_pulsar_resetear_nivel)
		boton_resetear_nivel.mouse_entered.connect(_al_hover_sfx)
	if boton_subir_nivel_prueba != null:
		boton_subir_nivel_prueba.pressed.connect(_al_pulsar_subir_nivel_prueba)
		boton_subir_nivel_prueba.mouse_entered.connect(_al_hover_sfx)

	boton_comprar_pasiva1.pressed.connect(func(): _intentar_compra("pasiva_1"))
	boton_comprar_pasiva1.mouse_entered.connect(_al_hover_sfx)
	boton_comprar_pasiva2.pressed.connect(func(): _intentar_compra("pasiva_2"))
	boton_comprar_pasiva2.mouse_entered.connect(_al_hover_sfx)
	boton_comprar_mejora_act.pressed.connect(func(): _intentar_compra("mejora_activable"))
	boton_comprar_mejora_act.mouse_entered.connect(_al_hover_sfx)
	boton_comprar_segunda_act.pressed.connect(func(): _intentar_compra("segunda_activable"))
	boton_comprar_segunda_act.mouse_entered.connect(_al_hover_sfx)

	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null:
		if gestor.has_signal("habilidades_heroe_actualizadas"):
			gestor.habilidades_heroe_actualizadas.connect(_al_actualizar_habilidades_heroe)
		if gestor.has_signal("heroe_experiencia_actualizada"):
			gestor.heroe_experiencia_actualizada.connect(_al_actualizar_xp_heroe)
		if gestor.has_signal("heroe_subio_nivel"):
			gestor.heroe_subio_nivel.connect(_al_subir_nivel_heroe)

	# Conexión de pestañas Habilidades vs Objetos
	if boton_seccion_habilidades != null:
		boton_seccion_habilidades.pressed.connect(func():
			if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
				GestorGlobal.reproducir_sfx_click()
			cambiar_seccion("habilidades")
		)
		boton_seccion_habilidades.mouse_entered.connect(_al_hover_sfx)
	if boton_seccion_objetos != null:
		boton_seccion_objetos.pressed.connect(func():
			if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
				GestorGlobal.reproducir_sfx_click()
			cambiar_seccion("objetos")
		)
		boton_seccion_objetos.mouse_entered.connect(_al_hover_sfx)

	# Conexión de controles de Objetos
	if filtro_rareza_obj != null:
		_poblar_filtro_rareza()
		filtro_rareza_obj.item_selected.connect(_al_cambiar_filtro_rareza_obj)
	if filtro_nivel_obj != null:
		_poblar_filtro_nivel()
		filtro_nivel_obj.item_selected.connect(_al_cambiar_filtro_nivel_obj)
	if filtro_rol_obj != null:
		_poblar_filtro_rol()
		filtro_rol_obj.item_selected.connect(_al_cambiar_filtro_rol_obj)
	if boton_limpiar_filtros_obj != null:
		boton_limpiar_filtros_obj.pressed.connect(_al_limpiar_filtros_obj)

	if boton_equipar_obj != null:
		boton_equipar_obj.pressed.connect(_al_equipar_primer_slot_vacio)
		boton_equipar_obj.mouse_entered.connect(_al_hover_sfx)
		_aplicar_estilo_boton_accion(boton_equipar_obj, Color(0.18, 0.88, 0.96, 1.0))
	if boton_mejorar_obj != null:
		boton_mejorar_obj.pressed.connect(_al_mejorar_objeto_seleccionado)
		boton_mejorar_obj.mouse_entered.connect(_al_hover_sfx)
		_aplicar_estilo_boton_accion(boton_mejorar_obj, Color(1.0, 0.76, 0.22, 1.0))
	if boton_vender_obj != null:
		boton_vender_obj.pressed.connect(_al_vender_objeto_seleccionado)
		boton_vender_obj.mouse_entered.connect(_al_hover_sfx)
		_aplicar_estilo_boton_accion(boton_vender_obj, Color(0.95, 0.34, 0.40, 1.0))
		_crear_boton_seleccion_multiple()

	# Reactividad con GlobalInventory
	if GlobalInventory != null:
		GlobalInventory.inventario_actualizado.connect(_refrescar_sistema_objetos)
		GlobalInventory.materiales_actualizados.connect(_refrescar_sistema_objetos)
		if GlobalInventory.has_signal("monedas_atp_actualizadas"):
			GlobalInventory.monedas_atp_actualizadas.connect(_al_actualizar_monedas_atp)

	# Conexión de navegación de héroes por flechas
	if boton_heroe_anterior != null:
		boton_heroe_anterior.pressed.connect(_al_pulsar_heroe_anterior)
		boton_heroe_anterior.mouse_entered.connect(_al_hover_sfx)
	if boton_heroe_siguiente != null:
		boton_heroe_siguiente.pressed.connect(_al_pulsar_heroe_siguiente)
		boton_heroe_siguiente.mouse_entered.connect(_al_hover_sfx)

	_actualizar_indicador_monedas()

	cambiar_seccion("habilidades")
	seleccionar_heroe("lyra")

	if GestorGlobal != null and GestorGlobal.has_method("iniciar_musica_menus"):
		GestorGlobal.iniciar_musica_menus()


func _process(delta: float) -> void:
	# Animar el busto de idle en tiempo real de forma fluida
	if sprite_busto != null and _frames_actuales.size() > 1:
		_tiempo_anim += delta
		var duracion_frame: float = 1.0 / max(1.0, _fps_actual)
		if _tiempo_anim >= duracion_frame:
			_tiempo_anim -= duracion_frame
			_frame_actual = (_frame_actual + 1) % _frames_actuales.size()
			sprite_busto.texture = _frames_actuales[_frame_actual]

	# Animación de respiración / pulso de las flechas indicadoras (sin romper el layout de HBoxContainer)
	_tiempo_flechas += delta
	var escala_pulso: float = 1.0 + sin(_tiempo_flechas * 4.0) * 0.08
	var alpha_pulso: float = 0.85 + sin(_tiempo_flechas * 4.0) * 0.15
	if boton_heroe_anterior != null:
		boton_heroe_anterior.pivot_offset = boton_heroe_anterior.size * 0.5
		boton_heroe_anterior.scale = Vector2(escala_pulso, escala_pulso)
		boton_heroe_anterior.modulate = Color(1.0, 1.0, 1.0, alpha_pulso)
	if boton_heroe_siguiente != null:
		boton_heroe_siguiente.pivot_offset = boton_heroe_siguiente.size * 0.5
		boton_heroe_siguiente.scale = Vector2(escala_pulso, escala_pulso)
		boton_heroe_siguiente.modulate = Color(1.0, 1.0, 1.0, alpha_pulso)


func _al_pulsar_heroe_anterior() -> void:
	_navegar_heroe(-1)


func _al_pulsar_heroe_siguiente() -> void:
	_navegar_heroe(1)


func _navegar_heroe(direccion: int) -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_scroll_heroe"):
		GestorGlobal.reproducir_sfx_scroll_heroe()
	var idx_actual = LISTA_HEROES.find(heroe_seleccionado_id)
	if idx_actual == -1:
		idx_actual = 0
	var nuevo_idx = (idx_actual + direccion + LISTA_HEROES.size()) % LISTA_HEROES.size()
	var nuevo_heroe = LISTA_HEROES[nuevo_idx]
	_animar_transicion_busto(nuevo_heroe, direccion)


func seleccionar_heroe(id_h: String) -> void:
	heroe_seleccionado_id = id_h
	_cargar_busto_heroe(id_h)
	_refrescar_datos_heroe()
	if seccion_actual == "objetos":
		_refrescar_sistema_objetos()


# Transición animada de desplazamiento lateral (scroll/slide) al cambiar de héroe
func _animar_transicion_busto(nuevo_heroe_id: String, direccion: int) -> void:
	if sprite_busto == null or not DATOS_BUSTOS.has(nuevo_heroe_id):
		seleccionar_heroe(nuevo_heroe_id)
		return

	var d_nuevo: Dictionary = DATOS_BUSTOS[nuevo_heroe_id]
	var offset_base: Vector2 = d_nuevo["offset"]
	var desplazamiento_x: float = 120.0 * float(direccion)

	var tween: Tween = create_tween()
	# 1. Desplazar hacia el lado opuesto y desvanecer ligeramente
	tween.tween_property(sprite_busto, "position:x", sprite_busto.position.x - desplazamiento_x, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(sprite_busto, "modulate:a", 0.0, 0.12)
	
	tween.finished.connect(func():
		heroe_seleccionado_id = nuevo_heroe_id
		_cargar_busto_heroe(nuevo_heroe_id)
		_refrescar_datos_heroe()
		if seccion_actual == "objetos":
			_refrescar_sistema_objetos()
			
		# 2. Entrar desde el otro extremo hacia la posición centrada
		sprite_busto.position = Vector2(offset_base.x + desplazamiento_x, offset_base.y)
		sprite_busto.modulate.a = 0.0
		var tween_in: Tween = create_tween()
		tween_in.tween_property(sprite_busto, "position:x", offset_base.x, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween_in.parallel().tween_property(sprite_busto, "modulate:a", 1.0, 0.16)
	)


func _cargar_busto_heroe(id_h: String) -> void:
	if not DATOS_BUSTOS.has(id_h) or sprite_busto == null:
		return

	var d: Dictionary = DATOS_BUSTOS[id_h]
	var patron_ruta: String = d["patron_ruta"]
	var cantidad: int = d["hframes"]
	_frames_actuales.clear()
	for i in range(cantidad):
		var ruta_frame: String = patron_ruta % i
		if ResourceLoader.exists(ruta_frame):
			var tex := load(ruta_frame) as Texture2D
			if tex != null:
				_frames_actuales.append(tex)
	for i in range(cantidad - 2, 0, -1):
		var ruta_rev: String = patron_ruta % i
		if ResourceLoader.exists(ruta_rev):
			var tex_rev := load(ruta_rev) as Texture2D
			if tex_rev != null:
				_frames_actuales.append(tex_rev)
	if not _frames_actuales.is_empty():
		sprite_busto.texture = _frames_actuales[0]
		sprite_busto.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_hframes_actual = _frames_actuales.size()
		_fps_actual = d["fps"]
		sprite_busto.hframes = 1
		sprite_busto.vframes = 1
		sprite_busto.frame = 0
		_frame_actual = 0
		_tiempo_anim = 0.0

		sprite_busto.scale = d["escala"]
		sprite_busto.position = d["offset"]


func _refrescar_datos_heroe() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor == null:
		return

	var datos_progreso: Dictionary = gestor.asegurar_datos_progreso_heroe(heroe_seleccionado_id)
	var datos_catalogo: Dictionary = gestor.catalogo_heroes.get(heroe_seleccionado_id, {})

	etiqueta_nombre.text = datos_catalogo.get("nombre", heroe_seleccionado_id.capitalize())
	etiqueta_rol.text = datos_catalogo.get("rol", "Héroe Celular")

	var nivel: int = int(datos_progreso.get("nivel", 1))
	var xp: int = int(datos_progreso.get("experiencia", 0))
	var xp_req: int = gestor.obtener_xp_requerida_para_siguiente_nivel(nivel)
	var pts_disp: int = int(datos_progreso.get("puntos_habilidad_disponibles", 0))

	etiqueta_nivel.text = "NIVEL %d / 10" % nivel
	if nivel >= 10:
		barra_experiencia.max_value = 1
		barra_experiencia.value = 1
		etiqueta_xp_texto.text = "¡NIVEL MÁXIMO!"
	else:
		barra_experiencia.max_value = xp_req if xp_req > 0 else 100
		barra_experiencia.value = xp
		etiqueta_xp_texto.text = "%d / %d XP" % [xp, xp_req]

	etiqueta_puntos_disp.text = "PUNTOS DISPONIBLES: %d" % pts_disp

	# Estadísticas escaladas
	var stats = gestor.obtener_estadisticas_escaladas(heroe_seleccionado_id)
	etiqueta_hp.text = "❤️ Vida Máx: %d" % int(stats.get("vida_maxima", 100))
	etiqueta_ataque.text = "⚔️ Poder Ataque: %.1f" % float(stats.get("ataque", 18))
	etiqueta_defensa.text = "🛡️ Defensa: %d" % int(stats.get("defensa", 5))
	var tiempo_atq: float = float(datos_catalogo.get("tiempo_entre_ataques", 1.0)) * float(stats.get("multiplicador_tiempo_ataque", 1.0))
	etiqueta_cadencia.text = "⚡ Cadencia: %.2fs" % tiempo_atq

	# Configurar textos y botones según el héroe seleccionado
	_actualizar_paneles_habilidades(datos_progreso, pts_disp)
	_actualizar_panel_evolucion_hab1()


var _contenedor_evo_hab1: VBoxContainer = null
var _btn_toggle_evo_hab1: Button = null
var _evo_desplegada: bool = false
var _panel_evolucion_hab1: PanelContainer = null
var _lbl_evo_titulo: Label = null
var _lbl_evo_desc: Label = null
var _popup_evo_bloqueada: PanelContainer = null

func _actualizar_panel_evolucion_hab1() -> void:
	if _scroll_habilidades == null or _scroll_habilidades.get_child_count() == 0:
		return
	var cont_hab := _scroll_habilidades.get_child(0) as VBoxContainer
	if cont_hab == null:
		return
	if _contenedor_evo_hab1 == null:
		_contenedor_evo_hab1 = VBoxContainer.new()
		_contenedor_evo_hab1.name = "ContenedorEvolucionHab1"
		_contenedor_evo_hab1.add_theme_constant_override("separation", 6)
		cont_hab.add_child(_contenedor_evo_hab1)
		cont_hab.move_child(_contenedor_evo_hab1, mini(1, cont_hab.get_child_count() - 1))

		_btn_toggle_evo_hab1 = Button.new()
		_btn_toggle_evo_hab1.name = "BtnToggleEvolucionHab1"
		_btn_toggle_evo_hab1.custom_minimum_size = Vector2(92, 26)
		_btn_toggle_evo_hab1.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_btn_toggle_evo_hab1.focus_mode = Control.FOCUS_NONE
		_btn_toggle_evo_hab1.text = "Evolución"
		var st_btn := StyleBoxFlat.new()
		st_btn.bg_color = Color(0.14, 0.10, 0.28, 0.96)
		st_btn.set_corner_radius_all(6)
		var st_btn_h := st_btn.duplicate() as StyleBoxFlat
		st_btn_h.bg_color = Color(0.24, 0.16, 0.45, 1.0)
		_btn_toggle_evo_hab1.add_theme_stylebox_override("normal", st_btn)
		_btn_toggle_evo_hab1.add_theme_stylebox_override("hover", st_btn_h)
		_btn_toggle_evo_hab1.add_theme_stylebox_override("pressed", st_btn_h)
		_btn_toggle_evo_hab1.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
		_btn_toggle_evo_hab1.add_theme_font_size_override("font_size", 11)
		_btn_toggle_evo_hab1.pressed.connect(func():
			_evo_desplegada = not _evo_desplegada
			_panel_evolucion_hab1.visible = _evo_desplegada
		)
		var col_pas1 := boton_comprar_pasiva1.get_parent() if boton_comprar_pasiva1 != null else _contenedor_evo_hab1
		col_pas1.add_child(_btn_toggle_evo_hab1)
		if boton_comprar_pasiva1 != null and col_pas1 == boton_comprar_pasiva1.get_parent():
			col_pas1.move_child(_btn_toggle_evo_hab1, boton_comprar_pasiva1.get_index())

		var script_anillo := load("res://scripts/AnilloEvolucionHUD.gd") as GDScript
		if script_anillo != null:
			var an := Control.new()
			an.set_script(script_anillo)
			an.set("desbloqueada", true)
			an.set("carga", 90.0)
			_btn_toggle_evo_hab1.add_child(an)
			an.set_process(true)
			an.visible = true

		_panel_evolucion_hab1 = PanelContainer.new()
		_panel_evolucion_hab1.name = "PanelEvolucionHab1"
		_panel_evolucion_hab1.visible = _evo_desplegada
		_panel_evolucion_hab1.mouse_filter = Control.MOUSE_FILTER_STOP
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.09, 0.16, 0.92)
		st.border_color = Color(0.95, 0.78, 0.25, 0.85)
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		st.set_content_margin_all(10)
		_panel_evolucion_hab1.add_theme_stylebox_override("panel", st)

		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 4)
		_panel_evolucion_hab1.add_child(vb)

		_lbl_evo_titulo = Label.new()
		_lbl_evo_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lbl_evo_titulo.add_theme_font_size_override("font_size", 14)
		vb.add_child(_lbl_evo_titulo)

		_lbl_evo_desc = Label.new()
		_lbl_evo_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lbl_evo_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_lbl_evo_desc.add_theme_font_size_override("font_size", 12)
		vb.add_child(_lbl_evo_desc)

		_contenedor_evo_hab1.add_child(_panel_evolucion_hab1)

		if boton_subir_nivel_prueba != null and boton_subir_nivel_prueba.get_parent() != null:
			var padre_pruebas := boton_subir_nivel_prueba.get_parent()
			if padre_pruebas.get_node_or_null("BotonPruebaEvolucion") == null:
				var btn_pr_evo := boton_subir_nivel_prueba.duplicate() as Button
				btn_pr_evo.name = "BotonPruebaEvolucion"
				btn_pr_evo.text = "⚡ Desbloq./Bloq. Evolución (Pruebas)"
				btn_pr_evo.pressed.connect(func():
					var g_pr := get_node_or_null("/root/GestorGlobal")
					if g_pr != null and "evoluciones_habilidad_desbloqueadas" in g_pr:
						var dic: Dictionary = g_pr.get("evoluciones_habilidad_desbloqueadas")
						dic[heroe_seleccionado_id] = not bool(dic.get(heroe_seleccionado_id, false))
						if g_pr.has_method("guardar_progreso_en_disco"):
							g_pr.call("guardar_progreso_en_disco")
						_actualizar_panel_evolucion_hab1()
				)
				padre_pruebas.add_child(btn_pr_evo)
				padre_pruebas.move_child(btn_pr_evo, boton_subir_nivel_prueba.get_index() + 1)

		_popup_evo_bloqueada = PanelContainer.new()
		_popup_evo_bloqueada.visible = false
		_popup_evo_bloqueada.z_index = 40
		_popup_evo_bloqueada.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st_p := StyleBoxFlat.new()
		st_p.bg_color = Color(0.05, 0.08, 0.14, 0.96)
		st_p.border_color = Color(0.35, 0.85, 1.0, 0.95)
		st_p.set_border_width_all(2)
		st_p.set_corner_radius_all(8)
		st_p.set_content_margin_all(8)
		_popup_evo_bloqueada.add_theme_stylebox_override("panel", st_p)
		var lbl_p := Label.new()
		lbl_p.text = "Se desbloquea en el Modo Supervivencia"
		lbl_p.add_theme_font_size_override("font_size", 12)
		lbl_p.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0))
		_popup_evo_bloqueada.add_child(lbl_p)
		add_child(_popup_evo_bloqueada)

		_panel_evolucion_hab1.mouse_entered.connect(func():
			var g := get_node_or_null("/root/GestorGlobal")
			var desb: bool = g != null and g.has_method("esta_evolucion_desbloqueada") and bool(g.call("esta_evolucion_desbloqueada", heroe_seleccionado_id))
			if not desb and _popup_evo_bloqueada != null:
				_popup_evo_bloqueada.visible = true
				_popup_evo_bloqueada.global_position = _panel_evolucion_hab1.get_global_rect().position + Vector2(12, -38)
		)
		_panel_evolucion_hab1.mouse_exited.connect(func():
			if _popup_evo_bloqueada != null:
				_popup_evo_bloqueada.visible = false
		)
		_panel_evolucion_hab1.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
				var g := get_node_or_null("/root/GestorGlobal")
				var desb: bool = g != null and g.has_method("esta_evolucion_desbloqueada") and bool(g.call("esta_evolucion_desbloqueada", heroe_seleccionado_id))
				if not desb and _popup_evo_bloqueada != null:
					_popup_evo_bloqueada.visible = not _popup_evo_bloqueada.visible
					_popup_evo_bloqueada.global_position = _panel_evolucion_hab1.get_global_rect().position + Vector2(12, -38)
		)

	var info_evo := {
		"lyra": ["EVOLUCIÓN 1.ª HAB.: Crono-Desatada", "Extiende la duración de Desatada (+3.5s) y ralentiza el tiempo de todos los enemigos, jefes, sus ataques y proyectiles mientras Lyra y sus aliados se mueven normal, otorgando un aumento brutal de daño a Lyra."],
		"macrofago": ["EVOLUCIÓN 1.ª HAB.: Titán Inamovible", "Extiende la duración del Escudo (+3.0s). Phagos crece mucho más de tamaño, aumenta su daño (+35%), obtiene inmunidad a ralentizaciones/empuje, ralentiza a los enemigos en un área grande y sus ataques básicos golpean en área aturdiendo brevemente."],
		"dendritica": ["EVOLUCIÓN 1.ª HAB.: Santuario Inmune", "Extiende la duración de la curación (+2.5s), vuelve a Aura y a todos sus compañeros inmunes al daño mientras dure activa su habilidad de curación y aplica Vulnerabilidad Enzimática (+daño recibido) a todos los enemigos en pantalla."]
	}
	var datos_e: Array = info_evo.get(heroe_seleccionado_id, ["EVOLUCIÓN 1.ª HAB.", "Evolución especial de primera habilidad."])
	var g := get_node_or_null("/root/GestorGlobal")
	var desbloqueada: bool = g != null and g.has_method("esta_evolucion_desbloqueada") and bool(g.call("esta_evolucion_desbloqueada", heroe_seleccionado_id))
	_lbl_evo_titulo.text = str(datos_e[0]) + ("  [DESBLOQUEADA]" if desbloqueada else "  [BLOQUEADA]")
	_lbl_evo_titulo.add_theme_color_override("font_color", Color(1.0, 0.90, 0.32) if desbloqueada else Color(0.68, 0.72, 0.80))
	_lbl_evo_desc.text = str(datos_e[1])
	_panel_evolucion_hab1.modulate = Color.WHITE if desbloqueada else Color(0.70, 0.72, 0.78, 0.55)


func _actualizar_paneles_habilidades(datos_progreso: Dictionary, pts_disp: int) -> void:
	match heroe_seleccionado_id:
		"lyra":
			etiqueta_pasiva1_titulo.text = "Pasiva 1: Maestría Táctica (Arco & Daga)"
			etiqueta_pasiva1_desc.text = "Combina ambas armas: cada 3er ataque a distancia hace retroceder e inmoviliza al objetivo por 1.0s, y cada 3er ataque cuerpo a cuerpo lo envenena. En modo Desatada todos los ataques envenenan."

			etiqueta_pasiva2_titulo.text = "Pasiva 2: Escudo de Supervivencia Celular"
			etiqueta_pasiva2_desc.text = "Al recibir un golpe letal que fuera a derrotar a Lyra, la salva dejándola con 1 PV y despliega un escudo protector morado con rayos que la vuelve completamente inmune al daño durante 3.0s."

			etiqueta_act1_titulo.text = "Activable 1: Desatada (Base Nivel 1) + Mejora"
			etiqueta_act1_desc.text = "Entra en frenesí bioluminiscente aumentando daño y velocidad.\nMejora (3 pts): Al dar orden de movimiento lejana (> rango a distancia), Lyra se teletransporta instantáneamente al destino."

			etiqueta_act2_titulo.text = "Activable 2: Ráfaga Sucesiva de Flechas"
			etiqueta_act2_desc.text = "Desata una rápida sucesión de 5 flechas direccionadas de alto impacto hacia el blanco dentro de su alcance."

		"macrofago":
			etiqueta_pasiva1_titulo.text = "Pasiva 1: Regeneración Fagocítica Permanente"
			etiqueta_pasiva1_desc.text = "Tiene una probabilidad permanente del 22% de restaurar salud al recibir cualquier impacto, sin necesidad de tener el escudo activo."

			etiqueta_pasiva2_titulo.text = "Pasiva 2: Contraataque Ácido con Escudo"
			etiqueta_pasiva2_desc.text = "Mientras el Escudo Fagocítico esté activo, devuelve un 35% del daño recibido en cuerpo a cuerpo y ralentiza al atacante."

			etiqueta_act1_titulo.text = "Activable 1: Escudo Fagocítico (Base Nivel 1) + Mejora"
			etiqueta_act1_desc.text = "Crea una bio-burbuja protectora que absorbe daño y mitiga ataques.\nMejora (3 pts): El efecto de repeler y empujar a los enemigos cercanos se activa periódicamente cada 1.6s mientras el escudo esté activo."

			etiqueta_act2_titulo.text = "Activable 2: Provocación Celular (Taunt)"
			etiqueta_act2_desc.text = "Emite un pulso de alcance global que fuerza a todos los patógenos en el campo de batalla a fijar a Phagos como objetivo de ataque, sin importar la distancia."

		"dendritica":
			etiqueta_pasiva1_titulo.text = "Pasiva 1: Expansión de Curación y Ralentización"
			etiqueta_pasiva1_desc.text = "Aumenta en gran medida el área celular de curación (+150%, radio 2.5x) y ralentiza constantemente un 45% a todos los enemigos dentro de ella."

			etiqueta_pasiva2_titulo.text = "Pasiva 2: Vulnerabilidad Enzimática"
			etiqueta_pasiva2_desc.text = "Su ataque básico tiene una probabilidad (20%) de dejar vulnerable al enemigo, aumentando todo el daño que reciba de Aura y sus aliados un 15%."

			etiqueta_act1_titulo.text = "Activable 1: Aura Regenerativa (Base Nivel 1) + Mejora"
			etiqueta_act1_desc.text = "Crea un área celular en el suelo que regenera vida a Aura y a todos los aliados dentro.\nMejora (3 pts): Incrementa la eficacia curativa y mantiene la zona activa durante el avance táctico."

			etiqueta_act2_titulo.text = "Activable 2: Escudo de Resonancia Vital"
			etiqueta_act2_desc.text = "Proyecta un escudo bioenergético de emergencia sobre todos los aliados y Aura, otorgando protección y +20% de velocidad."

	# Asignar iconos correspondientes a la izquierda de cada descripción
	if ICONOS_HABILIDADES.has(heroe_seleccionado_id):
		var iconos = ICONOS_HABILIDADES[heroe_seleccionado_id]
		if icono_pasiva_1 != null:
			icono_pasiva_1.texture = iconos.get("pasiva1")
		if icono_pasiva_2 != null:
			icono_pasiva_2.texture = iconos.get("pasiva2")
		if icono_activable_1 != null:
			icono_activable_1.texture = iconos.get("act1")
		if icono_activable_2 != null:
			icono_activable_2.texture = iconos.get("act2")

	# Estado de botones
	_configurar_boton_habilidad(boton_comprar_pasiva1, datos_progreso.get("pasiva_1_desbloqueada", false), 2, pts_disp)
	_configurar_boton_habilidad(boton_comprar_pasiva2, datos_progreso.get("pasiva_2_desbloqueada", false), 2, pts_disp)
	_configurar_boton_habilidad(boton_comprar_mejora_act, datos_progreso.get("mejora_activable_desbloqueada", false), 3, pts_disp)
	_configurar_boton_habilidad(boton_comprar_segunda_act, datos_progreso.get("segunda_activable_desbloqueada", false), 3, pts_disp)


func _configurar_boton_habilidad(btn: Button, desbloqueada: bool, costo: int, pts_disp: int) -> void:
	if btn == null:
		return
	if desbloqueada:
		btn.text = "ADQUIRIDA ✓"
		btn.disabled = true
		btn.modulate = Color(0.4, 1.4, 0.6, 1.0)
	else:
		btn.text = "Desbloquear (%d pts)" % costo
		if pts_disp >= costo:
			btn.disabled = false
			btn.modulate = Color(1.2, 1.0, 0.4, 1.0)
		else:
			btn.disabled = true
			btn.modulate = Color(0.6, 0.6, 0.6, 0.7)


func _intentar_compra(tipo_habilidad: String) -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("desbloquear_habilidad"):
		gestor.desbloquear_habilidad(heroe_seleccionado_id, tipo_habilidad)


func _al_pulsar_resetear() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("restablecer_puntos_habilidad"):
		gestor.restablecer_puntos_habilidad(heroe_seleccionado_id)


func _al_pulsar_resetear_nivel() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("restablecer_nivel_heroe"):
		gestor.restablecer_nivel_heroe(heroe_seleccionado_id)
		_refrescar_datos_heroe()


func _al_pulsar_subir_nivel_prueba() -> void:
	var gestor = get_node_or_null("/root/GestorGlobal")
	if gestor != null and gestor.has_method("subir_nivel_heroe_prueba"):
		gestor.subir_nivel_heroe_prueba(heroe_seleccionado_id)
		_refrescar_datos_heroe()


func _al_actualizar_habilidades_heroe(id_h: String) -> void:
	if id_h == heroe_seleccionado_id:
		_refrescar_datos_heroe()


func _al_actualizar_xp_heroe(id_h: String, _exp_act: int, _exp_req: int) -> void:
	if id_h == heroe_seleccionado_id:
		_refrescar_datos_heroe()


func _al_subir_nivel_heroe(id_h: String, _nuevo_nivel: int) -> void:
	if id_h == heroe_seleccionado_id:
		_refrescar_datos_heroe()


func _al_hover_sfx() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_hover"):
		GestorGlobal.reproducir_sfx_hover()


func _al_hover_objeto_sfx() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_hover_objeto"):
		GestorGlobal.reproducir_sfx_hover_objeto()


func _al_seleccionar_objeto_sfx() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_seleccion_objeto"):
		GestorGlobal.reproducir_sfx_seleccion_objeto()


func _al_pulsar_volver() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
		GestorGlobal.reproducir_sfx_click()
	get_tree().change_scene_to_file(RUTA_MENU_PRINCIPAL)


# ==============================================================================
# GESTIÓN DE PESTAÑAS: HABILIDADES VS OBJETOS
# ==============================================================================

func cambiar_seccion(nueva_seccion: String) -> void:
	seccion_actual = nueva_seccion
	var es_hab: bool = (seccion_actual == "habilidades")
	
	if vbox_habilidades != null:
		vbox_habilidades.visible = es_hab
	if vbox_objetos != null:
		vbox_objetos.visible = not es_hab
		
	# Modulación de botones de sección
	if boton_seccion_habilidades != null:
		boton_seccion_habilidades.modulate = Color(1.2, 1.2, 1.2, 1.0) if es_hab else Color(0.6, 0.6, 0.7, 0.8)
	if boton_seccion_objetos != null:
		boton_seccion_objetos.modulate = Color(1.2, 1.2, 1.2, 1.0) if not es_hab else Color(0.6, 0.6, 0.7, 0.8)

	if not es_hab:
		_refrescar_sistema_objetos()


# ==============================================================================
# SISTEMA DE OBJETOS INTEGRADO EN VENTANA DE HÉROES
# ==============================================================================

func _poblar_filtro_rareza() -> void:
	filtro_rareza_obj.clear()
	filtro_rareza_obj.add_item("Todas las Rarezas", 0)
	filtro_rareza_obj.set_item_metadata(0, -1)
	filtro_rareza_obj.add_item("Común", 1)
	filtro_rareza_obj.set_item_metadata(1, Item.Rareza.COMUN)
	filtro_rareza_obj.add_item("Raro", 2)
	filtro_rareza_obj.set_item_metadata(2, Item.Rareza.RARO)
	filtro_rareza_obj.add_item("Épico", 3)
	filtro_rareza_obj.set_item_metadata(3, Item.Rareza.EPICO)
	filtro_rareza_obj.add_item("Legendario", 4)
	filtro_rareza_obj.set_item_metadata(4, Item.Rareza.LEGENDARIO)
	filtro_rareza_obj.select(0)


func _poblar_filtro_nivel() -> void:
	filtro_nivel_obj.clear()
	filtro_nivel_obj.add_item("Todos los Niveles", 0)
	filtro_nivel_obj.set_item_metadata(0, 0)
	for n in range(1, 11):
		filtro_nivel_obj.add_item("Nivel %d" % n, n)
		filtro_nivel_obj.set_item_metadata(n, n)
	filtro_nivel_obj.select(0)


func _poblar_filtro_rol() -> void:
	if filtro_rol_obj == null:
		return
	filtro_rol_obj.clear()
	filtro_rol_obj.add_item("Todos los Roles", 0)
	filtro_rol_obj.set_item_metadata(0, -1)
	filtro_rol_obj.add_item("Universal", 1)
	filtro_rol_obj.set_item_metadata(1, Item.RolCelular.TODOS)
	filtro_rol_obj.add_item("Rango", 2)
	filtro_rol_obj.set_item_metadata(2, Item.RolCelular.RANGO)
	filtro_rol_obj.add_item("Tanque", 3)
	filtro_rol_obj.set_item_metadata(3, Item.RolCelular.TANQUE)
	filtro_rol_obj.add_item("Sanador", 4)
	filtro_rol_obj.set_item_metadata(4, Item.RolCelular.SANADOR)
	filtro_rol_obj.add_item("Asesino", 5)
	filtro_rol_obj.set_item_metadata(5, Item.RolCelular.ASESINO)
	filtro_rol_obj.select(0)


func _al_cambiar_filtro_rareza_obj(idx: int) -> void:
	filtro_rareza_activa_obj = int(filtro_rareza_obj.get_item_metadata(idx))
	_refrescar_cuadricula_items()


func _al_cambiar_filtro_nivel_obj(idx: int) -> void:
	filtro_nivel_activo_obj = int(filtro_nivel_obj.get_item_metadata(idx))
	_refrescar_cuadricula_items()


func _al_cambiar_filtro_rol_obj(idx: int) -> void:
	filtro_rol_activo_obj = int(filtro_rol_obj.get_item_metadata(idx))
	_refrescar_cuadricula_items()


func _al_limpiar_filtros_obj() -> void:
	filtro_rareza_activa_obj = -1
	filtro_nivel_activo_obj = 0
	filtro_rol_activo_obj = -1
	if filtro_rareza_obj != null: filtro_rareza_obj.select(0)
	if filtro_nivel_obj != null: filtro_nivel_obj.select(0)
	if filtro_rol_obj != null: filtro_rol_obj.select(0)
	_refrescar_cuadricula_items()


func _al_actualizar_monedas_atp(_nuevo_total: int) -> void:
	_actualizar_indicador_monedas()


func _actualizar_indicador_monedas() -> void:
	if GlobalInventory == null:
		return
	if etiqueta_cantidad_atp != null:
		var texto_atp: String = "%d ATP" % GlobalInventory.monedas_atp
		var cant_items: int = GlobalInventory.lista_items_inventario.size()
		var max_items: int = GlobalInventory.CAPACIDAD_MAXIMA_INVENTARIO
		etiqueta_cantidad_atp.text = "%s  |  Espacio: %d/%d" % [texto_atp, cant_items, max_items]
	if icono_moneda_atp != null and icono_moneda_atp.texture == null:
		var ruta = "res://sprites/Items/Moneda/chispa_atp.png"
		if ResourceLoader.exists(ruta):
			icono_moneda_atp.texture = load(ruta)


func _refrescar_sistema_objetos() -> void:
	if GlobalInventory != null:
		var filtrados: Array[Item] = []
		for it in items_seleccionados_venta:
			if it != null and it in GlobalInventory.lista_items_inventario and not (it in filtrados):
				filtrados.append(it)
		items_seleccionados_venta = filtrados
	_actualizar_indicador_monedas()
	_refrescar_ranuras_heroe_obj()
	_refrescar_cuadricula_items()
	_refrescar_panel_detalles_obj()


func _refrescar_ranuras_heroe_obj() -> void:
	if contenedor_ranuras_heroe == null or GlobalInventory == null:
		return
	for hijo in contenedor_ranuras_heroe.get_children():
		hijo.queue_free()

	var slots: Array = GlobalInventory.obtener_slots_heroe(heroe_seleccionado_id)
	for i in range(3):
		var panel_s: PanelContainer = PanelContainer.new()
		panel_s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel_s.custom_minimum_size = Vector2(0, 52)
		
		var hbox_s: HBoxContainer = HBoxContainer.new()
		hbox_s.add_theme_constant_override("separation", 6)
		panel_s.add_child(hbox_s)

		var lbl_tag: Label = Label.new()
		lbl_tag.text = " %d: " % (i + 1)
		hbox_s.add_child(lbl_tag)

		var item_en_slot: Item = slots[i] as Item
		if item_en_slot != null:
			var btn_slot: Button = Button.new()
			btn_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_slot.focus_mode = Control.FOCUS_NONE
			btn_slot.alignment = HORIZONTAL_ALIGNMENT_CENTER
			# Mostrar únicamente el icono/sprite del ítem en el slot, sin nombre ni nivel
			btn_slot.text = ""
			btn_slot.modulate = item_en_slot.obtener_color_rareza()
			if item_en_slot.icono != null:
				btn_slot.icon = item_en_slot.icono
				btn_slot.expand_icon = true

			var item_ref = item_en_slot
			btn_slot.mouse_entered.connect(_al_hover_objeto_sfx)
			btn_slot.pressed.connect(func():
				_al_seleccionar_objeto_sfx()
				item_seleccionado_obj = item_ref
				_refrescar_panel_detalles_obj()
			)
			hbox_s.add_child(btn_slot)

			var btn_un: Button = Button.new()
			btn_un.text = "✖"
			btn_un.tooltip_text = "Desequipar este objeto"
			var s_idx = i
			btn_un.pressed.connect(func():
				GlobalInventory.desequipar_item(heroe_seleccionado_id, s_idx)
				if item_seleccionado_obj == item_ref:
					item_seleccionado_obj = null
				_refrescar_sistema_objetos()
				_refrescar_datos_heroe()
			)
			hbox_s.add_child(btn_un)
		else:
			var lbl_vacio: Label = Label.new()
			lbl_vacio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl_vacio.text = "<Vacío>"
			lbl_vacio.modulate = Color(0.4, 0.4, 0.5, 0.8)
			hbox_s.add_child(lbl_vacio)

		contenedor_ranuras_heroe.add_child(panel_s)


func _refrescar_cuadricula_items() -> void:
	if cuadricula_items == null or GlobalInventory == null:
		return
	for hijo in cuadricula_items.get_children():
		hijo.queue_free()

	# Obtener lista completa de ítems disponibles en el inventario
	var items_a_mostrar: Array[Item] = []
	for it in GlobalInventory.lista_items_inventario:
		if it != null:
			items_a_mostrar.append(it)

	# Ordenar para que las copias del mismo ítem se agrupen una al lado de la otra:
	# Criterio: Rareza descendente -> Nombre/ID alfabético -> Nivel descendente
	items_a_mostrar.sort_custom(func(a: Item, b: Item) -> bool:
		if a.rareza != b.rareza:
			return a.rareza > b.rareza
		if a.id != b.id:
			return a.nombre.nocasecmp_to(b.nombre) < 0
		return a.nivel > b.nivel
	)

	# Conjunto de IDs poseídos para conocer cuáles han sido descubiertos/obtenidos
	var ids_poseidos: Dictionary = {}
	for it in items_a_mostrar:
		ids_poseidos[it.id] = true

	# Recorrer todos los ítems del inventario mostrando cada copia individual
	for item in items_a_mostrar:
		# Filtro de rareza
		if filtro_rareza_activa_obj != -1 and item.rareza != filtro_rareza_activa_obj:
			continue
		# Filtro de nivel
		if filtro_nivel_activo_obj != 0 and item.nivel != filtro_nivel_activo_obj:
			continue
		# Filtro de rol
		if filtro_rol_activo_obj != -1:
			var coincide_rol: bool = false
			if filtro_rol_activo_obj == int(Item.RolCelular.TODOS):
				for r in item.roles_permitidos:
					if int(r) == int(Item.RolCelular.TODOS):
						coincide_rol = true
						break
				if item.roles_permitidos.is_empty():
					coincide_rol = true
			else:
				for r in item.roles_permitidos:
					if int(r) == filtro_rol_activo_obj:
						coincide_rol = true
						break
			if not coincide_rol:
				continue

		var btn_item: Button = Button.new()
		btn_item.custom_minimum_size = Vector2(58, 58)
		
		if item.icono != null:
			btn_item.icon = item.icono
			btn_item.expand_icon = true
			btn_item.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			btn_item.text = item.nombre.substr(0, 4)

		btn_item.tooltip_text = "%s (Nv. %d)\n%s\n[Clic derecho o Ctrl+Clic para seleccionar para venta]" % [item.nombre, item.nivel, item.obtener_descripcion_efecto()]
		btn_item.modulate = Color.WHITE

		var esta_en_lote: bool = item in items_seleccionados_venta
		if esta_en_lote:
			btn_item.modulate = Color(1.0, 0.72, 0.78, 1.0)
			var st_sel := StyleBoxFlat.new()
			st_sel.bg_color = Color(0.28, 0.10, 0.16, 0.92)
			st_sel.border_color = Color(1.0, 0.40, 0.50, 1.0)
			st_sel.set_border_width_all(2)
			st_sel.set_corner_radius_all(6)
			btn_item.add_theme_stylebox_override("normal", st_sel)
			btn_item.add_theme_stylebox_override("hover", st_sel)
			var badge_chk := Label.new()
			badge_chk.text = "✓"
			badge_chk.position = Vector2(40.0, 2.0)
			badge_chk.add_theme_font_size_override("font_size", 14)
			badge_chk.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
			badge_chk.add_theme_color_override("font_outline_color", Color(0.15, 0.0, 0.05, 1.0))
			badge_chk.add_theme_constant_override("outline_size", 3)
			btn_item.add_child(badge_chk)
		elif item_seleccionado_obj == item:
			# Si es el ítem actualmente seleccionado, darle un realce visual
			btn_item.modulate = Color(1.2, 1.2, 1.2)

		var curr_item = item
		btn_item.mouse_entered.connect(_al_hover_objeto_sfx)
		btn_item.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				_al_seleccionar_objeto_sfx()
				_alternar_item_en_seleccion_venta(curr_item)
				get_viewport().set_input_as_handled()
		)
		btn_item.pressed.connect(func():
			if ScrollTactil.es_arrastre_o_reciente(_scroll_cuadricula):
				return
			_al_seleccionar_objeto_sfx()
			item_seleccionado_obj = curr_item
			if modo_seleccion_multiple_obj or Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_SHIFT):
				_alternar_item_en_seleccion_venta(curr_item)
			else:
				_refrescar_cuadricula_items()
				_refrescar_panel_detalles_obj()
		)
		cuadricula_items.add_child(btn_item)

	# Mostrar artefactos no descubiertos del catálogo maestro con silueta oscura al final
	var catalogo: Array[Dictionary] = FabricaDeDrops.obtener_catalogo_maestro()
	for d in catalogo:
		var item_id: String = d["id"]
		if ids_poseidos.has(item_id):
			continue # Ya se muestran sus copias reales

		var descubierto: bool = GlobalInventory.esta_item_descubierto(item_id)
		if descubierto:
			continue # Si está descubierto pero no tiene copias en inventario (p.ej. equipado), no lo repetimos como bloqueado

		var item_fantasma: Item = FabricaDeDrops.instanciar_item_desde_datos(d, 1)
		if item_fantasma == null:
			continue

		# Aplicar filtros al fantasma
		if filtro_rareza_activa_obj != -1 and item_fantasma.rareza != filtro_rareza_activa_obj:
			continue
		if filtro_nivel_activo_obj != 0 and item_fantasma.nivel != filtro_nivel_activo_obj:
			continue
		if filtro_rol_activo_obj != -1:
			var coincide_rol: bool = false
			if filtro_rol_activo_obj == int(Item.RolCelular.TODOS):
				for r in item_fantasma.roles_permitidos:
					if int(r) == int(Item.RolCelular.TODOS):
						coincide_rol = true
						break
				if item_fantasma.roles_permitidos.is_empty():
					coincide_rol = true
			else:
				for r in item_fantasma.roles_permitidos:
					if int(r) == filtro_rol_activo_obj:
						coincide_rol = true
						break
			if not coincide_rol:
				continue

		var btn_fantasma: Button = Button.new()
		btn_fantasma.custom_minimum_size = Vector2(58, 58)
		if item_fantasma.icono != null:
			btn_fantasma.icon = item_fantasma.icono
			btn_fantasma.expand_icon = true
			btn_fantasma.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			btn_fantasma.text = item_fantasma.nombre.substr(0, 4)

		btn_fantasma.tooltip_text = "??? [No Descubierto]\n%s" % item_fantasma.nombre
		btn_fantasma.modulate = Color(0.12, 0.14, 0.18, 0.72)

		var curr_f = item_fantasma
		btn_fantasma.mouse_entered.connect(_al_hover_objeto_sfx)
		btn_fantasma.pressed.connect(func():
			_al_seleccionar_objeto_sfx()
			item_seleccionado_obj = curr_f
			_refrescar_panel_detalles_obj()
		)
		cuadricula_items.add_child(btn_fantasma)


func _refrescar_panel_detalles_obj() -> void:
	if item_seleccionado_obj == null:
		if icono_detalle_grande != null: icono_detalle_grande.texture = null
		if etiqueta_detalle_nombre_obj != null:
			etiqueta_detalle_nombre_obj.text = "Selecciona un objeto"
			etiqueta_detalle_nombre_obj.modulate = Color(0.8, 0.8, 0.8)
		if etiqueta_detalle_desc_obj != null:
			etiqueta_detalle_desc_obj.text = "Haz clic en cualquier objeto de la cuadrícula superior para ver detalles, equiparlo, mejorarlo o venderlo."
		if boton_equipar_obj != null: boton_equipar_obj.disabled = true
		if boton_mejorar_obj != null:
			boton_mejorar_obj.disabled = true
			boton_mejorar_obj.text = "Mejorar Nivel"
		if boton_vender_obj != null:
			if items_seleccionados_venta.size() > 0:
				var total_atp_vacio: int = _calcular_total_atp_seleccionados()
				boton_vender_obj.disabled = false
				boton_vender_obj.text = "Vender (%d) (+%d ATP)" % [items_seleccionados_venta.size(), total_atp_vacio]
			else:
				boton_vender_obj.disabled = true
				boton_vender_obj.text = "Vender"
		return

	var it: Item = item_seleccionado_obj
	var esta_en_inventario: bool = it in GlobalInventory.lista_items_inventario
	var descubierto: bool = GlobalInventory.esta_item_descubierto(it.id) or esta_en_inventario

	if icono_detalle_grande != null:
		icono_detalle_grande.texture = it.icono
		if descubierto:
			icono_detalle_grande.modulate = Color.WHITE
		else:
			# Silueta oscura en el panel de detalles para ítems no desbloqueados
			icono_detalle_grande.modulate = Color(0.15, 0.17, 0.22, 0.8)

	if etiqueta_detalle_nombre_obj != null:
		if descubierto:
			etiqueta_detalle_nombre_obj.text = "%s (Nv. %d/10)" % [it.nombre, it.nivel]
			etiqueta_detalle_nombre_obj.modulate = it.obtener_color_rareza()
		else:
			etiqueta_detalle_nombre_obj.text = "%s [BLOQUEADO]" % it.nombre
			etiqueta_detalle_nombre_obj.modulate = Color(0.65, 0.65, 0.7)

	var roles_heroe: Array = GlobalInventory.obtener_roles_de_heroe(heroe_seleccionado_id)
	var compatible: bool = it.es_compatible_con_rol(roles_heroe)
	var copias_disp: int = GlobalInventory.contar_copias_disponibles(it) if descubierto else 0
	var copias_req: int = GlobalInventory.calcular_copias_requeridas(it)
	var costo_monedas: int = GlobalInventory.calcular_costo_monedas_mejora(it)
	var precio_venta: int = GlobalInventory.calcular_precio_venta(it)

	if etiqueta_detalle_desc_obj != null:
		var texto_rol_permitido: String = it.obtener_texto_roles_permitidos()
		var estado_posesion: String = "DISPONIBLE" if esta_en_inventario else ("EQUIPADO" if descubierto else "NO DESCUBIERTO (Obtenible en batalla)")
		var txt: String = "%s\nEfecto: %s (+%.1f/nv) | Rareza: %s | Rol: %s\nCompatibilidad con %s: %s | Estado: %s | Copias extra: %d (Requiere %d para Nv.%d) | Venta: +%d ATP" % [
			it.descripcion,
			it.obtener_descripcion_efecto(),
			it.incremento_por_nivel,
			it.obtener_texto_rareza(),
			texto_rol_permitido,
			etiqueta_nombre.text if etiqueta_nombre != null else "Héroe",
			"VÁLIDO" if compatible else "INCOMPATIBLE POR ROL",
			estado_posesion,
			copias_disp,
			copias_req,
			it.nivel + 1,
			precio_venta
		]
		etiqueta_detalle_desc_obj.text = txt

	# Un ítem solo puede equiparse si está actualmente en el inventario disponible (no equipado ya) y hay al menos un slot vacío
	var slots_heroe: Array = GlobalInventory.obtener_slots_heroe(heroe_seleccionado_id)
	var tiene_slot_vacio: bool = false
	for s in slots_heroe:
		if s == null:
			tiene_slot_vacio = true
			break
	var puede_equipar: bool = compatible and esta_en_inventario and descubierto and tiene_slot_vacio

	if boton_equipar_obj != null: boton_equipar_obj.disabled = not puede_equipar

	if boton_mejorar_obj != null:
		if not descubierto:
			boton_mejorar_obj.disabled = true
			boton_mejorar_obj.text = "No Obtenido"
		elif it.nivel >= 10:
			boton_mejorar_obj.disabled = true
			boton_mejorar_obj.text = "Nivel Máximo"
		else:
			boton_mejorar_obj.text = "Mejorar Nv.%d (%d c. / %d ATP)" % [it.nivel + 1, copias_req, costo_monedas]
			var puede_pagar: bool = (copias_disp >= copias_req) and (GlobalInventory.monedas_atp >= costo_monedas)
			boton_mejorar_obj.disabled = not puede_pagar

	if boton_vender_obj != null:
		if items_seleccionados_venta.size() > 0:
			var total_atp_lote: int = _calcular_total_atp_seleccionados()
			boton_vender_obj.disabled = false
			boton_vender_obj.text = "Vender (%d) (+%d ATP)" % [items_seleccionados_venta.size(), total_atp_lote]
		elif not esta_en_inventario:
			boton_vender_obj.disabled = true
			boton_vender_obj.text = "Equipado (No vendible)" if descubierto else "No Obtenido"
		else:
			boton_vender_obj.disabled = false
			boton_vender_obj.text = "Vender (+%d ATP)" % precio_venta


func _aplicar_estilo_boton_accion(btn: Button, color_acento: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 36.0)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", color_acento.lightened(0.45))
	btn.add_theme_color_override("font_disabled_color", Color(0.52, 0.55, 0.62, 0.75))

	var crear_caja := func(fondo: Color, borde: Color, sombra: Color, tam_sombra: int, offset_y: float) -> StyleBoxFlat:
		var st := StyleBoxFlat.new()
		st.bg_color = fondo
		st.border_color = borde
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		st.content_margin_left = 14.0
		st.content_margin_right = 14.0
		st.content_margin_top = 6.0
		st.content_margin_bottom = 6.0
		st.shadow_color = sombra
		st.shadow_size = tam_sombra
		st.shadow_offset = Vector2(0.0, offset_y)
		return st

	var st_normal: StyleBoxFlat = crear_caja.call(
		color_acento.darkened(0.72),
		color_acento,
		Color(0.0, 0.0, 0.0, 0.55),
		6,
		3.0
	)
	var st_hover: StyleBoxFlat = crear_caja.call(
		color_acento.darkened(0.42),
		color_acento.lightened(0.35),
		Color(color_acento.r, color_acento.g, color_acento.b, 0.40),
		10,
		2.0
	)
	var st_pressed: StyleBoxFlat = crear_caja.call(
		color_acento.darkened(0.82),
		Color.WHITE,
		Color(0.0, 0.0, 0.0, 0.35),
		2,
		1.0
	)
	var st_disabled: StyleBoxFlat = crear_caja.call(
		Color(0.10, 0.11, 0.15, 0.65),
		Color(0.28, 0.31, 0.38, 0.55),
		Color(0.0, 0.0, 0.0, 0.0),
		0,
		0.0
	)

	btn.add_theme_stylebox_override("normal", st_normal)
	btn.add_theme_stylebox_override("hover", st_hover)
	btn.add_theme_stylebox_override("pressed", st_pressed)
	btn.add_theme_stylebox_override("disabled", st_disabled)


func _al_equipar_primer_slot_vacio() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
		GestorGlobal.reproducir_sfx_click()
	if item_seleccionado_obj == null or GlobalInventory == null:
		return
	var slots: Array = GlobalInventory.obtener_slots_heroe(heroe_seleccionado_id)
	for i in range(slots.size()):
		if slots[i] == null:
			_equipar_item_en_slot(i)
			return


func _equipar_item_en_slot(slot_idx: int) -> void:
	if item_seleccionado_obj == null or GlobalInventory == null:
		return
	var exito: bool = GlobalInventory.equipar_item(heroe_seleccionado_id, slot_idx, item_seleccionado_obj)
	if exito:
		item_seleccionado_obj = null
		_refrescar_sistema_objetos()
		_refrescar_datos_heroe()


func _al_mejorar_objeto_seleccionado() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
		GestorGlobal.reproducir_sfx_click()
	if item_seleccionado_obj == null or GlobalInventory == null:
		return
	var subio: bool = GlobalInventory.mejorar_item(item_seleccionado_obj)
	if subio:
		_refrescar_sistema_objetos()
		_refrescar_datos_heroe()


# Qué hace: Crea el botón de selección múltiple junto al botón de vender en la barra de acciones de objetos.
# Para qué sirve: Permitir activar/desactivar el modo de selección múltiple para vender varios objetos a la vez.
# Cómo funciona: Añade un Button con toggle_mode al padre de boton_vender_obj y conecta su señal toggled.
func _crear_boton_seleccion_multiple() -> void:
	if boton_vender_obj == null or boton_vender_obj.get_parent() == null:
		return
	var padre := boton_vender_obj.get_parent()
	boton_sel_multiple_obj = Button.new()
	boton_sel_multiple_obj.name = "BotonSelMultipleObj"
	boton_sel_multiple_obj.toggle_mode = true
	boton_sel_multiple_obj.text = "Sel. Múltiple"
	boton_sel_multiple_obj.tooltip_text = "Activa para marcar varios objetos y venderlos juntos (también funciona con Ctrl+Clic o Clic derecho)."
	_aplicar_estilo_boton_accion(boton_sel_multiple_obj, Color(0.32, 0.78, 0.98, 1.0))
	boton_sel_multiple_obj.mouse_entered.connect(_al_hover_sfx)
	boton_sel_multiple_obj.toggled.connect(_al_alternar_modo_seleccion_multiple)
	padre.add_child(boton_sel_multiple_obj)
	padre.move_child(boton_sel_multiple_obj, boton_vender_obj.get_index())


func _al_alternar_modo_seleccion_multiple(activo: bool) -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
		GestorGlobal.reproducir_sfx_click()
	modo_seleccion_multiple_obj = activo
	if boton_sel_multiple_obj != null:
		boton_sel_multiple_obj.text = "Sel. Múltiple: ON" if activo else "Sel. Múltiple"
	if not activo and items_seleccionados_venta.size() > 0:
		items_seleccionados_venta.clear()
		_refrescar_cuadricula_items()
		_refrescar_panel_detalles_obj()


func _alternar_item_en_seleccion_venta(item: Item) -> void:
	if item == null or GlobalInventory == null or not (item in GlobalInventory.lista_items_inventario):
		return
	if item in items_seleccionados_venta:
		items_seleccionados_venta.erase(item)
	else:
		items_seleccionados_venta.append(item)
	_refrescar_cuadricula_items()
	_refrescar_panel_detalles_obj()


func _calcular_total_atp_seleccionados() -> int:
	if GlobalInventory == null:
		return 0
	var total: int = 0
	for it in items_seleccionados_venta:
		if it != null and it in GlobalInventory.lista_items_inventario:
			total += GlobalInventory.calcular_precio_venta(it)
	return total


func _al_vender_objeto_seleccionado() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
		GestorGlobal.reproducir_sfx_click()
	if GlobalInventory == null:
		return
	if items_seleccionados_venta.size() > 0:
		var lote: Array = items_seleccionados_venta.duplicate()
		var vendidos: int = GlobalInventory.vender_items_lote(lote)
		if vendidos > 0:
			if item_seleccionado_obj in lote:
				item_seleccionado_obj = null
			items_seleccionados_venta.clear()
			_refrescar_sistema_objetos()
			_refrescar_datos_heroe()
		return
	if item_seleccionado_obj == null:
		return
	var item_a_vender: Item = item_seleccionado_obj
	var vendido: bool = GlobalInventory.vender_item(item_a_vender)
	if vendido:
		item_seleccionado_obj = null
		_refrescar_sistema_objetos()
		_refrescar_datos_heroe()
