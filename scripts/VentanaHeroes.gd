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
var _scroll_detalle_obj: ScrollContainer = null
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
	if _scroll_habilidades != null:
		_scroll_habilidades.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_scroll_habilidades.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll_cuadricula = get_node_or_null("ContenedorMargen/ContenedorVerticalPrincipal/ContenedorCuerpo/PanelHabilidadesDerecho/MargenHabilidades/VBoxObjetos/DesplazamientoCuadricula") as ScrollContainer
	if _scroll_cuadricula != null:
		_scroll_cuadricula.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_scroll_cuadricula.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll_detalle_obj = get_node_or_null("%DesplazamientoDetalleObj") as ScrollContainer
	if _scroll_detalle_obj != null:
		_scroll_detalle_obj.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_scroll_detalle_obj.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	if _scroll_habilidades != null:
		ScrollTactil.adjuntar(_scroll_habilidades)
	if _scroll_cuadricula != null:
		ScrollTactil.adjuntar(_scroll_cuadricula)
	if _scroll_detalle_obj != null:
		ScrollTactil.adjuntar(_scroll_detalle_obj)
	boton_volver.pressed.connect(_al_pulsar_volver)
	boton_volver.mouse_entered.connect(_al_hover_sfx)
	boton_resetear_puntos.pressed.connect(_al_pulsar_resetear)
	boton_resetear_puntos.mouse_entered.connect(_al_hover_sfx)
	if boton_resetear_nivel != null:
		boton_resetear_nivel.visible = false
	if boton_subir_nivel_prueba != null:
		boton_subir_nivel_prueba.visible = false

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
	_estilizar_popup_filtro_objetos(filtro_rareza_obj)
	_estilizar_popup_filtro_objetos(filtro_nivel_obj)
	_estilizar_popup_filtro_objetos(filtro_rol_obj)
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
		_crear_boton_vender_todo()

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
	etiqueta_rol.text = tr(datos_catalogo.get("rol", "Héroe Celular"))

	var nivel: int = int(datos_progreso.get("nivel", 1))
	var xp: int = int(datos_progreso.get("experiencia", 0))
	var xp_req: int = gestor.obtener_xp_requerida_para_siguiente_nivel(nivel)
	var pts_disp: int = int(datos_progreso.get("puntos_habilidad_disponibles", 0))

	etiqueta_nivel.text = tr("hero_level") % nivel
	if nivel >= 10:
		barra_experiencia.max_value = 1
		barra_experiencia.value = 1
		etiqueta_xp_texto.text = tr("hero_max_level")
	else:
		barra_experiencia.max_value = xp_req if xp_req > 0 else 100
		barra_experiencia.value = xp
		etiqueta_xp_texto.text = "%d / %d XP" % [xp, xp_req]

	etiqueta_puntos_disp.text = tr("hero_points_avail") % pts_disp

	# Estadísticas escaladas
	var stats = gestor.obtener_estadisticas_escaladas(heroe_seleccionado_id)
	etiqueta_hp.text = tr("hero_stat_hp") % int(stats.get("vida_maxima", 100))
	etiqueta_ataque.text = tr("hero_stat_atk") % float(stats.get("ataque", 18))
	etiqueta_defensa.text = tr("hero_stat_def") % int(stats.get("defensa", 5))
	var tiempo_atq: float = float(datos_catalogo.get("tiempo_entre_ataques", 1.0)) * float(stats.get("multiplicador_tiempo_ataque", 1.0))
	etiqueta_cadencia.text = tr("hero_stat_cadence") % tiempo_atq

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
		_contenedor_evo_hab1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_contenedor_evo_hab1.add_theme_constant_override("separation", 6)
		cont_hab.add_child(_contenedor_evo_hab1)
		if boton_comprar_mejora_act != null and boton_comprar_mejora_act.get_parent() != null:
			var tarjeta_act1: Node = boton_comprar_mejora_act.get_parent().get_parent().get_parent()
			if tarjeta_act1 != null and tarjeta_act1.get_parent() == cont_hab:
				cont_hab.move_child(_contenedor_evo_hab1, tarjeta_act1.get_index() + 1)

		_btn_toggle_evo_hab1 = Button.new()
		_btn_toggle_evo_hab1.name = "BtnToggleEvolucionHab1"
		_btn_toggle_evo_hab1.custom_minimum_size = Vector2(92, 26)
		_btn_toggle_evo_hab1.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_btn_toggle_evo_hab1.focus_mode = Control.FOCUS_NONE
		_btn_toggle_evo_hab1.text = tr("Evolución")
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
		var col_act1 := boton_comprar_mejora_act.get_parent() if boton_comprar_mejora_act != null else _contenedor_evo_hab1
		col_act1.add_child(_btn_toggle_evo_hab1)
		if boton_comprar_mejora_act != null and col_act1 == boton_comprar_mejora_act.get_parent():
			col_act1.move_child(_btn_toggle_evo_hab1, boton_comprar_mejora_act.get_index())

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
		_panel_evolucion_hab1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_panel_evolucion_hab1.mouse_filter = Control.MOUSE_FILTER_STOP
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.09, 0.16, 0.92)
		st.border_color = Color(0.95, 0.78, 0.25, 0.85)
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		st.set_content_margin_all(10)
		_panel_evolucion_hab1.add_theme_stylebox_override("panel", st)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 4)
		_panel_evolucion_hab1.add_child(vb)

		_lbl_evo_titulo = Label.new()
		_lbl_evo_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lbl_evo_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_lbl_evo_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lbl_evo_titulo.add_theme_font_size_override("font_size", 14)
		vb.add_child(_lbl_evo_titulo)

		_lbl_evo_desc = Label.new()
		_lbl_evo_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lbl_evo_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lbl_evo_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_lbl_evo_desc.add_theme_font_size_override("font_size", 12)
		vb.add_child(_lbl_evo_desc)

		_contenedor_evo_hab1.add_child(_panel_evolucion_hab1)

		if false and boton_subir_nivel_prueba != null and boton_subir_nivel_prueba.get_parent() != null:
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
		_lbl_popup_evo_bloqueada = Label.new()
		_lbl_popup_evo_bloqueada.text = tr("hero_evo_req_hab1")
		_lbl_popup_evo_bloqueada.add_theme_font_size_override("font_size", 12)
		_lbl_popup_evo_bloqueada.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0))
		_lbl_popup_evo_bloqueada.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_lbl_popup_evo_bloqueada.custom_minimum_size = Vector2(260, 0)
		_popup_evo_bloqueada.add_child(_lbl_popup_evo_bloqueada)
		add_child(_popup_evo_bloqueada)

		_conectar_popup_evo_bloqueada(_panel_evolucion_hab1, "hab1")

	var info_evo := {
		"lyra": ["hero_evo_lyra_title", "hero_evo_lyra_desc"],
		"macrofago": ["hero_evo_phagos_title", "hero_evo_phagos_desc"],
		"dendritica": ["hero_evo_aura_title", "hero_evo_aura_desc"]
	}
	var datos_e: Array = info_evo.get(heroe_seleccionado_id, ["hero_evo_default_title", "hero_evo_default_desc"])
	var g := get_node_or_null("/root/GestorGlobal")
	var desbloqueada: bool = g != null and g.has_method("esta_evolucion_desbloqueada") and bool(g.call("esta_evolucion_desbloqueada", heroe_seleccionado_id))
	_lbl_evo_titulo.text = tr(str(datos_e[0])) + (tr("hero_evo_unlocked") if desbloqueada else tr("hero_evo_locked"))
	_lbl_evo_titulo.add_theme_color_override("font_color", Color(1.0, 0.90, 0.32) if desbloqueada else Color(0.68, 0.72, 0.80))
	_lbl_evo_desc.text = tr(str(datos_e[1]))
	_panel_evolucion_hab1.modulate = Color.WHITE if desbloqueada else Color(0.70, 0.72, 0.78, 0.55)
	_actualizar_paneles_evolucion_pasivas(cont_hab)


