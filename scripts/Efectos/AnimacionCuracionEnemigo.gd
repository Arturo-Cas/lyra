# ==============================================================================
# ANIMACIÓN DE CURACIÓN PARA ENEMIGOS: AnimacionCuracionEnemigo.gd
# ==============================================================================
# Este script crea un efecto visual de sanación altamente visible, dinámico
# y llamativo cuando un enemigo es curado (por ejemplo, por Nexo Ígneo).
#
# Elementos visuales incluidos:
# 1. Destello verde bio-luminiscente HDR y pulso de tamaño en el sprite del enemigo.
# 2. Anillo de energía bio-celular expansivo en la base / pies del enemigo.
# 3. Pilar translúcido vertical de luz verde que envuelve al enemigo.
# 4. Símbolos flotantes de cruces de sanación (+) que ascienden y se desvanecen.
# ==============================================================================
extends Node2D

var enemigo_objetivo: CharacterBody2D = null
var cantidad_curada: float = 0.0

# Control de animación del anillo en el suelo
var radio_anillo: float = 10.0
var radio_maximo: float = 46.0
var alfa_efecto: float = 1.0
var altura_pilar: float = 65.0

func _ready() -> void:
	z_index = 18
	set_process(true)

## Inicializa y reproduce todo el espectáculo visual de curación en el objetivo
static func aplicar_a_enemigo(enemigo: CharacterBody2D, cantidad: float) -> void:
	if enemigo == null or not is_instance_valid(enemigo) or enemigo.is_queued_for_deletion():
		return
	
	var efecto = load("res://scripts/Efectos/AnimacionCuracionEnemigo.gd").new()
	efecto.name = "AnimacionCuracionEnemigo"
	efecto.enemigo_objetivo = enemigo
	efecto.cantidad_curada = cantidad
	enemigo.add_child(efecto)
	efecto.iniciar_animacion()

func iniciar_animacion() -> void:
	if enemigo_objetivo == null or not is_instance_valid(enemigo_objetivo):
		queue_free()
		return

	# 1. DESTELLO VERDE Y PULSO ELÁSTICO EN EL SPRITE DEL ENEMIGO
	var sprite: Sprite2D = enemigo_objetivo.get_node_or_null("SpriteEnemigo")
	if sprite == null:
		sprite = enemigo_objetivo.get_node_or_null("Sprite2D")
	if sprite == null:
		sprite = enemigo_objetivo.get_node_or_null("Sprite")
	if sprite != null:
		var escala_base: Vector2 = sprite.scale
		var color_anterior: Color = sprite.modulate
		
		# Destello verde bio-luminiscente brillante
		sprite.modulate = Color(0.35, 2.5, 0.65, 1.0)
		
		var tw_sprite = sprite.create_tween()
		tw_sprite.set_parallel(true)
		# Pulso de tamaño: aumenta un 22% y regresa elásticamente a su escala normal
		tw_sprite.tween_property(sprite, "scale", escala_base * 1.22, 0.16)\
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_sprite.chain().tween_property(sprite, "scale", escala_base, 0.28)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		# Transición de color de vuelta a su tonalidad normal
		tw_sprite.chain().tween_property(sprite, "modulate", color_anterior, 0.45)

	# 2. ANIMACIÓN DEL ANILLO Y PILAR MEDIANTE TWEEN
	var tw_aura = create_tween()
	tw_aura.set_parallel(true)
	tw_aura.tween_property(self, "radio_anillo", radio_maximo, 0.65)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_aura.tween_property(self, "alfa_efecto", 0.0, 0.70)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	
	# 3. GENERAR CRUCES VERDES FLOTANTES (+)
	_crear_cruces_flotantes()

	# 4. DESTRUCCIÓN AUTOMÁTICA TRAS COMPLETAR LA ANIMACIÓN
	tw_aura.chain().tween_callback(queue_free)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if alfa_efecto <= 0.01:
		return

	# Posición del suelo respecto al centro del enemigo (aprox +18 en Y)
	var centro_suelo = Vector2(0.0, 16.0)

	# 1. Pilar translúcido vertical de sanación
	var ancho_pilar = radio_anillo * 0.95
	var color_pilar = Color(0.2, 1.8, 0.5, 0.22 * alfa_efecto)
	var rect_pilar = Rect2(-ancho_pilar * 0.5, centro_suelo.y - altura_pilar, ancho_pilar, altura_pilar)
	draw_rect(rect_pilar, color_pilar, true)

	# 2. Disco interior en el suelo
	var color_disco = Color(0.15, 1.6, 0.45, 0.28 * alfa_efecto)
	draw_circle(centro_suelo, radio_anillo * 0.75, color_disco)

	# 3. Anillos concéntricos exteriores de curación
	var color_anillo_ext = Color(0.3, 2.4, 0.7, 0.95 * alfa_efecto)
	var color_anillo_int = Color(0.6, 2.5, 0.9, 0.75 * alfa_efecto)
	draw_arc(centro_suelo, radio_anillo, 0.0, TAU, 32, color_anillo_ext, 3.2)
	draw_arc(centro_suelo, maxf(2.0, radio_anillo * 0.55), 0.0, TAU, 24, color_anillo_int, 2.0)

## Crea 5 cruces verdes luminiscentes (+) que flotan hacia arriba y giran levemente
func _crear_cruces_flotantes() -> void:
	var total_cruces: int = 5
	for i in range(total_cruces):
		var cruz: Label = Label.new()
		cruz.text = "+"
		cruz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cruz.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cruz.add_theme_font_size_override("font_size", 16)
		cruz.add_theme_color_override("font_color", Color(0.3, 2.4, 0.6, 1.0))
		cruz.add_theme_constant_override("outline_size", 3)
		cruz.add_theme_color_override("font_outline_color", Color(0.02, 0.1, 0.02, 0.95))

		# Posición inicial aleatoria alrededor del torso del enemigo
		var offset_inicial = Vector2(
			randf_range(-22.0, 22.0),
			randf_range(-10.0, 15.0)
		)
		cruz.position = offset_inicial
		add_child(cruz)

		# Desplazamiento hacia arriba con pequeña deriva horizontal
		var distancia_subida: float = randf_range(45.0, 75.0)
		var deriva_x: float = randf_range(-14.0, 14.0)
		var duracion: float = randf_range(0.55, 0.85)

		cruz.scale = Vector2(0.5, 0.5)
		var tw_cruz = cruz.create_tween()
		tw_cruz.set_parallel(true)
		tw_cruz.tween_property(cruz, "position:y", offset_inicial.y - distancia_subida, duracion)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_cruz.tween_property(cruz, "position:x", offset_inicial.x + deriva_x, duracion)
		tw_cruz.tween_property(cruz, "scale", Vector2(1.25, 1.25), 0.18)\
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_cruz.chain().tween_property(cruz, "scale", Vector2(0.8, 0.8), duracion - 0.18)
		tw_cruz.tween_property(cruz, "modulate:a", 0.0, duracion)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
