extends CharacterBody2D

## ExtremidadJefeSupervivencia.gd
## Versión aislada para Modo Supervivencia:
## Permite atacar el Ojo (100% daño), los Brazos (100% daño al brazo y al jefe)
## y el Cuerpo (40% daño por su blindaje orgánico resistente).

@export var nombre_extremidad: String = "Garra" # "Garra", "Tentaculo", "Ojo" o "Cuerpo"
@export var vida_maxima: float = 1200.0
var vida_actual: float = 1200.0
var es_extremidad_jefe: bool = true

var jefe_padre: Node2D = null
var esta_marcado_como_objetivo: bool = false
var circulo_objetivo_rojo: Node2D = null
var atacando_suelo: bool = false

func _ready() -> void:
	vida_actual = vida_maxima
	add_to_group("enemigos")
	input_pickable = true
	_inicializar_circulo_objetivo_rojo()

	if get_parent() is Node2D and get_parent().has_method("recibir_dano_extremidad"):
		jefe_padre = get_parent()
	elif get_parent() != null and get_parent().get_parent() is Node2D and get_parent().get_parent().has_method("recibir_dano_extremidad"):
		jefe_padre = get_parent().get_parent()

func recibir_dano(cantidad: float, atacante = null) -> void:
	if vida_actual <= 0.0:
		return
	if jefe_padre != null and "fase_actual" in jefe_padre and jefe_padre.fase_actual == 3:
		return
	if jefe_padre != null and jefe_padre.get_meta("es_elite_supervivencia", false):
		var bono_armadura: float = float(jefe_padre.get_meta("bono_armadura_elite_sup", 0.0))
		cantidad = maxf(1.0, cantidad - bono_armadura)

	var dano_efectivo: float = cantidad
	if nombre_extremidad == "Cuerpo":
		# El cuerpo de Nihil Genome es resistente y mitiga 60% del daño recibido
		dano_efectivo = maxf(1.0, cantidad * 0.40)

	if atacante != null and is_instance_valid(atacante) and jefe_padre != null and "ultimo_heroe_atacante" in jefe_padre:
		jefe_padre.set("ultimo_heroe_atacante", atacante)

	if nombre_extremidad == "Garra" or nombre_extremidad == "Tentaculo":
		vida_actual = maxf(0.0, vida_actual - dano_efectivo)

	# Hit-flash visual sobre la pieza golpeada
	var sprite: Node2D = null
	if nombre_extremidad == "Cuerpo" and jefe_padre != null:
		sprite = jefe_padre.get_node_or_null("VorticeOcular/SpriteVortice") as Node2D
	elif nombre_extremidad == "Ojo":
		sprite = get_node_or_null("SpriteOjoAnimado") as Node2D
		if sprite == null:
			sprite = get_node_or_null("SpriteVortice") as Node2D
	else:
		sprite = get_node_or_null("Sprite" + nombre_extremidad) as Node2D

	if sprite != null:
		var col_flash := Color(1.4, 0.9, 1.0, 1.0) if nombre_extremidad == "Cuerpo" else Color(2.5, 0.4, 0.4, 1.0)
		var alpha_actual: float = sprite.modulate.a
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(col_flash.r, col_flash.g, col_flash.b, alpha_actual), 0.08)
		tw.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0, alpha_actual), 0.12)

	if jefe_padre != null:
		jefe_padre.recibir_dano_extremidad(nombre_extremidad, dano_efectivo, vida_actual)

	if (nombre_extremidad == "Garra" or nombre_extremidad == "Tentaculo") and vida_actual <= 0.0:
		if is_in_group("enemigos"):
			remove_from_group("enemigos")

func obtener_distancia_a_punto(pos_origen: Vector2) -> float:
	var col: CollisionShape2D = get_node_or_null("ColisionFisica" + nombre_extremidad) as CollisionShape2D
	if col == null and nombre_extremidad == "Ojo":
		col = get_node_or_null("ColisionVortice") as CollisionShape2D
	elif col == null and nombre_extremidad == "Cuerpo":
		col = get_node_or_null("ColisionCuerpo") as CollisionShape2D
	if col != null:
		if col.shape is RectangleShape2D:
			var rect_shape: RectangleShape2D = col.shape
			var centro_global: Vector2 = col.global_position
			var media_w: float = rect_shape.size.x * 0.5
			var media_h: float = rect_shape.size.y * 0.5
			var px: float = clampf(pos_origen.x, centro_global.x - media_w, centro_global.x + media_w)
			var py: float = clampf(pos_origen.y, centro_global.y - media_h, centro_global.y + media_h)
			return pos_origen.distance_to(Vector2(px, py))
		elif col.shape is CircleShape2D:
			var circ_shape: CircleShape2D = col.shape
			var dist_centro: float = pos_origen.distance_to(col.global_position)
			return maxf(0.0, dist_centro - circ_shape.radius)
	return pos_origen.distance_to(global_position)

func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var gestor = get_node_or_null("/root/GestorGlobal")
		if gestor != null and "fijar_objetivo_marcado" in gestor:
			if gestor.objetivo_enemigo_marcado == self:
				gestor.limpiar_objetivo_marcado()
			else:
				gestor.fijar_objetivo_marcado(self)
		get_viewport().set_input_as_handled()

func establecer_marcado_como_objetivo(marcado: bool) -> void:
	esta_marcado_como_objetivo = marcado
	if circulo_objetivo_rojo != null:
		circulo_objetivo_rojo.visible = marcado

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
	if nombre_extremidad == "Ojo":
		altura = -150.0
	elif nombre_extremidad == "Cuerpo":
		altura = -60.0
	circulo_objetivo_rojo.position = Vector2(0.0, altura)
	circulo_objetivo_rojo.visible = false