var _evo_p1_desplegada: bool = false
var _evo_p2_desplegada: bool = false
var _panel_evo_p1: PanelContainer = null
var _panel_evo_p2: PanelContainer = null
var _lbl_evo_p1_titulo: Label = null
var _lbl_evo_p1_desc: Label = null
var _lbl_evo_p2_titulo: Label = null
var _lbl_evo_p2_desc: Label = null
var _btn_evo_p1: Button = null
var _btn_evo_p2: Button = null
var _btn_evo_a2: Button = null
var _panel_evo_a2: PanelContainer = null
var _lbl_evo_a2_titulo: Label = null
var _lbl_evo_a2_desc: Label = null
var _evo_a2_desplegada: bool = false
var _lbl_popup_evo_bloqueada: Label = null

func _esta_evo_panel_desbloqueado(tipo_evo: String) -> bool:
	var g := get_node_or_null("/root/GestorGlobal")
	if g == null:
		return false
	if tipo_evo == "hab1":
		return g.has_method("esta_evolucion_desbloqueada") and bool(g.call("esta_evolucion_desbloqueada", heroe_seleccionado_id))
	return g.has_method("esta_evolucion_tier_desbloqueada") and bool(g.call("esta_evolucion_tier_desbloqueada", tipo_evo))

func _texto_requisito_evo(tipo_evo: String) -> String:
	match tipo_evo:
		"hab1":
			return tr("hero_evo_req_hab1")
		"pasiva_1":
			return tr("hero_evo_req_p1")
		"pasiva_2":
			return tr("hero_evo_req_p2")
		"segunda_activable":
			return tr("hero_evo_req_a2")
	return ""

func _mostrar_popup_evo_bloqueada(panel_ref: Control, tipo_evo: String, alternar: bool = false) -> void:
	if _popup_evo_bloqueada == null or panel_ref == null:
		return
	if _esta_evo_panel_desbloqueado(tipo_evo):
		_popup_evo_bloqueada.visible = false
		return
	if alternar and _popup_evo_bloqueada.visible and str(_popup_evo_bloqueada.get_meta("tipo_evo", "")) == tipo_evo:
		_popup_evo_bloqueada.visible = false
		return
	_popup_evo_bloqueada.set_meta("tipo_evo", tipo_evo)
	if _lbl_popup_evo_bloqueada != null:
		_lbl_popup_evo_bloqueada.text = _texto_requisito_evo(tipo_evo)
	_popup_evo_bloqueada.reset_size()
	_popup_evo_bloqueada.visible = true
	var rect_panel: Rect2 = panel_ref.get_global_rect()
	var tam_popup: Vector2 = _popup_evo_bloqueada.size
	if tam_popup.x < 40.0 or tam_popup.y < 16.0:
		tam_popup = _popup_evo_bloqueada.get_combined_minimum_size()
	var pos := rect_panel.position + Vector2(12.0, -tam_popup.y - 6.0)
	var vp := get_viewport_rect().size
	pos.x = clampf(pos.x, 8.0, maxf(8.0, vp.x - tam_popup.x - 8.0))
	if pos.y < 8.0:
		pos.y = minf(rect_panel.end.y + 6.0, maxf(8.0, vp.y - tam_popup.y - 8.0))
	_popup_evo_bloqueada.global_position = pos

