# MenuPrincipal.gd
# Este script controla la lógica interactiva del Menú Principal del juego INMUNIS: EL ÚLTIMO BASTIÓN.
extends Control

# --- CONSTANTES DE RUTAS A ESCENAS ---
const RUTA_SELECCION_HEROES: String = "res://escenas/VentanaHeroes.tscn"
const RUTA_EQUIPAMIENTO: String = "res://escenas/Equipamiento.tscn"
const RUTA_OPCIONES: String = "res://escenas/VentanaOpciones.tscn"
const RUTA_NIVEL_BATALLA: String = "res://escenas/NivelBatalla.tscn"
const RUTA_SUPERVIVENCIA: String = "res://Supervivencia/NivelSupervivencia.tscn"
const RUTA_ENCICLOPEDIA_SUPERVIVENCIA: String = "res://Supervivencia/EnciclopediaSupervivencia.tscn"

# --- REFERENCIAS A NODOS DE INTERFAZ ---
@onready var boton_iniciar_mision: Button = $ContenedorBotones/BotonIniciarMision
@onready var boton_enciclopedia: Button = $ContenedorBotones/BotonEnciclopedia
@onready var boton_seleccion_heroes: Button = $ContenedorBotones/BotonSeleccionHeroes
@onready var boton_opciones: Button = $ContenedorBotones/BotonOpciones
@onready var boton_salir: Button = $ContenedorBotones/BotonSalir

# --- REFERENCIA AL CONTENEDOR DEL LOGO Y CÉLULAS ---
@onready var contenedor_logo: Control = $ContenedorLogo
@onready var sprite_logo_inmunis: TextureRect = $ContenedorLogo/SpriteLogoInmunis

# --- REFERENCIAS A HÉROES EN EL PEDESTAL ---
@onready var sprite_lyra: AnimatedSprite2D = $PedestalHeroe/SpriteLyra
@onready var sprite_phagos: AnimatedSprite2D = $PedestalHeroe/SpritePhagos
@onready var sprite_aura: AnimatedSprite2D = $PedestalHeroe/SpriteAura

var _tiempo_acumulado: float = 0.0
var _pos_base_contenedor_logo: Vector2 = Vector2.ZERO
var _atlas_fondo_animado: AtlasTexture = null
var _frame_fondo_actual: int = -1

# Parámetros para rotación de héroes en el pedestal (cada 8 segundos con transición suave)
var _indice_heroe_actual: int = 0
var _tiempo_rotacion_heroe: float = 0.0
const INTERVALO_ROTACION_HEROE: float = 8.0
const DURACION_TRANSICION_HEROE: float = 0.8
var _tween_heroe: Tween = null
var _tween_menu_transicion: Tween = null
var _en_submenu_mision: bool = false
var _boton_continuar_submenu: Button = null
var _boton_nueva_partida_submenu: Button = null
var _boton_supervivencia_submenu: Button = null
var _boton_volver_submenu: Button = null
var _overlay_confirmar_nueva: ColorRect = null
var _overlay_supervivencia: ColorRect = null
var _lista_records_supervivencia: Node = null
var _dificultad_seleccionada_menu: int = 0
var _botones_dificultad_modal: Dictionary = {}
var _lbl_info_dificultad_modal: Label = null

const SCRIPT_LISTA_RECORDS_SUPERVIVENCIA: Script = preload("res://scripts/ListaRecordsSupervivencia.gd")


