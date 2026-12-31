# Equipamiento.gd
# Este script gestiona la lógica de la ventana de interfaz de usuario de Equipamiento.
# Hereda de Control, el nodo estándar de Godot 4 para interfaces de usuario y menús.
# Permite seleccionar héroes del escuadrón, ver sus 3 ranuras de artefactos,
# equipar o desequipar objetos del inventario, y consumir materiales de mejora (niveles 1-10).
extends Control

# --- CONSTANTES DE RUTAS Y REFERENCIAS ---
const RUTA_MENU_PRINCIPAL: String = "res://escenas/MenuPrincipal.tscn"

# --- REFERENCIAS A NODOS MEDIANTE @onready ---
# Nombres de nodos estrictamente en español y descriptivos:
@onready var boton_volver: Button = $ContenedorMargen/ContenedorPrincipal/BarraSuperior/BotonVolver
@onready var etiqueta_titulo: Label = $ContenedorMargen/ContenedorPrincipal/BarraSuperior/EtiquetaTitulo
@onready var contenedor_materiales: HBoxContainer = $ContenedorMargen/ContenedorPrincipal/BarraSuperior/ContenedorMateriales

# Referencias envueltas en contenedores de desplazamiento (ScrollContainer) para evitar desbordamientos:
@onready var desplazamiento_izquierda: ScrollContainer = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelIzquierdo/MargenIzq/DesplazamientoIzquierda
@onready var selector_heroe: OptionButton = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelIzquierdo/MargenIzq/DesplazamientoIzquierda/ColumnaIzquierda/SelectorHeroe
@onready var etiqueta_datos_heroe: Label = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelIzquierdo/MargenIzq/DesplazamientoIzquierda/ColumnaIzquierda/EtiquetaDatosHeroe
@onready var contenedor_ranuras: VBoxContainer = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelIzquierdo/MargenIzq/DesplazamientoIzquierda/ColumnaIzquierda/ContenedorRanuras

@onready var desplazamiento_derecha: ScrollContainer = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha
@onready var filtro_rareza: OptionButton = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha/ColumnaDerecha/PanelFiltros/BarraFiltros/FiltroRareza
@onready var filtro_nivel: OptionButton = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha/ColumnaDerecha/PanelFiltros/BarraFiltros/FiltroNivel
@onready var filtro_rol: OptionButton = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha/ColumnaDerecha/PanelFiltros/BarraFiltros/FiltroRol
@onready var boton_limpiar_filtros: Button = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha/ColumnaDerecha/PanelFiltros/BarraFiltros/BotonLimpiarFiltros
@onready var lista_items_ui: ItemList = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha/ColumnaDerecha/ListaItems
@onready var panel_detalles: PanelContainer = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha/ColumnaDerecha/PanelDetalles
@onready var etiqueta_detalle_nombre: Label = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha/ColumnaDerecha/PanelDetalles/MargenDetalle/ContenedorDetalle/EtiquetaNombre
@onready var etiqueta_detalle_info: Label = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha/ColumnaDerecha/PanelDetalles/MargenDetalle/ContenedorDetalle/EtiquetaInfo
@onready var boton_equipar_slot0: Button = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha/ColumnaDerecha/PanelDetalles/MargenDetalle/ContenedorDetalle/ContenedorAcciones/BotonEquiparSlot0
@onready var boton_equipar_slot1: Button = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha/ColumnaDerecha/PanelDetalles/MargenDetalle/ContenedorDetalle/ContenedorAcciones/BotonEquiparSlot1
@onready var boton_equipar_slot2: Button = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha/ColumnaDerecha/PanelDetalles/MargenDetalle/ContenedorDetalle/ContenedorAcciones/BotonEquiparSlot2
@onready var boton_mejorar_item: Button = $ContenedorMargen/ContenedorPrincipal/ContenedorCuerpo/PanelDerecho/MargenDer/DesplazamientoDerecha/ColumnaDerecha/PanelDetalles/MargenDetalle/ContenedorDetalle/ContenedorAcciones/BotonMejorarItem

# --- VARIABLES DE ESTADO LOCAL Y FILTROS ---
var heroe_actual_id: String = "lyra"
var lista_items_referencias: Array[Item] = []
var item_seleccionado_actual: Item = null