func _conectar_popup_evo_bloqueada(panel_ref: Control, tipo_evo: String) -> void:
	if panel_ref == null:
		return
	panel_ref.mouse_entered.connect(func():
		_mostrar_popup_evo_bloqueada(panel_ref, tipo_evo, false)
	)
	panel_ref.mouse_exited.connect(func():
		if _popup_evo_bloqueada != null:
			_popup_evo_bloqueada.visible = false
	)
	panel_ref.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
			_mostrar_popup_evo_bloqueada(panel_ref, tipo_evo, true)
	)

func _crear_estilo_btn_evo() -> StyleBoxFlat:
	var st_btn := StyleBoxFlat.new()
	st_btn.bg_color = Color(0.14, 0.10, 0.28, 0.96)
	st_btn.set_corner_radius_all(6)
	return st_btn

func _crear_panel_evo_pasiva(nombre: String, visible_inicial: bool) -> Dictionary:
	var panel := PanelContainer.new()
	panel.name = nombre
	panel.visible = visible_inicial
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.09, 0.16, 0.92)
	st.border_color = Color(0.95, 0.78, 0.25, 0.85)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", st)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)
	var lbl_t := Label.new()
	lbl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_t.add_theme_font_size_override("font_size", 14)
	lbl_t.add_theme_color_override("font_color", Color(1.0, 0.90, 0.32))
	vb.add_child(lbl_t)
	var lbl_d := Label.new()
	lbl_d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_d.add_theme_font_size_override("font_size", 12)
	vb.add_child(lbl_d)
	return {"panel": panel, "titulo": lbl_t, "desc": lbl_d}