# --- CICLO DE VIDA ---
func _ready() -> void:
	_configurar_fondo_animado()
	_actualizar_logo_idioma()

	# Conectar botones y sonido de click táctil
	var botones: Array[Button] = [boton_iniciar_mision, boton_enciclopedia, boton_seleccion_heroes, boton_opciones, boton_salir]
	for btn in botones:
		if is_instance_valid(btn):
			btn.button_down.connect(_al_presionar_boton_menu)
			btn.mouse_entered.connect(_al_hover_boton_menu)

	boton_iniciar_mision.pressed.connect(_al_pulsar_iniciar_mision)
	if boton_enciclopedia != null:
		boton_enciclopedia.pressed.connect(_al_pulsar_enciclopedia_supervivencia)
	boton_seleccion_heroes.pressed.connect(_al_pulsar_seleccion_heroes)
	boton_opciones.pressed.connect(_al_pulsar_opciones)
	boton_salir.pressed.connect(_al_pulsar_salir)
	
	if is_instance_valid(contenedor_logo):
		_pos_base_contenedor_logo = contenedor_logo.position
	
	# Configurar animaciones idle de los nuevos sprites remake y mostrar el primer héroe
	_configurar_animaciones_idle_heroes()
	_mostrar_heroe_activo(0)

	# Iniciar música persistente en los menús
	if GestorGlobal != null and GestorGlobal.has_method("iniciar_musica_menus"):
		GestorGlobal.iniciar_musica_menus(true)

	_crear_submenu_mision_y_confirmacion()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_actualizar_logo_idioma()


func _actualizar_logo_idioma() -> void:
	if TranslationServer.get_locale().begins_with("en"):
		sprite_logo_inmunis.texture = preload("res://sprites/UI/LogoInmunis/logo_inmunis_ingles_calibrado.png")
	else:
		sprite_logo_inmunis.texture = preload("res://sprites/UI/LogoInmunis/logo_inmunis_calibrado.png")


func _al_presionar_boton_menu() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_click"):
		GestorGlobal.reproducir_sfx_click()

func _al_hover_boton_menu() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("reproducir_sfx_hover"):
		GestorGlobal.reproducir_sfx_hover()


func _process(delta: float) -> void:
	_tiempo_acumulado += delta
	_tiempo_rotacion_heroe += delta
	_actualizar_fondo_animado()
	
	# Ondulación orgánica conjunta del logo y sus células acompañantes
	if is_instance_valid(contenedor_logo):
		contenedor_logo.position.y = _pos_base_contenedor_logo.y + sin(_tiempo_acumulado * 1.5) * 4.0
		
	# Rotación de héroes en la plataforma iluminada cada 4 segundos
	if _tiempo_rotacion_heroe >= INTERVALO_ROTACION_HEROE:
		_tiempo_rotacion_heroe = 0.0
		_indice_heroe_actual = (_indice_heroe_actual + 1) % 3
		_mostrar_heroe_activo(_indice_heroe_actual)


func _configurar_fondo_animado() -> void:
	var fondo_animado := get_node_or_null("FondoAnimado") as TextureRect
	if fondo_animado == null:
		return
	var tex_sheet := load("res://sprites/UI/FondoInicio/fondo_inicio_animado_sheet.png") as Texture2D
	if tex_sheet == null:
		return
	_atlas_fondo_animado = AtlasTexture.new()
	_atlas_fondo_animado.atlas = tex_sheet
	_atlas_fondo_animado.filter_clip = true
	_atlas_fondo_animado.region = Rect2(0.0, 0.0, 640.0, 360.0)
	fondo_animado.texture = _atlas_fondo_animado
	_frame_fondo_actual = 0


func _actualizar_fondo_animado() -> void:
	if _atlas_fondo_animado == null:
		return
	var frame_idx: int = int(floor(_tiempo_acumulado * 10.0)) % 24
	if frame_idx == _frame_fondo_actual:
		return
	_frame_fondo_actual = frame_idx
	var col: int = frame_idx % 6
	var fila: int = frame_idx / 6
	_atlas_fondo_animado.region = Rect2(float(col) * 640.0, float(fila) * 360.0, 640.0, 360.0)


func _configurar_animaciones_idle_heroes() -> void:
	_cargar_idle_en_animated_sprite(sprite_lyra, "res://sprites/remake/lyra/idle/lyra_dl_%d.png", 10, 8.0)
	_cargar_idle_en_animated_sprite(sprite_phagos, "res://sprites/remake/tank/idle/tank_idle_run_%d.png", 18, 10.0)
	_cargar_idle_en_animated_sprite(sprite_aura, "res://sprites/remake/support/idle/idle_%04d.png", 5, 6.0)