# Criterios de filtrado activo (-1 o constante de desactivación):
var filtro_rareza_activa: int = -1 # -1 = Todas
var filtro_nivel_activo: int = 0    # 0 = Todos, 1-10 = nivel específico
var filtro_rol_activo: int = -1    # -1 = Todos los roles, 0+ = Rol Celular específico (Asesino, Tirador, Tanque, Sanador, Mago, Universal/Todos)


# --- MÉTODOS DE CICLO DE VIDA ---

# Función ejecutada al entrar la escena al árbol de Godot.
# Qué hace: Conecta señales, inicializa los héroes disponibles en el selector, pobla los filtros y renderiza datos.
# Para qué sirve: Montar la interfaz interactiva vinculada a GlobalInventory y GestorGlobal.
func _ready() -> void:
	ScrollTactil.adjuntar(desplazamiento_izquierda)
	ScrollTactil.adjuntar(desplazamiento_derecha)
	# 1. Conexión de botones de navegación:
	boton_volver.pressed.connect(_al_pulsar_volver)
	selector_heroe.item_selected.connect(_al_cambiar_heroe_seleccionado)
	lista_items_ui.item_selected.connect(_al_seleccionar_item_en_lista)

	# 2. Conexión de controles de filtrado:
	if filtro_rareza != null:
		filtro_rareza.item_selected.connect(_al_cambiar_filtro_rareza)
	if filtro_nivel != null:
		filtro_nivel.item_selected.connect(_al_cambiar_filtro_nivel)
	if filtro_rol != null:
		filtro_rol.item_selected.connect(_al_cambiar_filtro_rol)
	if boton_limpiar_filtros != null:
		boton_limpiar_filtros.pressed.connect(limpiar_filtros)

	# 3. Conexión de botones de equipamiento en slots 0, 1 y 2:
	boton_equipar_slot0.pressed.connect(func(): _equipar_item_en_ranura(0))
	boton_equipar_slot1.pressed.connect(func(): _equipar_item_en_ranura(1))
	boton_equipar_slot2.pressed.connect(func(): _equipar_item_en_ranura(2))
	boton_mejorar_item.pressed.connect(_al_pulsar_mejorar_item)

	# 4. Conexión a señales del gestor global de inventario para reactividad en tiempo real:
	if GlobalInventory != null:
		GlobalInventory.inventario_actualizado.connect(_actualizar_todo)
		GlobalInventory.materiales_actualizados.connect(_actualizar_barra_materiales)

	# 5. Poblamos el selector de héroes con los personajes disponibles en GestorGlobal:
	_inicializar_selector_heroes()

	# 6. Inicializamos las opciones de los 3 criterios de filtrado:
	_inicializar_opciones_filtros()
	_estilizar_filtros_inventario()

	# 7. Primera renderización completa:
	_actualizar_todo()


# --- INICIALIZACIÓN Y CARGA DE DATOS ---

# Función privada para poblar el OptionButton con los héroes registrados.
func _inicializar_selector_heroes() -> void:
	selector_heroe.clear()
	var heroes_datos: Array[Dictionary] = GestorGlobal.obtener_datos_escuadron()
	var indice: int = 0
	for datos in heroes_datos:
		var id_h: String = datos.get("id", "")
		var nombre_h: String = datos.get("nombre", "Héroe")
		selector_heroe.add_item(nombre_h, indice)
		selector_heroe.set_item_metadata(indice, id_h)
		indice += 1

	if selector_heroe.item_count > 0:
		selector_heroe.select(0)
		heroe_actual_id = str(selector_heroe.get_item_metadata(0))