func _actualizar_paneles_evolucion_pasivas(cont_hab: VBoxContainer) -> void:
	if cont_hab == null:
		return
	if _btn_evo_p1 == null and boton_comprar_pasiva1 != null and boton_comprar_pasiva1.get_parent() != null:
		_btn_evo_p1 = Button.new()
		_btn_evo_p1.name = "BtnToggleEvolucionPasiva1"
		_btn_evo_p1.custom_minimum_size = Vector2(80, 26)
		_btn_evo_p1.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_btn_evo_p1.focus_mode = Control.FOCUS_NONE
		_btn_evo_p1.text = tr("Evolución")
		var st1 := _crear_estilo_btn_evo()
		var st1_h := st1.duplicate() as StyleBoxFlat
		st1_h.bg_color = Color(0.24, 0.16, 0.45, 1.0)
		_btn_evo_p1.add_theme_stylebox_override("normal", st1)
		_btn_evo_p1.add_theme_stylebox_override("hover", st1_h)
		_btn_evo_p1.add_theme_stylebox_override("pressed", st1_h)
		_btn_evo_p1.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
		_btn_evo_p1.add_theme_font_size_override("font_size", 11)
		_btn_evo_p1.pressed.connect(func():
			_evo_p1_desplegada = not _evo_p1_desplegada
			if _panel_evo_p1 != null:
				_panel_evo_p1.visible = _evo_p1_desplegada
			if not _evo_p1_desplegada and _popup_evo_bloqueada != null:
				_popup_evo_bloqueada.visible = false
		)
		var col_p1 := boton_comprar_pasiva1.get_parent()
		col_p1.add_child(_btn_evo_p1)
		col_p1.move_child(_btn_evo_p1, boton_comprar_pasiva1.get_index())
		var p1 := _crear_panel_evo_pasiva("PanelEvolucionPasiva1", _evo_p1_desplegada)
		_panel_evo_p1 = p1["panel"]
		_lbl_evo_p1_titulo = p1["titulo"]
		_lbl_evo_p1_desc = p1["desc"]
		_conectar_popup_evo_bloqueada(_panel_evo_p1, "pasiva_1")
		cont_hab.add_child(_panel_evo_p1)
		var tarjeta_p1: Node = boton_comprar_pasiva1.get_parent().get_parent().get_parent()
		if tarjeta_p1 != null and tarjeta_p1.get_parent() == cont_hab:
			cont_hab.move_child(_panel_evo_p1, tarjeta_p1.get_index() + 1)

	if _btn_evo_p2 == null and boton_comprar_pasiva2 != null and boton_comprar_pasiva2.get_parent() != null:
		_btn_evo_p2 = Button.new()
		_btn_evo_p2.name = "BtnToggleEvolucionPasiva2"
		_btn_evo_p2.custom_minimum_size = Vector2(80, 26)
		_btn_evo_p2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_btn_evo_p2.focus_mode = Control.FOCUS_NONE
		_btn_evo_p2.text = tr("Evolución")
		var st2 := _crear_estilo_btn_evo()
		var st2_h := st2.duplicate() as StyleBoxFlat
		st2_h.bg_color = Color(0.24, 0.16, 0.45, 1.0)
		_btn_evo_p2.add_theme_stylebox_override("normal", st2)
		_btn_evo_p2.add_theme_stylebox_override("hover", st2_h)
		_btn_evo_p2.add_theme_stylebox_override("pressed", st2_h)
		_btn_evo_p2.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
		_btn_evo_p2.add_theme_font_size_override("font_size", 11)
		_btn_evo_p2.pressed.connect(func():
			_evo_p2_desplegada = not _evo_p2_desplegada
			if _panel_evo_p2 != null:
				_panel_evo_p2.visible = _evo_p2_desplegada
			if not _evo_p2_desplegada and _popup_evo_bloqueada != null:
				_popup_evo_bloqueada.visible = false
		)
		var col_p2 := boton_comprar_pasiva2.get_parent()
		col_p2.add_child(_btn_evo_p2)
		col_p2.move_child(_btn_evo_p2, boton_comprar_pasiva2.get_index())
		var p2 := _crear_panel_evo_pasiva("PanelEvolucionPasiva2", _evo_p2_desplegada)
		_panel_evo_p2 = p2["panel"]
		_lbl_evo_p2_titulo = p2["titulo"]
		_lbl_evo_p2_desc = p2["desc"]
		_conectar_popup_evo_bloqueada(_panel_evo_p2, "pasiva_2")
		cont_hab.add_child(_panel_evo_p2)
		var tarjeta_p2: Node = boton_comprar_pasiva2.get_parent().get_parent().get_parent()
		if tarjeta_p2 != null and tarjeta_p2.get_parent() == cont_hab:
			cont_hab.move_child(_panel_evo_p2, tarjeta_p2.get_index() + 1)

	if _btn_evo_a2 == null and boton_comprar_segunda_act != null and boton_comprar_segunda_act.get_parent() != null:
		_btn_evo_a2 = Button.new()
		_btn_evo_a2.name = "BtnToggleEvolucionActiva2"
		_btn_evo_a2.custom_minimum_size = Vector2(80, 26)
		_btn_evo_a2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_btn_evo_a2.focus_mode = Control.FOCUS_NONE
		_btn_evo_a2.text = tr("Evolución")
		var st_a2 := _crear_estilo_btn_evo()
		var st_a2_h := st_a2.duplicate() as StyleBoxFlat
		st_a2_h.bg_color = Color(0.24, 0.16, 0.45, 1.0)
		_btn_evo_a2.add_theme_stylebox_override("normal", st_a2)
		_btn_evo_a2.add_theme_stylebox_override("hover", st_a2_h)
		_btn_evo_a2.add_theme_stylebox_override("pressed", st_a2_h)
		_btn_evo_a2.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
		_btn_evo_a2.add_theme_font_size_override("font_size", 11)
		_btn_evo_a2.pressed.connect(func():
			_evo_a2_desplegada = not _evo_a2_desplegada
			if _panel_evo_a2 != null:
				_panel_evo_a2.visible = _evo_a2_desplegada
			if not _evo_a2_desplegada and _popup_evo_bloqueada != null:
				_popup_evo_bloqueada.visible = false
		)
		var col_a2 := boton_comprar_segunda_act.get_parent()
		col_a2.add_child(_btn_evo_a2)
		col_a2.move_child(_btn_evo_a2, boton_comprar_segunda_act.get_index())
		var pa2 := _crear_panel_evo_pasiva("PanelEvolucionActiva2", _evo_a2_desplegada)
		_panel_evo_a2 = pa2["panel"]
		_lbl_evo_a2_titulo = pa2["titulo"]
		_lbl_evo_a2_desc = pa2["desc"]
		_conectar_popup_evo_bloqueada(_panel_evo_a2, "segunda_activable")
		cont_hab.add_child(_panel_evo_a2)
		var tarjeta_a2: Node = boton_comprar_segunda_act.get_parent().get_parent().get_parent()
		if tarjeta_a2 != null and tarjeta_a2.get_parent() == cont_hab:
			cont_hab.move_child(_panel_evo_a2, tarjeta_a2.get_index() + 1)

	var mapa_p1 := {
		"lyra": ["hero_evo_lyra_p1_title", "hero_evo_lyra_p1_desc"],
		"macrofago": ["hero_evo_phagos_p1_title", "hero_evo_phagos_p1_desc"],
		"dendritica": ["hero_evo_aura_p1_title", "hero_evo_aura_p1_desc"]
	}
	var mapa_p2 := {
		"lyra": ["hero_evo_lyra_p2_title", "hero_evo_lyra_p2_desc"],
		"macrofago": ["hero_evo_phagos_p2_title", "hero_evo_phagos_p2_desc"],
		"dendritica": ["hero_evo_aura_p2_title", "hero_evo_aura_p2_desc"]
	}
	var mapa_a2 := {
		"lyra": ["hero_evo_lyra_a2_title", "hero_evo_lyra_a2_desc"],
		"macrofago": ["hero_evo_phagos_a2_title", "hero_evo_phagos_a2_desc"],
		"dendritica": ["hero_evo_aura_a2_title", "hero_evo_aura_a2_desc"]
	}
	if _popup_evo_bloqueada != null:
		_popup_evo_bloqueada.visible = false
	var desb_p1: bool = _esta_evo_panel_desbloqueado("pasiva_1")
	var desb_p2: bool = _esta_evo_panel_desbloqueado("pasiva_2")
	var desb_a2: bool = _esta_evo_panel_desbloqueado("segunda_activable")
	var color_desb := Color(1.0, 0.90, 0.32)
	var color_bloq := Color(0.68, 0.72, 0.80)
	var mod_bloq := Color(0.70, 0.72, 0.78, 0.55)
	if _lbl_evo_p1_titulo != null and mapa_p1.has(heroe_seleccionado_id):
		var d1: Array = mapa_p1[heroe_seleccionado_id]
		_lbl_evo_p1_titulo.text = tr(str(d1[0])) + (tr("hero_evo_unlocked") if desb_p1 else tr("hero_evo_locked"))
		_lbl_evo_p1_titulo.add_theme_color_override("font_color", color_desb if desb_p1 else color_bloq)
		_lbl_evo_p1_desc.text = tr(str(d1[1]))
		if _panel_evo_p1 != null:
			_panel_evo_p1.modulate = Color.WHITE if desb_p1 else mod_bloq
	if _lbl_evo_p2_titulo != null and mapa_p2.has(heroe_seleccionado_id):
		var d2: Array = mapa_p2[heroe_seleccionado_id]
		_lbl_evo_p2_titulo.text = tr(str(d2[0])) + (tr("hero_evo_unlocked") if desb_p2 else tr("hero_evo_locked"))
		_lbl_evo_p2_titulo.add_theme_color_override("font_color", color_desb if desb_p2 else color_bloq)
		_lbl_evo_p2_desc.text = tr(str(d2[1]))
		if _panel_evo_p2 != null:
			_panel_evo_p2.modulate = Color.WHITE if desb_p2 else mod_bloq
	if _lbl_evo_a2_titulo != null and mapa_a2.has(heroe_seleccionado_id):
		var da2: Array = mapa_a2[heroe_seleccionado_id]
		_lbl_evo_a2_titulo.text = tr(str(da2[0])) + (tr("hero_evo_unlocked") if desb_a2 else tr("hero_evo_locked"))
		_lbl_evo_a2_titulo.add_theme_color_override("font_color", color_desb if desb_a2 else color_bloq)
		_lbl_evo_a2_desc.text = tr(str(da2[1]))
		if _panel_evo_a2 != null:
			_panel_evo_a2.modulate = Color.WHITE if desb_a2 else mod_bloq