func _cargar_idle_en_animated_sprite(nodo: AnimatedSprite2D, patron_ruta: String, cantidad_frames: int, fps: float) -> void:
	if nodo == null:
		return
	var sf := SpriteFrames.new()
	sf.add_animation(&"idle")
	sf.set_animation_loop(&"idle", true)
	sf.set_animation_speed(&"idle", fps)
	for i in range(cantidad_frames):
		var tex := load(patron_ruta % i) as Texture2D
		if tex != null:
			sf.add_frame(&"idle", tex)
	for i in range(cantidad_frames - 2, 0, -1):
		var tex_rev := load(patron_ruta % i) as Texture2D
		if tex_rev != null:
			sf.add_frame(&"idle", tex_rev)
	nodo.sprite_frames = sf
	nodo.play(&"idle")


func _mostrar_heroe_activo(indice: int) -> void:
	# 0 = Lyra, 1 = Phagos, 2 = Aura
	var lista_heroes: Array[AnimatedSprite2D] = [sprite_lyra, sprite_phagos, sprite_aura]
	
	if _tween_heroe and _tween_heroe.is_valid():
		_tween_heroe.kill()
		
	_tween_heroe = create_tween().set_parallel(true)
	
	for i in range(lista_heroes.size()):
		var heroe: AnimatedSprite2D = lista_heroes[i]
		if is_instance_valid(heroe):
			heroe.visible = true
			if i == indice:
				_tween_heroe.tween_property(heroe, "modulate:a", 1.0, DURACION_TRANSICION_HEROE).from(heroe.modulate.a)
			else:
				if heroe.modulate.a > 0.0:
					_tween_heroe.tween_property(heroe, "modulate:a", 0.0, DURACION_TRANSICION_HEROE).from(heroe.modulate.a)
				else:
					heroe.modulate.a = 0.0


# --- CALLBACKS DE BOTONES ---
func _al_pulsar_iniciar_mision() -> void:
	if _boton_nueva_partida_submenu == null:
		_crear_submenu_mision_y_confirmacion()
	if not _en_submenu_mision:
		_alternar_menu_principal_a_submenu(true)