# Inicializa las opciones y metadatos de los tres filtros de inventario (Rareza, Nivel, Rol).
# Qué hace: Agrega las opciones a los OptionButton con sus identificadores numéricos asociados.
# Para qué sirve: Ofrecer una experiencia de filtrado intuitiva y reactiva.
# Cómo funciona: Usa add_item() y set_item_metadata() para guardar el valor del criterio.
func _inicializar_opciones_filtros() -> void:
	# 1. Filtro de Rareza (Todas, Común, Raro, Épico, Legendario):
	if filtro_rareza != null:
		filtro_rareza.clear()
		filtro_rareza.add_item("Todas las Rarezas", 0)
		filtro_rareza.set_item_metadata(0, -1)
		
		filtro_rareza.add_item("Común", 1)
		filtro_rareza.set_item_metadata(1, Item.Rareza.COMUN)
		
		filtro_rareza.add_item("Raro", 2)
		filtro_rareza.set_item_metadata(2, Item.Rareza.RARO)
		
		filtro_rareza.add_item("Épico", 3)
		filtro_rareza.set_item_metadata(3, Item.Rareza.EPICO)
		
		filtro_rareza.add_item("Legendario", 4)
		filtro_rareza.set_item_metadata(4, Item.Rareza.LEGENDARIO)
		filtro_rareza.add_item("Reliquia", 5)
		filtro_rareza.set_item_metadata(5, Item.Rareza.RELIQUIA)
		filtro_rareza.select(0)

	# 2. Filtro de Nivel (Todos, Nivel 1 a 10):
	if filtro_nivel != null:
		filtro_nivel.clear()
		filtro_nivel.add_item("Todos los Niveles", 0)
		filtro_nivel.set_item_metadata(0, 0)
		
		for nv in range(1, 11):
			filtro_nivel.add_item("Nivel %d" % nv, nv)
			filtro_nivel.set_item_metadata(nv, nv)
		filtro_nivel.select(0)

	# 3. Filtro de Rol Celular:
	if filtro_rol != null:
		_refrescar_opciones_filtro_rol()


# Inicializa las opciones del menú de roles celulares generales (Universal, Asesino, Tirador, Tanque, Sanador, Mago).
func _refrescar_opciones_filtro_rol() -> void:
	if filtro_rol == null:
		return

	filtro_rol.clear()
	
	filtro_rol.add_item("Todos los Roles", 0)
	filtro_rol.set_item_metadata(0, -1) # -1 = Todos los roles
	
	filtro_rol.add_item("Asesinos", 1)
	filtro_rol.set_item_metadata(1, Item.RolCelular.ASESINO)
	
	filtro_rol.add_item("Tiradores", 2)
	filtro_rol.set_item_metadata(2, Item.RolCelular.TIRADOR)
	
	filtro_rol.add_item("Tanques", 3)
	filtro_rol.set_item_metadata(3, Item.RolCelular.TANQUE)
	
	filtro_rol.add_item("Sanadores", 4)
	filtro_rol.set_item_metadata(4, Item.RolCelular.SANADOR)
	
	filtro_rol.add_item("Magos", 5)
	filtro_rol.set_item_metadata(5, Item.RolCelular.MAGO)

	filtro_rol.add_item("Universal", 6)
	filtro_rol.set_item_metadata(6, Item.RolCelular.TODOS)

	# Restablecemos a la selección 0 (Todos los Roles):
	filtro_rol.select(0)
	filtro_rol_activo = -1


func _estilizar_filtros_inventario() -> void:
	for filtro: OptionButton in [filtro_rareza, filtro_nivel, filtro_rol]:
		var popup: PopupMenu = filtro.get_popup()
		var estilo_popup := StyleBoxFlat.new()
		estilo_popup.bg_color = Color(0.035, 0.07, 0.12, 0.98)
		estilo_popup.border_width_left = 1
		estilo_popup.border_width_top = 1
		estilo_popup.border_width_right = 1
		estilo_popup.border_width_bottom = 1
		estilo_popup.border_color = Color(0.3, 0.72, 0.95, 0.8)
		estilo_popup.corner_radius_top_left = 8
		estilo_popup.corner_radius_top_right = 8
		estilo_popup.corner_radius_bottom_right = 8
		estilo_popup.corner_radius_bottom_left = 8
		popup.add_theme_stylebox_override("panel", estilo_popup)
		popup.add_theme_color_override("font_color", Color(0.88, 0.94, 1))
		popup.add_theme_color_override("font_hover_color", Color(1, 1, 1))
		popup.add_theme_constant_override("v_separation", 5)

	_actualizar_estilo_visual_filtros()

	boton_limpiar_filtros.add_theme_stylebox_override("normal", _crear_estilo_boton_limpiar(false))
	boton_limpiar_filtros.add_theme_stylebox_override("hover", _crear_estilo_boton_limpiar(true))
	boton_limpiar_filtros.add_theme_stylebox_override("pressed", _crear_estilo_boton_limpiar(true))
	boton_limpiar_filtros.add_theme_color_override("font_color", Color(1, 0.82, 0.47))
	boton_limpiar_filtros.add_theme_color_override("font_hover_color", Color(1, 0.94, 0.72))
	boton_limpiar_filtros.add_theme_font_size_override("font_size", 20)