func _actualizar_paneles_habilidades(datos_progreso: Dictionary, pts_disp: int) -> void:
	match heroe_seleccionado_id:
		"lyra":
			etiqueta_pasiva1_titulo.text = tr("skill_lyra_p1_title")
			etiqueta_pasiva1_desc.text = tr("skill_lyra_p1_desc")

			etiqueta_pasiva2_titulo.text = tr("skill_lyra_p2_title")
			etiqueta_pasiva2_desc.text = tr("skill_lyra_p2_desc")

			etiqueta_act1_titulo.text = tr("skill_lyra_act1_title")
			etiqueta_act1_desc.text = tr("skill_lyra_act1_desc")

			etiqueta_act2_titulo.text = tr("skill_lyra_act2_title")
			etiqueta_act2_desc.text = tr("skill_lyra_act2_desc")

		"macrofago":
			etiqueta_pasiva1_titulo.text = tr("skill_phagos_p1_title")
			etiqueta_pasiva1_desc.text = tr("skill_phagos_p1_desc")

			etiqueta_pasiva2_titulo.text = tr("skill_phagos_p2_title")
			etiqueta_pasiva2_desc.text = tr("skill_phagos_p2_desc")

			etiqueta_act1_titulo.text = tr("skill_phagos_act1_title")
			etiqueta_act1_desc.text = tr("skill_phagos_act1_desc")

			etiqueta_act2_titulo.text = tr("skill_phagos_act2_title")
			etiqueta_act2_desc.text = tr("skill_phagos_act2_desc")

		"dendritica":
			etiqueta_pasiva1_titulo.text = tr("skill_aura_p1_title")
			etiqueta_pasiva1_desc.text = tr("skill_aura_p1_desc")

			etiqueta_pasiva2_titulo.text = tr("skill_aura_p2_title")
			etiqueta_pasiva2_desc.text = tr("skill_aura_p2_desc")

			etiqueta_act1_titulo.text = tr("skill_aura_act1_title")
			etiqueta_act1_desc.text = tr("skill_aura_act1_desc")

			etiqueta_act2_titulo.text = tr("skill_aura_act2_title")
			etiqueta_act2_desc.text = tr("skill_aura_act2_desc")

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
		btn.text = tr("hero_skill_acquired")
		btn.disabled = true
		btn.modulate = Color(0.4, 1.4, 0.6, 1.0)
	else:
		btn.text = tr("hero_skill_unlock") % costo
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
	filtro_rareza_obj.add_item(tr("Todas las Rarezas"), 0)
	filtro_rareza_obj.set_item_metadata(0, -1)
	filtro_rareza_obj.add_item(tr("Común"), 1)
	filtro_rareza_obj.set_item_metadata(1, Item.Rareza.COMUN)
	filtro_rareza_obj.add_item(tr("Raro"), 2)
	filtro_rareza_obj.set_item_metadata(2, Item.Rareza.RARO)
	filtro_rareza_obj.add_item(tr("Épico"), 3)
	filtro_rareza_obj.set_item_metadata(3, Item.Rareza.EPICO)
	filtro_rareza_obj.add_item(tr("Legendario"), 4)
	filtro_rareza_obj.set_item_metadata(4, Item.Rareza.LEGENDARIO)
	filtro_rareza_obj.add_item(tr("Reliquia"), 5)
	filtro_rareza_obj.set_item_metadata(5, Item.Rareza.RELIQUIA)
	filtro_rareza_obj.select(0)