# Qué hace: Crea los botones del submenú dentro de ContenedorBotones duplicando la estética exacta del menú principal.
# Para qué sirve: Reemplazar suavemente los botones principales por Continuar / Nueva Partida / Volver en el mismo lugar.
# Cómo funciona: Duplica boton_iniciar_mision dentro de su VBoxContainer padre y construye el modal de confirmación.
func _crear_submenu_mision_y_confirmacion() -> void:
	var contenedor: Node = boton_iniciar_mision.get_parent() if boton_iniciar_mision != null else null
	if contenedor != null and _boton_nueva_partida_submenu == null:
		var icono_continuar: Texture2D = load("res://sprites/UI/BotonesMenu/icono_continuar.png") as Texture2D
		if icono_continuar == null:
			icono_continuar = boton_iniciar_mision.icon
		_boton_continuar_submenu = _duplicar_boton_principal(tr("menu_sub_continue_base"), icono_continuar)
		_boton_continuar_submenu.name = "BotonContinuarSubmenu"
		_boton_continuar_submenu.visible = false
		_boton_continuar_submenu.pressed.connect(_al_pulsar_continuar_campana)
		contenedor.add_child(_boton_continuar_submenu)

		_boton_nueva_partida_submenu = _duplicar_boton_principal(tr("menu_sub_new_game"), boton_iniciar_mision.icon)
		_boton_nueva_partida_submenu.name = "BotonNuevaPartidaSubmenu"
		_boton_nueva_partida_submenu.visible = false
		_boton_nueva_partida_submenu.pressed.connect(_al_pulsar_nueva_partida)
		contenedor.add_child(_boton_nueva_partida_submenu)

		var icono_supervivencia: Texture2D = load("res://Supervivencia/icono_supervivencia.png") as Texture2D
		if icono_supervivencia == null:
			icono_supervivencia = boton_iniciar_mision.icon
		_boton_supervivencia_submenu = _duplicar_boton_principal(tr("menu_sub_survival"), icono_supervivencia)
		_boton_supervivencia_submenu.name = "BotonSupervivenciaSubmenu"
		_boton_supervivencia_submenu.visible = false
		_boton_supervivencia_submenu.pressed.connect(_al_pulsar_supervivencia)
		contenedor.add_child(_boton_supervivencia_submenu)

		var icono_volver: Texture2D = load("res://sprites/UI/BotonesMenu/icono_volver.png") as Texture2D
		if icono_volver == null and boton_salir != null:
			icono_volver = boton_salir.icon
		_boton_volver_submenu = _duplicar_boton_principal(tr("menu_sub_back"), icono_volver)
		_boton_volver_submenu.name = "BotonVolverSubmenu"
		_boton_volver_submenu.visible = false
		_boton_volver_submenu.pressed.connect(func(): _alternar_menu_principal_a_submenu(false))
		contenedor.add_child(_boton_volver_submenu)

	if _overlay_confirmar_nueva == null:
		_overlay_confirmar_nueva = _crear_modal_menu(
			"OverlayConfirmarNuevaPartida",
			tr("menu_modal_new_title"),
			tr("menu_modal_new_desc"),
			tr("opt_modal_btn_cancel"),
			tr("menu_modal_btn_confirm"),
			_confirmar_nueva_partida
		)
		_agregar_selector_dificultad_modal(_overlay_confirmar_nueva)

	if _overlay_supervivencia == null:
		_overlay_supervivencia = _crear_modal_menu(
			"OverlaySupervivencia",
			tr("menu_modal_surv_title"),
			tr("menu_modal_surv_desc"),
			tr("menu_sub_back"),
			tr("menu_modal_btn_start"),
			_confirmar_supervivencia
		)
		var contenedor_modal := _overlay_supervivencia.get_node_or_null("Centro/Panel/VBox")
		if contenedor_modal is VBoxContainer:
			_lista_records_supervivencia = SCRIPT_LISTA_RECORDS_SUPERVIVENCIA.new()
			_lista_records_supervivencia.name = "ListaRecordsSupervivencia"
			contenedor_modal.add_child(_lista_records_supervivencia)
			var lbl_adv := Label.new()
			lbl_adv.name = "LblAdvertenciaDificultad"
			lbl_adv.text = tr("surv_hard_mode_warning")
			lbl_adv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_adv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl_adv.add_theme_font_size_override("font_size", 14)
			lbl_adv.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1.0))
			contenedor_modal.add_child(lbl_adv)
			var botones_modal := contenedor_modal.get_node_or_null("Botones")
			if botones_modal != null:
				contenedor_modal.move_child(_lista_records_supervivencia, botones_modal.get_index())
				contenedor_modal.move_child(lbl_adv, botones_modal.get_index())

	_actualizar_visibilidad_continuar(false)