func _actualizar_estilo_visual_filtros() -> void:
	_aplicar_estilo_filtro(filtro_rareza, filtro_rareza_activa != -1)
	_aplicar_estilo_filtro(filtro_nivel, filtro_nivel_activo != 0)
	_aplicar_estilo_filtro(filtro_rol, filtro_rol_activo != -1)


func _aplicar_estilo_filtro(filtro: OptionButton, activo: bool) -> void:
	filtro.add_theme_stylebox_override("normal", _crear_estilo_boton_filtro(activo, false))
	filtro.add_theme_stylebox_override("hover", _crear_estilo_boton_filtro(activo, true))
	filtro.add_theme_stylebox_override("pressed", _crear_estilo_boton_filtro(activo, true))
	filtro.add_theme_stylebox_override("focus", _crear_estilo_boton_filtro(activo, true))
	filtro.add_theme_color_override("font_color", Color(0.86, 0.94, 1))
	filtro.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	filtro.add_theme_font_size_override("font_size", 13)


func _crear_estilo_boton_filtro(activo: bool, resaltado: bool) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.09, 0.22, 0.3, 1) if activo else Color(0.06, 0.11, 0.17, 1)
	if resaltado:
		estilo.bg_color = Color(0.13, 0.31, 0.41, 1) if activo else Color(0.1, 0.19, 0.27, 1)
	estilo.border_width_left = 1
	estilo.border_width_top = 1
	estilo.border_width_right = 1
	estilo.border_width_bottom = 1
	estilo.border_color = Color(0.3, 0.78, 0.98, 0.95) if activo else Color(0.3, 0.55, 0.68, 0.75)
	estilo.corner_radius_top_left = 7
	estilo.corner_radius_top_right = 7
	estilo.corner_radius_bottom_right = 7
	estilo.corner_radius_bottom_left = 7
	estilo.content_margin_left = 8
	estilo.content_margin_top = 5
	estilo.content_margin_right = 8
	estilo.content_margin_bottom = 5
	return estilo


func _crear_estilo_boton_limpiar(resaltado: bool) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.25, 0.17, 0.07, 0.85) if resaltado else Color(0.13, 0.1, 0.07, 0.9)
	estilo.border_width_left = 1
	estilo.border_width_top = 1
	estilo.border_width_right = 1
	estilo.border_width_bottom = 1
	estilo.border_color = Color(0.92, 0.68, 0.3, 0.9)
	estilo.corner_radius_top_left = 7
	estilo.corner_radius_top_right = 7
	estilo.corner_radius_bottom_right = 7
	estilo.corner_radius_bottom_left = 7
	return estilo


# Restaura los tres filtros a su estado predeterminado mostrando todo el catálogo.
func limpiar_filtros() -> void:
	filtro_rareza_activa = -1
	filtro_nivel_activo = 0
	filtro_rol_activo = -1

	if filtro_rareza != null:
		filtro_rareza.select(0)
	if filtro_nivel != null:
		filtro_nivel.select(0)
	if filtro_rol != null:
		filtro_rol.select(0)

	_actualizar_estilo_visual_filtros()
	_actualizar_lista_inventario()
	print("[Equipamiento] Filtros de inventario restablecidos a 'Mostrar Todos'.")


# Función general para refrescar toda la pantalla (ranuras, lista de objetos, materiales y bonos).
func _actualizar_todo() -> void:
	_actualizar_barra_materiales()
	_actualizar_ranuras_heroe()
	_actualizar_lista_inventario()
	_actualizar_panel_detalles()


# --- ACTUALIZACIÓN DE COMPONENTES VISUALES ---