func _poblar_filtro_nivel() -> void:
	filtro_nivel_obj.clear()
	filtro_nivel_obj.add_item(tr("Todos los Niveles"), 0)
	filtro_nivel_obj.set_item_metadata(0, 0)
	for n in range(1, 11):
		filtro_nivel_obj.add_item(tr("Nivel %d") % n, n)
		filtro_nivel_obj.set_item_metadata(n, n)
	filtro_nivel_obj.select(0)


func _poblar_filtro_rol() -> void:
	if filtro_rol_obj == null:
		return
	filtro_rol_obj.clear()
	filtro_rol_obj.add_item(tr("Todos los Roles"), 0)
	filtro_rol_obj.set_item_metadata(0, -1)
	filtro_rol_obj.add_item(tr("Universal"), 1)
	filtro_rol_obj.set_item_metadata(1, Item.RolCelular.TODOS)
	filtro_rol_obj.add_item(tr("Rango"), 2)
	filtro_rol_obj.set_item_metadata(2, Item.RolCelular.RANGO)
	filtro_rol_obj.add_item(tr("Tanque"), 3)
	filtro_rol_obj.set_item_metadata(3, Item.RolCelular.TANQUE)
	filtro_rol_obj.add_item(tr("Sanador"), 4)
	filtro_rol_obj.set_item_metadata(4, Item.RolCelular.SANADOR)
	filtro_rol_obj.add_item(tr("Asesino"), 5)
	filtro_rol_obj.set_item_metadata(5, Item.RolCelular.ASESINO)
	filtro_rol_obj.select(0)