func _crear_modal_menu(nombre_nodo: String, titulo: String, descripcion: String, texto_volver: String, texto_accion: String, al_confirmar: Callable, texto_extra: String = "", al_extra: Callable = Callable()) -> ColorRect:
	var overlay := ColorRect.new()
	overlay.name = nombre_nodo
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.03, 0.07, 0.78)
	overlay.visible = false
	overlay.z_index = 40
	add_child(overlay)

	var centro := CenterContainer.new()
	centro.name = "Centro"
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(centro)

	var panel_conf := PanelContainer.new()
	panel_conf.name = "Panel"
	panel_conf.custom_minimum_size = Vector2(580 if texto_extra != "" else 460, 0)
	var st_conf := StyleBoxFlat.new()
	st_conf.bg_color = Color(0.07, 0.10, 0.18, 0.98)
	st_conf.border_color = Color(0.95, 0.65, 0.25, 0.95)
	st_conf.set_border_width_all(2)
	st_conf.set_corner_radius_all(12)
	st_conf.content_margin_left = 22.0
	st_conf.content_margin_right = 22.0
	st_conf.content_margin_top = 20.0
	st_conf.content_margin_bottom = 20.0
	panel_conf.add_theme_stylebox_override("panel", st_conf)
	centro.add_child(panel_conf)

	var vbox_c := VBoxContainer.new()
	vbox_c.name = "VBox"
	vbox_c.add_theme_constant_override("separation", 14)
	panel_conf.add_child(vbox_c)

	var lbl_titulo := Label.new()
	lbl_titulo.text = titulo
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_font_size_override("font_size", 20)
	lbl_titulo.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42, 1.0))
	vbox_c.add_child(lbl_titulo)

	var lbl_desc := Label.new()
	lbl_desc.text = descripcion
	lbl_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_desc.add_theme_font_size_override("font_size", 14)
	lbl_desc.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0, 1.0))
	vbox_c.add_child(lbl_desc)

	var hbox_btns := HBoxContainer.new()
	hbox_btns.name = "Botones"
	hbox_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_btns.add_theme_constant_override("separation", 14)
	vbox_c.add_child(hbox_btns)

	var btn_cancelar := _crear_boton_modal(texto_volver, Color(0.38, 0.72, 0.90, 1.0))
	btn_cancelar.pressed.connect(func(): overlay.visible = false)
	hbox_btns.add_child(btn_cancelar)

	if texto_extra != "" and al_extra.is_valid():
		var btn_extra := _crear_boton_modal(texto_extra, Color(0.32, 0.85, 0.72, 1.0))
		btn_extra.pressed.connect(al_extra)
		hbox_btns.add_child(btn_extra)

	var btn_confirmar := _crear_boton_modal(texto_accion, Color(0.95, 0.48, 0.28, 1.0))
	btn_confirmar.pressed.connect(al_confirmar)
	hbox_btns.add_child(btn_confirmar)

	return overlay


func _crear_boton_modal(texto: String, color_acento: Color) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(165, 44)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	var st_n := StyleBoxFlat.new()
	st_n.bg_color = color_acento.darkened(0.72)
	st_n.border_color = color_acento
	st_n.set_border_width_all(2)
	st_n.set_corner_radius_all(8)
	var st_h := StyleBoxFlat.new()
	st_h.bg_color = color_acento.darkened(0.45)
	st_h.border_color = color_acento.lightened(0.35)
	st_h.set_border_width_all(2)
	st_h.set_corner_radius_all(8)
	btn.add_theme_stylebox_override("normal", st_n)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st_n)
	btn.button_down.connect(_al_presionar_boton_menu)
	btn.mouse_entered.connect(_al_hover_boton_menu)
	return btn


func _duplicar_boton_principal(texto: String, icono: Texture2D, tam_min: Vector2 = Vector2.ZERO) -> Button:
	var btn: Button = boton_iniciar_mision.duplicate(0) as Button
	btn.text = texto
	btn.icon = icono
	btn.modulate.a = 1.0
	if tam_min != Vector2.ZERO:
		btn.custom_minimum_size = tam_min
	btn.button_down.connect(_al_presionar_boton_menu)
	btn.mouse_entered.connect(_al_hover_boton_menu)
	return btn