# Actualiza los contadores de materiales de mejora en la barra superior.
func _actualizar_barra_materiales() -> void:
	for hijo in contenedor_materiales.get_children():
		hijo.queue_free()

	# Mostramos las 4 rarezas: Común, Raro, Épico, Legendario
	var rarezas: Array = [Item.Rareza.COMUN, Item.Rareza.RARO, Item.Rareza.EPICO, Item.Rareza.LEGENDARIO, Item.Rareza.RELIQUIA]
	for r in rarezas:
		var cant: int = GlobalInventory.obtener_cantidad_material(r)
		var mat_info: Dictionary = GlobalInventory.materiales_mejora[r]
		var etiqueta: Label = Label.new()
		etiqueta.name = "EtiquetaMaterial_" + str(r)
		etiqueta.text = "%s: %d  |" % [mat_info["nombre"], cant]
		etiqueta.modulate = mat_info["color"]
		contenedor_materiales.add_child(etiqueta)


# Actualiza las 3 ranuras visuales del héroe activo en la columna izquierda.
func _actualizar_ranuras_heroe() -> void:
	# Refrescamos estadísticas y bonos acumulados:
	var bonos: Dictionary = GlobalInventory.calcular_bonificaciones_heroe(heroe_actual_id)
	var roles: Array = GlobalInventory.obtener_roles_de_heroe(heroe_actual_id)
	var roles_str: Array[String] = []
	for rol in roles:
		match rol:
			Item.RolCelular.TANQUE: roles_str.append("Tanque")
			Item.RolCelular.SANADOR: roles_str.append("Sanador")
			Item.RolCelular.ASESINO: roles_str.append("Asesino")
			Item.RolCelular.TIRADOR: roles_str.append("Tirador")
			Item.RolCelular.MAGO: roles_str.append("Mago")
			_: roles_str.append("General")

	var texto_roles: String = "Roles: " + " / ".join(roles_str)
	var texto_bonos: String = "\nBonificaciones de Equipamiento:\n"
	texto_bonos += " • Vida extra: +%d\n" % int(bonos["vida_maxima_extra"])
	texto_bonos += " • Mitigación: +%.1f%%\n" % bonos["porcentaje_mitigacion"]
	texto_bonos += " • Robo de vida: +%.1f%%\n" % bonos["porcentaje_robo_vida"]
	texto_bonos += " • Vel. ataque: +%.1f%%\n" % bonos["porcentaje_velocidad_ataque"]
	texto_bonos += " • Reflejo daño: +%.1f%%" % bonos["porcentaje_reflejo_dano"]

	etiqueta_datos_heroe.text = texto_roles + texto_bonos

	# Limpiamos los contenedores de ranura anteriores:
	for hijo in contenedor_ranuras.get_children():
		hijo.queue_free()

	var slots: Array = GlobalInventory.obtener_slots_heroe(heroe_actual_id)

	# Renderizamos exactamente las 3 ranuras estipuladas en DISENO.md:
	for i in range(3):
		var panel_ranura: PanelContainer = PanelContainer.new()
		panel_ranura.name = "PanelRanura_" + str(i)
		panel_ranura.custom_minimum_size = Vector2(0, 56)

		var caja_h: HBoxContainer = HBoxContainer.new()
		caja_h.add_theme_constant_override("separation", 8)
		panel_ranura.add_child(caja_h)

		var lbl_indice: Label = Label.new()
		lbl_indice.text = " [Slot %d] " % (i + 1)
		caja_h.add_child(lbl_indice)

		var item_en_slot: Item = slots[i] as Item
		if item_en_slot != null and item_en_slot.icono != null:
			var tex_rect: TextureRect = TextureRect.new()
			tex_rect.custom_minimum_size = Vector2(32, 32)
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex_rect.texture = item_en_slot.icono
			caja_h.add_child(tex_rect)

		var lbl_contenido: Label = Label.new()
		lbl_contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		if item_en_slot != null:
			lbl_contenido.text = "%s (Nv. %d) - %s" % [item_en_slot.nombre, item_en_slot.nivel, item_en_slot.obtener_descripcion_efecto()]
			lbl_contenido.modulate = item_en_slot.obtener_color_rareza()
			caja_h.add_child(lbl_contenido)

			# Botón para desequipar:
			var btn_desequipar: Button = Button.new()
			btn_desequipar.text = "Desequipar"
			var slot_idx: int = i
			btn_desequipar.pressed.connect(func(): _al_pulsar_desequipar(slot_idx))
			caja_h.add_child(btn_desequipar)
		else:
			lbl_contenido.text = "<Ranura Vacía>"
			lbl_contenido.modulate = Color(0.5, 0.5, 0.5, 1.0)
			caja_h.add_child(lbl_contenido)

		contenedor_ranuras.add_child(panel_ranura)


