extends CanvasLayer

signal tutorial_cerrado()

const PAGINAS: Array[Dictionary] = [
	{
		"titulo": "1 / 7  •  EL ÚLTIMO BASTIÓN (MAPA 5×5)",
		"color": Color(0.28, 0.85, 1.0, 1.0),
		"icono": "res://Supervivencia/icono_supervivencia.png",
		"hframes": 1,
		"cuerpo": "• Sobrevive el mayor tiempo posible ante oleadas infinitas de patógenos.\n• Explora las 25 pantallas del mapa para despejar la niebla y encontrar puntos de interés.\n• Mueve la cámara libremente arrastrando en la pantalla. En Pausa → Opciones puedes activar que la cámara siga al escuadrón al moverlo con selección múltiple (incluso con 1 o 2 héroes vivos) y también activar la selección constante de héroes.\n• Usa las habilidades del escuadrón o Frenesí Celular (R) cuando las barras estén cargadas."
	},
	{
		"titulo": "2 / 7  •  CÉLULAS VERDES, ORBES MORADOS Y TARJETAS",
		"color": Color(0.32, 0.96, 0.48, 1.0),
		"icono": "res://Supervivencia/Vesicula_sheet.png",
		"hframes": 15,
		"cuerpo": "• Recoge Células Verdes de enemigos y vesículas para llenar la barra superior y elegir tarjetas de mejora.\n• Las vesículas también sueltan algunos Orbes Morados que rellenan las barras de Frenesí Celular.\n• Tarjetas de Héroe: tienen máximo 2 copias. En la 2.ª copia, los héroes vivos comparten su efecto aunque el dueño caiga.\n• Tarjetas Exclusivas y de Estadísticas: aparecen sin límite y aumentan su poder en cada copia."
	},
	{
		"titulo": "3 / 7  •  ESTRUCTURAS DEL ESCENARIO",
		"color": Color(0.25, 0.95, 0.82, 1.0),
		"icono": "res://Supervivencia/Torre_biomecanica_sheet.png",
		"hframes": 15,
		"cuerpo": "• Vesículas: al acercarte liberan Células Verdes y algunos Orbes Morados.\n• Zonas de Contención: quédate dentro del anillo para llenarlo y soltar células y cruces de curación.\n• Pirámides (3 torres): activa las 3 para formar un triángulo eléctrico que cura aliados y aturde enemigos.\n• Pilares Biomecánicos: bloquean el paso y, tras el 1.º jefe, lanzan charcos tóxicos de pus."
	},
	{
		"titulo": "4 / 7  •  RESURRECCIÓN Y JEFES",
		"color": Color(1.0, 0.45, 0.35, 1.0),
		"icono": "res://Supervivencia/tumba.png",
		"hframes": 1,
		"cuerpo": "• Si un héroe cae, deja una tumba en el mapa: párate encima con otro héroe para revivirlo (hasta 3 resurrecciones por partida).\n• Cada 2 minutos aparece un Jefe en el mapa. Cualquier jefe que sobreviva puede convivir con el siguiente.\n• Derrotar a un jefe te otorga una tarjeta de héroe para potenciar al escuadrón."
	},
	{
		"titulo": "5 / 7  •  ENEMIGOS ÉLITE",
		"color": Color(1.0, 0.65, 0.25, 1.0),
		"icono": "res://Assets/Heroes/Enemigos/Enemigo comun tentaculos/spritesheet.png",
		"hframes": 8,
		"cuerpo": "• Los enemigos normales tienen probabilidad de nacer como Enemigos Élite: más grandes, con brillo de color y un modificador especial:\n  - Vampírico: mayor vida, daño y regeneración.\n  - Veloz: se mueve mucho más rápido.\n  - Acorazado: resistencia muy superior.\n  - Explosivo al morir: detona una onda dañina al caer.\n• Al derrotarlos, sueltan varias Células Verdes."
	},
	{
		"titulo": "6 / 7  •  CONTENCIÓN CRÍTICA",
		"color": Color(0.95, 0.28, 0.55, 1.0),
		"icono": "res://Supervivencia/Quiste_sheet.png",
		"hframes": 15,
		"cuerpo": "• Cada 2.5 minutos aparece un área circular gigante con un Quiste Gigante latente durante 45s. Entra con al menos un héroe y resiste 5s dentro para iniciar el desafío.\n• Al iniciar, el exterior queda cubierto de niebla y pilares, congelando a los enemigos externos mientras destruyes el Quiste Gigante en 60s.\n• A los 30s y 45s aparecerán jefes dentro de la arena. Si ganas a tiempo obtendrás orbes, ATP, un objeto raro/legendario, revivir y tarjetas; si fallas o no inicias a tiempo, liberará dos oleadas élite."
	},
	{
		"titulo": "7 / 7  •  EVOLUCIONES DE HABILIDAD",
		"color": Color(1.0, 0.86, 0.25, 1.0),
		"icono": "res://Supervivencia/icono_supervivencia.png",
		"hframes": 1,
		"cuerpo": "• Cada héroe puede desbloquear una Evolución permanente para su 1.ª habilidad (usable también en Modo Historia) al terminar una partida con al menos 12,000 puntos y cumplir su requisito:\n  - Lyra: derrotar a Nihil Genome al menos una vez en la partida.\n  - Phagos: derrotar al menos 1 Jefe en la partida.\n  - Aura: explorar y revelar el 100% del mapa.\n• Puedes volver a ver este tutorial en cualquier momento desde el menú Pausa → Opciones."
	}
]