func _alternar_menu_principal_a_submenu(ir_a_submenu: bool) -> void:
	_en_submenu_mision = ir_a_submenu
	if _tween_menu_transicion != null and _tween_menu_transicion.is_valid():
		_tween_menu_transicion.kill()

	var botones_principales: Array[Button] = [boton_iniciar_mision, boton_enciclopedia, boton_seleccion_heroes, boton_opciones, boton_salir]
	var botones_sub: Array[Button] = []
	if ir_a_submenu:
		_actualizar_visibilidad_continuar(false)
		var hay_campana: bool = GestorGlobal != null and GestorGlobal.has_method("tiene_campana_guardada") and GestorGlobal.tiene_campana_guardada()
		if _boton_continuar_submenu != null and hay_campana:
			botones_sub.append(_boton_continuar_submenu)
		if _boton_nueva_partida_submenu != null:
			botones_sub.append(_boton_nueva_partida_submenu)
		if _boton_supervivencia_submenu != null:
			botones_sub.append(_boton_supervivencia_submenu)
		if _boton_volver_submenu != null:
			botones_sub.append(_boton_volver_submenu)
	else:
		for b in [_boton_continuar_submenu, _boton_nueva_partida_submenu, _boton_supervivencia_submenu, _boton_volver_submenu]:
			if b != null and b.visible:
				botones_sub.append(b)

	var salientes: Array[Button] = botones_principales if ir_a_submenu else botones_sub
	var entrantes: Array[Button] = botones_sub if ir_a_submenu else botones_principales

	_tween_menu_transicion = create_tween()
	_tween_menu_transicion.set_parallel(true)
	for b in salientes:
		if is_instance_valid(b) and b.visible:
			b.disabled = true
			_tween_menu_transicion.tween_property(b, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	_tween_menu_transicion.chain().tween_callback(func():
		for b in salientes:
			if is_instance_valid(b):
				b.visible = false
				b.disabled = false
				b.modulate.a = 1.0
		for b in entrantes:
			if is_instance_valid(b):
				b.modulate.a = 0.0
				b.visible = true
				b.disabled = false
		var tw_in := create_tween()
		tw_in.set_parallel(true)
		for b in entrantes:
			if is_instance_valid(b):
				tw_in.tween_property(b, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	)


func _actualizar_visibilidad_continuar(mostrar_si_existe: bool = true) -> void:
	if _boton_continuar_submenu == null:
		return
	var hay_campana: bool = GestorGlobal != null and GestorGlobal.has_method("tiene_campana_guardada") and GestorGlobal.tiene_campana_guardada()
	_boton_continuar_submenu.visible = hay_campana and mostrar_si_existe
	if hay_campana:
		var num_lvl: int = int(GestorGlobal.campana_guardada.get("numero_nivel", 1))
		var dif_guardada: int = int(GestorGlobal.campana_guardada.get("dificultad_actual", 0))
		var nombre_dif: String = GestorGlobal.obtener_nombre_dificultad(dif_guardada) if GestorGlobal.has_method("obtener_nombre_dificultad") else tr("diff_contagion")
		_boton_continuar_submenu.text = "%s · %s" % [tr("menu_sub_continue") % num_lvl, nombre_dif]


func _agregar_selector_dificultad_modal(overlay: ColorRect) -> void:
	var vbox := overlay.get_node_or_null("Centro/Panel/VBox") as VBoxContainer
	if vbox == null:
		return
	var botones_modal := vbox.get_node_or_null("Botones")

	var lbl_sel := Label.new()
	lbl_sel.text = tr("menu_diff_label")
	lbl_sel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sel.add_theme_font_size_override("font_size", 14)
	lbl_sel.add_theme_color_override("font_color", Color(0.88, 0.93, 1.0, 1.0))
	vbox.add_child(lbl_sel)

	var hbox_dif := HBoxContainer.new()
	hbox_dif.name = "SelectorDificultad"
	hbox_dif.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_dif.add_theme_constant_override("separation", 10)
	vbox.add_child(hbox_dif)

	var opciones := [
		{"id": 0, "texto": tr("diff_contagion"), "color": Color(0.32, 0.85, 0.58, 1.0)},
		{"id": 1, "texto": tr("diff_infection"), "color": Color(1.0, 0.68, 0.22, 1.0)},
		{"id": 2, "texto": tr("diff_septicemia"), "color": Color(0.95, 0.22, 0.30, 1.0)},
	]
	_botones_dificultad_modal.clear()
	for op in opciones:
		var dif_id: int = int(op["id"])
		var btn := Button.new()
		btn.text = str(op["texto"])
		btn.custom_minimum_size = Vector2(130, 38)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 14)
		btn.pressed.connect(func(): _seleccionar_dificultad_modal(dif_id))
		btn.button_down.connect(_al_presionar_boton_menu)
		btn.mouse_entered.connect(_al_hover_boton_menu)
		hbox_dif.add_child(btn)
		_botones_dificultad_modal[dif_id] = {"boton": btn, "color": op["color"], "texto": str(op["texto"])}

	_lbl_info_dificultad_modal = Label.new()
	_lbl_info_dificultad_modal.name = "LblInfoDificultad"
	_lbl_info_dificultad_modal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_info_dificultad_modal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_info_dificultad_modal.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_lbl_info_dificultad_modal)

	if botones_modal != null:
		vbox.move_child(lbl_sel, botones_modal.get_index())
		vbox.move_child(hbox_dif, botones_modal.get_index())
		vbox.move_child(_lbl_info_dificultad_modal, botones_modal.get_index())

	_actualizar_estado_selector_dificultad()