func _estilizar_popup_filtro_objetos(filtro: OptionButton) -> void:
	if filtro == null:
		return

	var popup: PopupMenu = filtro.get_popup()
	var estilo_panel := StyleBoxFlat.new()
	estilo_panel.bg_color = Color(0.035, 0.045, 0.08, 0.98)
	estilo_panel.border_width_left = 1
	estilo_panel.border_width_top = 1
	estilo_panel.border_width_right = 1
	estilo_panel.border_width_bottom = 1
	estilo_panel.border_color = Color(0.22, 0.68, 0.9, 0.9)
	estilo_panel.corner_radius_top_left = 8
	estilo_panel.corner_radius_top_right = 8
	estilo_panel.corner_radius_bottom_right = 8
	estilo_panel.corner_radius_bottom_left = 8
	estilo_panel.content_margin_left = 6
	estilo_panel.content_margin_top = 6
	estilo_panel.content_margin_right = 6
	estilo_panel.content_margin_bottom = 6
	estilo_panel.shadow_color = Color(0, 0, 0, 0.5)
	estilo_panel.shadow_size = 6
	popup.add_theme_stylebox_override("panel", estilo_panel)

	var estilo_opcion := StyleBoxFlat.new()
	estilo_opcion.bg_color = Color(0.07, 0.28, 0.38, 1)
	estilo_opcion.corner_radius_top_left = 5
	estilo_opcion.corner_radius_top_right = 5
	estilo_opcion.corner_radius_bottom_right = 5
	estilo_opcion.corner_radius_bottom_left = 5
	estilo_opcion.content_margin_left = 6
	estilo_opcion.content_margin_top = 2
	estilo_opcion.content_margin_right = 6
	estilo_opcion.content_margin_bottom = 2
	popup.add_theme_stylebox_override("hover", estilo_opcion)
	popup.add_theme_color_override("font_color", Color(0.88, 0.93, 1))
	popup.add_theme_color_override("font_hover_color", Color(0.55, 0.95, 1))
	popup.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	popup.add_theme_font_size_override("font_size", 14)
	popup.add_theme_constant_override("v_separation", 5)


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
		etiqueta_cantidad_atp.text = tr("hero_atp_space") % [texto_atp, cant_items, max_items]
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
			btn_slot.modulate = Color.WHITE
			var col_slot: Color = item_en_slot.obtener_color_rareza()
			var st_slot := StyleBoxFlat.new()
			st_slot.bg_color = Color(0.07, 0.10, 0.16, 0.94)
			st_slot.border_color = col_slot
			st_slot.set_border_width_all(2)
			st_slot.set_corner_radius_all(6)
			btn_slot.add_theme_stylebox_override("normal", st_slot)
			var st_slot_h := st_slot.duplicate() as StyleBoxFlat
			st_slot_h.bg_color = Color(0.13, 0.17, 0.25, 0.98)
			btn_slot.add_theme_stylebox_override("hover", st_slot_h)
			btn_slot.add_theme_stylebox_override("pressed", st_slot_h)
			if item_en_slot.icono != null:
				var rect_slot := TextureRect.new()
				rect_slot.texture = item_en_slot.icono
				rect_slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				rect_slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				rect_slot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				rect_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
				rect_slot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				rect_slot.offset_left = 4
				rect_slot.offset_top = 4
				rect_slot.offset_right = -4
				rect_slot.offset_bottom = -4
				rect_slot.material = Item.crear_material_rareza(item_en_slot.rareza)
				btn_slot.add_child(rect_slot)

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
			var icon_rect := TextureRect.new()
			icon_rect.texture = item.icono
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			icon_rect.offset_left = 5
			icon_rect.offset_top = 5
			icon_rect.offset_right = -5
			icon_rect.offset_bottom = -5
			icon_rect.material = Item.crear_material_rareza(item.rareza)
			btn_item.add_child(icon_rect)
		else:
			btn_item.text = item.nombre.substr(0, 4)

		var col_rar: Color = item.obtener_color_rareza()
		var st_rar := StyleBoxFlat.new()
		st_rar.bg_color = Color(0.07, 0.10, 0.16, 0.92)
		st_rar.border_color = col_rar
		st_rar.set_border_width_all(2 if item.rareza >= Item.Rareza.EPICO else 1)
		st_rar.set_corner_radius_all(6)
		btn_item.add_theme_stylebox_override("normal", st_rar)
		var st_rar_h := st_rar.duplicate() as StyleBoxFlat
		st_rar_h.bg_color = Color(0.13, 0.17, 0.25, 0.96)
		st_rar_h.set_border_width_all(2)
		btn_item.add_theme_stylebox_override("hover", st_rar_h)
		btn_item.add_theme_stylebox_override("pressed", st_rar_h)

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
			etiqueta_detalle_nombre_obj.text = tr("hero_item_select_title")
			etiqueta_detalle_nombre_obj.modulate = Color(0.8, 0.8, 0.8)
		if etiqueta_detalle_desc_obj != null:
			etiqueta_detalle_desc_obj.text = tr("hero_item_select_desc_full")
		if boton_equipar_obj != null: boton_equipar_obj.disabled = true
		if boton_mejorar_obj != null:
			boton_mejorar_obj.disabled = true
			boton_mejorar_obj.text = tr("hero_item_btn_upgrade")
		if boton_vender_obj != null:
			if items_seleccionados_venta.size() > 0:
				var total_atp_vacio: int = _calcular_total_atp_seleccionados()
				boton_vender_obj.disabled = false
				boton_vender_obj.text = tr("item_btn_sell_batch") % [items_seleccionados_venta.size(), total_atp_vacio]
			else:
				boton_vender_obj.disabled = true
				boton_vender_obj.text = tr("hero_item_btn_sell")
		return

	var it: Item = item_seleccionado_obj
	var esta_en_inventario: bool = it in GlobalInventory.lista_items_inventario
	var descubierto: bool = GlobalInventory.esta_item_descubierto(it.id) or esta_en_inventario

	if icono_detalle_grande != null:
		icono_detalle_grande.texture = it.icono
		icono_detalle_grande.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if descubierto:
			icono_detalle_grande.modulate = Color.WHITE
			icono_detalle_grande.material = Item.crear_material_rareza(it.rareza)
		else:
			# Silueta oscura en el panel de detalles para ítems no desbloqueados
			icono_detalle_grande.modulate = Color(0.15, 0.17, 0.22, 0.8)
			icono_detalle_grande.material = null

	if etiqueta_detalle_nombre_obj != null:
		if descubierto:
			etiqueta_detalle_nombre_obj.text = tr("hero_item_lvl") % [tr(it.nombre), it.nivel]
			etiqueta_detalle_nombre_obj.modulate = it.obtener_color_rareza()
		else:
			etiqueta_detalle_nombre_obj.text = "%s %s" % [tr(it.nombre), tr("hero_evo_locked").strip_edges()]
			etiqueta_detalle_nombre_obj.modulate = Color(0.65, 0.65, 0.7)

	var roles_heroe: Array = GlobalInventory.obtener_roles_de_heroe(heroe_seleccionado_id)
	var compatible: bool = it.es_compatible_con_heroe(heroe_seleccionado_id, roles_heroe)
	var copias_disp: int = GlobalInventory.contar_copias_disponibles(it) if descubierto else 0
	var copias_req: int = GlobalInventory.calcular_copias_requeridas(it)
	var costo_monedas: int = GlobalInventory.calcular_costo_monedas_mejora(it)
	var precio_venta: int = GlobalInventory.calcular_precio_venta(it)

	if etiqueta_detalle_desc_obj != null:
		var texto_rol_permitido: String = tr(it.obtener_texto_roles_permitidos())
		var estado_posesion: String = tr("item_state_avail") if esta_en_inventario else (tr("item_state_equipped") if descubierto else tr("item_state_undiscovered"))
		var txt: String = tr("item_detail_fmt") % [
			tr(it.descripcion),
			tr(it.obtener_descripcion_efecto()),
			it.incremento_por_nivel,
			tr(it.obtener_texto_rareza()),
			texto_rol_permitido,
			etiqueta_nombre.text if etiqueta_nombre != null else "Héroe",
			tr("item_compat_ok") if compatible else tr("item_compat_bad"),
			estado_posesion,
			copias_disp,
			copias_req,
			it.nivel + 1,
			precio_venta
		]
		etiqueta_detalle_desc_obj.text = txt

	# Un ítem solo puede equiparse si está disponible en inventario, hay un slot vacío y el héroe no lleva ya una copia igual
	var slots_heroe: Array = GlobalInventory.obtener_slots_heroe(heroe_seleccionado_id)
	var tiene_slot_vacio: bool = false
	for s in slots_heroe:
		if s == null:
			tiene_slot_vacio = true
			break
	var ya_equipado_en_heroe: bool = GlobalInventory.heroe_tiene_item_equipado(heroe_seleccionado_id, it)
	var puede_equipar: bool = compatible and esta_en_inventario and descubierto and tiene_slot_vacio and (not ya_equipado_en_heroe)

	if boton_equipar_obj != null: boton_equipar_obj.disabled = not puede_equipar

	if boton_mejorar_obj != null:
		if not descubierto:
			boton_mejorar_obj.disabled = true
			boton_mejorar_obj.text = tr("item_not_obtained")
		elif it.nivel >= 10:
			boton_mejorar_obj.disabled = true
			boton_mejorar_obj.text = tr("item_max_level")
		else:
			boton_mejorar_obj.text = tr("item_btn_upgrade_fmt") % [it.nivel + 1, copias_req, costo_monedas]
			var puede_pagar: bool = (copias_disp >= copias_req) and (GlobalInventory.monedas_atp >= costo_monedas)
			boton_mejorar_obj.disabled = not puede_pagar

	if boton_vender_obj != null:
		if items_seleccionados_venta.size() > 0:
			var total_atp_lote: int = _calcular_total_atp_seleccionados()
			boton_vender_obj.disabled = false
			boton_vender_obj.text = tr("item_btn_sell_batch") % [items_seleccionados_venta.size(), total_atp_lote]
		elif not esta_en_inventario:
			boton_vender_obj.disabled = true
			boton_vender_obj.text = tr("item_equipped_unsellable") if descubierto else tr("item_not_obtained")
		else:
			boton_vender_obj.disabled = false
			boton_vender_obj.text = tr("item_btn_sell_single") % precio_venta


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
		st.content_margin_left = 10.0
		st.content_margin_right = 10.0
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
	boton_sel_multiple_obj.text = tr("item_multi_select")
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
		boton_sel_multiple_obj.text = tr("item_multi_select_on") if activo else tr("item_multi_select")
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