# Actualiza la lista de objetos disponibles en el inventario general aplicando los 3 filtros activos.
# Qué hace: Filtra la colección de GlobalInventory según rareza, nivel y compatibilidad de rol,
#           y renderiza cada entrada mostrando explícitamente el rol [Asesino], [Tanque], [Universal], etc.
# Para qué sirve: Mantener el inventario organizado y dar claridad total al jugador sobre para qué clase está diseñado cada objeto.
# Cómo funciona:
# 1. Itera por cada Item de GlobalInventory.lista_items_inventario.
# 2. Comprueba 'filtro_rareza_activa' (si es != -1 debe coincidir).
# 3. Comprueba 'filtro_nivel_activo' (si es != 0 debe coincidir).
# 4. Comprueba 'filtro_rol_activo':
#    - Si es -1: no filtra por rol (muestra todos los roles).
#    - Si es >= 0: evalúa si roles_permitidos contiene ese RolCelular o es RolCelular.TODOS.
# 5. Agrega el objeto formateado con su rareza, nivel, nombre y roles permitidos (ej. "[Común Nv.1] Filo Parasitario [Asesino / Tirador]").
func _actualizar_lista_inventario() -> void:
	lista_items_ui.clear()
	lista_items_referencias.clear()

	for item in GlobalInventory.lista_items_inventario:
		if item == null:
			continue

		# Criterio 1: Filtro por Rareza
		if filtro_rareza_activa != -1 and item.rareza != filtro_rareza_activa:
			continue

		# Criterio 2: Filtro por Nivel
		if filtro_nivel_activo != 0 and item.nivel != filtro_nivel_activo:
			continue

		# Criterio 3: Filtro por Rol Celular General
		if filtro_rol_activo >= 0:
			var acepta_rol: bool = item.roles_permitidos.is_empty() \
				or item.roles_permitidos.has(Item.RolCelular.TODOS) \
				or item.roles_permitidos.has(filtro_rol_activo)
			if not acepta_rol:
				continue

		lista_items_referencias.append(item)

		# Formateo claro mostrando la etiqueta del rol permitido:
		var etiqueta_roles: String = item.obtener_texto_roles_permitidos()
		var texto_linea: String = "[%s Nv.%d] %s  %s" % [
			item.obtener_texto_rareza(),
			item.nivel,
			item.nombre,
			etiqueta_roles
		]

		var idx: int = lista_items_ui.add_item(texto_linea, item.icono)
		lista_items_ui.set_item_custom_fg_color(idx, item.obtener_color_rareza())

	# Si el objeto previamente seleccionado no superó el filtro o ya no existe:
	if item_seleccionado_actual != null and not (item_seleccionado_actual in lista_items_referencias):
		item_seleccionado_actual = null

	_actualizar_panel_detalles()