var _indice: int = 0
var _lbl_titulo: Label = null
var _lbl_cuerpo: Label = null
var _tex_icono: TextureRect = null
var _estilo_panel: StyleBoxFlat = null
var _btn_anterior: Button = null
var _btn_siguiente: Button = null


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_construir_ui()
	_actualizar_pagina()


func _construir_ui() -> void:
	var fondo := ColorRect.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.color = Color(0.02, 0.04, 0.08, 0.80)
	add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 0)
	_estilo_panel = StyleBoxFlat.new()
	_estilo_panel.bg_color = Color(0.06, 0.09, 0.16, 0.97)
	_estilo_panel.border_color = Color(0.28, 0.85, 1.0, 0.95)
	_estilo_panel.set_border_width_all(2)
	_estilo_panel.set_corner_radius_all(12)
	_estilo_panel.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", _estilo_panel)
	centro.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var lbl_sub := Label.new()
	lbl_sub.text = tr("tut_surv_subtitle")
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.add_theme_font_size_override("font_size", 12)
	lbl_sub.add_theme_color_override("font_color", Color(0.68, 0.80, 0.94, 0.9))
	vbox.add_child(lbl_sub)

	_lbl_titulo = Label.new()
	_lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_titulo.add_theme_font_size_override("font_size", 20)
	_lbl_titulo.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	vbox.add_child(_lbl_titulo)

	var hbox_cuerpo := HBoxContainer.new()
	hbox_cuerpo.add_theme_constant_override("separation", 18)
	vbox.add_child(hbox_cuerpo)

	var marco := PanelContainer.new()
	marco.custom_minimum_size = Vector2(128, 128)
	marco.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st_m := StyleBoxFlat.new()
	st_m.bg_color = Color(0.03, 0.05, 0.10, 0.92)
	st_m.border_color = Color(0.28, 0.72, 0.92, 0.6)
	st_m.set_border_width_all(2)
	st_m.set_corner_radius_all(10)
	st_m.set_content_margin_all(10)
	marco.add_theme_stylebox_override("panel", st_m)
	hbox_cuerpo.add_child(marco)

	_tex_icono = TextureRect.new()
	_tex_icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tex_icono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marco.add_child(_tex_icono)

	_lbl_cuerpo = Label.new()
	_lbl_cuerpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_cuerpo.custom_minimum_size = Vector2(510, 0)
	_lbl_cuerpo.add_theme_font_size_override("font_size", 14)
	_lbl_cuerpo.add_theme_color_override("font_color", Color(0.90, 0.95, 1.0, 1.0))
	hbox_cuerpo.add_child(_lbl_cuerpo)

	var hbox_btns := HBoxContainer.new()
	hbox_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_btns.add_theme_constant_override("separation", 18)
	vbox.add_child(hbox_btns)

	_btn_anterior = Button.new()
	_btn_anterior.custom_minimum_size = Vector2(150, 42)
	_btn_anterior.text = tr("tut_btn_prev")
	_aplicar_estilo_btn(_btn_anterior, Color(0.35, 0.68, 0.92, 1.0))
	_btn_anterior.pressed.connect(func():
		if _indice > 0:
			_indice -= 1
			_actualizar_pagina()
	)
	hbox_btns.add_child(_btn_anterior)

	_btn_siguiente = Button.new()
	_btn_siguiente.custom_minimum_size = Vector2(180, 42)
	_aplicar_estilo_btn(_btn_siguiente, Color(0.28, 0.92, 0.62, 1.0))
	_btn_siguiente.pressed.connect(func():
		if _indice < PAGINAS.size() - 1:
			_indice += 1
			_actualizar_pagina()
		else:
			_cerrar_tutorial()
	)
	hbox_btns.add_child(_btn_siguiente)


func _aplicar_estilo_btn(btn: Button, col: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.13, 0.22, 0.95)
	st.border_color = col
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	var st_h := st.duplicate() as StyleBoxFlat
	st_h.bg_color = Color(0.12, 0.20, 0.34, 0.98)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_font_size_override("font_size", 14)


func _actualizar_pagina() -> void:
	var pag: Dictionary = PAGINAS[_indice]
	var col: Color = pag.get("color", Color(0.28, 0.85, 1.0, 1.0))
	_estilo_panel.border_color = col
	_lbl_titulo.text = tr(str(pag.get("titulo", "")))
	_lbl_titulo.add_theme_color_override("font_color", col.lightened(0.15))
	_lbl_cuerpo.text = tr(str(pag.get("cuerpo", "")))
	_tex_icono.texture = _cargar_preview(str(pag.get("icono", "")), int(pag.get("hframes", 1)))
	_btn_anterior.visible = _indice > 0
	_btn_siguiente.text = tr("tut_btn_start") if _indice == PAGINAS.size() - 1 else tr("tut_btn_next")


func _cargar_preview(ruta: String, hf: int) -> Texture2D:
	if ruta == "" or not ResourceLoader.exists(ruta):
		return null
	var tex := load(ruta) as Texture2D
	if tex == null or hf <= 1:
		return tex
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	var fw: float = float(tex.get_width()) / float(hf)
	atlas.region = Rect2(0.0, 0.0, fw, float(tex.get_height()))
	return atlas


func _cerrar_tutorial() -> void:
	get_tree().paused = false
	tutorial_cerrado.emit()
	queue_free()