func _seleccionar_dificultad_modal(dif_id: int) -> void:
	if GestorGlobal != null and GestorGlobal.has_method("esta_dificultad_desbloqueada") and not GestorGlobal.esta_dificultad_desbloqueada(dif_id):
		return
	_dificultad_seleccionada_menu = dif_id
	_actualizar_estado_selector_dificultad()


func _actualizar_estado_selector_dificultad() -> void:
	if GestorGlobal != null and GestorGlobal.has_method("esta_dificultad_desbloqueada") and not GestorGlobal.esta_dificultad_desbloqueada(_dificultad_seleccionada_menu):
		_dificultad_seleccionada_menu = 0
	for dif_id in _botones_dificultad_modal:
		var info: Dictionary = _botones_dificultad_modal[dif_id]
		var btn: Button = info["boton"]
		var col: Color = info["color"]
		var txt: String = info["texto"]
		var desbloqueada: bool = true
		if GestorGlobal != null and GestorGlobal.has_method("esta_dificultad_desbloqueada"):
			desbloqueada = GestorGlobal.esta_dificultad_desbloqueada(dif_id)
		btn.disabled = not desbloqueada
		btn.text = txt if desbloqueada else ("🔒 " + txt)
		var activa: bool = (dif_id == _dificultad_seleccionada_menu) and desbloqueada
		var st := StyleBoxFlat.new()
		st.bg_color = col.darkened(0.35) if activa else Color(0.08, 0.11, 0.19, 0.95)
		st.border_color = col if (activa or desbloqueada) else Color(0.38, 0.40, 0.46, 0.8)
		st.set_border_width_all(3 if activa else 1)
		st.set_corner_radius_all(8)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_stylebox_override("pressed", st)
		btn.add_theme_stylebox_override("disabled", st)
		btn.add_theme_color_override("font_color", Color.WHITE if activa else col.lightened(0.25))
		btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.57, 0.62, 0.9))

	if _lbl_info_dificultad_modal != null:
		match _dificultad_seleccionada_menu:
			0:
				_lbl_info_dificultad_modal.text = tr("menu_diff_desc_contagion")
				_lbl_info_dificultad_modal.add_theme_color_override("font_color", Color(0.65, 0.92, 0.78, 1.0))
			1:
				_lbl_info_dificultad_modal.text = tr("menu_diff_desc_infection")
				_lbl_info_dificultad_modal.add_theme_color_override("font_color", Color(1.0, 0.82, 0.48, 1.0))
			2:
				_lbl_info_dificultad_modal.text = tr("menu_diff_desc_septicemia")
				_lbl_info_dificultad_modal.add_theme_color_override("font_color", Color(1.0, 0.55, 0.58, 1.0))
		if GestorGlobal != null and GestorGlobal.has_method("esta_dificultad_desbloqueada"):
			if not GestorGlobal.esta_dificultad_desbloqueada(1):
				var msg_inf: String = "Unlock Infection by completing Story Mode on Contagion." if TranslationServer.get_locale().begins_with("en") else "Completa el Modo Historia en Contagio para desbloquear Infección."
				_lbl_info_dificultad_modal.text += "\n" + msg_inf
			elif not GestorGlobal.esta_dificultad_desbloqueada(2):
				_lbl_info_dificultad_modal.text += "\n" + tr("menu_diff_unlock_septicemia")