# Refresca el panel de detalles del objeto seleccionado.
func _actualizar_panel_detalles() -> void:
	if item_seleccionado_actual == null:
		etiqueta_detalle_nombre.text = "Selecciona un objeto de la lista"
		etiqueta_detalle_info.text = "Aquí podrás ver sus estadísticas, restricciones de rol celular, mejorarlo y equiparlo en una de las 3 ranuras."
		boton_equipar_slot0.disabled = true
		boton_equipar_slot1.disabled = true
		boton_equipar_slot2.disabled = true
		boton_mejorar_item.disabled = true
		boton_mejorar_item.text = "Mejorar Nivel"
		return

	var it: Item = item_seleccionado_actual
	etiqueta_detalle_nombre.text = "%s (Nivel %d / 10)" % [it.nombre, it.nivel]
	etiqueta_detalle_nombre.modulate = it.obtener_color_rareza()

	var roles_heroe: Array = GlobalInventory.obtener_roles_de_heroe(heroe_actual_id)
	var es_compatible: bool = it.es_compatible_con_heroe(heroe_actual_id, roles_heroe)
	var ya_equipado: bool = GlobalInventory.heroe_tiene_item_equipado(heroe_actual_id, it)

	var info: String = "Rareza: %s\n" % it.obtener_texto_rareza()
	info += "Roles Permitidos: %s\n" % it.obtener_texto_roles_permitidos()
	info += "Descripción: %s\n\n" % it.descripcion
	info += "Efecto Pasivo: %s\n" % it.obtener_descripcion_efecto()
	info += "Incremento por nivel: +%.1f\n" % it.incremento_por_nivel
	info += "Compatibilidad con %s: %s\n" % [
		heroe_actual_id.capitalize(),
		"VÁLIDO PARA EQUIPAR" if es_compatible else "INCOMPATIBLE POR ROL"
	]
	if ya_equipado:
		info += "Estado: YA EQUIPADO (máx. 1 copia por héroe)\n"

	etiqueta_detalle_info.text = info

	# Habilitamos cada botón solo si el héroe es compatible y no tiene una copia equipada en otra ranura:
	boton_equipar_slot0.disabled = (not es_compatible) or GlobalInventory.heroe_tiene_item_equipado(heroe_actual_id, it, 0)
	boton_equipar_slot1.disabled = (not es_compatible) or GlobalInventory.heroe_tiene_item_equipado(heroe_actual_id, it, 1)
	boton_equipar_slot2.disabled = (not es_compatible) or GlobalInventory.heroe_tiene_item_equipado(heroe_actual_id, it, 2)

	# Control de botón de mejora:
	if it.nivel >= 10:
		boton_mejorar_item.disabled = true
		boton_mejorar_item.text = "Nivel Máximo (10)"
	else:
		var costo: int = GlobalInventory.calcular_costo_mejora(it)
		var disponibles: int = GlobalInventory.obtener_cantidad_material(it.rareza)
		boton_mejorar_item.text = "Mejorar a Nv. %d (Costo: %d %s | Tienes: %d)" % [
			it.nivel + 1,
			costo,
			it.obtener_texto_rareza(),
			disponibles
		]
		boton_mejorar_item.disabled = (disponibles < costo)


# --- CALLBACKS Y ACCIONES DEL USUARIO ---

func _al_cambiar_filtro_rareza(indice: int) -> void:
	if filtro_rareza != null:
		filtro_rareza_activa = int(filtro_rareza.get_item_metadata(indice))
		_actualizar_estilo_visual_filtros()
		_actualizar_lista_inventario()

func _al_cambiar_filtro_nivel(indice: int) -> void:
	if filtro_nivel != null:
		filtro_nivel_activo = int(filtro_nivel.get_item_metadata(indice))
		_actualizar_estilo_visual_filtros()
		_actualizar_lista_inventario()

func _al_cambiar_filtro_rol(indice: int) -> void:
	if filtro_rol != null:
		filtro_rol_activo = int(filtro_rol.get_item_metadata(indice))
		_actualizar_estilo_visual_filtros()
		_actualizar_lista_inventario()

func _al_cambiar_heroe_seleccionado(indice: int) -> void:
	heroe_actual_id = str(selector_heroe.get_item_metadata(indice))
	_refrescar_opciones_filtro_rol()
	_actualizar_estilo_visual_filtros()
	_actualizar_ranuras_heroe()
	_actualizar_lista_inventario()
	_actualizar_panel_detalles()

func _al_seleccionar_item_en_lista(indice: int) -> void:
	if indice >= 0 and indice < lista_items_referencias.size():
		item_seleccionado_actual = lista_items_referencias[indice]
		_actualizar_panel_detalles()

func _equipar_item_en_ranura(ranura_idx: int) -> void:
	if item_seleccionado_actual == null:
		return
	var exito: bool = GlobalInventory.equipar_item(heroe_actual_id, ranura_idx, item_seleccionado_actual)
	if exito:
		item_seleccionado_actual = null
		_actualizar_todo()

func _al_pulsar_desequipar(ranura_idx: int) -> void:
	GlobalInventory.desequipar_item(heroe_actual_id, ranura_idx)
	_actualizar_todo()

func _al_pulsar_mejorar_item() -> void:
	if item_seleccionado_actual == null:
		return
	var subio: bool = GlobalInventory.mejorar_item(item_seleccionado_actual)
	if subio:
		_actualizar_todo()

func _al_pulsar_volver() -> void:
	get_tree().change_scene_to_file(RUTA_MENU_PRINCIPAL)