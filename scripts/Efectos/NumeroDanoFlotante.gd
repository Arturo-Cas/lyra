# ==============================================================================
# TEXTO FLOTANTE DE DAÑO (FLOATING COMBAT TEXT): NumeroDanoFlotante.gd
# ==============================================================================
# Este script crea y anima un número flotante emergente que asciende suavemente,
# se desvanece y se destruye automáticamente.
# ==============================================================================
extends Node2D

static func crear_numero(padre: Node, pos_global: Vector2, cantidad_dano: float, color_texto: Color = Color(1.0, 0.95, 0.95), prefijo: String = "") -> Node2D:
	if padre == null:
		return null

	var contenedor: Node2D = Node2D.new()
	contenedor.name = "NumeroDanoFlotante"
	# z_index alto para dibujarse siempre por encima de personajes y fondos
	contenedor.z_index = 25
	# Pequeña variación horizontal aleatoria (-8 a +8 px) para que múltiples golpes no se tapen entre sí
	var offset_x: float = randf_range(-8.0, 8.0)
	contenedor.global_position = pos_global + Vector2(offset_x, -16.0)

	var etiqueta: Label = Label.new()
	etiqueta.name = "Texto"
	etiqueta.text = prefijo + str(int(round(cantidad_dano)))
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.anchors_preset = Control.PRESET_CENTER
	etiqueta.offset_left = -25.0
	etiqueta.offset_top = -12.0
	etiqueta.offset_right = 25.0
	etiqueta.offset_bottom = 12.0

	# Ajustes de estilo tipográfico para pixel art nítido
	etiqueta.add_theme_font_size_override("font_size", 13)
	etiqueta.add_theme_color_override("font_color", color_texto)
	# Contorno negro para que sea legible sobre cualquier fondo
	etiqueta.add_theme_constant_override("outline_size", 3)
	etiqueta.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.05, 0.95))

	contenedor.add_child(etiqueta)
	padre.add_child(contenedor)

	# Animación mediante Tween: sube 28 píxeles con desaceleración y se desvanece
	contenedor.scale = Vector2(0.5, 0.5)
	var tween: Tween = contenedor.create_tween()
	tween.set_parallel(true)
	# Efecto pop inicial en tamaño
	tween.tween_property(contenedor, "scale", Vector2(1.15, 1.15), 0.12)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(contenedor, "scale", Vector2(1.0, 1.0), 0.08)

	# Desplazamiento vertical ascendente
	tween.parallel().tween_property(contenedor, "position:y", contenedor.position.y - 28.0, 0.55)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Desvanecimiento en la segunda mitad del vuelo
	tween.parallel().tween_property(contenedor, "modulate:a", 0.0, 0.3).set_delay(0.25)

	# Autodestrucción
	tween.chain().tween_callback(contenedor.queue_free)
	return contenedor


static func crear_texto(padre: Node, pos_global: Vector2, mensaje: String, color_texto: Color = Color(1.0, 0.95, 0.95), tamano_fuente: int = 12) -> Node2D:
	if padre == null:
		return null

	var contenedor: Node2D = Node2D.new()
	contenedor.name = "TextoFlotante"
	contenedor.z_index = 25
	var offset_x: float = randf_range(-6.0, 6.0)
	contenedor.global_position = pos_global + Vector2(offset_x, -18.0)

	var etiqueta: Label = Label.new()
	etiqueta.name = "Texto"
	etiqueta.text = mensaje
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.anchors_preset = Control.PRESET_CENTER
	etiqueta.offset_left = -60.0
	etiqueta.offset_top = -12.0
	etiqueta.offset_right = 60.0
	etiqueta.offset_bottom = 12.0

	etiqueta.add_theme_font_size_override("font_size", tamano_fuente)
	etiqueta.add_theme_color_override("font_color", color_texto)
	etiqueta.add_theme_constant_override("outline_size", 3)
	etiqueta.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.05, 0.95))

	contenedor.add_child(etiqueta)
	padre.add_child(contenedor)

	contenedor.scale = Vector2(0.6, 0.6)
	var tween: Tween = contenedor.create_tween()
	tween.set_parallel(true)
	tween.tween_property(contenedor, "scale", Vector2(1.15, 1.15), 0.12)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(contenedor, "scale", Vector2(1.0, 1.0), 0.08)

	tween.parallel().tween_property(contenedor, "position:y", contenedor.position.y - 32.0, 0.75)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	tween.parallel().tween_property(contenedor, "modulate:a", 0.0, 0.35).set_delay(0.4)
	tween.chain().tween_callback(contenedor.queue_free)
	return contenedor

	return contenedor