func _al_pulsar_continuar_campana() -> void:
	if GestorGlobal == null or GestorGlobal.escuadron_seleccionado.size() != 3:
		push_warning("[MenuPrincipal] No se puede continuar: Se requieren exactamente 3 héroes seleccionados.")
		return
	var ruta_nivel: String = GestorGlobal.restaurar_campana_guardada()
	if ruta_nivel.is_empty():
		return
	if GestorGlobal.has_method("detener_musica_menus"):
		GestorGlobal.detener_musica_menus(true)
	_cambiar_escena(ruta_nivel)


func _al_pulsar_nueva_partida() -> void:
	if _overlay_confirmar_nueva != null:
		_actualizar_estado_selector_dificultad()
		_overlay_confirmar_nueva.visible = true


func _al_pulsar_supervivencia() -> void:
	if _overlay_supervivencia != null:
		if _lista_records_supervivencia != null and _lista_records_supervivencia.has_method("actualizar"):
			_lista_records_supervivencia.call("actualizar")
		_overlay_supervivencia.visible = true


func _confirmar_supervivencia() -> void:
	if _overlay_supervivencia != null:
		_overlay_supervivencia.visible = false
	if GestorGlobal != null:
		if GestorGlobal.has_method("detener_musica_menus"):
			GestorGlobal.detener_musica_menus(true)
	print("[MenuPrincipal] Iniciando Modo Supervivencia...")
	_cambiar_escena(RUTA_SUPERVIVENCIA)


func _al_pulsar_enciclopedia_supervivencia() -> void:
	if _overlay_supervivencia != null:
		_overlay_supervivencia.visible = false
	_cambiar_escena(RUTA_ENCICLOPEDIA_SUPERVIVENCIA)


func _confirmar_nueva_partida() -> void:
	if _overlay_confirmar_nueva != null:
		_overlay_confirmar_nueva.visible = false
	if GestorGlobal.escuadron_seleccionado.size() == 3:
		print("[MenuPrincipal] Iniciando Nueva Partida (modo historia desde Nivel 1, conservando progreso permanente)...")
		if GestorGlobal.has_method("detener_musica_menus"):
			GestorGlobal.detener_musica_menus(true)
		if GestorGlobal.has_method("reiniciar_estado_partida"):
			GestorGlobal.reiniciar_estado_partida()
		if GestorGlobal.has_method("establecer_dificultad_actual"):
			GestorGlobal.establecer_dificultad_actual(_dificultad_seleccionada_menu)
		if GestorGlobal.has_method("limpiar_campana_guardada"):
			GestorGlobal.limpiar_campana_guardada()
		_cambiar_escena(RUTA_NIVEL_BATALLA)
	else:
		push_warning("[MenuPrincipal] No se puede iniciar: Se requieren exactamente 3 héroes seleccionados.")


func _al_pulsar_seleccion_heroes() -> void:
	print("[MenuPrincipal] Navegando a la ventana de Héroes...")
	_cambiar_escena(RUTA_SELECCION_HEROES)


func _al_pulsar_opciones() -> void:
	print("[MenuPrincipal] Navegando a la ventana de Opciones...")
	_cambiar_escena(RUTA_OPCIONES)


func _al_pulsar_salir() -> void:
	print("[MenuPrincipal] Cerrando el juego...")
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()


# --- NAVEGACIÓN ---
func _cambiar_escena(ruta_archivo: String) -> void:
	if ResourceLoader.exists(ruta_archivo):
		var resultado: Error = get_tree().change_scene_to_file(ruta_archivo)
		if resultado != OK:
			push_error("[MenuPrincipal] Error al intentar cargar la escena: %s" % ruta_archivo)
	else:
		push_warning("[MenuPrincipal] La escena '%s' aún no existe en el proyecto." % ruta_archivo)
