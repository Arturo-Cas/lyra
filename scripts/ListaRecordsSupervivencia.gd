extends VBoxContainer

const CANTIDAD_PUESTOS: int = 5


func actualizar() -> void:
	for hijo in get_children():
		remove_child(hijo)
		hijo.queue_free()

	add_theme_constant_override("separation", 5)

	var titulo := Label.new()
	titulo.text = tr("survival_records_title")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 15)
	titulo.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0, 1.0))
	add_child(titulo)

	var gestor := get_node_or_null("/root/GestorGlobal")
	if gestor == null:
		push_error("[ListaRecordsSupervivencia] No se encontró GestorGlobal.")
		return
	var puntajes_guardados: Variant = gestor.get("mejores_puntajes_supervivencia")
	if not puntajes_guardados is Array:
		push_error("[ListaRecordsSupervivencia] Los puntajes de Supervivencia no tienen un formato válido.")
		return
	var puntajes: Array[int] = []
	for valor in puntajes_guardados:
		if typeof(valor) == TYPE_INT:
			puntajes.append(int(valor))

	if puntajes.is_empty():
		var vacio := Label.new()
		vacio.text = tr("survival_records_empty")
		vacio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vacio.add_theme_font_size_override("font_size", 12)
		vacio.add_theme_color_override("font_color", Color(0.78, 0.86, 0.94, 0.9))
		add_child(vacio)

	for indice in range(CANTIDAD_PUESTOS):
		var fila := PanelContainer.new()
		fila.custom_minimum_size = Vector2(0, 29)
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color(0.18, 0.43, 0.62, 0.58)
		estilo.border_color = Color(0.45, 0.77, 0.98, 0.38)
		estilo.set_border_width_all(1)
		estilo.set_corner_radius_all(5)
		estilo.content_margin_left = 9.0
		estilo.content_margin_right = 9.0
		estilo.content_margin_top = 3.0
		estilo.content_margin_bottom = 3.0
		fila.add_theme_stylebox_override("panel", estilo)
		fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fila)

		var contenido := HBoxContainer.new()
		contenido.add_theme_constant_override("separation", 10)
		fila.add_child(contenido)

		var puesto := Label.new()
		puesto.text = "#%d" % (indice + 1)
		puesto.custom_minimum_size = Vector2(42, 0)
		puesto.add_theme_font_size_override("font_size", 13)
		puesto.add_theme_color_override("font_color", Color(1.0, 0.83, 0.42, 1.0) if indice == 0 else Color(0.78, 0.91, 1.0, 1.0))
		contenido.add_child(puesto)

		var puntaje := Label.new()
		puntaje.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		puntaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		puntaje.add_theme_font_size_override("font_size", 13)
		puntaje.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0, 1.0))
		if indice < puntajes.size():
			puntaje.text = tr("survival_records_score") % puntajes[indice]
		else:
			puntaje.text = tr("survival_records_empty_row")
		contenido.add_child(puntaje)
