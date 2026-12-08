extends CharacterBody2D

## ExtremidadJefe.gd
##
## Representa una extremidad o parte atacable del Jefe Final (Nihil-Genome):
## - Compatible con la detección de enemigos de Heroe.gd (`vida_actual > 0`, `recibir_dano`)
## - Permite ser seleccionada manualmente con clic izquierdo (`_input_event`)
## - Transmite el daño recibido al controlador central JefeFinalNihil.gd

@export var nombre_extremidad: String = "Garra" # "Garra", "Tentaculo" u "Ojo"
@export var vida_maxima: float = 1000.0
@export var defensa: float = 0.0
var vida_actual: float = 1000.0
var es_extremidad_jefe: bool = true

var jefe_padre: Node2D = null

var esta_marcado_como_objetivo: bool = false
var circulo_objetivo_rojo: Node2D = null
var atacando_suelo: bool = false

func _ready() -> void:
	vida_actual = vida_maxima
	# Solo las partes directamente vulnerables inician en el grupo enemigos
	# El Ojo/Vórtice NO debe estar en el grupo enemigos en Fase 0 ni Fase 1
	if nombre_extremidad != "Ojo":
		add_to_group("enemigos")
	input_pickable = true
	_inicializar_circulo_objetivo_rojo()
	
	# Buscar el controlador de jefe (padre directo o en jerarquía)
	if get_parent() is Node2D and get_parent().has_method("recibir_dano_extremidad"):
		jefe_padre = get_parent()
	elif get_parent() != null and get_parent().get_parent() is Node2D and get_parent().get_parent().has_method("recibir_dano_extremidad"):
		jefe_padre = get_parent().get_parent()

func recibir_dano(cantidad: float, _atacante = null) -> void:
	if vida_actual <= 0.0:
		return
	# Qué hace: Bloquea cualquier daño o efecto visual de impacto mientras el jefe esté oculto en Fase 0.
	# Para qué sirve: Evitar que el tween de hit-flash restaure modulate.a = 1.0 y revele el brazo en la niebla.
	# Cómo funciona: Verifica si jefe_padre está en Fase 0 (valor 0 del enum FaseJefe) y retorna de inmediato.
	if jefe_padre != null and "fase_actual" in jefe_padre and jefe_padre.fase_actual == 0:
		return
	
	var dano_efectivo: float = cantidad if cantidad >= 9000.0 else maxf(1.0, cantidad - defensa)
	vida_actual = max(0.0, vida_actual - dano_efectivo)
	print("[ExtremidadJefe] ", nombre_extremidad, " recibió ", dano_efectivo, " daño (bruto: ", cantidad, "). Vida restante: ", vida_actual)
	
	# Efecto visual de hit-flash
	var sprite = get_node_or_null("Sprite" + nombre_extremidad)
	if sprite == null:
		sprite = get_node_or_null("SpriteTentaculo")
	if sprite == null:
		sprite = get_node_or_null("SpriteGarra")
	if sprite == null:
		sprite = get_node_or_null("SpriteVortice")
	if sprite != null:
		var tw = create_tween()
		tw.tween_property(sprite, "modulate", Color(2.5, 0.4, 0.4, 1.0), 0.08)
		tw.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.12)
	
	if jefe_padre != null:
		jefe_padre.recibir_dano_extremidad(nombre_extremidad, dano_efectivo, vida_actual)
	
	if vida_actual <= 0.0:
		if is_in_group("enemigos"):
			remove_from_group("enemigos")

## Devuelve la distancia efectiva desde un punto hacia esta extremidad,
## teniendo en cuenta la proximidad del héroe al borde o plataforma
func obtener_distancia_a_punto(pos_origen: Vector2) -> float:
	# Bounding box interactiva de la extremidad
	var col = get_node_or_null("ColisionFisica" + nombre_extremidad)
	if col == null and nombre_extremidad == "Ojo":
		col = get_node_or_null("ColisionVortice")
	if col != null:
		if col.shape is RectangleShape2D:
			var rect_shape: RectangleShape2D = col.shape
			var centro_global = col.global_position
			var media_w = rect_shape.size.x * 0.5
			var media_h = rect_shape.size.y * 0.5
			# Punto más cercano en el rectángulo a pos_origen
			var px = clampf(pos_origen.x, centro_global.x - media_w, centro_global.x + media_w)
			var py = clampf(pos_origen.y, centro_global.y - media_h, centro_global.y + media_h)
			return pos_origen.distance_to(Vector2(px, py))
		elif col.shape is CircleShape2D:
			var circ_shape: CircleShape2D = col.shape
			var dist_centro = pos_origen.distance_to(col.global_position)
			return maxf(0.0, dist_centro - circ_shape.radius)
	return pos_origen.distance_to(global_position)

func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		print("[ExtremidadJefe] Jugador marcó manualmente como objetivo a: ", nombre_extremidad)
		var gestor = get_node_or_null("/root/GestorGlobal")
		if gestor != null and "fijar_objetivo_marcado" in gestor:
			if gestor.objetivo_enemigo_marcado == self:
				gestor.limpiar_objetivo_marcado()
			else:
				gestor.fijar_objetivo_marcado(self)
		get_viewport().set_input_as_handled()

## Activa o desactiva visualmente el indicador rojo de objetivo manual
func establecer_marcado_como_objetivo(marcado: bool) -> void:
	esta_marcado_como_objetivo = marcado
	if circulo_objetivo_rojo != null:
		circulo_objetivo_rojo.visible = marcado

## Inicializa la flecha roja indicadora de objetivo manual por encima de la extremidad
func _inicializar_circulo_objetivo_rojo() -> void:
	if circulo_objetivo_rojo == null:
		var script_flecha = load("res://scripts/Efectos/FlechaObjetivoRojo.gd")
		if script_flecha != null:
			circulo_objetivo_rojo = script_flecha.new()
		else:
			circulo_objetivo_rojo = Node2D.new()
		circulo_objetivo_rojo.name = "FlechaObjetivoRojo"
		circulo_objetivo_rojo.z_index = 25
		add_child(circulo_objetivo_rojo)

	var altura: float = -140.0
	if circulo_objetivo_rojo.has_method("configurar_altura"):
		circulo_objetivo_rojo.configurar_altura(altura)

	circulo_objetivo_rojo.visible = esta_marcado_como_objetivo