var boton_vender_todo_obj: Button = null


func _crear_boton_vender_todo() -> void:
	if boton_vender_obj == null or boton_vender_obj.get_parent() == null:
		return
	var padre := boton_vender_obj.get_parent()
	boton_vender_todo_obj = Button.new()
	boton_vender_todo_obj.name = "BotonVenderTodoObj"
	boton_vender_todo_obj.text = tr("item_sell_all")
	boton_vender_todo_obj.tooltip_text = tr("item_sell_all_tooltip")
	_aplicar_estilo_boton_accion(boton_vender_todo_obj, Color(0.85, 0.22, 0.30, 1.0))
	boton_vender_todo_obj.mouse_entered.connect(_al_hover_sfx)
	boton_vender_todo_obj.pressed.connect(_al_presionar_vender_todo)
	padre.add_child(boton_vender_todo_obj)
	padre.move_child(boton_vender_todo_obj, boton_vender_obj.get_index() + 1)


func _obtener_items_visibles_obj() -> Array[Item]:
	var resultado: Array[Item] = []
	if GlobalInventory == null:
		return resultado
	for item in GlobalInventory.lista_items_inventario:
		if item == null:
			continue
		if filtro_rareza_activa_obj != -1 and item.rareza != filtro_rareza_activa_obj:
			continue
		if filtro_nivel_activo_obj != 0 and item.nivel != filtro_nivel_activo_obj:
			continue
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
		resultado.append(item)
	return resultado


func _al_presionar_vender_todo() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
		GestorGlobal.reproducir_sfx_click()
	var visibles: Array[Item] = _obtener_items_visibles_obj()
	if visibles.is_empty():
		return
	_mostrar_dialogo_confirmar_vender_todo(visibles)


func _mostrar_dialogo_confirmar_vender_todo(visibles: Array[Item]) -> void:
	var capa := Control.new()
	capa.name = "DialogoConfirmarVenderTodo"
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.z_index = 100
	capa.mouse_filter = Control.MOUSE_FILTER_STOP

	var fondo := ColorRect.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(0.0, 0.0, 0.0, 0.65)
	capa.add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(centro)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.10, 0.16, 0.97)
	estilo.border_color = Color(0.95, 0.34, 0.40, 0.85)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(14)
	estilo.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", estilo)
	centro.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var titulo := Label.new()
	titulo.text = tr("item_sell_all_title")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 22)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.85, 1.0))
	vbox.add_child(titulo)

	var mensaje := Label.new()
	mensaje.text = tr("item_sell_all_msg") % visibles.size()
	mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mensaje.add_theme_font_size_override("font_size", 15)
	mensaje.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98, 0.95))
	vbox.add_child(mensaje)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	vbox.add_child(hbox)

	var btn_cancelar := Button.new()
	btn_cancelar.text = tr("btn_cancel")
	btn_cancelar.custom_minimum_size = Vector2(140, 40)
	_aplicar_estilo_boton_accion(btn_cancelar, Color(0.32, 0.78, 0.98, 1.0))
	btn_cancelar.mouse_entered.connect(_al_hover_sfx)
	btn_cancelar.pressed.connect(func():
		if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
			GestorGlobal.reproducir_sfx_click()
		capa.queue_free()
	)
	hbox.add_child(btn_cancelar)

	var btn_vender := Button.new()
	btn_vender.text = tr("btn_sell")
	btn_vender.custom_minimum_size = Vector2(140, 40)
	_aplicar_estilo_boton_accion(btn_vender, Color(0.95, 0.34, 0.40, 1.0))
	btn_vender.mouse_entered.connect(_al_hover_sfx)
	btn_vender.pressed.connect(func():
		if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
			GestorGlobal.reproducir_sfx_click()
		if GlobalInventory != null:
			var lote: Array = visibles.duplicate()
			var vendidos: int = GlobalInventory.vender_items_lote(lote)
			if vendidos > 0:
				if item_seleccionado_obj in lote:
					item_seleccionado_obj = null
				items_seleccionados_venta.clear()
				_al_limpiar_filtros_obj()
				_refrescar_sistema_objetos()
				_refrescar_datos_heroe()
		capa.queue_free()
	)
	hbox.add_child(btn_vender)

	add_child(capa)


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
